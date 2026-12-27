-- Forge Atlas - quests on the map, in the Forge look.
--   Areas   Blizzard's solid blue "blob" over a quest's area becomes a thin outline with a faint
--           wash inside, so the roads, lakes and names underneath stay readable.
--   Colour  the outline, and a ring round each quest icon, take the quest's difficulty colour for
--           your level: red, orange, yellow, green, grey - the same colours the quest log uses.
--   Popup   point at a quest icon for a Forge card: name, level, how hard it is for you (in words
--           as well as colour), and each objective with a progress bar.
--
-- How it's done, and why it's safe: the game still decides where the areas and icons go, and
-- still draws them. We only hand its area-drawer different pictures (our own plain coloured
-- ones), add a ring of our own on top of each icon, and show our card where its tooltip was.
-- Nothing of Blizzard's is moved, hidden for good or replaced, and every switch is in settings.
local ADDON, ns = ...
local U = ns.U
local MEDIA = "Interface\\AddOns\\" .. ns.ADDON .. "\\Media\\"

-- one colour per difficulty, each with its meaning in words (never colour alone)
local BANDS = {
  red    = { 1.00, 0.33, 0.27, "Very hard for your level" },
  orange = { 1.00, 0.60, 0.20, "Hard for your level" },
  yellow = { 1.00, 0.86, 0.22, "Right for your level" },
  green  = { 0.38, 0.90, 0.44, "Easy for your level" },
  grey   = { 0.78, 0.78, 0.80, "Too easy: little or no experience" },
}
local FILL_ALPHA, EDGE_ALPHA = 46, 245           -- out of 255: a faint wash, a firm line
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
  return s * (num(ns.db.questEdge) or 0.4)
end
local function restyle(blob, b)
  blob:SetFillTexture(MEDIA .. "Quest_Fill_" .. b)
  blob:SetBorderTexture(MEDIA .. "Quest_Edge_" .. b)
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
local function onDraw(self, questID, draw)
  if busy or not ns.db or not draw or not num(questID) then return end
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
      hooked[k] = true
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
local function paintRings()
  for i = 1, #questPins do
    local pin = questPins[i]
    local ring = rings[pin]
    if ns.db.questRings then
      if not ring then
        ring = pin:CreateTexture(nil, "OVERLAY", nil, 7)
        ring:SetTexture(MEDIA .. "Ring"); ring:SetPoint("CENTER")
        rings[pin] = ring
      end
      local id = num(pin.questID)
      local _, level = facts(id or 0)
      local c = BANDS[band(level)]
      local w = num(pin:GetWidth()) or 24
      local grow = (pin == hovered) and 1.5 or 1.3
      ring:SetSize(w * grow, w * grow)
      ring:SetVertexColor(c[1], c[2], c[3]); ring:SetAlpha(1); ring:Show()
    elseif ring then
      ring:Hide()
    end
  end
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
  card.foot = U.Text(card, 12, "LEFT")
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
  card.strip:SetVertexColor(b[1], b[2], b[3], 1)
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
  card:SetHeight(-y + PAD - 6)
  return true
end
local function showCard(pin)
  local id = num(pin.questID)
  if not (id and fillCard(id)) then if card then card:Hide() end; return end
  -- up and to the right of the icon, at the same size on screen however far the map is zoomed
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
  local over
  if ns.db.questCard or ns.db.questRings then
    for i = 1, #questPins do
      local pin = questPins[i]
      if pin:IsVisible() and pin:IsMouseOver() then over = pin; break end
    end
  end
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
