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
- **Draw on the screen** while you drive: text, gauges, maps, anything.
  [Drawing on the screen](hud.md)
- **Have a window in the menu**, in the player's theme, with lists, tabs and buttons.
  [Windows in the menu](windows.md)
- **Use the route**: the next turns, the lanes, the map, and where to drive.
  [Using the route](navigation.md)
- **Drive the truck**: steer, press pedals and buttons. [Driving the truck](driving.md)
- **Go online and play sound**: web requests, WebSockets, radio streams, YouTube.
  [The internet](web.md), [Sound and music](sound.md)
- **Talk to the player**: notifications, console commands, hotkeys and saved values.
  [Notifications, commands, keys and storage](toolbox.md)

## How plugins run

- Each plugin runs in its own Luau VM. If it fails, only it stops; the player sees the error and
  can start it again.
- Haulx calls your functions every frame: `tick` with the telemetry, `on_hud` to draw on the screen,
  `on_ui` while the menu is open.
- Save a file while the game runs and Haulx reloads the plugin within a second.

> [!IMPORTANT]
> Keep each call short. One call that runs longer than 50 ms stops the plugin. Use callbacks for
> anything slow, such as web requests: they never wait.

> [!NOTE]
> `require` is not available: a plugin is one code file. Use local functions and tables to
> organise it.

## Where to start

1. [Your first plugin](getting-started.md): a speed widget with a setting, step by step.
2. [Testing your plugin](testing.md): `haulx-dev` runs it without the game.
3. The [API reference](api.md) when you need the exact name of something.

The [examples](https://github.com/xdziuba/haulx/tree/main/examples) are small plugins to copy from,
and the [built-in plugins](https://github.com/xdziuba/haulx/tree/main/plugins) use most of the API.
Or let [a coding agent](agents.md) write it with you.
