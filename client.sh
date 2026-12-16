#!/bin/bash
# Client selection and profile handling. Sourced by compat-launch.sh.
# Only plain text paths are saved. They are never evaluated as shell code.
ro_error() { printf 'Ragnarok launcher: %s\n' "$*" >&2; return 1; }

ro_select_file() {
  /usr/bin/osascript <<'APPLESCRIPT'
try
    set gameFile to choose file with prompt "Select your Ragnarok game .exe inside its own game folder. The launcher copies the entire folder. Do not select a patcher or installer."
    return POSIX path of gameFile
on error number -128
    return ""
end try
APPLESCRIPT
}

ro_confirm_file() {
  /usr/bin/osascript - "$CLIENT_PATH" "$SOURCE_GAME" <<'APPLESCRIPT'
on run argv
    set msg to "Selected game:" & return & (item 1 of argv) & return & return & "The launcher copies the entire folder below into a separate Wine environment. Select only a dedicated game folder." & return & return & (item 2 of argv) & return & return & "This step only remembers your choice. Starting the game or settings downloads about 188 MB and runs third-party software."
    try
        display dialog msg with title "Ragnarok Online • Community launcher" buttons {"Cancel", "Remember client"} default button "Remember client" cancel button "Cancel"
        return "yes"
    on error number -128
        return "no"
    end try
end run
APPLESCRIPT
}

ro_resolve_client() {
  local chosen="$1" parent home_dir key
  case "$chosen" in
    *$'\n'*|*$'\r'*) ro_error "A path cannot contain a line break."; return 1 ;;
    /*.[eE][xX][eE]) ;;
    *) ro_error "Select the full path to a Windows game .exe."; return 1 ;;
  esac
  if [ ! -f "$chosen" ] || [ -L "$chosen" ]; then
    ro_error "Game file missing or linked. Use Choose Ragnarok Client.command to select the original file."
    return 1
  fi
  CLIENT_NAME="${chosen##*/}"
  case "$CLIENT_NAME" in
    *\\*|*:*|*'?'*|*'*'*|*'<'*|*'>'*|*'|'*|*'"'*) ro_error "Invalid Windows filename."; return 1 ;;
  esac
  parent="${chosen%/*}"
  SOURCE_GAME="$(cd -P -- "${parent:-/}" && pwd -P)" || return 1
  home_dir="$(cd -P -- "$HOME" && pwd -P)" || return 1
  case "$SOURCE_GAME" in
    /|/Applications|/Users|/Volumes|"$home_dir"|"$home_dir/Downloads"|"$home_dir/Desktop"|"$home_dir/Documents"|"$home_dir/Library"|*/drive_c|*/windows/system32)
      ro_error "Choose a dedicated game folder. This folder contains more than the game."; return 1 ;;
  esac
  case "$SOURCE_GAME/" in "$ROOT/"*) ro_error "Choose the original installation, outside the launcher's data folder."; return 1 ;; esac
  case "$ROOT/" in "$SOURCE_GAME/"*) ro_error "The source would include the launcher data folder."; return 1 ;; esac
  CLIENT_PATH="$SOURCE_GAME/$CLIENT_NAME"
  key="$(printf '%s' "$CLIENT_PATH" | shasum -a 256)" || return 1
  PROFILE_ID="${key%% *}"
  if [[ ! "$PROFILE_ID" =~ ^[0-9a-f]{64}$ ]]; then ro_error "Could not identify the client."; return 1; fi
  PROFILE="$ROOT/clients/$PROFILE_ID"
  GAME_DIR="$PROFILE/prefix/drive_c/Ragnarok"
}

ro_save_choice() {
  local pending
  pending="$(mktemp "$ROOT/selected.XXXXXX")" || return 1
  printf '%s\n' "$CLIENT_PATH" > "$pending" || return 1
  mv -f "$pending" "$ROOT/selected-client.txt"
}

ro_load_choice() {
  local saved
  IFS= read -r saved < "$ROOT/selected-client.txt" || return 1
  ro_resolve_client "$saved"
}

ro_choose_client() {
  local picked
  picked="$(ro_select_file)" || return 1
  if [ -z "$picked" ]; then printf 'Selection cancelled. No changes made.\n'; exit 0; fi
  ro_resolve_client "$picked" || return 1
  if [ "$(ro_confirm_file)" != yes ]; then printf 'Selection cancelled. No changes made.\n'; exit 0; fi
  ro_save_choice
}

ro_find_setup() {
  local candidate
  for candidate in setup.exe Setup.exe OpenSetup.exe opensetup.exe; do
    if [ -f "$GAME_DIR/$candidate" ] && [ ! -L "$GAME_DIR/$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  ro_error "This client has no separate setup.exe or OpenSetup.exe. Try the in-game settings."
}

ro_sync_client() {
  local links
  links="$(/usr/bin/find "$SOURCE_GAME" -type l -print)" || return 1
  if [ -n "$links" ]; then
    ro_error "Game folder contains symbolic links. Select a self-contained game folder to keep the copy separate."
    return 1
  fi
  if [ -L "$GAME_DIR" ]; then ro_error "Refusing to sync into a linked game folder."; return 1; fi
  if [ ! -d "$GAME_DIR" ]; then
    printf 'Copying the game folder. This may take a few minutes.\n'
    # Only make the new copy visible once it is complete.
    local staging
    staging="$(mktemp -d "$PROFILE/prefix/drive_c/.ro-copy.XXXXXX")" || return 1
    if ! /bin/cp -cR "$SOURCE_GAME" "$staging/game" 2>/dev/null; then
      /usr/bin/ditto "$SOURCE_GAME" "$staging/game" || return 1
    fi
    mv "$staging/game" "$GAME_DIR" || return 1
    rmdir "$staging"
  else
    printf 'Copying updates from the original client and keeping this copy’s savedata.\n'
    /usr/bin/rsync -a --exclude='/savedata/' --exclude='*.log' "$SOURCE_GAME/" "$GAME_DIR/" || return 1
  fi
  if [ ! -f "$GAME_DIR/$CLIENT_NAME" ] || [ -L "$GAME_DIR/$CLIENT_NAME" ]; then
    ro_error "No matching executable in the game copy."; return 1
  fi
}
