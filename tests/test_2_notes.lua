-- Pace notes: what a note may hold, the notes drafted from a line, and when each is called.
local W = dofile("tests/support/world.lua")
local notes = W.notes

local function near(got, want, by, what)
  if math.abs(got - want) > by then
    error((what or "value") .. ": got " .. tostring(got) .. ", want " .. tostring(want) .. " within " .. by, 2)
  end
end

test("a note is its direction and number, with what else it holds under it", function()
  local list = notes.prepare({{d = 85, len = 30, "left", 4, "tightens", 3, "dontcut"}}, 1000)
  local nt = list[1]
  eq(nt.label, "L4") eq(nt.dir, "L") eq(nt.grade, 4)
  eq(nt.sub, "tightens 3, don't cut")
  eq(nt.say, "left 4 tightens 3, don't cut")
  eq(table.concat(nt.words, " "), "left 4 tightens 3 dontcut")
  list = notes.prepare({{d = 85, "Right", 6, "long"}}, 1000, "number")
  eq(list[1].say, "6 right long")
  eq(table.concat(list[1].words, " "), "6 right long")
end)

test("hairpins, squares, flat corners, halves and words as people write them", function()
  local list = notes.prepare({
    {d = 10, "left", "hairpin"}, {d = 100, "right", "square"}, {d = 200, "left", "flat"},
    {d = 300, "r", 3, "plus"}, {d = 400, "left", 5, "Don't Cut"}, {d = 500, "right", 2, "very long", "over crest"},
    {d = 600, "left"},
  }, 2000)
  eq(list[1].label, "LHP") eq(list[1].grade, 0) eq(list[1].say, "left hairpin")
  eq(list[2].label, "RSQ") ok(list[2].square) eq(list[2].say, "right square")
  eq(list[3].label, "LFLAT") eq(list[3].grade, 7)
  eq(list[4].label, "R3+") eq(list[4].say, "right 3 plus")
  eq(list[5].sub, "don't cut")
  eq(list[6].sub, "very long, over crest")
  eq(list[7].label, "L") eq(list[7].say, "left")
end)

