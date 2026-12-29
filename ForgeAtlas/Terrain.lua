-- Forge Atlas - the real ground in place of the painted map (a trial in one zone, off by default).
--
-- The game carries sharp pictures of the ground for its minimap. Here the ones that make up a zone
-- are laid over the painted map, so it stays crisp when it's enlarged. They're the game's own
-- files, read from the game; Forge Atlas carries none of them.
--
-- Like Reveal.lua: our own textures on the game's exploration layer, above its painted pieces and
-- below quest areas and every icon. Nothing of the game's is changed. Where a picture is missing
-- the painted map simply shows through.
local ADDON, ns = ...
local U = ns.U

local YARDS = 533.33333                               -- the ground one picture covers, each way
local PX = 13                                         -- the names' size on screen
local set                                             -- our textures and names, made once for the layer they're on
local ms                                              -- how long placing them took, for /fatlas status

local function wanted(pin)
  if not (ns.db and ns.db.terrain and ns.TERRAIN) then return end
  local owner = pin.GetMap and pin:GetMap()
  local id = owner and owner.GetMapID and owner:GetMapID()
  return id and ns.TERRAIN[id], id
end

-- the zone's edges in the world: the game's own answer (the same one the icons use), else ours
local function edges(id, data)
  if C_Map.GetWorldPosFromMapPos and CreateVector2D then
    local ok0, cont, p0 = pcall(C_Map.GetWorldPosFromMapPos, id, CreateVector2D(0, 0))
    local ok1, _, p1 = pcall(C_Map.GetWorldPosFromMapPos, id, CreateVector2D(1, 1))
    local t, l = ns.XY(ok0 and p0 or nil)
    local b, r = ns.XY(ok1 and p1 or nil)
    if t and b and not ns.IsSecret(cont) and cont == data.cont and t > b and l > r then return t, l, b, r end
  end
  return unpack(data.edge)
end

local function make(pin, id, data)
  set = { pin = pin, id = id, tiles = {}, names = {} }
  for j, line in ipairs(data.tiles) do
    for i, file in ipairs(line) do
      local t = pin:CreateTexture(nil, "OVERLAY", nil, -8)
      if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false); t:SetTexelSnappingBias(0) end   -- no seams between them
      t.file, t.c, t.r = file, data.col + i - 1, data.row + j - 1
      set.tiles[#set.tiles + 1] = t
    end
  end
  for _, n in ipairs(data.names) do
    local fs = pin:CreateFontString(nil, "OVERLAY", nil, 2)
    fs:SetFont(U.font, PX, "OUTLINE")
    fs:SetTextColor(1, 0.92, 0.72)
    fs:SetShadowColor(0, 0, 0, 0.9); fs:SetShadowOffset(1, -1)
    local ok, name = pcall(C_Map.GetAreaInfo, n[1])
    if not ok or ns.IsSecret(name) or type(name) ~= "string" or name == "" then name = n[4] end
    fs:SetText(name)
    fs.wx, fs.wy = n[2], n[3]
    set.names[#set.names + 1] = fs
  end
end

function ns.ClearTerrain(drop)
  if not set then return end
  set.on = nil
  for _, t in ipairs(set.tiles) do
    t:Hide()
    if drop then t:SetTexture(nil); t.loaded = nil end    -- switched off: let the game forget the pictures
  end
  for _, fs in ipairs(set.names) do fs:Hide() end
end

local function placeTiles(w, h)
  local e = set.edge
  local top, left, tall, wide = e[1], e[2], e[1] - e[3], e[2] - e[4]
  for _, t in ipairs(set.tiles) do
    -- where the picture falls on the map, and how much of it is inside the map
    local x1, x2 = (left - (32 - t.c) * YARDS) / wide, (left - (31 - t.c) * YARDS) / wide
    local y1, y2 = (top - (32 - t.r) * YARDS) / tall, (top - (31 - t.r) * YARDS) / tall
    local a1, a2, b1, b2 = math.max(x1, 0), math.min(x2, 1), math.max(y1, 0), math.min(y2, 1)
    if a2 > a1 and b2 > b1 then
      if not t.loaded then t.loaded = true; t:SetTexture(t.file, "CLAMP", "CLAMP", "TRILINEAR") end
      t:ClearAllPoints()
      t:SetPoint("TOPLEFT", set.pin, "TOPLEFT", a1 * w, -b1 * h)
      t:SetSize((a2 - a1) * w, (b2 - b1) * h)
      t:SetTexCoord((a1 - x1) / (x2 - x1), (a2 - x1) / (x2 - x1), (b1 - y1) / (y2 - y1), (b2 - y1) / (y2 - y1))
      t:Show()
    else t:Hide() end
  end
end

-- the names keep one size on screen. Where two would collide the lesser one moves up or down a
-- line, or waits until you zoom in.
local NUDGE = { 0, 1.1, -1.1 }
local function placeNames(w, h, cs)
  local e, taken = set.edge, {}
  local size = math.max(6, math.floor(PX / cs + 0.5))
  for _, fs in ipairs(set.names) do
    if fs.size ~= size then fs.size = size; fs:SetFont(U.font, size, "OUTLINE") end
    local x, y = (e[2] - fs.wy) / (e[2] - e[4]) * w, (e[1] - fs.wx) / (e[1] - e[3]) * h
    local half, found = fs:GetStringWidth() / 2 + size * 0.3, nil
    x = math.max(half, math.min(w - half, x))
    for _, n in ipairs(NUDGE) do
      local cy, hit = y + n * size, false
      for _, o in ipairs(taken) do
        if math.abs(o[1] - x) < o[3] + half and math.abs(o[2] - cy) < size * 1.1 then hit = true; break end
      end
      if not hit then found = cy; break end
    end
    if found then
      taken[#taken + 1] = { x, found, half }
      fs:ClearAllPoints(); fs:SetPoint("CENTER", set.pin, "TOPLEFT", x, -found); fs:Show()
    else fs:Hide() end
  end
end

-- after a zoom or a change of size (Map.lua)
local function layout()
  if not (set and set.on) then return end
  local canvas = ns.Canvas()
  if not canvas then return end
  local w, h, cs = canvas:GetWidth(), canvas:GetHeight(), canvas:GetScale()
  if not w or ns.IsSecret(w) or w <= 0 or h <= 0 then return end
  if not cs or cs <= 0 then cs = 1 end
  cs = cs * (ns.WindowScale and ns.WindowScale() or 1)
  if w ~= set.w or h ~= set.h then set.w, set.h = w, h; placeTiles(w, h) end
  placeNames(w, h, cs)
end
function ns.LayoutTerrain() pcall(layout) end

-- straight after the game (and Reveal.lua) has drawn a map
function ns.DrawTerrain(pin)
  local data, id = wanted(pin)
  if not data then ns.ClearTerrain(ns.db and not ns.db.terrain); return end
  local t0 = debugprofilestop and debugprofilestop()
  if not set or set.pin ~= pin or set.id ~= id then ns.ClearTerrain(true); make(pin, id, data) end
  set.edge = { edges(id, data) }
  set.on, set.w = true, nil
  layout()
  if t0 then ms = debugprofilestop() - t0 end
end

-- for /fatlas status
function ns.TerrainReport()
  local shown, ready = 0, 0
  for _, t in ipairs(set and set.tiles or {}) do
    if t:IsShown() then
      shown = shown + 1
      if not t.IsObjectLoaded or t:IsObjectLoaded() then ready = ready + 1 end
    end
  end
  return { on = ns.db.terrain, shown = shown, ready = ready, ms = ms }
end
