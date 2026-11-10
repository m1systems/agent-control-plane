#!/usr/bin/env bash
set -euo pipefail

SOURCE_REPO="/opt/res-ai-control-plane"
RUNTIME_ROOT="/opt/res-ai-control-plane-runtime"

OPENCLAW_CONFIG="/home/openclaw/.openclaw/openclaw.json"

EXPECTED_OPENCLAW_PORT="18789"

# Defined as an appliance operator, not an agent identity (config/users.yaml).
ACP_OPERATOR_ACCOUNT="ops"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASS_COUNT=0
WARN_COUNT=0
FAIL_COUNT=0

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: acp-verify must be run with sudo."
  exit 1
fi

pass() {
  echo -e "${GREEN}PASS${NC}  $*"
  ((PASS_COUNT+=1))
}

warn() {
  echo -e "${YELLOW}WARN${NC}  $*"
  ((WARN_COUNT+=1))
}

fail() {
  echo -e "${RED}FAIL${NC}  $*"
  ((FAIL_COUNT+=1))
}

section() {
  echo
  echo "=================================================="
  echo "$*"
  echo "=================================================="
}

check_command() {
  local cmd="$1"

  if command -v "$cmd" >/dev/null 2>&1; then
    pass "Command exists: $cmd ($(command -v "$cmd"))"
  else
    fail "Missing command: $cmd"
  fi
}

check_service() {
  local svc="$1"

  if systemctl is-active --quiet "$svc"; then
    pass "Service active: $svc"
  else
    fail "Service inactive: $svc"
  fi
}

check_file() {
  local file="$1"

  if [[ -f "$file" ]]; then
    pass "File exists: $file"
  else
    fail "Missing file: $file"
  fi
}

check_executable_file() {
  local file="$1"

  if [[ -x "$file" ]]; then
    pass "Executable exists: $file"
  elif [[ -f "$file" ]]; then
    fail "File exists but is not executable: $file"
  else
    fail "Missing executable: $file"
  fi
}

check_dir() {
  local dir="$1"

  if [[ -d "$dir" ]]; then
    pass "Directory exists: $dir"
  else
    fail "Missing directory: $dir"
  fi
}

check_symlink_target() {
  local link="$1"
  local expected="$2"

  if [[ ! -L "$link" ]]; then
    fail "Missing symlink: $link"
    return
  fi

  local actual
  actual="$(readlink "$link")"

  if [[ "$actual" == "$expected" ]]; then
    pass "Symlink OK: $link -> $actual"
  else
    fail "Symlink target mismatch: $link -> $actual, expected $expected"
  fi
}

section "SOURCE REPOSITORY"

check_dir "$SOURCE_REPO"

if [[ -d "$SOURCE_REPO/.git" ]]; then
  pass "Git source repository present: $SOURCE_REPO"
else
  fail "Git source repository missing: $SOURCE_REPO"
fi

check_file "$SOURCE_REPO/README.md"
check_file "$SOURCE_REPO/bootstrap.sh"
check_dir "$SOURCE_REPO/scripts"
check_dir "$SOURCE_REPO/commands"
check_dir "$SOURCE_REPO/config"
check_dir "$SOURCE_REPO/docs"

section "RUNTIME DEPLOYMENT"

check_dir "$RUNTIME_ROOT"
check_dir "$RUNTIME_ROOT/scripts"
check_dir "$RUNTIME_ROOT/commands"
check_dir "$RUNTIME_ROOT/config"
check_executable_file "$RUNTIME_ROOT/scripts/verify.sh"

section "ACP SYNC"

check_executable_file /usr/local/sbin/acp-sync

section "ACP COMMANDS"

check_command acp-configure-openclaw
check_command acp-provision-user
check_command acp-grant-agent-repo-access
check_command acp-verify
check_command acp-claude-api-login
check_symlink_target /usr/local/bin/acp-claude-api-login "$RUNTIME_ROOT/commands/acp-claude-api-login"
check_executable_file "$RUNTIME_ROOT/scripts/claude-api-key.sh"
check_executable_file "$RUNTIME_ROOT/scripts/claude-api-run.sh"

check_symlink_target \
  /usr/local/bin/acp-configure-openclaw \
  "$RUNTIME_ROOT/commands/acp-configure-openclaw"

check_symlink_target \
  /usr/local/bin/acp-provision-user \
  "$RUNTIME_ROOT/commands/acp-provision-user"

check_symlink_target \
  /usr/local/bin/acp-grant-agent-repo-access \
  "$RUNTIME_ROOT/commands/acp-grant-agent-repo-access"

check_symlink_target \
  /usr/local/bin/acp-verify \
  "$RUNTIME_ROOT/commands/acp-verify"

section "SYSTEM RUNTIME"

check_command git
check_command jq
check_command node
check_command npm
check_command uv
check_command uvx
check_command openclaw
check_command codex
check_command claude
check_command ffmpeg
check_command ss
check_command dotnet
check_command python3

