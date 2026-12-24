-- The performance check: the game's frame rate with the mod working and with it doing nothing, turn about on one
-- drive. First its sums (perf.lua), then the check in the stand-in game: what a turn with the mod doing nothing
-- really is, what the stage does when the mod takes it up again, what is shown and kept, and what stops it.
local W = dofile("tests/support/world.lua")
local perf = dofile("mod/perf.lua")

local function near(got, want, by, what)
  if math.abs(got - want) > by then
    error((what or "value") .. ": got " .. tostring(got) .. ", want " .. tostring(want) .. " within " .. by, 2)
  end
end

-- A long road: at 20 m/s a check of six turns each way (66 s) is 1320 m of it.
local PIECES = {{"s", 600}, {"l", 60, 90}, {"s", 700}, {"r", 50, 90}, {"s", 800}, {"l", 80, 60}, {"s", 900}}

local function world(files, o)
  local car = W.setup(o)
  local X, Y, Z = W.road(PIECES)
  local f = files or {}
  f["stage-ac-wetlands-circuit.lua"] = W.file("ac-wetlands-circuit", "Wetlands Circuit", X, Y, Z)
  W.load(f)
  return car, X, Y, Z
end

local function toGreen()
  W.frames(40)
  W.stand(1200)
  for _ = 1, 400 do
    if W.shows("GO") then return end
    W.frames(1)
  end
  error("no green light")
end

local function attack()
  W.menu()
  W.pick("Time attack")
  W.pick("Wetlands Circuit")
  W.pick("Start")
  toGreen()
end

-- The check begun from the menu on the stage that is being run.
local function checkNow()
  W.menu()
  W.pick("Performance check")
  W.pick("Check now")
  W.frames(2)
end

local function logged(pattern)
  for i = #fake.logs, 1, -1 do
    if fake.logs[i]:find(pattern, 1, true) then return fake.logs[i] end
  end
end

local function markers()
  local n = 0
  for _ in pairs(fake.markers) do n = n + 1 end
  return n
end

-- ---- the sums ---------------------------------------------------------------------------------------------------

test("the turns go on, off, off, on, so a drive that gets heavier weighs on both kinds the same", function()
  local order = {}
  for k = 1, 8 do order[k] = perf.on(k) and "on" or "off" end
  eq(table.concat(order, " "), "on off off on on off off on")
  local on, off = 0, 0
  for k = 1, 12 do
    if perf.on(k) then on = on + k else off = off + k end
  end
  eq(on, off, "the turns of each kind lie as early and as late as the other's")
  eq(perf.minutes(6), "about a minute")
  eq(perf.minutes(24), "about 4 minutes")
end)

