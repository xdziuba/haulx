-- Try the input API: hold the wheel, drive the pedals, press buttons.

local hold = false
local angle = 0
local pedals = false
local throttle, brake = 0, 0
local status = ""

local function set_hold(on)
    if on then
        local ok, why = haulx.input.acquire("steering")
        hold = ok
        status = ok and "steering held" or ("steering refused: " .. why)
    else
        haulx.input.release("steering")
        hold = false
        status = "steering released"
    end
end

local function set_pedals(on)
    if on then
        local ok, why = haulx.input.acquire("pedals")
        pedals = ok
        status = ok and "pedals held" or ("pedals refused: " .. why)
    else
        haulx.input.release("pedals")
        pedals = false
    end
end

function tick(t)
    if hold then
        haulx.input.steer_to(angle)
    end
    if pedals then
        haulx.input.pedals(throttle, brake)
    end
end

function on_event(name, data)
    if name == "input_lost" then
        if data.lease == "steering" then hold = false else pedals = false end
        status = data.lease .. " taken back by the " .. data.reason
        haulx.log.info(status)
    end
end

function on_ui(ui)
    ui:window("Input test", { x = 400, y = 60, w = 360, h = 330 }, function()
        local changed, v = ui:checkbox("Hold steering at angle", hold)
        if changed then set_hold(v) end
        changed, v = ui:slider("Angle (+ = left)", angle, -0.5, 0.5)
        if changed then angle = v end
        if ui:button("Centre") then angle = 0 end
        ui:separator()
        changed, v = ui:checkbox("Drive pedals", pedals)
        if changed then set_pedals(v) end
        changed, v = ui:slider("Throttle", throttle, 0, 1)
        if changed then throttle = v end
        changed, v = ui:slider("Brake", brake, 0, 1)
        if changed then brake = v end
        ui:separator()
        for _, b in { "lblinker", "rblinker", "flasher4way", "horn", "light" } do
            if ui:button(b) then haulx.input.press(b) end
            ui:same_line()
        end
        ui:text("")
        ui:separator()
        ui:text_disabled(status)
    end)
end
