-- The line of a stage: its geometry, a stage file made from it, and a car followed along it.
local W = dofile("tests/support/world.lua")
local geom, stage = W.geom, W.stage

local function near(got, want, by, what)
  if math.abs(got - want) > by then
    error((what or "value") .. ": got " .. tostring(got) .. ", want " .. tostring(want) .. " within " .. by, 2)
  end
end

test("a line is resampled evenly and its bend is read as 1 / radius, left positive", function()
  local X, Y, Z = W.road({{"s", 100}, {"l", 50, 90}, {"s", 100}, {"r", 30, 60}, {"s", 80}}, {step = 3.7})
  local x, y = geom.resample(X, Y, Z, 5, false)
  for i = 2, #x do
    local d = math.sqrt((x[i] - x[i - 1]) ^ 2 + (y[i] - y[i - 1]) ^ 2)
    near(d, 5, 0.05, "spacing at " .. i)
  end
  local K = geom.curvature(x, y, 5, 2, 1)
  local S = geom.along(x, y)
  local left, right = K[geom.find(S, 140)], K[geom.find(S, 295)]
  near(left, 1 / 50, 0.002, "the left bend")
  near(right, -1 / 30, 0.004, "the right bend")
  near(K[geom.find(S, 50)], 0, 0.0005, "the straight")
end)

test("a heading is the game's: 0 north, counter-clockwise, in radians", function()
  near(geom.heading(0, 1), 0, 1e-9, "north")
  near(geom.heading(-1, 0), math.pi / 2, 1e-9, "west")
  near(geom.heading(1, 0), -math.pi / 2, 1e-9, "east")
  near(math.abs(geom.heading(0, -1)), math.pi, 1e-9, "south")
end)

