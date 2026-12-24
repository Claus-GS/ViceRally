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
