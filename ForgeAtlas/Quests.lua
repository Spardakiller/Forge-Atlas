-- Forge Atlas - quests on the map, in the Forge look.
--   Areas   Blizzard's solid blue "blob" over a quest's area becomes a thin outline with a faint
--           wash inside, so the roads, lakes and names underneath stay readable.
--   Colour  the outline, and a ring round each quest icon, take the quest's difficulty colour for
--           your level: red, orange, yellow, green, grey - the same colours the quest log uses.
--   Ring    the ring fills as you go: 7 of 10 is about three-quarters of the way round. A quest
--           that's ready to hand in gets a full green ring.
--   Arrow   right-click a quest icon and the arrow on your screen leads you there (for a finished
--           quest the game puts the icon where you hand it in, so that's where it leads).
--   Icons   the game's quest markers get a clean dark disc of ours over them: three dots while a
--           quest is in progress, a tick when it's ready to hand in.
--   Popup   point at a quest icon for a Forge card: name, level, how hard it is for you (in words
--           as well as colour), and each objective with a progress bar.
--
-- How it's done, and why it's safe: the game still decides where the areas and icons go, and
-- still draws them. We only hand its area-drawer different pictures (our own plain coloured
-- ones), add a ring of our own on top of each icon, and show our card where its tooltip was.
--   Tracked only (off to begin with) leaves the quests you aren't tracking off the map.
--   Spread (on to begin with) slides quest icons that lie on top of each other a little apart. The
--           game keeps each icon's real spot, and the arrow and the area still use that.
-- Nothing of Blizzard's is hidden for good or replaced, and every switch is in settings.
local ADDON, ns = ...
local U = ns.U
local MEDIA = "Interface\\AddOns\\" .. ns.ADDON .. "\\Media\\"

-- one colour per difficulty, each with its meaning in words (never colour alone)
local BANDS = {
  red    = { 1.00, 0.33, 0.27, "Very hard" },
  orange = { 1.00, 0.60, 0.20, "Hard" },
  yellow = { 1.00, 0.86, 0.22, "Right for you" },
  green  = { 0.38, 0.90, 0.44, "Easy" },
  grey   = { 0.78, 0.78, 0.80, "Too easy, no experience" },
}
local FILL_ALPHA, EDGE_ALPHA = 44, 240           -- out of 255: a faint wash, a firm line
local TEXT = { 0.96, 0.94, 0.90 }
local MUTED = U.MUTED or { 0.74, 0.71, 0.66 }
local DONE = { 0.40, 0.90, 0.46 }
local SERIF = (U.media or "Interface\\AddOns\\ForgeLibrary\\Media\\") .. "Cardo-Bold.ttf"

local report = { blobs = 0, kinds = {}, draws = 0, pins = 0 }
function ns.QuestReport() return report end

local function num(v) if type(v) == "number" and not ns.IsSecret(v) then return v end end
local function str(v) if type(v) == "string" and v ~= "" and not ns.IsSecret(v) then return v end end

---------------------------------------------------------------------------------------
-- What the game knows about a quest (asked in whichever way this client answers)
---------------------------------------------------------------------------------------
local function logIndex(id)
  if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
    local ok, i = pcall(C_QuestLog.GetLogIndexForQuestID, id)
    if ok and num(i) and i > 0 then return i end
  end
  if GetQuestLogIndexByID then
    local ok, i = pcall(GetQuestLogIndexByID, id)
    if ok and num(i) and i > 0 then return i end
  end
end
-- name, level, ready to hand in
local function facts(id)
  local title, level, complete
  local idx = logIndex(id)
  if idx and C_QuestLog and C_QuestLog.GetInfo then
    local ok, info = pcall(C_QuestLog.GetInfo, idx)
    if ok and type(info) == "table" then title, level = str(info.title), num(info.level) end
  end
  if idx and not title and GetQuestLogTitle then
    local ok, t, l, _, _, _, done = pcall(GetQuestLogTitle, idx)
    if ok then
      title, level = str(t), num(l)
      if not ns.IsSecret(done) then complete = (done == 1 or done == true) end
    end
  end
  if not title and C_QuestLog and C_QuestLog.GetTitleForQuestID then
    local ok, t = pcall(C_QuestLog.GetTitleForQuestID, id)
    if ok then title = str(t) end
  end
  if C_QuestLog and C_QuestLog.GetQuestDifficultyLevel then
    local ok, l = pcall(C_QuestLog.GetQuestDifficultyLevel, id)
    if ok and num(l) and l > 0 then level = l end
  end
  if complete == nil then
    local fn = (C_QuestLog and C_QuestLog.IsComplete) or IsQuestComplete
    if fn then
      local ok, c = pcall(fn, id)
      if ok and not ns.IsSecret(c) then complete = c and true or false end
    end
  end
  return title, level, complete
end
-- the game's text is "7/10 Battleworn Axe" or "Battleworn Axe: 7/10": split into name and count
local function objective(text, have, need, done)
  text = str(text)
  if not text then return end
  if not (have and need) then
    local a, b = text:match("(%d+)%s*/%s*(%d+)")
    have, need = tonumber(a), tonumber(b)
  end
  local name = text:gsub("^%s*%d+%s*/%s*%d+%s*", "")
  name = name:gsub("%s*:%s*%d+%s*/%s*%d+%s*$", "")
  if name == "" then name = text end
  if need and need <= 0 then have, need = nil, nil end
  return { name = name, have = have, need = need, done = done or (have and need and have >= need) or false }
end
local function objectives(id)
  local out = {}
  if C_QuestLog and C_QuestLog.GetQuestObjectives then
    local ok, list = pcall(C_QuestLog.GetQuestObjectives, id)
    if ok and type(list) == "table" then
      for _, o in ipairs(list) do
        if type(o) == "table" then
          local done = not ns.IsSecret(o.finished) and o.finished and true or false
          out[#out + 1] = objective(o.text, num(o.numFulfilled), num(o.numRequired), done)
        end
      end
      return out
    end
  end
  local idx = logIndex(id)
  if idx and GetNumQuestLeaderBoards and GetQuestLogLeaderBoard then
    local ok, n = pcall(GetNumQuestLeaderBoards, idx)
    for i = 1, (ok and num(n)) or 0 do
      local ok2, text, _, done = pcall(GetQuestLogLeaderBoard, i, idx)
      if ok2 then out[#out + 1] = objective(text, nil, nil, not ns.IsSecret(done) and done and true or false) end
    end
  end
  return out
end

-- how far through a quest you are, 0..1 (nil when it has nothing to count)
local function progress(list)
  local have, need = 0, 0
  for _, o in ipairs(list) do
    if o.need then have, need = have + math.min(o.have, o.need), need + o.need
    else have, need = have + (o.done and 1 or 0), need + 1 end
  end
  if need > 0 then return have / need end
end

-- shared with the quest log beside the map (QuestLog.lua)
ns.SplitObjective, ns.QuestObjectives, ns.QuestProgress = objective, objectives, progress

-- how hard a quest of this level is for you: the game's own rule
local function band(level)
  local mine = num(UnitLevel and UnitLevel("player"))
  if not (level and mine) or level <= 0 then return "yellow" end
  local d = level - mine
  if d >= 5 then return "red" elseif d >= 3 then return "orange" elseif d >= -2 then return "yellow" end
  local range = num(GetQuestGreenRange and GetQuestGreenRange())
    or num(UnitQuestTrivialLevelRange and UnitQuestTrivialLevelRange("player"))
    or ((mine < 40 and math.floor(mine / 10) + 5 or math.floor(mine / 5) + 1) - 1)
  return d >= -range and "green" or "grey"
end

---------------------------------------------------------------------------------------
-- Areas: an outline in the quest's colour, in place of the blue blob
---------------------------------------------------------------------------------------
local busy                                   -- true while we're the ones redrawing
local styled = setmetatable({}, { __mode = "k" })
local function edgeWidth()
  local canvas = ns.Canvas()
  local s = canvas and num(canvas:GetScale()) or 1
  return s * (num(ns.db.questLine) or 0.07)
end
-- The game's area-drawer can't be tinted and refuses every picture an addon brings (they come out
-- bright green), so the colour has to come from pictures that ship with the game: its own plain
-- red, yellow-orange, green and grey ones. Each is checked first; one this client doesn't have
-- falls back to plain white, which every client has.
-- (/fatlas pic colour | white | game switches between them.)
local WHITE = "Interface\\Buttons\\WHITE8X8"
local GAME = {
  red = "Interface\\Buttons\\REDGRAD64", orange = "Interface\\Buttons\\YELLOWORANGE64", yellow = "Interface\\Buttons\\YELLOWORANGE64",
  green = "Interface\\Buttons\\GREENGRAD64", grey = "Interface\\Buttons\\GREYSCALERAMP64",
}
local known = {}
local function picture(b)
  local mode = ns.db.questTint or "colour"
  if mode == "game" then return "Interface\\WorldMap\\UI-QuestBlob-Inside" end
  local path = mode == "colour" and GAME[b]
  if not path then return WHITE end
  if known[path] == nil then
    known[path] = true
    if GetFileIDFromPath then
      local ok, id = pcall(GetFileIDFromPath, path)
      if ok and not id then known[path] = false end
    end
    report.pics = (report.pics and (report.pics .. ", ") or "") .. b .. (known[path] and " ok" or " missing")
  end
  return known[path] and path or WHITE
end
local function restyle(blob, b)
  local pic = picture(b)
  blob:SetFillTexture(pic); blob:SetBorderTexture(pic)
  blob:SetFillAlpha(FILL_ALPHA); blob:SetBorderAlpha(EDGE_ALPHA)
  if blob.SetBorderScalar then blob:SetBorderScalar(edgeWidth()) end
  styled[blob] = b
end
local function unstyle(blob)
  blob:SetFillTexture("Interface\\WorldMap\\UI-QuestBlob-Inside")
  blob:SetBorderTexture("Interface\\WorldMap\\UI-QuestBlob-Outside")
  blob:SetFillAlpha(128); blob:SetBorderAlpha(192)
  local canvas = ns.Canvas()
  if blob.SetBorderScalar then blob:SetBorderScalar(canvas and num(canvas:GetScale()) or 1) end
  styled[blob] = nil
end
-- runs just after the game draws a quest's area: swap the pictures and draw it once more
local areaHidden                             -- set below: is this area left out (tracked quests only)?
local function onDraw(self, questID, draw)
  if busy or not ns.db or not draw or not num(questID) then return end
  if areaHidden and areaHidden(self, questID) then return end
  busy = true
  local ok, err = pcall(function()
    if ns.db.questAreas then
      local _, level = facts(questID)
      local b = band(level)
      restyle(self, b)
      self:DrawBlob(questID, false); self:DrawBlob(questID, true)
      report.draws = report.draws + 1; report.lastQuest, report.lastBand, report.lastLevel = questID, b, level
    elseif styled[self] then
      unstyle(self)
      self:DrawBlob(questID, false); self:DrawBlob(questID, true)
    end
  end)
  busy = false
  if not ok then report.err = tostring(err) end
end
-- the game resets the line's thickness as you zoom: keep ours thin
local function onScalar(self)
  if busy or not (ns.db and ns.db.questAreas) or not styled[self] then return end
  busy = true
  pcall(self.SetBorderScalar, self, edgeWidth())
  busy = false
end

---------------------------------------------------------------------------------------
-- Tracked quests only (1.11.0): the map keeps the icons and areas of the quests ticked in the
-- quest log and leaves out the rest. The game still places every icon; the ones that aren't
-- tracked are only hidden, the way the game itself hides icons that would overlap. Checked every
-- frame while the map is open, so ticking a quest shows at once and nothing flickers when the
-- game redraws. A quest you point at in the log, or open there, is always shown.
---------------------------------------------------------------------------------------
local PIN = "QuestPinTemplate"               -- the game's icon for a quest in your log (not "!" quest givers)
local away = setmetatable({}, { __mode = "k" })      -- quest icons we've hidden
local blobs = setmetatable({}, { __mode = "k" })     -- the game's area-drawers...
local blobOff = setmetatable({}, { __mode = "k" })   -- ...and the quest whose area we took off each
local note
local function tracked(id)
  if C_QuestLog and C_QuestLog.GetQuestWatchType then
    local ok, w = pcall(C_QuestLog.GetQuestWatchType, id)
    return not ok or w ~= nil                -- if the game won't say, show it
  end
  return true
end
local function opened()                      -- the quest whose page is open beside the map
  local d = QuestMapFrame and QuestMapFrame.DetailsFrame
  return d and num(d.questID)
end
local function areaAway(blob, id)
  if not ns.db.questTracked or tracked(id) then return false end
  if id == num(blob.highlightedQuestID) or id == num(blob.focusedQuestID) or id == opened() then return false end
  return not (POIButtonHighlightManager and num(POIButtonHighlightManager.questID) == id)
end
areaHidden = function(blob, id)
  if not areaAway(blob, id) then return false end
  blobOff[blob] = id; blob:DrawBlob(id, false)
  return true
end
local function buildNote()
  local scroll = ns.Scroll and ns.Scroll()
  if note or not scroll then return note end
  note = CreateFrame("Button", "ForgeAtlasTrackedNote", scroll)
  note:SetFrameLevel(math.min(9400, scroll:GetFrameLevel() + 3100))
  note:SetSize(260, 42)
  if U.Frame then U.Frame(note, { scale = 0.3, dock = false }) end
  note.wash = U.Solid(note, "BACKGROUND", 2); note.wash:SetAllPoints(); note.wash:SetVertexColor(0.02, 0.02, 0.03, 0.80)
  note.head = U.Text(note, 13, "CENTER"); note.head:SetPoint("TOP", 0, -7); note.head:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
  note.sub = U.Text(note, 12, "CENTER"); note.sub:SetPoint("TOP", note.head, "BOTTOM", 0, -2); note.sub:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
  note:SetScript("OnEnter", function(self) self.sub:SetTextColor(1, 1, 1) end)
  note:SetScript("OnLeave", function(self) self.sub:SetTextColor(MUTED[1], MUTED[2], MUTED[3]) end)
  note:SetScript("OnClick", function() ns.Set("questTracked", false) end)
  note:Hide()
  return note
end
-- nothing left to show here: say why, so the map doesn't look broken
local function sayNote(hidden, shown)
  if not (hidden > 0 and shown == 0) then if note and note:IsShown() then note:Hide() end; return end
  if not buildNote() then return end
  local any
  if C_QuestLog and C_QuestLog.GetNumQuestWatches then
    local ok, n = pcall(C_QuestLog.GetNumQuestWatches)
    any = ok and num(n) and n > 0
  end
  local text = any and "None of your tracked quests are here" or "You aren't tracking any quests"
  local sub = (hidden == 1 and "1 quest" or hidden .. " quests") .. " hidden. Click to show all."
  if note.key ~= text .. sub then
    note.key = text .. sub
    note.head:SetText(text); note.sub:SetText(sub)
    note:SetWidth(math.max(num(note.head:GetStringWidth()) or 200, num(note.sub:GetStringWidth()) or 200) + 36)
  end
  local onBar = ForgeAtlasBar and ForgeAtlasBar:IsShown() and true or false
  if note.onBar ~= onBar then
    note.onBar = onBar
    note:ClearAllPoints()
    if onBar then note:SetPoint("BOTTOM", ForgeAtlasBar, "TOP", 0, 8) else note:SetPoint("BOTTOM", ns.Scroll(), "BOTTOM", 0, 10) end
  end
  note:SetScale(1 / (ns.WindowScale and ns.WindowScale() or 1))
  if not note:IsShown() then note:Show() end
end
local function filter()
  local on = ns.db.questTracked
  if not on and not next(away) and not next(blobOff) then if note and note:IsShown() then note:Hide() end; return end
  local map, open = WorldMapFrame, opened()
  local hidden, shown, here = 0, 0, {}
  if map.EnumeratePinsByTemplate then
    for pin in map:EnumeratePinsByTemplate(PIN) do
      here[pin] = true
      local id = num(pin.questID)
      if on and id and id ~= open and not tracked(id) then
        hidden = hidden + 1; away[pin] = true
        if pin:IsShown() then pin:Hide() end
      else
        shown = shown + 1
        if away[pin] then
          away[pin] = nil
          if not pin:IsShown() and not pin.pinSuppressor then pin:Show() end
        end
      end
    end
  end
  for pin in pairs(away) do if not here[pin] then away[pin] = nil end end    -- the game put it away itself
  -- the area of the quest you're following
  for blob in pairs(blobs) do
    local id = num(blob.questID)
    if blobOff[blob] and blobOff[blob] ~= id then blobOff[blob] = nil end
    if id and id > 0 then
      local off = areaAway(blob, id)
      if off and not blobOff[blob] then
        blobOff[blob] = id; blob:DrawBlob(id, false)
      elseif not off and blobOff[blob] then
        blobOff[blob] = nil
        local focus = num(blob.focusedQuestID)
        if blob.mapAllowsBlobs and (not focus or focus == id) and (not GetCVarBool or GetCVarBool("questPOI")) then blob:DrawBlob(id, true) end
      end
    end
  end
  report.tracked = on and (shown .. " shown, " .. hidden .. " hidden") or nil
  sayNote(on and hidden or 0, shown)
end

---------------------------------------------------------------------------------------
-- Spreading icons apart (1.14.0). The game keeps quest icons only about a third of an icon apart, so
-- in a town the top one covers the rest. Here the ones that overlap are pushed apart until each
-- can be seen and clicked, and no further. Distances are in icon sizes, not map distances, so
-- zooming in brings them back to their own spots as room appears.
-- Only where the icon is drawn changes. Its own record of the spot (normalizedX, normalizedY) is the
-- game's and is only read, so the arrow, the area and everything else still go by the real place.
---------------------------------------------------------------------------------------
local GAP = 27                               -- how far apart, centre to centre: the width of our dark disc
local slide = {}                             -- [quest and spot] = { x, y }: how far its icon is moved
local spreadKey, spreadHook = "", nil
local function spot(pin)                     -- where the game has it, in the icon's own units
  local id, x, y = num(pin.questID), num(pin.normalizedX), num(pin.normalizedY)
  local canvas = ns.Canvas()
  local s, w, h = num(pin:GetScale()), num(canvas:GetWidth()), num(canvas:GetHeight())
  if pin.insetIndex or not (id and x and y and s and w and h) or s <= 0 then return end
  return id .. "@" .. math.floor(x * 1e4) .. "," .. math.floor(y * 1e4), w * x / s, h * y / s, w / s, h / s
end
local function put(pin)
  local key, x, y = spot(pin)
  if not key then return end
  local o = slide[key]
  if o then x, y = x + o[1], y + o[2] end
  pin:ClearAllPoints(); pin:SetPoint("CENTER", ns.Canvas(), "TOPLEFT", x, -y)
end
-- where each quest icon is drawn, for names and icons that keep clear of it (Pins.lua): { across, down,
-- half the width, half the height }, in the map's own units
function ns.QuestBoxes(cw, ch)
  local out, map = {}, WorldMapFrame
  if not (map and map.EnumeratePinsByTemplate) then return out end
  for pin in map:EnumeratePinsByTemplate(PIN) do
    local key, x, y, w = spot(pin)
    if key and pin:IsShown() then
      local o, s = slide[key], cw / w
      if o then x, y = x + o[1], y + o[2] end
      out[#out + 1] = { x * s, y * s, GAP / 2 * s, GAP / 2 * s }
    end
  end
  return out
end
-- another addon's markers stay put, and the push can leave an icon caught between two of them: it then
-- takes the nearest spot that's clear of everything
local function clearOf(list, guests)
  local function bad(a, x, y)
    for _, g in ipairs(guests) do if (x - g.x) ^ 2 + (y - g.y) ^ 2 < g.need * g.need then return true end end
    for _, b in ipairs(list) do if b ~= a and (x - b.x) ^ 2 + (y - b.y) ^ 2 < (GAP - 0.5) ^ 2 then return true end end
  end
  for _, a in ipairs(list) do
    local caught
    for _, g in ipairs(guests) do if (a.x - g.x) ^ 2 + (a.y - g.y) ^ 2 < (g.need - 0.5) ^ 2 then caught = true; break end end
    if caught then
      local found
      for r = 1, 24 do
        for k = 0, 23 do
          local x, y = a.bx + math.cos(k * math.pi / 12) * r * 4, a.by + math.sin(k * math.pi / 12) * r * 4
          if x > 12 and x < a.w - 12 and y > 12 and y < a.h - 12 and not bad(a, x, y) then a.x, a.y, found = x, y, true; break end
        end
        if found then break end
      end
    end
  end
end
-- list = { { key, bx, by, w, h } }: fills in x, y so that no two are closer than GAP
local function spread(list)
  table.sort(list, function(a, b) return a.key < b.key end)      -- the same icons always land the same way
  for i, a in ipairs(list) do a.x, a.y = a.bx, a.by; a.turn = i * 2.39996 end
  for pass = 1, 80 do
    local clash
    for i = 1, #list do
      local a = list[i]
      for j = i + 1, #list do
        local b = list[j]
        local dx, dy = b.x - a.x, b.y - a.y
        local d = math.sqrt(dx * dx + dy * dy)
        if d < GAP - 0.25 then
          clash = true
          if d < 0.5 then dx, dy, d = math.cos(b.turn), math.sin(b.turn), 1; end
          local push = (GAP - math.min(d, GAP - 0.5)) / 2 / d
          a.x, a.y, b.x, b.y = a.x - dx * push, a.y - dy * push, b.x + dx * push, b.y + dy * push
        end
      end
    end
    for _, a in ipairs(list) do
      if pass <= 50 and (a.x ~= a.bx or a.y ~= a.by) then        -- drawn back home while there's room, so none wanders
        a.x, a.y = a.x + (a.bx - a.x) * 0.08, a.y + (a.by - a.y) * 0.08
      end
      a.x, a.y = math.max(12, math.min(a.w - 12, a.x)), math.max(12, math.min(a.h - 12, a.y))
    end
    if not clash then break end
  end
end
local function spreadIcons()
  local map = WorldMapFrame
  if not map.EnumeratePinsByTemplate then return end
  if not ns.db.questSpread and not next(slide) then return end
  if not spreadHook and map.ApplyPinPosition then
    -- the game puts its icons back on their spots as you zoom: move them again in the same moment
    spreadHook = true
    hooksecurefunc(map, "ApplyPinPosition", function(_, pin)
      if next(slide) and pin and pin.pinTemplate == PIN then pcall(put, pin) end
    end)
  end
  local list, pins, names, guests = {}, {}, {}, {}
  for pin in map:EnumeratePinsByTemplate(PIN) do
    local key, x, y, w, h = spot(pin)
    if key then
      pins[#pins + 1] = pin
      if ns.db.questSpread and pin:IsShown() then
        list[#list + 1] = { key = key, bx = x, by = y, w = w, h = h }
        names[#names + 1] = key .. ":" .. math.floor(w)
      end
    end
  end
  if list[1] and ns.Guests then                                  -- other addons' markers, in the icons' units
    local w, h = list[1].w, list[1].h
    for _, b in ipairs(ns.Guests(w, h)) do
      local s = num(ns.Canvas():GetWidth()) / w
      guests[#guests + 1] = { x = b[1], y = b[2], need = GAP / 2 + math.max(b[3], b[4]) / s + 1 }
      names[#names + 1] = "~" .. math.floor(b[1]) .. "," .. math.floor(b[2]) .. "," .. math.floor(b[3])
    end
  end
  report.guests = #guests
  table.sort(names)
  local all = table.concat(names, " ")
  if all == spreadKey and #pins == (report.spreadOf or 0) then return end
  spreadKey, report.spreadOf = all, #pins
  spread(list); clearOf(list, guests)
  wipe(slide)
  report.moved = 0
  for _, a in ipairs(list) do
    if math.abs(a.x - a.bx) > 0.5 or math.abs(a.y - a.by) > 0.5 then slide[a.key] = { a.x - a.bx, a.y - a.by }; report.moved = report.moved + 1 end
  end
  for _, pin in ipairs(pins) do put(pin) end
end

---------------------------------------------------------------------------------------
-- Finding the game's quest icons and its area-drawer among the things on the map
---------------------------------------------------------------------------------------
local hooked = setmetatable({}, { __mode = "k" })
local questPins = {}
local function look(k)
  if type(k) ~= "table" or (k.IsForbidden and k:IsForbidden()) then return end
  if type(k.DrawBlob) == "function" and type(k.SetFillTexture) == "function" then
    local kind = k.GetObjectType and k:GetObjectType() or "?"
    report.kinds[kind] = true
    if kind == "QuestPOIFrame" and not hooked[k] then
      hooked[k] = true; blobs[k] = true
      hooksecurefunc(k, "DrawBlob", onDraw)
      if k.SetBorderScalar then hooksecurefunc(k, "SetBorderScalar", onScalar) end
      report.blobs = report.blobs + 1
    end
    return
  end
  local id = k.questID
  if num(id) and id > 0 then questPins[#questPins + 1] = k end
end
local function scan()
  wipe(questPins)
  local canvas = ns.Canvas()
  if not canvas then return end
  local kids = { canvas:GetChildren() }
  for i = 1, #kids do pcall(look, kids[i]) end
  if WorldMapBlobFrame then pcall(look, WorldMapBlobFrame) end
  report.pins = #questPins
end

---------------------------------------------------------------------------------------
-- Icons: a ring in the quest's colour round each one
---------------------------------------------------------------------------------------
local rings = setmetatable({}, { __mode = "k" })
local hovered
-- QuestRing.tga holds 16 arcs in a 4 x 4 grid: cell k is k sixteenths of a circle from the top
local function cell(tex, k)
  local col, row = (k - 1) % 4, math.floor((k - 1) / 4)
  tex:SetTexCoord(col / 4, (col + 1) / 4, row / 4, (row + 1) / 4)
end
-- The modern icon: our own dark disc laid over the game's quest marker, with a tick (ready to hand
-- in) or three dots (in progress) in the middle and the progress ring round the edge. It sits on
-- a small frame of ours on top of the game's marker and takes no clicks, so the marker underneath
-- still works exactly as before: click, shift-click and hover are all the game's own.
local function art(pin)
  local r = rings[pin]
  if r then return r end
  local f = CreateFrame("Frame", nil, pin)
  f:SetAllPoints(pin); f:EnableMouse(false)
  r = { frame = f,
    shade = f:CreateTexture(nil, "BACKGROUND"), disc = f:CreateTexture(nil, "BORDER"), glyph = f:CreateTexture(nil, "ARTWORK"),
    base = f:CreateTexture(nil, "OVERLAY", nil, 6), arc = f:CreateTexture(nil, "OVERLAY", nil, 7) }
  r.shade:SetTexture(MEDIA .. "Disc"); r.shade:SetPoint("CENTER", 0, -1.5); r.shade:SetVertexColor(0, 0, 0, 0.5)
  r.disc:SetTexture(MEDIA .. "Disc"); r.disc:SetPoint("CENTER")
  r.glyph:SetTexture(MEDIA .. "QuestGlyph"); r.glyph:SetPoint("CENTER")
  r.base:SetTexture(MEDIA .. "QuestRing"); r.base:SetPoint("CENTER"); cell(r.base, 16)
  r.arc:SetTexture(MEDIA .. "QuestRing"); r.arc:SetPoint("CENTER")
  rings[pin] = r
  return r
end
local function paintRings()
  for i = 1, #questPins do
    local pin = questPins[i]
    local icons, ringsOn = ns.db.questIcons, ns.db.questRings
    if icons or ringsOn then
      local r = art(pin)
      r.frame:SetFrameLevel((num(pin:GetFrameLevel()) or 1) + 20); r.frame:Show()
      local id = num(pin.questID) or 0
      local _, level, complete = facts(id)
      local c = complete and DONE or BANDS[band(level)]
      local part = (not complete) and progress(objectives(id)) or nil
      local over = pin == hovered
      local pw = num(pin:GetWidth()) or 24
      local w = pw * (over and 1.75 or 1.55)
      r.base:SetSize(w, w); r.arc:SetSize(w, w)
      r.base:SetVertexColor(c[1], c[2], c[3]); r.arc:SetVertexColor(c[1], c[2], c[3])
      if part and part < 1 then
        -- part done: a faint full ring with a bright arc for what's done so far
        local k = math.floor(part * 16 + 0.5)
        if part > 0 and k < 1 then k = 1 end
        if k > 15 then k = 15 end
        r.base:SetAlpha(icons and 0.30 or 0.38); r.base:Show()
        if k >= 1 then cell(r.arc, k); r.arc:SetAlpha(1); r.arc:Show() else r.arc:Hide() end
      else
        r.base:SetAlpha(1); r.base:Show(); r.arc:Hide()
      end
      if icons then
        local d = w * 0.86                               -- the disc reaches just under the ring
        r.shade:SetSize(d * 1.12, d * 1.12); r.shade:Show()
        r.disc:SetSize(d, d); r.disc:Show()
        if over then r.disc:SetVertexColor(0.16, 0.15, 0.14, 1) else r.disc:SetVertexColor(0.07, 0.07, 0.08, 1) end
        r.glyph:Show()                                   -- the sheet is two squares side by side
        if complete then r.glyph:SetTexCoord(0, 0.5, 0, 1) else r.glyph:SetTexCoord(0.5, 1, 0, 1) end
        r.glyph:SetSize(d * 0.74, d * 0.74)
        r.glyph:SetVertexColor(c[1], c[2], c[3])
      else
        r.shade:Hide(); r.disc:Hide(); r.glyph:Hide()
      end
    elseif rings[pin] then
      rings[pin].frame:Hide()
    end
  end
end

---------------------------------------------------------------------------------------
-- Getting there: right-click a quest icon and the arrow points to it
---------------------------------------------------------------------------------------
-- where a quest icon is in the world: its spot on the map picture, turned into world yards
local function pinWorld(pin)
  local canvas, mapID = ns.Canvas(), ns.MapID()
  if not (canvas and mapID) then return end
  local x, y = num(pin.normalizedX), num(pin.normalizedY)
  if not (x and y) then
    local px, py = pin:GetCenter()
    local ps, cs = num(pin:GetEffectiveScale()), num(canvas:GetEffectiveScale())
    local left, top, w, h = num(canvas:GetLeft()), num(canvas:GetTop()), num(canvas:GetWidth()), num(canvas:GetHeight())
    if not (num(px) and num(py) and ps and cs and left and top and w and h and w > 0 and h > 0) then return end
    x, y = (px * ps - left * cs) / (w * cs), (top * cs - py * ps) / (h * cs)
  end
  if x < 0 or x > 1 or y < 0 or y > 1 then return end
  local ok, cont, v = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x, y))
  local wx, wy = ns.XY(ok and v or nil)
  if not wx or not cont or ns.IsSecret(cont) then return end
  return cont, wx, wy
end
local function guidePin(pin, quiet)
  local id = num(pin.questID)
  if not (id and ns.GuideTo) then return end
  local cont, wx, wy = pinWorld(pin)
  if not cont then ns.Say("can't work out where that quest is on this map."); return end
  local title, _, complete = facts(id)
  ns.GuideTo({ name = title or "Quest", cont = cont, x = wx, y = wy })
  if not quiet then ns.Say("arrow set to " .. (title or "that quest") .. (complete and " (ready to hand in)." or ".")) end
  return true
end
-- The game's quest icons never hear a right-click: the map takes it and steps out to the bigger
-- map. So the loop below watches the mouse button itself. When it goes down over a quest icon
-- the arrow is set, and once the map has stepped out it is put straight back where you were.
local rightDown, putBack
local function watchRightClick(over, elapsed)
  local down = IsMouseButtonDown and IsMouseButtonDown("RightButton") and true or false
  if down and not rightDown and over and ns.db.questCompass then
    local mapID = ns.MapID()
    if guidePin(over) and mapID then putBack = { map = mapID, t = 0 } end
  end
  rightDown = down
  if putBack and not down then
    putBack.t = putBack.t + (elapsed or 0)
    if ns.MapID() ~= putBack.map then
      if WorldMapFrame.SetMapID then pcall(WorldMapFrame.SetMapID, WorldMapFrame, putBack.map) end
      putBack = nil
    elseif putBack.t > 0.5 then
      putBack = nil
    end
  end
end
-- the nearest quest on the open map that's ready to hand in
function ns.GuideNearestHandIn()
  if not (WorldMapFrame and WorldMapFrame:IsShown()) then ns.Say("open the map on your zone first, then try again: the hand-in spots are read from the map."); return end
  local cont, wx, wy
  if ns.WhereAmI then cont, wx, wy = ns.WhereAmI() end
  local best, bd
  for i = 1, #questPins do
    local pin = questPins[i]
    local id = num(pin.questID)
    if id and (pin:IsVisible() or away[pin]) and select(3, facts(id)) then
      local c, x, y = pinWorld(pin)
      if c then
        local d = (cont == c and wx) and ((x - wx) ^ 2 + (y - wy) ^ 2) or 1e12
        if not bd or d < bd then best, bd = pin, d end
      end
    end
  end
  if not best then ns.Say("no quest on this map is ready to hand in."); return end
  guidePin(best)
end

---------------------------------------------------------------------------------------
-- The quest card
---------------------------------------------------------------------------------------
local WIDTH, PAD = 264, 14
local card
local rows = {}
local function hex(c) return string.format("|cff%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) end
local function build()
  if card then return card end
  card = CreateFrame("Frame", "ForgeAtlasQuestCard", WorldMapFrame)
  card:SetFrameStrata("TOOLTIP"); card:SetWidth(WIDTH); card:SetClampedToScreen(true)
  card:EnableMouse(false)
  if U.Frame then U.Frame(card, { scale = 0.5 }) end
  card.wash = U.Solid(card, "BACKGROUND", 2); card.wash:SetAllPoints(); card.wash:SetVertexColor(0.02, 0.02, 0.03, 0.62)
  card.strip = U.Solid(card, "ARTWORK"); card.strip:SetWidth(3)          -- the difficulty colour down the left edge
  card.strip:SetPoint("TOPLEFT", 5, -6); card.strip:SetPoint("BOTTOMLEFT", 5, 6)
  card.title = card:CreateFontString(nil, "OVERLAY")
  card.title:SetFontObject(U.FontObj(16, "", SERIF)); card.title:SetShadowColor(0, 0, 0, 1); card.title:SetShadowOffset(1, -1)
  card.title:SetPoint("TOPLEFT", PAD + 4, -PAD + 2); card.title:SetWidth(WIDTH - PAD * 2 - 4)
  card.title:SetJustifyH("LEFT"); card.title:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
  card.sub = U.Text(card, 11, "LEFT"); card.sub:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -4)
  card.sub:SetWidth(WIDTH - PAD * 2 - 4)
  if card.sub.SetWordWrap then card.sub:SetWordWrap(true) end
  card.foot = U.Text(card, 12, "LEFT")
  card.hint = U.Text(card, 11, "LEFT"); card.hint:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
  card:Hide()
  return card
end
local function row(i)
  local r = rows[i]
  if not r then
    r = { name = U.Text(card, 13, "LEFT"), count = U.Text(card, 13, "RIGHT"),
      track = U.Solid(card, "ARTWORK"), fill = U.Solid(card, "ARTWORK", 1) }
    r.name:SetWordWrap(false); r.track:SetHeight(3); r.fill:SetHeight(3)
    rows[i] = r
  end
  return r
end
local function fillCard(id)
  local title, level, complete = facts(id)
  if not title then return false end
  build()
  local b = BANDS[band(level)]
  local edge = complete and DONE or b
  card.strip:SetVertexColor(edge[1], edge[2], edge[3], 1)
  card.title:SetText(title)
  local cap = U.Caps or string.upper
  card.sub:SetText(hex(b) .. cap((level and ("Level " .. level .. "  ·  ") or "") .. b[4]) .. "|r")
  local y = -PAD + 2 - (num(card.title:GetStringHeight()) or 16) - 4 - (num(card.sub:GetStringHeight()) or 11) - 12
  local inner = WIDTH - PAD * 2 - 4
  local list = objectives(id)
  for i, o in ipairs(list) do
    local r = row(i)
    local tone = o.done and DONE or TEXT
    r.name:ClearAllPoints(); r.name:SetPoint("TOPLEFT", PAD + 4, y); r.name:SetWidth(inner - 58)
    r.name:SetText(o.name); r.name:SetTextColor(tone[1], tone[2], tone[3]); r.name:Show()
    r.count:ClearAllPoints(); r.count:SetPoint("TOPRIGHT", -PAD, y)
    r.count:SetText(o.need and (o.have .. "/" .. o.need) or (o.done and "Done" or ""))
    r.count:SetTextColor(tone[1], tone[2], tone[3]); r.count:Show()
    y = y - 17
    if o.need then
      local part = math.max(0, math.min(1, o.have / o.need))
      r.track:ClearAllPoints(); r.track:SetPoint("TOPLEFT", PAD + 4, y); r.track:SetWidth(inner)
      r.track:SetVertexColor(1, 1, 1, 0.14); r.track:Show()
      r.fill:ClearAllPoints(); r.fill:SetPoint("TOPLEFT", PAD + 4, y); r.fill:SetWidth(math.max(1, inner * part))
      local f = o.done and DONE or b
      r.fill:SetVertexColor(f[1], f[2], f[3], 1); r.fill:SetShown(part > 0)
      y = y - 3
    else
      r.track:Hide(); r.fill:Hide()
    end
    y = y - 8
  end
  for i = #list + 1, #rows do local r = rows[i]; r.name:Hide(); r.count:Hide(); r.track:Hide(); r.fill:Hide() end
  if complete then
    card.foot:ClearAllPoints(); card.foot:SetPoint("TOPLEFT", PAD + 4, y)
    card.foot:SetText(hex(DONE) .. "Ready to hand in|r"); card.foot:Show()
    y = y - 20
  else
    card.foot:Hide()
  end
  if ns.db.questCompass then
    card.hint:ClearAllPoints(); card.hint:SetPoint("TOPLEFT", PAD + 4, y - 2)
    card.hint:SetText(complete and "Right-click: arrow to the hand-in" or "Right-click: arrow to this quest"); card.hint:Show()
    y = y - 20
  else
    card.hint:Hide()
  end
  card:SetHeight(-y + PAD - 6)
  return true
end
local function showCard(pin)
  local id = num(pin.questID)
  if not (id and fillCard(id)) then if card then card:Hide() end; return end
  -- up and to the right of the icon, at the same size on screen however far the map is zoomed
  card:SetScale(1 / (ns.WindowScale and ns.WindowScale() or 1))
  card:ClearAllPoints(); card:SetPoint("BOTTOMLEFT", pin, "TOPRIGHT", 4, 4)
  card:Show()
end

---------------------------------------------------------------------------------------
-- The loop (only runs while the map is open)
---------------------------------------------------------------------------------------
local since, refresh = 1, 0
local function tick(_, elapsed)
  if not ns.db then return end
  since = since + (elapsed or 0); refresh = refresh + (elapsed or 0)
  filter()                                   -- first, so an icon that's left out is never pointed at
  spreadIcons()                              -- after it, so a left-out icon takes no room
  local over
  if ns.db.questCard or ns.db.questRings or ns.db.questIcons or ns.db.questCompass then
    for i = 1, #questPins do
      local pin = questPins[i]
      if pin:IsVisible() and pin:IsMouseOver() then over = pin; break end
    end
  end
  watchRightClick(over, elapsed)
  local changed = over ~= hovered
  hovered = over
  if since >= 0.4 or changed then
    if since >= 0.4 then since = 0; scan() end
    paintRings()
  end
  if ns.db.questCard and over then
    if changed or refresh >= 0.4 then refresh = 0; showCard(over) end
    -- our card stands in for the game's tooltip on this icon
    if card and card:IsShown() and GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(over) then GameTooltip:Hide() end
  elseif card and card:IsShown() then
    card:Hide()
  end
end

function ns.RefreshQuests() since = 1 end
function ns.StartQuests()
  if not (WorldMapFrame and ns.Canvas and ns.Canvas()) then return end
  local driver = CreateFrame("Frame", nil, WorldMapFrame)
  driver:SetScript("OnUpdate", function(self, e) local ok, err = pcall(tick, self, e); if not ok then report.err = tostring(err) end end)
  driver:SetScript("OnShow", function() since = 1; hovered = nil end)
  driver:SetScript("OnHide", function() hovered = nil; if card then card:Hide() end end)
  ns.questDriver = driver
end
