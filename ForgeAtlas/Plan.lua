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

-- The arrow is a small compass on the end of a Forge plate that says where it leads and how far it is.
-- The compass is drawn in layers so each part can take your theme's colours: a dark dial, a metal bezel
-- (the theme's metal), gems in its settings and the arrow itself (the theme's gem colour), and a soft
-- glow behind the arrow. Only the arrow and its glow turn.
local DIAL, PLATE_H, TUCK = 54, 34, 22      -- the compass, the plate's height, how far it runs under the compass
-- The dragon compass (1.24.0): art of its own, cut from one picture by tools/make_dragon_arrow.py. The plate
-- is laid in five pieces so only its plain rails stretch, and the card under the arrow turns to true north.
-- The other look, in your theme's colours, is the one above.
local DRAGON, PLAIN_DIAL, DRAGON_DIAL, K = false, 54, 92, 0.21      -- K: the picture's size to the screen's
local PIECES = { { 500, 748 }, { 748, 776 }, { 776, 980 }, { 980, 1010 }, { 1010, 1272 } }
local SIGN = { rare = 0, flight = 1, place = 2 }
local function dragonOn() return ns.db and ns.db.arrowLook ~= "theme" end
local function buildDragon()
  local p = CreateFrame("Frame", nil, arrow); p:EnableMouse(false); p:SetFrameLevel(arrow.plate:GetFrameLevel()); arrow.dplate = p
  p.bits = {}
  for i = 1, 5 do local t = p:CreateTexture(nil, "BACKGROUND"); t:SetTexture(MEDIA .. "Dragon_Plate"); p.bits[i] = t end
  p.sign = p:CreateTexture(nil, "ARTWORK"); p.sign:SetTexture(MEDIA .. "Dragon_Signs"); p.sign:SetSize(16, 16)
  p.name = U.Text(p, 13, "LEFT"); p.name:SetTextColor(1, 0.85, 0.5)
  p.dist = U.Text(p, 12, "LEFT"); p.dist:SetTextColor(0.98, 0.9, 0.72)
  local f = CreateFrame("Frame", nil, arrow); f:EnableMouse(false); f:SetPoint("CENTER"); f:SetSize(1, 1); f:SetFrameLevel(arrow.face:GetFrameLevel()); arrow.dface = f
  local function layer(file, l, size) local t = f:CreateTexture(nil, l); t:SetTexture(MEDIA .. file); t:SetPoint("CENTER"); t:SetSize(size, size); return t end
  arrow.card = layer("Dragon_Card", "BACKGROUND", 352 * K); layer("Dragon_Ring", "BORDER", 524 * K); arrow.dtip = layer("Dragon_Arrow", "ARTWORK", 256 * K)
end
-- which look is up; the words and the arrow that turns are that look's
local function lookArrow()
  DRAGON = dragonOn()
  if DRAGON and not arrow.dplate then buildDragon() end
  DIAL = DRAGON and DRAGON_DIAL or PLAIN_DIAL
  arrow:SetSize(DIAL, DIAL); arrow.plate:SetShown(not DRAGON); arrow.face:SetShown(not DRAGON)
  if arrow.dplate then arrow.dplate:SetShown(DRAGON); arrow.dface:SetShown(DRAGON) end
  local name, dist = arrow.name:GetText(), arrow.dist:GetText()
  arrow.name, arrow.dist, arrow.tip = DRAGON and arrow.dplate.name or arrow.pname, DRAGON and arrow.dplate.dist or arrow.pdist, DRAGON and arrow.dtip or arrow.ptip
  arrow.name:SetText(name or ""); arrow.dist:SetText(dist or ""); arrow.plateW = nil
