#!/usr/bin/env bash
set -euo pipefail

log() { echo "[$(date +'%H:%M:%S')] $*"; }
fail() { echo "ERROR: $*" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

CODEX_SCRIPT="${SCRIPT_DIR}/provision-user-codex.sh"
CLAUDE_SCRIPT="${SCRIPT_DIR}/provision-user-claude-code.sh"

if [[ "${EUID}" -ne 0 ]]; then
  fail "This script must be run as root. Use sudo."
fi

prompt_required() {
  local label="$1"
  local value=""

  while [[ -z "$value" ]]; do
    read -rp "$label: " value
    value="$(echo "$value" | xargs)"
  done

  echo "$value"
}

prompt_yes_no() {
  local label="$1"
  local default="${2:-Y}"
  local answer=""

  while true; do
    read -rp "$label [$default]: " answer
    answer="${answer:-$default}"

    case "${answer,,}" in
      y|yes) return 0 ;;
      n|no) return 1 ;;
      *) echo "Enter yes or no." ;;
    esac
  done
}

prompt_password_masked() {
  local __resultvar="$1"
  local prompt="$2"
  local password=""
  local char=""

  printf "%s" "$prompt" > /dev/tty

  while IFS= read -r -s -n1 char < /dev/tty; do
    if [[ -z "$char" ]]; then
      echo > /dev/tty
      break
    fi

    if [[ "$char" == $'\177' || "$char" == $'\b' ]]; then
      if [[ -n "$password" ]]; then
        password="${password%?}"
        printf '\b \b' > /dev/tty
      fi
    else
      password+="$char"
      printf '*' > /dev/tty
    fi
  done

  printf -v "$__resultvar" '%s' "$password"
}

validate_username() {
  local username="$1"

  [[ "$username" =~ ^[a-z_][a-z0-9_-]*[$]?$ ]] || \
    fail "Invalid Linux username: ${username}"
}

echo
echo "Agent Control Plane User Provisioning"
echo

USERNAME="$(prompt_required "Enter Linux username")"
validate_username "$USERNAME"

FULL_NAME=""
read -rp "Enter full name/comment (optional): " FULL_NAME

CREATE_USER=false

if id "$USERNAME" >/dev/null 2>&1; then
  log "User already exists: ${USERNAME}"
else
  CREATE_USER=true
fi

if [[ "$CREATE_USER" == "true" ]]; then
  prompt_password_masked PASSWORD "Password for ${USERNAME}: "
  prompt_password_masked CONFIRM "Confirm password: "

  [[ "$PASSWORD" == "$CONFIRM" ]] || fail "Passwords do not match."
  [[ -n "$PASSWORD" ]] || fail "Password cannot be empty."

  log "Creating user: ${USERNAME}"

  useradd \
    --create-home \
    --shell /bin/bash \
    --comment "${FULL_NAME:-Agent Control Plane user}" \
    "$USERNAME"

  echo "${USERNAME}:${PASSWORD}" | chpasswd
else
  log "Skipping user creation."
fi

USER_HOME="$(getent passwd "$USERNAME" | cut -d: -f6)"

[[ -n "$USER_HOME" ]] || fail "Could not determine home directory for ${USERNAME}"

log "Ensuring home directory ownership..."
chown -R "${USERNAME}:${USERNAME}" "$USER_HOME"
chmod 750 "$USER_HOME"

echo
if prompt_yes_no "Grant sudo access to ${USERNAME}?" "N"; then
  usermod -aG sudo "$USERNAME"
  log "Added ${USERNAME} to sudo group."
else
  log "Sudo access not granted."
fi

echo
PROVISION_CODEX=false
PROVISION_CLAUDE=false

if prompt_yes_no "Provision Codex for ${USERNAME}?" "Y"; then
  PROVISION_CODEX=true
fi

if prompt_yes_no "Provision Claude Code for ${USERNAME}?" "Y"; then
  PROVISION_CLAUDE=true
fi

if [[ "$PROVISION_CODEX" == "true" ]]; then
  [[ -x "$CODEX_SCRIPT" ]] || fail "Missing or non-executable script: ${CODEX_SCRIPT}"

  echo
  log "Provisioning Codex for ${USERNAME}..."
  sudo -u "$USERNAME" -H "$CODEX_SCRIPT"
fi

if [[ "$PROVISION_CLAUDE" == "true" ]]; then
  [[ -x "$CLAUDE_SCRIPT" ]] || fail "Missing or non-executable script: ${CLAUDE_SCRIPT}"

  echo
  log "Provisioning Claude Code for ${USERNAME}..."
  sudo -u "$USERNAME" -H "$CLAUDE_SCRIPT"
fi

echo
echo "USER PROVISIONING COMPLETE"
echo
echo "User:"
echo "  ${USERNAME}"
echo
echo "Home:"
echo "  ${USER_HOME}"
echo
echo "Next steps:"
echo "  1. Add generated SSH public keys to Bitbucket."
echo "  2. Log in as ${USERNAME}."
echo "  3. Test Bitbucket SSH aliases."
echo "  4. Run acp-codex-api-login as the Codex user if provisioned."
echo "  5. Run acp-claude-api-login as the Claude user if provisioned."
