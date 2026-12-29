-- Autopilot: steers along the middle of the lane the truck is in (haulx.nav.lane), by
-- pure pursuit: aim at the point on the lane a little ahead, turning on the arc that meets it.

-- Truck geometry, as near as matters: between the axles, and the road wheels' angle at full lock.
-- Sideways pull allowed in corners (m/s²), by the "Corners" setting.
local GRIP = { Gentle = 1.5, Normal = 2.0, Brisk = 2.6 }
local WHEELBASE = 4.0
local FULL_LOCK = math.rad(35)
-- How fast the wheel may move, full-lock units a second.
local RATE = 1.2
-- Below this (m/s) it holds the wheel as it is (standing, at lights), still on.
local MIN_SPEED = 3 / 3.6
-- Cruise speed: how far ahead corners are looked for (m), how gently it slows for them (m/s²,
-- what the cruise -/+ presses keep up with), and how often it presses (s, so the game sees each).
local CORNERS_AHEAD = 300
local SLOWING = 0.8
local PRESS_EVERY = 0.25
local DEADBAND = 2 -- km/h
-- Brakes, where the cruise control alone does not slow enough (it only lets off the throttle):
-- from this far over the speed wanted (m/s), harder the further over, up to BRAKE_MOST.
local BRAKE_OVER = 1
local BRAKE_PER = 0.15 -- of full braking, per m/s over
local BRAKE_MOST = 0.6
-- Below this speed wanted (m/s) the game's cruise control will not go (it turns off): lane
-- assist drives the throttle itself, from moving (never from standing: there may be a car
-- ahead) and up to this speed again, where the cruise control takes over once more.
local LOW = 30 / 3.6
local MOVING = 5 / 3.6
local THROTTLE_PER = 0.15 -- of full throttle, per m/s under
local THROTTLE_MOST = 0.5
-- Stopping at the destination: how gently (m/s²), and how short of the route's end (m).
local STOPPING = 0.8
local STOP_SHORT = 5
-- Indicators: on this long (s, at the speed driven, but at least BLINK_LEAST m) before a turn of
-- the route, and how often they may be switched (s).
local BLINK_AHEAD = 6
local BLINK_LEAST = 60
local BLINK_EVERY = 0.5
-- Where the road forks, only a way bending off by this much (degrees) is indicated: going on
-- straight while the other way leaves is not.
local KEEP_BENDS = 8
local LEFT = { left = true, slight_left = true, keep_left = true, uturn = true }
local RIGHT = { right = true, slight_right = true, keep_right = true }

