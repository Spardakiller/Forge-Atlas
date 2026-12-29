-- Forge Atlas - the map window: the Forge frame round Blizzard's world map, the bar along its
-- bottom (coordinates, zone levels, flight masters learned, the Layers menu) and the one small
-- loop that keeps everything Forge Atlas draws in step with the map while it's open.
--
-- Nothing of Blizzard's is rebuilt. The one thing given another size is the quest log beside the map
-- (see "The quest log's size"). Its art is only made see-through, and ours is drawn
-- beside it, so the quest log, the zoom, the zone buttons and every Blizzard icon keep working.
local ADDON, ns = ...
local U = ns.U

local map                       -- WorldMapFrame
local scroll, canvas            -- the part that scrolls and zooms, and the map picture inside it
local bar

function ns.Canvas() return canvas end
function ns.Scroll() return scroll end
function ns.MapID() return map and map.GetMapID and map:GetMapID() or nil end

---------------------------------------------------------------------------------------
-- Where a spot in the world sits on the map you're looking at.
-- The data files give places in world yards (the game's own tables). The game tells us the world
-- position of a map's top-left and bottom-right corners, so a place's spot on that map is simply
-- how far it is between the two. Asking the game for the corners (rather than keeping our own
-- table of them) means it stays right for every zone, WoW: Forever's own included.
---------------------------------------------------------------------------------------
local corners = {}              -- mapID -> { continent, x0, y0, x1, y1 } or false
local function xy(v)
  if not v then return end
  local x, y
  if v.GetXY then x, y = v:GetXY() else x, y = v.x, v.y end
  if x == nil or y == nil or ns.IsSecret(x) or ns.IsSecret(y) then return end
  return x, y
end
ns.XY = xy
local function Corners(mapID)
  local c = corners[mapID]
  if c ~= nil then return c end
  c = false
  if C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D then
    local ok0, cont, p0 = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(0, 0))
    local ok1, _, p1 = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(1, 1))
    local x0, y0 = xy(ok0 and p0 or nil)
    local x1, y1 = xy(ok1 and p1 or nil)
    if x0 and x1 and cont and not ns.IsSecret(cont) and x0 ~= x1 and y0 ~= y1 then c = { cont, x0, y0, x1, y1 } end
  end
  corners[mapID] = c
  return c
end
-- the two ways world X / Y can line up with a map's across / down. Settled once by asking the game
-- itself: going from a map's top-left corner to its top-right is a move across, so whichever world
-- number changes between those two corners is the one that runs across the map.
local swap
local function raw(c, wx, wy, sw)
  if sw then return (wx - c[2]) / (c[4] - c[2]), (wy - c[3]) / (c[5] - c[3]) end
  return (wy - c[3]) / (c[5] - c[3]), (wx - c[2]) / (c[4] - c[2])
end
local function settle(mapID)
  local ok0, _, p0 = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(0, 0))
  local ok1, _, p1 = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(1, 0))
  local x0, y0 = xy(ok0 and p0 or nil)
  local x1, y1 = xy(ok1 and p1 or nil)
  if not (x0 and x1) then return false end           -- can't tell yet: the usual order, asked again next time
  swap = math.abs(x1 - x0) > math.abs(y1 - y0)
  return swap
end
-- a world spot on a map: across, down (0..1), or nothing when it isn't on that map.
-- `loose`: also give spots just off the map's edge (for lines that run off it)
function ns.ToMap(cont, wx, wy, mapID, loose)
  local c = Corners(mapID)
  if not c or c[1] ~= cont then return end
  local sw = swap
  if sw == nil then sw = settle(mapID) end
  local x, y = raw(c, wx, wy, sw)
  if loose then return x, y end
  if x < 0 or x > 1 or y < 0 or y > 1 then return end
  return x, y
end
-- a spot on one map, on another (a dungeon given on its zone's map, shown on the continent's)
function ns.MapToMap(fromMap, x, y, toMap)
  if fromMap == toMap then return x, y end
  if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
  local ok, cont, p = pcall(C_Map.GetWorldPosFromMapPos, fromMap, CreateVector2D(x, y))
  local wx, wy = xy(ok and p or nil)
  if not wx or not cont or ns.IsSecret(cont) then return end
  return ns.ToMap(cont, wx, wy, toMap)
end

---------------------------------------------------------------------------------------
-- The Forge frame round the map
---------------------------------------------------------------------------------------
local skinned
local function Skin()
  if skinned or not ns.db.skin or not map then return end
  if U.ThemeKey and U.ThemeKey() == "blizzard" then return end     -- Blizzard Default: the game's own window
  local S = U.Skin
  if not (S and S.Fade and U.Frame) then return end
  skinned = true
  local bf = map.BorderFrame
  S.Fade(map)
  if bf then
    S.Fade(bf)
    local pc = bf.PortraitContainer
    if pc then S.Fade(pc); if pc.portrait and pc.portrait.SetAlpha then pc.portrait:SetAlpha(0) end end
    if bf.portrait and bf.portrait.SetAlpha then bf.portrait:SetAlpha(0) end
    if bf.Bg and bf.Bg.SetAlpha then bf.Bg:SetAlpha(0) end
    if bf.TopTileStreaks and bf.TopTileStreaks.SetAlpha then bf.TopTileStreaks:SetAlpha(0) end
    if bf.InsetBorderTop and bf.InsetBorderTop.SetAlpha then bf.InsetBorderTop:SetAlpha(0) end
    local close = bf.CloseButton
    if close and U.StyleClose then pcall(U.StyleClose, close) end
    local title = (bf.TitleContainer and bf.TitleContainer.TitleText) or bf.TitleText
    if title and S.Font then pcall(S.Font, title, 14, "plate") end
  end
  U.Frame(map, { scale = 0.8 })
end
-- the strip along the top (World > Eastern Kingdoms > zone, and the window buttons): Blizzard's
-- red and grey art is drained of its colour and washed in the theme's metal, so it belongs to the
-- same window. Only colours change: every button keeps its own click.
local function tintButton(b, r, g, bl)
  if not b or (b.IsForbidden and b:IsForbidden()) or not b.GetRegions then return end
  for _, t in ipairs({ b:GetRegions() }) do
    if t.IsObjectType and t:IsObjectType("Texture") and t.SetDesaturated then
      t:SetDesaturated(true); t:SetVertexColor(r, g, bl)
    end
  end
