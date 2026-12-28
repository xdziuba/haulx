# Drawing on the screen

`on_hud` runs every frame, while the player drives. What you draw there sits over the game and
lets clicks through. There are two ways to draw: a small HUD window of widgets, or a canvas you draw
on yourself.

## A HUD window

`ui:hud(id, x, y, fn)` is a frameless window at a point on the screen, in pixels. Inside, use the same
widgets as in a [menu window](windows.md):

```lua
local speed = 0

function tick(t) speed = t.speed end

function on_hud(ui)
    local w, h = ui:display_size()
    ui:hud("speed", w - 24, 24, function()
        ui:font("title", function()
            ui:text(string.format("%.0f km/h", speed * 3.6))
        end)
    end, { pivot = { 1, 0 } })
end
```

`pivot = { 1, 0 }` puts the window's top-right corner at `x, y`, so it stays in the corner whatever
its width. `alpha` fades it.

## A canvas

For a widget with a look of its own (a gauge, a map, a card) use a canvas and draw on it:

```lua
function on_hud(ui)
    local w, h = ui:display_size()
    local size = haulx.settings.get("size") / 100
    ui:canvas("gauge", w - 220 * size - 24, h - 120 * size - 24, 220 * size, 120 * size, function()
        ui:draw_rect(0, 0, 220, 120, "#17191CE6", { rounding = 16, shadow = true })
        ui:draw_text(110, 54, string.format("%.0f", speed * 3.6), "#F2F3F5",
            { font = "display", align = "center", valign = "middle" })
        ui:draw_text(110, 92, "km/h", "dim", { font = "small", align = "center" })
    end, { scale = size })
end
```

Inside the canvas, positions are from its top-left corner in units of `scale` pixels: draw at one
size, and `scale` makes the whole widget bigger or smaller, text included.

| Call | |
|---|---|
| `ui:draw_rect(x, y, w, h, color, [{ rounding, shadow }])` | |
| `ui:draw_circle(x, y, radius, color)` | |
| `ui:draw_text(x, y, text, color, [{ font, size, align, valign, max }])` | returns its width |
| `ui:draw_icon(name, x, y, size, color)` | centred on `x, y` |
| `ui:draw_path(d, x, y, size, color, [{ view, stroke, fill }])` | an SVG path, as an icon |
| `ui:draw_tile(text, x, y, size)` | the coloured square with initials |
| `ui:draw_nav_map(x, y, w, h, [opts])` | the map around the truck: see [Using the route](navigation.md) |
| `ui:text_size(text, [font], [size])` | measures text before you draw it |
| `ui:draw_line(x1, y1, x2, y2, color, [thickness])` | API 2 |
| `ui:draw_polyline({ x1, y1, x2, y2, ... }, color, [{ thickness, closed, fill }])` | API 2; `fill` for convex shapes |
| `ui:draw_bezier({ x1, y1, cx1, cy1, cx2, cy2, x2, y2 }, color, [thickness])` | API 2 |
| `ui:draw_gradient(x, y, w, h, from, to, [{ horizontal = true }])` | API 2 |
| `ui:draw_image(src, x, y, w, h, [{ rounding, tint, fit }])` | API 2: see [Pictures](windows.md#pictures) |
| `ui:clip(x, y, w, h, fn)` | API 2: nothing `fn` draws leaves the rectangle |

`ui:draw_rect` with `{ outline = 1.5 }` draws only the outline, that wide.

Fonts for drawing: `strong`, `heading`, `small`, `display`, and the rounded Nunito ones
`rounded_small`, `rounded_strong`, `rounded_heading` and `rounded_display`. With API 2, also your
own: `{ font = { file = "fonts/Digital.ttf", size = 40 } }` (see [Fonts](windows.md#fonts)).

> [!TIP]
> `valign = "middle"` puts the middle of capitals and digits at `y`. Use it for numbers in circles
> and badges: they sit in the middle, not a little high.

## Scale

`ui:display_size()` gives the screen in pixels. `ui:scale()` gives the pixels per point Haulx's own
menu uses (about 1.3 at 1080p): multiply by it to make a HUD as big as the menu on any screen.

> [!IMPORTANT]
> Draw from values you kept in `tick`, and keep `on_hud` short: it runs every frame, and so its cost
> is the player's frame rate.

## While the menu is open

Canvases go on drawing, under the menu's blur, so the player still sees them there. `ui:hud` windows
are left out.

## The player decides where

Players arrange the HUD themselves: the icon on the Plugins page (or `hud` in the console) shows
every plugin's `ui:hud` and `ui:canvas` with an outline and its name, and they drag each where they
like. A double click puts one back. Haulx keeps the places, as parts of the screen, so they hold at
any resolution.

Your plugin needs to do nothing for this: go on drawing at your own `x, y`, and they are the place
until the player moves the widget. The `id` you give `ui:hud` or `ui:canvas` is what Haulx remembers
it by, so keep it the same between versions.

One thing to do: a widget that is hidden at times (shown only on a job, or only while a song plays)
cannot be placed while it is hidden. `haulx.hud_editing()` is true while the player arranges the
HUD; draw a placeholder then:

```lua
function on_hud(ui)
    local job = telemetry and telemetry.job
    if not job and not haulx.hud_editing() then return end
    ui:canvas("job", 24, 200, 300, 80, function()
        ui:draw_rect(0, 0, 300, 80, "#17191CE6", { rounding = 12 })
        ui:draw_text(16, 40, job and job.city or "Job", "#F2F3F5", { font = "heading", valign = "middle" })
    end)
end
```

`haulx-dev run my_plugin --hud-edit` takes a picture of the HUD as the player sees it then.

## Replacing a game widget

If your widget shows what one of the game's own does, the manifest can hide the game's one. See
[Replacing the game's widgets](manifest.md#replacing-the-games-widgets).
