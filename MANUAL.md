# Set up Ragnarok Online on a Mac yourself

[Overview](README.md) · [Code walkthrough](REVIEW.md) · [Download inventory](REVIEW.md#download-inventory)

This route uses **no GitHub ZIP and none of this repository’s launcher scripts**. You still need your Windows game files, a Wine engine and the graphics libraries. You will create a separate environment for one game. The easiest alternative is the [Finder picker](README.md#set-up-with-finder).

**Before you start** • Use an Apple silicon Mac with macOS 26 or newer. Patch your game using your server’s normal method, then close it. Check whether your server allows Wine and launching the game executable directly. If it requires its patcher or a different login flow, stick with that method.

Read each block first. Use one fresh Terminal window for the entire procedure. Stop on any error or unexpected output. No step requires administrator privileges. If macOS blocks an app, leave protections enabled and review [Apple’s guidance](https://support.apple.com/en-us/102445). These steps reproduce the launcher’s configuration by hand and still need a complete test on macOS.

## 1. Find the game and prepare a folder

If the game is already in CrossOver, open its bottle, select **Open C: Drive** and locate the folder containing the game executable and data files. Select **only a dedicated game folder**. Everything inside it will be copied, including hidden files. Make a backup of any saved settings you care about.

Start a fresh Bash session in Terminal.

```bash
/bin/bash
```

Choose a short name such as `MyClient` for this installation. Keep that name for later sessions. Choose another name for a second client.

```bash
umask 077
RO_ROOT="$HOME/Library/Application Support/RO Manual/MyClient"
RO_FILE="$(/usr/bin/osascript -e 'POSIX path of (choose file with prompt "Select the original Windows game .exe")')"
RO_SOURCE="${RO_FILE%/*}"
RO_EXE="${RO_FILE##*/}"
printf 'Game file: %s\nEntire folder to copy: %s\nDestination: %s\n' "$RO_EXE" "$RO_SOURCE" "$RO_ROOT"
```

Confirm the game filename, source and destination. If you see a patcher, installer, your Downloads folder itself, or an empty path, repeat the selection. Use a fresh destination outside the game folder. You can close the window here without installing anything.

## 2. Download and verify the archives

The two URLs and expected hashes are also listed in the [inventory](REVIEW.md#download-inventory). The following block creates the folder, downloads about 188 MB and checks both files. It does not execute them. The destination must be new.

```bash
(
  set -eu
  test -n "$RO_ROOT" && test -f "$RO_FILE" || exit 1
  case "$RO_EXE" in *.[eE][xX][eE]) ;; *) echo "Choose a Windows .exe first"; exit 1 ;; esac
  case "$RO_ROOT/" in "$RO_SOURCE/"*) echo "Select a separate destination"; exit 1 ;; esac
  if [ -e "$RO_ROOT" ]; then echo "This folder already exists. Stop and inspect it."; exit 1; fi
  mkdir -p "$RO_ROOT"
  cd "$RO_ROOT"
  /usr/bin/curl -fL --proto '=https' --proto-redir '=https' -o wine.tar.xz \
    'https://github.com/Sikarugir-App/Engines/releases/download/v1.0/WS12WineSikarugir10.0_8.tar.xz'
  /usr/bin/curl -fL --proto '=https' --proto-redir '=https' -o graphics.tar.xz \
    'https://ragnarokmac-licence.noslauncher.workers.dev/engines/Template-1.0.24-nostalemac1.tar.xz'
  /usr/bin/shasum -a 256 -c <<'HASHES'
2a6bcf2a3bf13cddf825599b6bc1e3659cbf71e1282c6d77141a92f6ac8d4c68  wine.tar.xz
dc7916350aa4db46e2e7d825d9324fb0f15f3dbb3858912fe69e47a0e9cff372  graphics.tar.xz
HASHES
)
```

**Expect two `OK` results.** If either fails, do not extract or execute the files. A match means you have the expected archives. It cannot establish that the programs are safe.

## 3. Unpack and check Wine

This creates two local directories. The last line prints the original Wine library’s hash.

```bash
(
  set -eu
  cd "$RO_ROOT"
  mkdir engine graphics
  /usr/bin/tar -xf wine.tar.xz -C engine
  /usr/bin/tar -xf graphics.tar.xz -C graphics
  /usr/bin/shasum -a 256 engine/wswine.bundle/lib/wine/x86_64-windows/wow64win.dll
)
```

The result must begin with `f59b49553c67ea0b58d4fa7e389b7ed3fcd0a928a13e8bf54336de6e8863262c`.

## 4. Apply the Wine input correction

This is the only library change. The [source diff](wine-wow64win-rawinput.patch) makes Wine copy the number of input devices it found instead of the full size of the array it was given. The bytes below apply that correction **only to the exact Wine build checked above**. Do not apply them to CrossOver, another runtime or a game file.

The block reads the downloaded DLL, verifies its hash, changes two instructions in memory and verifies the result before saving. It keeps the original next to the file as `wow64win.dll.original`. This step requires Perl with Digest::SHA.

```bash
(
  set -eu
  cd "$RO_ROOT/engine/wswine.bundle/lib/wine/x86_64-windows"
  test ! -e wow64win.dll.original
  /usr/bin/perl -MDigest::SHA=sha256_hex -e '
    use strict;
    use warnings;
    open my $in, "<:raw", "wow64win.dll" or die $!;
    local $/;
    my $dll = <$in>;
    close $in or die $!;
    die "Unexpected original file\n" unless sha256_hex($dll) eq
      "f59b49553c67ea0b58d4fa7e389b7ed3fcd0a928a13e8bf54336de6e8863262c";
    substr($dll, 0x9ce8, 2) = "\x89\xc2";
    substr($dll, 0x9d17, 2) = "\x39\xc1";
    die "Unexpected result\n" unless sha256_hex($dll) eq
      "291920e0ad24e5ca8a739974b6df39b3aa67997da94cea42d2c6feb72c35efcc";
    open my $out, ">:raw", "wow64win.dll.new" or die $!;
    print {$out} $dll or die $!;
    close $out or die $!;
  '
  cp -p wow64win.dll wow64win.dll.original
  mv wow64win.dll.new wow64win.dll
  /usr/bin/shasum -a 256 wow64win.dll
)
```

The new hash must be `291920e0ad24e5ca8a739974b6df39b3aa67997da94cea42d2c6feb72c35efcc`. You can inspect the [equivalent launcher code](runtime.sh#L35-L70). If you are uncomfortable with this step, stop here.

## 5. Configure Wine and graphics

This sets the environment for this Terminal session. It points Wine to a private Windows environment and directs DirectX 9 graphics to the chosen libraries. The last command is the **first execution of the downloaded Wine runtime**. Continue only if you trust these sources.

```bash
RO_WINE="$RO_ROOT/engine/wswine.bundle/bin/wine"
RO_TEMPLATE="$RO_ROOT/graphics/Template-1.0.24.app/Contents"
RO_DRIVER="$RO_TEMPLATE/Frameworks/libvulkan_kosmickrisp.dylib"
RO_RENDERER="$RO_TEMPLATE/SharedSupport/renderer/dxvk3/wine"
unset CX_BOTTLE CX_BOTTLE_PATH CX_ROOT WINELOADER WINESERVER WINEDLLPATH WINEDLLPATH_PREPEND
unset WINEDLLPATH_D3DMETAL WINEDLLPATH_CNCD WINEDLLPATH_DXMT DYLD_INSERT_LIBRARIES
export WINEPREFIX="$RO_ROOT/prefix" WINEARCH=win64
export DYLD_FALLBACK_LIBRARY_PATH="$RO_TEMPLATE/Frameworks:/usr/lib"
export VK_DRIVER_FILES="$RO_ROOT/kosmickrisp.json" VK_ICD_FILENAMES="$RO_ROOT/kosmickrisp.json"
export WINEDLLPATH_D9VK="$RO_RENDERER" WINEDLLPATH_DXVK="$RO_RENDERER"
export WINEDLLOVERRIDES='mscoree,mshtml=;d3d9=b'
export WINEESYNC=1 WINEMSYNC=1 WINEDEBUG=-all DXVK_LOG_LEVEL=warn
export DXVK_LOG_PATH="$RO_ROOT/logs" DXVK_STATE_CACHE_PATH="$RO_ROOT/cache"
RO_GAME="$WINEPREFIX/drive_c/Ragnarok"
(
  set -eu
  test -f "$RO_DRIVER"
  test -f "$RO_RENDERER/i386-windows/d3d9.dll"
  test -x "$RO_WINE"
  mkdir -p "$RO_ROOT/logs" "$RO_ROOT/cache"
  escaped="$(printf '%s' "$RO_DRIVER" | /usr/bin/sed 's/\\/\\\\/g; s/"/\\"/g')"
  printf '{"file_format_version":"1.0.1","ICD":{"library_path":"%s","api_version":"1.4.363"}}\n' \
    "$escaped" > "$VK_DRIVER_FILES"
  "$RO_WINE" --version
)
```

You should see a Wine version. If you see an error, stop before creating the game copy.

## 6. Create the Windows environment and copy the game

Check the source again. This copies the entire installation and can take several minutes. It refuses to overwrite an existing game folder.

```bash
(
  set -eu
  test -f "$RO_FILE"
  test -n "$RO_SOURCE"
  test "$RO_FILE" = "$RO_SOURCE/$RO_EXE"
  case "$RO_SOURCE" in /|"$HOME"|"$HOME/Downloads"|"$HOME/Desktop"|"$HOME/Documents"|*/drive_c) echo "Choose a dedicated game folder"; exit 1 ;; esac
  case "$RO_ROOT/" in "$RO_SOURCE/"*) echo "Source includes the destination"; exit 1 ;; esac
  links="$(/usr/bin/find "$RO_SOURCE" -type l -print)"
  test -z "$links" || { echo "Use a self-contained game folder without symbolic links"; exit 1; }
  "$RO_WINE" wineboot.exe --init
  test ! -e "$RO_GAME"
  /usr/bin/ditto "$RO_SOURCE" "$RO_GAME"
  test -f "$RO_GAME/$RO_EXE"
  printf 'Ready to launch %s\n' "$RO_EXE"
)
```

## 7. Start the game

Run the copied executable from its own working directory. When the game supports it, you can first run `(cd "$RO_GAME" && "$RO_WINE" 'C:\Ragnarok\setup.exe')` and try windowed DirectX 9.

```bash
(cd "$RO_GAME" && test -f "$RO_EXE" && "$RO_WINE" "C:\\Ragnarok\\$RO_EXE")
```

To request a frame-rate display for one run, use `DXVK_HUD=fps "$RO_WINE"` in place of `"$RO_WINE"` in the launch line. A visible window, a successful login and smooth gameplay are separate milestones.

## Next time

- **Play again in the same window** — Repeat step 7.
- **Play again in a new window** — Repeat step 1 with the same name and original file, then steps 5 and 7. Skip downloads, patching and the initial copy.
- **Update** — Quit the game, patch the original and restore the variables from steps 1 and 5. Check that the selected client and destination match. First preview the changes with the command below. Change `-anv` to `-av` only after checking the list. This skips savedata and logs and does not delete extra files in the copy.

```bash
(test -f "$RO_SOURCE/$RO_EXE" && test -f "$RO_GAME/$RO_EXE" && \
  /usr/bin/rsync -anv --exclude='/savedata/' --exclude='*.log' "$RO_SOURCE/" "$RO_GAME/")
```

- **Remove this setup** — Quit the game and close the Terminal window. Back up any settings you want. Use Finder to move only `~/Library/Application Support/RO Manual/MyClient` to the Trash, substituting the name you chose. Leave the original game installation in place.