end
local function tintStrip()
  if not (skinned and map) then return end
  local c = U.Role and U.Role("metal") or { 0.62, 0.48, 0.28 }
  -- lifted towards white so the buttons' own shading still shows
  local r, g, b = 0.45 + c[1] * 0.55, 0.45 + c[2] * 0.55, 0.45 + c[3] * 0.55
  local nav = map.NavBar
  if nav then
    if U.Skin and U.Skin.Fade then U.Skin.Fade(nav); if nav.overlay then U.Skin.Fade(nav.overlay) end end
    tintButton(nav.home or nav.homeButton, r, g, b)
    for _, btn in ipairs(nav.navList or {}) do
      tintButton(btn, r, g, b)
      tintButton(btn.MenuArrowButton, r, g, b)
    end
  end
  local bf = map.BorderFrame
  local mm = bf and bf.MaximizeMinimizeFrame
  if mm then tintButton(mm.MaximizeButton, r, g, b); tintButton(mm.MinimizeButton, r, g, b) end
end

---------------------------------------------------------------------------------------
-- The bar along the bottom of the map
---------------------------------------------------------------------------------------
local BAR_H = 24
local MUTED = U.MUTED or { 0.74, 0.71, 0.66 }
local function hex(c) return U.Hex and U.Hex(c) or "|cffffffff" end

local function paintBar()
  if not bar then return end
  local t = ns.Theme()
  local r, g, b = ns.Gem()
  bar.line:SetVertexColor(r, g, b, 0.85)
  local v = t.value or { 1, 0.9, 0.6 }
  bar.you:SetTextColor(v[1], v[2], v[3]); bar.cursor:SetTextColor(v[1], v[2], v[3])
  bar.mid:SetTextColor(0.94, 0.92, 0.88)
  for _, b in ipairs({ bar.layers, bar.nearest, bar.search, bar.clear }) do if b and b.paint then b:paint() end end
end

-- your skill in a profession (with any bonus from gear), or nothing if you haven't learned it.
-- Skill lines: Fishing 356, Mining 186, Herbalism 182, Cooking 185, First Aid 129.
function ns.Skill(line)
  if C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID then
    local ok, info = pcall(C_SkillInfo.GetSkillLineInfoByID, line)
    if ok and type(info) == "table" and info.rank and not ns.IsSecret(info.rank) and info.rank > 0 then return info.rank + (info.modifier or 0) end
  end
  if C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID then
    local ok, info = pcall(C_TradeSkillUI.GetProfessionInfoBySkillLineID, line)
    if ok and type(info) == "table" and info.skillLevel and not ns.IsSecret(info.skillLevel) and info.skillLevel > 0 then return info.skillLevel + (info.skillModifier or 0) end
  end