end
local function paintArrow()
  if not arrow then return end
  local r, g, b = ns.Gem()
  local m = U.Role and U.Role("metal") or { 0.86, 0.68, 0.36 }
  -- the bezel's art is shaded grey: lifted a little so a dark metal still shows its shading
  arrow.bezel:SetVertexColor(0.25 + m[1] * 0.75, 0.25 + m[2] * 0.75, 0.25 + m[3] * 0.75)
  arrow.gems:SetVertexColor(r, g, b)
  arrow.ptip:SetVertexColor(0.3 + r * 0.7, 0.3 + g * 0.7, 0.3 + b * 0.7)
  arrow.glow:SetVertexColor(r, g, b, 0.6)
  local t = ns.Theme()
  local plate = t.plate or t.value or { 1, 0.86, 0.5 }
  arrow.pname:SetTextColor(plate[1], plate[2], plate[3])
end
local function layerTex(file, layer, sub, size)
  local t = arrow.face:CreateTexture(nil, layer, nil, sub or 0)
  t:SetTexture(MEDIA .. file); t:SetPoint("CENTER"); t:SetSize(size, size)
  return t
end
-- the same for the dragon's plate: from the middle of the dial out, or mirrored
local function fitDragon()
  local w = math.ceil(math.max((arrow.name:GetStringWidth() or 0) + 20, arrow.dist:GetStringWidth() or 0))
  local wide = math.max(772 * K, w + 169 * K + 6)
  local out = 175 * K + wide                     -- how far the plate reaches from the middle
  local x = arrow:GetCenter()
  local left = x ~= nil and (x + out) * arrow:GetScale() > UIParent:GetWidth()
  if arrow.plateW == wide and arrow.plateLeft == left and arrow.kind == arrow.shownKind then return end
  arrow.plateW, arrow.plateLeft, arrow.shownKind = wide, left, arrow.kind
  local p, s, near, far = arrow.dplate, left and -1 or 1, left and "RIGHT" or "LEFT", left and "LEFT" or "RIGHT"
  p:SetSize(wide, 400 * K); p:ClearAllPoints(); p:SetPoint(near, arrow, "CENTER", 175 * K * s, 0)
  local fixed, stretch = 0, 0
  for i, v in ipairs(PIECES) do if i == 2 or i == 4 then stretch = stretch + v[2] - v[1] else fixed = fixed + v[2] - v[1] end end
  local at, grow = 0, (wide - fixed * K) / stretch
  for i, v in ipairs(PIECES) do
    local t, pw = p.bits[i], (v[2] - v[1]) * ((i == 2 or i == 4) and grow or K)
    local a, b = (v[1] - 500) / 1024, (v[2] - 500) / 1024; if left then a, b = b, a end
    t:SetTexCoord(a, b, 0, 200 / 256); t:SetSize(pw, 400 * K); t:ClearAllPoints(); t:SetPoint("TOP" .. near, p, "TOP" .. near, at * s, 0); at = at + pw
  end
  local sign, pad = SIGN[arrow.kind] or 2, 92 * K
  p.sign:SetTexCoord(sign / 4, (sign + 1) / 4, 0, 1); p.sign:ClearAllPoints(); p.sign:SetPoint(near, p, near, (pad - 1) * s, 7)
  arrow.name:ClearAllPoints(); arrow.name:SetPoint(near, p, near, (pad + 19) * s, 7); arrow.name:SetJustifyH(near)
  arrow.dist:ClearAllPoints(); arrow.dist:SetPoint(near, p, near, (pad + 1) * s, -8); arrow.dist:SetJustifyH(near)
  arrow.over = out - DIAL / 2
  arrow:SetHitRectInsets(left and -arrow.over or 0, left and 0 or -arrow.over, 0, 0)
