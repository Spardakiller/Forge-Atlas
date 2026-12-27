-- Forge Atlas - getting there:
--   The flight planner   Click one flight master, then another: the route you'd fly is drawn along
--                        the real flight lines, with its stops, cost and time in the bar.
--   The arrow            Right-click a flight master, dungeon or dock (or press "Nearest flight")
--                        and a small arrow on your screen points the way, with the distance.
--
-- Times: Forge UI's flight bar times every flight you take. Where it has timed the trip (or each
-- leg of it), the planner shows that exact time; otherwise it works the time out from the route's
-- length and says "about". Costs are the game's own price for each leg, added up.
local ADDON, ns = ...
local U = ns.U
local F = ns.FLIGHTS

---------------------------------------------------------------------------------------
-- The flight planner
---------------------------------------------------------------------------------------
local SPEED = 30                -- yards a second: a classic flight, near enough, when no time is known
local startNode, plan           -- the first flight master clicked; the route planned
local routeLines = ns.LineSet()

function ns.PlanStart() return startNode end
function ns.HasPlan() return plan ~= nil end

-- the shortest way through the flight network. learnedOnly: only through flight masters you have
local function route(from, to, learnedOnly)
  local dist, prev, via, done = { [from] = 0 }, {}, {}, {}
  while true do
    local best, bd
    for id, d in pairs(dist) do if not done[id] and (not bd or d < bd) then best, bd = id, d end end
    if not best then return end
    if best == to then break end
    done[best] = true
    for _, path in ipairs(ns.RoutesFrom(best)) do
      local nxt = path[2]
      local n = F.nodes[nxt]
      if n and ns.FlightUsable(n) and (not learnedOnly or ns.FlightLearned(n) or nxt == to) then
        local nd = bd + path[3]
        if not dist[nxt] or nd < dist[nxt] then dist[nxt], prev[nxt], via[nxt] = nd, best, path end
      end
    end
  end
  local legs, id = {}, to
  while id ~= from do table.insert(legs, 1, via[id]); id = prev[id] end
  return legs
end
local function timed(a, b)
  local t = type(ForgeCharacterDB) == "table" and ForgeCharacterDB.flightTimes
  return type(t) == "table" and tonumber(t[a .. "|" .. b]) or nil
end
local function clock(secs) return string.format("%d:%02d", math.floor(secs / 60), math.floor(secs % 60)) end
local function short(name) return (name:match("^%s*([^,]+)") or name) end

local function makePlan(from, to)
  local legs, learnedOnly = route(from, to, true), true
  if not legs then legs, learnedOnly = route(from, to, false), false end
  if not legs then return nil end
  local a, b = F.nodes[from], F.nodes[to]
  local cost, secs, exact = 0, 0, true
  for _, path in ipairs(legs) do
    cost = cost + (path[4] or 0)
    local t = timed(F.nodes[path[1]][1], F.nodes[path[2]][1])
    if t then secs = secs + t else secs = secs + path[3] / SPEED; exact = false end
  end
  local whole = timed(a[1], b[1])                 -- the whole trip, timed before: better than its legs added up
  if whole then secs, exact = whole, true end
  local stops = {}
  for i = 1, #legs - 1 do stops[#stops + 1] = short(F.nodes[legs[i][2]][1]) end
  return { from = from, to = to, legs = legs, cost = cost, secs = secs, exact = exact, stops = stops,
    usable = learnedOnly and ns.FlightLearned(a) and ns.FlightLearned(b) }
end

-- the route on the map you're looking at
function ns.DrawPlan()
  ns.ClearLines(routeLines)
  local mapID = ns.MapID()
  if not (plan and mapID) then return end
  local r, g, b = 1, 0.92, 0.55
  local alpha = plan.usable and 1 or 0.55
  local function inside(x, y) return x and x >= 0 and x <= 1 and y >= 0 and y <= 1 end
  for _, path in ipairs(plan.legs) do
    local cont, pts = F.nodes[path[1]][2], path[5]
    local px, py = ns.ToMap(cont, pts[1], pts[2], mapID, true)
    for k = 3, #pts, 2 do
      local x, y = ns.ToMap(cont, pts[k], pts[k + 1], mapID, true)
      if px and x and inside(px, py) and inside(x, y) then
        ns.AddLine(routeLines, px, py, x, y, 6, 0, 0, 0, alpha * 0.7, 2)
        ns.AddLine(routeLines, px, py, x, y, 3, r, g, b, alpha, 3)
      end
      px, py = x, y
    end
  end
