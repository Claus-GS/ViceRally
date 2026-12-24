-- The sums of a rally: rivals' times, classifications, points, the forecast, and how a time is written.
local W = dofile("tests/support/world.lua")
local rally = W.rally

test("the rivals' times come out the same for the same seed, and differ by stage and by rally", function()
  local a = rally.stage_times(1234, 1, 90, rally.LEVELS[2], 1)
  local b = rally.stage_times(1234, 1, 90, rally.LEVELS[2], 1)
  local c = rally.stage_times(1234, 2, 90, rally.LEVELS[2], 1)
  local d = rally.stage_times(99, 1, 90, rally.LEVELS[2], 1)
  eq(#a, #rally.DRIVERS)
  local sameC, sameD = true, true
  for i = 1, #a do
    eq(a[i], b[i], "driver " .. i)
    eq(math.type(a[i]), "integer", "whole milliseconds")
    if a[i] ~= c[i] then sameC = false end
    if a[i] ~= d[i] then sameD = false end
  end
  ok(not sameC, "another stage") ok(not sameD, "another rally")
end)

test("the field is around the reference: quicker at World, slower at Clubman and in bad weather", function()
  local function best(level, slow)
    local sum, n = 0, 0
    for seed = 1, 200 do
      local t = rally.stage_times(seed, 1, 100, rally.LEVELS[level], slow)
      local m = math.huge
      for _, v in ipairs(t) do if v < m then m = v end end
      sum, n = sum + m, n + 1
    end
    return sum / n / 1000
  end
  local club, nat, world, wet = best(1, 1), best(2, 1), best(3, 1), best(2, 1.08)
  ok(world < nat and nat < club, ("%.1f < %.1f < %.1f"):format(world, nat, club))
  ok(nat > 99 and nat < 104, "National's winner is about the reference: " .. nat)
  ok(world > 93 and world < 98, "World's is under it: " .. world)
  ok(wet > nat * 1.05, "rain slows them: " .. wet)
  -- the quick ones are quicker on the whole
  local first, last = 0, 0
  for seed = 1, 200 do
    local t = rally.stage_times(seed, 1, 100, rally.LEVELS[2], 1)
    first, last = first + t[1], last + t[#t]
  end
  ok(first < last * 0.93, "the first name against the last")
end)

test("a classification is by time, with places and gaps; a tie goes to you", function()
  local rows = rally.stage_table({61000, 59000, 60000}, 60000)
  eq(rows[1].time, 59000) eq(rows[1].pos, 1) eq(rows[1].gap, 0)
  ok(rows[2].you, "you before the rival with the same time")
  eq(rows[2].gap, 1000) eq(rows[4].pos, 4)
  local function field(first, second)
    local t = {first, second}
    for d = 3, #rally.DRIVERS do t[d] = 70000 end
    return t
  end
  local overall = rally.overall({{times = field(50000, 52000), yours = 51000},
                                 {times = field(50000, 47000), yours = 49500}})
  eq(overall[1].time, 99000) eq(overall[2].time, 100000) ok(overall[3].you) eq(overall[3].time, 100500)
end)

test("a stage that was not finished counts as the fastest time and ten minutes", function()
  eq(rally.retired_time({61000, 59000, 60000}), 659000)
end)

test("points: 25 down to 1 for the rally, 5 down to 1 for the last stage", function()
  local n = #rally.DRIVERS
  local function stage(yours)
    local t = {}
    for d = 1, n do t[d] = 60000 + d * 1000 end
    return {times = t, yours = yours}
  end
  -- you win the rally by a lot, and are third on the last stage
  local got, final, power = rally.points({stage(50000), stage(62500)})
  ok(final[1].you, "first")
  eq(got.you, 25 + 3)
  eq(got[1], 18 + 5, "the best rival: second, and the power stage")
  eq(got[2], 15 + 4)
  eq(got[10], 0, "eleventh: nothing")
  ok(power[3].you)
  -- one stage: no power stage
  got = rally.points({stage(50000)})
  eq(got.you, 25)
  local rows = rally.table({you = 28, [1] = 23, [2] = 28})
  ok(rows[1].you, "level on points: you first")
  eq(rows[2].name, rally.DRIVERS[2].name) eq(rows[3].points, 23)
end)

test("the forecast names real weather, stays the same for the same rally, and changes between rallies", function()
  local a, b = rally.forecast(5, 8), rally.forecast(5, 8)
  local seen = {}
  for i = 1, 8 do
    eq(a[i], b[i])
    ok(rally.WEATHER_BY_ID[a[i]] and rally.WEATHER_BY_ID[a[i]].game, "a type the game has: " .. tostring(a[i]))
  end
  for seed = 1, 300 do for _, id in ipairs(rally.forecast(seed, 6)) do seen[id] = (seen[id] or 0) + 1 end end
  ok(seen.sunny and seen.rain and seen.fog and seen.thunder, "dry and wet both come up")
  ok(seen.sunny + seen.clear > seen.rain + seen.thunder, "mostly dry")
end)

test("every weather type is one of the game's, by the name its files use", function()
  local want = {sunny = "sunny", clear = "am_clear", highpressure = "highpressure", mixed = "am_mixed", fog = "fog",
    heavyfog = "am_fog", rain = "am_heavyrain", thunder = "am_thunder_storm", lightning = "am_thunder_lightning_au",
    tropical = "am_tropical_storm", hurricane = "hurricane"}
  local n = 0
  for _, w in ipairs(rally.WEATHER) do
    if w.id ~= "keep" then eq(w.game, want[w.id], w.id) n = n + 1 end
  end
  eq(n, 11)
end)

test("a time is written as a clock, a gap with its sign", function()
  eq(rally.clock(83456), "1:23.456")
  eq(rally.clock(83456, 1), "1:23.4")
  eq(rally.clock(83456, 2), "1:23.45")
  eq(rally.clock(5005), "0:05.005")
  eq(rally.clock(3723400, 1), "62:03.4")
  eq(rally.gap(1234), "+1.234")
  eq(rally.gap(-210), "-0.210")
  eq(rally.gap(1234, 1), "+1.2")
  eq(rally.gap(0, 1), "+0.0")
  eq(rally.gap(61234, 1), "+1:01.2")
end)