end
function ns.FishingSkill() return ns.Skill(356) end
-- a zone's level range against your own level, in the game's quest colours: yellow while you're
-- inside the range (it's right for you), the low end's colour while it's still above you, the top
-- end's once you've outgrown it
function ns.RangeRGB(lo, hi)
  local mine = UnitLevel and UnitLevel("player")
  local at = lo
  if mine and not ns.IsSecret(mine) then
    if mine >= lo and mine <= hi then at = mine elseif mine > hi then at = hi end
  end
  local c = GetQuestDifficultyColor and GetQuestDifficultyColor(at)
  if c and c.r then return c.r, c.g, c.b end
  return 1, 1, 1
end
-- red: you can't fish there yet. Amber: you can, but some get away. Green: nothing gets away.
local RED, AMBER, GREEN = "|cffff6b5e", "|cffffc84a", "|cff5fe06a"
local function fishColour(base, skill)
  if not skill then return "|cffffffff" end
  return (skill < base and RED) or (skill >= base + 95 and GREEN) or AMBER
end
local function fishRange(base) return math.max(base, 1) .. "-" .. (base + 95) end
ns.FishRange = fishRange
function ns.FishRGB(base, skill)
  if not skill then return 1, 1, 1 end
  if skill < base then return 1, 0.42, 0.37 elseif skill >= base + 95 then return 0.37, 0.88, 0.42 end
  return 1, 0.78, 0.29
end

-- the middle of the bar: levels and fishing for the zone (on a continent map, the zone under the
-- cursor), and how many of the map's flight masters you've learned
local hoverZone, mapKind
function ns.InfoZone() return hoverZone or ns.MapID() end
function ns.RefreshBarInfo()
  if not bar then return end
  local parts = {}
  -- a flight plan takes the middle of the bar while there is one
  local planText = ns.PlanText and ns.PlanText()
  if bar.clear then
    bar.clear:SetShown(planText ~= nil)
    bar.you:ClearAllPoints(); bar.you:SetPoint("LEFT", planText and bar.clear or bar.search or bar.nearest, "RIGHT", 14, 0)
  end
  if planText then
    bar.mid:SetText(planText)
    bar.info:SetWidth(math.max(40, (bar.mid:GetStringWidth() or 200) + 16))
    return
  end
  local id = ns.InfoZone()
  if ns.db.card then id = nil end                 -- the zone card has the zone's details: the bar stays short
  if id and hoverZone then
    local info = C_Map.GetMapInfo(hoverZone)
    if info and info.name then parts[#parts + 1] = "|cffffffff" .. info.name .. "|r" end
  end
  local lv = id and ns.LEVELS and ns.LEVELS[id]
  if lv then
    local col = "|cffffffff"
    local r, g, b = ns.RangeRGB(lv[1], lv[2])
    col = string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
    parts[#parts + 1] = hex(MUTED) .. "Levels|r " .. col .. lv[1] .. "-" .. lv[2] .. "|r"
  end
  local base = id and ns.FISHING and ns.FISHING[id]
  if base and ns.db.fishing then
    parts[#parts + 1] = hex(MUTED) .. "Fishing|r " .. fishColour(base, ns.FishingSkill()) .. fishRange(base) .. "|r"
  end
  local known, all, unchecked = 0, 0, false
  if ns.FlightCount then known, all, unchecked = ns.FlightCount() end
  if ns.db.flights and all > 0 and not hoverZone then
    parts[#parts + 1] = hex(MUTED) .. "Flights|r " .. known .. "/" .. all
      .. (unchecked and (hex(MUTED) .. " (visit a flight master)|r") or "")
  end
  bar.mid:SetText(table.concat(parts, "    "))
  bar.info:SetWidth(math.max(40, (bar.mid:GetStringWidth() or 200) + 16))
end
-- pointing at the middle of the bar spells it out in full
local function infoTip(self)
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  if ns.PlanTip and ns.PlanTip(GameTooltip) then GameTooltip:Show(); return end
  local id = ns.InfoZone()
  local info = id and C_Map.GetMapInfo(id)
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:AddLine(info and info.name or "This map", 1, 0.82, 0)
  local lv = id and ns.LEVELS[id]
  if lv then GameTooltip:AddLine("Levels " .. lv[1] .. " to " .. lv[2], 1, 1, 1) end
  local base = id and ns.FISHING[id]
  local skill = ns.FishingSkill()
  if base then
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Fishing", 0.74, 0.71, 0.66)
    GameTooltip:AddLine("Skill " .. math.max(base, 1) .. " to fish here", 1, 1, 1)
    GameTooltip:AddLine("Skill " .. (base + 95) .. " and no fish gets away", 1, 1, 1)
    for _, area in ipairs(ns.FISHING_AREAS[id] or {}) do
      for _, areaID in ipairs(area[2]) do
        local name = C_Map.GetAreaInfo and C_Map.GetAreaInfo(areaID)
        if name then GameTooltip:AddDoubleLine(name, fishRange(area[1]), 1, 1, 1, 1, 1, 1) end
      end
    end
    if skill then
      local c = (skill < base and { 1, 0.42, 0.37 }) or (skill >= base + 95 and { 0.37, 0.88, 0.42 }) or { 1, 0.78, 0.29 }
      local word = (skill < base and "too low to fish here") or (skill >= base + 95 and "nothing gets away") or "some fish will get away"
      GameTooltip:AddLine("Your fishing is " .. skill .. ": " .. word, c[1], c[2], c[3], true)
    else
      GameTooltip:AddLine("You haven't learned fishing on this character", 0.74, 0.71, 0.66, true)
    end
  elseif info and (info.mapType == 3) then
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("No reliable fishing figure for this zone", 0.74, 0.71, 0.66, true)
  end
  GameTooltip:Show()
end

local function fmt(x, y) return string.format("%.1f, %.1f", x * 100, y * 100) end
local function updateCoords()
  local id = ns.MapID()
  local px, py
  if id and C_Map and C_Map.GetPlayerMapPosition then
    local ok, pos = pcall(C_Map.GetPlayerMapPosition, id, "player")
    px, py = xy(ok and pos or nil)
  end
  -- (0, 0) is what the game gives when you aren't on the map being shown
  if px and (px > 0 or py > 0) then bar.you:SetText(hex(MUTED) .. "You|r  " .. fmt(px, py))
  else bar.you:SetText(hex(MUTED) .. "You|r  " .. hex(MUTED) .. "not on this map|r") end
  local cx, cy
  if scroll and scroll.GetNormalizedCursorPosition and scroll:IsMouseOver() then
    local ok, x, y = pcall(scroll.GetNormalizedCursorPosition, scroll)
    if ok and x and y and not ns.IsSecret(x) and x >= 0 and x <= 1 and y >= 0 and y <= 1 then cx, cy = x, y end
  end
  if cx then bar.cursor:SetText(hex(MUTED) .. "Cursor|r  " .. fmt(cx, cy)) else bar.cursor:SetText("") end
  -- on a continent map: the zone under the cursor, so the bar shows its levels and fishing
  local zone
  if cx and mapKind == 2 and C_Map.GetMapInfoAtPosition then
    local ok, info = pcall(C_Map.GetMapInfoAtPosition, id, cx, cy)
    local zid = ok and type(info) == "table" and info.mapID
    if zid and zid ~= id and info.mapType == 3 then zone = zid end
  end
  if zone ~= hoverZone then hoverZone = zone; ns.RefreshBarInfo() end
  -- the zone card: the zone under the cursor on a continent map, the zone itself on a zone map
  if ns.SetCardZone then
    ns.SetCardZone((mapKind == 2 and hoverZone) or (mapKind == 3 and id) or nil)
    ns.PlaceCard()
  end
end

-- the Layers menu: the same switches as the settings page, without leaving the map
local function onOff(key) return ns.db[key] and "shown" or "hidden" end
local function layersMenu(anchor)
  if not U.Menu then return end
  local function flip(key) return function() ns.Set(key, not ns.db[key]) end end
  local m = U.Menu(anchor, {
    { text = "The map", title = true },
    { text = "Unexplored areas: " .. onOff("reveal"), fn = flip("reveal") },
    { text = "Tint on unexplored areas: " .. (ns.db.tint and "on" or "off"), fn = flip("tint") },
    { text = "Real ground (trial, Riverglades): " .. (ns.db.terrain and "on" or "off"), fn = flip("terrain") },
    { text = "Highlights for your level: " .. (ns.db.levelGlow and "on" or "off"), fn = flip("levelGlow") },
    { text = "Zone card: " .. onOff("card"), fn = flip("card") },
    { text = "Fishing levels: " .. onOff("fishing"), fn = flip("fishing") },
    { text = "Icons", title = true },
    { text = "Flight masters: " .. onOff("flights"), fn = flip("flights") },
    { text = "Dungeons and raids: " .. onOff("dungeons"), fn = flip("dungeons") },
    { text = "Boats and zeppelins: " .. onOff("transports"), fn = flip("transports") },
    { text = "Ways to the next zone: " .. onOff("exits"), fn = flip("exits") },
    { text = "Profession books and quests: " .. onOff("books"), fn = flip("books") },
    { text = "My markers: " .. onOff("markersOn") .. "  (Alt + click)", fn = flip("markersOn") },
    { text = "Quests", title = true },
    { text = "Quests on the map: " .. (ns.db.questTracked and "tracked only" or "all"), fn = flip("questTracked") },
    { text = "Spread out overlapping icons: " .. (ns.db.questSpread and "on" or "off"), fn = flip("questSpread") },
    { text = "Area outlines: " .. (ns.db.questAreas and "on" or "off"), fn = flip("questAreas") },
    { text = "Modern icons: " .. (ns.db.questIcons and "on" or "off"), fn = flip("questIcons") },
    { text = "Progress rings: " .. (ns.db.questRings and "on" or "off"), fn = flip("questRings") },
    { text = "Quest popup: " .. (ns.db.questCard and "on" or "off"), fn = flip("questCard") },
    { text = "Quest log: " .. (ns.db.questLog and "Forge" or "the game's own"), fn = flip("questLog") },
    { text = "Arrow to the nearest hand-in", fn = function() if ns.GuideNearestHandIn then ns.GuideNearestHandIn() end end },
    { text = "", title = true },
    { text = "More settings", fn = function() if ns.OpenSettings then ns.OpenSettings() end end },
  })
  if not m then return end
  -- above the button (it sits at the bottom of the map), and over the map even when it fills the screen
  m:ClearAllPoints(); m:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 4)
  if not m.atlasHooked then
    m.atlasHooked = true
    m.atlasStrata = m:GetFrameStrata()
    m:HookScript("OnHide", function(self) if self.atlasRaised then self.atlasRaised = nil; self:SetFrameStrata(self.atlasStrata or "DIALOG") end end)
  end
  m.atlasRaised = true
  m:SetFrameStrata("TOOLTIP")
end

local function buildBar()
  if bar or not scroll then return end
  bar = CreateFrame("Frame", "ForgeAtlasBar", scroll)
  bar:SetFrameLevel(scroll:GetFrameLevel() + 10)
  bar:SetHeight(BAR_H)
  bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMLEFT", 0, 0)
  bar:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 0, 0)
  bar.bg = U.Solid(bar, "BACKGROUND"); bar.bg:SetAllPoints(); bar.bg:SetVertexColor(0.04, 0.04, 0.05, 0.82)
  bar.line = U.Solid(bar, "BORDER"); bar.line:SetPoint("TOPLEFT"); bar.line:SetPoint("TOPRIGHT")
  if U.Hair then U.Hair(bar.line, "h") else bar.line:SetHeight(1) end
  bar.layers = U.Button(bar, "Layers", 70, 20, "ghost"); bar.layers:SetPoint("LEFT", 4, 0)
  bar.layers.tip = "Choose what Forge Atlas shows on the map."
  bar.layers.onClick = function(self) layersMenu(self) end
  bar.nearest = U.Button(bar, "Nearest flight", 104, 20, "ghost"); bar.nearest:SetPoint("LEFT", bar.layers, "RIGHT", 4, 0)
  bar.nearest.tip = "Points an arrow on your screen at the nearest flight master you've learned."
  bar.nearest.onClick = function() if ns.GuideNearestFlight then ns.GuideNearestFlight() end end
  bar.search = U.Button(bar, "Search", 62, 20, "ghost"); bar.search:SetPoint("LEFT", bar.nearest, "RIGHT", 4, 0)
  bar.search.tip = "Find a zone, dungeon, raid, flight master or one of your markers, and jump to it."
  bar.search.onClick = function(self) if ns.ToggleSearch then ns.ToggleSearch(self) end end
  bar.clear = U.Button(bar, "Clear route", 86, 20, "ghost"); bar.clear:SetPoint("LEFT", bar.search, "RIGHT", 4, 0)
  bar.clear.tip = "Clears the flight plan from the map."
  bar.clear.onClick = function() if ns.ClearPlan then ns.ClearPlan() end end
  bar.clear:Hide()
  bar.you = U.Text(bar, 13, "LEFT"); bar.you:SetPoint("LEFT", bar.search, "RIGHT", 14, 0)
  bar.mid = U.Text(bar, 13, "CENTER")
  bar.info = CreateFrame("Frame", nil, bar); bar.info:SetPoint("CENTER", bar.mid, "CENTER"); bar.info:SetSize(200, BAR_H)
  bar.info:EnableMouse(true)
  bar.info:SetScript("OnEnter", infoTip); bar.info:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- (the game's own quest-log arrow sits in the map's bottom-right corner: the text stops short of it)
  bar.cursor = U.Text(bar, 13, "RIGHT"); bar.cursor:SetPoint("RIGHT", bar, "RIGHT", -92, 0)
  -- the middle text takes the room left between "You" and "Cursor", and is cut short with "..."
  -- when the windowed map is too narrow for all of it, so it can never run over its neighbours
  bar.mid:SetPoint("LEFT", bar.you, "RIGHT", 16, 0); bar.mid:SetPoint("RIGHT", bar.cursor, "LEFT", -16, 0)
  bar.mid:SetJustifyH("CENTER")
  if bar.mid.SetWordWrap then bar.mid:SetWordWrap(false) end
  paintBar()
end

-- the game has plain coordinates of its own; while ours are on, its are switched off so there's
-- only one set on the map, and put back if you turn ours off
local function gameCoords()
  if not (GetCVar and SetCVar) then return end
  local db = ns.db
  for _, cv in ipairs({ "worldMapShowPlayerCoords", "worldMapShowCursorCoords" }) do
    local ok, now = pcall(GetCVar, cv)
    if ok and now ~= nil then
      if db.coords and now == "1" then
        db.gameCoords = db.gameCoords or {}; db.gameCoords[cv] = true
        pcall(SetCVar, cv, "0")
      elseif not db.coords and db.gameCoords and db.gameCoords[cv] then
        db.gameCoords[cv] = nil
        pcall(SetCVar, cv, "1")
      end
    end
  end
end

---------------------------------------------------------------------------------------
-- Resizing the map. The windowed map is scaled as a whole (picture, quest log, icons and text
-- together), by dragging the grip in its bottom-right corner or from the settings page. The size
-- is remembered. The full-screen map is left at the game's own size, since it already fills the
-- screen. If you never change the size, the map's scale is never touched.
---------------------------------------------------------------------------------------
local MIN_SCALE, MAX_SCALE = 0.5, 2
local baseScale, lastSet, scaleRetry, grip, mover
-- Offhand (the two-screen addon) sizes and places the windowed map itself, and has to: it knows
-- where one screen ends and the next begins, and it can do it in combat, when an addon like this
-- one is locked out of the map window. So when Offhand is running, Forge Atlas never sizes the map
-- directly. The grip and the size setting hand the size you choose to Offhand's own map-size
-- setting, which it remembers and applies every time the map opens.
-- (1.5.6 tried the opposite, taking the size away from Offhand. That left nobody sizing the map in
-- combat, so it opened huge across both screens, and it upset the full-screen button.)
local function offhand()
  local O = rawget(_G, "Offhand")
  local S = type(O) == "table" and O.MapScale
  if type(S) == "table" and type(S.Set) == "function" and type(S.GetState) == "function"
    and not (type(O.db) == "table" and O.db.enabled == false) then return S end
end
ns.offhandScale = offhand
local function canChange() return not (InCombatLockdown and InCombatLockdown()) or not (map.IsProtected and map:IsProtected()) end
local function maximized() return map.IsMaximized and map:IsMaximized() and true or false end
-- The remembered spot can be off the screen you're on now: saved with two screens, opened on one, the
-- map sat beyond the right-hand edge and only the zone card could be seen (1.7.1). When too little of
-- the window would show, it's brought fully onto the screen. The saved spot itself is left as it is, so
-- it's right again when the second screen is back. All in screen units; left and top as from GetLeft/GetTop.
-- m is the room the Forge frame needs outside the window (see frameRoom), in the same units.
local NO_ROOM = { l = 0, r = 0, t = 0, b = 0 }
function ns.KeepOn(left, top, w, h, sw, sh, m)
  m = m or NO_ROOM
  return math.max(m.l, math.min(left, sw - w - m.r)), math.min(sh - m.t, math.max(top, h + m.b))
end
function ns.OnScreen(left, top, w, h, sw, sh, m)
  if not (w and h and sw and sh) or w <= 0 or h <= 0 or sw <= 0 or sh <= 0 then return left, top end
  local seenW = math.min(left + w, sw) - math.max(left, 0)
  local seenH = math.min(top, sh) - math.max(top - h, 0)
  if seenW >= math.min(w, sw) * 0.6 and seenH >= math.min(h, sh) * 0.6 and top <= sh + 20 then return left, top end
  return ns.KeepOn(left, top, w, h, sw, sh, m)
end
-- The Forge frame is drawn outside the window's own edges. These are its rails, in the window's units
-- times s (Forge Library's painted frame at the 0.8 used in Skin); nothing when the frame is off.
local function frameRoom(s)
  if not skinned or (U.ThemeKey and U.ThemeKey() == "blizzard") then return NO_ROOM end
  return { l = 18 * s, r = 18 * s, t = 20 * s, b = 23 * s }
end
local windowedScale        -- the windowed size set aside while the map is full screen (Offhand only)
function ns.ApplyScale()
  if not map then return end
  if grip then grip:SetShown(not maximized()) end
  if mover then mover:SetShown(not maximized() and not offhand()) end      -- Offhand has its own way to move the map
  local S = offhand()
  if S then
    -- Offhand sizes and places the windowed map. The one thing it leaves alone is full screen, and
    -- the game lays the full-screen map out expecting the window to be at its plain size (1). An
    -- enlarged window carried into full screen is far too big and the map is cropped, so the
    -- enlargement is taken off while it's full screen and handed back to Offhand afterwards.
    if not canChange() then scaleRetry = true; return end
    local cur = map:GetScale()
    if not cur or ns.IsSecret(cur) then return end
    if maximized() then
      if math.abs(cur - 1) > 0.0001 then windowedScale = cur; map:SetScale(1) end
    elseif windowedScale then
      local ok, done = pcall(S.Set, S, windowedScale)
      if ok and done then windowedScale = nil else scaleRetry = true end
    end
    return
  end
  if not canChange() then scaleRetry = true; return end
  local cur = map:GetScale()
  if not cur or ns.IsSecret(cur) then return end
  baseScale = baseScale or cur
  local want
  if maximized() then
    -- The game makes the full-screen map exactly as tall as the screen, so the Forge frame round it
    -- was cut off at the top and bottom (1.7.2). It's drawn just small enough for the whole frame to
    -- show, in the middle of the screen. (With Offhand the size is left to Offhand and the game.)
    local m = frameRoom(1)
    local w, h, sw, sh = map:GetWidth(), map:GetHeight(), UIParent:GetWidth(), UIParent:GetHeight()
    if m ~= NO_ROOM and w > 0 and h > 0 and sw > 0 and sh > 0 then
      want = math.min(baseScale, sw / (w + m.l + m.r), sh / (h + m.t + m.b))
      map:ClearAllPoints()
      map:SetPoint("CENTER", UIParent, "CENTER", 0, (m.b - m.t) / 2)
    -- without the frame: only put back what we set ourselves
    elseif lastSet and lastSet ~= baseScale and math.abs(cur - lastSet) < 0.0001 then want = baseScale end
  else
    want = baseScale * (ns.db.scale or 1)
  end
  if want and math.abs(cur - want) > 0.0001 then map:SetScale(want) end
  if want then lastSet = want end
  -- A window's position is counted in its own scaled units, so changing the scale alone would
  -- slide the window across the screen. Once you've resized it, its top-left corner is pinned to
  -- the spot on screen where you left it (kept in the screen's units, so it survives a /reload).
  local pos = ns.db.mapPos
  if not maximized() and type(pos) == "table" and pos[1] and pos[2] then
    local s = map:GetScale()
    if s and s > 0 then
      local left, top = ns.OnScreen(pos[1], pos[2], map:GetWidth() * s, map:GetHeight() * s, UIParent:GetWidth(), UIParent:GetHeight(), frameRoom(s))
      map:ClearAllPoints()
      map:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / s, top / s)
    end
  end
end
function ns.SetScale(v)
  v = tonumber(v) or 1
  local S = offhand()
  if S then                                          -- hand the size to Offhand, which keeps it
    v = math.max(0.5, math.min(2.5, math.floor(v * 100 + 0.5) / 100))
    local ok, done = pcall(S.Set, S, v)
    if ok and done then ns.db.scale = v
    else ns.Say("the map can't be resized just now (not in combat or while it's full screen).") end
    return
  end
  v = math.max(MIN_SCALE, math.min(MAX_SCALE, math.floor(v * 100 + 0.5) / 100))
  ns.db.scale = v
  ns.ApplyScale()
end
-- Moving the windowed map: drag it by its title. The game keeps the map where it likes; with Offhand
-- installed Offhand moves it, so this handle is only there without it (1.7.2).
local function buildMover()
  if mover then return end
  local over = map.BorderFrame or map
  mover = CreateFrame("Frame", "ForgeAtlasMover", map)
  mover:SetPoint("TOPLEFT", map, "TOPLEFT", 0, 0); mover:SetPoint("TOPRIGHT", map, "TOPRIGHT", -60, 0)   -- clear of the window's buttons
  mover:SetHeight(22)
  mover:SetFrameLevel(math.min(9000, over:GetFrameLevel() + 60))
  mover:EnableMouse(true)
  local held
  local function drop(self)
    self:SetScript("OnUpdate", nil)
    if not held then return end
    held = nil
    if ns.RefreshCard then ns.RefreshCard() end      -- the zone card may fit on the other side now
  end
  mover:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" or not canChange() or maximized() then return end
    local ui, eff = UIParent:GetEffectiveScale(), map:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    held = { x = map:GetLeft() * eff / ui - cx / ui, y = map:GetTop() * eff / ui - cy / ui }
    self:SetScript("OnUpdate", function()
      if not held or not canChange() then return drop(self) end
      local x, y = GetCursorPosition()
      local s = map:GetScale()
      local left, top = ns.KeepOn(x / ui + held.x, y / ui + held.y, map:GetWidth() * s, map:GetHeight() * s, UIParent:GetWidth(), UIParent:GetHeight(), frameRoom(s))
      ns.db.mapPos = { left, top }
      map:ClearAllPoints()
      map:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / s, top / s)
    end)
  end)
  mover:SetScript("OnMouseUp", drop)
  mover:SetScript("OnHide", drop)
end
local function buildGrip()
  if grip then return end
  local over = map.BorderFrame or map
  grip = CreateFrame("Button", "ForgeAtlasGrip", map)
  grip:SetSize(18, 18)
  grip:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", -1, 1)
  grip:SetFrameLevel(math.min(9000, over:GetFrameLevel() + 60))
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetAlpha(0.7)
  grip:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local function tip(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT"); GameTooltip:SetText("Drag to resize the map")
    local shown = offhand() and map:GetScale() or ns.db.scale or 1
    GameTooltip:AddLine(math.floor(shown * 100 + 0.5) .. "%   ·   right-click to reset", 1, 1, 1); GameTooltip:Show()
  end
  grip:SetScript("OnEnter", function(self) self:SetAlpha(1); tip(self) end)
  grip:SetScript("OnLeave", function(self) self:SetAlpha(0.7); GameTooltip:Hide() end)
  local start
  grip:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" or not canChange() then return end
    local ui = UIParent:GetEffectiveScale()
    local eff = map:GetEffectiveScale()
    -- where the window's top-left corner is on screen (that corner stays put while you drag), and how
    -- wide the window would be at 100%: the size is then simply how far right of the corner the cursor is
    start = { left = map:GetLeft() * eff / ui, top = map:GetTop() * eff / ui, width = map:GetWidth() * (baseScale or 1) }
    if offhand() then
      -- with Offhand: show the new size live while you drag, then give it to Offhand on release
      start.width, start.offhand = map:GetWidth() * (eff / ui) / math.max(0.0001, map:GetScale()), true
      self:SetScript("OnUpdate", function()
        if not start or start.width <= 0 or not canChange() then return end
        local x = GetCursorPosition() / ui
        local s = math.max(0.5, math.min(2.5, (x - start.left) / start.width))
        start.want = s
        map:SetScale(s)
        map:ClearAllPoints(); map:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", start.left / s, start.top / s)   -- corner stays put
      end)
      return
    end
    ns.db.mapPos = { start.left, start.top }
    self:SetScript("OnUpdate", function()
      if not start or start.width <= 0 then return end
      local x = GetCursorPosition() / ui
      ns.SetScale((x - start.left) / start.width)
      if GameTooltip:IsOwned(self) then tip(self) end
    end)
  end)
  grip:SetScript("OnMouseUp", function(self, button)
    self:SetScript("OnUpdate", nil)
    if start and start.offhand and start.want then ns.SetScale(start.want) end
    if button == "RightButton" and canChange() then ns.SetScale(1) end
    start = nil
    if U.PaintFrames then pcall(U.PaintFrames) end        -- sharp frame art for the new size
    if ns.RefreshOptions then ns.RefreshOptions() end
  end)
  grip:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil); start = nil end)
