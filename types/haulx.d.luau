--!strict
-- Types of the Haulx plugin API 2, for luau-lsp.
-- VS Code: install "Luau Language Server" and add to .vscode/settings.json:
--   "luau-lsp.types.definitionFiles": ["path/to/haulx.d.luau"],
--   "luau-lsp.platform.type": "standard"

type Controls = {
	steering: number,
	throttle: number,
	brake: number,
	clutch: number,
}

type Telemetry = {
	frame: number,
	paused: boolean,
	game_time_min: number,
	speed: number,
	engine_rpm: number,
	gear: number,
	displayed_gear: number,
	cruise_control: number,
	parking_brake: boolean,
	input: Controls,
	effective: Controls,
	fuel: number,
	fuel_range: number,
	rest_stop_min: number,
	odometer: number,
	position: { number },
	orientation: { number },
	speed_limit: number,
	nav_distance: number,
	nav_time: number,
	left_blinker: boolean,
	right_blinker: boolean,
	low_beam: boolean,
	high_beam: boolean,
	wipers: boolean,
	-- Wear 0..1: the truck's worst part, the trailer's worst part, the cargo.
	truck_wear: number,
	trailer_wear: number,
	cargo_damage: number,
	-- The active job, or nil.
	job: Job?,

	engine_on: boolean,
	electric_on: boolean,
	-- Retarder level now, 0 = off (haulx.truck().retarder_steps is the most).
	retarder: number,
	motor_brake: boolean,
	differential_lock: boolean,
	lift_axle: boolean,
	-- H-shifter slot the stick is in, 0 = neutral.
	hshifter_slot: number,
	-- Average consumption, litres per km.
	fuel_avg: number,
	-- AdBlue, litres (0 in ATS and in trucks without it).
	adblue: number,
	-- psi
	oil_pressure: number,
	-- °C
	oil_temp: number,
	water_temp: number,
	brake_temp: number,
	-- V
	battery_voltage: number,
	-- psi
	air_pressure: number,
	-- Dashboard warning lights.
	warnings: { fuel: boolean, adblue: boolean, air: boolean, air_emergency: boolean, oil: boolean, water: boolean, battery: boolean },
	lights: {
		parking: boolean,
		low_beam: boolean,
		high_beam: boolean,
		left_blinker: boolean,
		right_blinker: boolean,
		hazard: boolean,
		beacon: boolean,
		brake: boolean,
		reverse: boolean,
		-- 0 off, 1 dimmed, 2 full
		aux_front: number,
		aux_roof: number,
		-- Dashboard backlight 0..1.
		dashboard: number,
	},
	-- Wear 0..1 of each part of the truck.
	wear: { engine: number, transmission: number, cabin: number, chassis: number, wheels: number },
	-- In the truck's own space {x, y, z}: m/s, m/s², rad/s.
	velocity: { number },
	acceleration: { number },
	angular_velocity: { number },
	-- Where the cabin and the driver's head are moved from rest {position, orientation}.
	cabin_offset: Offset,
	head_offset: Offset,
	-- One per wheel of haulx.truck().wheels, in the same order.
	wheels: { Wheel },
	-- The trailers behind the truck, the first one hitched to it.
	trailers: { Trailer },
}

type Offset = { position: { number }, orientation: { number } }

type Wheel = {
	on_ground: boolean,
	-- Suspension travel, m.
	suspension: number,
	-- Rolling angle, turns 0..1.
	rotation: number,
	-- Steering angle, turns (-0.25..0.25).
	steering: number,
	-- Lift of a liftable axle 0..1.
	lift: number,
	-- What the wheel stands on, e.g. "road", "dirt", "grass".
	surface: string,
}

type Trailer = {
	connected: boolean,
	-- World position {x, y, z}, m, and orientation {heading, pitch, roll} in turns.
	position: { number },
	orientation: { number },
	velocity: { number },
	wear: { body: number, chassis: number, wheels: number },
	cargo_damage: number,
}

