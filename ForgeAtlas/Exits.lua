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
-- What that means in play: the arrow marks where two zones meet, which is usually close to the
-- road or pass between them but isn't guaranteed to be the exact crossing.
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
        out[#out + 1] = { map = other, name = info.name, x = x, y = y, rot = math.atan2(-dx, -dy) }
      end
    end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  cache[mapID] = out
  return out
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
  GameTooltip:AddLine("Marks where the two zones meet", 0.74, 0.71, 0.66)
  GameTooltip:Show()
end
local function click(self)
  GameTooltip:Hide()
  if WorldMapFrame and WorldMapFrame.SetMapID then pcall(WorldMapFrame.SetMapID, WorldMapFrame, self.exit.map) end
end

-- the arrows on the map being shown (called as the map's icons are drawn)
function ns.DrawExits(mapID, kind)
  if not (ns.db.exits and ns.AddPin) or kind ~= 3 then return end
  local list = find(mapID)
  if not list then return end
  for _, e in ipairs(list) do
    local p = ns.AddPin(e.x, e.y, 26, nil, MEDIA .. "Exit", false)
    p.exit, p.enter, p.click = e, enter, click
    p.icon:SetRotation(e.rot)
    p.icon:SetVertexColor(1, 0.90, 0.62)
    p.label:SetText(e.name); p.label:SetTextColor(1, 0.92, 0.72)
    local lv = ns.LEVELS and ns.LEVELS[e.map]
    if lv then p.sub:SetText(lv[1] .. "-" .. lv[2]); p.sub:SetTextColor(ns.RangeRGB(lv[1], lv[2])) end
  end
end