NODE_PATH="$(command -v node || true)"
NPM_PATH="$(command -v npm || true)"
NPM_PREFIX="$(npm config get prefix 2>/dev/null || true)"
UV_PATH="$(command -v uv || true)"
UVX_PATH="$(command -v uvx || true)"

if [[ "$NODE_PATH" == "/usr/bin/node" ]]; then
  pass "node resolves to /usr/bin/node"
else
  fail "node resolves to ${NODE_PATH:-missing}, expected /usr/bin/node"
fi

if [[ "$NPM_PATH" == "/usr/bin/npm" ]]; then
  pass "npm resolves to /usr/bin/npm"
else
  fail "npm resolves to ${NPM_PATH:-missing}, expected /usr/bin/npm"
fi

if [[ "$NPM_PREFIX" == "/usr" ]]; then
  pass "npm prefix is /usr"
else
  fail "npm prefix is ${NPM_PREFIX:-missing}, expected /usr"
fi

if [[ "$UV_PATH" == "/usr/local/bin/uv" ]]; then
  pass "uv resolves to /usr/local/bin/uv"
else
  fail "uv resolves to ${UV_PATH:-missing}, expected /usr/local/bin/uv"
fi

if [[ "$UVX_PATH" == "/usr/local/bin/uvx" ]]; then
  pass "uvx resolves to /usr/local/bin/uvx"
else
  fail "uvx resolves to ${UVX_PATH:-missing}, expected /usr/local/bin/uvx"
fi


section "CODEX SYSTEM CONFIGURATION"

if python3 "$RUNTIME_ROOT/scripts/configure-system-codex.py" --check; then
  pass "System Codex defaults (callback and RES MCP) and root:root/0644 permissions verified"
else
  fail "System Codex configuration missing, invalid, or inaccessible"
fi

# Exercise the actual installed CLI parser without logging in or changing MCP state.
if command -v codex >/dev/null 2>&1; then
  if codex mcp list >/dev/null 2>&1; then
    pass "Installed Codex ($(codex --version)) accepts system configuration"
  else
    fail "Installed Codex could not load MCP configuration"
  fi

  if codex mcp get res-mcp-eval >/dev/null 2>&1; then
    pass "Installed Codex recognizes shared res-mcp-eval registration"
  else
    fail "Installed Codex cannot resolve shared res-mcp-eval registration"
  fi

  if CODEX_PROBE="$(codex --config 'mcp_oauth_callback_port="not-a-port"' mcp list 2>&1)"; then
    fail "Installed Codex unexpectedly accepted a noninteger MCP OAuth callback port"
  elif [[ "$CODEX_PROBE" == *"mcp_oauth_callback_port"* ]]; then
    pass "Installed Codex validates mcp_oauth_callback_port as a numeric setting"
  else
    fail "Codex callback-port parser probe failed for an unrelated reason"
  fi
fi

section "CODEX API AUTHENTICATION"

CODEX_USERS=0
for CODEX_CONFIG in /home/*/.codex/config.toml; do
  [[ -f "$CODEX_CONFIG" ]] || continue
  CODEX_HOME="$(dirname "$(dirname "$CODEX_CONFIG")")"
  CODEX_USER="$(stat -c %U "$CODEX_HOME")"

  if [[ "$CODEX_USER" == "$ACP_OPERATOR_ACCOUNT" ]]; then
    echo "SKIP  Codex API authentication for appliance operator: $CODEX_USER"
    continue
  fi

  ((CODEX_USERS+=1))

  if grep -Eq '^[[:space:]]*forced_login_method[[:space:]]*=[[:space:]]*"api"[[:space:]]*$' "$CODEX_CONFIG"; then
    pass "Codex API login required: $CODEX_USER"
  else
    fail "Codex API login not required in $CODEX_CONFIG"
  fi

  if [[ -f "$CODEX_HOME/.codex/auth.json" ]]; then
    AUTH_OWNER="$(stat -c %U "$CODEX_HOME/.codex/auth.json")"
    AUTH_MODE="$(stat -c %a "$CODEX_HOME/.codex/auth.json")"
    if [[ "$AUTH_OWNER" == "$CODEX_USER" && "$AUTH_MODE" == "600" ]]; then
      pass "Codex credential cache ownership and mode: $CODEX_USER"
    else
      fail "Codex credential cache must be owned by $CODEX_USER with mode 600"
    fi
  else
    fail "Codex credential cache missing: $CODEX_USER"
  fi

  if LOGIN_STATUS="$(sudo -u "$CODEX_USER" -H codex login status 2>&1)" && [[ "$LOGIN_STATUS" == *"API key"* ]]; then
    pass "Codex using API key: $CODEX_USER"
  else
    fail "Codex API key login unavailable: $CODEX_USER"
  fi
done

if [[ "$CODEX_USERS" -eq 0 ]]; then
  warn "No Codex users provisioned under /home"
fi

section "CLAUDE API AUTHENTICATION"

CLAUDE_USERS=0
for CLAUDE_DIR in /home/*/.claude; do
  [[ -d "$CLAUDE_DIR" ]] || continue
  ((CLAUDE_USERS+=1))
  CLAUDE_USER_HOME="$(dirname "$CLAUDE_DIR")"
  CLAUDE_USER="$(stat -c %U "$CLAUDE_USER_HOME")"

  if [[ "$CLAUDE_USER" == "$ACP_OPERATOR_ACCOUNT" ]]; then
    echo "SKIP  Claude API authentication for appliance operator: $CLAUDE_USER"
    continue
  fi

  if sudo -u "$CLAUDE_USER" -H "$RUNTIME_ROOT/scripts/claude-api-key.sh" --check >/dev/null 2>&1; then
    pass "Claude API key local checks: $CLAUDE_USER"
  else
    fail "Claude API key missing, invalid, or insecure: $CLAUDE_USER; run acp-claude-api-login as that user"
  fi
  if [[ -f "$CLAUDE_DIR/settings.json" ]] &&
    jq -e --arg helper "$RUNTIME_ROOT/scripts/claude-api-key.sh" \
      '.apiKeyHelper == $helper and .forceLoginMethod == "console"' \
      "$CLAUDE_DIR/settings.json" >/dev/null 2>&1; then
    pass "Claude API helper configured: $CLAUDE_USER"
  else
    fail "Claude API helper not configured: $CLAUDE_USER; run acp-claude-api-login as that user"
  fi
