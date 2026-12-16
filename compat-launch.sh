#!/bin/bash
# Independent compatibility test using publicly distributed Wine and graphics components.
# No RagnarokMac executable, subscription code, or game binaries are included.
set -euo pipefail
umask 077

MODE="${1:-dxvk3}"
ACTION="${2:-game}"
case "$MODE" in dxvk3|d9vk2) ;; *) printf 'Unknown rendering mode.\n'; exit 1 ;; esac
case "$ACTION" in game|setup) ;; *) printf 'Unknown launch action.\n'; exit 1 ;; esac
if [ "$(uname -s)" != Darwin ]; then
  printf 'This launcher must be opened on the Mac, not on Windows.\n'
  exit 1
fi
if [ "$(/usr/sbin/sysctl -n hw.optional.arm64 2>/dev/null || true)" != 1 ]; then
  printf 'This test requires an Apple silicon Mac.\n'; exit 1
fi
MAC_MAJOR="$(/usr/bin/sw_vers -productVersion | /usr/bin/cut -d. -f1)"
if [ "$MAC_MAJOR" -lt 26 ]; then
  printf 'This graphics combination requires macOS 26 or newer.\n'; exit 1
fi

ROOT="$HOME/Library/Application Support/UaRO-Free-Compat"
mkdir -p "$ROOT/downloads" "$ROOT/logs" "$ROOT/engine" "$ROOT/graphics"
LOCK="$ROOT/launch.lock"
if ! mkdir "$LOCK" 2>/dev/null; then
  OLD_PID="$(cat "$LOCK/pid" 2>/dev/null || true)"
  if [ -n "$OLD_PID" ] && kill -0 "$OLD_PID" 2>/dev/null; then
    printf 'A UaRO test is already running. Open "Stop UaRO test.command" first.\n'
    exit 1
  fi
  rm -f "$LOCK/pid"
  rmdir "$LOCK" 2>/dev/null || { printf 'Close the previous test window first.\n'; exit 1; }
  mkdir "$LOCK"
fi
printf '%s\n' "$$" > "$LOCK/pid"
LOG="$ROOT/logs/test-$(date +%Y%m%d-%H%M%S)-$MODE-$ACTION.log"
GAME_LOG="$ROOT/logs/process-$(date +%Y%m%d-%H%M%S)-$MODE-$ACTION.log"
exec > >(/usr/bin/tee -a "$LOG") 2>&1
finish() {
  RESULT=$?
  trap - EXIT
  if [ -f "$GAME_LOG" ]; then
    printf '\n--- Wine game log ---\n' >> "$LOG"
    cat "$GAME_LOG" >> "$LOG"
  fi
  if [ -d "$HOME/Desktop" ]; then
    cp "$LOG" "$HOME/Desktop/UaRO-free-test.log" 2>/dev/null || true
  fi
  rm -f "$LOCK/pid"
  rmdir "$LOCK" 2>/dev/null || true
  printf '\nLog: %s\n' "$LOG"
  printf 'A copy is saved as UaRO-free-test.log on the Desktop.\n'
  if [ "$RESULT" -ne 0 ]; then
    printf 'The test did not complete successfully. Keep this log for diagnosis.\n'
  fi
  exit "$RESULT"
}
trap finish EXIT

printf 'UaRO performance test - revision 2\n'
printf 'macOS: %s | graphics: %s | action: %s\n' "$(/usr/bin/sw_vers -productVersion)" "$MODE" "$ACTION"
printf 'This creates a separate Wine environment and game copy in:\n%s\n\n' "$ROOT"

SOURCE_GAME=""
for candidate in \
  "$HOME/Library/Application Support/CrossOver/Bottles/UaRO/drive_c/users/crossover/AppData/Local/Programs/UaRO World of Your Dream" \
  "$HOME/Library/Application Support/CrossOver/Bottles/New Bottle/drive_c/UaRO World of Your Dream"; do
  if [ -f "$candidate/uaRO.exe" ]; then SOURCE_GAME="$candidate"; break; fi
done
if [ -z "$SOURCE_GAME" ]; then
  printf 'Could not find uaRO.exe in either of the two known CrossOver locations.\n'
  printf 'No game files have been changed.\n'; exit 1
fi
printf 'Source game: %s\n' "$SOURCE_GAME"

