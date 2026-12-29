# Navigation

Navigation works out its own route, from the game's own map files, and shows it bottom right while
you drive: the next turn and the lanes to be in, a tilted map of the roads around you with your
route, your speed and the limit, and when you will arrive.

It reads the maps of every DLC you own. It asks to **hide parts of the game's HUD** (to take the
place of the game's route panel) and to **pick where Haulx's navigation takes you** (to drive to a
place you pick).

## Where it takes you

- **A job**: take a job and the route goes to its destination.
- **A place you pick**: open Navigation's window from the dock. Drag the world map to move it,
  scroll to zoom, and **right-click** a place to drive there. Or search for a city or a company in
  the search field.
- **Fuel or parking**: the Fuel and Parking buttons on the map, or `go fuel` and `go parking` in
  the [Console](console.md), take you to the nearest one by road.
- **Stops on the way**: `via <city or company>` in the Console adds a stop. The route goes through
  each stop in turn, and a stop is ticked off as you reach it.

A place you pick takes the place of the job's destination until you get there. `stop` in the
Console goes back to the job's.

> [!TIP]
> With **Fuel station when the tank runs low** on, Navigation sends you to the nearest fuel
> station when less than 80 km of fuel is left. **Parking before you need to sleep** does the same
> with less than 1 h 30 min to go. When you have filled up or slept, the route goes back to your
> job.

## The widget

From the top:

1. **The next turn**: its distance, what to do, and the lanes to be in where some lanes do not go
   your way. Under it, the turn after.
2. **The map**: the roads around you, heading up, with your route, the way you drove faded, your
   speed on the left and the limit on the right. The clock shows the game's time.
3. **Arrival**: when you will arrive, the time and distance left, and where to.
4. **The job**: the cargo, its mass, the pay, the time left, and the damage.

The colours follow the time of day in the game: light by day, dark at night.

## Replacing the game's panel

With **Replace the game's navigation panel** on (the default), Haulx turns off the game's own route
panel, job and damage info and messages, because Navigation shows them. The game reads that setting
as it starts, before plugins load, so the change shows **from the next game start**. Turn the
setting off, or turn Navigation off, and Haulx gives the panel back when you close the game.

## Settings

| Setting | |
|---|---|
| Layout | Full, or Compact: the next turn and the map only |
| Size | 50 to 150 % |
| Colors | Auto (time of day), Day or Night |
| Position | any corner of the screen |
| Map | 3D (tilted) or Flat |
| Map zoom | Near, Normal or Far |
| Show the job and damage | the job card under the map |
| Other players on the map | on TruckersMP, the players around you as dots on the map and the world map |
| Prefer | Fastest or Shortest route |
| Ferries and the Channel tunnel | allowed in routes, or not |
| Fuel station when the tank runs low | see above |
| Parking before you need to sleep | see above |
| Replace the game's navigation panel | see above |

## What it does not do yet

- **Map mods** such as ProMods are not read. Navigation knows SCS Software's maps and DLCs.
- At each game start it reads the map from the game's files, which takes a few seconds. Until then
  it says it is loading the map.
- Distances and times are as the game shows them, with the game's map scale.
