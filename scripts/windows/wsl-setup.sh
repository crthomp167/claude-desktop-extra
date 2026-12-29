#!/usr/bin/env bash
# wsl-setup.sh - one-time toolchain setup inside the WSL distro used by
# scripts/windows/build-windows-wsl.sh (run it inside WSL):
#
#   wsl.exe -d Ubuntu -u root -- bash /mnt/f/.../scripts/windows/wsl-setup.sh
#
# Installs what build-windows.sh needs on Linux: make, gcc + libc headers,
# unzip, zip, Node 24, Nim 2.2.4, @electron/asar 3.4.1 and the regex nimble
# package, all under ~/tools and ~/.nimble. Idempotent.
set -euo pipefail

SUDO=""
if [ "$(id -u)" != "0" ]; then SUDO="sudo"; fi
$SUDO apt-get update -qq
$SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
  make gcc libc6-dev unzip zip xz-utils ca-certificates git >/dev/null

NODE_VERSION="${NODE_VERSION:-24.22.2}"
NIM_VERSION="${NIM_VERSION:-2.2.4}"
T="$HOME/tools"
mkdir -p "$T"
cd "$T"
if [ ! -d "$T/node-v${NODE_VERSION}-linux-x64" ]; then
  curl -fsSL "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz" | tar -xJ -C "$T"
fi
if [ ! -d "$T/nim-${NIM_VERSION}" ]; then
  curl -fsSL "https://nim-lang.org/download/nim-${NIM_VERSION}-linux_x64.tar.xz" | tar -xJ -C "$T"
fi
export PATH="$T/node-v${NODE_VERSION}-linux-x64/bin:$T/nim-${NIM_VERSION}/bin:$HOME/.nimble/bin:$PATH"
node --version
nim --version | head -1
npm install -g "@electron/asar@3.4.1" >/dev/null 2>&1
if ! nimble path regex >/dev/null 2>&1; then
  nimble install -y regex 2>&1 | tail -3 || {
    echo "nimble install failed; installing regex and unicodedb from source"
    rm -rf "$T/nim-regex" "$T/nim-unicodedb"
    git clone --depth 1 -q https://github.com/nitely/nim-regex "$T/nim-regex"
    git clone --depth 1 -q https://github.com/nitely/nim-unicodedb "$T/nim-unicodedb"
    mkdir -p "$HOME/.nimble/pkgs2/regex-0.27.0" "$HOME/.nimble/pkgs2/unicodedb-0.14.1"
    cp -r "$T/nim-regex/src/." "$HOME/.nimble/pkgs2/regex-0.27.0/"
    cp "$T/nim-regex/regex.nimble" "$HOME/.nimble/pkgs2/regex-0.27.0/"
    cp -r "$T/nim-unicodedb/src/." "$HOME/.nimble/pkgs2/unicodedb-0.14.1/"
    cp "$T/nim-unicodedb/unicodedb.nimble" "$HOME/.nimble/pkgs2/unicodedb-0.14.1/"
  }
fi
echo "wsl-setup: done (tools in $T, nimble in $HOME/.nimble)"
