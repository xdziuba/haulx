-- Radio: internet stations from radio-browser.info, favourites, the song now
-- playing (from the stream's own metadata) and hotkeys while driving; and songs
-- from YouTube Music (search, a queue), played through Haulx's yt-dlp helper.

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
-- YouTube Music's own search, with its "Songs" filter.
local YTM_SEARCH = "https://music.youtube.com/youtubei/v1/search?prettyPrint=false"
-- What plays after a song: its automix, songs like it.
local YTM_NEXT = "https://music.youtube.com/youtubei/v1/next?prettyPrint=false"
local AUTO_ADD = 5
local YTM_CLIENT = { clientName = "WEB_REMIX", clientVersion = "1.20251201.01.00", hl = "en", gl = "US" }
local YTM_SONGS = "EgWKAQIIAWoKEAkQBRAKEAMQBA%3D%3D"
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

-- What `sound` plays, or played last: "station" or "song".
local mode = "station"
local song = nil -- { id =, title =, artist =, album =, len = seconds }
local song_resume = 0 -- where the song stopped when a station took over
local song_started, pending_seek, user_paused = false, nil, false
local queue, played = {}, {}
-- Automix: when the queue runs low, songs like the one playing are added (marked `auto`).
local automix, automix_seed = true, nil
local fetch_automix -- (seed song), below
local last_seek, next_save = 0, 0
-- The window: "radio" or "yt", and YouTube Music's 1 search / 2 queue.
local source, ytab = "radio", 1
local yq, yresults, ysearching, yerror = "", nil, false, nil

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

local function save_queue()
    haulx.storage.set("queue", haulx.json.encode(queue))
end

local function song_pos()
    if mode == "song" and sound then return haulx.audio.position(sound) + (pending_seek or 0) end
    return song_resume
end

local function play(st)
    if mode == "song" and sound then song_resume = song_pos() end
    if sound then haulx.audio.stop(sound) end
    mode, user_paused = "station", false
    haulx.storage.set("mode", mode)
    station = st
    retries, retry_at = 0, nil
    start_sound()
    haulx.storage.set("last", haulx.json.encode(st))
    show_card()
    -- radio-browser counts plays to rank stations; it asks clients to report them.
    if st.uuid then api("/json/url/" .. st.uuid, function() end) end
end

local function stop()
    if mode == "song" and sound then song_resume = song_pos() end
    if sound then haulx.audio.stop(sound) end
    sound, status, retry_at, title, pending_seek, user_paused = nil, "stopped", nil, nil, nil, false
end

-- Play `s` from `at` seconds.
local function play_song(s, at)
    if sound then haulx.audio.stop(sound) end
    if song and song.id ~= s.id and mode == "song" then
        table.insert(played, song)
        if #played > 50 then table.remove(played, 1) end
    end
    mode, song, user_paused = "song", s, false
    sound = haulx.audio.play("youtube:" .. s.id, { volume = volume })
    status, failure, title, retry_at = "loading", nil, nil, nil
    song_started, pending_seek, song_resume = false, (at or 0) > 1 and at or nil, 0
    haulx.storage.set("song", haulx.json.encode(s))
    haulx.storage.set("mode", mode)
    show_card()
    if automix and #queue < 2 then fetch_automix(s) end
end

local function next_song()
    if queue[1] then
        play_song(table.remove(queue, 1), 0)
        save_queue()
    else
        stop()
        song_resume = 0
    end
end

local function prev_song()
    if sound and song_pos() > 4 then
        haulx.audio.seek(sound, 0)
    elseif played[1] then
        if song then table.insert(queue, 1, song) end
        save_queue()
        local back = table.remove(played)
        song = nil -- so play_song does not put it back on `played`
        play_song(back, 0)
    end
end

local function queue_index(id)
    for i, q in ipairs(queue) do
        if q.id == id then return i end
    end
    return nil
end

local function toggle()
    if mode == "song" and song then
        if not sound then
            play_song(song, song_resume)
        elseif status == "playing" or status == "paused" then
            user_paused = not user_paused
            if user_paused then haulx.audio.pause(sound) else haulx.audio.resume(sound) end
            status = user_paused and "paused" or "playing"
        end
        return
    end
    if sound then stop() elseif station then play(station) elseif favourites[1] then play(favourites[1]) end
end

local function step(d)
    if mode == "song" then
        if d > 0 then next_song() else prev_song() end
        return
    end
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

-- "4:38" or "1:02:03" -> seconds
local function seconds(text)
    local n = 0
    for part in string.gmatch(text or "", "%d+") do n = n * 60 + tonumber(part) end
    return n
end

local function clock_text(secs)
    secs = math.max(0, math.floor(secs or 0))
    if secs >= 3600 then
        return string.format("%d:%02d:%02d", secs // 3600, secs % 3600 // 60, secs % 60)
    end
    return string.format("%d:%02d", secs // 60, secs % 60)
end

local function runs(col)
    local text = col and col.musicResponsiveListItemFlexColumnRenderer and col.musicResponsiveListItemFlexColumnRenderer.text
    local out = {}
    for _, r in ipairs(text and text.runs or {}) do table.insert(out, r.text) end
    return table.concat(out)
end

-- Songs out of YouTube Music's answer: its shelves of list items.
local function parse_songs(d)
    local out = {}
    local tabs = d.contents.tabbedSearchResultsRenderer.tabs
    for _, sec in ipairs(tabs[1].tabRenderer.content.sectionListRenderer.contents) do
        for _, it in ipairs(sec.musicShelfRenderer and sec.musicShelfRenderer.contents or {}) do
            local r = it.musicResponsiveListItemRenderer
            local id = r and r.playlistItemData and r.playlistItemData.videoId
            if id then
                -- "Artist • Album • 4:38"; singles may have no album
                local parts = string.split(runs(r.flexColumns[2]), " • ")
                local len = 0
                if parts[#parts] and string.match(parts[#parts], "^%d+:%d+") then len = seconds(table.remove(parts)) end
                table.insert(out, {
                    id = id,
                    title = runs(r.flexColumns[1]),
                    artist = parts[1] or "",
                    album = parts[2],
                    len = len,
                })
            end
        end
    end
    return out
end

-- POST `fields` to YouTube Music's `url`; callback(list) with what `parse` makes of the answer,
-- or callback(nil, error).
local function ytm(url, fields, parse, callback)
    fields.context = { client = YTM_CLIENT }
    haulx.http.request({
        url = url,
        method = "POST",
        headers = { ["Content-Type"] = "application/json", Origin = "https://music.youtube.com" },
        body = haulx.json.encode(fields),
        timeout = 15,
    }, function(res, err)
        if not res or res.status ~= 200 then
            return callback(nil, err or ("YouTube Music answered " .. res.status))
        end
        local ok, list = pcall(function() return parse(haulx.json.decode(res.body)) end)
        if ok then return callback(list) end
        callback(nil, "YouTube Music sent an answer Radio does not understand")
    end)
end

local function yt_search(q)
    ysearching, yerror = true, nil
    ytm(YTM_SEARCH, { query = q, params = YTM_SONGS }, parse_songs, function(list, err)
        ysearching = false
        yresults, yerror = list, err
    end)
end

-- The songs of an automix, as YouTube Music lines them up after the song it starts from.
local function parse_next(d)
    local out = {}
    local tabs = d.contents.singleColumnMusicWatchNextResultsRenderer.tabbedRenderer.watchNextTabbedResultsRenderer.tabs
    for _, it in ipairs(tabs[1].tabRenderer.content.musicQueueRenderer.content.playlistPanelRenderer.contents) do
        local r = it.playlistPanelVideoRenderer
        if r and r.videoId and r.title and r.title.runs then
            local by = {}
            for _, x in ipairs(r.longBylineText and r.longBylineText.runs or {}) do table.insert(by, x.text) end
            -- "Artist • Album • 1978"
            local parts = string.split(table.concat(by), " • ")
            local len = r.lengthText and r.lengthText.runs and seconds(r.lengthText.runs[1].text) or 0
            table.insert(out, { id = r.videoId, title = r.title.runs[1].text, artist = parts[1] or "", album = parts[2], len = len })
        end
    end
    return out
end

local function heard(id)
    if song and song.id == id then return true end
    for _, q in ipairs(queue) do
        if q.id == id then return true end
    end
    for _, p in ipairs(played) do
        if p.id == id then return true end
    end
    return false
end

fetch_automix = function(seed)
    if automix_seed == seed.id then return end
    automix_seed = seed.id
    ytm(YTM_NEXT, { videoId = seed.id, playlistId = "RDAMVM" .. seed.id, isAudioOnly = true }, parse_next, function(list)
        if not list or not automix then return end
        local added = 0
        for _, sg in ipairs(list) do
            if added >= AUTO_ADD then break end
            if not heard(sg.id) then
                sg.auto = true
                table.insert(queue, sg)
                added += 1
            end
        end
        save_queue()
    end)
end

local function set_automix(on)
    automix = on
    haulx.storage.set("automix", on)
    if on then
        automix_seed = nil
        if song and #queue < 2 then fetch_automix(song) end
    else
        for i = #queue, 1, -1 do
            if queue[i].auto then table.remove(queue, i) end
        end
        save_queue()
    end
end

function on_enable()
    favourites = load_json("favourites", nil)
    if not favourites then
        favourites = STARTERS
        save_favourites()
    end
    station = load_json("last", nil)
    volume = haulx.storage.get("volume") or volume
    queue = load_json("queue", {})
    automix = haulx.storage.get("automix") ~= false
    song = load_json("song", nil)
    song_resume = haulx.storage.get("song_pos") or 0
    mode = haulx.storage.get("mode") or "station"
    source = haulx.storage.get("source") or "radio"
    if haulx.settings.get("resume") then
        if mode == "song" and song then play_song(song, song_resume) elseif station then play(station) end
    end
end

function on_disable()
    if mode == "song" then haulx.storage.set("song_pos", song_pos()) end
end

local function song_tick()
    local state, err = haulx.audio.state(sound)
    if state == "playing" or state == "paused" then
        if pending_seek then
            haulx.audio.seek(sound, pending_seek)
            pending_seek = nil
        end
        song_started = true
        status = state
    elseif state == "loading" then
        status = "loading"
    elseif state == "stopped" and song_started then
        next_song() -- it ended
    else
        haulx.notify.show({
            title = "Can’t play " .. (song and song.title or "this song"),
            text = tostring(err or "it stopped before it started") .. (queue[1] and "\nPlaying the next song." or ""),
            kind = "error",
            time = 8,
        })
        next_song()
    end
    if clock >= next_save and sound then
        next_save = clock + 10
        haulx.storage.set("song_pos", song_pos())
    end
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

    if sound and not user_paused then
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
    if mode == "song" then return song_tick() end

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
    if mode == "song" then
        if status == "loading" then
            if haulx.youtube.helper() == "updating" then return "YouTube changed something: updating yt-dlp…", "warn" end
            return "Finding the song…", "dim"
        end
        if status == "paused" then return user_paused and "Paused" or "Paused with the game", "dim" end
        return nil
    end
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
    local show = haulx.settings.get("hud")
    if not sound or show == "Never" then return end
    if show ~= "Always" and clock > card_until then return end
    local is_song = mode == "song" and song ~= nil
    if not is_song and not station then return end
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
        local tx, max = x0 + 52, CARD_W - 60
        if is_song then
            ui:draw_tile(song.album or song.title, x0 + 8, y0 + 8, 34)
            ui:draw_text(tx, y0 + 13, "YOUTUBE MUSIC", SOFT, { font = "label", size = 10, valign = "middle", max = max })
            local s, color = status_text()
            local line = s or song.title
            ui:draw_text(tx, y0 + 27, line, s and (({ warn = "#F2B705" })[color] or SOFT) or "#FFFFFF", { font = "bold", size = 12.5, valign = "middle", max = max })
            ui:draw_text(tx, y0 + 40, song.artist, SOFT, { font = "small", size = 11, valign = "middle", max = max })
            if (song.len or 0) > 0 then
                local f = math.clamp(song_pos() / song.len, 0, 1)
                ui:draw_rect(x0 + 10, y0 + CARD_H - 3, CARD_W - 20, 2, "#FFFFFF2E", { rounding = 1 })
                ui:draw_rect(x0 + 10, y0 + CARD_H - 3, (CARD_W - 20) * f, 2, "#F2B705", { rounding = 1 })
            end
            return
        end
        ui:draw_tile(station.name, x0 + 8, y0 + 8, 34)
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

local function song_player(ui)
    local s, color = status_text()
    ui:tile(song.album or song.title, 76)
    ui:same_line(16)
    ui:group(function()
        ui:dummy(0, 4)
        ui:font("label", function() ui:text_colored("YOUTUBE MUSIC", "dim") end)
        if status == "playing" then
            ui:same_line(8)
            ui:badge("PLAYING", { icon = "eq" })
        end
        ui:marquee("title", song.title, { font = "title" })
        if s then
            ui:text_colored(s, color)
        else
            ui:marquee("sub", song.artist .. (song.album and (" · " .. song.album) or ""), { color = "dim" })
        end
    end)
    if (song.len or 0) > 0 then
        ui:dummy(0, 2)
        local pos = song_pos()
        ui:offset(0, -2)
        ui:text_disabled(clock_text(pos))
        ui:same_line(12)
        local w = ui:avail()
        local changed, v = ui:volume("seek", pos, 0, song.len, w - 56)
        if changed and sound and clock - last_seek > 0.2 then
            last_seek = clock
            haulx.audio.seek(sound, v)
        end
        ui:same_line(12)
        ui:text_disabled(clock_text(song.len))
    end
    ui:dummy(0, 2)
    ui:offset(0, 4)
    if ui:icon_button("prev", { size = 40, tooltip = "Back to the start, or the song before" }) then prev_song() end
    ui:same_line(10)
    ui:offset(0, -4)
    local playing = sound ~= nil and status ~= "paused"
    if ui:icon_button(playing and "pause" or "play", { size = 48, primary = true }) then toggle() end
    ui:same_line(10)
    if ui:icon_button("next", { size = 40, tooltip = queue[1] and ("Next: " .. queue[1].title) or "Nothing queued" }) then next_song() end
end

local function player(ui)
    if mode == "song" and song then
        song_player(ui)
        return
    end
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
        ui:marquee("title", song or (station and station.name) or "Nothing playing", { font = "title" })
        if not station then
            ui:text_disabled("Pick a station below.")
        elseif s then
            ui:text_colored(s, color)
        elseif artist then
            ui:marquee("sub", artist, { color = "dim" })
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
end

local function volume_control(ui)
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

local function mb(bytes)
    return string.format("%.1f", (bytes or 0) / 1048576)
end

-- Until yt-dlp is there: what it is and why, and fetching it.
local function helper_card(ui, state, got, total, err)
    if state == "getting" then
        ui:font("title", function() ui:text("Getting yt-dlp") end)
        ui:dummy(0, 4)
        ui:text_wrapped("From github.com/yt-dlp/yt-dlp, its latest release. You can keep driving: this tab opens by itself when it’s ready.")
        ui:dummy(0, 8)
        local f = total and total > 0 and got / total or 0
        ui:progress(f, total and (mb(got) .. " of " .. mb(total) .. " MB") or (mb(got) .. " MB"))
        return
    end
    ui:font("title", function() ui:text("YouTube Music needs one more program") end)
    ui:dummy(0, 4)
    ui:text_wrapped("Songs play with yt-dlp, a free program that finds a song’s sound on YouTube. It is not part of Haulx: Haulx gets it from its own page, github.com/yt-dlp, keeps it up to date, and keeps it in Haulx’s tools folder.")
    ui:dummy(0, 6)
    ui:icon("check", 18, "ok")
    ui:same_line(8)
    ui:text_wrapped("Songs play straight from YouTube. Nothing is saved on your disk.")
    ui:icon("check", 18, "ok")
    ui:same_line(8)
    ui:text_wrapped("No YouTube account needed.")
    ui:text_colored("!", "warn")
    ui:same_line(8)
    ui:text_wrapped("YouTube’s terms don’t allow playing its music outside its own apps. You use this at your own risk.")
    if state == "failed" then
        ui:dummy(0, 6)
        ui:text_colored("Getting it failed: " .. tostring(err), "err")
    end
    ui:dummy(0, 10)
    if ui:button(state == "failed" and "Try again" or "Get yt-dlp", { primary = true }) then haulx.youtube.install() end
    ui:same_line(10)
    if ui:button("Not now", {}) then
        source = "radio"
        haulx.storage.set("source", source)
    end
end

local function song_line(sg)
    local parts = { sg.artist }
    if sg.album and sg.album ~= "" then table.insert(parts, sg.album) end
    if (sg.len or 0) > 0 then table.insert(parts, clock_text(sg.len)) end
    return table.concat(parts, " · ")
end

local function toggle_queued(sg)
    local i = queue_index(sg.id)
    if i then
        table.remove(queue, i)
    else
        -- what you pick plays before the automix
        local at = #queue + 1
        for k, q in ipairs(queue) do
            if q.auto then
                at = k
                break
            end
        end
        table.insert(queue, at, { id = sg.id, title = sg.title, artist = sg.artist, album = sg.album, len = sg.len })
    end
    save_queue()
end

local function yt_bar(ui)
    local k = ui:tabs("ytab", { "Search", "Queue · " .. #queue }, ytab)
    if k then ytab = k end
    ui:dummy(0, 2)
    if ytab == 1 then
        local _, q, entered = ui:search("yq", yq, "Songs, artists, albums")
        yq = q
        if entered and trim(yq) ~= "" and not ysearching then yt_search(trim(yq)) end
    else
        local secs = 0
        for _, q in ipairs(queue) do secs += q.len or 0 end
        ui:offset(0, 10)
        ui:text_disabled(#queue .. (#queue == 1 and " song · " or " songs · ") .. math.floor(secs / 60 + 0.5) .. " min")
        ui:align_right(130)
        ui:offset(0, -10)
        if ui:icon_button("infinity", { size = 38, color = automix and "accent" or "dim", tooltip = automix and "Automix is on: when the queue runs low, songs like the one playing are added" or "Automix is off" }) then
            set_automix(not automix)
        end
        ui:same_line(8)
        ui:offset(0, -10)
        if ui:icon_button("shuffle", { size = 38, tooltip = "Shuffle the queue" }) and #queue > 1 then
            for i = #queue, 2, -1 do
                local j = math.random(i)
                queue[i], queue[j] = queue[j], queue[i]
            end
            save_queue()
        end
        ui:same_line(8)
        ui:offset(0, -10)
        if ui:icon_button("trash", { size = 38, tooltip = "Clear the queue" }) then
            queue = {}
            save_queue()
        end
    end
end

local function yt_list(ui)
    if ytab == 1 then
        if ysearching then
            ui:text_disabled("Searching…")
        elseif yerror then
            ui:text_colored("Search failed: " .. tostring(yerror), "err")
        elseif yresults and #yresults == 0 then
            ui:text_disabled("No songs found. Check the spelling, or try the artist’s name alone.")
        elseif not yresults then
            ui:text_disabled("Search for a song, an artist or an album. Click a song to play it, + to queue it.")
        end
        for i, sg in ipairs(yresults or {}) do
            local current = mode == "song" and song ~= nil and song.id == sg.id and sound ~= nil
            local queued = queue_index(sg.id) ~= nil
            local clicked, acted = ui:item("y" .. i, {
                title = sg.title,
                subtitle = song_line(sg),
                tile = sg.album or sg.title,
                selected = current,
                highlight = current,
                action = { icon = queued and "check" or "plus", on = queued, tooltip = queued and "Take it out of the queue" or "Add to the queue" },
            })
            if clicked then play_song(sg, (song and song.id == sg.id) and song_resume or 0) end
            if acted then toggle_queued(sg) end
        end
        return
    end
    if song then
        local here = mode == "song" and sound ~= nil
        local clicked = ui:item("now", {
            title = song.title,
            subtitle = (here and "Now playing · " or (song_resume > 1 and ("Carry on from " .. clock_text(song_resume) .. " · ") or "Last played · ")) .. song.artist,
            tile = song.album or song.title,
            selected = here,
            highlight = here,
        })
        if clicked and not here then play_song(song, song_resume) end
    end
    if #queue == 0 then
        ui:dummy(0, 6)
        ui:text_disabled(automix and song and "Automix adds songs like this one in a moment." or "Nothing up next. Search for a song and press +.")
    end
    local labelled = false
    for i, sg in ipairs(queue) do
        if sg.auto and not labelled then
            labelled = true
            ui:dummy(0, 6)
            ui:offset(8, 0)
            ui:font("label", function() ui:text_disabled("AUTOMIX: SONGS LIKE THESE") end)
            ui:dummy(0, 2)
        end
        local clicked, acted = ui:item("q" .. i, {
            title = i .. ".  " .. sg.title,
            subtitle = song_line(sg),
            tile = sg.album or sg.title,
            action = { icon = "close", tooltip = "Take it out of the queue" },
        })
        if acted then
            table.remove(queue, i)
            save_queue()
            break
        elseif clicked then
            table.remove(queue, i)
            save_queue()
            play_song(sg, 0)
            break
        end
    end
end

function on_ui(ui)
    ui:window("Radio", { x = 380, y = 56, w = 520, h = 640, padding = false }, function()
        ui:section({ bg = "panel", pad = 18, line = true }, function()
            player(ui)
            volume_control(ui)
        end)
        local state, got, total, err = haulx.youtube.helper()
        local ready = state == "ready" or state == "updating"
        ui:section({ pad = { 18, 0 } }, function()
            local k = ui:tabs("source", { "Radio", "YouTube Music" }, source == "radio" and 1 or 2, { style = "line" })
            if k then
                source = k == 1 and "radio" or "yt"
                haulx.storage.set("source", source)
            end
        end)
        ui:section({ pad = { 18, 14 } }, function()
            if source == "radio" then
                local t = ui:tabs("tabs", { "Favourites", "Discover", "History" }, tab)
                if t then tab = t end
                if tab == 2 then discover_bar(ui) end
            elseif ready then
                yt_bar(ui)
            end
        end)
        ui:child("list", 0, function()
            ui:section({ pad = { (source == "yt" and not ready) and 18 or 10, 0 } }, function()
                if source == "radio" then
                    list(ui)
                elseif ready then
                    yt_list(ui)
                else
                    helper_card(ui, state, got, total, err)
                end
            end)
        end)
    end)
end

function on_event(name, data)
    if name == "notification" and data.id == failed_note and data.action == "Try again" and station then
        retries = 0
        start_sound()
    end
end
