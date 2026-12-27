-- Forge Atlas - your own markers.
--   Alt + click anywhere on the map to drop a marker there. The arrow on your screen points to
--   it straight away, with the distance, and goes away when you arrive.
--   Click a marker to point the arrow at it again. Right-click it for its menu: rename it, give
--   it a colour, put it in the chat box to share, or remove it.
--   /fatlas mark 45.2 61.8 Name drops one at those coordinates (how you use a marker somebody
--   else shared).
-- Markers are kept for all your characters and show on the zone's map and its continent's map.
--
-- How a click becomes a place: the game says where on the map picture the cursor is (0..1 across
-- and down), and what spot in the world that is. The world spot is what's saved, so the marker
-- lands in the same place on any map that shows it, and the arrow can lead you there.
local ADDON, ns = ...
local U = ns.U

local MEDIA = "Interface\\AddOns\\" .. (ns.ADDON or "ForgeAtlas") .. "\\Media\\"
local MAX = 40
-- the colours a marker can take ("Theme" follows your Forge theme)
local COLOURS = { { "theme", "Theme" }, { "gold", "Gold", 1.00, 0.82, 0.25 }, { "red", "Red", 1.00, 0.36, 0.30 }, { "green", "Green", 0.40, 0.90, 0.46 },
  { "blue", "Blue", 0.42, 0.72, 1.00 }, { "purple", "Purple", 0.78, 0.52, 1.00 }, { "white", "White", 0.96, 0.94, 0.90 } }
local function colourOf(m)
  for _, c in ipairs(COLOURS) do if c[1] == m.colour and c[3] then return c[3], c[4], c[5] end end
  return ns.Gem()
end

local function list()
  ns.db.markers = type(ns.db.markers) == "table" and ns.db.markers or {}
  return ns.db.markers
end
function ns.Markers() return list() end
local function target(m) return { name = m.name, cont = m.cont, x = m.wx, y = m.wy } end
function ns.MarkerTarget(m) return target(m) end

