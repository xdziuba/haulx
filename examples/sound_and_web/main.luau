-- Try the audio and http APIs: a sound file, an internet radio stream, an HTTP request.

local radio = nil
local volume = 0.5
local http_status = "-"

function on_disable()
    -- The core stops our sounds anyway; this is just tidy.
    if radio then haulx.audio.stop(radio) end
end

local function fetch()
    http_status = "loading..."
    haulx.http.get("https://api.github.com/zen", function(res, err)
        if res then
            http_status = res.status .. ": " .. res.body
        else
            http_status = "error: " .. err
        end
    end)
end

function on_ui(ui)
    ui:window("Services test", { x = 400, y = 420, w = 420, h = 220 }, function()
        if ui:button("Ding (file)") then
            haulx.audio.play("ding.wav")
        end
        ui:separator()
        if radio == nil then
            if ui:button("Play radio") then
                radio = haulx.audio.play(haulx.settings.get("stream"), { volume = volume })
            end
        else
            if ui:button("Stop radio") then
                haulx.audio.stop(radio)
                radio = nil
            end
        end
        local changed, v = ui:slider("Volume", volume, 0, 1)
        if changed then
            volume = v
            if radio then haulx.audio.set_volume(radio, v) end
        end
        if radio then
            local state, err = haulx.audio.state(radio)
            ui:text_disabled("radio: " .. state .. (err and (" - " .. err) or ""))
        end
        ui:separator()
        if ui:button("HTTP request") then fetch() end
        ui:text_disabled(http_status)
    end)
end
