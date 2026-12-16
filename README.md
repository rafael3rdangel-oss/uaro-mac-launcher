# uaRO launcher for Apple silicon Macs

An experimental way to start uaRO when the patcher finishes in CrossOver but no game window opens. It reuses your installed game files and runs a separate copy with Sikarugir Wine.

**What worked:** One player reported that uaRO opened after the December 13, 2026 update. Earlier testing on an M1 Mac showed severe lag. A successful launch does not establish smooth gameplay or compatibility with later updates.

## What changes compared with the existing patch?

The [CrossOver tools by rhya-games](https://github.com/rhya-games/ro-crossover-tools/tree/d3a52fe697036dc461d92e6619579a993bcfd402) address error `3::110::12` after a map loads. Their README also describes a separate problem where uaRO fails to start. This launcher tries to get past that **startup problem**.

Both use the same Wine input fix. When a game asks for a list of input devices, Wine should copy only the devices it found. The old code could copy extra entries up to the size of the buffer. The [one-line change](wine-wow64win-rawinput.patch) corrects that count.

| | Existing CrossOver patch | This launcher |
| --- | --- | --- |
| Where the fix goes | CrossOver's Wine runtime | A separate Sikarugir Wine 10.0 revision 8 runtime |
| Where the game runs | Your CrossOver bottle | A separate Windows environment with a copy of uaRO |
| Graphics | Your CrossOver configuration | DXVK 3 with KosmicKrisp by default, with an alternate D9VK option |
| Updates | Use the game patcher in CrossOver | Patch in CrossOver, then start this launcher to copy updates |

We changed several things together. We haven't isolated which change allowed the client to start. If your game already runs well in CrossOver, there's no demonstrated benefit to switching.

## Read it before running anything

You can inspect everything here on GitHub. [Start UaRO.command](Start%20UaRO.command) is a short shortcut that starts [compat-launch.sh](compat-launch.sh) with the default graphics option. **The second file does the work.** See the [walkthrough, download sources and hashes](REVIEW.md).

The repository contains scripts, documentation and a Wine source patch. No game files, prebuilt DLLs or paid launcher are included. The script downloads third-party software and runs it on your Mac. Review the sources before deciding whether to use it.

## Try it

You need an Apple silicon Mac running macOS 26 or newer, an existing uaRO install in [one of these CrossOver locations](REVIEW.md#where-the-game-comes-from), and space for a second copy of the game. The two downloads total about 188 MB on first run. Allow several GB for the extracted files and game copy.

1. Finish updating uaRO with the original CrossOver patcher. Close the patcher and game.
2. Choose **Code → Download ZIP** on GitHub. Extract the folder and keep the files together.
3. Double-click **Start UaRO.command**. Leave the Terminal window open during play. The first run downloads and verifies the components, builds the separate environment, then starts the game.
4. If the game opens its setup window, try **DirectX 9** in windowed mode. If it performs worse, restore your previous settings.

If you prefer to run the reviewed script directly, open Terminal in the extracted folder and use `/bin/bash ./compat-launch.sh dxvk3`. Both methods run the same code and use the same downloads. If macOS blocks execution or a checksum fails, stop and investigate before continuing.

### Other shortcuts

| Shortcut | Purpose |
| --- | --- |
| [Open UaRO Settings](Open%20UaRO%20Settings.command) | Change settings for the separate copy. Later changes to the original bottle's saved settings won't carry over. |
| [Start UaRO with FPS](Start%20UaRO%20with%20FPS.command) | Request the DXVK performance overlay. Visibility depends on the active graphics path. |
| [Try D9VK instead](Try%20D9VK%20instead.command) | Try the alternate graphics option after closing the game. |
| [Stop UaRO test](Stop%20UaRO%20test.command) | Stop the launcher’s Wine environment if the game hangs. This ends all processes in that environment, so unsaved changes can be lost. |

### After the next game update

Close the game, run **UaRO Patcher** in CrossOver, let it finish and quit the patcher. Start the launcher again. It copies changed files, skips the separate copy's `savedata` folder and logs, and keeps files that were removed from the original. It does not patch `uaRO.exe`, `setup.exe` or `gepard.dll`.

### Troubleshooting and removal

If you report an issue, include your Mac chip, macOS version, uaRO patch date and the last step that worked. Specify whether the window opened, login succeeded or a map loaded. **Remove personal information from log excerpts** before posting. The launcher writes local logs and can overwrite `~/Desktop/UaRO-free-test.log`. It doesn't upload them.

To remove the launcher, quit it, back up any settings you want to keep, then move its extracted folder and `~/Library/Application Support/UaRO-Free-Compat` to the Trash. This also removes the separate game copy and its settings. The earlier test launcher uses the same folder. Leave your original CrossOver bottle in place.

This is an unofficial community experiment. See [credits and source notices](REVIEW.md#credits-and-source-notices).
