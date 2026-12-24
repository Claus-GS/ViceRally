-- The game's weather for a stage, the co-driver's voice, settings, and what happens when things go wrong.
local W = dofile("tests/support/world.lua")
local rally = W.rally

local PIECES = {{"s", 300}, {"l", 40, 90}, {"s", 300}}

local function world(files)
  local car = W.setup()
  local X, Y, Z = W.road(PIECES)
  local f = files or {}
  f["stage-ac-wetlands-circuit.lua"] = W.file("ac-wetlands-circuit", "Wetlands Circuit", X, Y, Z)
  f["stage-ac-landfill.lua"] = W.file("ac-landfill", "Landfill", X, Y, Z)
  W.load(f)
  return car, X, Y, Z
end

local function waitGreen()
  for _ = 1, 600 do
    if W.shows("GO") then return end
    W.frames(1)
  end
  error("no green light", 2)
end

local function attack()
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(40) W.stand(1200)
  waitGreen()
end

test("as it is: the mod never touches the weather", function()
  local _, X, Y, Z = world()
  attack()
  W.drive(X, Y, Z, 25, {to = 300})
  W.menu() W.pick("Leave the stage")
  eq(#W.weather, 0)
  eq(#fake.called("MISC::SET_WEATHER_TYPE"), 0)
end)

test("a weather picked for time attack is set at the start with one call and given back when the stage is left", function()
  local _, X, Y, Z = world()
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit")
  W.pick("Conditions: As it is")
  ok(W.shows("Heavy rain") and W.shows("Thunderstorm") and W.shows("Hurricane") and W.shows("Fog"), "the game's types")
  W.pick("Heavy rain")
  ok(W.shows("Conditions: Heavy rain"), "back on the stage's page")
  eq(W.store("cfg").weather_attack, "rain", "kept")
  W.pick("Start")
  eq(#W.weather, 1, "one call")
  eq(W.weather[1], W.joaat("am_heavyrain"), "the game's name for it")
  local c = fake.called("MISC::SET_WEATHER_TYPE")[1]
  eq(c.args[2], true) eq(c.args[5], 0.0)
  W.frames(40) W.stand(1200)
  waitGreen()
  W.drive(X, Y, Z, 25, {to = 300})
  eq(#W.weather, 1, "nothing is held frame by frame")
  W.menu() W.pick("Leave the stage")
  eq(W.weather[2], 0x1234, "the weather from before")
  eq(W.weather[3], "clear", "and the game decides again")
  eq(#W.weather, 3)
end)

test("a run in the rain has records of its own, and the rivals are slowed by the weather", function()
  local _, X, Y, Z = world()
  W.rain = 0.8
  attack()
  local S = W.geom.along(X, Y)
  W.drive(X, Y, Z, 25, {to = S[#S] - 20})
  ok(W.shows("First time on this stage in the wet"))
  local rec = W.store("records")
  ok(rec["ac-wetlands-circuit~w"] and not rec["ac-wetlands-circuit"], "kept apart from the dry ones")
  eq(rally.WEATHER_BY_ID.rain.slow, 1.08)
  ok(rally.WEATHER_BY_ID.hurricane.slow > rally.WEATHER_BY_ID.fog.slow)
end)

test("a rally's forecast gives each stage its weather, set as each stage begins and given back at the end", function()
  local _, X, Y, Z = world()
  W.menu() W.pick("Championship") W.pick("Animal Crackers Rally")
  ok(W.shows("Conditions: Forecast"))
  W.pick("Start")
  local ra = W.store("rally")
  eq(#ra.weather, 2)
  eq(W.weather[1], W.joaat(rally.WEATHER_BY_ID[ra.weather[1]].game))
  W.menu() W.pick("Rally: Animal Crackers")
  ok(W.shows("SS2  Landfill   " .. rally.WEATHER_BY_ID[ra.weather[2]].name), "the forecast is on the rally's page")
  W.tap("ESCAPE") W.tap("ESCAPE")
  W.frames(2)
  local S = W.geom.along(X, Y)
  for k = 1, 2 do
    W.put(X[1], Y[1], Z[1], 0)
    W.frames(40) W.stand(1000)
    waitGreen()
    W.drive(X, Y, Z, 30, {to = S[#S] - 20})
    W.stand(1500)
    if k == 1 then
      eq(#W.weather, 1, "it stays between the stages")
      W.pick("Next, SS2")
      eq(W.weather[2], W.joaat(rally.WEATHER_BY_ID[ra.weather[2]].game))
    end
  end
  eq(W.weather[#W.weather], "clear", "given back when the rally is over")
  eq(W.weather[#W.weather - 1], 0x1234)
end)

test("a rally with the weather left as it is sets none", function()
  world({["config.lua"] = 'return { weather_rally = "keep" }'})
  W.menu() W.pick("Championship") W.pick("Animal Crackers Rally")
  ok(W.shows("Conditions: As it is"))
  W.pick("Start")
  eq(W.store("rally").weather, nil)
  eq(#W.weather, 0)
end)

test("the weather is given back when the mod is closed in the middle of a stage", function()
  world({["config.lua"] = 'return { weather_attack = "thunder" }'})
  attack()
  eq(W.weather[1], W.joaat("am_thunder_storm"))
  fake.reload()
  eq(W.weather[2], 0x1234)
  eq(W.weather[3], "clear")
end)

test("with no voice.lua the notes are shown and nothing is played", function()
  local _, X, Y, Z = world()
  attack()
  W.drive(X, Y, Z, 25, {to = 400})
  eq(next(fake.sounds), nil, "no sound")
  W.menu() W.pick("Leave the stage")
  W.frames(2)
  W.pick("Settings")
  ok(W.shows("Co-driver's voice: no voice.lua"), "said in the settings")
end)

test("with voice.lua the co-driver reads each call out, one clip after another", function()
  local played = {}
  local _, X, Y, Z = world({
    ["voice.lua"] = 'return { ext = "wav", clips = {"left", "right", "1", "2", "3", "4", "5", "6", "into", "and", "100"} }',
    ["v-left.wav"] = "RIFF", ["v-3.wav"] = "RIFF", ["v-right.wav"] = "RIFF", ["v-100.wav"] = "RIFF",
    ["config.lua"] = 'return { call_order = "direction" }',
  })
  local play = fake.mod_vh.audio.play
  fake.mod_vh.audio.play = function(name, opts)
    played[#played + 1] = name
    return play(name, opts)
  end
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(40) W.stand(1200)
  W.frames(5)
  eq(played[1], "v-left.wav", "the first note is read out at the lights")
  -- the clip is still playing: the next waits
  eq(#played, 1)
  for id in pairs(fake.sounds) do fake.sounds[id] = nil end
  W.frames(3)
  eq(played[2], "v-3.wav", "then its number")
  for id in pairs(fake.sounds) do fake.sounds[id] = nil end
  waitGreen()
  W.drive(X, Y, Z, 25, {to = 200})
  eq(#played, 2, "nothing more until the next call")
  ok(W.shows("left 3") == nil)
end)

test("the settings in the menu are kept, and config.lua's mistakes are named", function()
  world({["config.lua"] = 'return { countdown = "five", call_order = "direction", no_such = 1, hud_scale = 9 }'})
  local log = table.concat(fake.logs, "\n")
  ok(log:find("countdown must be a number", 1, true), log)
  ok(log:find('there is no setting "no_such"', 1, true), log)
  W.menu() W.pick("Settings")
  ok(W.shows("A corner is called: right 6"), "config.lua's choice")
  W.pick("A corner is called")
  ok(W.shows("A corner is called: 6 right"))
  eq(W.store("cfg").call_order, "number")
  W.pick("Display: Clock and notes")
  eq(W.store("cfg").hud, 2)
  W.tap("ESCAPE") W.tap("ESCAPE")
  fake.reload()
  W.menu() W.pick("Settings")
  ok(W.shows("A corner is called: 6 right"), "the menu's choice wins over the file")
  ok(W.shows("Display: Notes only"))
end)

test("the mod says that Vice Shift is running when it hears from it, and sends it nothing of Vice Shift's", function()
  world()
  W.menu() W.pick("Help")
  ok(W.shows("Vice Shift is not seen"))
  fake.event("viceshift:state", '{"cap":0,"hide":0,"gear":0}')
  W.frames(2)
  ok(W.shows("Vice Shift is running: gears and cameras stay with it."))
  -- (its own events, and ViceMenu's two, which Vice Shift goes by to leave a menu's buttons alone)
  for _, e in ipairs(fake.emitted) do
    ok(e.name:find("^vicerally:") or e.name == "menu_opened" or e.name == "menu_closed", "sent " .. e.name)
  end
end)

test("an error in the middle of a stage lets the car go, gives the weather back and stops the mod quietly", function()
  local car = world({["config.lua"] = 'return { weather_attack = "fog" }'})
  fake.collision = false
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(40)
  ok(car.frozen, "held")
  fake.natives["ENTITY::HAS_COLLISION_LOADED_AROUND_ENTITY"] = function() error("the game said no") end
  W.frames(3)
  ok(not car.frozen, "let go")
  eq(W.weather[#W.weather], "clear")
  ok(W.noted("stopped after an error"), fake.last_note())
  local n = #fake.calls
  W.frames(50)
  eq(#fake.calls, n, "nothing more is asked of the game")
end)

test("a ViceHook without layers draws the same pieces straight", function()
  local drawn = {}
  local stub = {draw = {
    text = function(t) drawn[#drawn + 1] = t end, rect = function() end, poly = function() end,
    layer = function() error("no layers here") end,
  }}
  local f = assert(io.open("mod/hud.lua", "rb"))
  local text = f:read("a")
  f:close()
  local hud = assert(load(text, "@mod/hud.lua", "t", {vh = stub, math = math, pairs = pairs, ipairs = ipairs,
    tonumber = tonumber, tostring = tostring, pcall = pcall}))()
  hud.setup({layers = false, screen = {1920, 1080}})
  hud.clock({title = "Wetlands Circuit", time = "0:12.3", line = "Best 1:00.0"})
  hud.strip({{dir = "L", grade = 3, gtxt = "3", level = 1, sub = "don't cut", link = "100", label = "L3"},
             {grade = nil, label = "CREST", level = 0}})
  hud.lamps(2, 5, false, "4")
  hud.message("OFF THE ROUTE", nil, "Drive back to the road")
  hud.card({title = "Wetlands Circuit", lines = {{"Time", "1:00.000"}}, foot = "Stop the car"})
  hud.draw()
  local all = table.concat(drawn, "|")
  for _, want in ipairs({"Wetlands Circuit", "0:12.3", "Best 1:00.0", "3", "!", "don't cut", "100", "CREST", "4",
      "OFF THE ROUTE", "Drive back to the road", "Time", "1:00.000", "Stop the car"}) do
    ok(all:find(want, 1, true), "drawn: " .. want)
  end
  hud.clear()
  drawn = {}
  hud.draw()
  eq(#drawn, 0, "cleared")
end)

test("config.lua names every setting there is, with the mod's own defaults", function()
  local f = assert(io.open("mod/main.lua", "rb"))
  local main = f:read("a")
  f:close()
  local block = main:match("local DEFAULTS = (%b{})")
  local defaults = assert(load("return " .. block, "=defaults", "t", {}))()
  f = assert(io.open("mod/config.lua", "rb"))
  local shipped = assert(load(f:read("a"), "=config.lua", "t", {}))()
  f:close()
  for k, v in pairs(defaults) do eq(shipped[k], v, "config.lua's " .. k) end
  for k in pairs(shipped) do ok(defaults[k] ~= nil, "config.lua has a setting the mod doesn't know: " .. k) end
  -- and the mod reads it without a word
  W.setup()
  fake.files["config.lua"] = (function() local h = assert(io.open("mod/config.lua", "rb")) local t = h:read("a") h:close() return t end)()
  W.load()
  for _, l in ipairs(fake.logs) do ok(not l:find("config.lua", 1, true), l) end
end)

test("make-voice.ps1 makes every clip the notes can ask for, and no other", function()
  local f = assert(io.open("mod/make-voice.ps1", "rb"))
  local text = f:read("a")
  f:close()
  local listed, n = {}, 0
  for name, said in text:gmatch('@%("([%w%-]+)", "([^"]+)"%)') do listed[name] = said n = n + 1 end
  local clips = W.notes.clips()
  eq(n, #clips, "as many as the notes have (run tools/make-voice-script.lua)")
  for _, c in ipairs(clips) do eq(listed[c[1]], c[2], c[1]) end
  -- every word a prepared note asks for is a clip
  local have = {}
  for _, c in ipairs(clips) do have[c[1]] = true end
  local all = {}
  for name in pairs(W.notes.WORDS) do all[#all + 1] = {d = #all * 100 + 10, name} end
  for _, dir in ipairs({"left", "right"}) do
    for _, g in ipairs({1, 2, 3, 4, 5, 6, "hairpin", "square", "flat"}) do
      all[#all + 1] = {d = #all * 100 + 10, dir, g, "tightens", 2, "plus"}
    end
  end
  for _, order in ipairs({"direction", "number"}) do
    for _, nt in ipairs(W.notes.prepare(all, 1e9, order)) do
      for _, w in ipairs(nt.words) do ok(have[w], "no clip for the word " .. tostring(w)) end
      if nt.combo then ok(have[nt.combo], "no clip for " .. nt.combo) end
      if nt.link then ok(have[nt.link], "no clip for the link " .. nt.link) end
    end
  end
end)

test("the voice says a corner in one breath where it has the clip", function()
  local played = {}
  W.setup()
  local X, Y, Z = W.road(PIECES)
  W.load({
    ["stage-ac-wetlands-circuit.lua"] = W.file("ac-wetlands-circuit", "Wetlands Circuit", X, Y, Z),
    ["voice.lua"] = 'return { ext = "wav", clips = {"left-3", "left", "3", "100"} }',
    ["v-left-3.wav"] = "RIFF", ["v-100.wav"] = "RIFF",
    ["config.lua"] = 'return { call_order = "direction" }',
  })
  local play = fake.mod_vh.audio.play
  fake.mod_vh.audio.play = function(name, opts)
    played[#played + 1] = name
    return play(name, opts)
  end
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(40) W.stand(1200) W.frames(5)
  eq(played[1], "v-left-3.wav")
  for id in pairs(fake.sounds) do fake.sounds[id] = nil end
  W.frames(3)
  eq(played[2], nil, "the last note of a stage is joined to nothing")
end)
