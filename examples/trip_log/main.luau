-- Trip log: every job from pickup to delivery, with what it earned and what it cost.
-- Shows API 2 at work: job and gameplay events with their values, require, timers, tables in
-- storage, and a CSV file per month through haulx.fs.

local fmt = require("./lib/format")

type Trip = {
	at: number, -- os.time() when it ended
	from: string,
	to: string,
	cargo: string,
	km: number,
	income: number,
	xp: number,
	fines: number,
	tolls: number,
	ferries: number,
	fuel: number, -- litres burnt
	damage: number, -- 0..1
	status: "delivered" | "cancelled",
}

local KEEP = 300 -- trips kept for the window; the CSV files keep them all
local HEADER = "date,from,to,cargo,km,income,xp,fines,tolls,ferries_and_trains,fuel_l,damage_pct,status\n"

local trips: { Trip } = haulx.storage.get("trips") or {}
local current = haulx.storage.get("current") -- the job under way, saved now and then
local prev_fuel: number? = nil
local month = fmt.month(os.time())

local function save_current()
	haulx.storage.set("current", current)
end

-- with a game crash the trip so far is kept, not lost
haulx.timer.every(30, save_current)

local function start(t)
	local j = t.job
	current = {
		from = if j.source_city ~= "" then j.source_city else "?",
		to = j.city,
		cargo = j.cargo,
		odometer = t.odometer,
		fines = 0,
		tolls = 0,
		ferries = 0,
		fuel = 0,
	}
	save_current()
end

local function costs(trip): number
	return trip.fines + trip.tolls + trip.ferries
end

local function finish(status: "delivered" | "cancelled", data)
	local c = current
	if not c then
		return
	end
	local trip: Trip = {
		at = os.time(),
		from = c.from,
		to = c.to,
		cargo = c.cargo,
		km = data.distance_km or c.km_now or 0,
		income = if status == "delivered" then (data.revenue or 0) else -(data.penalty or 0),
		xp = data.xp or 0,
		fines = c.fines,
		tolls = c.tolls,
		ferries = c.ferries,
		fuel = c.fuel,
		damage = data.cargo_damage or 0,
		status = status,
	}
	table.insert(trips, 1, trip)
	while #trips > KEEP do
		table.remove(trips)
	end
	haulx.storage.set("trips", trips)
	current = nil
	save_current()

	local file = "trips/" .. fmt.month(trip.at) .. ".csv"
	if not haulx.fs.exists(file) then
		haulx.fs.write(file, HEADER)
	end
	local row = {
		os.date("%Y-%m-%d %H:%M", trip.at), trip.from, trip.to, trip.cargo, string.format("%.0f", trip.km),
		trip.income, trip.xp, trip.fines, trip.tolls, trip.ferries, string.format("%.1f", trip.fuel),
		string.format("%.1f", trip.damage * 100), trip.status,
	}
	for i, v in row do
		row[i] = fmt.csv(v)
	end
	haulx.fs.append(file, table.concat(row, ",") .. "\n")

	if haulx.settings.get("notify") then
		if status == "delivered" then
			local spent = costs(trip)
			haulx.notify.show({
				title = "Delivered to " .. trip.to,
				text = fmt.money(trip.income) .. " · " .. fmt.km(trip.km) .. (if spent > 0 then " · costs " .. fmt.money(spent) else ""),
				kind = "ok",
			})
		else
			haulx.notify.show({ title = "Job cancelled", text = "Penalty " .. fmt.money(-trip.income), kind = "warn" })
		end
	end
end

function tick(t, dt)
	if t.job and not current then
		start(t)
	elseif current and not t.job then
		current = nil -- another save loaded: that job is not ours to log
		save_current()
	end
	if current and prev_fuel and t.fuel < prev_fuel then
		current.fuel += prev_fuel - t.fuel
	end
	prev_fuel = t.fuel
	if current then
		current.km_now = t.odometer - current.odometer
	end
end

function on_event(name, data)
	if name == "refuel" then
		return -- litres put in: not burnt, so nothing to count
	end
	if name ~= "gameplay" or not current then
		return
	end
	if data.id == "player.fined" then
		current.fines += data.amount or 0
	elseif data.id == "player.tollgate.paid" then
		current.tolls += data.amount or 0
	elseif data.id == "player.use.ferry" or data.id == "player.use.train" then
		current.ferries += data.amount or 0
	elseif data.id == "job.delivered" then
		finish("delivered", data)
	elseif data.id == "job.cancelled" then
		finish("cancelled", data)
	end
