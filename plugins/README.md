# Built-in plugins

The source of the plugins that come with Haulx. Each release installs them, so you do not need
to copy them from here. They are also the biggest examples of the plugin API.

| Plugin | Uses |
|---|---|
| [`navigation`](navigation) | `haulx.nav` (routes, turns, lanes), the 3D map widget, drawing its own widget with `ui:canvas`, hiding the game's widgets, console commands |
| [`autopilot`](autopilot) | `haulx.nav.lane` and `haulx.nav.ahead` to follow the road, steering and buttons through `haulx.input`, notifications |
| [`radio`](radio) | `haulx.http` and `haulx.json` (radio-browser.info), streams through `haulx.audio`, hotkeys, saved favourites |
| [`discord_status`](discord_status) | `haulx.discord` (Discord status), telemetry's job, `haulx.world.here` for the place driven through, timers |
| [`truckersmp`](truckersmp) | a library (`library = true`): `exports` other plugins call, `haulx.http` with a cache and one request a second, `haulx.events.emit` when an answer arrives |

Changes are welcome: see [CONTRIBUTING.md](../CONTRIBUTING.md).
