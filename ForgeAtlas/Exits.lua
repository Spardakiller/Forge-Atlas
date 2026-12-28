-- Forge Atlas - ways to the next zone.
--   On a zone's map, an arrow sits on each stretch of border shared with a neighbouring zone,
--   pointing out towards it, with the neighbour's name and level range. Click one to open that
--   zone's map.
--
-- Where the arrows come from: nothing is stored. The game can say which zone any spot on the
-- continent map belongs to, so the zone's surroundings are sampled as a grid of spots (once per
-- zone, then remembered). Wherever a spot that's ours sits next to a spot that's somebody else's,
-- that's a piece of shared border. The arrow goes at the middle of each neighbour's border and
-- points away from the middle of our own zone.
-- That first guess is only where two zones meet, which can be a mountain ridge a long way from
-- the pass. So the addon also learns: each time you walk or ride across a border, the exact spot
-- is remembered (for all your characters), and from then on the arrow sits there instead. A
-- learned crossing is drawn bright and can be followed with the compass; a guessed one is faint.
-- Flying over a border on a flight path, or arriving by boat, hearthstone or portal, isn't
-- counted: only a crossing made on foot or mount.
-- You can also put an arrow right yourself: right-click it, choose "Move this arrow", then click
-- the map where the road crosses. (Other map addons do this the same way underneath: there is no
-- road data in the game, so somebody places every arrow by hand. Ours are placed by you, by
-- playing or by clicking, and the ones that ship with the addon in Data\Crossings.lua are spots
-- gathered that way, never copied from another addon.)
local ADDON, ns = ...
local U = ns.U
local MEDIA = "Interface\\AddOns\\" .. (ns.ADDON or "ForgeAtlas") .. "\\Media\\"

local GRID = 36           -- spots across and down
local MARGIN = 0.05       -- look this far past the zone map's own edges
local cache = {}

local function zoneAt(cont, x, y)
  local ok, info = pcall(C_Map.GetMapInfoAtPosition, cont, x, y)
  local id = ok and type(info) == "table" and info.mapID
  if type(id) == "number" and not ns.IsSecret(id) then return id end
end
local function continentOf(mapID)
  local id = mapID
  for _ = 1, 5 do
    local info = id and C_Map.GetMapInfo(id)
    if not info then return end
    if info.mapType == 2 then return id end
    id = info.parentMapID
  end
end

