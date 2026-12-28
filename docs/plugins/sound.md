# Sound and music

Needs the `audio` permission. Streams from the internet also need `net`, and YouTube songs `youtube`.

## Play a sound

```lua
local ding = haulx.audio.play("sfx/ding.ogg", { volume = 0.8 })
```

A path inside your plugin's folder, with forward slashes: mp3, ogg, flac, wav and AAC/m4a files.
`loop = true` repeats it. Volume goes from 0 to 2.

`play` returns an id for `stop`, `pause`, `resume` and `set_volume`. Your plugin's sounds stop when it
is turned off.

## Internet radio

```lua
local radio = haulx.audio.play("https://ice1.somafm.com/groovesalad-128-mp3", { volume = 0.5 })

function on_hud(ui)
    local state, err = haulx.audio.state(radio) -- loading, playing, paused, stopped, failed
    local info = haulx.audio.info(radio)        -- name, title (the song now), type
end
```

A stream that does not start within 10 s fails, and `state` says why.

> [!WARNING]
> HE-AAC, which most AAC radio uses, does not decode yet. Use MP3 or Ogg streams; radio-browser.info
> lists the codec of each station.

## Position

`haulx.audio.position(id)` gives the seconds from the start, and `haulx.audio.seek(id, seconds)` jumps,
for files and YouTube songs (not radio).

## YouTube

Songs from YouTube play through yt-dlp, a separate free program. Haulx never ships it: your plugin asks
Haulx to fetch it, and Haulx gets it from yt-dlp's GitHub page and checks it.

```lua
local state, got, total, err = haulx.youtube.helper() -- missing, getting, updating, ready, failed
if state == "missing" and player_agreed then
    haulx.youtube.install()
end
if state == "ready" then
    song = haulx.audio.play("youtube:dQw4w9WgXcQ")
end
```

The sound is read into memory, never written to disk, and is `loading` for a second or two first.
Finding songs is up to your plugin: Radio uses YouTube Music's search over `haulx.http`.

> [!IMPORTANT]
> Ask the player before you fetch yt-dlp, and tell them that YouTube's terms do not allow playing its
> music outside its own apps. Radio's first YouTube screen is an example.
