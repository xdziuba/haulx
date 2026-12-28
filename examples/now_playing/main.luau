-- What the built-in Radio plays, on the screen: another plugin's event and exports.
local track = nil

-- Radio sends "radio.track" whenever the song or station changes.
haulx.events.on("radio.track", function(now)
    track = now
end)

-- Ask once at the start too: the event only comes on a change.
local radio = haulx.plugin("radio")
if radio then
    track = radio.call("now_playing")
end

-- The player's Next key for the radio, from this plugin: Radio's own function does it.
haulx.console.command("nextsong", "the radio's next station or song", function()
    local r = haulx.plugin("radio")
    if not r then return "Radio is off" end
    r.call("next")
    return nil
end)

function on_hud(ui)
    if not track and not haulx.hud_editing() then return end
    local line = "Radio off"
    if track and track.kind == "song" then
        line = (track.artist and track.artist .. " - " or "") .. track.title
    elseif track then
        line = track.station .. (track.title and ": " .. track.title or "")
    end
    ui:hud("now", 24, 120, function()
        ui:text_disabled(track and track.paused and "Paused" or "Now playing")
        ui:text(line)
    end)
end
