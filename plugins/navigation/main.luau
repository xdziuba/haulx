-- Navigation: Haulx's route (haulx.nav) as an on-screen widget in its own style: the next
-- maneuver, a tilted map heading up with the route, and arrival. Day or night colors follow
-- the game's clock.

local SAY = {
    left = "Turn left",
    right = "Turn right",
    slight_left = "Bear left",
    slight_right = "Bear right",
    keep_left = "Keep left",
    keep_right = "Keep right",
    uturn = "Make a U-turn",
    ferry = "Take the ferry",
    arrive = "Arrive at the destination",
    via = "Reach your stop",
}

local DAY = {
    card = "#FFFFFF", ink = "#15202B", muted = "#5B6876", accent = "#2F7DF6", arrive = "#1E9E5A",
    lane_off = "#E8EDF2", lane_ink = "#8A97A5",
    map = {
        ground = "#EEF1EC", road = "#FFFFFF", road_edge = "#C9D0D8", fast = "#F7CF6A",
        fast_edge = "#D9AC3E", route = "#3C8CFF", route_edge = "#1A5FCC",
        marker = "#2F7DF6", marker_ring = "#FFFFFF", sky = "#DCE6EE", shadow = "#DADED7",
    },
}
local NIGHT = {
    card = "#1D242D", ink = "#EEF2F6", muted = "#A3AFBC", accent = "#2F7DF6", arrive = "#3DDC84",
    lane_off = "#2C3540", lane_ink = "#7F8C9A",
    map = {
        ground = "#141A21", road = "#3A4553", road_edge = "#262F3A", fast = "#7C6630",
        fast_edge = "#4F4120", route = "#55A2FF", route_edge = "#1B4F9C",
        marker = "#2F7DF6", marker_ring = "#FFFFFF", sky = "#0B1016", shadow = "#0C1116",
    },
}

-- 1 -> "1st", 2 -> "2nd", 11 -> "11th"
local function ordinal(n)
    local last, tens = n % 10, n % 100
    if tens >= 11 and tens <= 13 then return n .. "th" end
    return n .. (({ "st", "nd", "rd" })[last] or "th")
end

local function say(turn)
    if turn.kind == "roundabout" then return "Roundabout, " .. ordinal(turn.exit) .. " exit" end
    return SAY[turn.kind] or turn.kind
end

local function icon(turn)
    if turn.kind == "via" then return "turn_arrive" end
    if turn.kind ~= "roundabout" then return "turn_" .. turn.kind end
    local a = turn.angle
    if math.abs(a) < 45 then return "turn_roundabout_straight" end
    if a >= 45 and a < 150 then return "turn_roundabout_right" end
    if a <= -45 and a > -150 then return "turn_roundabout_left" end
    return "turn_roundabout_back"
end

-- Metres across the map at the truck, per zoom setting.
local RANGE = { Near = 80, Normal = 120, Far = 180 }

local WIDTH, GAP, MARGIN = 380, 10, 24
-- In widget units: pixels at Size 100 %.
local HEAD, TURN_CARD, MAP, BAR, JOB = 96, 138, 358, 68, 88
-- The arrival bar inside the map, and the map's inset round it.
local MAP_BAR, INSET = 64, 12

-- 0.35 -> "350 m", 2.43 -> "2.4 km", 152.9 -> "153 km"
local function distance(km)
    if km < 0.05 then return "now" end
    if km < 1 then return string.format("%d m", math.floor(km * 20 + 0.5) * 50) end
    if km < 10 then return string.format("%.1f km", km) end
    return string.format("%d km", math.floor(km + 0.5))
end