end

---------------------------------------------------------------------------------------
-- The quest log's size (1.9.0). The game gives the log a third of the window and large text. It's
-- scaled as a whole (text, lines and tabs together) and the window is made narrower to match, so the
-- map picture itself keeps its size and more quests fit. The bar between the two can be dragged: the
-- window keeps its width, and what the log gives up the map gains.
--
-- The map picture hangs off the strip above it, which the game moves whenever the log opens or shuts,
-- working out the zoom from it there and then. So the picture is given an edge of our own that's right
-- in every case (the same place with the log open or shut), and the game never sees a wrong width.
-- None of the game's own numbers are written to, and none of its code is called.
---------------------------------------------------------------------------------------
local LOG_MIN, LOG_MAX, LOG_USUAL = 0.5, 1, 0.8
local pictureEdge, divider, logRetry, logNow, detailsMore
local function logSize() return math.max(LOG_MIN, math.min(LOG_MAX, tonumber(ns.db.logSize) or LOG_USUAL)) end
local function gamepad()
  if not (InputUtil and InputUtil.IsGamepadUIEnabled) then return false end
  local ok, on = pcall(InputUtil.IsGamepadUIEnabled)
  return ok and on and true or false
end
local function placeEdge(full)
  pictureEdge:ClearAllPoints()
  if full then pictureEdge:SetPoint("TOPRIGHT", map, "TOPRIGHT", -3, 0)
  else pictureEdge:SetPoint("TOPRIGHT", map, "TOPLEFT", map.minimizedWidth - 3, 0) end
