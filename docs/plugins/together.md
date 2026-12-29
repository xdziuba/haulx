# Plugins together

Each plugin runs on its own, but plugins can use each other. One plugin offers functions and others
call them; any plugin can send events that the others hear; and a plugin can say it needs another.
That is how a small library plugin can serve many others, or how your plugin can show what the
built-in Radio plays. None of it needs a permission; it needs `api = "2"`.

Only plain data goes from one plugin to another: text, numbers, booleans, and tables of those,
up to 1 MB at a time. It is copied, so changing it on one side does not change the other.
Functions cannot be passed.

## Offering functions

Put what others may call in a global table named `exports`:

```lua
local stops = {}

exports = {}

function exports.add_stop(name, x, z)
    table.insert(stops, { name = name, x = x, z = z })
    return #stops
end

function exports.stops()
    return stops
end
```

When another plugin calls one, it runs in your plugin, with your permissions and your time limit.
So export only what is safe for any plugin to call.

## Calling another plugin

```lua
local planner = haulx.plugin("planner")
if planner then
    local count = planner.call("add_stop", "Lunch", 1200, -3400)
end
```

`haulx.plugin(id)` gives a running plugin as `{ id, name, version, call }`, or `nil` when it is not
installed or is turned off. `call(name, ...)` runs its `exports[name]` straight away and returns
what that returns.

If it fails, the error is yours, `"planner.add_stop: ..."`. The other plugin may be turned off at
any time, so call it in a `pcall` when that matters:

```lua
local ok, count = pcall(function() return haulx.plugin("planner").call("add_stop", "Lunch", 1200, -3400) end)
```

A plugin can be called once it has started, not while its own `main.luau` is still running for
the first time. `haulx.plugins()` lists the running plugins, each `{ id, name, version }`.

## Events between plugins

```lua
-- in the plugin "tacho"
haulx.events.emit("break_due", { minutes = 15 })
```

```lua
-- in any other plugin
haulx.events.on("tacho.break_due", function(data, from)
    haulx.notify.show({ title = "Break in " .. data.minutes .. " min" })
end)
```

An event is named after the plugin that sent it, `tacho.break_due` here, so no plugin can send one
in another's name. Every running plugin gets it at the start of the next frame.
`haulx.events.off(name)` removes your handlers for it (or `off(name, fn)` just one). All plugins
together can send up to 1000 events a frame.

## Needing another plugin

```toml
# plugin.toml
requires = ["radio>=0.5", "planner"]
```

Haulx then starts the plugins you need before yours. While one of them is turned off, missing or
older, your plugin does not start, and the player sees why: "needs the plugin radio 0.5 or newer
turned on". It starts by itself once that plugin is turned on. A library you require is started
for you (see below), so the player never turns it on.

## Writing a library

A library is a plugin other plugins use, with no window and no HUD of its own: a client for a web
service, shared maths, a list of places. Say so in its `plugin.toml`:

```toml
id = "sheets"
name = "Sheets"
version = "0.1.0"
api = "2"
library = true
summary = "Reads and writes shared spreadsheets, for other plugins"
permissions = ["net"]
```

and put what it offers in `exports`, as above. A call returns straight away, so a library that
reads the web keeps what it got and hands that out:

```lua
local rows = {}

local function refresh()
    haulx.http.get("https://sheets.example.com/jobs", function(res, err)
        if res and res.status == 200 then
            rows = haulx.json.decode(res.body)
        end
    end)
end

refresh()
haulx.timer.every(60, refresh)

exports = {}

function exports.rows()
    return rows
end
```

Answer at once, with what you have: a call cannot wait for the web. When something new arrives,
send an event (`haulx.events.emit("updated", { what = "rows" })`), so the plugins using you call
again then, not every frame: each call copies its answer from one plugin to the other.