local function find(mapID)
  if cache[mapID] ~= nil then return cache[mapID] end
  cache[mapID] = false
  if not (C_Map.GetMapRectOnMap and C_Map.GetMapInfoAtPosition) then return false end
  local cont = continentOf(mapID)
  if not cont then return false end
  local ok, minX, maxX, minY, maxY = pcall(C_Map.GetMapRectOnMap, mapID, cont)
  if not ok or type(minX) ~= "number" or ns.IsSecret(minX) or not (maxX and minY and maxY) or maxX <= minX or maxY <= minY then return false end
  local w, h = maxX - minX, maxY - minY
  -- which zone owns each spot (spots are given in the zone map's own 0..1, running a little past its edges)
  local span = 1 + MARGIN * 2
  local grid, at = {}, {}
  for j = 0, GRID - 1 do
    local ly = -MARGIN + (j + 0.5) / GRID * span
    for i = 0, GRID - 1 do
      local lx = -MARGIN + (i + 0.5) / GRID * span
      local cx, cy = minX + lx * w, minY + ly * h
      local k = j * GRID + i
      at[k] = { lx, ly }
      if cx >= 0 and cx <= 1 and cy >= 0 and cy <= 1 then grid[k] = zoneAt(cont, cx, cy) end
    end
  end
  -- the middle of our own zone, and every piece of border shared with somebody else
  local sx, sy, n = 0, 0, 0
  local edges = {}
  local function edge(k, k2)
    local other = grid[k2]
    if other and other ~= mapID then
      local e = edges[other]
      if not e then e = {}; edges[other] = e end
      e[#e + 1] = { (at[k][1] + at[k2][1]) / 2, (at[k][2] + at[k2][2]) / 2 }
    end
  end
  for j = 0, GRID - 1 do
    for i = 0, GRID - 1 do
      local k = j * GRID + i
      if grid[k] == mapID then
        sx, sy, n = sx + at[k][1], sy + at[k][2], n + 1
        if i > 0 then edge(k, k - 1) end
        if i < GRID - 1 then edge(k, k + 1) end
        if j > 0 then edge(k, k - GRID) end
        if j < GRID - 1 then edge(k, k + GRID) end
      end
    end
  end
  if n == 0 then return false end
  local mx, my = sx / n, sy / n
  local out = {}
  for other, list in pairs(edges) do
    local info = C_Map.GetMapInfo(other)
    if #list >= 2 and info and info.mapType == 3 and type(info.name) == "string" then
      local ax, ay = 0, 0
      for _, p in ipairs(list) do ax, ay = ax + p[1], ay + p[2] end
      ax, ay = ax / #list, ay / #list
      local best, bd                                   -- the real border piece nearest the middle
      for _, p in ipairs(list) do
        local d = (p[1] - ax) ^ 2 + (p[2] - ay) ^ 2
        if not bd or d < bd then best, bd = p, d end
      end
      local dx, dy = best[1] - mx, best[2] - my
      local len = math.sqrt(dx * dx + dy * dy)
      if len > 0.0001 then
        dx, dy = dx / len, dy / len
        local x = math.max(0.045, math.min(0.955, best[1] - dx * 0.035))   -- just inside our side
        local y = math.max(0.06, math.min(0.93, best[2] - dy * 0.035))
        out[#out + 1] = { map = other, name = info.name, x = x, y = y, rot = math.atan2(-dx, -dy), guess = true }
      end
    end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  out.mx, out.my = mx, my
  cache[mapID] = out
  return out
end

---------------------------------------------------------------------------------------
-- Learning the real crossings
---------------------------------------------------------------------------------------
local function learned(mapID)
  local all = ns.db and ns.db.crossings
  return type(all) == "table" and all[mapID] or nil
end
local function shipped(mapID) return ns.CROSSINGS and ns.CROSSINGS[mapID] or nil end
local function isZone(id)
  local info = id and C_Map.GetMapInfo(id)
  return info and info.mapType == 3 and type(info.name) == "string"
end
-- remember a crossing from one zone into another, at a spot on the first zone's own map
local function remember(from, to, x, y, cont, wx, wy)
  if not (x and y) or x < -0.03 or x > 1.03 or y < -0.03 or y > 1.03 then return end
  x, y = math.max(0.02, math.min(0.98, x)), math.max(0.03, math.min(0.96, y))
  ns.db.crossings = type(ns.db.crossings) == "table" and ns.db.crossings or {}
  local zone = ns.db.crossings[from] or {}
  ns.db.crossings[from] = zone
  local list = zone[to] or {}
  zone[to] = list
  for _, c in ipairs(list) do                       -- the same pass again: nudge the spot, don't add another
    if (c.x - x) ^ 2 + (c.y - y) ^ 2 < 0.05 ^ 2 then
      c.x, c.y, c.cont, c.wx, c.wy = (c.x + x) / 2, (c.y + y) / 2, cont, wx, wy
      return
    end
  end
  if #list >= 4 then table.remove(list, 1) end
  list[#list + 1] = { x = x, y = y, cont = cont, wx = wx, wy = wy }
  return true
end
local last            -- where you were a moment ago: { map, cont, wx, wy, t }
local function bestMap()
  local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
  if ok and type(id) == "number" and not ns.IsSecret(id) then return id end
end
local function riding() return UnitOnTaxi and UnitOnTaxi("player") end
local function watch()
  if not (ns.db and ns.WhereAmI and C_Map.GetBestMapForUnit) then return end
  local map = bestMap()
  local cont, wx, wy = ns.WhereAmI()
  local now = GetTime and GetTime() or 0
  if not (map and cont and wx) or riding() then last = nil; return end
  if last and last.map ~= map and last.cont == cont and now - last.t < 6
    and (last.wx - wx) ^ 2 + (last.wy - wy) ^ 2 < 150 ^ 2 and isZone(last.map) and isZone(map) then
    -- you've just stepped from last.map into map: the spot goes on both zones' maps
    local x2, y2 = ns.ToMap(cont, wx, wy, map, true)
    local x1, y1 = ns.ToMap(cont, wx, wy, last.map, true)
    local a = remember(map, last.map, x2, y2, cont, wx, wy)
    local b = remember(last.map, map, x1, y1, cont, wx, wy)
    if (a or b) and ns.Redraw then ns.Redraw() end
  end
  last = { map = map, cont = cont, wx = wx, wy = wy, t = now }
end
do
  local ev = CreateFrame("Frame")
  for _, e in ipairs({ "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
  ev:SetScript("OnEvent", function(_, e)
    if e == "PLAYER_ENTERING_WORLD" then last = nil end           -- a loading screen is never a walked crossing
    pcall(watch)
  end)
  local since = 0
  ev:SetScript("OnUpdate", function(_, el)                        -- keep "a moment ago" fresh, about once a second
    since = since + (el or 0)
    if since >= 1 then since = 0; pcall(watch) end
  end)
end
function ns.ExitsOf(mapID) return find(mapID) or {} end

local function enter(self)
  local e = self.exit
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine("To " .. e.name, 1, 0.82, 0)
  local lv = ns.LEVELS and ns.LEVELS[e.map]
  if lv then
    local r, g, b = ns.RangeRGB(lv[1], lv[2])
    GameTooltip:AddLine("Levels " .. lv[1] .. " to " .. lv[2], r, g, b)
  end
  GameTooltip:AddLine("Click: open that zone's map", 0.6, 0.85, 1)
  if e.guess then
    GameTooltip:AddLine("Right-click: move it onto the road", 0.6, 0.85, 1)
    GameTooltip:AddLine("Roughly here. Cross on foot or mount once, or move it", 0.74, 0.71, 0.66)
    GameTooltip:AddLine("yourself, and it sits on the exact spot.", 0.74, 0.71, 0.66)
  else
    GameTooltip:AddLine("Right-click: compass, move or forget", 0.6, 0.85, 1)
    GameTooltip:AddLine(e.spot and (e.spot.hand and "You placed this" or "You crossed here") or "Known crossing", 0.40, 0.90, 0.46)
  end
  GameTooltip:Show()
end
-- Placing an arrow by hand: after "Move this arrow" the next click on the map sets the spot
-- While you're placing, a see-through sheet lies over the map and takes the click. Without it the
-- game treats a click near the border as "open the zone next door" and changes the map instead.
local placing, sheet
local function hideSheet() if sheet then sheet:Hide() end end
local function stopPlacing(why)
  if placing and why then ns.Say(why) end
  placing = nil
  hideSheet()
end
local placeAt
local function showSheet(text)
  local scroll = ns.Scroll and ns.Scroll()
  if not scroll then return end
  if not sheet then
    sheet = CreateFrame("Button", "ForgeAtlasPlaceSheet", scroll)
    sheet:SetAllPoints(scroll); sheet:SetFrameStrata("FULLSCREEN_DIALOG"); sheet:EnableMouse(true)
    sheet:RegisterForClicks("AnyUp")
    sheet.band = U.Solid(sheet, "BACKGROUND"); sheet.band:SetPoint("TOPLEFT"); sheet.band:SetPoint("TOPRIGHT")
    sheet.band:SetHeight(34); sheet.band:SetVertexColor(0.03, 0.03, 0.04, 0.82)
    sheet.text = U.Text(sheet, 14, "CENTER"); sheet.text:SetPoint("CENTER", sheet.band, "CENTER", 0, 0)
    sheet.text:SetTextColor(1, 0.90, 0.62)
    sheet:SetScript("OnClick", function(_, button)
      if button == "LeftButton" then pcall(placeAt) else stopPlacing("arrow left where it was.") end
    end)
    sheet:SetScript("OnHide", function() placing = nil end)
  end
  sheet.text:SetText(text)
  sheet:Show()
end
placeAt = function()
  local scroll, mapID = ns.Scroll(), ns.MapID()
  local job = placing
  placing = nil
  hideSheet()
  if not (job and scroll and mapID == job.from and scroll.GetNormalizedCursorPosition) then
    if job then ns.Say("that click was on a different map, so the arrow stays where it was.") end
    return
  end
  local ok, x, y = pcall(scroll.GetNormalizedCursorPosition, scroll)
  if not ok or not x or ns.IsSecret(x) or x < 0 or x > 1 or y < 0 or y > 1 then return end
  local ok2, cont, v = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x, y))
  local wx, wy = ns.XY(ok2 and v or nil)
  if not wx or not cont or ns.IsSecret(cont) then ns.Say("couldn't place the arrow there."); return end
  ns.db.crossings = type(ns.db.crossings) == "table" and ns.db.crossings or {}
  local zone = ns.db.crossings[job.from] or {}
  ns.db.crossings[job.from] = zone
  local list = zone[job.to] or {}
  zone[job.to] = list
  if job.spot then                                   -- moving one you'd already placed or walked
    for i = #list, 1, -1 do if list[i] == job.spot then table.remove(list, i) end end
  end
  list[#list + 1] = { x = x, y = y, cont = cont, wx = wx, wy = wy, hand = true }
  ns.Say("arrow to " .. job.name .. " placed. Right-click it for the compass, or to move it again.")
  if ns.Redraw then ns.Redraw() end
end
local function forgetSpot(e)
  local zone = ns.db.crossings and ns.db.crossings[e.from]
  local list = zone and zone[e.map]
  if list then for i = #list, 1, -1 do if list[i] == e.spot then table.remove(list, i) end end end
  if ns.Redraw then ns.Redraw() end
end
local function menu(self)
  local e = self.exit
  if not U.Menu then return end
  local items = {
    { text = "To " .. e.name, title = true },
    { text = "Open that zone's map", fn = function() if WorldMapFrame.SetMapID then pcall(WorldMapFrame.SetMapID, WorldMapFrame, e.map) end end },
  }
  if e.cont then items[#items + 1] = { text = "Lead me there with the arrow", fn = function() if ns.GuideTo then ns.GuideTo({ name = "Way to " .. e.name, cont = e.cont, x = e.wx, y = e.wy }) end end } end
  items[#items + 1] = { text = "Move this arrow (then click the road)", fn = function()
    placing = { from = e.from, to = e.map, name = e.name, spot = e.spot }
    showSheet("Click where the road to " .. e.name .. " crosses   ·   right-click to cancel")
  end }
  items[#items + 1] = { text = "Add another way to " .. e.name, fn = function()
    placing = { from = e.from, to = e.map, name = e.name }
    showSheet("Click where the other road to " .. e.name .. " crosses   ·   right-click to cancel")
  end }
  if e.spot then items[#items + 1] = { text = "Forget this spot", fn = function() forgetSpot(e) end } end
  U.Menu(self, items)
end
local function click(self, button)
  GameTooltip:Hide()
  local e = self.exit
  if button == "RightButton" then menu(self); return end
  if WorldMapFrame and WorldMapFrame.SetMapID then pcall(WorldMapFrame.SetMapID, WorldMapFrame, e.map) end
end
-- the arrows on the map being shown (called as the map's icons are drawn)
local function draw(e)
  local p = ns.AddPin(e.x, e.y, e.guess and 22 or 26, nil, MEDIA .. "Exit", false)
  p.exit, p.enter, p.click = e, enter, click
  p.icon:SetRotation(e.rot)
  p.icon:SetVertexColor(1, 0.90, 0.62)
  p.label:SetText(e.name); p.label:SetTextColor(1, 0.92, 0.72)
  local lv = ns.LEVELS and ns.LEVELS[e.map]
  if lv then p.sub:SetText(lv[1] .. "-" .. lv[2]); p.sub:SetTextColor(ns.RangeRGB(lv[1], lv[2])) end
  if e.guess then p:SetAlpha(0.6) end                 -- a guess is fainter than a crossing you've made
end
function ns.DrawExits(mapID, kind)
  if not (ns.db.exits and ns.AddPin) or kind ~= 3 then return end
  if placing and placing.from ~= mapID then stopPlacing() end
  local list = find(mapID) or {}
  local mx, my = list.mx or 0.5, list.my or 0.5
  local done = {}
  -- yours first (walked or placed), then the ones that ship with the addon, then a guess for the rest
  local function spots(source, mine)
    for other, set in pairs(source or {}) do
      local info = C_Map.GetMapInfo(other)
      if not done[other] and info and type(info.name) == "string" and #set > 0 then
        for _, c in ipairs(set) do
          local dx, dy = c.x - mx, c.y - my
          draw({ from = mapID, map = other, name = info.name, x = c.x, y = c.y, rot = math.atan2(-dx, -dy), cont = c.cont, wx = c.wx, wy = c.wy, spot = mine and c or nil })
        end
      end
    end
    for other, set in pairs(source or {}) do if #set > 0 then done[other] = true end end
  end
  spots(learned(mapID), true)
  spots(shipped(mapID), false)
  for _, e in ipairs(list) do
    if not done[e.map] then e.from = mapID; draw(e) end
  end
end
function ns.ForgetCrossings() ns.db.crossings = {}; if ns.Redraw then ns.Redraw() end end