end
-- the plate is as wide as its words, and sits on whichever side of the compass has room for it
local function fitPlate()
  if DRAGON then return fitDragon() end
  local w = math.max(84, math.ceil(math.max(arrow.name:GetStringWidth() or 0, arrow.dist:GetStringWidth() or 0)) + 12)
  local x = arrow:GetCenter()
  local left = x ~= nil and x * arrow:GetScale() + (DIAL / 2 + w + 14) * arrow:GetScale() > UIParent:GetWidth()
  if arrow.plateW == w and arrow.plateLeft == left then return end
  arrow.plateW, arrow.plateLeft = w, left
  local p, pad = arrow.plate, TUCK + 5
  p:SetSize(w + pad, PLATE_H)
  p:ClearAllPoints(); arrow.name:ClearAllPoints(); arrow.dist:ClearAllPoints()
  local side, far = left and "RIGHT" or "LEFT", left and "LEFT" or "RIGHT"
  local s = left and -1 or 1
  p:SetPoint(side, arrow, far, -TUCK * s, 0)
  arrow.name:SetPoint("TOP" .. side, p, "TOP" .. side, pad * s, -2); arrow.name:SetJustifyH(side)
  arrow.dist:SetPoint("BOTTOM" .. side, p, "BOTTOM" .. side, pad * s, 2); arrow.dist:SetJustifyH(side)
  -- the plate belongs to the arrow: it's dragged by it, and stays on the screen with it
  local over = w + 14; arrow.over = over
  arrow:SetHitRectInsets(left and -over or 0, left and 0 or -over, 0, 0)
end
-- Its spot is kept as the middle of the compass in the screen's own units, so changing the arrow's size
-- leaves it where it is. (Spots saved before 1.10.0 are a corner of the old, 92 wide arrow: the same sum
-- finds the middle of that.)
local function spot()
  local pos, uw, uh = ns.db.arrowPos, UIParent:GetWidth(), UIParent:GetHeight()
  if type(pos) ~= "table" or type(pos[1]) ~= "string" then return uw / 2, uh - 190 end
  local function part(p) return p:find("LEFT") and 0 or p:find("RIGHT") and 1 or 0.5, p:find("BOTTOM") and 0 or p:find("TOP") and 1 or 0.5 end
  local px, py = part(pos[1]); local rx, ry = part(pos[2] or pos[1])
  return uw * rx + (tonumber(pos[3]) or 0) + (0.5 - px) * 92, uh * ry + (tonumber(pos[4]) or 0) + (0.5 - py) * 92
end
function ns.PlaceArrow()
  if not arrow then return end
  -- its size goes by the screen, not by the game's UI Scale (1.19.1; Forge Library 1.18.2). A size other
  -- than Standard picked before then stays as it looked.
  local k = U.PieceScale and U.PieceScale() or 1
  local size = tonumber(ns.db.arrowSize) or 1
  if ns.db.arrowUnits ~= 2 and U.PieceScale then
    if size ~= 1 then size = size / k; ns.db.arrowSize = size end
    ns.db.arrowUnits = 2
  end
  local s = math.max(0.6, math.min(3, size)) * k
  local x, y = spot()
  local half = DIAL / 2 * s
  x = math.max(half, math.min(UIParent:GetWidth() - half, x)); y = math.max(half, math.min(UIParent:GetHeight() - half, y))
  arrow:SetScale(s)
  arrow:ClearAllPoints(); arrow:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / s, y / s)
  arrow.plateW = nil; fitPlate()
  if U.PaintFrames then pcall(U.PaintFrames) end         -- sharp frame art for the new size
