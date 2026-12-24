-- The recorder: a course is driven once and becomes a stage file with notes, splits and a reference time.
local W = dofile("tests/support/world.lua")
local stage, geom = W.stage, W.geom

local function near(got, want, by, what)
  if math.abs(got - want) > by then
    error((what or "value") .. ": got " .. tostring(got) .. ", want " .. tostring(want) .. " within " .. by, 2)
  end
end

local PIECES = {{"s", 300}, {"l", 40, 90}, {"s", 400}, {"r", 25, 100}, {"s", 400}}

local function record(label, X, Y, Z, speed)
  W.put(X[1], Y[1], Z[1], 0)
  W.menu()
  W.pick("Record your own stage")
  W.pick(label)
  W.frames(3)
  W.drive(X, Y, Z, speed or 20)
  W.car.speed = 0
  W.hold("rb+ls", 700)
end

test("a course whose file is not there shows as not recorded yet, and the lists say what to do", function()
  W.setup()
  W.load()
  for _, mode in ipairs({"Stage", "Time attack"}) do
    W.menu() W.pick(mode)
    for _, name in ipairs({"Wetlands Circuit", "Landfill", "Red Canyon Run", "Farm Tour", "Golf Tour", "Log Jam",
        "Strip Mine", "Mountainside"}) do
      ok(W.shows(name .. ": not recorded yet"), mode .. ": " .. name)
    end
    ok(W.shows("Record your own stage"), "told what to do")
    W.tap("ESCAPE") W.tap("ESCAPE")
    W.frames(2)
  end
  W.menu() W.pick("Championship")
  ok(W.shows("No rally has a stage yet"), "and so does the championship")
end)

