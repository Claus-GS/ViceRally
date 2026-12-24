-- Time attack in the stand-in game: from the menu to the start line, the lights, the run, the result, the records.
local W = dofile("tests/support/world.lua")
local rally = W.rally

local function near(got, want, by, what)
  if math.abs(got - want) > by then
    error((what or "value") .. ": got " .. tostring(got) .. ", want " .. tostring(want) .. " within " .. by, 2)
  end
end

local PIECES = {{"s", 300}, {"l", 40, 90}, {"s", 400}, {"r", 25, 100}, {"s", 400}}

-- The mod with Wetlands Circuit recorded on a road of PIECES, the car far away.
local function world(files)
  local car = W.setup()
  local X, Y, Z = W.road(PIECES)
  local f = files or {}
  f["stage-ac-wetlands-circuit.lua"] = W.file("ac-wetlands-circuit", "Wetlands Circuit", X, Y, Z)
  W.load(f)
  return car, X, Y, Z
end

-- From the menu to the green light of Wetlands Circuit. Gives the game time at the green light.
local function toGreen(o)
  o = o or {}
  W.menu()
  W.pick("Time attack")
  W.pick("Wetlands Circuit")
  if o.reverse then W.pick("Direction") end
  W.pick("Start")
  W.frames(40)   -- the screen goes dark, the car is put down, the ground loads
  W.stand(1200)  -- it stands: the lights begin
  local t = fake.game_time
  for _ = 1, 400 do
    if W.shows("GO") then return fake.game_time end
    W.frames(1)
  end
  error("no green light after " .. (fake.game_time - t) .. " ms")
end

