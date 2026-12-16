# What the launcher does

The five `.command` files are plain-text Bash scripts. You can read them and [the main script](compat-launch.sh) in a browser. The links below point to the exact lines that handle each step.

## Where the game comes from

The script [looks for the first matching location](compat-launch.sh#L65-L76) under `~/Library/Application Support/CrossOver/Bottles/`.

1. `UaRO/drive_c/users/crossover/AppData/Local/Programs/UaRO World of Your Dream/uaRO.exe`
2. `New Bottle/drive_c/UaRO World of Your Dream/uaRO.exe`

Different bottle names or custom installation paths will cause the search to fail. If both exist, patch the first one. CrossOver supplies the game files. It does not supply the Wine runtime used to start the copy.

## What runs on your Mac

1. [Check requirements and prepare local storage](compat-launch.sh#L1-L63). The launcher checks the machine and OS, sets a lock to avoid overlapping launches, and creates a working directory under `~/Library/Application Support/UaRO-Free-Compat`.
2. [Fetch two archives](compat-launch.sh#L77-L108). It uses HTTPS, checks each archive’s SHA-256 against a value in the script and reuses matching cached files. An unexpected hash stops the download step. The archives come from third parties. Matching the hashes confirms the expected bytes, not the safety of every component.
3. [Apply the input fix](compat-launch.sh#L109-L143). It backs up the downloaded Wine `wow64win.dll` and uses Perl to adjust two instructions implementing the [source change](wine-wow64win-rawinput.patch). It checks the original and final DLL hashes and skips a previously patched copy. The DLL belongs to the new runtime. The script does not install a DLL in CrossOver.
4. [Select graphics and initialize Wine](compat-launch.sh#L145-L180). The default is the template's `dxvk3` directory. The alternative uses `dxvk`. Both use KosmicKrisp. The launcher sets these options for its process and creates a 64-bit Wine prefix, a directory that holds the Windows environment.
5. [Copy the client and run it](compat-launch.sh#L182-L218). It first tries a local copy-on-write clone, then a regular copy. The first copy includes saved settings. On subsequent runs it uses rsync and excludes `savedata` and `*.log`. It starts the copied `uaRO.exe` or its setup program. It never needs a game password as a script argument.
6. [Monitor the process](compat-launch.sh#L219-L234). If it sees a specific Rosetta selector error in the log, it stops that Wine environment. An exit code alone cannot establish that the game reached a map.

## Download inventory

| Component | Source | Archive size in bytes |
| --- | --- | ---: |
| Wine engine | [Sikarugir Engines release](https://github.com/Sikarugir-App/Engines/releases/tag/v1.0) | 166,321,980 |
| Graphics template | [RagnarokMac developer's template archive](https://ragnarokmac-licence.noslauncher.workers.dev/engines/Template-1.0.24-nostalemac1.tar.xz) | 21,716,768 |

These are the SHA-256 values used for this revision.

```text
2a6bcf2a3bf13cddf825599b6bc1e3659cbf71e1282c6d77141a92f6ac8d4c68  WS12WineSikarugir10.0_8.tar.xz
dc7916350aa4db46e2e7d825d9324fb0f15f3dbb3858912fe69e47a0e9cff372  Template-1.0.24-nostalemac1.tar.xz
f59b49553c67ea0b58d4fa7e389b7ed3fcd0a928a13e8bf54336de6e8863262c  wow64win.dll before the change
291920e0ad24e5ca8a739974b6df39b3aa67997da94cea42d2c6feb72c35efcc  wow64win.dll after the change
```

## What changed since the first test

This is the performance test revision. It reduces Wine logging, opens setup in the same environment as the game, and includes an optional FPS display. It uses the same engine, graphics downloads and input fix as the first test. The logging change has no measured FPS improvement yet.

## Credits and source notices

- The [RagnarokMac](https://mac-launcher.com/ragnarok/download) 1.1.2 distribution supplied the Wine source patch dated December 7, 2026. Its original attribution is retained. The copy here corrects the diff's line counts so patch tools can parse it. The one-line Wine fix is identical. The patch is under the [GNU LGPL 2.1](COPYING.LESSER).
- [rhya-games/ro-crossover-tools](https://github.com/rhya-games/ro-crossover-tools/blob/d3a52fe697036dc461d92e6619579a993bcfd402/fix/wow64win-rawinput-devicelist.patch) documents the same loop-bound correction for CrossOver. See the [project's December startup note](https://github.com/rhya-games/ro-crossover-tools/blob/d3a52fe697036dc461d92e6619579a993bcfd402/README.md).
- Upstream projects include [Wine](https://www.winehq.org/), [Sikarugir Wine](https://github.com/Sikarugir-App/wine), [Sikarugir Template](https://github.com/Sikarugir-App/Template), [DXVK](https://github.com/doitsujin/dxvk) and [Mesa](https://gitlab.freedesktop.org/mesa/mesa). Their licenses apply to their respective components. The repository does not bundle their runtimes.
