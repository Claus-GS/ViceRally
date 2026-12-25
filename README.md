# ViceRally

**Rally stages** with **pace notes**, **time attack** and a **championship** on the dirt roads of GTA VI story mode
on PC, as a [ViceHook](https://github.com/0x000NULL/vicehook) mod.

> [!IMPORTANT]
> **ViceRally is now part of [ViceUnleashed](https://github.com/Claus-GS/ViceUnleashed)**, with manual gears and an
> ignition key for cars, wheelies and a kickstart for bikes, and a camera for helicopters and planes, all in one mod with
> one menu. Get [ViceUnleashed](https://github.com/Claus-GS/ViceUnleashed/releases/latest) instead, and if you have
> ViceRally, take it out before you install it (`scripts\vice-rally` in the mods folder): with both you would have two rally
> menus and two clocks.

<!-- The video and pictures from the game go here, as on Vice Shift's and Vice Wheelie's pages: files in docs/media/.
<p align="center">
  <img src="docs/media/stage.webp" width="800"
       alt="Gameplay: ...">
</p>
<p align="center">
  <em>...</em>
</p>
-->

<p align="center">
  <b><a href="https://github.com/Claus-GS/ViceUnleashed/releases/latest">Download ViceUnleashed</a></b>,
  which has these rally stages built in.
</p>

Pick a stage, stop on the line, wait for the lights and drive it against the clock while the pace notes call what
comes next. The eight stages follow the tracks of the game's own Animal Crackers off-road races, and you have them to
yourself. ViceRally changes nothing about how a car drives: it runs beside
[Vice Shift](https://github.com/Claus-GS/ViceShift) and [Vice Wheelie](https://github.com/Claus-GS/ViceWheelie) and
leaves the gears and the cameras to them.

- **Eight stages, ready to drive**, 3.7 to 7.3 km, each in both directions: Wetlands Circuit, Landfill, Red Canyon
  Run, Farm Tour, Golf Tour, Log Jam, Strip Mine and Mountainside.
- **Stage**: one run against eleven rival times. The rivals are generated times, not cars on the road.
- **Championship**: rallies of several stages with a service, a power stage and points, and a season table that is
  kept between sessions.
- **Time attack**: your best time for each stage, direction and car, with split times and a running gap to your best.
- **Pace notes as a co-driver writes them**: 1 is the slowest corner and 6 the fastest, with plus and minus, then the
  distance to the next note: "6 right 200". They also call crests, jumps, dips, junctions, narrows, bad camber and
  cautions.
- **Called when your car needs them**: earlier for a corner you have to brake for. You can read them, or make a
  co-driver's voice from one that Windows has.
- **The next two checkpoints on the minimap**, and no more than that.
- **Record your own stage**: drive any road once and the mod works out the corners, the splits and the notes.
- **The game's own weather**, eleven kinds, chosen per stage or as a forecast for a rally, and given back afterwards.
- **No physics changes** and nothing in the world: no forces, no speed limits, no cameras, no spawned things.
- In-game menu (Delete, or R1 + D-pad up held), kept between sessions, on buttons the popular mods leave free.
- About 9 microseconds a frame in a stage, measured offline. The menu's **Performance check** measures it in your
  game.

## Versions

| Version | Date | What's new |
|---|---|---|
| [0.6.1](CHANGELOG.md#061) | 24 December 2026 | The note cards redrawn: cautions clear of the number, a sign for each kind of jump, junctions point to the side to keep |
| [0.6.0](CHANGELOG.md#060) | 24 December 2026 | Fuller pace notes: junctions, plus and minus, distances in tens, jumps by size, narrows, bad camber, cautions in three strengths |
| [0.5.0](CHANGELOG.md#050) | 24 December 2026 | Performance check, the car repaired at every start, the phone stays away when the menu opens |
| [0.4.1](CHANGELOG.md#041) | 24 December 2026 | The arrow boards taken out |
| [0.4.0](CHANGELOG.md#040) | 24 December 2026 | Notes timed to the car, the distance after every note, checkpoints on the minimap |
| [0.3.0](CHANGELOG.md#030) | 24 December 2026 | The eight Animal Crackers stages |

**0.3.0 and 0.4.0 were driven in the game. 0.5.0, 0.6.0 and 0.6.1 have passed their offline tests and have not been
tried in the game yet.** The full history is in [CHANGELOG.md](CHANGELOG.md).

## Help wanted: test it, improve it

ViceRally is young, and it's built on a game whose insides are still being mapped. It needs more people driving it in
more cars and on more setups, and people making it better. **Testers and contributors are very welcome.**

- **Test it** and say what feels wrong or breaks: [open an issue](../../issues/new/choose) with the stage, the car,
  your runner and pad, and the `ViceRally` lines from `ViceHook.log`. A short clip says the most.
- **Check the pace notes**: say where a call is wrong, missing, too early or too late, with the stage and roughly how
  far in.
- **Add what the notes can't know**: no game file read so far says where there is water, mud, rocks or a corner you
  must not cut. The mod has the words, and the [guide](mod/README.md#changing-the-notes) says how to put them in a
  stage's file.
- **Run the Performance check** (in the menu) and send the result.
- **Improve it**: pull requests of any size are welcome: fixes, tuning, features, docs.
  [CONTRIBUTING.md](CONTRIBUTING.md) says how to build it and run the tests without the game.

## Requirements

- GTA VI (PC build 1.0.2.1) under a runner that ViceHook supports: VODKA, larp, VIctory or darner.
- [ViceHook](https://github.com/0x000NULL/vicehook/releases) **0.24.0 or newer** with its Lua runtime, `ViceLua.asi`
  (installed by ViceHook's `install.bat`).
- A controller or a keyboard.
- Nothing else. ViceRally is Lua only and has no plugin of its own. It needs neither Vice Shift nor Vice Wheelie, and
  is made to run beside both.

## Install

**Most people want [ViceUnleashed](https://github.com/Claus-GS/ViceUnleashed/releases/latest)**: the rally stages are built
in, and its page says how to install it. The steps below are for ViceRally on its own.

Close the game first.

**With ViceHook's installer** (recommended): take `ViceRally-<version>.zip` from [Releases](../../releases) if it is
there, or [build it](#building-from-source), then from a command prompt in ViceHook's folder:

```
install.bat -Mod path\to\ViceRally-0.6.1.zip
```

`install.bat -RemoveMod vice-rally` takes it out again. An update replaces `config.lua`, so copy any edits you made to
it first.

**By hand:** open the zip and copy the `scripts\vice-rally` folder into the `scripts` folder of your mods folder, the
one with `ViceHook.dll` in it (for VODKA, `mods` next to `vodka.exe`), so you end up with
`mods\scripts\vice-rally\main.lua`.

Stages you recorded are `stage-custom-*.lua` files in the mod's folder: keep those if you take the mod out.
ViceUnleashed can use them too. Settings, best times and championship points don't carry over to it.

Start the game. `ViceHook.log` in the mods folder should have a line that begins:

```
ViceRally: 0.6.1 is loaded: the menu opens
```

## Controls

| Pad | Keyboard | |
|---|---|---|
| R1 (Xbox: RB) held, then D-pad up, half a second | Delete | Menu |
| D-pad, Cross, Circle | Arrows, Enter, Backspace or Escape | In the menu: move, choose, go back |
| R1 + L3 held half a second, in Stage or a rally | from the menu | Back on the road, 10 seconds added |
| R1 + L3 held half a second, in time attack | from the menu | Start the stage again |
| R1 + L3 held half a second, in a recording | from the menu | Finish and save |

Every button and key can be changed in `config.lua`. The [guide](mod/README.md#its-key-and-buttons) lists the mods
they were checked against.

## Driving a stage

1. Open the menu and pick **Stage**, **Championship** or **Time attack**, then which one, then **Conditions**, then
   **Start**.
2. The car is put on the start line. In a rally you drive there yourself; the start is marked on the map. Stop and
   hold still.
3. The start lights come on one by one, then **GO**. Moving off early adds 10 seconds.
4. The notes come up at the top of the screen, up to three at a time, each with the way to the next one after it.
5. "Off route" means you left the road: come back where you left it, or at most 40 m further on. A shortcut doesn't
   count.
6. The clock stops as you cross the finish. The card shows your time, the splits and your place.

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

"6 right 200" is a fast right, then 200 metres to the next note. The calls are worked out from the stage's line and the
game's own track files. The [guide](mod/README.md#pace-notes) has the rule for each one, what the notes can't call, and
how to make the co-driver's voice.

## The menu

Delete opens it, or R1 and D-pad up held together for half a second. What you change there is kept.

- **Stage**, **Championship**, **Time attack**: pick what to drive, its **Conditions** (the weather) and **Start**.
- **Record your own stage**: stop on your start line, drive the road once, then hold R1 + L3.
- **Performance check**: the game's frame rate with ViceRally working and with it doing nothing, turn about on the
  same drive.
- **Settings**: what the display shows, its size and colours, the notes (on or off, how early, "6 right" or "right
  6"), the voice, the minimap dots, the start lights, the rivals and the repairs.
- **Help**.

## Settings file

`scripts\vice-rally\config.lua` holds the starting values, with a comment on each. It also has what the menu doesn't:
the buttons and keys, and where the clock, the notes and the menu sit. Save it while the game runs and the mod
reloads.

## How it works

Each stage is a line of points along the track. The mod follows the car along that line, times it between two frames so
that a time doesn't depend on your frame rate, and calls each note when the car's speed says it is due. The eight
stages' lines, widths, checkpoints and names are read from the game's own track files; [NOTICE.md](NOTICE.md) says how
and from which. ViceRally never starts, changes or reads the game's races while you play.

[docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md) has the details, for anyone building on it, and
[mod/README.md](mod/README.md) is the full player's guide.

## Known limits

- **Story mode only.**
- **0.5.0 and later haven't been tried in the game yet**, and the co-driver's voice script hasn't been run on Windows
  yet.
- **No cars to race.** The rivals are times.
- **The notes don't know the surface** or what stands beside the road: water, mud, rocks and corners you must not cut
  are not called unless you add them.
- **Four stages have no bad camber calls** (Wetlands Circuit, Landfill, Strip Mine and Mountainside), because their
  track files don't hold the heights of the edges.
- **Moving the car any other way ends the run**: a teleport, or Vice Shift's spawn point (L1 + D-pad up). In a stage,
  use R1 + L3.
- **Square, Triangle, the sticks, the triggers and L1 still reach the game** while the menu is open.

## If something's off

| You see | It means |
|---|---|
| *OFF THE ROUTE* on the track | Where a track opens out it can be wider than the stage's width. The stage picks you up again when you come back to the line. A larger `width` in the stage's file helps. |
| The run ended because the car was moved | Something other than driving moved it: often Vice Shift's spawn point. |
| The phone comes up with the menu | Press R1 clearly first, then D-pad up. If it stays up, send the `ViceRally` lines from `ViceHook.log`: there is one for each try. |
| The big numbers and letters don't show | Set `hud_outline = false` in `config.lua`. |
| Notes, but no voice | The voice has to be made once: see [the guide](mod/README.md#the-co-drivers-voice). |
| Notes too early or too late | *Notes called early* in Settings moves them all. |
| The mod stopped | `ViceHook.log` has the error. Save `config.lua` (or reload Lua mods) to start it again. |
| Delete does nothing | Another window has the keyboard: click into the game. Or set `key_menu` in `config.lua` to a free key. |

When reporting a problem, please include the `ViceRally` lines from `ViceHook.log`, your ViceHook version, your runner,
the stage and the car.

## Building from source

On Linux, WSL or MSYS2, with Lua 5.4, luacheck and zip:

```
scripts/build.sh
```

It checks the versions agree, lints, runs the offline tests (`lua5.4 tools/test.lua`, no game needed:
`tools/fake-game.lua` is ViceHook's stand-in game) and writes `dist/ViceRally-<version>.zip`. GitHub Actions runs the
same on every push and pull request; its Release workflow (run from the Actions tab, or for a pushed `v*` tag)
publishes the zip. [CONTRIBUTING.md](CONTRIBUTING.md) has more.

## Credits

Made by Claus. Built on [ViceHook](https://github.com/0x000NULL/vicehook) by Ethan Aldrich. The stages' lines were read
with [vicerpf](https://github.com/0x000NULL/vicerpf), with the help of the
[Florinida Research Library](https://github.com/ItsMK1/florinida-research-library).

## Licence

MIT, see [LICENSE](LICENSE). Third-party material in the repository is listed in [NOTICE.md](NOTICE.md).

ViceRally is a fan-made mod, not made by, endorsed by or affiliated with Rockstar Games or Take-Two Interactive.
