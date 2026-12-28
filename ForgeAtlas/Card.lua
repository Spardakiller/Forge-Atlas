-- Forge Atlas - the zone card: one tidy panel with everything about a zone, so nothing has to be
-- written on the map itself.
--   On a continent map it appears as you point at a zone. On a zone map it shows that zone.
--   It sits in a corner of the map (your choice), and if the mouse comes near it, it steps across
--   to the other side, so it can never cover what you're pointing at.
-- What it shows: the zone's name and whose territory it is, quest levels, fishing (for your
-- skill), its dungeons and raids with their levels, its flight masters and whether you've learned
-- them, and the boats and zeppelins that leave from it.
local ADDON, ns = ...
local U = ns.U

local WIDTH, PAD = 304, 16
local ROW = 20                                       -- the height of one row
-- One job per colour, so the card can be read at a glance:
--   headings   the theme's highlight colour (they tie the card to your theme)
--   names      warm white
--   figures    what they mean for you: quest-difficulty colours for levels; red, amber, green for
--              fishing and for flight masters; soft blue for travel; an orange "Raid" tag
--   notes      muted grey, never for anything you need to act on
-- Every one of them is at least 4.5:1 against the card's dark fill (the WCAG AA level for text).
local MUTED = U.MUTED or { 0.74, 0.71, 0.66 }
local TEXT = { 0.96, 0.94, 0.90 }
local SERIF = (U.media or "Interface\\AddOns\\ForgeLibrary\\Media\\") .. "Cardo-Bold.ttf"
local SIDE = { Alliance = { 0.50, 0.72, 1.00 }, Horde = { 1.00, 0.45, 0.38 }, Contested = { 1.00, 0.80, 0.32 }, Sanctuary = { 0.42, 0.90, 0.50 } }
local GREEN, SOFT, AMBER = { 0.40, 0.90, 0.46 }, { 0.80, 0.80, 0.84 }, { 1.00, 0.80, 0.32 }
local TRAVEL = { 0.56, 0.80, 1.00 }
local function heading()
  local c = U.Role and U.Role("highlight")
  if c then return c[1], c[2], c[3] end
  return ns.Gem()
end

local card, zone, flipped, placedAs
local lines, usedLines = {}, 0

---------------------------------------------------------------------------------------
-- What's in each zone. Worked out once: each dungeon entrance, flight master and dock is asked of
-- the game ("which zone is at this spot on the continent map?"), so nothing is typed in by hand.
---------------------------------------------------------------------------------------
local CONTINENT_MAP = { [0] = 1415, [1] = 1414 }       -- the Eastern Kingdoms, Kalimdor
local AWAY_MAP = { [2991] = 2521 }                     -- Zephras Isle: a continent of its own, with one map
local index
local function zoneAt(cont, wx, wy)
  local cm = CONTINENT_MAP[cont]
  if not cm then return end
  local x, y = ns.ToMap(cont, wx, wy, cm)
  if not x then return end
  local ok, info = pcall(C_Map.GetMapInfoAtPosition, cm, x, y)
  return ok and type(info) == "table" and info.mapID or nil
end
local function entry(id)
  local e = index[id]
  if not e then e = { dungeons = {}, flights = {}, travel = {}, books = {}, seen = {} }; index[id] = e end
  return e