-- haulx.truck(): what the truck is, from the game's configuration.
type TruckInfo = {
	id: string,
	brand_id: string,
	brand: string,
	name: string,
	plate: string,
	plate_country: string,
	-- litres
	fuel_capacity: number,
	adblue_capacity: number,
	gears_forward: number,
	gears_reverse: number,
	ratios: { number },
	reverse_ratios: { number },
	differential_ratio: number,
	rpm_limit: number,
	retarder_steps: number,
	shifter: "arcade" | "automatic" | "manual" | "hshifter" | string,
	-- Position in the truck's space, radius in m.
	wheels: { { position: { number }, radius: number, steerable: boolean, powered: boolean, liftable: boolean } },
}

-- haulx.trailers(): what each trailer is.
type TrailerInfo = {
	id: string,
	brand: string,
	name: string,
	-- e.g. "curtainside", "dryvan", "flatbed"
	body: string,
	-- "single", "double", "b_double", ...
	chain: string,
	plate: string,
	plate_country: string,
	cargo_accessory: string,
}

type Job = {
	-- Where it goes, as shown in the game.
	city: string,
	company: string,
	-- The game's ids, e.g. "berlin", "tradeaux".
	city_id: string,
	company_id: string,
	-- Where it was picked up.
	source_city: string,
	source_company: string,
	source_city_id: string,
	source_company_id: string,
	cargo: string,
	cargo_id: string,
	-- Pieces of cargo and kg each.
	units: number,
	unit_mass: number,
	-- false until the cargo is on the trailer (for jobs that start empty).
	loaded: boolean,
	-- "cargo_market", "freight_market", "external_contracts", "quick_job", ...
	market: string,
	-- Special transport (oversize).
	special: boolean,
	-- kg
	cargo_mass: number,
	-- In the game's base currency (EUR in ETS2, USD in ATS).
	income: number,
	-- Game time (minutes, as game_time_min) the delivery is due.
	delivery_time: number,
	-- The game's route length when the job was taken, km.
	planned_km: number,
}

type HttpResponse = {
	status: number,
	body: string,
	headers: { [string]: string },
}

type HttpRequest = {
	url: string,
	method: string?,
	headers: { [string]: string }?,
	body: string?,
	timeout: number?,
}

type ServerRequest = { method: string, path: string, query: { [string]: string }, headers: { [string]: string }, body: string }
type ServerResponse = { status: number?, body: string?, json: any?, type: string?, headers: { [string]: string }? }
type Server = {
	port: number,
	url: string,
	lan_url: string?,
	broadcast: (self: Server, text: string) -> number,
	send: (self: Server, client: number, text: string) -> boolean,
	clients: (self: Server) -> number,
	close: (self: Server) -> (),
}
type CryptoFormat = "hex" | "raw" | "base64" | "base64url"
type OAuthLogin = { auth_url: string, token_url: string, client_id: string, client_secret: string?, scopes: { string }?, port: number, params: { [string]: string }? }
type OAuthRefresh = { token_url: string, client_id: string, client_secret: string?, refresh_token: string }

type Lease = "steering" | "pedals"

type Button =
	"lblinker"
	| "rblinker"
	| "flasher4way"
	| "light"
	| "hblight"
	| "horn"
	| "airhorn"
	| "lighthorn"
	| "beacon"
	| "wipers"
	| "parkingbrake"
	| "engine"
	| "cruiectrl"
	| "cruiectrlinc"
	| "cruiectrldec"
	| "cruiectrlres"
	| "gearup"
	| "geardown"
	| "retarderup"
	| "retarderdown"
	| "motorbrake"
	| "activate"

type SoundState = "loading" | "playing" | "paused" | "stopped" | "failed"

type Value = boolean | number | string

type ThemeColor = "bg" | "panel" | "sel" | "border" | "text" | "dim" | "accent" | "on_accent" | "ok" | "warn" | "err" | "track"

