# Using the route

Haulx works out its own route from the game's map files, once a second, and any plugin can read it.
Reading needs no permission; choosing where to go needs `nav.destination`.

## Is there a route?

```lua
local status = haulx.nav.status()
-- "loading the map…", "ready", "ready, no job", "no route", "off the road network", …
```

At each game start Haulx reads the map, which takes a few seconds. Until then the calls below return
nil or empty lists.

## The next turns

```lua
function on_hud(ui)
    local route = haulx.nav.route()
    if not route then return end
    local turn = route.turns[1]
    ui:hud("next", 24, 24, function()
        ui:icon("turn_" .. turn.kind, 48, "accent")
        ui:same_line(12)
        ui:text(string.format("%.1f km", turn.distance_km))
    end)
end
```

`haulx.nav.route()` gives:

- `distance_km` and `time_min` left;
- `destination`: the city and company, by name;
- `turns`: the next few, nearest first, always ending with `arrive`. Each has a `kind` (`left`,
  `right`, `slight_left`, `slight_right`, `keep_left`, `keep_right`, `uturn`, `roundabout`, `ferry`,
  `via`, `arrive`), `distance_km`, `angle`, the roundabout `exit`, and `lanes` where some lanes do not
  go the route's way;
- `rerouted_s`: seconds since the truck last left the route.

> [!TIP]
> Every turn kind has an icon: `ui:icon("turn_" .. turn.kind, ...)`. Roundabouts have four,
> `turn_roundabout_right`, `_straight`, `_left` and `_back`: pick one by the turn's `angle`.

Distances are as the game shows them, with its map scale; times in game minutes. A turn's `metres`
is the real distance in the world, to drive by.

## Maps

`ui:draw_nav_map(x, y, w, h, opts)` on a canvas, or `ui:nav_map(w, h, opts)` in a window, draws the
roads around the truck, heading up, with the route. Navigation's own widget is this map:

```lua
ui:draw_nav_map(0, 0, 300, 280, {
    range = 250,       -- metres across, at the truck
    tilt = 0.8,        -- 0 flat, 1 tilted in 3D
    truck_at = 0.72,   -- where the truck sits, from the top
    chevrons = true,   -- arrows along the route
    route = "#2F7CF6",
    rounding = 16,
})
```

Colours you leave out follow the player's theme. The [reference](api.md#haulxnav) lists every option.

`ui:world_map(id, w, h, opts)` in a window draws the whole map, which the player drags and zooms. It
returns the world point the player right-clicked.

## Choosing where to go

With `nav.destination`:

```lua
haulx.nav.set_destination({ city = "berlin", company = "tradeaux" }) -- tokens, from places()
haulx.nav.set_destination({ x = 1234, z = -5678 })                   -- the road nearest a point
haulx.nav.set_destination({ stop = "fuel" })                         -- or "rest": nearest, by road
haulx.nav.set_destination(nil)                                       -- back to the job's
```

`haulx.nav.places()` lists every company one can drive to, with its city, names and position.
`haulx.nav.set_stops(list)` puts stops on the way; each comes off the list as the truck reaches it.
`haulx.nav.set_options({ shortest = true, ferries = false })` changes how routes are picked, for every
plugin: use it only for a setting the player chose.

> [!IMPORTANT]
> The destination is shared: Navigation, the console and your plugin all set the same one. Set it
> when the player asked for it, not on your own.

## Lanes

`haulx.nav.lane()` gives the lane the truck is in: how far it is from the lane's middle, which lane
of how many, and points along the lane's middle ahead, following the route. `haulx.nav.ahead(metres)`
gives points along the route. These are what Autopilot steers by. They do not include other traffic.
