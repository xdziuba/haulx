# Notifications, commands, keys, storage and files

Small parts most plugins need sooner or later. Further down: code in more than one file, timers,
tasks that wait, and files of your own.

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

Booleans, numbers, strings and tables of them, kept in `data/<id>/storage.toml` between sessions,
at most 1 MB a plugin:

```lua
haulx.storage.set("trip", { km = 512, stops = { "Kiel", "Berlin" } })
local trip = haulx.storage.get("trip")   -- the same table back
```

> [!NOTE]
> Settings and storage are different: settings are what the player chooses on your Settings tab
> (`haulx.settings.get`), storage is what your code remembers.

## Code in more than one file

```lua
-- main.luau
local fmt = require("./lib/format")
print(fmt.km(2500))

-- lib/format.luau
local M = {}
function M.km(m) return ("%.1f km"):format(m / 1000) end
return M
```

Paths start with `./` and are relative to the plugin's folder; `.luau` may be left out. Each file runs
once, and every `require` of it gets the same value. Saving any file of the plugin reloads it.

## Timers

```lua
local id = haulx.timer.every(30, save)               -- every 30 s
haulx.timer.after(5, function() print("later") end)  -- once, in 5 s
haulx.timer.after(60, rest, { game = true })         -- 60 s of play, not counting pauses
haulx.timer.cancel(id)
```

## Tasks that wait

A task is a function that can stop and go on later without holding up the game:

```lua
haulx.task.spawn(function()
    local res, err = haulx.http.get("https://example.com/rates.json")   -- no callback: waits
    if not res then return haulx.log.warn(err) end
    rates = haulx.json.decode(res.body)
    haulx.task.wait(2)                                                  -- seconds
    print("two seconds later")
end)
```

`haulx.task.wait` and `haulx.http` without a callback work only inside a task.

> [!NOTE]
> Timers and tasks run each frame just before `tick`, and all of them together get the same 50 ms
> as any other call. An error in one stops the plugin, with the line it happened on. They end with
> the plugin: turning it off or saving a file clears them.

## Files

A plugin can keep files of its own in `data/<id>/files/`: exports, logs, anything too big for
storage. No permission is needed, because a plugin reaches only its own folder (at most 100 MB).

```lua
haulx.fs.write("trips/2026-12.csv", "date,km\n")     -- folders are made as needed
haulx.fs.append("trips/2026-12.csv", "28 Dec,512\n")
local text = haulx.fs.read("trips/2026-12.csv")        -- nil when it is missing
for _, name in haulx.fs.list("trips") do print(name) end   -- folders end with "/"
haulx.fs.exists("trips/2026-12.csv")
haulx.fs.remove("trips/old.csv")
haulx.fs.reveal("trips")                               -- opens the folder for the player
```

Paths use `/` and stay inside the folder: `..` and drive letters are errors. The
[Trip log](../../examples/trip_log) example writes a CSV file a month and opens the folder from a button.