end
-- the log at a size s: 1 is exactly the game's own layout
local function layoutLog(s)
  local log, wide = map.QuestLog, map.questLogWidth
  local list = QuestScrollFrame
  if logNow ~= s then
    logNow = s
    log:SetScale(s)
    -- its places are counted in its own scaled units. (Offhand may lift the bottom one: it's only
    -- set when the size changes, and Offhand sees to it again from there.)
    log:SetPoint("TOPRIGHT", map, "TOPRIGHT", -3 / s, -25 / s)
    log:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", -3 / s, 3 / s)
    if s < 1 and list and list.Background then list.Background:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 0, 0) end
    -- the page for one quest is a set height: it's given the room the smaller scale leaves below it
    local page = log.DetailsFrame
    if page and page.ScrollFrame then
      detailsMore = (map.minimizedHeight - 28) * (1 / s - 1)
      page:SetHeight(502 + detailsMore); page.ScrollFrame:SetHeight(430 + detailsMore)
      if page:IsVisible() and page.Bg then page.Bg:SetHeight(440 + detailsMore) end
    end
  end
  if log:IsShown() and not maximized() then
    map:SetWidth(map.minimizedWidth + wide * s)
    map.TitleCanvasSpacerFrame:SetPoint("BOTTOMRIGHT", map, "TOPRIGHT", -3 - wide * s, -67)
  end
