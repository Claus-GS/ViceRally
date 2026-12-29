-- Writes the stages that come with the mod (mod/stage-<id>.lua) from lines taken from the game.
--
--   lua5.4 tools/make-premade.lua          from the repository's root
--
-- (Loaded with the argument "--return" it writes nothing and gives the files' texts by stage id: the tests and
-- the build use that to see that mod/ holds what this makes.)
--
-- The lines are in tools/premade/tracks.tsv: the eight Animal Crackers races, from the game's own track files
-- (its head and NOTICE.md say how they were read). Nothing here is made up: a stage's line is the middle of the
-- race's track as the game's file has it, point for point, its width is the track's own, and its notes are read
-- off the line by the same reader the recorder uses. The game's files give no time for a track, so the reference
-- time is the mod's own estimate, as for a stage you record. The dots on the minimap are the race's own
-- checkpoints.
--
-- Three kinds of call are added to the notes from what the track file alone knows (a recorded line has none of it):
--   * "junction, keep left/right" where another way of the same track leaves the stage's way and goes further from
--     it than a car may be (half the stage's width and 3 m), on the side away from that other way;
--   * "narrows" where the track's own width falls to NARROW m or less from at least 1.67 times that;
--   * "bad camber" on a corner of 4 or slower whose inner edge is higher than its outer one by CAMBER of the width
--     for 10 m or more. Only the files that give their edges heights of their own can say that: four of the eight.
-- No arrow board and nothing else is put beside the road.
local RETURN = (...) == "--return"
if not package.path:find("mod/?.lua;", 1, true) then package.path = "mod/?.lua;" .. package.path end
local stage = require("rally_stage")

local sqrt, floor, abs = math.sqrt, math.floor, math.abs

local NARROW = 6.5     -- metres: a track this narrow, after one at least 1 / NARROW_BY times as wide, "narrows"
local NARROW_BY = 0.6
local CAMBER = 0.10    -- the fall from a corner's inner edge to its outer one, as a part of the width: "bad camber"
local FORK_BEFORE = 15 -- metres before a fork that its call stands

-- laps: how many laps of a lap race make the stage. why: what the number rests on.
local LAPS = {
  ["ac-wetlands-circuit"] = {2, "2 laps, as the race is listed (IGN's race list): the game's text only says Multi-Lap Race."},
}

-- ---- the lines
local order, tracks = {}, {}
do
  local f = io.open("tools/premade/tracks.tsv", "rb")
  for l in (f and f:lines() or function() end) do
    local rid, kind, metres, rest = l:match("^race\t(%S+)\t(%S+)\t(%S+)\t(.+)$")
    if rid then
      local name, group, layout, hash = rest:match("^(.-) | (.-) | (.-) | (%x+)%s*$")
      tracks[rid] = {id = rid, kind = kind, metres = tonumber(metres), name = name, group = group, layout = layout,
                     hash = hash, X = {}, Y = {}, Z = {}, W = {}, ZL = {}, ZR = {}, others = {}, checks = {}}
      order[#order + 1] = rid
    else
      local c = {}
      for v in l:gmatch("[^\t]+") do c[#c + 1] = v end
      local id, part = c[1], c[2]
      local t = id and tracks[id]
      if t and part == "check" then
        t.checks[#t.checks + 1] = {x = tonumber(c[4]), y = tonumber(c[5])}
      elseif t and part then
        local r = t
        if part ~= "line" then
          r = t.others[part]
          if not r then r = {X = {}, Y = {}} t.others[part] = r t.others[#t.others + 1] = r end
        end
        local n = #r.X + 1
        r.X[n], r.Y[n] = tonumber(c[4]), tonumber(c[5])
        if r == t then
          t.Z[n], t.W[n] = tonumber(c[6]), tonumber(c[7])
          -- the heights of the left and the right edge, where the file's row has them
          t.ZL[n], t.ZR[n] = tonumber(c[10]) or t.Z[n], tonumber(c[13]) or t.Z[n]
          if abs(t.ZL[n] - t.ZR[n]) > 0.01 then t.tilted = (t.tilted or 0) + 1 end
        end
      end
    end
  end
  if f then f:close() end
  -- (a file that gives its edges heights of their own does so nearly everywhere; one that does not, nowhere)
  for _, t in pairs(tracks) do t.edges = (t.tilted or 0) > #t.X / 10 end
end

-- `laps` laps of a lap as one line, and 40 m more (the run-off behind the finish line).
local function lapsLine(r, laps)
  local X, Y, Z = {}, {}, {}
  local function push(x, y, z) local n = #X + 1 X[n], Y[n], Z[n] = x, y, z end
  for _ = 1, laps do
    for i = 1, #r.X do push(r.X[i], r.Y[i], r.Z[i]) end
  end
  local left, i = stage.RUNOFF, 1
  push(r.X[1], r.Y[1], r.Z[1])
  while left > 0 do
    local dx, dy = r.X[i + 1] - r.X[i], r.Y[i + 1] - r.Y[i]
    local d = sqrt(dx * dx + dy * dy)
    if d >= left then
      local f = left / d
      push(r.X[i] + dx * f, r.Y[i] + dy * f, r.Z[i] + (r.Z[i + 1] - r.Z[i]) * f)
      break
    end
    push(r.X[i + 1], r.Y[i + 1], r.Z[i + 1])
    left, i = left - d, i + 1
  end
  return X, Y, Z
end

-- The width that covers nine tenths of the track, and its least and most.
local function widthOf(W)
  local s = {}
  for i = 1, #W do s[i] = W[i] end
  table.sort(s)
  local w = s[floor(0.9 * (#s - 1)) + 1]
  if w < stage.WIDTH then w = stage.WIDTH elseif w > 40 then w = 40 end
  return floor(w + 0.5), s[1], s[#s]
end

-- ---- how far a point is from the stage's line
-- How far (px, py) is from the piece of line i, and where on it.
local function toPiece(st, i, px, py)
  local ax, ay = st.X[i], st.Y[i]
  local dx, dy = st.X[i + 1] - ax, st.Y[i + 1] - ay
  local len2 = dx * dx + dy * dy
  local t = len2 > 0 and ((px - ax) * dx + (py - ay) * dy) / len2 or 0
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  local ex, ey = px - (ax + dx * t), py - (ay + dy * t)
  return sqrt(ex * ex + ey * ey), t
end

local function offLine(st, px, py)
  local best = math.huge
  for i = 1, st.n - 1 do
    local d = toPiece(st, i, px, py)
    if d < best then best = d end
  end
  return best
end

-- ---- checkpoints
-- Where the race's checkpoints are on a prepared stage's way: metres from the start, each time the way passes one
-- (within 4 m), between 30 m after the start and 30 m before the finish.
local function checksOn(st, checks)
  local out = {}
  for _, c in ipairs(checks) do
    local run
    local function close()
      if run and run.s > 30 and run.s < st.finish - 30 then out[#out + 1] = run.s end
      run = nil
    end
    for i = 1, st.n - 1 do
      local d, t = toPiece(st, i, c.x, c.y)
      if d <= 4 then
        if run and st.S[i] - run.last > 50 then close() end
        local s = st.S[i] + t * (st.S[i + 1] - st.S[i])
        if not run or d < run.d then run = {s = s, d = d, last = st.S[i]} else run.last = st.S[i] end
      end
    end
    close()
  end
  table.sort(out)
  local kept = {}
  for _, s in ipairs(out) do
    if not kept[#kept] or s - kept[#kept] > 20 then kept[#kept + 1] = s end
  end
  return kept
end

-- ---- the calls only the track file can give
-- Every time a prepared stage's way passes within `tol` m of (px, py): {s = metres from the start, i = the piece}.
local function passes(st, px, py, tol)
  local out, run = {}, nil
  local function close()
    if run then out[#out + 1] = run end
    run = nil
  end
  for i = 1, st.n - 1 do
    local d, t = toPiece(st, i, px, py)
    if d <= tol then
      if run and st.S[i] - run.last > 50 then close() end
      local s = st.S[i] + t * (st.S[i + 1] - st.S[i])
      if not run or d < run.d then run = {s = s, d = d, i = i, last = st.S[i]} else run.last = st.S[i] end
    end
  end
  close()
  return out
end

-- The track's own point (its index in t.X) at each point of a prepared stage's way. The way follows the track's
-- points in their order or against it, so the search goes on from the last one found.
local function trackPoints(st, t)
  local n, at, out = #t.X, nil, {}
  local function d2(k, x, y) local dx, dy = t.X[k] - x, t.Y[k] - y return dx * dx + dy * dy end
  for i = 1, st.n do
    local x, y = st.X[i], st.Y[i]
    local best, bd
    if at then
      for o = -30, 30 do
        local k = (at + o - 1) % n + 1
        local d = d2(k, x, y)
        if not bd or d < bd then best, bd = k, d end
      end
    end
    if not bd or bd > 36 then
      for k = 1, n do
        local d = d2(k, x, y)
        if not bd or d < bd then best, bd = k, d end
      end
    end
    out[i], at = best, best
  end
  return out
end

-- A drafted note's corner: "L" or "R", its number (0 a hairpin, 1 a square, the slower one where it tightens).
local function cornerOf(nt)
  local dir, grade, after
  for _, w in ipairs(nt) do
    if w == "left" or w == "right" then dir = w == "left" and "L" or "R"
    elseif w == "hairpin" then grade = 0
    elseif w == "square" then grade = 1
    elseif type(w) == "number" then
      if grade == nil or (after == "tightens" and w < grade) then grade = w end
    end
    after = w
  end
  return dir, grade
end

-- The notes of a stage with the track file's own calls added. t: the track, width: the stage's.
local function withTrackCalls(list, st, reverse, t, width)
  local first, last = 30, st.finish - 30
  local added = {}

  -- junctions: where another way of the track leaves this way ahead of the car, and goes off the route
  for _, o in ipairs(t.others) do
    local far = 0
    for k = 1, #o.X do
      local d = offLine(st, o.X[k], o.Y[k])
      if d > far then far = d end
    end
    if far >= width / 2 + 3 then
      for _, e in ipairs({1, #o.X}) do
        local q = e == 1 and math.min(5, #o.X) or math.max(1, #o.X - 4)
        local ox, oy = o.X[q] - o.X[e], o.Y[q] - o.Y[e]
        for _, p in ipairs(passes(st, o.X[e], o.Y[e], 3)) do
          local sx, sy = st.X[p.i + 1] - st.X[p.i], st.Y[p.i + 1] - st.Y[p.i]
          local d = p.s - FORK_BEFORE
          if sx * ox + sy * oy > 0 and d >= first and p.s <= last then  -- (it leaves ahead: a fork, not a way in)
            added[#added + 1] = {d = floor(d + 0.5), "junction", sx * oy - sy * ox > 0 and "keepright" or "keepleft"}
          end
        end
      end
    end
  end

  -- the track's own width and edges along this way
  local K = trackPoints(st, t)
  local corners = {}
  for _, nt in ipairs(list) do
    local dir, grade = cornerOf(nt)
    if dir then corners[#corners + 1] = {nt = nt, dir = dir, grade = grade or 4, a = nt.d - 10, b = nt.d + (nt.len or 0)} end
  end
  local function cornerAt(s, reach)
    for _, c in ipairs(corners) do
      if s >= c.a and s <= c.b + (reach or 0) then return c end
    end
  end

  -- narrows
  local lastCall = -math.huge
  local i = 2
  while i <= st.n do
    local s, w = st.S[i], t.W[K[i]]
    local narrow = false
    if w <= NARROW and s - lastCall > 100 then
      local before = {}
      local k = i - 1
      while k >= 1 and s - st.S[k] <= 100 do
        before[#before + 1] = t.W[K[k]]
        k = k - 1
      end
      table.sort(before)
      narrow = #before >= 4 and w <= NARROW_BY * before[#before // 2 + 1]
    end
    if narrow then
      local j = i
      while j < st.n and t.W[K[j + 1]] <= NARROW * 1.15 do j = j + 1 end
      if st.S[j] - s >= 10 and s >= first and s <= last then
        lastCall = s
        local c = cornerAt(s)
        if c then c.nt[#c.nt + 1] = "narrows" else added[#added + 1] = {d = floor(s + 0.5), "narrows"} end
      end
      i = j + 1
    else
      i = i + 1
    end
  end

  -- bad camber: a corner whose track falls away to the outside
  if t.edges then
    for _, c in ipairs(corners) do
      if c.grade <= 4 then
        local run, most = 0.0, 0.0
        for k = 2, st.n do
          local s = st.S[k]
          if s > c.b + 10 then break end
          if s >= c.a then
            local p = K[k]
            local zl, zr, zm, w = t.ZL[p], t.ZR[p], t.Z[p], t.W[p]
            if reverse then zl, zr = zr, zl end
            local zin, zout = zl, zr
            if c.dir == "R" then zin, zout = zr, zl end
            if w > 0 and (zin - zout) / w >= CAMBER and zin >= zm - 0.05 and zm >= zout - 0.05 then
              run = run + (s - st.S[k - 1])
              if run > most then most = run end
            else
              run = 0.0
            end
          end
        end
        if most >= 10 then c.nt[#c.nt + 1] = "badcamber" end
      end
    end
  end

  for _, nt in ipairs(added) do list[#list + 1] = nt end
  table.sort(list, function(p, q) return p.d < q.d end)
  return list
end

-- ---- the files
local made, texts = {}, {}
for _, id in ipairs(order) do
  local t = tracks[id]
  local laps = LAPS[id] and LAPS[id][1] or 1
  local X, Y, Z = t.X, t.Y, t.Z
  if laps > 1 then X, Y, Z = lapsLine(t, laps) end
  local width, least, most = widthOf(t.W)
  local way
  if t.kind == "lap" then
    way = {
      (laps > 1 and laps .. " laps" or "One lap") .. " from the race's pole position round to it again. The race's own finish line",
      ("is %d m before it on the lap."):format(floor(t.metres + 0.5)),
    }
    if LAPS[id] then way[#way + 1] = LAPS[id][2] end
  elseif t.metres >= stage.RUNOFF - 0.5 then
    way = {
      "From the race's pole position to its finish line. The track goes on behind the line: 40 m of it are",
      "in the file for braking.",
    }
  else
    way = {
      "From the race's pole position towards its finish line. The game's file ends " ..
        (t.metres < 1 and "at the line" or ("%d m behind the line"):format(floor(t.metres + 0.5))) .. ", and a stage",
      ("keeps its last 40 m for braking: the timing stops %d m before the race's own line."):format(
        floor(stage.RUNOFF - t.metres + 0.5)),
    }
  end
  local source = {
    "Comes with the mod. The line is the middle of the track that GTA VI's own race " .. t.name,
    "(Animal Crackers, " .. t.group .. ") is run on: the game's track file " .. t.layout .. "_trackdata",
    "(" .. t.hash .. " in story000.rpf, build 1.0.2.1), read with vicerpf (github.com/0x000NULL/vicerpf).",
    "The race's name for this track is the game's own: its race script and its text table give it.",
  }
  for _, l in ipairs(way) do source[#source + 1] = l end
  source[#source + 1] = ("The width is the track's own: %d m covers nine tenths of it (it is %s to %s m wide)."):format(
    width, ("%.0f"):format(least), ("%.0f"):format(most))
  source[#source + 1] = "The reference time is ViceRally's estimate from the line's corners. The game's files give no time."
  source[#source + 1] = "The notes are read off the line and the track file: the corners, crests, jumps and dips from the"
  source[#source + 1] = "line, the junctions, where it narrows" .. (t.edges and " and the bad camber" or "") ..
    " from the track's other ways, its width" .. (t.edges and " and its edges" or "") .. "."
  if not t.edges then
    source[#source + 1] = "This track's file gives its edges no heights of their own, so no camber can be read from it."
  end
  source[#source + 1] = "What no file can show is not in them: water, mud, rocks, logs, what can be cut. Add it by hand."
  source[#source + 1] = "THESE NOTES HAVE NOT YET BEEN CHECKED BY A DRIVE IN THE GAME."
  local text, info = stage.compose({
    id = id, name = t.name, X = X, Y = Y, Z = Z, width = width,
    source = source,
    checks = function(st) return checksOn(st, t.checks) end,
    more = function(list, st, reverse) return withTrackCalls(list, st, reverse, t, width) end,
  })
  assert(text, info)
  texts[id] = text
  if not RETURN then
    local f = assert(io.open("mod/stage-" .. id .. ".lua", "wb"))
    f:write(text)
    f:close()
  end
  made[#made + 1] = ("%-17s %-4s %5d m  %2d m wide  %3d notes  %2d checkpoints  reference %s"):format(
    t.name, info.loop and "lap" or "run", floor(info.length + 0.5), width, info.notes, info.checks or 0,
    ("%d:%04.1f"):format(floor(info.reference / 60), info.reference % 60))
end
if RETURN then return texts end
for _, l in ipairs(made) do print(l) end
if #made == 0 then print("no stage comes with the mod: tools/premade/tracks.tsv is missing or empty") end