hash_file() { /usr/bin/shasum -a 256 "$1" | /usr/bin/awk '{print $1}'; }
download_checked() {
  URL="$1"; DEST="$2"; EXPECTED="$3"
  if [ -f "$DEST" ] && [ "$(hash_file "$DEST")" = "$EXPECTED" ]; then return; fi
  printf '\nDownloading %s\n' "$(basename "$DEST")"
  /usr/bin/curl --fail --location --retry 2 --connect-timeout 20 --max-time 1800 \
    --proto '=https' --proto-redir '=https' --output "$DEST.part" "$URL"
  if [ "$(hash_file "$DEST.part")" != "$EXPECTED" ]; then
    printf 'Checksum mismatch. Stopped before extracting or running this download.\n'; exit 1
  fi
  mv "$DEST.part" "$DEST"
}

ENGINE_ARCHIVE="$ROOT/downloads/WS12WineSikarugir10.0_8.tar.xz"
GRAPHICS_ARCHIVE="$ROOT/downloads/Template-1.0.24-nostalemac1.tar.xz"
download_checked \
  'https://github.com/Sikarugir-App/Engines/releases/download/v1.0/WS12WineSikarugir10.0_8.tar.xz' \
  "$ENGINE_ARCHIVE" '2a6bcf2a3bf13cddf825599b6bc1e3659cbf71e1282c6d77141a92f6ac8d4c68'
download_checked \
  'https://ragnarokmac-licence.noslauncher.workers.dev/engines/Template-1.0.24-nostalemac1.tar.xz' \
  "$GRAPHICS_ARCHIVE" 'dc7916350aa4db46e2e7d825d9324fb0f15f3dbb3858912fe69e47a0e9cff372'

if [ ! -f "$ROOT/engine/extraction-complete" ]; then
  printf '\nExtracting Wine...\n'
  /usr/bin/tar -xf "$ENGINE_ARCHIVE" -C "$ROOT/engine"
  touch "$ROOT/engine/extraction-complete"
fi
if [ ! -f "$ROOT/graphics/extraction-complete" ]; then
  printf 'Extracting graphics libraries...\n'
  /usr/bin/tar -xf "$GRAPHICS_ARCHIVE" -C "$ROOT/graphics"
  touch "$ROOT/graphics/extraction-complete"
fi
ENGINE="$ROOT/engine/wswine.bundle"
TEMPLATE="$ROOT/graphics/Template-1.0.24.app/Contents"
WINE="$ENGINE/bin/wine"
WOW64_DLL="$ENGINE/lib/wine/x86_64-windows/wow64win.dll"

printf '\nChecking the Wine input-device compatibility patch...\n'
if [ ! -x /usr/bin/perl ]; then
  printf 'The system Perl tool required for this verified Wine patch is missing.\n'; exit 1
fi
case "$(hash_file "$WOW64_DLL")" in
  f59b49553c67ea0b58d4fa7e389b7ed3fcd0a928a13e8bf54336de6e8863262c)
    cp -p "$WOW64_DLL" "$WOW64_DLL.original"
    /usr/bin/perl -e '
      use strict; use warnings;
      my $file = shift;
      open my $fh, "+<", $file or die "open: $!";
      binmode $fh;
      for my $p ([0x9ce8, "\x8b\x16", "\x89\xc2"], [0x9d17, "\x3b\x0e", "\x39\xc1"]) {
        seek($fh, $p->[0], 0) or die "seek: $!";
        read($fh, my $old, 2) == 2 or die "short read";
        $old eq $p->[1] or die "unexpected instructions; stopped";
      }
      for my $p ([0x9ce8, "\x89\xc2"], [0x9d17, "\x39\xc1"]) {
        seek($fh, $p->[0], 0) or die "seek: $!";
        print {$fh} $p->[1] or die "write: $!";
      }
      close $fh or die "close: $!";
    ' "$WOW64_DLL"
    ;;
  291920e0ad24e5ca8a739974b6df39b3aa67997da94cea42d2c6feb72c35efcc) ;;
  *) printf 'Unexpected Wine DLL version. Stopped without patching it.\n'; exit 1 ;;
esac
if [ "$(hash_file "$WOW64_DLL")" != '291920e0ad24e5ca8a739974b6df39b3aa67997da94cea42d2c6feb72c35efcc' ]; then
  printf 'Patched DLL verification failed.\n'; exit 1
fi

case "$MODE" in
  dxvk3) RENDERER="$TEMPLATE/SharedSupport/renderer/dxvk3" ;;
  d9vk2) RENDERER="$TEMPLATE/SharedSupport/renderer/dxvk" ;;
esac
test -f "$RENDERER/wine/i386-windows/d3d9.dll"
test -f "$TEMPLATE/Frameworks/libvulkan_kosmickrisp.dylib"
test -x "$WINE"

