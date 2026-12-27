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

-- what happened the last time the glows were drawn (for /fatlas status)
local report = {}
function ns.ZoneReport() return lastContinent end

local MEDIA = "Interface\\AddOns\\" .. (ns.ADDON or "ForgeAtlas") .. "\\Media\\"
local function draw(mapID, kind)
  for i = 1, used do glows[i]:Hide() end
  used = 0
  report = { map = mapID, kind = kind, suit = 0, outlines = 0, soft = 0 }
  local layer = ns.Layer and ns.Layer()
  local canvas = ns.Canvas()
  if not (layer and canvas and mapID and kind == 2 and ns.db.levelGlow) then report.why = "off, or not a continent map"; return end
  if not (C_Map.GetMapChildrenInfo and C_Map.GetMapRectOnMap) then report.why = "this client can't list a continent's zones"; return end
  local mine = UnitLevel and UnitLevel("player")
  if not mine or ns.IsSecret(mine) then report.why = "your level isn't readable"; return end
  report.level = mine
  local ok, zones = pcall(C_Map.GetMapChildrenInfo, mapID, 3)
  if not ok or type(zones) ~= "table" then report.why = "the zone list failed: " .. tostring(zones); return end
  report.zones = #zones
  local w, h = canvas:GetWidth(), canvas:GetHeight()
  -- the theme's gem colour, lifted towards white so it shows on any map art
  local r0, g0, b0 = ns.Gem()
  local gr, gg, gb = 0.55 + r0 * 0.45, 0.55 + g0 * 0.45, 0.55 + b0 * 0.45
  for _, z in ipairs(zones) do
    local lv = ns.LEVELS[z.mapID]
    if lv and mine >= lv[1] and mine <= lv[2] then
      report.suit = report.suit + 1
      local o = C_Map.GetMapHighlightInfoAtPosition and C_Map.GetMapInfoAtPosition and outline(mapID, z.mapID)
      used = used + 1
      local t = glows[used]
      if not t then
        t = layer:CreateTexture(nil, "BACKGROUND"); t:SetBlendMode("ADD"); glows[used] = t
        -- a slow pulse: a steady gold glow on gold-and-green map art is too easy to miss
        t.pulse = t:CreateAnimationGroup(); t.pulse:SetLooping("BOUNCE")
        local a = t.pulse:CreateAnimation("Alpha"); a:SetFromAlpha(0.25); a:SetToAlpha(1); a:SetDuration(1.1)
        if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
      end
      t:ClearAllPoints(); t:SetTexCoord(0, 1, 0, 1)
      if o then
        -- the zone's own outline, as the game lights it when you point at it
        report.outlines = report.outlines + 1
        report.sample = report.sample or (tostring(o.file) .. " / " .. tostring(o.atlas))
        t:SetPoint("TOPLEFT", layer, "TOPLEFT", o.sx * w, -o.sy * h)
        t:SetSize(o.tw * w, o.th * h)
        if o.atlas and t.SetAtlas then
          t:SetAtlas(o.atlas)                            -- (an atlas picture carries its own corners)
        else
          t:SetTexture(o.file, nil, nil, "TRILINEAR")
          t:SetTexCoord(0, o.tpx, 0, o.tpy)
        end
        t:SetVertexColor(gr, gg, gb, 1)
        t:Show(); if t.pulse then t.pulse:Play() end
      else
        -- no outline to be had: a soft round glow over the middle of the zone instead
        local ok2, left, right, top, bottom = pcall(C_Map.GetMapRectOnMap, z.mapID, mapID)
        if ok2 and left and right and bottom and right > left then
          report.soft = report.soft + 1
          local size = math.max((right - left) * w, (bottom - top) * h) * 0.95
          t:SetTexture(MEDIA .. "Compass_Glow")
          t:SetSize(size, size)
          t:SetPoint("CENTER", layer, "TOPLEFT", (left + right) / 2 * w, -(top + bottom) / 2 * h)
          t:SetVertexColor(gr, gg, gb, 1)
          t:Show(); if t.pulse then t.pulse:Play() end
        else
          used = used - 1
        end
      end
    end
  end
end
local lastContinent                 -- the report from the last continent map looked at (zone maps never glow)
function ns.DrawZones(mapID, kind)
  local ok, err = pcall(draw, mapID, kind)
  if not ok then report.why = "error: " .. tostring(err) end
  if kind == 2 then lastContinent = report end
end
