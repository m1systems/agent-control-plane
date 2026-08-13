#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="/opt/res-ai-control-plane"
ACP_SYNC_SOURCE="${REPO_ROOT}/support/acp-sync"
ACP_SYNC_TARGET="/usr/local/sbin/acp-sync"

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: bootstrap.sh must be run with sudo." >&2
  exit 1
fi

cd "${REPO_ROOT}"

echo
echo "RES Agent Control Plane Bootstrap"
echo

if [[ ! -f "${ACP_SYNC_SOURCE}" ]]; then
  echo "ERROR: Missing ${ACP_SYNC_SOURCE}" >&2
  exit 1
fi

echo "Running initial package/runtime installation..."
bash ./scripts/install-apt-packages.sh
bash ./scripts/install-dotnet.sh
bash ./scripts/install-runtime.sh
bash ./scripts/install-uv.sh
bash ./scripts/install-agent-clis.sh

echo
echo "Installing acp-sync..."
install -o root -g root -m 0755 "${ACP_SYNC_SOURCE}" "${ACP_SYNC_TARGET}"

echo
echo "Syncing ACP runtime tooling..."
"${ACP_SYNC_TARGET}"

echo
echo "Bootstrap complete."
echo
echo "Next steps:"
echo "  sudo acp-configure-openclaw"
echo "  sudo acp-provision-user"
echo
echo "After future pulls:"
echo "  cd /opt/res-ai-control-plane"
echo "  git pull"
echo "  sudo acp-sync"