#!/usr/bin/env bash
# build-windows-wsl.sh - build the Windows package from a Windows host by
# running scripts/windows/build-windows.sh inside WSL.
#
# Why: on a Windows host with Smart App Control (or another application-control
# policy) enabled, the build's freshly compiled, unsigned Nim patch binaries are
# blocked when the absorption probe runs them (WinError 4551), and Smart App
# Control has no per-app exception. The build itself is a Linux build (CI runs
# it on ubuntu-24.04), so run it in WSL instead of the host; nothing about the
# host's security policy changes.
#
# Usage (from Git Bash on Windows):
#   scripts/windows/build-windows-wsl.sh [--arch x64|arm64] [--version X.Y.Z]
#                                        [--nupkg FILE --sha1 HEX]
#   Windows paths given to --nupkg are converted for WSL; the zip (and, when
#   Inno Setup is installed on the host, the setup.exe) always lands in the
#   repo's dist/.
#   Environment: WSL_DISTRO (default Ubuntu), WSL_USER (default root; run
#   scripts/windows/wsl-setup.sh as that user once), SKIP_INSTALLER=1.
#
# One-time setup inside the distro:
#   wsl.exe -d Ubuntu -u root -- bash /mnt/<drive>/.../scripts/windows/wsl-setup.sh
set -euo pipefail

DISTRO="${WSL_DISTRO:-Ubuntu}"
WSLUSER="${WSL_USER:-root}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"
REPO_WIN="$(cd "$REPO" && pwd -W 2>/dev/null || printf '%s' "$REPO")"
command -v wsl.exe >/dev/null 2>&1 || { echo "[wsl-build] wsl.exe not found" >&2; exit 1; }
REPO_WSL="$(MSYS_NO_PATHCONV=1 wsl.exe -d "$DISTRO" -u "$WSLUSER" -- wslpath -a "$REPO_WIN" | tr -d '\r')"
[ -n "$REPO_WSL" ] || { echo "[wsl-build] cannot resolve $REPO_WIN inside WSL ($DISTRO)" >&2; exit 1; }

# Windows drive paths in the arguments (--nupkg C:\... or C:/...) become WSL paths.
args=()
prev=""
for a in "$@"; do
  case "$prev" in
    --nupkg|--out)
      if [[ "$a" =~ ^[A-Za-z]:[\\/] ]]; then
        a="$(MSYS_NO_PATHCONV=1 wsl.exe -d "$DISTRO" -u "$WSLUSER" -- wslpath -a -u "$a" | tr -d '\r')"
      fi
      ;;
  esac
  args+=("$a")
  prev="$a"
done

# The inner script goes over stdin (a CRLF checkout of it cannot break it);
# arguments go on the wsl.exe command line (paths arrive intact with
# MSYS_NO_PATHCONV=1).
tr -d '\r' < "$SCRIPT_DIR/wsl-build-inner.sh" | \
  MSYS_NO_PATHCONV=1 wsl.exe -d "$DISTRO" -u "$WSLUSER" -- bash -s -- "$REPO_WSL" "${args[@]}"

# The Inno Setup installer is a Windows program: compile it on the host from
# the zip the WSL build produced, when ISCC is installed.
if [ "${SKIP_INSTALLER:-0}" != "1" ]; then
  DIST_WIN="$(cd "$REPO/dist" && pwd -W 2>/dev/null || printf '%s' "$REPO/dist")"
  PS1_WIN="$(cd "$SCRIPT_DIR" && pwd -W 2>/dev/null || printf '%s' "$SCRIPT_DIR")/build-installer.ps1"
  if powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PS1_WIN" -Dist "$DIST_WIN"; then
    :
  else
    echo "[wsl-build] installer not built (Inno Setup / ISCC missing on the host, or ISCC failed)" >&2
  fi
fi
