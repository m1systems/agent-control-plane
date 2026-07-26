#!/usr/bin/env bash
set -euo pipefail

readonly DOTNET_SDK_VERSIONS=(
  "8.0"
  "9.0"
  "10.0"
)

log() {
  printf '[%s] %s\n' "$(date +'%H:%M:%S')" "$*"
}

fail() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

command -v apt-get >/dev/null 2>&1 \
  || fail "This script requires an Ubuntu/Debian system with apt-get."

command -v sudo >/dev/null 2>&1 \
  || fail "sudo is required to install system packages."

log "Installing repository prerequisites..."
sudo apt-get update
sudo apt-get install -y software-properties-common

log "Enabling the Ubuntu .NET backports repository..."
sudo add-apt-repository -y ppa:dotnet/backports
sudo apt-get update

sdk_packages=()
for version in "${DOTNET_SDK_VERSIONS[@]}"; do
  sdk_packages+=("dotnet-sdk-${version}")
done

log "Installing .NET SDKs: ${DOTNET_SDK_VERSIONS[*]}"
sudo apt-get install -y "${sdk_packages[@]}"

command -v dotnet >/dev/null 2>&1 \
  || fail "The dotnet command was not found after installation."

installed_sdks="$(dotnet --list-sdks)"

for version in "${DOTNET_SDK_VERSIONS[@]}"; do
  if ! grep -Eq "^${version//./\.}\." <<<"$installed_sdks"; then
    fail ".NET SDK ${version} was requested but was not found after installation."
  fi
done

log "Installed .NET SDKs:"
printf '%s\n' "$installed_sdks"

echo
log ".NET installation details:"
dotnet --info