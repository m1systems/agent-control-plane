#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: Run with sudo." >&2
  exit 1
fi

REPO_ROOT="/opt/res-ai-control-plane"
COMMANDS_DIR="${REPO_ROOT}/commands"
TARGET_DIR="/usr/local/bin"

echo "Installing ACP commands..."

find "${COMMANDS_DIR}" -type f -exec chmod 755 {} \;

for cmd in "${COMMANDS_DIR}"/*; do
  [[ -f "$cmd" ]] || continue

  name="$(basename "$cmd")"
  target="${TARGET_DIR}/${name}"

  ln -sfn "$cmd" "$target"

  echo "  ${name}"
done

echo
echo "ACP command installation complete."