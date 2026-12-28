# Driving the truck

A plugin can steer, press the pedals and press the truck's buttons. Each needs a permission, and
the player can always take the controls back.

## The rule

**The player always wins.** If the player turns the wheel or presses a pedal while your plugin holds
it, the plugin loses its hold at once and gets an `input_lost` event. It cannot take it again until
the player has been hands-off for 1.5 s.

```lua
function on_event(name, data)
    if name == "input_lost" then
        -- data.lease: "steering" or "pedals"; data.reason: why
        engaged = false
        haulx.notify.show({ title = "Steering is yours", time = 3 })
    end
end
```

## Steering

Needs `input.steering`.

```lua
function engage()
    local ok, why = haulx.input.acquire("steering") -- why: "busy" or "player"
    engaged = ok
end

function tick(t, dt)
    if engaged then
        haulx.input.steer_to(angle) -- -1..1, positive is left; every tick
    end
end
```

`steer_to(angle)` holds the wheel at an angle on the same scale as `t.effective.steering`. Call it
every tick while you hold the lease. `haulx.input.release("steering")` lets go.

> [!NOTE]
> Only one plugin holds the steering at a time. `acquire` returns `false, "busy"` while another does.

## Pedals

Needs `input.pedals`. `haulx.input.acquire("pedals")`, then `haulx.input.pedals(throttle, brake)`, each
0 to 1, every tick. They are added to the player's own.

## Buttons

Needs `input.buttons`. `haulx.input.press(name)` presses a button for one frame, as the game's own
key would:

| | |
|---|---|
| Indicators | `lblinker`, `rblinker`, `flasher4way` |
| Lights | `light`, `hblight`, `beacon` |
| Horn | `horn`, `airhorn`, `lighthorn` |
| Cruise control | `cruiectrl`, `cruiectrlinc`, `cruiectrldec`, `cruiectrlres` |
| Other | `wipers`, `parkingbrake`, `engine`, `gearup`, `geardown`, `retarderup`, `retarderdown`, `motorbrake`, `activate` |

> [!TIP]
> The game can miss two presses in the same moment. Leave about a quarter of a second between
> presses, as the `cruise_limit` example does.

## Safe to drive with

- Tell the player what you are doing: a small status on screen, like Autopilot's.
- Let go when you are not sure, and say so.
- Leases end when the plugin is turned off, reloaded or fails, so a crash never leaves the wheel held.
- Under TruckersMP, `haulx.game.multiplayer` is true, and there are other players on the road that
  telemetry does not show.

The [`steering` example](https://github.com/xdziuba/haulx/tree/main/examples/steering) tries all of
this from a window.
