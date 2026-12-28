<p align="center"><img src="assets/banner.svg" alt="Haulx: ETS2 &amp; ATS Extended. Navigation, Autopilot, Radio and your own plugins." width="100%"></p>

# Haulx

**ETS2 & ATS Extended.** A plugin platform for Euro Truck Simulator 2 and American Truck
Simulator. Haulx draws its menu and widgets inside the game itself, and you add features to
it as small plugins.

- **In the game, not over it.** Press **Insert** while driving: the game dims behind the Haulx
  menu. Widgets show on the game's own screen, so they also work in full screen.
- **Plugins are small scripts.** Each one is a folder of [Luau](https://luau.org) code.
  Haulx loads plugins as you add them, and a plugin that fails stops on its own without
  taking the game down.
- **You decide what a plugin may do.** A plugin has to ask before it can steer, press
  pedals or buttons, use the internet, play sounds or hide the game's widgets.
- **Official SDK only.** Haulx reads telemetry and drives the controls through SCS
  Software's SDK for plugins. It does not read or write the game's memory.

## What comes with it

| Plugin | What it does |
|---|---|
| **Navigation** | Works out its own route to your job's destination, or to a place you pick, from the game's map files (your DLCs included). While you drive it shows the next turn with its lanes, a tilted 3D map with day and night colours, your speed and the limit, and when you will arrive. It can replace the game's own route advisor. You can add stops on the way and find the nearest fuel station or parking. |
| **Autopilot** | Keeps the truck in the middle of its lane, changes lanes and takes turns along Navigation's route, sets the game's cruise control for the speed limit and slows down for corners. It stops at the end of the route. Turn the wheel and it lets go. |
| **Radio** | Internet radio while you drive: thousands of stations from [radio-browser.info](https://www.radio-browser.info), your favourites, the song now playing, and hotkeys to change station. And songs from YouTube Music: search, play and queue them (it fetches the free yt-dlp program when you agree). Listen together: start a room, send friends its code, and you all hear the same station or song, with one shared queue. |

You can turn each plugin on and off, and change its settings, in the Haulx menu.

## Install

You need Windows 10 or 11 (64-bit), or Linux with the Windows version of the game running
through Proton. Run the game with **DirectX 11**.

1. Download `haulx-<version>.zip` from [Releases](../../releases) and unpack it anywhere.
2. Close the game.
3. Run `haulx-install.exe` on Windows, or `./haulx-install` on Linux. It finds ETS2 and ATS
   in all your Steam libraries.
4. Start the game with DirectX 11 (Steam asks which way to start it). The game tells you that
   it found SDK plugins: accept.
5. Press **Insert** to open the Haulx menu.

If something does not work, see [Troubleshooting](docs/troubleshooting.md). All the documentation
is in [docs/](docs/README.md).

**Updates.** Once a day, when the game starts, Haulx checks this repository for a new release.
If there is one, it shows you what is new and asks before installing anything. The new version
starts with your next game start. You can turn this off in *Settings › Updates*.

To uninstall, run the installer with `--uninstall`. Your plugins and settings stay in
`Documents/<game>/haulx`; delete that folder too if you want them gone.

## Getting only the real Haulx

Download Haulx only from this repository's [Releases](../../releases). Each release lists the
SHA-256 checksum of every file, so you can check that a download has not been changed:
`certutil -hashfile haulx-<version>.zip SHA256` on Windows, or `sha256sum` on Linux.

Plugins from other people are scripts. Before you turn one on, Haulx shows the permissions it
asks for. A plugin without permissions can only draw on screen and read telemetry.

## Using Haulx

- **Insert** opens and closes the menu. You can change the key in *Settings*.
- **Plugins** lists what is installed. Click a plugin to see what it does, change its
  settings, or take back the permissions you gave it.
- Plugin windows live in the **dock** along the bottom of the menu. Click a window to bring it
  to the front, or put it away in the dock.
- **Settings** has four themes, and how much the game is darkened and blurred behind the
  menu. You can also [make your own theme](docs/themes.md).
- **Console** shows what Haulx and its plugins report, and takes commands. Type `help` to list
  them.

## TruckersMP

For now Haulx is made for single player. It starts under TruckersMP and plugins can tell
when it is running, but multiplayer support is still to come. Check TruckersMP's rules before
you use driving aids there.

## Writing plugins

A plugin is a folder with a `plugin.toml` manifest and a `main.luau` file. When you save a
change while the game is running, Haulx reloads the plugin.

- [Your first plugin](docs/plugins/getting-started.md): a step-by-step start.
- [Writing plugins](docs/plugins/README.md): guides to every part of the API.
- [Plugin API reference](docs/plugins/api.md): every call, callback and manifest key.
- [`examples/`](examples): small plugins to copy from.
- [`plugins/`](plugins): the source of the plugins that come with Haulx.
- [`types/haulx.d.luau`](types/haulx.d.luau): type definitions for autocompletion in your
  editor.
- [Testing your plugin](docs/plugins/testing.md): `haulx-dev` runs a plugin without the game
  and shows you what it drew.

**With a coding agent.** In Claude Code, `/plugin marketplace add xdziuba/haulx`, then
`/plugin install haulx@haulx`: the agent learns the API of your Haulx version, writes the
plugin and tests it with `haulx-dev`. Other agents can use the same skill, in
[`agent-plugin/`](agent-plugin).

## Reporting a problem

Open an [issue](../../issues) and attach `Documents/<game>/haulx/logs/haulx.log`. To report a
security problem, see [SECURITY.md](SECURITY.md).

## Licence

- The documentation, examples, built-in plugin sources, themes and type definitions in this
  repository are under the [MIT licence](LICENSE).
- The Haulx program (`haulx.dll`, `haulx-install`) is free to download and use, but it is not
  open source. Its terms are in [BINARY-LICENSE.md](BINARY-LICENSE.md). The third-party
  software inside it, with its licences, is listed in `THIRD-PARTY-NOTICES.txt` in each
  release.

Haulx is not made by, affiliated with or endorsed by SCS Software or TruckersMP. Euro Truck
Simulator 2 and American Truck Simulator are trademarks of SCS Software.
