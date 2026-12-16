#!/bin/bash
set -euo pipefail
ROOT="$HOME/Library/Application Support/UaRO-Free-Compat"
export WINEPREFIX="$ROOT/prefix"
export DYLD_FALLBACK_LIBRARY_PATH="$ROOT/graphics/Template-1.0.24.app/Contents/Frameworks:/usr/lib"
if [ -x "$ROOT/engine/wswine.bundle/bin/wineserver" ]; then
  "$ROOT/engine/wswine.bundle/bin/wineserver" -k
  printf '\nStopped only the UaRO test environment.\n'
else
  printf '\nThe UaRO test environment has not been installed yet.\n'
fi
