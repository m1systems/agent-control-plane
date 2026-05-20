#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: This script must be run as root. Use sudo." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PACKAGE_FILE="${REPO_ROOT}/config/npm-global-packages.txt"

if [[ ! -f "${PACKAGE_FILE}" ]]; then
  echo "ERROR: Package file not found: ${PACKAGE_FILE}" >&2
  exit 1
fi

NODE_PATH="$(command -v node || true)"
NPM_PATH="$(command -v npm || true)"
NPM_PREFIX="$(npm config get prefix || true)"

if [[ "${NODE_PATH}" != "/usr/bin/node" ]]; then
  echo "ERROR: node must resolve to /usr/bin/node" >&2
  exit 1
fi

if [[ "${NPM_PATH}" != "/usr/bin/npm" ]]; then
  echo "ERROR: npm must resolve to /usr/bin/npm" >&2
  exit 1
fi

if [[ "${NPM_PREFIX}" != "/usr" ]]; then
  echo "ERROR: npm prefix must be /usr" >&2
  exit 1
fi

mapfile -t PACKAGES < <(
  grep -Ev '^\s*($|#)' "${PACKAGE_FILE}" | sed 's/#.*//' | xargs -n1
)

if [[ "${#PACKAGES[@]}" -eq 0 ]]; then
  echo "No npm global packages defined in ${PACKAGE_FILE}."
  exit 0
fi

echo "Installing global npm packages..."
printf '  - %s\n' "${PACKAGES[@]}"

npm install -g "${PACKAGES[@]}"

echo
echo "Verifying installed CLIs..."

for cmd in openclaw codex claude; do
  if command -v "${cmd}" >/dev/null 2>&1; then
    echo "${cmd}: $(command -v "${cmd}")"
    "${cmd}" --version || true
  else
    echo "ERROR: ${cmd} was not found after installation." >&2
    exit 1
  fi
done

echo
echo "Global agent CLI installation complete."