type Icon = "play" | "pause" | "stop" | "prev" | "next" | "heart" | "volume" | "search" | "eq" | "clock" | "truck" | "trailer" | "box"
	| "turn_left" | "turn_right" | "turn_slight_left" | "turn_slight_right" | "turn_keep_left" | "turn_keep_right"
	| "turn_uturn" | "turn_straight" | "turn_arrive"
	| "turn_roundabout_right" | "turn_roundabout_straight" | "turn_roundabout_left" | "turn_roundabout_back"

type Font = "strong" | "bold" | "semi" | "medium" | "heading" | "title" | "label" | "small" | "mono" | "display" | "rounded_small" | "rounded_strong" | "rounded_heading" | "rounded_display"

-- API 2: a TTF or OTF file of the plugin ("fonts/x.ttf") or one it wrote ("files:x.ttf"), size in
-- points (6 to 128). The first frame it is asked for, text draws in the default font.
type FontFile = { file: string, size: number? }

type WindowOptions = {
	-- the first place and size, in points
	x: number?, y: number?, w: number?, h: number?,
	padding: boolean?,
	-- API 2
	bar: boolean?,          -- false: no Haulx title bar
	resizable: boolean?,    -- default true
	auto_resize: boolean?,  -- fits its contents
	background: boolean?,   -- false: transparent
	scroll: boolean?,       -- default true
	min: { number }?,       -- {w, h}
	max: { number }?,
}

type NavMapOptions = {
	range: number?,
	tilt: number?,
	rounding: number?,
	border: (string | boolean)?,
	truck_at: number?,
	chevrons: boolean?,
	sky: string?,
	shadow: string?,
	ground: string?,
	road: string?,
	road_edge: string?,
	fast: string?,
	fast_edge: string?,
	route: string?,
	route_edge: string?,
	-- The way already driven; default: the route's colors faded.
	passed: string?,
	passed_edge: string?,
	marker: string?,
	marker_ring: string?,
}

type TurnKind = "left" | "right" | "slight_left" | "slight_right" | "keep_left" | "keep_right" | "uturn" | "roundabout" | "ferry" | "arrive"

type NavRoute = {
	distance_km: number,
	time_min: number,
	rerouted_s: number?,
	destination: { city: string, company: string }?,
	turns: { { kind: TurnKind, exit: number, lanes: { { dirs: { string }, take: string? } }, angle: number, distance_km: number, metres: number } },
}

