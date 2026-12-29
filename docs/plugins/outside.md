# Beyond the game

A plugin can reach past the game: serve a page to OBS or a phone, sign the player in to Spotify or
Twitch, drive an Arduino dashboard, feed a motion rig, react to the buttons on a wheel and show the
job on Discord. Each needs its permission, and the player sees it, with your `[why]` line, before
the plugin starts:

| Permission | For |
|---|---|
| `server` | a web page and WebSockets on this computer |
| `server.lan` | the same page for phones and tablets on the player's network |
| `net` | `haulx.oauth` (sign-in goes over the internet) |
| `serial` | the serial port the player picks |
| `udp` | UDP to and from programs on this computer |
| `udp.lan` | UDP to and from other machines on the network |
| `controllers` | wheels, button boxes and pads, read only, and pad rumble |
| `discord` | Rich Presence on the player's Discord profile |

`haulx.open_url` and `haulx.crypto` need none.

> [!IMPORTANT]
> These run on the player's own computer and home network. Haulx keeps them there: the server
> answers only with its key, UDP never goes to the internet, and a plugin opens only the serial
> port and controller buttons the player picked in its settings.

## A page of your own: `haulx.server`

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

## Links and crypto: `haulx.open_url`, `haulx.crypto`

- `haulx.open_url(url)`: an `http(s)` link in the player's browser. A notification asks them
  first; nothing opens unless they click Open link. A plugin has one link waiting at a time.
- `haulx.crypto.sha256(data, format?)`, `hmac_sha256(key, data, format?)`: `format` is `"hex"`
  (default), `"raw"`, `"base64"` or `"base64url"`.
- `haulx.crypto.base64_encode(data, url?)` (`url = true`: the URL alphabet, no padding),
  `base64_decode(text)` (either alphabet; `nil` if it is not base64).
- `haulx.crypto.random_bytes(n)` (1 to 1024), `haulx.crypto.uuid()`.

## Signing in to a service: `haulx.oauth`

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

## Arduino and other serial devices: `haulx.serial`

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

## Motion rigs and other programs: `haulx.udp`

Data for other programs: a motion rig, bass shakers, wind fans, SimHub, a phone app of your own.

```luau
haulx.udp.send("127.0.0.1", 20777, string.format("%.2f,%.2f", accel_x, accel_z))
local id = haulx.udp.listen(20778, function(data, host, port) end)   -- { lan = true } for the network
```

- Without `udp.lan` a plugin talks only to this computer (`127.0.0.1`, `localhost`); with it also
  to the home network (`192.168.x.x`, `10.x.x.x`, broadcast). Never to the internet.
- Packets up to 65507 bytes; a full buffer drops one, as UDP does. Up to 4 ports to listen on,
  from 1024; at most 256 packets a frame from each.

## Wheels, button boxes and pads: `haulx.controllers`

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

## Discord: `haulx.discord`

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

