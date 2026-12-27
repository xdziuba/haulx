# Themes

A theme sets the colours of the Haulx menu and of the windows plugins draw in it. Four come with
Haulx (Asphalt, Night route, Motorway, Daylight). Pick one in **Settings**.

## Making your own

1. Copy one of the [built-in themes](../themes) into `Documents/<game>/haulx/themes/`
   (*Settings › Open themes folder* opens it). The file's name, without `.toml`, is the theme's
   id: `my-theme.toml` is `my-theme`.
2. Change its `name` and its colours.
3. In Settings, click *Your own…* (or start the game): Haulx reads the themes folder again, and
   your theme is listed next to the built-in ones.

A theme file with the id of a built-in theme (`asphalt.toml`, for example) replaces that theme.
If a file has a mistake, Settings shows what is wrong with it and the theme is left out.

## The file

```toml
name = "My theme"      # shown in Settings
rounding = 6           # corner radius of windows, buttons and fields, 0 to 16 pixels

[colors]
bg = "#17191C"         # window background
panel = "#1F2226"      # side panel, fields
sel = "#2B2F35"        # selected and hovered rows
border = "#33383E"
text = "#E8EAED"
dim = "#A1A7AE"        # secondary text
accent = "#F2B705"     # buttons, switches, highlights
on_accent = "#17191C"  # text on accent-coloured buttons
ok = "#5BD18B"
warn = "#F2B705"
err = "#FF7A6B"
track = "#3A3F46"      # slider and switch tracks
```

All twelve colours are needed. Write them as `#RRGGBB`, or `#RRGGBBAA` to make one see-through.

Keep `text` and `dim` easy to read on `bg`, `panel` and `sel`, and `on_accent` on `accent`.

## Plugins and themes

Plugins use the player's theme. A plugin can ask for colours of its own for its windows
(`ui:with_colors`, see the [API reference](plugins/api.md#colors-and-themes)); turn off
*Plugins may use their own colors* in Settings to keep every window in your theme.
