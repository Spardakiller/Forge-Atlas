-- Forge Atlas - the quest log beside the map, drawn like the Forge UI quest tracker (1.8.0).
--   Zones     a line in the theme's colour: name, how many quests, what they're worth in XP
--   Quests    level in its difficulty colour, title, tag (Dungeon, Elite), XP, a faint bar behind the
--             title for how far the whole quest is, green when it's ready to hand in
--   Goals     one line each with the count, and a notch per item (a small bar above 8)
--   Edge      a bright edge and a ticked box on the quests you track
--
-- How it's done, and why it's safe: the game's own quest log stays exactly where it is and keeps
-- doing the work. Its list is only made see-through, and ours is drawn over it, each quest hung on the
-- game's own line for it. The game's lines are only made as tall as ours need, and moved up to close
-- the gaps that leaves (1.9.0). Ours takes no clicks, so opening a quest, tracking, the right-click menu, folding a
-- zone, searching and pointing at a quest to light it up on the map are all still the game's own.
-- If the list ever holds something this file doesn't know how to draw, or drawing fails, the game's
-- own look comes straight back.
local ADDON, ns = ...
local U = ns.U

local WHITE = { 0.96, 0.93, 0.86 }          -- the tracker's own text colours (Forge UI, Quests.lua)
local NOTE = { 0.84, 0.79, 0.70 }
local READY = { 0.42, 0.95, 0.46 }
local FAIL = { 1.00, 0.38, 0.32 }
local EMPTY = { 0.36, 0.34, 0.30 }
local XP = { 0.72, 0.60, 1.00 }
local BLOCK, COUNT_W = 56, 38               -- a goal's notches (or small bar) and its count column

local sf, contents                          -- the game's QuestScrollFrame and the list inside it
local box, layer                            -- our frame round the list, and the sheet our lines sit on
local pool, live, byButton = {}, {}, {}
local hooked = setmetatable({}, { __mode = "k" })
local report = { state = "not opened yet" }
function ns.QuestLogReport() return report end

local function num(v) if type(v) == "number" and not ns.IsSecret(v) then return v end end
local function str(v) if type(v) == "string" and v ~= "" and not ns.IsSecret(v) then return v end end
local function try(fn, ...)
  if type(fn) ~= "function" then return end
  local ok, a, b = pcall(fn, ...)
  if ok then return a, b end
end
local function yes(v) return v ~= nil and not ns.IsSecret(v) and v ~= false and v ~= 0 end
local function font(fs, size) fs:SetFontObject(U.FontObj(size)) end
local function short(n)
  if n >= 10000 then return string.format("%.0fk", n / 1000) end
  if n >= 1000 then return string.format("%.1fk", n / 1000) end
  return tostring(n)
end

---------------------------------------------------------------------------------------
-- What the game knows about a quest
---------------------------------------------------------------------------------------
local function xpOf(id)
  local v = num(try(GetQuestLogRewardXP, id))
  return v and v > 0 and v or 0
end
local function levelRGB(level)
  local c = level and GetQuestDifficultyColor and try(GetQuestDifficultyColor, level)
  if type(c) == "table" and c.r then return c.r, c.g, c.b end
  return 1, 0.86, 0.25
end
local function tagOf(id, info)
  local t = try(C_QuestLog.GetQuestTagInfo, id)
  local name = type(t) == "table" and str(t.tagName) or nil
  local group = num(info.suggestedGroup)
  if group and group > 1 and (not name or name == "Group") then name = "Group " .. group end
  return name
end
ns.QuestLevelRGB, ns.QuestTag = levelRGB, tagOf      -- shared with the page for one quest (QuestPage.lua)
-- how many quests a zone's line stands for, and their XP: everything up to the next zone line
local function zoneSum(index)
  local n, xp = 0, 0
  for i = index + 1, num(try(C_QuestLog.GetNumQuestLogEntries)) or 0 do
    local info = try(C_QuestLog.GetInfo, i)
    if type(info) ~= "table" or info.isHeader then break end
    if not info.isHidden and not info.isTask then n = n + 1; xp = xp + xpOf(info.questID) end
  end
  return n, xp
