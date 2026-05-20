#!/usr/bin/env bash
set -euo pipefail

NODE_MAJOR="${NODE_MAJOR:-22}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: This script must be run as root. Use sudo." >&2
  exit 1
fi

echo "Installing Node.js ${NODE_MAJOR}.x via NodeSource..."

apt-get update
apt-get install -y ca-certificates curl gnupg

mkdir -p /etc/apt/keyrings

curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
  | gpg --dearmor --yes -o /etc/apt/keyrings/nodesource.gpg

echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_${NODE_MAJOR}.x nodistro main" \
  > /etc/apt/sources.list.d/nodesource.list

apt-get update
apt-get install -y nodejs

echo
echo "Verifying runtime..."

NODE_PATH="$(command -v node || true)"
NPM_PATH="$(command -v npm || true)"
NPM_PREFIX="$(npm config get prefix || true)"

echo "node: ${NODE_PATH}"
echo "npm:  ${NPM_PATH}"
echo "node version: $(node -v)"
echo "npm version:  $(npm -v)"
echo "npm prefix:   ${NPM_PREFIX}"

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

echo
echo "Node.js runtime installation complete."