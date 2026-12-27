# Installing and troubleshooting

## What you need

- Euro Truck Simulator 2 or American Truck Simulator from Steam, the Windows version.
- Windows 10 or 11, 64-bit. Or Linux, with the game running through Proton: in Steam, open the
  game's *Properties › Compatibility* and choose a Proton version.
- The game running on **DirectX 11**.

## Installing

1. Download `haulx-<version>.zip` from [Releases](../../../releases) and unpack it anywhere.
2. Close the game.
3. Run `haulx-install.exe` on Windows, or `./haulx-install` from a terminal on Linux. It finds
   ETS2 and ATS in all your Steam libraries and installs into each one it finds.
4. Start the game with DirectX 11. Each time it starts, the game says that it found SDK plugins
   ("advanced SDK features"): accept.
5. Press **Insert** to open the Haulx menu.

The installer puts `haulx.dll` in the game's `bin/win_x64/plugins/` folder and the plugins that
come with Haulx in `Documents/<game>/haulx/plugins/`. Running it again for a new version keeps
your settings and your own plugins.

Windows may say that the installer comes from an unknown publisher. Choose *More info › Run
anyway* if you downloaded it from this repository's Releases. Check its SHA-256 checksum against
the one the release lists if you want to be sure.

### Installing by hand

Copy `haulx.dll` into `<game folder>/bin/win_x64/plugins/` (make the `plugins` folder if it is not
there), and the folders in the archive's `plugins` into `Documents/<game>/haulx/plugins/`.

## Updating

Haulx looks for a new release once a day, when the game starts. If it finds one, a notification
tells you, and *See what's new* shows the release notes. **Update** downloads the release, checks
it against its checksum and installs it. The new version starts the next time you start the game,
and the plugins that come with Haulx are updated then too. Your own plugins and settings are not
touched. You can turn the check off, or check now, in *Settings › Updates*.

You can also update by hand: download the new release and run the installer again with the game
closed.

## Uninstalling

Close the game and run the installer with `--uninstall`, or delete `haulx.dll` from
`bin/win_x64/plugins/`. Your plugins and settings stay in `Documents/<game>/haulx`. Delete that
folder too if you want them gone.

## Where Haulx keeps things

Everything is in `Documents/<game>/haulx/`. On Linux that is inside the game's Proton prefix:
`~/.local/share/Steam/steamapps/compatdata/227300/pfx/drive_c/users/steamuser/Documents/`
(ATS: `270880`).

| | |
|---|---|
| `haulx.toml` | your settings, and which plugins are on |
| `plugins/` | plugins, one folder each |
| `data/<plugin>/` | each plugin's settings and saved values |
| `themes/` | your own themes |
| `logs/haulx.log` | what Haulx did, and errors |

## Something does not work

**The game does not mention SDK plugins, and Insert does nothing.** The DLL is not where the
game looks for it. Run the installer again and check that it names your game. You need the
64-bit Windows version of the game (on Linux: through Proton, not the native Linux version).

**The game mentions SDK plugins, but Insert does nothing.** Check that the game runs on DirectX 11,
not OpenGL. Look in `logs/haulx.log` for an error. You may have changed the menu key in Settings:
it is written as `menu_key` in `haulx.toml`.

**A plugin shows "Stopped by an error".** Its page in Plugins shows the error, and so does the
Console. Turn it off and on again, or tell its author.

**Navigation says it is loading the map.** At each game start Haulx reads the map from the game's
files, which takes a few seconds. Navigation knows the maps of the DLCs you own. Map mods are not
read yet.

When you report a problem, attach `logs/haulx.log` and say which game, which version and whether
you play on Windows or Linux.
