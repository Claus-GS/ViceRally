# How ViceRally works

For whoever changes the mod next. The player's guide is `mod/README.md`.

## The rules it is built to

1. **Nothing about the driving changes.** The mod calls no native that applies a force, limits speed or touches a
   camera, spawns nothing and draws nothing in the world. Outside a stage's start and reset it only reads the car.
   The natives that write are: placing the car on a start line or back on the road (`SET_ENTITY_COORDS`,
   `SET_ENTITY_ROTATION`, `SET_ENTITY_VELOCITY`, `SET_ENTITY_ANGULAR_VELOCITY`, `FREEZE_ENTITY_POSITION` while the
   ground loads), a repair where the settings ask for one (`SET_VEHICLE_FIXED`, `SET_VEHICLE_ENGINE_HEALTH`), the
   weather (`SET_WEATHER_TYPE`, `CLEAR_WEATHER_TYPE_PERSIST`), and two for the game's phone and nothing else: its
   control switched off while R1 is held (`DISABLE_CONTROL_ACTION` with `INPUT_PHONE`), and the game's cancel
   pressed to put away a phone that came out with the menu (`SET_CONTROL_VALUE_NEXT_FRAME` with
   `INPUT_GAME_MENU_CANCEL`). No driving control is touched.
2. **No frame-rate cost.** Idle, the frame function looks at the pad and returns (with R1 down it also reads the
   speed and switches the phone's control off: up to six native calls in such a frame). In a stage a frame makes
   about two native calls and at most three layer draws. `tests/test_8_cost.lua` holds both to numbers, and the
   menu's performance check measures the frame rate itself in the game (below).
3. **Out of other mods' way.** Own buttons (R1 + D-pad up, R1 + L3, Delete: the README lists the mods and the
   layer they were checked against, and they are claimed with `vh.input_claim`), own screen places (top left, top
   centre), own event names (`vicerally:*`), own store. It listens to `viceshift:state` only to show on the Help page
   that Vice Shift is there, and says ViceMenu's `menu_opened` and `menu_closed` for its own menu, which is the one
   way Vice Shift 1.6.0 hears that a menu is open (below, "The menu's buttons").
4. **No invented places.** `courses.lua` holds names and slots. A stage has a line only once `stage-<id>.lua`
   exists: written by the recorder from a drive, or, for the eight that come with the mod, by
   `tools/make-premade.lua` from the game's own track files (below). The checkpoints come from the same files or
   from the stage's own line, never from a guess.

## The files

| File | Calls the game | What it does |
| --- | --- | --- |
| `geom.lua` | no | headings, resampling a line, curvature, slope |
| `stage.lua` | no | reads a stage file into a stage, follows the car along the line, places a car on it, writes a recording |
| `notes.lua` | no | the notes' words, drafting notes from a line, calling them, the reference time |
| `rally.lua` | no | rivals' times, points, the forecast, the clock's wording |
| `perf.lua` | no | the performance check's sums: the order of the turns, the result, its wording |
| `hud.lua` | draws | the clock, the note strip, the start lights, messages, the result card |
| `courses.lua` | no | the list of courses, rallies and the championship |
| `main.lua` | yes | everything that happens in time: states, the menu, timing, the recorder, weather, voice |

## A stage

`stage.prepare(raw, {reverse, order})` turns a file's table into what a run needs: the line as flat arrays `X`, `Y`,
`Z` with the distance `S` of every point, the finish distance, split points, prepared notes, the start position and
rotation. For a lap the line is closed and its first 40 m are added again after the finish, as the run-off. A
reversed stage is the same line turned round with the file's `reverse` part for notes, splits and reference.

