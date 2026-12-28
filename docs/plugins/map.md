# The map

Haulx reads the game's map from its files at each game start. Any plugin can ask it where the truck
is, what is around, and how far it is from anywhere to anywhere, and put its own marks on Haulx's
maps. It needs no permission and `api = "2"` in `plugin.toml`.

Positions are world `x, z` in metres, the same as `t.position[1]` and `t.position[3]` in `tick`.

## When the map is ready

Reading the map takes a few seconds after the game starts. Until then the calls below return `nil`
or empty lists, so wait for the `"world"` event or check `haulx.world.ready()`:

```lua
function on_event(name, data)
    if name == "world" then
        haulx.log.info(#haulx.world.cities() .. " cities on the map")
    end
end
```

## Where the truck is

```lua
local here = haulx.world.here()
-- { country = "poland", country_name = "Poland", country_code = "PL",
--   city = "poznan", city_name = "Poznań", motorway = true }
```

`here()` is checked once a second. `city` is only set inside a city's area. The map has no borders,
so the country is that of the city the truck is in, or else of the nearest city: a few kilometres
from a border it can still say the neighbour.

Two events tell you when it changes:

```lua
function on_event(name, data)
    if name == "country" then
        haulx.notify.show({ title = "Welcome to " .. data.country_name })
    elseif name == "city" and data.city_name then
        haulx.log.info("Entering " .. data.city_name)
    end
end
```

`"city"` comes with `{}` when the truck leaves a city.

## What is around

```lua
for _, place in haulx.world.near({ "fuel", "parking" }, 20000) do
    print(place.kind, math.floor(place.distance), "m")
end
```

`near(kinds, radius, at)` lists what is within `radius` metres in a straight line (default 5000,
at most 50000) of `at` (default the truck), nearest first, at most 50. The kinds: `fuel`,
`parking`, `service`, `garage`, `dealer`, `recruitment`, `weigh`, `company`, `port` (ferries and
the train) and `city`. Companies and cities also have their names.

`haulx.world.countries()` and `haulx.world.cities()` list the whole map.

## Routes of your own

```lua
haulx.task.spawn(function()
    local route, err = haulx.world.route({ city = "berlin", company = "posped" }, { x = 1200, z = -3400 })
    if route then
        print(route.distance_km, route.time_min, #route.line)
    else
        print("no way: " .. err)
    end
end)
```

`route(from, to, opts)` works out a route without touching the player's navigation. Each end is a
point `{x, z}` (the roads nearest it) or a company `{city, company}`. `opts` can set `shortest` and
`ferries`; unset, they follow the player's navigation settings. Kilometres and minutes are what
Haulx's navigation would show, and `line` is the way as `{x, z}` points.

The route is worked out in the background. Inside `haulx.task.spawn` the call waits for it, as
above. Outside a task, give a callback: `haulx.world.route(a, b, nil, function(route, err) ... end)`.
A plugin has at most 2 routes being worked out at a time.

A point on a piece of road not joined to the rest (some port lanes are like that) has no route.

## Marks on Haulx's maps

```lua
haulx.world.mark("meet", { x = 1200, z = -3400, color = "warn", label = "Convoy meets here" })
haulx.world.line("plan", route.line, { color = "#3fb5ff", width = 12 })
haulx.world.clear("meet")   -- or haulx.world.clear() for all of yours
```

What you add shows on the Navigation map while driving and on the whole map in the menu, and on
any plugin's map drawn with `ui:nav_map`, `ui:draw_nav_map` or `ui:world_map`. The same `id`
moves or changes a mark. A plugin may have up to 200 marks and 20 lines of 2000 points; they go
away when the plugin stops. A label shows on the whole map.

## Trying it without the game

`haulx-dev run my_plugin --map "<game folder>"` reads the map from an installed ETS2 or ATS first,
so `haulx.world` answers as in the game. The scenario's `position` places the truck; set your own
in a scenario file to start where you need.
