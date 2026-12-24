-- The menu's buttons, pressed as a thumb presses them: down for a tenth of a second and more, never for one frame.
-- What the first drive in the game showed (Dec 23): one press of Circle went back through every page, Cross picked
-- twice, Vice Shift shifted on the menu's Circle, the press that shut the menu went on into the game, and the
-- buttons that open the menu opened the game's phone (D-pad up). The game and Vice Shift are modelled here:
--   the game gets a button in a frame unless vh.block_input("pad") was asked in the frame before (it comes a frame
--   late in ViceHook, and lasts a frame longer);
--   Vice Shift shifts up on Circle going down, unless a menu is open by ViceMenu's two events (its main.lua, gearbox).
local W = dofile("tests/support/world.lua")

local PIECES = {{"s", 300}, {"l", 40, 90}, {"s", 400}, {"r", 25, 100}, {"s", 400}}
local NAV = {"a", "b", "up", "down", "left", "right"}

local function world(files)
  local car = W.setup()
  local X, Y, Z = W.road(PIECES)
  local f = files or {}
  f["stage-ac-wetlands-circuit.lua"] = W.file("ac-wetlands-circuit", "Wetlands Circuit", X, Y, Z)
  W.load(f)
  return car
end

local function asked(what)
  for _, b in ipairs(fake.blocked) do
    if b == what then return true end
  end
  return false
end