local function duration(min)
    min = math.floor(min + 0.5)
    if min < 60 then return string.format("%d min", min) end
    return string.format("%d h %02d min", min // 60, min % 60)
end

local function clock(game_min)
    local m = math.floor(game_min) % 1440
    return string.format("%02d:%02d", m // 60, m % 60)
end

-- 88290 -> "88 290"
local function money(n)
    local s = tostring(math.floor(n))
    return (s:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
end

-- The SDK gives income in the game's base currency, not the one picked in the options.
local CURRENCY = haulx.game.id == "ats" and "$" or "€"

local telemetry = nil
-- A stop already gone to for this low tank or this tiredness: not again until it is over.
local went = { fuel = false, rest = false }

-- Off to the nearest fuel station or parking when it is time, unless the player picked a
-- destination; `low` says when to go, `over` when it is over.
local function stop_when(kind, setting, low, over)
    if over then
        went[kind] = false
    elseif low and not went[kind] and haulx.settings.get(setting) and not haulx.nav.destination() then
        went[kind] = true
        haulx.nav.set_destination({ stop = kind })
    end
end

local options = nil

-- Other TruckersMP players as dots on the maps, live from the TruckersMP client.
local PLAYER = "#6EC1FF"
local shown = {} -- mark ids on the maps now
local function show_players()
    local tr = haulx.game.multiplayer and haulx.settings.get("players") and haulx.traffic.get()
    local now = {}
    for _, p in (tr and tr.players or {}) do
        local id = "player" .. p.id
        now[id] = true
        haulx.world.mark(id, { x = p.position[1], z = p.position[3], color = PLAYER, label = p.name })
    end
    for id in shown do
        if not now[id] then haulx.world.clear(id) end
    end
    shown = now
end

function tick(t, dt)
    telemetry = t
    show_players()
    local o = { shortest = haulx.settings.get("route") == "Shortest", ferries = haulx.settings.get("ferries") }
    if not options or o.shortest ~= options.shortest or o.ferries ~= options.ferries then
        options = o
        haulx.nav.set_options(o)
    end
    stop_when("fuel", "auto_fuel", t.fuel_range > 0 and t.fuel_range < 80, t.fuel_range > 200)
    stop_when("rest", "auto_rest", t.rest_stop_min > 0 and t.rest_stop_min < 90, t.rest_stop_min > 180)
end

local function palette()
    local mode = haulx.settings.get("colors")
    if mode == "Day" then return DAY end
    if mode == "Night" then return NIGHT end
    local hour = (telemetry.game_time_min % 1440) // 60
    return (hour >= 6 and hour < 20) and DAY or NIGHT
end

-- How long the card says a new route was worked out after leaving the old one (s).
local REROUTED_FOR = 6

-- Each part is drawn with its top-left corner at (x, y) in the canvas.
local function turn_card(ui, c, route, x, y)
    local next_turn = route.turns[1]
    ui:draw_rect(x, y, WIDTH, TURN_CARD, c.card, { rounding = 24, shadow = true })
    ui:draw_rect(x, y, WIDTH, HEAD, c.accent, { rounding = 24 })
    ui:draw_rect(x, y + HEAD - 24, WIDTH, 24, c.accent)
    ui:draw_icon(icon(next_turn), x + 48, y + HEAD / 2, 70, "#FFFFFF")
    ui:draw_text(x + 92, y + 6, distance(next_turn.distance_km), "#FFFFFF", { font = "rounded_display" })
    ui:draw_text(x + 94, y + 60, say(next_turn), "#FFFFFF", { font = "rounded_heading" })

    -- the lanes, as on a lane arrow sign: the ones to take in the accent color
    local lanes = next_turn.lanes or {}
    local size = math.min(30, (WIDTH * 0.55 - (#lanes - 1) * 5) / math.max(#lanes, 1))
    local ly = y + HEAD + (TURN_CARD - HEAD - size) / 2
    for i, lane in lanes do
        local bx, take = x + 18 + (i - 1) * (size + 5), lane.take ~= nil
        ui:draw_rect(bx, ly, size, size, take and c.accent or c.lane_off, { rounding = 8 })
        for _, d in lane.dirs do
            if d ~= lane.take then
                ui:draw_icon("turn_" .. d, bx + size / 2, ly + size / 2, size * 0.8, take and "#FFFFFF66" or c.lane_ink)
            end
        end
        if take then
            ui:draw_icon("turn_" .. lane.take, bx + size / 2, ly + size / 2, size * 0.8, "#FFFFFF")
        end
    end

    local after = route.turns[2]
    if route.rerouted_s and route.rerouted_s < REROUTED_FOR then
        local ty = y + HEAD + (TURN_CARD - HEAD) / 2
        ui:draw_text(x + WIDTH - 18, ty, "Off the route: new route", c.accent, { font = "rounded_strong", align = "right", valign = "middle" })
    elseif after then
        local ty = y + HEAD + (TURN_CARD - HEAD) / 2
        local rx = x + WIDTH - 18
        local w = ui:draw_text(rx, ty, distance(after.distance_km), c.muted, { font = "rounded_strong", align = "right", valign = "middle" })
        ui:draw_icon(icon(after), rx - w - 14, ty, 22, c.muted)
        ui:draw_text(rx - w - 28, ty, "then", c.muted, { font = "rounded_strong", align = "right", valign = "middle" })
    end
end

-- Arrival time, time and distance left, and where to: a card `w` x `h` at (x, y).
local function arrival_bar(ui, c, route, x, y, w, h, rounding)
    ui:draw_rect(x, y, w, h, c.card, { rounding = rounding, shadow = true })
    local top, low = y + h * 0.37, y + h * 0.74
    local function value(tx, text, color, size, align)
        ui:draw_text(tx, top, text, color, { font = "rounded_display", size = size, align = align, valign = "middle" })
    end
    local function label(tx, text, align)
        ui:draw_text(tx, low, text, c.muted, { font = "rounded_strong", size = 14, align = align, valign = "middle" })
    end
    value(x + 16, clock(telemetry.game_time_min + route.time_min), c.arrive, 24)
    label(x + 16, "arrival")
    value(x + w / 2, duration(route.time_min), c.ink, 19, "center")
    label(x + w / 2, distance(route.distance_km), "center")
    if route.destination then
        value(x + w - 16, route.destination.company, c.ink, 17, "right")
        label(x + w - 16, route.destination.city, "right")
    end
end

-- A number centred in a circle.
local function number(ui, x, y, text, color, size)
    ui:draw_text(x, y, text, color, { font = "rounded_display", size = size, align = "center", valign = "middle" })
end

-- The map, with the speed, the clock and the limit along its top and arrival along its bottom.
local function map_card(ui, c, route, x, y)
    local style = table.clone(c.map)
    style.range = RANGE[haulx.settings.get("map_zoom")] or 120
    style.tilt = haulx.settings.get("map_view") == "Flat" and 0 or 0.6
    style.rounding = 24
    style.border = false
    style.chevrons = true
    style.truck_at = 0.6
    ui:draw_rect(x, y, WIDTH, MAP, c.map.ground, { rounding = 24, shadow = true })
    ui:draw_nav_map(x, y, WIDTH, MAP, style)

    local cy = y + INSET + 30
    local sx = x + INSET + 30
    local kmh = math.floor(math.abs(telemetry.speed) * 3.6 + 0.5)
    local limit = math.floor(telemetry.speed_limit * 3.6 + 0.5)
    -- red over the limit (a little leeway for the needle)
    local over = limit > 0 and kmh > limit + 2
    ui:draw_circle(sx, cy + 2, 31, "#00000040")
    ui:draw_circle(sx, cy, 30, over and "#D7262E" or c.card)
    number(ui, sx, cy - 5, tostring(kmh), over and "#FFFFFF" or c.ink, 25)
    ui:draw_text(sx, cy + 15, "km/h", over and "#FFFFFFCC" or c.muted, { font = "rounded_strong", size = 12, align = "center", valign = "middle" })

    number(ui, x + WIDTH / 2, cy, clock(telemetry.game_time_min), c.ink, 24)

    if limit > 0 then
        local lx = x + WIDTH - INSET - 30
        ui:draw_circle(lx, cy + 2, 31, "#00000040")
        ui:draw_circle(lx, cy, 30, "#D7262E")
        ui:draw_circle(lx, cy, 23, "#FFFFFF")
        number(ui, lx, cy, tostring(limit), "#1A1A1A", limit > 99 and 19 or 23)
    end

    if route then
        arrival_bar(ui, c, route, x + INSET, y + MAP - INSET - MAP_BAR, WIDTH - 2 * INSET, MAP_BAR, 18)
    end
end

-- Grey while fine, amber from 5 %, red from 25 %.
local function wear_color(c, v)
    if v >= 0.25 then return "#D7262E" end
    if v >= 0.05 then return "#E8A33D" end
    return c.muted
end

-- What the game's job and damage widgets showed: cargo and pay, then time left and wear.
-- Text width at `size` in a font made at `base` pixels.
local function width(ui, text, font, base, size)
    return (ui:text_size(text, font)) * size / base
end

-- `text` cut short with "…" to fit `max` pixels.
local function fit(ui, text, font, base, size, max)
    if width(ui, text, font, base, size) <= max then return text end
    local n = utf8.len(text) or #text
    while n > 1 do
        n -= 1
        local cut = text:sub(1, (utf8.offset(text, n + 1) or (#text + 1)) - 1) .. "…"
        if width(ui, cut, font, base, size) <= max then return cut end
    end
    return "…"
end

local function job_card(ui, c, job, x, y)
    ui:draw_rect(x, y, WIDTH, JOB, c.card, { rounding = 22, shadow = true })
    local r1, r2 = y + 28, y + 62
    ui:draw_icon("box", x + 30, r1, 28, c.accent)
    local pay = money(job.income) .. " " .. CURRENCY
    local mass = job.cargo_mass > 0 and string.format("%d t", math.floor(job.cargo_mass / 1000 + 0.5)) or nil
    -- the name gets what the pay and the mass leave
    local room = WIDTH - 18 - width(ui, pay, "rounded_display", 40, 19) - 14 - 52
        - (mass and width(ui, mass, "rounded_strong", 17, 15) + 8 or 0)
    local name = fit(ui, job.cargo, "rounded_display", 40, 18, room)
    local nx = x + 52 + ui:draw_text(x + 52, r1, name, c.ink, { font = "rounded_display", size = 18, valign = "middle" })
    if mass then
        ui:draw_text(nx + 8, r1, mass, c.muted, { font = "rounded_strong", size = 15, valign = "middle" })
    end
    ui:draw_text(x + WIDTH - 18, r1, pay, c.accent, { font = "rounded_display", size = 19, align = "right", valign = "middle" })

    local left = job.delivery_time - telemetry.game_time_min
    local late = left < 0
    local due_color = late and "#D7262E" or c.ink
    ui:draw_icon("clock", x + 30, r2, 26, late and due_color or c.muted)
    ui:draw_text(x + 52, r2, late and ("late " .. duration(-left)) or duration(left), due_color, { font = "rounded_strong", size = 16, valign = "middle" })

    local rx = x + WIDTH - 18
    for _, part in { { "box", telemetry.cargo_damage }, { "trailer", telemetry.trailer_wear }, { "truck", telemetry.truck_wear } } do
        local col = wear_color(c, part[2])
        local w = ui:draw_text(rx, r2, string.format("%d%%", math.floor(part[2] * 100 + 0.5)), col, { font = "rounded_strong", size = 16, align = "right", valign = "middle" })
        ui:draw_icon(part[1], rx - w - 12, r2, 26, col)
        rx -= w + 12 + 8 + 14
    end
end

-- Space kept round the widget for the cards' shadows.
local PAD = 14

function on_hud(ui)
    if not telemetry or telemetry.paused then return end
    local route = haulx.nav.route()
    if route and not route.turns[1] then route = nil end
    -- without a route, the map alone while driving: the map read, and a world loaded (in the
    -- game's menus and loading screens its clock stands at 0)
    local status = haulx.nav.status()
    local loaded = status ~= "off" and not status:find("^off:") and not status:find("^loading")
    local compact = haulx.settings.get("display") == "Compact"
    -- nothing to show: while the player arranges the HUD, a card to place
    local placeholder = not route and (compact or not (loaded and telemetry.game_time_min > 0))
    if placeholder and not haulx.hud_editing() then return end
    local job = route and haulx.settings.get("job_card") and telemetry.job or nil

    local height = placeholder and TURN_CARD or (route and TURN_CARD + GAP or 0) + (compact and BAR or MAP)
    if job then height += GAP + JOB end
    local k = haulx.settings.get("size") / 100
    local w, h = ui:display_size()
    local place = haulx.settings.get("place")
    local x = place:find("left") and MARGIN or w - MARGIN - WIDTH * k
    local y = place:find("Top") and MARGIN or h - MARGIN - height * k
    ui:canvas("widget", x - PAD * k, y - PAD * k, (WIDTH + 2 * PAD) * k, (height + 2 * PAD) * k, function()
        local c = palette()
        local top = PAD
        if placeholder then
            ui:draw_rect(PAD, top, WIDTH, TURN_CARD, c.card, { rounding = 14, shadow = true })
            ui:draw_text(PAD + WIDTH / 2, top + TURN_CARD / 2, "Navigation", c.muted, { font = "rounded_heading", size = 22, align = "center", valign = "middle" })
            return
        end
        if route then
            turn_card(ui, c, route, PAD, top)
            top += TURN_CARD + GAP
        end
        if compact then
            arrival_bar(ui, c, route, PAD, top, WIDTH, BAR, 22)
            top += BAR + GAP
        else
            map_card(ui, c, route, PAD, top)
            top += MAP + GAP
        end
        if job then job_card(ui, c, job, PAD, top) end
    end, { scale = k })
end

-- The menu window: the whole map, with a search for a city or company, the nearest fuel or
-- parking, zoom, and the route's card along the bottom. Right-click drives there.
local WHITE, INK, MUTED, LINE = "#FFFFFF", "#1D2733", "#5B6573", "#E3E7EC"
local PIN = "M8 15 C8 15 3 9.5 3 6.5 A5 5 0 0 1 13 6.5 C13 9.5 8 15 8 15 Z M8 5 a1.6 1.6 0 1 0 0.01 0"
local COMPANY = "M2 14 V6 L6 3.5 V6 L10 3.5 V6 L14 3.5 V14 Z"
local QUICK = {
    { label = "Fuel", stop = "fuel", icon = "M3 14 V3 H9 V14 Z M3 7 H9 M9 6 L12 8 V12 A1 1 0 0 0 14 12 V6", color = "#B26A00" },
    { label = "Parking", stop = "rest", icon = "M3 2 H13 V14 H3 Z M6.5 11 V5 H9 A2 2 0 0 1 9 9 H6.5", color = "#2F7CF6" },
}
local places, cities = nil, nil
local query = ""
local recentre, zoom = false, 0

-- Cities from the companies' places: each at the middle of its companies.
local function load_places()
    places = haulx.nav.places()
    local by = {}
    cities = {}
    for _, p in places do
        local c = by[p.city]
        if not c then
            c = { city = p.city, name = p.city_name, x = 0, z = 0, n = 0 }
            by[p.city] = c
            table.insert(cities, c)
        end
        c.x += p.x
        c.z += p.z
        c.n += 1
    end
    for _, c in cities do
        c.x /= c.n
        c.z /= c.n
    end
    table.sort(cities, function(a, b) return a.name < b.name end)
end

-- Up to five places for the search: cities first, those starting with it before the rest.
local function matches(needle)
    local out = {}
    local function add(list, starts, name_of, make)
        for _, p in list do
            if #out >= 5 then return end
            local name = name_of(p):lower()
            local at = name:find(needle, 1, true)
            if at and (at == 1) == starts then table.insert(out, make(p)) end
        end
    end
    local function city(c) return { name = c.name, meta = "City", icon = PIN, bg = "#E8F0FE", fg = "#2F7CF6", to = { x = c.x, z = c.z } } end
    local function company(p)
        return { name = p.company_name .. " · " .. p.city_name, meta = "Company", icon = COMPANY, bg = "#FFF4E0", fg = "#B26A00", to = { city = p.city, company = p.company } }
    end
    add(cities, true, function(c) return c.name end, city)
    add(places, true, function(p) return p.company_name end, company)
    add(cities, false, function(c) return c.name end, city)
    add(places, false, function(p) return p.company_name .. " " .. p.city_name end, company)
    return out
end

-- A white card floating over the map.
local function card(ui, x, y, w, h, r)
    ui:cover(x, y, w, h)
    ui:draw_rect(x, y, w, h, WHITE, { rounding = r, shadow = true })
end

local function search_box(ui)
    ui:at(16, 16)
    local _, q = ui:search("where", query, "Where to? A city or a company",
        { width = 340, height = 46, rounding = 12, bg = WHITE, color = INK, muted = MUTED, shadow = true })
    query = q
    local y = 16 + 46 + 8
    local needle = query:lower():match("^%s*(.-)%s*$")
    if needle ~= "" then
        if not places or #places == 0 then load_places() end
        local found = matches(needle)
        local h = 12 + 48 * math.max(#found, 1)
        card(ui, 16, y, 340, h, 12)
        if #found == 0 then
            ui:draw_text(30, y + 6 + 24, #places == 0 and "The map is still being read…" or "Nothing found", MUTED, { font = "small", size = 13, valign = "middle" })
        end
        -- with a route, each place can also be a stop on the way
        local routed = haulx.nav.route() ~= nil
        for i, r in found do
            local ry = y + 6 + (i - 1) * 48
            local px, pw = 22 + 328 - 12 - 64, 64
            local add, over = false, false
            if routed then
                -- first, so the row's own hit does not take its clicks
                add, over = ui:hit("stop" .. i, px, ry + 11, pw, 26)
                if add then
                    local list = haulx.nav.stops()
                    local stop = r.to.x and { x = r.to.x, z = r.to.z, name = r.name } or r.to
                    table.insert(list, stop)
                    haulx.nav.set_stops(list)
                    query = ""
                end
            end
            local clicked, hovered = ui:hit("place" .. i, 22, ry, 328, 48)
            if hovered or over then ui:draw_rect(22, ry, 328, 48, "#F2F5F9", { rounding = 8 }) end
            if routed then
                ui:draw_rect(px, ry + 11, pw, 26, over and "#DCE8FD" or "#E8F0FE", { rounding = 13 })
                ui:draw_text(px + pw / 2, ry + 24, "+ Stop", "#2F7CF6", { font = "rounded_heading", size = 12, align = "center", valign = "middle" })
            end
            ui:draw_circle(47, ry + 24, 15, r.bg)
            ui:draw_path(r.icon, 39.5, ry + 16.5, 15, r.fg, { stroke = 1.7 })
            ui:draw_text(74, ry + 17, r.name, INK, { font = "rounded_heading", size = 14, valign = "middle", max = routed and 196 or 266 })
            ui:draw_text(74, ry + 33, r.meta, MUTED, { font = "small", size = 12, valign = "middle" })
            if clicked then
                haulx.nav.set_destination(r.to)
                query = ""
            end
        end
        y += h + 8
    end
    -- nearest fuel and parking
    local x = 16
    for i, q in QUICK do
        local w = 10 + 15 + 8 + ui:text_size(q.label, "rounded_heading", 13) + 14
        local clicked, hovered = ui:hit("quick" .. i, x, y, w, 36)
        ui:cover(x, y, w, 36)
        ui:draw_rect(x, y, w, 36, hovered and "#F2F5F9" or WHITE, { rounding = 18, shadow = true })
        ui:draw_path(q.icon, x + 10, y + 10.5, 15, q.color, { stroke = 1.7 })
        ui:draw_text(x + 33, y + 18, q.label, INK, { font = "rounded_heading", size = 13, valign = "middle" })
        if clicked then haulx.nav.set_destination({ stop = q.stop }) end
        x += w + 8
    end
    -- the stops on the way: a click takes one off
    local list = haulx.nav.stops()
    for i, v in list do
        local label = "Via " .. v.name
        local w = 14 + ui:text_size(label, "rounded_heading", 13) + 8 + 10 + 12
        local clicked, hovered = ui:hit("via" .. i, x, y, w, 36)
        ui:cover(x, y, w, 36)
        ui:draw_rect(x, y, w, 36, hovered and "#DCE8FD" or "#E8F0FE", { rounding = 18, shadow = true })
        ui:draw_text(x + 14, y + 18, label, "#1D4F91", { font = "rounded_heading", size = 13, valign = "middle" })
        ui:draw_path("M3 3 L13 13 M13 3 L3 13", x + w - 22, y + 13, 10, "#1D4F91", { stroke = 1.8 })
        if clicked then
            table.remove(list, i)
            haulx.nav.set_stops(list)
            break
        end
        x += w + 8
    end
end

local function map_buttons(ui, w)
    local x = w - 16 - 44
    card(ui, x, 16, 44, 88, 12)
    ui:draw_rect(x, 16 + 44, 44, 1, LINE)
    local plus, hp = ui:hit("zoom_in", x, 16, 44, 44)
    local minus, hm = ui:hit("zoom_out", x, 60, 44, 44)
    ui:draw_path("M7 2 V12 M2 7 H12", x + 15, 31, 14, hp and "#2F7CF6" or INK, { view = 14, stroke = 1.8 })
    ui:draw_path("M2 7 H12", x + 15, 75, 14, hm and "#2F7CF6" or INK, { view = 14, stroke = 1.8 })
    if plus then zoom = 1 end
    if minus then zoom = -1 end
    local centre, hc = ui:hit("centre", x, 112, 44, 44)
    card(ui, x, 112, 44, 44, 12)
    ui:draw_path("M8 2 a6 6 0 1 0 0.01 0 M8 5.5 a2.5 2.5 0 1 0 0.01 0 M8 0.5 V2 M8 14 V15.5 M0.5 8 H2 M14 8 H15.5", x + 13, 125, 18, hc and "#2F7CF6" or INK, { stroke = 1.6 })
    if centre then recentre = true end
end

-- The route's card along the bottom; nothing without a route (or one being worked out).
-- Returns whether it is there.
local function route_card(ui, w, h)
    local route = haulx.nav.route()
    local own = haulx.nav.destination() ~= nil
    if not route and not own then return false end
    local y = h - 16 - 76
    card(ui, 16, y, w - 32, 76, 14)
    local right = w - 16 - 14
    if own then
        -- back to the job's destination, or no route without one
        local label = telemetry and telemetry.job and "Back to the job" or "End the route"
        local bw = ui:text_size(label, "rounded_heading", 14) + 32
        local bx = right - bw
        local clicked, hovered = ui:hit("back", bx, y + 18, bw, 40)
        ui:draw_rect(bx, y + 18, bw, 40, hovered and "#D5DBE2" or "#F2F5F9", { rounding = 20 })
        ui:draw_text(bx + bw / 2, y + 38, label, INK, { font = "rounded_heading", size = 14, align = "center", valign = "middle" })
        if clicked then haulx.nav.set_destination(nil) end
        right = bx - 18
        ui:draw_rect(right, y + 12, 1, 52, LINE)
        right -= 18
    end
    if not route then
        ui:draw_text(34, y + 38, "Working out the route…", MUTED, { font = "rounded_heading", size = 15, valign = "middle" })
        return true
    end
    -- arrival, time and distance, right to left
    local function value(text, label, color)
        local vw = ui:text_size(text, "rounded_heading", 20)
        ui:draw_text(right, y + 30, text, color, { font = "rounded_heading", size = 20, align = "right", valign = "middle" })
        ui:draw_text(right, y + 52, label, MUTED, { font = "small", size = 12, align = "right", valign = "middle" })
        right -= math.max(vw, (ui:text_size(label, "small", 12))) + 22
    end
    value(distance(route.distance_km), "left", INK)
    value(duration(route.time_min), "to drive", INK)
    if telemetry then value(clock(telemetry.game_time_min + route.time_min), "arrival", "#1D7A46") end
    local to = route.destination
    local who = own and "Your pick" or "Your job"
    if to and to.company ~= "" then who ..= " · " .. to.company end
    local via = haulx.nav.stops()
    if #via == 1 then who ..= " · via " .. via[1].name elseif #via > 1 then who ..= " · via " .. #via .. " stops" end
    ui:draw_text(34, y + 27, who, MUTED, { font = "label", size = 12, valign = "middle" })
    ui:draw_text(34, y + 49, to and to.city or "", INK, { font = "rounded_heading", size = 18, valign = "middle" })
    return true
end

function on_ui(ui)
    ui:window("Navigation", { x = 200, y = 50, w = 880, h = 600, padding = false }, function()
        local w, h = ui:avail()
        local c = telemetry and palette() or DAY
        local style = table.clone(c.map)
        style.rounding = 0
        style.border = false
        style.label = c.ink
        style.reset = recentre
        style.zoom = zoom
        recentre, zoom = false, 0
        local at = ui:world_map("world", 0, 0, style)
        if at then haulx.nav.set_destination(at) end
        -- over the map
        -- the hint sits over the route's card, or in the corner without one
        local hy = route_card(ui, w, h) and h - 102 - 22 or h - 16 - 22
        local hint = "Right-click the map to drive there"
        local hw = ui:text_size(hint, "small", 12) + 16
        ui:cover(w - 18 - hw, hy, hw, 22)
        ui:draw_rect(w - 18 - hw, hy, hw, 22, "#FFFFFFD9", { rounding = 6 })
        ui:draw_text(w - 18 - hw / 2, hy + 11, hint, "#3B4552", { font = "small", size = 12, align = "center", valign = "middle" })
        map_buttons(ui, w)
        search_box(ui)
    end)
end

-- Console: `go <city, company, fuel or parking>` and `stop`.
haulx.console.command("go", "drive to a city, a company, fuel or parking", function(args)
    local needle = table.concat(args, " "):lower()
    if needle == "" then return "go where? A city, a company, fuel or parking" end
    for _, q in QUICK do
        if q.label:lower() == needle then
            haulx.nav.set_destination({ stop = q.stop })
            return "Driving to the nearest " .. needle
        end
    end
    if not places or #places == 0 then load_places() end
    local found = matches(needle)[1]
    if not found then return #places == 0 and "The map is still being read: try again in a moment" or "Nothing found for " .. needle end
    haulx.nav.set_destination(found.to)
    return "Driving to " .. found.name
end)

haulx.console.command("via", "add a stop on the way: a city or a company", function(args)
    local needle = table.concat(args, " "):lower()
    if needle == "" then return "via where? A city or a company" end
    if not haulx.nav.route() then return "No route yet: go somewhere first" end
    if not places or #places == 0 then load_places() end
    local found = matches(needle)[1]
    if not found then return "Nothing found for " .. needle end
    local list = haulx.nav.stops()
    table.insert(list, found.to.x and { x = found.to.x, z = found.to.z, name = found.name } or found.to)
    haulx.nav.set_stops(list)
    return "Stop added: " .. found.name
end)

haulx.console.command("stop", "end the route you picked and its stops (back to the job's)", function()
    haulx.nav.set_destination(nil)
    return "Route ended"
end)