test("a recorded road becomes a stage file that reads back: length, start, finish, splits, notes", function()
  local X, Y, Z = W.road({{"s", 300}, {"l", 40, 90}, {"s", 400}, {"r", 20, 120}, {"s", 500}})
  local text, info = W.file("ac-wetlands-circuit", "Wetlands Circuit", X, Y, Z)
  ok(not info.loop, "not a lap")
  local raw = assert(stage.parse(text))
  eq(raw.id, "ac-wetlands-circuit")
  eq(raw.name, "Wetlands Circuit")
  local st = assert(stage.prepare(raw, {}))
  local total = geom.along(X, Y)[#X]
  near(st.finish, total - 40, 0.5, "the finish is 40 m before the line's end")
  near(st.start.x, X[1], 0.01) near(st.start.y, Y[1], 0.01)
  near(st.start.rot.z, 0, 0.01, "facing north at the start")
  ok(st.start.recorded, "the recorded rotation is used")
  eq(#st.splits, 2, "two splits on a stage over 900 m")
  ok(st.splits[1] > 300 and st.splits[2] > st.splits[1] and st.splits[2] < st.finish, "splits in order")
  ok(#st.notes >= 2, "notes were drafted")
  ok(st.reference > 30 and st.reference < 120, "a reference time: " .. st.reference)
  ok(not st.notes_made, "the notes are the file's own")
end)

test("the same stage backwards starts at the other end, facing back, with notes of its own", function()
  local X, Y, Z = W.road({{"s", 300}, {"l", 40, 90}, {"s", 400}, {"r", 20, 120}, {"s", 500}})
  local raw = assert(stage.parse(W.file("x", "X", X, Y, Z)))
  local fwd = assert(stage.prepare(raw, {}))
  local rev = assert(stage.prepare(raw, {reverse = true}))
  near(rev.start.x, X[#X], 0.01) near(rev.start.y, Y[#Y], 0.01)
  near(rev.finish, fwd.finish, 0.5, "as long")
  -- the last bend forwards is a right; backwards it comes first and is a left
  eq(fwd.notes[#fwd.notes].dir, "R")
  eq(rev.notes[1].dir, "L")
  local dx, dy = X[#X - 1] - X[#X], Y[#X - 1] - Y[#X]
  near(math.abs(geom.wrap(rev.start.rot.z - geom.heading(dx, dy))), 0, 0.05, "facing back along the road")
end)

test("a recording that ends where it began is a lap: timed once round, with run-off past the line", function()
  local X, Y, Z = W.lap(200, 30)
  local text, info = W.file("ac-log-jam", "Log Jam", X, Y, Z)
  ok(info.loop, "noticed as a lap")
  local st = assert(stage.prepare(assert(stage.parse(text)), {}))
  local lap = 4 * 200 + 2 * math.pi * 30
  near(st.finish, lap, 6, "the lap's length")
  ok(st.total >= st.finish + 30, "run-off after the finish: " .. (st.total - st.finish))
  local rev = assert(stage.prepare(stage.parse(text), {reverse = true}))
  near(rev.finish, lap, 6)
  near(rev.start.x, st.start.x, 0.01, "a lap backwards starts at the same line")
  near(math.abs(geom.wrap(rev.start.rot.z - st.start.rot.z)), math.pi, 0.2, "facing the other way")
end)

test("a file that is no stage says why", function()
  local _, why = stage.parse("return {")
  ok(why:find("isn't Lua", 1, true), why)
  local _, why2 = stage.parse("return 5")
  ok(why2:find("table", 1, true), why2)
  local _, why3 = stage.prepare({line = {0, 0, 0, 1, 1}}, {})
  ok(why3:find("threes", 1, true), why3)
  local _, why4 = stage.prepare({line = {0, 0, 0, 5, 0, 0, 10, 0, 0, 15, 0, 0, 20, 0, 0, 25, 0, 0, 30, 0, 0, 35, 0, 0}}, {})
  ok(why4:find("only 35 m", 1, true), why4)
  local _, why5 = stage.parse("os.exit()")
  ok(why5:find("error", 1, true), "a file can call nothing: " .. why5)
end)

-- A car at `side` metres to the right of the road's middle all the way: the road made again, finely, that far over.
local function follow(st, pieces, side)
  local c = stage.cursor()
  local X, Y = W.road(pieces, {step = 0.4, x = side})
  if side ~= 0 then  -- (a bend to the left is longer on its outside: the same pieces with the radius changed)
    local p2 = {}
    for i, p in ipairs(pieces) do
      p2[i] = p[1] == "s" and p or {p[1], p[2] + (p[1] == "l" and side or -side), p[3]}
    end
    X, Y = W.road(p2, {step = 0.4, x = side})
  end
  local s, on, last, back = 0, true, 0, 0
  for i = 1, #X do
    s, on = stage.advance(st, c, X[i], Y[i])
    if last - s > back then back = last - s end
    last = s
    if not on then return s, on, back end
  end
  return s, on, back
end

test("the cursor follows a car down the road, in the middle or at its edge, and never jumps back", function()
  local pieces = {{"s", 200}, {"l", 15, 170}, {"s", 150}, {"r", 25, 90}, {"s", 300}}
  local X, Y, Z = W.road(pieces)
  local st = assert(stage.prepare(assert(stage.parse(W.file("x", "X", X, Y, Z))), {}))
  for _, side in ipairs({0, 5, -5}) do
    local s, on, back = follow(st, pieces, side)
    ok(on, "on the route at " .. side .. " m")
    ok(back < 0.05, "no step back at " .. side .. " m: " .. back)
    near(s, st.total, 12, "the end of the line at " .. side .. " m")
  end
end)

test("a car beside the road is off the route, and on it again when it comes back", function()
  local X, Y, Z = W.road({{"s", 800}})
  local st = assert(stage.prepare(assert(stage.parse(W.file("x", "X", X, Y, Z))), {}))
  local c = stage.cursor()
  local _, on = stage.advance(st, c, 0, 50)
  ok(on, "on the road")
  _, on = stage.advance(st, c, 9, 60)
  ok(on, "9 m out is still the road's edge (7 m and 3 m)")
  local s
  for y = 61, 200 do s, on = stage.advance(st, c, 15, y) end
  ok(not on, "15 m out is off the route")
  near(s, 60, 2, "the cursor waits where the car left")
  for y = 201, 215 do s, on = stage.advance(st, c, 3, y) end
  ok(on, "back on the road, further on")
  near(s, 215, 1, "taken up where it came back")
end)

test("a car that runs wide is taken up where it comes back; a short cut that saves road is not", function()
  -- out 300 m, a hairpin of 12 m radius, back 300 m: the two legs are 24 m apart
  local X, Y, Z = W.road({{"s", 300}, {"l", 12, 180}, {"s", 300}})
  local st = assert(stage.prepare(assert(stage.parse(W.file("x", "X", X, Y, Z))), {}))
  local far = 300 + math.pi * 12
  -- 5 m before the hairpin straight across to the other leg: 48 m of road for 24 m driven
  local c = stage.cursor()
  local s, on
  for y = 0, 295 do s, on = stage.advance(st, c, 0, y) end
  for x = 0, -24, -0.5 do s, on = stage.advance(st, c, x, 295) end
  for _ = 1, 8 do s, on = stage.advance(st, c, -24, 295) end
  ok(on, "on the far leg")
  near(s, far + 5, 3, "taken up on the far leg")
  -- 100 m before the hairpin straight across: 240 m of road for 24 m driven
  c = stage.cursor()
  for y = 0, 200 do s, on = stage.advance(st, c, 0, y) end
  for x = 0, -24, -0.5 do s, on = stage.advance(st, c, x, 200) end
  for y = 200, 20, -1 do s, on = stage.advance(st, c, -24, y) end
  ok(not on, "driving on down the far leg does not make it count")
  near(s, 200, 2, "the cursor waits on the first leg")
  -- back to where it left: on the route again
  for x = -24, 0, 0.5 do s, on = stage.advance(st, c, x, 20) end
  for y = 20, 205 do s, on = stage.advance(st, c, 0, y) end
  ok(on, "back where it left the road")
  near(s, 205, 1)
  -- off into the field beside a straight for 300 m and back: as far on as it drove
  local X2, Y2, Z2 = W.road({{"s", 900}})
  local st2 = assert(stage.prepare(assert(stage.parse(W.file("y", "Y", X2, Y2, Z2))), {}))
  c = stage.cursor()
  for y = 0, 100 do stage.advance(st2, c, 0, y) end
  for y = 101, 400 do s, on = stage.advance(st2, c, 20, y) end
  ok(not on, "in the field")
  for y = 401, 410 do s, on = stage.advance(st2, c, 2, y) end
  ok(on, "on the road again")
  near(s, 410, 1)
end)

test("a place on the line: where a car is put back, and which way it faces", function()
  local X, Y, Z = W.road({{"s", 200}, {"l", 50, 90}, {"s", 200}})
  local st = assert(stage.prepare(assert(stage.parse(W.file("x", "X", X, Y, Z))), {}))
  local pos, rot = stage.place(st, 100)
  near(pos.x, 0, 0.01) near(pos.y, 100, 0.01)
  near(rot.z, 0, 0.01, "north")
  pos, rot = stage.place(st, 200 + math.pi * 25 + 100)
  near(rot.z, math.pi / 2, 0.05, "west after the left bend")
  near(pos.y, 250, 1)
end)

test("the way the game writes a car's facing is taken from the recording itself", function()
  local X, Y, Z = W.road({{"s", 200}, {"l", 50, 90}, {"s", 200}})
  local S = geom.along(X, Y)
  local _ = S
  local function made(startZ, endZ)
    local raw = assert(stage.parse(W.file("x", "X", X, Y, Z)))
    raw.start_rot, raw.end_rot = {0, 0, startZ}, {0, 0, endZ}
    return assert(stage.prepare(raw, {})), assert(stage.prepare(raw, {reverse = true}))
  end
  -- as ViceHook's pages say: radians, 0 north, left counts up. The road goes north, then west.
  local fwd, rev = made(0, math.pi / 2)
  ok(fwd.yaw_documented, "the documented rule fits")
  near(fwd.start.rot.z, 0, 0.01)
  near(math.abs(rev.start.rot.z), math.pi / 2, 0.01, "backwards it starts facing east")
  ok(rev.start.rot.z < 0, "east is to the right of north")
  local _, rot = stage.place(fwd, 400)
  near(rot.z, math.pi / 2, 0.02, "put back on the second leg, facing west")
  -- a game that wrote degrees, turning right counting up
  fwd, rev = made(0, -90)
  ok(not fwd.yaw_documented, "another rule is found")
  near(fwd.start.rot.z, 0, 0.5)
  near(rev.start.rot.z, 90, 0.5, "east, in that game's own numbers")
  _, rot = stage.place(fwd, 400)
  near(rot.z, -90, 1.5, "west, in that game's own numbers")
  -- a car that stood across the road when the recording began: the line's way is used, and it is said
  fwd = made(2.0, 0.3)
  ok(fwd.rot_warning, "said")
  near(fwd.start.rot.z, 0, 0.01)
  ok(not fwd.start.recorded)
end)

test("where the stage begins, the way along it is kept for the car that drives up to the line", function()
  local X, Y, Z = W.road({{"s", 200}, {"l", 50, 90}, {"s", 200}})
  local raw = assert(stage.parse(W.file("x", "X", X, Y, Z)))
  local fwd, rev = assert(stage.prepare(raw, {})), assert(stage.prepare(raw, {reverse = true}))
  near(fwd.start.dx, 0, 0.01) near(fwd.start.dy, 1, 0.01)
  near(rev.start.dx, 1, 0.01) near(rev.start.dy, 0, 0.01)
end)
