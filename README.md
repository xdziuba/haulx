<p align="center"><img src="assets/banner.svg" alt="Haulx: ETS2 &amp; ATS Extended. Navigation, Autopilot, Radio and your own plugins." width="100%"></p>

<p align="center">
  <a href="https://haulx.dev"><b>haulx.dev</b></a> &nbsp;·&nbsp;
  <a href="../../releases/latest"><b>Download</b></a> &nbsp;·&nbsp;
  <a href="#install">Install</a> &nbsp;·&nbsp;
  <a href="docs/README.md">Documentation</a> &nbsp;·&nbsp;
  <a href="docs/plugins/README.md">Write a plugin</a>
</p>

# Haulx

Haulx adds navigation, an autopilot and a radio to **Euro Truck Simulator 2** and **American Truck
Simulator**, drawn inside the game itself, and lets you add anything else as a small plugin.
It is free, for Windows, and for Linux through Proton.

<p align="center"><img src="assets/screens/driving.jpg" alt="Driving in ETS2 with Haulx: Autopilot's status at the top of the screen, and Navigation bottom right with the next turn, a tilted map of the junction, the speed limit and the arrival time." width="100%"></p>

<p align="center"><sub>Autopilot taking the truck into a right turn that Navigation shows 250 m ahead.</sub></p>

## What comes with it

### Navigation

<img src="assets/screens/navigation.jpg" alt="Navigation's widget: 250 m, turn right; a tilted map with the route; 32 km/h under a 60 limit; arrival at 21:57, 604 km to go; the job's cargo, pay and damage." width="220" align="right">

Haulx works out its own route from the game's map files, your DLCs included, and shows it on a
widget that can take the place of the game's route advisor:

- the next turn, with the lanes to be in, and the turn after it;
- a tilted 3D map of the roads around you, in day or night colours;
- your speed, the limit and the time in the game;
- when you will arrive, and your job's cargo, pay and damage.

Drive to your job, or right-click any place on the world map to drive there. Add stops on the way,
or ask for the nearest fuel station or parking by road. When the tank or your driver runs low, it
can take you there by itself.

<br clear="right">

### Autopilot

Autopilot keeps the truck in the middle of its lane, changes lanes and takes the turns of
Navigation's route, sets the game's cruise control for the limit and slows down for corners. At
the end of the route it stops and sets the parking brake. A bar at the top of the screen says
what it is doing.

It reads the lanes from the game's own map. It runs no AI model and does not watch the screen, so
it costs next to nothing and works on any PC that runs the game. **Turn the wheel and it lets go
at once.**

Autopilot is a beta: it can miss a turn, a sign or a vehicle, so keep your eyes on the road.

### Radio

<img src="assets/screens/radio.jpg" alt="Radio's window playing a song from YouTube Music, with its queue of five songs." width="300" align="right">

