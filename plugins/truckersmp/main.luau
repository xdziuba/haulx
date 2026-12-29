-- TruckersMP's public web API (https://docs.truckersmp.com/web-api/) for other plugins.
-- A call returns what is known at once, or nil while it is read; "truckersmp.updated" says when
-- something arrived, with { what = "servers" } or { what = "player", id = 123 } and so on.

local API = "https://api.truckersmp.com/v2"
-- How long an answer is kept, by kind, in seconds.
local KEEP = { servers = 60, events = 300, player = 600, bans = 600, vtc = 600, vtc_members = 600, vtc_events = 300, game_time = 600 }
-- Their documentation names no limit: at most one request in the air, and one a second.
local GAP = 1.0

local cache = {} -- key -> { at (of data), tried, data, err }
local queue = {} -- keys waiting, oldest first
local waiting = {} -- key -> { url, what, id }
local busy, last = false, -math.huge

local function pump()
    if busy or #queue == 0 or os.clock() - last < GAP then return end
    local key = table.remove(queue, 1)
    local q = waiting[key]
    waiting[key] = nil
    busy, last = true, os.clock()
    haulx.http.get(API .. q.url, function(res, err)
        busy = false
        local data, why
        if not res then
            why = err or "no answer"
        elseif res.status ~= 200 then
            why = "HTTP " .. res.status
        else
            local ok, body = pcall(haulx.json.decode, res.body)
            if not ok or type(body) ~= "table" then
                why = "an answer that is not JSON"
            elseif body.error == true or body.error == "true" then -- /servers says "false", in quotes
                why = tostring(body.descriptor or body.response or "an error")
            else
                data = q.pick(body)
            end
        end
        local old, now = cache[key], os.clock()
        -- a failed read keeps what was there, and is tried again after a while
        if why and old then
            old.tried, old.err = now, why
        else
            cache[key] = { at = now, tried = now, data = data, err = why }
        end
        if why then print("truckersmp: " .. q.url .. ": " .. why) end
        haulx.events.emit("updated", { what = q.what, id = q.id, error = why })
    end)
end

-- What is kept for `key`, asking for it again when it is older than KEEP[what].
local function get(what, id, url, pick)
    local key = id and (what .. ":" .. id) or what
    local c = cache[key]
    local stale = not c or (if c.err then os.clock() - c.tried > 30 else os.clock() - c.at > KEEP[what])
    if stale and not waiting[key] then
        waiting[key] = { url = url, what = what, id = id, pick = pick }
        table.insert(queue, key)
        pump()
    end
    return c and c.data
end

local function response(body) return body.response end

local function id_of(id)
    local n = tonumber(id)
    assert(n and n > 0 and n % 1 == 0, "an id is a TruckersMP or Steam number")
    return string.format("%d", n)
end

-- Events lists without their long texts, which event pages have; keeps a call small.
local function short(list)
    for _, e in list or {} do
        e.description, e.rule = nil, nil
    end
    return list
end

exports = {}

-- Every server: name, shortname, game ("ETS2" or "ATS"), online, players, queue, maxplayers,
-- speedlimiter, collisions, promods, event...
function exports.servers()
    return get("servers", nil, "/servers", response)
end

-- A player by TruckersMP ID or SteamID64: name, avatar, joinDate, banned, bannedUntil,
-- groupName, vtc = { id, name, tag, inVTC }...
function exports.player(id)
    id = id_of(id)
    return get("player", id, "/player/" .. id, response)
end

-- A player's latest bans (at most 5), when they are not hidden.
function exports.bans(id)
    id = id_of(id)
    return get("bans", id, "/bans/" .. id, response)
end

-- { featured, today, now, upcoming }: each a list of events (name, server, departure, arrive,
-- start_at, url...), without their descriptions.
function exports.events()
    return get("events", nil, "/events", function(body)
        local r = body.response or {}
        for _, k in { "featured", "today", "now", "upcoming" } do
            short(r[k])
        end
        return r
    end)
end

-- A virtual trucking company: name, tag, slogan, members_count, recruitment, games...
function exports.vtc(id)
    id = id_of(id)
    return get("vtc", id, "/vtc/" .. id, response)
end

-- Its members: username, user_id, role, joinDate...
function exports.vtc_members(id)
    id = id_of(id)
    return get("vtc_members", id, "/vtc/" .. id .. "/members", function(body)
        return body.response and body.response.members
    end)
end

-- Its events, without their descriptions.
function exports.vtc_events(id)
    id = id_of(id)
    return get("vtc_events", id, "/vtc/" .. id .. "/events", function(body)
        return short(body.response)
    end)
end

-- The time on TruckersMP's servers, in minutes of game time: one of them every 10 s.
function exports.game_time()
    local c = cache.game_time
    local base = get("game_time", nil, "/game_time", function(body)
        return body.game_time
    end)
    return base and c and math.floor(base + (os.clock() - c.at) / 10)
end

-- Why the last read of a kind failed, if it did: error("player", 123).
function exports.error(what, id)
    local c = cache[id and (what .. ":" .. id_of(id)) or what]
    return c and c.err
end

-- ---- players around ------------------------------------------------------------------------