test("the result: frames over time each way, the difference, and whether the drive alone explains it", function()
  -- 60 frames a second both ways, the turns a little apart: nothing can be told
  local m = perf.new(3)
  for _, frames in ipairs({300, 303, 298, 301, 302, 299}) do perf.add(m, frames, 5.0, 5.0, 0.021) end
  ok(perf.done(m))
  local r = assert(perf.result(m))
  near(r.fps_on, 60.2, 0.001) near(r.fps_off, 60.0, 0.001)  -- (on: turns 1, 4 and 5; off: 2, 3 and 6)
  ok(not r.told, "a fifth of a frame a second between turns that differ by more among themselves: not told")
  ok(perf.verdict(r):find("No difference", 1, true), perf.verdict(r))
  eq(#r.on, 3) eq(#r.off, 3)
  eq(r.clock, "exact")
  -- the mod working costs two milliseconds a frame, every turn: told, and said in milliseconds
  m = perf.new(3)
  for k = 1, 6 do perf.add(m, perf.on(k) and 250 or 278, 5.0, 5.0) end
  r = assert(perf.result(m))
  near(r.ms_on, 20.0, 0.001) near(r.ms_off, 17.986, 0.001)
  ok(r.told and r.diff_ms > 2.0, "told")
  ok(perf.verdict(r):find("2.01 ms longer", 1, true), perf.verdict(r))
  eq(perf.headline(r), "ON 50.0 FPS   OFF 55.6 FPS")
  -- the other way round is the road's doing, and is said so
  m = perf.new(2)
  for k = 1, 4 do perf.add(m, perf.on(k) and 300 or 250, 5.0, 5.0) end
  r = assert(perf.result(m))
  ok(r.told and r.diff_ms < 0)
  ok(perf.verdict(r):find("the road differed", 1, true), perf.verdict(r))
end)

test("it takes two turns each way, and a clock that doesn't keep time is not gone by", function()
  local m = perf.new(6)
  perf.add(m, 300, 5.0, 5.0) perf.add(m, 300, 5.0, 5.0) perf.add(m, 300, 5.0, 5.0)
  local r, why = perf.result(m)
  eq(r, nil)
  ok(why:find("two turns each way", 1, true), why)
  -- the exact clock ran at half speed (a processor's time, say): ViceHook's is used, and the result says so
  m = perf.new(2)
  for _ = 1, 4 do perf.add(m, 300, 2.5, 5.0) end
  r = assert(perf.result(m))
  eq(r.clock, "ticks")
  near(r.fps_on, 60.0, 0.001)
  -- ViceHook's own meter for the mod: the mean of the turns' averages, and the most
  perf.meter(m, 0.010, 0.05) perf.meter(m, 0.014, 0.03)
  r = assert(perf.result(m))
  near(r.own_ms, 0.012, 1e-9) near(r.own_most, 0.05, 1e-9)
  ok(perf.valid(r), "a finding is a finding")
  ok(not perf.valid({fps_on = 1}), "half a finding is not")
  ok(not perf.valid("x"))
end)

-- ---- in the game ------------------------------------------------------------------------------------------------

test("a turn with the mod doing nothing: nothing asked of the game, nothing drawn, no dot on the minimap", function()
  local _, X, Y, Z = world()
  attack()
  W.drive(X, Y, Z, 20, {to = 60})
  ok(markers() > 0, "the minimap's dots are there in a stage")
  checkNow()
  ok(W.noted("performance check, about a minute"), fake.last_note())
  -- the first turn has the mod working: half a second to settle, five seconds measured
  local s = W.drive(X, Y, Z, 20, {from = 60, to = 60 + 20 * 5.0})
  ok(W.shows("Performance check"), "the clock says what is going on")
  ok(#fake.draws > 0 and markers() > 0, "working: the display and the dots")
  s = W.drive(X, Y, Z, 20, {from = s, to = s + 20 * 1.0})
  -- the second and third turn: nothing
  local calls, quiet = #fake.calls, 0
  for _ = 1, 200 do
    s = W.drive(X, Y, Z, 20, {from = s, to = s + 20 * W.DT / 1000})
    if #fake.draws == 0 then quiet = quiet + 1 end
  end
  eq(quiet, 200, "nothing is drawn for a whole turn")
  eq(markers(), 0, "the dots are gone")
  ok(#fake.calls - calls <= 2, "nothing is asked of the game but its count of frames at a turn's two ends: " ..
    (#fake.calls - calls) .. " calls in 200 frames")
  eq(#fake.blocked, 0, "no button is kept from the game")
end)

test("the mod takes the stage up again where the car is, and the result is shown and kept", function()
  local _, X, Y, Z = world()
  attack()
  checkNow()
  local s, offRoute, turns, was = 0.0, false, 0, true
  for _ = 1, 4300 do  -- 68.8 s
    s = W.drive(X, Y, Z, 20, {from = s, to = s + 20 * W.DT / 1000})
    local on = #fake.draws > 0
    if on ~= was then turns, was = turns + 1, on end
    if W.shows("OFF THE ROUTE") then offRoute = true end
    if W.store("perf") then break end
  end
  ok(not offRoute, "the car was never taken to be off the route")
  ok(turns >= 5, "the display went off and on: " .. turns .. " changes")
  local r = W.store("perf")
  ok(r, "the result is kept in the store")
  near(r.fps_on, 62.5, 0.2, "frames a second with the mod working") near(r.fps_off, 62.5, 0.2, "doing nothing")
  eq(#r.on, 6) eq(#r.off, 6)
  ok(not r.told, "no difference in a game that draws every frame in 16 ms")
  eq(r.stage, "ac-wetlands-circuit")
  eq(r.clock, "exact", "the exact clock kept time")
  ok(W.shows("ON 62.5 FPS   OFF 62.5 FPS"), "the plate: " .. tostring(W.shows("FPS")))
  ok(W.shows("No difference that can be told"), "and what it comes to")
  ok(W.noted("ON 62.5 FPS"), fake.last_note())
  ok(logged("performance check on ac-wetlands-circuit: 62.5 fps with the mod working"), "and a line in the log")
  -- the stage goes on with the mod working: notes, dots, the clock
  W.drive(X, Y, Z, 20, {from = s, to = s + 100})
  ok(#fake.draws > 0 and markers() > 0, "working again")
  ok(W.shows("Checked: this time is not kept"), "the clock says the time is not kept")
  -- the page shows the last result
  W.car.speed = 0
  W.menu()
  W.pick("Performance check")
  ok(W.shows("Last: 62.5 fps working, 62.5 fps doing nothing"), "on the page")
  ok(W.shows("Check now"), "and another can be run")
end)

test("standing still through a check: the dots and the display are back in every turn with the mod working",
  function()
  world({["config.lua"] = "return {perf_turns = 2}"})
  attack()
  checkNow()
  local seen = {}
  for _ = 1, 1500 do
    W.stand(W.DT)
    local on = #fake.draws > 0
    if #seen == 0 or seen[#seen].on ~= on then seen[#seen + 1] = {on = on, dots = 0, frames = 0} end
    local t = seen[#seen]
    t.frames = t.frames + 1
    if markers() > 0 then t.dots = t.dots + 1 end
    if W.store("perf") then break end
  end
  ok(W.store("perf"), "it came to its end standing still")
  ok(#seen >= 3, "on, off, on: " .. #seen)
  for i, t in ipairs(seen) do
    if t.on then
      ok(t.dots >= t.frames - 2, ("turn %d, working: the dots are there (%d of %d frames)"):format(i, t.dots, t.frames))
    else
      eq(t.dots, 0, "doing nothing: no dots")
    end
  end
  ok(not W.shows("OFF THE ROUTE"))
end)

test("a stage the check ran on is finished without a time being kept", function()
  local _, X, Y, Z = world({["config.lua"] = "return {perf_turns = 2}"})
  attack()
  checkNow()
  local s = W.drive(X, Y, Z, 30, {to = 30 * 23})  -- four turns: 22 s
  ok(W.store("perf"), "the check is over")
  W.drive(X, Y, Z, 30, {from = s})
  W.frames(5)
  eq(#W.events("finish"), 1, "the stage was finished")
  eq(W.events("finish")[1].kept, false, "and its finish says the time is not kept")
  ok(W.shows("PERFORMANCE CHECK"), "the card says why")
  ok(W.shows("Not kept: the performance check ran"), "in words")
  eq(W.store("records"), nil, "no record")
end)

test("a game that is slower with the mod working: said in milliseconds, on the plate and on the page", function()
  local _, X, Y, Z = world({["config.lua"] = "return {perf_turns = 3}"})
  attack()
  checkNow()
  local s = 0.0
  for _ = 1, 3000 do
    -- (the game is made to take 20 ms over a frame while the mod draws, 16 while it does not)
    W.DT = #fake.draws > 0 and 20 or 16
    s = W.drive(X, Y, Z, 15, {from = s, to = s + 15 * W.DT / 1000})
    if W.store("perf") then break end
  end
  W.DT = 16
  local r = W.store("perf")
  ok(r, "the check came to its end")
  near(r.fps_on, 50.0, 0.6) near(r.fps_off, 62.5, 0.8)
  ok(r.told and r.diff_ms > 3.5, "told: " .. r.diff_ms)
  ok(W.shows("With ViceRally working a frame took"), tostring(W.shows("frame took")))
  near(r.worst_on, 20, 1.01, "the longest frame, working") near(r.worst_off, 16, 4.01, "and doing nothing")
end)

test("from the page with no stage on: the stage is started, and the check begins as the lights go out", function()
  local car, X, Y, Z = world()
  W.menu()
  W.pick("Performance check")
  ok(W.shows("On: Wetlands Circuit"), "the stage it will be run on")
  ok(W.shows("Length: about a minute"))
  W.pick("Length")
  ok(W.shows("Length: about 2 minutes"), "longer")
  eq(W.store("cfg").perf_turns, 12, "kept")
  W.pick("Check from its start")
  eq(car.fixed, 1, "the car is repaired, as at any start")
  ok(not logged("performance check on"), "not yet")
  toGreen()
  ok(logged("performance check on ac-wetlands-circuit: 12 turns each way"), "begun at the green light")
  W.drive(X, Y, Z, 20, {to = 20 * 7})
  eq(#fake.draws, 0, "the second turn: nothing")
end)

test("not in a rally: its stages' times have to count", function()
  local _, X, Y, Z = world()
  W.menu()
  W.pick("Championship")
  W.pick("Animal Crackers")
  W.pick("Drive to each start myself")
  W.pick("Start")
  toGreen()
  W.drive(X, Y, Z, 20, {to = 50})
  W.car.speed = 0
  W.menu()
  W.pick("Performance check")
  ok(W.shows("Not in a rally"), "said on the page")
  ok(not W.shows("Check now"), "and there is no row to begin it")
end)

test("the menu opened in a check ends it: with two turns each way there is a result, with less there is none", function()
  local _, X, Y, Z = world()
  attack()
  checkNow()
  local s = W.drive(X, Y, Z, 20, {to = 20 * 8})  -- in the second turn, the mod doing nothing
  eq(#fake.draws, 0)
  W.menu()
  ok(W.shows("Championship"), "the menu opens in a turn with the mod doing nothing, too")
  ok(W.noted("the performance check stopped, the menu was opened"), fake.last_note())
  eq(W.store("perf"), nil, "nothing to compare, nothing kept")
  W.tap("ESCAPE")
  W.frames(3)
  s = W.drive(X, Y, Z, 20, {from = s, to = s + 60})
  ok(not W.shows("OFF THE ROUTE"), "and the stage was taken up where the car is")
  -- again, and this time it is stopped after four turns
  checkNow()
  W.drive(X, Y, Z, 20, {from = s, to = s + 20 * 24})
  W.menu()
  local r = W.store("perf")
  ok(r, "kept")
  eq(#r.on, 2) eq(#r.off, 2)
  eq(r.stopped, "the menu was opened")
  W.pick("Performance check")
  ok(W.shows("It ended early: the menu was opened"), "the page says it was cut short")
end)

test("the game standing still in a turn (the pause menu): that turn is run again and not counted", function()
  local _, X, Y, Z = world({["config.lua"] = "return {perf_turns = 2}"})
  attack()
  checkNow()
  local s = W.drive(X, Y, Z, 20, {to = 20 * 3})
  -- three seconds in which the game runs no mod, in the first turn
  fake.now = fake.now + 3000
  fake.game_time = fake.game_time + 3000
  local n = 0
  for _ = 1, 2400 do
    s = W.drive(X, Y, Z, 20, {from = s, to = s + 20 * W.DT / 1000})
    n = n + 1
    if W.store("perf") then break end
  end
  local r = W.store("perf")
  ok(r, "it came to its end")
  eq(#r.on, 2) eq(#r.off, 2)
  near(r.fps_on, 62.5, 0.3, "the turn with the pause in it was not counted")
  ok(n * W.DT > 22000, "the first turn was run a second time: " .. n * W.DT .. " ms")
end)

test("no check is on: the frame function looks at one thing more, and nothing else changes", function()
  local _, X, Y, Z = world()
  attack()
  local before = #fake.calls
  W.drive(X, Y, Z, 20, {to = 100})
  local calls = #fake.calls - before
  ok(calls > 0)
  for _, c in ipairs(fake.calls) do
    ok(c.name ~= "MISC::GET_FRAME_COUNT", "the game's count of frames is only read in a check")
  end
  ok(not logged("performance check"), "nothing of it in the log")
end)