end

-- the plan in words, for the bar: "Lakeshire > Booty Bay   2 stops   1g 20s   about 6:40"
function ns.PlanText()
  if plan then
    local a, b = F.nodes[plan.from], F.nodes[plan.to]
    local parts = { "|cffffeb8c" .. short(a[1]) .. " > " .. short(b[1]) .. "|r" }
    parts[#parts + 1] = #plan.stops == 0 and "direct" or (#plan.stops == 1 and "1 stop" or (#plan.stops .. " stops"))
    parts[#parts + 1] = ns.Money(plan.cost)
    parts[#parts + 1] = (plan.exact and "" or "about ") .. clock(plan.secs)
    if not plan.usable then parts[#parts + 1] = "|cffffc84aneeds flight masters you haven't learned|r" end
    return table.concat(parts, "    ")
  elseif startNode then
    return "|cffffeb8cFlying from " .. short(F.nodes[startNode][1]) .. "|r    now click where you're flying to"
  end
end
function ns.PlanTip(tip)
  if not plan then return false end
  local a, b = F.nodes[plan.from], F.nodes[plan.to]
  tip:AddLine(short(a[1]) .. " to " .. short(b[1]), 1, 0.82, 0)
  if #plan.stops > 0 then tip:AddLine("Through " .. table.concat(plan.stops, ", "), 1, 1, 1, true) else tip:AddLine("A direct flight", 1, 1, 1) end
  tip:AddDoubleLine("Cost", ns.Money(plan.cost), 0.74, 0.71, 0.66, 1, 1, 1)
  tip:AddDoubleLine("Time", (plan.exact and "" or "about ") .. clock(plan.secs), 0.74, 0.71, 0.66, 1, 1, 1)
  tip:AddLine(plan.exact and "Timed on your own flights." or "Worked out from the route's length: it's timed exactly once you've flown it.", 0.74, 0.71, 0.66, true)
  if not plan.usable then tip:AddLine("You haven't learned every flight master on this route yet.", 1, 0.78, 0.29, true) end
  return true
end

function ns.ClearPlan()
  startNode, plan = nil, nil
  ns.ClearLines(routeLines)
  if ns.Redraw then ns.Redraw() end
end
-- a flight master was clicked
function ns.PlanClick(id)
  if plan or not startNode then
    plan, startNode = nil, id                       -- a fresh plan starts here
  elseif id == startNode then
    startNode = nil                                 -- clicked again: never mind
  else
    plan = makePlan(startNode, id)
    if not plan then ns.Say("no flight route between " .. short(F.nodes[startNode][1]) .. " and " .. short(F.nodes[id][1]) .. ".") end
    startNode = nil
  end
  if ns.Redraw then ns.Redraw() end
end

---------------------------------------------------------------------------------------
-- Where you are, in world yards (asked of the game through the continent's map)
---------------------------------------------------------------------------------------
local function continentMap()
  if not (C_Map and C_Map.GetBestMapForUnit) then return end
  local id = C_Map.GetBestMapForUnit("player")
  for _ = 1, 6 do
    local info = id and C_Map.GetMapInfo(id)
    if not info then return end
    if info.mapType == 2 then return id end
    id = info.parentMapID
  end
end
local function whereAmI()
  local cm = continentMap()
  if not cm then return end
  local ok, pos = pcall(C_Map.GetPlayerMapPosition, cm, "player")
  local mx, my = ns.XY(ok and pos or nil)
  if not mx or (mx == 0 and my == 0) then return end
  local ok2, cont, v = pcall(C_Map.GetWorldPosFromMapPos, cm, CreateVector2D(mx, my))
  local wx, wy = ns.XY(ok2 and v or nil)
  if not wx or not cont or ns.IsSecret(cont) then return end
  return cont, wx, wy
end

---------------------------------------------------------------------------------------
-- The arrow
---------------------------------------------------------------------------------------
local MEDIA = "Interface\\AddOns\\" .. (ns.ADDON or "ForgeAtlas") .. "\\Media\\"
local arrow, target
local ARRIVE = 12               -- yards: close enough to call it found

-- The arrow is a small compass, drawn in layers so each part can take your theme's colours:
-- a dark dial, a metal bezel (the theme's metal), gems in its settings and the arrow itself (the
-- theme's gem colour), and a soft glow behind the arrow. Only the arrow and its glow turn.
local SERIF = (U.media or "Interface\\AddOns\\ForgeLibrary\\Media\\") .. "Cardo-Bold.ttf"
local function paintArrow()
  if not arrow then return end
  local r, g, b = ns.Gem()
  local m = U.Role and U.Role("metal") or { 0.86, 0.68, 0.36 }
  -- the bezel's art is shaded grey: lifted a little so a dark metal still shows its shading
  arrow.bezel:SetVertexColor(0.25 + m[1] * 0.75, 0.25 + m[2] * 0.75, 0.25 + m[3] * 0.75)
  arrow.gems:SetVertexColor(r, g, b)
  arrow.tip:SetVertexColor(0.3 + r * 0.7, 0.3 + g * 0.7, 0.3 + b * 0.7)
  arrow.glow:SetVertexColor(r, g, b, 0.6)
  local t = ns.Theme()
  local plate = t.plate or t.value or { 1, 0.86, 0.5 }
  arrow.name:SetTextColor(plate[1], plate[2], plate[3])
end
local function layerTex(file, layer, sub, size)
  local t = arrow:CreateTexture(nil, layer, nil, sub or 0)
  t:SetTexture(MEDIA .. file); t:SetPoint("CENTER"); t:SetSize(size, size)
  return t
end
local function build()
  if arrow then return arrow end
  local SIZE = 92
  arrow = CreateFrame("Frame", "ForgeAtlasArrow", UIParent)
  arrow:SetSize(SIZE, SIZE); arrow:SetFrameStrata("MEDIUM"); arrow:SetClampedToScreen(true)
  arrow.dial = layerTex("Compass_Dial", "BACKGROUND", 0, SIZE)
  arrow.glow = layerTex("Compass_Glow", "BORDER", 0, SIZE); arrow.glow:SetBlendMode("ADD")
  arrow.tip = layerTex("Arrow", "ARTWORK", 0, SIZE)
  arrow.bezel = layerTex("Compass_Bezel", "ARTWORK", 2, SIZE)
  arrow.gems = layerTex("Compass_Gems", "OVERLAY", 0, SIZE)
  arrow.name = arrow:CreateFontString(nil, "OVERLAY")
  arrow.name:SetFontObject(U.FontObj(17, "OUTLINE", SERIF)); arrow.name:SetPoint("TOP", arrow, "BOTTOM", 0, -2)
  arrow.dist = U.Text(arrow, 13, "CENTER", "OVERLAY", "OUTLINE"); arrow.dist:SetPoint("TOP", arrow.name, "BOTTOM", 0, -2)
  arrow.dist:SetTextColor(0.94, 0.92, 0.88)
  -- drag it anywhere (it stays there, even after a /reload); right-click to put it away
  arrow:EnableMouse(true); arrow:SetMovable(true); arrow:RegisterForDrag("LeftButton")
  arrow:SetScript("OnDragStart", arrow.StartMoving)
  arrow:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint(1)
    ns.db.arrowPos = { p, rp, x, y }
  end)
  arrow:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then ns.GuideTo(nil) end end)
  arrow:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:SetText("Forge Atlas arrow")
    GameTooltip:AddLine("Drag to move. Right-click to put it away.", 1, 1, 1); GameTooltip:Show()
  end)
  arrow:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local pos = ns.db.arrowPos
  if type(pos) == "table" and pos[1] then arrow:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
  else arrow:SetPoint("TOP", UIParent, "TOP", 0, -170) end
  local since = 0
  arrow:SetScript("OnUpdate", function(self, elapsed)
    since = since + elapsed
    if since < 0.05 then return end
    since = 0
    if not target then self:Hide(); return end
    local cont, wx, wy = whereAmI()
    if not cont then self.tip:SetAlpha(0.3); self.glow:SetAlpha(0); self.dist:SetText("position not available here"); return end
    if cont ~= target.cont then self.tip:SetAlpha(0.3); self.glow:SetAlpha(0); self.dist:SetText("on another continent"); return end
    -- world X runs north and world Y runs west; the game's facing is 0 for north and grows
    -- anticlockwise (towards west), and so does a texture's rotation: the three line up
    local dx, dy = target.x - wx, target.y - wy
    local yards = math.sqrt(dx * dx + dy * dy)
    if yards <= ARRIVE then ns.Say("you've reached " .. target.name .. "."); ns.GuideTo(nil); return end
    local facing = GetPlayerFacing and GetPlayerFacing()
    if facing and not ns.IsSecret(facing) then
      local turn = math.atan2(dy, dx) - facing
      self.tip:SetAlpha(1); self.tip:SetRotation(turn)
      self.glow:SetAlpha(1); self.glow:SetRotation(turn)
    else self.tip:SetAlpha(0.3); self.glow:SetAlpha(0) end
    self.dist:SetText(yards >= 1000 and string.format("%.1fk yards", yards / 1000) or (math.floor(yards + 0.5) .. " yards"))
  end)
  paintArrow()
  return arrow
end
-- point the arrow at a place ({ name, cont, x, y } in world yards), or put it away (nil)
function ns.GuideTo(t)
  target = t
  if not t then if arrow then arrow:Hide() end; return end
  build()
  arrow.name:SetText((t.name:match("^%s*([^,]+)") or t.name))
  arrow.dist:SetText("")
  arrow:Show()
end
function ns.WhereAmI() return whereAmI() end

-- When you die: the arrow points to your corpse while you're a ghost, and goes back to whatever
-- it was pointing at before once you're alive again.
local before
local function corpseTarget()
  if not (C_DeathInfo and C_DeathInfo.GetCorpseMapPosition and C_Map.GetBestMapForUnit) then return end
  local ok0, id = pcall(C_Map.GetBestMapForUnit, "player")
  if not ok0 then return end
  for _ = 1, 4 do                                     -- your zone's map, then the maps above it
    if type(id) ~= "number" or ns.IsSecret(id) then return end
    local ok, v = pcall(C_DeathInfo.GetCorpseMapPosition, id)
    local x, y = ns.XY(ok and v or nil)
    if x and (x ~= 0 or y ~= 0) then
      local ok2, cont, w = pcall(C_Map.GetWorldPosFromMapPos, id, CreateVector2D(x, y))
      local wx, wy = ns.XY(ok2 and w or nil)
      if wx and cont and not ns.IsSecret(cont) then return { name = "Your corpse", cont = cont, x = wx, y = wy, corpse = true } end
    end
    local info = C_Map.GetMapInfo(id)
    id = info and info.parentMapID
  end
end
local function corpseCheck()
  if not ns.db then return end
  local ghost = UnitIsGhost and UnitIsGhost("player")
  if ns.IsSecret(ghost) then return end
  if ghost and ns.db.corpseArrow then
    if target and target.corpse then return end
    local t = corpseTarget()
    if t then before = target; ns.GuideTo(t) end
  elseif target and target.corpse then
    ns.GuideTo(before); before = nil
  end
end
do
  local ev = CreateFrame("Frame")
  for _, e in ipairs({ "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
  ev:SetScript("OnEvent", function()
    pcall(corpseCheck)
    -- (the game takes a moment to say where the corpse is after you release)
    if C_Timer and C_Timer.After then C_Timer.After(1.5, function() pcall(corpseCheck) end) end
  end)
end

-- the nearest flight master you've learned, from where you stand
function ns.GuideNearestFlight()
  local cont, wx, wy = whereAmI()
  if not cont then ns.Say("can't tell where you are here (inside a dungeon, perhaps)."); return end
  local best, bd
  for _, n in pairs(F.nodes) do
    if n[2] == cont and ns.FlightUsable(n) and ns.FlightLearned(n) then
      local d = (n[3] - wx) ^ 2 + (n[4] - wy) ^ 2
      if not bd or d < bd then best, bd = n, d end
    end
  end
  if not best then ns.Say("no learned flight master on this continent yet: open a flight master's map once and they'll be remembered."); return end
  ns.GuideTo({ name = best[1], cont = best[2], x = best[3], y = best[4] })
  ns.Say("nearest flight master you've learned: " .. best[1] .. ".")
end
if U.On then U.On("THEME_CHANGED", "atlas-arrow", paintArrow) end
