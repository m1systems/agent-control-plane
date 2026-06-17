#!/usr/bin/env bash
set -euo pipefail

AGENT="codex"
CURRENT_USER="$(whoami)"
DEFAULT_BASE_PATH="/home/${CURRENT_USER}"

log() { echo "[$(date +'%H:%M:%S')] $*"; }
fail() { echo "ERROR: $*" >&2; exit 1; }

prompt_required() {
  local label="$1"
  local value=""
  while [[ -z "$value" ]]; do
    read -rp "$label: " value
    value="$(echo "$value" | xargs)"
  done
  echo "$value"
}

slugify_org() {
  echo "$1" \
    | tr '[:upper:]' '[:lower:]' \
    | sed -E 's/[^a-z0-9._-]+/-/g; s/^-+//; s/-+$//'
}

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

append_if_missing() {
  local file="$1"
  local line="$2"
  touch "$file"
  grep -Fxq "$line" "$file" || echo "$line" >> "$file"
}

require_system_binary() {
  local name="$1"
  local expected_path="$2"
  local actual_path=""

  command_exists "$name" || fail "$name missing. Install the system runtime/tools first."

  actual_path="$(command -v "$name")"

  if [[ "$actual_path" != "$expected_path" ]]; then
    fail "$name resolves to '$actual_path', expected '$expected_path'. Fix system runtime / PATH contamination first."
  fi
}

require_not_home_path() {
  local name="$1"
  local actual_path=""

  command_exists "$name" || fail "$name missing."

  actual_path="$(command -v "$name")"

  if [[ "$actual_path" == "$HOME/"* ]]; then
    fail "$name resolves under this user's home directory: $actual_path"
  fi
}

echo
echo "Codex User Environment Provisioning"
echo "Current Linux user: ${CURRENT_USER}"
echo

log "Validating shared system runtime..."

require_system_binary "node" "/usr/bin/node"
require_system_binary "npm" "/usr/bin/npm"
require_system_binary "codex" "/usr/bin/codex"

NPM_PREFIX="$(npm config get prefix)"
[[ "$NPM_PREFIX" == "/usr" ]] || fail "npm prefix is '$NPM_PREFIX', expected '/usr'. Fix system runtime first."

if echo "$PATH" | grep -Eq "(^|:)$HOME/\.nvm|(^|:)$HOME/\.npm-global"; then
  fail "PATH contains obsolete per-user Node/npm entries. Remove .nvm/.npm-global PATH contamination first."
fi

require_not_home_path "git"
require_not_home_path "ssh"
require_not_home_path "ssh-keygen"

command_exists bwrap || fail "bubblewrap missing. Install shared system dependencies first."

log "Runtime OK:"
log "  node:  $(command -v node) ($(node -v))"
log "  npm:   $(command -v npm) ($(npm -v))"
log "  codex: $(command -v codex) ($(codex --version))"

ORG_INPUT="$(prompt_required "Enter Bitbucket org/workspace")"
ORG="$(slugify_org "$ORG_INPUT")"

[[ -n "$ORG" ]] || fail "Invalid org/workspace after normalization."

if [[ "$ORG" != "$ORG_INPUT" ]]; then
  log "Normalized org/workspace: ${ORG_INPUT} -> ${ORG}"
fi

EMAIL="$(prompt_required "Enter Git email of the agent")"
[[ "$EMAIL" =~ ^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$ ]] || fail "Invalid email: $EMAIL"

read -rp "Enter base path (default: ${DEFAULT_BASE_PATH}): " BASE_PATH
BASE_PATH="${BASE_PATH:-$DEFAULT_BASE_PATH}"
BASE_PATH="${BASE_PATH%/}"

[[ -d "$BASE_PATH" ]] || fail "Base path does not exist: $BASE_PATH"
[[ -w "$BASE_PATH" ]] || fail "Base path is not writable by ${CURRENT_USER}: $BASE_PATH"

WORKSPACE_DIR="${BASE_PATH}/agent-workspace/${ORG}/${AGENT}"
REPOS_DIR="${WORKSPACE_DIR}/repos"

SSH_DIR="${HOME}/.ssh"
SSH_KEY="${SSH_DIR}/id_ed25519_bitbucket_${ORG}_${AGENT}"
SSH_CONFIG="${SSH_DIR}/config"
SSH_HOST="bitbucket_${ORG}_${AGENT}"

CODEX_DIR="${HOME}/.codex"
CODEX_CONFIG="${CODEX_DIR}/config.toml"
CODEX_AGENT_CONFIG="${CODEX_DIR}/agent.config.toml"

GITIGNORE_GLOBAL="${HOME}/.gitignore_global"

log "Configuring Codex user state..."
mkdir -p "$CODEX_DIR"
chmod 700 "$CODEX_DIR"

