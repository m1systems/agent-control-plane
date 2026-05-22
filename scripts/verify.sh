#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="/opt/res-ai-control-plane"

OPENCLAW_CONFIG="/home/openclaw/.openclaw/openclaw.json"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASS_COUNT=0
WARN_COUNT=0
FAIL_COUNT=0

pass() {
  echo -e "${GREEN}PASS${NC}  $*"
  ((PASS_COUNT++))
}

warn() {
  echo -e "${YELLOW}WARN${NC}  $*"
  ((WARN_COUNT++))
}

fail() {
  echo -e "${RED}FAIL${NC}  $*"
  ((FAIL_COUNT++))
}

section() {
  echo
  echo "=================================================="
  echo "$*"
  echo "=================================================="
}

normalize_permissions() {
  chmod +x "${REPO_ROOT}/scripts/"*.sh 2>/dev/null || true
  chmod +x "${REPO_ROOT}/commands/"* 2>/dev/null || true
}

check_command() {
  local cmd="$1"

  if command -v "$cmd" >/dev/null 2>&1; then
    pass "Command exists: $cmd"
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

check_dir() {
  local dir="$1"

  if [[ -d "$dir" ]]; then
    pass "Directory exists: $dir"
  else
    fail "Missing directory: $dir"
  fi
}

section "REPO"

if [[ -d "$REPO_ROOT/.git" ]]; then
  pass "Git repository present"
else
  fail "Git repository missing"
fi

normalize_permissions

section "RUNTIME"

check_command git
check_command jq
check_command node
check_command npm
check_command openclaw
check_command codex
check_command claude
check_command ffmpeg

section "ACP COMMANDS"

check_command acp-configure-openclaw
check_command acp-provision-user
check_command acp-grant-agent-repo-access
check_command acp-verify

section "OPENCLAW"

check_service openclaw

check_dir /home/openclaw
check_dir /home/openclaw/.openclaw

check_file "$OPENCLAW_CONFIG"

if [[ -f "$OPENCLAW_CONFIG" ]]; then

  MODEL="$(jq -r '.agents.defaults.model.primary // empty' "$OPENCLAW_CONFIG")"

  if [[ "$MODEL" == "amazon-bedrock/eu.anthropic.claude-sonnet-4-6" ]]; then
    pass "OpenClaw Bedrock model configured"
  else
    warn "Unexpected OpenClaw model: ${MODEL:-unset}"
  fi

  AUTH_MODE="$(jq -r '.gateway.auth.mode // empty' "$OPENCLAW_CONFIG")"

  if [[ "$AUTH_MODE" == "none" ]]; then
    pass "Gateway auth mode = none"
  else
    warn "Gateway auth mode = ${AUTH_MODE:-unset}"
  fi

  SEARCH_PROVIDER="$(jq -r '.tools.web.search.provider // empty' "$OPENCLAW_CONFIG")"

  if [[ "$SEARCH_PROVIDER" == "brave" ]]; then
    pass "Brave Search configured"
  else
    warn "Unexpected search provider: ${SEARCH_PROVIDER:-unset}"
  fi
fi

section "AWS"

check_dir /home/openclaw/.aws
check_file /home/openclaw/.aws/config
check_file /home/openclaw/.aws/credentials

section "NETWORK"

if ss -ltn | grep -q ':18789 '; then
  pass "OpenClaw listening on port 18789"
else
  fail "OpenClaw not listening on port 18789"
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

echo "AI Control Plane verification complete."