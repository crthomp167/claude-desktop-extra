#!/usr/bin/env bash
# wsl-build-inner.sh - the WSL side of scripts/windows/build-windows-wsl.sh.
# Fed to `bash -s -- wsl-build <repo-wsl-path> <build-windows.sh args...>` on
# stdin (so a CRLF checkout of this file cannot break it) by the wrapper.
# Makes an LF copy of the repo working tree, runs scripts/windows/build-windows.sh
# there, and copies the result into the repo's dist/.
set -euo pipefail
REPO="$1"; shift
export PATH="$HOME/tools/node-v24.22.2-linux-x64/bin:$HOME/tools/nim-2.2.4/bin:$HOME/.nimble/bin:$PATH"
if ! command -v node >/dev/null 2>&1 || ! command -v nim >/dev/null 2>&1; then
  echo "[wsl-build] toolchain missing in WSL ($HOME): run scripts/windows/wsl-setup.sh as this user first" >&2
  exit 2
fi
git config --global --add safe.directory "$REPO" 2>/dev/null || true
SRC="$(mktemp -d /tmp/cdb-src.XXXXXX)"
TMP_INDEX="$(mktemp /tmp/cdb-idx.XXXXXX)"
trap 'rm -rf "$SRC"; rm -f "$TMP_INDEX"' EXIT
cp "$(git -C "$REPO" rev-parse --absolute-git-dir)/index" "$TMP_INDEX"
GIT_INDEX_FILE="$TMP_INDEX" git -C "$REPO" -c core.autocrlf=true add -A
GIT_INDEX_FILE="$TMP_INDEX" git -C "$REPO" -c core.autocrlf=false -c core.eol=lf checkout-index -a -f --prefix="$SRC/"
git -C "$SRC" init -q
git -C "$SRC" config core.autocrlf false
git -C "$SRC" add -A
git -C "$SRC" -c user.name=wsl -c user.email=wsl@localhost commit -qm "LF working tree"
cd "$SRC"
bash scripts/windows/build-windows.sh "$@"
mkdir -p "$REPO/dist"
cp -f "$SRC"/dist/* "$REPO/dist/" 2>/dev/null || true