end
function ns.ApplyLogSize()
  if not pictureEdge then return end
  if not canChange() then logRetry = true; return end
  scroll:SetPoint("RIGHT", pictureEdge, "RIGHT", 0, 0)
  layoutLog(gamepad() and 1 or logSize())
end
function ns.SetLogSize(v)
  ns.db.logSize = math.max(LOG_MIN, math.min(LOG_MAX, math.floor((tonumber(v) or LOG_USUAL) * 100 + 0.5) / 100))
  ns.ApplyLogSize()
  if ns.RefreshCard then ns.RefreshCard() end
  if ns.RefreshOptions then ns.RefreshOptions() end
end
local function buildDivider()
  divider = CreateFrame("Frame", "ForgeAtlasDivider", map.QuestLog)      -- (the log's own: it hides with it)
  divider:SetPoint("TOPLEFT", scroll, "TOPRIGHT", -3, 0); divider:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 6, 26)
  divider:SetFrameLevel(math.min(9000, map.QuestLog:GetFrameLevel() + 300))
  divider:EnableMouse(true)
  divider.line = U.Solid(divider, "OVERLAY", 1); divider.line:SetPoint("TOP"); divider.line:SetPoint("BOTTOM"); divider.line:SetWidth(2)
  divider.knob = U.Solid(divider, "OVERLAY", 2); divider.knob:SetPoint("CENTER"); divider.knob:SetSize(6, 54)
  local over, start
  local function paint()
    local r, g, b = ns.Gem()
    divider.line:SetVertexColor(r, g, b, (over or start) and 0.9 or 0)
    divider.knob:SetVertexColor(r, g, b, (over or start) and 1 or 0.6)
  end
  local function tip()
    GameTooltip:SetOwner(divider, "ANCHOR_CURSOR_RIGHT", 16, 0); GameTooltip:SetText("Drag to share the room between map and quests")
    GameTooltip:AddLine("Quest log " .. math.floor(logSize() * 100 + 0.5) .. "%   ·   right-click to reset", 1, 1, 1); GameTooltip:Show()
  end
  divider.paint = paint
  divider:SetScript("OnEnter", function() over = true; paint(); tip() end)
  divider:SetScript("OnLeave", function() over = nil; paint(); GameTooltip:Hide() end)
  local function drop()
    divider:SetScript("OnUpdate", nil)
    local done = start
    start = nil; paint()
    if not (done and done.size) then return end
    ns.SetLogSize(done.size)
    -- the map's own new size, kept the same way the corner grip keeps it (Offhand is told, if it's there)
    ns.SetScale(done.scale / (offhand() and 1 or baseScale or 1))
    if U.PaintFrames then pcall(U.PaintFrames) end
    if ns.RefreshOptions then ns.RefreshOptions() end
  end
  divider:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" or not canChange() or maximized() or gamepad() then return end
    local s, ui = map:GetScale(), UIParent:GetEffectiveScale()
    local per = map:GetEffectiveScale() / ui / s                  -- one of the window's units on screen, at scale 1
    local small, large = MIN_SCALE * (baseScale or 1), MAX_SCALE * (baseScale or 1)
    if offhand() then small, large = 0.5, 2.5 end
    start = { left = map:GetLeft() * s * per, top = map:GetTop() * s * per, whole = map:GetWidth() * s,
      off = (map.minimizedWidth - 3) * s * per - GetCursorPosition() / ui }
    divider:SetScript("OnUpdate", function()
      if not start then return end
      if not canChange() then return drop() end
      -- the bar goes where the cursor is; the window's width on screen stays as it was
      local want = (GetCursorPosition() / ui + start.off) / per / (map.minimizedWidth - 3)
      want = math.max(start.whole / (map.minimizedWidth + map.questLogWidth * LOG_MAX), math.min(start.whole / (map.minimizedWidth + map.questLogWidth * LOG_MIN), want))
      want = math.max(small, math.min(large, want))
      local size = math.max(LOG_MIN, math.min(LOG_MAX, (start.whole / want - map.minimizedWidth) / map.questLogWidth))
      if start.scale and math.abs(want - start.scale) < 0.001 then return end
      if not start.scale and math.abs(want - s) < 0.002 then return end          -- a click, not a drag
      start.scale, start.size = want, size
      ns.db.logSize = size
      if not offhand() then ns.db.mapPos = { start.left, start.top } end
      map:SetScale(want)
      layoutLog(size)
      map:ClearAllPoints(); map:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", start.left / (want * per), start.top / (want * per))
      if GameTooltip:IsOwned(divider) then tip() end
    end)
  end)
  divider:SetScript("OnMouseUp", function(_, button)
    drop()
    if button == "RightButton" and canChange() then ns.SetLogSize(LOG_USUAL) end
  end)
  divider:SetScript("OnHide", drop)
  paint()