end
---------------------------------------------------------------------------------------
-- Click the arrow to target the rare it leads to (#28)
-- Only a secure button may target for you. It can't be a child of the arrow, or be fixed to it: the
-- arrow would then be locked in a fight too, and couldn't move, show or hide. So it lies over the arrow
-- on its own, follows it by its place on the screen, and is put away while you fight.
---------------------------------------------------------------------------------------
local hit
local function overArrow() return arrow and arrow:IsShown() and target and target.mob end
local function tellIfAway(name)
  local n = UnitName("target")
  if ns.IsSecret(n) or n == name then return end
  ns.Say(name .. (target and target.trainer and " isn't in sight from here. Get a little closer." or " isn't in sight from here. It may not be up, or be at another of its spots."))
end
local function buildHit()
  if hit or InCombatLockdown() then return hit end
  hit = CreateFrame("Button", "ForgeAtlasArrowTarget", UIParent, "SecureActionButtonTemplate")
  hit:SetFrameStrata("MEDIUM"); hit:SetFrameLevel(60); hit:Hide()
  hit:RegisterForClicks("AnyUp", "AnyDown"); hit:RegisterForDrag("LeftButton")
  hit:SetScript("OnDragStart", function() if arrow then hit.dragged = true; arrow:StartMoving() end end)
  hit:SetScript("OnDragStop", function() if arrow then arrow:GetScript("OnDragStop")(arrow) end end)
  hit:HookScript("OnMouseDown", function() hit.dragged = nil end)
  hit:HookScript("OnMouseUp", function(_, button) if button == "RightButton" then ns.GuideTo(nil) end end)
  hit:HookScript("OnEnter", function() local f = arrow and arrow:GetScript("OnEnter"); if f then f(arrow) end end)
  hit:HookScript("OnLeave", function() GameTooltip:Hide() end)
  hit:SetScript("PostClick", function(_, button, down)
    local kd = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false     -- the game acts on the press or the release
    if button ~= "LeftButton" or hit.dragged or (down and true or false) ~= kd then return end
    local name = target and target.mob
    if name then C_Timer.After(0.3, function() pcall(tellIfAway, name) end) end
  end)
  return hit
end
-- lay it over the arrow and its plate; nothing is touched in a fight
local function placeHit()
  if InCombatLockdown() then return end
  if not overArrow() then if hit then hit:Hide(); hit.mob = nil end return end
  if not buildHit() then return end
  if hit.mob ~= target.mob then
    hit.mob = target.mob
    hit:SetAttribute("type1", "macro"); hit:SetAttribute("macrotext1", "/targetexact " .. target.mob:gsub("[\r\n]", ""))
  end
  local s, x, y = arrow:GetScale(), arrow:GetCenter()
  if not x then return end
  local w, extra = DIAL * s, (arrow.over or 98) * s
  local left, bottom = x * s - w / 2 - (arrow.plateLeft and extra or 0), y * s - w / 2
  if hit.l ~= left or hit.b ~= bottom or hit.w ~= w + extra then
    hit.l, hit.b, hit.w = left, bottom, w + extra
    hit:ClearAllPoints(); hit:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom); hit:SetSize(w + extra, w)
  end
  hit:Show()
end
do
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("PLAYER_REGEN_DISABLED"); ev:RegisterEvent("PLAYER_REGEN_ENABLED")
  -- (as a fight starts the game still allows one last change)
  ev:SetScript("OnEvent", function(_, e) if e == "PLAYER_REGEN_DISABLED" then if hit then hit:Hide() end else placeHit() end end)
end