done
[[ "$CLAUDE_USERS" -gt 0 ]] || warn "No Claude users provisioned under /home"

section "OPENCLAW SERVICE"

check_service openclaw

check_dir /home/openclaw
check_dir /home/openclaw/.openclaw
check_dir /home/openclaw/.openclaw/workspace
check_file "$OPENCLAW_CONFIG"

if [[ -f "$OPENCLAW_CONFIG" ]]; then
  if jq empty "$OPENCLAW_CONFIG" >/dev/null 2>&1; then
    pass "OpenClaw config is valid JSON"
  else
    fail "OpenClaw config is invalid JSON"
  fi

  MODEL="$(jq -r '.agents.defaults.model.primary // empty' "$OPENCLAW_CONFIG")"

  AUTH_MODE="$(jq -r '.gateway.auth.mode // empty' "$OPENCLAW_CONFIG")"

  if [[ "$AUTH_MODE" == "none" ]]; then
    pass "Gateway auth mode = none"
  else
    warn "Gateway auth mode = ${AUTH_MODE:-unset}"
  fi

  BIND_MODE="$(jq -r '.gateway.bind // empty' "$OPENCLAW_CONFIG")"

  if [[ "$BIND_MODE" == "loopback" ]]; then
    pass "Gateway bind mode = loopback"
  else
    warn "Gateway bind mode = ${BIND_MODE:-unset}"
  fi

  PORT="$(jq -r '.gateway.port // empty' "$OPENCLAW_CONFIG")"

  if [[ "$PORT" == "$EXPECTED_OPENCLAW_PORT" ]]; then
    pass "Gateway port = $EXPECTED_OPENCLAW_PORT"
  else
    warn "Gateway port = ${PORT:-unset}"
  fi

  SEARCH_PROVIDER="$(jq -r '.tools.web.search.provider // empty' "$OPENCLAW_CONFIG")"

  if [[ "$SEARCH_PROVIDER" == "brave" ]]; then
    pass "Brave Search configured"
  else
    warn "Unexpected search provider: ${SEARCH_PROVIDER:-unset}"
  fi

  BEDROCK_ENABLED="$(jq -r '.plugins.entries."amazon-bedrock".enabled // false' "$OPENCLAW_CONFIG")"

  if [[ "$BEDROCK_ENABLED" == "true" ]]; then
    pass "Amazon Bedrock plugin enabled"
  else
    warn "Amazon Bedrock plugin not enabled"
  fi

  BRAVE_ENABLED="$(jq -r '.plugins.entries.brave.enabled // false' "$OPENCLAW_CONFIG")"

  if [[ "$BRAVE_ENABLED" == "true" ]]; then
    pass "Brave plugin enabled"
  else
    warn "Brave plugin not enabled"
  fi
fi

section "AWS"

check_dir /home/openclaw/.aws
check_file /home/openclaw/.aws/config
check_file /home/openclaw/.aws/credentials

section "NETWORK"

if ss -ltn | grep -q ":${EXPECTED_OPENCLAW_PORT} "; then
  pass "OpenClaw listening on port ${EXPECTED_OPENCLAW_PORT}"
else
  fail "OpenClaw not listening on port ${EXPECTED_OPENCLAW_PORT}"
fi

section "SUMMARY"

echo
echo "Pass: ${PASS_COUNT}"
echo "Warn: ${WARN_COUNT}"
echo "Fail: ${FAIL_COUNT}"
echo

if [[ "$FAIL_COUNT" -gt 0 ]]; then
  exit 1
fi

echo "Agent Control Plane verification complete."

