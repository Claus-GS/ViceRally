# ViceRally 0.6.1

Rally stages, a championship and time attack on the dirt GTA VI already has: the tracks of the game's own Animal
Crackers off-road races. A ViceHook Lua mod, made to run beside Vice Shift and Vice Wheelie.

Eight stages come with the mod, ready to drive. ViceRally times the car you drive along a stage, calls pace notes
ahead of you, shows the next two checkpoints on the minimap, and sets rival times against yours. It changes
nothing about how a car drives: no forces, no speed limits, no cameras, nothing spawned and nothing drawn in the
world. Gears and cameras stay with Vice Shift.

**0.3.0 and 0.4.0 were driven in the game on December 24 (VODKA 0.9, ViceHook 0.24.0, beside Vice Shift 1.6.0 and
Vice Wheelie 1.2.0). 0.5.0 added the performance check, the repairs and the phone fix. 0.6.0 is about the pace
notes: the junction calls are back (the arrow boards are not), and the notes now hold everything a real co-driver
calls that the game's own track files can show: plus and minus on the numbers, distances in tens, crests, small
jumps, jumps and big jumps by how light a car gets over them, where the track narrows, bad camber, cautions in
three strengths and the finish. "Pace notes" below lists every call, where it comes from, and what no file can
show. 0.6.1 draws the cards of those notes better: no caution sign on a corner's number any more, bigger plus and
minus numbers, a sign of its own for each kind of jump, and a junction's sign points to the side to keep. It has
passed its offline tests. Nothing of 0.5.0 to 0.6.1 has been seen in the game yet.** See "First
drive: what to check" and "What was tested" at the end.

## Install

