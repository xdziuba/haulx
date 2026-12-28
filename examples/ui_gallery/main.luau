-- Every widget and drawing call of API 2 in one window, for plugin authors and tests.

local state = {
	unit = 1,
	mode = "metric",
	litres = 410,
	gears = 12,
	notes = "Night drive, no tolls.",
	speed = 80,
	color = "#F5B32DFF",
	trips = {
		{ date = "12 Dec", cargo = "Concrete stairs", income = 16512 },
		{ date = "13 Dec", cargo = "Apples", income = 4210 },
		{ date = "14 Dec", cargo = "Excavator", income = 23890 },
	},
	speeds = { 62, 70, 81, 85, 84, 79, 90, 88, 72, 65, 50, 58 },
	shelf = { "Rock Antenne", "Open FM", "RMF Classic" },
	dropped = nil,
	first = true,
}

local function sort_trips(column, ascending)
	local key = ({ "date", "cargo", "income" })[column]
	table.sort(state.trips, function(a, b)
		if ascending then return a[key] < b[key] end
		return a[key] > b[key]
	end)
end

local function widgets(ui)
	local changed, i = ui:combo("Units", state.unit, { "km, litres", "miles, gallons" })
	if changed then state.unit = i end
	if ui:radio("Metric", state.mode == "metric") then state.mode = "metric" end
	ui:same_line()
	if ui:radio("Imperial", state.mode == "imperial") then state.mode = "imperial" end
	_, state.litres = ui:input_number("Tank (l)", state.litres, { step = 10, min = 100, max = 1500, integer = true })
	_, state.gears = ui:input_number("Gears", state.gears, { min = 4, max = 18, integer = true })
	_, state.speed = ui:drag("Limit", state.speed, { speed = 0.5, min = 30, max = 130, format = "%.0f km/h" })
	_, state.color = ui:color_edit("Accent", state.color, { alpha = true })
	_, state.notes = ui:input_multiline("Notes", state.notes, 48)
	ui:bullet("A bullet line")
	ui:disabled(true, function()
		ui:button("Disabled button")
	end)
	ui:plot("speeds", state.speeds, { min = 0, max = 100, height = 40, overlay = "km/h" })
	ui:plot("bars", state.speeds, { kind = "bars", height = 40 })
end

local function structure(ui)
	ui:tree("Truck", function()
		ui:text("Scania S 730")
		ui:tree("Trailer", function()
			ui:text("Curtainside, 13.6 m")
		end)
	end, { open = true })
	ui:collapsing("Job", function()
		ui:indent(function()
			ui:text("Berlin to Poznan")
		end)
	end, { open = true })

	local column, ascending = ui:table("trips", {
		"Date",
		{ name = "Cargo", stretch = true },
		{ name = "Income", width = 70, sort = "desc" },
	}, function()
		for n, trip in state.trips do
			ui:next_column()
			ui:text(trip.date)
			ui:next_column()
			ui:selectable(trip.cargo)
			ui:context_menu("trip" .. n, function()
				if ui:menu_item("Delete", { shortcut = "Del" }) then
					table.remove(state.trips, n)
				end
			end)
			ui:next_column()
			ui:text(tostring(trip.income))
		end
	end, { sortable = true, borders = true, row_bg = true, height = 110 })
	if column then sort_trips(column, ascending) end
end

local function popups(ui)
	if ui:button("Options") or state.first then ui:open_popup("options") end
	ui:popup("options", function()
		ui:menu_item("Export CSV")
		ui:menu("Units", function()
			ui:menu_item("km", { selected = state.unit == 1 })
			ui:menu_item("miles", { selected = state.unit == 2 })
		end)
		ui:separator()
		if ui:menu_item("Close") then ui:close_popup() end
	end)
	ui:same_line()
	if ui:button("Delete all") or state.first then ui:open_popup("confirm") end
	ui:modal("confirm", "Delete all trips?", function()
		ui:text("This cannot be undone.")
		if ui:button("Delete") then state.trips = {}; ui:close_popup() end
		ui:same_line()
		if ui:button("Cancel") then ui:close_popup() end
	end)
	state.first = false

	for _, name in state.shelf do
		ui:selectable(name)
		ui:drag_source("station", name)
	end
	ui:button(state.dropped and ("Playing " .. state.dropped) or "Drop a station here")
	local got = ui:drop_target("station")
	if got then state.dropped = got end
	local item = ui:last_item()
	if item.hovered then ui:tooltip(string.format("%d x %d", item.w, item.h)) end
