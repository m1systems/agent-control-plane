#!/usr/bin/env bash
set -euo pipefail

OPENCLAW_USER="openclaw"
OPENCLAW_GROUP="openclaw"
OPENCLAW_HOME="/home/openclaw"
OPENCLAW_STATE="${OPENCLAW_HOME}/.openclaw"
OPENCLAW_WORKSPACE="${OPENCLAW_STATE}/workspace"
OPENCLAW_PORT="18789"
SERVICE_FILE="/etc/systemd/system/openclaw.service"

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: This script must be run as root. Use sudo." >&2
  exit 1
fi

if ! command -v openclaw >/dev/null 2>&1; then
  echo "ERROR: openclaw is not installed. Run scripts/install-agent-clis.sh first." >&2
  exit 1
fi

read -rp "AWS profile name [openclaw]: " AWS_PROFILE
AWS_PROFILE="${AWS_PROFILE:-openclaw}"

read -rp "AWS region [eu-west-2]: " AWS_REGION
AWS_REGION="${AWS_REGION:-eu-west-2}"

read -rp "AWS access key ID: " AWS_ACCESS_KEY_ID
read -rp "AWS secret access key: " AWS_SECRET_ACCESS_KEY
echo

read -rp "Brave Search API key: " BRAVE_SEARCH_API_KEY
echo

echo "Creating OpenClaw group/user..."

if ! getent group "${OPENCLAW_GROUP}" >/dev/null; then
  groupadd "${OPENCLAW_GROUP}"
fi

if ! id "${OPENCLAW_USER}" >/dev/null 2>&1; then
  useradd \
    --system \
    --create-home \
    --home-dir "${OPENCLAW_HOME}" \
    --shell /usr/sbin/nologin \
    --gid "${OPENCLAW_GROUP}" \
    --comment "OpenClaw service account" \
    "${OPENCLAW_USER}"
fi

echo "Adding ops to openclaw group..."
usermod -aG "${OPENCLAW_GROUP}" ops || true

echo "Creating OpenClaw directories..."
mkdir -p "${OPENCLAW_STATE}"
mkdir -p "${OPENCLAW_WORKSPACE}"
mkdir -p "${OPENCLAW_HOME}/.aws"

cat > "${OPENCLAW_HOME}/.aws/config" <<EOF
[profile ${AWS_PROFILE}]
region = ${AWS_REGION}
output = json
EOF

cat > "${OPENCLAW_HOME}/.aws/credentials" <<EOF
[${AWS_PROFILE}]
aws_access_key_id = ${AWS_ACCESS_KEY_ID}
aws_secret_access_key = ${AWS_SECRET_ACCESS_KEY}
EOF

chown -R "${OPENCLAW_USER}:${OPENCLAW_GROUP}" "${OPENCLAW_HOME}"
chmod 755 "${OPENCLAW_HOME}"
chmod 750 "${OPENCLAW_STATE}"
chmod 750 "${OPENCLAW_WORKSPACE}"
chmod 700 "${OPENCLAW_HOME}/.aws"
chmod 600 "${OPENCLAW_HOME}/.aws/config"
chmod 600 "${OPENCLAW_HOME}/.aws/credentials"

OPENCLAW_CONFIG="${OPENCLAW_STATE}/openclaw.json"

echo "Configuring OpenClaw Brave Search plugin..."

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required. Run scripts/install-apt-packages.sh first." >&2
  exit 1
fi

install_openclaw_plugin() {
  local package_name="$1"

  echo "Installing OpenClaw plugin if needed: ${package_name}"

  set +e
  output="$(
    sudo -u "${OPENCLAW_USER}" -H env HOME="${OPENCLAW_HOME}" \
      AWS_PROFILE="${AWS_PROFILE}" \
      AWS_REGION="${AWS_REGION}" \
      openclaw plugins install "${package_name}" 2>&1
  )"
  status=$?
  set -e

  echo "${output}"

  if [[ "${status}" -ne 0 ]]; then
    if echo "${output}" | grep -Eiq 'already installed|already exists|is installed'; then
      echo "OpenClaw plugin already installed: ${package_name}"
    else
      echo "ERROR: Failed to install OpenClaw plugin: ${package_name}" >&2
      exit "${status}"
    fi
  fi
}

