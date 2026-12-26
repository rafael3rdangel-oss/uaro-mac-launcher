<p align="center">
  <img src="assets/poring.svg" alt="A pink winged Poring with a gold halo" width="116" height="116">
</p>
<h1 align="center">Ragnarok Online for Mac</h1>
<p align="center"><strong>Unofficial community launcher</strong> · Apple silicon · macOS 26 or newer</p>
<p align="center">
  <a href="MANUAL.md">Set it up yourself</a> &nbsp;·&nbsp;
  <a href="REVIEW.md">Inspect the code and downloads</a> &nbsp;·&nbsp;
  <a href="#troubleshooting">Troubleshooting</a>
</p>

If the patcher finishes but the game window never appears, you can try opening a copy of your existing Windows client with a different version of Wine. Pick the game’s `.exe` once. Each selection gets its own game folder, settings and logs. You can keep updating the original through your server’s patcher.

> **Experimental.** One player reported that the earlier, single-client version opened the game after the December 13, 2026 update. That Mac also experienced lag. The new picker has passed file-selection tests with sample files. We still need a full play test on macOS with this version. Some servers require their own launcher or prohibit Wine. Follow your server’s rules.

## Choose a way to start

| I want to… | Start here |
| --- | --- |
| Understand it before downloading anything | [Read the code walkthrough](REVIEW.md). It covers the network requests, Wine change, files copied and local logs. |
| Do it myself without running the repository’s scripts | [Follow the manual setup](MANUAL.md). You can inspect and verify the components one step at a time. |
| Pick a game in Finder | Follow the five steps below. You can check your selection before anything downloads. |

## Set up with Finder

You need a **dedicated game folder** with the Windows client and its data files. First launch downloads about **188 MB** of third-party software. Allow several GB of space per game copy. Wine runs Windows programs with your user permissions. A separate Wine environment keeps settings apart but does not sandbox untrusted programs.

1. **Update the original.** Run your usual patcher, wait for it to finish, then quit the patcher and game. If you use CrossOver, select the bottle and choose **Open C: Drive** to find the game folder. In Finder, press **⌘⌥C** to copy the selected folder’s path.
2. **Get the launcher.** [Download the launcher ZIP](https://codeload.github.com/rafael3rdangel-oss/uaro-mac-launcher/zip/refs/heads/main). Extract it and keep the scripts together. [Check the files](REVIEW.md#verify-the-launcher-files) before opening them.

   If GitHub’s ZIP download is temporarily unavailable and you already have Git installed, open Terminal and run:

   ```sh
   git clone https://github.com/rafael3rdangel-oss/uaro-mac-launcher.git
   ```

   Open the `uaro-mac-launcher` folder that Git creates.
3. **Choose the game.** Open [Choose Ragnarok Client.command](Choose%20Ragnarok%20Client.command). Navigate to the game folder or press **⇧⌘G** and paste its path. Select the Windows game executable your server supports launching directly. Avoid installers, setup tools and patchers. Check the folder shown and choose **Remember client**.
4. **Preview the copy.** Open [Check Ragnarok Client.command](Check%20Ragnarok%20Client.command). Verify the selected file, the **entire folder** it will copy, and where that copy will go. Choosing and checking do not download software or run the game.
5. **Launch.** Open [Start Ragnarok.command](Start%20Ragnarok.command) and leave Terminal open. The first run verifies the archives, prepares Wine and copies the game. Later runs reuse the downloads and copy updates. If you skipped step 3, the first launch only saves your selection. Open Start again to play.

**Changing servers?** Close the game and repeat steps 3–5. Selecting the same executable at the same path restores its profile. Moving or renaming it creates a fresh profile. If two accounts use the same executable, they share its settings.

**Updating the game?** Patch the original installation while the game is closed. Start again to sync changes. The launcher skips the copy’s `savedata` folder and `*.log` files on later runs. Files removed from the original stay in the copy. Keep backups of custom files, especially settings outside `savedata`.

## How this differs from the CrossOver patch

The [existing CrossOver tools](https://github.com/rhya-games/ro-crossover-tools/tree/d3a52fe697036dc461d92e6619579a993bcfd402) target error `3::110::12` after loading a map. They also document a separate startup problem. Both projects use the [same Wine input correction](wine-wow64win-rawinput.patch). It makes Wine copy only the input devices it actually found.

This project tries a different **startup environment**. It applies the correction to a separate copy of Sikarugir Wine 10.0 revision 8 and uses DXVK with KosmicKrisp by default. It leaves CrossOver’s runtime in place. The scripts do not patch your game executable, setup tool or anti-cheat files.

We haven't isolated which change helped startup. If your game already runs well in CrossOver, there's no demonstrated benefit to switching.

## Troubleshooting

| What you see | What to try |
| --- | --- |
| The client is missing or the wrong folder is selected | Run **Choose** again. Select the original game file in a folder containing only that installation. |
| The server requires a patcher or its own launcher | Use your server’s supported launch method. This project cannot supply server-specific sign-in arguments. |
| Blank window or very low FPS | Close the game. Open [Game Settings](Open%20Game%20Settings.command) and try windowed DirectX 9 if offered. Restore the earlier settings if it gets worse. |
| You want to measure frame rate | [Start with FPS](Start%20Ragnarok%20with%20FPS.command) requests the DXVK overlay. Its absence alone does not diagnose a crash. |
| Graphics still fail | Exit the game before trying [D9VK](Try%20D9VK%20instead.command). |
| The game hangs | Try quitting normally. [Stop Ragnarok](Stop%20Ragnarok.command) ends Wine processes for the active launcher profile and can lose unsaved changes. |
| A hash differs, or macOS blocks a file | Stop. Check [the expected sources and hashes](REVIEW.md#download-inventory) and [Apple’s security guidance](https://support.apple.com/en-us/102445). Leave system protections enabled. |

### Reporting results

[Open an issue](../../issues/new) with your Mac chip, macOS version, patch date, graphics mode and the last milestone reached (window, login, map or gameplay). A short redacted error is more useful than a full log. Leave out account details, private paths and game files.

### Removal and older versions

Quit the launcher and back up your settings. In Finder, press **⇧⌘G** and open `~/Library/Application Support/Ragnarok Online Launcher`. Move that folder and the extracted ZIP folder to the Trash to remove all profiles and downloads. Your original installation stays in place. Older single-client builds used their own folder. This version leaves it alone and starts fresh.

This community project has no affiliation with Gravity, any game server, CodeWeavers or the Wine project. The winged Poring illustration is fan art. [Credits and software notices](REVIEW.md#credits-and-source-notices)
