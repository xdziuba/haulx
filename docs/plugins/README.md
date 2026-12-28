# Writing plugins

Everything Haulx does in the game is a plugin: Navigation, Autopilot and Radio are plugins, written
with the same API you get. A plugin is a folder with two files, and you need no compiler and no
build step.

```
my_speed/
├── plugin.toml   what the plugin is, its settings and its permissions
└── main.luau     the code
```

The code is [Luau](https://luau.org), a fast, typed dialect of Lua. If you have written Lua or
JavaScript, you can read it straight away.

## What a plugin can do

- **Read the game**: speed, limits, fuel, the job, lights, damage, position… every frame.
  [Callbacks and telemetry](callbacks.md)
- **Know the truck and the job**: each wheel and trailer, temperatures, warning lights, where the
  cargo goes and what a delivery paid. [Your truck and the job](truck-and-job.md)
- **Draw on the screen** while you drive: text, gauges, maps, pictures, anything, and the player
  puts it where they like. [Drawing on the screen](hud.md)
- **Have windows in the menu**, in the player's theme: lists, tabs, tables, menus, pictures and
  your own fonts. [Windows in the menu](windows.md)
- **Use the route**: the next turns, the lanes, the map, and where to drive.
  [Using the route](navigation.md)
- **Work with other plugins**: offer functions others call, call theirs, send and hear events,
  need another plugin. [Plugins together](together.md)
- **Know the map**: the country and city the truck is in, fuel and parkings around, routes of
  your own, and marks on Haulx's maps. [The map](map.md)
- **Drive the truck**: steer, press pedals and buttons. [Driving the truck](driving.md)
- **Go online and play sound**: web requests, WebSockets, radio streams, YouTube.
  [The internet](web.md), [Sound and music](sound.md)
- **Reach past the game**: a page for OBS or a phone, sign-in to Spotify or Twitch, Arduino
  dashboards, motion rigs over UDP, wheel and button-box buttons, Discord status.
  [Beyond the game](outside.md)
- **Talk to the player and keep things**: notifications, console commands, hotkeys, saved values,
  files, timers and code in several files. [Notifications, commands, keys, storage and files](toolbox.md)

## How plugins run

- Each plugin runs in its own Luau VM. If it fails, only it stops; the player sees the error and
  can start it again.
- Haulx calls your functions every frame: `tick` with the telemetry, `on_hud` to draw on the screen,
  `on_ui` while the menu is open.
- Save a file while the game runs and Haulx reloads the plugin within a second.

> [!IMPORTANT]
> Keep each call short. One call whose Luau code runs longer than 50 ms stops the plugin (time in
> Haulx's own calls, such as drawing, hardly counts). `perf` in the console shows each plugin's cost. For anything slow,
> such as web requests, use a callback or a [task](toolbox.md#tasks-that-wait): neither holds up
> the game.

A bigger plugin can split its code into files with `require("./lib/name")`: see
[Code in more than one file](toolbox.md#code-in-more-than-one-file).

## Where to start

1. [Your first plugin](getting-started.md): a speed widget with a setting, step by step.
2. [Testing your plugin](testing.md): `haulx-dev` runs it without the game.
3. The [API reference](api.md) when you need the exact name of something.

The [examples](https://github.com/xdziuba/haulx/tree/main/examples) are small plugins to copy from,
and the [built-in plugins](https://github.com/xdziuba/haulx/tree/main/plugins) use most of the API.
Or let [a coding agent](agents.md) write it with you.
