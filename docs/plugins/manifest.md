# The manifest

`plugin.toml` tells Haulx what your plugin is, what it may do, and which settings it has. Haulx
reads it before any of your code runs.

```toml
id = "fuel_alarm"
name = "Fuel alarm"
version = "1.0.0"
description = "Warns you when the tank is nearly empty, with a sound and a card on screen."
summary = "Warns you before the tank runs dry"
author = "Your name"
icon = "M3 14 V3 H9 V14 Z M3 7 H9 M9 6 L12 8 V12 A1 1 0 0 0 14 12 V6"
color = "#B26A00"
api = "2"
permissions = ["audio"]

[why]
audio = "To play a short alarm when the fuel runs low."
```

## The keys

| Key | |
|---|---|
| `id` | the folder's name: lowercase letters, digits, `_` and `-` |
| `name` | shown in the plugin list, title bars and the dock |
| `version` | yours, shown on the About tab |
| `description` | the About tab |
| `summary` | one line under the name in the list; else the description's first sentence |
| `author` | shown as "by …" |
| `warning` | a caution boxed at the top of its Settings and About tabs: a beta, a risk |
| `icon` | a picture in the plugin's folder (`"icon.png"`: PNG, JPEG, WebP or GIF), or SVG path data on an 18×18 grid (`M L H V C A Z`) drawn as white lines on the plugin's tile |
| `color` | `#RRGGBB` for that tile; unset, one is picked from the id |
| `api` | `"2"`, the API version these pages describe. Plugins made for `"1"` still run |
| `permissions` | what it asks for: see below |
| `[why]` | why it needs each permission, in the player's words |
| `entry` | the code file, `main.luau` by default |
| `requires` | plugins that must run first, `["radio>=0.5", "mylib"]`: see [Plugins together](together.md) |
| `library` | `true` for a library: no switch, window or HUD, it runs while a plugin that is on requires it. See [Writing a library](together.md#writing-a-library) |
| `dev` | `true` for test plugins: hidden unless Developer mode is on |
| `[game_widgets]` | the game's own HUD widgets it replaces: see below |
| `[settings.<key>]` | a setting: see below |

> [!TIP]
> A good `icon` and `color` make your plugin easy to find in the list and the dock. The easiest
> is a picture: a square PNG of 128×128 pixels or more next to `plugin.toml`, with `icon =
> "icon.png"`. It fills the tile, rounded like the others (cut square from its middle if it is
> not), and shows over `color` where it is see-through. For white lines like the built-in
> plugins', draw the icon in any vector editor on an 18×18 canvas and copy the path's `d`.

## Permissions

Reading telemetry and drawing need no permission. The rest do:

| Permission | For |
|---|---|
| `net` | `haulx.http`, `haulx.ws`, and streams in `haulx.audio` |
| `audio` | `haulx.audio` |
| `youtube` | `haulx.youtube`, and `youtube:` songs in `haulx.audio` |
| `input.steering` | `haulx.input.acquire("steering")` |
| `input.pedals` | `haulx.input.acquire("pedals")` |
| `input.buttons` | `haulx.input.press` |
| `fs.assets` | reading the game's own files |
| `game.hud` | `[game_widgets]` |
| `nav.destination` | `haulx.nav.set_destination`, `set_stops`, `set_options` |
| `server`, `server.lan` | `haulx.server`: a page on this computer, and for phones on the network |
| `serial` | `haulx.serial` |
| `udp`, `udp.lan` | `haulx.udp`: this computer, and other machines on the network |
| `controllers` | `haulx.controllers` |
| `discord` | `haulx.discord` |

The player sees them, with your `[why]` lines, when they turn the plugin on. If a new version asks
for more, Haulx asks again. A call without its permission fails with an error.

> [!IMPORTANT]
> Ask only for what you use, and say why in plain words. Players turn down plugins that ask for
> more than they seem to need.

## Settings

Each `[settings.<key>]` becomes a row on the plugin's Settings tab, in the order of the file. Haulx
draws it, saves it, and gives it to your code with `haulx.settings.get(key)`.

```toml
[settings.warn_at]
group = "Alarm"
label = "Warn below"
hint = "Kilometres of fuel left"
type = "number"
min = 20
max = 200
step = 10
unit = "km"
default = 60

[settings.sound]
group = "Alarm"
label = "Sound"
type = "enum"
values = ["Beep", "Bell", "None"]
default = "Beep"

[settings.card]
group = "Alarm"
label = "Show a card on screen"
type = "bool"
default = true

[settings.key]
group = "Keys"
label = "Silence it"
hint = "Click, then press the key you want"
type = "key"
default = "None"
```

| Type | Takes |
|---|---|
| `bool` | a switch |
| `number` | `min`, `max`, and optionally `step` and `unit` |
| `enum` | `values`: up to three short ones show as buttons, more as a list |
| `key` | a key name such as `"Num5"`, or `"None"` |
| `serial_port` | nothing more: the player picks one of the computer's serial ports, for `haulx.serial` |
| `controller_button` | nothing more: the player clicks it and presses a button on a wheel, button box or pad, for `haulx.controllers` |

Every setting takes `label` and `default`, and optionally `group` (a heading; settings with the same
group go together) and `hint` (a line under the label). When the player changes one, your plugin
gets `on_event("settings", { key = ... })`.

## Replacing the game's widgets

A plugin that shows something the game already shows can hide the game's own widget. This needs
`game.hud`:

```toml
permissions = ["game.hud"]

[game_widgets]
hide = ["navigation", "job"]
when = "replace_game_panel"   # optional: a bool setting that turns this on and off
```

You can hide `navigation`, `job`, `damage`, `finances`, `messages` and `audio`. The game reads these
before plugins load, so Haulx changes them in the player's profiles as the game closes: the change
shows from the next game start. Once no running plugin asks, they come back the same way.