end

function on_disable()
	save_current()
end

local function month_shift(m: string, by: number): string
	local y, mo = m:match("(%d+)-(%d+)")
	local t = os.time({ year = tonumber(y) :: number, month = (tonumber(mo) :: number) + by, day = 1 })
	return fmt.month(t)
end

local function stat(ui, label: string, value: string)
	ui:group(function()
		ui:font("label", function()
			ui:text_disabled(label)
		end)
		ui:font("heading", function()
			ui:text(value)
		end)
	end)
end

function on_ui(ui)
	ui:window("Trip log", { x = 420, y = 70, w = 520, h = 600, padding = false }, function()
		ui:section({ bg = "panel", pad = 18, line = true }, function()
			if current then
				ui:font("label", function()
					ui:text_disabled("ON THE ROAD")
				end)
				ui:font("heading", function()
					ui:text(current.from .. "  →  " .. current.to)
				end)
				ui:text_disabled(current.cargo)
				ui:dummy(0, 6)
				stat(ui, "Driven", fmt.km(current.km_now or 0))
				ui:same_line(28)
				stat(ui, "Fuel", fmt.litres(current.fuel))
				ui:same_line(28)
				stat(ui, "Fines", fmt.money(current.fines))
				ui:same_line(28)
				stat(ui, "Tolls", fmt.money(current.tolls + current.ferries))
			else
				ui:text_disabled("No job right now. Take one and it is logged from pickup to delivery.")
			end
		end)

		local shown, income, spent, km, fuel = {}, 0, 0, 0, 0
		for _, trip in trips do
			if fmt.month(trip.at) == month then
				table.insert(shown, trip)
				income += trip.income
				spent += costs(trip)
				km += trip.km
				fuel += trip.fuel
			end
		end

		ui:section({ pad = { 18, 14 }, line = true }, function()
			if ui:icon_button("prev", { id = "older", tooltip = "Month before" }) then
				month = month_shift(month, -1)
			end
			ui:same_line()
			ui:font("semi", function()
				ui:text(os.date("%B %Y", os.time({ year = tonumber(month:sub(1, 4)) :: number, month = tonumber(month:sub(6, 7)) :: number, day = 1 })) :: string)
			end)
			ui:same_line()
			if ui:icon_button("next", { id = "newer", tooltip = "Month after" }) then
				month = month_shift(month, 1)
			end
			ui:dummy(0, 4)
			stat(ui, "Jobs", tostring(#shown))
			ui:same_line(28)
			stat(ui, "Earned", fmt.money(income))
			ui:same_line(28)
			stat(ui, "Costs", fmt.money(spent))
			ui:same_line(28)
			stat(ui, "Driven", fmt.km(km))
			ui:same_line(28)
			stat(ui, "Fuel", fmt.litres(fuel))
		end)

		ui:child("trips", -56, function()
			ui:section({ pad = { 10, 6 } }, function()
				if #shown == 0 then
					ui:dummy(0, 8)
					ui:text_disabled("No deliveries this month.")
				end
				for i, trip in shown do
					local extra = if costs(trip) > 0 then " · costs " .. fmt.money(costs(trip)) else ""
					local damage = if trip.damage > 0.005 then string.format(" · %.0f%% damage", trip.damage * 100) else ""
					ui:item("t" .. i, {
						title = trip.from .. " → " .. trip.to .. (if trip.status == "cancelled" then " (cancelled)" else ""),
						subtitle = fmt.when(trip.at) .. " · " .. trip.cargo .. " · " .. fmt.km(trip.km) .. " · " .. fmt.money(trip.income) .. extra .. damage,
						tile = trip.to,
					})
				end
			end)
		end)

		ui:section({ pad = { 18, 12 }, line = true }, function()
			if ui:button("Open the CSV files") then
				haulx.fs.reveal("trips")
			end
			ui:same_line()
			ui:text_disabled("One file a month, for any spreadsheet.")
		end)
	end)
end