test("a course is recorded by driving it: a point every 5 m, written as its stage file", function()
  W.setup()
  W.load()
  local X, Y, Z = W.road(PIECES, {step = 1})
  record("Landfill: record", X, Y, Z)
  local text = fake.files["stage-ac-landfill.lua"]
  ok(text, "the file is written")
  ok(W.noted("Landfill is saved: 1.2 km"), fake.last_note())
  local raw = assert(stage.parse(text))
  eq(raw.id, "ac-landfill") eq(raw.name, "Landfill") eq(raw.loop, false)
  local n = #raw.line / 3
  local total = geom.along(X, Y)[#X]
  near(n, total / 5, 6, "a point every 5 m")
  near(raw.start_rot[3], 0, 0.01, "how the car stood at the start")
  near(raw.driven, total / 20, 1.5, "how long the drive took")
  ok(#raw.notes >= 2 and #raw.reverse.notes >= 2, "notes both ways")
  local st = assert(stage.prepare(raw, {}))
  eq(st.notes[1].say, "left 3 plus")
  -- and it is there to drive
  W.menu() W.pick("Time attack")
  ok(W.shows("Landfill   1.2 km"), "in the list")
  local ev = W.events("recorded")[1]
  eq(ev.id, "ac-landfill")
end)

test("the display shows the recording, and the menu can finish it or throw it away", function()
  W.setup()
  W.load()
  local X, Y, Z = W.road({{"s", 400}})
  W.put(X[1], Y[1], Z[1], 0)
  W.menu() W.pick("Record your own stage") W.pick("Wetlands Circuit: record")
  W.drive(X, Y, Z, 20, {to = 200})
  ok(W.shows("RECORDING  Wetlands Circuit"), "the title")
  local metres
  for _, t in ipairs(W.texts()) do metres = metres or tonumber(t:match("^(%d+) m$")) end
  ok(metres and metres >= 175 and metres <= 200, "the distance so far: " .. tostring(metres))
  W.menu()
  W.pick("Throw the recording away")
  W.frames(3)
  eq(fake.files["stage-ac-wetlands-circuit.lua"], nil, "nothing is written")
  W.put(X[1], Y[1], Z[1], 0)
  W.menu() W.pick("Record your own stage") W.pick("Wetlands Circuit: record")
  W.drive(X, Y, Z, 20)
  W.menu()
  W.pick("Finish and save")
  ok(fake.files["stage-ac-wetlands-circuit.lua"], "written from the menu")
end)

test("a recording that ends where it began is saved as a lap", function()
  W.setup()
  W.load()
  local X, Y, Z = W.lap(150, 25)
  record("Log Jam: record", X, Y, Z)
  ok(W.noted("a lap"), fake.last_note())
  local raw = assert(stage.parse(fake.files["stage-ac-log-jam.lua"]))
  eq(raw.loop, true)
end)

test("a recording too short to be a stage is not saved, and says so", function()
  W.setup()
  W.load()
  local X, Y, Z = W.road({{"s", 80}})
  record("Red Canyon Run: record", X, Y, Z)
  ok(W.noted("nothing was saved"), fake.last_note())
  eq(fake.files["stage-ac-red-canyon-run.lua"], nil)
end)

test("a spot of your own goes in a free slot, and a recorded course asks before it is replaced", function()
  W.setup()
  W.load()
  local X, Y, Z = W.road(PIECES)
  record("Custom 1: record", X, Y, Z)
  ok(fake.files["stage-custom-1.lua"], "the slot's file")
  W.menu() W.pick("Record your own stage")
  ok(W.shows("Custom 1   1.2 km: record it again"))
  ok(W.shows("Custom 2: record"), "the next free slot is offered")
  ok(not W.shows("Custom 3"), "one free slot at a time")
  local before = fake.files["stage-custom-1.lua"]
  W.pick("Custom 1   1.2 km")
  W.frames(2)
  ok(W.shows("Sure? Custom 1 as it is now is replaced"), "asks first")
  eq(fake.files["stage-custom-1.lua"], before)
  eq(#fake.draws > 0, true)
end)

test("when saving the file makes ViceHook load the mod again, the word that it worked is still said", function()
  W.setup()
  W.load()
  local X, Y, Z = W.road(PIECES)
  record("Landfill: record", X, Y, Z)
  eq(W.store("flash"), "Landfill is saved: 1.2 km, 3 notes drafted")
  fake.notes = {}
  fake.reload()
  ok(W.noted("Landfill is saved"), "said after the reload")
  eq(W.store("flash"), nil, "once")
  -- without a reload the word waiting in the store is taken away again
  record("Red Canyon Run: record", X, Y, Z)
  ok(W.store("flash"))
  W.frames(250)
  eq(W.store("flash"), nil)
end)

test("a name of your own in a slot's file is the stage's name", function()
  W.setup()
  local X, Y, Z = W.road(PIECES)
  W.load({["stage-custom-1.lua"] = W.file("custom-1", "Ambrosia Levee", X, Y, Z)})
  W.menu() W.pick("Time attack")
  ok(W.shows("Your own spots"))
  ok(W.shows("Ambrosia Levee   1.2 km"), "the name from the file")
  -- two of your own make a rally
  fake.files["stage-custom-2.lua"] = W.file("custom-2", "Grassrivers Dyke", X, Y, Z)
  W.tap("ESCAPE") W.tap("ESCAPE")
  fake.reload()
  W.menu() W.pick("Championship")
  ok(W.shows("Open Roads Rally   2 stages"), tostring(W.shows("Open Roads")))
end)

test("a stage file with a mistake is named in the list and does not stop the others", function()
  W.setup()
  local X, Y, Z = W.road(PIECES)
  W.load({["stage-ac-wetlands-circuit.lua"] = "return { line = {1, 2, 3",
          ["stage-ac-log-jam.lua"] = W.file("ac-log-jam", "Log Jam", X, Y, Z)})
  W.menu() W.pick("Time attack")
  ok(W.shows("Wetlands Circuit: it isn't Lua"), tostring(W.shows("Wetlands Circuit")))
  ok(W.shows("Log Jam   1.2 km"))
end)
