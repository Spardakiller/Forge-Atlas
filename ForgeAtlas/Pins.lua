-- Forge Atlas - the icons Forge Atlas adds to the map:
--   flight masters   every one your character can use: learned in colour, the rest grey. Point at
--                    one to see where it flies direct, drawn along the real flight lines.
--   dungeons, raids  each entrance, with its level range underneath (coloured like quest levels)
--   boats, zeppelins each dock, with where it sails
-- Two looks, by how crowded the map is:
--   continent maps   small plain icons and no words, so dozens of them stay readable. The details
--                    are in the zone card (Card.lua) and each icon's tooltip.
--   zone maps        each icon on a dark disc with a ring, named underneath. The ring's colour
--                    means something: green a flight master you've learned, grey one you haven't,
--                    gold a dungeon, raid or dock.
--
-- How "learned" is known: the game only says which flight paths you have while you're talking to
-- a flight master. So each time you open a flight master's map, the list is read and remembered
-- for that character. Until you've done that once on a continent, its flight masters show grey
-- and say "not checked yet" rather than guessing.
--
-- The icons are our own small frames laid on the map picture, so they move and zoom with it.
-- Blizzard's own icon system isn't used, which keeps its protected code untouched.
local ADDON, ns = ...
local U = ns.U

local F, P = ns.FLIGHTS, ns.PLACES
local layer                     -- sits over the map picture; every icon and line is its child
local pins, used = {}, 0        -- the icons, reused from map to map
local lineSets = {}             -- every group of lines on the map (hover routes, the planned route)
local flightPins = {}           -- node id -> its icon on the map being shown
local counts = { known = 0, all = 0, unchecked = false }
local side, class

function ns.FlightCount() return counts.known, counts.all, counts.unchecked end

---------------------------------------------------------------------------------------
-- What this character has learned
---------------------------------------------------------------------------------------
local function usable(n)
  if not side then return false end
  if bit.band(n[5], side) == 0 then return false end
  return not n[6] or n[6] == class
end
local function learned(n) return ns.char and ns.char.flights[n[1]] and true or false end
local function checked(n) return ns.char and ns.char.checked[n[2]] and true or false end
ns.FlightUsable, ns.FlightLearned, ns.FlightChecked = usable, learned, checked

