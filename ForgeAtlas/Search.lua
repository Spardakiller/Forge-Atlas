-- Forge Atlas - search: type a few letters of a zone, dungeon, raid, flight master, trainer or one of your
-- markers, and the map jumps there. For a place (not a whole zone) the arrow points to it too.
--   The Search button on the map's bar opens it; Enter takes the top result, Escape closes it.
--   /fatlas find scarlet does the same from chat.
-- Everything it searches is what Forge Atlas already knows: nothing new is stored.
local ADDON, ns = ...
local U = ns.U

local MUTED = U.MUTED or { 0.74, 0.71, 0.66 }
local TEXT = { 0.96, 0.94, 0.90 }
local CONTINENT_MAP = { [0] = 1415, [1] = 1414 }
local ROWS, ROW_H, WIDTH = 8, 24, 320

local index
local function build()
  index = {}
  for id, lv in pairs(ns.LEVELS or {}) do
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(id)
    local name = info and info.name
    if type(name) == "string" and name ~= "" and not ns.IsSecret(name) then
      index[#index + 1] = { name = name, kind = "Zone  " .. lv[1] .. "-" .. lv[2], map = id, zone = true }
    end
  end
  for _, e in ipairs(ns.PLACES and ns.PLACES.instances or {}) do
    for _, inst in ipairs(e[4]) do
      local range = inst[4] and (inst[4] == inst[5] and tostring(inst[4]) or (inst[4] .. "-" .. (inst[5] or inst[4]))) or ""
      index[#index + 1] = { name = inst[2], kind = (inst[3] and "Raid  " or "Dungeon  ") .. range, cont = e[1], wx = e[2], wy = e[3], map = e.map, x = e.map and e[2], y = e.map and e[3] }
    end
  end
  for _, n in pairs(ns.FLIGHTS and ns.FLIGHTS.nodes or {}) do
    if not ns.FlightUsable or ns.FlightUsable(n) then
      index[#index + 1] = { name = n[1], kind = "Flight master", cont = n[2], wx = n[3], wy = n[4] }
    end
  end
  for kind, zones in pairs({ Rare = ns.RARES or {}, Treasure = ns.TREASURES or {} }) do
    for map, list in pairs(zones) do
      for _, e in ipairs(list) do
        if ns.RareForMe(e) then index[#index + 1] = { name = e[2], kind = kind, map = map, x = e[3][1] / 100, y = e[3][2] / 100, rare = e } end
      end
    end
  end
  for map, list in pairs(ns.TRAINERS or {}) do
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(map)
    local place = info and info.name
    if type(place) ~= "string" or ns.IsSecret(place) then place = "" end
    for _, t in ipairs(list) do
      if ns.TrainerForMe(t) then
        local what = ns.TrainerSkill(t[1])
        index[#index + 1] = { name = t[2], kind = what .. (place ~= "" and ", " .. place or ""), map = map, x = t[4] / 100, y = t[5] / 100, mob = t[2],
          words = (what .. " trainer " .. t[2] .. " " .. (t[3] or "") .. " " .. place):lower() }
      end
    end
  end
  table.sort(index, function(a, b) return a.name < b.name end)
end
-- "tailoring trainer ironforge": every word has to fit. The nearest to you come first.
local function trainers(q, out)
  local hits, had = {}, {}
  local here, mx, my
  if ns.WhereAmI then here, mx, my = ns.WhereAmI() end
  for _, e in ipairs(out) do had[e] = true end
  for _, e in ipairs(index) do
    if e.words and not had[e] then
      local fits = true
      for w in q:gmatch("%S+") do if not e.words:find(w, 1, true) then fits = false; break end end
      if fits then
        local ok, cont, v = pcall(C_Map.GetWorldPosFromMapPos, e.map, CreateVector2D(e.x, e.y))
        local wx, wy = ns.XY(ok and v or nil)
        hits[#hits + 1] = { e, wx and mx and cont == here and (wx - mx) ^ 2 + (wy - my) ^ 2 or math.huge }
      end
    end
  end
  table.sort(hits, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1].name < b[1].name end)
  for _, h in ipairs(hits) do out[#out + 1] = h[1] end
end
-- the best matches: names that start with what you typed first, then names that contain it
function ns.Find(text)
  if not index then build() end
  local q = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local first, rest = {}, {}
  if q == "" then return first end
  local function try(e)
    local at = e.name:lower():find(q, 1, true)
    if at == 1 then first[#first + 1] = e elseif at then rest[#rest + 1] = e end
  end
  for _, m in ipairs(ns.Markers and ns.Markers() or {}) do
    try({ name = m.name, kind = "Your marker", cont = m.cont, wx = m.wx, wy = m.wy })
  end
  for _, e in ipairs(index) do try(e) end
  for _, e in ipairs(rest) do first[#first + 1] = e end
  if #q > 2 then trainers(q, first) end
  return first
end
-- show a result: open its map, and for a place point the arrow at it
function ns.GoTo(e)
  if not (e and WorldMapFrame) then return end
  if not WorldMapFrame:IsShown() and ns.ToggleMap then ns.ToggleMap() end
  local map, cont, wx, wy = e.map, e.cont, e.wx, e.wy
  local near = e.rare and ns.RareTarget(e.rare, e.map)    -- a rare or treasure: its spot nearest you
  if near then cont, wx, wy = near.cont, near.x, near.y
  elseif e.x and e.map then                                   -- given as a spot on its zone's own map
    local ok, c, v = pcall(C_Map.GetWorldPosFromMapPos, e.map, CreateVector2D(e.x, e.y))
    local a, b = ns.XY(ok and v or nil)
    if a and c and not ns.IsSecret(c) then cont, wx, wy = c, a, b else cont = nil end
  elseif cont and not map then                            -- given in world yards: which zone is that in?
    local cm = CONTINENT_MAP[cont]
    local x, y
    if cm then x, y = ns.ToMap(cont, wx, wy, cm) end
    if x then
      local ok, info = pcall(C_Map.GetMapInfoAtPosition, cm, x, y)
      map = (ok and type(info) == "table" and info.mapID) or cm
    else
      map = cm
    end
  end
  if map and WorldMapFrame.SetMapID then pcall(WorldMapFrame.SetMapID, WorldMapFrame, map) end
  if not e.zone and cont and wx and ns.GuideTo then
    ns.GuideTo({ name = e.name, cont = cont, x = wx, y = wy, mob = near and near.mob or e.mob, trainer = e.words and true or nil })
    ns.Say(e.name .. ": shown on the map, and the arrow is pointing to it (right-click the arrow to put it away).")
  end
end

---------------------------------------------------------------------------------------
-- The search box
---------------------------------------------------------------------------------------
local box, results = nil, {}
local function fill()
  results = ns.Find(box.edit:GetText() or "")
  local shown = math.min(#results, ROWS)
  for i = 1, ROWS do
    local r, e = box.rows[i], results[i]
    if e then
      r.name:SetText(e.name); r.kind:SetText(e.kind); r.entry = e; r:Show()
    else
      r.entry = nil; r:Hide()
    end
  end
  local typed = (box.edit:GetText() or "") ~= ""
  box.hint:SetShown(not typed)
  box.none:SetShown(typed and shown == 0)
  box.none:SetText("Nothing found. Try part of a zone, dungeon or rare's name, or \"cooking trainer\".")
  box:SetHeight(46 + (shown > 0 and shown * ROW_H + 6 or (typed and 44 or 0)))
end
local function close() if box then box:Hide() end end
local function make(anchor)
  box = CreateFrame("Frame", "ForgeAtlasSearch", WorldMapFrame)
  box:SetFrameStrata("DIALOG"); box:SetWidth(WIDTH); box:EnableMouse(true); box:SetClampedToScreen(true)
  box:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 8)
  if U.Frame then U.Frame(box, { scale = 0.5 }) end
  box.wash = U.Solid(box, "BACKGROUND", 2); box.wash:SetAllPoints(); box.wash:SetVertexColor(0.02, 0.02, 0.03, 0.72)
  box.field = U.Solid(box, "ARTWORK"); box.field:SetPoint("TOPLEFT", 10, -10); box.field:SetPoint("TOPRIGHT", -10, -10)
  box.field:SetHeight(26); box.field:SetVertexColor(1, 1, 1, 0.08)
  local edit = CreateFrame("EditBox", nil, box)
  edit:SetPoint("TOPLEFT", 18, -10); edit:SetPoint("TOPRIGHT", -18, -10); edit:SetHeight(26)
  edit:SetAutoFocus(true); edit:SetMaxLetters(40)
  if U.FontObj then edit:SetFontObject(U.FontObj(14)) end
  edit:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
  edit:SetScript("OnTextChanged", function() fill() end)
  edit:SetScript("OnEscapePressed", close)
  edit:SetScript("OnEnterPressed", function() local e = results[1]; close(); if e then ns.GoTo(e) end end)
  box.edit = edit
  box.hint = U.Text(box, 13, "LEFT"); box.hint:SetPoint("LEFT", edit, "LEFT", 0, 0)
  box.hint:SetTextColor(MUTED[1], MUTED[2], MUTED[3]); box.hint:SetText("Search zones, dungeons, trainers, markers")
  box.none = U.Text(box, 12, "LEFT"); box.none:SetPoint("TOPLEFT", 18, -46); box.none:SetWidth(WIDTH - 36)
  box.none:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
  box.rows = {}
  for i = 1, ROWS do
    local r = CreateFrame("Button", nil, box)
    r:SetPoint("TOPLEFT", 10, -42 - (i - 1) * ROW_H); r:SetPoint("TOPRIGHT", -10, -42 - (i - 1) * ROW_H); r:SetHeight(ROW_H)
    r.glow = U.Solid(r, "BACKGROUND"); r.glow:SetAllPoints(); r.glow:SetVertexColor(1, 1, 1, 0.10); r.glow:Hide()
    r.name = U.Text(r, 13, "LEFT"); r.name:SetPoint("LEFT", 8, 0); r.name:SetWidth(WIDTH - 150); r.name:SetWordWrap(false)
    r.name:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
    r.kind = U.Text(r, 11, "RIGHT"); r.kind:SetPoint("RIGHT", -8, 0); r.kind:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
    r:SetScript("OnEnter", function(self) self.glow:Show() end)
    r:SetScript("OnLeave", function(self) self.glow:Hide() end)
    r:SetScript("OnClick", function(self) local e = self.entry; close(); if e then ns.GoTo(e) end end)
    box.rows[i] = r
  end
  box:SetScript("OnHide", function() edit:SetText(""); edit:ClearFocus() end)
end
function ns.ToggleSearch(anchor)
  if box and box:IsShown() then close(); return end
  if not box then make(anchor or ForgeAtlasBar or WorldMapFrame) end
  box:SetScale(1 / (ns.WindowScale and ns.WindowScale() or 1))
  box:Show(); box.edit:SetText(""); box.edit:SetFocus(); fill()
end
-- /fatlas find <words>: straight to the top result
function ns.FindAndGo(text)
  local list = ns.Find(text)
  if #list == 0 then ns.Say("nothing found for \"" .. tostring(text) .. "\"."); return end
  ns.GoTo(list[1])
  if list[1].zone then ns.Say(list[1].name .. ": shown on the map.") end
end