if [[ ! -f "${OPENCLAW_CONFIG}" ]]; then
  echo "OpenClaw config does not exist yet: ${OPENCLAW_CONFIG}"
  echo "Run:"
  echo "  sudo -u openclaw -H env HOME=/home/openclaw AWS_PROFILE=${AWS_PROFILE} AWS_REGION=${AWS_REGION} /usr/bin/openclaw onboard --mode local"
  echo
  echo "Then re-run this script to apply Brave Search configuration."
  exit 0
fi

if ! jq -e '.gateway.mode' "${OPENCLAW_CONFIG}" >/dev/null; then
  echo "ERROR: Existing OpenClaw config is missing gateway.mode."
  echo "Move it aside and run OpenClaw onboarding."
  exit 1
fi

echo "Installing required OpenClaw external plugins..."
install_openclaw_plugin "@openclaw/amazon-bedrock-provider"
install_openclaw_plugin "@openclaw/brave-plugin"

BEDROCK_MODEL="amazon-bedrock/eu.anthropic.claude-sonnet-4-6"
BEDROCK_PROVIDER_MODEL="eu.anthropic.claude-sonnet-4-6"

tmpfile="$(mktemp)"

jq \
  --arg model "${BEDROCK_MODEL}" \
  --arg providerModel "${BEDROCK_PROVIDER_MODEL}" \
  --arg braveApiKey "${BRAVE_SEARCH_API_KEY}" \
  '
  .agents.defaults.workspace = "/home/openclaw/.openclaw/workspace"

  | .agents.defaults.model.primary = $model

  | .agents.defaults.models = {
      ($model): {}
    }

  | .plugins.entries."amazon-bedrock".enabled = true

  | .models.providers."amazon-bedrock".api = "bedrock-converse-stream"

  | .models.providers."amazon-bedrock".models =
      ((.models.providers."amazon-bedrock".models // [])
       + [{"id": $providerModel, "name": $providerModel}]
       | unique_by(.id))

  | .plugins.entries.brave.enabled = true

  | .plugins.entries.brave.config.webSearch.apiKey = $braveApiKey

  | .tools.profile = "coding"

  | .tools.web.search.provider = "brave"
  | .tools.web.search.enabled = true

  | .session.dmScope = "per-channel-peer"

  | .gateway.mode = "local"
  | .gateway.port = 18789
  | .gateway.bind = "loopback"

  | .gateway.auth.mode = "none"

  | .gateway.http.endpoints.chatCompletions.enabled = true
  ' \
  "${OPENCLAW_CONFIG}" > "${tmpfile}"

mv "${tmpfile}" "${OPENCLAW_CONFIG}"

chown "${OPENCLAW_USER}:${OPENCLAW_GROUP}" "${OPENCLAW_CONFIG}"
chmod 640 "${OPENCLAW_CONFIG}"

echo "Installing systemd service..."

cat > "${SERVICE_FILE}" <<EOF
[Unit]
Description=OpenClaw Gateway
After=network-online.target
Wants=network-online.target
StartLimitBurst=5
StartLimitIntervalSec=60

[Service]
Type=simple
User=${OPENCLAW_USER}
Group=${OPENCLAW_GROUP}
WorkingDirectory=${OPENCLAW_HOME}
ExecStart=/usr/bin/openclaw gateway --port ${OPENCLAW_PORT}
Restart=always
RestartSec=5
RestartPreventExitStatus=78
TimeoutStartSec=30
TimeoutStopSec=30
SuccessExitStatus=0 143
KillMode=control-group

Environment=HOME=${OPENCLAW_HOME}
Environment=TMPDIR=/tmp
Environment=PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
Environment=NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt

Environment=AWS_PROFILE=${AWS_PROFILE}
Environment=AWS_REGION=${AWS_REGION}

Environment=OPENCLAW_GATEWAY_PORT=18789
Environment=OPENCLAW_SYSTEMD_UNIT=openclaw.service
Environment=OPENCLAW_SERVICE_MARKER=openclaw
Environment=OPENCLAW_SERVICE_KIND=gateway

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable openclaw.service

echo
echo "OpenClaw configured."
echo
echo "Next:"
echo "  sudo systemctl start openclaw"
echo "  sudo systemctl status openclaw"
echo "  sudo journalctl -u openclaw -f"
echo
echo "NOTE: Log out and back in for ops group membership to refresh."