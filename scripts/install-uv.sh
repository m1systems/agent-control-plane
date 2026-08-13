#!/usr/bin/env bash
set -euo pipefail

UV_INSTALL_DIR="${UV_INSTALL_DIR:-/usr/local/bin}"
UV_VERSION="${UV_VERSION:-}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: This script must be run as root. Use sudo." >&2
  exit 1
fi

if [[ -n "${UV_VERSION}" ]]; then
  INSTALLER_URL="https://astral.sh/uv/${UV_VERSION}/install.sh"
  echo "Installing uv ${UV_VERSION} to ${UV_INSTALL_DIR}..."
else
  INSTALLER_URL="https://astral.sh/uv/install.sh"
  echo "Installing latest uv to ${UV_INSTALL_DIR}..."
fi

curl -LsSf "${INSTALLER_URL}" \
  | env UV_UNMANAGED_INSTALL="${UV_INSTALL_DIR}" sh

echo
echo "Verifying uv installation..."

UV_PATH="$(command -v uv || true)"
UVX_PATH="$(command -v uvx || true)"

echo "uv:  ${UV_PATH}"
echo "uvx: ${UVX_PATH}"

if [[ "${UV_PATH}" != "${UV_INSTALL_DIR}/uv" ]]; then
  echo "ERROR: uv must resolve to ${UV_INSTALL_DIR}/uv" >&2
  exit 1
fi

if [[ "${UVX_PATH}" != "${UV_INSTALL_DIR}/uvx" ]]; then
  echo "ERROR: uvx must resolve to ${UV_INSTALL_DIR}/uvx" >&2
  exit 1
fi

uv --version

echo
echo "uv installation complete."
