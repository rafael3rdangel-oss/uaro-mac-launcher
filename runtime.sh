#!/bin/bash
# Sourced only for a launch or settings request. All paths are set by compat-launch.sh.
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
export WINEPREFIX="$PROFILE/prefix"
export WINEARCH=win64
export DYLD_FALLBACK_LIBRARY_PATH="$TEMPLATE/Frameworks:/usr/lib"
export VK_ICD_FILENAMES="$ROOT/kosmickrisp.json"
export VK_DRIVER_FILES="$ROOT/kosmickrisp.json"
export WINEDLLPATH_D9VK="$RENDERER/wine"
export WINEDLLPATH_DXVK="$RENDERER/wine"
export WINEDLLOVERRIDES='mscoree,mshtml=;d3d9=b'
export WINEESYNC=1 WINEMSYNC=1
export DXVK_LOG_PATH="$PROFILE/logs"
export DXVK_LOG_LEVEL=warn
export DXVK_STATE_CACHE_PATH="$PROFILE/cache"
mkdir -p "$PROFILE/cache"
export WINEDEBUG='-all'
