# The Haulx menu

Press **Insert** while you play. The game dims and blurs behind the menu, and everything Haulx
and its plugins offer is here. Press Insert again to go back to driving.

## Plugins

The **Plugins** page lists what is installed, with a switch for each and a search field at the
top. Click a plugin to open its page:

- **Settings**: everything you can change, grouped by topic. Haulx saves each change at once.
- **About**: what the plugin does, its version and author, and the permissions it has, with
  **Take back permissions**.

A box at the top of both tabs shows a warning the author wants you to read first, such as
Autopilot's beta note.

## Get plugins

**Get plugins** lists plugins other people made. Each one is looked at before it is listed. Click
**Install** and it lands in your plugins folder, turned off; turn it on in **Plugins**, where it
asks for its permissions like any other. When a new version is listed, the button says
**Update to** and its version. Your settings and what the plugin saved are kept.

A plugin you put in your plugins folder yourself is never replaced by one from the list, even with
the same name.

### Permissions

A plugin can draw on screen and read the game's telemetry without asking. Anything else needs
your permission, and Haulx asks before the plugin starts:

| Haulx asks to… | Used for |
|---|---|
| Connect to the internet | web pages, radio streams, servers |
| Play sounds | sounds and music |
| Play songs from YouTube | YouTube songs, through the free yt-dlp program |
| Steer your truck | turning the wheel |
| Use the throttle and brake | pressing the pedals |
| Press truck controls | indicators, lights, cruise control and other buttons |
| Read game files | the game's own files, such as its map and icons |
| Hide parts of the game's HUD | widgets the plugin replaces, from the next game start |
| Pick where Haulx's navigation takes you | setting Navigation's destination |

The author says why the plugin needs each one, and Haulx shows that too. If a new version asks
for more, Haulx asks you again before it runs.

> [!TIP]
> You always win against a plugin: turn the wheel or press a pedal and its hold on the controls
> ends at once.

### When a plugin stops

If a plugin's code fails, only that plugin stops. Its row says **Stopped by an error**, its page
shows the error, and **Try again** starts it once more. The game and the other plugins go on.

## Windows and the dock

Plugins that have a window (Navigation's world map, Radio) open it in the menu, with Haulx's
title bar. Drag a window by its title, and click it to bring it to the front. The **–** in the
title bar puts it away.

The **dock** along the bottom of the menu has a tile for each plugin with a window:

- click a tile to open its window, or bring it back;
- right-click it for **Put away**, the plugin's settings, and **Turn the plugin off**;
- a number on a tile counts the plugin's notifications.

## Notifications

Plugins tell you things with cards at the top left of the screen: a song that cannot play, a
friend joining your radio room, a new Haulx version. A card goes away by itself after a few
seconds, or when you click one of its buttons. The newest three show at a time.

## Developer views

With *Settings › Developer mode* on, the menu also shows **Telemetry** (what the game reports,
live), test plugins, and a Reload button. A plugin's **About** tab also shows how long it takes
per frame, its memory, its timers and tasks, the events it listens to, what it offers other plugins
and what it keeps in storage.
