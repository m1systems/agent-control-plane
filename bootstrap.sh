#!/usr/bin/env bash
set -euo pipefail

echo
echo "RES AI Control Plane Bootstrap"
echo

echo "Normalizing executable permissions..."
chmod +x scripts/*.sh
chmod +x commands/* 2>/dev/null || true

echo
echo "Installing apt packages..."
./scripts/install-apt-packages.sh

echo
echo "Installing runtime..."
./scripts/install-runtime.sh

echo
echo "Installing agent CLIs..."
./scripts/install-agent-clis.sh

echo
echo "Installing appliance commands..."
./scripts/install-commands.sh

echo
echo "Bootstrap complete."
echo
echo "Next steps:"
echo "  sudo acp-configure-openclaw"
echo "  sudo acp-provision-user"