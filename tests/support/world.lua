-- The stand-in world for ViceRally's offline tests (tests/*.lua load it with dofile).
--
-- A road is made from straights and bends, a stage file is made from it with the mod's own writer, and a car is
-- moved along a path frame by frame: the fake game's clock runs with it, and the natives the mod reads (the car's
-- place, speed, rotation, the seat, the rain) answer from the car. What the mod draws is read back from
-- fake.draws and fake.layers.
local W = {}

package.path = "mod/?.lua;" .. package.path
local geom = require("geom")
local stage = require("stage")
W.geom, W.stage, W.notes, W.rally = geom, stage, require("notes"), require("rally")

W.DT = 16      -- ms a frame
W.HOT = 0xFF8A1F38

-- ---- roads ------------------------------------------------------------------------------------------------------

-- A road from pieces: {"s", metres} a straight, {"l" | "r", radius, degrees} a bend, each with an optional climb
-- in metres over the piece ({"s", 100, climb = 6}). Starts at (x, y, z) heading north; a point every `step` metres.
function W.road(pieces, o)
  o = o or {}
  local step = o.step or 5
  local x, y, z, h = o.x or 0.0, o.y or 0.0, o.z or 10.0, o.heading or 0.0  -- h: radians, 0 north, left positive
  local X, Y, Z = {x}, {y}, {z}
  local carry = 0.0
  local function put() X[#X + 1], Y[#Y + 1], Z[#Z + 1] = x, y, z end
  for _, p in ipairs(pieces) do
    local kind = p[1]
    local length = kind == "s" and p[2] or math.rad(p[3]) * p[2]
    local turn = kind == "s" and 0 or (kind == "l" and 1 or -1) / p[2]
    local climb = (p.climb or 0) / length
    local fine = 0.25
    local done = 0.0
    while done < length do
      local d = math.min(fine, length - done)
      h = h + turn * d
      x, y, z = x - math.sin(h) * d, y + math.cos(h) * d, z + climb * d
      done, carry = done + d, carry + d
      if carry >= step then carry = carry - step put() end
    end
  end
  if carry > 0.5 then put() end
  return X, Y, Z
end

-- A lap: a rounded square with sides of `side` metres and corners of `radius`.
function W.lap(side, radius)
  local p = {}
  for _ = 1, 4 do
    p[#p + 1] = {"s", side}
    p[#p + 1] = {"l", radius, 90}
  end
  return W.road(p)
end

-- A stage file's text for a road, as the recorder writes it.
function W.file(id, name, X, Y, Z)
  local dx, dy = X[2] - X[1], Y[2] - Y[1]
  local n = #X
  local ex, ey = X[n] - X[n - 1], Y[n] - Y[n - 1]
  local text, info = stage.compose({
    id = id, name = name, X = X, Y = Y, Z = Z,
    start_rot = {x = 0.0, y = 0.0, z = geom.heading(dx, dy)}, end_rot = {x = 0.0, y = 0.0, z = geom.heading(ex, ey)},
    car = "test car", driven = 100.0,
  })
  return assert(text, info), info
end

-- The stage files that come with the mod, as they are in mod/: {["stage-<id>.lua"] = its text} for W.load, and the
-- list of their ids in the order of courses.lua.
function W.shipped()
  local files, ids = {}, {}
  local courses = dofile("mod/courses.lua")
  for _, area in ipairs(courses.areas) do
    for _, c in ipairs(area.courses) do
      local f = io.open("mod/stage-" .. c.id .. ".lua", "rb")
      if f then
        files["stage-" .. c.id .. ".lua"] = f:read("a")
        ids[#ids + 1] = c.id
        f:close()
      end
    end
  end
  return files, ids
end

-- ---- the game ---------------------------------------------------------------------------------------------------

-- A new game with a car the player sits in, and the natives the mod reads answered from it.
function W.setup(o)
  o = o or {}
  fake.reset()
  fake.version = o.version or "0.31.0"
  W.DT = 16
  fake.frame_ms = W.DT
  fake.models[0xCA7] = {name = "testcar", kind = "vehicle"}
  fake.models[0xCA8] = {name = "othercar", kind = "vehicle"}
  local car = fake.vehicle(0xCA7, {x = o.x or 500.0, y = o.y or 500.0, z = 10.0})
  car.speed, car.rot, car.fwd = 0.0, {x = 0.0, y = 0.0, z = 0.0}, {x = 0.0, y = 1.0, z = 0.0}
  fake.enter(car)
  W.car = car
  W.rain = 0.0
  W.weather = {}
  W.passenger = nil  -- another ped at the wheel: fake.vehicle(...) stands in for one
  local n = fake.natives
  n["ENTITY::GET_ENTITY_SPEED"] = function(e) return e and e.speed or 0.0 end
  n["ENTITY::GET_ENTITY_ROTATION"] = function(e)
    local r = e and e.rot or {x = 0, y = 0, z = 0}
    return {x = r.x, y = r.y, z = r.z}
  end
  n["ENTITY::SET_ENTITY_ROTATION"] = function(e, r)
    e.rot = {x = r.x, y = r.y, z = r.z}
    e.fwd = {x = -math.sin(r.z), y = math.cos(r.z), z = 0.0}
  end
  n["ENTITY::GET_ENTITY_FORWARD_VECTOR"] = function(e) return {x = e.fwd.x, y = e.fwd.y, z = e.fwd.z} end
  n["ENTITY::SET_ENTITY_VELOCITY"] = function(e) e.speed = 0.0 end
  n["VEHICLE::GET_PED_IN_VEHICLE_SEAT"] = function(v, seat)
    if v == fake.player_vehicle and seat == -1 then return W.passenger or fake.player end
  end
  n["VEHICLE::SET_VEHICLE_FIXED"] = function(v) v.fixed = (v.fixed or 0) + 1 end
  n["VEHICLE::SET_VEHICLE_ENGINE_HEALTH"] = function(v, health) v.engine = health end
  -- the game's count of the frames it drew, its phone, and the two calls a mod has for the game's controls
  W.frameNo, W.phone, W.kept, W.pressed, W.clockRate = 0, false, {}, {}, 1
  n["MISC::GET_FRAME_COUNT"] = function() return W.frameNo end
  n["PED::IS_PED_RUNNING_MOBILE_PHONE_TASK"] = function() return W.phone end
  n["PAD::DISABLE_CONTROL_ACTION"] = function(pad, control)
    W.kept[#W.kept + 1] = {pad = pad, control = control, frame = W.frameNo}
  end
  n["PAD::SET_CONTROL_VALUE_NEXT_FRAME"] = function(pad, control, value)
    W.pressed[#W.pressed + 1] = {pad = pad, control = control, value = value, frame = W.frameNo}
    return true
  end
  n["MISC::GET_RAIN_LEVEL"] = function() return W.rain end
  n["MISC::GET_PREV_WEATHER_TYPE_HASH_NAME"] = function() return 0x1234 end
  n["MISC::SET_WEATHER_TYPE"] = function(hash) W.weather[#W.weather + 1] = hash end
  n["MISC::CLEAR_WEATHER_TYPE_PERSIST"] = function() W.weather[#W.weather + 1] = "clear" end
  W.joaat = function(s) return fake.mod_vh and fake.mod_vh.joaat(s) end
  return car
end

-- The mod's files and the mod itself. files: {name = text}. The exact clock a mod has (os.clock, which is the
-- processor's time here and the wall's in the game) runs with the fake game's while the mod is loaded, W.clockRate
-- times as fast: 1 keeps time, anything else is a clock that can't be gone by.
function W.load(files)
  for name, text in pairs(files or {}) do fake.files[name] = text end
  local real = os.clock
  os.clock = function() return fake.now / 1000 * W.clockRate end  -- luacheck: ignore 122
  local ok, err = pcall(fake.load, "mod")
  os.clock = real  -- luacheck: ignore 122
  if not ok then error(err, 0) end
end

-- n frames: the game's clock runs, the car stays as it is. W.DT ms a frame, for the game and for ViceHook's clock.
function W.frames(n)
  for _ = 1, n or 1 do
    fake.game_time = fake.game_time + W.DT
    fake.frame_ms = W.DT
    W.frameNo = W.frameNo + 1
    fake.frame(1)
  end
end

-- The car put somewhere, standing, pointing along heading h (radians).
function W.put(x, y, z, h)
  local c = W.car
  c.pos = {x = x, y = y, z = z or 10.0}
  c.speed = 0.0
  if h then c.rot, c.fwd = {x = 0.0, y = 0.0, z = h}, {x = -math.sin(h), y = math.cos(h), z = 0.0} end
end

-- The car driven along a path (lists X, Y, Z) at `speed` m/s, from `from` metres along it to `to` (the path's
-- end by default), a frame at a time. Stops early when stop() says so. Gives the metres it got to.
function W.drive(X, Y, Z, speed, o)
  o = o or {}
  local S = geom.along(X, Y)
  local s, to = o.from or 0.0, o.to or S[#S]
  local c = W.car
  local step = speed * W.DT / 1000
  while s < to do
    s = math.min(s + step, to)
    local i = geom.find(S, s)
    if i >= #X then i = #X - 1 end
    local t = (s - S[i]) / (S[i + 1] - S[i])
    local dx, dy = X[i + 1] - X[i], Y[i + 1] - Y[i]
    local ox, oy = 0.0, 0.0
    if o.side then  -- metres to the right of the path
      local len = math.sqrt(dx * dx + dy * dy)
      ox, oy = dy / len * o.side, -dx / len * o.side
    end
    c.pos = {x = X[i] + dx * t + ox, y = Y[i] + dy * t + oy, z = Z[i] + (Z[i + 1] - Z[i]) * t}
    c.speed = speed
    local h = geom.heading(dx, dy)
    c.rot, c.fwd = {x = 0.0, y = 0.0, z = h}, {x = -math.sin(h), y = math.cos(h), z = 0.0}
    W.frames(1)
    if o.stop and o.stop(s) then break end
  end
  return s
end

-- The car stands for `ms` of game time.
function W.stand(ms)
  W.car.speed = 0.0
  W.frames(math.ceil(ms / W.DT))
end

-- ---- what the mod shows -----------------------------------------------------------------------------------------

-- Every text on the screen in the last frame: drawn straight, or in a layer that was drawn.
function W.texts()
  local out = {}
  local function take(list)
    local run  -- the outlined text taken last, while nothing else was drawn since: where it is in out, its style, its line
    for _, d in ipairs(list) do
      if d.kind == "text_styled" then
        -- letters drawn one after another in one style on one line are one text: the clock's time is drawn digit by digit
        if run and run.style == d.style and run.y == d.y then
          out[run.at] = out[run.at] .. d.text
        else
          out[#out + 1] = d.text
          run = {at = #out, style = d.style, y = d.y}
        end
      else
        run = nil
        if d.kind == "text" then out[#out + 1] = d.text
        elseif d.kind == "layer" and fake.layers[d.layer] then take(fake.layers[d.layer]) end
      end
    end
  end
  take(fake.draws)
  return out
end

function W.shows(pattern)
  for _, t in ipairs(W.texts()) do
    if t:find(pattern, 1, true) then return t end
  end
  return nil
end

-- Whether a text on the screen is exactly this.
function W.exact(text)
  for _, t in ipairs(W.texts()) do
    if t == text then return true end
  end
  return false
end

function W.noted(pattern) return fake.noted(pattern) end

-- The label of the menu row the cursor is on.
function W.hot()
  local d = fake.draws
  for i = 1, #d - 1 do
    if d[i].kind == "rect" and d[i].color == W.HOT and d[i + 1].kind == "text" then return d[i + 1].text end
  end
end

function W.tap(key)
  fake.key(key, true)
  W.frames(1)
  fake.key(key, false)
  W.frames(1)
end

-- The menu's row whose label holds `pattern` is used: the cursor goes down to it, then Enter.
function W.pick(pattern)
  for _ = 1, 80 do
    local h = W.hot()
    if h and h:find(pattern, 1, true) then
      W.tap("RETURN")
      return h
    end
    W.tap("DOWN")
  end
  local on = W.hot()
  error("the menu has no row with \"" .. pattern .. "\" (" .. (on and "the cursor is on \"" .. on .. "\""
    or "it is not open") .. ")", 2)
end

-- The menu opened by its key, on its main page.
function W.menu()
  fake.press("DELETE")
  W.frames(2)
end

-- The pad's buttons held for `ms`, then let go.
function W.hold(buttons, ms)
  local p = {}
  for b in buttons:gmatch("[^+]+") do p[b] = true end
  fake.pad_state = p
  W.frames(math.ceil(ms / W.DT))
  fake.pad_state = {}
  W.frames(2)
end

-- The pad's buttons pressed as a thumb presses them: down for `frames` frames (7 by default, a good tenth of a
-- second), then up for three.
function W.thumb(buttons, frames)
  local p = {}
  for b in buttons:gmatch("[^+]+") do p[b] = true end
  fake.pad_state = p
  W.frames(frames or 7)
  fake.pad_state = {}
  W.frames(3)
end

-- The events the mod sent with this name (without "vicerally:"), as tables.
function W.events(name)
  local out = {}
  for _, e in ipairs(fake.emitted) do
    if e.name == "vicerally:" .. name then out[#out + 1] = fake.mod_vh.json.decode(e.json) end
  end
  return out
end

function W.store(key)
  local t = fake.mod_vh.json.decode(fake.files["store.json"] or "{}")
  return t and t[key]
end

return W