# Newer Codex versions reject legacy profile selectors/tables in config.toml.
# Keep the base config in config.toml and the agent profile in agent.config.toml.
if [[ -f "$CODEX_CONFIG" ]] && grep -Eq '^[[:space:]]*profile[[:space:]]*=|^[[:space:]]*\[profiles\.' "$CODEX_CONFIG"; then
  BACKUP_PATH="${CODEX_CONFIG}.legacy.$(date +%Y%m%d%H%M%S).bak"
  cp "$CODEX_CONFIG" "$BACKUP_PATH"
  log "Backed up legacy Codex config: $BACKUP_PATH"
fi

cat > "$CODEX_CONFIG" <<'EOF'
approval_policy = "on-request"
sandbox_mode = "workspace-write"

[sandbox_workspace_write]
network_access = true
EOF
chmod 600 "$CODEX_CONFIG"
log "Wrote Codex base config: $CODEX_CONFIG"

cat > "$CODEX_AGENT_CONFIG" <<'EOF'
approval_policy = "on-request"
sandbox_mode = "workspace-write"
EOF
chmod 600 "$CODEX_AGENT_CONFIG"
log "Wrote Codex agent profile config: $CODEX_AGENT_CONFIG"

log "Configuring SSH..."
mkdir -p "$SSH_DIR"
chmod 700 "$SSH_DIR"

if [[ "$(stat -c %U "$SSH_DIR")" != "$CURRENT_USER" ]]; then
  fail "~/.ssh is not owned by $CURRENT_USER — fix with: sudo chown -R $CURRENT_USER:$CURRENT_USER ~/.ssh"
fi

if [[ -f "$SSH_KEY" ]]; then
  log "SSH key already exists; not overwriting: $SSH_KEY"
else
  ssh-keygen -t ed25519 -C "${CURRENT_USER}-${ORG}-${AGENT}" -f "$SSH_KEY" -N ""
  log "Created SSH key: $SSH_KEY"
fi

touch "$SSH_CONFIG"
chmod 600 "$SSH_CONFIG"

if grep -Eq "^[[:space:]]*Host[[:space:]]+${SSH_HOST}([[:space:]]|$)" "$SSH_CONFIG"; then
  log "SSH host alias already exists; not duplicating: $SSH_HOST"
else
  cat >> "$SSH_CONFIG" <<EOF

Host ${SSH_HOST}
    HostName bitbucket.org
    User git
    IdentityFile ${SSH_KEY}
    IdentitiesOnly yes
EOF
  log "Added SSH host alias: $SSH_HOST"
fi

chmod 600 "$SSH_KEY" 2>/dev/null || true
chmod 644 "${SSH_KEY}.pub" 2>/dev/null || true

log "Configuring Git identity..."
git config --global user.name "${CURRENT_USER} Codex Agent"
git config --global user.email "$EMAIL"
git config --global init.defaultBranch main
git config --global pull.rebase false

log "Configuring global Git ignore..."
append_if_missing "$GITIGNORE_GLOBAL" ".codex/"
append_if_missing "$GITIGNORE_GLOBAL" ".claude/"
git config --global core.excludesfile "$GITIGNORE_GLOBAL"

log "Creating workspace..."
mkdir -p "$REPOS_DIR"
chmod -R u+rwX "$WORKSPACE_DIR"

log "Validating user environment..."
[[ -d "$REPOS_DIR" ]] || fail "Repos directory missing: $REPOS_DIR"
[[ -f "$SSH_KEY" ]] || fail "SSH private key missing: $SSH_KEY"
[[ -f "${SSH_KEY}.pub" ]] || fail "SSH public key missing: ${SSH_KEY}.pub"
[[ -f "$CODEX_CONFIG" ]] || fail "Codex config missing: $CODEX_CONFIG"
[[ -f "$CODEX_AGENT_CONFIG" ]] || fail "Codex agent profile config missing: $CODEX_AGENT_CONFIG"

command_exists git || fail "git missing"
command_exists ssh || fail "ssh missing"
command_exists ssh-keygen || fail "ssh-keygen missing"
command_exists bwrap || fail "bubblewrap missing"
command_exists codex || fail "codex missing"

cat <<EOF

SETUP COMPLETE

Workspace:
  ${REPOS_DIR}

SSH host alias:
  ${SSH_HOST}

SSH public key:
  ${SSH_KEY}.pub

Codex base config:
  ${CODEX_CONFIG}

Codex agent profile config:
  ${CODEX_AGENT_CONFIG}

Next steps:

1. Add SSH key to Bitbucket:
   cat ${SSH_KEY}.pub

2. Test SSH:
   ssh -T git@${SSH_HOST}

3. Authenticate Codex:
   codex

4. Clone repos using:
   git clone git@${SSH_HOST}:${ORG}/<REPO>.git

5. Run Codex with the agent profile:
   cd ${REPOS_DIR}/<REPO>
   codex --profile agent


NOTE (Remote Usage):

If you are running this on a remote server over SSH,
Codex authentication may use a localhost callback and may fail unless
you forward the port shown during authentication.

SSH with port forwarding:

  ssh -L <PORT>:127.0.0.1:<PORT> ${CURRENT_USER}@<HOST>

Then run:

  codex

Open the login URL in your local browser.

EOF