# Escape the absolute path for the Vulkan JSON without requiring Python/Xcode.
ICD_LIBRARY="$TEMPLATE/Frameworks/libvulkan_kosmickrisp.dylib"
ICD_ESCAPED="$(printf '%s' "$ICD_LIBRARY" | /usr/bin/sed 's/\\/\\\\/g; s/"/\\"/g')"
printf '{"file_format_version":"1.0.1","ICD":{"library_path":"%s","api_version":"1.4.363"}}\n' \
  "$ICD_ESCAPED" > "$ROOT/kosmickrisp.json"

unset CX_BOTTLE CX_BOTTLE_PATH CX_ROOT WINELOADER WINESERVER WINEDLLPATH WINEDLLPATH_PREPEND
unset WINEDLLPATH_D3DMETAL WINEDLLPATH_CNCD WINEDLLPATH_DXMT DYLD_INSERT_LIBRARIES
export WINEPREFIX="$ROOT/prefix"
export WINEARCH=win64
export DYLD_FALLBACK_LIBRARY_PATH="$TEMPLATE/Frameworks:/usr/lib"
export VK_ICD_FILENAMES="$ROOT/kosmickrisp.json"
export VK_DRIVER_FILES="$ROOT/kosmickrisp.json"
export WINEDLLPATH_D9VK="$RENDERER/wine"
export WINEDLLPATH_DXVK="$RENDERER/wine"
export WINEDLLOVERRIDES='mscoree,mshtml=;d3d9=b'
export WINEESYNC=1 WINEMSYNC=1
export DXVK_LOG_PATH="$ROOT/logs"
export DXVK_LOG_LEVEL=warn
export DXVK_STATE_CACHE_PATH="$ROOT/cache"
mkdir -p "$ROOT/cache"
export WINEDEBUG='-all'
printf 'Wine version: '
"$WINE" --version
if [ ! -f "$WINEPREFIX/system.reg" ]; then
  printf '\nCreating the separate Windows environment...\n'
  "$WINE" wineboot.exe --init
fi

GAME_DIR="$WINEPREFIX/drive_c/UaRO"
if [ ! -d "$GAME_DIR" ]; then
  printf '\nCopying the existing game (this can take a few minutes)...\n'
  if ! /bin/cp -cR "$SOURCE_GAME" "$GAME_DIR"; then
    /usr/bin/ditto "$SOURCE_GAME" "$GAME_DIR"
  fi
else
  printf '\nCopying any updates from the original client; keeping this copy\047s savedata...\n'
  /usr/bin/rsync -a --exclude='/savedata/' --exclude='*.log' "$SOURCE_GAME/" "$GAME_DIR/"
fi
test -f "$GAME_DIR/uaRO.exe"

PROGRAM='C:\UaRO\uaRO.exe'
if [ "$ACTION" = setup ]; then
  SETUP_EXE=""
  for candidate in setup.exe Setup.exe OpenSetup.exe opensetup.exe; do
    if [ -f "$GAME_DIR/$candidate" ]; then SETUP_EXE="$candidate"; break; fi
  done
  if [ -z "$SETUP_EXE" ]; then
    printf 'Could not find the game settings program in the game copy.\n'; exit 1
  fi
  PROGRAM="C:\\UaRO\\$SETUP_EXE"
  printf '\nOpening the settings for this game copy.\n'
  printf 'Choose DirectX 9 in Graphics API, leave Full Screen unchecked, then click OK.\n'
  printf 'After settings closes, open "Start UaRO with FPS.command" to test.\n'
else
  printf '\nStarting UaRO with %s + KosmicKrisp and quiet Wine logging.\n' "$MODE"
  if [ -n "${DXVK_HUD:-}" ]; then
    printf 'The FPS overlay should appear if the game uses DXVK.\n'
    printf 'Please note the FPS number and whether movement is smooth.\n'
  fi
fi
printf 'To stop a stuck test, open "Stop UaRO test.command".\n'
printf 'Please do not start a second UaRO client at the same time.\n'
export WINEDEBUG='-all'
cd "$GAME_DIR"
"$WINE" "$PROGRAM" > "$GAME_LOG" 2>&1 &
GAME_PID=$!
while kill -0 "$GAME_PID" 2>/dev/null; do
  if /usr/bin/grep -q 'rosetta error: invalid gdt selector' "$GAME_LOG" 2>/dev/null; then
    printf '\nThe Rosetta selector crash still occurred in this test.\n'
    "$ENGINE/bin/wineserver" -k || true
    wait "$GAME_PID" || true
    exit 1
  fi
  /bin/sleep 1
done
set +e
wait "$GAME_PID"
GAME_RESULT=$?
set -e
printf '\nUaRO process ended (exit code %s).\n' "$GAME_RESULT"
exit "$GAME_RESULT"
