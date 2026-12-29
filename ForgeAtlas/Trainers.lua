-- Forge Atlas - profession trainers on zone and city maps (#29).
--   One icon for each profession taught at a spot, with that profession's own picture. Trainers of one
--   profession who stand together share an icon, and pointing at it names them all.
--   Click it and the arrow leads there; click the arrow and you target the trainer.
-- Only the professions you have, so a city isn't buried in icons; all of them while you have none, or
-- when you ask for them (the Professions tile in Layers, right-click).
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
