# Windows in the menu

A window lives in the Haulx menu, with Haulx's title bar, your plugin's tile and a place in the
dock. Draw it in `on_ui`, which runs every frame while the menu is open.

```lua
local count = 0

function on_ui(ui)
    ui:window("Counter", { x = 80, y = 80, w = 320, h = 200 }, function()
        ui:text("Clicked " .. count .. " times")
        if ui:button("Click", { primary = true }) then
            count += 1
        end
    end)
end
```

The table gives where the window opens the first time and its size, in points. After that the
player moves and sizes it, and Haulx remembers both, across game sessions.

> [!NOTE]
> Haulx's UI is *immediate*: you describe the window again every frame, and a widget returns what
> happened to it this frame. There are no objects to create, keep or remove. Keep your state in
> locals, and draw from it.

## Widgets

The basics:

| Call | Returns |
|---|---|
| `ui:text(s)`, `ui:text_disabled(s)`, `ui:text_wrapped(s)` | |
| `ui:text_colored(s, "err")` | (a theme colour, or `r, g, b, [a]`) |
| `ui:button(label, [{ primary = true }])` | clicked |
| `ui:checkbox(label, v)` | changed, v |
| `ui:slider(label, v, min, max, [format])` | changed, v |
| `ui:input_text(label, value, [hint])` | changed, value, entered |
| `ui:selectable(label, [selected])` | clicked |
| `ui:progress(fraction, [text])` | |

Layout:

- `ui:same_line([gap])` puts the next item beside the last one; `ui:group(fn)` makes several items
  one, to put beside another.
- `ui:dummy(w, h)` leaves space; `ui:separator()` draws a line; `ui:offset(dx, dy)` moves the next
  item.
- `ui:set_next_width(w)` sizes the next field (negative: all but `-w`); `ui:align_right(width)` puts
  it at the right edge.
- `ui:child(id, height, fn)` is a scrolling region; 0 takes the rest of the window.
- `ui:tooltip(text)` explains the item before it.

## More widgets

With `api = "2"` in the manifest, a window gets most of what ImGui has:

| Call | Returns |
|---|---|
| `ui:combo(label, current, { "km", "miles" })` | changed, index (from 1) |
| `ui:radio(label, active)` | clicked |
| `ui:input_number(label, v, [{ step, min, max, format, integer }])` | changed, v |
| `ui:input_multiline(label, text, [height])` | changed, text |
| `ui:drag(label, v, [{ speed, min, max, format }])` | changed, v |
| `ui:color_edit(label, "#F5B32D", [{ alpha = true }])` | changed, `"#RRGGBBAA"` |
| `ui:plot(label, values, [{ kind = "bars", min, max, height, overlay }])` | |

- `ui:tree(label, fn)` and `ui:collapsing(label, fn)` show `fn` while they are open
  (`{ open = true }` opens them the first time); `ui:indent(fn)` and `ui:bullet(text)` for lists.
- `ui:disabled(on, fn)` greys out what `fn` draws, and it does nothing, while `on`.
- `ui:last_item()` tells what happened to the item before it: `hovered`, `clicked`,
  `right_clicked`, `double_clicked`, and where it is (`x, y, w, h`).

### Tables

```lua
local column, ascending = ui:table("trips", {
    "Date", { name = "Cargo", stretch = true }, { name = "Income", width = 80, sort = "desc" },
}, function()
    for _, trip in trips do
        ui:next_column(); ui:text(trip.date)
        ui:next_column(); ui:text(trip.cargo)
        ui:next_column(); ui:text(tostring(trip.income))
    end
end, { sortable = true, borders = true, row_bg = true, height = 240 })
if column then sort_trips(column, ascending) end
```

`ui:next_column()` moves to the next cell, and to the next row after the last column. With
`sortable`, the player clicks a header to sort: the call returns that column (from 1) and the
direction, and your plugin sorts its rows.

### Menus and popups

```lua
if ui:button("Options") then ui:open_popup("options") end
ui:popup("options", function()
    if ui:menu_item("Export CSV") then export() end
    ui:menu("Units", function()
        if ui:menu_item("km", { selected = metric }) then metric = true end
    end)
end)

ui:selectable(trip.cargo)
ui:context_menu("trip" .. i, function()      -- a right click on the item before
    if ui:menu_item("Delete", { shortcut = "Del" }) then table.remove(trips, i) end
end)

if ui:button("Delete all") then ui:open_popup("confirm") end
ui:modal("confirm", "Delete all trips?", function()
    if ui:button("Delete") then trips = {}; ui:close_popup() end
end)
```

### Drag and drop

`ui:drag_source(kind, text)` after an item lets the player drag it; `ui:drop_target(kind)` after
another item returns the `text` dropped on it, once:

```lua
for _, name in stations do
    ui:selectable(name)
    ui:drag_source("station", name)
end
ui:button("Drop a station here")
local name = ui:drop_target("station")
if name then play(name) end
```

## Window options

```lua
ui:window("Trip computer", { x = 80, y = 80, auto_resize = true, bar = false }, function() ... end)
```