test("a note without a direction is what it names; a caution is marked; an unknown word is shown and named", function()
  local list, warnings = notes.prepare({
    {d = 50, "crest"}, {d = 150, "caution", "jump"}, {d = 250, "double caution", "right", 2},
    {d = 350, "caution"}, {d = 450, "left", 3, "big rock inside"}, {"left", 3}, {d = 550},
  }, 2000)
  eq(#list, 5)
  eq(list[1].label, "CREST") eq(list[1].say, "crest")
  eq(list[2].label, "JUMP") eq(list[2].level, 1) eq(list[2].say, "caution, jump")
  eq(list[3].level, 2) eq(list[3].say, "double caution, right 2")
  eq(list[3].words[1], "doublecaution")
  eq(list[4].label, "CAUTION")
  eq(list[5].sub, "big rock inside")
  local all = table.concat(warnings, "\n")
  ok(all:find("big rock inside", 1, true), "the unknown word is named: " .. all)
  ok(all:find("note 6 is left out: a note without d", 1, true), all)
  ok(all:find("note 7 is left out: a note with nothing in it", 1, true), all)
end)

test("notes are joined by into, and, or the distance as a co-driver rounds it", function()
  local list = notes.prepare({
    {d = 100, len = 20, "left", 4}, {d = 130, len = 20, "right", 3}, {d = 175, len = 10, "left", 5},
    {d = 300, "crest"}, {d = 520, "right", 6, "into"}, {d = 900, "left", 2}, {d = 2000, "left", 1},
  }, 1000)
  eq(#list, 6, "the note past the finish is dropped")
  eq(list[1].link, "into") ok(list[1].close)   -- 10 m on
  eq(list[2].link, "and") ok(list[2].close)    -- 25 m on
  eq(list[3].link, "120") ok(not list[3].close)  -- 115 m on
  eq(list[4].link, "200")
  eq(list[5].link, "into", "a link the file gives stays")
  -- the distances a co-driver says: tens up to 80, then 100, 120, 150, 200 and on
  eq(notes.rounded(33), 30) eq(notes.rounded(42), 40) eq(notes.rounded(64), 60) eq(notes.rounded(76), 80)
  eq(notes.rounded(92), 100) eq(notes.rounded(112), 120) eq(notes.rounded(130), 120) eq(notes.rounded(140), 150)
  eq(notes.rounded(330), 350) eq(notes.rounded(3000), 1000)
  -- under 15 m "into", under 30 m "and", from there the metres
  local two = notes.prepare({{d = 100, "left", 4}, {d = 114, "right", 4}, {d = 143, "left", 4}, {d = 174, "left", 4}}, 1000)
  eq(two[1].link, "into") eq(two[2].link, "and") eq(two[3].link, "30")
end)

local function drafted(pieces)
  local X, Y, Z = W.road(pieces)
  return notes.prepare(notes.generate(X, Y, Z, {}), 1e9), X, Y, Z
end

test("a line is read into notes: the radius gives the number", function()
  for _, c in ipairs({{12, 1, 120}, {20, 2}, {32, 3}, {55, 4}, {95, 5}, {180, 6}}) do
    local list = drafted({{"s", 150}, {"l", c[1], c[3] or 60}, {"s", 150}})
    eq(#list, 1, "one corner at radius " .. c[1])
    eq(list[1].dir, "L")
    eq(list[1].grade, c[2], "radius " .. c[1])
    near(list[1].d, 150, 10, "where it starts")
    near(list[1].len, c[1] * math.rad(c[3] or 60), 15, "how long it is")
  end
  local list = drafted({{"s", 150}, {"r", 32, 60}, {"s", 150}})
  eq(list[1].dir, "R")
end)

test("a straight has no notes, a hairpin and a square are named, a long bend is long", function()
  eq(#drafted({{"s", 600}}), 0)
  local list = drafted({{"s", 150}, {"r", 10, 180}, {"s", 150}})
  eq(#list, 1) eq(list[1].label, "RHP")
  list = drafted({{"s", 150}, {"l", 8, 90}, {"s", 150}})
  eq(#list, 1) eq(list[1].label, "LSQ")
  list = drafted({{"s", 150}, {"l", 60, 110}, {"s", 150}})
  eq(list[1].grade, 4) ok(list[1].sub and list[1].sub:find("long", 1, true), "long: " .. tostring(list[1].sub))
  -- a kink of a few degrees is not a corner
  eq(#drafted({{"s", 150}, {"l", 150, 4}, {"s", 150}}), 0)
end)

test("a bend that closes up tightens, one that lets go opens", function()
  local list = drafted({{"s", 150}, {"l", 100, 40}, {"l", 28, 60}, {"s", 150}})
  eq(#list, 1)
  eq(list[1].say, "left 5 long, tightens 3")
  list = drafted({{"s", 150}, {"r", 28, 60}, {"r", 100, 40}, {"s", 150}})
  eq(list[1].say, "right 3 minus long, opens")
end)

test("the faster and the slower end of a number are plus and minus", function()
  for _, c in ipairs({{23, "left 2 plus", "2+"}, {27, "left 3 minus", "3-"}, {31, "left 3", "3"}, {38, "left 3 plus", "3+"},
                      {42, "left 4 minus", "4-"}, {53, "left 4", "4"}, {66, "left 4 plus", "4+"},
                      {75, "left 5 minus", "5-"}, {170, "left 6", "6"}}) do
    local list = drafted({{"s", 150}, {"l", c[1], 60}, {"s", 150}})
    eq(#list, 1)
    eq(list[1].say, c[2], "radius " .. c[1])
    eq(list[1].gtxt, c[3], "on the card")
  end
  eq(notes.half(40.5, 4), "minus") eq(notes.half(52, 4), nil) eq(notes.half(69, 4), "plus")
  eq(notes.half(8.5, 1), "minus") eq(notes.half(11, 1), nil) eq(notes.half(14.5, 1), "plus")
  -- said number first too, and a plus corner is braked for less than a minus one
  local list = notes.prepare({{d = 100, "left", 4, "plus"}, {d = 400, "right", 4, "minus"}}, 1000, "number")
  eq(list[1].say, "4 plus left") eq(list[2].say, "4 minus right")
  ok(list[1].vc > list[2].vc, "the speed a 4 plus is taken at is over a 4 minus's")
  -- a corner that tightens says two plain numbers
  list = drafted({{"s", 150}, {"l", 100, 40}, {"l", 28, 60}, {"s", 150}})
  eq(list[1].say, "left 5 long, tightens 3")
end)

test("a brow is a crest, a small jump, a jump or a big jump by how fast a car is over it", function()
  -- the road climbs at `climb` in 200 and falls away at the same: after a run-up of `run` m from a standing start
  local function brow(climb, run)
    local list = drafted({{"s", run, climb = climb * run / 200}, {"s", 200, climb = -climb}})
    return list[1] and list[1].say or ""
  end
  eq(brow(6, 80), "") eq(brow(6, 700), "", "a gentle brow is nothing, however fast")
  eq(brow(8, 200), "crest") eq(brow(8, 700), "small jump")
  eq(brow(12, 80), "crest") eq(brow(12, 200), "crest") eq(brow(12, 700), "jump")
  eq(brow(20, 80), "crest", "slow over a sharp brow: the road is hidden, the car stays down")
  eq(brow(20, 200), "jump") eq(brow(20, 700), "caution, big jump")
  -- the names begin where a car at pace is 0.25, 0.7, 1.0 and 1.8 times its weight lighter
  ok(notes.CREST < notes.SMALL_JUMP and notes.SMALL_JUMP < notes.JUMP and notes.JUMP < notes.BIG_JUMP)
  eq(notes.JUMP, 1.0, "a jump is where the wheels leave the ground")
end)

test("a dip is where the road sags, or where a fast car is pressed into the foot of a hill", function()
  local list = drafted({{"s", 600, climb = -30}, {"s", 600, climb = 30}})
  eq(#list, 1) eq(list[1].label, "DIP")
  list = drafted({{"s", 600}, {"s", 600, climb = 60}})
  eq(#list, 1) eq(list[1].label, "DIP")
  eq(#drafted({{"s", 60}, {"s", 600, climb = 60}}), 0, "slow at the foot of a hill, it is nothing")
end)

test("what follows the car going light is a caution, and the slower the corner and the bigger the jump, the more", function()
  local function after(climb, corner)
    local list = drafted({{"s", 700, climb = climb * 3.5}, {"s", 30, climb = -climb * 0.15}, corner, {"s", 200, climb = -climb}})
    return list[1].say, list[2].say, list[2].level
  end
  local a, b, level = after(20, {"r", 20, 70, climb = -2})
  eq(a, "small jump") eq(b, "caution, right 2") eq(level, 1)
  a, b, level = after(30, {"r", 20, 70, climb = -3})
  eq(a, "jump") eq(b, "double caution, right 2") eq(level, 2)
  a, b, level = after(20, {"r", 60, 40, climb = -4})
  eq(a, "jump") eq(b, "caution, right 4 plus") eq(level, 1)
  -- a fast corner after a crest has none
  local list = drafted({{"s", 200, climb = 10}, {"s", 25, climb = -1.25}, {"r", 100, 40, climb = -3.5}, {"s", 200, climb = -10}})
  eq(list[1].label, "CREST") eq(list[2].level, 0)
end)

test("the last call of a stage is its finish, and a line without a finish has none", function()
  local X, Y, Z = W.road({{"s", 300}, {"l", 40, 90}, {"s", 400}})
  local list = notes.prepare(notes.generate(X, Y, Z, {finish = 700}), 700)
  eq(#list, 2)
  eq(list[2].label, "FINISH") eq(list[2].d, 695.0)
  eq(list[1].link, "350", "the metres from the last corner to it")
  eq(#notes.prepare(notes.generate(X, Y, Z, {}), 1e9), 1)
end)

test("the wobble of a line driven by hand makes no corners", function()
  -- a weave of 40 cm either way every 60 m, and the car never quite still on the wheel
  local X, Y, Z = W.road({{"s", 800}})
  local seed = 7
  for i = 1, #X do
    seed = (seed * 48271) % 2147483647
    X[i] = X[i] + 0.4 * math.sin(Y[i] * 2 * math.pi / 60) + (seed / 2147483647 - 0.5) * 0.1
  end
  eq(#notes.generate(X, Y, Z, {}), 0)
end)

test("crests, jumps and dips come from the height, and a tight corner after a crest is a caution", function()
  local list = drafted({{"s", 200, climb = 10}, {"s", 200, climb = -10}})
  eq(#list, 1) eq(list[1].label, "CREST") near(list[1].d, 200, 12)
  eq(#drafted({{"s", 200, climb = 4}, {"s", 200, climb = -4}}), 0, "a gentle brow is nothing")
  list = drafted({{"s", 200, climb = 30}, {"s", 200, climb = -30}})
  eq(list[1].label, "JUMP")
  list = drafted({{"s", 200, climb = -20}, {"s", 200, climb = 20}})
  eq(list[1].label, "DIP")
  list = drafted({{"s", 200, climb = 10}, {"s", 25, climb = -1.25}, {"r", 20, 70, climb = -1.2}, {"s", 200, climb = -10}})
  eq(list[1].label, "CREST")
  eq(list[2].dir, "R") eq(list[2].level, 1, "caution")
  list = drafted({{"s", 200, climb = 12}, {"l", 60, 30, climb = 1.9}, {"l", 60, 30, climb = -1.9}, {"s", 200, climb = -12}})
  eq(#list, 1, "a crest in a corner is the corner's")
  eq(list[1].dir, "L")
  ok(list[1].sub and list[1].sub:find("over crest", 1, true), "over crest: " .. tostring(list[1].sub))
end)

test("a note is called a few seconds ahead, with what hangs on to it, and leaves when it is behind", function()
  local list = notes.prepare({
    {d = 300, len = 20, "left", 4}, {d = 330, len = 20, "right", 3}, {d = 600, len = 10, "left", 5},
  }, 2000)
  local c = notes.caller(list)
  ok(not notes.update(c, 0, 30, 4), "300 m away at 30 m/s: not yet")
  -- two notes to take in: 0.35 s more than the 4 s, so 130 m ahead at 30 m/s
  ok(not notes.update(c, 165, 30, 4), "135 m away: not yet")
  ok(notes.update(c, 171, 30, 4), "129 m away: called")
  eq(#c.shown, 2, "and the corner it runs into with it")
  eq(#c.calls, 2)
  eq(c.shown[1].label, "L4") eq(c.shown[2].label, "R3")
  eq(c.shown[1].link, "into") eq(c.shown[2].link, "250", "what comes after each, as a rally note has it")
  ok(not notes.update(c, 250, 30, 4))
  ok(not notes.update(c, 305, 30, 4), "5 m into the corner its card is still the big one")
  ok(notes.update(c, 311, 30, 4), "10 m in it makes way for the next")
  eq(#c.shown, 1) eq(c.shown[1].label, "R3")
  ok(not notes.update(c, 345, 30, 4), "a card that is alone stays to the end of its corner: its distance can be read")
  ok(notes.update(c, 351, 30, 4))
  eq(#c.shown, 0)
  -- a slow car still hears it 35 m ahead
  ok(not notes.update(c, 560, 2, 4))
  ok(notes.update(c, 566, 2, 4))
  eq(c.shown[1].label, "L5")
end)

test("before the start the first notes are read out, and a car put further on skips what is behind it", function()
  local list = notes.prepare({{d = 250, len = 20, "left", 4}, {d = 280, "crest"}, {d = 700, "right", 2},
    {d = 900, "left", 6}}, 2000)
  local c = notes.caller(list)
  ok(notes.first(c))
  eq(#c.shown, 2)
  ok(not notes.first(c), "once")
  c = notes.caller(list)
  notes.update(c, 830, 20, 4)
  eq(c.shown[1].label, "L6", "the notes behind are not called")
end)

test("a reference time: slower with corners, faster on a straight, about what a quick car does on dirt", function()
  local X, Y, Z = W.road({{"s", 1000}})
  local straight = notes.estimate(X, Y, Z)
  near(straight, 31, 5, "a kilometre from a standing start")
  X, Y, Z = W.road({{"s", 250}, {"l", 20, 90}, {"s", 250}, {"r", 20, 90}, {"s", 250}, {"l", 20, 90}, {"s", 190}})
  local bends = notes.estimate(X, Y, Z)
  ok(bends > straight + 6, "three tight corners cost time: " .. bends .. " against " .. straight)
end)
