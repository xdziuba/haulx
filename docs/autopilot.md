# Autopilot

> [!WARNING]
> Autopilot is a **beta**. Use it at your own risk. It can miss a turn, a sign or a vehicle, and
> it does not see other players. Keep your hands near the wheel and watch the road: turning the
> wheel takes control back at once.

Autopilot keeps the truck in the middle of its lane, changes lanes and takes turns along
[Navigation](navigation.md)'s route, sets the game's cruise control for the speed limit, and slows
down for corners. At the end of the route it stops and sets the parking brake.

It reads the lanes from the game's own map files. It does not watch the screen and runs no AI
model, so it costs your PC next to nothing and works the same on any computer that runs the game.

## Turn it on and off

Press **Num5** (the 5 on the number pad) while driving on a road. Press it again to turn it off.
You can pick another key in its settings.

**Turn the wheel and it lets go.** The steering is yours from that moment, and Autopilot shows
*Steering is yours*. Let go of the wheel and press Num5 to give it back.

Autopilot asks to **steer your truck**, to **use the throttle and brake** (only for slow corners
and to stop at the destination) and to **press truck controls** (the cruise control and the
indicators).

## What it shows

A small bar at the top of the screen says what Autopilot is doing:

| It says | Meaning |
|---|---|
| **Autopilot** · 80 km/h limit | driving, cruise control at the limit |
| **Autopilot** · 47 km/h for the bend | slowing for a corner ahead |
| **Changing lane** · Right, signalling | the indicator on before it moves over |
| **Changing lane** · Left, waiting for (name) | on TruckersMP: a player is in the lane beside |
| **Changing lane** · Right, for the route | moving over for a turn or an exit |
| **Autopilot** · 30 m behind (name) | on TruckersMP: following a player on its lane |
| **Autopilot** · Holding, standing still | stopped in traffic or at lights; it carries on when you move off |
| **Steering is yours** | you turned the wheel; it let go |
| **Let go of the wheel**, then try again | you were still steering when you pressed the key |
| **No lane here**, steer yourself | off the road network: a yard, a parking lot, a ferry |
| **Arrived** · parking brake on | it stopped at the end of the route |

Turn **Show its status while driving** off to hide the bar.

## Speed

With **Drive the game's cruise control** on, Autopilot turns the game's cruise control on with it
and sets it for the speed limit, plus or minus **Over the limit by**, and never above **Never
faster than**. Before a corner it lowers the speed so the truck takes it calmly, then speeds up
again. In the rain (wipers on) it takes corners slower.

Below 30 km/h, where the game's cruise control does not work, Autopilot uses the throttle itself.

> [!TIP]
> Turn on **adaptive cruise control** in the game's own settings. Then the game keeps the distance
> to the vehicle ahead, and Autopilot's speeds are the most it will drive.

## Turns and lanes

Autopilot follows Navigation's route. Where the route turns off, it moves into a lane that goes
that way in good time and takes the turn. Before it moves over, the indicator is on for two
seconds. Without a route it stays on the road it is on and goes straight where it can.

On TruckersMP it also waits until the lane beside is clear of players, from beside the trailer
to just ahead of the cab, and further back for one coming up faster. If one comes alongside
before the truck is halfway over, it goes back into its lane.

> [!CAUTION]
> In single player it does not see the game's traffic beside you. Check your mirrors, and take
> the wheel if a lane change is not safe.

## Settings

| Setting | |
|---|---|
| Turn on and off | the key, Num5 by default |
| Strength | how firmly it steers: lower if the truck weaves, higher if it cuts corners |
| Look ahead | how far ahead it aims, in seconds: longer is smoother, shorter is tighter |
| Drive the game's cruise control | on with Autopilot, off after it |
| Over the limit by | -20 to +20 km/h |
| Never faster than | 30 to 130 km/h, 90 by default |
| Corners | Gentle, Normal or Brisk; always a little slower in the rain |
| Indicators for lane changes and turns | on by default |
| Stop at the destination | stops, sets the parking brake and lets go |
| Show its status while driving | the bar at the top |

## On TruckersMP

Autopilot runs on TruckersMP too. It sees the players the TruckersMP client shows around you: it
slows down for one on its lane ahead, keeps about two and a half seconds behind, and stops about
10 m behind one that stops. When they drive off, you drive off, and it takes over again. The top
bar says whom it is following.

It does not steer around players or overtake them, and it sees only those the client has
loaded around you. Stay ready to brake. TruckersMP's rules may not allow driving aids, so read them
before you use it there.

The TruckersMP client loads Haulx as one of its plugins. If it asks, allow Haulx.
