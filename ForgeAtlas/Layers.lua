-- Forge Atlas - the Layers panel: what the map shows, switched without leaving the map.
--   Icons on the left, as tiles: lit when they're on the map, dim when they're not.
--   The map itself on the right, quests underneath.
-- It stays open while you switch things, and the map changes behind it. Click anywhere else, press
-- Escape or click Layers again to close it. The line under the title explains what you point at.
-- Finer choices (icon styles, popups, the quest log's look) are on the settings page only.
local ADDON, ns = ...
local U = ns.U

local MEDIA = "Interface\\AddOns\\" .. (ns.ADDON or "ForgeAtlas") .. "\\Media\\"
local SERIF = (U.media or "Interface\\AddOns\\ForgeLibrary\\Media\\") .. "Cardo-Bold.ttf"
local W, H, PAD, GAP = 682, 330, 22, 8
local LEFT = 400                                      -- the left column's width
local TOP = 78                                        -- where the two columns start
local MUTED = U.MUTED or { 0.74, 0.71, 0.66 }
local TEXT = { 0.96, 0.94, 0.90 }
local WELCOME = "Choose what the map shows."

-- setting, name, picture, what it does
local ICONS = {
  { "flights", "Flights", 1, "Flight masters: learned in colour, the rest grey." },
  { "dungeons", "Dungeons", 2, "Dungeon and raid entrances, with their levels." },
  { "transports", "Boats", 3, "Boats and zeppelins, and where they go." },
  { "exits", "Zone exits", 4, "An arrow at each way into the next zone." },
  { "trainers", "Professions", 5, function()
    return ns.db.trainersAll and "Every trainer, and books. Right-click: just your professions." or "Trainers for your professions, and books. Right-click: all trainers."
  end, with = "books", right = "trainersAll" },
  { "rares", "Rares", 7, "Rare monsters. Point at one for its drops and every known spot." },
  { "treasures", "Treasures", 8, "Chests, books and other finds with a known spot." },
  { "gatherRoute", "Gathering", "GatherGlyph", "The best zones for your herbs or ores, and a loop round each." },
  { "markersOn", "My markers", 6, "Your own markers. Alt + click the map to drop one." },
}
local MAP = {
  { "reveal", "Unexplored areas", "Draws the places you haven't been yet." },
  { "terrain", "Real ground", "The sharp ground pictures from the game's minimap, on zone maps." },
  { "card", "Zone card", "Levels, dungeons, flights and boats for the zone you point at." },
  { "fishing", "Fishing levels", "The fishing skill each zone needs, in the bar below." },
}
local QUESTS = {
  { "questAreas", "Area outlines", "A fine outline round each quest's area, not a solid blue one." },
  { "questSpread", "Spread out icons", "Quest icons that overlap slide apart so you can click each one." },
}

local panel, anchor
local parts = {}                                      -- everything that repaints when a setting changes

local function accent()
  local c = U.Role and U.Role("highlight")
  if c then return c[1], c[2], c[3] end
  return ns.Gem()
end
local function hint(text) panel.hint:SetText(text or WELCOME) end
local function isOn(d) return ns.db[d[1]] or (d.with and ns.db[d.with]) or false end
local function flip(key) ns.Set(key, not ns.db[key]) end         -- (ns.Set repaints the panel through ns.PaintLayers)

-- pointing at something explains it in the line under the title
local function explain(b, text)
  b:SetScript("OnEnter", function(self) self.hover = true; self:paint(); hint(type(text) == "function" and text() or text) end)
  b:SetScript("OnLeave", function(self) self.hover = nil; self:paint(); hint() end)
end

local function heading(text, x, y, w)
  local fs = U.Text(panel, 11, "LEFT"); fs:SetPoint("TOPLEFT", x, -y)
  fs:SetText(U.Caps and U.Caps(text) or text:upper())
  local rule = U.Solid(panel, "ARTWORK"); rule:SetHeight(1)
  rule:SetPoint("LEFT", fs, "RIGHT", 10, 0); rule:SetPoint("RIGHT", panel, "TOPLEFT", x + w, -y - 6)
  parts[#parts + 1] = { paint = function()
    local r, g, b = accent()
    fs:SetTextColor(r, g, b); rule:SetVertexColor(r, g, b, 0.28)
  end }
end

local function tile(d, x, y, w, h)
  local b = CreateFrame("Button", nil, panel); b:SetSize(w, h); b:SetPoint("TOPLEFT", x, -y)
  b.bg = U.Solid(b, "BACKGROUND", 3); b.bg:SetAllPoints()
  b.rim = U.Outline(b, "ARTWORK")
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(30, 30); b.icon:SetPoint("TOP", 0, -6)
  if type(d[3]) == "string" then b.icon:SetTexture(MEDIA .. d[3])
  else b.icon:SetTexture(MEDIA .. "LayerGlyphs"); b.icon:SetTexCoord((d[3] - 1) / 8, d[3] / 8, 0, 1) end
  b.fs = U.Text(b, 12, "CENTER"); b.fs:SetPoint("BOTTOM", 0, 6); b.fs:SetText(d[2])
  function b:paint()
    local on, r, g, bl = isOn(d), accent()
    if on then
      self.bg:SetVertexColor(r, g, bl, self.hover and 0.24 or 0.15); self.rim:Paint(r, g, bl, self.hover and 1 or 0.75)
      self.icon:SetVertexColor(0.45 + r * 0.55, 0.45 + g * 0.55, 0.45 + bl * 0.55); self.fs:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
    else
      self.bg:SetVertexColor(1, 1, 1, self.hover and 0.08 or 0.03); self.rim:Paint(1, 1, 1, self.hover and 0.30 or 0.12)
      self.icon:SetVertexColor(0.50, 0.49, 0.47); self.fs:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
    end
  end
  explain(b, d[4])
  if d.right then b:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
  b:SetScript("OnClick", function(self, button)
    if button == "RightButton" and d.right then
      flip(d.right); if ns.db[d.right] and not ns.db[d[1]] then ns.Set(d[1], true) end
      if self.hover then hint(type(d[4]) == "function" and d[4]() or d[4]) end
    elseif d.with then local v = not isOn(d); ns.Set(d[1], v); ns.Set(d.with, v)
    else flip(d[1]) end
  end)
  parts[#parts + 1] = b
end

-- a line with its switch at the right-hand end; the whole line can be clicked. The knob slides.
local TW, TH, KNOB = 32, 16, 10
local function slide(b, elapsed)
  local k = b.at + (b.on and 1 or -1) * elapsed / 0.12
  if k <= 0 or k >= 1 then k = b.on and 1 or 0; b:SetScript("OnUpdate", nil) end
  b.at = k; b:look()
end
local function switch(d, x, y, w)
  local b = CreateFrame("Button", nil, panel); b:SetSize(w + 12, 28); b:SetPoint("TOPLEFT", x - 6, -y)
  b.hl = U.Solid(b, "BACKGROUND", 3); b.hl:SetAllPoints()
  b.fs = U.Text(b, 14, "LEFT"); b.fs:SetPoint("LEFT", 6, 0); b.fs:SetText(d[2])
  b.track = CreateFrame("Frame", nil, b); b.track:SetSize(TW, TH); b.track:SetPoint("RIGHT", -6, 0)
  b.fill = U.Solid(b.track, "BACKGROUND", 4); b.fill:SetAllPoints(); b.rim = U.Outline(b.track, "ARTWORK")
  b.knob = U.Solid(b.track, "OVERLAY"); b.knob:SetSize(KNOB, KNOB)
  function b:look()
    local k, r, g, bl = self.at, accent()
    local function mix(off, on) return off + (on - off) * k end
    self.fill:SetVertexColor(mix(0.10, r * 0.75), mix(0.10, g * 0.75), mix(0.11, bl * 0.75), 1)
    self.rim:Paint(mix(0.42, r), mix(0.40, g), mix(0.38, bl), 0.9)
    self.knob:ClearAllPoints(); self.knob:SetPoint("LEFT", 3 + (TW - KNOB - 6) * k, 0)
    self.knob:SetVertexColor(mix(0.58, 1), mix(0.56, 1), mix(0.53, 1))
  end
  function b:paint()
    local on = ns.db[d[1]] and true or false
    self.hl:SetVertexColor(1, 1, 1, self.hover and 0.06 or 0)
    if on or self.hover then self.fs:SetTextColor(TEXT[1], TEXT[2], TEXT[3]) else self.fs:SetTextColor(MUTED[1], MUTED[2], MUTED[3]) end
    if self.at == nil or not self:IsVisible() then self.on, self.at = on, on and 1 or 0; self:SetScript("OnUpdate", nil)
    elseif self.on ~= on then self.on = on; self:SetScript("OnUpdate", slide) end
    self:look()
  end
  explain(b, d[3]); b:SetScript("OnClick", function() flip(d[1]) end)
  parts[#parts + 1] = b
end

-- one of two: both choices in view, the chosen one lit
local function choice(key, x, y, w, off, on)
  for i, o in ipairs({ off, on }) do
    local b = CreateFrame("Button", nil, panel); b:SetSize(w / 2, 26); b:SetPoint("TOPLEFT", x + (i - 1) * w / 2, -y)
    b.bg = U.Solid(b, "BACKGROUND", 3); b.bg:SetAllPoints(); b.rim = U.Outline(b, "ARTWORK")
    b.fs = U.Text(b, 13, "CENTER"); b.fs:SetPoint("CENTER"); b.fs:SetText(o[1])
    function b:paint()
      local mine, r, g, bl = (ns.db[key] and true or false) == (i == 2), accent()
      if mine then
        self.bg:SetVertexColor(r, g, bl, 0.22); self.rim:Paint(r, g, bl, 0.85); self.fs:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
      else
        self.bg:SetVertexColor(1, 1, 1, self.hover and 0.08 or 0.03); self.rim:Paint(1, 1, 1, 0.12); self.fs:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
      end
    end
    explain(b, o[2]); b:SetScript("OnClick", function() ns.Set(key, i == 2) end)
    parts[#parts + 1] = b
  end
end

local function shortcut(label, w, text, fn)
  local b = U.Button(panel, label, w, 24, "ghost")
  b:HookScript("OnEnter", function() hint(text) end); b:HookScript("OnLeave", function() hint() end)
  b.onClick = function() panel:Hide(); fn() end
  return b
end

-- Escape closes just the panel, not the map under it. The game lets an addon decide what a key
-- does only outside combat, so in a fight Escape closes the map, and the panel with it.
local function keys()
  local free = not InCombatLockdown()
  if free then panel:SetPropagateKeyboardInput(true) end
  panel:EnableKeyboard(free)
end
local function onKey(self, key)
  if InCombatLockdown() then return end
  self:SetPropagateKeyboardInput(key ~= "ESCAPE")
  if key == "ESCAPE" then self:Hide() end
end

local function build()
  -- a child of the map window, over the map's icons and the zone card, full screen or not
  panel = CreateFrame("Frame", "ForgeAtlasLayers", WorldMapFrame)
  panel:SetFrameLevel(math.min(9700, ns.Scroll():GetFrameLevel() + 3400))
  panel:SetSize(W, H); panel:SetClampedToScreen(true); panel:EnableMouse(true); panel:Hide()
  if U.Frame then U.Frame(panel, { scale = 0.5 }) end
  panel.wash = U.Solid(panel, "BACKGROUND", 2); panel.wash:SetAllPoints(); panel.wash:SetVertexColor(0.02, 0.02, 0.03, 0.60)
  panel.title = panel:CreateFontString(nil, "OVERLAY")
  panel.title:SetFontObject(U.FontObj(22, "", SERIF)); panel.title:SetShadowColor(0, 0, 0, 1); panel.title:SetShadowOffset(1, -1.5)
  panel.title:SetPoint("TOPLEFT", PAD, -PAD + 4); panel.title:SetText("Layers"); panel.title:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
  panel.hint = U.Text(panel, 13, "LEFT"); panel.hint:SetPoint("TOPLEFT", PAD, -48); panel.hint:SetPoint("RIGHT", -PAD, 0)
  panel.hint:SetTextColor(MUTED[1], MUTED[2], MUTED[3])

  local right, rw = PAD + LEFT + 24, W - 2 * PAD - LEFT - 24
  heading("Icons", PAD, TOP, LEFT)
  local tw, th = (LEFT - 4 * GAP) / 5, 58
  for i, d in ipairs(ICONS) do
    tile(d, PAD + ((i - 1) % 5) * (tw + GAP), TOP + 20 + math.floor((i - 1) / 5) * (th + GAP), tw, th)
  end
  heading("The map", right, TOP, rw)
  for i, d in ipairs(MAP) do switch(d, right, TOP + 19 + (i - 1) * 32, rw) end
  local qy = TOP + 20 + 2 * th + GAP + 16
  heading("Quests", PAD, qy, W - 2 * PAD)
  choice("questTracked", PAD, qy + 21, LEFT, { "All quests", "Every quest in your log." }, { "Tracked only", "Only the quests you've ticked in the quest log." })
  for i, d in ipairs(QUESTS) do switch(d, right, qy + 18 + (i - 1) * 28, rw) end
  shortcut("Arrow to nearest hand-in", LEFT, "Points the arrow at the nearest finished quest.", function() if ns.GuideNearestHandIn then ns.GuideNearestHandIn() end end)
    :SetPoint("TOPLEFT", PAD, -(qy + 21 + 26 + 6))
  shortcut("All settings", 96, "Sizes, icon styles and everything else.", function() if ns.OpenSettings then ns.OpenSettings() end end)
    :SetPoint("TOPRIGHT", -PAD, -PAD + 2)

  panel:SetScript("OnKeyDown", onKey)
  panel:SetScript("OnShow", function(self)
    keys(); hint()
    self:RegisterEvent("GLOBAL_MOUSE_DOWN"); self:RegisterEvent("PLAYER_REGEN_DISABLED"); self:RegisterEvent("PLAYER_REGEN_ENABLED")
  end)
  panel:SetScript("OnHide", function(self) self:UnregisterAllEvents(); if self:IsShown() then self:Hide() end end)     -- (closed with the map, it stays closed)
  panel:SetScript("OnEvent", function(self, event)
    if event == "GLOBAL_MOUSE_DOWN" then
      if not self:IsMouseOver() and not (anchor and anchor:IsMouseOver()) then self:Hide() end
    elseif event == "PLAYER_REGEN_DISABLED" then self:EnableKeyboard(false)
    else keys() end
  end)
  if U.On then U.On("THEME_CHANGED", "atlas-layers", function() ns.PaintLayers() end) end
end

-- above the bar, at its usual size on screen, but never bigger than the map it's on
function ns.PlaceLayers()
  if not (panel and anchor) then return end
  local scroll = ns.Scroll()
  local k = 1 / (ns.WindowScale and ns.WindowScale() or 1)
  k = math.min(k, (scroll:GetHeight() - 24 - 12) / H, (scroll:GetWidth() - 12) / W)
  panel:SetScale(math.max(0.5, k))
  panel:ClearAllPoints(); panel:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 8)
end
function ns.PaintLayers()
  if not panel then return end
  for _, p in ipairs(parts) do p:paint() end
end
function ns.ToggleLayers(button)
  anchor = button or anchor
  if panel and panel:IsShown() then panel:Hide(); return end
  if not panel then build() end
  GameTooltip:Hide()
  ns.PlaceLayers(); ns.PaintLayers(); panel:Show()
end