declare class Ui
	-- a: the draw fn, or WindowOptions then the draw fn. Haulx remembers where the player puts it.
	function window(self, title: string, a: any, b: (() -> ())?): ()
	function hud(self, id: string, x: number, y: number, draw: () -> (), opts: { pivot: { number }?, alpha: number? }?): ()
	function text(self, s: string): ()
	function text_disabled(self, s: string): ()
	function text_colored(self, s: string, color: ThemeColor): ()
	function text_colored(self, s: string, r: number, g: number, b: number, a: number?): ()
	function color(self, name: ThemeColor): (number, number, number, number)
	function with_colors(self, colors: { [ThemeColor]: string }, fn: () -> ()): ()
	function button(self, label: string, opts: { primary: boolean? }?): boolean
	function checkbox(self, label: string, value: boolean): (boolean, boolean)
	function slider(self, label: string, value: number, min: number, max: number, format: string?): (boolean, number)
	function progress(self, fraction: number, overlay: string?): ()
	function separator(self): ()
	function same_line(self, gap: number?): ()
	function group(self, draw: () -> ()): ()
	function dummy(self, w: number, h: number): ()
	function offset(self, dx: number, dy: number): ()
	function section(self, opts: { bg: ThemeColor?, pad: (number | { number })?, line: boolean? }, draw: () -> ()): ()
	function marquee(self, id: string, text: string, opts: { font: (Font | FontFile)?, color: string?, width: number? }?): ()
	function tabs(self, id: string, labels: { string }, current: number, opts: { style: "line"? }?): number?
	function chip(self, label: string, on: boolean): boolean
	function search(self, id: string, text: string, hint: string?, opts: { width: number?, height: number?, rounding: number?, bg: string?, color: string?, muted: string?, shadow: boolean? }?): (boolean, string, boolean)
	function at(self, x: number, y: number): ()
	function avail(self): (number, number)
	function hit(self, id: string, x: number, y: number, w: number, h: number): (boolean, boolean)
	function draw_tile(self, text: string, x: number, y: number, size: number, seed: string?): ()
	function cover(self, x: number, y: number, w: number, h: number): ()
	function scale(self): number
	function draw_path(self, d: string, x: number, y: number, size: number, color: string, opts: { view: number?, stroke: number?, fill: boolean? }?): ()
	function item(self, id: string, opts: { title: string?, subtitle: string?, tile: string?, selected: boolean?, highlight: boolean?, action: { icon: Icon?, on: boolean?, tooltip: string? }? }): (boolean, boolean)
	function tile(self, text: string, size: number, seed: string?): ()
	function badge(self, text: string, opts: { icon: Icon? }?): ()
	function heart(self, on: boolean, opts: { size: number?, tooltip: string? }?): boolean
	function volume(self, id: string, value: number, min: number, max: number, width: number): (boolean, number)
	function tooltip(self, text: string): ()
	function copy(self, text: string): ()
	function display_size(self): (number, number)
	function input_text(self, label: string, value: string, hint: string?): (boolean, string, boolean)
	function selectable(self, label: string, selected: boolean?): boolean
	function child(self, id: string, height: number, draw: () -> ()): ()
	function tab_bar(self, id: string, draw: () -> ()): ()
	function tab(self, label: string, draw: () -> ()): ()
	function font(self, font: Font | FontFile, draw: () -> ()): ()
	function set_next_width(self, width: number): ()
	function align_right(self, width: number): ()
	function text_wrapped(self, s: string): ()
	function spacing(self): ()
	function text_size(self, s: string, font: (Font | FontFile)?, size: number?): (number, number)
	function icon(self, name: Icon, size: number?, color: ThemeColor?): ()
	function icon_button(self, name: Icon, opts: { size: number?, primary: boolean?, color: ThemeColor?, id: string?, tooltip: string? }?): boolean
	function nav_map(self, w: number, h: number, opts: NavMapOptions?): ()
	function world_map(self, id: string, w: number, h: number, opts: any?): { x: number, z: number }?
	function canvas(self, id: string, x: number, y: number, w: number, h: number, f: () -> (), opts: { scale: number? }?): ()
	function draw_rect(self, x: number, y: number, w: number, h: number, color: string, opts: { rounding: number?, shadow: boolean?, outline: number? }?): ()
	function draw_circle(self, x: number, y: number, radius: number, color: string): ()
	function draw_text(self, x: number, y: number, text: string, color: string, opts: { font: (Font | FontFile)?, size: number?, align: ("left" | "center" | "right")?, valign: ("top" | "middle")?, max: number? }?): number
	function draw_icon(self, name: Icon, x: number, y: number, size: number, color: string): ()
	function draw_nav_map(self, x: number, y: number, w: number, h: number, opts: NavMapOptions?): ()

	-- API 2: more of ImGui
	function combo(self, label: string, current: number, items: { string }): (boolean, number)
	function radio(self, label: string, active: boolean): boolean
	function input_number(self, label: string, value: number, opts: { step: number?, min: number?, max: number?, format: string?, integer: boolean? }?): (boolean, number)
	function input_multiline(self, label: string, value: string, height: number?): (boolean, string)
	function drag(self, label: string, value: number, opts: { speed: number?, min: number?, max: number?, format: string? }?): (boolean, number)
	-- color as "#RRGGBB" or "#RRGGBBAA" or a theme name; returns "#RRGGBBAA"
	function color_edit(self, label: string, color: string, opts: { alpha: boolean? }?): (boolean, string)
	function tree(self, label: string, draw: () -> (), opts: { open: boolean? }?): boolean
	function collapsing(self, label: string, draw: () -> (), opts: { open: boolean? }?): boolean
	function indent(self, draw: () -> (), width: number?): ()
	function bullet(self, text: string): ()
	function disabled(self, on: boolean, draw: () -> ()): ()
	function plot(self, label: string, values: { number }, opts: { kind: ("lines" | "bars")?, min: number?, max: number?, height: number?, overlay: string? }?): ()
	-- Returns the column sorted by (1-based) and whether ascending, with sortable = true.
	function table(self, id: string, columns: { string | TableColumn }, draw: () -> (), opts: { sortable: boolean?, borders: boolean?, row_bg: boolean?, resizable: boolean?, height: number? }?): (number?, boolean?)
	function next_column(self): ()
	function next_row(self): ()
	function open_popup(self, id: string): ()
	function close_popup(self): ()
	function popup(self, id: string, draw: () -> ()): boolean
	function context_menu(self, id: string, draw: () -> ()): boolean
	function modal(self, id: string, title: string, draw: () -> ()): boolean
	function menu_item(self, label: string, opts: { shortcut: string?, selected: boolean?, enabled: boolean? }?): boolean
	function menu(self, label: string, draw: () -> (), enabled: boolean?): boolean
	function last_item(self): { hovered: boolean, active: boolean, clicked: boolean, right_clicked: boolean, double_clicked: boolean, x: number, y: number, w: number, h: number }
	function drag_source(self, kind: string, payload: string): ()
	function drop_target(self, kind: string): string?

	-- API 2: drawing
	function draw_line(self, x1: number, y1: number, x2: number, y2: number, color: string, thickness: number?): ()
	-- points: {x1, y1, x2, y2, ...}; fill works for convex shapes
	function draw_polyline(self, points: { number }, color: string, opts: { thickness: number?, closed: boolean?, fill: boolean? }?): ()
	function draw_bezier(self, points: { number }, color: string, thickness: number?): ()
	function draw_gradient(self, x: number, y: number, w: number, h: number, from: string, to: string, opts: { horizontal: boolean? }?): ()
	function clip(self, x: number, y: number, w: number, h: number, draw: () -> ()): ()

	-- API 2: images. src: a file of the plugin ("images/logo.png"), one it wrote ("files:covers/a.jpg"),
	-- or an https:// address (needs "net"). Returns false while it loads.
	function image(self, src: string, w: number, h: number, opts: ImageOptions?): boolean
	function draw_image(self, src: string, x: number, y: number, w: number, h: number, opts: ImageOptions?): boolean
	-- Pixels, or nil until loaded.
	function image_size(self, src: string): (number?, number?)
