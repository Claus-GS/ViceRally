# Changelog

## 1.1.0

The cameras of ViceUnleashed 1.7.0, in a stage and outside one. The stages are as they were.

- **Smooth switching.** From one view to the next the picture glides instead of cutting: the game's own camera, the drift
  camera, the seat, the hood, the bumper, and as you get in and out. On the way into first person the camera moves in to
  your head first and then switches. **Camera, Smooth switching** sets how long it takes. 0 is a cut, as before.
- **The drift camera comes in as softly as it leaves.** It begins looking the way the picture already looks and swings
  round the car to its own place, where it used to turn there in a third of a second.
- **The cameras keep out of walls, roofs and the ground.** With a wall behind you the camera slides forward at its own
  height, under a low ceiling it comes down, and a wall beside it nudges it away. It goes in quickly and back out gently.
  Lamp posts and people don't move it. **Camera, Avoid walls** switches it off. Needs ViceHook 0.32 or newer.
- **The drift camera fits what you drive.** On a truck or a van it sits further back and higher, on a tiny car a little
  nearer. On a normal car it is as it was. **Fit to vehicle** on the car camera's page switches it off.
- **Turn the drift camera all the way round.** The right stick used to snap the view to the left or the right. Now it turns
  the camera round the car, up and down, as far and as slowly as you push it, and a moment after you let go the view comes
  back behind the car. R3 still looks behind.
- **The look behind is smooth.** R3 swung the drift camera half a turn round the car in half a second, with all its force
  from the first frame. It takes a little longer now, sets off softly and comes in softly, and the view when backing up
  does the same. It starts back the moment you let go of R3 and goes all the way, also with your thumb still on the stick.
  From the seat, the hood and the bumper the game cut to its view behind and back; the picture turns round to it now.
  **Smooth switching** sets the pace of both.
- **Guns in every view.** With **Clutch** off L1 is the game's own: take a gun out and the camera stays. The view moves up
  over the roof, the right stick turns slower, and while you fire it stays where you aim. It works from the seat, the hood
  and the bumper too. With the clutch on L1, L1 is the clutch and a gun left out is put away, as before. **Camera, Swing
  and field of view** has **Look speed** and **Aim speed**.
- **Cameras on bikes and in boats.** R1 + R3 goes through them there too, and each kind of vehicle remembers its own. On a
  bike: the game's own, the drift camera, and first person as a rider's view, with the horizon taking a third of the bike's
  lean. In a boat: the game's own, a boat camera, first person, and the bow.
