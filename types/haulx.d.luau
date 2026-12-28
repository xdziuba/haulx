--!strict
-- Types of the Haulx plugin API 1, for luau-lsp.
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
}

type Job = {
	city: string,
	company: string,
	cargo: string,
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
	function window(self, title: string, a: any, b: (() -> ())?): ()  -- a: draw fn, or {x, y, w, h, padding} then draw fn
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
	function marquee(self, id: string, text: string, opts: { font: string?, color: string?, width: number? }?): ()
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
	function font(self, name: Font, draw: () -> ()): ()
	function set_next_width(self, width: number): ()
	function align_right(self, width: number): ()
	function text_wrapped(self, s: string): ()
	function spacing(self): ()
	function text_size(self, s: string, font: Font?, size: number?): (number, number)
	function icon(self, name: Icon, size: number?, color: ThemeColor?): ()
	function icon_button(self, name: Icon, opts: { size: number?, primary: boolean?, color: ThemeColor?, id: string?, tooltip: string? }?): boolean
	function nav_map(self, w: number, h: number, opts: NavMapOptions?): ()
	function world_map(self, id: string, w: number, h: number, opts: any?): { x: number, z: number }?
	function canvas(self, id: string, x: number, y: number, w: number, h: number, f: () -> (), opts: { scale: number? }?): ()
	function draw_rect(self, x: number, y: number, w: number, h: number, color: string, opts: { rounding: number?, shadow: boolean? }?): ()
	function draw_circle(self, x: number, y: number, radius: number, color: string): ()
	function draw_text(self, x: number, y: number, text: string, color: string, opts: { font: Font?, size: number?, align: ("left" | "center" | "right")?, valign: ("top" | "middle")?, max: number? }?): number
	function draw_icon(self, name: Icon, x: number, y: number, size: number, color: string): ()
	function draw_nav_map(self, x: number, y: number, w: number, h: number, opts: NavMapOptions?): ()
end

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
		info: (msg: string) -> (),
		ok: (msg: string) -> (),
		warn: (msg: string) -> (),
		error: (msg: string) -> (),
	},
	settings: {
		get: (key: string) -> Value?,
	},
	storage: {
		get: (key: string) -> Value?,
		set: (key: string, value: Value?) -> (),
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
	http: {
		get: (url: string, callback: (res: HttpResponse?, err: string?) -> ()) -> (),
		request: (req: HttpRequest, callback: (res: HttpResponse?, err: string?) -> ()) -> (),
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
		lane: (metres: number?) -> { offset: number, lane: number, lanes: number, road: boolean, change: number, points: { { number } } }?,
		set_options: (opts: { shortest: boolean?, ferries: boolean? }) -> (),
		stops: () -> { { name: string, x: number, z: number } },
		set_stops: (stops: { { x: number?, z: number?, name: string?, city: string?, company: string? } }) -> (),
		set_destination: (dest: { city: string?, company: string?, x: number?, z: number?, stop: ("fuel" | "rest")? }?) -> (),
	},
}

-- Callbacks a plugin may define (as globals):
--   on_load(), on_enable(), on_disable()
--   tick(t: Telemetry, dt: number)
--   on_event(name: string, data: { [string]: any })
--   on_hud(ui: Ui), on_ui(ui: Ui)
