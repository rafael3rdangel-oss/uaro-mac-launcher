# Inspect the launcher

[Overview](README.md) · [Manual setup](MANUAL.md) · [File checksums](SHA256SUMS)

**Before you run anything**, open [Start Ragnarok.command](Start%20Ragnarok.command) in GitHub or a text editor. It calls [compat-launch.sh](compat-launch.sh), which reads [client.sh](client.sh) and, only when starting the game or settings, [runtime.sh](runtime.sh). These three files contain the launcher logic. The repository ships scripts, a source patch, documentation, tests and a fan illustration. It does not contain a game client, Wine binary or prebuilt DLL.

## Verify the launcher files

1. Use **Code → Download ZIP** and extract it. Open [SHA256SUMS](SHA256SUMS) in GitHub for the same revision. If someone forwarded a ZIP, compare its checksum list against the copy on GitHub.
2. In Terminal type `cd` followed by a space. Drag the extracted folder into Terminal and press Return. The folder should contain `SHA256SUMS` and `compat-launch.sh`.
3. Run this read-only check. [shasum](https://perldoc.perl.org/shasum) reads the files listed in the manifest and compares their SHA-256 values.

```bash
/usr/bin/shasum -a 256 -c SHA256SUMS
```

Every listed script and the Wine patch should say `OK`. Stop on any missing or changed file. This check can detect differences from the listed revision. A manifest supplied alongside the files cannot establish who wrote them or guarantee they are safe. Read the scripts and check the download locations as well.

## What happens when you click

| Stage | Code | Effect |
| --- | --- | --- |
| Choose | [Picker and confirmation](client.sh#L6-L29) | AppleScript asks you to select a local file, shows its parent folder and asks before saving the path. Cancel keeps the old selection. |
| Check | [Path and profile selection](client.sh#L31-L83) | Validates the path, its extension and location. The path is treated as data. This does not verify that the file is a legitimate game or that it can run. |
| Start | [Launch control](compat-launch.sh) | Checks macOS and the hardware. A lock keeps two launcher sessions from writing to the shared runtime at once. |
| Download | [Archive checks](runtime.sh#L3-L34) | Downloads two archives over HTTPS, verifies their hashes and caches them. A matching cached archive avoids downloading it again. |
| Prepare Wine | [Input fix](runtime.sh#L35-L70) | Backs up one known version of Wine’s `wow64win.dll` and uses Perl to adjust two instructions. An unexpected input or output hash stops setup. |
| Graphics | [Configuration](runtime.sh#L71-L100) | Sets the Wine environment, D3D9 renderer and KosmicKrisp paths for the launch. The alternate mode selects the template’s other graphics folder. |
| Copy | [File synchronization](client.sh#L96-L121) | Copies the entire game directory, including local settings and hidden files. Later launches use rsync to update the copy. A linked folder or linked executable can cause a safety stop. |
| Run | [Program selection](compat-launch.sh#L92-L107) | Starts the copied game or a recognized setup tool. The launcher does not request game credentials. The game itself can connect to its servers and prompt for login. |

## Download inventory

| File | Publisher or host | Size |
| --- | --- | ---: |
| [WS12WineSikarugir10.0_8.tar.xz](https://github.com/Sikarugir-App/Engines/releases/download/v1.0/WS12WineSikarugir10.0_8.tar.xz) | [Sikarugir Engines on GitHub](https://github.com/Sikarugir-App/Engines/releases/tag/v1.0) | 166,321,980 bytes |
| [Template-1.0.24-nostalemac1.tar.xz](https://ragnarokmac-licence.noslauncher.workers.dev/engines/Template-1.0.24-nostalemac1.tar.xz) | RagnarokMac developer’s archive on `workers.dev` | 21,716,768 bytes |

The first link for each file downloads software. Both are third-party sources. The launcher pins these SHA-256 values.

```text
2a6bcf2a3bf13cddf825599b6bc1e3659cbf71e1282c6d77141a92f6ac8d4c68  WS12WineSikarugir10.0_8.tar.xz
dc7916350aa4db46e2e7d825d9324fb0f15f3dbb3858912fe69e47a0e9cff372  Template-1.0.24-nostalemac1.tar.xz
f59b49553c67ea0b58d4fa7e389b7ed3fcd0a928a13e8bf54336de6e8863262c  wow64win.dll before the change
291920e0ad24e5ca8a739974b6df39b3aa67997da94cea42d2c6feb72c35efcc  wow64win.dll after the change
```

The archive checks apply to the downloads. The launcher checks the specific Wine DLL separately, but does not re-hash every unpacked library on each run. You can [download and check the archives yourself](MANUAL.md#2-download-and-verify-the-archives).

## Local data and privacy

Open `~/Library/Application Support/Ragnarok Online Launcher` in Finder with **⇧⌘G**.

```text
selected-client.txt           Full path to the original executable, stored locally
downloads/                    Two cached archives
engine/   graphics/           Shared runtime and graphics files
kosmickrisp.json              Local graphics driver path
clients/<path-hash>/
  prefix/drive_c/Ragnarok/    The game copy, including its own savedata
  logs/                       Local process and graphics logs
  cache/                      Graphics cache
launch.lock/                  Temporary state for the active session
```

The profile identifier is a SHA-256 hash of the full path, so same-named executables in different folders stay separate. **Check Ragnarok Client** displays the path for the current profile. No launcher step uploads your choice, logs or game files. Third-party programs have their own network behavior. Wine environments are not security sandboxes. Only choose software and game folders you trust.

## What has been checked

- The two archives matched the listed hashes. The Wine input file and the two-instruction transformation matched the listed before and after hashes.
- [Selection tests](tests/selection.sh) use temporary placeholder files and simulated picker responses. Run `/bin/bash tests/selection.sh` from the repository folder to check cancellation, switching, special characters, missing files and setup detection. These tests do not run a game or download a runtime.
- The previous single-client version opened a game on one reported setup. The general picker, Wine startup and gameplay still need end-to-end testing on macOS. Reports from different clients are welcome.

## Credits and source notices

- [RagnarokMac](https://mac-launcher.com/ragnarok/download) 1.1.2 supplied the [Wine reference patch](wine-wow64win-rawinput.patch) dated December 7, 2026. This copy retains its attribution and corrects the diff’s line counts. The one-line change is identical. The patch is under the [GNU LGPL 2.1](COPYING.LESSER).
- [rhya-games/ro-crossover-tools](https://github.com/rhya-games/ro-crossover-tools/blob/d3a52fe697036dc461d92e6619579a993bcfd402/fix/wow64win-rawinput-devicelist.patch) documents the same input-device count correction in Wine.
- [Wine](https://www.winehq.org/), [Sikarugir Wine](https://github.com/Sikarugir-App/wine), [Sikarugir Template](https://github.com/Sikarugir-App/Template), [DXVK](https://github.com/doitsujin/dxvk) and [Mesa](https://gitlab.freedesktop.org/mesa/mesa) retain their respective licenses. This project does not redistribute their runtimes.
