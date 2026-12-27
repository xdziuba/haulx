-- Cruise to speed limit: nudges cruise control with the game's own +/- controls.

local PRESS_EVERY = 0.25 -- s between presses, so the game sees each one
local DEADBAND = 1.5 -- km/h

local wait = 0
local target = nil
local cruise = 0

function tick(t, dt)
    wait -= dt
    cruise = t.cruise_control * 3.6
    target = nil
    if t.paused or cruise <= 0 or t.speed_limit <= 0 then
        return
    end
    local offset = haulx.settings.get("offset") or 0
    local cap = haulx.settings.get("max") or 90
    target = math.min(t.speed_limit * 3.6 + offset, cap)
    if wait > 0 then
        return
    end
    local diff = target - cruise
    if diff > DEADBAND then
        haulx.input.press("cruiectrlinc")
        wait = PRESS_EVERY
    elseif diff < -DEADBAND then
        haulx.input.press("cruiectrldec")
        wait = PRESS_EVERY
    end
end

function on_hud(ui)
    if not haulx.settings.get("show_hud") or target == nil then
        return
    end
    local w, h = ui:display_size()
    ui:hud("cruise", w - 190, h * 0.35 + 60, function()
        ui:text(string.format("cruise %3.0f -> %3.0f", cruise, target))
    end)
end
