# Troubleshooting

Start with the symptom closest to yours. If none fits, [report a problem](#reporting-a-problem).

## The game never mentions SDK plugins, and Insert does nothing

The game did not find `haulx.dll`.

- Run the installer again and check that it names your game.
- You need the 64-bit Windows version of the game. On Linux, run it through Proton, not the native
  Linux version.
- Installed by hand? The file goes in `<game folder>/bin/win_x64/plugins/`, not in `bin/win_x64/`.

## The game mentions SDK plugins, but Insert does nothing

- Check that the game runs on **DirectX 11**, not OpenGL. In Steam, start it with the DirectX 11
  option, or add `-dx11` to its launch options.
- You may have changed the menu key. It is `menu_key` in `haulx.toml`: see
  [Files and folders](files.md).
- Look in `logs/haulx.log` for an error near the end.

## A plugin shows "Stopped by an error"

Its page under Plugins shows the error, and so does the [Console](console.md). **Try again**
starts it once more. If it keeps stopping, turn it off and tell its author, with the error.

## Navigation says it is loading the map

At each game start Haulx reads the map from the game's files. That takes a few seconds, longer on
a slow disk. If it stays that way, look in the Console for an error about the map.

## Navigation has no route, or a strange one

- *Off the road network*: you are in a yard, a parking lot or off the road. Drive onto a road.
- *No route*: the destination cannot be reached by road with your settings. Allow ferries in
  Navigation's settings, or check that you own the DLC the destination is in.
- You play with a map mod such as ProMods: map mods are not read yet.

## I still see the game's own route panel

Navigation hides it **from the next game start**, because the game reads its panel before plugins
load. Restart the game once.

## Autopilot says "No lane here"

It cannot find a lane under the truck: you are off the road network, or on a road the map files do
not describe as lanes (some yards and ferries). Steer onto the road and press its key again.

## Radio: a station will not play

Some stations are down or send a format Haulx cannot decode. A notification says why. Pick
another station.

## Radio: YouTube songs will not play

- yt-dlp needs updating now and then, as YouTube changes. Haulx fetches a newer release by itself
  when a song fails; try the song again in a minute.
- Check that the plugin has its permissions: Radio's page, **About**.

## The game got slower

Turn on *Settings › Developer mode*: the Plugins page then shows how long each plugin takes per
frame. Turn off the heaviest, and tell its author.

## Reporting a problem

Open an [issue on GitHub](https://github.com/xdziuba/haulx/issues) and attach
`Documents/<game>/haulx/logs/haulx.log`. Say:

- which game, and which version of it;
- which version of Haulx (*Settings*, at the bottom);
- Windows or Linux, and your graphics card;
- what you did, what you expected, and what happened.

> [!TIP]
> `haulx.prev.log` next to it is the log of the game session before. Attach it if the problem was
> then.

For a security problem, do not open an issue: see
[SECURITY.md](https://github.com/xdziuba/haulx/blob/main/SECURITY.md).
