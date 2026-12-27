-- Forge Atlas - zones that suit your level.
-- On a continent map, every zone whose quest levels include your own level gets a soft glow, so
-- you can see where to go the moment the map opens.
--
-- The glow is the game's own picture of each zone's outline (the one it lights up when you point
-- at a zone), tinted and left on. The game is asked for it at a spot known to be inside the zone.
local ADDON, ns = ...

local glows, used = {}, 0
local found = {}                -- continent map .. ":" .. zone -> the zone's outline, or false

local function outline(mapID, zoneID)
  local key = mapID .. ":" .. zoneID
  local o = found[key]
  if o ~= nil then return o or nil end
  o = false
  local ok, left, right, top, bottom = pcall(C_Map.GetMapRectOnMap, zoneID, mapID)
  if ok and left and right and right > left and bottom and bottom > top then
    -- step across the zone's rectangle until a spot really is in this zone (zones overlap their neighbours' rectangles)
    local steps = 7
    for i = 1, steps do
      for j = 1, steps do
        local x, y = left + (right - left) * (i - 0.5) / steps, top + (bottom - top) * (j - 0.5) / steps
        local ok2, info = pcall(C_Map.GetMapInfoAtPosition, mapID, x, y)
        if ok2 and type(info) == "table" and info.mapID == zoneID then
          local ok3, file, atlas, tpx, tpy, tw, th, sx, sy = pcall(C_Map.GetMapHighlightInfoAtPosition, mapID, x, y)
          if ok3 and tpx and tpx > 0 and tpy and tpy > 0 and tw and tw > 0 and ((file and file ~= 0) or atlas) then
            o = { file = file, atlas = atlas, tpx = tpx, tpy = tpy, tw = tw, th = th, sx = sx, sy = sy }
          end
          found[key] = o
          return o or nil
        end
      end
    end
  end
  found[key] = o
  return nil
end

function ns.DrawZones(mapID, kind)
  for i = 1, used do glows[i]:Hide() end
  used = 0
  local layer = ns.Layer and ns.Layer()
  local canvas = ns.Canvas()
  if not (layer and canvas and mapID and kind == 2 and ns.db.levelGlow) then return end
  if not (C_Map.GetMapChildrenInfo and C_Map.GetMapRectOnMap and C_Map.GetMapHighlightInfoAtPosition and C_Map.GetMapInfoAtPosition) then return end
  local mine = UnitLevel and UnitLevel("player")
  if not mine or ns.IsSecret(mine) then return end
  local ok, zones = pcall(C_Map.GetMapChildrenInfo, mapID, 3)
  if not ok or type(zones) ~= "table" then return end
  local w, h = canvas:GetWidth(), canvas:GetHeight()
  for _, z in ipairs(zones) do
    local lv = ns.LEVELS[z.mapID]
    if lv and mine >= lv[1] and mine <= lv[2] then
      local o = outline(mapID, z.mapID)
      if o then
        used = used + 1
        local t = glows[used]
        if not t then t = layer:CreateTexture(nil, "BACKGROUND"); t:SetBlendMode("ADD"); glows[used] = t end
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", layer, "TOPLEFT", o.sx * w, -o.sy * h)
        t:SetSize(o.tw * w, o.th * h)
        if o.atlas and t.SetAtlas then
          t:SetAtlas(o.atlas)                            -- (an atlas picture carries its own corners)
        else
          t:SetTexture(o.file, nil, nil, "TRILINEAR")
          t:SetTexCoord(0, o.tpx, 0, o.tpy)
        end
        t:SetVertexColor(1, 0.86, 0.42, 0.55)          -- a warm gold: "this one is right for you"
        t:Show()
      end
    end
  end
end
