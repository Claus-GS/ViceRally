-- A rally and a championship in the stand-in game: road sections, stages, standings, points, and what is kept.
local W = dofile("tests/support/world.lua")
local geom = W.geom

local function near(got, want, by, what)
  if math.abs(got - want) > by then
    error((what or "value") .. ": got " .. tostring(got) .. ", want " .. tostring(want) .. " within " .. by, 2)
  end
end

local ROADS = {}
local function road(id, name, pieces, x, y)
  local X, Y, Z = W.road(pieces, {x = x, y = y})
  ROADS[id] = {X = X, Y = Y, Z = Z, finish = geom.along(X, Y)[#X] - 40, name = name}
  return W.file(id, name, X, Y, Z)
end

-- Two of the Big Pine courses recorded, on roads of their own a kilometre apart.
local function world(config)
  W.setup()
  local files = {
    ["stage-ac-wetlands-circuit.lua"] = road("ac-wetlands-circuit", "Wetlands Circuit", {{"s", 250}, {"l", 40, 90}, {"s", 300}}, 0, 0),
    ["stage-ac-landfill.lua"] = road("ac-landfill", "Landfill", {{"s", 200}, {"r", 30, 90}, {"s", 350}}, 1000, 0),
  }
  if config then files["config.lua"] = config end
  W.load(files)
end

local function waitGreen()
  for _ = 1, 600 do
    if W.shows("GO") then return end
    W.frames(1)
  end
  error("no green light", 2)
end

-- The car drives to the start of a course (it is simply there, stopped and facing along it), the lights run, and
-- it drives the stage at `speed` (o.reverse: from the course's other end). Then it stops, and the menu opens on
-- the result.
local function runStage(id, speed, o)
  o = o or {}
  local r = ROADS[id]
  local X, Y, Z, finish = r.X, r.Y, r.Z, r.finish
  if o.reverse then
    X, Y, Z = geom.reverse(X, Y, Z)
    finish = geom.along(X, Y)[#X] - 40
  end
  W.put(X[1], Y[1], Z[1], geom.heading(X[2] - X[1], Y[2] - Y[1]))
  W.frames(40)
  W.stand(1000)
  waitGreen()
  W.drive(X, Y, Z, speed, {to = o.to or finish + 15})
  if not o.to then W.stand(1500) end
end

-- Championship, then one rally of the list, then Start: the first stage is on.
local function startRally()
  W.menu()
  W.pick("Championship")
  W.pick("Animal Crackers Rally")
  ok(W.shows("SS1  Wetlands Circuit"), "the rally's start page lists its stages")
  W.pick("Start")
end

test("the championship page lists the season and the rallies that can be run, with the stages that have a file",
  function()
  world()
  W.menu() W.pick("Championship")
  ok(W.shows("Leonida Dirt Championship"))
  ok(W.shows("The season   3 rallies, 6 stages"), tostring(W.shows("The season")))
  ok(W.shows("Animal Crackers Rally   2 stages, 4 more to record"), tostring(W.shows("Animal Crackers Rally")))
  ok(W.shows("Backroads Reverse Rally   2 stages, 4 more to record"), tostring(W.shows("Backroads")))
  ok(W.shows("Leonida Dirt Finale   2 stages, 4 more to record"), tostring(W.shows("Leonida")))
  ok(not W.shows("Redshaw's Hill Rally"), "a rally none of whose stages has a file is not shown")
  -- a rally's start page: its conditions, its field, its stages
  W.pick("Backroads Reverse Rally")
  ok(W.shows("Backroads Reverse Rally   2 stages"))
  ok(W.shows("Conditions: Forecast"))
  ok(W.shows("Field: National"))
  ok(W.shows("SS1  Wetlands Circuit (reverse)") and W.shows("SS2  Landfill (reverse)"), tostring(W.shows("SS1")))
  W.pick("Back")
  ok(W.shows("The season   3 rallies"), "back on the championship page")
end)

test("a rally can't be started on foot", function()
  world()
  fake.enter(nil)
  W.menu() W.pick("Championship") W.pick("Animal Crackers Rally") W.pick("Start")
  ok(W.noted("get in a car"), fake.last_note())
  eq(W.store("rally"), nil)
end)

test("in a rally you drive to the start, which is marked on the map; stopping on the line starts the lights", function()
  world()
  startRally()
  ok(W.shows("DRIVE TO THE START"), "told")
  local n, mark = 0, nil
  for _, m in pairs(fake.markers) do n, mark = n + 1, m end
  eq(n, 1, "one marker")
  near(mark.pos.x, ROADS["ac-wetlands-circuit"].X[1], 0.01)
  eq(#fake.called("ENTITY::SET_ENTITY_COORDS"), 0, "the car is not moved")
  -- on the line but facing the wrong way: nothing starts
  W.put(0, 0, 10, math.pi)
  W.frames(60)
  ok(W.shows("TURN THE CAR"), "told to turn")
  W.put(0, 0, 10, 0)
  W.frames(40)
  ok(W.shows("HOLD ON THE START LINE"))
  eq(next(fake.markers), nil, "the marker is gone")
  W.stand(1000)
  waitGreen()
  ok(W.shows("SS1  Wetlands Circuit"), "the stage's number on the clock")
end)

test("or the menu puts the car on the line", function()
  world()
  startRally()
  W.menu()
  W.pick("Put me on the start line")
  W.frames(60)
  near(W.car.pos.x, ROADS["ac-wetlands-circuit"].X[1], 0.01)
  ok(W.shows("HOLD ON THE START LINE"))
end)

test("a stage's result has your place on the stage and in the rally, and the rally goes on to the next", function()
  world()
  startRally()
  runStage("ac-wetlands-circuit", 30)
  local ra = W.store("rally")
  eq(ra.idx, 2)
  eq(#ra.done, 1)
  near(ra.done[1].yours, ROADS["ac-wetlands-circuit"].finish / 30 * 1000, 30)
  ok(W.shows("SS1 of 2"), "the card's tag")
  ok(W.shows("of 12"), "the stage place: " .. tostring(W.shows("Stage")))
  ok(W.shows("Next, SS2: Landfill"), "the menu offers the next stage")
  W.pick("Next, SS2")
  ok(W.shows("DRIVE TO THE START"))
  runStage("ac-landfill", 30)
  ra = W.store("rally")
  ok(ra.finished, "finished")
  ok(ra.pos >= 1 and ra.pos <= 12)
  W.pick("Rally result")
  ok(W.shows("You finished " .. ra.pos), tostring(W.shows("You finished")))
  W.pick("Close the rally")
  eq(W.store("rally"), nil, "the rally is closed")
  W.frames(3)
end)

test("driven flat out you win; crawling you are last: the rivals are times around the stage's reference", function()
  world()
  startRally()
  runStage("ac-wetlands-circuit", 70)
  ok(W.shows("1st of 12"), tostring(W.shows("of 12")))
  world()
  startRally()
  runStage("ac-wetlands-circuit", 6)
  -- (a rival with a puncture can still be behind)
  ok(W.shows("12th of 12") or W.shows("11th of 12"), tostring(W.shows("of 12")))
end)

test("R1 + L3 in a rally puts the car back on the road where it left, for ten seconds", function()
  world()
  startRally()
  local r = ROADS["ac-wetlands-circuit"]
  runStage("ac-wetlands-circuit", 30, {to = 120})
  W.drive({0, 25, 25}, {120, 170, 215}, {10, 10, 10}, 25)   -- off into the field
  W.car.speed = 0
  W.hold("rb+ls", 700)
  near(W.car.pos.x, 0, 0.5, "on the line again")
  ok(W.car.pos.y > 100 and W.car.pos.y < 175, "near where it left: " .. W.car.pos.y)
  near(W.car.rot.z, 0, 0.01, "facing along the stage")
  ok(W.shows("BACK ON THE ROAD"))
  ok(W.shows("+10 s"), "on the clock")
  W.drive(r.X, r.Y, r.Z, 30, {from = W.car.pos.y, to = r.finish + 15})
  eq(W.events("finish")[1].penalties, 10000)
end)

test("retiring from a stage counts it as the fastest time and ten minutes, and the rally goes on", function()
  world()
  startRally()
  runStage("ac-wetlands-circuit", 30, {to = 150})
  W.menu()
  W.pick("Retire from this stage")
  ok(W.noted("counts as not finished"), fake.last_note())
  local ra = W.store("rally")
  eq(ra.idx, 2)
  ok(ra.done[1].retired)
  ok(ra.done[1].yours > 600000, "ten minutes and the best time")
  W.frames(3)
  W.tap("ESCAPE")
  W.menu()
  W.pick("Rally: Animal Crackers")
  ok(W.shows("not finished"), "in the stage list")
  ok(W.shows("Next, SS2: Landfill"))
end)

test("a rally is kept through a reload: it goes on where it was", function()
  world()
  startRally()
  runStage("ac-wetlands-circuit", 30)
  W.tap("ESCAPE") W.tap("ESCAPE")
  fake.reload()
  W.menu()
  ok(W.shows("Rally: Animal Crackers Rally"), "the rally is on the main page")
  W.pick("Rally: Animal Crackers")
  ok(W.shows("Next, SS2: Landfill"))
  W.pick("Standings")
  ok(W.shows("After SS1 of 2"))
  ok(W.shows("You"), "your row")
end)

test("the service before a stage repairs the car, when that is on", function()
  -- Farm Tour has the service in the Animal Crackers rally: with it and Wetlands Circuit recorded it is the second stage
  W.setup()
  W.load({
    ["stage-ac-wetlands-circuit.lua"] = road("ac-wetlands-circuit", "Wetlands Circuit", {{"s", 250}, {"l", 40, 90}, {"s", 300}}, 0, 0),
    ["stage-ac-farm-tour.lua"] = road("ac-farm-tour", "Farm Tour", {{"s", 500}}, 1000, 0),
  })
  startRally()
  eq(W.car.fixed, 1, "a rally starts with the car repaired")
  ok(W.noted("the rally starts with the car repaired"), fake.last_note())
  runStage("ac-wetlands-circuit", 30)
  eq(W.car.fixed, 1, "nothing more on the stage")
  W.pick("Next, SS2")
  eq(W.car.fixed, 2, "repaired at the service")
  eq(W.car.engine, 1000.0, "the engine too")
  ok(W.noted("service"), fake.last_note())
end)

test("between a rally's stages the damage is carried: no repair without a service, and none when that is off",
  function()
  -- Landfill is the Animal Crackers rally's second stage where Farm Tour has no file: no service before it
  W.setup()
  W.load({
    ["stage-ac-wetlands-circuit.lua"] = road("ac-wetlands-circuit", "Wetlands Circuit", {{"s", 250}, {"l", 40, 90}, {"s", 300}}, 0, 0),
    ["stage-ac-landfill.lua"] = road("ac-landfill", "Landfill", {{"s", 500}}, 1000, 0),
  })
  startRally()
  eq(W.car.fixed, 1, "the start")
  runStage("ac-wetlands-circuit", 30)
  W.pick("Next, SS2")
  eq(W.car.fixed, 1, "the second stage begins with the car as the first left it")
  -- with the setting off nothing is repaired at all
  W.setup()
  W.load({
    ["config.lua"] = "return {repair_service = false}",
    ["stage-ac-wetlands-circuit.lua"] = road("ac-wetlands-circuit", "Wetlands Circuit", {{"s", 250}, {"l", 40, 90}, {"s", 300}}, 0, 0),
    ["stage-ac-farm-tour.lua"] = road("ac-farm-tour", "Farm Tour", {{"s", 500}}, 1000, 0),
  })
  startRally()
  runStage("ac-wetlands-circuit", 30)
  W.pick("Next, SS2")
  eq(W.car.fixed, nil, "off: neither the start nor the service repairs")
end)

test("a rally stage started again (where that is allowed) starts whole, and back on the road keeps the damage",
  function()
  W.setup()
  W.load({
    ["config.lua"] = "return {rally_restarts = true}",
    ["stage-ac-wetlands-circuit.lua"] = road("ac-wetlands-circuit", "Wetlands Circuit", {{"s", 250}, {"l", 40, 90}, {"s", 300}}, 0, 0),
    ["stage-ac-landfill.lua"] = road("ac-landfill", "Landfill", {{"s", 500}}, 1000, 0),
  })
  startRally()
  runStage("ac-wetlands-circuit", 30)
  W.pick("Next, SS2")
  eq(W.car.fixed, 1, "only the rally's start so far")
  runStage("ac-landfill", 30, {to = 200})
  -- put back on the road: ten seconds, and the car as it is
  W.car.speed = 0
  W.hold("rb+ls", 700)
  ok(W.shows("BACK ON THE ROAD"), "put back")
  eq(W.car.fixed, 1, "back on the road repairs nothing")
  -- the stage again, from the menu
  W.menu()
  W.pick("Start the stage again")
  eq(W.car.fixed, 2, "started again: repaired")
end)

test("a championship: each rally with a stage is a round, and the points add up", function()
  world()
  W.menu() W.pick("Championship")
  W.pick("The season")
  ok(W.shows("Leonida Dirt Championship   3 rallies"), "the season's start page")
  ok(W.shows("Round 1  Animal Crackers Rally   2 stages"), tostring(W.shows("Round 1")))
  ok(W.shows("Round 3  Leonida Dirt Finale   2 stages"), tostring(W.shows("Round 3")))
  W.pick("Start")
  ok(W.shows("DRIVE TO THE START"), "Start goes straight to the first stage of round 1")
  eq(W.store("champ").round, 1)
  runStage("ac-wetlands-circuit", 70)
  W.pick("Next, SS2")
  runStage("ac-landfill", 70)
  local ch = W.store("champ")
  eq(ch.round, 2)
  eq(ch.you, 30, "a win and the power stage")
  eq(ch.results[1].pos, 1)
  local sum = 0
  for _, p in ipairs(ch.rivals) do sum = sum + p end
  eq(sum, 18 + 15 + 12 + 10 + 8 + 6 + 4 + 2 + 1 + 4 + 3 + 2 + 1, "the rivals' points")
  W.pick("Rally result")
  ok(W.shows("You finished 1st: 30 points"), tostring(W.shows("You finished")))
  W.pick("Close the rally")
  W.frames(2)
  ok(W.shows("Start round 2 of 3: Backroads Reverse Rally"), tostring(W.shows("round")))
  ok(W.shows("Round 1  Animal Crackers Rally: 1st, 30 points"))
  -- the second round runs the two courses from their other ends
  W.pick("Start round 2")
  W.pick("Start SS1")
  runStage("ac-wetlands-circuit", 70, {reverse = true})
  W.pick("Next, SS2")
  runStage("ac-landfill", 70, {reverse = true})
  eq(W.store("champ").you, 60)
  W.pick("Rally result") W.pick("Close the rally")
  W.frames(2)
  W.pick("Start round 3")
  W.pick("Start SS1")
  runStage("ac-landfill", 70)
  W.pick("Next, SS2")
  runStage("ac-wetlands-circuit", 70, {reverse = true})
  ch = W.store("champ")
  ok(ch.finished, "the season is over")
  eq(ch.you, 90)
  W.pick("Rally result") W.pick("Close the rally")
  W.frames(2)
  ok(W.shows("The season is over: you are 1st with 90 points"), tostring(W.shows("season")))
end)

test("a rally of one stage has no power stage", function()
  -- only Log Jam has a file: the Animal Crackers rally is that one stage
  W.setup()
  W.load({["stage-ac-log-jam.lua"] = road("ac-log-jam", "Log Jam", {{"s", 250}, {"l", 40, 90}, {"s", 300}}, 0, 0)})
  W.menu() W.pick("Championship")
  ok(W.shows("The season   2 rallies, 2 stages"), tostring(W.shows("The season")))
  W.pick("The season") W.pick("Start")
  runStage("ac-log-jam", 70)
  local ch = W.store("champ")
  eq(ch.round, 2)
  eq(ch.you, 25, "a win, and no power stage points")
end)

test("abandoning a championship round still gives the others their points", function()
  world()
  W.menu() W.pick("Championship") W.pick("The season") W.pick("Start") W.frames(2)
  W.menu() W.pick("Rally: Animal Crackers")
  W.pick("Abandon the rally")
  W.pick("Sure?")
  local ch = W.store("champ")
  eq(ch.round, 2)
  eq(ch.you, 0)
  eq(ch.results[1].pos, 12)
  eq(W.store("rally"), nil)
end)

test("a stage of a rally can't be started again unless the setting allows it", function()
  world()
  startRally()
  runStage("ac-wetlands-circuit", 30, {to = 100})
  W.menu()
  ok(not W.shows("Start the stage again"), "not offered")
  W.car.speed = 0
  W.tap("ESCAPE")
  W.hold("rb+ls", 700)
  ok(W.shows("BACK ON THE ROAD"), "the buttons put the car back; they don't start the stage again")
end)
