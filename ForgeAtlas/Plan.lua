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

local function paintArrow()
  if not arrow then return end
  local r, g, b = ns.Gem()
  arrow.tip:SetVertexColor(r, g, b)
  arrow.ring:SetVertexColor(r, g, b, 0.9)
end
local function build()
  if arrow then return arrow end
  arrow = CreateFrame("Frame", "ForgeAtlasArrow", UIParent)
  arrow:SetSize(56, 56); arrow:SetFrameStrata("MEDIUM"); arrow:SetClampedToScreen(true)
  arrow.disc = arrow:CreateTexture(nil, "BACKGROUND"); arrow.disc:SetTexture(MEDIA .. "Disc"); arrow.disc:SetAllPoints(); arrow.disc:SetVertexColor(0.04, 0.04, 0.05, 0.85)
  arrow.ring = arrow:CreateTexture(nil, "BORDER"); arrow.ring:SetTexture(MEDIA .. "Ring"); arrow.ring:SetAllPoints()
  arrow.tip = arrow:CreateTexture(nil, "ARTWORK"); arrow.tip:SetTexture(MEDIA .. "Arrow"); arrow.tip:SetPoint("CENTER"); arrow.tip:SetSize(36, 36)
  arrow.name = U.Text(arrow, 13, "CENTER", "OVERLAY", "OUTLINE"); arrow.name:SetPoint("TOP", arrow, "BOTTOM", 0, -4)
  arrow.dist = U.Text(arrow, 12, "CENTER", "OVERLAY", "OUTLINE"); arrow.dist:SetPoint("TOP", arrow.name, "BOTTOM", 0, -2)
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
    if not cont then self.tip:SetAlpha(0.3); self.dist:SetText("position not available here"); return end
    if cont ~= target.cont then self.tip:SetAlpha(0.3); self.dist:SetText("on another continent"); return end
    -- world X runs north and world Y runs west; the game's facing is 0 for north and grows
    -- anticlockwise (towards west), and so does a texture's rotation: the three line up
    local dx, dy = target.x - wx, target.y - wy
    local yards = math.sqrt(dx * dx + dy * dy)
    if yards <= ARRIVE then ns.Say("you've reached " .. target.name .. "."); ns.GuideTo(nil); return end
    local facing = GetPlayerFacing and GetPlayerFacing()
    if facing and not ns.IsSecret(facing) then
      self.tip:SetAlpha(1); self.tip:SetRotation(math.atan2(dy, dx) - facing)
    else self.tip:SetAlpha(0.3) end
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