-- a marker at a spot (0..1 across and down) on a zone or continent map
function ns.AddMarker(mapID, x, y, name)
  local info = mapID and C_Map.GetMapInfo(mapID)
  if not info or not (info.mapType == 2 or info.mapType == 3) then
    ns.Say("markers can be dropped on zone and continent maps.")
    return
  end
  local ok2, cont, v = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x, y))
  local wx, wy = ns.XY(ok2 and v or nil)
  if not wx or not cont or ns.IsSecret(cont) then ns.Say("couldn't place a marker there."); return end
  if not name then                                        -- its name: the zone, and where in the zone
    if info.mapType == 3 then
      name = string.format("%s %.1f, %.1f", info.name or "Marker", x * 100, y * 100)
    else
      local ok3, z = pcall(C_Map.GetMapInfoAtPosition, mapID, x, y)
      name = (ok3 and type(z) == "table" and z.name) or info.name or "Marker"
      name = name .. " marker"
    end
  end
  local all = list()
  if #all >= MAX then table.remove(all, 1) end          -- the oldest makes room
  local m = { name = name, cont = cont, wx = wx, wy = wy, map = mapID, x = x, y = y }
  all[#all + 1] = m
  if ns.GuideTo then ns.GuideTo(target(m)) end
  if ns.Redraw then ns.Redraw() end
  return m
end
function ns.DropMarker()
  local scroll, mapID = ns.Scroll(), ns.MapID()
  if not (scroll and mapID and scroll.GetNormalizedCursorPosition) then return end
  local ok, x, y = pcall(scroll.GetNormalizedCursorPosition, scroll)
  if not ok or not x or ns.IsSecret(x) or x < 0 or x > 1 or y < 0 or y > 1 then return end
  ns.AddMarker(mapID, x, y)
end
-- /fatlas mark 45.2 61.8 Name: on the map you're looking at, or your own zone if the map is shut
function ns.MarkAt(px, py, name)
  local mapID = WorldMapFrame and WorldMapFrame:IsShown() and ns.MapID()
  if not mapID and C_Map.GetBestMapForUnit then
    local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
    if ok and type(id) == "number" and not ns.IsSecret(id) then mapID = id end
  end
  if not (mapID and px and py and px >= 0 and px <= 100 and py >= 0 and py <= 100) then
    ns.Say("type it like this: /fatlas mark 45.2 61.8 Name of the place"); return
  end
  local m = ns.AddMarker(mapID, px / 100, py / 100, name ~= "" and name or nil)
  if m then ns.Say("marker dropped: " .. m.name .. ". The arrow is pointing to it.") end
end

local function remove(m)
  local all = list()
  for i = #all, 1, -1 do if all[i] == m then table.remove(all, i) end end
  if ns.Redraw then ns.Redraw() end
end
-- where a marker is, in words anyone can use: "Redridge Mountains 45.2, 61.8"
local function place(m)
  local info = m.map and C_Map.GetMapInfo(m.map)
  return string.format("%s %.1f, %.1f", (info and info.name) or "Map", (m.x or 0) * 100, (m.y or 0) * 100)
end
local function share(m)
  local text = "Marker \"" .. m.name .. "\" at " .. place(m)
  if ChatFrame_OpenChat then ChatFrame_OpenChat(text)       -- into the chat box: you choose who sees it
  else ns.Say(text) end
end
local function rename(m)
  if not (StaticPopupDialogs and StaticPopup_Show) then return end
  local function box(self) return self.editBox or self.EditBox or (self.GetEditBox and self:GetEditBox()) end
  local function accept(self, data)
    local eb = box(self)
    local text = eb and eb:GetText()
    if type(text) == "string" and text:gsub("%s", "") ~= "" and data then data.name = text:sub(1, 60); if ns.Redraw then ns.Redraw() end end
  end
  StaticPopupDialogs.FORGEATLAS_MARKER_NAME = StaticPopupDialogs.FORGEATLAS_MARKER_NAME or {
    text = "Name this marker", button1 = ACCEPT or "Accept", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 60,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    OnShow = function(self, data) local eb = box(self); if eb and data then eb:SetText(data.name or ""); eb:HighlightText() end end,
    OnAccept = accept,
    EditBoxOnEnterPressed = function(self) local p = self:GetParent(); accept(p, p.data); p:Hide() end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  }
  StaticPopup_Show("FORGEATLAS_MARKER_NAME", nil, nil, m)
end
local function menu(self)
  local m = self.marker
  if not U.Menu then remove(m); return end
  local items = {
    { text = m.name, title = true },
    { text = "Point the arrow here", fn = function() if ns.GuideTo then ns.GuideTo(target(m)) end end },
    { text = "Rename", fn = function() rename(m) end },
    { text = "Share in chat", fn = function() share(m) end },
  }
  for _, c in ipairs(COLOURS) do
    local on = (m.colour or "theme") == c[1]
    items[#items + 1] = { text = "Colour: " .. c[2] .. (on and "  (now)" or ""), fn = function() m.colour = c[1]; if ns.Redraw then ns.Redraw() end end }
  end
  items[#items + 1] = { text = "Remove this marker", fn = function() remove(m) end }
  U.Menu(self, items)
end

local function enter(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(self.marker.name, 1, 0.82, 0)
  GameTooltip:AddLine("Your marker  ·  " .. place(self.marker), 0.74, 0.71, 0.66)
  GameTooltip:AddLine("Click: point me here with the arrow", 0.6, 0.85, 1)
  GameTooltip:AddLine("Right-click: rename, colour, share or remove", 0.6, 0.85, 1)
  GameTooltip:Show()
end
local function click(self, button)
  if button == "RightButton" then GameTooltip:Hide(); menu(self)
  elseif ns.GuideTo then ns.GuideTo(target(self.marker)) end
end

-- the markers on the map being shown (called as the map's icons are drawn)
function ns.DrawMarkers(mapID, kind)
  if not (ns.db.markersOn and ns.AddPin) then return end
  for _, m in ipairs(list()) do
    local x, y = ns.ToMap(m.cont, m.wx, m.wy, mapID)
    if not x and m.map == mapID then x, y = m.x, m.y end
    if x then
      local r, g, b = colourOf(m)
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
