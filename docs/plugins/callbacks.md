# Callbacks and telemetry

Your plugin is a script of global functions. Haulx calls the ones you define, and you leave out the
rest.

## Callbacks

| Function | When |
|---|---|
| `on_load()` | once, after the code is loaded |
| `on_enable()` | when the plugin is turned on |
| `on_disable()` | when it is turned off, reloaded, or the game closes |
| `tick(t, dt)` | every frame: `t` is the telemetry, `dt` the seconds since the last frame |
| `on_hud(ui)` | every frame: draw on the screen |
| `on_ui(ui)` | every frame while the menu is open: draw windows |
| `on_event(name, data)` | when something happens: see below |

Code outside functions runs once, when the plugin loads: a good place for your state.

```lua
local deliveries = haulx.storage.get("deliveries") or 0

function on_event(name, data)
    if name == "gameplay" and data.id == "job.delivered" then
        deliveries += 1
        haulx.storage.set("deliveries", deliveries)
    end
end
```

## Events

| `name` | `data` | when |
|---|---|---|
| `"paused"`, `"started"` | | the game pauses or goes on |
| `"gameplay"` | `id`, such as `"job.delivered"` | a gameplay event from the game |
| `"configuration"` | `id`, such as `"job"` | the game's configuration changed: a new job, a new truck |
| `"settings"` | `key` | the player changed one of your settings |
| `"input_lost"` | `lease`, `reason` | the player took the wheel or pedals back: see [Driving](driving.md) |
| `"notification"` | `id`, `action` | the player clicked a button on your notification |

## Telemetry

`tick` gets a table with what the game reports this frame. Units are SI unless noted: speeds in
metres per second (× 3.6 for km/h, × 2.237 for mph).

| Field | |
|---|---|
| `speed` | m/s, negative when reversing |
| `speed_limit` | m/s, 0 where there is none |
| `cruise_control` | m/s, 0 when it is off |
| `engine_rpm`, `gear`, `displayed_gear` | |
| `parking_brake` | bool |
| `input`, `effective` | `steering`, `throttle`, `brake`, `clutch`: what the player does, and what the truck gets |
| `fuel` | litres; `fuel_range`: km |
| `rest_stop_min` | game minutes until the driver must sleep; 0 or less: now, or fatigue is off |
| `odometer` | km |
| `position` | `{ x, y, z }` in world metres |
| `orientation` | `{ heading, pitch, roll }` |
| `nav_distance`, `nav_time` | the game's own route advisor: metres and seconds |
| `left_blinker`, `right_blinker`, `low_beam`, `high_beam`, `wipers` | bools |
| `truck_wear`, `trailer_wear` | the worst part, 0 to 1 |
| `cargo_damage` | 0 to 1 |
| `paused` | bool |
| `game_time_min` | the game's clock, in minutes |
| `frame` | a counter |
| `job` | nil without one, else `city`, `company`, `cargo`, `cargo_mass` (kg), `income` (EUR in ETS2, USD in ATS), `delivery_time` (game minutes, as `game_time_min`), `planned_km` |

> [!TIP]
> Keep the telemetry you need in locals in `tick`, and draw from them in `on_hud`. `t` is only
> valid during the call.

```lua
local speed, limit = 0, 0

function tick(t, dt)
    speed, limit = t.speed, t.speed_limit
end
```

## About the game

`haulx.game.id` is `"eut2"` or `"ats"`, `haulx.game.name` the game's name, and
`haulx.game.multiplayer` is true under TruckersMP.

## Logging

`haulx.log.info(msg)`, `.ok`, `.warn` and `.error` write to the Console and to `logs/haulx.log`.
`print` is `info`. `ok` is for something finished, shown green under the Console's Done filter.
