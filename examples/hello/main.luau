-- Hello: a speed HUD plus a menu window.
-- Edit this file while the game runs: Haulx reloads it within a second.

local top_speed = haulx.storage.get("top_speed") or 0
local speed = 0
local limit = 0
local deliveries = haulx.storage.get("deliveries") or 0

local function convert(ms)
    if haulx.settings.get("unit") == "mph" then
        return ms * 2.23694, "mph"
    end
    return ms * 3.6, "km/h"
end

function on_enable()
    haulx.log.info("hello on " .. haulx.game.name)
end

function tick(t, dt)
    speed = t.speed
    limit = t.speed_limit
    if speed > top_speed then
        top_speed = speed
        haulx.storage.set("top_speed", top_speed)
    end
end

function on_event(name, data)
    if name == "gameplay" and data.id == "job.delivered" then
        deliveries += 1
        haulx.storage.set("deliveries", deliveries)
    elseif name == "settings" then
        haulx.log.info("setting changed: " .. data.key)
    end
end

function on_hud(ui)
    if not haulx.settings.get("show_hud") then
        return
    end
    local w, h = ui:display_size()
    ui:hud("speed", w - 190, h * 0.35, function()
        local v, unit = convert(speed)
        local over = limit > 0 and speed > limit + 0.5
        if over then
            ui:text_colored(string.format("%3.0f %s", v, unit), "err")
        else
            ui:text(string.format("%3.0f %s", v, unit))
        end
        if limit > 0 then
            ui:text_disabled(string.format("limit %3.0f", (convert(limit))))
        end
    end)
end

function on_ui(ui)
    ui:window("Hello", { x = 60, y = 420, w = 300, h = 150 }, function()
        local top, unit = convert(top_speed)
        ui:text(string.format("Top speed: %.0f %s", top, unit))
        ui:text(string.format("Deliveries seen: %d", deliveries))
        if ui:button("Reset") then
            top_speed = 0
            deliveries = 0
            haulx.storage.set("top_speed", nil)
            haulx.storage.set("deliveries", nil)
        end
    end)
end