-- the kinds of stop a flight master's map lists that you have. DISTANT is one a flight only
-- passes through, which you haven't learned.
local localNames                -- (defined just below: names in the game's own language)
local HAVE = { CURRENT = true, REACHABLE = true, UNREACHABLE = true }
local byName
local function onTaxiMap()
  if not (ns.char and NumTaxiNodes and TaxiNodeName and TaxiNodeGetType) then return end
  if not byName then
    byName = {}
    for _, n in pairs(F.nodes) do if usable(n) then byName[n[1]] = n end end
  end
  localNames()
  local seen, here = {}, nil
  for i = 1, NumTaxiNodes() do
    local name, kind = TaxiNodeName(i), TaxiNodeGetType(i)
    if type(name) == "string" and name ~= "" and not ns.IsSecret(name) then
      if HAVE[kind] then seen[name] = true
      elseif kind == "DISTANT" and seen[name] == nil then seen[name] = false end
      if kind == "CURRENT" then here = name end
    end
  end
  for name, have in pairs(seen) do ns.char.flights[name] = have or nil end
  -- the continent this flight master is on has now been checked
  local n = here and byName[here]
  if not n then for name in pairs(seen) do n = n or byName[name] end end
  if n then ns.char.checked[n[2]] = true end
  if ns.Redraw then ns.Redraw() end
end

-- names in the game's own language (the data is English): the game lists each flight master by
-- id, so other languages match what a flight master's map calls them
local named
function localNames()
  if named or not (C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap) then return end
  named = true
  for _, mapID in ipairs({ 1414, 1415 }) do            -- Kalimdor, the Eastern Kingdoms
    local ok, list = pcall(C_TaxiMap.GetTaxiNodesForMap, mapID)
    if ok and type(list) == "table" then
      for _, info in ipairs(list) do
        local n = type(info) == "table" and info.nodeID and F.nodes[info.nodeID]
        if n and type(info.name) == "string" and info.name ~= "" and not ns.IsSecret(info.name) then n[1] = info.name end
      end
    end
  end
end

-- one-off: if OpenMap is still installed, take over the flight masters it had already remembered
-- for this character, so nothing has to be re-learned at a flight master
local function importOpenMap()
  local c = ns.char
  if not c or c.imported then return end
  local om = type(OpenMapCharDB) == "table" and OpenMapCharDB.worldmap
  local known = type(om) == "table" and om.flightsKnown
  if type(known) ~= "table" or not next(known) then return end
  c.imported = true
  local index = {}
  for _, n in pairs(F.nodes) do index[n[1]] = n end
  for name, have in pairs(known) do
    if have == true and type(name) == "string" then
      c.flights[name] = true
      local n = index[name]
      if n then c.checked[n[2]] = true end
    end
  end
end

---------------------------------------------------------------------------------------
-- The icons
---------------------------------------------------------------------------------------
local function ensureLayer()
  if layer then return layer end
  local canvas = ns.Canvas()
  if not canvas then return end
  layer = CreateFrame("Frame", "ForgeAtlasLayer", canvas)
  layer:SetAllPoints(canvas)
  layer:SetFrameLevel(math.min(9000, canvas:GetFrameLevel() + 2500))
  return layer
end

local MEDIA = "Interface\\AddOns\\" .. (ns.ADDON or "ForgeAtlas") .. "\\Media\\"
local RING = { gold = { 0.86, 0.68, 0.32 }, learned = { 0.36, 0.86, 0.42 }, grey = { 0.56, 0.56, 0.6 } }
local placeOne
local function pinEnter(self)
  self.hover = true; placeOne(self)
  self.ring:SetAlpha(1); self.shadow:SetVertexColor(0, 0, 0, 0.8)
  if self.enter then self.enter(self) end
end
local function pinLeave(self)
  self.hover = nil; placeOne(self)
  self.shadow:SetVertexColor(0, 0, 0, 0.55)
  GameTooltip:Hide()
  if self.leave then self.leave(self) end
end
local function pinClick(self, button) if self.click then self.click(self, button) end end
local function newPin()
  local p = CreateFrame("Frame", nil, layer)
  p.shadow = p:CreateTexture(nil, "BACKGROUND", nil, 0); p.shadow:SetTexture(MEDIA .. "Disc")
  p.shadow:SetPoint("TOPLEFT", -2, 2); p.shadow:SetPoint("BOTTOMRIGHT", 2, -2); p.shadow:SetVertexColor(0, 0, 0, 0.55)
  p.disc = p:CreateTexture(nil, "BACKGROUND", nil, 1); p.disc:SetTexture(MEDIA .. "Disc"); p.disc:SetAllPoints()
  p.icon = p:CreateTexture(nil, "ARTWORK"); p.icon:SetPoint("CENTER")
  p.ring = p:CreateTexture(nil, "OVERLAY"); p.ring:SetTexture(MEDIA .. "Ring"); p.ring:SetAllPoints()
  p.label = U.Text(p, 12, "CENTER", "OVERLAY", "OUTLINE"); p.label:SetPoint("TOP", p, "BOTTOM", 0, -1)
  p.sub = U.Text(p, 11, "CENTER", "OVERLAY", "OUTLINE"); p.sub:SetPoint("TOP", p.label, "BOTTOM", 0, -1)
  p:SetScript("OnEnter", pinEnter); p:SetScript("OnLeave", pinLeave); p:SetScript("OnMouseUp", pinClick)
  return p
end
-- the size picked in the settings (#17). Bigger grows the names with the icons; smaller shrinks only
-- the icons, because names any smaller than usual are hard to read.
function ns.IconScale() return math.max(0.6, math.min(2, tonumber(ns.db and ns.db.iconSize) or 1)) end
local function nameSize() return 1 / math.min(1, ns.IconScale()) end
function ns.NameLine() return 13 * nameSize() end                  -- a line of a name, in an icon's own units
local function fitFont(p)
  local n = nameSize()
  if p.fontAt == n then return end
  p.fontAt = n
  p.label:SetFontObject(U.FontObj(12 * n, "OUTLINE")); p.sub:SetFontObject(U.FontObj(11 * n, "OUTLINE"))
end
local function takePin(x, y)
  used = used + 1
  local p = pins[used]
  if not p then p = newPin(); pins[used] = p end
  p.x, p.y, p.enter, p.leave, p.node, p.click, p.hover, p.target, p.book = x, y, nil, nil, nil, nil, nil, nil, nil
  p.label:SetText(""); p.sub:SetText(""); p:SetAlpha(1); p.marker = nil; p.exit = nil; p.rare = nil; p.trainers = nil
  p.gather, p.stop, p.zoneMark, p.number, p.map = nil, nil, nil, nil, nil
  if p.icon.SetRotation then p.icon:SetRotation(0) end
  fitFont(p); p.label:ClearAllPoints(); p.label:SetPoint("TOP", p, "BOTTOM", 0, -1); p.label:Show(); p.sub:Show(); p.box = nil
  p:Show()
  return p
end
-- an icon at a spot on the map (0..1 across and down). plain: just the icon over a soft shadow
-- (continent maps); otherwise on its disc with a ring
local function addPin(x, y, size, atlas, file, plain)
  local p = takePin(x, y)
  p.plain = plain
  p:EnableMouse(true)
  p:SetSize(size, size)
  p.disc:SetShown(not plain); p.ring:SetShown(not plain)
  p.disc:SetVertexColor(0.05, 0.05, 0.06, 0.94)
  p.ring:SetVertexColor(RING.gold[1], RING.gold[2], RING.gold[3]); p.ring:SetAlpha(1)
  local inner = plain and size or size * 0.72
  p.icon:SetSize(inner, inner)
  ns.Look(p.icon, atlas, file)
  p.icon:SetDesaturated(false); p.icon:SetVertexColor(1, 1, 1); p.icon:SetAlpha(1)
  return p
end
-- a dark picture (the zeppelin's) gets a pale disc under it on every map, or it's lost on the art
local function paleDisc(p)
  p.disc:Show(); p.disc:SetVertexColor(0.90, 0.84, 0.70, 0.95)
  local inner = p:GetWidth() * 0.72
  p.icon:SetSize(inner, inner)
end

-- icons keep their size on screen while the map zooms: the map picture is scaled by the zoom, so
-- each icon is scaled by the opposite amount, and its spot worked out in its own units
-- one icon at its spot. An icon you're pointing at is drawn a quarter larger.
local function at(p, w, h) return p.x * w + (p.ox or 0), p.y * h + (p.oy or 0) end      -- (ox, oy: moved aside, below)
local function place(p, cs, w, h)
  local x, y = at(p, w, h)
  local k = (p.hover and 1.25 or 1) * ns.IconScale() / cs
  p:SetScale(k)
  p:ClearAllPoints()
  p:SetPoint("CENTER", layer, "TOPLEFT", x / k, -y / k)
end
---------------------------------------------------------------------------------------
-- Room for others (1.22.1). Other addons put their own markers on the map, nearly all of them with the
-- shared HereBeDragons library. Ours used to lie on top of them and could hide them completely. Theirs
-- stay where they are and ours move aside, and names keep clear of theirs and of the quest icons.
-- Only read, never changed. With more than MANY (a gathering addon, say) there's no room to make.
---------------------------------------------------------------------------------------
local GUEST, MANY = "HereBeDragonsPinsTemplate", 40
local function value(v) if type(v) == "number" and not ns.IsSecret(v) then return v end end
-- each one as { across, down, half the width, half the height }, in the map's own units
function ns.Guests(w, h)
  local out, map = {}, WorldMapFrame
  if not (map and map.EnumeratePinsByTemplate) then return out end
  for pin in map:EnumeratePinsByTemplate(GUEST) do
    local x, y, icon = value(pin.normalizedX), value(pin.normalizedY), pin.icon
    if x and y and icon and pin:IsShown() and icon:IsShown() then
      local s = (value(pin:GetScale()) or 1) * (value(icon:GetScale()) or 1) / 2
      local iw, ih = (value(icon:GetWidth()) or 0) * s, (value(icon:GetHeight()) or 0) * s
      if iw > 0 and ih > 0 then out[#out + 1] = { x * w, y * h, iw, ih } end
      if #out > MANY then return {} end
    end
  end
  return out
end
-- for /fatlas status: told apart, "none sent" is the other addon's side, "hidden" is the map's
function ns.GuestReport()
  local all, seen, map = 0, 0, WorldMapFrame
  if not (map and map.EnumeratePinsByTemplate) then return "can't tell" end
  for pin in map:EnumeratePinsByTemplate(GUEST) do
    all = all + 1
    if pin.icon and pin:IsVisible() and pin.icon:IsVisible() and (value(pin.icon:GetEffectiveAlpha()) or 1) > 0.05 then seen = seen + 1 end
  end
  return all .. " on this map, " .. seen .. " showing"
end
-- changes when a marker or a quest icon comes, goes or moves, so the map can be laid out again (Map.lua)
function ns.GuestKey(w, h)
  local n, sum = 0, 0
  for _, list in ipairs({ ns.Guests(w, h), ns.QuestBoxes and ns.QuestBoxes(w, h) or {} }) do
    for _, b in ipairs(list) do n = n + 1; sum = sum + b[1] * 7.31 + b[2] * 3.17 + b[3] end
  end
  return n .. ":" .. math.floor(sum * 10)
end
local others = {}                                      -- markers and quest icons, as of the last layout
local function hits(x, y, half, list, skip, gap)
  for _, b in ipairs(list) do
    if b[5] ~= skip or not skip then
      local dx, dy = x - b[1], y - b[2]
      local need = half + math.max(b[3], b[4]) + gap
      if dx * dx + dy * dy < need * need then return true end
    end
  end
end
-- our icon goes to the nearest free spot round the marker it would cover; none close by, it stays
local function moveAside(w, h, cs)
  local guests = ns.Guests(w, h)
  others = {}
  for _, b in ipairs(guests) do others[#others + 1] = b end
  for _, b in ipairs(ns.QuestBoxes and ns.QuestBoxes(w, h) or {}) do others[#others + 1] = b end
  local c, ours = cs / ns.IconScale(), {}
  for i = 1, used do
    local p = pins[i]
    p.ox, p.oy = nil, nil
    if p:IsShown() then ours[#ours + 1] = { p.x * w, p.y * h, p:GetWidth() / 2 / c, p:GetWidth() / 2 / c, p } end
  end
  if #guests == 0 then return end
  local gap, step = 1 / cs, 4 / cs
  for _, o in ipairs(ours) do
    local x, y, half = o[1], o[2], o[3]
    if hits(x, y, half, guests, nil, 0) then
      local done
      for r = 1, 18 do
        for a = 0, 15 do
          local nx, ny = x + math.cos(a * math.pi / 8) * r * step, y + math.sin(a * math.pi / 8) * r * step
          if nx > half and nx < w - half and ny > half and ny < h - half
            and not hits(nx, ny, half, others, nil, gap) and not hits(nx, ny, half, ours, o[5], gap) then
            o[1], o[2], o[5].ox, o[5].oy, done = nx, ny, nx - x, ny - y, true; break
          end
        end
        if done then break end
      end
    end
  end
end
-- Names never run into each other or under an icon. One with no room under its icon goes above
-- or beside it, or waits until you zoom in (its tooltip still has it): dungeons first, then ways out, then the rest.
local SEATS = { { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }                  -- under, above, right, left
local function rank(p) return (p.list or p.gather) and 1 or p.exit and 2 or 3 end
local function fitNames(w, h, cs)
  local c, line, named = cs / ns.IconScale(), ns.NameLine(), {}
  for i = 1, used do
    local p = pins[i]
    if not p.rare and p:IsShown() and (p.label:GetText() or "") ~= "" then named[#named + 1] = p; p.n = i end
  end
  table.sort(named, function(a, b) local x, y = rank(a), rank(b); if x ~= y then return x < y end return a.n < b.n end)
  local taken = {}
  for i = 1, used do local p = pins[i]; if p:IsShown() then local x, y = at(p, w, h); taken[#taken + 1] = { x, y, p:GetWidth() / 2 / c, p:GetWidth() / 2 / c, p } end end
  for _, b in ipairs(others) do taken[#taken + 1] = b end
  local floor = h - (ns.BarCover and ns.BarCover(cs) or 0)             -- the bar along the bottom would cut a name in half
  for _, p in ipairs(named) do
    local two = (p.sub:GetText() or "") ~= ""
    local hw, hh = math.max(p.label:GetStringWidth(), two and p.sub:GetStringWidth() or 0) / 2 / c, (two and 2 or 1) * line / 2 / c
    local half = p:GetHeight() / 2 / c
    local function free(x, y)
      if y - hh < 0 or y + hh > floor or x - hw < 0 or x + hw > w then return false end
      for _, b in ipairs(taken) do
        if b[5] ~= p and math.abs(x - b[1]) < hw + b[3] and math.abs(y - b[2]) < hh + b[4] then return false end
      end
      return true
    end
    p.box = nil
    for i, s in ipairs(SEATS) do
      local dx, dy = s[1] * (half + hw + 3 / c), s[2] * (half + hh)
      local px, py = at(p, w, h)
      local x, y = px + dx, py + dy
      if free(x, y) then
        p.box = { x, y, hw, hh, p.label:GetText() }; taken[#taken + 1] = p.box
        p.label:ClearAllPoints()
        if i == 1 then p.label:SetPoint("TOP", p, "BOTTOM", 0, -1)
        else p.label:SetPoint("CENTER", p, "CENTER", dx * c, -dy * c + (two and line / 2 or 0)) end
        break
      end
    end
    p.label:SetShown(p.box ~= nil); p.sub:SetShown(p.box ~= nil)
  end
end
function ns.LayoutPins()
  local canvas = ns.Canvas()
  if not (canvas and layer) then return end
  local cs = canvas:GetScale()
  if not cs or cs <= 0 then cs = 1 end
  cs = cs * (ns.WindowScale and ns.WindowScale() or 1)   -- zoom, and how far the window itself is enlarged
  local w, h = canvas:GetWidth(), canvas:GetHeight()
  moveAside(w, h, cs)
  for i = 1, used do place(pins[i], cs, w, h) end
  fitNames(w, h, cs)
  if ns.FitRareNames then ns.FitRareNames(w, h, cs) end
  for _, set in ipairs(lineSets) do
    for i = 1, set.used do set.lines[i]:SetThickness(set.lines[i].px / cs) end
  end
end
-- where each icon and its name sit, for names that must keep clear of them (Terrain.lua):
-- { across, down, half the width, half the height, name }, in the map's own units
function ns.PinBoxes(w, h, cs)
  local out = {}
  for _, b in ipairs(others) do out[#out + 1] = b end
  cs = cs / ns.IconScale()
  for i = 1, used do
    local p = pins[i]
    if p:IsShown() then
      local x, y = at(p, w, h)
      local half = p:GetWidth() / 2 / cs
      out[#out + 1] = { x, y, half, half }
      local text = p.label:GetText()
      if text and text ~= "" and p.box then out[#out + 1] = p.box end
    end
  end
  return out
end
function placeOne(p)
  local canvas = ns.Canvas()
  if not canvas then return end
  local cs = canvas:GetScale()
  if not cs or cs <= 0 then cs = 1 end
  cs = cs * (ns.WindowScale and ns.WindowScale() or 1)   -- zoom, and how far the window itself is enlarged
  place(p, cs, canvas:GetWidth(), canvas:GetHeight())
end

---------------------------------------------------------------------------------------
-- Flight lines: where the flight master you're pointing at flies direct
---------------------------------------------------------------------------------------
-- lines are kept in sets, so the routes shown while you point at a flight master and the route
-- you've planned can be drawn and cleared separately
function ns.LineSet()
  local set = { lines = {}, used = 0 }
  lineSets[#lineSets + 1] = set
  return set
end
function ns.ClearLines(set)
  for i = 1, set.used do set.lines[i]:Hide() end
  set.used = 0
end
function ns.AddLine(set, x1, y1, x2, y2, px, r, g, b, a, sub)
  local canvas = ns.Canvas()
  if not (canvas and layer) then return end
  set.used = set.used + 1
  local l = set.lines[set.used]
  if not l then l = layer:CreateLine(nil, "ARTWORK"); set.lines[set.used] = l end
  local w, h = canvas:GetWidth(), canvas:GetHeight()
  local cs = canvas:GetScale(); if not cs or cs <= 0 then cs = 1 end
  l.px = px
  l:SetDrawLayer("ARTWORK", sub or 0)
  l:SetColorTexture(r, g, b, a)
  l:SetThickness(px / cs)
  l:SetStartPoint("TOPLEFT", layer, x1 * w, -y1 * h)
  l:SetEndPoint("TOPLEFT", layer, x2 * w, -y2 * h)
  l:Show()
end
local hoverLines = ns.LineSet()
local function clearLines() ns.ClearLines(hoverLines) end
local function addLine(...) ns.AddLine(hoverLines, ...) end
local edges
local function routesFrom(id)
  if not edges then
    edges = {}
    for _, path in ipairs(F.paths) do
      edges[path[1]] = edges[path[1]] or {}
      table.insert(edges[path[1]], path)
    end
  end
  return edges[id] or {}
end
ns.RoutesFrom = routesFrom
local function inside(x, y) return x and x >= 0 and x <= 1 and y >= 0 and y <= 1 end
local function drawRoutes(id)
  clearLines()
  local mapID = ns.MapID()
  local from = F.nodes[id]
  if not (mapID and from) then return end
  local r, g, b = ns.Gem()
  for _, path in ipairs(routesFrom(id)) do
    local to = F.nodes[path[2]]
    if to and usable(to) then
      local pts = path[5]
      local have = learned(from) and learned(to)
      local alpha = have and 0.95 or 0.45
      local px, py = ns.ToMap(from[2], pts[1], pts[2], mapID, true)
      for k = 3, #pts, 2 do
        local x, y = ns.ToMap(from[2], pts[k], pts[k + 1], mapID, true)
        if px and x and inside(px, py) and inside(x, y) then
          addLine(px, py, x, y, 4, 0, 0, 0, alpha * 0.6, 0)          -- a dark edge so it reads on any map
          addLine(px, py, x, y, 2, r, g, b, alpha, 1)
        end
        px, py = x, y
      end
    end
  end
end

---------------------------------------------------------------------------------------
-- Tooltips
---------------------------------------------------------------------------------------
local GREEN, GREY, AMBER = { 0.35, 0.9, 0.4 }, { 0.72, 0.72, 0.72 }, { 1, 0.78, 0.3 }
local function money(c)
  if U.Gold then local ok, s = pcall(U.Gold, c); if ok and s then return s end end
  return GetCoinTextureString and GetCoinTextureString(c) or tostring(c)
end
local function flightEnter(self)
  local n = F.nodes[self.node]
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(n[1], 1, 0.82, 0)
  if learned(n) then GameTooltip:AddLine("Flight path learned", GREEN[1], GREEN[2], GREEN[3])
  elseif checked(n) then GameTooltip:AddLine("Not learned yet: visit this flight master", GREY[1], GREY[2], GREY[3])
  else GameTooltip:AddLine("Not checked yet: talk to any flight master on this continent", AMBER[1], AMBER[2], AMBER[3], true) end
  local shown = 0
  for _, path in ipairs(routesFrom(self.node)) do
    local to = F.nodes[path[2]]
    if to and usable(to) then
      if shown == 0 then GameTooltip:AddLine(" "); GameTooltip:AddLine("Flies direct to", 0.74, 0.71, 0.66) end
      shown = shown + 1
      local c = learned(to) and { 1, 1, 1 } or GREY
      GameTooltip:AddDoubleLine(to[1], money(path[4]), c[1], c[2], c[3], 1, 1, 1)
    end
  end
  GameTooltip:AddLine(" ")
  local from = ns.PlanStart and ns.PlanStart()
  if from and from ~= self.node then GameTooltip:AddLine("Click: plan the flight here from " .. ((F.nodes[from][1]):match("^[^,]+") or ""), 0.6, 0.85, 1, true)
  else GameTooltip:AddLine("Click: start a flight plan from here", 0.6, 0.85, 1) end
  GameTooltip:AddLine("Right-click: point me here with the arrow", 0.6, 0.85, 1)
  GameTooltip:Show()
  drawRoutes(self.node)
end
local function flightClick(self, button)
  local n = F.nodes[self.node]
  if button == "RightButton" then
    if ns.GuideTo then ns.GuideTo({ name = n[1], cont = n[2], x = n[3], y = n[4], kind = "flight" }) end
  elseif ns.PlanClick then ns.PlanClick(self.node) end
end
local function placeClick(self, button)
  if button == "RightButton" and self.target and ns.GuideTo then ns.GuideTo(self.target) end
end
-- a dungeon: click for its page in Forge Journal, when that's installed; right-click for the arrow
local function journal(list) local j = ns.U and ns.U.Get and ns.U.Get("journal"); if j and j.Has then for _, inst in ipairs(list) do if j.Has(inst[1]) then return j end end end end
local function dungeonClick(self, button)
  local j = journal(self.list)
  if button ~= "RightButton" and j then
    local pick, lvl = self.list[1], UnitLevel and UnitLevel("player")
    if lvl and not ns.IsSecret(lvl) then for _, inst in ipairs(self.list) do if inst[4] and lvl >= inst[4] and lvl <= inst[5] then pick = inst; break end end end   -- several share a door: the one for your level
    j.Open(pick[1], pick[2])
  else placeClick(self, button) end
end
local function levelColour(lo)
  local c = lo and GetQuestDifficultyColor and GetQuestDifficultyColor(lo)
  if c and c.r then return c.r, c.g, c.b end
  return 1, 1, 1
end
local function levels(inst)
  if not inst[4] then return nil end
  if inst[4] == inst[5] then return tostring(inst[4]) end
  return inst[4] .. "-" .. inst[5]
end
local function dungeonEnter(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  for _, inst in ipairs(self.list) do
    local r, g, b = levelColour(inst[4])
    GameTooltip:AddDoubleLine(inst[2], levels(inst) or "", 1, 0.82, 0, r, g, b)
    GameTooltip:AddLine(inst[3] and "Raid" or "Dungeon", 0.74, 0.71, 0.66)
  end
  if journal(self.list) then GameTooltip:AddLine("Click: bosses, loot and what you need", 0.6, 0.85, 1) end
  if self.target then GameTooltip:AddLine("Right-click: point me here with the arrow", 0.6, 0.85, 1) end
  GameTooltip:Show()
end
local KIND = { boat = "Boat", zeppelin = "Zeppelin", airship = "Airship" }
local function transportEnter(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(self.route, 1, 0.82, 0)
  GameTooltip:AddLine(KIND[self.kind] or "Transport", 0.74, 0.71, 0.66)
  GameTooltip:AddLine("Right-click: point me here with the arrow", 0.6, 0.85, 1)
  GameTooltip:Show()
end

---------------------------------------------------------------------------------------
-- Drawing the map's icons afresh (a new zone map, a switch flipped, a flight master visited)
---------------------------------------------------------------------------------------
local TAXI_ATLAS, TAXI_FILE = "Taxi_Frame_Green", "Interface\\TaxiFrame\\UI-Taxi-Icon-Green"
local function paintFlight(p)
  local n = F.nodes[p.node]
  local have = learned(n)
  local size = p.plain and (have and 18 or 14) or (have and 26 or 22)
  local inner = p.plain and size or size * 0.72
  p:SetSize(size, size)
  p.icon:SetSize(inner, inner)
  p.icon:SetDesaturated(not have)
  p.icon:SetAlpha(have and 1 or 0.9)
  local c = have and RING.learned or RING.grey
  if ns.PlanStart and ns.PlanStart() == p.node then c = { 1, 1, 1 } end      -- the start of a flight plan
  p.ring:SetVertexColor(c[1], c[2], c[3])
end
-- "Stormwind, Elwynn" -> "Stormwind": the short name written under a flight master on a zone map
local function short(name) local out = (name:match("^%s*([^,]+)") or name):gsub("%s+$", ""); return out end
-- several instances behind one entrance: the name they share, or the first and how many more
local function entranceName(list)
  if #list == 1 then return list[1][2] end
  local base = list[1][2]:match("^(.-) %- ")
  if base then
    local all = true
    for _, inst in ipairs(list) do if inst[2]:sub(1, #base) ~= base then all = false end end
    if all then return base end
  end
  return list[1][2] .. " +" .. (#list - 1)
end
function ns.PaintPins() if ns.Redraw then ns.Redraw() end end

function ns.RebuildPins()
  clearLines()
  for i = 1, used do pins[i]:Hide() end
  used = 0
  wipe(flightPins)
  counts.known, counts.all, counts.unchecked = 0, 0, false
  if not ensureLayer() then return end
  local mapID = ns.MapID()
  local info = mapID and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
  if ns.DrawRares then ns.DrawRares() end                         -- (last map's forgotten)
  if ns.DrawGathering then ns.DrawGathering() end
  if ns.PaintGathering then pcall(ns.PaintGathering) end
  -- only on continent and zone maps: the whole-world map is too small for them, and a dungeon's
  -- own map isn't part of the outdoor world
  local kind = info and info.mapType
  if not (kind == 2 or kind == 3) then
    if ns.DrawPlan then pcall(ns.DrawPlan) end
    return
  end
  local db = ns.db
  localNames()
  local zoneMap = kind == 3
  local plain = not zoneMap
  if ns.DrawRares then pcall(ns.DrawRares, mapID, kind) end       -- rares and treasures, under everything else (Rares.lua)

  if db.flights and side then
    for id, n in pairs(F.nodes) do
      if usable(n) then
        local x, y = ns.ToMap(n[2], n[3], n[4], mapID)
        if x then
          local p = addPin(x, y, 24, TAXI_ATLAS, TAXI_FILE, plain)
          p.node, p.enter, p.leave, p.click = id, flightEnter, clearLines, flightClick
          paintFlight(p)
          if zoneMap then
            p.label:SetText(short(n[1]))
            if learned(n) then p.label:SetTextColor(1, 1, 1) else p.label:SetTextColor(0.78, 0.78, 0.8) end
          end
          flightPins[id] = p
          counts.all = counts.all + 1
          if learned(n) then counts.known = counts.known + 1 end
          if not checked(n) then counts.unchecked = true end
        end
      end
    end
  end

  if db.dungeons then
    for _, e in ipairs(P.instances) do
      local x, y
      if e[1] then x, y = ns.ToMap(e[1], e[2], e[3], mapID)
      elseif e.map then x, y = ns.MapToMap(e.map, e[2], e[3], mapID) end
      if x then
        local list = e[4]
        local raid = true
        local lo, hi
        for _, inst in ipairs(list) do
          if not inst[3] then raid = false end
          if inst[4] and (not lo or inst[4] < lo) then lo = inst[4] end
          if inst[5] and (not hi or inst[5] > hi) then hi = inst[5] end
        end
        local p = addPin(x, y, plain and 18 or 28, raid and "raid" or "dungeon", "Interface\\Icons\\INV_Misc_Key_03", plain)
        p.list, p.enter, p.click = list, dungeonEnter, dungeonClick
        -- where the arrow would lead: the entrance in world yards (asked of the game for one given on its zone's map)
        if e[1] then p.target = { name = entranceName(list), cont = e[1], x = e[2], y = e[3] }
        elseif e.map then
          local ok, cont, v = pcall(C_Map.GetWorldPosFromMapPos, e.map, CreateVector2D(e[2], e[3]))
          local wx, wy = ns.XY(ok and v or nil)
          if wx and cont and not ns.IsSecret(cont) then p.target = { name = entranceName(list), cont = cont, x = wx, y = wy } end
        end
        -- bright when it's in your level range, faded when it isn't
        local mine = UnitLevel and UnitLevel("player")
        if db.levelGlow and lo and mine and not ns.IsSecret(mine) and (mine < lo or mine > hi) then
          p:SetAlpha(0.45)             -- (the whole icon, shadow and all: a faded icon over a full shadow read as a dark blob)
        end
        local range = lo and (lo == hi and tostring(lo) or (lo .. "-" .. hi))
        if zoneMap then
          -- room on a zone map for the name, with the levels under it
          p.label:SetText(entranceName(list)); p.label:SetTextColor(1, 0.86, 0.5)
          if range then p.sub:SetText((raid and "Raid " or "") .. range); p.sub:SetTextColor(levelColour(lo)) end
        end
      end
    end
  end

  if db.transports then
    for _, t in ipairs(P.transports) do
      local x, y = ns.ToMap(t[3], t[4], t[5], mapID)
      if x then
        local p
        if t[1] == "zeppelin" then p = addPin(x, y, plain and 18 or 26, "vehicle-air-horde", "Interface\\Icons\\INV_Misc_EngGizmos_03", plain); paleDisc(p)
        else p = addPin(x, y, plain and 18 or 26, "Ships_CargoShip-Map", "Interface\\Icons\\INV_Misc_Anchor", plain) end
        p.kind, p.route, p.enter, p.click = t[1], t[2], transportEnter, placeClick
        p.target = { name = t[2], cont = t[3], x = t[4], y = t[5] }
      end
    end
  end

  if db.books and ns.BOOKS then
    for _, bk in ipairs(ns.BOOKS) do
      if not bk[7] or (side == 1 and bk[7] == "Alliance") or (side == 2 and bk[7] == "Horde") then
        local x, y = ns.MapToMap(bk[4], bk[5] / 100, bk[6] / 100, mapID)
        if x then
          local p
          if bk[11] == "book" then p = addPin(x, y, plain and 16 or 24, nil, "Interface\\Icons\\INV_Misc_Book_09", plain)
          else p = addPin(x, y, plain and 16 or 24, nil, "Interface\\Icons\\INV_Misc_Note_01", plain) end
          p.book, p.enter, p.click = bk, ns.BookTip, placeClick
          if zoneMap then p.label:SetText(bk[2]); p.label:SetTextColor(1, 1, 1) end
          local ok, cont, v = pcall(C_Map.GetWorldPosFromMapPos, bk[4], CreateVector2D(bk[5] / 100, bk[6] / 100))
          local wx, wy = ns.XY(ok and v or nil)
          if wx and cont and not ns.IsSecret(cont) then p.target = { name = bk[2], cont = cont, x = wx, y = wy } end
        end
      end
    end
  end
  if ns.DrawGathering then pcall(ns.DrawGathering, mapID, kind) end   -- the best zones, or the loop round this one (Gathering.lua)
  if ns.DrawTrainers then pcall(ns.DrawTrainers, mapID, kind) end -- profession trainers (Trainers.lua)
  if ns.DrawExits then pcall(ns.DrawExits, mapID, kind) end       -- ways to the next zone (Exits.lua)
  if ns.DrawMarkers then pcall(ns.DrawMarkers, mapID, kind) end   -- your own markers (Markers.lua)
  ns.LayoutPins()
  if ns.DrawPlan then pcall(ns.DrawPlan) end                      -- the planned flight (Plan.lua)
end
function ns.Layer() return ensureLayer() end
ns.AddPin = addPin
ns.Money = money
-- a book or quest pin's tooltip: what it is, who has it, and where you stand for it
function ns.BookTip(self)
  local bk = self.book
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(bk[1], 1, 0.82, 0)
  GameTooltip:AddLine(bk[2] .. ", " .. bk[3], 1, 1, 1)
  GameTooltip:AddLine(bk[12], 0.74, 0.71, 0.66, true)
  local skill = ns.Skill(bk[8])
  local name = ns.SKILL_NAMES[bk[8]] or "skill"
  local need = "Needs " .. name .. " " .. bk[9] .. (bk[10] and (" and level " .. bk[10]) or "")
  local mine = UnitLevel and UnitLevel("player")
  if not skill then GameTooltip:AddLine(need .. ". You haven't learned " .. name .. ".", 0.74, 0.71, 0.66, true)
  elseif skill < bk[9] or (bk[10] and mine and not ns.IsSecret(mine) and mine < bk[10]) then
    GameTooltip:AddLine(need .. ". Your " .. name .. " is " .. skill .. ".", 1, 0.78, 0.29, true)
  else GameTooltip:AddLine(need .. ". You're ready: your " .. name .. " is " .. skill .. ".", 0.37, 0.88, 0.42, true) end
  GameTooltip:AddLine("Right-click: point me here with the arrow", 0.6, 0.85, 1)
  GameTooltip:Show()
end

---------------------------------------------------------------------------------------
-- The game's own flight icons. Off by default (they're left alone); with the switch on they're
-- taken off the map so only Forge Atlas's show, and put back when it's turned off.
---------------------------------------------------------------------------------------
local removed
function ns.HideGameFlights()
  local map = WorldMapFrame
  local mixin = FlightPointDataProviderMixin
  if not (map and mixin and map.dataProviders and map.RemoveDataProvider and map.AddDataProvider) then return end
  local want = ns.db.hideBlizzFlights and ns.db.flights
  if want and not removed then
    for provider in pairs(map.dataProviders) do
      if type(provider) == "table" and provider.RefreshAllData == mixin.RefreshAllData then removed = provider; break end
    end
    if removed then pcall(map.RemoveDataProvider, map, removed) end
  elseif not want and removed then
    pcall(map.AddDataProvider, map, removed)
    removed = nil
  end
end

function ns.StartPins()
  local f = UnitFactionGroup and UnitFactionGroup("player")
  side = f == "Horde" and 2 or (f == "Alliance" and 1 or nil)
  class = select(2, UnitClass("player"))
  pcall(importOpenMap)
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("TAXIMAP_OPENED")
  ev:SetScript("OnEvent", function() pcall(onTaxiMap) end)
end

-- /fatlas forget: this character's remembered flight masters, cleared (the next flight master's
-- map learns the real ones again)
function ns.ForgetFlights()
  if not ns.char then return end
  ns.char.flights, ns.char.checked = {}, {}
  if ns.Redraw then ns.Redraw() end
end
