-- ViceRally: the sums of the performance check (main.lua does the measuring).
--
-- The check runs in a stage, in turns: in one the mod works as ever, in the next it does nothing at all (nothing
-- read from the game, nothing drawn, no dot on the minimap), and so on over the same drive. A turn is M.SETTLE
-- seconds that are not counted (the display coming back, the minimap's dots) and M.TURN seconds that are: the
-- frames the game drew in them, by the game's own count, over the time they took. What comes out is the frame
-- rate and the time of a frame with the mod working and with it doing nothing, the difference, and how much the
-- turns of one kind differ among themselves: a difference smaller than that is the road's, not the mod's.
local M = {}

local sqrt, abs, floor = math.sqrt, math.abs, math.floor

M.TURN = 5.0     -- seconds of a turn that are measured
M.SETTLE = 0.5   -- seconds at the start of a turn that are not
M.GAP = 0.4      -- seconds: a frame longer than this is the game standing still (a pause): the turn is run again
M.SPOILED = 6    -- turns that may be run again before the check gives up
M.LENGTHS = {6, 12, 24}  -- turns of each kind: about one, two and four minutes

-- Whether the mod works in turn k: on, off, off, on, and round again. A drive that gets heavier or lighter as it
-- goes then weighs on both kinds the same.
function M.on(k)
  local r = (k - 1) % 4
  return r == 0 or r == 3
end

-- How long a check of `turns` turns of each kind takes, in seconds.
function M.seconds(turns) return 2 * turns * (M.TURN + M.SETTLE) end

function M.minutes(turns)
  local m = floor(M.seconds(turns) / 60 + 0.5)
  return m <= 1 and "about a minute" or ("about %d minutes"):format(m)
end

-- A check of `turns` turns of each kind. k: the turn that is on.
function M.new(turns)
  return {turns = turns, k = 1, on = {}, off = {}, own = {}, own_most = 0}
end

-- Turn m.k is over: `frames` frames in `secs` seconds by the exact clock and `tsecs` by ViceHook's (which moves in
-- steps of 16 ms, and is what is gone by where the two disagree); worst: its longest frame in seconds, or nil.
function M.add(m, frames, secs, tsecs, worst)
  local list = M.on(m.k) and m.on or m.off
  list[#list + 1] = {frames = frames, secs = secs, tsecs = tsecs, worst = worst}
  m.k = m.k + 1
end

-- ViceHook's own meter at the end of a turn with the mod working: its time in a frame, on average and at most (ms).
function M.meter(m, avg, most)
  m.own[#m.own + 1] = avg
  if type(most) == "number" and most > m.own_most then m.own_most = most end
end

function M.done(m) return m.k > 2 * m.turns end

local function kind(list, key)
  local frames, secs, worst = 0, 0.0, nil
  local fps, ms = {}, {}
  for i = 1, #list do
    local b = list[i]
    local t = b[key]
    frames, secs = frames + b.frames, secs + t
    fps[i] = b.frames / t
    ms[i] = t * 1000 / b.frames
    if b.worst and (not worst or b.worst > worst) then worst = b.worst end
  end
  local n = #list
  local mean = 0.0
  for i = 1, n do mean = mean + ms[i] end
  mean = mean / n
  local var = 0.0
  for i = 1, n do var = var + (ms[i] - mean) * (ms[i] - mean) end
  var = n > 1 and var / (n - 1) or 0.0
  return {n = n, fps = frames / secs, ms = secs * 1000 / frames, var = var, each = fps, frames = frames, secs = secs,
          worst = worst and worst * 1000 or nil}
end

-- What the check found, or nil and why not: it takes two turns of each kind that were measured.
--   fps_on, fps_off, ms_on, ms_off: frames a second and the time of a frame, mod working and mod doing nothing
--   diff_ms, diff_fps: on less off (a slower frame with the mod working is a diff_ms above 0)
--   noise_ms: how far apart two such means lie by the drive alone (the standard error of their difference)
--   told: whether the difference is more than twice that, so more than the drive's own ups and downs
--   on, off: each turn's frames a second, in the order they were driven
--   own_ms, own_most: ViceHook's meter for the mod itself, the mean of the turns' averages and the most
--   worst_on, worst_off: the longest frame in ms; clock: "exact" or "ticks"; turns: asked for; secs: measured
function M.result(m)
  if #m.on < 2 or #m.off < 2 then return nil, "it takes two turns each way to compare" end
  local sum, tsum = 0.0, 0.0
  for _, list in ipairs({m.on, m.off}) do
    for i = 1, #list do
      if list[i].frames <= 0 or list[i].tsecs <= 0 then return nil, "a turn had no frames in it" end
      sum, tsum = sum + (list[i].secs or 0), tsum + list[i].tsecs
    end
  end
  -- the exact clock is gone by where it keeps time with ViceHook's over the whole check
  local key = "secs"
  if sum <= 0 or abs(sum - tsum) > 0.03 * tsum + 0.05 then key = "tsecs" end
  local on, off = kind(m.on, key), kind(m.off, key)
  local r = {
    fps_on = on.fps, fps_off = off.fps, ms_on = on.ms, ms_off = off.ms,
    diff_ms = on.ms - off.ms, diff_fps = on.fps - off.fps,
    noise_ms = sqrt(on.var / on.n + off.var / off.n),
    on = on.each, off = off.each, worst_on = on.worst, worst_off = off.worst,
    clock = key == "secs" and "exact" or "ticks", turns = m.turns, secs = on.secs + off.secs,
    frames = on.frames + off.frames,
  }
  r.told = abs(r.diff_ms) > 2 * r.noise_ms and abs(r.diff_ms) >= 0.005
  if #m.own > 0 then
    local s = 0.0
    for i = 1, #m.own do s = s + m.own[i] end
    r.own_ms, r.own_most = s / #m.own, m.own_most
  end
  return r
end

-- The finding in a sentence.
function M.verdict(r)
  if not r.told then
    return "No difference that can be told from the drive's own ups and downs"
  elseif r.diff_ms > 0 then
    return ("With ViceRally working a frame took %.2f ms longer"):format(r.diff_ms)
  end
  return "The turns with ViceRally working were the quicker ones: the road differed"
end

-- The big line of the plate: "ON 51.3 FPS   OFF 51.4 FPS".
function M.headline(r) return ("ON %.1f FPS   OFF %.1f FPS"):format(r.fps_on, r.fps_off) end

-- The finding as rows {left, right} for the card beside the page (short: the card is narrow).
function M.rows(r)
  local rows = {
    {"Working", ("%.1f fps  %.2f ms"):format(r.fps_on, r.ms_on)},
    {"Doing nothing", ("%.1f fps  %.2f ms"):format(r.fps_off, r.ms_off)},
    {"Difference", ("%+.2f ms  %+.1f fps"):format(r.diff_ms, r.diff_fps)},
    {"Turn to turn", ("+/- %.2f ms"):format(2 * r.noise_ms)},
  }
  if r.own_ms then
    rows[#rows + 1] = {"Mod's own work", ("%.3f ms a frame"):format(r.own_ms)}
    if r.own_most then rows[#rows + 1] = {"   at most", ("%.3f ms"):format(r.own_most)} end
  end
  if r.worst_on and r.worst_off then
    rows[#rows + 1] = {"Longest frame", ("%.0f / %.0f ms"):format(r.worst_on, r.worst_off)}
  end
  return rows
end

-- Whether a table is a finding as M.result gives it (the store is the player's to edit).
function M.valid(r)
  if type(r) ~= "table" or type(r.on) ~= "table" or type(r.off) ~= "table" then return false end
  for _, k in ipairs({"fps_on", "fps_off", "ms_on", "ms_off", "diff_ms", "diff_fps", "noise_ms"}) do
    if type(r[k]) ~= "number" or r[k] ~= r[k] then return false end
  end
  for _, list in ipairs({r.on, r.off}) do
    for i = 1, #list do
      if type(list[i]) ~= "number" then return false end
    end
  end
  return true
end

return M
