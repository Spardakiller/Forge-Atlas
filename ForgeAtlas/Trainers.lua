-- Forge Atlas - profession trainers on zone and city maps (#29).
--   One icon for each profession taught at a spot, with that profession's own picture. Trainers of one
--   profession who stand together share an icon, and pointing at it names them all.
--   Click it and the arrow leads there; click the arrow and you target the trainer.
-- Only the professions you have, so a city isn't buried in icons; all of them while you have none, or
-- when you ask for them (the Professions tile in Layers, right-click).
-- NextTrainer and GuideToTrainer (1.21.0): the nearest one who teaches a rank, for Forge UI's skill cap.
-- Who stands where comes from AllTheThings (Data/Trainers.lua). The title is the one over their head.
local ADDON, ns = ...

local MUTED = ns.U.MUTED or { 0.74, 0.71, 0.66 }
local ICON = "Interface\\Icons\\"
-- skill line: name, picture
local SKILLS = {
  [171] = { "Alchemy", "Trade_Alchemy" }, [164] = { "Blacksmithing", "Trade_BlackSmithing" }, [333] = { "Enchanting", "Trade_Engraving" },
  [202] = { "Engineering", "Trade_Engineering" }, [182] = { "Herbalism", "Spell_Nature_NatureTouchGrow" }, [165] = { "Leatherworking", "INV_Misc_ArmorKit_17" },
  [186] = { "Mining", "Trade_Mining" }, [393] = { "Skinning", "INV_Misc_Pelt_Wolf_01" }, [197] = { "Tailoring", "Trade_Tailoring" },
  [185] = { "Cooking", "INV_Misc_Food_15" }, [129] = { "First Aid", "Spell_Holy_SealOfSacrifice" }, [356] = { "Fishing", "Trade_Fishing" },
}
function ns.TrainerSkill(line) return SKILLS[line] and SKILLS[line][1] or "Profession" end
function ns.TrainerForMe(t)
  local f = UnitFactionGroup and UnitFactionGroup("player")
  return not t[6] or (t[6] == 1 and f == "Alliance") or (t[6] == 2 and f == "Horde")
end

-- the professions this character has: { [skill line] = your skill }
local function mine()
  local have, any = {}, false
  if GetProfessions then
    local ok, a, b, c, d, e = pcall(GetProfessions)
    if ok then
      for _, i in pairs({ a, b, c, d, e }) do
        local fine, _, _, rank, _, _, _, line = pcall(GetProfessionInfo, i)
        if fine and SKILLS[line or 0] and not ns.IsSecret(rank) then have[line], any = rank or 0, true end
      end
    end
  end
  for line in pairs(SKILLS) do
    if not have[line] then local s = ns.Skill and ns.Skill(line); if s then have[line], any = s, true end end
  end
  return have, any
end

---------------------------------------------------------------------------------------
-- The tooltip and the arrow
---------------------------------------------------------------------------------------
local function enter(self)
  local list = self.trainers
  local line = list[1][1]
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(ns.TrainerSkill(line) .. (#list > 1 and " trainers" or " trainer"), 1, 0.82, 0)
  for _, t in ipairs(list) do GameTooltip:AddDoubleLine(t[2], t[3] or "", 1, 1, 1, MUTED[1], MUTED[2], MUTED[3]) end
  if self.skill then GameTooltip:AddLine("Your " .. ns.TrainerSkill(line) .. " is " .. self.skill .. ".", 0.37, 0.88, 0.42)
  else GameTooltip:AddLine("You haven't learned " .. ns.TrainerSkill(line) .. ".", MUTED[1], MUTED[2], MUTED[3]) end
  GameTooltip:AddLine("Click: point me here with the arrow", 0.6, 0.85, 1)
  GameTooltip:Show()
end
local function click(self)
  local t = self.trainers[1]
  local ok, cont, v = pcall(C_Map.GetWorldPosFromMapPos, self.onMap, CreateVector2D(t[4] / 100, t[5] / 100))
  local wx, wy = ns.XY(ok and v or nil)
  if ns.GuideTo and wx and cont and not ns.IsSecret(cont) then ns.GuideTo({ name = t[2], cont = cont, x = wx, y = wy, mob = t[2], trainer = true }) end
end

---------------------------------------------------------------------------------------
-- Who teaches the next rank, nearest first (1.21.0). Forge UI's Professions window asks through Link.lua.
-- rank: 1 Apprentice, 2 Journeyman, 3 Expert, 4 Artisan. First Aid, Cooking and Fishing go on by a book
-- and then a quest (Data/Books.lua), so those come back as the person to see for it.
---------------------------------------------------------------------------------------
local BOOK_NEEDS = { [3] = 125, [4] = 225 }
-- the one Artisan enchanter stands inside a dungeon, so the arrow leads to its door (spot from Data/Places.lua)
local INSIDE = { { line = 333, rank = 4, name = "Annora", title = "Master Enchanter", inside = "Uldaman", map = 1418, cont = 0, x = -6060.2, y = -2955.0,
  note = "She's inside Uldaman, and appears once the scorpions around her are dead." } }
local lastSeen                                         -- inside a dungeon the game hides where you are
local function rankSpots(line, rank)
  local out, faction = {}, UnitFactionGroup and UnitFactionGroup("player")
  local level = UnitLevel and UnitLevel("player") or 60
  local cont, x, y = ns.WhereAmI()
  if cont then lastSeen = { cont, x, y } elseif lastSeen then cont, x, y = unpack(lastSeen) end
  local function place(s)
    local ok, c, v = pcall(C_Map.GetWorldPosFromMapPos, s.map, CreateVector2D(s.mx / 100, s.my / 100))
    local wx, wy = ns.XY(ok and v or nil)
    if not wx or not c or ns.IsSecret(c) then return end
    s.cont, s.x, s.y = c, wx, wy
    return true
  end
  local function rate(s)
    local c, wx, wy = s.cont, s.x, s.y
    local info = C_Map.GetMapInfo(s.map)
    s.zone = info and info.name or ""
    local lv = ns.LEVELS and ns.LEVELS[s.map]
    s.danger = lv and lv[1] > level + 3 or false       -- a zone that would kill you is a last resort
    s.away = cont ~= nil and c ~= cont
    if cont and not s.away then s.yards = ((wx - x) ^ 2 + (wy - y) ^ 2) ^ 0.5 end
    out[#out + 1] = s
  end
  local function add(s) if place(s) then rate(s) end end
  for _, d in ipairs(INSIDE) do
    if d.line == line and d.rank == rank then
      rate({ kind = "trainer", name = d.name, title = d.title, inside = d.inside, note = d.note, map = d.map, cont = d.cont, x = d.x, y = d.y })
    end
  end
  for map, list in pairs(ns.TRAINERS or {}) do
    for _, t in ipairs(list) do
      if t[1] == line and t[7] and t[7]:find(rank, 1, true) and ns.TrainerForMe(t) then
        add({ kind = "trainer", name = t[2], title = t[3], map = map, mx = t[4], my = t[5] })
      end
    end
  end
  for _, b in ipairs(ns.BOOKS or {}) do
    if b[8] == line and b[9] == BOOK_NEEDS[rank] and (not b[7] or b[7] == faction) then
      add({ kind = b[11], what = b[1], name = b[2], place = b[3], map = b[4], mx = b[5], my = b[6], skill = b[9], level = b[10] })
    end
  end
  table.sort(out, function(a, b)
    if a.danger ~= b.danger then return b.danger end
    if a.away ~= b.away then return b.away end
    if a.yards and b.yards and a.yards ~= b.yards then return a.yards < b.yards end
    if a.zone ~= b.zone then return a.zone < b.zone end
    return a.name < b.name
  end)
  return out
end
function ns.NextTrainer(line, rank) return rankSpots(line, rank)[1] end
function ns.GuideToTrainer(line, rank)
  local s = ns.NextTrainer(line, rank)
  if not (s and ns.GuideTo) then return end
  if s.inside then ns.GuideTo({ name = s.inside .. " entrance", cont = s.cont, x = s.x, y = s.y })
  else ns.GuideTo({ name = s.name, cont = s.cont, x = s.x, y = s.y, mob = s.name, trainer = true }) end
  return s
end

---------------------------------------------------------------------------------------
-- The icons
---------------------------------------------------------------------------------------
local TOGETHER, CLEAR = 1.6, 2.9                      -- per cent of the map across: one icon; two icons side by side
local function apart(x, y, a, b) return ((x - a) ^ 2 + ((y - b) / 1.5) ^ 2) ^ 0.5 end
-- the nearest free seat: the spot itself, or the closest place round it. The arrow keeps the real one.
local function seat(x, y, taken)
  local function free(a, b)
    if a < 1.5 or a > 98.5 or b < 2 or b > 98 then return false end
    for _, s in ipairs(taken) do if apart(a, b, s[1], s[2]) < CLEAR - 0.01 then return false end end
    return true
  end
  for ring = 0, 4 do
    for k = 0, ring == 0 and 0 or ring * 8 - 1 do
      local t = k / math.max(1, ring * 8) * 2 * math.pi
      local a, b = x + math.cos(t) * CLEAR * ring, y + math.sin(t) * CLEAR * ring * 1.5
      if free(a, b) then return a, b end
    end
  end
  return x, y
end
function ns.DrawTrainers(mapID, kind)
  local list = ns.TRAINERS and ns.TRAINERS[mapID]
  if not (list and kind == 3 and ns.db.trainers and ns.AddPin) then return end
  local have, any = mine()
  local k = ns.IconScale(); TOGETHER, CLEAR = 1.6 * k, 2.9 * k      -- bigger icons need more room
  local groups = {}
  for _, t in ipairs(list) do
    if ns.TrainerForMe(t) and (have[t[1]] or not any or ns.db.trainersAll) then
      local home
      for _, g in ipairs(groups) do if g[1][1] == t[1] and apart(t[4], t[5], g[1][4], g[1][5]) < TOGETHER then home = g; break end end
      if home then home[#home + 1] = t else groups[#groups + 1] = { t } end
    end
  end
  local taken = {}
  for _, g in ipairs(groups) do
    local x, y = seat(g[1][4], g[1][5], taken); taken[#taken + 1] = { x, y }
    local p = ns.AddPin(x / 100, y / 100, 24, nil, ICON .. SKILLS[g[1][1]][2], false)
    p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    p.trainers, p.onMap, p.skill, p.enter, p.click = g, mapID, have[g[1][1]], enter, click
  end
end