-- Near the truck, live from the TruckersMP client (haulx.traffic). Further out, and when the
-- client gives nothing, the tracker TruckersMP's live map reads: not in its documented API, a
-- few seconds late.
local TRACKER = "https://tracker.ets2map.com/v3"
local EVERY = 5 -- seconds between reads of the area around the truck
local AREA = 3000 -- metres each way
local UNUSED = 30 -- stop reading this long after the last call
local live = { players = {}, at = nil, asked = -math.huge, busy = false, last = -math.huge, self = nil, missed = 0, looked = -math.huge }
local here -- the truck's {x, z}

local function tracker(path, done)
    live.busy, live.last = true, os.clock()
    haulx.http.get(TRACKER .. path, function(res, err)
        live.busy = false
        local ok, body = false, nil
        if res and res.status == 200 then ok, body = pcall(haulx.json.decode, res.body) end
        if not ok or type(body) ~= "table" or type(body.Data) ~= "table" then
            live.err = err or (res and "HTTP " .. res.status) or "no answer"
            return
        end
        live.err = nil
        done(body.Data)
    end)
end

-- How far the map's player may be from the truck: it is a few seconds late, and the truck moves.
local SELF = 250

-- Which server the player is on: theirs is the one with their account when the client says it,
-- or else the player nearest the truck, kept while that one stays near the truck, so someone
-- passing is soon dropped.
local function find_self(all)
    local tr = haulx.traffic.get()
    local best, best_d = nil, SELF
    for _, p in all do
        local d = math.sqrt((p.X - here.x) ^ 2 + (p.Y - here.z) ^ 2)
        if tr and tr.account ~= 0 then
            if p.MpId == tr.account then best = p end
        elseif d < best_d then
            best, best_d = p, d
        end
    end
    live.self = best and { mp_id = best.MpId, name = best.Name, server = best.ServerId }
    live.missed = 0
    if live.self then haulx.events.emit("updated", { what = "self" }) end
end

local function poll_live()
    local now = os.clock()
    if not here or live.busy or not haulx.game.multiplayer or not haulx.settings.get("live_players") then return end
    if now - live.asked > UNUSED then return end
    if not live.self then
        -- the whole map once, about 100 kB, to find the player; again after a minute
        if now - live.looked < 60 then return end
        live.looked = now
        tracker("/fullmap", find_self)
        return
    end
    if now - live.last < EVERY then return end
    local q = string.format("/area?x1=%d&y1=%d&x2=%d&y2=%d&server=%d", here.x - AREA, here.z + AREA, here.x + AREA, here.z - AREA, live.self.server)
    tracker(q, function(list)
        local out, seen = {}, false
        for _, p in list do
            if p.MpId == live.self.mp_id then
                seen = haulx.traffic.get() ~= nil or math.sqrt((p.X - here.x) ^ 2 + (p.Y - here.z) ^ 2) < SELF
            else
                table.insert(out, { name = p.Name, mp_id = p.MpId, x = p.X, z = p.Y, heading = (p.Heading / (2 * math.pi)) % 1, time = p.Time })
            end
        end
        -- not near the truck three times: someone else, on another server now, or gone
        live.missed = if seen then 0 else live.missed + 1
        if live.missed >= 3 then
            live.self, live.looked = nil, -math.huge
        end
        live.players, live.at = out, os.clock()
        haulx.events.emit("updated", { what = "players" })
    end)
end

-- The other TruckersMP players within `radius` metres (default 1000, at most 3000) of the truck,
-- nearest first: { name, mp_id, x, z, distance, heading, live, speed, time }; heading as the
-- game's telemetry counts it (turns, 0 = north, counter-clockwise). live = true: from
-- the TruckersMP client this frame, with speed in m/s; otherwise from the live map, a few seconds
-- late, with its time. Empty out of TruckersMP, or with "Players around" off in this library's
-- settings.
function exports.players_near(radius)
    radius = math.clamp(tonumber(radius) or 1000, 1, AREA)
    live.asked = os.clock()
    if not here or not haulx.game.multiplayer or not haulx.settings.get("live_players") then return {} end
    local out, have = {}, {}
    local tr = haulx.traffic.get()
    for _, p in (tr and tr.players or {}) do
        local x, z = p.position[1], p.position[3]
        local d = math.sqrt((x - here.x) ^ 2 + (z - here.z) ^ 2)
        have[p.account] = true
        if d <= radius then
            table.insert(out, { name = p.name, mp_id = p.account, x = x, z = z, distance = math.floor(d), heading = p.heading, live = true, speed = p.speed })
        end
    end
    for _, p in live.players do
        local d = math.sqrt((p.x - here.x) ^ 2 + (p.z - here.z) ^ 2)
        if d <= radius and not have[p.mp_id] then
            local q = table.clone(p)
            q.distance = math.floor(d)
            table.insert(out, q)
        end
    end
    table.sort(out, function(a, b) return a.distance < b.distance end)
    return out
end

-- The player on TruckersMP: { mp_id, name, server }, or nil while not known. mp_id goes to
-- player() for their profile; server, the id servers() gives, is known only from the TruckersMP
-- client, so it is nil when the player was found on the live map instead.
function exports.self()
    live.asked = os.clock()
    local tr = haulx.traffic.get()
    if tr and tr.account ~= 0 then return { mp_id = tr.account, name = tr.name, server = tr.server } end
    return live.self and { mp_id = live.self.mp_id, name = live.self.name }
end

function tick(t)
    if t.position then here = { x = t.position[1], z = t.position[3] } end
    pump()
    poll_live()
end
