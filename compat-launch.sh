#!/bin/bash
# Unofficial Ragnarok Online launcher for Apple silicon Macs.
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
HERE="$(cd "$(dirname "$0")" && pwd -P)"
. "$HERE/client.sh"

MODE="${1:-dxvk3}"
ACTION="${2:-game}"
case "$MODE" in dxvk3|d9vk2) ;; *) ro_error "Unknown graphics mode. Use dxvk3 or d9vk2." ;; esac
case "$ACTION" in game|setup|choose|check|stop) ;; *) ro_error "Expected game, setup, choose, check or stop." ;; esac
if [ "$#" -gt 3 ]; then ro_error "Quote paths with spaces."; fi
if [ "$(uname -s)" != Darwin ]; then ro_error "Open this on macOS."; fi
if [ "$(/usr/sbin/sysctl -n hw.optional.arm64 2>/dev/null || true)" != 1 ]; then
  ro_error "This test requires an Apple silicon Mac."
fi
MAC_MAJOR="$(/usr/bin/sw_vers -productVersion | /usr/bin/cut -d. -f1)"
if [ "$MAC_MAJOR" -lt 26 ]; then ro_error "This graphics configuration requires macOS 26 or newer."; fi
ROOT="$HOME/Library/Application Support/Ragnarok Online Launcher"
mkdir -p "$ROOT"
ROOT="$(cd "$ROOT" && pwd -P)"
LOCK="$ROOT/launch.lock"

if [ "$ACTION" = stop ]; then
  if [ ! -f "$LOCK/profile" ] || [ ! -f "$LOCK/pid" ]; then
    printf 'No active launcher session.\n'
    exit 0
  fi
  IFS= read -r active < "$LOCK/profile"
  IFS= read -r pid < "$LOCK/pid"
  if [[ ! "$active" =~ ^[0-9a-f]{64}$ || ! "$pid" =~ ^[1-9][0-9]*$ ]] || ! kill -0 "$pid" 2>/dev/null; then
    ro_error "No live launcher session found."
  fi
  export WINEPREFIX="$ROOT/clients/$active/prefix"
  export DYLD_FALLBACK_LIBRARY_PATH="$ROOT/graphics/Template-1.0.24.app/Contents/Frameworks:/usr/lib"
  if [ -f "$WINEPREFIX/system.reg" ] && [ -x "$ROOT/engine/wswine.bundle/bin/wineserver" ]; then
    "$ROOT/engine/wswine.bundle/bin/wineserver" -k
    printf 'Stopped Wine for the active launcher profile.\n'
  else
    ro_error "Wine is not ready yet."
  fi
  exit 0
fi

if [ "$ACTION" = choose ]; then
  ro_choose_client
  printf 'Saved client: %s\nOpen Start Ragnarok.command when ready.\n' "$CLIENT_PATH"
  exit 0
elif [ "$#" -eq 3 ]; then
  ro_resolve_client "$3"
elif [ -f "$ROOT/selected-client.txt" ]; then
  ro_load_choice
elif [ "$ACTION" = check ]; then
  ro_error "No client selected. First open Choose Ragnarok Client.command."
else
  ro_choose_client
  printf 'Saved client: %s\nOpen Check Ragnarok Client.command to review the paths, or repeat the launch to continue.\n' "$CLIENT_PATH"
  exit 0
fi
printf 'Selected game: %s\nFolder to copy: %s\nLocal profile: %s\n' "$CLIENT_PATH" "$SOURCE_GAME" "$PROFILE"
if [ "$ACTION" = check ]; then
  printf 'Path check passed. No download or game launch attempted. Compatibility remains untested.\n'
  exit 0
fi

# Only one launch can modify the shared engine and graphics cache at a time.
if ! mkdir "$LOCK" 2>/dev/null; then
  old_pid="$(cat "$LOCK/pid" 2>/dev/null || true)"
  if [[ ! "$old_pid" =~ ^[1-9][0-9]*$ ]] || kill -0 "$old_pid" 2>/dev/null; then
    ro_error "Another launch may be active. Wait for it to finish or use Stop Ragnarok.command."
  fi
  rm -f "$LOCK/pid" "$LOCK/profile"
  rmdir "$LOCK"
  mkdir "$LOCK"
fi
cleanup() {
  result=$?
  trap - EXIT
  rm -f "$LOCK/pid" "$LOCK/profile"
  rmdir "$LOCK" 2>/dev/null || true
  if [ -n "${LOG:-}" ]; then printf '\nLocal log: %s\n' "$LOG"; fi
  exit "$result"
}
trap cleanup EXIT
printf '%s\n' "$$" > "$LOCK/pid"
mkdir -p "$ROOT/downloads" "$ROOT/engine" "$ROOT/graphics" "$PROFILE/logs"
LOG="$PROFILE/logs/$(date +%Y%m%d-%H%M%S)-$MODE-$ACTION.log"
exec > >(/usr/bin/tee -a "$LOG") 2>&1
printf 'Ragnarok Online • macOS %s • %s • %s\n' "$MAC_MAJOR" "$MODE" "$ACTION"

. "$HERE/runtime.sh"
printf 'Wine version: '
"$WINE" --version
if [ ! -f "$WINEPREFIX/system.reg" ]; then
  printf 'Creating the separate Wine environment.\n'
  "$WINE" wineboot.exe --init
fi
ro_sync_client
PROGRAM="$CLIENT_NAME"
if [ "$ACTION" = setup ]; then
  PROGRAM="$(ro_find_setup)"
fi
printf '%s\n' "$PROFILE_ID" > "$LOCK/profile"
printf 'Starting %s. Keep this window open until the program exits.\n' "$PROGRAM"
cd "$GAME_DIR"
"$WINE" "C:\\Ragnarok\\$PROGRAM"