The player does not switch a library on or off. Haulx starts it while a plugin that is on
`requires` it, and stops it when none does. It is listed under **Libraries** in the Plugins page,
with the plugins using it, and keeps its own Settings and About tabs: a library's settings (a
server, a key) are set there, once, for every plugin that uses it. Its permissions are asked the
first time a plugin needs it. Haulx does not call a library's `on_ui` or `on_hud`, and it has no
place in the dock; `tick`, timers, events and everything else work as in any plugin.

> [!TIP]
> Give authors hints: put a `types/sheets.d.luau` in your library with the types of what `call`
> returns, and say in your README how to use it.

In the catalogue, mark it `"library": true`. A plugin that lists it in `requires` installs it
too: see [Sharing your plugin](sharing.md#in-the-catalogue).

## The built-in Radio

Radio offers:

- `now_playing()`: `nil` when nothing plays, else `{ kind = "station", station, title, paused }`
  or `{ kind = "song", title, artist, album, paused }`;
- `toggle()`, `next()`, `previous()`: as the player's radio keys do.

And it sends `radio.track`, with what `now_playing()` gives, whenever it changes. The example
[`now_playing`](../../examples/now_playing) shows it on the screen.

## TruckersMP data

Haulx comes with a library, `truckersmp`, that reads TruckersMP's public
[web API](https://docs.truckersmp.com/web-api/). Put `requires = ["truckersmp"]` in your
`plugin.toml`; it asks the player for `net` the first time. It is not made by TruckersMP.

- `servers()`: every server, `{ name, shortname, game, online, players, queue, maxplayers,
  speedlimiter, collisions, promods, event, ... }`;
- `player(id)`: a player by TruckersMP ID or SteamID64, `{ name, avatar, joinDate, banned,
  bannedUntil, groupName, vtc = { id, name, tag, inVTC }, ... }`; `bans(id)`: their last bans;
- `events()`: `{ featured, today, now, upcoming }`, lists of events `{ name, server, departure,
  arrive, start_at, url, ... }` without their descriptions;
- `vtc(id)`, `vtc_members(id)`, `vtc_events(id)`: a virtual company, its members and events;
- `game_time()`: the time on TruckersMP's servers, in minutes of game time;
- `players_near([radius])`: the other players within `radius` metres (default 1000, at most
  3000) of the truck, nearest first, `{ name, mp_id, x, z, distance, heading, live, speed, time }`,
  `heading` in turns as the telemetry's. Near the truck they are live from the TruckersMP client
  (`live = true`, with `speed` in m/s, as [`haulx.traffic`](api.md#haulxtraffic-api--2) gives
  them); further out they come from TruckersMP's live map, a few seconds late, with its `time`.
  Empty out of TruckersMP;
- `self()`: the player on TruckersMP, `{ mp_id, name, server }`, or `nil` while not known; give
  `mp_id` to `player()` for their profile. `server`, the id `servers()` gives, is known only from
  the TruckersMP client;
- `error(what, [id])`: why the last read failed, if it did.

Each gives what it has, or `nil` the first time, and sends `truckersmp.updated`
(`{ what = "player", id = 1 }`, with `error` when it failed) once the answer is in. The fields
are TruckersMP's own, as their documentation names them. Answers are kept for a minute
(servers) to ten (players and companies), and the library asks for one thing a second at most.

The players around come from the tracker behind TruckersMP's live map, which is not part of
their documented API: they are a few seconds late, and may stop coming if the tracker changes.
The library reads the area around the truck every 5 s while a plugin asks for them (and stops
30 s after the last call), sends `truckersmp.updated` with `{ what = "players" }`, and finds the
player (`self`) as the one on the map where the truck is. The player can turn it off with
**Players around** in the library's settings.

```lua
local tmp = haulx.plugin("truckersmp")
local servers = tmp.call("servers") or {}

haulx.events.on("truckersmp.updated", function(d)
    if d.what == "servers" then servers = tmp.call("servers") or servers end
end)
```

## Trying it

`haulx-dev` runs one plugin; give it the others yours needs with `--with`:

```
haulx-dev run now_playing --with ../radio
```

Libraries go in `--with` the same way.
