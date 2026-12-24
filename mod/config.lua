-- ViceRally's settings. Change a value and save: ViceHook loads the mod again by itself.
-- The settings the menu shows (Settings, and the rows on the Time attack and Rally pages) are kept by the menu once
-- you change them there, and then win over this file.
return {
  -- ---- buttons
  key_menu = "DELETE",         -- the keyboard key that opens the menu. "" for none. Any name ViceHook knows: a letter,
                               -- F1 to F24, NUMPAD0 to NUMPAD9, INSERT, DELETE, HOME, END, PAGEUP, PAGEDOWN. Delete is
                               -- the one key VODKA, ViceMenu and the well-known trainers leave alone (see the README)
  pad_menu = "rb+up",          -- on the pad: hold R1, then D-pad up, for half a second. The same shuts it. D-pad
                               -- up is the game's phone: while R1 is held the game's phone control is switched off,
                               -- and a phone that comes out with the menu all the same is put away again. Left,
                               -- right and down with R1 are other menus' (Kerosene, ViceMenu and Vice Shift, Vice
                               -- Wheelie)
  pad_reset = "rb+ls",         -- held in a stage: R1 and L3. Rally: back on the road, +10 s. Time attack: the stage
                               -- again. In a recording: finish and save
  hold_ms = 500,               -- how long those buttons are held, in ms
                               -- buttons: a b x y lb rb up down left right ls rs, joined with +

  -- ---- the display
  hud = 1,                     -- 1 clock and pace notes, 2 pace notes only, 3 neither (the start lights, messages and
                               -- the result stay)
  hud_scale = 1.0,             -- its size, 0.6 to 1.6
  look = 1,                    -- its colours, and the menu's: 1 ViceRally's own (rally dust: orange and gold),
                               -- 2 Vice Shift's (sunset pink), 3 Vice Wheelie's (sea green)
  hud_outline = true,          -- the big letters with a dark outline and a fade, as in Vice Shift. false: plain
                               -- letters, should the outlined ones not show on your ViceHook
  clock_x = 0.02, clock_y = 0.03,   -- the clock's top left corner, as parts of the screen (Vice Shift's gear panel is
                                    -- at the bottom right, Vice Wheelie's dial right of the middle)
  notes_x = 0.5, notes_y = 0.04,    -- the middle of the pace notes' top edge
  menu_x = 0.04, menu_y = 0.14, menu_w = 0.30,

  -- ---- pace notes
  notes = true,                -- pace notes on
  call_lead = 3,               -- how early a note is called: 1 (2.4 s ahead) to 5 (5.6 s ahead). A corner the car
                               -- has to brake for is called earlier than that, and so is a row of notes
  call_order = "number",       -- "number": 6 right. "direction": right 6. After it comes the way to the next note:
                               -- into, and, or the metres (6 right 200)
  voice = true,                -- the co-driver's voice, once make-voice.ps1 has made it (see the README)
  voice_volume = 0.9,

  -- ---- finding the way
  map_dots = true,             -- the next two checkpoints of the stage as dots on the minimap

  -- ---- a stage
  drive_rally = true,          -- in a rally you drive to each start, which is marked on the map. false: the car is
                               -- put on the start line
  drive_attack = false,        -- the same for Stage and time attack
  countdown = 5,               -- seconds of start lights, 3 to 10
  repair_service = true,       -- a rally starts with the car repaired and a service repairs it. Between other
                               -- stages the damage stays
  repair_start = true,         -- Stage and time attack: the car is repaired each time a stage is started, the
                               -- first time and again. Being put back on the road never repairs it
  rally_restarts = false,      -- true: a stage of a rally may be started again
  auto_menu = true,            -- after the finish the menu opens once the car has stopped
  place_lift = 0.35,           -- metres over the recorded height from which the car is put down

  -- ---- rivals
  rival_pace = 1,              -- 1: rivals' times are set against your own best on a stage, once you have one.
                               -- 2: always against the stage file's reference time
  level = 2,                   -- the field: 1 Clubman, 2 National, 3 World

  -- ---- weather: the game's own, set when a stage begins and given back after
  weather_attack = "keep",     -- Stage and time attack: "keep" (as it is), "random", or sunny clear highpressure
                               -- mixed fog heavyfog rain thunder lightning tropical hurricane
  weather_rally = "forecast",  -- a rally: "forecast" (each stage has its own), "keep", or one of the names above

  perf_log = false,            -- true: the mod's own cost is written to ViceHook.log every ten seconds of a stage
  perf_turns = 6,              -- the menu's Performance check: turns each way, 5.5 s a turn (6 is about a minute)
}