end

type ImageOptions = {
	rounding: number?,
	-- a colour the image is multiplied by, e.g. "#FFFFFF80" for half transparent
	tint: string?,
	fit: ("cover" | "contain" | "stretch")?,
}

type TableColumn = {
	name: string,
	width: number?,
	stretch: boolean?,
	sort: ("asc" | "desc")?,
	no_sort: boolean?,
}

type NotifyOptions = {
	title: string?,
	text: string?,
	kind: ("info" | "ok" | "warn" | "error")?,
	progress: (number | boolean)?,
	actions: { string }?,
	time: number?,
}

declare haulx: {
	notify: {
		show: (opts: NotifyOptions) -> number,
		update: (id: number, opts: NotifyOptions) -> boolean,
		dismiss: (id: number) -> (),
	},
	console: {
		command: (name: string, help: string, run: (args: { string }) -> string?) -> (),
	},
	log: {
		info: (...any) -> (),
		ok: (...any) -> (),
		warn: (...any) -> (),
		error: (...any) -> (),
	},
	settings: {
		get: (key: string) -> Value?,
	},
	-- Kept between game sessions: values and tables of them, at most 1 MB a plugin.
	storage: {
		get: (key: string) -> any,
		set: (key: string, value: any) -> (),
	},
	-- Files in the plugin's own data folder, at most 100 MB. Paths are relative, with "/".
	fs: {
		read: (path: string) -> string?,
		write: (path: string, text: string) -> (),
		append: (path: string, text: string) -> (),
		exists: (path: string) -> boolean,
		-- Names in a folder ("" for the top); folders end with "/".
		list: (path: string?) -> { string },
		remove: (path: string) -> (),
		-- Opens the folder (or the folder holding the file) for the player.
		reveal: (path: string?) -> (),
	},
	timer: {
		-- Runs f once after `seconds`. game = true counts only time the game is not paused.
		after: (seconds: number, f: () -> (), opts: { game: boolean? }?) -> number,
		every: (seconds: number, f: () -> (), opts: { game: boolean? }?) -> number,
		cancel: (id: number) -> (),
	},
	task: {
		-- Runs f as a task: inside it haulx.task.wait and haulx.http without a callback wait.
		spawn: (f: (...any) -> (), ...any) -> (),
		wait: (seconds: number) -> (),
	},
	-- The truck and trailers as the game describes them; nil / {} before the game has said.
	truck: () -> TruckInfo?,
	trailers: () -> { TrailerInfo },
	-- API 2: true while the player arranges the HUD (Edit HUD layout): draw a widget that is hidden
	-- at times as a placeholder then, so it can be placed.
	hud_editing: () -> boolean,
	-- API 2: plugins together. A running plugin, or nil; call runs its exports[name] (plain data only)
	plugin: (id: string) -> { id: string, name: string, version: string, call: (name: string, ...any) -> ...any }?,
	plugins: () -> { { id: string, name: string, version: string } },
	-- emit sends "<your id>.<name>" to every running plugin at the next frame's start
	events: {
		emit: (name: string, data: any?) -> (),
		on: (name: string, handler: (data: any, from: string) -> ()) -> (),
		off: (name: string, handler: ((data: any, from: string) -> ())?) -> (),
	},
	game: {
		id: "eut2" | "ats",
		name: string,
		multiplayer: boolean,
	},
	input: {
		acquire: (lease: Lease) -> (boolean, ("busy" | "player")?),
		release: (lease: Lease) -> (),
		holds: (lease: Lease) -> boolean,
		steer_to: (angle: number) -> (),
		steer: (value: number) -> (),
		pedals: (throttle: number, brake: number) -> (),
		press: (button: Button) -> (),
	},
	-- Without a callback, inside haulx.task.spawn: waits and returns (res, err).
	http: {
		get: ((url: string, callback: (res: HttpResponse?, err: string?) -> ()) -> ()) & ((url: string) -> (HttpResponse?, string?)),
		request: ((req: HttpRequest, callback: (res: HttpResponse?, err: string?) -> ()) -> ()) & ((req: HttpRequest) -> (HttpResponse?, string?)),
	},
	ws: {
		connect: (url: string, callback: (event: "open" | "message" | "close", data: string?) -> ()) -> number,
		send: (id: number, text: string) -> boolean,
		close: (id: number) -> (),
	},
	json: {
		decode: (text: string) -> any,
		encode: (value: any) -> string,
	},
	-- API 2: the plugin's own web server (needs "server"; lan = true needs "server.lan")
	server: {
		listen: (opts: {
			port: number,
			static: string?,
			lan: boolean?,
			on_request: ((req: ServerRequest) -> (string | ServerResponse)?)?,
			on_open: ((client: number) -> ())?,
			on_message: ((client: number, text: string) -> ())?,
			on_close: ((client: number) -> ())?,
		}) -> Server,
	},
	-- API 2: opens a link after the player agrees on a notification
	open_url: (url: string) -> (),
	crypto: {
		sha256: (data: string, format: CryptoFormat?) -> string,
		hmac_sha256: (key: string, data: string, format: CryptoFormat?) -> string,
		base64_encode: (data: string, url: boolean?) -> string,
		base64_decode: (text: string) -> string?,
		random_bytes: (n: number) -> string,
		uuid: () -> string,
	},
	-- API 2 (needs "net"): OAuth 2 sign-in with PKCE; without a callback, inside a task, returns
	oauth: {
		login: ((opts: OAuthLogin, callback: (tokens: { [string]: any }?, err: string?) -> ()) -> ()) & ((opts: OAuthLogin) -> ({ [string]: any }?, string?)),
		refresh: ((opts: OAuthRefresh, callback: (tokens: { [string]: any }?, err: string?) -> ()) -> ()) & ((opts: OAuthRefresh) -> ({ [string]: any }?, string?)),
		redirect_uri: (port: number) -> string,
	},
	-- API 2 (needs "serial"): the port the player picked in a serial_port setting
	serial: {
		open: (setting: string, opts: { baud: number?, lines: boolean? }?, on: (event: "data" | "close", data: string) -> ()) -> (number?, string?),
		write: (port: number, data: string) -> boolean,
		close: (port: number) -> boolean,
	},
	-- API 2 (needs "udp"; other machines on the network "udp.lan")
	udp: {
		send: (host: string, port: number, data: string) -> boolean,
		listen: (port: number, on: (data: string, host: string, port: number) -> (), opts: { lan: boolean? }?) -> number,
		close: (id: number) -> boolean,
	},
	-- API 2 (needs "controllers"): wheels, button boxes and pads, read only
	controllers: {
		list: () -> { { id: string, name: string, kind: "wheel" | "pad", buttons: number, axes: number } },
		state: (id: string) -> { buttons: { boolean }, axes: { number } }?,
		on_button: (fn: (id: string, button: number, down: boolean) -> ()) -> (),
		is: (setting: string, id: string, button: number) -> boolean,
		rumble: (id: string, strength: number, seconds: number?) -> boolean,
	},
	-- API 2 (needs "discord"): Rich Presence through the Discord app on this computer
	discord: {
		presence: (activity: { app: string?, details: string?, state: string?, large_image: string?, large_text: string?, start: number? }) -> (),
		clear: () -> (),
	},
	audio: {
		play: (src: string, opts: { volume: number?, loop: boolean? }?) -> number,
		stop: (id: number) -> (),
		pause: (id: number) -> (),
		resume: (id: number) -> (),
		set_volume: (id: number, volume: number) -> (),
		state: (id: number) -> (SoundState, string?),
		info: (id: number) -> { name: string?, title: string?, type: string? }?,
		position: (id: number) -> number,
		seek: (id: number, seconds: number) -> (boolean, string?),
	},
	youtube: {
		helper: () -> ("missing" | "getting" | "updating" | "ready" | "failed", number?, number?, string?),
		install: () -> (),
	},
	keys: {
		pressed: (name: string) -> boolean,
		down: (name: string) -> boolean,
		names: () -> { string },
	},
	nav: {
		status: () -> string,
		route: () -> NavRoute?,
		places: () -> { { city: string, city_name: string, company: string, company_name: string, x: number, z: number } },
		destination: () -> { city: string?, company: string?, x: number?, z: number?, stop: string? }?,
		ahead: (metres: number?) -> { { number } }?,
		-- opts.stay: the lane the truck is in, not over to the one the route wants (change is 0)
		lane: (metres: number?, opts: { stay: boolean? }?) -> { offset: number, lane: number, lanes: number, road: boolean, change: number, points: { { number } } }?,
		set_options: (opts: { shortest: boolean?, ferries: boolean? }) -> (),
		stops: () -> { { name: string, x: number, z: number } },
		set_stops: (stops: { { x: number?, z: number?, name: string?, city: string?, company: string? } }) -> (),
		set_destination: (dest: { city: string?, company: string?, x: number?, z: number?, stop: ("fuel" | "rest")? }?) -> (),
	},
	-- API 2: the map (no permission). Empty (nil or {}) until ready(): the "world" event says when.
	world: {
		ready: () -> boolean,
		-- once a second; nil off the map
		here: () -> WorldHere?,
		countries: () -> { { country: string, name: string, code: string } },
		cities: () -> { { city: string, name: string, country: string, x: number, z: number } },
		-- within radius metres (default 5000, at most 50000) of at (default the truck), nearest first, at most 50
		near: (kinds: WorldKind | { WorldKind }, radius: number?, at: WorldPoint?) -> { WorldThing },
		-- in the background: callback(route, err) on a later frame, or without it in a task: local route, err = ...
		route: (from: WorldEnd, to: WorldEnd, opts: { shortest: boolean?, ferries: boolean? }?, callback: ((WorldRoute?, string?) -> ())?) -> (WorldRoute?, string?),
		-- on Haulx's maps; the same id moves or changes it; they go when the plugin stops
		mark: (id: string, mark: { x: number, z: number, color: string?, label: string? }) -> (),
		line: (id: string, points: { WorldPoint }, opts: { color: string?, width: number? }?) -> (),
		clear: (id: string?) -> (),
	},
	-- The players around, live from the TruckersMP client (no permission); nil outside TruckersMP.
	traffic: {
		get: () -> Traffic?,
	},
}

