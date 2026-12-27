-- Radio: internet stations from radio-browser.info, favourites, the song now
-- playing (from the stream's own metadata) and hotkeys while driving.

-- radio-browser.info API servers; the next one is tried when one fails.
local MIRRORS = { "de1", "de2", "nl1", "at1", "fi1" }
-- What Haulx can decode. Most AAC radio is HE-AAC, which it cannot, so AAC stations are left out.
local PLAYABLE = { MP3 = true, OGG = true }
local STARTERS = {
    { name = "SomaFM Groove Salad", url = "https://ice1.somafm.com/groovesalad-128-mp3", codec = "MP3", bitrate = 128, country = "US" },
    { name = "SomaFM Drone Zone", url = "https://ice1.somafm.com/dronezone-128-mp3", codec = "MP3", bitrate = 128, country = "US" },
    { name = "SomaFM Indie Pop Rocks!", url = "https://ice1.somafm.com/indiepop-128-mp3", codec = "MP3", bitrate = 128, country = "US" },
    { name = "SomaFM Secret Agent", url = "https://ice1.somafm.com/secretagent-128-mp3", codec = "MP3", bitrate = 128, country = "US" },
}
local CARD_SECONDS = 6
local RETRY_SECONDS = 3
local MAX_RETRIES = 5

local favourites = {}
local station = nil -- playing, or the last one played
local sound = nil -- audio id while we want sound
local volume = 0.6
local status = "stopped" -- loading | playing | paused | stopped | failed
local failure = nil
local failed_note = nil -- the notification saying the station could not be played
local retries, retry_at, playing_since = 0, nil, nil
local title = nil
local history = {} -- newest first: { title =, station = }
local clock, card_until, next_poll = 0, 0, 0
local paused_by_game = false

local query, results, searching, search_error = "", nil, false, nil
local mirror = 1

local function trim(s)
    return (tostring(s or ""):match("^%s*(.-)%s*$"))
end

local function encode_url(s)
    return (s:gsub("[^%w%-_%.~]", function(c)
        return string.format("%%%02X", string.byte(c))
    end))
end

local function load_json(key, fallback)
    local text = haulx.storage.get(key)
    if type(text) ~= "string" then return fallback end
    local ok, v = pcall(haulx.json.decode, text)
    if ok and type(v) == "table" then return v end
    return fallback
end

local function save_favourites()
    haulx.storage.set("favourites", haulx.json.encode(favourites))
end

local function fav_index(st)
    if not st then return nil end
    for i, f in ipairs(favourites) do
        if f.url == st.url then return i end
    end
    return nil
end

local function show_card()
    card_until = clock + CARD_SECONDS
end

local function api(path, callback)
    local url = "https://" .. MIRRORS[mirror] .. ".api.radio-browser.info" .. path
    haulx.http.request({ url = url, headers = { ["User-Agent"] = "Haulx-Radio/0.1" }, timeout = 10 }, function(res, err)
        if res and res.status == 200 then
            local ok, data = pcall(haulx.json.decode, res.body)
            if ok then return callback(data) end
            err = "bad answer from " .. MIRRORS[mirror]
        elseif res then
            err = "HTTP " .. res.status
        end
        mirror = mirror % #MIRRORS + 1
        callback(nil, err)
    end)
end

local function start_sound()
    sound = haulx.audio.play(station.url, { volume = volume })
    status, failure, title, playing_since = "loading", nil, nil, nil
end

local function play(st)
    if sound then haulx.audio.stop(sound) end
    station = st
    retries, retry_at = 0, nil
    start_sound()
    haulx.storage.set("last", haulx.json.encode(st))
    show_card()
    -- radio-browser counts plays to rank stations; it asks clients to report them.
    if st.uuid then api("/json/url/" .. st.uuid, function() end) end
end

local function stop()
    if sound then haulx.audio.stop(sound) end
    sound, status, retry_at, title = nil, "stopped", nil, nil
end

local function toggle()
    if sound then stop() elseif station then play(station) elseif favourites[1] then play(favourites[1]) end
end

local function step(d)
    if #favourites == 0 then return end
    local i = fav_index(station) or (d > 0 and 0 or 1)
    play(favourites[(i - 1 + d) % #favourites + 1])
end

local function search(path)
    searching, search_error = true, nil
    api(path, function(list, err)
        searching = false
        if not list then
            search_error = err
            return
        end
        results = {}
        for _, s in ipairs(list) do
            local url = trim(s.url_resolved ~= "" and s.url_resolved or s.url)
            if PLAYABLE[string.upper(s.codec or "")] and url ~= "" and #results < 60 then
                table.insert(results, {
                    name = trim(s.name),
                    url = url,
                    codec = string.upper(s.codec),
                    bitrate = s.bitrate or 0,
                    country = s.countrycode or "",
                    tags = s.tags or "",
                    uuid = s.stationuuid,
                })
            end
        end
    end)
end


function on_enable()
    favourites = load_json("favourites", nil)
    if not favourites then
        favourites = STARTERS
        save_favourites()
    end
    station = load_json("last", nil)
    volume = haulx.storage.get("volume") or volume
    if station and haulx.settings.get("resume") then play(station) end
end

local function key(setting)
    local name = haulx.settings.get(setting)
    return name ~= nil and name ~= "None" and haulx.keys.pressed(name)
end

function tick(t, dt)
    clock += dt
    if key("key_toggle") then toggle() end
    if key("key_next") then step(1) end
    if key("key_prev") then step(-1) end

    if sound then
        local mute = t.paused and haulx.settings.get("pause_with_game")
        if mute and not paused_by_game then
            haulx.audio.pause(sound)
        elseif not mute and paused_by_game then
            haulx.audio.resume(sound)
        end
        paused_by_game = mute
    end

    if retry_at and clock >= retry_at then
        retry_at = nil
        start_sound()
    end
    if not sound or clock < next_poll then return end
    next_poll = clock + 0.5

    local state, err = haulx.audio.state(sound)
    if state == "playing" then
        playing_since = playing_since or clock
        if clock - playing_since > 20 then retries = 0 end
    elseif (state == "failed" or state == "stopped") and status ~= "stopped" and not retry_at then
        -- Streams drop; try again a few times before giving up.
        failure = err or "the stream ended"
        if retries < MAX_RETRIES then
            retries += 1
            retry_at = clock + RETRY_SECONDS
            state = "loading"
        else
            sound = nil
            failed_note = haulx.notify.show({
                title = "Can’t play " .. (station and station.name or "this station"),
                text = tostring(failure),
                kind = "error",
                actions = { "Try again", "Dismiss" },
                time = 10,
            })
        end
    end
    status = state

    local info = sound and haulx.audio.info(sound)
    local now = info and info.title or nil
    if now ~= title then
        title = now
        if now then
            table.insert(history, 1, { title = now, station = station and station.name or "" })
            if #history > 30 then table.remove(history) end
            show_card()
        end
    end
end

local function status_text()
    if retry_at then return "Connection lost, retrying (" .. retries .. "/" .. MAX_RETRIES .. ")…", "warn" end
    if status == "loading" then return "Connecting…", "dim" end
    if status == "paused" then return "Paused with the game", "dim" end
    if status == "failed" or (status == "stopped" and failure and not sound) then
        return "Cannot play this station: " .. tostring(failure), "err"
    end
    if status == "stopped" then return "Stopped", "dim" end
    return nil
end

-- "Artist - Song" as the stations send it -> song, artist.
local function split_title(t)
    if not t then return nil, nil end
    local artist, song = t:match("^(.-)%s+%-%s+(.+)$")
    if artist and artist ~= "" then return song, artist end
    return t, nil
end

-- The card on screen: the station's tile, its name, the song and the artist (or what is wrong).
local CARD_W, CARD_H, CARD_PAD = 250, 50, 40
local GLASS, SOFT = "#101215D1", "#C3C9D0"

function on_hud(ui)
    local mode = haulx.settings.get("hud")
    if not station or not sound or mode == "Never" then return end
    if mode ~= "Always" and clock > card_until then return end
    local w, h = ui:display_size()
    -- in points, as Haulx's menu
    local k = ui:scale()
    local place = haulx.settings.get("hud_place")
    local x = w - (24 + CARD_W) * k
    if place == "Top left" then
        x = 24 * k
    elseif place == "Top" then
        x = (w - CARD_W * k) / 2
    end
    ui:canvas("now", x - CARD_PAD * k, (24 - CARD_PAD) * k, (CARD_W + 2 * CARD_PAD) * k, (CARD_H + 2 * CARD_PAD) * k, function()
        local x0, y0 = CARD_PAD, CARD_PAD
        ui:draw_rect(x0, y0, CARD_W, CARD_H, GLASS, { rounding = 10, shadow = true })
        ui:draw_tile(station.name, x0 + 8, y0 + 8, 34)
        local tx, max = x0 + 52, CARD_W - 60
        ui:draw_text(tx, y0 + 13, station.name, SOFT, { font = "label", size = 10, valign = "middle", max = max })
        local s, color = status_text()
        if s then
            -- the card is dark whatever the theme
            local on_glass = ({ warn = "#F2B705", err = "#FF7A6B" })[color] or SOFT
            ui:draw_text(tx, y0 + 30, s, on_glass, { font = "bold", size = 12, valign = "middle", max = max })
            return
        end
        local song, artist = split_title(title)
        ui:draw_text(tx, y0 + 27, song or station.name, "#FFFFFF", { font = "bold", size = 12.5, valign = "middle", max = max })
        if artist then
            ui:draw_text(tx, y0 + 40, artist, SOFT, { font = "small", size = 11, valign = "middle", max = max })
        end
    end, { scale = k })
end

-- The list shown under the player: 1 favourites, 2 discover, 3 history.
local tab = 1
-- Discover's chips: the first is the most played, the others search by tag.
local CHIPS = { "Top", "Rock", "Pop", "Jazz", "Classical", "Talk", "Country" }
local chip = nil

local function tag_line(st)
    local parts = {}
    if (st.country or "") ~= "" then table.insert(parts, st.country) end
    local tag = (st.tags or ""):match("^%s*([^,]+)")
    if tag then table.insert(parts, (tag:gsub("^%l", string.upper))) end
    if (st.bitrate or 0) > 0 then table.insert(parts, st.bitrate .. " kbps") end
    return table.concat(parts, " · ")
end

local function station_item(ui, id, st)
    local current = station ~= nil and st.url == station.url and sound ~= nil
    local fav = fav_index(st)
    local clicked, hearted = ui:item(id, {
        title = st.name,
        subtitle = tag_line(st),
        tile = st.name,
        selected = current,
        highlight = current,
        action = { icon = "heart", on = fav ~= nil, tooltip = fav and "Remove from favourites" or "Add to favourites" },
    })
    if clicked then play(st) end
    if hearted then
        if fav then table.remove(favourites, fav) else table.insert(favourites, st) end
        save_favourites()
    end
end

local function player(ui)
    local s, color = status_text()
    local song, artist = split_title(title)
    ui:tile(station and station.name or "Radio", 76)
    ui:same_line(16)
    ui:group(function()
        ui:dummy(0, 4)
        if station then
            ui:font("label", function() ui:text_colored(station.name, "dim") end)
            if status == "playing" then
                ui:same_line(8)
                ui:badge("LIVE", { icon = "eq" })
            end
        else
            ui:font("label", function() ui:text_disabled("RADIO") end)
        end
        ui:font("title", function() ui:text(song or (station and station.name) or "Nothing playing") end)
        if not station then
            ui:text_disabled("Pick a station below.")
        elseif s then
            ui:text_colored(s, color)
        elseif artist then
            ui:text_disabled(artist)
        else
            ui:text_disabled(title and " " or "This station does not send song titles.")
        end
    end)
    if station then
        local i = fav_index(station)
        ui:align_right(40)
        ui:offset(0, 18)
        if ui:heart(i ~= nil, { tooltip = i and "Remove from favourites" or "Add to favourites" }) then
            if i then table.remove(favourites, i) else table.insert(favourites, station) end
            save_favourites()
        end
    end
    ui:dummy(0, 4)
    -- controls
    ui:offset(0, 4)
    if ui:icon_button("prev", { size = 40, tooltip = "Previous favourite" }) then step(-1) end
    ui:same_line(10)
    ui:offset(0, -4)
    if ui:icon_button(sound and "stop" or "play", { size = 48, primary = true }) then toggle() end
    -- after same_line an item starts level with the line's first (prev, 4 below the top)
    ui:same_line(10)
    if ui:icon_button("next", { size = 40, tooltip = "Next favourite" }) then step(1) end
    ui:align_right(170)
    ui:offset(0, 11)
    ui:icon("volume", 18, "dim")
    ui:same_line(12)
    ui:offset(0, 8)
    local changed, v = ui:volume("volume", volume * 100, 0, 100, 140)
    if changed then
        volume = v / 100
        if sound then haulx.audio.set_volume(sound, volume) end
        haulx.storage.set("volume", volume)
    end
end

local function discover_bar(ui)
    ui:dummy(0, 2)
    local _, q, entered = ui:search("query", query, "Search stations by name")
    query = q
    if entered and trim(query) ~= "" and not searching then
        chip = nil
        search("/json/stations/search?name=" .. encode_url(trim(query))
            .. "&hidebroken=true&order=clickcount&reverse=true&limit=150")
    end
    ui:dummy(0, 2)
    for i, label in ipairs(CHIPS) do
        if i > 1 then ui:same_line(6) end
        if ui:chip(label, chip == i) and not searching then
            chip = i
            if i == 1 then
                search("/json/stations/topclick/150?hidebroken=true")
            else
                search("/json/stations/search?tag=" .. encode_url(string.lower(label))
                    .. "&hidebroken=true&order=clickcount&reverse=true&limit=150")
            end
        end
    end
end

local function list(ui)
    if tab == 1 then
        if #favourites == 0 then
            ui:text_disabled("No favourites yet: find a station in Discover and press its heart.")
        end
        for i, st in ipairs(favourites) do station_item(ui, "f" .. i, st) end
    elseif tab == 2 then
        if searching then
            ui:text_disabled("Searching…")
        elseif search_error then
            ui:text_colored("Search failed: " .. tostring(search_error), "err")
        elseif results and #results == 0 then
            ui:text_disabled("No playable stations found (MP3 and OGG only).")
        elseif not results then
            ui:text_disabled("Search by name, or pick a kind of music above.")
        end
        for i, st in ipairs(results or {}) do station_item(ui, "r" .. i, st) end
    else
        if #history == 0 then ui:text_disabled("Songs appear here when a station sends their titles.") end
        for i, h in ipairs(history) do
            local song, artist = split_title(h.title)
            ui:item("h" .. i, { title = song, subtitle = (artist and (artist .. " · ") or "") .. h.station, tile = h.station })
        end
    end
end

function on_ui(ui)
    ui:window("Radio", { x = 380, y = 56, w = 520, h = 580, padding = false }, function()
        ui:section({ bg = "panel", pad = 18, line = true }, function() player(ui) end)
        ui:section({ pad = { 18, 14 } }, function()
            local k = ui:tabs("tabs", { "Favourites", "Discover", "History" }, tab)
            if k then tab = k end
            if tab == 2 then discover_bar(ui) end
        end)
        ui:child("list", 0, function()
            ui:section({ pad = { 10, 0 } }, function() list(ui) end)
        end)
    end)
end

function on_event(name, data)
    if name == "notification" and data.id == failed_note and data.action == "Try again" and station then
        retries = 0
        start_sound()
    end
end
