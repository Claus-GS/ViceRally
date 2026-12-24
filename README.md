# ViceRally

Rally stages, time attack and a championship on the dirt roads GTA VI already has: a ViceHook Lua mod that runs
beside [Vice Shift](https://github.com/Claus-GS/ViceShift) and
[Vice Wheelie](https://github.com/Claus-GS/ViceWheelie) and leaves the driving, the gears and the cameras to them.

- **Eight stages come with it**: the tracks of the game's own Animal Crackers off-road races. Wetlands Circuit and
  Landfill (Big Pine), Red Canyon Run and Farm Tour (Grayson), Golf Tour and Log Jam (Ranchers), Strip Mine and
  Mountainside (Redshaw's). Their lines, widths and names are read from the game's own files (NOTICE.md says how).
  They are not made up. 0.3.0 was driven on them on December 24.
- **The menu**: Stage, Championship or Time attack, then which one, then Conditions, then Start.
- **Stage**: one run against eleven generated rival times. **Time attack**: best times per stage, direction and
  car, with split times and a running gap to your best.
- **Rally and championship**: stages in order against the rivals, a service, a power stage, points, a season
  table. No other cars on the road.
- **Record your own**: drive any road once and the mod makes a stage of it, corners and all.
- **Pace notes**: the numbered system (1 slowest to 6 fastest), drafted from the stage's line, editable in the
  stage file, shown on a strip and read out by a co-driver's voice you can make on your own PC. Called when the
  car needs them: earlier for a corner it has to brake for. After each note the distance to the next, "6 right
  200".
- **Finding the way**: the next two checkpoints on the minimap, the race's own.
- **Weather**: the game's own eleven kinds, per stage, with a forecast for rallies. Given back after the stage.
- **No physics changes** and nothing in the world: no forces, speed limits, cameras, spawned things or 3D drawing.
- **Cost**: nothing but a look at the pad each frame when no stage is on; a few microseconds a frame in a stage
  (measured offline; the budget is 50). The menu's **Performance check** measures it in the game: the frame rate
  with the mod working and with it doing nothing, turn about on the same drive.

**State: 0.3.0 and 0.4.0 were driven in the game on December 24. 0.4.0 brought the notes' timing, the distance
after each note, the minimap dots and arrow boards; 0.4.1 took the arrow boards and the junction calls out again.
0.5.0 added the performance check, repairs the car at every start of a stage (and never when it is put back on the
road), and keeps the game's phone away when R1 and D-pad up open the menu. 0.6.0 brings the junction calls back
(not the arrow boards) and fills the pace notes out to what a real co-driver calls, as far as the game's track
files can show it: plus and minus, distances in tens, small jumps, jumps and big jumps, narrows, bad camber,
cautions in three strengths, the finish. 0.6.1 draws the cards of those notes so that nothing lies on a number.
0.5.0, 0.6.0 and 0.6.1 have passed their offline tests and have not been seen in the game.**

The player's guide, with install, the stages, a first-drive checklist, the notes' words and the settings, is
[mod/README.md](mod/README.md). How the mod is put together is in [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md).

## Build and test

Needs `lua5.4`, `zip`, and `luacheck` unless `--no-lint`.

```sh
scripts/build.sh            # lint, test, make dist/ViceRally-<version>.zip
scripts/build.sh --no-lint
lua5.4 tools/test.lua                          # every test
lua5.4 tools/test.lua tests/test_4_attack.lua  # one file
lua5.4 tools/make-voice-script.lua             # after the notes' words change: writes mod/make-voice.ps1 again
lua5.4 tools/make-premade.lua                  # after the note drafting changes: writes mod/stage-ac-*.lua again
```

The tests run the whole mod in ViceHook's stand-in for the game (`tools/fake-game.lua`), on made-up test roads and,
in `tests/test_9_premade.lua`, on the eight stages that come with it. The build stops when `mod/stage-ac-*.lua` or
`mod/make-voice.ps1` is not what its maker writes.

| Folder | What is in it |
| --- | --- |
| `mod/` | the mod, as it goes into `mods\scripts\vice-rally` |
| `tests/` | the offline tests; `tests/support/world.lua` builds test roads and drives a car along them |
| `tools/` | ViceHook's offline test tools (see NOTICE.md), the voice script's maker, and the stages' maker with the lines it reads (`tools/premade/tracks.tsv`, written from the game's track files by `tools/premade/from-trackdata.py`) |
| `scripts/build.sh` | lint, test and package |
| `docs/` | how it works |

MIT (`LICENSE`). ViceRally is a fan-made mod, not made by, endorsed by or affiliated with Rockstar Games or Take-Two
Interactive.
