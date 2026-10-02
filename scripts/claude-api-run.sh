#!/usr/bin/env bash
# Shared API-only entry point for ACP Claude launchers.
set +x
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
"${SCRIPT_DIR}/claude-api-key.sh" --check
command -v jq >/dev/null || { echo "ERROR: jq is required." >&2; exit 1; }
# Pin credential/provider settings for this invocation. User model, permissions,
# hooks and project settings remain available. Managed policy still takes precedence.
settings="$(jq -cn --arg helper "${SCRIPT_DIR}/claude-api-key.sh" '{
  apiKeyHelper: $helper,
  forceLoginMethod: "console",
  env: {
    ANTHROPIC_API_KEY: "", ANTHROPIC_AUTH_TOKEN: "", CLAUDE_CODE_OAUTH_TOKEN: "",
    ANTHROPIC_BASE_URL: "https://api.anthropic.com",
    CLAUDE_CODE_USE_BEDROCK: "0", CLAUDE_CODE_USE_VERTEX: "0", CLAUDE_CODE_USE_FOUNDRY: "0"
  }
}')"
# Prevent user-supplied settings from replacing the API policy in these wrappers.
for arg in "$@"; do
  case "$arg" in
    --settings|--settings=*|--setting-sources|--setting-sources=*)
      echo "ERROR: ACP Claude launchers reserve settings flags for API authentication." >&2
      exit 1 ;;
  esac
done
unset ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN CLAUDE_CODE_OAUTH_TOKEN
unset CLAUDE_CODE_USE_BEDROCK CLAUDE_CODE_USE_VERTEX CLAUDE_CODE_USE_FOUNDRY
unset ANTHROPIC_BASE_URL CLAUDE_CONFIG_DIR
exec claude --settings "$settings" "$@"
