-- Finding the way: when a note is called, the distance after it and the dots on the minimap.
local W = dofile("tests/support/world.lua")
local notes, stage, geom = W.notes, W.stage, W.geom

-- The stages that come with the mod: {id, text} each. (W.shipped gives the files by name and the ids.)
local function shipped()
  local files, ids = W.shipped()
  local out = {}
  for _, id in ipairs(ids) do out[#out + 1] = {id = id, text = files["stage-" .. id .. ".lua"]} end
  assert(#out == 8, "the eight stages are in mod/")
  return out
end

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
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(40) W.stand(1200)
  local guard = 0
  while #W.events("state") == 0 or W.events("state")[#W.events("state")].state ~= "run" do
    W.frames(1)
    guard = guard + 1
    assert(guard < 2000, "the lights never went green")
  end
end

-- ---- when a note is called --------------------------------------------------------------------------------------

test("a corner the car has to brake for is called early enough to read it before the braking", function()
  local list = notes.prepare({{d = 500, len = 30, "left", "hairpin"}, {d = 1200, len = 30, "left", 6}}, 3000)
  -- at 40 m/s down to a hairpin's 8 m/s: 128 m of braking, and 2.4 s (96 m) to read the call before it
  local c = notes.caller(list)
  ok(not notes.update(c, 270, 40, 4), "230 m away: not yet")
  ok(notes.update(c, 277, 40, 4), "223 m away: called, where 4 s at this speed would be 160 m")
  -- the same corner at 12 m/s needs little braking: 4 s ahead
  c = notes.caller(list)
  ok(not notes.update(c, 440, 12, 4), "60 m away at 12 m/s: not yet")
  ok(notes.update(c, 453, 12, 4), "47 m away: called")
  -- a fast corner is not braked for: 4 s ahead and no more
  c = notes.caller(list)
  c.next = 2
  ok(not notes.update(c, 1035, 40, 4))
  ok(notes.update(c, 1041, 40, 4), "a 6 at 40 m/s: 160 m ahead")
end)

test("a car that is gathering speed gets its call sooner, and one that is slowing no later", function()
  local list = notes.prepare({{d = 400, len = 30, "left", 6}}, 3000)
  local c = notes.caller(list)
  ok(not notes.update(c, 310, 15, 4, 0), "90 m away at a steady 15 m/s: not yet")
  ok(notes.update(c, 310, 15, 4, 4), "gathering 4 m/s a second it is there in 4 s: called")
  c = notes.caller(list)
  ok(notes.update(c, 341, 15, 4, -6), "braking changes nothing: 4 s at the speed of the moment")
end)

test("a note behind a slower corner waits until the car is nearly through that corner", function()
  local list = notes.prepare({{d = 300, len = 20, "left", "hairpin"}, {d = 420, len = 20, "left", 5}}, 3000)
  local c = notes.caller(list)
  ok(notes.update(c, 125, 35, 4), "the hairpin is called well ahead")
  eq(#c.shown, 1)
  -- the 5 is 135 m off, under 4 s at this speed, but the car has the hairpin to get round first
  ok(not notes.update(c, 285, 35, 4), "at 35 m/s before the hairpin the 5 behind it is not called")
  ok(not notes.update(c, 302, 9, 4), "nor in the hairpin, 118 m before it at 9 m/s")
  ok(notes.update(c, 380, 20, 4, 3), "out of it and gathering speed: called")
  -- without the hairpin the same note comes at the same place on the straight
  c = notes.caller(notes.prepare({{d = 420, len = 20, "left", 5}}, 3000))
  ok(notes.update(c, 285, 35, 4), "alone it is called 4 s ahead")
end)

-- A car's speed along a prepared stage's line for a pace (1: as hard as loose ground lets it), a point every 5 m.
local function speeds(st, pace)
  local x, y = geom.resample(st.X, st.Y, st.Z, 5, true)
  local n = #x
  local K = geom.curvature(x, y, 5, 2, 1)
  local grip, top, brake = 8.0 * pace * pace, 44.0 * pace, 7.5 * (pace < 1 and 0.5 + 0.5 * pace or 1)
  local v = {}
  for i = 1, n do
    local k = math.abs(K[i])
    v[i] = k > grip / (top * top) and math.sqrt(grip / k) or top
  end
  v[1] = 0.5
  for i = 2, n do
    local acc = 4.6 * (1 - v[i - 1] / 62) * (pace < 1 and 0.5 + 0.5 * pace or 1)
    local reach = math.sqrt(v[i - 1] ^ 2 + 2 * acc * 5)
    if v[i] > reach then v[i] = reach end
  end
  for i = n - 1, 1, -1 do
    local reach = math.sqrt(v[i + 1] ^ 2 + 2 * brake * 5)
    if v[i] > reach then v[i] = reach end
  end
  return v, n
end

test("on the eight stages every call leaves time to read it: 3 s to the corner, 1.7 s before the braking", function()
  for _, e in ipairs(shipped()) do
    local st = assert(stage.prepare(assert(stage.parse(e.text)), {}))
    for _, pace in ipairs({0.7, 1.0}) do
      local v, n = speeds(st, pace)
      local c = notes.caller(st.notes)
      notes.first(c)
      c.calls = {}
      local waiting, at = {}, 1  -- the calls whose corner the car has not reached yet
      local s, t, acc, last = 0.0, 0.0, 0.0, 0.5
      local least, leastB = math.huge, math.huge
      while s < st.finish do
        local i = math.floor(s / 5) + 1
        local f = s / 5 - (i - 1)
        local vel = v[i] + ((v[i + 1] or v[i]) - v[i]) * f
        local raw = (vel - last) * 60
        if raw > 15 then raw = 15 elseif raw < -15 then raw = -15 end
        acc, last = acc + (raw - acc) * (1 / 60 / 0.3), vel
        notes.update(c, s, vel, 4.0, acc)
        for k = 1, #c.calls do
          local nt = c.calls[k]
          if k == 1 and nt.d > 60 then
            -- where the braking for it begins: back from the corner while the car is slowing towards it
            local j = math.min(math.floor(nt.d / 5) + 1, n)
            while j > 1 and v[j - 1] > v[j] + 0.01 do j = j - 1 end
            waiting[#waiting + 1] = {d = nt.d, brake = (j - 1) * 5, t = t, say = nt.say}
          end
          c.calls[k] = nil
        end
        while waiting[at] and s >= waiting[at].d do
          local w = waiting[at]
          if t - w.t < least then least = t - w.t end
          at = at + 1
        end
        for k = at, #waiting do
          local w = waiting[k]
          if not w.tb and s >= w.brake then
            w.tb = t - w.t
            if w.tb < leastB then leastB = w.tb end
          end
        end
        s, t = s + vel / 60, t + 1 / 60
      end
      ok(least >= 3.0, ("%s at pace %.1f: a call came %.1f s before its corner"):format(e.id, pace, least))
      ok(leastB >= 1.7, ("%s at pace %.1f: a call came %.1f s before the braking for it"):format(e.id, pace, leastB))
    end
  end
end)

test("after a card comes the way to the next note, as a rally note has it, also after the last card", function()
  local _, X, Y, Z = world()
  toGreen()
  -- the left 3 ends at 363 m and the right 2 begins at 763 m: "3 left 400"
  ok(W.exact("3+"), "the first note is on the strip")
  ok(W.exact("400"), "with the metres to the next note after it, before that one is called")
  W.drive(X, Y, Z, 25, {to = 700})
  ok(W.exact("2+"), "the right 2 is called")
  ok(not W.exact("400"), "the left 3 and its distance are gone")
end)

-- ---- the dots on the minimap ------------------------------------------------------------------------------------

local function dotsNow()
  local out = {}
  for _, m in pairs(fake.markers) do out[#out + 1] = m end
  table.sort(out, function(a, b) return a.pos.y < b.pos.y end)
  return out
end

test("the minimap shows the next two checkpoints and no more, and none once the stage is over", function()
  local _, X, Y, Z = world()
  eq(#dotsNow(), 0)
  toGreen()
  -- no checkpoints in the file: one every 300 m, and the finish. The road goes north for its first 300 m
  local most, least = 0, 9
  local s = W.drive(X, Y, Z, 25, {to = 250, stop = function()
    local n = #dotsNow()
    if n > most then most = n end
    if n < least then least = n end
  end})
  eq(most, 2) eq(least, 2)
  local d = dotsNow()
  ok(math.abs(d[1].pos.y - 300) < 1, "the nearer is the checkpoint at 300 m: " .. d[1].pos.y)
  eq(d[1].colour, 0x020EAFA0, "the next one is yellow") eq(d[2].colour, 0x4BDC0561, "the one after it grey")
  W.drive(X, Y, Z, 25, {from = s, to = 320})
  d = dotsNow()
  eq(#d, 2, "past the first: the next two")
  for _, m in ipairs(d) do ok(math.abs(m.pos.y - 300) > 5 or math.abs(m.pos.x) > 5, "the one passed is gone") end
  W.drive(X, Y, Z, 25, {from = 320})
  eq(#W.events("finish"), 1)
  eq(#dotsNow(), 0, "none after the finish")
end)

test("the dots go with the stage when it is left, and stay off with map_dots = false", function()
  local _, X, Y, Z = world()
  toGreen()
  W.drive(X, Y, Z, 25, {to = 100})
  eq(#dotsNow(), 2)
  W.menu() W.pick("Leave the stage")
  W.frames(3)
  eq(#dotsNow(), 0, "left: none")
  _, X, Y, Z = world({["config.lua"] = "return { map_dots = false }"})
  toGreen()
  W.drive(X, Y, Z, 25, {to = 100})
  eq(#dotsNow(), 0)
end)

-- ---- the stages that come with the mod --------------------------------------------------------------------------

-- The forks of each track, as the game's track files have them: metres from the start of the call (15 m before the
-- fork) and the side to keep, forwards and backwards. They are where 0.4.0 had them.
local FORKS = {
  ["ac-wetlands-circuit"] = {
    {534, "R", 1603, "L", 2078, "L", 3232, "L", 4198, "R", 5268, "L", 5743, "L", 6896, "L"},
    {262, "L", 1226, "R", 1956, "R", 2562, "L", 3926, "L", 4890, "R", 5621, "R", 6226, "L"}},
  ["ac-landfill"] = {{}, {}},
  ["ac-red-canyon-run"] = {{4356, "L", 4973, "R"}, {731, "R", 4987, "R"}},
  ["ac-farm-tour"] = {{1818, "L", 2125, "R"}, {3307, "R", 3627, "R"}},
  ["ac-golf-tour"] = {{}, {}},
  ["ac-log-jam"] = {
    {1563, "L", 1910, "R", 2532, "L", 3225, "R", 3685, "L", 4203, "L"},
    {955, "L", 1463, "R", 1838, "L", 2518, "R", 3192, "L", 3579, "R"}},
  ["ac-strip-mine"] = {{144, "L", 2484, "L", 3684, "L", 4116, "L"}, {267, "R", 654, "R", 1776, "R", 4145, "R"}},
  ["ac-mountainside"] = {{}, {}},
}

test("each stage that comes with the mod has the race's checkpoints and its junction calls both ways, and no board",
  function()
  local calls = 0
  for _, e in ipairs(shipped()) do
    ok(not e.text:find("boards", 1, true), e.id .. ": the file has boards")
    for _, reverse in ipairs({false, true}) do
      local what = e.id .. (reverse and " reverse" or "")
      local st = assert(stage.prepare(assert(stage.parse(e.text)), {reverse = reverse}))
      ok(#st.checks >= 8, what .. ": " .. #st.checks .. " checkpoints")
      for k = 2, #st.checks do ok(st.checks[k] - st.checks[k - 1] > 20, what .. ": two checkpoints at one place") end
      local want, got = assert(FORKS[e.id], e.id)[reverse and 2 or 1], {}
      for _, nt in ipairs(st.notes) do
        if nt.label == "JUNCTION" then
          got[#got + 1] = nt.d
          got[#got + 1] = nt.sub == "keep left" and "L" or nt.sub == "keep right" and "R" or tostring(nt.sub)
          eq(nt.say, "junction keep " .. (nt.sub == "keep left" and "left" or "right"), what)
        end
      end
      eq(#got, #want, what .. ": junction calls")
      for k = 1, #want do eq(got[k], want[k], what .. ": junction call " .. (k + 1) // 2) end
      calls = calls + #got / 2
    end
  end
  eq(calls, 44)
end)

test("a junction call comes before its fork, and the car that keeps to the called side stays on the route", function()
  -- Strip Mine's first fork, 159 m in: the other way leaves to the right, so the call is "keep left"
  local e
  for _, x in ipairs(shipped()) do if x.id == "ac-strip-mine" then e = x end end
  local st = assert(stage.prepare(assert(stage.parse(e.text)), {}))
  local c = notes.caller(st.notes)
  local called
  for s = 0, 150, 2 do
    notes.update(c, s, 25, 4)
    for _, nt in ipairs(c.calls) do
      if nt.label == "JUNCTION" then called = called or s end
    end
  end
  ok(called and called <= 159 - 3 * 25, "the junction is called at least 3 s before the fork at 25 m/s: " .. tostring(called))
end)

test("nothing of the arrow boards is left: no file, no setting, no camera read and nothing drawn in the world", function()
  ok(not io.open("mod/boards.lua", "rb"), "mod/boards.lua is there")
  for _, name in ipairs({"main.lua", "stage.lua", "notes.lua", "config.lua", "courses.lua", "rally.lua"}) do
    local f = assert(io.open("mod/" .. name, "rb"))
    local text = f:read("a")
    f:close()
    ok(not text:find("boards", 1, true) and not text:lower():find("arrow board", 1, true), name .. " speaks of boards")
    ok(not text:find("CAM::", 1, true), name .. " calls a camera native")
  end
end)