end
local function startLogSize()
  local log = map.QuestLog
  if not (log and map.TitleCanvasSpacerFrame and map.UpdateSpacerFrameAnchoring and EventRegistry and EventRegistry.RegisterCallback
    and type(map.minimizedWidth) == "number" and type(map.minimizedHeight) == "number" and type(map.questLogWidth) == "number") then return end
  pictureEdge = CreateFrame("Frame", nil, map); pictureEdge:SetSize(1, 1)
  placeEdge(maximized())
  -- both are told before the window changes size, so the picture's edge is right by the time it does
  local owner = {}
  EventRegistry:RegisterCallback("WorldMapMaximized", function() placeEdge(true) end, owner)
  EventRegistry:RegisterCallback("WorldMapMinimized", function() placeEdge(false) end, owner)
  hooksecurefunc(map, "UpdateSpacerFrameAnchoring", function() ns.ApplyLogSize() end)
  local page = log.DetailsFrame
  if page and page.AdjustBackgroundTexture then
    hooksecurefunc(page, "AdjustBackgroundTexture", function(_, t)
      if t == page.Bg and (detailsMore or 0) > 0 then t:SetHeight(440 + detailsMore) end
    end)
  end
  buildDivider()
  ns.ApplyLogSize()
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("PLAYER_REGEN_DISABLED"); ev:RegisterEvent("PLAYER_REGEN_ENABLED")
  ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
      if logRetry then logRetry = nil; placeEdge(maximized()); ns.ApplyLogSize() end
    elseif map.IsProtected and map:IsProtected() then
      -- a locked map can't be laid out by us in a fight: the game's own layout goes back for its length
      logRetry = true
      layoutLog(1)
      scroll:SetPoint("RIGHT", map.TitleCanvasSpacerFrame, "RIGHT", 0, 0)
    end
  end)
