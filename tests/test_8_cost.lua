-- What the mod costs: the budget is 0.05 ms a frame in a stage and next to nothing outside one.
-- The stand-in game checks every argument of every call, so the times here are over what ViceHook's own calls cost.
local W = dofile("tests/support/world.lua")

local function timeFrames(n, each)
  local frame = fake.frameFns[1]
  collectgarbage() collectgarbage()
  local t0 = os.clock()
  for i = 1, n do
    if each then each(i) end
    fake.now = fake.now + 16
    fake.game_time = fake.game_time + 16
    fake.draws = {}
    frame()
  end
  return (os.clock() - t0) / n * 1e6  -- microseconds a frame
end

test("with no stage on a frame costs under a microsecond", function()
  W.setup()
  local X, Y, Z = W.road({{"s", 2000}})
  W.load({["stage-ac-wetlands-circuit.lua"] = W.file("ac-wetlands-circuit", "Wetlands Circuit", X, Y, Z)})
  W.frames(5)
  local us = timeFrames(200000)
  print(("      idle: %.2f microseconds a frame"):format(us))
  ok(us < 1.0, "idle costs " .. us .. " microseconds a frame")
end)

test("in a stage a frame costs well under the 50 microsecond budget, and makes little garbage", function()
  local car = W.setup()
  -- a twisty 6 km: a corner every 150 m
  local pieces = {}
  for i = 1, 40 do
    pieces[#pieces + 1] = {"s", 110}
    pieces[#pieces + 1] = {i % 2 == 0 and "l" or "r", 30 + i % 5 * 10, 50}
  end
  local X, Y, Z = W.road(pieces)
  W.load({["stage-ac-wetlands-circuit.lua"] = W.file("ac-wetlands-circuit", "Wetlands Circuit", X, Y, Z)})
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(40) W.stand(1200)
  for _ = 1, 600 do if W.shows("GO") then break end W.frames(1) end
  ok(W.shows("GO"))
  local S = W.geom.along(X, Y)
  local n = 12000   -- 192 s at 30 m/s: 5.8 km
  local path = {}
  for i = 1, n do
    local s = i * 0.48
    local k = W.geom.find(S, s)
    local t = (s - S[k]) / (S[k + 1] - S[k])
    path[i] = {x = X[k] + (X[k + 1] - X[k]) * t, y = Y[k] + (Y[k + 1] - Y[k]) * t, z = 10.0}
  end
  car.speed = 30.0
  local before = collectgarbage("count")
  collectgarbage("stop")
  local us = timeFrames(n, function(i) car.pos = path[i] end)
  local kb = collectgarbage("count") - before
  collectgarbage("restart")
  print(("      in a stage: %.1f microseconds a frame, %.2f KB of garbage a frame (the stand-in game's own included)")
    :format(us, kb / n))
  eq(#W.events("finish"), 0, "still on the stage")
  ok(#W.events("note") > 30, "the notes were called on the way: " .. #W.events("note"))
  ok(us < 50, "a frame in a stage costs " .. us .. " microseconds")
end)

test("the sums of a frame alone: following the line and calling the notes", function()
  local pieces = {}
  for i = 1, 40 do
    pieces[#pieces + 1] = {"s", 110}
    pieces[#pieces + 1] = {i % 2 == 0 and "l" or "r", 30 + i % 5 * 10, 50}
  end
  local X, Y, Z = W.road(pieces)
  local st = assert(W.stage.prepare(assert(W.stage.parse(W.file("x", "X", X, Y, Z))), {}))
  local fx, fy = W.road(pieces, {step = 0.5})
  local n = #fx
  local t0 = os.clock()
  for _ = 1, 20 do
    local c, caller = W.stage.cursor(), W.notes.caller(st.notes)
    for i = 1, n do
      local s = W.stage.advance(st, c, fx[i], fy[i])
      W.notes.update(caller, s, 30, 4)
    end
  end
  local us = (os.clock() - t0) / (20 * n) * 1e6
  print(("      the line and the notes: %.2f microseconds a frame"):format(us))
  ok(us < 2, "the sums cost " .. us .. " microseconds a frame")
end)

test("in a turn of the performance check with the mod doing nothing, a frame costs less than an idle one", function()
  local car = W.setup()
  local X, Y, Z = W.road({{"s", 3000}})
  W.load({["stage-ac-wetlands-circuit.lua"] = W.file("ac-wetlands-circuit", "Wetlands Circuit", X, Y, Z)})
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(40) W.stand(1200)
  for _ = 1, 600 do if W.shows("GO") then break end W.frames(1) end
  ok(W.shows("GO"))
  W.menu() W.pick("Performance check") W.pick("Check now")
  W.frames(2)
  car.speed = 0.0
  W.stand(6500)  -- into the second turn
  eq(#fake.draws, 0, "the mod is doing nothing")
  -- (the clocks stand still while the frames are timed, so the turn doesn't end under them)
  local frame = fake.frameFns[1]
  local calls = #fake.calls
  collectgarbage() collectgarbage()
  local n = 200000
  local t0 = os.clock()
  for _ = 1, n do frame() end
  local us = (os.clock() - t0) / n * 1e6
  print(("      a frame of a turn with the mod doing nothing: %.2f microseconds"):format(us))
  eq(#fake.calls, calls, "not one call to the game in 200,000 frames")
  eq(#fake.draws, 0, "and nothing drawn")
  ok(us < 0.5, "it costs " .. us .. " microseconds a frame")
end)

test("with R1 held and no stage on (the phone's control switched off each frame) a frame stays far under the budget",
  function()
  W.setup()
  local X, Y, Z = W.road({{"s", 2000}})
  W.load({["stage-ac-wetlands-circuit.lua"] = W.file("ac-wetlands-circuit", "Wetlands Circuit", X, Y, Z)})
  W.frames(5)
  for _, speed in ipairs({0.0, 30.0}) do
    W.car.speed = speed
    fake.pad_state = {rb = true}
    W.frames(3)
    fake.calls, W.kept = {}, {}
    local us = timeFrames(20000, function() fake.blocked = {} end)
    print(("      R1 held, %s: %.1f microseconds a frame, %.1f calls to the game"):format(
      speed > 0 and "moving" or "standing", us, #fake.calls / 20000))
    ok(us < 25, "it costs " .. us .. " microseconds a frame")
    ok(#fake.calls / 20000 <= 6.01, "six calls a frame at most: " .. #fake.calls / 20000)
    fake.pad_state = {}
    W.frames(3)
    fake.calls, W.kept = {}, {}
  end
end)