test("with no stage on, a frame calls nothing and looks at the pad once", function()
  world()
  W.frames(10)
  fake.calls, fake.reads.pad, fake.reads.game_time = {}, 0, 0
  W.frames(600)
  eq(#fake.calls, 0, "natives called")
  eq(fake.reads.pad, 600, "looks at the pad")
  eq(fake.reads.game_time, 0, "looks at the clock")
  eq(#fake.draws, 0, "drawn")
end)

test("the menu opens by its key and by R1, then D-pad up, held, and lists the courses", function()
  world()
  W.menu()
  eq(W.hot(), "Stage", "the main page opens on its first row")
  ok(W.shows("Championship") and W.shows("Time attack") and W.shows("Record your own stage"), "the main page")
  W.pick("Time attack")
  ok(W.shows("Animal Crackers: Big Pine"), "the area")
  ok(W.shows("Wetlands Circuit   1.2 km"), "the recorded course with its length")
  ok(W.shows("Landfill: not recorded yet"), "a course without a road")
  ok(W.shows("Animal Crackers: Redshaw's") and W.shows("Strip Mine: not recorded yet"))
  W.tap("ESCAPE") W.tap("ESCAPE")
  W.frames(2)
  eq(#fake.draws, 0, "closed")
  fake.pad_state = {rb = true}
  W.frames(3)
  fake.pad_state = {rb = true, up = true}
  W.frames(20)
  eq(#fake.draws, 0, "not yet: it is held half a second")
  W.frames(14)
  ok(W.shows("Time attack"), "open by the pad, the buttons still down")
  W.frames(10)
  eq(W.hot(), "Time attack", "its cursor is where it was left: the D-pad press that opened it does not move it")
  fake.pad_state = {}
  W.frames(2)
  eq(W.hot(), "Time attack", "nor does letting go")
  -- held again, the buttons shut it
  fake.pad_state = {rb = true}
  W.frames(3)
  fake.pad_state = {rb = true, up = true}
  W.frames(34)
  fake.pad_state = {}
  W.frames(4)
  eq(#fake.draws, 0, "closed by the same buttons")
  -- a short press of the buttons opens nothing
  fake.pad_state = {rb = true, up = true}
  W.frames(12)
  fake.pad_state = {}
  W.frames(40)
  eq(#fake.draws, 0, "a tap is not enough")
end)

test("the menu's key and buttons are the ones nothing else was found to use, and can be changed", function()
  world()
  -- END (a trainer's teleport key), F9 (VODKA's overlay) and R1 + D-pad left (Kerosene's and worldsmith's menu)
  -- open nothing
  for _, key in ipairs({"END", "F9", "F12", "PAGEUP"}) do
    fake.press(key)
    W.frames(2)
    eq(#fake.draws, 0, key .. " opens nothing")
  end
  for _, dir in ipairs({"left", "right", "down"}) do
    fake.pad_state = {rb = true, [dir] = true}
    W.frames(60)
    fake.pad_state = {}
    W.frames(8)
    eq(#fake.draws, 0, "R1 + D-pad " .. dir .. " opens nothing")
  end
  -- they are on ViceHook's list of keys in use: Delete, R1 + D-pad up, R1 + L3
  local claims = fake.mod_vh.input_claims()
  local n = 0
  for _ in pairs(fake.key_claims) do n = n + 1 end
  eq(n, 3, "claims: " .. claims)
  ok(claims:find("ViceRally menu", 1, true) and claims:find("ViceRally menu (held)", 1, true), claims)
  -- config.lua moves them
  world({["config.lua"] = 'return { key_menu = "F13", pad_menu = "lb+rb" }'})
  fake.press("DELETE")
  W.frames(2)
  eq(#fake.draws, 0, "the old key is free again")
  fake.press("F13")
  W.frames(2)
  ok(W.shows("Time attack"), "the key from config.lua")
  W.tap("ESCAPE")
  W.frames(2)
  fake.pad_state = {lb = true, rb = true}
  W.frames(46)
  ok(W.shows("Time attack"), "buttons without a D-pad direction open it while they are held")
  fake.pad_state = {}
  W.frames(2)
  W.pick("Help")
  ok(W.shows("Menu: L1 + R1 held; or F13"), tostring(W.shows("Menu:")))
end)

test("a stage is not started on foot or from the passenger seat", function()
  world()
  W.passenger = fake.vehicle(0xCA8)  -- (someone else in the driver's seat)
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  ok(W.noted("take the wheel"), fake.last_note())
  W.passenger = nil
  fake.enter(nil)
  W.pick("Start")
  eq(#fake.called("ENTITY::SET_ENTITY_COORDS"), 0, "nothing is moved")
end)

test("Start puts the car on the start line, facing along the stage, and holds it until the ground is there", function()
  local car, X, Y, Z = world()
  fake.collision = false
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(10)
  ok(car.pos.x == 500, "the screen goes dark before the car moves")
  W.frames(30)
  near(car.pos.x, X[1], 0.01) near(car.pos.y, Y[1], 0.01)
  near(car.pos.z, Z[1] + 0.35, 0.01, "a little over the recorded height")
  near(car.rot.z, 0, 0.01, "facing north")
  ok(car.frozen, "held while the ground loads")
  fake.collision = true
  W.frames(40)
  ok(not car.frozen, "let go")
  ok(W.shows("HOLD ON THE START LINE"), "told to hold")
  eq(#fake.called("ENTITY::APPLY_FORCE_TO_ENTITY"), 0)
end)

test("the lights count down, the clock starts at green, and a clean run is timed to the finish line", function()
  local car, X, Y, Z = world()
  local green = toGreen()
  ok(W.shows("Wetlands Circuit"), "the clock panel")
  local S = W.geom.along(X, Y)
  local finish = S[#S] - 40
  W.drive(X, Y, Z, 25, {to = finish + 20})
  ok(W.shows("TIME ATTACK"), "the result card")
  local ev = W.events("finish")[1]
  ok(ev, "the finish is sent")
  near(ev.time, finish / 25 * 1000, 20, "the time is the distance at the speed, to the frame's fraction")
  ok(W.shows(rally.clock(ev.time, 3)), "the time on the card")
  ok(W.shows("First time on this stage"))
  local rec = W.store("records")["ac-wetlands-circuit"]
  eq(rec.best.t, ev.time)
  eq(rec.best.car, "testcar")
  eq(#rec.best.splits, 2)
  near(rec.best.splits[1], 390 / 25 * 1000, 100, "the first split, a third of the way")
  ok(#rec.best.trace >= 10, "a time every 100 m")
  ok(green > 0)
  local _ = car
end)

test("the result's menu opens by itself, and takes no press that is down as it opens or lands in its first moment", function()
  local _, X, Y, Z = world()
  toGreen()
  local S = W.geom.along(X, Y)
  W.drive(X, Y, Z, 25, {to = S[#S] - 20})
  ok(W.shows("TIME ATTACK"), "the result card")
  local states = #W.events("state")
  W.car.speed = 0.0
  fake.pad_state = {a = true}  -- a thumb still on Cross as the car stops
  for _ = 1, 120 do
    W.frames(1)
    if W.shows("Run it again") then break end
  end
  W.frames(2)
  ok(W.shows("Run it again"), "the menu is open on the result, the cursor on Run it again")
  eq(W.hot(), "Run it again")
  fake.pad_state = {}
  W.frames(1)
  fake.pad_state = {a = true}  -- and a press a moment after it came up
  W.frames(10)
  fake.pad_state = {}
  W.frames(3)
  eq(#W.events("state"), states, "neither press started the stage again")
  ok(W.shows("Run it again"), "the menu is still there")
  W.frames(30)
  W.thumb("a", 10)
  ok(#W.events("state") > states, "a press after that does")
end)

test("the lights: one more each second, then green", function()
  world()
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(40)
  W.stand(1000)
  local function lamps()
    local red, green = 0, 0
    for _, d in ipairs(fake.draws) do
      if d.kind == "layer" then
        for _, l in ipairs(fake.layers[d.layer]) do
          if l.kind == "gradient" and l.line == 0 and l.from == 0xFF2E3BFF then red = red + 1 end
          if l.kind == "gradient" and l.line == 0 and l.from == 0x6CF08AFF then green = green + 1 end
        end
      end
    end
    return red, green
  end
  local seen = {}
  for _ = 1, 400 do
    W.frames(1)
    local red, green = lamps()
    seen[red] = true
    if green == 5 then break end
  end
  for k = 1, 5 do ok(seen[k], k .. " red") end
  local _, green = lamps()
  eq(green, 5, "all green")
end)

test("a second run shows the gap to the best at each split and says when it is beaten", function()
  local _, X, Y, Z = world()
  local S = W.geom.along(X, Y)
  local finish = S[#S] - 40
  toGreen()
  W.drive(X, Y, Z, 20, {to = finish + 20})
  ok(W.shows("Stop the car: the menu opens"), "the card says how the menu comes")
  W.stand(1500)                     -- stopped: the menu opens on the result
  ok(W.shows("Run it again"), "the result's menu")
  ok(not W.shows("Stop the car"), "and no longer says so with the menu open")
  W.pick("Run it again")
  W.frames(40) W.stand(1200)
  for _ = 1, 400 do if W.shows("GO") then break end W.frames(1) end
  ok(W.shows("Best 0:58"), "the best is on the clock panel: " .. tostring(W.shows("Best")))
  local gap
  W.drive(X, Y, Z, 25, {to = finish + 20, stop = function() gap = gap or W.shows("-") end})
  ok(gap, "a gap is shown on the way")
  ok(W.shows("Your best before"), "the old best on the card")
  local ev = W.events("finish")
  ok(ev[2].best and ev[2].time < ev[1].time)
  eq(W.store("records")["ac-wetlands-circuit"].best.t, ev[2].time)
end)

test("the stage backwards has records of its own", function()
  local _, X, Y, Z = world()
  local rx, ry, rz = W.geom.reverse(X, Y, Z)
  toGreen({reverse = true})
  ok(W.shows("Wetlands Circuit (reverse)"))
  near(W.car.pos.x, rx[1], 0.01) near(W.car.pos.y, ry[1], 0.01)
  local S = W.geom.along(rx, ry)
  W.drive(rx, ry, rz, 25, {to = S[#S] - 20})
  local rec = W.store("records")
  ok(rec["ac-wetlands-circuit~r"], "kept apart")
  ok(not rec["ac-wetlands-circuit"])
end)

test("moving before the green light is a jump start: ten seconds", function()
  local _, X, Y, Z = world()
  W.menu() W.pick("Time attack") W.pick("Wetlands Circuit") W.pick("Start")
  W.frames(40) W.stand(1200)
  W.frames(60)                       -- the lights are counting
  W.drive(X, Y, Z, 3, {to = 6})       -- creeps forward
  W.car.speed = 0
  for _ = 1, 400 do if W.shows("GO") then break end W.frames(1) end
  ok(W.shows("JUMP START"), "said")
  local S = W.geom.along(X, Y)
  W.drive(X, Y, Z, 25, {from = 6, to = S[#S] - 20})
  local ev = W.events("finish")[1]
  eq(ev.penalties, 10000)
  ok(W.shows("+10 s"), "on the card")
end)

test("off the route is said after a moment, and R1 + L3 starts a time attack stage again", function()
  local car, X, Y, Z = world()
  toGreen()
  W.drive(X, Y, Z, 25, {to = 150})
  -- off to the right over 50 m, then on beside the road
  W.drive({0, 30, 30}, {150, 200, 280}, {10, 10, 10}, 25)
  ok(W.shows("OFF THE ROUTE"), "said")
  eq(#W.events("finish"), 0)
  W.car.speed = 0
  W.hold("rb+ls", 700)
  W.frames(60)
  near(car.pos.y, Y[1], 0.01, "back on the start line")
  eq(car.fixed, 2, "repaired at the start from the menu, and again for the new run")
  W.stand(1200)
  for _ = 1, 400 do if W.shows("GO") then break end W.frames(1) end
  ok(W.shows("GO"), "the lights again")
end)

test("a car moved by something else ends the run without a time", function()
  local car, X, Y, Z = world()
  toGreen()
  W.drive(X, Y, Z, 25, {to = 150})
  car.pos = {x = 900, y = 900, z = 10}
  W.frames(3)
  ok(W.noted("the car was moved"), fake.last_note())
  eq(#W.events("finish"), 0)
  W.frames(5)
  eq(#fake.draws, 0, "nothing left on the screen")
  ok(not W.store("records"), "no record")
end)

test("getting out of the car is warned about, then ends the run", function()
  local car, X, Y, Z = world()
  toGreen()
  W.drive(X, Y, Z, 25, {to = 150})
  fake.enter(nil)
  car.speed = 0
  W.frames(80)
  ok(W.shows("GET BACK IN THE CAR"))
  W.frames(700)
  ok(W.noted("you left the car"), fake.last_note())
end)

test("dying ends the run", function()
  local _, X, Y, Z = world()
  toGreen()
  W.drive(X, Y, Z, 25, {to = 150})
  fake.event("player_died", "{}")
  W.frames(3)
  ok(W.noted("you died"), fake.last_note())
end)

test("the pace notes come up ahead of the corners and go when they are behind", function()
  local _, X, Y, Z = world()
  toGreen()
  ok(W.exact("3+"), "the first note is read out before the start")
  local seen = {}
  W.drive(X, Y, Z, 25, {to = 1100, stop = function(s)
    if not seen.gone and not W.exact("3+") then seen.gone = s end
    if not seen.right and W.exact("2+") then seen.right = s end
    return false
  end})
  -- the left 3 plus (radius 40 m) is from 300 m to 363 m; the right 2 plus (25 m) begins at 763 m
  ok(seen.gone and seen.gone > 355 and seen.gone < 385, "the left 3 goes when it is behind: " .. tostring(seen.gone))
  ok(seen.right and seen.right > 640 and seen.right < 690, "the right 2 is called 4 s ahead: " .. tostring(seen.right))
  local notes = W.events("note")
  ok(#notes >= 2, "each call is sent")
  eq(notes[1].text, "3 plus left")
  eq(notes[1].link, "400", "and how far it is to the next")
  ok(notes[2].text:find("2 plus right", 1, true), notes[2].text)
end)

test("with the display on notes only there is no clock, and with it off no notes either", function()
  local _, X, Y, Z = world()
  fake.files["config.lua"] = "return { hud = 2 }"
  fake.reload()
  toGreen()
  local clock, strip
  W.drive(X, Y, Z, 25, {to = 400, stop = function() clock = clock or W.shows("0:0") strip = strip or W.exact("3+") end})
  ok(not clock, "no clock") ok(strip, "the notes")
  fake.files["config.lua"] = "return { hud = 3 }"
  fake.reload()
  toGreen()
  clock, strip = nil, nil
  W.drive(X, Y, Z, 25, {to = 400, stop = function() clock = clock or W.shows("0:0") strip = strip or W.exact("3+") end})
  ok(not clock and not strip, "neither")
end)

test("in a stage a frame reads the clock, the car's place and its speed, and draws one layer a piece", function()
  local _, X, Y, Z = world()
  toGreen()
  W.drive(X, Y, Z, 25, {to = 100})
  fake.calls = {}
  local most, calls, frames = 0, 0, 0
  W.drive(X, Y, Z, 25, {from = 100, to = 600, stop = function()
    local n = 0
    for _, c in ipairs(fake.calls) do
      n = n + 1
      local name = c.name
      ok(name == "ENTITY::GET_ENTITY_COORDS" or name == "ENTITY::GET_ENTITY_SPEED" or name == "PLAYER::PLAYER_PED_ID"
        or name == "PED::GET_VEHICLE_PED_IS_USING", "an unexpected native: " .. tostring(name))
    end
    calls, frames = calls + n, frames + 1
    fake.calls = {}
    for _, d in ipairs(fake.draws) do ok(d.kind == "layer", "drawn outside a layer: " .. d.kind) end
    if #fake.draws > most then most = #fake.draws end
    return false
  end})
  ok(calls / frames < 2.2, "natives a frame: " .. calls / frames)
  ok(most <= 3, "layers a frame: " .. most)
end)

test("nothing in the mod asks the game for a force, a speed limit or a camera", function()
  for _, name in ipairs({"main", "stage", "notes", "rally", "hud", "geom", "courses"}) do
    local f = assert(io.open("mod/" .. name .. ".lua", "rb"))
    local text = f:read("a")
    f:close()
    for _, word in ipairs({"APPLY_FORCE", "SET_ENTITY_MAX_SPEED", "SET_VEHICLE_MAX_SPEED", "CAM::", "SET_VEHICLE_FORWARD_SPEED",
        "MODIFY_VEHICLE_TOP_SPEED", "SET_VEHICLE_CHEAT_POWER", "SET_VEHICLE_GRAVITY", "viceshift:%a+\"%s*,%s*{"}) do
      ok(not text:find(word), name .. ".lua has " .. word)
    end
  end
end)

test("the pause menu's and the map's buttons shut the menu and take the display away at once", function()
  local _, X, Y, Z = world()
  toGreen()
  W.drive(X, Y, Z, 20, {to = 120})
  W.stand(100)
  ok(#fake.draws > 0, "the clock is on")
  for _, button in ipairs({"start", "back"}) do
    fake.pad_state = {[button] = true}
    W.frames(1)
    eq(#fake.draws, 0, "nothing is drawn in the frame " .. button .. " is seen down")
    fake.pad_state = {}
    W.frames(20)
    eq(#fake.draws, 0, "nor while the screen may still be coming")
    W.frames(math.ceil(2100 / W.DT))
    ok(#fake.draws > 0, "and it is back two seconds on")
  end
  eq(#W.events("finish"), 0, "the stage goes on")
  W.menu()
  ok(W.shows("Leave the stage"), "the menu is open")
  fake.pad_state = {start = true}
  W.frames(1)
  fake.pad_state = {}
  W.frames(3)
  ok(not W.shows("Leave the stage"), "the menu is shut")
end)
