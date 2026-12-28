# Notifications, commands, keys and storage

Small parts most plugins need sooner or later.

## Notifications

Cards at the top left of the screen, with your plugin's name and icon, in the player's theme:

```lua
local id = haulx.notify.show({
    title = "Low on fuel",
    text = "62 km left. The nearest station is 14 km away.",
    kind = "warn",                    -- info, ok, warn or error
    actions = { "Drive there", "Dismiss" },
    time = 8,                         -- seconds; 0 stays until dismissed
})

function on_event(name, data)
    if name == "notification" and data.id == id and data.action == "Drive there" then
        haulx.nav.set_destination({ stop = "fuel" })
    end
end
```

- `progress = 0.4` adds a bar. A card with a bar stays until you dismiss it, unless it has a `time`.
- `haulx.notify.update(id, fields)` changes a card: it returns false once the card is gone.
- `haulx.notify.dismiss(id)` takes it away.

A plugin has at most five cards up; a new one pushes its oldest out.

> [!TIP]
> Notify about what the player would want to know without looking: a failure, a change they did not
> cause, something finished. Not about every step.

## Console commands

```lua
haulx.console.command("fuel", "how far the tank goes", function(args)
    return string.format("%.0f km of fuel left", range)
end)
```

The player types `fuel` in the [Console](../console.md). `args` holds the words after the name, and
what you return is shown. The name is one lowercase word, and not one of Haulx's own (`help`, `clear`,
`plugins`, `reload`, `on`, `off`). `help` lists it with your text.

## Hotkeys

```lua
function tick(t)
    local key = haulx.settings.get("key")
    if key ~= "None" and haulx.keys.pressed(key) then
        enabled = not enabled
    end
end
```

`haulx.keys.pressed(name)` is true in the frame the key went down; `haulx.keys.down(name)` while it is
held. Keys count only while the game has focus and the menu is closed.

Give the player a `key` setting rather than a fixed key: they click it and press the key they want.

> [!WARNING]
> The game sees the key too. The keys on offer (`Home`, `End`, `PageUp`, `PageDown`, `Pause`,
> `ScrollLock`, `F1`–`F12`, the number pad and `Insert`) are ones the game mostly leaves free, but a
> player can have bound them.

## Storage

```lua
local best = haulx.storage.get("best") or 0
haulx.storage.set("best", 1234)
haulx.storage.set("best", nil)  -- deletes it
```

Booleans, numbers and strings, kept in `data/<id>/storage.toml` between sessions. For a table, store
it as JSON: `haulx.storage.set("list", haulx.json.encode(list))`.

> [!NOTE]
> Settings and storage are different: settings are what the player chooses on your Settings tab
> (`haulx.settings.get`), storage is what your code remembers.
