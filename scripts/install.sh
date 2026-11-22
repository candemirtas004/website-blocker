#!/bin/zsh
# Builds the blocker and installs it as a boot-time service (asks for your password once).
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
sudo .build/release/blocker install
