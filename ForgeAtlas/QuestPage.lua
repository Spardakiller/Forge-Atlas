-- Forge Atlas - the page for one quest, beside the map, in the quest log's look (1.13.0).
--   Top       Back, and the quest's level (in its difficulty colour) and tag
--   Text      title, goals, description in the suite font, light on dark, with a faint bar behind
--             each goal for how far it is, green when done
--   Rewards   on a dark plate along the bottom, each one in a small box; the ring for how rare an
--             item is stays the game's
--   Buttons   Abandon, Share and Track as flat Forge buttons
--
-- How it's done, and why it's safe: every piece of the page is still the game's own, in its own
-- place, so the buttons, tooltips, links and scrolling work as they always have, in combat too. Its
-- parchment and button art are only made see-through, ours is drawn behind, and its text is given
-- our font and colours. The game uses the same pieces of text for the window you see when you talk
-- to a quest giver, so they're put back exactly as they were whenever another window takes them.
-- If anything here fails, the game's own look comes straight back.
local ADDON, ns = ...
local U = ns.U

local WHITE = { 0.96, 0.93, 0.86 }
local NOTE = { 0.84, 0.79, 0.70 }
local READY = { 0.42, 0.95, 0.46 }
local BASE, RAISED = 23, 28                 -- how far up the rewards sit: the game's place, and ours (inside our frame)

local page, rewards                         -- the game's page, and the frame its rewards are in
local box, plate, head                      -- our frame, the rewards' plate, and the level and tag at the top
local on = false                            -- is our look on the page now?
local holding = false                       -- are the shared pieces of text on the map's page just now?
local report = { state = "not opened yet" }
function ns.QuestPageReport() return report end

local function num(v) if type(v) == "number" and not ns.IsSecret(v) then return v end end
local function str(v) if type(v) == "string" and v ~= "" and not ns.IsSecret(v) then return v end end
local function same(a, b) return math.abs(a - b) < 0.004 end

---------------------------------------------------------------------------------------
-- The game's text in our font and colour, with a note of how it was
---------------------------------------------------------------------------------------
local text = {}                             -- text that's shared with other windows -> how it was
local own = {}                              -- text only this page uses -> how it was
local function style(list, fs, size, c)
  if not (fs and fs.SetTextColor and fs.GetTextColor) then return end
  local r, g, b, a = fs:GetTextColor()
  if ns.IsSecret(r) then return end
  local was = list[fs]
  if not was then
    was = { r, g, b, a }
    if size then
      was.obj = fs.GetFontObject and fs:GetFontObject() or nil
      if not was.obj then was.font = { fs:GetFont() } end
    end
    list[fs] = was
  elseif was.ours and not (same(r, was.ours[1]) and same(g, was.ours[2]) and same(b, was.ours[3])) then
    was[1], was[2], was[3], was[4] = r, g, b, a       -- the game has coloured it afresh since
  end
  if size then fs:SetFontObject(U.FontObj(size)) end
  fs:SetTextColor(c[1], c[2], c[3], 1)
  was.ours = c
end
local function unstyle(list)
  for fs, was in pairs(list) do
    local r, g, b, a = fs:GetTextColor()
    if was.obj then fs:SetFontObject(was.obj) elseif was.font and was.font[1] then fs:SetFont(unpack(was.font)) end
    if same(r, was.ours[1]) and same(g, was.ours[2]) and same(b, was.ours[3]) then r, g, b, a = was[1], was[2], was[3], was[4] end
    fs:SetTextColor(r, g, b, a or 1)
    list[fs] = nil
  end
end

---------------------------------------------------------------------------------------
-- The game's art, made see-through
---------------------------------------------------------------------------------------
local faded, ours = {}, {}                  -- ours: pieces shown only while our look is on
local function fade(t) if t and t.SetAlpha and not faded[t] then faded[t] = t:GetAlpha() or 1 end end
local function fadeArt(f, keep)
  if not (f and f.GetRegions) then return end
  for _, r in ipairs({ f:GetRegions() }) do
    if r.IsObjectType and r:IsObjectType("Texture") and not ours[r] and r ~= keep then fade(r) end
  end
