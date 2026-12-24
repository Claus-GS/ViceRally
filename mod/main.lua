-- ViceRally: rally stages, time attack and a championship on the dirt roads GTA VI already has.
--
-- A stage is a road that was driven once with the recorder: its centre line, split points and pace notes are in a
-- stage-<id>.lua file beside this one. The mod times the car you drive along it, reads the notes out ahead of you,
-- and sets rival times against yours. It changes nothing about how a car drives: no forces, no speed limits, no
-- cameras, nothing spawned and nothing drawn in the world. Gears and cameras stay with Vice Shift.
--
-- What it costs: with no stage on, one look at the pad every sixth frame (for the menu's buttons) and nothing else.
-- In a stage, a frame reads the game's clock, the car's place and its speed, does a handful of sums, and draws
-- each piece of the display with one call (hud.lua).
local TAG, VERSION = "ViceRally", "0.6.0"

local stage = require("stage")
local notes = require("notes")
local rally = require("rally")
local hud = require("hud")
local perf = require("perf")

local floor, sqrt, abs = math.floor, math.sqrt, math.abs
local N = vh.native

local HAS = {
  layers = vh.has("layer_begin") and vh.has("draw.layer"),
  draw = vh.has("draw.rect") and vh.has("draw.text") and vh.has("draw.poly"),
  ui = vh.has("ui.window"), pad = vh.has("pad"), game_time = vh.has("game_time"),
  audio = vh.has("audio.play"), playing = vh.has("audio.playing"), claim = vh.has("input_claim"),
  marker = vh.has("marker_add"), joaat = vh.has("joaat"), screen = vh.has("screen"), perf = vh.has("perf"),
  emit = vh.has("emit"), on = vh.has("on"), unload = vh.has("on_unload"), page = vh.has("page"),
  model = vh.has("model_key") and vh.has("model_name"), key_down = vh.has("key_down"),
  block = vh.has("block_input"), mouse = vh.has("mouse"), keep = vh.has("keep") and vh.has("kept"),
}

-- ---- settings ---------------------------------------------------------------------------------------------------

-- config.lua (beside this file) can change any of these; the ones the menu shows are kept in the mod's store and
-- win over the file once they are changed there.
local DEFAULTS = {
  key_menu = "DELETE",     -- the keyboard key that opens the menu ("" for none)
  pad_menu = "rb+up",      -- the pad buttons held to open it: R1 and D-pad up
  pad_reset = "rb+ls",     -- held in a stage: back on the road (+10 s) or the stage again; R1 and L3
  hold_ms = 500,           -- how long the buttons are held
  menu_x = 0.04, menu_y = 0.14, menu_w = 0.30,
  hud_scale = 1.0, clock_x = 0.02, clock_y = 0.03, notes_x = 0.5, notes_y = 0.04,
  hud = 1,                 -- 1 clock and notes, 2 notes only, 3 neither (the start lights, messages and results stay)
  notes = true,            -- pace notes
  call_lead = 3,           -- 1 to 5: how early a note is called (2.4 to 5.6 seconds ahead, more for a slow corner)
  call_order = "number",   -- "number": 6 right. "direction": right 6
  map_dots = true,         -- the next two checkpoints as dots on the minimap
  voice = true,            -- the co-driver's voice, when voice.lua and its clips are in the folder
  voice_volume = 0.9,
  drive_rally = true,      -- in a rally you drive to each start (it is marked on the map); false: the car is put there
  drive_attack = false,    -- the same for time attack
  countdown = 5,           -- seconds of start lights
  repair_service = true,   -- a rally starts with the car repaired, and its services repair it
  repair_start = true,     -- Stage and Time attack: the car is repaired each time a stage is started
  perf_turns = 6,          -- the performance check: turns each way, 5.5 s a turn (6, 12, 24: 1, 2, 4 minutes)
  rival_pace = 1,          -- 1: rivals are set against your best time on a stage once you have one. 2: the file's
  level = 2,               -- 1 Clubman, 2 National, 3 World
  rally_restarts = false,  -- a stage of a rally may be started again
  weather_attack = "keep", -- time attack's weather: "keep", "random", or a type's id (rally.lua)
  weather_rally = "forecast", -- a rally's: "forecast", "keep", or a type's id
  auto_menu = true,        -- after the finish, the menu opens once the car has stopped
  place_lift = 0.35,       -- metres over the recorded height that the car is put down from
  perf_log = false,        -- the mod's own cost in ViceHook.log every ten seconds of a stage
  look = 1,                -- the colours: 1 the mod's own, 2 Vice Shift's, 3 Vice Wheelie's (hud.LOOKS)
  hud_outline = true,      -- the big letters outlined, as in Vice Shift
}
local MENU_KEYS = {"hud", "notes", "call_lead", "call_order", "map_dots", "voice", "voice_volume",
  "drive_rally", "drive_attack",
  "countdown", "repair_service", "repair_start", "rival_pace", "level", "rally_restarts", "weather_attack",
  "weather_rally", "auto_menu", "hud_scale", "look", "perf_turns"}
local LEADS = {2.4, 3.2, 4.0, 4.8, 5.6}

local cfg = {}
for k, v in pairs(DEFAULTS) do cfg[k] = v end

local function log(text) vh.log(TAG .. ": " .. tostring(text)) end

local function readConfig()
  local okRead, text = pcall(vh.read_file, "config.lua")
  if not okRead or type(text) ~= "string" then return end
  local f, err = load(text, "=config.lua", "t", {})
  if not f then return log("config.lua is not used: " .. tostring(err)) end
  local ok, t = pcall(f)
  if not ok or type(t) ~= "table" then return log("config.lua is not used: it must return a table") end
  for name, v in pairs(t) do
    local k = name == "repair_restart" and "repair_start" or name  -- (its name up to 0.4.1)
    if DEFAULTS[k] == nil then
      log("config.lua: there is no setting \"" .. tostring(k) .. "\"")
    elseif type(v) ~= type(DEFAULTS[k]) then
      log("config.lua: " .. k .. " must be a " .. type(DEFAULTS[k]))
    else
      cfg[k] = v
    end
  end
end
readConfig()

local saved = vh.store.get("cfg", {})
if type(saved) ~= "table" then saved = {} end
for _, k in ipairs(MENU_KEYS) do
  if saved[k] ~= nil and type(saved[k]) == type(DEFAULTS[k]) then cfg[k] = saved[k] end
end
if saved.repair_start == nil and type(saved.repair_restart) == "boolean" then  -- (its name up to 0.4.1)
  cfg.repair_start = saved.repair_restart
end

local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end
cfg.call_lead = clamp(floor(cfg.call_lead), 1, 5)
cfg.countdown = clamp(floor(cfg.countdown), 3, 10)
cfg.level = clamp(floor(cfg.level), 1, #rally.LEVELS)
cfg.hud = clamp(floor(cfg.hud), 1, 3)
cfg.rival_pace = clamp(floor(cfg.rival_pace), 1, 2)
cfg.hud_scale = clamp(cfg.hud_scale, 0.6, 1.6)
cfg.look = clamp(floor(cfg.look), 1, #hud.LOOKS)
cfg.hold_ms = clamp(cfg.hold_ms, 200, 3000)
cfg.perf_turns = clamp(floor(cfg.perf_turns), 2, 60)

local function keep(key, value)
  if cfg[key] == value then return false end
  cfg[key] = value
  saved[key] = value
  vh.store.set("cfg", saved)
  return true
end

-- The pad's buttons by the names config.lua uses: what a player calls each, and winuser.h's VK_GAMEPAD_* code
-- (for vh.input_claim, which puts the mod's buttons on ViceMenu's "Keys in use" page).
local BUTTONS = {
  a = {"Cross", 0xC3}, b = {"Circle", 0xC4}, x = {"Square", 0xC5}, y = {"Triangle", 0xC6},
  rb = {"R1", 0xC7}, lb = {"L1", 0xC8}, up = {"D-pad up", 0xCB}, down = {"D-pad down", 0xCC},
  left = {"D-pad left", 0xCD}, right = {"D-pad right", 0xCE}, ls = {"L3", 0xD1}, rs = {"R3", 0xD2},
}
-- The buttons a menu's window is worked with: the only ones a Lua mod can keep from the game (vh.block_input).
local NAV = {"a", "b", "up", "down", "left", "right"}
local IS_NAV = {a = true, b = true, up = true, down = true, left = true, right = true}
-- "rb+up" as a list of buttons, with .text ("R1 + D-pad up") and .codes. A combo with one of the menu's buttons in
-- it and another button beside: .lead is the others (R1), .leadText and .navText their names ("R1", "D-pad up").
local function combo(text, what)
  if type(text) ~= "string" or text == "" then return nil end
  local list, names, codes, lead, leads, navs = {}, {}, {}, {}, {}, {}
  for b in text:lower():gmatch("[^+%s]+") do
    if not BUTTONS[b] then
      log(what .. ": \"" .. b .. "\" is not a pad button (a b x y lb rb up down left right ls rs)")
      return nil
    end
    list[#list + 1], names[#names + 1], codes[#codes + 1] = b, BUTTONS[b][1], BUTTONS[b][2]
    if IS_NAV[b] then
      navs[#navs + 1] = BUTTONS[b][1]
    else
      lead[#lead + 1], leads[#leads + 1] = b, BUTTONS[b][1]
    end
  end
  if #list == 0 then return nil end
  list.text, list.codes = table.concat(names, " + "), codes
  if #navs > 0 and #lead > 0 then
    list.lead, list.leadText, list.navText = lead, table.concat(leads, " + "), table.concat(navs, " + ")
  end
  return list
end
local COMBO = {menu = combo(cfg.pad_menu, "pad_menu"), reset = combo(cfg.pad_reset, "pad_reset")}
-- How the menu is opened, in words: "hold R1, then D-pad up; or DELETE".
local function menuHow()
  local c = COMBO.menu
  local pad = c and (c.lead and ("hold " .. c.leadText .. ", then " .. c.navText) or (c.text .. " held")) or nil
  local key = cfg.key_menu ~= "" and cfg.key_menu or nil
  if pad and key then return pad .. "; or " .. key end
  return pad or key or "ViceMenu's ViceRally page"
end

-- ---- the mod's state --------------------------------------------------------------------------------------------

local S = {
  state = "idle",   -- idle, travel, placing, ready, count, run, done, rec
  frame = 0, menu = false, page = "main", failed = false,
}
local RUN        -- the stage that is on (from its start to the result's dismissal)
local PERF       -- a performance check that is on (nil otherwise: one look at it a frame is all it costs then)
local REC        -- a recording that is on
local RALLY      -- a rally that is on: kept in the store, so it lasts through a reload and a restart of the game
local CHAMP      -- a championship that is on: the same
local WEATHER = {set = false}
local VOICE = {ok = false, has = {}, queue = {}, at = 1, busy = false}

local function gameMs()
  if HAS.game_time then return vh.game_time() end
  return N("MISC::GET_GAME_TIMER")
end

local function emit(name, value)
  if HAS.emit then pcall(vh.emit, "vicerally:" .. name, value) end
end

local function setState(state)
  if S.state == state then return end
  S.state = state
  emit("state", {state = state, stage = RUN and RUN.st.id or nil, mode = RUN and RUN.mode or nil})
end

-- The car the player drives, and the player; nil on foot or as a passenger.
local function driving()
  local ped = N("PLAYER::PLAYER_PED_ID")
  if not ped then return nil end
  local car = N("PED::GET_VEHICLE_PED_IS_USING", ped, false)
  if not car then return nil end
  local driver = N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", car, -1)
  if driver ~= nil and driver ~= ped then return nil end
  return car, ped
end

local function carName(car)
  if not HAS.model then return "car", "car" end
  local ok, key = pcall(vh.model_key, car)
  if not ok or key == nil then return "car", "car" end
  local ok2, name = pcall(vh.model_name, key)
  return ok2 and type(name) == "string" and name ~= "" and name or "car", tostring(key)
end

-- The car made whole, the way Vice Shift's spawn point does it: the body, and the engine's health.
local function repair(car)
  pcall(N, "VEHICLE::SET_VEHICLE_FIXED", car)
  pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_HEALTH", car, 1000.0)
end

-- A message in the middle of the screen; seconds: how long (nil: until it is taken away).
local function say(text, color, sub, seconds)
  hud.message(text, color, sub)
  S.msgUntil = seconds and vh.ticks() + seconds * 1000 or nil
end
local function unsay() hud.message(nil) S.msgUntil = nil end

local function ordinal(n)
  local t = n % 100
  if t >= 11 and t <= 13 then return n .. "th" end
  local u = n % 10
  return n .. (u == 1 and "st" or u == 2 and "nd" or u == 3 and "rd" or "th")
end

local function km(m) return ("%.1f km"):format(m / 1000) end

-- ---- weather ----------------------------------------------------------------------------------------------------

-- The game's own weather, set for a stage and given back after. One call when it is set and two when it is given
-- back: nothing is held frame by frame.
local function weatherSet(id)
  local w = rally.WEATHER_BY_ID[id]
  if not w or not w.game or not HAS.joaat then return false end
  if not WEATHER.set then
    local ok, was = pcall(N, "MISC::GET_PREV_WEATHER_TYPE_HASH_NAME")
    WEATHER.was = ok and math.type(was) == "integer" and was ~= 0 and was or nil
    WEATHER.set = true
  end
  N("MISC::SET_WEATHER_TYPE", vh.joaat(w.game), true, true, true, 0.0, true, false)
  WEATHER.id = id
  return true
end

local function weatherBack()
  if not WEATHER.set then return end
  WEATHER.set, WEATHER.id = false, nil
  if WEATHER.was then pcall(N, "MISC::SET_WEATHER_TYPE", WEATHER.was, true, true, true, 0.0, true, false) end
  pcall(N, "MISC::CLEAR_WEATHER_TYPE_PERSIST")
end

local function weatherName(id)
  if id == "forecast" then return "Forecast" end
  if id == "random" then return "Random" end
  local w = rally.WEATHER_BY_ID[id]
  return w and w.name or "As it is"
end

-- ---- the stages there are ---------------------------------------------------------------------------------------

local COURSES = {areas = {}, rallies = {}, championship = {name = "Championship", rounds = {}}, custom_slots = 8}
do
  local ok, t = pcall(require, "courses")
  if ok and type(t) == "table" then
    COURSES.areas = type(t.areas) == "table" and t.areas or {}
    COURSES.rallies = type(t.rallies) == "table" and t.rallies or {}
    if type(t.championship) == "table" and type(t.championship.rounds) == "table" then
      COURSES.championship = t.championship
    end
    if type(t.custom_slots) == "number" then COURSES.custom_slots = clamp(floor(t.custom_slots), 0, 12) end
  else
    log("courses.lua could not be read (" .. tostring(t) .. "): only your own slots are there")
  end
end

local CAT = {list = {}, by_id = {}, ready = false}

local function idOk(id) return type(id) == "string" and #id <= 24 and id:find("^[%l%d][%l%d%-]*$") ~= nil end

local function loadEntry(e)
  e.recorded, e.err, e.info = false, nil, nil
  local ok, text = pcall(vh.read_file, e.file)
  if not ok or type(text) ~= "string" then return end
  local raw, why = stage.parse(text)
  if not raw then e.err = why return end
  local info, why2 = stage.describe(raw)
  if not info then e.err = why2 return end
  e.recorded, e.info = true, info
  e.shape = hud.shape(raw.line, not info.loop and info.length or nil)  -- the course's outline, for the menu
  if e.custom and info.name then e.name = info.name end
end

local function catalog(again)
  if CAT.ready and not again then return CAT end
  CAT.list, CAT.by_id, CAT.areas = {}, {}, {}
  local function add(area, id, name, custom)
    if not idOk(id) or CAT.by_id[id] then
      return log("courses.lua: the course id \"" .. tostring(id) ..
        "\" is left out (small letters, digits, dashes; each once)")
    end
    local e = {id = id, name = type(name) == "string" and name or id, area = area, custom = custom,
               file = "stage-" .. id .. ".lua"}
    loadEntry(e)
    CAT.list[#CAT.list + 1] = e
    CAT.by_id[id] = e
    area.entries[#area.entries + 1] = e
  end
  for _, a in ipairs(COURSES.areas) do
    if type(a) == "table" and type(a.courses) == "table" then
      local area = {name = type(a.name) == "string" and a.name or "Courses", entries = {}}
      CAT.areas[#CAT.areas + 1] = area
      for _, c in ipairs(a.courses) do
        if type(c) == "table" then add(area, c.id, c.name, false) end
      end
    end
  end
  local own = {name = "Your own spots", entries = {}, custom = true}
  CAT.areas[#CAT.areas + 1] = own
  for i = 1, COURSES.custom_slots do add(own, "custom-" .. i, "Custom " .. i, true) end
  CAT.ready = true
  return CAT
end

-- The rallies that can be run: those of courses.lua, with the stages that are recorded, and one of your own spots.
local function rallyList()
  local cat = catalog()
  local out = {}
  local function push(id, name, stages)
    local list, missing = {}, 0
    for _, s in ipairs(stages) do
      local e = type(s) == "table" and cat.by_id[s.course]
      if e and e.recorded then
        list[#list + 1] = {course = e.id, reverse = s.reverse == true, service = s.service == true}
      else
        missing = missing + 1
      end
    end
    out[#out + 1] = {id = id, name = name, stages = list, missing = missing}
  end
  for _, r in ipairs(COURSES.rallies) do
    if type(r) == "table" and type(r.id) == "string" and type(r.stages) == "table" then
      push(r.id, type(r.name) == "string" and r.name or r.id, r.stages)
    end
  end
  local own = {}
  for _, e in ipairs(cat.list) do
    if e.custom and e.recorded then own[#own + 1] = {course = e.id, service = #own == 3} end
  end
  if #own >= 2 then push("custom", "Open Roads Rally", own) end
  return out
end

-- ---- records ----------------------------------------------------------------------------------------------------

local RECORDS
local function records()
  if not RECORDS then
    RECORDS = vh.store.get("records", {})
    if type(RECORDS) ~= "table" then RECORDS = {} end
  end
  return RECORDS
end

local function recordKey(id, reverse, wet)
  return id .. (reverse and "~r" or "") .. (wet and "~w" or "")
end

local function bestOf(id, reverse, wet)
  local r = records()[recordKey(id, reverse, wet)]
  return type(r) == "table" and type(r.best) == "table" and r.best or nil
end

-- A finished run goes in the records. Gives the best before it (ms, or nil) and whether this one beat it.
local function recordRun(R, total)
  local all = records()
  local key = recordKey(R.st.id, R.st.reverse, R.wet)
  local r = type(all[key]) == "table" and all[key] or {}
  if type(r.cars) ~= "table" then r.cars = {} end
  local old = type(r.best) == "table" and r.best.t or nil
  local new = not old or total < old
  if new then r.best = {t = total, splits = R.splits, trace = R.trace, car = R.car_name} end
  local mine = r.cars[R.car_key]
  if type(mine) ~= "table" or total < mine.t then r.cars[R.car_key] = {t = total, name = R.car_name} end
  all[key] = r
  vh.store.set("records", all)
  return old, new
end

-- ---- the co-driver's voice --------------------------------------------------------------------------------------

-- voice.lua names the clips there are: return {ext = "wav", clips = {"left", "right", "1", ...}}. Each clip is a
-- file v-<name>.<ext> in the mod's folder. With no voice.lua the notes are shown and not spoken.
local function voiceLoad()
  if not HAS.audio then return end
  local ok, text = pcall(vh.read_file, "voice.lua")
  if not ok or type(text) ~= "string" then return end
  local f = load(text, "=voice.lua", "t", {})
  local okRun, t = pcall(f or error)
  if not okRun or type(t) ~= "table" or type(t.clips) ~= "table" then
    return log("voice.lua is not used: it must return {ext = \"wav\", clips = {...}}")
  end
  VOICE.ext = type(t.ext) == "string" and t.ext:match("^%w+$") or "wav"
  VOICE.lengths = type(t.lengths) == "table" and t.lengths or {}
  local n = 0
  for _, name in ipairs(t.clips) do
    if type(name) == "string" and name:find("^[%w%-_]+$") then VOICE.has[name] = true n = n + 1 end
  end
  VOICE.ok = n > 0
  if VOICE.ok then log("the co-driver has " .. n .. " clips") end
end

local function voicePlayNext(now)
  local name = VOICE.queue[VOICE.at]
  if not name then
    VOICE.queue, VOICE.at, VOICE.busy, VOICE.id = {}, 1, false, nil
    return
  end
  VOICE.at = VOICE.at + 1
  local ok, id = pcall(vh.audio.play, "v-" .. name .. "." .. VOICE.ext, {volume = cfg.voice_volume})
  VOICE.id = ok and id or nil
  VOICE.until_ = now + (VOICE.lengths[name] or 380)
  if not VOICE.id then VOICE.until_ = now end
end

local function voicePump()
  local now = vh.ticks()
  if VOICE.id and HAS.playing then
    local ok, on = pcall(vh.audio.playing, VOICE.id)
    if ok and on and now < VOICE.until_ + 3000 then return end
  elseif now < VOICE.until_ then
    return
  end
  voicePlayNext(now)
end

-- A note's words are put in line to be said: the corner's own words as one clip where the voice has it.
local function voiceSay(words, nt)
  if not (VOICE.ok and cfg.voice) then return end
  local q = VOICE.queue
  if #q - VOICE.at > 14 then return end  -- (far behind: this call is dropped, so it never talks about corners gone by)
  local skip = 0
  for i, w in ipairs(words) do
    if skip > 0 then
      skip = skip - 1
    elseif nt and nt.combo and i == nt.corner_at and VOICE.has[nt.combo] then
      q[#q + 1] = nt.combo
      skip = nt.corner_n - 1
    elseif VOICE.has[w] then
      q[#q + 1] = w
    end
  end
  if not VOICE.busy and q[VOICE.at] then
    VOICE.busy = true
    voicePlayNext(vh.ticks())
  end
end

local function voiceStop()
  if VOICE.id then pcall(vh.audio.stop, VOICE.id) end
  VOICE.queue, VOICE.at, VOICE.busy, VOICE.id = {}, 1, false, nil
end

-- The notes just called are read out and sent to whoever listens.
local function readCalls(caller)
  local calls = caller.calls
  if #calls == 0 then return end
  for _, nt in ipairs(calls) do
    voiceSay(nt.words, nt)
    if nt.link then voiceSay({nt.link}) end
    emit("note", {text = nt.say, link = nt.link, d = floor(nt.d)})
  end
  caller.calls = {}
end

-- ---- moving the car ---------------------------------------------------------------------------------------------

local function freeze(car, on)
  pcall(N, "ENTITY::FREEZE_ENTITY_POSITION", car, on)
  S.frozen = on and car or nil
end

local function putCar(car, pos, rot)
  N("ENTITY::SET_ENTITY_COORDS", car, {x = pos.x, y = pos.y, z = pos.z + cfg.place_lift}, false, false, false,
    false, -1.0)
  N("ENTITY::SET_ENTITY_ROTATION", car, {x = rot.x, y = rot.y, z = rot.z}, 2, true)
  N("ENTITY::SET_ENTITY_VELOCITY", car, {x = 0.0, y = 0.0, z = 0.0})
  N("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", car, {x = 0.0, y = 0.0, z = 0.0})
end

local function markerOff()
  if S.marker then pcall(vh.marker_remove, S.marker) S.marker = nil end
end

-- The dots on the minimap: the next two checkpoints ahead of the car and no more (the finish is the last). A dot
-- goes as the car comes to within 8 m of it along the stage, and the one after the next comes up.
local function dotsOff()
  local d = S.dots
  if d then
    for i = 1, 2 do
      if d[i] then pcall(vh.marker_remove, d[i].id) d[i] = nil end
    end
  end
end

local function dots(R, s)
  local cps = R.cps
  local no = R.cpNo
  while cps[no] and cps[no] - 8 <= s do no = no + 1 end
  R.cpNo = no
  local d = S.dots
  if not d then d = {} S.dots = d end
  for slot = 1, 2 do
    local want = cps[no + slot - 1] and no + slot - 1 or nil
    local have = d[slot]
    if have and have.no ~= want then
      -- the second dot becomes the first as it is: only its colour changes
      if slot == 1 and d[2] and d[2].no == want then
        pcall(vh.marker_remove, have.id)
        d[1], d[2] = d[2], nil
        pcall(vh.marker_colour, d[1].id, "yellow")
        have = d[1]
      else
        pcall(vh.marker_remove, have.id)
        d[slot], have = nil, nil
      end
    end
    if want and not have then
      local pos = stage.place(R.st, cps[want])
      local okM, id = pcall(vh.marker_add, pos, "objective")
      if okM and id then
        d[slot] = {id = id, no = want}
        pcall(vh.marker_colour, id, slot == 1 and "yellow" or "grey")
      end
    end
  end
end

-- ---- the performance check -----------------------------------------------------------------------------------

-- What the game's frame rate is with the mod working and with it doing nothing, on the same drive (perf.lua has the
-- sums and the reasons). It runs in a stage of Stage or Time attack, whose time is then not kept. In a turn with
-- the mod doing nothing the frame ends at the top of the mod's frame function: the clock is looked at, and that is
-- all. The same look is taken in the turns with the mod working, so the measuring weighs on both the same. The
-- game's count of frames is read at a turn's two ends only.

local function frameCount()
  local ok, n = pcall(N, "MISC::GET_FRAME_COUNT")
  return ok and type(n) == "number" and n or nil
end

-- The last check's finding (kept in the store), or nil.
local function perfLast()
  if S.perf == nil then
    local r = vh.store.get("perf", nil)
    S.perf = perf.valid(r) and r or false
  end
  return S.perf or nil
end

-- The stage is picked up where the car is now, after a turn in which it was not followed: the line is searched
-- for the car as far on as it can have got, and the notes it came past are passed over (notes.update does that).
local function perfResume(R)
  local okP, pos = pcall(N, "ENTITY::GET_ENTITY_COORDS", R.car, true)
  if not okP or type(pos) ~= "table" then return end
  local now = gameMs()
  local cur = R.cur
  cur.on, cur.off, cur.ox, cur.oy, cur.scan = false, (now - R.prevT) * 0.07 + 80, pos.x, pos.y, 3
  local okV, v = pcall(N, "ENTITY::GET_ENTITY_SPEED", R.car)
  R.x, R.y, R.v, R.prevT, R.acc = pos.x, pos.y, okV and type(v) == "number" and v or 0, now, 0.0
  R.offAt, R.offShown, R.tenth = nil, false, -1
  R.nextAt = 0  -- (the marks are looked at on the next frame: that puts the minimap's dots back)
end

-- The check is over, by itself or because of `why`. quiet: no plate on the screen (the finish has its own card).
-- leaving: the stage is being left this moment.
local function perfEnd(why, quiet, leaving)
  local P = PERF
  if not P then return end
  PERF = nil
  local R = RUN
  if R and not leaving then
    if P.off and S.state == "run" then perfResume(R) end
    R.line, R.line_color, R.right, R.tenth = "Checked: this time is not kept", hud.DIM, nil, -1
  end
  local r, short = perf.result(P.m)
  if not r then
    local said = "the performance check stopped" .. (why and ", " .. why or "") .. ": " .. short
    log(said)
    vh.notify(TAG .. ": " .. said)
    return
  end
  r.stage, r.name, r.reverse, r.version, r.stopped = P.stage, P.name, P.reverse or nil, VERSION, why
  r.by_mod = P.byMod or nil  -- (the game gave no count of frames: the frames the mod itself was run on)
  S.perf = r
  pcall(vh.store.set, "perf", r)
  log(("performance check on %s: %.1f fps with the mod working, %.1f with it doing nothing (%.2f and %.2f ms a " ..
    "frame); difference %+.2f ms, the drive alone +/- %.2f ms; %d and %d turns of %g s, %d frames, clock: %s%s%s%s")
    :format(tostring(P.stage), r.fps_on, r.fps_off, r.ms_on, r.ms_off, r.diff_ms, 2 * r.noise_ms, #r.on, #r.off,
      perf.TURN, r.frames, r.clock, r.by_mod and ", frames counted by the mod" or "",
      r.own_ms and (", the mod's own work %.3f ms a frame, %.3f at most"):format(r.own_ms, r.own_most or 0) or "",
      why and ", stopped early: " .. why or ""))
  vh.notify(("%s: %s. %s"):format(TAG, perf.headline(r), perf.verdict(r)))
  if not quiet then
    hud.message(perf.headline(r), r.told and r.diff_ms > 0 and hud.WARN or hud.GOOD,
      perf.verdict(r) .. ". More in the menu: Performance check")
    S.msgUntil = vh.ticks() + 12000
  end
end

-- The mod stops working for a turn, or takes its work up again.
local function perfSwitch(P, off)
  P.off = off
  if off then
    dotsOff()
    voiceStop()
  elseif RUN and S.state == "run" then
    perfResume(RUN)
  end
end

-- A turn's settling is over, or the turn is: P.at was reached. c: the clock now.
local function perfStep(P, c)
  if not P.meas then
    P.meas, P.gap, P.f0, P.c0, P.t0, P.worst, P.ticks = true, false, frameCount(), c, vh.ticks(), 0.0, 0
    P.at = c + perf.TURN
    return
  end
  local m = P.m
  if P.gap then  -- the game stood still in this turn (the pause menu, the map): it is run again
    P.spoiled = P.spoiled + 1
    if P.spoiled > perf.SPOILED then return perfEnd("the game stood still too often") end
  else
    local f1 = frameCount()
    local frames = f1 and P.f0 and f1 - P.f0 or nil
    if not frames or frames <= 0 then frames, P.byMod = P.ticks, true end
    local on = not P.off
    perf.add(m, frames, c - P.c0, (vh.ticks() - P.t0) / 1000, P.exact and P.worst or nil)
    if on and HAS.perf then
      local okM, avg, most = pcall(vh.perf)
      if okM and type(avg) == "number" then perf.meter(m, avg, most) end
    end
    if perf.done(m) then return perfEnd() end
  end
  local off = not perf.on(m.k)
  if off ~= P.off then perfSwitch(P, off) end
  P.meas, P.at = false, c + perf.SETTLE
end

-- Every frame of a check. True in a turn with the mod doing nothing: the frame ends there.
local function perfTick()
  local P = PERF
  local c = P.clock()
  if P.meas then
    local dt = c - P.last
    if dt > P.worst then
      P.worst = dt
      if dt > perf.GAP then P.gap = true end
    end
    P.ticks = P.ticks + 1
  end
  P.last = c
  if c >= P.at then
    perfStep(P, c)
    P = PERF
    if not P then return false end
  end
  return P.off
end

-- The check begins on the stage that is being run. Gives true, or false and why not.
local function perfBegin()
  local R = RUN
  if PERF then return false, "a check is on already" end
  if not R or S.state ~= "run" then return false, "it takes a stage that is being run" end
  if R.mode == "rally" and not R.single then return false, "not in a rally: a rally stage's time has to count" end
  local exact = type(os) == "table" and type(os.clock) == "function" and os.clock or nil
  local clock = exact or function() return vh.ticks() / 1000 end
  local c = clock()
  R.check = true
  R.line, R.line_color, R.right, R.tenth = "Performance check", hud.DIM, nil, -1
  PERF = {
    m = perf.new(cfg.perf_turns), clock = clock, exact = exact ~= nil, off = false, meas = false,
    at = c + perf.SETTLE, last = c, worst = 0.0, ticks = 0, spoiled = 0, gap = false,
    stage = R.st.id, name = R.st.name, reverse = R.st.reverse,
  }
  log(("performance check on %s: %d turns each way, %s"):format(tostring(R.st.id), cfg.perf_turns,
    exact and "by the exact clock" or "by ViceHook's clock (this ViceHook gives a mod no other)"))
  vh.notify(("%s: performance check, %s. The display goes off and on in turns of %g seconds: that is the check")
    :format(TAG, perf.minutes(cfg.perf_turns), perf.TURN + perf.SETTLE))
  return true
end

-- ---- a stage: from the menu to the start line ------------------------------------------------------------------

local closeMenu, openMenu  -- (below, with the menu)
local rallyStageDone, rallySave  -- (below, with the rally)

-- Everything a stage had on the screen and in the world is taken away. The weather stays for a rally that goes on
-- (and when keepWeather says another stage begins this moment).
local function leaveStage(keepWeather)
  if PERF then perfEnd("the stage was left", true, true) end
  if S.frozen then freeze(S.frozen, false) end
  markerOff()
  dotsOff()
  voiceStop()
  hud.clear()
  S.msgUntil, S.curtain, S.fadeAt = nil, nil, nil
  RUN = nil
  if not keepWeather and RALLY and RALLY.single then RALLY = nil end  -- (one stage against the field: not kept)
  if not keepWeather and not (RALLY and not RALLY.finished) then weatherBack() end
  setState("idle")
end

local function clockTitle(R)
  local name = R.st.name .. (R.st.reverse and " (reverse)" or "")
  if R.mode == "rally" and not R.single then return ("SS%d  %s"):format(R.ss, name) end
  return name
end

local function clockPanel(now)
  local R = RUN
  if cfg.hud ~= 1 then return end
  local t = S.state == "run" and now - R.t0 or R.shown or 0
  hud.clock({
    title = R.title, time = rally.clock(t, 1),
    tag = R.pen > 0 and ("+%d s"):format(R.pen // 1000) or nil, tag_color = hud.BAD,
    line = R.line, line_color = R.line_color, right = R.right, right_color = R.right_color,
    progress = R.cur and R.cur.s / R.st.finish or 0, marks = R.marks,
  })
end

local function restLine(R)
  if R.check then
    R.line, R.line_color, R.right = PERF and "Performance check" or "Checked: this time is not kept", hud.DIM, nil
    return
  end
  if R.best then
    R.line, R.line_color = "Best " .. rally.clock(R.best.t, R.places), hud.DIM
  elseif R.mode == "rally" then
    R.line, R.line_color = ("Stage %d of %d"):format(R.ss, R.of), hud.DIM
  else
    R.line, R.line_color = km(R.st.length), hud.DIM
  end
  if R.gap then
    R.right, R.right_color = rally.gap(R.gap, 1), R.gap <= 0 and hud.GOOD or hud.BAD
  else
    R.right = nil
  end
end

local function enterReady(now)
  local R = RUN
  markerOff()
  R.readyAt, R.still = now, nil
  setState("ready")
  say("HOLD ON THE START LINE", hud.WHITE)
end

local function doPut()
  local R = RUN
  putCar(R.car, R.st.start, R.st.start.rot)
  freeze(R.car, true)
  R.putAt = vh.ticks()
end

-- The car is put on the start line. From far away the screen goes dark first, so the jump is not seen.
local function place()
  local R = RUN
  markerOff()
  unsay()
  local pos = N("ENTITY::GET_ENTITY_COORDS", R.car, true)
  local dx, dy = pos.x - R.st.start.x, pos.y - R.st.start.y
  R.far = dx * dx + dy * dy > 150 * 150
  R.placeAt, R.putAt = vh.ticks(), nil
  setState("placing")
  if not R.far then doPut() end
end

local function placingFrame(now, ticks)
  local R = RUN
  if not R.putAt then
    local t = ticks - R.placeAt
    S.curtain = clamp(t / 350, 0, 1)
    if t >= 350 then doPut() end
    return
  end
  local since = ticks - R.putAt
  local loaded = N("ENTITY::HAS_COLLISION_LOADED_AROUND_ENTITY", R.car)
  if (loaded and since >= (R.far and 450 or 0)) or since > 5000 then
    freeze(R.car, false)
    if R.far then S.fadeAt = ticks end
    enterReady(now)
  end
end

local function travelFrame(now)
  local R = RUN
  local st = R.st
  local pos = N("ENTITY::GET_ENTITY_COORDS", R.car, true)
  local dx, dy = pos.x - st.start.x, pos.y - st.start.y
  if dx * dx + dy * dy > 64 then return end
  if N("ENTITY::GET_ENTITY_SPEED", R.car) > 0.7 then return end
  local fv = N("ENTITY::GET_ENTITY_FORWARD_VECTOR", R.car)
  if fv.x * st.start.dx + fv.y * st.start.dy > 0.5 then
    enterReady(now)
  else
    say("TURN THE CAR TO FACE ALONG THE STAGE", hud.WARN, nil, 2)
  end
end

local function readyFrame(now)
  local R = RUN
  local v = N("ENTITY::GET_ENTITY_SPEED", R.car)
  if v < 0.6 then R.still = R.still or now else R.still = nil end
  if not ((R.still and now - R.still >= 800) or now - R.readyAt > 8000) then return end
  -- the lights
  local pos = N("ENTITY::GET_ENTITY_COORDS", R.car, true)
  R.cur = stage.cursor()
  R.s0 = stage.advance(R.st, R.cur, pos.x, pos.y)
  R.countAt, R.lit, R.jump = now, 0, false
  unsay()
  setState("count")
  R.shown, R.line, R.line_color, R.right = 0, km(R.st.length), hud.DIM, nil
  clockPanel(now)
  if cfg.notes and notes.first(R.caller) then
    if cfg.hud ~= 3 then hud.strip(R.caller.shown) end
    readCalls(R.caller)
  end
end

local function nextMark(R)
  local st = R.st
  local at = st.finish
  local split = st.splits[R.splitNo]
  if split and split < at then at = split end
  if R.traceAt < at then at = R.traceAt end
  local cp = R.cps and R.cps[R.cpNo]
  if cp and cp - 8 < at then at = cp - 8 end
  R.nextAt = at
end

-- Which time the rivals are set against, in seconds, and whether it is the player's own in this weather.
local function referenceFor(st, wet)
  if cfg.rival_pace == 1 then
    local own = bestOf(st.id, st.reverse, wet)
    if own then return own.t / 1000, true end
    if wet then
      local dry = bestOf(st.id, st.reverse, false)
      if dry then return dry.t / 1000, false end
    end
  end
  return st.reference, false
end

local function go(now)
  local R = RUN
  local pos = N("ENTITY::GET_ENTITY_COORDS", R.car, true)
  R.t0, R.prevT, R.prevS = now, now, R.cur.s
  R.x, R.y, R.v = pos.x, pos.y, N("ENTITY::GET_ENTITY_SPEED", R.car)
  R.tenth, R.checkS, R.back = -1, R.cur.s, 0
  local okRain, rain = pcall(N, "MISC::GET_RAIN_LEVEL")
  R.wet = okRain and type(rain) == "number" and rain > 0.2
  local w = rally.WEATHER_BY_ID[R.weather]
  local ref, own = referenceFor(R.st, R.wet)
  R.ref = ref
  R.slow = own and 1.0 or (w and w.slow) or (R.wet and rally.WET_SLOW or 1.0)
  R.best = bestOf(R.st.id, R.st.reverse, R.wet)
  restLine(R)
  if R.cps then dots(R, R.cur.s) end
  nextMark(R)
  hud.lamps(cfg.countdown, cfg.countdown, true, "GO")
  R.lampsOff = vh.ticks() + 1300
  if R.jump then
    R.pen = R.pen + rally.PENALTY
    say("JUMP START", hud.BAD, "10 seconds are added", 4)
  end
  setState("run")
  if R.checkArmed then
    R.checkArmed = nil
    if S.menu then closeMenu() end
    perfBegin()
  end
  clockPanel(now)
end

local function countFrame(now, f)
  local R = RUN
  local e = now - R.countAt
  if f % 2 == 0 and not R.jump then
    local pos = N("ENTITY::GET_ENTITY_COORDS", R.car, true)
    if stage.advance(R.st, R.cur, pos.x, pos.y) > R.s0 + 1.5 then R.jump = true end
  end
  if e >= cfg.countdown * 1000 then return go(now) end
  local lit = e // 1000 + 1
  if lit ~= R.lit then
    R.lit = lit
    hud.lamps(lit, cfg.countdown, false, tostring(cfg.countdown - lit + 1))
  end
end

-- ---- a stage: the run -------------------------------------------------------------------------------------------

-- A run that ends without a time. In time attack it is over; in a rally the stage counts as not finished.
local function endRun(why)
  local R = RUN
  if R.mode == "rally" and RALLY and not R.single and S.state == "run" then
    local info = rallyStageDone(nil, true)
    vh.notify(("%s: %s. SS%d counts as not finished: %s"):format(TAG, why, R.ss, rally.clock(info.yours, 1)))
  else
    vh.notify(TAG .. ": " .. why)
  end
  leaveStage()
end

local function finish(tf)
  local R, st = RUN, RUN.st
  local raw = floor(tf - R.t0 + 0.5)
  if raw < 0 then raw = 0 end
  local total = raw + R.pen
  R.shown, R.total = raw, total
  if PERF then perfEnd("the stage was finished", true) end
  -- a stage the performance check ran on: the mod was not following the car half the time, so nothing is kept
  local checked = R.check == true
  local old, new
  if not checked then old, new = recordRun(R, total) end
  log(("%s%s finished in %s%s"):format(tostring(st.id), st.reverse and " reverse" or "", rally.clock(total, 1),
    checked and " (not kept: the performance check ran on it)" or ""))
  local P = R.places
  local lines = {}
  lines[#lines + 1] = {"Time", rally.clock(total, P), new and old and hud.GOOD or nil}
  if R.pen > 0 then
    lines[#lines + 1] = {"Driven " .. rally.clock(raw, P) .. ", penalties", ("+%d s"):format(R.pen // 1000), hud.BAD}
  end
  if checked then
    lines[#lines + 1] = {"Not kept: the performance check ran", nil, hud.DIM}
    local r = perfLast()
    if r then
      lines[#lines + 1] = {"ViceRally working", ("%.1f fps"):format(r.fps_on)}
      lines[#lines + 1] = {"ViceRally doing nothing", ("%.1f fps"):format(r.fps_off)}
    end
  elseif old then
    lines[#lines + 1] = {new and "Your best before" or "Your best", rally.clock(old, P) .. "  " ..
      rally.gap(total - old, P), total <= old and hud.GOOD or hud.BAD}
  else
    lines[#lines + 1] = {"First time on this stage" .. (R.wet and " in the wet" or ""), nil, hud.DIM}
  end
  if not checked then
    for k, t in ipairs(R.splits) do
      local b = R.best and R.best.splits and R.best.splits[k]
      lines[#lines + 1] = {"Split " .. k, rally.clock(t, P) .. (b and "  " .. rally.gap(t - b, P) or ""), hud.DIM}
    end
  end
  local tag, rank, among = "TIME ATTACK", nil, nil
  if checked then
    tag = "PERFORMANCE CHECK"
  elseif R.mode == "rally" and RALLY then
    local info = rallyStageDone(total, false)
    rank, among = info.stage_pos, info.field
    lines[#lines + 1] = {R.single and "Place" or "Stage", ordinal(info.stage_pos) .. " of " .. info.field ..
      (info.stage_gap > 0 and "  " .. rally.gap(info.stage_gap, P) or ""), info.stage_pos == 1 and hud.GOOD or nil}
    if R.single then
      tag = "STAGE"
    else
      lines[#lines + 1] = {"Rally", ordinal(info.pos) .. (info.gap > 0 and "  " .. rally.gap(info.gap, P) or ""),
        info.pos == 1 and hud.GOOD or nil}
      tag = ("SS%d of %d"):format(R.ss, R.of)
    end
  end
  hud.strip({})
  hud.lamps(nil)
  unsay()
  voiceStop()
  dotsOff()
  local foot = cfg.auto_menu and "Stop the car: the menu opens" or (COMBO.menu and COMBO.menu.text or cfg.key_menu) ..
    ": the menu"
  R.card = {title = st.name .. (st.reverse and " (reverse)" or ""), tag = tag, lines = lines, foot = foot,
            color = new and hud.GOOD or nil, place = rank, field = among, map = R.shape, marks = R.marks}
  hud.card(R.card)
  R.line, R.right = checked and "Checked: not kept" or (new and old and "New best" or "Finished"), nil
  R.line_color = new and old and hud.GOOD or hud.DIM
  R.cur.s = st.finish
  setState("done")
  R.doneAt, R.stopAt = vh.ticks(), nil
  clockPanel(0)
  emit("finish", {stage = st.id, reverse = st.reverse, time = total, penalties = R.pen, best = new,
                  kept = not checked})
end

-- The car reached a split, a 100 m mark of the trace, or the finish.
local function marks(now, s)
  local R, st = RUN, RUN.st
  local span = s - R.prevS
  local function timeAt(at)
    if span <= 0 or R.cur.joined then return now end
    local f = (at - R.prevS) / span
    if f < 0 then f = 0 elseif f > 1 then f = 1 end
    return R.prevT + f * (now - R.prevT)
  end
  while R.traceAt <= s and R.traceAt < st.finish do
    local k = #R.trace + 1
    R.trace[k] = floor(timeAt(R.traceAt) - R.t0 + 0.5)
    R.traceAt = R.traceAt + 100
    local b = R.best and R.best.trace and R.best.trace[k]
    if b then
      R.gap = R.trace[k] - b
      if not R.splitUntil then restLine(R) end
    end
  end
  local split = st.splits[R.splitNo]
  while split and split <= s do
    local t = floor(timeAt(split) - R.t0 + 0.5)
    R.splits[R.splitNo] = t
    local b = R.best and R.best.splits and R.best.splits[R.splitNo]
    R.line, R.line_color = ("Split %d  %s"):format(R.splitNo, rally.clock(t, 1)), hud.WHITE
    if b then
      R.right, R.right_color = rally.gap(t - b, R.places), t <= b and hud.GOOD or hud.BAD
    else
      R.right = nil
    end
    R.splitUntil = vh.ticks() + 4500
    emit("split", {stage = st.id, split = R.splitNo, time = t, gap = b and t - b or nil})
    R.splitNo = R.splitNo + 1
    split = st.splits[R.splitNo]
  end
  if s >= st.finish then return finish(timeAt(st.finish)) end
  if R.cps then dots(R, s) end
  nextMark(R)
end

-- Back on the road where the car left it, standing, with ten seconds added.
local function resetToRoad()
  local R = RUN
  local s = R.cur.s - 4
  local pos, rot = stage.place(R.st, s)
  putCar(R.car, pos, rot)
  R.x, R.y, R.v = pos.x, pos.y, 0
  R.cur.on, R.cur.off = true, 0.0
  R.pen = R.pen + rally.PENALTY
  R.offAt, R.offShown, R.back = nil, false, 0
  say("BACK ON THE ROAD", hud.WARN, "10 seconds are added", 3)
  log(("back on the road %d m into %s"):format(floor(s), tostring(R.st.id)))
  R.tenth = -1
end

local function runFrame(now, ticks)
  local R = RUN
  local car = R.car
  local pos = N("ENTITY::GET_ENTITY_COORDS", car, true)
  local v = N("ENTITY::GET_ENTITY_SPEED", car)
  local px, py = pos.x, pos.y

  -- moved by something that was not driving: the run can't count
  local mx, my = px - R.x, py - R.y
  local allow = 6 + ((v > R.v and v or R.v) + 15) * (now - R.prevT) * 0.0015
  if mx * mx + my * my > allow * allow then
    -- (for the log: what was seen, so that a run ended here can be explained afterwards)
    log(("the car moved %.0f m in %d ms, at %.0f km/h (%.0f the frame before), %d m into %s"):format(
      sqrt(mx * mx + my * my), now - R.prevT, v * 3.6, R.v * 3.6, floor(R.cur.s), tostring(R.st.id)))
    return endRun("the car was moved, so the run does not count")
  end
  -- how fast the car is gathering or losing speed, evened out over a third of a second (for when a note is called)
  local dtm = now - R.prevT
  if dtm > 0 then
    local a = (v - R.v) * 1000 / dtm
    if a > 15 then a = 15 elseif a < -15 then a = -15 end
    R.acc = R.acc + (a - R.acc) * (dtm < 300 and dtm / 300 or 1)
  end
  R.x, R.y, R.v = px, py, v

  local s, on = stage.advance(R.st, R.cur, px, py)
  if on and s >= R.nextAt then
    marks(now, s)
    if S.state ~= "run" then return end
  end
  R.prevS, R.prevT = s, now

  if on then
    if R.offAt then
      R.offAt = nil
      if R.offShown then R.offShown = false unsay() end
    end
  else
    if not R.offAt then
      R.offAt = now
    elseif not R.offShown and now - R.offAt > 1500 then
      R.offShown = true
      say("OFF THE ROUTE", hud.BAD, R.mode == "rally"
        and "Drive back to the road, or hold R1 + L3 to be put back (+10 s)"
        or "Drive back to the road, or hold R1 + L3 to start again")
    end
  end

  if cfg.notes and notes.update(R.caller, s, v, LEADS[cfg.call_lead], R.acc) then
    if cfg.hud ~= 3 then hud.strip(R.caller.shown) end
    readCalls(R.caller)
  end

  local tenth = (now - R.t0) // 100
  if tenth ~= R.tenth then
    R.tenth = tenth
    if R.splitUntil and ticks > R.splitUntil then R.splitUntil = nil restLine(R) end
    if R.lampsOff and ticks > R.lampsOff then R.lampsOff = nil hud.lamps(nil) end
    clockPanel(now)
    -- twice a second: the wrong way?
    if tenth % 5 == 0 then
      if on and v > 3 and s < R.checkS - 4 then R.back = R.back + 1 else R.back = 0 end
      R.checkS = s
      if R.back >= 3 and not R.wrong then
        R.wrong = true
        say("WRONG WAY", hud.BAD)
      elseif R.wrong and R.back == 0 then
        R.wrong = false
        unsay()
      end
    end
    -- once a second: still in the car?
    if tenth % 10 == 0 then
      local ped = N("PLAYER::PLAYER_PED_ID")
      if not ped or N("PED::GET_VEHICLE_PED_IS_USING", ped, false) ~= car then
        R.outAt = R.outAt or now
        if now - R.outAt > 10000 then return endRun("you left the car") end
        say("GET BACK IN THE CAR", hud.WARN)
      elseif R.outAt then
        R.outAt = nil
        unsay()
      end
      if cfg.perf_log and HAS.perf and tenth % 100 == 0 then
        local okP, avg, most = pcall(vh.perf)
        if okP then log(("cost: %.3f ms a frame on average, %.3f at most"):format(avg or 0, most or 0)) end
      end
    end
  end
end

local function doneFrame(ticks)
  local R = RUN
  if ticks - R.doneAt > 60000 and not S.menu then return leaveStage() end
  if R.menuShown or not cfg.auto_menu or S.menu then return end
  if N("ENTITY::GET_ENTITY_SPEED", R.car) < 1 then
    R.stopAt = R.stopAt or ticks
    if ticks - R.stopAt > 700 then
      R.menuShown = true
      openMenu("result", 400)
    end
  else
    R.stopAt = nil
  end
end

local FAR_START = 2500  -- metres

-- A stage is begun. entry: a course of the catalog. o: {reverse, mode = "attack" | "rally", weather = id, drive,
-- single (one stage against the field)}.
-- Gives true, or false and why not.
local function beginStage(entry, o)
  local car = driving()
  if not car then return false, "get in a car and take the wheel first" end
  local okRead, text = pcall(vh.read_file, entry.file)
  if not okRead or type(text) ~= "string" then return false, entry.name .. " is not recorded yet" end
  local raw, why = stage.parse(text)
  if not raw then return false, entry.file .. ": " .. why end
  raw.id = entry.id
  if not entry.custom or type(raw.name) ~= "string" then raw.name = entry.name end
  local st, why2 = stage.prepare(raw, {reverse = o.reverse, order = cfg.call_order})
  if not st then return false, entry.file .. ": " .. why2 end
  for _, w in ipairs(st.note_warnings) do log(entry.file .. ": " .. w) end

  if RUN then leaveStage(true) end
  if st.rot_warning then log(entry.file .. ": " .. st.rot_warning) end
  if not st.yaw_documented then
    log(entry.file .. ": the game writes a car's facing another way than ViceHook's pages say; the file's own is used")
  end
  local name, key = carName(car)
  RUN = {
    st = st, entry = entry, mode = o.mode, car = car, car_name = name, car_key = key,
    caller = notes.caller(st.notes), pen = 0, splits = {}, splitNo = 1, trace = {}, traceAt = 100, acc = 0.0,
    weather = o.weather or "keep", places = o.mode == "rally" and 1 or 3,
    ss = o.ss, of = o.of, single = o.single == true,
  }
  RUN.title = clockTitle(RUN)
  log(("%s%s, %s: to the start"):format(tostring(st.id), st.reverse and " reverse" or "", tostring(o.mode)))
  if cfg.map_dots and HAS.marker then
    RUN.cps, RUN.cpNo = {}, 1
    for i, c in ipairs(st.checks) do RUN.cps[i] = c end
    RUN.cps[#RUN.cps + 1] = st.finish
  end
  RUN.shape, RUN.marks = hud.shape(st.X, st.Y, st.finish), {}  -- the outline and where the splits are, for the display
  for i, s in ipairs(st.splits) do RUN.marks[i] = s / st.finish end
  hud.setup({scale = cfg.hud_scale, clock_x = cfg.clock_x, clock_y = cfg.clock_y, notes_x = cfg.notes_x,
             notes_y = cfg.notes_y, layers = HAS.layers, screen = HAS.screen and {vh.screen()} or nil})
  if RUN.weather == "random" then
    RUN.weather = rally.WEATHER[math.random(2, #rally.WEATHER)].id
  end
  if RUN.weather ~= "keep" then
    local okW, err = pcall(weatherSet, RUN.weather)
    if not okW then log("the weather could not be set: " .. tostring(err)) end
  elseif o.mode ~= "rally" or o.single then
    weatherBack()
  end
  if o.repair then repair(car) end
  -- driving to the start is for a start that is near: from further off than FAR_START the car is put on the line
  local drive = o.drive
  if drive then
    local okP, pos = pcall(N, "ENTITY::GET_ENTITY_COORDS", car, true)
    if okP and type(pos) == "table" then
      local dx, dy = pos.x - st.start.x, pos.y - st.start.y
      if dx * dx + dy * dy > FAR_START * FAR_START then drive = false end
    end
  end
  if drive then
    setState("travel")
    if HAS.marker then
      local okM, id = pcall(vh.marker_add, {x = st.start.x, y = st.start.y, z = st.start.z}, "objective")
      S.marker = okM and id or nil
    end
    say("DRIVE TO THE START", hud.WHITE, "It is marked on the map. Stop on the line, facing along the stage.", 7)
  else
    place()
  end
  return true
end

-- ---- a rally ----------------------------------------------------------------------------------------------------

rallySave = function()
  if RALLY and not RALLY.single then vh.store.set("rally", RALLY) else vh.store.delete("rally") end
end

local function levelOf(i) return rally.LEVELS[clamp(tonumber(i) or 2, 1, #rally.LEVELS)] end

-- The stages run so far with the rivals' times on each, for the classifications.
local function rallyRun(Ra)
  local out = {}
  for k, d in ipairs(Ra.done) do
    out[k] = {times = rally.stage_times(Ra.seed, k, d.ref, levelOf(Ra.level), d.slow), yours = d.yours}
  end
  return out
end

local function champSave()
  if CHAMP then vh.store.set("champ", CHAMP) else vh.store.delete("champ") end
end

local function rallyFinish()
  local Ra = RALLY
  Ra.finished = true
  local got, final = rally.points(rallyRun(Ra))
  for _, r in ipairs(final) do
    if r.you then Ra.pos, Ra.total = r.pos, r.time end
  end
  if Ra.champ and CHAMP and not CHAMP.finished then
    CHAMP.you = (CHAMP.you or 0) + got.you
    for d = 1, #rally.DRIVERS do CHAMP.rivals[d] = (CHAMP.rivals[d] or 0) + got[d] end
    CHAMP.results[#CHAMP.results + 1] = {id = Ra.id, name = Ra.name, pos = Ra.pos, points = got.you}
    CHAMP.round = CHAMP.round + 1
    if CHAMP.round > #CHAMP.rounds then CHAMP.finished = true end
    Ra.points = got.you
    champSave()
  end
  weatherBack()
  emit("rally", {id = Ra.id, position = Ra.pos, time = Ra.total, points = Ra.points})
end

-- The stage that was on is entered in the rally: with its time, or as not finished. Gives where that leaves you.
rallyStageDone = function(total, retired)
  local Ra, R = RALLY, RUN
  local k = Ra.idx
  local ref, slow = R.ref, R.slow
  if not ref then  -- (given up before the lights went green)
    ref = referenceFor(R.st, false)
    local w = rally.WEATHER_BY_ID[R.weather]
    slow = w and w.slow or 1.0
  end
  local times = rally.stage_times(Ra.seed, k, ref, levelOf(Ra.level), slow)
  local yours = retired and rally.retired_time(times) or total
  Ra.done[k] = {yours = yours, ref = ref, slow = slow, retired = retired or nil, weather = R.weather,
                course = R.st.id, reverse = R.st.reverse or nil}
  Ra.idx = k + 1
  local info = {yours = yours, field = #times + 1}
  for _, r in ipairs(rally.stage_table(times, yours)) do
    if r.you then info.stage_pos, info.stage_gap = r.pos, r.gap end
  end
  for _, r in ipairs(rally.overall(rallyRun(Ra))) do
    if r.you then info.pos, info.gap = r.pos, r.gap end
  end
  if Ra.idx > #Ra.stages then rallyFinish() end
  rallySave()
  return info
end

-- single: one stage against the field (the menu's "Stage"). It takes its weather from the stage's own setting, is
-- not kept in the store and is gone when the stage is left.
local function rallyStart(def, champ, single)
  if #def.stages == 0 then return false, "none of its stages is recorded yet" end
  local seed = (os and os.time and os.time() or vh.ticks()) % 2000000000
  if champ and CHAMP then seed = (CHAMP.seed + CHAMP.round * 7919) % 2000000000 end
  local Ra = {id = def.id, name = def.name, seed = seed, level = champ and CHAMP and CHAMP.level or cfg.level,
              champ = champ == true, stages = def.stages, idx = 1, done = {}, single = single == true or nil}
  local mode = single and "keep" or cfg.weather_rally
  if mode == "forecast" then
    Ra.weather = rally.forecast(seed, #def.stages)
  elseif mode ~= "keep" and rally.WEATHER_BY_ID[mode] then
    Ra.weather = {}
    for i = 1, #def.stages do Ra.weather[i] = mode end
  end
  RALLY = Ra
  rallySave()
  return true
end

local function rallyNext(again)
  local Ra = RALLY
  if not Ra or Ra.finished then return false, "no rally is on" end
  local s = Ra.stages[Ra.idx]
  local e = s and catalog().by_id[s.course]
  if not e or not e.recorded then return false, "the stage's file is not there any more" end
  -- A rally begins with a whole car and a service makes it whole again; between those the damage is carried from
  -- stage to stage. A stage that is started again (where the settings allow that) starts whole, as any stage
  -- started again does.
  local service = not Ra.single and not again and (s.service or Ra.idx == 1) and cfg.repair_service
  local o = {reverse = s.reverse, mode = "rally", ss = Ra.idx, of = #Ra.stages}
  if Ra.single then
    o.single, o.weather, o.drive = true, cfg.weather_attack, cfg.drive_attack
    o.repair = cfg.repair_start
  else
    o.weather, o.drive = Ra.weather and Ra.weather[Ra.idx], cfg.drive_rally
    o.repair = service or (again and cfg.repair_start)
  end
  local ok, why = beginStage(e, o)
  if ok and service then
    vh.notify(TAG .. (s.service and ": service. The car is repaired" or ": the rally starts with the car repaired"))
  end
  return ok, why
end

-- A rally that is given up: the stages left count as not finished, so a championship round still gives its points.
local function rallyAbandon()
  local Ra = RALLY
  if not Ra then return end
  if RUN then leaveStage() end
  if Ra.champ and not Ra.finished then
    for k = Ra.idx, #Ra.stages do
      local e = catalog().by_id[Ra.stages[k].course]
      local ref = 120.0
      if e and e.recorded then
        local raw = stage.parse(vh.read_file(e.file) or "")
        local st = raw and stage.prepare(raw, {reverse = Ra.stages[k].reverse})
        if st then ref = referenceFor(st, false) end
      end
      local times = rally.stage_times(Ra.seed, k, ref, levelOf(Ra.level), 1.0)
      Ra.done[k] = {yours = rally.retired_time(times), ref = ref, slow = 1.0, retired = true}
    end
    Ra.idx = #Ra.stages + 1
    rallyFinish()
  end
  RALLY = nil
  rallySave()
  weatherBack()
end

-- The season's rounds that can be run (the rallies of courses.lua's championship that have a stage, and the rally
-- of your own spots), and how many stages they have together.
local function champRounds()
  local have = {}
  for _, r in ipairs(rallyList()) do if #r.stages > 0 then have[r.id] = #r.stages end end
  local rounds, stages = {}, 0
  for _, id in ipairs(COURSES.championship.rounds) do
    if have[id] then rounds[#rounds + 1] = id stages = stages + have[id] end
  end
  if have.custom then rounds[#rounds + 1] = "custom" stages = stages + have.custom end
  return rounds, stages
end

local function champStart()
  local rounds = champRounds()
  if #rounds == 0 then return false, "no rally has a stage yet" end
  CHAMP = {seed = (os and os.time and os.time() or vh.ticks()) % 2000000000, level = cfg.level, rounds = rounds,
           round = 1, you = 0, rivals = {}, results = {}}
  for d = 1, #rally.DRIVERS do CHAMP.rivals[d] = 0 end
  champSave()
  return true
end

local function champTable()
  local totals = {you = CHAMP.you or 0}
  for d = 1, #rally.DRIVERS do totals[d] = CHAMP.rivals[d] or 0 end
  return rally.table(totals)
end

-- ---- the recorder -----------------------------------------------------------------------------------------------

local function recPanel()
  local R = REC
  hud.clock({title = "RECORDING  " .. R.entry.name, time = ("%d m"):format(floor(R.dist)),
             line = R.n .. " points", right = "R1 + L3: finish", color = hud.BAD, right_color = hud.DIM})
end

local function recStart(entry)
  local car = driving()
  if not car then return false, "get in a car and take the wheel first" end
  if RUN then leaveStage() end
  local pos = N("ENTITY::GET_ENTITY_COORDS", car, true)
  local rot = N("ENTITY::GET_ENTITY_ROTATION", car, 2)
  REC = {entry = entry, car = car, X = {pos.x}, Y = {pos.y}, Z = {pos.z}, n = 1, dist = 0.0,
         start_rot = {x = rot.x, y = rot.y, z = rot.z}, t0 = gameMs(), shown = 0, car_name = carName(car)}
  hud.setup({scale = cfg.hud_scale, clock_x = cfg.clock_x, clock_y = cfg.clock_y, notes_x = cfg.notes_x,
             notes_y = cfg.notes_y, layers = HAS.layers, screen = HAS.screen and {vh.screen()} or nil})
  recPanel()
  setState("rec")
  say("RECORDING", hud.BAD, "Drive the course down the middle of the road. A lap: stop where you started.", 6)
  return true
end

local function recStop()
  REC = nil
  hud.clear()
  S.msgUntil = nil
  setState("idle")
end

local function recFinish()
  local R = REC
  local okPos, pos = pcall(N, "ENTITY::GET_ENTITY_COORDS", R.car, true)
  local okRot, rot = pcall(N, "ENTITY::GET_ENTITY_ROTATION", R.car, 2)
  if okPos and type(pos) == "table" then
    local dx, dy = pos.x - R.X[R.n], pos.y - R.Y[R.n]
    if dx * dx + dy * dy > 0.25 then
      R.n = R.n + 1
      R.X[R.n], R.Y[R.n], R.Z[R.n] = pos.x, pos.y, pos.z
    end
  end
  local text, info = stage.compose({
    id = R.entry.id, name = R.entry.name, X = R.X, Y = R.Y, Z = R.Z, start_rot = R.start_rot,
    end_rot = okRot and type(rot) == "table" and {x = rot.x, y = rot.y, z = rot.z} or nil,
    car = R.car_name, driven = (gameMs() - R.t0) / 1000, date = os and os.date and os.date("%Y-%m-%d") or nil,
  })
  if not text then
    vh.notify(TAG .. ": nothing was saved: " .. tostring(info))
    return recStop()
  end
  local told = ("%s is saved: %s, %d notes drafted%s"):format(R.entry.name, km(info.length), info.notes,
    info.loop and ", a lap" or "")
  -- (saving a .lua file here makes ViceHook load the mod again: the word that it worked waits in the store)
  vh.store.set("flash", told)
  S.flashAt = vh.ticks()
  local okW, err = pcall(vh.write_file, R.entry.file, text)
  if not okW then
    vh.store.delete("flash")
    S.flashAt = nil
    vh.notify(TAG .. ": the stage could not be saved: " .. tostring(err))
    return recStop()
  end
  vh.notify(TAG .. ": " .. told)
  emit("recorded", {id = R.entry.id, length = floor(info.length), loop = info.loop})
  CAT.ready = false
  recStop()
end

local function recFrame()
  local R = REC
  local pos = N("ENTITY::GET_ENTITY_COORDS", R.car, true)
  local dx, dy = pos.x - R.X[R.n], pos.y - R.Y[R.n]
  local d2 = dx * dx + dy * dy
  if d2 < 25 then return end
  if d2 > 60 * 60 then  -- (the car was moved: what is recorded up to here is all there is)
    vh.notify(TAG .. ": the car jumped, so the recording ends here")
    return recFinish()
  end
  R.n = R.n + 1
  R.X[R.n], R.Y[R.n], R.Z[R.n] = pos.x, pos.y, pos.z
  R.dist = R.dist + sqrt(d2)
  if R.n - R.shown >= 4 then
    R.shown = R.n
    recPanel()
  end
  if R.n >= 12000 then recFinish() end
end

-- ---- the menu ---------------------------------------------------------------------------------------------------

local MENU = "ViceRally"
local PAGES = {}
local ui = vh.ui or {}
local separator = ui.separator or function() end

local function goPage(name) S.want = name end

local function page(name, title, parent, draw)
  PAGES[name] = {name = name, title = title and (MENU .. " - " .. title) or MENU, parent = parent, draw = draw}
end

local function note(text) vh.notify(TAG .. ": " .. tostring(text)) end

local function startAttack(entry, reverse)
  local ok, why = beginStage(entry, {reverse = reverse, mode = "attack", weather = cfg.weather_attack,
                                     drive = cfg.drive_attack, repair = cfg.repair_start})
  if ok then goPage("close") else note(why) end
end

-- The menu's "Stage": one stage against the field's times. A rally of one stage that is not kept.
local function startSingle(entry, reverse, again)
  if RALLY and not RALLY.single then return note("finish or abandon the rally that is on first") end
  if not driving() then return note("get in a car and take the wheel first") end
  local ok, why = rallyStart({id = "single", name = entry.name,
                              stages = {{course = entry.id, reverse = reverse == true}}}, false, true)
  if ok then ok, why = rallyNext(again) end
  if ok then
    goPage("close")
  else
    if RALLY and RALLY.single then RALLY = nil end
    note(why)
  end
end

local function restartStage()
  local R = RUN
  if not R then return end
  if R.single then return startSingle(R.entry, R.st.reverse, true) end
  if R.mode == "rally" then
    if not (cfg.rally_restarts and RALLY and not RALLY.finished and S.state ~= "done") then return end
    local ok, why = rallyNext(true)
    if not ok then note(why) end
    return
  end
  local ok, why = beginStage(R.entry, {reverse = R.st.reverse, mode = "attack", weather = cfg.weather_attack,
                                       drive = false, repair = cfg.repair_start})
  if not ok then note(why) end
end

page("main", nil, nil, function()
  local st = S.state
  if st == "rec" then
    ui.label(("Recording %s: %d m"):format(REC.entry.name, floor(REC.dist)))
    if ui.button("Finish and save") then recFinish() goPage("close") end
    if ui.button("Throw the recording away") then recStop() goPage("close") end
    return
  end
  if RUN and st ~= "done" then
    local R = RUN
    ui.label(R.title, hud.WHITE)
    if st == "travel" then
      if ui.button("Put me on the start line") then place() goPage("close") end
    end
    if st == "run" and R.mode == "rally" then
      if ui.button("Put me back on the road (+10 s)") then resetToRoad() goPage("close") end
    end
    if R.mode ~= "rally" or R.single then
      if ui.button("Start the stage again") then restartStage() goPage("close") end
      if ui.button("Leave the stage") then leaveStage() end
    else
      if cfg.rally_restarts and ui.button("Start the stage again") then restartStage() goPage("close") end
      if st == "run" then
        if ui.button("Retire from this stage") then endRun("you retired from the stage") end
      elseif ui.button("Not now: back to the rally") then
        leaveStage()
      end
    end
    separator()
  end
  if RUN and st == "done" then
    if ui.button("Result") then goPage("result") end
  end
  local rallyOn = RALLY and not RALLY.single
  if rallyOn then
    if ui.button(RALLY.finished and "Rally result" or "Rally: " .. RALLY.name) then goPage("rally") end
  else
    if ui.button("Stage") then goPage("stages") end
  end
  if ui.button("Championship") then goPage("champ") end
  if not rallyOn then
    if ui.button("Time attack") then goPage("attack") end
  end
  if not RUN and ui.button("Record your own stage") then goPage("record") end
  if ui.button("Settings") then goPage("settings") end
  if ui.button("Performance check") then goPage("perf") end
  if ui.button("Help") then goPage("help") end
  if ui.button("Close") then goPage("close") end
end)

local function entryLabel(e)
  if not e.recorded then return nil end
  local best = bestOf(e.id, false, false)
  return ("%s   %s%s%s"):format(e.name, km(e.info.length), e.info.loop and ", lap" or "",
    best and "   " .. rally.clock(best.t, 3) or "")
end

-- The stages there are, to pick one: for "Stage" (mode "stage") and for "Time attack" (mode "attack").
local function listPage(mode)
  local cat = catalog()
  local any = false
  for _, area in ipairs(cat.areas) do
    local shown = false
    for _, e in ipairs(area.entries) do
      if e.recorded or not e.custom then
        if not shown then ui.label(area.name) shown = true end
        if e.recorded then
          any = true
          if ui.button(entryLabel(e)) then
            S.sel, S.selRev, S.mode = e, false, mode
            goPage("stage")
          end
        else
          ui.label("   " .. e.name .. (e.err and ": " .. e.err or ": not recorded yet"), hud.DIM)
        end
      end
    end
  end
  if not any then ui.label("No stage is there. Back, then Record your own stage.", hud.WARN) end
  if ui.button("Back") then goPage("main") end
end

page("stages", "Stage", "main", function() listPage("stage") end)
page("attack", "Time attack", "main", function() listPage("attack") end)

local function listOf() return S.mode == "stage" and "stages" or "attack" end

-- A stage that was picked: its conditions, and Start.
page("stage", "Start", listOf, function()
  local e = S.sel
  if not e or not e.recorded then return goPage(listOf()) end
  local single = S.mode == "stage"
  local side = {{"Layout", e.info.loop and "A lap" or "Point to point"},
                {"Direction", S.selRev and "Reverse" or "As recorded"}}
  local dry = records()[recordKey(e.id, S.selRev, false)]
  if type(dry) == "table" and type(dry.best) == "table" then
    side[#side + 1] = {"Best", rally.clock(dry.best.t, 3), hud.GOOD}
  end
  hud.side({title = e.name, tag = km(e.info.length), map = e.shape, reverse = S.selRev, rows = side,
            foot = e.area and e.area.name})
  ui.label(e.name .. "   " .. km(e.info.length) .. (e.info.loop and ", a lap" or ""), hud.WHITE)
  ui.label(single and "One run against the field's times" or "Against your own best time", hud.DIM)
  if ui.button("Conditions: " .. weatherName(cfg.weather_attack)) then
    S.weatherFor, S.weatherBackTo = "weather_attack", "stage"
    goPage("weather")
  end
  if ui.button("Start") then
    if single then startSingle(e, S.selRev) else startAttack(e, S.selRev) end
  end
  if ui.button("Direction: " .. (S.selRev and "reverse" or "as recorded")) then S.selRev = not S.selRev end
  if single then
    if ui.button("Field: " .. levelOf(cfg.level).name) then keep("level", cfg.level % #rally.LEVELS + 1) end
  end
  keep("drive_attack", ui.checkbox("Drive to the start myself", cfg.drive_attack))
  for _, wet in ipairs({false, true}) do
    local r = records()[recordKey(e.id, S.selRev, wet)]
    if type(r) == "table" and type(r.best) == "table" then
      ui.label(("Best%s: %s  (%s)"):format(wet and " in the wet" or "", rally.clock(r.best.t, 3),
        tostring(r.best.car or "car")))
      if S.state == "idle" then
        local car = driving()
        local _, key = carName(car)
        local mine = car and type(r.cars) == "table" and r.cars[key]
        if type(mine) == "table" and mine.t ~= r.best.t then
          ui.label("   in this car: " .. rally.clock(mine.t, 3), hud.DIM)
        end
      end
    end
  end
  if ui.button("Back") then goPage(listOf()) end
end)

local function weatherBackTo() return S.weatherBackTo or "stage" end

page("weather", "Conditions", weatherBackTo, function()
  local key = S.weatherFor or "weather_attack"
  local function pick(id, name)
    if ui.button((cfg[key] == id and "> " or "   ") .. name) then
      keep(key, id)
      goPage(weatherBackTo())
    end
  end
  ui.label("The game's own weather, set for the stage and given back after.")
  if key == "weather_rally" then pick("forecast", "Forecast: each stage has its own") end
  pick("keep", "As it is: the mod leaves the weather alone")
  if key == "weather_attack" then pick("random", "Random") end
  for i = 2, #rally.WEATHER do pick(rally.WEATHER[i].id, rally.WEATHER[i].name) end
end)

local function stageName(s)
  local e = catalog().by_id[s.course]
  return (e and e.name or s.course) .. (s.reverse and " (reverse)" or "")
end

local function rallyDef(list, id)
  for _, r in ipairs(list) do
    if r.id == id then return r end
  end
end

-- A rally or the season that was picked: its conditions, and Start.
page("event", "Rally start", "champ", function()
  local ev = S.event
  if not ev or (RALLY and not RALLY.single) or (ev.season and CHAMP) then return goPage("champ") end
  local list = rallyList()
  local rounds = ev.season and champRounds() or nil
  local r = rallyDef(list, ev.season and rounds[1] or ev.rally)
  if not r or #r.stages == 0 then return goPage("champ") end
  if ev.season then
    ui.label(("%s   %d rallies"):format(COURSES.championship.name or "Championship", #rounds), hud.WHITE)
  else
    ui.label(("%s   %d stage%s"):format(r.name, #r.stages, #r.stages == 1 and "" or "s"), hud.WHITE)
  end
  if ui.button("Conditions: " .. weatherName(cfg.weather_rally)) then
    S.weatherFor, S.weatherBackTo = "weather_rally", "event"
    goPage("weather")
  end
  if ui.button("Start") then
    if not driving() then
      note("get in a car and take the wheel first")
    else
      if RALLY then RALLY = nil end  -- (a single stage that was left on the result)
      local ok, why = true, nil
      if ev.season then ok, why = champStart() end
      if ok then ok, why = rallyStart(r, ev.season == true) end
      if ok then ok, why = rallyNext() end
      if ok then goPage("close") else note(why) end
    end
  end
  if ui.button("Field: " .. levelOf(cfg.level).name) then keep("level", cfg.level % #rally.LEVELS + 1) end
  keep("drive_rally", ui.checkbox("Drive to each start myself", cfg.drive_rally))
  if ev.season then
    for i, id in ipairs(rounds) do
      local rr = rallyDef(list, id)
      ui.label(("Round %d  %s   %d stage%s"):format(i, rr.name, #rr.stages, #rr.stages == 1 and "" or "s"), hud.DIM)
    end
  else
    for k, sk in ipairs(r.stages) do
      ui.label(("SS%d  %s%s"):format(k, stageName(sk), sk.service and "   after service" or ""), hud.DIM)
    end
  end
  if ui.button("Back") then goPage("champ") end
end)

local function standingsRows(rows, places, limit)
  for i, r in ipairs(rows) do
    if i <= limit or r.you then
      local text
      if r.points then
        text = ("%2d   %s   %d"):format(r.pos, r.name, r.points)
      else
        text = ("%2d   %s   %s%s"):format(r.pos, r.name, rally.clock(r.time, places),
          r.gap > 0 and "   " .. rally.gap(r.gap, places) or "")
      end
      ui.label(text, r.you and hud.GOOD or nil)
    end
  end
end

page("rally", "Rally", "main", function()
  local Ra = RALLY
  if not Ra or Ra.single then return goPage("main") end
  ui.label(Ra.name .. "   " .. levelOf(Ra.level).name .. (Ra.champ and "   championship round" or ""), hud.WHITE)
  if Ra.finished then
    ui.label(("You finished %s%s"):format(ordinal(Ra.pos or 0),
      Ra.points and (": %d points"):format(Ra.points) or ""), hud.GOOD)
    standingsRows(rally.overall(rallyRun(Ra)), 1, 8)
    if ui.button("Close the rally") then
      RALLY = nil
      rallySave()
      if RUN then leaveStage() end
      goPage(Ra.champ and "champ" or "main")
    end
    return
  end
  local busy = RUN and S.state ~= "done"
  local s = Ra.stages[Ra.idx]
  local w = Ra.weather and Ra.weather[Ra.idx]
  if not busy then
    local label = ("%s SS%d: %s%s"):format(Ra.idx == 1 and "Start" or "Next,", Ra.idx, stageName(s),
      w and "   " .. weatherName(w) or "")
    if ui.button(label) then
      local ok, why = rallyNext()
      if ok then goPage("close") else note(why) end
    end
    if s.service then
      ui.label("Service before this stage" .. (cfg.repair_service and ": the car is repaired" or ""), hud.DIM)
    end
  end
  for k = 1, #Ra.stages do
    local d = Ra.done[k]
    local sk = Ra.stages[k]
    local wk = Ra.weather and Ra.weather[k]
    local text = ("SS%d  %s"):format(k, stageName(sk))
    if d then
      text = text .. "   " .. rally.clock(d.yours, 1) .. (d.retired and "  not finished" or "")
    elseif wk then
      text = text .. "   " .. weatherName(wk)
    end
    ui.label(text, k == Ra.idx and hud.WHITE or hud.DIM)
  end
  if #Ra.done > 0 and ui.button("Standings") then goPage("standings") end
  if ui.button(S.sure == "abandon" and "Sure? The stages left count as not finished" or "Abandon the rally") then
    if S.sure == "abandon" then
      S.sure = nil
      local champ = Ra.champ
      rallyAbandon()
      goPage(champ and "champ" or "main")
    else
      S.sure = "abandon"
    end
  end
  if ui.button("Back") then goPage("main") end
end)

local function standingsBack() return RALLY and RALLY.single and "result" or "rally" end

page("standings", "Standings", standingsBack, function()
  local Ra = RALLY
  if not Ra or #Ra.done == 0 then return goPage(Ra and Ra.single and "main" or "rally") end
  local run = rallyRun(Ra)
  local last = run[#run]
  if Ra.single then
    ui.label(stageName(Ra.stages[1]) .. "   " .. levelOf(Ra.level).name, hud.WHITE)
    standingsRows(rally.stage_table(last.times, last.yours), 1, 12)
  else
    ui.label(("After SS%d of %d"):format(#run, #Ra.stages), hud.WHITE)
    standingsRows(rally.overall(run), 1, 8)
    separator()
    ui.label(("SS%d  %s"):format(#run, stageName(Ra.stages[#run])), hud.WHITE)
    standingsRows(rally.stage_table(last.times, last.yours), 1, 5)
  end
  if ui.button("Back") then goPage(standingsBack()) end
end)

page("champ", "Championship", "main", function()
  local C = CHAMP
  local list = rallyList()
  if not C then
    ui.label(COURSES.championship.name or "Championship", hud.WHITE)
    if RALLY and not RALLY.single then
      ui.label("A rally is on: " .. RALLY.name, hud.WARN)
      if ui.button("To the rally") then goPage("rally") end
    else
      local rounds, stages = champRounds()
      if #rounds > 0 then
        if ui.button(("The season   %d rall%s, %d stages"):format(#rounds, #rounds == 1 and "y" or "ies", stages)) then
          S.event = {season = true}
          goPage("event")
        end
        ui.label("One rally")
        for _, r in ipairs(list) do
          if #r.stages > 0 then
            local label = ("%s   %d stage%s%s"):format(r.name, #r.stages, #r.stages == 1 and "" or "s",
              r.missing > 0 and (", %d more to record"):format(r.missing) or "")
            if ui.button(label) then
              S.event = {rally = r.id}
              goPage("event")
            end
          end
        end
      else
        ui.label("No rally has a stage yet. Back, then Record your own stage.", hud.WARN)
      end
    end
    if ui.button("Back") then goPage("main") end
    return
  end
  ui.label((COURSES.championship.name or "Championship") .. "   " .. levelOf(C.level).name, hud.WHITE)
  if C.finished then
    for _, r in ipairs(champTable()) do
      if r.you then
        ui.label(("The season is over: you are %s with %d points"):format(ordinal(r.pos), r.points), hud.GOOD)
      end
    end
  elseif RALLY and RALLY.champ then
    if ui.button(("Round %d of %d: %s"):format(C.round, #C.rounds, RALLY.name)) then goPage("rally") end
  elseif not RALLY or RALLY.single then
    local r = rallyDef(list, C.rounds[C.round])
    if r and #r.stages > 0 then
      if ui.button(("Start round %d of %d: %s"):format(C.round, #C.rounds, r.name)) then
        if RALLY then RALLY = nil end
        local ok, why = rallyStart(r, true)
        if ok then goPage("rally") else note(why) end
      end
    else
      ui.label("The next round has no stage any more.", hud.WARN)
    end
  else
    ui.label("Finish or abandon the rally that is on first.", hud.WARN)
  end
  for i, res in ipairs(C.results) do
    ui.label(("Round %d  %s: %s, %d points"):format(i, tostring(res.name), ordinal(res.pos or 0),
      res.points or 0), hud.DIM)
  end
  separator()
  standingsRows(champTable(), 1, 8)
  if ui.button(S.sure == "season" and "Sure? This season's points are gone" or
      (C.finished and "Start a new season" or "End this season")) then
    if S.sure == "season" then
      S.sure = nil
      if RALLY and RALLY.champ then
        if RUN then leaveStage() end
        RALLY = nil
        rallySave()
        weatherBack()
      end
      CHAMP = nil
      champSave()
    else
      S.sure = "season"
    end
  end
  if ui.button("Back") then goPage("main") end
end)

page("result", "Result", "main", function()
  local R = RUN
  if not R or S.state ~= "done" then return goPage("main") end
  ui.label(R.title .. "   " .. rally.clock(R.total or 0, R.places), hud.WHITE)
  if R.mode == "rally" and not R.single then
    if RALLY and not RALLY.finished then
      local s = RALLY.stages[RALLY.idx]
      if ui.button(("Next, SS%d: %s"):format(RALLY.idx, stageName(s))) then
        local ok, why = rallyNext()
        if ok then goPage("close") else note(why) end
      end
    end
    if RALLY and ui.button(RALLY.finished and "Rally result" or "Standings") then
      goPage(RALLY.finished and "rally" or "standings")
    end
  else
    if R.single and RALLY and #RALLY.done > 0 and ui.button("The field's times") then goPage("standings") end
    if ui.button("Run it again") then restartStage() goPage("close") end
    if ui.button("Run it the other way") then
      if R.single then
        startSingle(R.entry, not R.st.reverse, true)
      else
        local ok, why = beginStage(R.entry, {reverse = not R.st.reverse, mode = "attack",
                                             weather = cfg.weather_attack, drive = false,
                                             repair = cfg.repair_start})
        if ok then goPage("close") else note(why) end
      end
    end
    if ui.button("Another stage") then
      S.mode = R.single and "stage" or "attack"
      leaveStage()
      goPage(listOf())
    end
  end
  if ui.button("Done") then leaveStage() goPage("close") end
end)

page("record", "Record your own stage", "main", function()
  local cat = catalog()
  ui.label("Stop where the stage starts, facing along it. Pick a slot, drive it")
  ui.label("once down the middle of the road, then hold R1 + L3. A lap: end where")
  ui.label("you began. The mod reads the corners into pace notes.")
  for _, area in ipairs(cat.areas) do
    local free, shown = false, false
    for _, e in ipairs(area.entries) do
      -- your own slots (those recorded, and the first free one) and a course of courses.lua whose file is missing:
      -- a stage that came with the mod is not recorded over here (its file can be copied to a slot's name instead)
      if (e.custom and (e.recorded or not free)) or (not e.custom and not e.recorded) then
        if not shown then ui.label(area.name) shown = true end
        if e.custom and not e.recorded then free = true end
        local label = e.recorded and (e.name .. "   " .. km(e.info.length) .. ": record it again")
          or (e.name .. (e.err and ": the file is broken, record it again" or ": record"))
        if S.sure == e.id then label = "Sure? " .. e.name .. " as it is now is replaced" end
        if ui.button(label) then
          if e.recorded and S.sure ~= e.id then
            S.sure = e.id
          else
            S.sure = nil
            local ok, why = recStart(e)
            if ok then goPage("close") else note(why) end
          end
        end
      end
    end
  end
  if ui.button("Read the stage files again") then catalog(true) end
  if ui.button("Back") then goPage("main") end
end)

local HUD_NAMES = {"Clock and notes", "Notes only", "Start lights and results only"}

-- The recorded courses in the catalog's order, for the performance check's page.
local function perfCourses()
  local out, at = {}, 1
  for _, e in ipairs(catalog().list) do
    if e.recorded then
      out[#out + 1] = e
      if S.perfPick == e.id or (not S.perfPick and e.id == "ac-strip-mine") then at = #out end
    end
  end
  return out, at
end

page("perf", "Performance check", "main", function()
  local r = perfLast()
  if r then
    local slower = r.told and r.diff_ms > 0
    hud.side({title = "Performance check", tag = r.told and (slower and "SLOWER" or "QUICKER") or "NO DIFFERENCE",
              tag_color = slower and hud.WARN or hud.GOOD, rows = perf.rows(r),
              plot = {on = r.on, off = r.off, names = {"WORKING", "DOING NOTHING"},
                      unit = "FRAMES A SECOND, TURN BY TURN"},
              foot = ("%s, %d turns of %g s each way"):format(tostring(r.name or r.stage or "A stage"), #r.on,
                perf.TURN)})
  end
  ui.label("The game's frame rate with ViceRally working and with it doing")
  ui.label("nothing, turn about on the same drive. The display goes off and")
  ui.label("on while it runs, and the stage's time is not kept.")
  local R, st = RUN, S.state
  if R and st ~= "done" then
    if R.mode == "rally" and not R.single then
      ui.label("Not in a rally: a rally stage's time has to count.", hud.WARN)
    elseif st == "run" then
      if ui.button("Check now, on " .. R.st.name) then
        local ok, why = perfBegin()
        if ok then goPage("close") else note(why) end
      end
    elseif R.checkArmed then
      ui.label("The check begins as the lights go out.", hud.GOOD)
    elseif ui.button("Check from the start of " .. R.st.name) then
      R.checkArmed = true
      goPage("close")
    end
  else
    local list, at = perfCourses()
    local e = list[at]
    if not e then
      ui.label("No stage is there to run it on.", hud.WARN)
    else
      if ui.button("On: " .. e.name .. "   " .. km(e.info.length)) then S.perfPick = list[at % #list + 1].id end
      if ui.button("Check from its start") then
        local ok, why = beginStage(e, {reverse = false, mode = "attack", weather = "keep", drive = false,
                                       repair = cfg.repair_start})
        if ok then
          RUN.checkArmed = true
          goPage("close")
        else
          note(why)
        end
      end
    end
  end
  if ui.button("Length: " .. perf.minutes(cfg.perf_turns)) then
    local nextTurns = perf.LENGTHS[1]
    for i, n in ipairs(perf.LENGTHS) do
      if n == cfg.perf_turns then nextTurns = perf.LENGTHS[i % #perf.LENGTHS + 1] end
    end
    keep("perf_turns", nextTurns)
  end
  if r then
    ui.label(("Last: %.1f fps working, %.1f fps doing nothing"):format(r.fps_on, r.fps_off), hud.WHITE)
    ui.label(perf.verdict(r), r.told and r.diff_ms > 0 and hud.WARN or hud.GOOD)
    if r.own_ms then
      ui.label(("The mod's own work: %.3f ms of a frame's %.1f"):format(r.own_ms, r.ms_on), hud.DIM)
    end
    if r.stopped then ui.label("It ended early: " .. tostring(r.stopped), hud.DIM) end
  else
    ui.label("Stand still after the lights for the steadiest reading,", hud.DIM)
    ui.label("or drive, to see it under load.", hud.DIM)
  end
  if ui.button("Back") then goPage("main") end
end)

-- The new rows' lines at the foot of the page, where this hud.lua takes them.
if type(hud.tip) == "function" then
  pcall(function()
    hud.tip("Performance check", "The frame rate with the mod working and doing nothing, side by side")
    hud.tip("Check now", "Begins at once, on the stage being run. Its time is not kept")
    hud.tip("Check from", "To the start line: the check begins as the lights go out")
    hud.tip("On:", "The stage the check is run on")
    hud.tip("Length", "More turns tell a smaller difference apart")
  end)
end

page("settings", "Settings", "main", function()
  if ui.button("Display: " .. HUD_NAMES[cfg.hud]) then keep("hud", cfg.hud % 3 + 1) end
  if ui.button("Colours: " .. hud.LOOKS[cfg.look]) then keep("look", cfg.look % #hud.LOOKS + 1) end
  keep("notes", ui.checkbox("Pace notes", cfg.notes))
  local lead = floor(ui.slider("Notes called early", cfg.call_lead, 1, 5, 1) + 0.5)
  if lead ~= cfg.call_lead then keep("call_lead", lead) end
  if ui.button("A corner is called: " .. (cfg.call_order == "number" and "6 right" or "right 6")) then
    keep("call_order", cfg.call_order == "number" and "direction" or "number")
  end
  keep("map_dots", ui.checkbox("Minimap dots: the next two checkpoints", cfg.map_dots))
  if VOICE.ok then
    keep("voice", ui.checkbox("Co-driver's voice", cfg.voice))
  else
    ui.label("Co-driver's voice: no voice.lua in the folder (see the README)", hud.DIM)
  end
  local lights = floor(ui.slider("Start lights, seconds", cfg.countdown, 3, 10, 1) + 0.5)
  if lights ~= cfg.countdown then keep("countdown", lights) end
  if ui.button("Rivals are set against: " .. (cfg.rival_pace == 1 and "my best times" or "the stage files")) then
    keep("rival_pace", cfg.rival_pace % 2 + 1)
  end
  keep("repair_start", ui.checkbox("Time attack: repaired at each start (Stage too)", cfg.repair_start))
  keep("repair_service", ui.checkbox("A rally's service repairs the car (its start too)", cfg.repair_service))
  keep("rally_restarts", ui.checkbox("A rally stage may be started again", cfg.rally_restarts))
  keep("auto_menu", ui.checkbox("After the finish the menu opens", cfg.auto_menu))
  local scale = ui.slider("Display size", cfg.hud_scale, 0.6, 1.6, 0.05)
  if abs(scale - cfg.hud_scale) > 0.01 then keep("hud_scale", floor(scale * 100 + 0.5) / 100) end
  if ui.button("Back") then goPage("main") end
end)

page("help", "Help", "main", function()
  ui.label(TAG .. " " .. VERSION, hud.WHITE)
  ui.label("Menu: " .. menuHow())
  ui.label("Stage: one run against the field. Championship: rallies and the")
  ui.label("season. Time attack: against your own best.")
  ui.label("In a stage, R1 + L3 held: back on the road (+10 s), or the stage")
  ui.label("again in time attack. In a recording: finish.")
  ui.label("A corner: its direction and a number, 1 slowest, 6 fastest.")
  ui.label("After a note: into, and, or the metres to the next (6 right 200).")
  ui.label("Junctions, narrows, jumps and cautions are called too.")
  ui.label(S.viceShift and "Vice Shift is running: gears and cameras stay with it." or
    "Vice Shift is not seen. Gears and cameras are not this mod's.", S.viceShift and hud.GOOD or hud.DIM)
  ui.label("The mod changes nothing about how the car drives.")
  if ui.button("Back") then goPage("main") end
end)

-- ---- the menu's buttons -----------------------------------------------------------------------------------------
-- What went wrong in the game on the first drive (Dec 23), and what is done about each:
--
-- 1. One press counted on page after page. A window of ViceHook's tells a press from a hold by what it saw of each
--    button the frame before, window by window, and every page here is a window of its own. A button still down as
--    a page came up was a new press to that page: one press of Circle went back through every page and shut the
--    menu, one press of Cross picked a row on the next page as well. So the buttons that are down as a page comes
--    up (or as the menu opens) count for nothing in the menu until they have been let go: while the window runs,
--    vh.pad and vh.mouse show it the pad and the mouse without them (IN.mask). Should a ViceHook's windows not read
--    the pad through vh.pad, the mod sees that and a page changes once the buttons are let go instead (IN.later).
-- 2. Vice Shift shifted up on the menu's Circle. It stops shifting while ViceMenu is open ("menu_opened" and
--    "menu_closed", ViceMenu's own events) and knows no other menu. So the mod says those two for its own menu
--    too, and "vicerally:menu" for a mod that wants to know whose menu it is (tell).
-- 3. The press that shut the menu went on into the game and into Vice Shift: the menu was gone, the thumb still
--    down. So after the menu shuts its buttons and keys are still kept from the game, and Vice Shift is still told
--    it is open, until every one of them has been let go (IN.drain).
-- 4. D-pad up is the game's phone, so the buttons that open the menu opened the phone with it. A Lua mod can keep
--    only the D-pad, Cross and Circle from the game, and only from the frame after it asks. So: standing still,
--    for as long as R1 is held those are not the game's, and the arrow that follows is not the phone's
--    (IN.shield). Moving, they are kept only once the arrow is down as well, so a handbrake turn never costs the
--    game its buttons.
-- 5. The phone still came up with the menu (his word, Dec 24: "I want the R1 and hold arrow combination to not
--    bring up the phone"): the arrow pressed with R1 or a frame after it gets to the game before it can be kept.
--    Two more things are done, with the game's own calls. While R1 is held the game's phone control is switched
--    off for the frame on each pad (PHONE.keep): that asks nothing of the order of the presses and leaves the
--    arrow alone without R1. And once the buttons have opened the menu, the player is asked after for two and a
--    half seconds: a phone that is out is put away with the game's own cancel, the way ViceHook's tests put it
--    away, and the log says in a line what was seen (phoneWatch).
local NAV_KEYS = {"UP", "DOWN", "LEFT", "RIGHT", "RETURN", "ESCAPE", "BACK"}
local STAND = 2.0  -- m/s: slower than this is standing still
local IN = {seen = 0, patch = HAS.pad, told = false, viceMenu = false}
local realPad, realMouse = vh.pad, vh.mouse

-- The game's phone: the control that opens it and the one that puts it away, as the game's hashes of their names.
local PHONE = {}
if HAS.joaat then
  local okO, open = pcall(vh.joaat, "INPUT_PHONE")
  local okC, cancel = pcall(vh.joaat, "INPUT_GAME_MENU_CANCEL")
  PHONE.open, PHONE.cancel = okO and open or nil, okC and cancel or nil
end
-- The phone's control is not the game's this frame, on each of the three pads a layer may have the player on.
function PHONE.keep()
  local h = PHONE.open
  N("PAD::DISABLE_CONTROL_ACTION", 0, h, true)
  N("PAD::DISABLE_CONTROL_ACTION", 1, h, true)
  N("PAD::DISABLE_CONTROL_ACTION", 2, h, true)
end
-- The game's cancel is pressed for the next frame.
function PHONE.away()
  local h = PHONE.cancel
  N("PAD::SET_CONTROL_VALUE_NEXT_FRAME", 0, h, 1.0)
  N("PAD::SET_CONTROL_VALUE_NEXT_FRAME", 1, h, 1.0)
  N("PAD::SET_CONTROL_VALUE_NEXT_FRAME", 2, h, 1.0)
end
-- Whether the player has the phone out; nil when the game can't be asked.
function PHONE.out()
  local okP, ped = pcall(N, "PLAYER::PLAYER_PED_ID")
  if not okP or not ped then return nil end
  local ok, out = pcall(N, "PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", ped, false)
  if not ok then return nil end
  return out == true
end

-- This frame's D-pad, Cross and Circle are not the game's; with keys, nor are the keys a window is worked with.
local function hide(keys)
  if not HAS.block then return end
  vh.block_input("pad")
  if keys then
    for i = 1, #NAV_KEYS do vh.block_input(NAV_KEYS[i]) end
  end
end

-- Whether one of the menu's buttons is down now, the mouse's left button, or (with keys) one of its keys.
local function navDown(keys)
  local p = HAS.pad and realPad() or nil
  if p then
    for i = 1, #NAV do
      if p[NAV[i]] == true then return true end
    end
  end
  local m = HAS.mouse and realMouse() or nil
  if m and m.left == true then return true end
  if keys and HAS.key_down then
    for i = 1, #NAV_KEYS do
      if vh.key_down(NAV_KEYS[i]) then return true end
    end
  end
  return false
end

-- The menu's buttons that are down now count for nothing in it until they have been let go. quiet: for that many
-- ms none of them counts (the menu that opens by itself after a finish, under a thumb that may still be shifting).
local function maskNow(quiet)
  local m
  local p = HAS.pad and realPad() or nil
  if p then
    for i = 1, #NAV do
      if p[NAV[i]] == true then
        m = m or {}
        m[NAV[i]] = true
      end
    end
  end
  local mouse = HAS.mouse and realMouse() or nil
  IN.mask, IN.click = m, mouse ~= nil and mouse.left == true
  IN.quiet = quiet and vh.ticks() + quiet or nil
end

-- vh.pad as the menu's window gets it: the pad, with the masked buttons up.
local function menuPad()
  IN.seen = IN.seen + 1
  local p = realPad()
  local m, quiet = IN.mask, IN.quiet
  if quiet and vh.ticks() >= quiet then quiet, IN.quiet = nil, nil end
  if not p or not (m or quiet) then return p end
  local q = {}
  for k, v in pairs(p) do q[k] = v end
  m = m or {}
  for i = 1, #NAV do
    local b = NAV[i]
    if p[b] == true then
      if quiet then m[b] = true end  -- down in the quiet time: out until it is let go
      if m[b] then q[b] = false end
    else
      m[b] = nil
    end
  end
  IN.mask = next(m) and m or nil
  return q
end
local function menuMouse()
  local m = realMouse()
  if not (m and IN.click) then return m end
  if m.left ~= true then
    IN.click = false
    return m
  end
  local q = {}
  for k, v in pairs(m) do q[k] = v end
  q.left = false
  return q
end

-- The page's window. False in the frame the player backs out of it.
local function window(p)
  if not IN.patch then return hud.window(p.title, cfg.menu_x, cfg.menu_y, cfg.menu_w, p.draw, cfg) end
  local seen = IN.seen
  vh.pad = menuPad  -- luacheck: ignore 122
  if HAS.mouse then vh.mouse = menuMouse end  -- luacheck: ignore 122
  local ok, open = pcall(hud.window, p.title, cfg.menu_x, cfg.menu_y, cfg.menu_w, p.draw, cfg)
  vh.pad = realPad  -- luacheck: ignore 122
  if HAS.mouse then vh.mouse = realMouse end  -- luacheck: ignore 122
  if not ok then error(open, 0) end
  if IN.seen == seen then
    IN.patch = false
    log("this ViceHook's windows don't read the pad through vh.pad: a page changes once its button is let go")
  end
  return open
end

-- Says whether the menu has the buttons: ViceMenu's two events, which Vice Shift goes by, and the mod's own.
-- (Kept through a reload: a menu that was open when the mod was loaded again is said to be shut.)
local function tell(open)
  if IN.told == open then return end
  IN.told = open
  if HAS.keep then pcall(vh.keep, "menu", open) end
  emit("menu", {open = open})
  if HAS.emit and (open or not IN.viceMenu) then
    pcall(vh.emit, open and "menu_opened" or "menu_closed", {by = "vice-rally"})
  end
end

closeMenu = function()
  if not S.menu then return end
  S.menu, S.sure, S.want, IN.later, IN.phone = false, nil, nil, nil, nil
  pcall(ui.focus, nil)
  IN.drain, IN.free = true, nil
end

openMenu = function(name, quiet)
  if not HAS.ui then return vh.notify(TAG .. ": this ViceHook has no in-game windows (0.12 or newer has)") end
  if S.failed then return end
  if PERF then perfEnd("the menu was opened") end
  S.menu, S.page, S.sure, S.want, IN.later = true, PAGES[name] and name or "main", nil, nil, nil
  IN.drain, IN.free = nil, nil
  local card = RUN and RUN.card
  if card and card.foot then  -- (the result card's foot says how the menu is opened: it is open)
    card.foot = nil
    hud.card(card)
  end
  ui.focus(PAGES[S.page].title)
  maskNow(quiet)
  hide(true)
  tell(true)
end

local function toggleMenu()
  if S.menu then closeMenu() else openMenu("main") end
end

local function drawMenu()
  local p = PAGES[S.page] or PAGES.main
  hide(true)
  local open = window(p)
  local want = S.want
  S.want = nil
  if not S.menu then return end  -- (a row shut it: a stage that began)
  if IN.later then  -- (only without the mask: a change waits for the buttons)
    if navDown(false) then return end
    want, open, IN.later = IN.later.want, IN.later.open, nil
  elseif not IN.patch and (want or not open) and navDown(false) then
    IN.later = {want = want, open = open}
    return
  end
  if want == "close" then
    closeMenu()
  elseif want and PAGES[want] then
    if want ~= S.page then
      S.sure = nil
      maskNow()
    end
    S.page = want
    ui.focus(PAGES[want].title)
  elseif not open then
    local parent = p.parent
    if type(parent) == "function" then parent = parent() end
    if parent then
      S.page, S.sure = parent, nil
      ui.focus(PAGES[parent].title)
      maskNow()
    else
      closeMenu()
    end
  end
end

-- After the menu has shut: its buttons and keys are still not the game's, and Vice Shift still takes it for open,
-- until all of them are up and were up the frame before.
local function drainFrame()
  hide(true)
  if navDown(true) then
    IN.free = nil
  elseif not IN.free then
    IN.free = true
  else
    IN.drain, IN.free = nil, nil
    tell(false)
  end
end

-- ---- every frame ------------------------------------------------------------------------------------------------

local function held(p, list)
  if not list then return false end
  for i = 1, #list do
    if p[list[i]] ~= true then return false end
  end
  return true
end

local function speedNow()
  local ped = N("PLAYER::PLAYER_PED_ID")
  if not ped then return 0 end
  local v = N("ENTITY::GET_ENTITY_SPEED", N("PED::GET_VEHICLE_PED_IS_USING", ped, false) or ped)
  return type(v) == "number" and v or 0
end
local function standing() return speedNow() < STAND end

-- After the pad's buttons opened the menu: for two and a half seconds the player is asked after, and a phone that
-- came out with the menu is put away, the game's cancel pressed for three frames at a time, five times at most.
-- Then the log gets a line on what was seen.
local function phoneWatch(ticks)
  local q = IN.phone
  if q.press > 0 then
    q.press = q.press - 1
    if not pcall(PHONE.away) then q.press, q.tries = 0, 99 end
    return
  end
  if ticks < q.at then return end
  local out
  if PHONE.cancel then out = PHONE.out() end
  if out and q.tries < 5 then
    q.seen, q.tries, q.press, q.at, q.till = true, q.tries + 1, 3, ticks + 900, ticks + 1500
    return
  elseif out == false and ticks < q.till then
    q.at = ticks + 120
    return
  end
  IN.phone = nil
  local phone = "can't be asked after in this game"
  if out == false then
    phone = q.seen and ("came up and was put away (the game's cancel, %d time%s)"):format(q.tries,
      q.tries == 1 and "" or "s") or "stayed away"
  elseif out then
    phone = "came up and would not be put away"
  end
  log(("the menu was opened with %s: %s; the phone %s"):format(COMBO.menu.text, q.how, phone))
end

-- The buttons held to open the menu, and to shut it again. With no stage on this is all the mod does in a frame.
-- R1 + D-pad up. While R1 is held the game's phone control is off (PHONE.keep). Once R1 is down with the player
-- standing still, the D-pad, Cross and Circle are kept from the game for as long as it is held (the shield), so
-- the arrow that follows is not seen by the game at all; moving, they are kept from the frame the arrow is down as
-- well. Either way the menu opens after hold_ms of the two together.
local function menuButtons(p)
  local c = COMBO.menu
  if c.lead then
    if p and held(p, c.lead) then
      if not S.menu then
        if IN.shield ~= true then
          local both = held(p, c)
          if IN.shield == nil then IN.leadAt, IN.navFirst = vh.ticks(), both end
          IN.shield = both or standing()
        end
        if IN.shield then hide(false) end
        if PHONE.open and not pcall(PHONE.keep) then
          PHONE.open = nil
          log("this game doesn't take PAD::DISABLE_CONTROL_ACTION: the phone's control stays the game's")
        end
      end
    elseif IN.shield ~= nil then
      -- R1 let go first: an arrow still down is not the game's either, until it is up
      if IN.shield and not S.menu then
        IN.drain, IN.free = true, nil
        hide(true)
      end
      IN.shield = nil
    end
  end
  if p and held(p, c) and (not c.lead or IN.shield or S.menu) then
    local ticks = vh.ticks()
    if not S.comboAt then
      S.comboAt = ticks
    elseif not S.comboDone and ticks - S.comboAt >= cfg.hold_ms then
      S.comboDone = true
      local was = S.menu
      pcall(toggleMenu)
      if S.menu and not was and c.lead then
        local v = speedNow()
        IN.phone = {at = ticks + 120, till = ticks + 2500, tries = 0, press = 0, seen = false,
          how = (IN.navFirst and "the two went down together, or the arrow first" or
            ("%s led by %d ms"):format(c.leadText, S.comboAt - (IN.leadAt or S.comboAt))) ..
            (v < STAND and ", standing" or (", at %d km/h"):format(floor(v * 3.6 + 0.5)))}
      end
    end
  elseif S.comboAt then
    S.comboAt, S.comboDone = nil, false
  end
end

local function resetButtons(p, ticks)
  if p and held(p, COMBO.reset) then
    if not S.resetAt then
      S.resetAt = ticks
    elseif not S.resetDone and ticks - S.resetAt >= cfg.hold_ms then
      S.resetDone = true
      local st = S.state
      if st == "rec" then
        recFinish()
      elseif st == "run" and RUN.mode == "rally" then
        resetToRoad()
      elseif (st == "run" or st == "count" or st == "ready") and RUN.mode ~= "rally" then
        restartStage()
      end
    end
  else
    S.resetAt, S.resetDone = nil, false
  end
end

local function active(f)
  local now = gameMs()
  local ticks = vh.ticks()
  local st = S.state
  -- The pause menu and the map stop every mod, and ViceHook goes on showing the last picture a mod drew. So from
  -- the frame their buttons are seen down the menu shuts and nothing is drawn, until 2 s after they were last down.
  local p = HAS.pad and vh.pad() or nil
  if p then
    if p.start or p.back then
      S.shyUntil = ticks + 2000
      if S.menu then closeMenu() end
    end
    if f % 2 == 0 and st ~= "idle" and st ~= "done" then resetButtons(p, ticks) end
  end
  if COMBO.menu then menuButtons(p) end
  if IN.drain and not S.menu then drainFrame() end
  if IN.again then  -- (ViceMenu shut, or a mod was loaded, with this menu up: said once more)
    IN.again = nil
    if IN.told then
      IN.told = false
      tell(true)
    end
  end
  if HAS.key_down and not S.menu and not IN.drain and vh.key_down("ESCAPE") then S.shyUntil = ticks + 2000 end
  st = S.state

  if st == "run" then runFrame(now, ticks)
  elseif st == "count" then countFrame(now, f)
  elseif st == "ready" then if f % 3 == 0 then readyFrame(now) end
  elseif st == "placing" then placingFrame(now, ticks)
  elseif st == "travel" then if f % 15 == 0 then travelFrame(now) end
  elseif st == "rec" then if f % 2 == 1 then recFrame() end
  elseif st == "done" then if f % 6 == 0 then doneFrame(ticks) end
  end

  if S.msgUntil and ticks > S.msgUntil then unsay() end
  if S.fadeAt then
    local a = 1 - (ticks - S.fadeAt) / 400
    if a <= 0 then S.curtain, S.fadeAt = nil, nil else S.curtain = a end
  end
  if VOICE.busy then voicePump() end
  if S.flashAt and ticks - S.flashAt > 3000 then  -- (no reload came after a stage was saved: the word was said here)
    S.flashAt = nil
    vh.store.delete("flash")
  end
  if IN.phone then phoneWatch(ticks) end
  -- (the display first: the menu's window is drawn over it where the two meet)
  if HAS.draw and not (S.shyUntil and ticks < S.shyUntil) then
    if S.curtain then hud.curtain(S.curtain) end
    hud.draw(ticks)
  end
  if S.menu then drawMenu() end
end

local function fail(err)
  S.failed, PERF = true, nil
  log("stopped after an error: " .. tostring(err))
  pcall(function()
    if S.frozen then freeze(S.frozen, false) end
    markerOff()
    dotsOff()
    weatherBack()
    hud.clear()
    closeMenu()
  end)
  IN.drain = nil
  pcall(tell, false)
  vh.notify(TAG .. " stopped after an error (see ViceHook.log). Save any of its .lua files to start it again.")
end

vh.on_frame(function()
  if S.failed then return end
  if PERF then  -- a performance check: in a turn with the mod doing nothing the frame ends here
    local okP, off = pcall(perfTick)
    if not okP then return fail(off) end
    if off then return end
  end
  local f = S.frame + 1
  S.frame = f
  if S.state == "idle" and not S.menu and not S.flashAt and not IN.drain and not IN.phone then
    -- all the mod does with no stage on: the pad, read for the buttons that open the menu
    if HAS.pad and COMBO.menu then
      local ok, err = pcall(menuButtons, vh.pad())
      if not ok then fail(err) end
    end
    return
  end
  local ok, err = pcall(active, f)
  if not ok then fail(err) end
end)

-- ---- keys, events, loading --------------------------------------------------------------------------------------

local claims = {}
local VK = {PAGEUP = 0x21, PAGEDOWN = 0x22, END = 0x23, HOME = 0x24, INSERT = 0x2D, DELETE = 0x2E}
local function vkOf(name)
  name = name:upper()
  local f = name:match("^F(%d+)$")
  if f and tonumber(f) >= 1 and tonumber(f) <= 24 then return 0x6F + tonumber(f) end
  if name:match("^%u$") or name:match("^%d$") then return name:byte() end
  local np = name:match("^NUMPAD(%d)$")
  if np then return 0x60 + tonumber(np) end
  return VK[name]
end

if cfg.key_menu ~= "" then
  local ok, err = pcall(vh.hotkey, cfg.key_menu, function()
    local okT, e = pcall(toggleMenu)
    if not okT then log(e) end
  end)
  if not ok then
    log("the key " .. cfg.key_menu .. " can't be used: " .. tostring(err))
  elseif HAS.claim and vkOf(cfg.key_menu) then
    local okC, id = pcall(vh.input_claim, {vkOf(cfg.key_menu)}, "ViceRally menu")
    if okC and id then claims[#claims + 1] = id end
  end
end
-- The pad's buttons go on the same list (ViceMenu: Keys > Keys in use), where a clash with another mod shows.
if HAS.claim then
  for what, c in pairs({menu = COMBO.menu, reset = COMBO.reset}) do
    if c and #c.codes <= 3 then
      local okC, id = pcall(vh.input_claim, c.codes, what == "menu" and "ViceRally menu (held)" or
        "ViceRally: back on the road, or the stage again (held, in a stage)")
      if okC and id then claims[#claims + 1] = id end
    end
  end
end

if HAS.page then
  pcall(function()
    vh.page(TAG):action("Open the ViceRally menu", function() pcall(openMenu, "main") end)
  end)
end

if HAS.on then
  local id
  id = vh.on("viceshift:state", function()
    S.viceShift = true
    if id then pcall(vh.off, id) id = nil end
  end)
  vh.on("player_died", function()
    if RUN and S.state ~= "done" and S.state ~= "idle" then
      pcall(endRun, "you died")
    elseif REC then
      pcall(recStop)
    end
  end)
  -- ViceMenu's own two events (the mod's carry its name, and are passed over here)
  local function others(v) return not (type(v) == "table" and v.by == "vice-rally") end
  vh.on("menu_opened", function(_, v)
    if others(v) then IN.viceMenu = true end
  end)
  vh.on("menu_closed", function(_, v)
    if others(v) then IN.viceMenu, IN.again = false, true end
  end)
  vh.on("mod_loaded", function() IN.again = true end)
end

if HAS.unload then
  vh.on_unload(function()
    if S.frozen then freeze(S.frozen, false) end
    markerOff()
    dotsOff()
    weatherBack()
    voiceStop()
    pcall(ui.focus, nil)
    IN.drain = nil
    pcall(tell, false)
    hud.free()
    for _, id in ipairs(claims) do pcall(vh.input_release, id) end
  end)
end
-- (a menu that was open when the mod was loaded again without its unload: shut, for Vice Shift)
if HAS.keep and vh.kept("menu") == true then
  IN.told = true
  tell(false)
end

-- what lasts between sessions
do
  local r = vh.store.get("rally", nil)
  if type(r) == "table" and type(r.stages) == "table" and type(r.done) == "table" and type(r.idx) == "number" then
    RALLY = r
  end
  local c = vh.store.get("champ", nil)
  if type(c) == "table" and type(c.rounds) == "table" and type(c.rivals) == "table" then
    c.results = type(c.results) == "table" and c.results or {}
    CHAMP = c
  end
  local flash = vh.store.get("flash", nil)
  if type(flash) == "string" then
    vh.store.delete("flash")
    vh.notify(TAG .. ": " .. flash)
  end
end
voiceLoad()
log(VERSION .. " is loaded: the menu opens " .. menuHow() ..
  (HAS.layers and "" or " (this ViceHook has no layers: the display is drawn piece by piece)"))
