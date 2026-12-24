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
-- checkpoints. The side tracks that leave the main line and join it again are read (a stage may start on one) but
-- nothing is said about them in the notes.
local RETURN = (...) == "--return"
if not package.path:find("mod/?.lua;", 1, true) then package.path = "mod/?.lua;" .. package.path end
local stage = require("stage")

local sqrt, floor = math.sqrt, math.floor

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
                     hash = hash, X = {}, Y = {}, Z = {}, W = {}, others = {}, checks = {}}
      order[#order + 1] = rid
    else
      local id, part, x, y, z, w = l:match("^(%S+)\t(%S+)\t%d+\t(%S+)\t(%S+)\t(%S+)\t?(%S*)")
      local t = id and tracks[id]
      if t and part == "check" then
        t.checks[#t.checks + 1] = {x = tonumber(x), y = tonumber(y)}
      elseif t then
        local r = t
        if part ~= "line" then
          r = t.others[part]
          if not r then r = {X = {}, Y = {}} t.others[part] = r t.others[#t.others + 1] = r end
        end
        local n = #r.X + 1
        r.X[n], r.Y[n] = tonumber(x), tonumber(y)
        if r == t then t.Z[n], t.W[n] = tonumber(z), tonumber(w) end
      end
    end
  end
  if f then f:close() end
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
  source[#source + 1] = "NOT YET DRIVEN IN THE GAME WITH VICERALLY. The notes are a draft read off the line."
  local text, info = stage.compose({
    id = id, name = t.name, X = X, Y = Y, Z = Z, width = width,
    source = source,
    checks = function(st) return checksOn(st, t.checks) end,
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