local function build()
  if arrow then return arrow end
  arrow = CreateFrame("Frame", "ForgeAtlasArrow", UIParent)
  arrow:SetSize(DIAL, DIAL); arrow:SetFrameStrata("MEDIUM"); arrow:SetClampedToScreen(true)
  arrow.plate = CreateFrame("Frame", nil, arrow); arrow.plate:EnableMouse(false)
  U.Frame(arrow.plate, { scale = 0.3, dock = false })
  arrow.face = CreateFrame("Frame", nil, arrow); arrow.face:EnableMouse(false); arrow.face:SetAllPoints(arrow)
  arrow.face:SetFrameLevel(arrow.plate:GetFrameLevel() + 5)
  arrow.dial = layerTex("Guide_Dial", "BACKGROUND", 0, DIAL)
  arrow.glow = layerTex("Compass_Glow", "BORDER", 0, DIAL * 1.12); arrow.glow:SetBlendMode("ADD")
  arrow.ptip = layerTex("Arrow", "ARTWORK", 0, DIAL * 1.12)
  arrow.bezel = layerTex("Guide_Bezel", "ARTWORK", 2, DIAL)
  arrow.gems = layerTex("Guide_Gems", "OVERLAY", 0, DIAL)
  arrow.pname = U.Text(arrow.plate, 13, "LEFT")
  arrow.pdist = U.Text(arrow.plate, 12, "LEFT")
  arrow.name, arrow.dist, arrow.tip = arrow.pname, arrow.pdist, arrow.ptip
  arrow.dist:SetTextColor(0.94, 0.92, 0.88)
  -- drag it anywhere (it stays there, even after a /reload); right-click to put it away
  arrow:EnableMouse(true); arrow:SetMovable(true); arrow:RegisterForDrag("LeftButton")
  arrow:SetScript("OnDragStart", arrow.StartMoving)
  arrow:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    if x then local s = self:GetScale(); ns.db.arrowPos = { "CENTER", "BOTTOMLEFT", x * s, y * s } end
    ns.PlaceArrow()
  end)
  arrow:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then ns.GuideTo(nil) end end)
  arrow:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:SetText("Forge Atlas arrow")
    if target and target.mob then
      GameTooltip:AddLine(InCombatLockdown() and "Click to target works again after the fight." or "Click: target " .. target.mob, 0.6, 0.85, 1)
    end
    GameTooltip:AddLine("Drag to move. Right-click to put it away.", 1, 1, 1); GameTooltip:Show()
  end)
  arrow:SetScript("OnLeave", function() GameTooltip:Hide() end)
  lookArrow(); ns.PlaceArrow()
  local since = 0
  arrow:SetScript("OnUpdate", function(self, elapsed)
    since = since + elapsed
    if since < 0.05 then return end
    since = 0
    if not target then self:Hide(); return end
    local cont, wx, wy = whereAmI()
    if not cont or cont ~= target.cont then
      self.tip:SetAlpha(0.3); self.glow:SetAlpha(0)
      self.dist:SetText(cont and "on another continent" or "position not available here"); fitPlate(); placeHit()
      return
    end
    -- world X runs north and world Y runs west; the game's facing is 0 for north and grows
    -- anticlockwise (towards west), and so does a texture's rotation: the three line up
    local dx, dy = target.x - wx, target.y - wy
    local yards = math.sqrt(dx * dx + dy * dy)
    -- at a rare's spot the arrow stays, so you can click it to target
    if target.step then if target.step(cont, wx, wy) then return end      -- a loop with a next stop (Gathering.lua)
    elseif yards <= ARRIVE and not target.mob then ns.Say("you've reached " .. target.name .. "."); ns.GuideTo(nil); return end
    local facing = GetPlayerFacing and GetPlayerFacing()
    if facing and not ns.IsSecret(facing) then
      local turn = math.atan2(dy, dx) - facing
      self.tip:SetAlpha(1); self.tip:SetRotation(turn)
      self.glow:SetAlpha(1); self.glow:SetRotation(turn)
      if self.card then self.card:SetRotation(-facing) end      -- its N is the real north
    else self.tip:SetAlpha(0.3); self.glow:SetAlpha(0) end
    self.dist:SetText(yards <= ARRIVE and "here: click to target" or yards >= 1000 and string.format("%.1fk yards", yards / 1000) or (math.floor(yards + 0.5) .. " yards"))
    fitPlate(); placeHit()
  end)
  paintArrow()
  return arrow
end
-- point the arrow at a place ({ name, cont, x, y } in world yards), or put it away (nil)
function ns.GuideTo(t)
  target = t
  if not t then if arrow then arrow:Hide() end; placeHit(); return end
  build()
  arrow.kind = t.kind or t.mob and not t.trainer and "rare" or "place"
  arrow.name:SetText((t.name:match("^%s*([^,]+)") or t.name))
  arrow.dist:SetText("")
  arrow:Show()
  fitPlate(); placeHit()
end
-- the look picked in the settings, on an arrow that's already up
function ns.ArrowLook() if arrow then lookArrow(); paintArrow(); ns.PlaceArrow(); placeHit() end end
function ns.WhereAmI() return whereAmI() end
function ns.ArrowTarget() return target end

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
do   -- the arrow's size follows the screen and the whole interface's size
  local ev = CreateFrame("Frame")
  for _, e in ipairs({ "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do pcall(ev.RegisterEvent, ev, e) end
  ev:SetScript("OnEvent", function() ns.PlaceArrow() end)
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
  ns.GuideTo({ name = best[1], cont = best[2], x = best[3], y = best[4], kind = "flight" })
  ns.Say("nearest flight master you've learned: " .. best[1] .. ".")
end
if U.On then U.On("THEME_CHANGED", "atlas-arrow", paintArrow) end