-- The game and Vice Shift beside the mod. w.frames(n) runs n frames; w.game[button] counts the frames in which the
-- game got that button, w.shifts Vice Shift's shifts up.
local function watch()
  local w = {game = {}, shifts = 0, busy = false, padUp = false, kept = false}
  fake.eventSubs[#fake.eventSubs + 1] = {id = -1, name = "menu_opened", fn = function() w.busy = true end}
  fake.eventSubs[#fake.eventSubs + 1] = {id = -2, name = "menu_closed", fn = function() w.busy = false end}
  function w.frames(n)
    for _ = 1, n or 1 do
      local p = fake.pad_state or {}
      for _, b in ipairs(NAV) do
        if p[b] and not w.kept then w.game[b] = (w.game[b] or 0) + 1 end
      end
      W.frames(1)
      w.kept = asked("pad")
      local up = p.b == true
      if not w.busy and up and not w.padUp then w.shifts = w.shifts + 1 end
      w.padUp = up
    end
  end
  function w.press(buttons, frames)
    local p = {}
    for b in buttons:gmatch("[^+]+") do p[b] = true end
    fake.pad_state = p
    w.frames(frames or 7)
    fake.pad_state = {}
    w.frames(3)
  end
  function w.got()
    local n = 0
    for _, v in pairs(w.game) do n = n + v end
    return n
  end
  return w
end

local function menuEvents()
  local out = {}
  for _, e in ipairs(fake.emitted) do
    if e.name == "menu_opened" or e.name == "menu_closed" then out[#out + 1] = e.name end
  end
  return out
end

-- The cursor moved to the row that holds `pattern`, by the keyboard.
local function cursorTo(pattern)
  for _ = 1, 60 do
    local h = W.hot()
    if h and h:find(pattern, 1, true) then return end
    W.tap("DOWN")
  end
  error("no row with " .. pattern, 2)
end

test("one press of Circle goes back one page, however long the thumb stays down", function()
  world()
  W.menu()
  W.pick("Time attack")
  W.pick("Wetlands Circuit")
  ok(W.shows("Direction: as recorded"), "on the stage's page")
  W.thumb("b", 14)
  ok(W.shows("Animal Crackers: Big Pine") and not W.shows("Direction"), "back on the list")
  ok(not W.shows("Championship"), "and not on the main page")
  W.thumb("b", 14)
  ok(W.shows("Championship"), "the next press: the main page")
  W.thumb("b", 14)
  eq(#fake.draws, 0, "the third press shuts the menu")
end)

test("one press of Cross uses one row, however long the thumb stays down", function()
  world()
  W.menu()
  cursorTo("Settings")
  -- Settings' first row is a button, under the cursor as the page comes up
  W.thumb("a", 14)
  ok(W.shows("Display: Clock and notes"), "on the Settings page, its first row not used by the press that opened it")
  W.thumb("a", 14)
  ok(W.shows("Display: Notes only"), "a press of its own uses it once")
  W.thumb("a", 14)
  ok(W.shows("Display: Start lights and results only"), "and once more")
  -- and a stage is not started by the press that chose it
  W.thumb("b", 14)
  W.tap("UP") W.tap("UP")
  eq(W.hot(), "Time attack")
  W.thumb("a", 14)
  W.thumb("a", 14)
  ok(W.shows("Direction: as recorded"), "the stage's page")
  eq(#W.events("state"), 0, "no stage began")
  W.thumb("down", 8)
  eq(W.hot(), "Start")
  W.thumb("a", 14)
  eq(W.events("state")[1].state, "placing", "Start, pressed, starts it")
  W.frames(3)
  eq(#W.events("state"), 1, "once")
end)

test("from the pad the whole way: the game gets none of the menu's buttons, and Vice Shift does not shift", function()
  world()
  local w = watch()
  w.frames(5)
  -- standing: R1, then the arrow, held half a second
  fake.pad_state = {rb = true}
  w.frames(3)
  fake.pad_state = {rb = true, up = true}
  w.frames(40)
  ok(W.shows("Championship"), "the menu is open")
  fake.pad_state = {}
  w.frames(3)
  eq(W.hot(), "Stage", "the cursor did not move")
  w.press("down") w.press("down")
  eq(W.hot(), "Time attack")
  w.press("a", 12)
  w.press("a", 12)
  ok(W.shows("Direction: as recorded"), "the stage's page")
  w.press("b", 12)
  w.press("b", 12)
  ok(W.shows("Championship"), "back on the main page")
  w.press("b", 12)
  eq(#fake.draws, 0, "shut")
  w.frames(5)
  eq(w.got(), 0, "frames in which the game got a button of the menu's")
  eq(w.shifts, 0, "Vice Shift's shifts")
  eq(table.concat(menuEvents(), " "), "menu_opened menu_closed")
  -- with the menu shut the buttons are the game's and Vice Shift's again
  w.press("b", 6)
  eq(w.shifts, 1, "Circle shifts again")
  eq(w.game.b, 6, "and the game gets it")
  w.press("up", 4)
  eq(w.game.up, 4, "and the D-pad")
end)

test("the press that shuts the menu stays out of the game, and Vice Shift waits, until the thumb is up", function()
  world()
  local w = watch()
  W.menu()
  cursorTo("Close")
  w.kept = asked("pad")
  fake.pad_state = {a = true}
  w.frames(2)
  eq(#fake.draws, 0, "the menu shut at once")
  w.frames(30)
  eq(w.got(), 0, "the game got nothing of the press")
  ok(w.busy, "Vice Shift is not told yet")
  ok(asked("RETURN") and asked("ESCAPE"), "the menu's keys are kept as well")
  fake.pad_state = {}
  w.frames(4)
  ok(not w.busy, "told once the thumb is up")
  ok(not asked("pad") and not asked("ESCAPE"), "and nothing is kept from the game any more")
  -- the same by the keyboard: Escape held does not reach the game's pause menu
  W.menu()
  fake.key("ESCAPE", true)
  W.frames(2)
  eq(#fake.draws, 0, "shut by Escape")
  for _ = 1, 20 do
    W.frames(1)
    ok(asked("ESCAPE"), "Escape is kept from the game while it is down")
  end
  fake.key("ESCAPE", false)
  W.frames(4)
  ok(not asked("ESCAPE"))
end)

test("moving, a handbrake turn costs the game no button, and the two held together still open the menu", function()
  local car = world()
  car.speed = 20.0
  local w = watch()
  fake.pad_state = {rb = true}
  for _ = 1, 30 do
    w.frames(1)
    ok(not asked("pad"), "R1 alone, moving: nothing is kept from the game")
  end
  eq(#fake.draws, 0, "no menu")
  -- the arrow with it: from that frame the D-pad is the mod's, and after half a second the menu is up
  fake.pad_state = {rb = true, up = true}
  w.frames(1)
  ok(asked("pad"), "kept from the frame the arrow is down as well")
  w.frames(40)
  ok(W.shows("Championship"), "the menu opens at any speed")
  ok((w.game.up or 0) <= 1, "the game saw the arrow for a frame at most: " .. tostring(w.game.up))
  fake.pad_state = {}
  w.frames(3)
end)

-- The frames in which the game's phone control was switched off, by pad.
local function keptFrames()
  local frames, pads = {}, {}
  for _, k in ipairs(W.kept) do
    eq(k.control, W.joaat("INPUT_PHONE"), "it is the phone's control that is switched off")
    frames[k.frame] = true
    pads[k.pad] = true
  end
  local n = 0
  for _ in pairs(frames) do n = n + 1 end
  return n, pads
end

local function logged(pattern)
  for i = #fake.logs, 1, -1 do
    if fake.logs[i]:find(pattern, 1, true) then return fake.logs[i] end
  end
end

test("while R1 is held the game's phone control is off on every pad; the arrow alone is the phone's as ever",
  function()
  world()
  local w = watch()
  -- D-pad up alone: the game's, nothing is switched off, nothing is kept
  fake.pad_state = {up = true}
  w.frames(10)
  eq(#W.kept, 0, "the arrow alone: the phone's control is left alone")
  eq(w.game.up, 10, "and the game has the arrow")
  ok(not asked("pad"))
  fake.pad_state = {}
  w.frames(3)
  -- R1 held: off, every frame, on pads 0, 1 and 2
  fake.pad_state = {rb = true}
  w.frames(12)
  local n, pads = keptFrames()
  eq(n, 12, "every frame R1 is held")
  ok(pads[0] and pads[1] and pads[2], "on each pad a layer may have the player on")
  fake.pad_state = {}
  w.frames(5)
  eq(keptFrames(), 12, "and not a frame longer")
  -- moving as well (the handbrake): the control is off, the buttons are still the game's
  W.car.speed = 25.0
  fake.pad_state = {rb = true}
  w.frames(6)
  eq(keptFrames(), 18)
  ok(not asked("pad"), "no button is kept from the game for that")
  fake.pad_state = {}
  w.frames(3)
end)

test("a phone that comes out with the menu all the same is put away with the game's cancel, and the log says so",
  function()
  world()
  local w = watch()
  -- the two go down in the same frame, and the game takes its phone out on that first frame
  fake.pad_state = {rb = true, up = true}
  w.frames(1)
  W.phone = true
  local presses = 0
  for _ = 1, 200 do
    w.frames(1)
    -- the game: three frames of its cancel put the phone away
    presses = 0
    for _, p in ipairs(W.pressed) do
      eq(p.control, W.joaat("INPUT_GAME_MENU_CANCEL"), "the game's own cancel")
      eq(p.value, 1.0)
      if p.pad == 0 then presses = presses + 1 end
    end
    if presses >= 3 then W.phone = false end
    if #fake.draws > 0 and fake.pad_state.rb then fake.pad_state = {} end  -- the menu is up: the thumbs let go
  end
  ok(W.shows("Championship"), "the menu is open")
  eq(presses, 3, "pressed for three frames, once")
  eq(#W.pressed, 9, "on each of the three pads")
  local line = logged("the menu was opened with R1 + D-pad up")
  ok(line, "a line in the log")
  ok(line:find("the two went down together, or the arrow first, standing", 1, true), line)
  ok(line:find("the phone came up and was put away (the game's cancel, 1 time)", 1, true), line)
  ok((w.game.b or 0) == 0, "the mod's cancel is not a press of Circle: Vice Shift and the menu see none")
end)

test("the phone stays away: nothing is pressed, and the log says how the buttons went down", function()
  world()
  local w = watch()
  fake.pad_state = {rb = true}
  w.frames(12)
  fake.pad_state = {rb = true, up = true}
  w.frames(40)
  fake.pad_state = {}
  w.frames(200)
  ok(W.shows("Championship"))
  eq(#W.pressed, 0, "no cancel where no phone is out")
  local line = logged("the menu was opened with R1 + D-pad up")
  ok(line and line:find("R1 led by 192 ms, standing; the phone stayed away", 1, true), tostring(line))
  -- by the keyboard: no arrow was pressed, nobody is asked after
  W.tap("ESCAPE")
  W.frames(4)
  local lines = #fake.logs
  W.menu()
  W.frames(200)
  eq(#fake.logs, lines, "the key opens the menu without a word about the phone")
end)

test("a phone that will not be put away is left after five tries, and the menu shut early ends the asking", function()
  world()
  local w = watch()
  fake.pad_state = {rb = true, up = true}
  w.frames(1)
  W.phone = true
  w.frames(40)
  fake.pad_state = {}
  w.frames(400)
  eq(#W.pressed, 5 * 9, "five times three frames on three pads")
  ok(logged("the phone came up and would not be put away"), "and the log says so")
  -- shut by Circle straight after it opened: the asking stops with it
  W.phone, W.pressed = false, {}
  w.press("b")
  eq(#fake.draws, 0, "shut")
  fake.pad_state = {rb = true}
  w.frames(4)
  fake.pad_state = {rb = true, up = true}
  w.frames(34)
  ok(W.shows("Championship"), "open again")
  fake.pad_state = {}
  w.frames(2)
  W.phone = true
  w.press("b")
  w.frames(100)
  eq(#W.pressed, 0, "the menu is shut: the phone is the player's own business")
end)

test("R1 let go before the arrow: the arrow is still not the game's until it is up", function()
  world()
  local w = watch()
  fake.pad_state = {rb = true}
  w.frames(3)
  fake.pad_state = {rb = true, up = true}
  w.frames(6)
  fake.pad_state = {up = true}
  w.frames(12)
  fake.pad_state = {}
  w.frames(4)
  eq(w.got(), 0, "the phone's button never reached the game")
  eq(#fake.draws, 0, "a short hold opens nothing")
  ok(not asked("pad"), "and the D-pad is the game's again")
  eq(#menuEvents(), 0, "Vice Shift was told nothing: no menu was open")
end)

test("ViceMenu's own opening and shutting are told apart from the mod's", function()
  world()
  -- ViceMenu is open: the mod's menu shutting must not tell Vice Shift that ViceMenu shut
  fake.event("menu_opened", "{}")
  W.frames(2)
  W.menu()
  W.tap("ESCAPE")
  W.frames(4)
  eq(table.concat(menuEvents(), " "), "menu_opened", "no menu_closed from the mod while ViceMenu is open")
  -- ViceMenu shuts while the mod's menu is up: Vice Shift is told again that a menu is open
  W.menu()
  local n = #menuEvents()
  fake.event("menu_closed", "{}")
  W.frames(3)
  eq(#menuEvents(), n + 1, "said again")
  eq(menuEvents()[n + 1], "menu_opened")
  -- and a mod that is loaded while the menu is up hears of it
  fake.event("mod_loaded", '{"mod":"vice-shift"}')
  W.frames(3)
  eq(menuEvents()[n + 2], "menu_opened", "said for the mod that just loaded")
  W.tap("ESCAPE")
  W.frames(4)
  eq(menuEvents()[n + 3], "menu_closed", "ViceMenu is shut by now, so the mod's shutting is said")
end)

test("the mod loaded again, or stopped by an error, with its menu up: Vice Shift is told the menu is shut", function()
  world()
  W.menu()
  eq(table.concat(menuEvents(), " "), "menu_opened")
  fake.reload()
  W.frames(2)
  eq(table.concat(menuEvents(), " "), "menu_opened menu_closed", "a reload")
  eq(#fake.draws, 0)
  -- without its unload (the mod's state was thrown away): said as it loads
  fake.emitted = {}
  fake.kept.menu = "true"
  fake.unloadFns = {}
  fake.reload()
  W.frames(2)
  eq(table.concat(menuEvents(), " "), "menu_closed", "said at loading")
  -- an error with the menu up: the mod stops, and says the menu is shut as it does
  fake.emitted = {}
  W.menu()
  W.pick("Time attack")
  W.pick("Wetlands Circuit")
  fake.natives["PLAYER::PLAYER_PED_ID"] = function() error("the game said no") end
  W.pick("Start")
  W.frames(3)
  ok(W.noted("stopped after an error"), "the mod stopped")
  eq(table.concat(menuEvents(), " "), "menu_opened menu_closed", "an error")
  eq(#fake.draws, 0)
end)

test("a ViceHook whose windows read the pad their own way: a page changes once the button is let go", function()
  world()
  -- the window reads the pad the mod's mask can't reach
  local vhm = fake.mod_vh
  local window, pad = vhm.ui.window, vhm.pad
  vhm.ui.window = function(...)
    local masked = vhm.pad
    vhm.pad = pad
    local r = table.pack(pcall(window, ...))
    vhm.pad = masked
    if not r[1] then error(r[2], 0) end
    return r[2]
  end
  W.menu()
  local said = 0
  for _, l in ipairs(fake.logs) do
    if l:find("don't read the pad through vh.pad", 1, true) then said = said + 1 end
  end
  eq(said, 1, "the mod says so, once")
  W.pick("Time attack")
  W.pick("Wetlands Circuit")
  fake.pad_state = {b = true}
  W.frames(10)
  ok(W.shows("Direction: as recorded"), "still on the stage's page while Circle is down")
  fake.pad_state = {}
  W.frames(3)
  ok(W.shows("Animal Crackers: Big Pine") and not W.shows("Direction"), "one page back when it is let go")
  W.thumb("b", 14)
  ok(W.shows("Championship"), "and one more with the next press")
  cursorTo("Settings")
  W.thumb("a", 14)
  ok(W.shows("Display: Clock and notes"), "Cross: one row")
end)
