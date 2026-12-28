# Console and commands

The **Console** page shows what Haulx and its plugins report as they run: plugins starting, a
route worked out, a song that failed, errors. Below it is a line where you type commands.

## Reading it

Each line has its kind, and the filters at the top show one kind at a time: **Info**, **Done**
(green: something finished), **Warnings** and **Errors**. Errors also go to `logs/haulx.log`, which is
what to send when you [report a problem](troubleshooting.md#reporting-a-problem).

## Haulx's commands

| Command | What it does |
|---|---|
| `help` | lists every command, Haulx's and the plugins' |
| `plugins` | the installed plugins, and whether each is on |
| `on <plugin>` | turns a plugin on (by its name or id) |
| `off <plugin>` | turns a plugin off |
| `reload` | reads all plugins again, and finds new plugin folders |
| `reload <plugin>` | reads one plugin again from its folder |
| `clear` | empties the console |
| `perf` | how long each running plugin takes per frame |
| `hud` | lets you drag the plugins' HUD widgets where you want them |
| `record` | records the drive for testing plugins; `record` again stops ([Testing](plugins/testing.md#a-drive-from-the-game)) |

## Plugins' commands

Plugins add their own. Navigation's:

| Command | What it does |
|---|---|
| `go <place>` | drives to a city or a company: `go Berlin`, `go Tradeaux Lyon` |
| `go fuel`, `go parking` | drives to the nearest fuel station or parking, by road |
| `via <place>` | adds a stop on the way to your route |
| `stop` | ends the route you picked and its stops; back to the job's |

> [!TIP]
> `help` always lists what your plugins add, with a line on each.
