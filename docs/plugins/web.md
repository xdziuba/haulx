# The internet

Needs the `net` permission. Say in `[why]` what your plugin connects to.

## Web requests

```lua
haulx.http.get("https://api.example.com/fuel-prices", function(res, err)
    if not res then
        haulx.log.warn("prices: " .. err)
        return
    end
    if res.status == 200 then
        prices = haulx.json.decode(res.body)
    end
end)
```

The request runs in the background and the callback runs on a later frame, with
`res = { status, body, headers }` (header names in lower case) or an error.

For other methods, headers or a body:

```lua
haulx.http.request({
    method = "POST",
    url = "https://api.example.com/log",
    headers = { ["content-type"] = "application/json" },
    body = haulx.json.encode({ km = 412 }),
    timeout = 10,
}, function(res, err) end)
```

Limits: `http://` and `https://` only, 8 requests at a time per plugin, bodies up to 16 MiB,
15 s timeout by default (60 at most).

> [!IMPORTANT]
> Never wait for an answer in a loop: a call over 50 ms stops your plugin. Start the request, keep
> drawing, and use the answer when the callback comes.

## WebSockets

For a server you talk to both ways, such as Radio's rooms:

```lua
local sock = haulx.ws.connect("wss://example.com/room/ABC123", function(event, data)
    if event == "open" then
        haulx.ws.send(sock, haulx.json.encode({ hello = "driver" }))
    elseif event == "message" then
        handle(haulx.json.decode(data))
    elseif event == "close" then
        haulx.log.info("closed: " .. data)
    end
end)
```

Text messages up to 256 KiB, at most 4 sockets per plugin. They close when the plugin is turned off or
reloaded. `haulx.ws.close(id)` closes one, without a `close` event.

## JSON

`haulx.json.encode(value)` and `haulx.json.decode(text)`. JSON's `null` becomes `nil`. Decoding throws
on bad input, so wrap text from the internet in `pcall`:

```lua
local ok, data = pcall(haulx.json.decode, res.body)
```

> [!NOTE]
> Haulx sends nothing about the player by itself. Whatever your plugin sends is your choice and your
> responsibility: say what you send in your plugin's description.
