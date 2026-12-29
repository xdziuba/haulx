---
name: haulx-plugin
description: Write, change, test and debug plugins for Haulx, the plugin platform for Euro Truck Simulator 2 and American Truck Simulator (Luau scripts with a plugin.toml manifest). Use when the user wants a Haulx plugin made or fixed, works in a folder with plugin.toml and main.luau, or asks what the Haulx plugin API can do.
---

# Writing Haulx plugins

Haulx runs inside ETS2 and ATS and draws its menu (Insert) and widgets in the game. A plugin is
one folder, `plugins/<id>/`, holding:

- `plugin.toml`, the manifest: id, name, version, permissions, settings;
- `main.luau`, the code, in [Luau](https://luau.org) (Lua 5.1 with types, `+=`, string interpolation).

Each plugin has its own Luau VM. Haulx calls its global functions (`tick`, `on_hud`, `on_ui`,
`on_event`…) every frame or on events. One error, or one call over 50 ms, stops only that
plugin. Bigger plugins split their code with `require("./lib/name")` (paths from the plugin's
folder); timers (`haulx.timer`) and tasks that wait (`haulx.task`) are in the API from API 2.

The API grows with each release. **Never write a `haulx.*` call, callback, manifest key or
telemetry field from memory.** Read them from the version the user has (step 2), and look up
each one you use.

## 1. Get haulx-dev

`haulx-dev` runs a plugin without the game and reports what it did. It comes with each release.

1. Look for it: `haulx-dev version` (on PATH), or a `haulx-dev`/`haulx-dev.exe` in the workspace
   or its `tools/` folder.
2. Not there: **ask the user before downloading**, then fetch the build for this computer from
   the latest release, and its checksum:
   - Windows: `https://github.com/xdziuba/haulx/releases/latest/download/haulx-dev-windows.exe`
   - Linux: `https://github.com/xdziuba/haulx/releases/latest/download/haulx-dev-linux` (then `chmod +x`)
   - `https://github.com/xdziuba/haulx/releases/latest/download/SHA256SUMS.txt`: compare its
     line for the file with the file's SHA-256 (`sha256sum`, or `Get-FileHash` in PowerShell).
     A mismatch: delete the file and tell the user.

   Save it as `tools/haulx-dev(.exe)` in the workspace and mention that it is there. Only
   download from `github.com/xdziuba/haulx`: other copies of Haulx are not the real one.
3. No haulx-dev at all (an older release without it, no network): skip the runs in step 4,
   read the API from GitHub (step 2), and test in the game (step 6).

## 2. Read the API of this version

```sh
haulx-dev version              # Haulx version and API version: the manifest's api must not be newer
haulx-dev api > haulx.d.luau   # every haulx.* call, callback and telemetry field, with types
haulx-dev docs > haulx-api.md  # the guide: manifest keys, permissions, UI calls, colours, rules
```

Keep both files in the workspace (not inside the plugin's folder) and search them for what you
need (`grep -n "notify" haulx.d.luau`). Read the matching section of the guide before using a
part of the API for the first time: it says what each permission allows, which calls need which
permission, and limits such as the 50 ms budget.

Without haulx-dev, the same files are on GitHub (the newest, which may be ahead of the user's
Haulx): `https://raw.githubusercontent.com/xdziuba/haulx/main/types/haulx.d.luau` and
`https://raw.githubusercontent.com/xdziuba/haulx/main/docs/plugins/api.md`. The working examples
in `examples/` and the built-in plugins in `plugins/` of that repository show the API in use.

The reference says what each call does. How to use a part of the API well is in the guides, one
page a topic: `https://raw.githubusercontent.com/xdziuba/haulx/main/docs/plugins/<page>`, or
`https://haulx.dev/docs/plugins/` to read them in a browser. Read the one for the feature before
building it:

| Building | Guide |
|---|---|
| a window in the menu: widgets, tables, menus, drag and drop, window options, Haulx's look, fonts (its own and the plugin's), pictures, theme colours | `windows.md` |
| something drawn while driving: HUD windows, a canvas, lines and curves, scale, the player's HUD layout, replacing a game widget | `hud.md` |
| steering, pedals or buttons | `driving.md` |
| anything with the route, the next turns, lanes or a destination | `navigation.md` |
| working with other plugins: exports others call, calling another plugin, events between plugins, `requires`, writing a library (`library = true`) | `together.md` |
| the map: country and city, places around (fuel, parkings, companies), a route of the plugin's own, marks and lines on Haulx's maps | `map.md` |
| sounds, internet radio, YouTube songs | `sound.md` |
| web requests, WebSockets, JSON | `web.md` |
| a page or WebSocket of the plugin's own (OBS, phones), opening links, hashes and random ids, sign-in with OAuth, serial devices (Arduino), UDP (motion rigs), wheel and button-box buttons, pad rumble, Discord status | `outside.md` |
| notifications, console commands, hotkeys, storage, files, timers, tasks, `require` | `toolbox.md` |
| callbacks, events, telemetry, logging | `callbacks.md` |
| the truck (lights, warnings, temperatures, wheels, trailers) and the job, deliveries, fines, tolls | `truck-and-job.md` |
| manifest keys, permissions, settings | `manifest.md` |

For the user's editor, `haulx.d.luau` gives autocompletion with the Luau Language Server
(`"luau-lsp.types.definitionFiles": ["haulx.d.luau"]` in `.vscode/settings.json`).

## 3. Start a plugin

```sh
haulx-dev new my_plugin --name "My plugin"
```

The folder's name is the plugin id (`a-z`, `0-9`, `_`). It makes a manifest and a `main.luau`
with a HUD and a window to change. Then:

- fill in `description` (one sentence, what it does for the driver) and `author`;
- ask only for the permissions the code uses, each with a line in `[why]` in the player's words;
- give it an `icon` (SVG path on an 18×18 grid) and a `color`, so it is easy to find in the dock;
- put what the player may want to change in `[settings.*]`: Haulx draws the settings page;
- set `dev = true` while it is a test or an example (hidden unless the player turns on
  Developer mode).

## 4. The loop: change, run, look

```sh
haulx-dev check my_plugin                                  # loads it: manifest, syntax, on_load/on_enable
haulx-dev run my_plugin --scenario drive --window --settings
haulx-dev run my_plugin --scenario job --shot 3,20,37 --json
```

`run` plays a scenario of telemetry at 60 frames a second (faster than real time) and reports:

- `OK` or `PROBLEMS`, and the plugin's status at the end;
- the error that stopped it, with the time and Luau stack trace;
- its log (`haulx.log.*`, `print`), the notifications it showed, the controls it sent to the
  game (steering, pedals, buttons);
- pictures, 1920×1080 PNG: the screen while driving at each `--shot` time (default: the end),
  the plugin's window with the menu open (`--window`), its settings page (`--settings`).

**Open the pictures and look at them.** Check what a driver would see: text cut off, overlap,
too small to read at a glance, unreadable colours, a widget over the middle of the road. Exit
status 0 means no errors; 1 means it failed or logged an error; 2 means a wrong command line.

Other options: `--hud-edit` (the HUD while the player arranges it: check a widget hidden at times
still shows), `--with ../other` (run plugins the one being written requires or calls; `check` and `run`
fail without them), `--map "<game folder>"` (read the map from the user's installed game, for a plugin
using `haulx.world` or `haulx.nav`; ask the user where the game is), `--set key=value` (a plugin setting), `--deny net,audio` (refuse permissions:
the plugin then waits for approval and does not run), `--game ats`, `--multiplayer` (as on TruckersMP, with three players around in `haulx.traffic`), `--seconds n`,
`--out <folder>` (default `./haulx-dev-out`: the report, the pictures and `haulx.log`).

`--scenario` also takes a drive the user recorded in the game (`record` in the Haulx console, then
`record` again; the file is in `Documents/<game>/haulx/recordings/`): ask for one when a bug shows
only on a real road.

Repeat until the plugin does what the user asked in the scenarios that matter for it, without
errors. Then say which scenarios you ran and show or describe the pictures.

## 5. Scenarios for the feature

The built-in ones: `parked`, `drive` (pull away, 85 km/h on cruise control, a lane change,
stop), `job` (take a job, drive, deliver), `night` (late, tired, lights on). Print them with
`haulx-dev scenarios`. Write your own when the feature needs a moment they lack: a TOML file of
`[[at]]` lines.

```toml
seconds = 30

[[at]]
t = 0
speed = 0.0                  # telemetry fields as in haulx.d.luau, same names and units (m/s, km, litres)
fuel = 40.0
fuel_range = 120.0
game_time_min = 1380         # minutes since 00:00 of day one: 23:00

[[at]]
t = 10
speed = 25.0                 # numbers blend from the line before; the rest holds until changed
events = ["job.delivered"]   # gameplay ids, "configuration:job", "paused", "started"
# with the game's values: [{ name = "player.fined", amount = 250, offence = "speeding_camera" }]
press = ["F9"]               # keys down for one frame (haulx.keys)
commands = ["mycommand arg"] # console commands (haulx.console)
job = { city_name = "Szczecin", company_name = "Stokes", cargo = "Concrete stairs", income = 16512 }

[[at]]
t = 20
job = false                  # no job any more
```

`position` and `orientation` are arrays (`[x, y, z]`, `[heading, pitch, roll]` in turns);
`input`/`effective` are tables (`{ steering = 0.0, throttle = 0.3, brake = 0.0 }`). When no line
sets `odometer`, it counts up from the speed. `truck = { brand =, name =, wheels = }` sets what
`haulx.truck()` returns (a two-axle Scania when unset), `trailers = [{ cargo_damage =, body = }]`
the trailers, `lights`/`warnings`/`wheels` the tables of the same names. The report lists files
written with `haulx.fs`: read them to check an export.

## 6. Test in the game

haulx-dev cannot check everything: it has no map of the game (`haulx.nav` finds nothing), the
controls it reports never move a truck, and `haulx.http`, `haulx.ws`, `haulx.audio` and
`haulx.youtube` really connect, play and download (`haulx.youtube.install()` fetches yt-dlp).
Before you call a plugin that steers, drives or uses the map done, ask the user to try it in the
game:

1. Copy the folder to `Documents/<game>/haulx/plugins/<id>/` (`Euro Truck Simulator 2` or
   `American Truck Simulator`). On Linux the game's Documents are in its Proton prefix:
   `~/.local/share/Steam/steamapps/compatdata/227300/pfx/drive_c/users/steamuser/Documents/`
   (ATS: `270880`).
2. In the game: Insert opens Haulx. Plugins: turn it on and allow its permissions. A plugin with
   `dev = true` shows only with Settings › Developer mode on.
3. Saving a file reloads the plugin within a second. Typing `reload` in Haulx's Console picks up a
   new folder.
4. Errors show on the plugin's page and in `Documents/<game>/haulx/logs/haulx.log`: read that
   file when the user reports a problem.

## Rules for a good plugin

- Keep each call short: no long loops per frame, no waiting. `haulx.http` answers in a callback, or,
  inside `haulx.task.spawn`, returns when the answer comes. Use `haulx.timer` for anything periodic
  rather than counting `dt` in `tick`.
- Draw while driving (`on_hud`) only what helps a driver, small and at the screen's edges; put
  everything else in the window (`on_ui`). Use the theme's colour names from the guide, not
  fixed colours, so it fits the player's theme.
- Text the player sees is in English, short, and says what happened or what to do.
- Remember state with `haulx.storage` (tables too, up to 1 MB). Use `haulx.fs` only for what the
  player takes out of the game (exports such as CSV) or what is too big for storage, and
  `haulx.fs.reveal` to show them where it is.
- Players move HUD widgets themselves. Keep each `ui:hud`/`ui:canvas` id the same between
  versions, and while `haulx.hud_editing()` is true draw a widget that is hidden at times as a
  placeholder, so it can be placed.
- Pictures and fonts go in the plugin's folder (`images/`, `fonts/`), small: a picture is drawn at
  most 2048 px a side. Ship a font only if its licence allows (the SIL Open Font License does,
  with its licence file).
- Tell the player what they would want to know without looking (a failure, something finished,
  a change they did not cause) with `haulx.notify`, Haulx's cards, not with text of your own on
  the HUD; not every step.
- A WebSocket (`haulx.ws`) or request can fail or close at any time: show it in the window and
  try again later, never in a loop every frame.
- Controls (`haulx.input`): take them only while the player asked for it, give them back on
  `input_lost`, and expect the player's own steering or pedals to end your hold at any moment.
- `haulx.game.multiplayer` is true under TruckersMP: there, follow its rules on automation and
  leave out what would break them.
- Hotkeys: let the player pick the key with a setting, defaulting to one the game does not use.
- Bump `version` when you change a plugin someone already has.

## Sharing it

The plugin is its folder: zip it. Players unpack it into their `plugins` folder and allow its
permissions when they turn it on. Leave out keys, tokens and anything private.