**Following the line.** `stage.advance(st, c, px, py)` keeps a cursor: the segment the car is on. Each frame it
projects the car's position on that segment and its neighbours and moves forward only (so a car that reverses does
not unwind the stage). The car is "on" while it is within half the road's width plus 3 m. Off the road, every fourth
frame it looks for a segment within half the width from 50 m behind the cursor to 40 m ahead plus the metres driven
since leaving (1500 at most). That is what stops shortcuts: cutting a loop that saves more than 40 m of road never
finds the line again.

**Time.** `vh.game_time()` in whole milliseconds, which stops when the game is paused. The clock starts with the
GO light. Every split and the finish are interpolated between two frames by distance, so a time does not depend on
the frame rate. Every
100 m the time is kept as the run's trace; the gap on the clock is the difference to the best run's trace.

**Placing the car.** The game's yaw convention is not taken on trust. A recording stores how the car stood at the
start and at the end (`start_rot`, `end_rot`), and `stage.yaw_rule` works out from those and the line's direction
which unit, sign and offset the game's yaw has. The documented one (radians, 0 = north, counter-clockwise) is tried
first. The check that the car faces along the course before a start uses the line's direction vector, not a yaw.

## The stages that come with the mod

`tools/premade/tracks.tsv` holds the tracks of the game's eight Animal Crackers off-road races. The game keeps one
track file per race (`<layout>_trackdata`). A track file is a set of sections, each a row of cross-sections 5 m
apart: left edge, right edge, middle, width. One section is the main line. The others are ways round (they leave
the main line and join it again) or, at Red Canyon Run, the piece the grid stands on. Markers on a section give
the pole position, the checkpoints in order and the finish. `tools/premade/from-trackdata.py` reads those files
(as XML from vicerpf) and writes, per race, the race's way in driving order and the other sections:

- A race whose main line is closed and whose pole is on it is a lap: the main line turned so that it begins at the
  pole (Strip Mine, Farm Tour, Wetlands Circuit).
- Otherwise the way runs from the pole to the end of the main line (Landfill, Golf Tour, Log Jam, Mountainside).
- Red Canyon Run starts on its own piece, which joins the main line. Its main line is closed, so 40 m of it behind
  the finish are kept as the run-off, the last point cut on the file's own line.

`tools/make-premade.lua` turns each into a stage file through the recorder's own `stage.compose`, so a pre-made
stage is a recording like any other, with these additions:

- `width` is the track's own: the width that covers nine tenths of its cross-sections, between 14 and 40 m. The
  line is the track's middle, so half the width each side is the track.
- Wetlands Circuit is two laps of its lap laid end to end with 40 m of run-off, as a line from one place to
  another (the line following only looks near its cursor, so passing the same ground twice is no trouble).
