# Your first plugin

This guide takes you from an empty folder to a plugin that shows your speed, has a setting and
remembers a value. You need Haulx installed and a text editor. You do not need to compile
anything.

## 1. Make the folder

Plugins live in `Documents/<game>/haulx/plugins/`, where `<game>` is `Euro Truck Simulator 2`
or `American Truck Simulator`. On Linux with Proton the folder is inside the game's prefix:
`~/.local/share/Steam/steamapps/compatdata/227300/pfx/drive_c/users/steamuser/Documents/`
(ATS: `270880` instead of `227300`). *Settings › Open data folder* in the menu opens it for you.

Make a folder whose name is your plugin's id: lowercase letters, digits, `_` and `-`, for example
`my_speed`.

## 2. Write the manifest

`my_speed/plugin.toml` tells Haulx what the plugin is:

```toml
id = "my_speed"
name = "My speed"
version = "0.1.0"
description = "Shows my speed in the corner of the screen."
api = "2"
permissions = []
```

`id` must be the same as the folder's name. `api = "2"` is the version of the plugin API this
guide describes.

## 3. Write the code

`my_speed/main.luau`:

```lua
local speed = 0

function tick(t, dt)
    speed = t.speed -- metres per second
end

function on_hud(ui)
    local w, h = ui:display_size()
    ui:hud("speed", w - 40, 120, function()
        ui:text(string.format("%.0f km/h", speed * 3.6))
    end, { pivot = { 1, 0 } })
end
```

Haulx calls `tick` every frame with the game's telemetry, and `on_hud` every frame to draw on
the screen. `ui:hud` draws a small window without a frame. The pivot `{1, 0}` puts its top-right
corner at the point you give, so the text stays clear of the screen's edge.

## 4. Turn it on

If the game is running, open the Haulx menu, go to **Console** and type `reload`. Haulx then
finds new plugin folders. Otherwise just start the game. Your plugin appears in **Plugins**:
turn it on there, and your speed shows on screen.

From now on, save `main.luau` while the game runs and Haulx reloads the plugin within a second.
If the code has an error, the plugin stops, and the error shows in the Plugins tab and in the
Console. Fix it and save again.

## 5. Add a setting

Settings get a page in the menu without any code of yours. Add to `plugin.toml`:

```toml
[settings.unit]
label = "Speed unit"
type = "enum"
values = ["km/h", "mph"]
default = "km/h"
```

and read it in `main.luau`:

```lua
function on_hud(ui)
    local mph = haulx.settings.get("unit") == "mph"
    local value = speed * (mph and 2.23694 or 3.6)
    local w, h = ui:display_size()
    ui:hud("speed", w - 40, 120, function()
        ui:text(string.format("%.0f %s", value, mph and "mph" or "km/h"))
    end, { pivot = { 1, 0 } })
end
```

The plugin's page in **Plugins** now has a Settings tab with this choice. Haulx saves it for you.

## 6. Remember something

`haulx.storage` keeps values between game sessions:

```lua
local top = haulx.storage.get("top") or 0

function tick(t, dt)
    speed = t.speed
    if speed > top then
        top = speed
        haulx.storage.set("top", top)
    end
end
```

## 7. A window in the menu

`on_ui` runs while the Haulx menu is open. Windows you draw there get Haulx's title bar and the
player's theme, and the player can put them away in the dock:

```lua
function on_ui(ui)
    ui:window("My speed", { w = 260, h = 120 }, function()
        ui:text(string.format("Top speed: %.0f km/h", top * 3.6))
        if ui:button("Reset") then
            top = 0
            haulx.storage.set("top", nil)
        end
    end)
end
```

## 8. Asking for permissions

Reading telemetry and drawing need no permission. To use the internet, play sounds, steer,
press pedals or buttons, hide the game's widgets or set Navigation's destination, list what you
need in `permissions`, and say why in `[why]`:

```toml
permissions = ["net"]

[why]
net = "To fetch the weather at your destination."
```

When the player turns the plugin on, Haulx shows them what it asks for and your reasons.
If a new version asks for more, Haulx asks again. A call that needs a permission the plugin
does not have fails with an error.

## 9. Autocompletion in your editor

[`types/haulx.d.luau`](../../types/haulx.d.luau) describes the whole API. In VS Code, install
the *Luau Language Server* extension and add to `.vscode/settings.json`:

```json
{
    "luau-lsp.types.definitionFiles": ["path/to/haulx.d.luau"],
    "luau-lsp.platform.type": "standard"
}
```

## 10. Testing it without the game

`haulx-dev`, in each release, runs your plugin outside the game: `haulx-dev run my_speed
--scenario drive --window` drives for a minute in about a second, then lists what the plugin
logged and any error, and saves pictures of what it drew. See
[Testing your plugin](testing.md).

## 11. Sharing it

Your plugin is its folder. Zip the folder, and the player unpacks it into their `plugins`
folder. Give it an icon and a colour in the manifest so it is easy to find in the menu and the
dock (`icon`, `color`: see the [API reference](api.md#manifest)).

## Where next

- The guides: [the manifest](manifest.md), [callbacks and telemetry](callbacks.md),
  [windows](windows.md), [drawing on the screen](hud.md), [the route](navigation.md),
  [driving](driving.md), [the internet](web.md), [sound](sound.md).
- [Plugin API reference](api.md): every callback, call and manifest key.
- [`examples/`](../../examples): small plugins showing sound, the internet, steering and the
  cruise control.
- [`plugins/`](../../plugins): Navigation, Autopilot and Radio, the plugins that come with
  Haulx. They use most of the API.

Some rules worth knowing:

- Each plugin runs on its own. One call that takes longer than 50 ms stops the plugin, so keep
  `tick` and `on_hud` quick, and use `haulx.http` callbacks rather than waiting.
- A bigger plugin can split its code into files: `require("./lib/name")`. See [the toolbox](toolbox.md#code-in-more-than-one-file).
- The player always wins: if they steer or press a pedal, a plugin's hold on the controls ends.