| Option | |
|---|---|
| `bar = false` | no Haulx title bar: draw your own heading |
| `auto_resize = true` | the window fits what is in it |
| `resizable = false` | the player cannot size it |
| `background = false` | transparent |
| `scroll = false` | no scroll bar when the contents are taller |
| `min = { w, h }`, `max = { w, h }` | size limits |

A plugin can open as many windows as it likes; each is known by its title.

## Haulx's own look

These are the widgets Radio and Navigation are built from. They follow the player's theme:

```lua
ui:window("Stations", { w = 420, h = 520, padding = false }, function()
    ui:section({ bg = "panel", line = true }, function()
        local changed
        changed, query = ui:search("q", query, "Search stations")
    end)
    tab = ui:tabs("tabs", { "Favourites", "Discover" }, tab) or tab
    ui:child("list", 0, function()
        for i, s in stations do
            local clicked, hearted = ui:item("s" .. i, {
                title = s.name,
                subtitle = s.country,
                tile = s.name,
                selected = s == playing,
                action = { icon = "heart", on = s.fav, tooltip = "Keep it" },
            })
            if clicked then play(s) end
            if hearted then s.fav = not s.fav end
        end
    end)
end)
```

- `ui:section(opts, fn)`: a full-width band with its own background and a line under it. Use
  `padding = false` on the window so sections reach its edges.
- `ui:tabs(id, labels, current, [{ style = "line" }])`: full-width tabs; returns the tab picked,
  counting from 1.
- `ui:item(id, opts)`: a list row with a coloured tile, a title, a subtitle and an action button.
  Text too long for the row ends in "…" and scrolls while the mouse is on it.
- `ui:search`, `ui:chip`, `ui:badge`, `ui:heart`, `ui:volume`, `ui:tile`, `ui:marquee`: see the
  [reference](api.md#ui-only-inside-on_hud--on_ui).
- `ui:icon(name, size, color)` and `ui:icon_button(name, opts)` with Haulx's icons: `play`, `pause`,
  `heart`, `search`, `plus`, `trash`, `truck`, `clock` and more, and every turn arrow.

> [!TIP]
> Prefer an icon button with a `tooltip` to a text button where the meaning is clear: it takes less
> room and matches the rest of the menu.

## Fonts

`ui:font(name, fn)` draws what `fn` draws in another font: `strong`, `bold`, `semi`, `medium`,
`heading`, `title`, `label` (small capitals for field names), `small` and `mono`.

```lua
ui:font("label", function() ui:text_disabled("ROOM CODE") end)
```

Or your own font: a TTF or OTF file in your plugin's folder, at any size from 6 to 128 points.

```lua
local DIGITAL = { file = "fonts/Digital.ttf", size = 28 }

ui:font(DIGITAL, function() ui:text("88.5 km/h") end)
```

The same table works wherever a font goes: `ui:draw_text`, `ui:text_size`, `ui:marquee`. The first
frame Haulx draws the text in the default font while it builds yours. A plugin can use up to 8
fonts (each file at each size counts), 4 MB a file.

> [!TIP]
> Check the font's licence lets you ship it with your plugin. Fonts under the SIL Open Font
> License can be, with the licence file beside them.

## Pictures

```lua
ui:image("images/logo.png", 64, 64, { rounding = 12 })
ui:image(cover_url, 120, 120, { fit = "cover" })     -- needs the net permission
```

`ui:image(src, w, h, [opts])` takes a PNG, JPEG, WebP or GIF (its first frame) from your plugin's
folder, a file your plugin wrote (`"files:covers/a.jpg"`), or an `https://` address. Pictures load
in the background: until one is ready the call keeps its space, draws nothing and returns false.
`fit` is `"cover"` (fills, cut to fit; the default), `"contain"` (whole, with space around) or
`"stretch"`; `tint` colours it, `"#FFFFFF80"` makes it half transparent. `ui:image_size(src)` gives
the picture's own size once it has loaded.

Pictures are at most 2048 px a side (larger ones are scaled down) and 16 MB a file. Haulx keeps
up to 128 MB of them for all plugins, and lets go of one not drawn for a minute.

## Colours

Your window uses the player's theme. Use its colours by name, so it looks right in every theme:
`bg`, `panel`, `sel`, `border`, `text`, `dim`, `accent`, `on_accent`, `ok`, `warn`, `err`, `track`.

For colours of your own, wrap the drawing in `ui:with_colors`, naming only what you change:

```lua
ui:with_colors({ accent = "#FF5500" }, function()
    ui:window("My plugin", function() ... end)
end)
```

> [!NOTE]
> If the player turned off *Plugins may use their own colors*, your function still runs, in the
> theme's colours. Make sure your window still reads well then.

## Drawing inside a window

The `ui:draw_*` calls from [Drawing on the screen](hud.md) work in a window too, in points from its
top-left corner. With `ui:at(x, y)` to place the next widget, `ui:avail()` for the room left and
`ui:hit(id, x, y, w, h)` to make a drawn card clickable, you can lay cards over a map, as
Navigation does over `ui:world_map`.