- **The in-car view moves by inertia.** A new preset, **Inertia**, and the one the mod comes with now. Your head is a weight
  on your neck: it comes round after the car, leans out of a corner, goes forward under braking and dips over bumps, and in
  a slide the view swings to where the car goes. The presets from before (Assetto Corsa's NeckFX) are still there, with your
  own values in them. If you had picked one of those, Inertia is picked for you once, and yours is a few steps along.
- **The in-car view is smoother.** A new **Smoothing** slider, in every preset. 0 is as it was.
- **The hood and bumper cameras are fixed to the car.** Nothing swings there.
- **A simpler menu: every setting is in one place.** Everything about a camera is under **Camera**, with a page each for cars,
  bikes and boats. A switch and its slider are one row, and all the way left is off: **Rumble**, for every rumble of the mod,
  and **Number of gears**, where all the way left is each car's own. **Screen** is two rows, **Dial** and **Score**. km/h or
  mph and the rumble are under **Options**. Your saved settings stay as they are.

## 1.0.1

- **ViceRally is one word now**, in the menu and everywhere else, like my other mods. Nothing else has changed.

## 1.0.0

- The first release: eight stages, a championship, time attack, stages you record yourself, pace notes with a recorded
  co-driver's voice, and the time of day, the weather and the road to pick.
- Manual gears, the ignition key, the drift camera and the in-car view are built in.
- It works next to ViceShift, ViceWheelie, ViceManual, ViceDrag and ViceDriftCam, in any mix.

## 0.6.1

The note cards, redrawn for the kinds of notes 0.6.0 brought. Only the display changed. Passed its offline tests;
not yet in the game.

- **Cautions no longer cover the number.** On four kinds of note ("4, small jump", "4, tightens 3", "3, tightens 2",
  "5, long, tightens 3, over crest") the red triangle lay on the corner's number. The triangles now stand in the
  card's top right corner, clear of it.
- **Plus and minus numbers are a quarter bigger**, and the corner's arrow bends a little less for a plus and a
  little more for a minus.
- **Junctions point to the side to keep.** The other way is faint and barred. Before, "keep left" and "keep right"
  had the same sign.
- **Small jump, jump and big jump each have a sign.** A small jump had the one for an unknown hazard.
- "Small jump" and "bad camber" are in the colour of the road's other words.
- `.gitattributes` keeps `make-voice.ps1`'s line endings, so a fresh clone builds.
- Tests: 184 (180 before); the four new ones look at every note of the eight stages on its card.

## 0.6.0

Asked for on December 24: the junction calls back in the notes without the arrow boards, and pace notes as full
as real ones. Passed its offline tests; not yet in the game.

- **Junction calls are back.** "Junction, keep left" or "keep right" 15 m before each place where a way of the
  track leaves the stage's way: 44 calls on the eight stages, both directions counted, where 0.3.0 and 0.4.0 had
  them. The arrow boards stay out.
- **Plus and minus.** A corner in the fastest third of its number's radii is a plus, one in the slowest third a
  minus: "4 minus right", `4-` on the card.
- **Distances in tens.** After a note: "into" under 15 m (20 before), "and" under 30 m (40 before), then 30, 40,
  50, 60, 70, 80, 100, 120, 150, 200, 250, 300, 350, 400, 450, 500 and the hundreds (before: 50, 70, 100, 150, 200
  and on).
- **Crests and jumps by what they do to a car.** A brow is named from how light a quick car gets over it: a
  crest (a quarter of its weight, or the road falls away behind it), a small jump (0.7), a jump (the wheels leave
  the ground), a big jump (1.8). Before, the name came from the brow's shape alone, so a sharp brow in a slow
  place was a jump and a round one on a fast straight only a crest. A brow too gentle to matter is no longer
  called. A dip is called where the road sags or a fast car is pressed into the foot of a hill.
- **Cautions in three strengths**, from what follows the car going light: caution, double caution, triple
  caution. A big jump is a caution of its own.
- **Narrows**, on the eight stages: where the track file's own width falls to 6.5 m or less from at least 1.67
  times that.
- **Bad camber**, on Red Canyon Run, Farm Tour, Golf Tour and Log Jam: a corner of 4 or slower whose inner edge
  stands higher than its outer one by a tenth of the width. The other four track files give their edges no
  heights, so nothing can be said there.
- **Finish**: the last call of every stage.
- The guide lists every call with its rule and its source, and what the notes can't call because no game file
  holds it (the surface, what stands at the road, what can be cut, bumps, what hides the road). Those words can be
  added to a stage's file by hand, as before.
- A stage you recorded before keeps its notes. One you record now gets the new calls that come from a line.
- Measured again on the eight stages at four paces: every call at least 3 seconds before its corner and 1.8
  seconds before the braking for it.
- From the display's redesign: the standings are set in columns; a menu line too long for its room is drawn
  smaller; the performance check's plate no longer lies over the menu on 4:3 screens; two tips that sat on the
  wrong rows are right.
- Tests: 180 (168 before). The test that drives the eight stages for the notes' timing, and the one for
  their checkpoints, ran over none of them since 0.4.0 (a mistake in the tests' own list of stages). They run
  now, and pass.

## 0.5.0

Asked for after the first drive of 0.4.0 (December 24). Passed its offline tests; not yet in the game.

- **Performance check** (menu). The game's frame rate with ViceRally working and with it doing nothing, turn about
  on the same drive: about a minute by default, in turns of five and a half seconds. In a turn with the mod doing
  nothing it asks nothing of the game and draws nothing. The result stands on the screen and stays on the menu's
  page: frames a second and milliseconds a frame each way, the difference, how much the drive alone differs from
  turn to turn, and ViceHook's meter for the mod's own time. A stage it ran on keeps no time. Not in a rally.
- **Repairs.** The car is repaired at every start of a stage in Stage and time attack: from the menu (new), and
  when the stage is started again, run again or run the other way (as before). Being put back on the road never
  repairs it (as before). A rally now starts with the car repaired; its services repair it (as before), and
  between other stages the damage is carried. A rally stage started again, where the setting allows it, starts
  repaired. The engine's health is set with the body. The setting `repair_restart` is now `repair_start` (the old
  name is still read).
- **The phone.** R1 and D-pad up brought the game's phone up with the menu. While R1 is held the game's phone
  control is now switched off; and a phone that comes out with the menu all the same is put away with the game's
  own cancel. D-pad up without R1 opens the phone as ever. The log gets a line each time the buttons open the menu.
- The menu's buttons now open it at any speed (standing still was needed before). Moving, the D-pad, Cross and
  Circle are kept from the game only from the frame the arrow is down as well.
- The display is drawn before the menu, so the menu is on top where the two meet.
- **Record your own stage** lists your own slots only (and a course whose file is missing), so the page fits the
  window with every slot recorded. A stage that came with the mod is no longer offered for recording over.
- The guide said R1 + L3 starts the stage again in Stage. It puts the car back on the road there (+10 s), as in a
  rally; in time attack it starts the stage again. The guide is corrected, the mod is as it was.
- From the display's redesign: with the menu open, the clock, the notes, the start lights, a message and the
  result card make room for it (they lay over it before, the result card over its right edge); a message stands
  over the result card at every display size; on a 4:3 or 5:4 screen the menu is as wide against its letters as on
  16:9 (its tips and longer rows ran past its edge); the performance page's card plots every turn's frame rate.
- The result card no longer says "Stop the car: the menu opens" once the menu is open.
- Tests: 168 (139 before).

## 0.4.1

After the first drive of 0.4.0 (December 24). Passed its offline tests; not yet in the game.

- The arrow boards are gone, all of them: at sharp corners and at junctions. `boards.lua`, the setting "Arrow
  boards at junctions and sharp corners", `boards` and `board_lead` in `config.lua`, and the boards in the stage
  files are removed. If you update by hand, delete `boards.lua` from the mod's folder. The mod reads no camera
  again and draws nothing in the world.
- The junction calls are gone from the eight stages' notes ("junction, keep left"). Where a track splits, the
  minimap dots are on the stage's way.
- Kept from 0.4.0: when a note is called, the distance after every note ("6 right 200"), number first, and the
  two minimap dots.
- The display: with the display set big or the window narrow, the note strip ran over the clock. Now it begins
  beside the clock, and is made smaller where there is no room. By the "Redesign ViceRally UI" work.
- `ViceHook.log` gets one line when a stage is started, finished or reset to the road, and what was seen when a
  run ends with "the car was moved" (how far, in how long, at what speed).
- Tests: 139.

## 0.4.0

After the first drive of 0.3.0 (December 24): the stages ran, but it was hard to tell where to go. Passed its
offline tests; not yet in the game.

- When a note is called now fits the car, not only its speed at that moment. A corner the car has to brake for is
  called earlier (0.6 of the lead is left before the braking has to begin), a car that is gathering speed gets its
  call sooner, notes called together come a third of a second earlier for each one more, and a note behind a
  slower corner waits until the car is nearly through that corner. Measured on the eight stages at four paces,
  the least time from a call to its corner went from 2.8 to 3.0 seconds and to the braking for it from 1.5 to 1.8;
  for nine calls in ten from 3.1 to 3.9 and from 2.0 to 2.7.
- After every note stands the way to the next one, as a rally's notes have it ("6 right 200"): into, and, or the
  metres, big, also after the last card on the strip. Before, the distance only showed once the next note had been
  called.
- The big card is the note still to come: a card makes way for the next 10 m into its corner once the next is on
  the strip. A card that is alone stays to the end of its corner.
- A corner is now called number first, "6 right", as the mod comes. Settings has "right 6".
- Arrow boards (`boards.lua`): a yellow chevron board on the outside of every corner that is a 3 or slower, and a
  long arrow in the mouth of the wrong road at a junction. Drawn over the picture in the perspective of the camera
  the game shows, at the track's own edge on the eight stages; only from where the road lets the car see them.
  Nothing is put into the world.
- Minimap dots: the next two checkpoints of the stage and no more. On the eight stages they are the race's own
  checkpoints, read from the game's track files.
- The stage files hold their boards and checkpoints for both directions (`boards`, `checkpoints`). A stage you
  recorded gets its boards from its line and a dot every 300 m.
- The display: long words on a note card were cut short ("very long, tightens 3, ov.."). Now they go on one or two
  lines, by the "Redesign ViceRally UI" work.
- Settings: "Arrow boards at junctions and sharp corners" and "Minimap dots". `config.lua`: `boards`,
  `board_lead`, `map_dots`.
- Tests: 144.

## 0.3.0

Passed its offline tests; not yet in the game.

- The stages are now the tracks of the game's own Animal Crackers off-road races, eight of them: Wetlands Circuit
  and Landfill (Big Pine), Red Canyon Run and Farm Tour (Grayson), Golf Tour and Log Jam (Ranchers), Strip Mine and
  Mountainside (Redshaw's). 3.7 to 7.3 km each. Their lines and widths are the game's own track files' points, and
  their names are the ones the game's race script and text give those tracks (see NOTICE.md). Pace notes are
  drafted from the lines, with a junction call before each of the game's side tracks.
- Every Thrillbilly Mud Club stage is gone (Trash Dash, Sludge Rush, Dirt Slam, Muck Scramble, Hog Hustle, Big Mud,
  Figure 8 Blitz), with the rallies built on them. If you update by hand, delete the old `stage-mc-*.lua` files
  from the mod's folder. Times set on them are no longer shown.
- The rallies are Animal Crackers Rally, Backroads Reverse Rally, Redshaw's Hill Rally and Leonida Dirt Finale; the
  season is the four in that order.
- The display, second version, by the "Redesign ViceRally UI" work in the brown "rally dust" look:
  - Clock: big outlined digits that stand still while they count, the stage's name, a penalty chip, a bar of 40
    segments with the splits and a finish flag.
  - Pace notes: the next note is a big card with a curved arrow for its grade, later ones smaller; signs for
    crest, dip, jump, bump, water, narrows, junction, bridge, finish, straight, brake, caution and keep left or
    right; the distance to the next note between the cards.
  - Start lights on a gantry, messages on plates with a sign, a result card with a checkered band, the place as a
    medal and the course's outline.
  - Menu: a "VICE RALLY" bar, switches and sliders, a tip line for every row, and beside a stage's page a card
    with the course's outline, its layout, direction and your best time.
- Fixed: two rows of the Settings page showed another row's tip.
- Tests: 128.

## 0.2.0

After the first drive in the game (0.1.0, December 23, under VODKA 0.9 with ViceHook 0.24.0, ViceShift 1.6.0 and
ViceWheelie 1.2.0). Passed its offline tests; not yet in the game.

- The menu's buttons no longer clash with ViceShift or the game:
  - One press is one step. A press still down as a page came up counted again on that page: Circle went back
    through every page and shut the menu, Cross could pick twice.
  - Circle in the menu no longer shifts ViceShift up. The mod tells ViceShift its menu is open the way ViceMenu
    does (`menu_opened`, `menu_closed`).
  - The press that shuts the menu no longer goes on into the game or ViceShift: the menu's buttons and keys stay
    out of the game until they are let go. Escape that shuts the menu no longer opens the pause menu.
  - The menu opens with R1 first, then D-pad up, standing still, and from the moment R1 is down the game does not
    get the D-pad, so the phone stays away. Moving, the buttons do nothing. The same buttons shut the menu.
  - The result's menu, which opens by itself once the car stands, ignores presses in its first 0.4 seconds.
- A new look by the "Redesign ViceRally UI" work, to sit beside ViceShift and ViceWheelie: glass panels with a
  rim, big outlined letters, round start lights, a tinted menu with a tip line at its foot. **Colours** on the
  Settings page picks one of three looks (`look` in `config.lua`); `hud_outline = false` gives plain letters.
- With no stage on the mod now looks at the pad every frame (it was every sixth), to see R1 go down in time.
- Tests: 124. The new ones press the pad as a thumb does and model the game and ViceShift's gearbox.

## 0.1.0

The first version. Passed its offline tests; not yet run in the game.

- Seven stages come with the mod, at the Thrillbilly Mud Club: Trash Dash, Sludge Rush, Dirt Slam, Muck Scramble,
  Hog Hustle, Big Mud and Figure 8 Blitz. Their lines are the ones the game's own racers follow there, read from the
  game's files by the Florinida Research Library (see NOTICE.md), with drafted pace notes and junction calls. Not
  yet driven in the game.
- Stages are lines in files (`stage-<id>.lua`), run in both directions, laps as one timed lap. Strip Mine and
  Mountainside (Mount Kalaga) and eight free spots are slots to record.
- The menu: Stage, Championship or Time attack, then which one, then Conditions, then Start.
- Stage: one run of one stage against eleven generated rivals, with a place.
- The recorder, for stages of your own: drive a road once, and the line, split points, a reference time and a draft
  of the pace notes are written for both directions.
- Time attack: start lights, jump start penalty, split times, a running gap to your best, bests per stage,
  direction, weather (dry or wet) and car.
- Rally: stages in order against eleven generated rivals at three levels, driving to each start, a service, a power
  stage, retirements, standings. Kept between sessions. Four rallies: Frogswater Mud Rally, Thrillbilly Reverse
  Rally, Kalaga Hill Rally (once recorded) and Leonida Dirt Finale.
- Championship: a season of the rallies with points and a table, or one rally on its own.
- Pace notes: the numbered system, a note strip with arrows, "left 4" or "4 left", five settings for how early a
  note is called, and a co-driver's voice from sound clips (`make-voice.ps1` makes them from a Windows voice).
- Weather: the game's own eleven kinds per stage, random, or a rally forecast; the weather from before is given back.
- Realism settings: drive to the start, damage kept between stages, no restarts in a rally, three levels of display.
- Made to run beside ViceShift and ViceWheelie: no forces, speed limits or cameras, its own buttons, screen places
  and event names.
- The menu is on Delete and on R1 + D-pad up, held: the key and the buttons that VODKA 0.9.2, ViceMenu and seventeen
  other mods and trainers were found to leave free. Both can be changed in `config.lua`.
