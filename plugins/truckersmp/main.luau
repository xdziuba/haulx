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

function tick()
    pump()
end
