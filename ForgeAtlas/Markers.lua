-- Forge Atlas - your own markers.
--   Alt + click anywhere on the map to drop a marker there. The arrow on your screen points to
--   it straight away, with the distance, and goes away when you arrive.
--   Click a marker to point the arrow at it again. Right-click a marker to remove it.
-- Markers are kept for all your characters and show on the zone's map and its continent's map.
--
-- How a click becomes a place: the game says where on the map picture the cursor is (0..1 across
-- and down), and what spot in the world that is. The world spot is what's saved, so the marker
-- lands in the same place on any map that shows it, and the arrow can lead you there.
local ADDON, ns = ...
local U = ns.U

local MEDIA = "Interface\\AddOns\\" .. (ns.ADDON or "ForgeAtlas") .. "\\Media\\"
local MAX = 40

local function list()
  ns.db.markers = type(ns.db.markers) == "table" and ns.db.markers or {}
  return ns.db.markers
end
local function target(m) return { name = m.name, cont = m.cont, x = m.wx, y = m.wy } end

function ns.DropMarker()
  local scroll, mapID = ns.Scroll(), ns.MapID()
  if not (scroll and mapID and scroll.GetNormalizedCursorPosition) then return end
  local ok, x, y = pcall(scroll.GetNormalizedCursorPosition, scroll)
  if not ok or not x or ns.IsSecret(x) or x < 0 or x > 1 or y < 0 or y > 1 then return end
  local info = C_Map.GetMapInfo(mapID)
  if not info or not (info.mapType == 2 or info.mapType == 3) then
    ns.Say("markers can be dropped on zone and continent maps.")
    return
  end
  local ok2, cont, v = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x, y))
  local wx, wy = ns.XY(ok2 and v or nil)
  if not wx or not cont or ns.IsSecret(cont) then ns.Say("couldn't place a marker there."); return end
  -- its name: the zone, and where in the zone
  local name
  if info.mapType == 3 then
    name = string.format("%s %.1f, %.1f", info.name or "Marker", x * 100, y * 100)
  else
    local ok3, z = pcall(C_Map.GetMapInfoAtPosition, mapID, x, y)
    name = (ok3 and type(z) == "table" and z.name) or info.name or "Marker"
    name = name .. " marker"
  end
  local all = list()
  if #all >= MAX then table.remove(all, 1) end          -- the oldest makes room
  local m = { name = name, cont = cont, wx = wx, wy = wy, map = mapID, x = x, y = y }
  all[#all + 1] = m
  if ns.GuideTo then ns.GuideTo(target(m)) end
  if ns.Redraw then ns.Redraw() end
end

local function enter(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(self.marker.name, 1, 0.82, 0)
  GameTooltip:AddLine("Your marker", 0.74, 0.71, 0.66)
  GameTooltip:AddLine("Click: point me here with the arrow", 0.6, 0.85, 1)
  GameTooltip:AddLine("Right-click: remove this marker", 0.6, 0.85, 1)
  GameTooltip:Show()
end
local function click(self, button)
  local m = self.marker
  if button == "RightButton" then
    local all = list()
    for i = #all, 1, -1 do if all[i] == m then table.remove(all, i) end end
    GameTooltip:Hide()
    if ns.Redraw then ns.Redraw() end
  elseif ns.GuideTo then ns.GuideTo(target(m)) end
end

-- the markers on the map being shown (called as the map's icons are drawn)
function ns.DrawMarkers(mapID, kind)
  if not (ns.db.markersOn and ns.AddPin) then return end
  local r, g, b = ns.Gem()
  for _, m in ipairs(list()) do
    local x, y = ns.ToMap(m.cont, m.wx, m.wy, mapID)
    if not x and m.map == mapID then x, y = m.x, m.y end
    if x then
      local p = ns.AddPin(x, y, kind == 3 and 28 or 22, nil, MEDIA .. "Marker", false)
      p.marker, p.enter, p.click = m, enter, click
      p.icon:SetVertexColor(r, g, b)
      p.ring:SetVertexColor(r, g, b)
    end
  end
end

function ns.ClearMarkers()
  ns.db.markers = {}
  if ns.Redraw then ns.Redraw() end
end

-- Alt + click on the map. A second listener beside the map's own (never in place of it), so the
-- map's own clicking is untouched.
function ns.StartMarkers()
  local scroll = ns.Scroll()
  if not (scroll and scroll.HookScript) then return end
  scroll:HookScript("OnMouseUp", function(_, button)
    if button == "LeftButton" and IsAltKeyDown and IsAltKeyDown() and ns.db.markersOn then pcall(ns.DropMarker) end
  end)
end
