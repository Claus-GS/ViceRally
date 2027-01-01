# ViceRally

Rally stages for GTA VI story mode. You wait for the lights, floor it when they go green, and shift your own gears down a
dirt road while a co-driver reads you the corners. The gears, the drift camera and the in-car view are built in, so this
is the only mod you need for it.

- **Eight stages** on the tracks of the game's own Animal Crackers off-road races, both ways
- **Pace notes on the screen and spoken**, with a real recorded co-driver's voice
- **A championship** with four rallies and points, or **time attack** against your own best
- **Record your own stages**: drive any road once and it becomes one
- **Pick the time of day, the weather and the road**, and drive it in a car or on a bike

> [!TIP]
> **Want everything in one mod?** [ViceUnleashed](https://github.com/Claus-GS/ViceUnleashed) has this built in, together with my
> other Vice mods. If it is installed, ViceRally does nothing and says so, so pick one of the two.

<p align="center"><img src="docs/media/go.jpg" width="49%" alt="The lights are green on a dirt road, GO"> <img src="docs/media/jump.jpg" width="49%" alt="A car in the air over a crest, the next corners at the top"></p>
<p align="center"><img src="docs/media/night.jpg" width="49%" alt="A night stage over a bridge"> <img src="docs/media/driver-seat.jpg" width="49%" alt="The same night from the driver's seat"></p>
<p align="center"><em>Recorded with ViceUnleashed, which has the same rally.</em></p>

<p align="center"><b><a href="https://libertycity.net/files/file251904.html">Download ViceRally on LibertyCity</a></b>, where the videos play with sound.</p>

## Versions

| Version | What's new |
|---|---|
| [1.1.0](CHANGELOG.md) | Smooth switching between views, cameras that keep out of walls and fit what you drive, cameras on bikes, a simpler menu |
| [1.0.1](CHANGELOG.md) | The name is one word now, nothing else |
| [1.0.0](CHANGELOG.md) | A mod of its own with everything built in: gears, cameras, a recorded co-driver's voice, time of day, weather and road |
| [0.6.1](CHANGELOG.md) | The old scripts-only ViceRally |

I've driven these stages in ViceUnleashed. In this version by itself I've only driven the start of one so far, so tell me how a full
championship runs for you. The full history is in [CHANGELOG.md](CHANGELOG.md).

**Coming from 0.6.1 or older?** Install over it. This one has a plugin too, `ViceRally.asi`, so copy both parts. Stages you
recorded are the `stage-custom-*.lua` files in the mod's folder: keep a copy of them.

## Help wanted: test it, improve it

**Testers and contributors are very welcome.**

- **Test it** and say what feels wrong or breaks: [open an issue](../../issues/new/choose) with the stage and the car, your runner and pad,
  and the `ViceRally` lines from `ViceHook.log`. A short clip says the most.
- **Check the pace notes**: say where a call is wrong, missing, too early or too late, and roughly how far into the stage.
- **Improve it**: pull requests of any size are welcome: fixes, tuning, features, docs. [CONTRIBUTING.md](CONTRIBUTING.md) says
  how to build it and run the tests without the game.

## Requirements

- GTA VI (PC build 1.0.2.1) under a runner that ViceHook supports: VODKA, larp, VIctory or darner.
- [ViceHook](https://github.com/0x000NULL/vicehook/releases) **0.24.0 or newer**, with `ViceLua.asi` or ViceMenu.
- **SDL3, if you play with a PlayStation controller under VODKA. This is required.**
  1. In VODKA's launcher, install **SDL3** under *System > Runtimes*.
  2. Set *Controls > Controller > PlayStation controller input* to **SDL**.
  3. Start the game again.

  Without it the mod can't keep your shift buttons from the game, and every shift with Circle or Square also does what that
  button normally does.

## Install

Close the game first. With ViceHook's installer:

```
install.bat -Mod path\to\ViceRally-1.1.0.zip
```

By hand: copy `asi\ViceRally.asi` into the mods folder (the one with `ViceHook.dll`) and the `scripts\vice-rally` folder into that
mods folder's `scripts` folder. `install.bat -RemoveMod vice-rally` takes it out again.

An update keeps what you set in the menu. `config.lua` is replaced, so copy any edits you made to it first.

## Controls

| Pad | Keyboard | |
|---|---|---|
| R1 + D-pad up, held half a second | Delete | The menu |
| Circle / Square | Page Up / Page Down | Shift up / down |
| Left stick round half a circle | `key_ignition` | Turn the key (cars) |
| Standing, pedals out: left stick round a full circle | `key_ignition` | Switch the engine off |
| R1 held, then L1 | `key_toggle` | Automatic or manual |
| L1, held (when it is on) | `key_clutch` | Clutch |
| Standing in first: brake + throttle held, then the brake let go | the same | Launch control |
| R1 held, then R3 | `key_view` | Next camera. Cars: the game's own, drift, driver's seat, hood, bumper. Bikes and boats have their own |
| R3 held, right stick | | Look behind, back as you let go; turn the view all the way round (drift camera) |
| L1, with the clutch off | | Take a weapon out. The right stick aims |
| L1 + D-pad down / up, held | | Set a spawn point / go back to it |
| **In a stage:** R1 + L3, held half a second | the menu | Back on the road (+10 s); in time attack, start again; in a recording, save it |

The keys in `this type` have none until you give them one. Every button and key can be changed in the menu, under
**Options > Buttons**, or in `config.lua`.

## Driving a stage

Open the menu, go to **Rally**, pick how you want to drive, then what, then **Start**. You are put on the start line.

1. Start the engine: turn the key. The start lights wait for it.
2. Moving before **GO** costs 10 seconds.
3. The clock is at the top left, the corners ahead at the top centre, the next two checkpoints on the minimap.

While a stage runs only the driving works. The spawn point, automatic/manual and the other Vice mods' menus wait until it is
over. The camera can be changed, and the menu button opens one short page: back on the road, start again, leave.

To record a stage, stop on its start line, pick a slot under **Record your own stage**, drive the road once, then press
R1 + L3. How to change a stage's notes and splits is in
[RALLY.md](docs/RALLY.md).

| Stage | Group | Length | What it is |
|---|---|---|---|
| Wetlands Circuit | Big Pine | 7.3 km | two laps |
| Landfill | Big Pine | 5.6 km | from one place to another |
| Red Canyon Run | Grayson | 5.2 km | from one place to another |
| Farm Tour | Grayson | 5.7 km | one lap |
| Golf Tour | Ranchers | 6.2 km | from one place to another |
| Log Jam | Ranchers | 5.2 km | from one place to another, 130 m downhill |
| Strip Mine | Redshaw's | 4.6 km | one lap |
| Mountainside | Redshaw's | 3.7 km | from one place to another, 300 m uphill |

## The pace notes

A note is a number and a direction, then the way to the next note.

| You see or hear | It means |
|---|---|
| **1** to **6** | How fast the corner is: 1 the slowest, 6 the fastest. **Hairpin** and **square** are slower still, **flat** is faster |
| **plus**, **minus** | The faster or the slower end of that number |
| **into**, **and**, **200** | The next note follows at once, very soon, or 200 metres after this one ends |
| **tightens 3**, **opens**, **long**, **short** | What the corner does |
| **crest**, **small jump**, **jump**, **big jump**, **dip** | What the road does under a quick car |
| **junction, keep left** | The track splits: stay left |
| **narrows**, **bad camber** | The track closes in; the corner falls away to the outside |
| **caution**, **double**, **triple** | How much to respect what comes |

## With my other mods

You can run ViceRally next to the other Vice mods, in any mix. They work out between them who does what:

- **[ViceShift](https://github.com/Claus-GS/ViceShift)**: it does the gears, the key and the cameras, also in a stage. Use 1.9.0 or newer.
- **[ViceManual](https://github.com/Claus-GS/ViceManual)**: you don't need it. ViceRally has the same gears, so ViceManual rests.
- **[ViceDriftCam](https://github.com/Claus-GS/ViceDriftCam)**: it has the cameras, and ViceRally's own rest.
- **[ViceWheelie](https://github.com/Claus-GS/ViceWheelie)**: the start lights wait for the kick.
- **[ViceDrag](https://github.com/Claus-GS/ViceDrag)**: ViceRally shows its wheelie camera, and there are no launch wheelies in a stage.
- **[ViceUnleashed](https://github.com/Claus-GS/ViceUnleashed)** has everything in one mod. With it installed, ViceRally does nothing and says so.

Only one of their menus is open at a time. If ViceDriftCam's menu is open, close it before you open another.

## Known limits

- **Story mode only**, and the cameras need game build 1.0.2.1.
- **No cars to race.** The rivals are times.
- **The notes don't know the surface** or what stands beside the road, unless you add it.
- **The cameras keep out of walls with ViceHook 0.32 or newer.** Lamp posts, signs and people pass through the picture on
  purpose.

## If something's off

| You see | It means |
|---|---|
| *ViceRally.asi missing* | `ViceRally.asi` isn't next to `ViceHook.dll`, or the game wasn't restarted since it was copied in. |
| *ViceRally.asi is old: update it* | Copy in the plugin from the same zip as the scripts. |
| A car is taken for a bike, or the other way round | Put its name from `ViceHook.log` under `car_models` or `bike_models` in `config.lua`. |
| The menu's key does nothing | Another window has the keyboard: click into the game. |

If you report a problem, please add the `ViceRally` lines from `ViceHook.log`, your runner, and the car or bike.

## Building from source

On Linux, WSL or MSYS2, with Lua 5.4, luacheck, g++, MinGW-w64 and zip, `scripts/build.sh` lints, tests, builds
`ViceRally.asi` and writes `dist/ViceRally-1.1.0.zip`.

More on how it works inside: [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md). GitHub Actions runs the same build on every push
and pull request, and its Release workflow (Actions tab) publishes the zip.

## Credits and licence

Made by Claus. Built on [ViceHook](https://github.com/0x000NULL/vicehook) by Ethan Aldrich. MIT, see [LICENSE](LICENSE); third-party
material is listed in [NOTICE.md](NOTICE.md). ViceRally is a fan-made mod, not made by, endorsed by or affiliated with Rockstar Games or
Take-Two Interactive.
