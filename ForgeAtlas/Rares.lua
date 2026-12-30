-- Forge Atlas - rare monsters and treasures on zone maps (#19).
--   One icon each: a silver skull for a rare, a gold chest for a treasure. Many are known at several
--   spots, so the icon sits on the middle one (or the
--   next one clear of other icons) and pointing at it dots all the others.
--   Click it and the arrow leads to its spot nearest you.
-- The spots come from AllTheThings (Data/Rares.lua). It has no levels, and neither does anything else
-- we may use, so a rare's level is noted the first time you target or point at it, never guessed.
-- Names are written only where they fit: they give way to every other icon and name on the map.
local ADDON, ns = ...
local U = ns.U

local MEDIA = "Interface\\AddOns\\" .. (ns.ADDON or "ForgeAtlas") .. "\\Media\\"
local SILVER, GOLD = { 0.80, 0.86, 0.95 }, { 0.98, 0.80, 0.42 }
local MUTED = U.MUTED or { 0.74, 0.71, 0.66 }
local GLYPH = { rare = 7, chest = 8 }                 -- cells of Media/LayerGlyphs
local shown = {}                                      -- this map's rare and treasure icons, in drawing order

local function mySide()
  local f = UnitFactionGroup and UnitFactionGroup("player")
  return f == "Alliance" and 1 or f == "Horde" and 2 or nil
end
function ns.RareForMe(e) return not e[4] or e[4] == mySide() end

---------------------------------------------------------------------------------------
-- Dots on every known spot, while you point at an icon
---------------------------------------------------------------------------------------
local dots, dotted = {}, 0
local function clearDots()
  for i = 1, dotted do dots[i]:Hide() end
  dotted = 0
end
local function dot(layer, x, y, size, r, g, b, a, sub)
  dotted = dotted + 1
  local t = dots[dotted]
  if not t then t = layer:CreateTexture(nil, "ARTWORK"); t:SetTexture(MEDIA .. "Disc"); dots[dotted] = t end
  t:SetDrawLayer("ARTWORK", sub); t:SetSize(size, size); t:SetVertexColor(r, g, b, a)
  t:ClearAllPoints(); t:SetPoint("CENTER", layer, "TOPLEFT", x, -y); t:Show()
end
local function showDots(p)
  clearDots()
  local canvas, layer = ns.Canvas(), ns.Layer()
  local spots = p.rare[3]
  if not (canvas and layer) or #spots < 4 then return end
  local cs = canvas:GetScale()
  if not cs or cs <= 0 then cs = 1 end
  cs = cs * (ns.WindowScale and ns.WindowScale() or 1) / ns.IconScale()
  local w, h, c = canvas:GetWidth(), canvas:GetHeight(), p.tone
  for i = 1, #spots, 2 do
    local x, y = spots[i] / 100 * w, spots[i + 1] / 100 * h
    dot(layer, x, y, 15 / cs, 0, 0, 0, 0.75, 2); dot(layer, x, y, 10 / cs, c[1], c[2], c[3], 1, 3)
  end
end

---------------------------------------------------------------------------------------
-- The tooltip and the arrow
---------------------------------------------------------------------------------------
local function itemName(id, name)
  local ok, _, link = pcall(GetItemInfo or C_Item.GetItemInfo, id)     -- (coloured, once the game has loaded it)
  if ok and type(link) == "string" and not ns.IsSecret(link) then return (link:gsub("|H.-|h%[?(.-)%]?|h", "%1")) end
  return name
end
local function enter(self)
  local e, rare = self.rare, self.isRare
  local spots = #e[3] / 2
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(e[2], self.tone[1], self.tone[2], self.tone[3])
  local level = rare and ns.db.rareLevels and ns.db.rareLevels[e[1]]
  GameTooltip:AddLine(rare and (level and ("Rare, level " .. level) or "Rare. Its level shows here once you've met it.") or "Treasure", MUTED[1], MUTED[2], MUTED[3], true)
  if e[5] then GameTooltip:AddLine(e[5], 1, 1, 1, true) end
  if e[7] then GameTooltip:AddLine("Needs " .. itemName(e[7], "a key or an item"), 1, 0.78, 0.3, true) end
  local items = e[6]
  if items and not (#items == 2 and items[2] == e[2]) then
    GameTooltip:AddLine(" "); GameTooltip:AddLine(rare and "Can drop" or "Holds", MUTED[1], MUTED[2], MUTED[3])
    for i = 1, #items, 2 do GameTooltip:AddLine(itemName(items[i], items[i + 1]), 1, 1, 1) end
  end
  GameTooltip:AddLine(" ")
  if spots > 1 then GameTooltip:AddLine(spots .. " known spots, dotted on the map", MUTED[1], MUTED[2], MUTED[3]) end
  GameTooltip:AddLine(spots > 1 and "Click: arrow to the spot nearest you" or "Click: point me here with the arrow", 0.6, 0.85, 1)
  GameTooltip:Show()
  showDots(self)
end
-- where the arrow leads: of all its spots, the one nearest you (the middle one when you're elsewhere)
function ns.RareTarget(e, mapID)
  local best, far
  local here, mx, my
  local mob                                           -- a rare can be targeted from the arrow; a chest can't
  for _, r in ipairs(ns.RARES and ns.RARES[mapID] or {}) do if r == e then mob = e[2]; break end end
  if ns.WhereAmI then here, mx, my = ns.WhereAmI() end
  for i = 1, #e[3], 2 do
    local ok, cont, v = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(e[3][i] / 100, e[3][i + 1] / 100))
    local wx, wy = ns.XY(ok and v or nil)
    if wx and cont and not ns.IsSecret(cont) then
      local d = here == cont and (wx - mx) ^ 2 + (wy - my) ^ 2 or nil
      if not best or (d and d < far) then best, far = { name = e[2], cont = cont, x = wx, y = wy, mob = mob }, d or math.huge end
    end
  end
  return best
end
local function click(self)
  local t = ns.GuideTo and ns.RareTarget(self.rare, self.onMap)
  if t then ns.GuideTo(t) end
end

---------------------------------------------------------------------------------------
-- The icons
---------------------------------------------------------------------------------------
-- the spot its icon goes on: the middle one, or the next that isn't under another rare or treasure.
-- With no such spot it sits beside its neighbour; the dots and the arrow keep the real place.
local CLEAR = 2.6                                     -- per cent of the map across
local function crowded(x, y)
  for _, p in ipairs(shown) do
    if (p.x * 100 - x) ^ 2 + ((p.y * 100 - y) / 1.5) ^ 2 < CLEAR * CLEAR then return p end
  end
end
local function seat(spots)
  for i = 1, #spots, 2 do if not crowded(spots[i], spots[i + 1]) then return spots[i], spots[i + 1] end end
  local x, y = spots[1], spots[2]
  local step = x > 50 and -CLEAR or CLEAR
  for k = 1, 4 do if not crowded(x + step * k, y) then return x + step * k, y end end
  return x, y
end
local function draw(list, isRare, mapID)
  local tone, cell = isRare and SILVER or GOLD, isRare and GLYPH.rare or GLYPH.chest
  for _, e in ipairs(list or {}) do
    if ns.RareForMe(e) then
      local x, y = seat(e[3])
      local p = ns.AddPin(x / 100, y / 100, 22, nil, MEDIA .. "LayerGlyphs", false)
      p.icon:SetTexCoord((cell - 1) / 8, cell / 8, 0, 1); p.icon:SetVertexColor(tone[1], tone[2], tone[3])
      p.ring:SetVertexColor(tone[1] * 0.72, tone[2] * 0.72, tone[3] * 0.72)
      p.rare, p.isRare, p.tone, p.onMap = e, isRare, tone, mapID
      p.enter, p.leave, p.click = enter, clearDots, click
      p.label:SetTextColor(tone[1], tone[2], tone[3]); p.label:SetText(e[2]); p.nameW = p.label:GetStringWidth()
      p.level = isRare and ns.db.rareLevels and ns.db.rareLevels[e[1]]
      if p.level then p.sub:SetTextColor(ns.RangeRGB(p.level, p.level)) end
      p.label:SetText("")
      shown[#shown + 1] = p
    end
  end
end
-- drawn first, so every other icon lies on top
function ns.DrawRares(mapID, kind)
  clearDots(); wipe(shown)
  if kind ~= 3 or not ns.AddPin then return end
  if ns.db.treasures and ns.TREASURES then draw(ns.TREASURES[mapID], false, mapID) end
  if ns.db.rares and ns.RARES then draw(ns.RARES[mapID], true, mapID) end
end
-- names where there's room for them. Zooming in makes room, so this runs again with every zoom.
function ns.FitRareNames(w, h, cs)
  clearDots()
  if #shown == 0 then return end
  for _, p in ipairs(shown) do p.label:SetText(""); p.sub:SetText(""); p.box = nil end
  local taken = ns.PinBoxes(w, h, cs)
  local floor = h - (ns.BarCover and ns.BarCover(cs) or 0)
  cs = cs / ns.IconScale()
  for i = #shown, 1, -1 do                            -- rares before treasures
    local p = shown[i]
    local tall = (p.level and 2 or 1) * ns.NameLine() / cs
    local x, y, hw, hh = p.x * w + (p.ox or 0), p.y * h + (p.oy or 0) + p:GetHeight() / 2 / cs + tall / 2, p.nameW / 2 / cs, tall / 2
    local free = x - hw > 0 and x + hw < w and y + hh < floor
    for _, b in ipairs(taken) do
      if not free then break end
      if math.abs(x - b[1]) < hw + b[3] and math.abs(y - b[2]) < (hh + b[4]) * 0.9 then free = false end
    end
    if free then
      p.label:SetText(p.rare[2]); p.sub:SetText(p.level or "")
      p.box = { x, y, hw, hh, p.rare[2] }              -- (and the names written later, Terrain.lua, keep clear of it)
      taken[#taken + 1] = p.box
    end
  end
end

---------------------------------------------------------------------------------------
-- A rare's level, noted when you target it or point at it (for all your characters)
---------------------------------------------------------------------------------------
local known
local function meet(unit)
  local guid = UnitGUID(unit)
  if type(guid) ~= "string" or ns.IsSecret(guid) then return end
  local id = tonumber(guid:match("^Creature%-.-%-(%d+)%-%x+$") or guid:match("^Vehicle%-.-%-(%d+)%-%x+$"))
  if not (id and known[id]) then return end
  local level = UnitLevel(unit)
  if type(level) ~= "number" or ns.IsSecret(level) or level < 1 then return end
  if ns.db.rareLevels[id] ~= level then
    ns.db.rareLevels[id] = level
    if ns.Redraw and WorldMapFrame and WorldMapFrame:IsShown() then ns.Redraw() end
  end
end
function ns.StartRares()
  ns.db.rareLevels = type(ns.db.rareLevels) == "table" and ns.db.rareLevels or {}
  known = {}
  for _, list in pairs(ns.RARES or {}) do for _, e in ipairs(list) do known[e[1]] = true end end
  local f = CreateFrame("Frame")
  f:RegisterEvent("PLAYER_TARGET_CHANGED"); f:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
  f:SetScript("OnEvent", function(_, event) pcall(meet, event == "PLAYER_TARGET_CHANGED" and "target" or "mouseover") end)
end
