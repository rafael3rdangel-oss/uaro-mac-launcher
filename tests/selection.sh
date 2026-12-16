#!/bin/bash
# Test only the picker logic with empty temporary files. No game, GUI or network is needed.
set -euo pipefail
cd "$(dirname "$0")/.."
. ./client.sh
if ! command -v shasum >/dev/null 2>&1; then
  command -v node >/dev/null || { echo "Tests require shasum or Node.js"; exit 1; }
  shasum() { node -e 'const fs=require("fs"),crypto=require("crypto"); console.log(crypto.createHash("sha256").update(fs.readFileSync(0)).digest("hex")+"  -")'; }
fi

tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
HOME="$(cd "$tmp" && pwd -P)"
ROOT="$HOME/Library/Application Support/Ragnarok Online Launcher"
mkdir -p "$ROOT" "$HOME/One Client" "$HOME/Two" "$HOME/Downloads"
one="$HOME/One Client/Play & Test.EXE"
two="$HOME/Two/Play & Test.EXE"
special="$HOME/Two/"'$(echo unsafe).exe'
touch "$one" "$two" "$special" "$HOME/Downloads/test.exe" "$ROOT/test.exe"

ro_select_file() { printf '%s\n' "$choice"; }
ro_confirm_file() { printf '%s\n' "$answer"; }
choice="$one"; answer=yes; ro_choose_client
first="$PROFILE"
[ "$CLIENT_PATH" = "$one" ] && [ ! -e "$PROFILE" ] || exit 1
choice="$two"; answer=no; (ro_choose_client)
ro_load_choice
[ "$CLIENT_PATH" = "$one" ]
choice=""; (ro_choose_client)
ro_load_choice
[ "$CLIENT_PATH" = "$one" ]
choice="$two"; answer=yes; ro_choose_client
[ "$PROFILE" != "$first" ]
ro_load_choice
[ "$CLIENT_PATH" = "$two" ]
ro_resolve_client "$one"
[ "$PROFILE" = "$first" ]
mkdir -p "$GAME_DIR"
if ro_find_setup 2>/dev/null; then exit 1; fi
touch "$GAME_DIR/OpenSetup.exe"
[ "$(ro_find_setup)" = OpenSetup.exe ]
ro_resolve_client "$special"
ro_save_choice
ro_load_choice
[ "$CLIENT_PATH" = "$special" ]
for bad in "$ROOT/test.exe" "$HOME/Downloads/test.exe" "$HOME/no.exe" "relative.exe" "$one.txt" "$one"$'\n'; do
  if ro_resolve_client "$bad" 2>/dev/null; then echo "Unexpected acceptance of $bad"; exit 1; fi
done
rm "$special"
if ro_load_choice 2>/dev/null; then echo "Unexpected acceptance of a missing client"; exit 1; fi
echo 'PASS: choosing, cancelling, switching, restoring, finding setup, and rejecting invalid paths.'
