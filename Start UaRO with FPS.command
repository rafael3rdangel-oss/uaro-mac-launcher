#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
export DXVK_HUD=devinfo,fps,compiler
exec /bin/bash "$HERE/compat-launch.sh" dxvk3