end
local function mine(t) ours[t] = true; return t end
-- a dark plate with a fine line round it, behind whatever `f` holds
local plates = {}
local function plateOn(f, x1, y1, x2, y2, relTo)
  local p = { bg = mine(U.Solid(f, "BACKGROUND", -6)), rim = {} }
  p.bg:SetPoint("TOPLEFT", relTo or f, "TOPLEFT", x1, y1); p.bg:SetPoint("BOTTOMRIGHT", relTo or f, "BOTTOMRIGHT", x2, y2)
  for i, s in ipairs({ { "TOPLEFT", "TOPRIGHT", "h" }, { "BOTTOMLEFT", "BOTTOMRIGHT", "h" }, { "TOPLEFT", "BOTTOMLEFT", "v" }, { "TOPRIGHT", "BOTTOMRIGHT", "v" } }) do
    local t = mine(U.Solid(f, "BORDER", 1)); t:SetPoint(s[1], p.bg, s[1]); t:SetPoint(s[2], p.bg, s[2])
    if U.Hair then U.Hair(t, s[3]) elseif s[3] == "v" then t:SetWidth(1) else t:SetHeight(1) end
    p.rim[i] = t
  end
  plates[#plates + 1] = p
  return p
end

-- the page's buttons: our plate, and a font for each of a button's states
local buttons, fonts = {}, nil
local function buttonFonts()
  if fonts then return fonts end
  fonts = {}
  for k, c in pairs({ Normal = WHITE, Highlight = { 1, 1, 1 }, Disabled = { 0.50, 0.48, 0.44 } }) do
    local f = CreateFont("ForgeAtlasPageButton" .. k)
    f:SetFont(U.font, 13, ""); f:SetTextColor(c[1], c[2], c[3])
    fonts[k] = f
  end
  return fonts
end
local function addButton(b, low)
  if not (b and b.GetRegions) then return end
  local label = b.GetFontString and b:GetFontString()
  fadeArt(b)
  local e = { b = b, plate = plateOn(b, 2, low and -3 or -1, -2, 1), was = {}, label = label }
  e.hover = mine(U.Solid(b, "HIGHLIGHT", 1)); e.hover:SetPoint("TOPLEFT", e.plate.bg); e.hover:SetPoint("BOTTOMRIGHT", e.plate.bg)
  e.hover:SetVertexColor(1, 1, 1, 0.12)
  buttons[#buttons + 1] = e
end
local function dressButtons(yesPlease)
  local f = buttonFonts()
  for _, e in ipairs(buttons) do
    for k, obj in pairs(f) do
      local get, set = e.b["Get" .. k .. "FontObject"], e.b["Set" .. k .. "FontObject"]
      if get and set then
        if yesPlease then
          if not e.was[k] then e.was[k] = get(e.b) end
          set(e.b, obj)
        elseif e.was[k] then set(e.b, e.was[k]); e.was[k] = nil end
      end
    end
    e.hover:SetShown(yesPlease)
  end
end

---------------------------------------------------------------------------------------
-- Our own pieces, made the first time the page opens
---------------------------------------------------------------------------------------
local tinted, bars, lines = {}, {}, {}
local function build()
  if box then return end
  local b = CreateFrame("Frame", "ForgeAtlasQuestPage", page)
  b:EnableMouse(false); b:SetFrameLevel(page:GetFrameLevel() or 1)
  -- (the painted frame reaches a little past the box's own edge, as on the quest log)
  b:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -3); b:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -4, RAISED)
  U.Frame(b, { scale = 0.4 })
  fade(page.Bg); fade(page.SealMaterialBG); fade(page.BorderFrame)
  fadeArt(page.BackFrame)
  fadeArt(rewards)
  head = U.Text(b, 12, "RIGHT"); head:SetPoint("TOPRIGHT", b, "TOPRIGHT", -12, -14)
  b.rule = U.Solid(b, "ARTWORK"); b.rule:SetPoint("TOPLEFT", 8, -37); b.rule:SetPoint("TOPRIGHT", -8, -37)
  if U.Hair then U.Hair(b.rule, "h") else b.rule:SetHeight(1) end
  -- the rewards' plate: solid, because the quest's text scrolls away underneath it
  plate = mine(U.Solid(rewards, "BACKGROUND", -6)); plate:SetPoint("TOPLEFT", 5, -8); plate:SetPoint("BOTTOMRIGHT", -5, 0)
  plate.line = mine(U.Solid(rewards, "BORDER", 1)); plate.line:SetPoint("TOPLEFT", plate); plate.line:SetPoint("TOPRIGHT", plate); plate.line:SetHeight(2)
  addButton(page.BackFrame and page.BackFrame.BackButton)
  addButton(page.AbandonButton, true); addButton(page.ShareButton, true); addButton(page.TrackButton, true)   -- (clear of our frame)
  local bar = page.ScrollFrame and page.ScrollFrame.ScrollBar
  local function tint(o) if o and o.SetDesaturated then tinted[#tinted + 1] = o end end
  if bar then
    local track = bar.Track
    for _, f in ipairs({ track or false, track and track.Thumb or false }) do if f then tint(f.Begin); tint(f.Middle); tint(f.End) end end
    tint(bar.Back and bar.Back.Texture); tint(bar.Forward and bar.Forward.Texture)
  end
  box = b
end

---------------------------------------------------------------------------------------
-- The words
---------------------------------------------------------------------------------------
local function clearBars() for _, t in ipairs(bars) do t:Hide() end; for _, t in pairs(lines) do t:Hide() end end
local function goalBar(i, fs, part, done)
  local T = ns.Theme()
  local home = fs:GetParent()
  local t = bars[i]
  if not t then t = U.Solid(home, "BACKGROUND", -5); bars[i] = t end
  t:ClearAllPoints(); t:SetPoint("TOPLEFT", fs, "TOPLEFT", -3, 0); t:SetPoint("BOTTOMLEFT", fs, "BOTTOMLEFT", -3, 0)
  t:SetWidth(math.max(2, ((num(fs:GetWidth()) or 285) + 4) * math.max(0, math.min(1, part))))
  local c = done and READY or T.accent
  t:SetVertexColor(c[1], c[2], c[3], done and 0.14 or 0.22); t:Show()
end
local function rule(key, fs)
  if not fs then return end
  local T, t = ns.Theme(), lines[key]
  if not t then t = U.Solid(page.ScrollFrame.Contents, "BACKGROUND", -5); if U.Hair then U.Hair(t, "h") else t:SetHeight(1) end; lines[key] = t end
  t:ClearAllPoints(); t:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -1); t:SetPoint("TOPRIGHT", fs, "BOTTOMRIGHT", -8, -1)
  t:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 0.35); t:Show()