type Traffic = {
	connected: boolean,
	-- the server as servers() of the truckersmp library numbers them; the player's own account and name
	server: number, account: number, name: string,
	-- those the client has streamed in, nearest first
	players: { TrafficPlayer },
}
type TrafficPlayer = {
	-- id: the number above their truck this session; account: their TruckersMP account
	id: number, account: number, name: string, tag: string,
	-- world metres {x, y, z}; heading in turns as the telemetry counts it; velocity m/s, speed m/s across the ground
	position: { number }, heading: number, velocity: { number }, speed: number,
	-- width, height, length in metres (0 when unknown); distance from the player's truck in metres
	size: { number }, distance: number,
}

type WorldPoint = { x: number, z: number }
type WorldEnd = WorldPoint | { city: string, company: string }
type WorldKind = "fuel" | "parking" | "service" | "garage" | "dealer" | "recruitment" | "weigh" | "company" | "port" | "city"
type WorldHere = {
	country: string, country_name: string, country_code: string,
	city: string?, city_name: string?,
	motorway: boolean,
}
type WorldThing = {
	kind: WorldKind, x: number, z: number, distance: number,
	name: string?, city: string?, city_name: string?, company: string?,
}
-- distance and time as Haulx's navigation shows them (the game's map scale); line in world metres
type WorldRoute = { distance_km: number, time_min: number, line: { WorldPoint } }

-- Callbacks a plugin may define (as globals):
--   on_load(), on_enable(), on_disable()
--   tick(t: Telemetry, dt: number)
--   on_event(name: string, data: { [string]: any })
--     "gameplay": data.id and its values:
--       job.delivered  revenue, xp, cargo_damage, distance_km, delivery_min, auto_parked, auto_loaded
--       job.cancelled  penalty
--       player.fined   amount, offence ("speeding_camera", "red_signal", ...)
--       player.tollgate.paid  amount
--       player.use.ferry / player.use.train  amount, from, from_name, to, to_name
--     "refuel": litres
--     "world": the map is read (haulx.world answers from now on)
--     "country": country, country_name, country_code (the truck crossed into it)
--     "city": city, city_name (into a city's area), or neither (out of one)
--     "configuration": id ("truck", "trailer", "job", ...), "paused", "started", "settings", "notification"
--
-- require("./lib/name") loads lib/name.luau from the plugin's folder, once.
-- exports = { name = function(...) end }: functions other plugins may call (haulx.plugin(id).call).
--   on_hud(ui: Ui), on_ui(ui: Ui)
