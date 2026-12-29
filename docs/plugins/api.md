# Plugin API reference (API 2)

New to Haulx plugins? Start with [Your first plugin](getting-started.md). This page lists
everything a plugin can use.

A plugin is a folder in `Documents/<game>/haulx/plugins/<id>/` with two files:

- `plugin.toml`: the manifest (see [`examples/hello/plugin.toml`](../../examples/hello/plugin.toml));
- `main.luau`: the code, in [Luau](https://luau.org).

Each plugin runs in its own Luau VM on the render thread. Changes to its files are
picked up within a second while the game runs. An error, or one call whose Luau code runs
longer than 50 ms, stops only that plugin; the Plugins tab shows the error. Time spent inside
Haulx's own calls (drawing, the map) counts at most 1 ms each, but no call may keep the game busy
for 2 s in all (time the game itself stands still, loading or held up by the system, does not count).
`perf` in the console shows how much of each frame every plugin takes.

## Testing without the game

`haulx-dev`, in each release for Windows and Linux, runs a plugin outside the game and reports
what it did, with pictures: see [Testing your plugin](testing.md).

## Manifest

| key | meaning |
|---|---|
| `id` | same as the folder name; `a-z`, `0-9`, `_`, `-` |
| `name`, `version`, `description` | shown in the menu; the description on the plugin's About tab |
| `summary` | optional one line under its name in the plugin list (else the description's first sentence) |
| `author` | optional, shown as "by …" |
| `warning` | optional caution the player should read first (a beta, a risk), boxed at the top of the plugin's Settings and About tabs |
| `icon` | optional, your plugin's tile in the plugin list, your windows' title bars, the dock and your notifications: a picture in its folder (`"icon.png"`; PNG, JPEG, WebP or GIF, square, 128×128 or more), which fills the tile, or SVG path data on an 18×18 grid (`M L H V C A Z`), drawn as white lines on it |
| `color` | optional `#RRGGBB` for that tile (shading a little lighter to darker); unset, one is picked from your id |
| `api` | `"2"` (plugins made for `"1"` still run) |
| `permissions` | from `net`, `audio`, `youtube`, `input.steering`, `input.pedals`, `input.buttons`, `fs.assets`, `game.hud`, `nav.destination`, `server`, `server.lan`, `serial`, `udp`, `udp.lan`, `controllers`, `discord`; the player allows them when turning the plugin on, and again when a new version asks for more |
| `[why]` | optional, why it needs each permission, by permission (`"net" = "To find stations…"`); shown when the player allows them, instead of a general line |
| `entry` | code file, default `main.luau` |
| `requires` | optional, plugins that must run first: `["radio>=0.5", "mylib"]`. Haulx starts them first; if one is off or older, the plugin does not start and says which (it starts once that one is turned on). See [Plugins together](#plugins-together-api--2) |
| `library` | optional, `true` for a library other plugins use: no switch for the player, no window, HUD or dock place (`on_ui` and `on_hud` are not called). Haulx starts it while a plugin that is on `requires` it and stops it when none does. See [Writing a library](together.md#writing-a-library) |
| `dev` | `true` for test and example plugins: hidden from the list, and not run, unless the player turns on Settings › Developer mode |
| `[game_widgets]` | the game's own HUD widgets the plugin replaces: `hide = [...]` from `navigation`, `job`, `damage`, `finances`, `messages`, `audio`; optional `when = "<bool setting>"`. Needs `game.hud`. Haulx turns them off in the player's profiles as the game closes (the game reads them before plugins load), and back on once no running plugin asks, so a change shows from the next game start |
| `[settings.<key>]` | a user setting on the plugin's Settings tab, in file order: `type = "bool" \| "number" \| "enum" \| "key" \| "serial_port" \| "controller_button"`, `label`, `default`; numbers need `min`/`max` and take `step` and `unit`, enums `values` (up to 3 short ones show as buttons, more as a list), keys a key name such as `"Num5"` or `"None"`; a `serial_port` lists the computer's serial ports, a `controller_button` is bound by pressing the button on a wheel, button box or pad; optional `group` (a heading; settings sharing it go together) and `hint` (a line under the label) |

Settings get an automatic UI in the Plugins tab and are saved in `data/<id>/settings.toml`.

## Callbacks (all optional, global functions)

| function | when |
|---|---|
| `on_load()`, `on_enable()` | after the code is loaded / when turned on |
| `on_disable()` | when turned off, reloaded or the game closes |
| `tick(t, dt)` | every frame: `t` is telemetry (below), `dt` seconds since the last frame |
| `on_event(name, data)` | `"paused"`, `"started"`, `"configuration"` (`data.id`: `truck`, `trailer` and `trailer.0`…`trailer.9`, `job`, `controls`, ...), `"gameplay"` (`data.id` and its values, below), `"refuel"` (`data.litres`, once the pump stops), `"world"` (the map is read), `"country"` and `"city"` (the truck crossed into one: see [The map](#the-map-api--2)), `"settings"` (`data.key`), `"input_lost"` (`data.lease`, `data.reason`), `"notification"` (`data.id`, `data.action`: a button of yours was clicked) |
| `on_hud(ui)` | every frame: draw on the screen |
| `on_ui(ui)` | every frame while the menu is open: draw windows |

Gameplay events carry what the game says about them:

| `data.id` | values |
|---|---|
| `job.delivered` | `revenue`, `xp`, `cargo_damage` (0..1), `distance_km`, `delivery_min` (game minutes it took), `auto_parked`, `auto_loaded` |
| `job.cancelled` | `penalty` |
| `player.fined` | `amount`, `offence` (the game's id: `speeding_camera`, `red_signal`, `hard_shoulder_violation`, `damaged_vehicle_usage`, ...) |
| `player.tollgate.paid` | `amount` |
| `player.use.ferry`, `player.use.train` | `amount`, `from`, `from_name`, `to`, `to_name` |

## Telemetry (`t` in `tick`)

`speed` (m/s), `engine_rpm`, `gear`, `displayed_gear`, `cruise_control` (m/s), `parking_brake`,
`input` and `effective` (`steering`, `throttle`, `brake`, `clutch`), `fuel` (l), `fuel_range` (km), `rest_stop_min` (game minutes until the driver must sleep; 0 or less: now, or fatigue is off),
`odometer` (km), `position` `{x, y, z}`, `orientation` `{heading, pitch, roll}`, `speed_limit` (m/s),
`nav_distance` (m), `nav_time` (s), `left_blinker`, `right_blinker`, `low_beam`, `high_beam`, `wipers`,
`truck_wear`, `trailer_wear` (worst part, 0..1), `cargo_damage` (0..1), `paused`, `game_time_min`, `frame`,
`job` (nil without one): `city`, `company`, `cargo`, `cargo_mass` (kg), `income` (EUR in ETS2, USD in ATS),
`delivery_time` (game minutes, as `game_time_min`), `planned_km`, `source_city`, `source_company` (where it was
picked up), the game's ids `city_id`, `company_id`, `source_city_id`, `source_company_id`, `cargo_id`,
`units` and `unit_mass` (kg), `loaded`, `market` (`cargo_market`, `freight_market`, `external_contracts`,
`quick_job`, ...), `special`.

The truck: `engine_on`, `electric_on`, `retarder` (level, 0 off), `motor_brake`, `differential_lock`, `lift_axle`,
`hshifter_slot`, `fuel_avg` (l/km), `adblue` (l), `oil_pressure`, `air_pressure` (psi), `oil_temp`, `water_temp`,
`brake_temp` (°C), `battery_voltage` (V), and these tables (made only when read, once a frame):

- `warnings`: `fuel`, `adblue`, `air`, `air_emergency`, `oil`, `water`, `battery`;
- `lights`: `parking`, `low_beam`, `high_beam`, `left_blinker`, `right_blinker`, `hazard`, `beacon`, `brake`, `reverse`,
  `aux_front`, `aux_roof` (0 off, 1 dimmed, 2 full), `dashboard` (backlight 0..1);
- `wear` (0..1): `engine`, `transmission`, `cabin`, `chassis`, `wheels`;
- `velocity` (m/s), `acceleration` (m/s²), `angular_velocity` (rad/s): `{x, y, z}` in the truck's own space;
- `cabin_offset`, `head_offset`: `{position, orientation}`, how far the cabin and the driver's head moved;
- `wheels`: one per wheel of `haulx.truck().wheels`: `on_ground`, `suspension` (m), `rotation` (turns 0..1),
  `steering` (turns), `lift` (0..1), `surface` (`road`, `dirt`, `grass`, ...);
- `trailers`: one per trailer, the first hitched to the truck: `connected`, `position`, `orientation`, `velocity`,
  `wear` (`body`, `chassis`, `wheels`), `cargo_damage`.

`haulx.truck()` says what the truck is (nil until the game has told): `id`, `brand_id`, `brand`, `name`, `plate`,
`plate_country`, `fuel_capacity`, `adblue_capacity` (l), `gears_forward`, `gears_reverse`, `ratios`, `reverse_ratios`,
`differential_ratio`, `rpm_limit`, `retarder_steps`, `shifter` (`arcade`, `automatic`, `manual`, `hshifter`) and
`wheels` (`position`, `radius`, `steerable`, `powered`, `liftable`). `haulx.trailers()` lists the trailers:
`id`, `brand`, `name`, `body`, `chain`, `plate`, `plate_country`, `cargo_accessory`. Both change when an
`on_event("configuration", ...)` with `truck` or `trailer` arrives.

## `haulx` table

- `haulx.log.info/ok/warn/error(...)`: to the console and `logs/haulx.log`, every argument as `tostring` gives it with a space between (`print` = `info`); `ok` reports something done (green, under the console's Done filter);
- `haulx.settings.get(key)`;
- `haulx.storage.get(key)`, `haulx.storage.set(key, value)`: booleans, numbers, strings and tables of them
  (lists and string keys), `nil` deletes; at most 1 MB a plugin; saved in `data/<id>/storage.toml`;
- `haulx.game.id` (`eut2` / `ats`), `haulx.game.name`, `haulx.game.multiplayer` (TruckersMP is running).

## Your own files

`require("./lib/format")` runs `lib/format.luau` from the plugin's folder and returns what it returns. Each
file runs once; later calls get the same value. Paths start with `./` and stay inside the folder; a file that
requires itself back is an error naming the chain.

`haulx.fs` reads and writes files in the plugin's data folder (`data/<id>/files/`), at most 100 MB in all.
Paths are relative, with `/`; `..` and drive letters are refused. No permission needed.

- `haulx.fs.read(path)` (nil if missing), `write(path, text)`, `append(path, text)`: folders are made as needed;
- `haulx.fs.exists(path)`, `list(folder?)` (names; folders end with `/`), `remove(path)` (a folder with all in it);
- `haulx.fs.reveal(path?)` opens the folder in the file manager, for the player to take the files.

## Timers and tasks

- `haulx.timer.after(seconds, f, opts?)` runs `f` once, `haulx.timer.every(seconds, f, opts?)` again and again;
  both return an id for `haulx.timer.cancel(id)`. `opts.game = true` counts only time the game is not paused.
- `haulx.task.spawn(f, ...)` runs `f` as a task: inside it `haulx.task.wait(seconds)` pauses it, and
  `haulx.http.get(url)` / `haulx.http.request(req)` without a callback wait for the answer and return `(res, err)`.

Timers and tasks run each frame just before `tick`, all of them within one 50 ms limit. An error in one stops the
plugin with the line it happened on. They end with the plugin: turning it off or reloading clears them.

## `haulx.notify`

Cards top left of the screen, in the player's theme, with your plugin's name and icon:

```lua
local id = haulx.notify.show({
    title = "Reading the map",            -- needed
    text = "Your route is ready in a few seconds.",
    kind = "info",                        -- info, ok, warn or error
    progress = 0.2,                       -- 0 to 1: a bar under the text
    actions = { "Try again", "Dismiss" }, -- up to two buttons, the first the main one
    time = 6,                             -- seconds it stays (6; 0 until dismissed)
})
haulx.notify.update(id, { progress = 0.8 }) -- the same fields; false when it is gone
haulx.notify.dismiss(id)
```

A card with `progress` stays until you dismiss it, unless you give a `time`; `progress = false`
takes the bar away. A click on a button closes the card and calls `on_event("notification",
{id =, action = "Try again"})`. The newest three show (the rest behind "+N more"); a plugin has at
most five up, a new one pushing its oldest out, and turning the plugin off takes them away.
Its dock tile counts them.

## `haulx.console`

```lua
haulx.console.command("go", "drive to a city or a company", function(args)
    -- `go Berlin Hbf` gives args = {"Berlin", "Hbf"}
    return "Driving to " .. table.concat(args, " ") -- shown in the console; nil shows nothing
end)
```

A command the player types in Haulx's console, while the plugin runs. The name is one lowercase
word, not one of Haulx's own (`help`, `clear`, `plugins`, `reload`, `on`, `off`); `help` lists it
with its help text. If two plugins take the same name, the first one listed gets it.

## `haulx.input` (needs permissions)

The player always wins: steering or pressing a pedal against a plugin takes the lease
back (`input_lost` event), and it cannot be taken again until the player has been
hands-off for 1.5 s.

- `haulx.input.acquire("steering" | "pedals") -> ok, reason` (`"busy"`, `"player"`);
  needs `input.steering` / `input.pedals`;
- `haulx.input.release(lease)`, `haulx.input.holds(lease) -> bool`;
- `haulx.input.steer_to(angle)`: hold the wheel at `angle`, same scale as `t.effective.steering`
  (-1..1, positive = left); call it every `tick`;
- `haulx.input.steer(value)`: raw device value (a rate with keyboard steering);
- `haulx.input.pedals(throttle, brake)`: 0..1, added to the player's pedals;
- `haulx.input.press(name)`: one-frame button press, needs `input.buttons`. Names:
  `lblinker`, `rblinker`, `flasher4way`, `light`, `hblight`, `horn`, `airhorn`, `lighthorn`,
  `beacon`, `wipers`, `parkingbrake`, `engine`, `cruiectrl`, `cruiectrlinc`, `cruiectrldec`,
  `cruiectrlres`, `gearup`, `geardown`, `retarderup`, `retarderdown`, `motorbrake`, `activate`.

Leases end when the plugin is turned off, reloaded or fails.

## `ui` (only inside `on_hud` / `on_ui`)

Sizes and positions in menu windows are in points, scaled to the player's screen as Haulx's menu
and fonts are (about ×1.3 at 1080p); `ui:scale()` gives the pixels per point, to draw HUD alike. `ui:hud` and `ui:canvas` positions are screen pixels.

`ui:window(title, [{x, y, w, h, padding = false},] fn)` (a window in the menu with Haulx's title bar:
your plugin's tile, the title and – to put it away in the dock; the dock along the bottom of the
menu opens it and brings it back, and a click on a window brings it to the front; `padding = false` lets `ui:section`s reach its edges), `ui:hud(id, x, y, fn, [{pivot = {px, py}, alpha =}])`
(no frame, click-through; pivot `{1, 0}` puts its top-right corner at x, y),
`ui:text(s)`, `ui:text_disabled(s)`, `ui:text_colored(s, color)` or `ui:text_colored(s, r, g, b, [a])`,
`ui:button(label, [{primary = true}]) -> clicked` (with options, Haulx's own look: the accent colour when `primary`, else outlined), `ui:checkbox(label, v) -> changed, v`,
`ui:slider(label, v, min, max, [format]) -> changed, v` (format like `"%.0f %%"`), `ui:progress(fraction, [text])`,
`ui:separator()`, `ui:same_line([gap])`, `ui:group(fn)` (one item, to put beside another), `ui:dummy(w, h)`,
`ui:offset(dx, dy)` (moves where the next item goes), `ui:tooltip(text)` (for the previous item), `ui:copy(text)` (to the clipboard),
`ui:display_size() -> w, h`, `ui:spacing()`, `ui:text_wrapped(s)`,
`ui:input_text(label, value, [hint]) -> changed, value, entered` (`entered`: Enter pressed),
`ui:selectable(label, [selected]) -> clicked`, `ui:child(id, height, fn)` (scrolling region; 0 = rest of the window),
`ui:tab_bar(id, fn)` with `ui:tab(label, fn)` inside (fn runs for the open tab),
`ui:font("strong" | "bold" | "semi" | "medium" | "heading" | "title" | "label" | "small" | "mono", fn)`, `ui:set_next_width(w)` (negative: all but `-w`),
`ui:align_right(width)` (next item on this line, at the right edge), `ui:text_size(s) -> w, h`,
`ui:icon(name, [size], [color])` and `ui:icon_button(name, [{size =, primary =, color =, id =, tooltip =}]) -> clicked`
with icons `play`, `pause`, `stop`, `prev`, `next`, `heart`, `volume`, `search`, `plus`, `check`, `close`, `shuffle`, `trash`, `infinity`, `people`, `eq` (animated bars), `clock`, `truck`, `trailer`, `box`, and turn arrows `turn_left`, `turn_right`, `turn_slight_left`, `turn_slight_right`, `turn_keep_left`, `turn_keep_right`, `turn_uturn`, `turn_straight`, `turn_arrive`, `turn_roundabout_right`, `turn_roundabout_straight`, `turn_roundabout_left`, `turn_roundabout_back`;
`primary` draws the accent circle, `color` is a theme color name.

Widgets in Haulx's own look:

- `ui:section({bg = "panel", pad = 18 or {x, y}, line = true}, fn)`: the window's full width (not inside another section, unless a `ui:child` is between them), with its own
  background behind what `fn` draws and a line under it; widgets inside keep `pad` from both edges
- `ui:tabs(id, {"A", "B"}, current, [{style = "line"}]) -> picked?`: full-width tabs (`"line"`: labels over a rule, the current one underlined); `current` and the result count from 1
- `ui:marquee(id, text, [{font =, color =, width =}])`: one line that scrolls slowly there and back when it is wider than `width` (default: the room left), e.g. a song's title
- `ui:chip(label, on) -> clicked`, `ui:search(id, text, [hint]) -> changed, text, entered`
- `ui:item(id, {title =, subtitle =, tile =, selected =, highlight =, action = {icon = "heart", on =, tooltip =}}) -> clicked, action_clicked`:
  a list row; `tile` is a name whose initials go on a coloured square; a title or subtitle too long
  for the row ends in "…" and scrolls while the mouse is on the row
- `ui:search(...)` takes a fifth argument for a field in another look:
  `{width =, height =, rounding =, bg =, color =, muted =, shadow = true}` (colors as `ui:draw_rect`'s)
- `ui:tile(text, size, [seed])` (that square on its own), `ui:badge(text, [{icon = "eq"}])`,
  `ui:heart(on, [{size =, tooltip =}]) -> clicked`, `ui:volume(id, v, min, max, width) -> changed, v`

### Colors and themes

Your windows use the player's Haulx theme automatically. To match it, use the theme's
colors by name: `bg`, `panel`, `sel`, `border`, `text`, `dim`, `accent`, `on_accent`,
`ok`, `warn`, `err`, `track`.

```lua
ui:text_colored("Over the limit", "err")
local r, g, b, a = ui:color("accent")
```

To use your own colors, wrap the drawing in `ui:with_colors`. Name only the colors you
change, as `#RRGGBB` or `#RRGGBBAA`. If the player turned off "Let plugins use their own
colors", `fn` still runs, in the theme's colors.

```lua
ui:with_colors({ accent = "#FF5500", bg = "#101010E6" }, function()
    ui:window("My plugin", function() ... end)
end)
```

## `haulx.http` (needs `net`)

Requests run in the background; the callback runs on a later frame with
`(res, err)`, where `res = {status, body, headers}` (header names in lower case).
Only `http://` and `https://`; at most 8 requests in flight per plugin; bodies up to 16 MiB;
default timeout 15 s (max 60).

- `haulx.http.get(url, function(res, err) ... end)`;
- `haulx.http.request({method =, url =, headers = {}, body =, timeout = seconds}, callback)`;
- in a task (`haulx.task.spawn`), leave the callback out: `local res, err = haulx.http.get(url)`.

## `haulx.ws` (needs `net`)

WebSockets, for talking to a server both ways (Radio's rooms use one). Text messages only, up to
256 KiB each; at most 4 sockets open per plugin; they close when the plugin is turned off or reloaded.

- `haulx.ws.connect(url, function(event, data) ... end) -> id`: `ws://` or `wss://`; `event` is
  `"open"`, `"message"` (`data`: the text) or `"close"` (`data`: why, empty when you closed it);
- `haulx.ws.send(id, text) -> ok` (false before `"open"` or after `"close"`);
- `haulx.ws.close(id)`: no `"close"` event follows.

haulx-dev waits a little for the answer to what you send, as it does for web requests.

## `haulx.json`

`haulx.json.decode(text)` (JSON `null` becomes `nil`), `haulx.json.encode(value)`.

## `haulx.server` (needs `server`; phones and tablets `server.lan`) (`api = "2"`)

A web page or WebSocket of the plugin's own on this computer: an overlay in OBS (a browser source),
a dashboard in a browser, Stream Deck or Home Assistant calling it.

```luau
local kmh = 0
local srv = haulx.server.listen({
	port = 8124,                 -- 1024 to 65535
	static = "web",              -- files from the plugin's web/ folder; "/" is web/index.html
	on_request = function(req)   -- what is not a file: { method, path, query, headers, body }
		if req.path == "/speed" then return { json = { kmh = kmh } } end
		return nil               -- 404
	end,
	on_open = function(client) end,            -- a WebSocket client came
	on_message = function(client, text) end,
	on_close = function(client) end,
})
haulx.timer.every(0.5, function() srv:broadcast(tostring(kmh)) end)  -- to every WebSocket client
function tick(t) kmh = t.speed * 3.6 end
```

- `srv.url`: the link to give the player (show it, `ui:copy` it, or `haulx.open_url` it). It
  carries a key: without the key or the cookie it leaves, every request is refused, so other web
  pages the player opens cannot reach the plugin. The key stays the same from one game start to the
  next, so a link put in OBS keeps working. A page's own requests and WebSockets (`ws://` + its
  `location.host`) need nothing more.
- `lan = true` (needs `server.lan`) also takes phones and tablets on the player's network:
  `srv.lan_url` is their link.
- `on_request` returns `nil` (404), text (200, `text/plain`), or `{ status, body, json, type,
  headers }`. It is called on the next frame, so an answer takes up to a frame; after 5 s the
  request gets 504.
- `srv:send(client, text)`, `srv:clients()`, `srv:close()`. At most 2 servers a plugin, 32
  connections a server, request bodies up to 1 MB, WebSocket messages up to 256 KiB.

In haulx-dev, `run ... --realtime` plays the scenario at the game's pace, so you can open the page
meanwhile.

## `haulx.open_url`, `haulx.crypto` (`api = "2"`)

- `haulx.open_url(url)`: an `http(s)` link in the player's browser. A notification asks them
  first; nothing opens unless they click Open link. A plugin has one link waiting at a time.
- `haulx.crypto.sha256(data, format?)`, `hmac_sha256(key, data, format?)`: `format` is `"hex"`
  (default), `"raw"`, `"base64"` or `"base64url"`.
- `haulx.crypto.base64_encode(data, url?)` (`url = true`: the URL alphabet, no padding),
  `base64_decode(text)` (either alphabet; `nil` if it is not base64).
- `haulx.crypto.random_bytes(n)` (1 to 1024), `haulx.crypto.uuid()`.

## `haulx.oauth` (needs `net`) (`api = "2"`)

Signing the player in to a service with OAuth 2 (PKCE): Spotify, Twitch, Google, anything that
offers it.

```luau
haulx.oauth.login({
	auth_url = "https://accounts.spotify.com/authorize",
	token_url = "https://accounts.spotify.com/api/token",
	client_id = "your app's id",
	scopes = { "user-read-playback-state", "user-modify-playback-state" },
	port = 8125,                 -- the service redirects to http://127.0.0.1:8125/callback
}, function(tokens, err)
	if tokens then haulx.storage.set("spotify", tokens) end   -- access_token, refresh_token, expires_in...
end)
```

- Register your app with the service and give it the redirect address
  `haulx.oauth.redirect_uri(port)` (`http://127.0.0.1:<port>/callback`).
- The player is asked to open the sign-in page (as with `open_url`), signs in in their browser, and
  has 5 minutes. The tokens are the service's answer, decoded; keep them in storage yourself.
- `haulx.oauth.refresh({ token_url, client_id, refresh_token }, function(tokens, err) end)` for
  new ones when `expires_in` has passed.
- `client_secret` may be given for services that want one, but anyone with the plugin can read it.
  `params = { show_dialog = "true" }` adds to the sign-in page's link.
- In a task, leave the callback out: `local tokens, err = haulx.oauth.login({...})`.
- haulx-dev cannot sign in (no one is there to click): it answers with an error. Test with tokens
  from a sign-in in the game.

## `haulx.serial` (needs `serial`) (`api = "2"`)

A device on a serial port: an Arduino or ESP32 dashboard, shift lights, a button box of your own.
The player picks the port in the plugin's settings; a plugin opens only the port picked there.

```toml
permissions = ["serial"]

[settings.port]
type = "serial_port"
label = "Dashboard"
```

```luau
local port, err = haulx.serial.open("port", { baud = 115200, lines = true }, function(event, data)
	if event == "data" then haulx.log.info("device says " .. data) end   -- "close": data is why
end)
haulx.timer.every(0.1, function()
	if port then haulx.serial.write(port, string.format("S%03d\n", math.floor(speed))) end
end)
```

- `open(setting, opts, fn)` gives `nil, why` when no port is picked or it is not plugged in.
  `baud` (default 115200), 8 data bits, no parity, one stop bit; DTR is on, so an Arduino resets
  when the port opens, as with the Arduino IDE's monitor.
- `lines = true` hands over one line at a time, without its `\r\n`; otherwise what arrived, as it came.
- `write(port, data) -> bool` takes up to 64 KB; `close(port)`. Up to 4 ports at once.
- haulx-dev: `--set port=/dev/pts/N` opens a pseudo-terminal, so a script can stand in for the device.

## `haulx.udp` (needs `udp`; other machines `udp.lan`) (`api = "2"`)

Data for other programs: a motion rig, bass shakers, wind fans, SimHub, a phone app of your own.

```luau
haulx.udp.send("127.0.0.1", 20777, string.format("%.2f,%.2f", accel_x, accel_z))
local id = haulx.udp.listen(20778, function(data, host, port) end)   -- { lan = true } for the network
```

- Without `udp.lan` a plugin talks only to this computer (`127.0.0.1`, `localhost`); with it also
  to the home network (`192.168.x.x`, `10.x.x.x`, broadcast). Never to the internet.
- Packets up to 65507 bytes; a full buffer drops one, as UDP does. Up to 4 ports to listen on,
  from 1024; at most 256 packets a frame from each.

## `haulx.controllers` (needs `controllers`) (`api = "2"`)

The buttons and axes of wheels, pedals, shifters, button boxes and pads, read only: the game keeps
getting every press.

```toml
permissions = ["controllers"]

[settings.start]
type = "controller_button"
label = "Start Autopilot"
```

```luau
haulx.controllers.on_button(function(id, button, down)
	if down and haulx.controllers.is("start", id, button) then start() end
end)
```

- `list()`: `{ id, name, kind, buttons, axes }` for each, `kind` `"wheel"` (anything the game
  reads through DirectInput) or `"pad"` (`pad1` to `pad4`).
- `state(id)`: `{ buttons = { true, false, ... }, axes = { ... } }`. Wheel axes run 0 to 1 (a
  wheel's centre is 0.5; check which axis is which with your device); a pad's sticks -1 to 1, then
  its triggers 0 to 1. Pad buttons in order: A B X Y, LB RB, Back Start, the sticks, up down left right.
- `on_button(fn(id, button, down))`: buttons count from 1.
- `rumble(id, strength, seconds)`: pads only, `strength` 0 to 1, up to 5 s.
- A wheel shows up once the game has read it, so after the game starts, not on the main menu of a
  game set to keyboard.

## `haulx.discord` (needs `discord`) (`api = "2"`)

What the player is doing, on their Discord profile.

```luau
haulx.discord.presence({
	details = "Hauling 18 t of concrete stairs to Kiel",
	state = "120 km to go",
	start = os.time(),            -- shows the time since
})
haulx.discord.clear()
```

- The profile shows "Playing Haulx" with Haulx's logo. For your own name and pictures, make an
  application at discord.com/developers and give its id: `app = "1234567890"`, `large_image =
  "truck"` (an image uploaded to it, or an https:// link), `large_text`. The id is public; never
  put the application's secret or a bot token in a plugin.
- Texts are cut to 128 characters.
- Nothing happens while Discord is closed; it shows once Discord starts. Updates go out at most
  every 4 s (Discord's limit), the newest winning. Turning the plugin off clears it.
- On Linux under Proton the game cannot see the Linux Discord app without a bridge.

## `haulx.audio` (needs `audio`; URLs also need `net`)

- `haulx.audio.play(src, {volume = 0..2, loop = bool}) -> id`: `src` is a path inside the
  plugin folder (forward slashes, e.g. `"sfx/ding.ogg"`) or an `http(s)` stream URL (internet radio);
  mp3, ogg/vorbis, flac, wav, AAC/m4a files; or `"youtube:<video id>"` for a song from YouTube
  (needs `youtube`, see below);
- `haulx.audio.stop(id)`, `pause(id)`, `resume(id)`, `set_volume(id, v)`;
- `haulx.audio.position(id) -> seconds` from the start; `haulx.audio.seek(id, seconds) -> ok, err`
  for files and YouTube songs (not radio streams);
- `haulx.audio.state(id) -> "loading" | "playing" | "paused" | "stopped" | "failed", error`;
- `haulx.audio.info(id) -> {name, title, type}` or `nil`: for streams, the station's name,
  the song now playing (when the station sends titles) and the content type.

Streams that do not start playing within 10 s fail. Known limit: HE-AAC (most AAC radio)
does not decode; use mp3 or ogg streams. A plugin's sounds stop when it is turned off.

## `haulx.youtube` (needs `youtube`)

Songs from YouTube play through yt-dlp, a separate free program. Haulx never ships it: it
fetches the latest release from yt-dlp's GitHub page when your plugin calls `install()`,
checks it against the release's checksums and keeps it in `haulx/tools/yt-dlp/` (on Windows
its one-folder build, which also runs under Proton). Ask the player
first, and say that YouTube's terms do not allow playing its music outside its own apps.

- `haulx.youtube.helper() -> state, got, total, err`: `state` is `"missing"`, `"getting"`
  (`got` of `total` bytes so far), `"updating"`, `"ready"` or `"failed"` (with `err`);
- `haulx.youtube.install()`: fetch yt-dlp in the background; watch `helper()`.

Once it is ready, `haulx.audio.play("youtube:" .. video_id)` plays the song's audio. It is
read into memory, never written to disk; the sound is `"loading"` for a second or two while
yt-dlp finds it. When yt-dlp fails and it has a newer release, Haulx fetches that (once per
session) and tries again.
Finding songs is up to your plugin (the Radio plugin uses YouTube Music's search over
`haulx.http`).

## `haulx.keys`

Hotkeys while driving. A key counts only while the game window has focus and the Haulx
menu is closed. Names: `haulx.keys.names()` (`Home`, `End`, `PageUp`, `PageDown`, `Pause`,
`ScrollLock`, `F1`–`F12`, `Num0`–`Num9`, `NumAdd`, `NumSubtract`, `NumMultiply`,
`NumDivide`, `NumDecimal`, `Insert`). The game sees the key too, so pick one it does not use.

- `haulx.keys.pressed(name) -> bool`: went down this frame (call it every frame, e.g. in `tick`);
- `haulx.keys.down(name) -> bool`: held now.

Let the player choose the key with an enum setting, e.g. `values = ["None", "F9", "F10"]`.

## `haulx.nav`

Haulx's own navigation: at game start it reads the map from the game's files, then works
out the route once a second: to the destination picked (below), else the active job's. Reading
needs no permission.
Distances and times are as the game shows them (map scale applied, game minutes).

- `haulx.nav.status() -> string`: `"loading the map…"`, `"ready"`, `"ready, no job"`,
  `"no route"`, `"off the road network"`, or why navigation is off;
- `haulx.nav.places() -> { Place }`: every company one can drive to,
  `{ city, city_name, company, company_name, x, z }` (tokens, display names, world position),
  sorted by city; empty until the map is read;
- `haulx.nav.destination()`: the destination picked, `{ city, company }`, `{ x, z }` or
  `{ stop }`, or nil
  (the job's then);
- `haulx.nav.set_destination(dest)` (permission `nav.destination`): drive to `{ city, company }`
  (tokens), to the road nearest a world point `{ x, z }`, or to the nearest fuel station or
  parking by road, `{ stop = "fuel" }` or `{ stop = "rest" }`, in place of the job's destination;
  nil goes back to the job's, and takes the stops away. Cleared on arrival;
- `haulx.nav.stops()`, `haulx.nav.set_stops(list)` (permission `nav.destination`): stops on the
  way, in the order driven: `{ x, z, name }` (a world point; `name` shown, default "Your stop") or
  `{ city, company }` (tokens). The route goes through each in turn; one is taken off the list
  when the truck gets there (within ~60 m). `stops()` gives `{ name, x, z }`;
- `haulx.nav.lane([metres], [{ stay = true }]) -> Lane?`: the lane the truck is in, from the game's map:
  `offset` (metres the truck is right of its middle), `lane` (from the left, 1 the first),
  `lanes` (how many go this way), `road` (false in an intersection) and `points`, its middle
  from beside the truck on for about `metres` (default 60) as world `{x, z}` pairs, on into
  the lanes that follow (along the navigation's route where they part, else the straightest).
  With a route, where the truck's lane leaves it ahead and a lane beside stays on it, `points`
  move over into that one and `change` is -1 (left) or 1 (right), else 0; `lane`, `lanes` and
  `offset` are then of the lane moved into; with `stay = true` it keeps to the truck's own lane
  (`change` 0), to wait before moving over. Other traffic is not looked at. Nil before the map
  is read or off the lanes. Cheap enough to call every `tick`;
- `haulx.nav.ahead([metres]) -> { {x, z} }?`: the route ahead of the truck, from the point on
  it nearest the truck, `metres` along it (default 500; world metres, the way the truck goes:
  the middle of its side of the road), as world `{x, z}` pairs; nil without a route. A base for
  plugins that drive or draw along the route;
- `haulx.nav.set_options{ shortest, ferries }` (permission `nav.destination`): how routes are
  picked: the fewest kilometres rather than the least time (default false), ferries and the
  Channel tunnel allowed (default true);
- `haulx.nav.route() -> Route?`: nil without a destination or a route, else
  - `distance_km`, `time_min`: left to the destination;
  - `rerouted_s`: seconds since the truck last left the route and a new one was worked out
    (nil if it has not);
  - `destination`: `{ city, company }` display names (a map point: its nearest city, company
    `""`);
  - `turns`: the next few turns, nearest first, always ending with `arrive`. Each is
    `{ kind, exit, lanes, angle, distance_km }`: `kind` one of `left`, `right`, `slight_left`,
    `slight_right`, `keep_left`, `keep_right`, `uturn`, `roundabout`, `ferry` (board a ferry or
    the Channel tunnel's train), `via` (a stop on the way), `arrive`; `exit` the
    roundabout exit to take (1 the first), else 0; `lanes` the lanes into the intersection
    left to right, `{ dirs, take }` (`dirs` the ways it goes: `uturn`, `left`,
    `slight_left`, `straight`, `slight_right`, `right`; `take` the one the route goes, or
    nil), given only when some lanes do not go the route's way; `angle` in degrees, positive to the
    right (of a roundabout: where its exit leads); `metres` world metres to it along the route
    (no map scale: to drive by, where `distance_km` is what the game would show). Distances
    count down smoothly between updates.

Draw a turn with `ui:icon("turn_" .. turn.kind, size, color)`; a roundabout with
`turn_roundabout_right`, `_straight`, `_left` or `_back`, by its angle; a ferry with `turn_ferry`.
`ui:world_map(id, w, h, [opts]) -> {x, z}?` draws the whole map at the cursor, north up,
dragged to pan and wheeled to zoom (`w`, `h` of 0 or less: the rest of the window less that
much): roads (motorways only when far out), city names, the route, the truck and the
destination picked. It returns the world point right-clicked, if one was. `opts` as `ui:nav_map`'s
colors, plus `label` (city names), `reset = true` to put the truck in the middle again and
`zoom` (steps in, or out when negative, as zoom buttons do). Buttons and fields drawn after it
go over the map and take the mouse from it.

`ui:nav_map(w, h, [opts])` draws a `w`×`h` map at the cursor: the roads around the truck,
heading up, with Haulx's route on them. It draws without a job too, then roads only. `opts`:

- `range`: metres across the map's height at the truck (50–400, default 250);
- `tilt`: 0 flat (default) to 1, tilted in 3D: the top edge then reaches about three times
  as far;
- `rounding`: corner radius; `border`: a color, or `false` for none;
- `truck_at`: where the truck sits, a fraction of the height from the top (0.3–0.9, default 0.7);
- `chevrons`: `true` for white arrows along the route pointing the way;
- `sky`: a color the far map fades into, like a horizon (tilted maps only);
- `shadow`: a color roads cast as a shadow, so they sit above the ground (give an opaque,
  darker ground);
- colors (a theme color name or `#RRGGBB` / `#RRGGBBAA`): `ground`, `road`, `road_edge`,
  `fast` and `fast_edge` (motorways), `route`, `route_edge`, `passed`, `passed_edge` (the way driven; default the route's faded), `marker`, `marker_ring`.
  Unset ones follow the Haulx theme.

### Drawing your own widget

`ui:canvas(id, x, y, w, h, fn, [{scale =}])` places an invisible, click-through area on screen
(in `on_hud`; `x`, `y`, `w`, `h` in pixels); inside `fn`, these draw at positions from its
top-left corner in units of `scale` pixels (default 1), text and map included, so a widget can
offer a size setting. While the menu is open, canvases are drawn under its blur and `ui:hud`
windows are left out. Colors are
theme color names or `#RRGGBB` / `#RRGGBBAA`; fonts `strong`, `heading`, `small`, `display`, and rounded ones (Nunito) for a style of your own: `rounded_small` (14 px), `rounded_strong` (17), `rounded_heading` (24), `rounded_display` (40).

- `ui:draw_rect(x, y, w, h, color, [{rounding =, shadow = true}])`
- `ui:draw_circle(x, y, radius, color)`
- `ui:draw_text(x, y, text, color, [{font =, size =, align = "left"|"center"|"right", valign = "top"|"middle", max =}]) -> width` (`max`: longer text is cut with "…"):
  `size` in pixels (the font scaled; pick a font at least that big to keep it sharp);
  `valign = "middle"` puts the middle of capitals and digits at `y`, for numbers in circles
- `ui:draw_icon(name, x, y, size, color)`: centred on `x`, `y`
- `ui:draw_nav_map(x, y, w, h, [opts])`: options as `ui:nav_map`
- `ui:draw_tile(text, x, y, size, [seed])`: the coloured square with `text`'s initials, as `ui:tile`
- `ui:draw_path(d, x, y, size, color, [{view = 16, stroke = 1.6, fill = false}])`: an icon from an SVG
  path (`M L H V C A Z`) drawn on a `view`×`view` grid, in a `size`×`size` box
- `ui:text_size(text, [font], [size]) -> w, h` measures text first (with `size`: drawn at that size).

In a menu window (outside `ui:canvas`) the same `ui:draw_*` calls take points from the window's
top-left corner, so they can lay cards over a map. With them: `ui:at(x, y)` puts the next widget
there, `ui:avail() -> w, h` gives the room left, and `ui:hit(id, x, y, w, h) -> clicked, hovered`
is an invisible button to make a drawn card clickable. Over a `ui:world_map`, the map leaves the
mouse to `ui:hit`s, sized `ui:search`es and `ui:cover(x, y, w, h)` (a card that is not a button).

### More widgets (`api = "2"`)

- `ui:combo(label, current, items) -> changed, index` (counts from 1), `ui:radio(label, active) -> clicked`
- `ui:input_number(label, value, [{step =, min =, max =, format =, integer = true}]) -> changed, value`
- `ui:input_multiline(label, text, [height]) -> changed, text`
- `ui:drag(label, value, [{speed =, min =, max =, format =}]) -> changed, value`: drag sideways to change it
- `ui:color_edit(label, color, [{alpha = true}]) -> changed, "#RRGGBBAA"`
- `ui:tree(label, fn, [{open = true}]) -> open`, `ui:collapsing(label, fn, [{open = true}]) -> open`:
  `fn` runs while it is open; `ui:indent(fn, [width])`, `ui:bullet(text)`
- `ui:disabled(on, fn)`: what `fn` draws is greyed and does nothing while `on`
- `ui:plot(label, values, [{kind = "lines" | "bars", min =, max =, height =, overlay =}])`
- `ui:table(id, columns, fn, [{sortable =, borders =, row_bg =, height =}]) -> column?, ascending`:
  columns are names or `{name =, width =, stretch = true, sort = "asc" | "desc", no_sort = true}`;
  inside `fn`, `ui:next_column()` moves to the next cell (the next row after the last) and
  `ui:next_row()` starts a row early. With `sortable`, it returns the column the player sorts by
  (from 1) and whether ascending, every frame; the plugin sorts its rows.
- `ui:open_popup(id)`, then `ui:popup(id, fn)` draws it while open; `ui:context_menu(id, fn)` opens
  on a right click on the item before it; `ui:modal(id, title, fn)` blocks the rest of the menu;
  `ui:close_popup()` closes the one `fn` draws. Inside: `ui:menu_item(label, [{shortcut =,
  selected =, enabled =}]) -> clicked` and `ui:menu(label, fn)` (a submenu).
- `ui:last_item() -> {hovered, active, clicked, right_clicked, double_clicked, x, y, w, h}`: the item before
- `ui:drag_source(kind, text)` after an item makes it draggable, carrying `text`;
  `ui:drop_target(kind) -> text?` after an item takes what is dropped on it

Drawing, as the `ui:draw_*` calls above:

- `ui:draw_line(x1, y1, x2, y2, color, [thickness])`
- `ui:draw_polyline({x1, y1, x2, y2, ...}, color, [{thickness =, closed = true, fill = true}])` (`fill`: convex shapes)
- `ui:draw_bezier({x1, y1, cx1, cy1, cx2, cy2, x2, y2}, color, [thickness])`
- `ui:draw_gradient(x, y, w, h, from, to, [{horizontal = true}])`
- `ui:draw_rect(..., {outline = width})`: only the outline
- `ui:clip(x, y, w, h, fn)`: nothing `fn` draws leaves the rectangle

### Images and fonts (`api = "2"`)

- `ui:image(src, w, h, [{rounding =, tint =, fit = "cover" | "contain" | "stretch"}]) -> ready`,
  `ui:draw_image(src, x, y, w, h, [opts]) -> ready`, `ui:image_size(src) -> w, h` (nil until loaded):
  `src` is a file in the plugin's folder (`"images/logo.png"`), one it wrote (`"files:covers/a.jpg"`)
  or an `https://` address (needs `net`). PNG, JPEG, WebP, GIF (its first frame). It loads in the
  background: until then nothing is drawn and the call returns false (`ui:image` keeps its space).
  At most 2048 px a side (larger ones are scaled down), 16 MB a file; Haulx keeps up to 128 MB of
  images for all plugins and drops those not drawn for a minute.
- Your own fonts: wherever a font name goes (`ui:font`, `ui:draw_text`'s `font`, `ui:text_size`,
  `ui:marquee`), `{file = "fonts/Digital.ttf", size = 28}` takes a TTF or OTF from the plugin's
  folder (or one it wrote: `"files:x.ttf"`), 6 to 128 points. A new one draws in the default font for a frame while Haulx builds it.
  Up to 8 files and sizes a plugin, 4 MB a file; a file ImGui cannot read is refused with an error.

### Window options (`api = "2"`)

`ui:window(title, opts, fn)` also takes `bar = false` (no Haulx title bar: draw your own),
`resizable = false`, `auto_resize = true` (fits its contents), `background = false`,
`scroll = false`, `min = {w, h}` and `max = {w, h}`. Haulx keeps where the player put each window
and its size (by plugin and title) across game sessions; `x, y, w, h` are only the first place.
A plugin may open several windows.

### HUD layout

The player arranges every plugin's `ui:hud` and `ui:canvas` with the icon on the Plugins page or
`hud` in the console: each gets an outline with its plugin and id, a drag moves it, a double click
puts it back where the plugin draws it, **Reset all** puts them all back. Places are kept as parts
of the screen in `haulx.toml`; the plugin's `x, y` are used until the player moves the widget.
`haulx.hud_editing() -> boolean` is true meanwhile: draw a widget that is hidden at times (only on
a job, say) as a placeholder then, so the player can place it. `haulx-dev run ... --hud-edit`
draws the HUD so.

## The map (`api = "2"`)

`haulx.world` answers questions about the game's map, the one Haulx's navigation reads from the
game's files. It needs no permission. Positions are world `x, z` in metres, as `t.position[1]`
and `t.position[3]`. Until the map is read (a few seconds after the game starts) every call
returns nothing (`nil` or `{}`); the `"world"` event says when it is ready.

- `haulx.world.ready() -> boolean`;
- `haulx.world.here() -> Here?`: where the truck is, checked once a second:
  `{ country, country_name, country_code, city?, city_name?, motorway }`. `city` is set inside a
  city's area. The map has no borders: the country is that of the city the truck is in, or else
  of the nearest one, so a few kilometres from a border it can be the neighbour;
- `haulx.world.countries()`: `{ country, name, code }` for each;
  `haulx.world.cities()`: `{ city, name, country, x, z }` (the middle of its areas);
- `haulx.world.near(kinds, [radius], [at]) -> { Thing }`: what is around `at` (`{x, z}`, default
  the truck) within `radius` metres in a straight line (default 5000, at most 50000), nearest
  first, at most 50. `kinds` is one name or a list: `fuel`, `parking`, `service`, `garage`,
  `dealer`, `recruitment`, `weigh`, `company`, `port` (a ferry or train port) and `city`. Each is
  `{ kind, x, z, distance }`, a company also with `name`, `company`, `city`, `city_name`, and a
  city with `name`, `city`;
- `haulx.world.route(from, to, [opts], callback)`: a route of the plugin's own; the player's
  navigation is not touched. `from` and `to` are `{x, z}` (the roads nearest it) or
  `{city, company}`; `opts` `{ shortest, ferries }` (default: as the player's navigation).
  It is worked out in the background and `callback(route, err)` runs on a later frame;
  inside `haulx.task.spawn` leave it out and it waits: `local route, err = haulx.world.route(a, b)`.
  `route` is `{ distance_km, time_min, line }`, distance and time as Haulx's navigation shows
  them, `line` the way as `{x, z}` points. At most 2 at a time a plugin. A point on a piece of
  road not joined to the rest (some port lanes) gives `"no route"`.

Marks on Haulx's maps: what a plugin adds shows on Navigation's map while driving and on the
whole map in a window (`ui:nav_map`, `ui:draw_nav_map`, `ui:world_map`), every plugin's alike.

- `haulx.world.mark(id, { x, z, [color], [label] })`: a dot; the label shows on the whole map;
- `haulx.world.line(id, points, [{ color, width }])`: a line through `{x, z}` points, `width` in
  metres (default 6). A route's `line` can go straight in;
- `haulx.world.clear([id])`: one of the plugin's marks or lines, or all of them.

`id` is the plugin's own name for it: the same `id` moves or changes it. Up to 200 marks and 20
lines of 2000 points a plugin; they go when the plugin stops. Colors are theme names or
`#RRGGBB` / `#RRGGBBAA` (default `accent`).

Events (`on_event`): `"world"` once the map is read; `"country"` `{ country, country_name,
country_code }` when the truck crosses into another; `"city"` `{ city, city_name }` into a
city's area, or `{}` out of one.

```luau
local truck = nil

function tick(t, dt)
	truck = { x = t.position[1], z = t.position[3] }
end

function on_event(name, data)
	if name == "country" then
		haulx.notify.show({ title = "Welcome to " .. data.country_name })
	end
end

-- the way to the nearest fuel station, on Haulx's maps
haulx.console.command("fuel", "show the way to the nearest fuel", function()
	haulx.task.spawn(function()
		local fuel = truck and haulx.world.near("fuel", 20000)[1]
		if not fuel then return end
		local route, err = haulx.world.route(truck, fuel)
		if not route then
			return haulx.log.warn(err)
		end
		haulx.world.line("to_fuel", route.line, { color = "ok" })
		haulx.world.mark("fuel", { x = fuel.x, z = fuel.z, label = string.format("Fuel, %.1f km", route.distance_km) })
	end)
end)
```

In `haulx-dev`, `run ... --map "<game folder>"` reads the map from an installed game first,
so `haulx.world` and `haulx.nav` answer as in the game; the scenario's positions place the truck.

## `haulx.traffic` (`api = "2"`)

The other players around, live from the TruckersMP client, which loads Haulx as one of its
plugins. No permission. `haulx.traffic.get()` is `nil` outside TruckersMP, or else
`{ connected, server, account, name, players }`: the server as the truckersmp library's
`servers()` numbers them, the player's own account and name, and the players the client has
streamed in, nearest first:

| Field | |
|---|---|
| `id` | the number above their truck this session |
| `account`, `name`, `tag` | their TruckersMP account and name, and their tag (often empty) |
| `position` | world metres `{x, y, z}`, as `t.position` |
| `heading` | turns, 0 = north, counter-clockwise, as the telemetry's |
| `velocity`, `speed` | world m/s `{x, y, z}`; m/s across the ground |
| `size` | width, height, length in metres (0 when the client does not say) |
| `distance` | from the player's truck, metres |

```luau
function tick(t)
	local tr = haulx.traffic.get()
	local ahead = tr and tr.players[1]
	if ahead and ahead.distance < 50 then
		haulx.log.info(ahead.name, "is", math.floor(ahead.distance), "m away")
	end
end
```

The truckersmp library's `players_near()` gives these and, further out, those on TruckersMP's
live map, a few seconds late.

## Plugins together (`api = "2"`)

Each plugin runs in its own VM, but plugins can use each other: one offers functions, others call
them, and any plugin can send events the others listen to. Only plain data goes between plugins:
text, numbers, booleans and tables of those (copied; functions cannot cross), up to 1 MB a value.

**Offering functions.** Put them in a global table `exports`:

```luau
exports = {}
function exports.add_stop(name, x, z)
	table.insert(stops, { name = name, x = x, z = z })
	return #stops
end
```

**Calling them.** `haulx.plugin(id)` gives a running plugin as `{ id, name, version, call }`, or
nil when it is not installed or not on:

```luau
local planner = haulx.plugin("planner")
if planner then
	local n = planner.call("add_stop", "Lunch", 1200, -3400)
end
```

`call(name, ...)` runs the other plugin's `exports[name]` at once and returns what it returns. An
error there (or a missing export, or a plugin that has stopped) is an error in the caller,
`"planner.add_stop: ..."`: wrap the call in `pcall` if the other plugin may be off. The other
plugin's code runs with its own permissions and time limit, so only export what is safe for any
plugin to call. A plugin can be called once it has started: not while its own `main.luau` first
runs. `haulx.plugins()` lists the running ones, `{ id, name, version }`.

**Events.** `haulx.events.emit(name, [data])` sends an event; every running plugin gets it at the
start of the next frame, named after the sender: `"radio.track"` from the plugin `radio`, so no
plugin can send in another's name.

```luau
haulx.events.on("radio.track", function(track, from)
	haulx.log.info(track and track.title or "nothing playing")
end)
haulx.events.off("radio.track")   -- all its handlers, or off(name, fn) for one
```

Up to 1000 events a frame across all plugins.

**Needing another plugin.** `requires = ["radio>=0.5"]` in `plugin.toml` (see the manifest table)
starts the plugin after the ones it needs, and not at all while one of them is off.

**The built-in Radio** offers `now_playing()` (`nil`, or `{ kind = "station", station, title,
paused }` or `{ kind = "song", title, artist, album, paused }`), `toggle()`, `next()` and
`previous()`, and sends `radio.track` with what `now_playing()` gives whenever it changes.

In `haulx-dev`, `run my_plugin --with ../radio` runs other plugins next to yours.
