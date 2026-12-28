# Settings

Haulx's own settings are on the **Settings** page of the menu. Each plugin's settings are on its
page under Plugins.

## Look

- **Theme**: Asphalt, Night route, Motorway or Daylight, and any you made yourself. See
  [Themes](themes.md).
- **Darken the game behind the menu** and **Blur the game behind the menu**: how much of the
  game you see while the menu is open.
- **Plugins may use their own colors**: off keeps every plugin window in your theme.
  Navigation keeps its day and night map either way.

## Menu

- **Open and close the menu**: click it, then press the key you want. Insert by default.
- **Show the hint when the game starts**: the short reminder of the menu key.

> [!TIP]
> Pick a key the game does not use. The game still sees the key you press.

## Updates

**Look for updates when the game starts** checks GitHub once a day. Nothing is installed until
you say so. Next to it, **Check now** looks straight away. See [Update and uninstall](updating.md).

## Developer

**Developer mode** shows test and example plugins, the Telemetry page, Reload, and on each
plugin's About tab what it costs per frame and what it holds. Leave it off unless you write plugins.

**Open data folder** opens `Documents/<game>/haulx`, where your plugins, settings and logs are.
See [Files and folders](files.md).

## In the settings file

Everything here is saved in `haulx.toml` in the data folder. You can edit it with the game
closed; the menu key, for example, is `menu_key = "Insert"`.
