#!/usr/bin/env bash
# Claude's apiKeyHelper: stdout is reserved for the credential.
set +x
set -euo pipefail
fail() { echo "ERROR: $*" >&2; exit 1; }
[[ "${EUID}" -ne 0 ]] || fail "Run as the Claude user, not root."
key_dir="${HOME}/.claude"
key_file="${key_dir}/acp-api-key"
[[ -d "$key_dir" && ! -L "$key_dir" ]] || fail "Missing or symlinked Claude directory. Run acp-claude-api-login."
[[ -f "$key_file" && ! -L "$key_file" ]] || fail "Missing or symlinked Claude API key. Run acp-claude-api-login."
[[ "$(stat -c %u "$key_dir")" == "$EUID" && "$(stat -c %a "$key_dir")" == 700 ]] || fail "Claude directory must be owned by this user with mode 700."
[[ "$(stat -c %u "$key_file")" == "$EUID" && "$(stat -c %a "$key_file")" == 600 ]] || fail "Claude API key must be owned by this user with mode 600."
IFS= read -r api_key < "$key_file" || fail "Cannot read Claude API key."
[[ "$api_key" == sk-ant-* && "$api_key" != *[[:space:]]* && "$(wc -c < "$key_file")" -eq $((${#api_key} + 1)) ]] || fail "Invalid Claude API key file. Run acp-claude-api-login."
case "${1:-}" in
  --check) ;; # Local checks only: never print the key or make a paid request.
  '') printf '%s' "$api_key" ;;
  *) fail "Unsupported argument." ;;
esac
unset api_key
