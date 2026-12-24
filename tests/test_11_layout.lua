-- Where the display's pieces go beside each other, whatever the display's size and the window's shape.

-- hud.lua on its own, with a ViceHook that only notes the boxes it is asked to draw.
local function display(scale, w, h)
  local rects = {}
  local stub = {draw = {
    text = function() end, poly = function() end,
    rect = function(x, y, bw, bh) rects[#rects + 1] = {x, y, bw, bh} end,
  }}
  local f = assert(io.open("mod/hud.lua", "rb"))
  local text = f:read("a")
  f:close()
  local hud = assert(load(text, "@mod/hud.lua", "t", {vh = stub, math = math, pairs = pairs, ipairs = ipairs,
    tonumber = tonumber, tostring = tostring, pcall = pcall, error = error}))()
  hud.setup({layers = false, screen = {w, h}, scale = scale})
  return hud, rects, stub
end

-- The left and right end of the boxes from the i-th on, as parts of the window's width.
local function span(rects, from)
  local left, right = math.huge, -math.huge
  for i = from, #rects do
    local r = rects[i]
    if r[1] < left then left = r[1] end
    if r[1] + r[3] > right then right = r[1] + r[3] end
  end
  return left, right
end

local NOTES = {
  {dir = "L", grade = 3, gtxt = "3", level = 1, label = "L3", sub = "long, tightens 2, over crest", link = "into"},
  {dir = "R", grade = 5, gtxt = "5", level = 0, label = "R5", sub = "over crest", link = "120"},
  {dir = "R", grade = 0, gtxt = "HP", level = 2, label = "RHP", sub = "tightens", link = "60"},
}

test("the pace notes stay clear of the clock at every display size and window shape", function()
  for _, c in ipairs({{0.6, 1920, 1080}, {1.0, 1920, 1080}, {1.4, 1920, 1080}, {1.6, 1920, 1080}, {1.0, 1440, 1080},
                      {1.6, 1440, 1080}, {1.0, 1350, 1080}, {1.6, 1350, 1080}, {1.6, 3440, 1440}}) do
    local what = ("size %.1f in %d x %d: "):format(c[1], c[2], c[3])
    local hud, rects = display(c[1], c[2], c[3])
    hud.clock({title = "SS4  Wetlands Circuit (reverse)", time = "2:47.3", line = "Split 2  1:58.4", progress = 0.6})
    hud.draw(0)
    local _, clock = span(rects, 1)
    local n = #rects
    hud.strip(NOTES)
    hud.draw(0)  -- (the clock again, then the notes)
    local left, right = span(rects, 2 * n + 1)
    ok(left >= clock, what .. ("the notes begin at %.3f, the clock ends at %.3f"):format(left, clock))
    ok(right <= 1, what .. ("the notes end at %.3f, past the window's edge"):format(right))
  end
end)

test("where there is room the pace notes are in the middle, as config.lua places them", function()
  local notes = {NOTES[1], NOTES[2], {dir = "R", grade = 0, gtxt = "HP", level = 2, label = "RHP"}}  -- (nothing after the last)
  local hud, rects = display(1.0, 1920, 1080)
  hud.clock({title = "Wetlands Circuit", time = "2:47.3", line = "Split 2  1:58.4", progress = 0.6})
  hud.draw(0)
  local n = #rects
  hud.strip(notes)
  hud.draw(0)
  local left, right = span(rects, 2 * n + 1)
  ok(math.abs((left + right) / 2 - 0.5) < 0.01, ("their middle is at %.3f"):format((left + right) / 2))
  -- without the clock they are in the middle at any size
  hud, rects = display(1.6, 1920, 1080)
  hud.strip(notes)
  hud.draw(0)
  left, right = span(rects, 1)
  ok(math.abs((left + right) / 2 - 0.5) < 0.01, ("without a clock their middle is at %.3f"):format((left + right) / 2))
end)

-- ---- with the menu open ------------------------------------------------------------------------------------------

-- The display with ViceHook's own windows (tools/vh.lua) and a page of the menu drawn the way main.lua draws it.
-- Gives the display, its boxes, and a function that draws the menu and says where its window is.
local function withMenu(scale, w, h)
  local hud, rects, stub = display(scale, w, h)
  stub.mouse, stub.pad = function() return nil end, function() return {} end
  stub.key_pressed, stub.block_input = function() return false end, function() end
  stub.screen = function() return w, h end
  dofile("tools/vh.lua")(stub)
  local function menu(side)
    local n = #rects
    hud.window("ViceRally - Result", 0.04, 0.14, 0.30, function()
      stub.ui.label("Wetlands Circuit   3:12.648")
      stub.ui.button("Run it again")
      stub.ui.button("Another stage")
      stub.ui.button("Done")
      if side then hud.side({title = "Wetlands Circuit", rows = {{"Layout", "Point to point"}}}) end
    end)
    local box = rects[n + 1]  -- (the window's box is the first thing a window draws)
    for i = #rects, n + 1, -1 do rects[i] = nil end
    return box[1], box[2], box[1] + box[3]
  end
  return hud, rects, menu
end

-- The top and the foot of the boxes from the i-th on.
local function rise(rects, from)
  local top, foot = math.huge, -math.huge
  for i = from, #rects do
    local r = rects[i]
    if r[2] < top then top = r[2] end
    if r[2] + r[4] > foot then foot = r[2] + r[4] end
  end
  return top, foot
end

local CARD = {title = "Wetlands Circuit", tag = "STAGE", place = 2, field = 12,
              lines = {{"Time", "3:12.648"}, {"Split 1", "0:58.112  -0.4"}, {"Place", "2nd of 12  +3.1"}},
              foot = "Stop the car: the menu opens"}
local SHAPES = {{1.0, 1920, 1080}, {1.3, 1920, 1080}, {1.6, 1920, 1080}, {1.0, 1440, 1080}, {1.6, 1440, 1080},
                {1.0, 1350, 1080}, {1.6, 1350, 1080}, {1.0, 3440, 1440}, {1.6, 3440, 1440}, {1.0, 1280, 720}}

test("the result card stands beside the menu while the menu is open, and goes back when it shuts", function()
  for _, c in ipairs(SHAPES) do
    local what = ("size %.1f in %d x %d: "):format(c[1], c[2], c[3])
    local hud, rects, menu = withMenu(c[1], c[2], c[3])
    hud.card(CARD)
    hud.draw(0)
    local left, right = span(rects, 1)
    ok(math.abs((left + right) / 2 - 0.5) < 0.002, what .. "without the menu the card is in the middle")
    local _, _, edge = menu()
    local n = #rects
    hud.draw(0)
    left, right = span(rects, n + 1)
    ok(left >= edge, what .. ("the card begins at %.3f, the menu ends at %.3f"):format(left, edge))
    ok(right <= 1, what .. ("the card ends at %.3f, past the window's edge"):format(right))
    -- the menu is shut: it is drawn no more, and two frames on the card is back
    hud.draw(0)
    hud.draw(0)
    n = #rects
    hud.draw(0)
    left, right = span(rects, n + 1)
    ok(math.abs((left + right) / 2 - 0.5) < 0.002, what .. "with the menu shut again the card is back in the middle")
  end
end)

test("the clock ends above the menu and the notes begin beside it, at every display size", function()
  for _, c in ipairs(SHAPES) do
    local what = ("size %.1f in %d x %d: "):format(c[1], c[2], c[3])
    local hud, rects, menu = withMenu(c[1], c[2], c[3])
    hud.clock({title = "SS4  Wetlands Circuit (reverse)", time = "2:47.3", line = "Split 2  1:58.4", progress = 0.6})
    local _, top, edge = menu()
    local n = #rects
    hud.draw(0)
    local _, foot = rise(rects, n + 1)
    ok(foot <= top, what .. ("the clock ends at %.3f, the menu begins at %.3f"):format(foot, top))
    local clock = #rects - n
    hud.strip(NOTES)
    menu()
    n = #rects
    hud.draw(0)
    local left, right = span(rects, n + clock + 1)
    local _, low = rise(rects, n + clock + 1)
    ok(left >= edge or low <= top, what .. ("the notes begin at %.3f, the menu ends at %.3f"):format(left, edge))
    ok(right <= 1, what .. ("the notes end at %.3f, past the window's edge"):format(right))
  end
end)

test("a message stands over the result card, not on it, and the card beside the menu's own card", function()
  for _, c in ipairs({{1.0, 1920, 1080}, {1.3, 1920, 1080}, {1.6, 1920, 1080}, {1.6, 2560, 1440}}) do
    local what = ("size %.1f in %d x %d: "):format(c[1], c[2], c[3])
    local hud, rects, menu = withMenu(c[1], c[2], c[3])
    hud.card(CARD)
    hud.draw(0)
    local top = rise(rects, 1)
    local n = #rects
    hud.message("OFF THE ROUTE", hud.BAD, "Drive back to the road, or hold R1 + L3")
    hud.draw(0)  -- (the card again, then the message)
    local _, foot = rise(rects, 2 * n + 1)
    ok(foot <= top, what .. ("the message ends at %.3f, the card begins at %.3f"):format(foot, top))
    hud.message(nil)
    -- the menu with a card of its own beside it: the result card stands to the right of both
    local _, _, edge = menu(true)
    n = #rects
    hud.draw(0)
    local left, right = span(rects, n + 1)
    ok(left > edge + 0.1, what .. ("the card begins at %.3f, the menu's window ends at %.3f"):format(left, edge))
    ok(right <= 1, what .. ("the card ends at %.3f, past the window's edge"):format(right))
  end
end)

test("the menu is as wide against its letters on a 4:3 screen as on a 16:9 one", function()
  local _, _, menu = withMenu(1.0, 1920, 1080)
  local left, _, right = menu()
  local wide = (right - left) * 1920
  ok(math.abs(right - left - 0.30) < 1e-9, "on a 16:9 screen the menu is as wide as config.lua says")
  for _, c in ipairs({{1440, 1080}, {1350, 1080}, {3440, 1440}}) do
    _, _, menu = withMenu(1.0, c[1], c[2])
    left, _, right = menu()
    local px = (right - left) * c[1] * 1080 / c[2]
    ok(math.abs(px - wide) < 0.5, ("in %d x %d it is %.0f wide for %.0f on 16:9"):format(c[1], c[2], px, wide))
  end
end)

test("a row gets the tip its page gives it, and a set of numbers is drawn as a plot beside the menu", function()
  local hud, rects, _ = withMenu(1.0, 1920, 1080)
  -- (the words the window draws: the stub notes none, so a ViceHook that notes them)
  local words = {}
  local hud2, _, stub = display(1.0, 1920, 1080)
  stub.mouse, stub.pad = function() return nil end, function() return {} end
  stub.key_pressed, stub.block_input = function() return false end, function() end
  stub.draw.text = function(t) words[#words + 1] = t end
  dofile("tools/vh.lua")(stub)
  hud2.tip("Performance check", "Drive for a minute: the mod is switched off and on")
  local function page()
    for i = #words, 1, -1 do words[i] = nil end
    hud2.window("ViceRally - Settings", 0.04, 0.14, 0.30, function()
      stub.ui.button("Performance check: start")
      hud2.side({title = "Performance check", tag = "NO COST", rows = {{"Difference", "0.1"}},
                 plot = {on = {143.2, 141.9, 144.0, "x"}, off = {143.0, 142.4, 144.3}}})
    end)
  end
  page()
  page()  -- (the row under the cursor is known from the frame before)
  local found, mean = false, false
  for _, t in ipairs(words) do
    if t == "Drive for a minute: the mod is switched off and on" then found = true end
    if t == "143.0" then mean = true end  -- (the mean of the first set: 143.03)
  end
  ok(found, "the tip given with hud.tip is at the page's foot")
  ok(mean, "the plot says the first set's mean")
  -- a plot with nothing in it, or with one number, is drawn without an error
  hud.side({title = "Empty", plot = {on = {}, off = {}}})
  hud.window("ViceRally - Empty", 0.04, 0.14, 0.30, function() end)
  hud.side({title = "One", plot = {on = {60}, off = {60}}})
  hud.window("ViceRally - Empty", 0.04, 0.14, 0.30, function() end)
  ok(#rects > 0, "the window is drawn")
end)

-- ---- the menu's own lines ------------------------------------------------------------------------------------------

-- hud.lua with a ViceHook that can do all the display asks for (gradients, outlined letters, the window's own
-- colours) and ViceHook's windows, noting the words it is asked to draw (with where, how big and which way they
-- are set), the boxes and the filled shapes.
local function rich(scale, w, h)
  local texts, rects, polys, styles = {}, {}, {}, {}
  local stub = {draw = {}}
  stub.has = function() return true end
  stub.ticks = function() return 0 end
  stub.draw.text = function(t, x, y, size, color, align)
    texts[#texts + 1] = {t = tostring(t), x = x, y = y, size = size, color = color, align = align or 0}
  end
  stub.draw.text_styled = function(t, x, y, _, _, st)
    local f = styles[st]
    texts[#texts + 1] = {t = tostring(t), x = x, y = y, size = f.size, color = f.color, align = f.align or 0, styled = true}
  end
  stub.text_style = function(f) styles[#styles + 1] = f return #styles end
  stub.draw.rect = function(x, y, bw, bh) rects[#rects + 1] = {x, y, bw, bh} end
  stub.draw.gradient = function(x, y, bw, bh) rects[#rects + 1] = {x, y, bw, bh} end
  stub.draw.poly = function(p, color)
    local c = {color = color, n = #p // 2, x0 = math.huge, y0 = math.huge, x1 = -math.huge, y1 = -math.huge}
    for i = 1, #p, 2 do
      c.x0, c.x1 = math.min(c.x0, p[i]), math.max(c.x1, p[i])
      c.y0, c.y1 = math.min(c.y0, p[i + 1]), math.max(c.y1, p[i + 1])
    end
    polys[#polys + 1] = c
  end
  stub.draw.line = function() end
  stub.mouse, stub.pad = function() return nil end, function() return {} end
  stub.key_pressed, stub.block_input = function() return false end, function() end
  stub.screen = function() return w, h end
  local f = assert(io.open("mod/hud.lua", "rb"))
  local text = f:read("a")
  f:close()
  local hud = assert(load(text, "@mod/hud.lua", "t", {vh = stub, math = math, pairs = pairs, ipairs = ipairs,
    tonumber = tonumber, tostring = tostring, pcall = pcall, error = error}))()
  dofile("tools/vh.lua")(stub)
  hud.setup({layers = false, screen = {w, h}, scale = scale})
  return hud, texts, rects, stub, polys
end

test("a line of the menu too long for its window is drawn smaller, and a row's words end before its switch", function()
  local hud, texts, _, stub = rich(1.0, 1920, 1080)
  local fits = "Last: 51.2 fps working, 51.2 fps doing nothing"
  local long = "The turns with ViceRally working were the quicker ones: the road differed"
  local far = long .. ", and a good many more words than any window has the room for in one line"
  local switch = "A switch whose words are a little too long to stand beside it now"
  local function page()
    for i = #texts, 1, -1 do texts[i] = nil end
    hud.window("ViceRally - Performance check", 0.04, 0.14, 0.30, function()
      stub.ui.label(fits)
      stub.ui.label(long, hud.GOOD)
      stub.ui.label(far)
      stub.ui.button(switch)
      stub.ui.checkbox(switch .. ".", true)
      stub.ui.checkbox("Pace notes", true)
    end)
  end
  page()
  page()  -- (what stands at a row's right end is known from the frame before)
  local size, cut = {}, nil
  for _, d in ipairs(texts) do
    size[d.t] = d.size
    if d.t:sub(1, 30) == far:sub(1, 30) and d.t:sub(-2) == ".." then cut = d end
  end
  eq(size[fits], 0.018, "a line that goes in the window is drawn as ever")
  eq(size["Pace notes"], 0.018, "and so is a short row with a switch")
  ok(size[long] and size[long] < 0.018 and size[long] >= 0.018 * 0.72 - 1e-9,
    "a line a little too long is drawn smaller: " .. tostring(size[long]))
  ok(cut and cut.size < 0.018, "a line far too long is drawn smaller and cut short")
  eq(size[switch], 0.018, "these words go in a row that has no switch")
  ok(size[switch .. "."] and size[switch .. "."] < 0.018, "and are drawn smaller in a row that has one")
end)

test("a long line under a message goes on two lines, and a short one stays on one", function()
  local hud, texts, rects = rich(1.0, 1920, 1080)
  hud.message("ON 51.3 FPS   OFF 51.4 FPS", hud.GOOD,
    "No difference that can be told from the drive's own ups and downs. More in the menu: Performance check")
  hud.draw(0)
  local first, second
  for _, d in ipairs(texts) do
    if d.t == "No difference that can be told from the drive's own ups and downs." then first = d end
    if d.t == "More in the menu: Performance check" then second = d end
  end
  ok(first and second, "it is broken after the sentence nearest its middle")
  ok(second.y > first.y and math.abs(second.x - first.x) < 1e-9, "the second line stands under the first")
  local left, right = span(rects, 1)
  ok(right - left < 0.36, ("the plate is %.0f pixels wide"):format((right - left) * 1920))
  for i = #texts, 1, -1 do texts[i] = nil end
  hud.message("OFF THE ROUTE", hud.BAD, "Drive back to the road, or hold R1 + L3")
  hud.draw(0)
  local whole = false
  for _, d in ipairs(texts) do
    if d.t == "Drive back to the road, or hold R1 + L3" then whole = true end
  end
  ok(whole, "a short line is left whole")
end)

test("a rally or a stage whose name begins like a row's gets its page's tip, not that row's", function()
  -- The line at the foot of a page whose only row is this one (the cursor is on it).
  local function tip(title, label)
    local hud, texts, _, stub = rich(1.0, 1920, 1080)
    for _ = 1, 2 do
      for i = #texts, 1, -1 do texts[i] = nil end
      hud.window(title, 0.04, 0.14, 0.30, function() stub.ui.button(label) end)
    end
    return texts[#texts].t
  end
  local rallies = "Pick the rally: its stages, the field and Start come next"
  local stages = "Pick the stage: its conditions and Start come next"
  eq(tip("ViceRally - Championship", "Backroads Reverse Rally   6 stages"), rallies)
  eq(tip("ViceRally - Championship", "Back"), "Back to the page before")
  eq(tip("ViceRally - Championship", "End this season"), "The season ends here and its points are gone")
  eq(tip("ViceRally - Championship", "Round 1 of 4: Animal Crackers Rally"), "This round's stages")
  eq(tip("ViceRally - Championship", "Start round 2 of 4: Backroads Reverse Rally"), "The next rally of the season")
  eq(tip("ViceRally - Championship", "The season   4 rallies, 22 stages"), "The championship's rounds and its points")
  eq(tip("ViceRally - Stage", "Stage two   1.2 km"), stages)
  eq(tip("ViceRally - Stage", "Start hill   2.0 km"), stages)
  eq(tip("ViceRally - Time attack", "Time attack special   3.1 km"), stages)
  eq(tip("ViceRally", "Stage"), "One run of one stage against the field's times")
  eq(tip("ViceRally - Start", "Drive to the start myself"),
    "You drive to the start, marked on the map. Off: the car is put there")
  eq(tip("ViceRally - Rally", "Start SS1: Wetlands Circuit   Mixed"),
    "To the start line: the lights go when the car stands still")
  eq(tip("ViceRally - Rally", "Next, SS2: Landfill   Heavy rain"), "On to the next stage")
  eq(tip("ViceRally - Settings", "Time attack: repaired at each start (Stage too)"),
    "The car is made whole at every start. Off: its damage stays")
  eq(tip("ViceRally - Settings", "Display: Clock and notes"), "What is shown in a stage: the clock, the notes, or neither")
  eq(tip("ViceRally - Settings", "Display size"), "How big the clock and the notes are drawn")
end)

test("the standings are set in columns: each name, time and gap under the one above", function()
  local hud, texts, _, stub = rich(1.0, 1920, 1080)
  hud.window("ViceRally - Standings", 0.04, 0.14, 0.30, function()
    stub.ui.label("After SS3 of 6", hud.WHITE)
    stub.ui.label(" 1   K. Lindqvist   2:38.2")
    stub.ui.label(" 2   You   2:40.3   +2.1", hud.GOOD)
    stub.ui.label("10   R. Valderrama   12:41.6   +10:03.4")
    stub.ui.label(" 3   T. Okonjo   29")
    stub.ui.label("Round 1  Animal Crackers Rally: 3rd, 15 points")
    stub.ui.button("Back")
  end)
  local at = {}
  for _, d in ipairs(texts) do at[d.t] = d end
  for _, t in ipairs({"K. Lindqvist", "You", "R. Valderrama", "T. Okonjo", "2:38.2", "2:40.3", "12:41.6", "+2.1",
                      "+10:03.4", "29"}) do
    ok(at[t], "\"" .. t .. "\" is drawn by itself")
  end
  local function same(a, b) return math.abs(at[a].x - at[b].x) < 1e-9 end
  ok(same("K. Lindqvist", "You") and same("You", "R. Valderrama") and same("You", "T. Okonjo"),
    "the names begin under each other")
  ok(at["2:38.2"].align == 2 and same("2:38.2", "2:40.3") and same("2:40.3", "12:41.6"),
    "the times end under each other, the leader's too (it has no gap)")
  ok(at["+2.1"].align == 2 and same("+2.1", "+10:03.4") and at["+2.1"].x > at["2:40.3"].x,
    "the gaps end under each other, at the row's end")
  ok(same("29", "+2.1"), "points stand at the row's end")
  eq(at["You"].color, hud.GOOD, "the player's own line keeps its colour")
  ok(at["2:40.3"].y == at["You"].y and at["+2.1"].y == at["You"].y, "a line's parts stand on one line")
  ok(at["Round 1  Animal Crackers Rally: 3rd, 15 points"], "a line that is no standing is left as it is")
  ok(at["After SS3 of 6"], "and so is a heading")
end)

-- ---- the note cards, with the notes of the eight stages -----------------------------------------------------------

-- Every note of the shipped stages, both ways, the ones that look alike once: {note, ...}.
local function realNotes()
  local world = dofile("tests/support/world.lua")
  local files, ids = world.shipped()
  local out, seen, all = {}, {}, 0
  for _, id in ipairs(ids) do
    for _, reverse in ipairs({false, true}) do
      local st = assert(world.stage.prepare(assert(world.stage.parse(files["stage-" .. id .. ".lua"])), {reverse = reverse}))
      for _, nt in ipairs(st.notes) do
        all = all + 1
        local key = ("%s|%s|%d"):format(nt.label, tostring(nt.sub), nt.level)
        if not seen[key] then seen[key] = true out[#out + 1] = nt end
      end
    end
  end
  ok(#ids == 8 and all > 800 and #out > 60, ("%d stages, %d notes, %d to look at"):format(#ids, all, #out))
  return out
end

-- One card alone on the strip, at rest, at the size 1.0 in 1920 x 1080: the display's pixels from the card's corner.
local function card(d, nt)
  local hud, texts, rects, polys = d[1], d[2], d[3], d[5]
  for _, list in ipairs({texts, rects, polys}) do for i = #list, 1, -1 do list[i] = nil end end
  hud.strip({{dir = nt.dir, grade = nt.grade, half = nt.half, gtxt = nt.gtxt, square = nt.square, level = nt.level,
              label = nt.label, sub = nt.sub}})
  hud.draw(0)
  local left, top = 0.5 - 178 / 2 / 1920, 0.04  -- (178 wide and 128 high, in the middle of the window)
  local function px(o) return (o.x0 - left) * 1920, (o.y0 - top) * 1080, (o.x1 - left) * 1920, (o.y1 - top) * 1080 end
  local out = {words = {}, shapes = {}, cautions = {}}
  for _, t in ipairs(texts) do
    local x, size = (t.x - left) * 1920, t.size * 1080
    local w = {t = t.t, x = x, size = size, color = t.color, align = t.align,
               y0 = (t.y - top) * 1080 + 0.20 * size, y1 = (t.y - top) * 1080 + 1.03 * size}  -- (Impact's digits)
    if nt.dir and t.t == nt.gtxt or not nt.dir and t.t == nt.label then out.number = w
    else out.words[#out.words + 1] = w end
  end
  for i, p in ipairs(polys) do
    local x0, y0, x1, y1 = px(p)
    local s = {x0 = x0, y0 = y0, x1 = x1, y1 = y1, n = p.n, color = p.color}
    if p.n == 3 and p.color == hud.BAD and i > #polys - nt.level then out.cautions[#out.cautions + 1] = s
    elseif p.color >> 8 ~= 0 then out.shapes[#out.shapes + 1] = s end  -- (black is a shadow)
  end
  return out
end

test("on every note of the eight stages the caution's triangles stand clear of the number and the number of its words",
  function()
  local d = {rich(1.0, 1920, 1080)}
  local cautions = 0
  for _, nt in ipairs(realNotes()) do
    local what = ("%s, %s, caution %d: "):format(nt.label, tostring(nt.sub), nt.level)
    local c = card(d, nt)
    ok(c.number, what .. "its number or its name is on the card, as one text")
    eq(#c.cautions, nt.level, what .. "triangles")
    for _, t in ipairs(c.cautions) do
      cautions = cautions + 1
      ok(t.y1 <= c.number.y0, what .. ("a triangle ends at %.1f, the number begins at %.1f"):format(t.y1, c.number.y0))
      ok(t.x1 <= 178 and t.y0 >= 0, what .. "a triangle leaves the card")
    end
    for _, w in ipairs(c.words) do
      if w.t ~= "!" then
        ok(w.y0 >= c.number.y1 - 1, what .. ("\"%s\" begins at %.1f, the number ends at %.1f"):format(w.t, w.y0, c.number.y1))
        ok(w.y1 <= 128, what .. "\"" .. w.t .. "\" leaves the card")
      end
    end
  end
  ok(cautions >= 5, "the stages have cautions: " .. cautions)
end)

test("a plus or a minus is as good to read as a plain number: one text, nearly as big, between the arrow and the edge",
  function()
  local d = {rich(1.0, 1920, 1080)}
  local plain = card(d, {dir = "L", grade = 4, gtxt = "4", level = 0, label = "L4"}).number.size
  local seen = {}
  for _, nt in ipairs(realNotes()) do
    if nt.dir and #nt.gtxt == 2 then
      seen[nt.gtxt] = true
      local c = card(d, nt)
      ok(c.number.size >= 0.8 * plain, ("%s is %.0f px, a plain number %.0f"):format(nt.gtxt, c.number.size, plain))
      local wide = 1.063 * c.number.size  -- (Impact's "3+", the widest of them)
      local arrow = -math.huge
      for _, s in ipairs(c.shapes) do if s.x1 > arrow then arrow = s.x1 end end
      ok(c.number.x - wide / 2 > arrow + 3, ("%s begins at %.1f, its arrow ends at %.1f"):format(nt.label,
        c.number.x - wide / 2, arrow))
      ok(c.number.x + wide / 2 < 178 - 6, nt.label .. " ends too near the card's edge")
    end
  end
  for _, g in ipairs({"2+", "2-", "3+", "3-", "4+", "4-", "5+", "5-", "HP", "SQ"}) do ok(seen[g], "no " .. g .. " on any stage") end
  -- and its arrow lies between the plain number's and the next one's
  local function wide(grade, half)
    local w = 0
    for _, s in ipairs(card(d, {dir = "R", grade = grade, half = half, gtxt = grade .. (half or ""), level = 0, label = "R"}).shapes) do
      if s.n > 3 then w = math.max(w, s.x1 - s.x0) end
    end
    return w
  end
  local bends = {wide(5), wide(4, "+"), wide(4), wide(4, "-"), wide(3)}
  for i = 2, 5 do ok(bends[i] > bends[i - 1], "the arrows of 5, 4+, 4, 4-, 3 do not bend more from one to the next") end
end)

test("every feature the eight stages call has a sign of its own, and a junction's points to the side to keep", function()
  local d = {rich(1.0, 1920, 1080)}
  local signs, sides = {}, {}
  for _, nt in ipairs(realNotes()) do
    if not nt.dir then
      local c = card(d, nt)
      local marks = 0
      for _, w in ipairs(c.words) do if w.t == "!" then marks = marks + 1 end end
      eq(marks, nt.level, nt.label .. " is drawn as the hazard for a word without a sign: exclamation marks")
      signs[nt.label] = true
      if nt.label == "JUNCTION" then
        local side = nt.sub:find("keep left", 1, true) and -1 or nt.sub:find("keep right", 1, true) and 1
        ok(side, "a junction without a side to keep: " .. tostring(nt.sub))
        local head
        for _, s in ipairs(c.shapes) do if s.n == 3 then head = s end end
        ok(head, "the way to keep has an arrow's head")
        ok(((head.x0 + head.x1) / 2 - 89) * side > 5, nt.sub .. ": the arrow is on the other side")
        sides[side] = true
      end
    end
  end
  for _, l in ipairs({"JUNCTION", "NARROWS", "SMALL JUMP", "JUMP", "CREST", "DIP", "FINISH"}) do ok(signs[l], "no " .. l) end
  ok(sides[-1] and sides[1], "junctions of both sides")
end)

test("a small jump and a bad camber are the road's doing: their words have the colour of \"over crest\"", function()
  local d = {rich(1.0, 1920, 1080)}
  local function colour(sub, word)
    for _, w in ipairs(card(d, {dir = "L", grade = 4, gtxt = "4", level = 0, label = "L4", sub = sub}).words) do
      if w.t:find(word, 1, true) then return w.color end
    end
    error("\"" .. word .. "\" is not on the card", 2)
  end
  local road, corner = colour("over crest", "over crest"), colour("long", "long")
  ok(road ~= corner, "the two colours are one")
  eq(colour("small jump", "small jump"), road, "small jump")
  eq(colour("bad camber", "bad camber"), road, "bad camber")
  eq(colour("very long, small jump", "small jump"), road, "small jump after very long")
  eq(colour("very long, small jump", "very long"), corner, "very long before it")
end)
