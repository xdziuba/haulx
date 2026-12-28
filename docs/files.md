# Files and folders

Everything Haulx keeps is in `Documents/<game>/haulx/`, where `<game>` is `Euro Truck Simulator 2`
or `American Truck Simulator`. *Settings › Open data folder* opens it.

> [!NOTE]
> On Linux the game's Documents are inside its Proton prefix:
> `~/.local/share/Steam/steamapps/compatdata/227300/pfx/drive_c/users/steamuser/Documents/`.
> For ATS, `270880` instead of `227300`.

| Path | What is in it |
|---|---|
| `haulx.toml` | Haulx's settings, and which plugins are on |
| `plugins/` | the plugins, one folder each |
| `data/<plugin>/settings.toml` | a plugin's settings |
| `data/<plugin>/storage.toml` | what a plugin remembers between sessions |
| `themes/` | your own themes |
| `tools/` | programs Haulx fetched for you, such as yt-dlp |
| `logs/haulx.log` | what Haulx did this session, and errors |
| `logs/haulx.prev.log` | the session before |

In the game's folder there is one more file: `bin/win_x64/plugins/haulx.dll`, Haulx itself.

> [!TIP]
> To start over with a plugin, close the game and delete its folder under `data/`. Its settings go
> back to their defaults.
