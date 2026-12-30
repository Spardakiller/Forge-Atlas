-- Forge Atlas - gathering routes (#21): where to pick herbs or mine to raise your skill, and the way round.
--   The zones: every zone where something you can gather now still raises your skill, best first, for your
--   level and side. Numbered on the continent map and listed in the panel on the map.
--   The loop: the spots known in a zone joined into a short round trip. Start it and the arrow leads you from
--   stop to stop. It follows your skill: what no longer helps drops off, what you can newly gather joins in,
--   from the next stop on and never in the middle of a leg.
-- Where the spots come from: ForgeAtlas_Spots, a folder of its own beside this one (from ForeverDB.net, GPL-3.0; never
-- move its data in here), what you gather yourself (noted here, shared by your characters) and, if you have the
-- GatherMate2 addon, the spots it holds. Those are only read while you play: none are kept or shipped.
-- When something stops raising your skill: the original game's steps to start with (25, 50 and 100 points above
-- what it needs), corrected by what your own gathering shows.
local ADDON, ns = ...
local U = ns.U

local HERB, ORE = 182, 186
local ITEM = {                                         -- (for each one's own picture)
  ["Peacebloom"] = 2447, ["Silverleaf"] = 765, ["Earthroot"] = 2449, ["Mageroyal"] = 785, ["Briarthorn"] = 2450, ["Stranglekelp"] = 3820,
  ["Bruiseweed"] = 2453, ["Wild Steelbloom"] = 3355, ["Grave Moss"] = 3369, ["Kingsblood"] = 3356, ["Liferoot"] = 3357, ["Fadeleaf"] = 3818,
  ["Goldthorn"] = 3821, ["Khadgar's Whisker"] = 3358, ["Wintersbite"] = 3819, ["Firebloom"] = 4625, ["Purple Lotus"] = 8831, ["Arthas' Tears"] = 8836,
  ["Sungrass"] = 8838, ["Blindweed"] = 8839, ["Ghost Mushroom"] = 8845, ["Gromsblood"] = 8846, ["Golden Sansam"] = 13464, ["Dreamfoil"] = 13463,
  ["Mountain Silversage"] = 13465, ["Plaguebloom"] = 13466, ["Icecap"] = 13467, ["Black Lotus"] = 13468,
  ["Copper"] = 2770, ["Tin"] = 2771, ["Silver"] = 2775, ["Iron"] = 2772, ["Gold"] = 2776, ["Mithril"] = 3858, ["Truesilver"] = 7911, ["Dark Iron"] = 11370, ["Thorium"] = 10620,
}
local RARE = { ["Silver"] = true, ["Gold"] = true, ["Truesilver"] = true, ["Black Lotus"] = true }      -- they turn up now and then, in place of another
local KIND = {
  [HERB] = { line = HERB, name = "Herbalism", one = "herb", many = "herbs", gm = "Herb Gathering", key = "herbs", tex = "Interface\\Icons\\Spell_Nature_NatureTouchGrow" },
  [ORE] = { line = ORE, name = "Mining", one = "vein", many = "ores", gm = "Mining", key = "ores", tex = "Interface\\Icons\\Trade_Mining" },
}
local function skillOf(k) return k.line == HERB and ns.HERB_SKILL or ns.ORE_SKILL end
local function zonesOf(k) return k.line == HERB and ns.HERBS or ns.ORES end
function ns.GatherIcon(name)
  local id, get = ITEM[name], C_Item and C_Item.GetItemIconByID or GetItemIcon
  local ok, tex = pcall(get or error, id)
  return ok and tex or "Interface\\Icons\\INV_Misc_QuestionMark"
end
-- "Ooze Covered Mithril Deposit" is Mithril, "Wilted Peacebloom" is Peacebloom, and "Dark Iron Deposit" isn't Iron
local function known(k, text)
  local best
  for name in pairs(skillOf(k)) do if text:find(name, 1, true) and (not best or #name > #best) then best = name end end
  return best
end

---------------------------------------------------------------------------------------
-- What helps at your skill
---------------------------------------------------------------------------------------
-- your skill, and the most it can be until a trainer raises it
local function rank(k)
  local mine = ns.Skill(k.line)
  if not mine then return end
  if GetProfessions then
    local ok, a, b, c, d, e = pcall(GetProfessions)
    for _, i in pairs(ok and { a, b, c, d, e } or {}) do
      local fine, _, _, now, max, _, _, line = pcall(GetProfessionInfo, i)
      if fine and line == k.line and now and max and not ns.IsSecret(now) and not ns.IsSecret(max) and max > 0 then return mine, max, now end
    end
  end
  return mine
end
local DRY = 12                                         -- this many in a row without a point: it's stopped helping
local function stops(name, need)                       -- the skill at which it stops helping
  local l, at = ns.db.gatherLearn and ns.db.gatherLearn[name], need + 100
  if type(l) == "table" then
    if (l.dry or 0) >= DRY and l.at then return l.at end
    if l.up and l.up >= at then return l.up + 15 end
  end
  return at
end
-- how likely one is to raise your skill: 1 always, 0.75 often, 0.25 sometimes, 0 never; nothing if it's still too hard
local function chance(k, name, skill)
  local need = skillOf(k)[name]
  if not (need and skill) or skill < need then return end
  if skill >= stops(name, need) then return 0 end
  local d = skill - need
  return d < 25 and 1 or d < 50 and 0.75 or 0.25
end
ns.GatherChance = function(line, name, skill) return chance(KIND[line], name, skill) end
local function word(c) return not c and "too hard yet" or c >= 1 and "always raises your skill" or c >= 0.75 and "often raises your skill" or c > 0 and "sometimes raises your skill" or "no longer raises your skill" end
-- the ones a loop stops for: { [name] = how much it's worth }
local function wanted(k, skill)
  local out, sig = {}, {}
  for name in pairs(skillOf(k)) do
    local c = chance(k, name, skill)
    if c and (c > 0 or ns.db.gatherEvery) then out[name] = ns.db.gatherEvery and 1 or c; sig[#sig + 1] = name end
  end
  table.sort(sig)
  return out, table.concat(sig, "|"), sig
end

-- the professions this character gathers with, and the one the panel is on
local function mine()
  local out = {}
  for _, line in ipairs({ HERB, ORE }) do if ns.Skill(line) then out[#out + 1] = KIND[line] end end
  return out
end
local function current()
  local have = mine()
  for _, k in ipairs(have) do if k.key == ns.db.gatherKind then return k end end
  return have[1]
end

---------------------------------------------------------------------------------------
-- The spots: { x, y, name }, x and y 0 to 1 on the zone's map
---------------------------------------------------------------------------------------
local CAP = 300                                        -- of your own, for each zone and profession
local rev, cache, gmAt = 0, {}, 0
local function ownSpots(k, map, make)
  local db = ns.db.gatherSpots
  if type(db) ~= "table" then if not make then return end; db = {}; ns.db.gatherSpots = db end
  db[k.key] = db[k.key] or (make and {}) or nil
  local z = db[k.key]
  if z and not z[map] and make then z[map] = {} end
  return z and z[map]
end
local function gatherMate()
  local lib = LibStub
  if not lib then return end
  local ok, ace = pcall(lib, "AceAddon-3.0", true)
  if not (ok and ace) then return end
  local fine, gm = pcall(ace.GetAddon, ace, "GatherMate2", true)
  if fine and gm and gm.GetNodesForZone and gm.DecodeLoc and gm.GetNameForNode then return gm end
end
function ns.HasGatherMate() return gatherMate() ~= nil end
-- the built-in spots: an addon folder of its own (ForgeAtlas_Spots, with its own licence), loaded the first time a
-- route asks for one. Each zone's text is turned into spots once.
local pack
local read = {}
local function builtIn(map)
  if pack == nil then
    pack = false
    local load = C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
    if load then pcall(load, "ForgeAtlas_Spots") end
    if type(ForgeAtlasSpots) == "table" then pack = ForgeAtlasSpots end
  end
  if not (pack and pack[map]) then return end
  if not read[map] then
    local z = {}
    for name, text in pairs(pack[map]) do
      local list = {}
      for x, y in text:gmatch("(%w%w)(%w%w)") do list[#list + 1] = { tonumber(x, 36) / 1000, tonumber(y, 36) / 1000, name } end
      z[name] = list
    end
    read[map] = z
  end
  return read[map]
end
local function cell(x, y) return math.floor(x * 125) * 1000 + math.floor(y * 125) end      -- (0.8 of a hundredth of the map)
local function spots(k, map)
  local key = k.key .. map
  if cache[key] then return cache[key] end
  local out = {}
  for spot, name in pairs(ownSpots(k, map) or {}) do
    if skillOf(k)[name] then out[#out + 1] = { math.floor(spot / 10000) / 10000, spot % 10000 / 10000, name } end
  end
  local gm = gatherMate()
  if gm then
    pcall(function()
      for code, id in gm:GetNodesForZone(map, k.gm, true) do
        local x, y = gm:DecodeLoc(code)
        local text = gm:GetNameForNode(k.gm, id)
        local name = type(text) == "string" and known(k, text)
        if name and x and y and x > 0 and y > 0 and x < 1 and y < 1 then out[#out + 1] = { x, y, name } end
      end
    end)
  end
  -- the built-in ones: one that's already known from elsewhere counts once
  local all = builtIn(map)
  if all then
    local near = {}
    for _, p in ipairs(out) do
      local n = near[p[3]] or {}
      local c = cell(p[1], p[2])
      near[p[3]] = n
      for i = -1000, 1000, 1000 do n[c + i - 1], n[c + i], n[c + i + 1] = true, true, true end
    end
    for name, list in pairs(all) do
      if skillOf(k)[name] then
        local n = near[name]
        for _, p in ipairs(list) do if not (n and n[cell(p[1], p[2])]) then out[#out + 1] = p end end
      end
    end
  end
  cache[key] = out
  return out
end
local plans = {}
local function forget() rev = rev + 1; cache, plans = {}, {} end
ns.ForgetGatherCache = forget

-- a zone's map laid out in world yards: asked of the game once
local ground = {}
local function yards(map)
  local g = ground[map]
  if g then return g end
  local function at(x, y)
    local ok, cont, v = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x, y))
    local wx, wy = ns.XY(ok and v or nil)
    if wx and cont and not ns.IsSecret(cont) then return cont, wx, wy end
  end
  local c, x0, y0 = at(0, 0)
  local _, x1, y1 = at(1, 0)
  local _, x2, y2 = at(0, 1)
  if not (c and x1 and x2) then return end
  g = { cont = c, spot = function(x, y) return x0 + x * (x1 - x0) + y * (x2 - x0), y0 + x * (y1 - y0) + y * (y2 - y0) end }
  ground[map] = g
  return g
end

---------------------------------------------------------------------------------------
-- The best zones
---------------------------------------------------------------------------------------
function ns.GatherZones(line)
  local k = KIND[line]
  local skill = rank(k)
  if not skill then return {} end
  local level = UnitLevel and UnitLevel("player") or 60
  if ns.IsSecret(level) then level = 60 end
  local side = UnitFactionGroup and UnitFactionGroup("player")
  local other = side == "Alliance" and "Horde" or side == "Horde" and "Alliance"
  local want = wanted(k, skill)
  local cont, px, py = ns.WhereAmI()
  local here = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  local out, most = {}, 0
  for map, list in pairs(zonesOf(k)) do
    local lv, info = ns.LEVELS and ns.LEVELS[map], C_Map.GetMapInfo(map)
    if info and info.name and (not lv or lv[1] <= level + 3) and not (other and ns.FACTIONS and ns.FACTIONS[map] == other) then
      local z = { map = map, name = info.name, lo = lv and lv[1], hi = lv and lv[2], score = 0, names = {}, here = map == here, spots = 0, worth = 0 }
      for _, name in ipairs(list) do
        local w, need = want[name], skillOf(k)[name]
        if w then
          z.names[#z.names + 1] = name; z.score = z.score + w * (RARE[name] and 0.15 or 1)
        elseif need > skill and need <= skill + 15 and z.score > 0 then z.score = z.score + 0.2 end      -- it soon gets better still
      end
      if z.score > 0 then
        for _, s in ipairs(spots(k, map)) do if want[s[3]] then z.spots, z.worth = z.spots + 1, z.worth + want[s[3]] end end
        most = math.max(most, z.spots)
        local g = yards(map)
        if g and cont then
          if g.cont ~= cont then z.away = true
          else local x, y = g.spot(0.5, 0.5); z.yards = ((x - px) ^ 2 + (y - py) ^ 2) ^ 0.5 end
        end
        out[#out + 1] = z
      end
    end
  end
  for _, z in ipairs(out) do
    -- once many spots are known, how close together they are counts most (working out every zone's loop would be slow)
    if most > 20 then
      local g, near = yards(z.map), 0
      if g and z.spots > 5 then
        local x0, y0 = g.spot(0, 0); local x1, y1 = g.spot(1, 0); local x2, y2 = g.spot(0, 1)
        local size = ((x1 - x0) ^ 2 + (y1 - y0) ^ 2) ^ 0.5 * ((x2 - x0) ^ 2 + (y2 - y0) ^ 2) ^ 0.5
        near = z.worth / (0.7 * (z.spots * size) ^ 0.5) * 1000 / 5           -- worth for each thousand yards walked, near enough
      end
      z.score = z.score * (0.35 + math.min(1.3, near))
    end
    if z.away then z.score = z.score * 0.55 elseif z.yards then z.score = z.score * (1 - 0.3 * math.min(1, z.yards / 9000)) end
    if z.here then z.score = z.score * 1.15 end
  end
  table.sort(out, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.name < b.name end)
  return out
end

---------------------------------------------------------------------------------------
-- The loop round a zone
---------------------------------------------------------------------------------------
local NEAR, STOPS, LONG = 60, 30, 7000                 -- yards: spots this close are one stop; at most this many, and this far round
local RUN = 7                                          -- yards a second, on foot
local function far(a, b) return ((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2) ^ 0.5 end
local function by(a, b, d) local x, y = a.wx - b.wx, a.wy - b.wy; return x * x + y * y <= d * d end
local function around(t) local d = 0; for i = 1, #t do d = d + far(t[i], t[i % #t + 1]) end return d end
-- uncross it: turn a stretch round, or move one stop elsewhere, for as long as either makes it shorter
local function shorten(t)
  local n, better, turns = #t, true, 0
  if n < 4 then return end
  while better and turns < 40 do
    better, turns = false, turns + 1
    for i = 1, n - 1 do
      for j = i + 1, n do
        local a, b, c, d = t[(i - 2) % n + 1], t[i], t[j], t[j % n + 1]
        if a ~= c and far(a, c) + far(b, d) < far(a, b) + far(c, d) - 0.5 then
          local lo, hi = i, j
          while lo < hi do t[lo], t[hi] = t[hi], t[lo]; lo, hi = lo + 1, hi - 1 end
          better = true
        end
      end
    end
    for i = 1, n do
      local s = t[i]
      local a, b = t[(i - 2) % n + 1], t[i % n + 1]
      local gain, best, where = far(a, s) + far(s, b) - far(a, b), nil, nil
      for j = 1, n do
        local c, d = t[j], t[j % n + 1]
        if c ~= s and d ~= s then
          local cost = far(c, s) + far(s, d) - far(c, d)
          if cost < gain - 0.5 and (not best or cost < best) then best, where = cost, c end
        end
      end
      if where then
        table.remove(t, i)
        for j = 1, #t do if t[j] == where then table.insert(t, j + 1, s); break end end
        better = true
      end
    end
  end
end
local function loop(k, map, want)
  local g = yards(map)
  if not g then return end
  local all, total = {}, 0
  for _, s in ipairs(spots(k, map)) do
    if want[s[3]] then
      total = total + 1
      local wx, wy = g.spot(s[1], s[2])
      all[#all + 1] = { x = s[1], y = s[2], name = s[3], wx = wx, wy = wy, n = 0 }
    end
  end
  -- (always the same order, so the loop is too)
  table.sort(all, function(a, b) if a.x ~= b.x then return a.x < b.x end if a.y ~= b.y then return a.y < b.y end return a.name < b.name end)
  for i = 1, #all do for j = i + 1, #all do if by(all[i], all[j], NEAR) then all[i].n = all[i].n + 1; all[j].n = all[j].n + 1 end end end
  local order = {}
  for i, s in ipairs(all) do order[i] = s; s.i = i end
  table.sort(order, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.i < b.i end)
  local list = {}
  for _, s in ipairs(order) do
    if not s.taken then
      local stop = { x = s.x, y = s.y, wx = s.wx, wy = s.wy, worth = 0, count = 0, names = {} }
      local seen = {}
      for _, o in ipairs(all) do
        if not o.taken and by(s, o, NEAR) then
          o.taken = true
          stop.count, stop.worth = stop.count + 1, stop.worth + want[o.name]
          seen[o.name] = (seen[o.name] or 0) + 1
        end
      end
      for name in pairs(seen) do stop.names[#stop.names + 1] = name end
      -- the picture and name are the one most worth it there
      table.sort(stop.names, function(a, b) local x, y = seen[a] * want[a], seen[b] * want[b]; if x ~= y then return x > y end return a < b end)
      list[#list + 1] = stop
    end
  end
  -- a crowded zone: only the stops with the most to pick round them, or working it out would hold the game up
  if #list > 2 * STOPS then
    for i, s in ipairs(list) do
      s.i, s.near = i, s.worth
      for _, o in ipairs(list) do if o ~= s and by(s, o, 350) then s.near = s.near + o.worth * 0.5 end end
    end
    table.sort(list, function(a, b) if a.near ~= b.near then return a.near > b.near end return a.i < b.i end)
    for i = #list, 2 * STOPS + 1, -1 do list[i] = nil end
  end
  if #list < 3 then return { stops = list, spots = total, cont = g.cont, few = true, yards = 0 } end
  -- the nearest next each time, then uncrossed; then the stops that cost the longest way round for the least go
  local t, left = { table.remove(list, 1) }, list
  while #left > 0 do
    local best, bd
    for i, s in ipairs(left) do local d = far(t[#t], s); if not bd or d < bd then best, bd = i, d end end
    t[#t + 1] = table.remove(left, best)
  end
  shorten(t)
  local cut = 0
  while #t > 3 and (#t > STOPS or around(t) > LONG) do
    local worst, cost
    for i, s in ipairs(t) do
      local a, b = t[(i - 2) % #t + 1], t[i % #t + 1]
      local c = (far(a, s) + far(s, b) - far(a, b) + 25) / s.worth
      if not cost or c > cost then worst, cost = i, c end
    end
    table.remove(t, worst); cut = cut + 1
    if cut % 5 == 0 then shorten(t) end
  end
  shorten(t)
  local kept, worth = 0, 0
  for _, s in ipairs(t) do kept, worth = kept + s.count, worth + s.worth end
  return { stops = t, spots = kept, worth = worth, known = total, cont = g.cont, yards = around(t) }
end
function ns.GatherLoop(line, map)
  local k = KIND[line]
  local want, sig = wanted(k, (rank(k)))
  local key = k.key .. map .. sig .. (ns.db.gatherEvery and "+" or "")
  if not plans[key] then plans[key] = loop(k, map, want) end
  return plans[key], sig
end

---------------------------------------------------------------------------------------
-- Following it: the arrow leads from stop to stop
---------------------------------------------------------------------------------------
local REACHED = 30                                     -- yards: near enough to see what's there, on to the next
local route                                            -- { k, map, plan, sig, i, target, stale }
local paint
local function redraw() if ns.Redraw then ns.Redraw() end; if paint then paint() end end
local function lead()
  local s = route.plan.stops[route.i]
  route.target = { name = s.names[1] .. " (" .. route.i .. " of " .. #route.plan.stops .. ")", cont = route.plan.cont, x = s.wx, y = s.wy, kind = "place", step = route.step }
  ns.GuideTo(route.target)
end
local function nearest(plan, x, y, skip)
  local best, bd
  for i, s in ipairs(plan.stops) do
    local d = (s.wx - x) ^ 2 + (s.wy - y) ^ 2
    if (not bd or d < bd) and not (skip and d < (skip * skip)) then best, bd = i, d end
  end
  return best
end
local function begin(k, map, skip)
  local plan, sig = ns.GatherLoop(k.line, map)
  if not plan or plan.few then return end
  local cont, x, y = ns.WhereAmI()
  route = { k = k, map = map, plan = plan, sig = sig, i = 1 }
  if cont == plan.cont then route.i = nearest(plan, x, y, skip) or 1 end
  -- called by the arrow as you move. True once it's gone on to another stop.
  local mine = route
  function route.step(c, wx, wy)
    if route ~= mine or c ~= mine.plan.cont then return end
    local n = #mine.plan.stops
    for ahead = 0, math.min(2, n - 1) do               -- (walked straight to one of the next two: go on from there)
      local i = (mine.i - 1 + ahead) % n + 1
      local s = mine.plan.stops[i]
      if (s.wx - wx) ^ 2 + (s.wy - wy) ^ 2 <= REACHED * REACHED then
        if mine.stale then
          if not begin(mine.k, mine.map, REACHED + 1) then ns.StopGathering(); ns.Say("nothing known here raises your skill any more. The Gathering panel on the map has the next zone.") return true end
        else mine.i = i % n + 1 end
        lead(); redraw()
        return true
      end
    end
  end
  return true
end
function ns.StartGathering(line, map)
  if not begin(KIND[line], map) then return end
  lead(); redraw()
  return true
end
function ns.StopGathering()
  local r = route
  route = nil
  if r and ns.ArrowTarget and ns.ArrowTarget() == r.target then ns.GuideTo(nil) end
  redraw()
end
-- the arrow was sent somewhere else, or put away: the loop waits
local function paused() return route and ns.ArrowTarget() ~= route.target end
function ns.ResumeGathering()
  if not route then return end
  if route.stale and not begin(route.k, route.map) then ns.StopGathering(); return end
  local cont, x, y = ns.WhereAmI()
  if cont == route.plan.cont then route.i = nearest(route.plan, x, y) or route.i end
  lead(); redraw()
end
function ns.GatherRoute() return route, route and paused() end

---------------------------------------------------------------------------------------
-- As your skill grows
---------------------------------------------------------------------------------------
local was, told = {}, {}
local pend                                             -- the last thing gathered, until it's known whether it gave a point
local function settle(gained)
  if not pend then return end
  local p = pend; pend = nil
  local db = ns.db.gatherLearn
  if type(db) ~= "table" then db = {}; ns.db.gatherLearn = db end
  local l = db[p.name] or {}
  if gained then l.up, l.dry, l.at = math.max(l.up or 0, p.skill), nil, nil
  elseif not p.full then l.dry = (l.dry or 0) + 1; l.at = l.at or p.skill
  else return end
  db[p.name] = l
end
local function check()
  if not ns.db then return end
  for _, k in pairs(KIND) do
    local skill, max, base = rank(k)
    local before = was[k.key]
    if skill then
      local _, sig, list = wanted(k, skill)
      was[k.key] = { skill = skill, sig = sig, list = list }
      if before and before.skill ~= skill then
        if pend and pend.k == k and skill > pend.skill then settle(true) end
        if ns.db.gatherRoute then
          if before.sig ~= sig and skill > before.skill then
            local had, has = {}, {}
            for _, n in ipairs(before.list) do had[n] = true end
            local new, gone = {}, {}
            for _, n in ipairs(list) do has[n] = true; if not had[n] then new[#new + 1] = n end end
            for _, n in ipairs(before.list) do if not has[n] then gone[#gone + 1] = n end end
            local on = route and route.k == k
            if #new > 0 then ns.Say("you can gather " .. table.concat(new, " and ") .. " now." .. (on and " Joins your loop at the next stop." or "")) end
            if #gone > 0 then ns.Say(table.concat(gone, " and ") .. (#gone > 1 and " no longer raise" or " no longer raises") .. " your skill." .. (on and " Dropped from your loop at the next stop." or "")) end
            if on then
              route.stale = true
              local best = ns.GatherZones(k.line)
              local now
              for _, z in ipairs(best) do if z.map == route.map then now = z end end
              if best[1] and best[1].map ~= route.map and best[1].score > (now and now.score or 0) * 1.3 and told[k.key] ~= best[1].map then
                told[k.key] = best[1].map
                ns.Say(best[1].name .. " is now the better zone for your " .. k.name .. ".")
              end
            end
          end
          if max and base and base >= max and before.max ~= max and max < 300 then ns.Say("your " .. k.name .. " is at its cap of " .. max .. ". The Gathering panel on the map points you to a trainer.") end
        end
        redraw()
      end
      if max and base and base >= max then was[k.key].max = max end
    end
  end
end
ns.CheckGathering = check

---------------------------------------------------------------------------------------
-- Noting what you gather
---------------------------------------------------------------------------------------
local SPELLS = { [2366] = HERB, [2368] = HERB, [3570] = HERB, [11993] = HERB, [2575] = ORE, [2576] = ORE, [3564] = ORE, [10248] = ORE }
local function spellName(id)
  local get = C_Spell and C_Spell.GetSpellName or GetSpellInfo
  local ok, n = pcall(get or error, id)
  return ok and type(n) == "string" and not ns.IsSecret(n) and n or nil
end
local names
local function gathering(id)
  if type(id) ~= "number" or ns.IsSecret(id) then return end
  if SPELLS[id] then return KIND[SPELLS[id]] end
  if not names then
    names = {}
    for s, line in pairs({ [2366] = HERB, [2575] = ORE }) do local n = spellName(s); if n then names[n] = line end end
  end
  local n = spellName(id)
  return n and names[n] and KIND[names[n]]
end
-- your zone's own map (a cave or a town inside it counts as the zone), and where you stand on it
local function onZone()
  local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
  id = ok and id
  for _ = 1, 4 do
    if type(id) ~= "number" or ns.IsSecret(id) then return end
    local info = C_Map.GetMapInfo(id)
    if not info then return end
    if info.mapType == 3 then
      local fine, pos = pcall(C_Map.GetPlayerMapPosition, id, "player")
      local x, y = ns.XY(fine and pos or nil)
      if x and x > 0 and y > 0 and x < 1 and y < 1 then return id, x, y end
      return
    end
    id = info.parentMapID
  end
end
local function note(k, name)
  if not ns.db.gatherNote then return end
  local map, x, y = onZone()
  if not map then return end
  local z, g = ownSpots(k, map, true), yards(map)
  if not g then return end
  local wx, wy = g.spot(x, y)
  local n = 0
  for spot, other in pairs(z) do
    n = n + 1
    if other == name then
      local ox, oy = g.spot(math.floor(spot / 10000) / 10000, spot % 10000 / 10000)
      if (ox - wx) ^ 2 + (oy - wy) ^ 2 < 15 * 15 then return end                     -- known already
    end
  end
  if n >= CAP then return end
  z[math.floor(x * 10000) * 10000 + math.floor(y * 10000)] = name
  forget()
  return true
end
local cast
local function sent(_, target, _, id)
  cast = nil
  local k = gathering(id)
  if not k then return end
  if type(target) ~= "string" or ns.IsSecret(target) or target == "" then
    local fs = _G.GameTooltipTextLeft1
    target = fs and fs.GetText and fs:GetText()
  end
  if type(target) ~= "string" or ns.IsSecret(target) then return end
  local name = known(k, target)
  if name then cast = { k = k, name = name, id = id } end
end
local function done(_, _, id)
  if not cast or ns.IsSecret(id) or id ~= cast.id then return end
  local c = cast; cast = nil
  settle(false)                                        -- the one before gave no point
  local skill, max, base = rank(c.k)
  if skill then pend = { k = c.k, name = c.name, skill = skill, full = max and base and base >= max } end
  if note(c.k, c.name) then redraw() end
end

---------------------------------------------------------------------------------------
-- On the map
---------------------------------------------------------------------------------------
local lines = ns.LineSet()
local function tip(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  local k, s = self.gather, self.stop
  local skill = rank(k)
  GameTooltip:AddLine("Stop " .. self.number .. (s.count > 1 and ": " .. s.count .. " spots close together" or ""), 1, 0.82, 0)
  for _, n in ipairs(s.names) do
    local c = chance(k, n, skill)
    GameTooltip:AddLine(n .. ": " .. word(c), c and c > 0 and 0.40 or 0.74, c and c > 0 and 0.90 or 0.71, c and c > 0 and 0.46 or 0.66)
  end
  GameTooltip:AddLine("Click: lead me round from here", 0.6, 0.85, 1); GameTooltip:Show()
end
local function goHere(self)
  if not (route and route.map == self.map and route.k == self.gather) then if not begin(self.gather, self.map) then return end end
  for i, s in ipairs(route.plan.stops) do if s == self.stop then route.i = i end end
  lead(); redraw()
end
local function zoneTip(self)
  local z, k = self.zoneMark, self.gather
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(z.name, 1, 0.82, 0)
  local skill = rank(k)
  for _, n in ipairs(z.names) do local c = chance(k, n, skill); GameTooltip:AddLine(n .. ": " .. word(c), 0.96, 0.94, 0.90) end
  GameTooltip:AddLine("Click: open the zone and its loop", 0.6, 0.85, 1); GameTooltip:Show()
end
local function openZone(map) if WorldMapFrame and WorldMapFrame.SetMapID then pcall(WorldMapFrame.SetMapID, WorldMapFrame, map) end end
local SHOW = 5
function ns.DrawGathering(mapID, kind)
  ns.ClearLines(lines)
  if not (mapID and ns.db.gatherRoute) then return end
  local k = current()
  if not k then return end
  if kind == 2 then
    for i, z in ipairs(ns.GatherZones(k.line)) do
      if i > SHOW then break end
      local x, y = ns.MapToMap(z.map, 0.5, 0.5, mapID)
      if x then
        local p = ns.AddPin(x, y, 24, nil, k.tex)
        p.gather, p.zoneMark, p.enter, p.click = k, z, zoneTip, function(self) openZone(self.zoneMark.map) end
        p.label:SetText(i .. ". " .. z.name); p.label:SetTextColor(1, 0.86, 0.5)
      end
    end
    return
  end
  if kind ~= 3 or not zonesOf(k)[mapID] then return end
  local on = route and route.k == k and route.map == mapID
  local plan = on and route.plan or ns.GatherLoop(k.line, mapID)
  if not plan then return end
  local r, g, b = ns.Gem()
  local n = #plan.stops
  if not plan.few then
    for i, s in ipairs(plan.stops) do local e = plan.stops[i % n + 1]; ns.AddLine(lines, s.x, s.y, e.x, e.y, 6, 0, 0, 0, 0.65, 0) end
    for i, s in ipairs(plan.stops) do
      local e, next_ = plan.stops[i % n + 1], on and i % n + 1 == route.i
      ns.AddLine(lines, s.x, s.y, e.x, e.y, next_ and 4 or 2.5, 0.4 + r * 0.6, 0.4 + g * 0.6, 0.4 + b * 0.6, next_ and 1 or 0.85, 1)
    end
  end
  for i, s in ipairs(plan.stops) do
    local now = on and i == route.i
    local p = ns.AddPin(s.x, s.y, now and 30 or 20, nil, ns.GatherIcon(s.names[1]))
    p.gather, p.stop, p.number, p.map, p.enter, p.click = k, s, i, mapID, tip, not plan.few and goHere or nil
    if now then p.ring:SetVertexColor(1, 1, 1); p.label:SetText("Next stop"); p.label:SetTextColor(1, 1, 1) end
  end
end

---------------------------------------------------------------------------------------
-- The panel on the map
---------------------------------------------------------------------------------------
local W, PAD, ROW = 288, 14, 26
local MUTED = U.MUTED or { 0.74, 0.71, 0.66 }
local TEXT = { 0.96, 0.94, 0.90 }
local SERIF = (U.media or "Interface\\AddOns\\ForgeLibrary\\Media\\") .. "Cardo-Bold.ttf"
local panel
local function build()
  panel = CreateFrame("Frame", "ForgeAtlasGathering", WorldMapFrame)
  panel:SetFrameLevel(math.min(9400, ns.Scroll():GetFrameLevel() + 3100))
  panel:SetWidth(W); panel:SetClampedToScreen(true); panel:EnableMouse(true)
  if U.Frame then U.Frame(panel, { scale = 0.5 }) end
  panel.wash = U.Solid(panel, "BACKGROUND", 2); panel.wash:SetAllPoints(); panel.wash:SetVertexColor(0.02, 0.02, 0.03, 0.94)
  -- the frame's rails stand a little outside the panel: without this a map name shows in the gap
  local back = CreateFrame("Frame", nil, panel); back:SetAllPoints(); back:SetFrameLevel(math.max(1, panel:GetFrameLevel() - 1))
  panel.rim = U.Solid(back, "BACKGROUND", -8); panel.rim:SetPoint("TOPLEFT", panel, "TOPLEFT", -7, 7); panel.rim:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 7, -7); panel.rim:SetVertexColor(0.02, 0.02, 0.03, 0.94)
  panel.title = panel:CreateFontString(nil, "OVERLAY")
  panel.title:SetFontObject(U.FontObj(19, "", SERIF)); panel.title:SetShadowColor(0, 0, 0, 1); panel.title:SetShadowOffset(1, -1.5)
  panel.title:SetPoint("TOPLEFT", PAD, -PAD + 2); panel.title:SetText("Gathering"); panel.title:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
  panel.shut = U.Button(panel, "Hide", 50, 24, "ghost"); panel.shut:SetPoint("TOPRIGHT", -PAD + 2, -PAD + 4)
  panel.shut.tip = "Takes gathering routes off the map. Bring them back under Layers."
  panel.shut.onClick = function() ns.Set("gatherRoute", false) end
  panel.fold = U.Button(panel, "Fold", 50, 24, "ghost"); panel.fold:SetPoint("RIGHT", panel.shut, "LEFT", -6, 0)
  panel.fold.onClick = function() ns.Set("gatherFold", not ns.db.gatherFold); paint() end
  panel.skill = U.Text(panel, 13, "LEFT")
  panel.kinds = {}
  for i, line in ipairs({ HERB, ORE }) do
    local b = U.Button(panel, i == 1 and "Herbs" or "Ores", 56, 24, "ghost"); panel.kinds[i] = b; b.k = KIND[line]
    b.onClick = function(self) ns.Set("gatherKind", self.k.key); paint() end
  end
  panel.note = U.Text(panel, 13, "LEFT"); panel.note:SetWordWrap(true); panel.note:SetWidth(W - 2 * PAD); panel.note:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
  panel.trainer = U.Button(panel, "Arrow to the trainer", W - 2 * PAD, 26, "primary")
  panel.trainer.onClick = function() local k = current(); local _, max = rank(k); local s = max and ns.GuideToTrainer(k.line, max / 75 + 1); if s then ns.Say("the arrow points to " .. s.name .. (s.zone and s.zone ~= "" and " in " .. s.zone or "") .. ".") end end
  local function heading(text)
    local f = CreateFrame("Frame", nil, panel); f:SetSize(W - 2 * PAD, 16)
    f.fs = U.Text(f, 12, "LEFT"); f.fs:SetPoint("LEFT"); f.fs:SetText(U.Caps and U.Caps(text) or text:upper())
    f.rule = U.Solid(f, "ARTWORK"); f.rule:SetHeight(1); f.rule:SetPoint("LEFT", f.fs, "RIGHT", 8, 0); f.rule:SetPoint("RIGHT")
    return f
  end
  panel.zonesHead, panel.loopHead = heading("Best zones for you"), heading("The loop")
  panel.rows = {}
  for i = 1, SHOW do
    local b = CreateFrame("Button", nil, panel); b:SetSize(W - 2 * PAD + 8, ROW); panel.rows[i] = b
    b.hl = U.Solid(b, "BACKGROUND", 3); b.hl:SetAllPoints(); b.hl:SetVertexColor(1, 1, 1, 0)
    b.name = U.Text(b, 13, "LEFT"); b.name:SetPoint("LEFT", 4, 0); b.name:SetWidth(140); if b.name.SetWordWrap then b.name:SetWordWrap(false) end
    b.levels = U.Text(b, 13, "RIGHT"); b.levels:SetPoint("RIGHT", -4, 0)
    b.icons = {}
    for j = 1, 4 do local t = b:CreateTexture(nil, "ARTWORK"); t:SetSize(16, 16); t:SetTexCoord(0.08, 0.92, 0.08, 0.92); t:SetPoint("RIGHT", b, "RIGHT", -48 - (4 - j) * 19, 0); b.icons[j] = t end
    b:SetScript("OnEnter", function(self)
      self.hl:SetVertexColor(1, 1, 1, 0.07)
      local z, k = self.zone, current()
      if not (z and k) then return end
      local skill = rank(k)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:AddLine(z.name, 1, 0.82, 0)
      for _, n in ipairs(z.names) do GameTooltip:AddLine(n .. ": " .. word(chance(k, n, skill)), 1, 1, 1) end
      if z.away then GameTooltip:AddLine("On another continent.", MUTED[1], MUTED[2], MUTED[3]) end
      GameTooltip:AddLine("Click: open the zone and its loop", 0.6, 0.85, 1); GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) self.hl:SetVertexColor(1, 1, 1, 0); GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self) if self.zone then openZone(self.zone.map) end end)
  end
  panel.loop = U.Text(panel, 13, "LEFT"); panel.loop:SetWordWrap(true); panel.loop:SetWidth(W - 2 * PAD); panel.loop:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
  panel.go = U.Button(panel, "Start the loop", (W - 2 * PAD - 6) / 2, 28, "primary")
  panel.every = U.Button(panel, "Every herb", (W - 2 * PAD - 6) / 2, 28, "ghost")
  panel.every.onClick = function()
    ns.Set("gatherEvery", not ns.db.gatherEvery)
    if route then local r, wait = route, paused(); if not begin(r.k, r.map) then ns.StopGathering() elseif not wait then lead() end end
    redraw()
  end
  panel.best = U.Button(panel, "", W - 2 * PAD, 28, "primary")
  panel.best.tip = "Opens that zone with its loop on the map."
  if U.On then U.On("THEME_CHANGED", "atlas-gathering", function() if panel:IsShown() then paint() end end) end
end
-- why a zone has no loop for you: what grows there is too hard yet, or no longer helps. Nothing when some of it does.
local function noUse(k, map, skill)
  local want = wanted(k, skill)
  local least
  for _, n in ipairs(zonesOf(k)[map] or {}) do
    if want[n] then return end
    local need = skillOf(k)[n]
    if need and need > skill and not RARE[n] and (not least or need < skillOf(k)[least]) then least = n end
  end
  if least then return "nothing here raises your skill yet. The first is " .. least .. ", at " .. skillOf(k)[least] .. "." end
  return "what grows here no longer raises your skill."
end
-- the zone the loop is for: the one on the map, or else the one you're in
local function loopZone(k)
  local id = ns.MapID()
  if id and zonesOf(k)[id] then return id end
  local here = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  if here and not ns.IsSecret(here) and zonesOf(k)[here] then return here end
end
function ns.PlaceGathering()
  if not panel then return end
  local scroll = ns.Scroll()
  local k = 1 / (ns.WindowScale and ns.WindowScale() or 1)
  k = math.min(k, (scroll:GetHeight() - 24 - 20) / panel:GetHeight(), scroll:GetWidth() / 2 / W)
  panel:SetScale(math.max(0.5, k))
  -- the top corner that covers fewer of the loop's stops, or of the numbered zones (on the right the game's own map buttons are in the corner)
  local wide, left, right = (W * k + 50) / scroll:GetWidth(), 0, 0
  for _, s in ipairs(panel.keep or {}) do
    if s.y * scroll:GetHeight() < panel:GetHeight() * k + 20 then
      if s.x < wide then left = left + 1 elseif s.x > 1 - wide then right = right + 1 end
    end
  end
  panel:ClearAllPoints()
  if left < right then panel:SetPoint("TOPLEFT", scroll, "TOPLEFT", 10 / k, -10 / k) else panel:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", -46 / k, -10 / k) end
end
paint = function()
  local show = ns.db and ns.db.gatherRoute and WorldMapFrame and WorldMapFrame:IsShown() and ns.Scroll and ns.Scroll()
  if not show then if panel then panel:Hide() end return end
  local kindOf = ns.MapID() and C_Map.GetMapInfo(ns.MapID())
  if not kindOf or not (kindOf.mapType == 2 or kindOf.mapType == 3) then if panel then panel:Hide() end return end
  if not panel then build() end
  panel:Show(); panel.keep = nil
  local y = PAD + 30
  local function put(f, gap, x) f:Show(); f:ClearAllPoints(); f:SetPoint("TOPLEFT", x or PAD, -y); y = y + math.max(f:GetHeight() or 0, f.GetStringHeight and f:GetStringHeight() or 0) + (gap or 8) end
  local k, have = current(), mine()
  for _, f in ipairs({ panel.skill, panel.note, panel.trainer, panel.zonesHead, panel.loopHead, panel.loop, panel.go, panel.every, panel.best, panel.kinds[1], panel.kinds[2] }) do f:Hide() end
  for _, b in ipairs(panel.rows) do b:Hide(); b.zone = nil end
  panel.fold:SetLabel(ns.db.gatherFold and "Unfold" or "Fold"); panel.fold:SetWidth(ns.db.gatherFold and 60 or 50); panel.fold:SetShown(k ~= nil)
  local cr, cg, cb = ns.Gem()
  if U.Role and U.Role("highlight") then local c = U.Role("highlight"); cr, cg, cb = c[1], c[2], c[3] end
  for _, h in ipairs({ panel.zonesHead, panel.loopHead }) do h.fs:SetTextColor(cr, cg, cb); h.rule:SetVertexColor(cr, cg, cb, 0.28) end
  if not k then
    panel.note:SetText("Learn Herbalism or Mining and this shows the best zones for your skill, and a loop round each."); put(panel.note)
  else
    local skill, max, base = rank(k)
    local full = max and base >= max and max < 300
    if not ns.db.gatherFold then
      panel.skill:SetText(k.name .. " |cffffd36b" .. skill .. "|r" .. (max and " of " .. max or "")); panel.skill:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
      panel.skill:Show(); panel.skill:ClearAllPoints(); panel.skill:SetPoint("TOPLEFT", PAD, -y - 5)
      if #have > 1 then
        for i, b in ipairs(panel.kinds) do
          b.kind = b.k == k and "primary" or "ghost"; b:paint(); b:Show(); b:ClearAllPoints(); b:SetPoint("TOPRIGHT", -PAD - (2 - i) * 62, -y)
        end
      end
      y = y + 30
      -- what's coming next, or the cap
      local soon, at
      for name, need in pairs(skillOf(k)) do if need > skill and not RARE[name] and (not at or need < at) then soon, at = name, need end end
      if full then
        panel.note:SetText("You're at your cap: nothing raises it until a trainer teaches you the next rank."); put(panel.note, 6); put(panel.trainer, 10)
      elseif soon and at <= skill + 25 then panel.note:SetText("Next to unlock: " .. soon .. " at " .. at .. "."); put(panel.note, 10) end
      local zones = ns.GatherZones(k.line)
      if kindOf.mapType == 2 then
        panel.keep = {}
        for i = 1, math.min(SHOW, #zones) do local mx, my = ns.MapToMap(zones[i].map, 0.5, 0.5, ns.MapID()); if mx then table.insert(panel.keep, { x = mx, y = my }) end end
      end
      put(panel.zonesHead, 4)
      for i, b in ipairs(panel.rows) do
        local z = zones[i]
        if z then
          b.zone = z
          b.name:SetText(i .. ". " .. z.name .. (z.here and " |cff66e675(here)|r" or "")); b.name:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
          b.levels:SetText(z.lo and z.lo .. "-" .. z.hi or "")
          if z.lo then b.levels:SetTextColor(ns.RangeRGB(z.lo, z.hi)) end
          for j, t in ipairs(b.icons) do local name = z.names[#z.names - 4 + j]; t:SetShown(name ~= nil); if name then t:SetTexture(ns.GatherIcon(name)) end end
          put(b, 0, PAD - 4)
        end
      end
      if #zones == 0 then panel.note:SetText("No safe zone for your level has anything that raises your " .. k.name .. " right now."); put(panel.note) end
      y = y + 8
    end
    -- the loop
    local on, wait = route and route.k == k, paused()
    local map = on and route.map or loopZone(k)
    put(panel.loopHead, 6)
    local plan = map and (on and route.plan or ns.GatherLoop(k.line, map))
    local info = map and C_Map.GetMapInfo(map)
    if map == ns.MapID() then panel.keep = plan and plan.stops end
    -- a zone with no loop for you: say why, and offer the best one that has one
    local why = map and not on and noUse(k, map, skill)
    local better
    if not on and (not plan or plan.few) then
      for i, z in ipairs(ns.GatherZones(k.line)) do
        if i > SHOW then break end
        if z.map ~= map then local p = ns.GatherLoop(k.line, z.map); if p and not p.few then better = z; break end end
      end
    end
    if not map then panel.loop:SetText("Open one of these zones to see its loop.")
    elseif why then panel.loop:SetText(info.name .. ": " .. why)
    elseif not plan or plan.few then
      local n = plan and #plan.stops or 0
      panel.loop:SetText(info.name .. ": " .. (n == 0 and "you haven't found any spots here yet" or "only " .. n .. (n == 1 and " stop" or " stops") .. " found so far") .. ". Each one you gather is remembered, and the loop starts once there are enough.")
    else
      panel.loop:SetText(info.name .. ": " .. #plan.stops .. " stops past " .. plan.spots .. " spots, about " .. math.max(1, math.floor(plan.yards / RUN / 60 + 0.5)) .. " minutes on foot." .. (on and (wait and " Waiting: the arrow is busy elsewhere." or " Next is stop " .. route.i .. ".") or ""))
    end
    put(panel.loop, 10)
    local can = plan and not plan.few
    panel.go:SetLabel(on and (wait and "Carry on" or "Stop") or "Start the loop"); panel.go:SetOn(can or on, "Too few spots are known here yet.")
    panel.go.onClick = function() if route and route.k == k then if paused() then ns.ResumeGathering() else ns.StopGathering() end else ns.StartGathering(k.line, map) end end
    if better then
      panel.best:SetLabel("Show " .. better.name .. "'s loop"); panel.best.onClick = function() openZone(better.map) end; put(panel.best, 6)
    end
    if why then y = y - 6 + (better and 0 or -4)
    else
    panel.go:Show(); panel.go:ClearAllPoints(); panel.go:SetPoint("TOPLEFT", PAD, -y)
    panel.every:SetLabel(ns.db.gatherEvery and "Skill-ups only" or "Every " .. k.one)
    panel.every.tip = ns.db.gatherEvery and "The loop stops for everything you can gather. Click for only what raises your skill." or "Stop for everything you can gather, to sell or use, not only what raises your skill."
    put(panel.every, 0, PAD + (W - 2 * PAD - 6) / 2 + 6)
    end
  end
  panel:SetHeight(y + PAD)
  ns.PlaceGathering()
end
ns.PaintGathering = function() paint() end

function ns.StartGather()
  check()
  local ev = CreateFrame("Frame")
  for _, e in ipairs({ "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED" }) do
    if ev.RegisterUnitEvent then pcall(ev.RegisterUnitEvent, ev, e, "player") else pcall(ev.RegisterEvent, ev, e) end
  end
  for _, e in ipairs({ "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "ZONE_CHANGED_NEW_AREA" }) do pcall(ev.RegisterEvent, ev, e) end
  ev:SetScript("OnEvent", function(_, event, unit, ...)
    if event == "UNIT_SPELLCAST_SENT" then if unit == "player" then sent(unit, ...) end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then if unit == "player" then done(unit, ...) end
    elseif event == "ZONE_CHANGED_NEW_AREA" then redraw()
    else check() end
  end)
  if WorldMapFrame then
    -- GatherMate2 may have learned more since: its spots are read again when the map opens, at most twice a minute
    WorldMapFrame:HookScript("OnShow", function() local now = GetTime and GetTime() or 0; if now - gmAt > 30 then gmAt = now; if ns.db.gatherRoute then forget() end end end)
  end
end