local on = false
local steer = 0
local now = 0 -- seconds since loaded
-- How autopilot last stopped (off, hand, lane, arrived, grip), shown for a while.
local ended, ended_at = nil, -math.huge
local SHOW_ENDED = 3
local lost = 0 -- seconds without a lane
-- The game's cruise control: whether it is on (last tick), and whether autopilot turned it on.
local cruising = false
local we_cruise = false
local wait = 0 -- seconds to the next cruise press
local cruise_to, cruise_why = nil, "" -- km/h the cruise is being set to, and why
-- why: max, limit, corner, stop or own (autopilot's throttle); metres to the stop
local reason, stop_in = "max", 0
local lead_name, lead_room, lead_v = "", 0, 0 -- the player followed: name, m to spare, m/s
local pedals = false -- holding the pedals lease
local braking = false
local own = false -- the cruise control off for autopilot's own driving (braking, or slow)
local cut = false -- the cruise control turned off by the game, standing or nearly
local grab = 0 -- seconds to the next try for the pedals lease
local blink = 0 -- the side autopilot put the indicator on: -1 left, 1 right
local blinking = 0 -- the side the indicator is on, last seen
-- A lane change the route wants: the side, how long it has been signalled, the side waited for
-- (0 once going over) and who is in the way, if anyone.
local pending, signalled, waiting, blocked = 0, 0, 0, nil
local blink_wait = 0

-- The game's own cruise control (adaptive, if that is on in its settings) off again, if lane
-- assist turned it on.
local function cruise_off()
    if we_cruise and cruising then haulx.input.press("cruiectrl") end
    we_cruise = false
end

local function stop(why)
    if on then haulx.input.release("steering") end
    if blink ~= 0 and blinking == blink then haulx.input.press(blink < 0 and "lblinker" or "rblinker") end
    blink = 0
    if pedals then haulx.input.release("pedals") end
    pedals, braking, own, cut = false, false, false, false
    on = false
    ended, ended_at = why, now
    cruise_off()
end

local function start()
    local ok, why = haulx.input.acquire("steering")
    if not ok then
        ended, ended_at = why == "player" and "grip" or "off", now
        if why ~= "player" then haulx.log.warn("can't steer: " .. tostring(why)) end
        return
    end
    on, lost, ended = true, 0, nil
    steer = 0
    -- at the speed driven now (the game sets it so when turned on)
    if haulx.settings.get("cruise") then
        if not cruising then
            haulx.input.press("cruiectrl")
            we_cruise = true
        end
        -- to brake and drive slowly with; without it (the player's foot on a pedal) the cruise
        -- control alone
        pedals = haulx.input.acquire("pedals")
        grab = 1
    end
end

-- The point `dist` metres along `pts`.
local function along(pts, dist)
    for i = 2, #pts do
        local a, b = pts[i - 1], pts[i]
        local len = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
        if len >= dist then
            local t = dist / math.max(len, 1e-3)
            return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t }
        end
        dist -= len
    end
    return pts[#pts]
end

-- `pts` as points every `step` metres along it.
local function every(pts, step)
    local out = { pts[1] }
    local left = step
    for i = 2, #pts do
        local a, b = pts[i - 1], pts[i]
        local len = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
        local at = 0
        while len - at >= left do
            at += left
            local t = at / len
            table.insert(out, { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t })
            left = step
        end
        left -= len - at
    end
    return out
end

-- How sharply the way through a, b, c bends: 1 / the radius of the circle through them.
local function curvature(a, b, c)
    local cross = (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])
    local ab = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    local bc = math.sqrt((c[1] - b[1]) ^ 2 + (c[2] - b[2]) ^ 2)
    local ca = math.sqrt((a[1] - c[1]) ^ 2 + (a[2] - c[2]) ^ 2)
    return 2 * math.abs(cross) / math.max(ab * bc * ca, 1e-3)
end

-- The fastest (m/s) to go now so each corner along `pts` is taken pulling at most `grip`
-- sideways, slowing at SLOWING on the way to it; and how far off the corner that sets it is.
local function corner_speed(pts, grip)
    local even = every(pts, 5)
    local best, at = math.huge, 0
    for i = 3, #even - 2 do
        local k = curvature(even[i - 2], even[i], even[i + 2])
        if k > 1 / 2000 then
            local d = (i - 1) * 5
            local v = math.sqrt(math.sqrt(grip / k) ^ 2 + 2 * SLOWING * d)
            if v < best then best, at = v, d end
        end
    end
    return best, at
end

-- TruckersMP: a player on the lane ahead, live from the TruckersMP client: the gap to them (m,
-- from the cab to their back), their speed along the lane (m/s, 0 coming the other way) and
-- them, or nil.
local LEAD_WIDE = 2.2 -- m from the lane's middle
local LEAD_GAP = 10 -- m kept to a player standing
local LEAD_TIME = 2.5 -- s kept to a player moving
local CAB = 3 -- m from the truck's position to its front
local function lead(pts)
    local tr = haulx.game.multiplayer and haulx.traffic.get()
    if not tr then return nil end
    local gap, speed, who
    for _, p in tr.players do
        if p.distance < CORNERS_AHEAD then
            local x, z = p.position[1], p.position[3]
            local d = 0
            for i = 2, #pts do
                local ax, az = pts[i - 1][1], pts[i - 1][2]
                local sx, sz = pts[i][1] - ax, pts[i][2] - az
                local len = math.sqrt(sx * sx + sz * sz)
                if len > 0 then
                    local u = ((x - ax) * sx + (z - az) * sz) / len
                    local off = math.abs((x - ax) * sz - (z - az) * sx) / len
                    if u >= 0 and u <= len and off < LEAD_WIDE then
                        local g = d + u - CAB - p.size[3] / 2
                        if not gap or g < gap then
                            gap, speed, who = g, math.max((p.velocity[1] * sx + p.velocity[3] * sz) / len, 0), p
                        end
                        break
                    end
                    d += len
                end
            end
        end
    end
    return gap, speed, who
end

-- The game's cruise control kept at the speed limit, and down for corners ahead and players in
-- the way; braking where it does not slow enough, and the throttle where it cannot go slow enough.
local function keep_speed(t, dt, pts, was_cruising, to_end)
    wait -= dt
    cruise_to = nil
    if not haulx.settings.get("cruise") then return end
    -- the pedals back once the player's foot is off them
    grab -= dt
    if not pedals and grab <= 0 then
        pedals = haulx.input.acquire("pedals")
        grab = 1
    end
    -- the game turns its cruise control off at a stop: on again once going (the player drives off)
    if was_cruising and not cruising and not own and t.speed < LOW then cut = true end
    local cap = haulx.settings.get("max") / 3.6
    local want, why = cap, "max"
    reason = "max"
    if t.speed_limit > 0 and t.speed_limit + haulx.settings.get("offset") / 3.6 < want then
        want, why = t.speed_limit + haulx.settings.get("offset") / 3.6, "limit"
        reason = "limit"
    end
    -- in rain (the wipers on) less grip
    local grip = (GRIP[haulx.settings.get("corners")] or 2.0) * (t.wipers and 0.75 or 1)
    local corner, at = corner_speed(pts, grip)
    if corner < want then
        want, why = corner, string.format("corner in %d m", at)
        reason = "corner"
    end
    -- behind a player: as fast as they go with a gap of LEAD_TIME, and slow enough to stop
    -- LEAD_GAP behind them if they do
    local gap, v, who = lead(pts)
    if gap then
        local room = gap - LEAD_GAP
        local follow = math.max(0, math.min(v + math.clamp((room - v * LEAD_TIME) * 0.1, -3, 3), math.sqrt(v * v + 2 * STOPPING * math.max(room, 0))))
        if follow < want then
            want, why = follow, string.format("%s %d m ahead", who.name, math.max(gap, 0))
            reason, corner, stop_in = "player", follow, math.max(gap, 0)
            local cut_at = utf8.offset(who.name, 17)
            lead_name, lead_room, lead_v = cut_at and who.name:sub(1, cut_at - 1) .. "…" or who.name, room, v
        end
    end
    -- down to a stop where the route ends
    local stop = to_end and math.sqrt(2 * STOPPING * math.max(to_end - STOP_SHORT, 0)) or math.huge
    if stop < want then
        want, why = stop, string.format("destination in %d m", to_end)
        reason, stop_in = "stop", to_end
        corner = want
    end
    cruise_to, cruise_why = want * 3.6, why

    -- the pedals: brakes for corners only (a lower limit ahead the cruise control lets off
    -- for); the throttle while slower than the cruise control goes, moving, and off its own
    local throttle, brake = 0, 0
    local over = t.speed - want
    local stopping = want < 1 and (stop <= want or reason == "player")
    -- toward the stop the brakes come in sooner: coasting alone runs past it
    local over_by = reason == "stop" and 0.3 or BRAKE_OVER
    if corner <= want and (over > over_by or stopping and t.speed > 0.2) then
        -- firmly at the very end, or it creeps past
        brake = math.clamp(over * (reason == "stop" and 0.25 or BRAKE_PER), stopping and 0.3 or 0.05, BRAKE_MOST)
        if reason == "player" then
            -- as hard as down to their speed in the room there is needs (full braking: about 6 m/s²)
            local need = (t.speed ^ 2 - lead_v ^ 2) / (2 * math.max(lead_room, 1))
            brake = math.clamp(need / 6, stopping and 0.3 or 0.05, BRAKE_MOST)
        end
        cruise_why ..= ", braking"
    elseif stopping and reason == "player" then
        -- standing behind them: held, the player drives off when they do
        brake = 0.3
    elseif (want < LOW or own) and not cruising and t.speed > MOVING then
        throttle = math.clamp((want - t.speed) * THROTTLE_PER, 0, THROTTLE_MOST)
        cruise_why ..= ", own throttle"
        if reason ~= "stop" then reason = "own" end
    end
    if pedals and (brake > 0 or throttle > 0 or braking) then
        haulx.input.pedals(throttle, brake)
        braking = brake > 0 or throttle > 0
        if brake > 0 then own = true end
    end

    if wait > 0 then return end
    local function press(button)
        haulx.input.press(button)
        wait = PRESS_EVERY
    end
    if not cruising then
        -- on again (at the speed driven then) once fast enough for it
        if (own or cut) and want >= LOW and t.speed >= LOW and brake == 0 then
            press("cruiectrl")
            own, cut = false, false
        end
        return
    end
    own, cut = false, false
    -- too slow for it: off, autopilot drives; not while it is slowing for a vehicle ahead
    -- (well under the speed set)
    if want < LOW and pedals and t.speed > MOVING and t.speed > t.cruise_control - 2 then
        press("cruiectrl")
        own = true
        return
    end
    local diff = cruise_to - t.cruise_control * 3.6
    if diff > DEADBAND then
        press("cruiectrlinc")
    elseif diff < -DEADBAND then
        press("cruiectrldec")
    end
end

-- The indicator on the way the lane is moving over, or the route turns ahead; off once past.
local function indicate(t, dt, lane, route, look_m)
    blink_wait -= dt
    if blink_wait > 0 then return end
    local side = lane.change ~= 0 and lane.change or waiting
    local turn = route and route.turns[1]
    if side == 0 and turn and turn.metres < look_m then
        local keep = turn.kind == "keep_left" or turn.kind == "keep_right"
        if not keep or math.abs(turn.angle) >= KEEP_BENDS then
            side = LEFT[turn.kind] and -1 or RIGHT[turn.kind] and 1 or 0
        end
    end
    if not haulx.settings.get("blinkers") then side = 0 end
    local on = t.left_blinker and -1 or t.right_blinker and 1 or 0
    blinking = on
    if side ~= 0 and on ~= side then
        haulx.input.press(side < 0 and "lblinker" or "rblinker")
        blink, blink_wait = side, BLINK_EVERY
    elseif side == 0 and blink ~= 0 then
        -- off again if still on as autopilot put it (the game may have turned it off itself)
        if on == blink then haulx.input.press(blink < 0 and "lblinker" or "rblinker") end
        blink, blink_wait = 0, BLINK_EVERY
    end
end

local speed = 0 -- m/s, last tick
-- The route's end, held once near: the route is worked out again every second, and close to its
-- end may jump (to another parking place, or round again once a little past).
local end_at = nil
local NEAR_END = 200

-- Whether the route `metres` long still ends near `e`.
local function pts_end_near(metres, e)
    local pts = haulx.nav.ahead(metres + 30)
    local p = pts and pts[#pts]
    return p and (p[1] - e[1]) ^ 2 + (p[2] - e[2]) ^ 2 < 15 ^ 2
end

-- Metres to the route's end, or nil without one.
local function arrival(t, route)
    local last = route and route.turns[#route.turns]
    local metres = last and last.kind == "arrive" and last.metres or nil
    local x, z = t.position[1], t.position[3]
    if metres and metres < NEAR_END then
        local pts = haulx.nav.ahead(metres + 30)
        local e = pts and pts[#pts]
        -- a new end (far from the one held): hold that
        if e and (not end_at or (e[1] - end_at[1]) ^ 2 + (e[2] - end_at[2]) ^ 2 > 50 ^ 2 and not end_at.close) then
            end_at = { e[1], e[2] }
            haulx.log.info(string.format("the route ends in %.0f m: slowing to a stop there", metres))
        end
    end
    if not end_at then return metres end
    local straight = math.sqrt((x - end_at[1]) ^ 2 + (z - end_at[2]) ^ 2)
    -- close by now: stay on this end whatever the route does
    if straight < 60 then end_at.close = true end
    if straight > NEAR_END * 1.5 and not end_at.close then
        end_at = nil
        return metres
    end
    -- along the route while it still ends there, else straight to it
    if metres and pts_end_near(metres, end_at) then return math.min(metres, straight + 40) end
    return straight
end
local lane_change = 0
local SIGNAL_FIRST = 2 -- s the indicator is on before going over
local TRAILER = 14 -- m from the truck's position back to the end of its trailer

-- TruckersMP: a player in the lane beside on `side` (-1 left, 1 right), from beside the trailer
-- to just ahead of the cab, further back and ahead the faster they close: their name, or nil.
local function side_taken(t, side)
    local tr = haulx.game.multiplayer and haulx.traffic.get()
    if not tr then return nil end
    local a = t.orientation[1] * 2 * math.pi
    local dx, dy = -math.sin(a), -math.cos(a)
    for _, p in tr.players do
        if p.distance < 150 then
            local vx, vy = p.position[1] - t.position[1], p.position[3] - t.position[3]
            local fwd = vx * dx + vy * dy
            local across = (vx * -dy + vy * dx) * side
            local v = p.velocity[1] * dx + p.velocity[3] * dy
            local half = p.size[3] / 2
            local behind = TRAILER + half + 10 + math.max(v - t.speed, 0) * 4
            local ahead = CAB + half + 5 + math.max(t.speed - v, 0) * 2
            -- not one coming the other way
            if v > -1 and across > 1.5 and across < 6.5 and fwd > -behind and fwd < ahead then return p.name end
        end
    end
    return nil
end

-- The last lane long enough to steer by, how long it has stood in, and how far driven since: an
-- intersection's lanes overlap, and for a moment the one found may end just ahead (a wrong one).
local good, held, gone = nil, 0, 0
local HOLD = 0.8 -- s

local function length(pts)
    local l = 0
    for i = 2, #pts do
        l += math.sqrt((pts[i][1] - pts[i - 1][1]) ^ 2 + (pts[i][2] - pts[i - 1][2]) ^ 2)
    end
    return l
end

function tick(t, dt)
    now += dt
    speed = t.speed
    local was_cruising = cruising
    cruising = t.cruise_control > 0
    local key = haulx.settings.get("key")
    if key ~= "None" and haulx.keys.pressed(key) then
        if on then stop("off") else end_at = nil; start() end
    end
    if not on then
        good = nil
        return
    end
    if t.paused then return end
    local look = math.max(8, t.speed * haulx.settings.get("look"))
    local reach = math.max(look + 20, CORNERS_AHEAD)
    local lane = haulx.nav.lane(reach)
    -- over to another lane: the indicator first, then once the lane beside is clear (and back, if
    -- someone comes before the truck is halfway over)
    if lane and lane.change ~= 0 then
        if lane.change ~= pending then pending, signalled = lane.change, 0 end
        signalled += dt
        blocked = side_taken(t, lane.change)
        local first = haulx.settings.get("blinkers") and SIGNAL_FIRST or 0
        local here = (signalled < first or blocked) and haulx.nav.lane(reach, { stay = true })
        if here and #here.points >= 2 then
            waiting, lane = pending, here
        else
            waiting = 0
        end
    else
        pending, signalled, waiting, blocked = 0, 0, 0, nil
    end
    local short = lane and #lane.points >= 2 and length(lane.points) < look + 10
    if lane and #lane.points >= 2 and not short then
        good, held, gone = lane, 0, 0
    elseif good and held < HOLD then
        held += dt
        gone += t.speed * dt
        lane = good
    end
    if not lane or #lane.points < 2 then
        lost += dt
        if lost > 0.5 then stop("lane") end
        return
    end
    lost = 0
    -- the aim point, in the truck's frame (map y runs south: right of heading (dx, dy) is (-dy, dx))
    local aim = along(lane.points, look + (lane == good and gone or 0))
    local a = t.orientation[1] * 2 * math.pi
    local dx, dy = -math.sin(a), -math.cos(a)
    local vx, vy = aim[1] - t.position[1], aim[2] - t.position[3]
    local fwd = vx * dx + vy * dy
    local right = vx * -dy + vy * dx
    local alpha = math.atan2(right, math.max(fwd, 1))
    local wheel = math.atan(2 * WHEELBASE * math.sin(alpha) / look)
    -- the game's steering: positive is left
    local want = math.clamp(-wheel / FULL_LOCK * haulx.settings.get("strength") / 100, -1, 1)
    -- standing: the wheel as it is
    if t.speed >= MIN_SPEED then
        local step = RATE * dt
        steer += math.clamp(want - steer, -step, step)
        haulx.input.steer_to(steer)
    end
    local route = haulx.nav.route()
    local to_end = haulx.settings.get("arrive") and arrival(t, route) or nil
    keep_speed(t, dt, lane.points, was_cruising, to_end)
    indicate(t, dt, lane, route, math.max(BLINK_LEAST, t.speed * BLINK_AHEAD))
    -- at the destination: stopped, the parking brake on, and off
    if to_end and to_end < STOP_SHORT + 15 and t.speed < 0.5 then
        if not t.parking_brake then haulx.input.press("parkingbrake") end
        haulx.log.ok(string.format("arrived, %.0f m from the route's end: parking brake on, off", to_end))
        end_at = nil
        return stop("arrived")
    end
    lane_change = lane.change
end

function on_event(name, data)
    if name == "input_lost" and data.lease == "pedals" then
        -- the player's foot on a pedal: the cruise control alone from here
        pedals, braking = false, false
    end
    if name == "input_lost" and data.lease == "steering" then
        on = false
        ended, ended_at = "hand", now
        cruise_off()
    end
end

function on_disable()
    stop()
end

-- The pill at the top of the screen: what autopilot does and why the speed is what it is.
local LANE = "M4 16 L6.5 2 M14 16 L11.5 2 M9 3 V5.5 M9 8 V10.5 M9 13 V15.5"
local HAND = "M5 9 V4.5 a1.2 1.2 0 0 1 2.4 0 V8 M7.4 8 V3.2 a1.2 1.2 0 0 1 2.4 0 V8 M9.8 8 V4 a1.2 1.2 0 0 1 2.4 0 V9.5 C12.2 13 10.5 15.5 8 15.5 C5.8 15.5 4.5 14 3.6 12 L2.6 9.8 a1.1 1.1 0 0 1 2 -0.9 L5 9.5"
local WARN = "M9 2 L16.5 15.5 H1.5 Z M9 7 V10.5 M9 13 V13.2"
local ICONS = {
    limit = "M8 2 a6 6 0 1 0 0.01 0",
    corner = "M3 13 C3 7 6 4 12 4 M9.5 1.8 L12 4 L9.5 6.2",
    right = "M4 14 V9 C4 6 6 5 12 5 M9.5 2.5 L12 5 L9.5 7.5",
    left = "M12 14 V9 C12 6 10 5 4 5 M6.5 2.5 L4 5 L6.5 7.5",
    own = "M3 14 H7 L8 4 H4 Z",
    ahead = "M4 3 H12 V12 H4 Z M5 12 V14 M11 12 V14",
    stop = "M4 15 V2 M4 2.5 H12 L10.5 5 L12 7.5 H4",
    hold = "M5 3 V13 M11 3 V13",
    key = "M2 4 H14 V12 H2 Z",
}
local GREEN, YELLOW, BLUE, SOFT, GREY = "#5BD18B", "#F2B705", "#8AB4F8", "#C3C9D0", "#3A3F46"
local ON = { dot = GREEN, dot_ink = "#0E1A12", main = LANE }

-- {dot, dot_ink, main, title, value, detail, icon, color} for now, or nil.
local function pill()
    if on then
        local p = table.clone(ON)
        p.title = "Autopilot"
        if speed < MIN_SPEED then
            p.dot, p.dot_ink = GREY, "#FFFFFF"
            p.value, p.detail, p.icon, p.color = "Holding", "standing still", ICONS.hold, SOFT
        elseif waiting ~= 0 then
            p.title = "Changing lane"
            local right = waiting > 0
            p.value, p.detail, p.icon, p.color = right and "Right" or "Left", blocked and "waiting for " .. blocked or "signalling", right and ICONS.right or ICONS.left, blocked and YELLOW or GREEN
        elseif lane_change ~= 0 then
            p.title = "Changing lane"
            local right = lane_change > 0
            p.value, p.detail, p.icon, p.color = right and "Right" or "Left", "for the route", right and ICONS.right or ICONS.left, GREEN
        elseif cruise_to then
            local kmh = string.format("%d km/h", math.floor(cruise_to + 0.5))
            if reason == "stop" then
                p.value, p.detail, p.icon, p.color = string.format("%d m", math.floor(stop_in / 10 + 0.5) * 10), "to the stop", ICONS.stop, GREEN
            elseif reason == "player" then
                p.value, p.detail, p.icon, p.color = string.format("%d m", math.floor(stop_in + 0.5)), "behind " .. lead_name, ICONS.ahead, YELLOW
            elseif reason == "corner" then
                p.value, p.detail, p.icon, p.color = kmh, "for the bend", ICONS.corner, YELLOW
            elseif reason == "own" then
                p.value, p.detail, p.icon, p.color = kmh, "own throttle", ICONS.own, BLUE
            else
                p.value, p.detail, p.icon, p.color = kmh, reason == "limit" and "limit" or "your max", ICONS.limit, "#FF7A6B"
            end
        end
        return p
    end
    if not ended or now - ended_at > SHOW_ENDED then return nil end
    local key = haulx.settings.get("key")
    if ended == "hand" then
        return { dot = "#FFFFFF", dot_ink = "#17191C", main = HAND, title = "Steering is yours" }
    elseif ended == "lane" then
        return { dot = YELLOW, dot_ink = "#17191C", main = WARN, title = "No lane here", value = "Steer", detail = "yourself", icon = HAND, color = YELLOW }
    elseif ended == "grip" then
        return { dot = YELLOW, dot_ink = "#17191C", main = HAND, title = "Let go of the wheel", value = "then", detail = "try again", icon = ICONS.key, color = YELLOW }
    elseif ended == "arrived" then
        return { dot = GREY, dot_ink = SOFT, main = ICONS.stop, title = "Arrived", value = "", detail = "parking brake on" }
    end
    return { dot = GREY, dot_ink = SOFT, main = LANE, title = "Autopilot off", value = key ~= "None" and key or nil, detail = key ~= "None" and "turns it on" or nil, icon = ICONS.key, color = SOFT }
end

local H, PAD = 44, 44

function on_hud(ui)
    if not haulx.settings.get("show_hud") then return end
    local p = pill()
    -- while the player arranges the HUD, a pill to place
    if not p and haulx.hud_editing() then
        p = table.clone(ON)
        p.title = "Autopilot"
    end
    if not p then return end
    local w, sh = ui:display_size()
    local k = ui:scale()
    local tw = ui:text_size(p.title, "bold", 14)
    local width = 8 + 30 + 12 + tw + 16
    local vw, dw = 0, 0
    if p.detail then
        vw = p.value ~= "" and (ui:text_size(p.value, "semi", 14)) or 0
        dw = ui:text_size(p.detail, "medium", 14)
        width += 12 + 1 + 12 + (p.icon and 16 + 7 or 0) + vw + (vw > 0 and 4 or 0) + dw
    end
    ui:canvas("pill", w / 2 - (width / 2 + PAD) * k, (24 - PAD) * k, (width + 2 * PAD) * k, (H + 2 * PAD) * k, function()
        local x, y = PAD, PAD
        ui:draw_rect(x, y, width, H, "#101215DB", { rounding = H / 2, shadow = true })
        ui:draw_circle(x + 8 + 15, y + H / 2, 15, p.dot)
        ui:draw_path(p.main, x + 8 + 6.5, y + H / 2 - 8.5, 17, p.dot_ink, { view = 18, stroke = 1.9 })
        local tx = x + 8 + 30 + 12
        ui:draw_text(tx, y + H / 2, p.title, "#FFFFFF", { font = "bold", size = 14, valign = "middle" })
        if not p.detail then return end
        tx += tw + 12
        ui:draw_rect(tx, y + H / 2 - 9, 1, 18, "#FFFFFF33")
        tx += 13
        if p.icon then
            ui:draw_path(p.icon, tx, y + H / 2 - 8, 16, p.color, { stroke = 1.8 })
            tx += 16 + 7
        end
        if vw > 0 then
            ui:draw_text(tx, y + H / 2, p.value, "#FFFFFF", { font = "semi", size = 14, valign = "middle" })
            tx += vw + 4
        end
        ui:draw_text(tx, y + H / 2, p.detail, SOFT, { font = "medium", size = 14, valign = "middle" })
    end, { scale = k })
end
