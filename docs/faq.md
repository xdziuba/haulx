# Questions

## Is Haulx free?

Yes. Haulx and the plugins that come with it are free to download and use.

## Is it safe?

Haulx uses only SCS Software's official SDK for plugins: it reads telemetry and drives the controls
through it, and does not read or change the game's memory. Download it only from the
[GitHub releases](https://github.com/xdziuba/haulx/releases), which list a checksum for every file.

Plugins from other people are scripts. Before one starts, Haulx shows what it asks to do. A plugin
without permissions can only draw on screen and read telemetry.

## Does it work on TruckersMP?

Yes. The TruckersMP client loads Haulx as one of its plugins, so Navigation shows the players
around you on its map, and Autopilot slows down and stops for players on its lane ahead (see
[Autopilot on TruckersMP](autopilot.md#on-truckersmp)). Check TruckersMP's rules before you use
driving aids there.

## Does it work with my DLCs?

Yes. Navigation and Autopilot read the maps of every map DLC you own.

## Does it work with ProMods and other map mods?

Not yet. Navigation reads SCS Software's maps only. Support for map mods is planned.

## Does it slow the game down?

Hardly. Haulx draws its widgets with the game's own frame, and Autopilot reads lanes from the map
files rather than watching the screen. *Settings › Developer mode* shows what each plugin costs per
frame.

## Is it open source?

The documentation, examples, the source of the built-in plugins, the themes and the type
definitions are open source under the MIT licence, in the
[haulx repository](https://github.com/xdziuba/haulx). The Haulx program itself is free to use but
not open source.

## Can I write my own plugin?

Yes, in an evening. A plugin is a folder with a manifest and a Luau script, reloaded as you save.
Start with [Your first plugin](plugins/getting-started.md).

## Is it made by SCS Software?

No. Haulx is not made by, affiliated with or endorsed by SCS Software or TruckersMP.
