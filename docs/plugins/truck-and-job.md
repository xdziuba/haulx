# Your truck and the job

Besides speed and fuel, the game reports a lot about the truck, its trailers and the job: the
dashboard's warning lights, temperatures and pressures, each wheel, each trailer, where the cargo
was picked up and what a delivery paid. This page shows what is there and how to use it. Names and
types are in the [API reference](api.md#telemetry-t-in-tick) and in `haulx.d.luau`.

## The dashboard

These are in the telemetry `tick` gets, every frame:

```lua
function tick(t, dt)
    if t.warnings.oil or t.oil_temp > 120 then
        -- oil pressure warning, or the oil is too hot
    end
    if t.lights.hazard then ... end
end
```

| Field | |
|---|---|
| `engine_on`, `electric_on` | bools |
| `retarder` | level now, 0 when off; `haulx.truck().retarder_steps` is the highest |
| `motor_brake`, `differential_lock`, `lift_axle` | bools |
| `hshifter_slot` | where an H-shifter stick is, 0 in neutral |
| `fuel_avg` | litres per km |
| `adblue` | litres; 0 in ATS and in trucks without it |
| `oil_temp`, `water_temp`, `brake_temp` | °C |
| `oil_pressure`, `air_pressure` | psi |
| `battery_voltage` | V |
| `warnings` | `fuel`, `adblue`, `air`, `air_emergency`, `oil`, `water`, `battery`: the warning lights on the dashboard |
| `lights` | `parking`, `low_beam`, `high_beam`, `left_blinker`, `right_blinker`, `hazard`, `beacon`, `brake`, `reverse`, `aux_front` and `aux_roof` (0 off, 1 dimmed, 2 on), `dashboard` (backlight 0 to 1) |
| `wear` | `engine`, `transmission`, `cabin`, `chassis`, `wheels`, each 0 to 1 |

> [!TIP]
> `warnings`, `lights`, `wear`, `wheels`, `trailers` and the vectors below are made only when your
> code reads them, once a frame. A plugin that never looks at them pays nothing for them.

## Movement

`velocity` (m/s), `acceleration` (m/s²) and `angular_velocity` (rad/s) are `{ x, y, z }` in the
truck's own space: `z` points backwards, so forward speed is `-velocity[3]`, and a sharp sideways
`acceleration[1]` is a hard turn. `cabin_offset` and `head_offset` (`{ position, orientation }`) say
how far the cabin rocks on its suspension and where the driver's head is.

## Wheels

`t.wheels` has one entry per wheel, in the order `haulx.truck().wheels` lists them:

```lua
local truck = haulx.truck()
for i, w in t.wheels do
    local spec = truck.wheels[i]
    if spec.powered and not w.on_ground then
        -- a driven wheel in the air
    end
end
```

Each wheel has `on_ground`, `suspension` (m), `rotation` (turns, 0 to 1), `steering` (turns),
`lift` (0 to 1, for liftable axles) and `surface`, what it stands on (`"road"`, `"dirt"`, `"grass"`…).

## What the truck is

`haulx.truck()` describes the truck itself, from the game's configuration rather than every frame:

```lua
local truck = haulx.truck()
if truck then
    print(truck.brand .. " " .. truck.name .. ", " .. truck.plate)
    print(truck.gears_forward .. " gears, " .. truck.fuel_capacity .. " l tank")
end
```

It has `id`, `brand_id`, `brand`, `name`, `plate`, `plate_country`, `fuel_capacity` and
`adblue_capacity` (l), `gears_forward`, `gears_reverse`, `ratios`, `reverse_ratios`,
`differential_ratio`, `rpm_limit`, `retarder_steps`, `shifter` (`"arcade"`, `"automatic"`,
`"manual"`, `"hshifter"`) and `wheels` (`position`, `radius`, `steerable`, `powered`, `liftable`).

It is nil until the game has said what the truck is, just after loading a save. When the player
changes trucks, `on_event("configuration", { id = "truck" })` arrives: read it again then rather
than every frame.

## Trailers

`t.trailers` lists the trailers behind the truck, the first one hitched to it; it is empty without
one. A double or a B-double has two or three.

```lua
for i, tr in t.trailers do
    if tr.wear.wheels > 0.5 then
        haulx.log.warn(("Trailer %d: tyres at %d%%"):format(i, tr.wear.wheels * 100))
    end
end
```

Each has `connected`, `position` and `orientation` in the world, `velocity`, `wear` (`body`,
`chassis`, `wheels`) and `cargo_damage`. `haulx.trailers()` says what each one is: `id`, `brand`,
`name`, `body` (`"curtainside"`, `"dryvan"`, `"flatbed"`…), `chain` (`"single"`, `"double"`,
`"b_double"`…), `plate`, `plate_country` and `cargo_accessory`.

## The job

`t.job` is nil without a job. With one:

| Field | |
|---|---|
| `city`, `company` | where it goes, as the game shows them |
| `source_city`, `source_company` | where it was picked up |
| `city_id`, `company_id`, `source_city_id`, `source_company_id` | the game's ids, such as `"berlin"`: use them to compare and to find places with `haulx.nav` |
| `cargo`, `cargo_id` | its name and id |
| `cargo_mass`, `units`, `unit_mass` | kg in all, the number of pieces and kg each |
| `income` | what it pays, in the game's base currency (EUR in ETS2, USD in ATS) |
| `delivery_time` | when it is due, in game minutes as `game_time_min` |
| `planned_km` | the game's route length when the job was taken |
| `loaded` | false until the cargo is on the trailer, for jobs that start empty |
| `market` | `"cargo_market"`, `"freight_market"`, `"external_contracts"`, `"quick_job"`… |
| `special` | special transport (oversize) |

## What happened on the way

The game reports deliveries, fines, tolls and crossings as gameplay events, with their numbers:

```lua
local spent = 0

function on_event(name, data)
    if name ~= "gameplay" then return end
    if data.id == "player.fined" or data.id == "player.tollgate.paid" then
        spent += data.amount
    elseif data.id == "player.use.ferry" or data.id == "player.use.train" then
        spent += data.amount
        haulx.log.info("Crossing from " .. data.from_name .. " to " .. data.to_name)
    elseif data.id == "job.delivered" then
        haulx.notify.show({
            title = "Delivered",
            text = ("Paid %d, spent %d on the way, %.0f km"):format(data.revenue, spent, data.distance_km),
            kind = "ok",
        })
        spent = 0
    end
end
```

| `data.id` | values |
|---|---|
| `job.delivered` | `revenue`, `xp`, `cargo_damage` (0 to 1), `distance_km`, `delivery_min` (game minutes it took), `auto_parked`, `auto_loaded` |
| `job.cancelled` | `penalty` |
| `player.fined` | `amount`, `offence`: the game's id, such as `"speeding_camera"`, `"red_signal"`, `"hard_shoulder_violation"`, `"damaged_vehicle_usage"` |
| `player.tollgate.paid` | `amount` |
| `player.use.ferry`, `player.use.train` | `amount`, `from_name`, `to_name`, and the ids `from`, `to` |

Haulx adds one the game does not send: `on_event("refuel", { litres })`, once the player has
filled the tank and the pump stops.

> [!NOTE]
> Fuel that goes down while driving is fuel burnt; a refuel puts it back up. To count what a trip
> used, add up the drops in `t.fuel` from frame to frame and ignore the rises.

## A whole example

[Trip log](../../examples/trip_log) puts this together: it follows each job from pickup to
delivery, adds up fines, tolls, ferries and fuel, keeps the trips in storage, shows each month's
totals in a window and writes a CSV file a month with `haulx.fs`.

## Testing it

In `haulx-dev`, a scenario sets these fields like any other, and sends events with values:

```toml
[[at]]
t = 5
truck = { brand = "Volvo", name = "FH16", wheels = 10 }
trailers = [{ cargo_damage = 0.02, body = "curtainside" }]
warnings = { oil = true }
events = [{ name = "player.tollgate.paid", amount = 40 }]
```

See [Testing your plugin](testing.md#scenarios).