end

---------------------------------------------------------------------------------------
-- Our lines. One kind of line does for zones, quests and goals; they're used again and again.
---------------------------------------------------------------------------------------
local PARTS = { "hl", "wash", "tip", "edge", "focus", "lvl", "text", "right", "tagbg", "tag", "track", "fill", "check" }
local function newRow()
  local r = CreateFrame("Frame", nil, layer)
  r:EnableMouse(false)
  r.hl = U.Solid(r, "BACKGROUND", 0); r.hl:SetAllPoints(); r.hl:SetVertexColor(1, 1, 1, 0.07)
  r.wash = U.Solid(r, "BACKGROUND", 1)
  r.tip = U.Solid(r, "BACKGROUND", 2)
  r.edge = U.Solid(r, "ARTWORK", 0)
  r.focus = U.Solid(r, "BACKGROUND", 3)
  r.lvl = U.Text(r, 13, "CENTER")
  r.text = U.Text(r, 14, "LEFT")
  r.right = U.Text(r, 12, "RIGHT")
  r.tagbg = U.Solid(r, "ARTWORK", 0)
  r.tag = U.Text(r, 11, "CENTER"); r.tag:SetPoint("CENTER", r.tagbg, "CENTER", 0, 0)
  r.track = U.Solid(r, "ARTWORK", 1); r.track:SetSize(BLOCK, 6)
  r.fill = U.Solid(r, "ARTWORK", 2); r.fill:SetPoint("TOPLEFT", r.track, "TOPLEFT"); r.fill:SetPoint("BOTTOMLEFT", r.track, "BOTTOMLEFT")
  r.tick = CreateFrame("Frame", nil, r); r.tick:EnableMouse(false); r.tick:SetSize(12, 12)
  r.tick.rim = U.Outline(r.tick)
  r.check = r.tick:CreateTexture(nil, "OVERLAY"); r.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  r.check:SetSize(18, 18); r.check:SetPoint("CENTER", 0, 0); r.check:SetDesaturated(true)
  r.pips = {}
  return r
end
local function take()
  local r = table.remove(pool) or newRow()
  live[#live + 1] = r
  for _, k in ipairs(PARTS) do r[k]:Hide() end
  for _, p in ipairs(r.pips) do p:Hide() end
  r.tick:Hide()
  r:ClearAllPoints(); r.text:ClearAllPoints(); r.right:ClearAllPoints(); r.lvl:ClearAllPoints()
  r.right:SetWidth(0); r.text:SetWidth(0); r.text:SetHeight(0); r.text:SetWordWrap(false); r.text:SetJustifyV("MIDDLE"); font(r.right, 12)
  r:Show()
  return r
end
local function release()
  for i = #live, 1, -1 do local r = live[i]; r:Hide(); r:ClearAllPoints(); pool[#pool + 1] = r; live[i] = nil end
  wipe(byButton)
end

local function drawZone(b)
  local index = num(b.questLogIndex)
  local info = index and try(C_QuestLog.GetInfo, index)
  if type(info) ~= "table" then return end
  local T = ns.Theme()
  local r = take()
  r:SetPoint("TOPLEFT", b, "TOPLEFT", -5, 0); r:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -4, 0)
  local n, xp = zoneSum(index)
  r.lvl:Show(); r.lvl:SetPoint("LEFT", 2, 0); r.lvl:SetWidth(14); r.lvl:SetText(info.isCollapsed and "+" or "-")
  r.lvl:SetTextColor(T.accent[1], T.accent[2], T.accent[3])
  r.right:Show(); r.right:SetPoint("RIGHT", -4, 0); r.right:SetTextColor(NOTE[1], NOTE[2], NOTE[3])
  r.right:SetText(xp > 0 and (n .. "  ·  |cffb89aff" .. short(xp) .. " xp|r") or tostring(n))
  r.text:Show(); font(r.text, 13); r.text:SetPoint("LEFT", 18, 0); r.text:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
  r.text:SetText(string.upper(str(info.title) or "")); r.text:SetTextColor(T.accent[1], T.accent[2], T.accent[3])
  -- the fine line under a zone's name, as under the tracker's header
  r.edge:Show(); r.edge:ClearAllPoints(); r.edge:SetPoint("BOTTOMLEFT", 2, 0); r.edge:SetPoint("BOTTOMRIGHT", -2, 0); r.edge:SetHeight(1)
  r.edge:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 0.30)
  byButton[b] = r
