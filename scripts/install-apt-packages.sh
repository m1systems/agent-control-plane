#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PACKAGE_FILE="${REPO_ROOT}/config/apt-packages.txt"

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: This script must be run as root. Use sudo." >&2
  exit 1
fi

if [[ ! -f "${PACKAGE_FILE}" ]]; then
  echo "ERROR: Package file not found: ${PACKAGE_FILE}" >&2
  exit 1
fi

mapfile -t PACKAGES < <(
  grep -Ev '^\s*($|#)' "${PACKAGE_FILE}" | sed 's/#.*//' | xargs -n1
)

if [[ "${#PACKAGES[@]}" -eq 0 ]]; then
  echo "No packages defined in ${PACKAGE_FILE}."
  exit 0
fi

echo "Updating apt package index..."
apt-get update

echo "Installing baseline packages..."
apt-get install -y "${PACKAGES[@]}"

echo
echo "Installed/verified packages:"
printf '  - %s\n' "${PACKAGES[@]}"

echo
echo "APT package installation complete."