end

local function drawing(ui)
	ui:dummy(320, 120)
	local item = ui:last_item()
	local x, y = item.x, item.y
	ui:draw_gradient(x, y, 320, 120, "#1B2230", "#0E1117")
	ui:draw_rect(x + 4, y + 4, 312, 112, "accent", { rounding = 8, outline = 1.5 })
	ui:draw_line(x + 16, y + 100, x + 300, y + 100, "border", 1)
	local pts = {}
	for n, v in state.speeds do
		table.insert(pts, x + 16 + (n - 1) * 26)
		table.insert(pts, y + 100 - v * 0.8)
	end
	ui:clip(x + 16, y + 16, 150, 100, function()
		ui:draw_polyline(pts, "accent", { thickness = 2 })
	end)
	ui:draw_polyline({ x + 250, y + 20, x + 290, y + 20, x + 270, y + 50 }, "#E5484D", { fill = true })
	ui:draw_bezier({ x + 180, y + 90, x + 200, y + 20, x + 240, y + 110, x + 290, y + 60 }, "text", 2)
end

local function images(ui)
	ui:image("images/haulx.png", 56, 56, { rounding = 12 })
	ui:same_line(12)
	ui:image("images/haulx.png", 120, 56, { fit = "contain" })
	ui:same_line(12)
	ui:image("images/haulx.png", 56, 56, { tint = "#FFFFFF80" })
	local w, h = ui:image_size("images/haulx.png")
	ui:text_disabled(w and string.format("%d x %d px", w, h) or "loading")
	ui:font({ file = "fonts/JetBrainsMono-Medium.ttf", size = 26 }, function()
		ui:text("88.5 km/h")
	end)
	local mono = { file = "fonts/JetBrainsMono-Medium.ttf", size = 12 }
	local tw = ui:text_size("12:45", mono)
	ui:dummy(tw, 18)
	local item = ui:last_item()
	ui:draw_text(item.x, item.y, "12:45", "accent", { font = mono })
end

function on_ui(ui)
	ui:window("Fits its contents", { bar = false, auto_resize = true, x = 700, y = 120 }, function()
		ui:font("heading", function() ui:text("No title bar") end)
		ui:text_disabled("Sized to fit, remembered where the player puts it.")
		ui:button("A button")
	end)
	ui:window("Limits", { x = 700, y = 300, w = 300, h = 160, min = { 240, 120 }, max = { 520, 400 }, scroll = false }, function()
		ui:text("Resizable between 240 x 120 and 520 x 400.")
	end)
	ui:window("UI gallery", { w = 420, h = 760 }, function()
		ui:child("gallery", 0, function()
			ui:section({ pad = 14 }, function()
				images(ui)
				ui:separator()
				widgets(ui)
				ui:separator()
				structure(ui)
				ui:separator()
				popups(ui)
				ui:separator()
				drawing(ui)
			end)
		end)
	end)
end

-- A HUD card shown only while parked: while the player arranges the HUD it shows anyway, so it
-- can be placed.
local speed = 0

function tick(t)
	speed = t.speed
end

function on_hud(ui)
	if math.abs(speed) > 1 and not haulx.hud_editing() then return end
	local w = ui:display_size()
	ui:canvas("parked", w - 264, 120, 240, 64, function()
		ui:draw_rect(0, 0, 240, 64, "#17191CE6", { rounding = 12, shadow = true })
		ui:draw_image("images/haulx.png", 12, 12, 40, 40, { rounding = 8 })
		ui:draw_text(64, 32, "Parked", "#F2F3F5", { font = { file = "fonts/JetBrainsMono-Medium.ttf", size = 20 }, valign = "middle" })
	end)
end