end
local function paintText()
  local T, id = ns.Theme(), num(page.questID)
  local ready = id and C_QuestLog.IsComplete and C_QuestLog.IsComplete(id)
  clearBars()
  style(text, QuestInfoTitleHeader, 17, ready and READY or WHITE)
  style(text, QuestInfoObjectivesText, 14, NOTE)
  style(text, QuestInfoDescriptionHeader, 15, T.accent)
  style(text, QuestInfoDescriptionText, 14, NOTE)
  style(text, QuestInfoGroupSize, 13, NOTE)
  style(text, QuestInfoTimerText, 13, { 1, 0.62, 0.36 })
  style(text, QuestInfoRequiredMoneyText, 13, NOTE)
  style(text, QuestInfoSpellObjectiveLearnLabel, 13, NOTE)
  style(text, QuestInfoSealFrame and QuestInfoSealFrame.Text, nil, WHITE)
  rule("description", QuestInfoDescriptionHeader)
  local goals = QuestInfoObjectivesFrame and QuestInfoObjectivesFrame:IsShown() and QuestInfoObjectivesFrame.Objectives or {}
  for i, fs in ipairs(goals) do
    if fs:IsShown() then
      local words = str(fs:GetText())
      local o = words and ns.SplitObjective and ns.SplitObjective(words)
      local done = o and o.done or (words and COMPLETE and words:find("(" .. COMPLETE .. ")", 1, true)) and true or false
      style(text, fs, 14, done and READY or WHITE)
      if o and o.need then goalBar(i, fs, o.have / o.need, done) end
    end
  end
end

---------------------------------------------------------------------------------------
-- The rewards
---------------------------------------------------------------------------------------
local cells = setmetatable({}, { __mode = "k" })
local function cell(b)
  if not (b and b.Icon and b.Name) then return end
  if not cells[b] then
    local e = { icon = b.Icon }
    cells[b] = e
    fade(b.NameFrame)
    e.plate = plateOn(b, 0, 0, 0, 0)
  end
  if b.NameFrame then b.NameFrame:SetAlpha(0) end
  b.Icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  style(own, b.Name, 12, WHITE)
end
local function each(pool, fn) if pool and pool.EnumerateActive then for f in pool:EnumerateActive() do fn(f) end end end
local function paintRewards()
  local r, T = MapQuestInfoRewardsFrame, ns.Theme()
  style(own, rewards.Label, 15, T.accent)
  if not r then return end
  for _, k in ipairs({ "ItemChooseText", "ItemReceiveText", "PlayerTitleText", "QuestSessionBonusReward" }) do style(own, r[k], 12, NOTE) end
  each(r.spellHeaderPool, function(fs) style(own, fs, 12, NOTE) end)
  for _, k in ipairs({ "XPFrame", "MoneyFrame", "HonorFrame", "SkillPointFrame", "TitleFrame", "ArtifactXPFrame", "WarModeBonusFrame" }) do cell(r[k]) end
  for _, b in ipairs(r.RewardButtons or {}) do cell(b) end
  each(r.spellRewardPool, cell); each(r.reputationRewardPool, cell)
