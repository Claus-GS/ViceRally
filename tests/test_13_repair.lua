-- Repairs (his word, Dec 24): "when you restart because you're out of track, I wanted to keep the damage, but if
-- you start the race again, I wanted to fix the car." So: being put back on the road never repairs; every start of
-- a stage in Stage and Time attack does, the first and each one after. (A rally's own rules are in test_5_rally.)
local W = dofile("tests/support/world.lua")

local PIECES = {{"s", 300}, {"l", 40, 90}, {"s", 400}, {"r", 25, 100}, {"s", 400}}

local function world(files)
  local car = W.setup()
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

local function start(mode)
  W.menu()
  W.pick(mode)
  W.pick("Wetlands Circuit")
  W.pick("Start")
end

test("time attack: the car is repaired at the start from the menu, and each time the stage is started again",
  function()
  local car, X, Y, Z = world()
  start("Time attack")
  eq(car.fixed, 1, "from the menu")
  eq(car.engine, 1000.0, "the engine's health with the body")
  toGreen()
  W.drive(X, Y, Z, 25, {to = 120})
  eq(car.fixed, 1, "nothing on the way")
  W.car.speed = 0
  W.hold("rb+ls", 700)
  eq(car.fixed, 2, "R1 + L3 in time attack is the stage again: repaired")
  W.frames(60)
  toGreen()
  W.drive(X, Y, Z, 25)
  W.stand(1500)
  ok(W.shows("Run it again"), tostring(W.hot()))
  W.pick("Run it again")
  eq(car.fixed, 3, "and from the result")
  W.frames(60)
  toGreen()
  W.drive(X, Y, Z, 25)
  W.stand(1500)
  W.pick("Run it the other way")
  eq(car.fixed, 4, "the other way round as well")
end)

test("Stage: repaired at the start, kept as it is when the car is put back on the road, repaired on a new start",
  function()
  local car, X, Y, Z = world()
  start("Stage")
  eq(car.fixed, 1, "from the menu")
  toGreen()
  W.drive(X, Y, Z, 25, {to = 150})
  -- off the road, then put back with R1 + L3: ten seconds, and the damage stays
  W.drive({0, 30, 30}, {150, 200, 280}, {10, 10, 10}, 25)
  W.car.speed = 0
  W.hold("rb+ls", 700)
  ok(W.shows("BACK ON THE ROAD"), "put back")
  eq(car.fixed, 1, "back on the road: the car as it is")
  W.menu()
  W.pick("Put me back on the road")
  eq(car.fixed, 1, "from the menu the same")
  W.frames(5)
  W.menu()
  W.pick("Start the stage again")
  eq(car.fixed, 2, "the stage again: repaired")
end)

test("with the setting off no start repairs, and its name from before 0.5.0 is still read", function()
  local car = world({["config.lua"] = "return {repair_start = false}"})
  start("Time attack")
  eq(car.fixed, nil, "off")
  toGreen()
  W.car.speed = 0
  W.hold("rb+ls", 700)
  eq(car.fixed, nil, "and off for the stage again")
  car = world({["config.lua"] = "return {repair_restart = false}"})
  start("Stage")
  eq(car.fixed, nil, "repair_restart = false in an older config.lua means the same")
  for _, l in ipairs(fake.logs) do
    ok(not l:find("there is no setting", 1, true), l)
  end
  -- kept in the store by the menu of 0.4.1
  W.setup()
  fake.files["store.json"] = '{"cfg":{"repair_restart":false}}'
  local X, Y, Z = W.road(PIECES)
  W.load({["stage-ac-wetlands-circuit.lua"] = W.file("ac-wetlands-circuit", "Wetlands Circuit", X, Y, Z)})
  start("Time attack")
  eq(W.car.fixed, nil, "and what the menu kept under the old name")
  W.frames(50)
  W.menu()
  W.pick("Settings")
  ok(W.shows("Time attack: repaired at each start (Stage too)"), "the row in the settings")
end)