- Thousands of internet radio stations from
  [radio-browser.info](https://www.radio-browser.info), your favourites, and the song now playing.
- Songs from **YouTube Music**: search, play and queue them, with automix when the queue runs low.
  Haulx fetches the free yt-dlp program for this when you agree. No account needed.
- **Listen together**: start a room and send friends its code. You all hear the same station or
  song, with one shared queue.
- Hotkeys to change station or song while you drive.

<br clear="right">

## The Haulx menu

Press **Insert** while you play. The game dims and blurs behind the menu, where you turn plugins on
and off, change their settings, and open their windows.

<table>
  <tr>
    <td width="50%"><img src="assets/screens/menu.jpg" alt="The Haulx menu's Plugins page: Autopilot, Navigation and Radio with their switches, and Radio's settings."></td>
    <td width="50%"><img src="assets/screens/world-map.jpg" alt="Navigation's world map window, with a search field, fuel and parking buttons, and the current job's arrival time."></td>
  </tr>
  <tr>
    <td><sub>Plugins and their settings.</sub></td>
    <td><sub>Navigation's world map: right-click to drive there.</sub></td>
  </tr>
</table>

- **Plugins** lists what is installed. A plugin asks before it can steer, press pedals or
  buttons, use the internet or play sounds, and you can take that back at any time.
- Plugin windows sit in a **dock** along the bottom of the menu.
- **Settings** has four themes, or [your own](docs/themes.md), and how much of the game shows
  behind the menu.
- **Console** shows what Haulx and its plugins report, and takes commands such as `go Berlin`.

Haulx uses only SCS Software's official SDK for plugins. It does not read or change the game's
memory, and a plugin that fails stops on its own without taking the game down.

## Install

You need the Windows version of the game, run with **DirectX 11**, on Windows 10 or 11 (64-bit) or
on Linux through Proton.

1. Download `haulx-<version>.zip` from [Releases](../../releases/latest) and unpack it anywhere.
2. Close the game.
3. Run `haulx-install.exe` on Windows, or `./haulx-install` on Linux. It finds ETS2 and ATS in
   all your Steam libraries.
4. Start the game with DirectX 11. When it says it found SDK plugins, choose **OK**.
5. Press **Insert** in the game.

[Your first drive](docs/first-drive.md) shows what to do next, and
[Troubleshooting](docs/troubleshooting.md) helps when something does not work.

**Updates.** Once a day Haulx checks this repository for a new release. It shows you what is new
and asks before it installs anything, and your plugins and settings stay as they are.

**Uninstall.** Run the installer with `--uninstall`. Your plugins and settings stay in
`Documents/<game>/haulx` until you delete that folder.

### Getting only the real Haulx

Download Haulx only from this repository's [Releases](../../releases). Each release lists the
SHA-256 checksum of every file, so you can check a download has not been changed:
`certutil -hashfile haulx-<version>.zip SHA256` on Windows, `sha256sum` on Linux.

## TruckersMP

Haulx is made for single player for now. It starts under TruckersMP, but Autopilot does not see
other players, and TruckersMP's rules may not allow driving aids. Read them before you use it
there.

## Write your own plugin

A plugin is a folder with a manifest and a [Luau](https://luau.org) script. Save it while the game
runs and Haulx reloads it within a second.

```lua
-- main.luau: your speed, top right, in km/h
local speed = 0

function tick(t)
    speed = t.speed * 3.6
end

function on_hud(ui)
    local w = ui:display_size()
    ui:hud("speed", w - 24, 24, function()
        ui:text(string.format("%.0f km/h", speed))
    end, { pivot = { 1, 0 } })
end
```

- [Your first plugin](docs/plugins/getting-started.md), step by step.
- [Guides](docs/plugins/README.md) to windows, drawing, the route, the map, driving, sound, the internet and plugins working together.
- [API reference](docs/plugins/api.md), [examples](examples), and the source of the
  [built-in plugins](plugins).
- [`haulx-dev`](docs/plugins/testing.md) runs a plugin without the game and shows what it drew.

**With a coding agent.** In Claude Code, `/plugin marketplace add xdziuba/haulx` and then
`/plugin install haulx@haulx`. The agent learns the API of your Haulx version, writes the plugin
and tests it with `haulx-dev`. Other agents can use the same skill, in
[`agent-plugin/`](agent-plugin).

## Problems and ideas

Open an [issue](../../issues) and attach `Documents/<game>/haulx/logs/haulx.log`. For a security
problem, see [SECURITY.md](SECURITY.md).

## Licence

- The documentation, examples, built-in plugins, themes and type definitions here are under the
  [MIT licence](LICENSE).
- The Haulx program (`haulx.dll`, `haulx-install`) is free to download and use, but not open
  source: see [BINARY-LICENSE.md](BINARY-LICENSE.md). The third-party software inside it, with its
  licences, is listed in `THIRD-PARTY-NOTICES.txt` in each release.

Haulx is not made by, affiliated with or endorsed by SCS Software or TruckersMP. Euro Truck
Simulator 2 and American Truck Simulator are trademarks of SCS Software.
