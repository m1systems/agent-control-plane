#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: This script must be run as root. Use sudo." >&2
  exit 1
fi

OPENCLAW_USER="${OPENCLAW_USER:-openclaw}"
OPENCLAW_HOME="${OPENCLAW_HOME:-/home/openclaw}"
CONTROL_GROUP="${CONTROL_GROUP:-ai-control-plane}"

echo "Creating appliance group: ${CONTROL_GROUP}"
if ! getent group "${CONTROL_GROUP}" >/dev/null; then
  groupadd "${CONTROL_GROUP}"
else
  echo "Group already exists: ${CONTROL_GROUP}"
fi

echo "Creating OpenClaw service user: ${OPENCLAW_USER}"
if ! id "${OPENCLAW_USER}" >/dev/null 2>&1; then
  useradd \
    --system \
    --create-home \
    --home-dir "${OPENCLAW_HOME}" \
    --shell /usr/sbin/nologin \
    --comment "OpenClaw service account" \
    "${OPENCLAW_USER}"
else
  echo "User already exists: ${OPENCLAW_USER}"
fi

echo "Ensuring ownership and permissions..."
chown -R "${OPENCLAW_USER}:${OPENCLAW_USER}" "${OPENCLAW_HOME}"
chmod 750 "${OPENCLAW_HOME}"

mkdir -p "${OPENCLAW_HOME}/.openclaw"
chown -R "${OPENCLAW_USER}:${OPENCLAW_USER}" "${OPENCLAW_HOME}/.openclaw"
chmod 700 "${OPENCLAW_HOME}/.openclaw"

echo
echo "System user setup complete."
echo "OpenClaw home: ${OPENCLAW_HOME}"