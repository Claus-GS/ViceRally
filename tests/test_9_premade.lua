-- The way through a stage from the menu, and the stages that come with the mod: their files as they are in mod/,
-- read and driven in the stand-in game. (What this can't show: that the lines sit on the game's ground. That is
-- seen in the game.)
local W = dofile("tests/support/world.lua")
local geom, stage, rally = W.geom, W.stage, W.rally

local function near(got, want, by, what)
  if math.abs(got - want) > by then
    error((what or "value") .. ": got " .. tostring(got) .. ", want " .. tostring(want) .. " within " .. by, 2)
  end
end

-- The courses of courses.lua by id.
local NAMES = {}
for _, area in ipairs(dofile("mod/courses.lua").areas) do
  for _, c in ipairs(area.courses) do NAMES[c.id] = c.name end
end
local FILES, IDS = W.shipped()

-- The six courses of the Animal Crackers Rally as laps of their own, 6 km from the car: stage files as the recorder
-- writes them. The menu's way through a stage is shown on these, whatever comes with the mod.
local SIDES = {["ac-wetlands-circuit"] = 300, ["ac-landfill"] = 260, ["ac-red-canyon-run"] = 200,
               ["ac-farm-tour"] = 240, ["ac-golf-tour"] = 280, ["ac-log-jam"] = 320}
