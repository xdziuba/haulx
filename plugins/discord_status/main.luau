-- Your job and drive on your Discord profile, through the Discord app on this computer.

local job_key = nil
local since = os.time()
local last = { details = nil, state = nil }
local latest = nil

local function tonnes(kg)
    return string.format("%.0f t", kg / 1000)
end

-- What to show now: details (the first line) and state (the second).
local function status(t)
    local j = t.job
    if j then
        local key = j.source_city .. j.city .. j.cargo
        if key ~= job_key then
            job_key = key
            since = os.time()
        end
        local details = j.loaded and string.format("Hauling %s of %s", tonnes(j.cargo_mass), j.cargo)
            or ("Picking up " .. j.cargo .. " in " .. j.source_city)
        local state = "to " .. j.city
        local r = haulx.settings.get("show_km") and haulx.nav.route()
        if r and j.loaded then
            state = string.format("to %s, %d km to go", j.city, math.floor(r.distance_km + 0.5))
        end
        return details, state
    end
    if job_key then
        job_key = nil
        since = os.time()
    end
    local here = haulx.world.here()
    if here then
        return "Driving freely", "in " .. (here.city_name or here.country_name)
    end
    return "Driving freely", nil
end

haulx.timer.every(5, function()
    if not latest then return end
    local details, state = status(latest)
    -- Discord takes a few updates a minute: send only a change
    if details == last.details and state == last.state then return end
    last.details, last.state = details, state
    haulx.discord.presence({ details = details, state = state, start = since })
end)

function tick(t)
    latest = t
end