end

---------------------------------------------------------------------------------------
-- Keeping in step with the map. One loop, running only while the map is open: when you change
-- zone map everything is drawn afresh, when you zoom the icons are put back at their size, and
-- the coordinates are read 20 times a second.
---------------------------------------------------------------------------------------
-- How much bigger than normal the windowed map has been made (1 = normal size or smaller, and
-- always 1 when it's full screen). Making the window bigger magnifies everything inside it, so the
-- icons, their names, the bar and the cards are shrunk by this much to stay their usual size on
-- screen: a bigger map then shows more room round them, not just bigger icons.
function ns.WindowScale()
  if not map or (map.IsMaximized and map:IsMaximized()) then return 1 end
  local eff, ui = map:GetEffectiveScale(), UIParent:GetEffectiveScale()
  if not eff or not ui or ui <= 0 or ns.IsSecret(eff) then return 1 end
  return math.max(1, math.min(2.5, eff / ui))
end
local lastMap, lastScale, lastW, lastWin, since = nil, nil, nil, nil, 0
local function tick(_, elapsed)
  if not canvas then return end
  local id, sc, w = ns.MapID(), canvas:GetScale(), canvas:GetWidth()
  local win = ns.WindowScale()
  if win ~= lastWin then                           -- the window was resized: keep our things their usual size
    lastWin = win
    if bar then bar:SetScale(1 / win) end
    if ns.LayoutPins then ns.LayoutPins() end
    if ns.LayoutTerrain then ns.LayoutTerrain() end
    if ns.RefreshCard then ns.RefreshCard() end
  end
  if id ~= lastMap then
    lastMap, lastScale, lastW = id, sc, w
    local info = id and C_Map.GetMapInfo and C_Map.GetMapInfo(id)
    mapKind, hoverZone = info and info.mapType, nil
    if ns.RebuildPins then ns.RebuildPins() end
    if ns.LayoutTerrain then ns.LayoutTerrain() end
    pcall(tintStrip)                                -- (the strip gains a button each time you go a level deeper)
    ns.RefreshBarInfo()
    if ns.RefreshCard then ns.RefreshCard() end
  elseif sc ~= lastScale or w ~= lastW then
    lastScale, lastW = sc, w
    if ns.LayoutPins then ns.LayoutPins() end
    if ns.LayoutTerrain then ns.LayoutTerrain() end
  end
  since = since + (elapsed or 0)
  if since >= 0.05 then
    since = 0
    if bar and bar:IsShown() then updateCoords() end
  end
end
function ns.Redraw() lastMap = nil end      -- draw everything afresh on the next frame

-- a setting changed
function ns.Apply(key)
  if not map then return end
  if key == "skin" and ns.db.skin then Skin() end
  if key == "coords" or key == nil then
    gameCoords()
    if bar then bar:SetShown(ns.db.coords) end
  end
  if key == nil or key == "scale" then ns.ApplyScale() end
  if (key == nil or key == "arrowSize") and ns.PlaceArrow then ns.PlaceArrow() end
  if key == nil or key == "logSize" then ns.ApplyLogSize() end
  if ns.HideGameFlights then ns.HideGameFlights() end
  if ns.RefreshReveal then ns.RefreshReveal() end
  if ns.RefreshQuests then ns.RefreshQuests() end
  if (key == nil or key == "questLog") and ns.RefreshQuestLog then ns.RefreshQuestLog(); ns.RefreshQuestPage() end
  ns.Redraw()
  if ns.RefreshOptions then ns.RefreshOptions() end
end

function ns.StartMap()
  map = WorldMapFrame
  if not map then return end
  scroll = map.ScrollContainer or (map.GetCanvasContainer and map:GetCanvasContainer())
  canvas = (map.GetCanvas and map:GetCanvas()) or (scroll and scroll.Child)
  if not (scroll and canvas) then return end
  pcall(Skin)
  buildBar()
  gameCoords()
  if bar then bar:SetShown(ns.db.coords) end
  local driver = CreateFrame("Frame", nil, map)         -- a child of the map: it only runs while the map is open
  driver:SetScript("OnUpdate", tick)
  driver:SetScript("OnShow", function()
    lastMap = nil
    if ns.HookReveal then ns.HookReveal() end
    ns.ApplyScale()
    -- (and once more a moment later: the game places the window as it opens it)
    if C_Timer and C_Timer.After then C_Timer.After(0, function() if map:IsShown() then ns.ApplyScale() end end) end
  end)
  buildGrip()
  buildMover()
  startLogSize()
  if map.SynchronizeDisplayState then hooksecurefunc(map, "SynchronizeDisplayState", function() ns.ApplyScale() end) end
  -- a size change asked for mid-fight is made when the fight ends; a new fishing skill recolours the bar
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("PLAYER_REGEN_ENABLED"); ev:RegisterEvent("SKILL_LINES_CHANGED")
  ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
      if scaleRetry then scaleRetry = nil; ns.ApplyScale() end
    elseif map:IsShown() then ns.RefreshBarInfo(); if ns.RefreshCard then ns.RefreshCard() end end
  end)
  ns.ApplyScale()
  if ns.HookReveal then ns.HookReveal() end
  if ns.HideGameFlights then ns.HideGameFlights() end
  if U.On then
    U.On("THEME_CHANGED", "atlas", function()
      pcall(Skin); pcall(tintStrip); paintBar(); ns.RefreshBarInfo()
      if divider then divider.paint() end
      if ns.RefreshCard then ns.RefreshCard() end
      if ns.PaintPins then ns.PaintPins() end
    end)
  end
end
