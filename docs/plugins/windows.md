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
player moves it, and Haulx remembers where.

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