end

-- a quest's own line; gives back how far down its button the line reaches
local TOP = 4                               -- the line starts this far down, level with the game's round button
local function drawQuest(b, focusID)
  local id, info = num(b.questID), b.info
  if not id or type(info) ~= "table" then return end
  local T = ns.Theme()
  local gr, gg, gb = ns.Gem()
  local complete = yes(try(C_QuestLog.IsComplete, id))
  local failed = yes(try(C_QuestLog.IsFailed, id))
  local tracked = try(C_QuestLog.GetQuestWatchType, id) ~= nil
  local r = take()
  r:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -TOP); r:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, -TOP)
  byButton[b] = r

  -- where the game's own round button is (click it to follow the quest): the level, lit when followed
  local level = num(info.level) or 0
  r.lvl:Show(); r.lvl:SetPoint("LEFT", 4, 0); r.lvl:SetWidth(26); r.lvl:SetText(level > 0 and level or "?")
  r.lvl:SetTextColor(levelRGB(level))
  if focusID == id then
    r.focus:Show(); r.focus:ClearAllPoints(); r.focus:SetPoint("TOPLEFT", 4, -1); r.focus:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 30, 1)
    r.focus:SetVertexColor(gr, gg, gb, 0.35)
  end

  -- the box you track a quest with, exactly over the game's own
  r.tick:Show(); r.tick:ClearAllPoints(); r.tick:SetPoint("CENTER", b.Checkbox or b, b.Checkbox and "CENTER" or "RIGHT", 0, 0)
  r.tick.rim:Paint(T.accent[1], T.accent[2], T.accent[3], tracked and 0.9 or 0.45)
  if tracked then
    r.check:Show(); r.check:SetVertexColor(gr, gg, gb)
    r.edge:Show(); r.edge:ClearAllPoints(); r.edge:SetPoint("TOPLEFT", 0, -2); r.edge:SetPoint("BOTTOMLEFT", 0, 2); r.edge:SetWidth(2)
    r.edge:SetVertexColor(gr, gg, gb, 0.9)
  end

  local title = str(info.title) or ""
  local party = num(try(QuestUtils_GetNumPartyMembersOnQuest, id)) or 0
  if party > 0 then title = "[" .. party .. "] " .. title end
  if failed then title = title .. "  (failed)" end
  local c = failed and FAIL or complete and READY or WHITE
  r.text:Show(); font(r.text, 14); r.text:SetText(title); r.text:SetTextColor(c[1], c[2], c[3])
  local need = r.text:GetStringWidth() or 0
  local width = (num(b:GetWidth()) or 290) - 32
  local edge = -20                                       -- how far in from the right the next thing goes

  -- the tag; a finished quest says READY there instead, so its colour is never the only sign
  local tag = complete and "Ready" or tagOf(id, info)
  if tag then
    local tc = complete and READY or T.accent
    r.tag:Show(); r.tag:SetText(string.upper(tag)); r.tag:SetTextColor(tc[1], tc[2], tc[3])
    r.tagbg:Show(); r.tagbg:SetSize((r.tag:GetStringWidth() or 40) + 10, 15); r.tagbg:SetVertexColor(tc[1], tc[2], tc[3], 0.16)
  end
  local tagW = tag and (r.tagbg:GetWidth() + 6) or 0
  -- the XP, unless a one-line title needs its room: the name matters more
  local xp = xpOf(id)
  local tall = need > width + edge - tagW                -- a name too long for one line gets another
  if xp > 0 then
    r.right:SetText(short(xp) .. " xp"); r.right:SetTextColor(XP[1], XP[2], XP[3])
    local w = (r.right:GetStringWidth() or 40) + 8
    if tall or need <= width + edge - tagW - w then r.right:Show(); r.right:SetPoint("RIGHT", edge, 0); edge = edge - w end
  end
  if tag then r.tagbg:ClearAllPoints(); r.tagbg:SetPoint("RIGHT", edge, 0); edge = edge - tagW end
  r.text:SetPoint("LEFT", 32, 0); r.text:SetWidth(width + edge); r.text:SetWordWrap(tall)
  local high = tall and math.max(21, (num(r.text:GetStringHeight()) or 28) + 7) or 21
  r:SetHeight(high)

  -- the faint bar behind the title: how far the whole quest is, full and green when it's ready
  local part = complete and 1 or ns.QuestProgress(ns.QuestObjectives(id))
  if part and part > 0 and not failed then
    local wr, wg, wb = gr, gg, gb
    if complete then wr, wg, wb = READY[1], READY[2], READY[3] end
    local w = math.max(2, (num(b:GetWidth()) or 290) * math.min(1, part))
    r.wash:Show(); r.wash:ClearAllPoints(); r.wash:SetPoint("TOPLEFT", 0, -1); r.wash:SetPoint("BOTTOMLEFT", 0, 1); r.wash:SetWidth(w)
    r.wash:SetVertexColor(wr, wg, wb, 0.12)
    if not complete then
      r.tip:Show(); r.tip:ClearAllPoints(); r.tip:SetPoint("TOPLEFT", w - 2, -1); r.tip:SetPoint("BOTTOMLEFT", w - 2, 1); r.tip:SetWidth(2)
      r.tip:SetVertexColor(gr, gg, gb, 0.75)
    end
  end
  -- pointed at on the map: the game lights its line, so we light ours
  if num(sf.calloutQuestID) == id then r.hl:Show() end
  return TOP + high