- Three kinds of call that only the track file can give, added to the drafted notes by `withTrackCalls` (through
  `stage.compose`'s `more`), for each direction on the prepared stage itself:
  - **Junctions.** For each other way of the track that goes further from the stage's way than a car may be
    (half the stage's width and 3 m: `far`), each of its two ends is looked up on the stage's way (`passes`, every
    pass of a lap stage). Where the other way's first 20 m point along the driving direction it leaves ahead (a
    fork; pointing back it is a way in, and nothing is said). The note stands 15 m before the fork:
    `{d, "junction", "keepleft"}` when the other way goes off to the right. 44 calls on the eight stages, the same
    as 0.3.0 and 0.4.0 had (0.4.1 and 0.5.0 had none), held by `tests/test_10_guides.lua`.
  - **Narrows.** `trackPoints` gives the track's own point at each point of the stage's way. Where the width is
    6.5 m or less and at most 0.6 of the median width of the 100 m before, for 10 m or more, "narrows" is called:
    as a word of the corner it lies in, else as a note of its own. Not again within 100 m.
  - **Bad camber.** Only for a track whose file gives its edges heights of their own (more than a tenth of its
    points have a left edge higher or lower than the right: Red Canyon Run, Farm Tour, Golf Tour, Log Jam; the
    other four files have both edges at the middle's height). On a corner of 4 or slower: the inner edge above the
    outer one by a tenth of the width, with the middle between them, for 10 m or more.
  `tests/test_9_premade.lua` checks every narrows and bad camber call against `tracks.tsv`.
- No arrow board and nothing else beside the road (0.4.0 drew boards; 0.4.1 took them out for good).
- No `reference`: the game's files hold no time, so `stage.compose` estimates one from the corners.

Which track is which race is in NOTICE.md: the game's race script and text table say it. The grid cars in the
races' layouts stand along the first metres of each line with yaws that equal the line's direction, which is also
the evidence that the game's yaw is radians, 0 = north, counter-clockwise, as ViceHook documents.

`tests/test_9_premade.lua` checks that `mod/stage-ac-*.lua` are exactly what the maker writes, and drives each one
both ways.

## The menu

Pages are functions keyed by name (`page(name, title, parent, draw)`), drawn with `vh.ui.window`. A parent may be a
function, for pages reached from two places (the stage page from Stage and from Time attack, the weather page from a
stage and from a rally). The flow is `main` → `stages` or `attack` → `stage` → Start, and `main` → `champ` →
`event` → Start.

**Stage** is a rally of one stage that is never saved: `rallyStart(def, false, true)` makes `RALLY` with
`single = true`, which gives the rival times and the place, and `leaveStage` drops it.

The look of the window (tint, title, the tip line at the foot) is `hud.window`, which wraps `vh.ui.window`.

### The menu's buttons

The first drive in the game (0.1.0, Dec 23) showed four things, all in `main.lua` under "the menu's buttons":

- **A press counted on page after page.** `vh.ui.window` tells a press from a hold by what it saw of each button
  the frame before, per window title, and every page is a window of its own. So a button down as a page comes up
  is masked (`maskNow`, `IN.mask`): while the window runs, `vh.pad` and `vh.mouse` are swapped for functions that
  show it the pad and the mouse without the masked buttons, until each has been let go. If a ViceHook's windows
  don't read the pad through `vh.pad` (the mod counts the calls), a page changes once the buttons are up instead
  (`IN.later`).
- **Vice Shift shifted on Circle.** Its gearbox is `busy` while `S.viceMenu` is set, from ViceMenu's `menu_opened`
  and `menu_closed`. `tell(open)` sends those two with `{by = "vice-rally"}`, and `vicerally:menu`. ViceMenu's own
  are told apart by that field, so the mod doesn't say ViceMenu shut when only its own menu did; it says
  `menu_opened` again when ViceMenu shuts or a mod loads with its menu up; and it says `menu_closed` at unload,
  after an error, and at load if `vh.kept("menu")` says the menu was up.
- **The press that shut the menu.** `closeMenu` starts `IN.drain`: `vh.block_input` for the pad's menu buttons
  and the menu's keys every frame, and Vice Shift still told, until all are up and were up the frame before.
- **The phone.** `vh.block_input("pad")` hides the D-pad, A and B from the game, a frame late. `menuButtons` asks
  for it from the frame R1 goes down with the player standing (`IN.shield`), so the arrow that follows is not the
  game's; moving, from the frame the arrow is down as well, so a handbrake turn costs the game nothing. That left
  the arrow pressed with R1, which the game got for a frame, and the phone came up with the menu in the game.
  Since 0.5.0, with the game's own calls (all three are in ViceHook 0.24.0's native list, and ViceHook's own tests
  open the phone with `INPUT_PHONE` and put it away with `INPUT_GAME_MENU_CANCEL`):
  - `PHONE.keep`: while R1 is held and the menu is shut, `PAD::DISABLE_CONTROL_ACTION(pad, INPUT_PHONE, true)` on
    pads 0, 1 and 2 every frame (which pad the player is on depends on the layer);
  - `phoneWatch`: once the combo has opened the menu, `PED::IS_PED_RUNNING_MOBILE_PHONE_TASK` is asked every
    120 ms for 2.5 s. A phone that is out gets `PAD::SET_CONTROL_VALUE_NEXT_FRAME(pad, INPUT_GAME_MENU_CANCEL,
    1.0)` for three frames on each pad, up to five times, 0.9 s apart. Shutting the menu ends the asking. One
    line goes to the log: how the buttons went down (R1's lead in ms, or together; standing or the speed) and what
    the phone did. `vh.phone.is_open` is not used: its first call sets up ViceHook's screen hooks, half a second.
  Not known until it is driven: whether the game's phone honours the disabled control, and whether the phone task
  is what the game runs while the phone is out. The log line tells.

## Repairs

`repair(car)` is `VEHICLE::SET_VEHICLE_FIXED` and `VEHICLE::SET_VEHICLE_ENGINE_HEALTH` 1000, as Vice Shift's spawn
point does it. It is called from `beginStage` when `o.repair` is set, and nowhere else:

| Start | Repaired |
| --- | --- |
| Stage or time attack from the menu, started again (menu, R1 + L3 in time attack), run again, run the other way | yes, with `repair_start` |
| A rally's first stage | yes, with `repair_service` |
| A rally stage after a service | yes, with `repair_service` |
| A rally's other stages | no: the damage is carried |
| A rally stage started again (`rally_restarts`) | yes, with `repair_start` |
| Back on the road (`resetToRoad`: R1 + L3 in a rally or Stage, or the menu) | never |

`repair_restart`, the setting's name up to 0.4.1 (when only a stage started again was repaired), is still read from
`config.lua` and from the store.

## The performance check

`perf.lua` has the sums, `main.lua` the measuring (`PERF`, `perfTick`, `perfStep`, `perfSwitch`, `perfResume`,
`perfEnd`). It runs in state `run` of a stage of Stage or time attack.

- **Turns.** `2 * perf_turns` turns, on, off, off, on and round again (`perf.on`), so a drive that gets heavier as
  it goes weighs on both kinds alike. A turn is 0.5 s that are not counted and 5 s that are.
- **A turn with the mod doing nothing.** The frame function's first lines: `if PERF then ... if off then return
  end end`. `perfTick` reads the clock, notes the longest frame and compares with the turn's end; in an off turn
  the frame ends there. No native, no `vh.pad`, no drawing. At the switch the minimap dots are removed and the
  voice is stopped. The same `perfTick` runs in the turns with the mod working, so the measuring is in both.
- **Frames and time.** `MISC::GET_FRAME_COUNT` at the two ends of the counted part (the game draws frames a mod is
  not run on, so the mod's own frames are not the game's; they are the fallback). Time by `os.clock`, which moves
  in milliseconds in the game and is the wall's clock there, and by `vh.ticks` as well: `perf.result` goes by
  `os.clock` only where the two agree over the whole check to 3%, and says which it used.
- **Back to work.** `perfResume`: the car's place and speed are read, `R.prevT` is now, and the cursor is set off
  the route with `off` as far as a car can have got (70 m/s for the time away, and 80 m) and `scan = 3`, so the
  next `stage.advance` searches the line that far on and joins where the car is. `notes.update` passes over the
  notes that lie behind. `R.nextAt = 0` makes the next frame look at the marks, which puts the dots back.
- **A pause.** A frame longer than 0.4 s in a counted part (the pause menu, the map: mods are not run) marks the
  turn, and it is run again; after six such the check gives up.
- **The result.** Frames a second and ms a frame each way from the summed frames and time, the difference, and
  `noise_ms`: the standard error of the difference of the two kinds' mean frame times, from how the turns of each
  kind differ among themselves. `told` is a difference over twice that. `vh.perf()` is read at the end of each
  turn with the mod working (its average covers the last second, its most the last two): the mod's own time.
  Kept in the store as `perf`, shown on a plate for 12 s, on the menu's page (with `hud.side`, which gets every
  turn's frame rate as `plot = {on = {...}, off = {...}}` for a later display to draw) and in the log.
- **What it ends.** The menu opening, the stage being left or finished, the mod stopping. With two turns each way
  measured there is a result, marked as ended early.
- **The stage.** `R.check` marks the run: `finish` keeps no record and ranks nothing, and says so on the card.
- **When no check is on:** one `if PERF` in the frame function.

## States

`idle` → `travel` (drive to the start) or `placing` (the car is put there, ground loading) → `ready` (stopped on the
line) → `count` (start lights) → `run` → `done` (result) → `idle`. `rec` is the recorder. `RUN` holds a run, `REC` a
recording, `RALLY` and `CHAMP` a rally and a season (both kept in the store).

A run is void when the car moves further in a frame than driving could explain (a teleport), or the driver is out
of the car for 10 s.

## Pace notes

A note in a file is `{d =, len =, words...}`. `notes.prepare` turns each into: what to show (`label`, `sub`, the
arrow's direction and grade), what to say (`words`, each a clip name, and `combo`, the one clip for a whole corner
such as `left-4`), and how it joins the next note (`link`: into, and, or a rounded distance).

`notes.update(caller, s, v, lead, a)` calls the next note when the car is within its reach of it: the furthest of

- `ve * lead2`, where `lead2` is `lead` plus `MORE` (0.35 s) for each note called with it, and `ve` is the speed
  the car will have halfway there if it goes on gathering speed (`a`, the speed's change evened over 0.3 s, counted
  up to 4 m/s2; braking doesn't shorten the reach, or a note would come up and go again);
- the braking need: `(ve2 - slow2) / (2 * BRAKE) + ve * lead2 * READ`, with `slow` the slowest corner speed of the
  call (`notes.SPEED` by grade, 8 m/s for a hairpin to 36 for a 6; less for one that tightens or under a caution),
  `BRAKE` 6 m/s2 and `READ` 0.6;
- `NEAR`, 35 m.

A note within that reach still waits while a slower corner that was already called lies ahead and the time to
that corner at the present speed, plus the time from it to the note leaving it at its own speed and gathering
`GAIN` (3.5 m/s2), is more than `lead2`. Without that, the notes behind a hairpin would all be called on the
straight before it.

Notes that hang on to it by "into" or "and" are called with it, three at a time at most. A card leaves the strip
at its corner's end, or `IN` (10 m) into the corner once another note is on the strip. Every card carries `link`,
the way to the next note, and the strip shows it after the card, the last card too.

`tests/test_10_guides.lua` drives a car model along the eight stages at two paces and holds every call to 3.0 s
before its corner and 1.7 s before the braking for it.

`notes.generate` drafts notes from a line: resample to 5 m, curvature over a short reach, smooth, find runs above a
threshold, grade each run by its tightest radius (15 m and under is 1, up to 25 is 2, 40 is 3, 70 is 4, 120 is 5,
more is 6), `notes.half` for plus and minus (the fastest and the slowest third of the number's radii, by the
logarithm; not on a corner that tightens or one of under 15 degrees), then long, short, tightens, opens, hairpin
and square from its length and angle.

Crests, jumps and dips come from the change of slope over 20 m (`dg`) and from `pace`, the speed of a quick car at
each point (the reckoning of `notes.estimate`: 8 m/s2 of grip, 44 m/s at most, braking at 7.5 m/s2, from a
standing start). `light(v, dg)` is `v2 * (-dg / 20) / 9.81`: how much of its weight the car loses over the brow,
1 where its wheels leave the ground. A run of points with `dg` at -0.07 or under is named by the most of it:
`CREST` 0.25 (or `dg` at -0.10 or under: the road is hidden), `SMALL_JUMP` 0.7, `JUMP` 1.0, `BIG_JUMP` 1.8; under
that it is not called. A run with `dg` at 0.09 or over is a dip where the road sags (falls before, climbs after)
and presses the car by `DIP` 0.3 or bends by 0.15, or presses it by twice `DIP` anywhere. In a corner the
strongest of them is the corner's ("over crest", or the jump); a dip in a corner is not said.

Cautions follow from those: a 3 or slower within 40 m after a crest or small jump, a 4 or slower after a jump,
and a big jump itself get "caution"; a 2 or slower after a jump, or with a jump in it, "doublecaution"; a 2 or
slower after a big jump "triplecaution". The last note is `{d = finish - 5, "finish"}` where a finish is given
(`stage.compose` gives it).

Links (`notes.prepare`): "into" under `INTO` 15 m, "and" under `AND` 30 m, else `notes.rounded`: the nearest of
30, 40, 50, 60, 70, 80, 100, 120, 150, 200, 250, 300, 350, 400, 450, 500 and the hundreds to 1000.

The rules follow the numbered system of the rally games and the terms of the organisers' notes of real rallies
(the Jemba Inertia Notes System: classes with plus and minus, short and long, tightens and opens, crests and
jumps in three strengths each, one to three warnings, junction, narrow, wrong camber, keep left and right).
What those notes have and no file here can show (stones, bales, bridges, the surface, "unseen", bumps, what can be
cut) is left out, and the README says so. `tests/test_2_notes.lua` holds the drafting to known roads.

## Minimap dots

`st.checks` are the stage's checkpoints as distances along the line: the file's `checkpoints` (for the eight
stages the race's own, which `tools/make-premade.lua` puts on the line: each pass within 4 m of it, merged within
20 m), else one every 300 m. `dots(R, s)` in `main.lua` keeps two `vh.marker_add` markers of the style
"objective" on the next two (the finish is the last), the nearer yellow and the other grey, and moves them on when
the car is within 8 m. It runs from `marks()`, which only does anything when the car passes a mark, so the dots
cost nothing between checkpoints. Leaving a stage in any way removes them.

## Rivals

Eleven fictional drivers, each with a pace. A stage's rival times are `reference × pace × level × weather × a little
luck`, from a seeded generator, so a rally's times are the same each time it is looked at and nothing needs storing
but the seed. The reference is the player's own best on the stage when there is one (the default), else the file's
`reference`, which `notes.estimate` works out from the line. Now and then a rival spins (more often in bad weather)
or loses minutes with a puncture. A stage the player does not finish counts as the fastest rival's time and ten
minutes.

## The display

Each piece (clock, strip, lights, message, card) is recorded once into a ViceHook layer and drawn with one call a
frame; it is recorded again only when what it shows changes (the clock: ten times a second). Without layers
(an older ViceHook) the pieces are painted directly.

## Weather

`weatherSet` reads the weather before (`GET_PREV_WEATHER_TYPE_HASH_NAME`), then holds the chosen type.
`weatherBack` lets go (`CLEAR_WEATHER_TYPE_PERSIST`) and sets the earlier type back. Starting a stage again keeps
the weather held, so the "before" is never read from the mod's own weather. On unload it is given back too.

## Reloading

Saving any `.lua` file in the mod's folder makes ViceHook load the mod again, and the recorder saves one. So what
must outlive a reload is in the store: the rally, the season, the records, the menu's settings, and the line to say
once a recording is saved (`flash`).

## Tests

`tools/test.lua` runs `tests/test_*.lua` in `tools/fake-game.lua`, ViceHook's stand-in for the game, which checks
every native's name and argument types against the real list. `tests/support/world.lua` makes test roads from
pieces (`{"s", 200}`, `{"l", 30, 90}`), puts a car entity on them and drives it frame by frame. The test roads are
test data only and are never written where the mod would read them as stages. The stand-in game sees only the files
a test hands it, so most tests run without the eight stages; `W.shipped()` hands them over.

What the tests can't show: how the game itself behaves. See "What was tested" in `mod/README.md`.