1. You need [ViceHook](https://github.com/0x000NULL/vicehook) 0.24.0 or newer with its Lua runtime (`ViceLua.asi`).
   Vice Shift 1.6.0 and Vice Wheelie 1.2.0 need the same, so where they run, this does.
2. With ViceHook's installer: drop `ViceRally-0.6.1.zip` on `install.bat`, or run `install.bat -Mod ViceRally-0.6.1.zip`.
   By hand: copy the zip's `scripts\vice-rally` folder into your mods folder's `scripts` folder (the mods folder is
   the one with `ViceHook.dll`), so that `mods\scripts\vice-rally\main.lua` exists. It sits beside Vice Shift's
   folder there.
3. Start the game. To open the menu: hold **R1**, then **D-pad up**, for half a second. Or press **Delete**.

Under VODKA the mods folder is `mods` next to `vodka.exe`, or `%LOCALAPPDATA%\VODKA\mods` (where VODKA's setup puts
it). ViceRally is a script of ViceHook's, so VODKA's launcher has nothing to switch on for it, and its mod profiles
(0.9.2) don't touch it. VODKA keeps F5 to F10 for itself, which ViceRally doesn't use.

To take it out: `install.bat -RemoveMod vice-rally`, or delete the `vice-rally` folder. Stages you recorded are
`stage-*.lua` files in that folder, so keep those if you want them.

## The menu

Open it, pick how you want to drive, pick what, set the conditions, **Start**:

| First | Then | Then | Then |
| --- | --- | --- | --- |
| **Stage** | a stage | **Conditions** (the weather) | **Start** |
| **Championship** | the season, or one rally | **Conditions** | **Start** |
| **Time attack** | a stage | **Conditions** | **Start** |

- **Stage** is one run of one stage against eleven rival times. You get a place among the twelve.
- **Championship** is the season (its rallies in order, with points), or one rally on its own.
- **Time attack** is you against your own best time on a stage.

Below those: **Record your own stage**, **Settings**, **Performance check** (see "What it costs"), **Help**.

## The stages that come with it

The eight tracks of the game's own Animal Crackers off-road races, under the four groups the game puts them in.
The menu puts the car on the start line.

| Stage | Group | Length | What it is | Reference time |
| --- | --- | --- | --- | --- |
| Wetlands Circuit | Big Pine | 7.3 km | two laps of a 3.7 km lap | 4:30.9 |
| Landfill | Big Pine | 5.6 km | from one place to another | 4:00.0 |
| Red Canyon Run | Grayson | 5.2 km | from one place to another | 3:36.8 |
| Farm Tour | Grayson | 5.7 km | one lap | 3:55.0 |
| Golf Tour | Ranchers | 6.2 km | from one place to another | 4:07.1 |
| Log Jam | Ranchers | 5.2 km | from one place to another, 130 m downhill | 4:02.1 |
| Strip Mine | Redshaw's | 4.6 km | one lap | 3:23.2 |
| Mountainside | Redshaw's | 3.7 km | from one place to another, 300 m uphill | 2:56.2 |

Each runs in both directions. A lap is timed from its start line round to it again.

**Where the lines come from.** Nobody can make up map coordinates, and these are not made up. The game has a track
file for each of its races: the middle of the track every 5 m, how wide the track is there, where the race starts,
its checkpoints and its finish. ViceRally's lines are those files' own points, read from a copy of the game with
[vicerpf](https://github.com/0x000NULL/vicerpf). Which track belongs to which race is not a guess either: the
game's race script names the text for each track, and the game's text table says "Strip Mine", "Golf Tour" and so
on. Each stage file's head says which file it is from. ViceRally only follows the same ground. It never starts,
changes or reads the game's races while you play.

**What to know, and what to look for.**

- A stage starts on the race's pole position. A lap ends there again, so the race's own finish line is a little
  before it (27 to 67 m). A stage from one place to another keeps its last 40 m for braking: where the game's file
  ends at the finish line, the timing stops 26 to 40 m before the race's own line. Red Canyon Run is timed to the
  line itself, because the track goes on behind it.
- Wetlands Circuit is two laps because the race is listed with two. The game's own text only says "Multi-Lap Race".
- The track's width is the game's, as one number per stage: the width that covers nine tenths of the track (14 to
  40 m). Where a track opens out wider than that, "off route" can show although you are on it. Nothing is lost
  then: the stage picks the car up again where it comes back to the line. `width` in the stage's file changes it.
- Five of the tracks have ways round: a side track that leaves the main line and joins it again further on. The
  stage follows the main line, and the notes call each of these forks: "junction, keep left" or "keep right", 44
  calls on the eight stages counting both directions. The dots on the minimap are on the stage's way as well. A
  side track is off the stage's route until it joins again.
- The reference time is ViceRally's own estimate from the corners, as for a stage you record. The game's files
  hold no time for a track.
- The pace notes are read off the line and the game's track file ("Pace notes" has every call and where it comes
  from). They can't know mud, water or what stands beside the track.

## Drive

### Stage

**Stage**, a stage, **Conditions** if you want weather, **Start**. You can also choose the direction, the field
(Clubman, National or World) and whether you drive to the start yourself. After the finish the card shows your time
and your place among the twelve, and the menu offers **The field's times**, **Run it again**, **Run it the other
way** and **Another stage**. Your best time is kept, as in time attack. Nothing else of a single stage is kept.
The car is repaired at the start, and again each time you start the stage again. Put back on the road after
going off (R1 + L3, ten seconds added), it stays as damaged as it is.

### Championship

**Championship** shows the season and the rallies.

- **The season** runs the rallies in order: Animal Crackers Rally, Backroads Reverse Rally, Redshaw's Hill Rally
  and Leonida Dirt Finale. Points per rally are 25, 18, 15, 12, 10, 8, 6, 4, 2, 1,
  plus the power stage. The table is kept between sessions.
- **One rally** runs a single rally without points.

Pick one, set **Conditions**, **Start**: the first stage is on. A rally's stages run in order against eleven rival
drivers. Their times are generated, there are no other cars on the track.

- You drive to each start yourself. It is marked on the map. Stop on the line, facing along the stage. From more
  than 2.5 km away the car is put there instead, and **Put me on the start line** in the menu does it any time.
- A rally starts with the car repaired, and a service repairs it. Between other stages the damage stays, and
  being put back on the road never repairs it. A stage that is started again (where the setting allows that)
  starts with the car repaired.
- A stage of a rally is run once (a setting allows starting it again). Retiring from a stage, or not finishing
  it, costs ten minutes on top of the stage's fastest time.
- The last stage is the power stage: 5, 4, 3, 2, 1 extra points for its five fastest.
- A rally runs with the stages that have a line, and says how many are still to record.

A rally and a season are kept when you leave the game or the mod reloads, so you can carry on later.

### Time attack

**Time attack**, a stage, **Conditions**, **Start**. Your best time on a stage is kept for each direction, with its
split times, and the clock shows how far ahead or behind you are at every split and every 100 m. Bests are also
kept for each car model, and wet runs apart from dry ones. The car is repaired at every start: from the menu, and
each time the stage is started again.

## Record your own stage

For any other dirt road. The mod works out the corners.

1. Drive to where the stage starts and stop on the start line, facing along it.
2. Open the menu, choose **Record your own stage**, and pick a slot (there are eight free ones under "Your own
   spots"). "RECORDING" shows at the top left.
3. Drive it once, down the middle of the road, at any speed. A calm, tidy drive makes the best notes.
   - A stage that runs from one place to another: drive about 50 m past where the finish should be, and stop.
     The last 40 m of a recording are the run-off after the finish line.
   - A lap: come round and stop where you began (within 25 m). It is saved as one timed lap, start line to
     start line.
4. Hold **R1 + L3** for half a second (or open the menu and choose **Finish and save**).

The mod then thins the line, works out the split points, a reference time and a first draft of the pace notes, and
writes `stage-<id>.lua` into its folder. The stage is ready at once, in both directions, in **Stage** and **Time
attack**. Two of your own make the Open Roads Rally. Recording a stage again replaces it, after asking. That goes
for the eight that come with the mod too, if you would rather have your own line (the zip still has theirs).

A recording needs at least 150 m. The longest is about 60 km.

## A stage, step by step

1. The car is put on the start line, or you drive there. Stop, hold still.
2. The start lights come on one by one, then **GO**. Moving off before GO is a jump start: 10 seconds are added.
3. The clock runs. Pace notes are called ahead of you, and the minimap shows the next two checkpoints.
4. Leaving the road by more than half its width plus 3 m shows "off route". Come back to the road where you left
   it, or at most 40 m further on. A shortcut that saves more than that is never accepted. (Taking a side track
   where the track splits is such a shortcut.)
5. The time stops as the car crosses the finish line. The result shows your time, the splits and, in a rally, where
   you placed.

In a stage, holding **R1 + L3**:

- in a rally and in Stage, puts the car back on the road where it was last on it, standing still, for 10 seconds.
  The car stays as damaged as it is;
- in time attack, starts the stage again, with the car repaired;
- in a recording, finishes and saves it.

The menu has the same while a stage is on: **Put me back on the road (+10 s)** and **Start the stage again**.

If the car is moved by anything but driving (a teleport, another mod), or you leave it for 10 seconds, the run ends
without a time. Vice Shift's spawn point is such a move: **L1 + D-pad up** puts the car back where L1 + D-pad
down set it, and a ViceRally run ends there. In a stage, use R1 + L3.

## Pace notes

The numbered system that rally crews and rally games use, written the way real notes are. A corner is a number
and its direction: **1** is the slowest, **6** the fastest, with **hairpin** and **square** below 1 and **flat**
above 6, and **plus** or **minus** for the faster and the slower end of a number ("4 minus right"). After a note
comes the way to the next one: **into** (under 15 m), **and** (under 30 m), or the distance in metres as a
co-driver rounds it: 30, 40, 50, 60, 70, 80, 100, 120, 150, 200, 250 and so on. "6 right 200" is a 6 right, and
200 m from its end to the next note.

The strip at the top of the screen shows the notes being called, up to three, each corner with an arrow that bends
as far as the corner does (a little less for a plus, a little more for a minus). Red triangles in a card's top right
corner are its caution, one for each strength. A junction's sign points to the side to keep; the other way is faint
and barred. The big card is the note still to come, and after every card stands its **into**,
**and** or distance, also after the last one: you know how far it is to the next note before that note is called.
A card goes as the car comes out of its corner, or 10 m into it once the next note is on the strip.

### What the notes call, and where each call comes from

Nothing in the notes is guessed. Every call is worked out from the stage's line or, on the eight stages, from the
game's own track file, by a rule that is the same everywhere:

| Call | When it is made | From |
| --- | --- | --- |
| **1** to **6** | the corner's tightest radius: up to 15 m is a 1, 25 m a 2, 40 m a 3, 70 m a 4, 120 m a 5, more a 6 | the line |
| **plus**, **minus** | the radius is in the fastest or the slowest third of its number's (a 4 is 40 to 70 m: 40 to 48 is "4 minus", 58 to 70 "4 plus") | the line |
| **hairpin**, **square** | turns 135 degrees or more under 20 m of radius; turns about 90 degrees, tight and short | the line |
| **short**, **long**, **very long** | the corner is under 15 m long; 80 m or more; 150 m or more | the line |
| **tightens** (and a number), **opens** | its last third is much tighter than its first, or the other way round | the line |
| **crest**, **over crest** (in a corner) | a quick car is a quarter of its weight lighter there, or the road falls away by 10 in 100 within 20 m (it hides what is behind it) | the line's height, and the pace |
| **small jump**, **jump**, **big jump** | a quick car is 0.7 of its weight lighter; all of it (the wheels leave the ground); 1.8 times (it flies some way) | the line's height, and the pace |
| **dip** | the road sags and presses a quick car down by 0.3 of its weight, or by 0.6 at the foot of a hill | the line's height, and the pace |
| **caution**, **double caution**, **triple caution** | a 3 or slower within 40 m after a crest or small jump, a 4 or slower after a jump, a big jump itself: caution. A 2 or slower after a jump, or with a jump in it: double. A 2 or slower after a big jump: triple | the calls above |
| **junction, keep left / keep right** | another way of the track leaves the stage's way and goes off the route. The call stands 15 m before the fork and names the side to keep | the track file's other ways |
| **narrows** | the track is 6.5 m wide or less, having been at least 1.67 times as wide over the 100 m before | the track file's width |
| **bad camber** | a corner of 4 or slower whose inner edge stands higher than its outer one by a tenth of the track's width for 10 m or more: it falls away to the outside | the track file's edges |
| **finish** | 5 m before the line where the timing stops | the stage |

"The pace" is that of a quick car on loose ground: what each bend lets it carry, up to 158 km/h, gathering speed
and braking as such a car does. It is the same reckoning the reference time comes from. So a brow is a jump on a
fast straight and only a crest where a car is slow, as it is for a crew writing notes for their own car. A slower
car will stay on the ground over some of the jumps.

How much of each the eight stages have, driven forwards:

| Stage | Notes | Junctions | Narrows | Bad camber | Small jumps, jumps, big jumps | Cautions |
| --- | --- | --- | --- | --- | --- | --- |
| Wetlands Circuit | 53 | 8 | 0 | no edge heights | 0 | 0 |
| Landfill | 61 | 0 | 7 | no edge heights | 1, 5, 1 | 2 |
| Red Canyon Run | 52 | 2 | 4 | 6 | 0 | 1 |
| Farm Tour | 48 | 2 | 2 | 3 | 0 | 0 |
| Golf Tour | 79 | 0 | 0 | 3 | 5, 5, 0 | 2 |
| Log Jam | 66 | 6 | 4 | 4 | 0, 1, 0 | 0 |
| Strip Mine | 53 | 4 | 6 | no edge heights | 3, 0, 0 | 1 |
| Mountainside | 54 | 0 | 1 | no edge heights | 4, 2, 0 | 3 |

A stage you record gets every call that comes from the line (all but the junctions, narrows and bad camber).

### What the notes can't call

A real crew writes these from what they see on the recce. No game file read so far holds them, so the mod does not
make them up:

- **The surface:** water, mud, a change from dirt to tarmac, slippy.
- **What stands at the road:** rocks, logs, trees, posts, ditches, fences, gates, bridges.
- **The line through a corner:** cut, don't cut, keep in, keep out, late, early.
- **Bumps and rough ground:** the track files have a point every 5 m, too far apart to show them.
- **What you can't see past:** a crest is called from its shape, not from bushes or banks that hide the road.
- **Bad camber on four stages:** the track files of Wetlands Circuit, Landfill, Strip Mine and Mountainside give
  their edges no heights of their own. No camber call there says nothing about the camber.

The mod knows all of these words. Where you find such a place, add the word to the stage's file ("Changing the
notes" below): it is then shown and called like any other.

### When a note is called

The setting "Notes called early" is the time before the corner at a steady speed: 4 seconds as the mod comes, 2.4
to 5.6. From there the call is moved to fit the car:

- A corner the car has to brake for is called earlier, so that 0.6 of that time (2.4 s as the mod comes) is left
  before the braking has to begin. A hairpin at the end of a fast straight is called about twice as far ahead as
  a 6 at the same speed.
- A car that is gathering speed is at the corner sooner than its speed says, so its call comes earlier.
- Notes joined by "into" or "and" are called together, three at most, and a third of a second earlier for each
  one more to read.
- A note behind a slower corner waits until the car is nearly through that corner. It is not called on the
  straight before it, where the car's speed would say it is only seconds away.
- No note is called closer than 35 m.

The mod does not know what your car can do, so it reckons with a careful driver on loose ground: braking at 6
m/s2, and a speed for each corner number (8 m/s for a hairpin up to 36 m/s for a 6, a plus or a minus in
between). Measured on the eight stages with these notes at four paces, from a slow drive to faster than the
reference time: every call came at least 3 seconds before its corner and at least 1.8 seconds before the braking
for it, nine in ten at least 3.9 and 2.7 seconds.

Settings also change whether you read and hear "6 right" or "right 6".

### Changing the notes

Open the stage's file, `stage-<id>.lua` (for example `stage-ac-strip-mine.lua`), in a text editor. Saving the file loads it again at once. A note looks like this:

```lua
{ d = 300, len = 40, "right", 4, "tightens", 3, "dontcut" },
```

`d` is how many metres from the start the note is, `len` how long the corner is. Then come its words:

- a direction, `"left"` or `"right"`, and what it is: `1` to `6`, `"hairpin"`, `"square"` or `"flat"`.
  `"plus"` or `"minus"` after the number makes it a little faster or slower (4+, 4-)
- about the corner: `"long"`, `"verylong"`, `"short"`, `"tightens"` and `"opens"` (a number may follow, as in
  `"tightens", 3`), `"dontcut"`, `"cut"`, `"late"`, `"early"`, `"wide"`, `"overcrest"`, `"badcamber"`, `"keepin"`, `"keepout"`
- things on the road, which can also stand alone as a note of their own: `"crest"`, `"smalljump"`, `"jump"`,
  `"bigjump"`, `"dip"`,
  `"bump"`, `"bumps"`, `"bumpy"`, `"water"`, `"mud"`, `"slippy"`, `"narrows"`, `"junction"`, `"bridge"`, `"gate"`,
  `"rocks"`, `"logs"`, `"ditch"`, `"fence"`, `"tree"`, `"brake"`, `"straight"`, `"finish"`, `"keepleft"`,
  `"keepright"`, `"keepmiddle"`
- warnings: `"caution"`, `"doublecaution"`, `"triplecaution"` (or `"danger"`)

The `reverse` part of the file holds the notes for the stage run from its other end. The same file also holds the
split points, the road's width and the reference time the rivals are set against, all of which you can change.

## Finding the way

**Minimap dots.** The next two checkpoints of the stage and no more: the nearer one yellow, the one after it grey.
A dot goes as you reach it. On the eight stages they are the race's own checkpoints (9 to 23 a race, a few hundred
metres apart), on a stage you record one every 300 m. The last dot is the finish. Where a track splits, the dots
are on the stage's way, and the notes call the fork: "junction, keep left".

They can be turned off in Settings.

### The co-driver's voice

Without a voice the notes are shown and not spoken. To make a voice from one that Windows has:

1. Open the mod's folder, `mods\scripts\vice-rally`.
2. Right-click `make-voice.ps1` and choose **Run with PowerShell**. If Windows refuses, open PowerShell in that
   folder and run `powershell -ExecutionPolicy Bypass -File make-voice.ps1`.
3. It writes 106 short sound files (`v-left-4.wav`, `v-crest.wav` and so on) and `voice.lua`. The mod loads them by
   itself.

`make-voice.ps1 -List` shows the voices Windows has, `-Voice "name"` picks one, `-Rate 3` sets the speed (-10 to
10). A voice of your own works too: record each word to a file with the same name (WAV, MP3 or FLAC) and list the
names in `voice.lua` as the script does. Delete `voice.lua` to go back to notes on screen only.

## Weather

ViceRally uses the game's own weather: the **Conditions** row before **Start**. When a stage begins it sets the
weather you chose, and when you leave the stage it gives back the weather that was there before.

- Stage and time attack: **As it is** (the default, nothing is changed), **Random**, or one of the game's eleven:
  Sunny, Clear, High pressure, Mixed, Fog, Heavy fog, Heavy rain, Thunderstorm, Lightning, Tropical storm, Hurricane.
- A rally and the season: **Forecast** (the default: every stage of a rally gets its own weather, listed on the
  rally's page, the same for the whole field), **As it is**, or one fixed kind.

The mod never changes grip. Whatever the game's rain does to the road is what you get. Rival times are slower in bad
weather, and your best times in the wet are kept apart from your dry ones.

## Controls

| What | Pad | Keyboard |
| --- | --- | --- |
| Menu | Hold R1, then D-pad up, for half a second | Delete |
| Shut the menu | Circle on its first page, its **Close** row, or R1 and D-pad up again | Delete, or Escape on its first page |
| In the menu | D-pad, Cross to choose, Circle to go back a page | Up, Down, Enter, Backspace or Escape |
| Back on the road, start again, or finish a recording | R1 + L3, held half a second | from the menu |

All of them can be changed in `config.lua`. With no key and no buttons the menu is still on ViceMenu's ViceRally
page (**Open the ViceRally menu**), where ViceMenu can give it a hotkey of your own.

## Settings

The menu's **Settings** page: what the display shows (clock and notes, notes only, or start lights and results
only), pace notes on or off, how early they are called, "6 right" or "right 6", the minimap dots, the voice, the length of the start lights, what the rivals are set against (your own best times, or the
stage file's reference time), the display's size, and its colours. Two rows are about repairs: **Time attack:
repaired at each start (Stage too)** and **A rally's service repairs the car (its start too)**. Both are on.

**Colours** has three looks for the display and the menu: ViceRally's own (rally dust: orange and gold), Vice
Shift's (sunset pink) and Vice Wheelie's (sea green). The big letters (corner numbers, messages, a result's title)
are outlined as in Vice Shift. Should they not show in your game, set `hud_outline = false` in `config.lua` for
plain letters.

`config.lua` in the mod's folder has every setting with a line about each, including the buttons and where the
display sits. Saving it loads the mod again.

## With Vice Shift, Vice Wheelie, VODKA and other mods

ViceRally is built to stay out of their way:

- It never sets a speed limit, applies a force or touches a camera. Those are Vice Shift's.
- Its display is at the top left and top centre. Vice Shift's gear panel is at the bottom right.
- Its own events are named `vicerally:`. It reads `viceshift:state` only to say on the Help page whether Vice
  Shift is running, and sends Vice Shift nothing of Vice Shift's.
- Vice Shift stops shifting while ViceMenu is open, which it learns from ViceMenu's two events, `menu_opened` and
  `menu_closed`. ViceRally sends the same two for its own menu, so Circle in the menu goes back a page and does
  not shift up. (Vice Shift 1.6.0 knows no other way to hear of a menu.)
- Neither Vice mod sets the weather, so the weather is free for ViceRally.
- Like Vice Shift, it shuts its menu and stops drawing the moment the pause menu's or the map's button is pressed,
  so its clock doesn't stay on top of them.

### Its key and buttons

**Delete**, **R1 + D-pad up** (menu) and **R1 + L3** (in a stage). They were picked after reading what these
publish about their keys, in December 2026:

| What | Its keys and buttons |
| --- | --- |
| VODKA 0.9.2 | F5, F6, F7, F8, F9 (performance overlay), F10 (settings; F1 to F4 if you move it), F11, `[` `]`, Alt+Enter, View + Menu on a pad. Its default keyboard controls use none of Delete, Home, End, Page Up or Page Down |
| ViceHook and ViceMenu | F4, R1 + D-pad right, Insert, the key left of 1; with its menu open the number pad, arrows, Enter, Backspace, Home and End |
| Vice Shift | F12, Page Up, Page Down, R1 + D-pad right, Circle, Square, L1, R3 |
| Vice Wheelie | F11, R1 + D-pad down |
| ViceCircuit | Page Up, R1 + D-pad down |
| Kerosene | F4 under VODKA, R1 + D-pad left |
| worldsmith trainer | F8, F11, R1 + D-pad left, R1 + D-pad down |
| ViceX | F4, R1 + D-pad right |
| Menyoo DX12 | F7, F9, R1 + D-pad down |
| GTA6Master | Insert, Home, End (teleport), R2 + D-pad left |
| ViceLink | F11, F2, R1 + D-pad right |
| FasterMP | F8 |
| Hot CofVIe | F11 and F12 under VODKA |
| ViceTwice | End |
| Simulacra photo studio | R1 + D-pad left |
| jf PC native controls, truekeys | F2, Shift+F2, Alt+F2 |
| Leonida Patrol, Garage | Alt with a letter, Q; F11 |

So every function key is somebody's, End and R1 + D-pad left (ViceRally's first choice) are not free either, and
Delete and R1 + D-pad up are the ones nothing above uses. Both are in `config.lua` (`key_menu`, `pad_menu`), and
ViceRally puts its key and buttons on ViceMenu's **Keys > Keys in use** page, which shows any clash with a mod that
does the same.

### What the menu does with the buttons

The first drive in the game showed four clashes. This is what the mod does about each since 0.2.0:

- **One press, one step.** A press that was still down as a new page came up counted again on that page, so one
  press of Circle went back through every page and shut the menu, and one press of Cross could pick twice. Now a
  button that is down as a page comes up, or as the menu opens, counts for nothing until you let it go.
- **Vice Shift.** Circle in the menu shifted up, because Vice Shift did not know a menu was open. It is told now
  (see above), from the moment the menu opens until the thumb is off the button that shut it.
- **The press that shuts the menu.** The menu was gone while the button was still down, so the game got the rest
  of the press. Now the menu's buttons and keys (D-pad, Cross, Circle; arrows, Enter, Escape, Backspace) stay out
  of the game until all of them are up. Escape that shuts the menu no longer opens the pause menu.
- **The phone.** D-pad up is the game's phone, and with R1 and D-pad up the phone came up with the menu. A Lua mod
  can keep only the D-pad, Cross and Circle from the game, and only from the frame after it asks, so an arrow
  pressed together with R1 still got through. Since 0.5.0 three things keep the phone away:
  - while R1 is held, the game's own phone control is switched off (the arrow without R1 opens the phone as ever);
  - standing still, the game doesn't get the D-pad, Cross and Circle from the moment R1 is down. Moving, it loses
    them only once the arrow is down as well, so a handbrake turn never costs the game a button;
  - should the phone come out with the menu all the same, the mod puts it away again with the game's own cancel.
  The menu now opens at any speed. Each time the buttons open it, `ViceHook.log` gets a line on how they went down
  and what the phone did.

What is left: with the menu open the game still gets Square, Triangle, the sticks, the triggers and L1, as it does
with ViceHook's own menus. ViceHook gives a button press to every mod's menu that is open, so open one mod's menu
at a time, as you already do with Vice Shift and Vice Wheelie.

For a rally feel, Vice Shift's own "Rally" in-car view and its "Rally bar" gear panel go well with it.

## What it costs

With no stage on, the mod looks at the pad once a frame and does nothing else: no game calls, nothing drawn.
(While R1 is held it also reads the speed, to know whether you are standing, and switches the game's phone control
off.) In a stage a frame reads the clock,
the car's place and its speed, does a few sums and draws at most three ready-made pieces of display. The minimap
dots cost nothing between checkpoints.

Reading the stage files for the menu's list takes about 10 thousandths of a second, once (the eight stages are 4
to 7 km of line each). Starting a stage takes about two, once.

Measured offline, in a stand-in for the game that checks every call and is slower than the real thing: about 0.2
microseconds a frame when idle (about 10 while R1 is held), about 9 in a stage, and 0.15 in a turn of the
performance check with the mod doing nothing. The budget is 50. At 60 frames a second a frame is 16,700
microseconds. That has still to be confirmed in the game, and the performance check is there for it.

### The performance check

It measures the game's frame rate with ViceRally working and with it doing nothing, on the same drive, and shows
the two side by side.

1. Open the menu, **Performance check**. With no stage on, pick the stage with **On:** and press **Check from its
   start**: the stage is started like time attack, and the check begins as the lights go out. With a stage of
   Stage or time attack already running, press **Check now**. It does not run in a rally, whose times have to
   count.
2. Drive, or stay where you are. It runs for about a minute (**Length** makes it two or four) in turns of five and
   a half seconds: ViceRally working, then doing nothing, and so on. The display and the minimap dots go off and
   on with the turns. That is the check, not a fault.
3. At the end the two frame rates stand in the middle of the screen, with what they come to. The menu's
   **Performance check** page keeps the last result: frames a second and milliseconds a frame each way, the
   difference, how much the turns differ among themselves, and ViceHook's own meter for the time the mod took in
   a frame.

How to read it:

- A turn with the mod doing nothing is really nothing: no game call, nothing drawn, no dots, no button read. The
  frame ends at the top of the mod's frame function. Only the menu's key still opens the menu, which ends the
  check.
- The frames are the game's own count, read at the two ends of a turn, over the time between. The first half
  second of a turn is not counted.
- A drive is never the same twice, so the turns of one kind differ among themselves. **Turn to turn** says by how
  much. A difference smaller than that is the road's, not the mod's, and the result then says "No difference that
  can be told". Standing still after the lights gives the steadiest reading. Driving shows it under load.
- **Mod's own work** is the direct answer to what the mod costs: ViceHook times every mod, and this is its reading
  for ViceRally in the turns it was working, in milliseconds of a frame.
- A stage the check ran on does not count: no best time is kept, because the mod was not following the car half
  the time. Pausing the game during a check is fine, the turn it fell in is run again.

`perf_log = true` in `config.lua` is still there as well: it writes the mod's own cost to `ViceHook.log` every ten
seconds of a stage.

## First drive: what to check

0.3.0 and 0.4.0 were driven on December 24, so steps 1 to 4 have been seen to work at least on the stages that
were driven. In this order:

1. **The menu.** R1 and then D-pad up, held half a second (or Delete), opens it, with Stage, Championship and
   Time attack at the top. The phone should stay away, or come up and go away again by itself. Try it both ways:
   R1 clearly first, and the two together. If the phone stays up, say so: the log has a line on each try, and the
   menu can move to other buttons. D-pad up alone should still open the phone. Circle should go back one page for each
   press and not shift Vice Shift's gears; Cross should pick one row. After the menu shuts, Circle and Square
   should shift again at once. The new look: are the big outlined letters there (if not, `hud_outline = false`)?
2. **The start.** Stage, Strip Mine, Start. The screen goes dark and the car should stand where the race's first
   car stands, on the ground, facing along the track. Wrong: under the ground, in the air, facing backwards or
   sideways.
3. **The lights and the clock.** Hold still: the lights come on, then GO, and the clock runs at the top left. Vice
   Shift's gear panel stays where it was.
4. **The line.** Drive the lap on the track. "Off route" should not show while you are on the track, and the clock
   should stop as you come round to where you started, not before. If the line leaves the track anywhere, note
   where.
5. **The notes.** Left and right should be right, and the numbers roughly so (1 slowest, 6 fastest). Each card
   should come up early enough to read it before you have
   to brake, and not long before. After each card stands the distance to the next note. If the calls feel early
   or late, "Notes called early" in Settings moves them all. New in 0.6.0, and worth a look each: a **junction**
   call before a fork (Strip Mine has its first 160 m in: "junction, keep left"), a **jump** where the car does
   leave the ground at speed (Landfill and Golf Tour have the most), **narrows** where the track closes in, and
   **bad camber**. Say where a call is wrong or missing, with the stage and roughly how far in.
6. **The minimap dots.** Two dots ahead of you on the minimap, the nearer one yellow. Each goes as you reach it.
   Should the game draw a route line to them or show them as something bigger than a dot, say so: the mod asks
   the game for an "objective" marker and can ask for another kind.
7. **The other seven.** Mountainside next (a climb with hairpins, the narrowest track), then Red Canyon Run (it
   starts on a side piece and has a fork 200 m before its finish) and Wetlands Circuit (two laps).
8. **The rest.** Conditions (pick Heavy rain: it should rain, and stop when you leave the stage), a stage in
   reverse, one rally from Championship, the pause menu and the map (nothing of ViceRally should stay on top of
   them).
9. **The cost.** Menu, Performance check, Check from its start. After about a minute the two frame rates stand on
   the screen. They should be the same, give or take what "Turn to turn" says.
10. **Repairs.** Damage the car, then start a stage: it should be whole on the start line. Go off in Stage, hold
    R1 + L3: back on the road, and the damage should still be there.

If the mod stops with an error it says so on screen, and the line is in `ViceHook.log` in the mods folder.

## What was tested

- 184 offline tests pass: the line following, the pace notes and when they are called, the rival times and
  points, the menu and its buttons, Stage, time attack, rallies, the championship, the recorder, the weather, the
  voice, the minimap dots, the display's layout, the cost, the performance check, the repairs and the phone. They
  run the whole mod in a stand-in for the game. One of them holds that no arrow board is left in the mod or in the
  eight stage files.
- The notes: the 44 junction calls stand where the track files' forks are, on the side away from the other way.
  Every "narrows" and every "bad camber" on the eight stages is checked against the track file's own width and
  edges, and the stages whose files have no edge heights have no camber call. The names of crests and jumps are
  held on test roads: the same brow is nothing, a crest, a small jump, a jump or a big jump as the car over it is
  faster. What no test can show is whether a call matches what you see in the game.
- The performance check in that stand-in: in a turn with the mod doing nothing, 200 frames in a row drew nothing
  and asked nothing of the game but its count of frames at the turn's two ends. A stand-in game that took 20 ms
  over a frame with the mod drawing and 16 without came out as 50 and 62.5 frames a second, told apart. One that
  took 16 both ways came out the same, not told apart. What it can't show is the real game's numbers.
- The phone: the stand-in has the game's phone control and its cancel as calls. A phone that comes out as the two
  buttons go down together is put away after three frames of cancel on each pad, and one that will not go is left
  after five tries. Whether the real game's phone obeys either call is not known until it is tried: ViceHook's own
  tests open the phone with the one control and put it away with the other, which is why they were chosen.
- When a note is called was measured on the eight stages with a car model at four paces (see "Pace notes"), and a
  test holds every call on them to at least 3 seconds before its corner and 1.7 before the braking.
- The menu's buttons are tested with presses held for a tenth of a second and more, as a thumb makes them, beside
  a model of the game (which gets a button unless the mod asked for it the frame before) and of Vice Shift's
  gearbox (which shifts on Circle unless it was told a menu is open). The same tests fail on 0.1.0 in the ways the
  first drive showed.
- Each of the eight stages was driven in that stand-in, both ways, from the menu to the finish: every note was
  called once and in order, the clock stopped at the finish and not before (Wetlands Circuit's two laps included),
  and nothing counted as off the route. That shows the stage files and the mod agree with each other. It can't
  show that the lines sit on the game's ground.
- The lines against the game's own data: the arrow barriers that each race's layout puts beside its track stand
  along the stage's line (2 to 5 m outside the track's edge at the middle one), and each line runs through the
  race's checkpoints in their order.
- In GTA VI itself: 0.1.0 loaded and showed its menu on December 23. 0.3.0 and 0.4.0 were driven on December 24.
  0.5.0, 0.6.0 and 0.6.1 have not been seen in the game yet.
- `make-voice.ps1` was checked for mistakes in its wording and its trimming of silence was run, but its speech part
  needs Windows and was not run.

## Files

| File | What it is |
| --- | --- |
| `main.lua` | the mod |
| `stage.lua`, `geom.lua` | stages: reading a file, following the line, writing a recording |
| `notes.lua` | pace notes |
| `rally.lua` | rival times, points, the forecast |
| `perf.lua` | the performance check's sums |
| `hud.lua` | the display |
| `courses.lua` | the list of stages, rallies and the championship |
| `config.lua` | settings |
| `make-voice.ps1` | makes the co-driver's voice |
| `stage-ac-*.lua` | the eight stages that come with the mod |
| `stage-<id>.lua` | a stage you recorded |
| `NOTICE.txt` | where the stages' lines and the tools come from |
| `voice.lua`, `v-*.wav` | the voice, once made |

ViceRally is a fan-made mod. It is not made by, endorsed by or affiliated with Rockstar Games or Take-Two
Interactive. Grand Theft Auto and GTA are their trademarks.