end

-- a goal, in the words of the game's own line for it, `down` from the top of its quest's button.
-- Gives back how tall it is.
local function drawGoal(f, b, down)
  local raw = f.Text and str(f.Text:GetText())
  if not raw then return 0 end
  local T = ns.Theme()
  local gr, gg, gb = ns.Gem()
  local o = ns.SplitObjective(raw)
  local r = take()
  local width = (num(b:GetWidth()) or 290) - 32
  r:SetPoint("TOPLEFT", b, "TOPLEFT", 32, -down); r:SetWidth(width)
  r.text:Show(); font(r.text, 13); r.text:SetJustifyV("TOP")
  local edge = -4
  if o and o.need then
    r.text:SetText(o.name)
    r.right:Show(); r.right:SetPoint("TOPRIGHT", edge, 0); r.right:SetWidth(COUNT_W); font(r.right, 13)
    r.right:SetText(o.have .. "/" .. o.need); r.right:SetTextColor(T.value[1], T.value[2], T.value[3])
    edge = edge - COUNT_W - 4
    if o.need > 1 and o.need <= 8 then
      local pw = math.min(8, math.floor((BLOCK + 2) / o.need) - 2)
      for i = 1, o.need do
        local p = r.pips[i]
        if not p then p = U.Solid(r, "ARTWORK", 2); r.pips[i] = p end
        p:Show(); p:SetSize(pw, 7); p:ClearAllPoints(); p:SetPoint("TOPRIGHT", edge - (o.need - i) * (pw + 2), -4)
        if i <= o.have then p:SetVertexColor(gr, gg, gb, 0.95) else p:SetVertexColor(EMPTY[1], EMPTY[2], EMPTY[3], 1) end
      end
      edge = edge - BLOCK - 8
    elseif o.need > 8 then
      r.track:Show(); r.track:ClearAllPoints(); r.track:SetPoint("TOPRIGHT", edge, -5); r.track:SetVertexColor(EMPTY[1], EMPTY[2], EMPTY[3], 1)
      local part = math.max(0, math.min(1, o.have / o.need))
      if part > 0 then r.fill:Show(); r.fill:SetWidth(math.max(1, BLOCK * part)); r.fill:SetVertexColor(gr, gg, gb, 0.95) end
      edge = edge - BLOCK - 8
    end
  else
    r.text:SetText(raw)
  end
  r.text:SetTextColor(NOTE[1], NOTE[2], NOTE[3])
  -- (a set width and no bottom: the game only wraps a text, and says how tall it is, when it's given both)
  r.text:SetPoint("TOPLEFT", 0, 0); r.text:SetWidth(width + edge); r.text:SetWordWrap(true)
  local high = math.max(15, math.ceil(num(r.text:GetStringHeight()) or 15))
  r:SetHeight(high); r.text:SetHeight(high)
  return high
end

-- a quest's goals from the top down: the game hangs each one under the one before it
local function inOrder(list)
  if #list < 2 then return list end
  local after, known, first = {}, {}, nil
  for _, f in ipairs(list) do known[f] = true end
  for _, f in ipairs(list) do
    local _, rel = f:GetPoint(1)
    if rel and known[rel] then after[rel] = f else first = first or f end
  end
  local out, f = {}, first
  while f and #out < #list do out[#out + 1] = f; f = after[f] end
  return #out == #list and out or list
end

---------------------------------------------------------------------------------------
-- Row heights. The game leaves room for its own larger, narrower text. Its lines are made as tall as
-- ours are, and everything below moves up. Only heights and places are changed, never the game's own
-- notes about its list, and the game sets them afresh each time it fills the list.
---------------------------------------------------------------------------------------
local sizes = {}                            -- the game's line -> { its own height, ours }
local function near(a, b) return math.abs(a - b) < 0.1 end
local function restack(want)
  if InCombatLockdown and InCombatLockdown() and contents.IsProtected and contents:IsProtected() then return end
  local rows = {}
  for _, c in ipairs({ contents:GetChildren() }) do
    if c:IsShown() then
      local p, rel, rp, x, y = c:GetPoint(1)
      if p == "TOPLEFT" and (rel == nil or rel == contents) and (rp == nil or rp == "TOPLEFT") and num(y) then
        rows[#rows + 1] = { c, num(x) or 0, y }
      end
    end
  end
  table.sort(rows, function(a, b) return a[3] > b[3] end)
  local up = 0
  for _, row in ipairs(rows) do
    local c, h = row[1], want[row[1]]
    if up ~= 0 then c:SetPoint("TOPLEFT", contents, "TOPLEFT", row[2], row[3] + up) end
    local was = h and num(c:GetHeight())
    if was and not near(was, h) then c:SetHeight(h); up = up + was - h end
  end
  if up ~= 0 then contents:SetHeight(math.max(1, (num(contents:GetHeight()) or 1) - up)) end
end
local function fit(ours)
  local now = {}
  for b, h in pairs(ours) do
    local had, cur = sizes[b], num(b:GetHeight()) or h
    now[b] = { had and near(cur, had[2]) and had[1] or cur, h }
  end
  sizes = now
  restack(ours)
end
local function unfit()
  if not next(sizes) then return end
  local own = {}
  for b, s in pairs(sizes) do if near(num(b:GetHeight()) or 0, s[2]) then own[b] = s[1] end end
  sizes = {}
  restack(own)
end

---------------------------------------------------------------------------------------
-- The pieces round the list: our frame, the search box, the count, the cog and the scroll bar
---------------------------------------------------------------------------------------
local faded, tinted, boxes = nil, {}, {}
local function plate(f, l, r)
  local p = { bg = U.Solid(f, "BACKGROUND", -1), rim = {} }
  p.bg:SetPoint("TOPLEFT", l, 0); p.bg:SetPoint("BOTTOMRIGHT", r, 0)
  for i, s in ipairs({ { "TOPLEFT", "TOPRIGHT", "h" }, { "BOTTOMLEFT", "BOTTOMRIGHT", "h" }, { "TOPLEFT", "BOTTOMLEFT", "v" }, { "TOPRIGHT", "BOTTOMRIGHT", "v" } }) do
    local t = U.Solid(f, "BORDER", 1); t:SetPoint(s[1], p.bg, s[1]); t:SetPoint(s[2], p.bg, s[2])
    if U.Hair then U.Hair(t, s[3]) elseif s[3] == "v" then t:SetWidth(1) else t:SetHeight(1) end
    p.rim[i] = t
  end
  boxes[#boxes + 1] = p
end
local function gather()
  if faded then return end
  faded = {}
  local function fade(o) if o and o.SetAlpha then faded[#faded + 1] = o end end
  fade(contents); fade(sf.Background); fade(sf.BorderFrame)
  for _, f in ipairs({ sf.SearchBox or false, QuestLogCount or false }) do
    if f then
      fade(f.Left); fade(f.Middle); fade(f.Right)
      plate(f, -5, 0)
    end
  end
  local bar = sf.ScrollBar
  local function tint(o) if o and o.SetDesaturated then tinted[#tinted + 1] = o end end
  tint(sf.SettingsDropdown and sf.SettingsDropdown.Icon)
  if bar then
    local track = bar.Track
    local thumb = track and track.Thumb
    for _, f in ipairs({ track or false, thumb or false }) do if f then tint(f.Begin); tint(f.Middle); tint(f.End) end end
    tint(bar.Back and bar.Back.Texture); tint(bar.Forward and bar.Forward.Texture)
  end
  local S = U.Skin
  if S and S.Font then
    if QuestLogQuestCount then pcall(S.Font, QuestLogQuestCount, 12) end
    if sf.SearchBox and sf.SearchBox.Instructions then pcall(S.Font, sf.SearchBox.Instructions, 12) end
    if sf.EmptyText then pcall(S.Font, sf.EmptyText, 15) end
    if sf.NoSearchResultsText then pcall(S.Font, sf.NoSearchResultsText, 14) end
  end
end
local function dress(on)
  if not faded then return end
  for _, o in ipairs(faded) do o:SetAlpha(on and 0 or 1) end
  local m = U.Role and U.Role("metal") or { 0.62, 0.48, 0.28 }
  for _, t in ipairs(tinted) do
    t:SetDesaturated(on and true or false)
    if on then t:SetVertexColor(0.45 + m[1] * 0.55, 0.45 + m[2] * 0.55, 0.45 + m[3] * 0.55) else t:SetVertexColor(1, 1, 1) end
  end
  local gr, gg, gb = ns.Gem()
  for _, p in ipairs(boxes) do
    p.bg:SetShown(on); p.bg:SetVertexColor(0.04, 0.04, 0.05, 0.85)
    for _, t in ipairs(p.rim) do t:SetShown(on); t:SetVertexColor(gr, gg, gb, 0.45) end
  end
  if box then box:SetShown(on); layer:SetShown(on) end
end
local function build()
  if box then return end
  local lv = sf:GetFrameLevel() or 1
  box = CreateFrame("Frame", "ForgeAtlasQuestLog", sf)
  box:EnableMouse(false); box:SetFrameLevel(lv)
  -- the painted frame reaches past the box's own edge: the box is set in a little, so the frame lands
  -- where the game's border was and stays clear of the search box and the scroll bar
  box:SetPoint("TOPLEFT", sf, "TOPLEFT", 4, -4); box:SetPoint("BOTTOMRIGHT", sf, "BOTTOMRIGHT", -4, 5)
  U.Frame(box, { scale = 0.4 })
  layer = CreateFrame("Frame", nil, sf)
  layer:EnableMouse(false); layer:SetFrameLevel(lv + 50)
  layer:SetPoint("TOPLEFT", box, "TOPLEFT"); layer:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT")
  layer:SetClipsChildren(true)                        -- lines scrolled past the edge are cut off there
end

---------------------------------------------------------------------------------------
-- Drawing: right after the game has laid out its own list
---------------------------------------------------------------------------------------
local function each(p, fn)
  if p and p.EnumerateActive then for f in p:EnumerateActive() do fn(f) end end
end
-- anything in the list we don't draw (this client has none of them today) keeps the game's look
local function strange()
  local n = 0
  for _, k in ipairs({ "campaignHeaderFramePool", "campaignHeaderMinimalFramePool", "covenantCallingsHeaderFramePool" }) do
    each(sf[k], function() n = n + 1 end)
  end
  if n > 0 then return "campaign lines" end
  if contents.StoryHeader and contents.StoryHeader:IsShown() then return "a story line" end
  if InputUtil and yes(try(InputUtil.IsGamepadUIEnabled)) then return "gamepad" end
end
local function hover(b)
  if hooked[b] then return end
  hooked[b] = true
  b:HookScript("OnEnter", function(self) local r = byButton[self]; if r then r.hl:Show() end end)
  b:HookScript("OnLeave", function(self) local r = byButton[self]; if r then r.hl:Hide() end end)
end
local function paint()
  release()
  build(); gather()
  local focusID = C_SuperTrack and num(try(C_SuperTrack.GetSuperTrackedQuestID))
  local quests, zones, goals, ours = 0, 0, {}, {}
  each(sf.headerFramePool, function(b) hover(b); drawZone(b); zones = zones + 1 end)
  each(sf.objectiveFramePool, function(f)
    local id = num(f.questID)
    if id then goals[id] = goals[id] or {}; table.insert(goals[id], f) end
  end)
  each(sf.titleFramePool, function(b)
    hover(b); quests = quests + 1
    local down = drawQuest(b, focusID)
    if not down then return end
    for _, f in ipairs(inOrder(goals[b.questID] or {})) do down = down + 1 + drawGoal(f, b, down) end
    ours[b] = down + 5
  end)
  fit(ours)
  for b, r in pairs(byButton) do if b.IsMouseOver and b:IsMouseOver() and b:IsVisible() then r.hl:Show() end end
  dress(true)
  report.state = "Forge look, " .. zones .. " zones, " .. quests .. " quests"
end
local function wanted()
  return ns.db and ns.db.questLog and U.Frame and U.FontObj and not (U.ThemeKey and U.ThemeKey() == "blizzard")
end
function ns.RefreshQuestLog()
  if not sf then return end
  local why = not wanted() and "off" or strange()
  if not why then
    local ok, err = pcall(paint)
    if ok then return end
    why = "error: " .. tostring(err)
  end
  report.state = "the game's own look (" .. why .. ")"
  pcall(release); pcall(dress, false); pcall(unfit)
end

function ns.StartQuestLog()
  sf = QuestScrollFrame
  contents = sf and sf.Contents
  if not (sf and contents and sf.titleFramePool and QuestLogQuests_Update and C_QuestLog and C_QuestLog.GetInfo) then
    report.state = "not on this client"; sf = nil
    return
  end
  hooksecurefunc("QuestLogQuests_Update", function() ns.RefreshQuestLog() end)
  -- following another quest doesn't redraw the game's list, so it's listened for here
  local ev = CreateFrame("Frame")
  pcall(ev.RegisterEvent, ev, "SUPER_TRACKING_CHANGED")
  ev:SetScript("OnEvent", function() if sf:IsVisible() then ns.RefreshQuestLog() end end)
  if U.On then U.On("THEME_CHANGED", "atlas-questlog", function() ns.RefreshQuestLog() end) end
end
