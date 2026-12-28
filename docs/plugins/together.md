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
turned on". It starts by itself once that plugin is turned on.

## The built-in Radio

Radio offers:

- `now_playing()`: `nil` when nothing plays, else `{ kind = "station", station, title, paused }`
  or `{ kind = "song", title, artist, album, paused }`;
- `toggle()`, `next()`, `previous()`: as the player's radio keys do.

And it sends `radio.track`, with what `now_playing()` gives, whenever it changes. The example
[`now_playing`](../../examples/now_playing) shows it on the screen.

## Trying it

`haulx-dev` runs one plugin; give it the others yours needs with `--with`:

```
haulx-dev run now_playing --with ../radio
```