end
local function build()
  index = {}
  for _, e in ipairs(ns.PLACES.instances) do
    local id = e.map or (e[1] and zoneAt(e[1], e[2], e[3]))
    if id then
      local z = entry(id)
      for _, inst in ipairs(e[4]) do
        if not z.seen[inst[2]] then z.seen[inst[2]] = true; z.dungeons[#z.dungeons + 1] = inst end
      end
    end
  end
  for _, n in pairs(ns.FLIGHTS.nodes) do
    if ns.FlightUsable(n) then
      local id = zoneAt(n[2], n[3], n[4])
      if id then local z = entry(id); z.flights[#z.flights + 1] = n end
    end
  end
  -- boats and zeppelins: listed by where they take you (the data's route names are the game's
  -- internal ones, "Menethil Ships"), one row for each place and kind
  for _, t in ipairs(ns.PLACES.transports) do
    local id = zoneAt(t[3], t[4], t[5])
    if id then
      local to = AWAY_MAP[t[6]] or zoneAt(t[6], t[7], t[8])
      local info = to and C_Map.GetMapInfo(to)
      local where = info and info.name
      if to == id then where = nil end              -- a boat within the zone (Feathermoon): its own name says more
      local z = entry(id)
      local key = "t:" .. t[1] .. ":" .. (where or t[2])
      if not z.seen[key] then
        z.seen[key] = true
        z.travel[#z.travel + 1] = { kind = t[1], text = where and ("To " .. where) or t[2] }
      end
    end
  end
  local f = UnitFactionGroup and UnitFactionGroup("player")
  for _, bk in ipairs(ns.BOOKS or {}) do
    if not bk[7] or bk[7] == f then local z = entry(bk[4]); z.books[#z.books + 1] = bk end
  end
  for _, z in pairs(index) do
    table.sort(z.dungeons, function(a, b) return (a[4] or 99) < (b[4] or 99) end)
    table.sort(z.flights, function(a, b) return a[1] < b[1] end)
    table.sort(z.travel, function(a, b) return a.text < b.text end)
  end
end

---------------------------------------------------------------------------------------
-- The card
---------------------------------------------------------------------------------------
local function levelRGB(lo)
  local c = lo and GetQuestDifficultyColor and GetQuestDifficultyColor(lo)
  if c and c.r then return c.r, c.g, c.b end
  return 1, 1, 1
end
local function make()
  if card then return card end
  local scroll = ns.Scroll and ns.Scroll()
  if not scroll then return end
  -- a child of the map window itself (not of the part that clips the map picture), so it can sit
  -- beside the window as well as inside it, and still grows and shrinks with the window
  card = CreateFrame("Frame", "ForgeAtlasCard", WorldMapFrame)
  card:SetFrameLevel(math.min(9500, scroll:GetFrameLevel() + 3200))     -- over the map's icons
  card:SetClampedToScreen(true)
  card:SetWidth(WIDTH)
  card:EnableMouse(false)                                               -- never in the way of a click
  if U.Frame then U.Frame(card, { scale = 0.5 }) end
  -- a darker wash over the frame's own fill, so every text colour has the same dark ground
  card.wash = U.Solid(card, "BACKGROUND", 2); card.wash:SetAllPoints(); card.wash:SetVertexColor(0.02, 0.02, 0.03, 0.55)
  card.title = card:CreateFontString(nil, "OVERLAY")
  card.title:SetFontObject(U.FontObj(21, "", SERIF)); card.title:SetShadowColor(0, 0, 0, 1); card.title:SetShadowOffset(1, -1.5)
  card.title:SetPoint("TOPLEFT", PAD, -PAD + 2); card.title:SetPoint("RIGHT", card, "RIGHT", -PAD, 0)
  card.title:SetJustifyH("LEFT"); card.title:SetWordWrap(false)
  card.side = U.Text(card, 11, "LEFT"); card.side:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -4)
  card.rule = U.Solid(card, "ARTWORK"); card.rule:SetHeight(2)
  card.rule:SetPoint("TOPLEFT", PAD, -62); card.rule:SetPoint("RIGHT", card, "RIGHT", -PAD, 0)
  -- the two headline figures, side by side: a caption, the figure, then what it means for you
  local function stat(x)
    local s = {}
    s.cap = U.Text(card, 11, "LEFT"); s.cap:SetPoint("TOPLEFT", x, -76)
    s.val = U.Text(card, 22, "LEFT"); s.val:SetPoint("TOPLEFT", s.cap, "BOTTOMLEFT", 0, -4)
    s.note = U.Text(card, 12, "LEFT"); s.note:SetPoint("TOPLEFT", s.val, "BOTTOMLEFT", 0, -4)
    s.note:SetWidth(WIDTH / 2 - PAD - 4); s.note:SetWordWrap(true)
    return s
  end
  card.levels, card.fish = stat(PAD), stat(WIDTH / 2 + 6)
  card.levels.cap:SetText(U.Caps and U.Caps("Quest levels") or "QUEST LEVELS")
  card.fish.cap:SetText(U.Caps and U.Caps("Fishing skill") or "FISHING SKILL")
  card:Hide()
  return card
end
-- a row lower down the card
local function row()
  usedLines = usedLines + 1
  local l = lines[usedLines]
  if not l then
    l = { left = U.Text(card, 13, "LEFT"), right = U.Text(card, 13, "RIGHT"), head = U.Text(card, 11, "LEFT"),
      icon = card:CreateTexture(nil, "ARTWORK", nil, 1), rule = U.Solid(card, "ARTWORK"),
      back = card:CreateTexture(nil, "ARTWORK", nil, 0) }
    l.icon:SetSize(15, 15); l.rule:SetHeight(1)
    -- a pale disc behind a dark picture (the zeppelin's), so it reads on the dark card
    l.back:SetTexture("Interface\\AddOns\\" .. (ns.ADDON or "ForgeAtlas") .. "\\Media\\Disc"); l.back:SetSize(19, 19)
    l.back:SetPoint("CENTER", l.icon, "CENTER"); l.back:SetVertexColor(0.90, 0.84, 0.70, 0.95)
    lines[usedLines] = l
  end
  l.left:Hide(); l.right:Hide(); l.head:Hide(); l.icon:Hide(); l.rule:Hide(); l.back:Hide()
  if l.para then l.para:Hide() end
  return l
end
-- a section heading, with a fine line running on from it to the card's edge
local function section(y, text)
  y = y + 12
  local l = row()
  local r, g, b = heading()
  l.head:ClearAllPoints(); l.head:SetPoint("TOPLEFT", PAD, -y)
  l.head:SetText(U.Caps and U.Caps(text) or text:upper()); l.head:SetTextColor(r, g, b); l.head:Show()
  l.rule:ClearAllPoints(); l.rule:SetPoint("LEFT", l.head, "RIGHT", 10, 0); l.rule:SetPoint("RIGHT", card, "RIGHT", -PAD, 0)
  l.rule:SetVertexColor(r, g, b, 0.28); l.rule:Show()
  return y + 20
end
-- a small picture, a name, and its figure on the right. dim: an entry you can't use yet
local function item(y, atlas, file, name, value, vc, dim, pale)
  local l = row()
  l.back:SetShown(pale and true or false)
  l.icon:ClearAllPoints(); l.icon:SetPoint("TOPLEFT", PAD, -y + 1)
  ns.Look(l.icon, atlas, file); l.icon:SetDesaturated(dim and true or false); l.icon:SetAlpha(dim and 0.8 or 1); l.icon:Show()
  l.right:ClearAllPoints(); l.right:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -y)
  l.right:SetText(value or ""); l.right:SetTextColor(vc[1], vc[2], vc[3]); l.right:Show()
  l.left:ClearAllPoints(); l.left:SetPoint("TOPLEFT", PAD + 22, -y); l.left:SetPoint("RIGHT", l.right, "LEFT", -10, 0)
  l.left:SetText(name)
  if dim then l.left:SetTextColor(SOFT[1], SOFT[2], SOFT[3]) else l.left:SetTextColor(TEXT[1], TEXT[2], TEXT[3]) end
  l.left:Show()
  return y + ROW
end

-- a paragraph that wraps (the herb and ore lists)
local function para(y, text)
  local l = row()
  l.para = l.para or U.Text(card, 13, "LEFT")
  l.para:ClearAllPoints(); l.para:SetPoint("TOPLEFT", PAD, -y); l.para:SetWidth(WIDTH - PAD * 2)
  l.para:SetWordWrap(true); if l.para.SetSpacing then l.para:SetSpacing(3) end
  l.para:SetText(text); l.para:SetTextColor(TEXT[1], TEXT[2], TEXT[3]); l.para:Show()
  local h = l.para.GetStringHeight and l.para:GetStringHeight() or 16
  if not h or h < 14 then h = 16 end
  return y + h + 4
end
-- "Kingsblood 125   Liferoot 150": each name with the skill it needs, red while yours is too low
local NBSP = "\194\160"
local function gatherText(names, skills, mine)
  local parts = {}
  for _, name in ipairs(names) do
    local need = skills[name] or 0
    local col = (mine and mine < need) and "|cffff6b5e" or "|cfff5f0e6"
    -- (non-breaking spaces inside an entry, so a name and its number never split across two lines)
    parts[#parts + 1] = col .. name:gsub(" ", NBSP) .. "|r" .. NBSP .. "|cffbdb5a8" .. need .. "|r"
  end
  return table.concat(parts, "   ")
end
local TAXI = { "Taxi_Frame_Green", "Interface\\TaxiFrame\\UI-Taxi-Icon-Green" }
local function fill(id)
  local info = C_Map.GetMapInfo(id)
  if not (info and info.name) then return false end
  if not index then build() end
  local z = index[id]
  local lv, base, side = ns.LEVELS[id], ns.FISHING[id], ns.FACTIONS[id]
  -- herbs and ores: for the gathering professions this character has (or for everyone, if switched on)
  local herbs, ores, herbSkill, oreSkill
  if ns.db.gather then
    herbSkill, oreSkill = ns.Skill(182), ns.Skill(186)
    if herbSkill or ns.db.gatherAll then herbs = ns.HERBS and ns.HERBS[id] end
    if oreSkill or ns.db.gatherAll then ores = ns.ORES and ns.ORES[id] end
  end
  if not (z or lv or base or side) then return false end        -- nothing worth a card (open sea, a map with no data)

  local t = ns.Theme()
  local plate = t.plate or t.value or { 1, 0.86, 0.5 }
  local hr, hg, hb = heading()
  card.title:SetText(info.name); card.title:SetTextColor(plate[1], plate[2], plate[3])
  if side then
    local c = SIDE[side] or MUTED
    local words = side == "Sanctuary" and side or (side .. " territory")
    card.side:SetText(U.Caps and U.Caps(words) or words:upper()); card.side:SetTextColor(c[1], c[2], c[3])
  else card.side:SetText("") end
  card.rule:SetVertexColor(hr, hg, hb, 0.55)
  card.levels.cap:SetTextColor(hr, hg, hb); card.fish.cap:SetTextColor(hr, hg, hb)

  -- quest levels, and where you stand against them
  local mine = UnitLevel and UnitLevel("player")
  if lv then
    card.levels.val:SetText(lv[1] .. " - " .. lv[2]); card.levels.val:SetTextColor(ns.RangeRGB(lv[1], lv[2]))
    local word = ""
    if mine and not ns.IsSecret(mine) then
      word = (mine < lv[1] and "Above you") or (mine > lv[2] and "Below you") or "Right for you"
      word = word .. " (level " .. mine .. ")"
    end
    card.levels.note:SetText(word); card.levels.note:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
  else
    card.levels.val:SetText("-"); card.levels.val:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
    card.levels.note:SetText("No quest range"); card.levels.note:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
  end
  -- fishing: the skill to fish here as the figure; underneath, when nothing gets away, or how you'd do
  local skill = ns.FishingSkill()
  if base then
    card.fish.val:SetText(tostring(math.max(base, 1))); card.fish.val:SetTextColor(ns.FishRGB(base, skill))
    if skill then
      local word = (skill < base and "too low to fish here") or (skill >= base + 95 and "nothing gets away") or ("some escape until " .. (base + 95))
      card.fish.note:SetText("Yours is " .. skill .. ": " .. word); card.fish.note:SetTextColor(ns.FishRGB(base, skill))
    else
      card.fish.note:SetText("None escape at " .. (base + 95)); card.fish.note:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
    end
  else
    card.fish.val:SetText("-"); card.fish.val:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
    card.fish.note:SetText(lv and "Not known for this zone" or ""); card.fish.note:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
  end

  for i = 1, usedLines do local l = lines[i]; l.left:Hide(); l.right:Hide(); l.head:Hide(); l.icon:Hide(); l.rule:Hide(); l.back:Hide(); if l.para then l.para:Hide() end end
  usedLines = 0
  local y = 150
  local waters = base and ns.FISHING_AREAS[id]
  if waters then
    y = section(y, "Harder waters")
    for _, area in ipairs(waters) do
      for _, areaID in ipairs(area[2]) do
        local name = C_Map.GetAreaInfo and C_Map.GetAreaInfo(areaID)
        if name then y = item(y, nil, "Interface\\Icons\\Trade_Fishing", name, tostring(area[1]), { ns.FishRGB(area[1], skill) }) end
      end
    end
  end
  if z and #z.dungeons > 0 then
    y = section(y, "Dungeons and raids")
    for _, inst in ipairs(z.dungeons) do
      local range = inst[4] and (inst[4] == inst[5] and tostring(inst[4]) or (inst[4] .. " - " .. inst[5])) or ""
      local name = inst[2]
      if inst[3] then name = name .. "  |cffff9e42Raid|r" end
      y = item(y, inst[3] and "raid" or "dungeon", "Interface\\Icons\\INV_Misc_Key_03", name, range, { levelRGB(inst[4]) })
    end
  end
  if herbs then
    y = section(y, herbSkill and ("Herbs  -  your herbalism " .. herbSkill) or "Herbs")
    y = para(y, gatherText(herbs, ns.HERB_SKILL, herbSkill))
  end
  if ores then
    y = section(y, oreSkill and ("Ores  -  your mining " .. oreSkill) or "Ores")
    y = para(y, gatherText(ores, ns.ORE_SKILL, oreSkill))
  end
  if z and #z.books > 0 and ns.db.books then
    y = section(y, "Profession books and quests")
    for _, bk in ipairs(z.books) do
      local skill = ns.Skill(bk[8])
      local ready = skill and skill >= bk[9]
      local name = (ns.SKILL_NAMES[bk[8]] or "") .. " " .. bk[9]
      y = item(y, nil, bk[11] == "book" and "Interface\\Icons\\INV_Misc_Book_09" or "Interface\\Icons\\INV_Misc_Note_01",
        bk[1]:gsub(" %(.+%)$", ""), name, ready and GREEN or (skill and AMBER or SOFT))
      y = item(y - 2, nil, nil, "|cffbdb5a8" .. bk[2] .. ", " .. bk[3] .. "|r", "", SOFT) - 2
    end
  end
  if z and #z.flights > 0 then
    y = section(y, "Flight masters")
    for _, n in ipairs(z.flights) do
      local name = n[1]:match("^%s*([^,]+)") or n[1]
      if ns.FlightLearned(n) then y = item(y, TAXI[1], TAXI[2], name, "Learned", GREEN)
      elseif ns.FlightChecked(n) then y = item(y, TAXI[1], TAXI[2], name, "Not learned", SOFT, true)
      else y = item(y, TAXI[1], TAXI[2], name, "Not checked", AMBER, true) end
    end
  end
  if z and #z.travel > 0 then
    y = section(y, "Boats and zeppelins")
    for _, tr in ipairs(z.travel) do
      if tr.kind == "zeppelin" then y = item(y, "vehicle-air-horde", "Interface\\Icons\\INV_Misc_EngGizmos_03", tr.text, "Zeppelin", TRAVEL, false, true)
      else y = item(y, "Ships_CargoShip-Map", "Interface\\Icons\\INV_Misc_Anchor", tr.text, tr.kind == "airship" and "Airship" or "Boat", TRAVEL) end
    end
  end
  card:SetHeight(y + PAD - 4)
  return true
end

-- Where it sits.
--   The windowed map is small, so the card docks beside the window (left if there's room on screen,
--   otherwise right) and covers none of the map.
--   The full-screen map has no "beside", so the card sits in your chosen corner of the map, and
--   steps across to the other side while the mouse is near. The same happens on a windowed map with
--   no room either side, with the card drawn smaller so it takes up less of the map.
-- The card's size follows the map's: full size on a map about 1500 wide (a full-screen map), and
-- smaller in step with a smaller map, down to the smallest size its text can still be read at.
local FULL_AT, SMALLEST = 1500, 0.68
local function fit()
  local scroll = ns.Scroll()
  local sw = scroll and scroll:GetWidth() or 0
  if sw <= 0 then return 1 end
  return math.max(SMALLEST, math.min(1, sw / FULL_AT)) / (ns.WindowScale and ns.WindowScale() or 1)
end
local function dock()
  local map = WorldMapFrame
  if not ns.db.cardBeside then return "IN" end
  if map.IsMaximized and map:IsMaximized() then return "IN" end
  local eff, ui = map:GetEffectiveScale(), UIParent:GetEffectiveScale()
  local left, right = map:GetLeft(), map:GetRight()
  if not (left and right and eff and ui and ui > 0) then return "IN" end
  local need = (WIDTH * fit() + 44) * eff / ui            -- the card, its frame and a gap, in screen units
  if left * eff / ui >= need then return "LEFT" end
  if UIParent:GetWidth() - right * eff / ui >= need then return "RIGHT" end
  return "IN"
end
function ns.PlaceCard()
  if not (card and card:IsShown()) then return end
  local scroll = ns.Scroll()
  local mode = dock()
  if mode ~= "IN" then
    local scale = fit()
    local key = mode .. math.floor(scale * 100)
    if key == placedAs then return end
    placedAs = key
    card:SetScale(scale)
    card:ClearAllPoints()
    if mode == "LEFT" then card:SetPoint("TOPRIGHT", WorldMapFrame, "TOPLEFT", -30 / scale, -4 / scale)
    else card:SetPoint("TOPLEFT", WorldMapFrame, "TOPRIGHT", 30 / scale, -4 / scale) end
    return
  end
  if card:IsMouseOver(16, -16, -16, 16) then flipped = not flipped end
  local corner = ns.db.cardCorner or "BOTTOMLEFT"
  local top = corner:find("TOP") and true or false
  local left = (corner:find("LEFT") and true or false) ~= (flipped and true or false)
  local scale = fit()
  local key = (top and "T" or "B") .. (left and "L" or "R") .. (ns.db.coords and "1" or "0") .. math.floor(scale * 100)
  if key == placedAs then return end
  placedAs = key
  card:SetScale(scale)
  local point = (top and "TOP" or "BOTTOM") .. (left and "LEFT" or "RIGHT")
  -- clear of the bar along the bottom, and of the game's quest-log arrow in the bottom-right corner
  local y = top and -14 or ((ns.db.coords and 24 or 0) + (left and 14 or 30))
  card:ClearAllPoints()
  card:SetPoint(point, scroll, point, (left and 14 or -14) / scale, y / scale)
end

-- the zone to show (nothing: put the card away)
function ns.SetCardZone(id)
  if not (ns.db and ns.db.card) then id = nil end
  if id == zone and (id == nil or (card and card:IsShown())) then return end
  zone = id
  if not id then if card then card:Hide() end; return end
  if not make() then return end
  local ok, shown = pcall(fill, id)
  if not (ok and shown) then card:Hide(); return end
  local was = card:IsShown()
  card:Show()
  if not was then
    placedAs = nil
    if UIFrameFadeIn then UIFrameFadeIn(card, 0.12, 0, 1) end
  end
  ns.PlaceCard()
end
-- something it shows has changed (a flight master learned, a setting, the theme)
function ns.RefreshCard()
  local id = zone
  zone = nil
  placedAs = nil
  if id then ns.SetCardZone(id) end
end
