-- Forge Atlas - every zone shown in full, whether you've explored it or not.
--
-- How the game draws a zone map: a faded base picture, then a sharper piece laid over each area
-- once you've walked into it. Data\Reveal.lua lists every one of those pieces for every zone, so
-- the ones the game hasn't drawn yet are drawn here, in exactly the same place and size.
--
-- Why it's safe: the pieces are textures of our own, made on the game's exploration layer and
-- drawn just underneath its pieces. Nothing of the game's is changed, so when you really explore
-- an area the game's own piece simply appears on top of ours.
local ADDON, ns = ...

local state = setmetatable({}, { __mode = "k" })     -- for each exploration layer: our textures and how many are in use
local hooked = {}
local TINT = { 0.62, 0.74, 0.92 }                     -- the cooler tone for places you haven't been

local function release(pin)
  local s = state[pin]
  if not s then return end
  for i = 1, s.n do local t = s.tex[i]; t:Hide(); t:SetTexture(nil) end
  s.n = 0
end
local function acquire(pin)
  local s = state[pin]
  if not s then s = { tex = {}, n = 0 }; state[pin] = s end
  s.n = s.n + 1
  local t = s.tex[s.n]
  if not t then t = pin:CreateTexture(nil, "ARTWORK", nil, -1); s.tex[s.n] = t end
  return t
end

-- a zone's pieces, read once from the data: { key, width, height, x, y, { file ids } }
local parsed = {}
local function pieces(artID)
  local list = parsed[artID]
  if list then return list end
  local data = ns.REVEAL and ns.REVEAL[artID]
  if not data then return end
  list = {}
  for key, files in pairs(data) do
    local w, h, x, y = strsplit(":", key)
    local ids = {}
    for id in files:gmatch("%d+") do ids[#ids + 1] = tonumber(id) end
    list[#list + 1] = { key, tonumber(w), tonumber(h), tonumber(x), tonumber(y), ids }
  end
  parsed[artID] = list
  return list
end

-- the size a picture file is stored at: the next power of two up from the part that's used
local function fileSize(px) local s = 16; while s < px do s = s * 2 end; return s end

local function draw(pin)
  release(pin)
  if not (ns.db and ns.db.reveal) then return end
  local owner = pin.GetMap and pin:GetMap()
  local mapID = owner and owner.GetMapID and owner:GetMapID()
  if not mapID then return end
  local artID = C_Map.GetMapArtID and C_Map.GetMapArtID(mapID)
  local list = artID and pieces(artID)
  if not list then return end
  -- what the game has already drawn
  local explored = {}
  local got = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures and C_MapExplorationInfo.GetExploredMapTextures(mapID)
  for _, info in ipairs(got or {}) do
    explored[info.textureWidth .. ":" .. info.textureHeight .. ":" .. info.offsetX .. ":" .. info.offsetY] = true
  end
  -- map pictures come in tiles (256 across and down on every classic zone)
  local layers = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(mapID)
  local layer = layers and (layers[pin.layerIndex or 1] or layers[1])
  local TW, TH = layer and layer.tileWidth or 256, layer and layer.tileHeight or 256
  local tint = ns.db.tint
  for _, p in ipairs(list) do
    if not explored[p[1]] then
      local w, h, ox, oy, ids = p[2], p[3], p[4], p[5], p[6]
      local wide, tall = math.ceil(w / TW), math.ceil(h / TH)
      for j = 1, tall do
        local ph, fh = TH, TH
        if j == tall then ph = h % TH; if ph == 0 then ph = TH end; fh = fileSize(ph) end
        for k = 1, wide do
          local pw, fw = TW, TW
          if k == wide then pw = w % TW; if pw == 0 then pw = TW end; fw = fileSize(pw) end
          local id = ids[(j - 1) * wide + k]
          if id then
            local t = acquire(pin)
            t:ClearAllPoints()
            t:SetSize(pw, ph)
            t:SetTexCoord(0, pw / fw, 0, ph / fh)
            t:SetPoint("TOPLEFT", ox + TW * (k - 1), -(oy + TH * (j - 1)))
            t:SetTexture(id, nil, nil, "TRILINEAR")
            if tint then t:SetVertexColor(TINT[1], TINT[2], TINT[3], 1) else t:SetVertexColor(1, 1, 1, 1) end
            t:Show()
          end
        end
      end
    end
  end
end
local function safeDraw(pin)
  pcall(draw, pin)
  if ns.DrawTerrain then pcall(ns.DrawTerrain, pin) end
end
local function clear(pin)
  release(pin)
  if ns.ClearTerrain then ns.ClearTerrain() end
end

-- the game's exploration layer on the world map: ours is drawn straight after the game draws its
-- own, and cleared when the game clears its own
function ns.HookReveal()
  local map = WorldMapFrame
  if not (map and map.EnumeratePinsByTemplate) then return end
  local ok = pcall(function()
    for pin in map:EnumeratePinsByTemplate("MapExplorationPinTemplate") do
      if not hooked[pin] and pin.RefreshOverlays then
        hooked[pin] = true
        hooksecurefunc(pin, "RefreshOverlays", safeDraw)
        if pin.RemoveAllData then hooksecurefunc(pin, "RemoveAllData", clear) end
        if map:IsShown() then safeDraw(pin) end
      end
    end
  end)
  return ok
end

-- the switch or the tint changed: redraw now on a map that's open
function ns.RefreshReveal()
  ns.HookReveal()
  for pin in pairs(hooked) do
    local owner = pin.GetMap and pin:GetMap()
    if owner and owner:IsShown() then safeDraw(pin) else clear(pin) end
  end
end
