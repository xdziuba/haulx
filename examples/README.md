# Examples

Small plugins to read and copy. To try one, copy its folder into
`Documents/<game>/haulx/plugins/`, then type `reload` in the Haulx console (or start the game).

| Example | Shows |
|---|---|
| [`hello`](hello) | a HUD, a menu window, settings, saved values, game events. Start here. |
| [`cruise_limit`](cruise_limit) | pressing the game's buttons (`input.buttons`) to keep cruise control at the speed limit |
| [`sound_and_web`](sound_and_web) | playing a sound file and an internet stream (`audio`), an HTTP request (`net`) |
| [`trip_log`](trip_log) | a logbook of deliveries (API 2): gameplay events with their values, `require`, timers, tables in storage, CSV files with `haulx.fs` |
| [`ui_gallery`](ui_gallery) | every widget and drawing call of API 2: tables, menus, drag and drop, pictures, its own font, windows without a title bar, and a HUD card the player can place |
| [`now_playing`](now_playing) | plugins together (API 2): what the built-in Radio plays, from its `radio.track` event and its exports; `requires` in the manifest |
| [`steering`](steering) | holding the wheel and driving the pedals (`input.steering`, `input.pedals`), and how the player takes over |

For bigger plugins see [`plugins/`](../plugins).
