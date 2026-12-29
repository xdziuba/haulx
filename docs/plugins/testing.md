# Testing your plugin

`haulx-dev` runs one plugin without the game. It plays telemetry from a scenario, as if you
were driving, and then tells you what the plugin did and shows you pictures of it. It is a
plain command-line program, so a coding agent can use it as well as you can.

## Getting it

Each [release](https://github.com/xdziuba/haulx/releases) has `haulx-dev-windows.exe` and
`haulx-dev-linux`, and `SHA256SUMS.txt` to check them against. Rename it to `haulx-dev` (or
`haulx-dev.exe`) and put it somewhere on your PATH, or next to your plugins. It does not need
the game, or Haulx installed.

## Commands

| | |
|---|---|
| `haulx-dev new <folder>` | a plugin to start from: the folder's name is its id |
| `haulx-dev check <folder>` | loads it and reports problems in the manifest or the code |
| `haulx-dev run <folder>` | plays a scenario and reports what happened |
| `haulx-dev api` | the API of this version, as `haulx.d.luau` |
| `haulx-dev docs` | the [API reference](api.md) of this version |
| `haulx-dev scenarios` | the built-in scenarios, and how to write one |

`run` takes:

- `--scenario parked|drive|job|night|<file.toml>`: what happens (default `drive`, 60 s);
- `--shot 5,20`: pictures of the screen at these seconds (default: at the end);
- `--window`, `--settings`: pictures of the plugin's window and of its settings page;
- `--hud-edit`: the HUD as the player sees it while arranging it (`haulx.hud_editing()` is true);
- `--with ../radio,../mylib`: other plugins to run next to yours, for one that `requires` or calls
  them (they get the permissions they ask for);
- `--map "<game folder>"`: read the map from an installed game first, so `haulx.world` and
  `haulx.nav` answer as in the game (the scenario's `position` places the truck);
- `--set key=value`: a setting, as the player would set it (a `serial_port` set to a
  pseudo-terminal such as `/dev/pts/3` lets a script stand in for the device);
- `--realtime`: play at the game's pace instead of as fast as possible, to open a plugin's
  `haulx.server` page or send it UDP while it runs;
- `--deny net,audio`: refuse permissions, to see what the player sees then;
- `--multiplayer`: your plugin sees TruckersMP (`haulx.game.multiplayer` is true), and
  `haulx.traffic` gives three players around the truck: one 40 m ahead on its lane, a little
  slower, one beside it on the left and one coming the other way.
- `--game ats`, `--seconds 10`, `--out <folder>`, `--json`.

```
$ haulx-dev run fuel_alarm --scenario night --shot 5
PROBLEMS  Fuel alarm (fuel_alarm), 20.0 s: failed

FAILED at 0.02 s:
  runtime error: fuel_alarm/main.luau:14: attempt to compare nil < number
...
```

It runs at full speed: a minute of driving takes about a second. The exit status is 0 when the
plugin ran without errors, 1 when it failed or logged an error, and 2 when the command line was
wrong.

## Scenarios

A scenario is a TOML file of moments. Each `[[at]]` has a time `t` in seconds and telemetry
fields, named and measured as in `haulx.telemetry` (`speed` in m/s, `fuel` in litres…). Numbers
blend from one moment to the next, and the rest holds until a later moment changes it.

```toml
seconds = 30

[[at]]
t = 0
speed = 22.0
fuel = 40.0
fuel_range = 120.0

[[at]]
t = 10
fuel = 8.0
fuel_range = 25.0
events = ["job.delivered"]   # also "configuration:job", "paused", "started"
press = ["F9"]               # a key, for haulx.keys
commands = ["fuel status"]   # a console command, for haulx.console
job = { city_name = "Szczecin", company_name = "Stokes", cargo = "Concrete stairs" }
```

An event can carry the game's values, as it does in the game:

```toml
[[at]]
t = 12
events = [{ name = "player.fined", amount = 250, offence = "speeding_camera" },
          { name = "refuel", litres = 300 }]
truck = { brand = "Volvo", name = "FH16", wheels = 10 }   # haulx.truck(); a two-axle Scania when unset
trailers = [{ cargo_damage = 0.02, body = "curtainside" }]
lights = { hazard = true }
```

`haulx-dev scenarios` prints the built-in `drive` scenario as a longer example. The report lists the
files the plugin wrote with `haulx.fs`; they are in the output folder under `data/data/<id>/files/`.

## A drive from the game

A scenario can also be a real drive. In the game, type `record` in the Haulx console, drive, and
type `record` again. The drive is saved as a scenario in `Documents/<game>/haulx/recordings/`,
a moment every half second with the game's events:

```
haulx-dev run my_plugin --scenario "…/haulx/recordings/drive-1767000000.toml"
```

Your plugin then sees the drive as it happened, as many times as you like, without driving it
again. A recording stops by itself after two hours. It holds where you drove, so look before
you share one.

## What it can't do

- It has no map of the game, so `haulx.nav` finds nothing.
- The controls a plugin sends are listed in the report, but no truck moves. Test steering and
  driving in the game.
- `haulx.http` really goes to the internet, and `haulx.audio` really plays. The scenario runs faster
  than real time, but waits for each web request's answer (up to 20 s) before the next frame.

So test in the game before you share a plugin: put its folder in
`Documents/<game>/haulx/plugins/`, turn it on in the Haulx menu, and type `reload` in the
Console after you change it. With *Settings › Developer mode* on, the plugin's **About** tab
shows what it costs per frame, its memory, timers, tasks, the events it listens to, its exports
and its storage.

## With a coding agent

The repository has a skill that teaches coding agents (Claude Code, and others that read
`SKILL.md` skills) to write Haulx plugins and to test them with `haulx-dev`. In Claude Code:

```
/plugin marketplace add xdziuba/haulx
/plugin install haulx@haulx
```

Then ask for the plugin you want. For other agents, see [`agent-plugin/`](../../agent-plugin).