local LAPS
local function laps()
  if LAPS then return LAPS end
  LAPS = {}
  local k = 0
  for id, side in pairs(SIDES) do
    k = k + 1
    local p = {}
    for _ = 1, 4 do
      p[#p + 1] = {"s", side}
      p[#p + 1] = {"l", 30, 90}
    end
    local X, Y, Z = W.road(p, {x = 6000.0 + k * 1500, y = 3000.0})
    LAPS["stage-" .. id .. ".lua"] = W.file(id, NAMES[id], X, Y, Z)
  end
  return LAPS
end

local function prepared(id, reverse, files)
  local raw = assert(stage.parse((files or FILES)["stage-" .. id .. ".lua"]))
  return assert(stage.prepare(raw, {reverse = reverse})), raw
end

-- The game with the mod and stage files: the ones that come with the mod, or `files`.
local function world(config, files)
  W.setup()
  local all = {}
  for name, text in pairs(files or FILES) do all[name] = text end
  if config then all["config.lua"] = config end
  W.load(all)
end

local function waitGreen()
  for _ = 1, 600 do
    if W.shows("GO") then return end
    W.frames(1)
  end
  error("no green light", 2)
end

-- From the menu's `mode` row to the green light of a stage; the car is put on the line (it is 6 km away).
local function toGreen(mode, id, reverse)
  W.menu()
  W.pick(mode)
  W.pick(NAMES[id])
  if reverse then W.pick("Direction") end
  W.pick("Start")
  W.frames(60)
  W.stand(1200)
  waitGreen()
end

test("a stage that comes with the mod says where its line is from, and has notes both ways and a reference time",
  function()
  for name in pairs(FILES) do
    ok(NAMES[name:match("^stage%-(.*)%.lua$")], name .. " is not a course of courses.lua")
  end
  for _, id in ipairs(IDS) do
    local text = FILES["stage-" .. id .. ".lua"]
    ok(text:find("NOT YET DRIVEN IN THE GAME", 1, true), id .. ": says it is untested")
    ok(text:find("_trackdata", 1, true) and text:find("story000.rpf", 1, true) and
       text:find("Animal Crackers", 1, true), id .. ": says where the line comes from")
    for _, reverse in ipairs({false, true}) do
      local st, raw = prepared(id, reverse)
      local what = id .. (reverse and " reverse" or "")
      eq(raw.premade, true, what)
      eq(raw.name, NAMES[id], what)
      eq(#st.note_warnings, 0, what .. ": " .. tostring(st.note_warnings[1]))
      ok(st.finish > 400, what .. ": length " .. st.finish)
      ok(#st.notes >= 4, what .. ": " .. #st.notes .. " notes")
      ok(st.reference > 20, what .. ": reference " .. st.reference)
      ok(not st.rot_warning, what .. ": " .. tostring(st.rot_warning))
      -- the line: no gaps, no steps
      for i = 1, st.n do
        ok(st.X[i] == st.X[i] and st.Y[i] == st.Y[i] and st.Z[i] == st.Z[i], what .. ": a point is not a number")
        if i > 1 then
          local d = st.S[i] - st.S[i - 1]
          ok(d > 0.4 and d < 16, what .. ": points " .. d .. " m apart at " .. st.S[i])
          ok(math.abs(st.Z[i] - st.Z[i - 1]) < 0.6 * d + 0.5, what .. ": a step in height at " .. st.S[i])
        end
      end
      -- the car is put down facing along the line
      local h = geom.heading(st.X[2] - st.X[1], st.Y[2] - st.Y[1])
      near(math.abs((st.start.rot.z - h + math.pi) % (2 * math.pi) - math.pi), 0, 0.2, what .. ": start heading")
    end
  end
end)

test("no stage of the Thrillbilly Mud Club is left in the mod", function()
  local p = io.popen("ls mod tools/premade 2>/dev/null")
  local names = p:read("a")
  p:close()
  ok(not names:find("stage%-mc%-"), "a Mud Club stage file is still there")
  ok(not names:find("stage%-mk%-"), "a Mount Kalaga slot's file is still there")
  for _, f in ipairs({"mod/courses.lua", "mod/README.md", "mod/main.lua", "mod/config.lua"}) do
    local h = assert(io.open(f, "rb"))
    local text = h:read("a"):lower()
    h:close()
    for _, word in ipairs({"mud club", "thrillbilly", "frogswater", "trash dash", "sludge rush", "dirt slam",
                           "muck scramble", "hog hustle", "big mud", "figure 8"}) do
      ok(not text:find(word, 1, true), f .. " still says " .. word)
    end
  end
end)

test("the stage files are the ones tools/make-premade.lua makes from the recorded lines", function()
  local made = assert(loadfile("tools/make-premade.lua"))("--return")
  local n = 0
  for id, text in pairs(made) do
    n = n + 1
    ok(text == FILES["stage-" .. id .. ".lua"], "mod/stage-" .. id .. ".lua is not what the maker writes: run it again")
  end
  eq(n, #IDS, "stages made")
end)

test("Stage and Time attack list the courses with their lengths; those without a line are still to record",
  function()
  world(nil, laps())
  for _, mode in ipairs({"Stage", "Time attack"}) do
    W.menu() W.pick(mode)
    ok(W.shows("Animal Crackers: Big Pine") and W.shows("Animal Crackers: Redshaw's"))
    ok(W.shows("Wetlands Circuit   1.4 km, lap"), tostring(W.shows("Wetlands Circuit")))
    ok(W.shows("Log Jam   1.5 km, lap"), tostring(W.shows("Log Jam")))
    ok(W.shows("Strip Mine: not recorded yet") and W.shows("Mountainside: not recorded yet"))
    W.tap("ESCAPE") W.tap("ESCAPE")
    W.frames(2)
  end
  W.menu() W.pick("Championship")
  ok(W.shows("The season   3 rallies, 16 stages"), tostring(W.shows("The season")))
  ok(W.shows("Animal Crackers Rally   6 stages") and W.shows("Backroads Reverse Rally   5 stages, 1 more to record")
    and W.shows("Leonida Dirt Finale   5 stages, 1 more to record"), tostring(W.shows("Backroads")))
  ok(not W.shows("Redshaw's Hill Rally"), "a rally none of whose stages has a file is not shown")
end)

test("the menu's order: Stage, the stage, its conditions, Start", function()
  world(nil, laps())
  W.menu()
  eq(W.hot(), "Stage")
  W.pick("Stage")
  W.pick("Red Canyon Run")
  ok(W.shows("Red Canyon Run   1.0 km, a lap"), tostring(W.shows("Red Canyon Run")))
  ok(W.shows("One run against the field's times"))
  W.frames(1)
  eq(W.hot(), "Conditions: As it is", "the conditions come first")
  W.pick("Conditions")
  W.pick("Fog")
  W.frames(1)
  eq(W.hot(), "Conditions: Fog", "back on the stage's page")
  W.tap("DOWN")
  eq(W.hot(), "Start", "and Start is the next row")
  W.tap("RETURN")
  eq(W.weather[1], W.joaat(rally.WEATHER_BY_ID.fog.game), "the weather is set")
  W.frames(60)
  local put = fake.called("ENTITY::SET_ENTITY_COORDS")
  eq(#put, 1, "the car is put on the start line")
  local st = prepared("ac-red-canyon-run", false, laps())
  near(W.car.pos.x, st.start.x, 0.01) near(W.car.pos.y, st.start.y, 0.01)
end)

-- A stage is driven down its line at 20 m/s: every note is called once and in order, the clock stops at the
-- finish and not before, and nothing counts as off the route. Every stage that comes with the mod, and one lap
-- as the recorder writes it.
local function driven(id, reverse, files)
  local what = NAMES[id] .. (reverse and ", reverse" or "")
  test("driven from the menu to its finish: " .. what, function()
    world(nil, files)
    local st = prepared(id, reverse, files)
    toGreen(reverse and "Time attack" or "Stage", id, reverse)
    near(W.car.pos.x, st.start.x, 0.01, "on the line")
    W.drive(st.X, st.Y, st.Z, 20, {to = st.finish - 30})
    eq(#W.events("finish"), 0, "no finish before the finish line")
    W.drive(st.X, st.Y, st.Z, 20, {from = st.finish - 30, to = st.finish + 15})
    local fin = W.events("finish")
    eq(#fin, 1, "one finish")
    eq(fin[1].stage, id) eq(fin[1].reverse, reverse) eq(fin[1].penalties, 0)
    near(fin[1].time, st.finish / 20 * 1000, 150, "the time is the whole stage's")
    local said = W.events("note")
    eq(#said, #st.notes, "every note is called once")
    for k = 2, #said do ok(said[k].d >= said[k - 1].d, "in order: note " .. k) end
    ok(not W.noted("off the route") and not W.noted("wrong way"), tostring(fake.last_note()))
    if not reverse then
      ok(W.shows("STAGE"), "the card's tag")
      ok(W.shows("of 12"), "a place among the field")
    else
      ok(W.shows("TIME ATTACK"))
    end
  end)
end
for _, id in ipairs(IDS) do
  driven(id, false)
  driven(id, true)
end
driven("ac-golf-tour", false, laps())
driven("ac-golf-tour", true, laps())

test("Stage is one run against the field: a place, the field's times, and nothing of it is kept as a rally", function()
  world(nil, laps())
  toGreen("Stage", "ac-red-canyon-run")
  local st = prepared("ac-red-canyon-run", false, laps())
  ok(W.shows("Red Canyon Run") and not W.shows("SS1"), "no stage number on the clock")
  W.drive(st.X, st.Y, st.Z, 45, {to = st.finish + 15})
  W.stand(1500)
  ok(W.shows("1st of 12"), tostring(W.shows("of 12")))
  eq(W.store("rally"), nil, "not kept")
  eq(W.store("champ"), nil)
  ok(W.store("records")["ac-red-canyon-run"], "your time is kept as your best")
  W.pick("The field's times")
  ok(W.shows("Red Canyon Run   National"))
  ok(W.shows("You"), "your row")
  W.pick("Back")
  -- again, and from the other end
  W.pick("Run it again")
  W.frames(60) W.stand(1200)
  waitGreen()
  W.drive(st.X, st.Y, st.Z, 12, {to = st.finish + 15})
  W.stand(1500)
  ok(W.shows("12th of 12") or W.shows("11th of 12"), tostring(W.shows("of 12")))
  W.pick("Run it the other way")
  W.frames(60) W.stand(1200)
  waitGreen()
  local rv = prepared("ac-red-canyon-run", true, laps())
  near(W.car.pos.x, rv.start.x, 0.01, "at the other end")
  W.drive(rv.X, rv.Y, rv.Z, 45, {to = rv.finish + 15})
  W.stand(1500)
  eq(W.events("finish")[3].reverse, true)
  W.pick("Another stage")
  ok(W.shows("Wetlands Circuit   1.4 km"), "back on the list of stages")
  eq(W.store("rally"), nil)
end)

test("a stage run is no bar to a rally, and a rally that is on keeps Stage off the menu", function()
  world(nil, laps())
  toGreen("Stage", "ac-red-canyon-run")
  W.menu() W.pick("Leave the stage")
  W.tap("ESCAPE")
  W.frames(2)
  W.menu() W.pick("Championship") W.pick("Animal Crackers Rally") W.pick("Start")
  ok(W.store("rally"), "the rally is on")
  eq(W.store("rally").id, "crackers")
  W.menu()
  ok(not W.shows("Time attack"), "no time attack while a rally is on")
  W.pick("Rally: Animal Crackers")
  ok(W.shows("SS6  Log Jam"), "its six stages")
end)

test("the start of a stage is 6 km off: the car is put there even when you drive to the starts yourself", function()
  world('return { drive_attack = true }', laps())
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(60)
  eq(#fake.called("ENTITY::SET_ENTITY_COORDS"), 1, "put on the line")
  ok(not W.shows("DRIVE TO THE START"))
  -- from near by, you drive
  W.menu() W.pick("Leave the stage") W.tap("ESCAPE") W.frames(2)
  local st = prepared("ac-wetlands-circuit", false, laps())
  W.put(st.start.x + 300, st.start.y, st.start.z, 0)
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(20)
  ok(W.shows("DRIVE TO THE START"), "near by you drive to it")
  eq(#fake.called("ENTITY::SET_ENTITY_COORDS"), 1, "not moved again")
end)