end

---------------------------------------------------------------------------------------
-- The top line, and our look on or off as a whole
---------------------------------------------------------------------------------------
local function paintHead()
  local id = num(page.questID)
  local index = id and num(C_QuestLog.GetLogIndexForQuestID(id))
  local info = index and C_QuestLog.GetInfo(index)
  local notice = page.BackFrame and page.BackFrame.AccountCompletedNotice
  if type(info) ~= "table" or (notice and notice:IsShown()) then head:SetText(""); return end
  local level, tag = num(info.level) or 0, ns.QuestTag and ns.QuestTag(id, info)
  local words = level > 0 and ("LEVEL " .. level) or ""
  if tag then words = words .. (words ~= "" and "  ·  " or "") .. string.upper(tag) end
  head:SetText(words)
  if ns.QuestLevelRGB then head:SetTextColor(ns.QuestLevelRGB(level)) end
end
local function dress(yesPlease)
  if not box then return end
  for t, a in pairs(faded) do t:SetAlpha(yesPlease and 0 or a) end
  for t in pairs(ours) do t:SetShown(yesPlease) end
  box:SetShown(yesPlease)
  local T = ns.Theme()
  local gr, gg, gb = ns.Gem()
  local m = U.Role and U.Role("metal") or { 0.62, 0.48, 0.28 }
  for _, t in ipairs(tinted) do
    t:SetDesaturated(yesPlease)
    if yesPlease then t:SetVertexColor(0.45 + m[1] * 0.55, 0.45 + m[2] * 0.55, 0.45 + m[3] * 0.55) else t:SetVertexColor(1, 1, 1) end
  end
  for _, p in ipairs(plates) do
    p.bg:SetVertexColor(0.09, 0.09, 0.10, 0.95)
    for _, t in ipairs(p.rim) do t:SetVertexColor(gr, gg, gb, 0.35) end
  end
  plate:SetVertexColor(0.045, 0.045, 0.052, 1); plate.line:SetVertexColor(gr, gg, gb, 0.55)
  box.rule:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 0.30)
  dressButtons(yesPlease)
  page.RewardsFrameContainer:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 0, yesPlease and RAISED or BASE)
  if not yesPlease then for _, e in pairs(cells) do e.icon:SetTexCoord(0, 1, 0, 1) end end
  on = yesPlease
end
local function wanted()
  if not (ns.db and ns.db.questLog and U.Frame and U.FontObj) or (U.ThemeKey and U.ThemeKey() == "blizzard") then return false end
  if InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() then return false end
  return true
end
local function plain(why)
  report.state = "the game's own look (" .. why .. ")"
  pcall(clearBars); pcall(unstyle, text); pcall(unstyle, own); pcall(dress, false)
end
-- each step of ours, with the game's look back if it fails
local broken
local function step(fn, ...)
  if broken then return end
  local ok, err = pcall(fn, ...)
  if not ok then broken = tostring(err); plain("error: " .. broken) end
  return ok
end

function ns.RefreshQuestPage()
  if not page then return end
  if not wanted() then plain("off"); return end
  if not page:IsShown() then return end
  step(function()
    build()
    if holding then paintText() end
    paintRewards(); dress(true); paintHead()
    report.state = "Forge look"
  end)
end

function ns.StartQuestPage()
  local p = QuestMapFrame and QuestMapFrame.DetailsFrame
  rewards = p and p.RewardsFrameContainer and p.RewardsFrameContainer.RewardsFrame
  if not (rewards and p.ScrollFrame and p.ScrollFrame.Contents and QuestInfo_Display and QuestMapFrame_ShowQuestDetails
    and QUEST_TEMPLATE_MAP_DETAILS and QuestInfoTitleHeader and C_QuestLog and C_QuestLog.GetInfo) then
    report.state = "not on this client"
    return
  end
  page = p
  -- straight after the game fills in the words, so it measures the page with our font in place
  hooksecurefunc("QuestInfo_Display", function(template)
    if template == QUEST_TEMPLATE_MAP_REWARDS then
      if wanted() then step(function() build(); paintRewards() end) end
      return
    end
    holding = template == QUEST_TEMPLATE_MAP_DETAILS
    if holding and wanted() then step(function() build(); paintText() end)
    else pcall(clearBars); pcall(unstyle, text) end          -- another window has the words now: as they were
  end)
  hooksecurefunc("QuestMapFrame_ShowQuestDetails", function() ns.RefreshQuestPage() end)
  if U.On then U.On("THEME_CHANGED", "atlas-questpage", function() ns.RefreshQuestPage() end) end
end
