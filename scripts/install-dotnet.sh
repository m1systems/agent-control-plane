#!/usr/bin/env bash
set -euo pipefail

sudo apt-get update
sudo apt-get install -y software-properties-common

sudo add-apt-repository -y ppa:dotnet/backports
sudo apt-get update

sudo apt-get install -y dotnet-sdk-8.0

dotnet --info