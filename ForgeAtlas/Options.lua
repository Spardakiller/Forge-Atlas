-- Forge Atlas - its pages in the Forge settings window (Forge Library's Studio.lua), and the /fatlas commands
local ADDON, ns = ...
local U = ns.U

local function sw(key) return function() return ns.db and ns.db[key] and true or false end, function(v) ns.Set(key, v and true or false) end end
local function pick(key, def) return function() local v = ns.db[key]; if v == nil then v = def end return v end, function(v) ns.Set(key, v) end end
local function pct(v) return math.floor(v * 100 + 0.5) .. "%" end
local function on(key) return function() return ns.db and ns.db[key] and true or false end end
local function toggle(p, label, key, help, opts) local g, s = sw(key); p:Toggle(label, g, s, help, opts) end

-- a small zone map with the icons that are switched on
local PINS = { { "flights", 0.24, 0.30, 0.35, 0.8, 1 }, { "dungeons", 0.72, 0.26, 0.75, 0.5, 1 }, { "transports", 0.10, 0.70, 0.5, 0.75, 1 }, { "rares", 0.60, 0.62, 0.85, 0.86, 0.92 }, { "treasures", 0.38, 0.76, 1, 0.8, 0.25 }, { "questIcons", 0.48, 0.42, 1, 0.9, 0.3 }, { "markersOn", 0.84, 0.74, 1, 0.45, 0.45 } }
local GLYPH = { flights = "move", dungeons = "anvil", transports = "map", rares = "diamond", treasures = "coin", questIcons = "quest", markersOn = "gem" }
local function preview(stage, kit)
  local f = CreateFrame("Frame", nil, stage); f:SetSize(236, 190); f:SetPoint("TOP", 0, -22)
  local land = U.Solid(f, "BACKGROUND", 1); land:SetAllPoints()
  local unseen = U.Solid(f, "BORDER"); unseen:SetPoint("TOPRIGHT"); unseen:SetPoint("BOTTOMRIGHT"); unseen:SetWidth(92)
  local rim = CreateFrame("Frame", nil, f); rim:SetPoint("TOPLEFT", -5, 5); rim:SetPoint("BOTTOMRIGHT", 5, -5); kit.frame(rim, 0.45); rim:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
  local pins = {}
  for i, o in ipairs(PINS) do local g = kit.glyph(f, GLYPH[o[1]], 22); g:SetDrawLayer("OVERLAY", 2); g:SetPoint("CENTER", f, "TOPLEFT", 236 * o[2], -190 * o[3]); g:SetVertexColor(o[4], o[5], o[6]); pins[i] = g end
  local card = CreateFrame("Frame", nil, f); card:SetSize(108, 46); kit.frame(card, 0.4); card:SetFrameLevel(f:GetFrameLevel() + 3)
  card.fs = kit.text(card, 13); card.fs:SetPoint("TOPLEFT", 8, -7); card.fs:SetText("Westfall"); card.sub = kit.soft(card, 13); card.sub:SetPoint("TOPLEFT", 8, -24); card.sub:SetText("Levels 10 to 20")
  local xy = kit.text(stage, 13, "CENTER"); xy:SetPoint("TOP", f, "BOTTOM", 0, -18)
  return function()
    if not ns.db then return end
    land:SetVertexColor(ns.db.terrain and 0.22 or 0.42, ns.db.terrain and 0.27 or 0.36, ns.db.terrain and 0.12 or 0.24)
    if ns.db.reveal then if ns.db.tint then unseen:SetVertexColor(0.1, 0.16, 0.3, 0.45) else unseen:SetVertexColor(0, 0, 0, 0) end else unseen:SetVertexColor(0.05, 0.05, 0.06, 0.92) end
    for i, o in ipairs(PINS) do pins[i]:SetShown(ns.db[o[1]] and true or false) end
    local k = ns.db.cardCorner or "BOTTOMLEFT"; card:ClearAllPoints(); card:SetPoint(k, k:find("LEFT") and 6 or -6, k:find("BOTTOM") and 6 or -6); card:SetShown(ns.db.card and true or false)
    xy:SetText(ns.db.coords and "You 48.2, 41.7   Flights 6 of 14" or "")
  end
end

if U and U.AddPage then
U.AddPage({ app = "atlas", key = "atlas", cat = "map", tab = "World map", glyph = "map", order = 1, preview = preview,
  about = "Press M for the map. The Layers button on it has the main switches too.",
  build = function(p)
    p:Everyday()
    toggle(p, "Show every zone in full", "reveal", "Areas you haven't explored are drawn as if you had.")
    toggle(p, "Tint what you haven't explored", "tint", nil, { needs = on("reveal") })
    toggle(p, "Real ground on zone maps", "terrain", "The sharp ground pictures the minimap uses, in place of the painted map. Cities and continents keep the painted map.")
    toggle(p, "Coordinates bar", "coords", "Where you are, where the mouse is, the zone's levels and flight masters learned.")
    toggle(p, "Zone card", "card", "Point at a zone for its levels, fishing, dungeons, flights and boats. It moves aside if the mouse comes near.")
    p:Section("Icons on the map")
    toggle(p, "Flight masters", "flights", "Learned in colour, the rest grey. Point at one to see where it flies.")
    toggle(p, "Dungeons and raids", "dungeons", "Each entrance, with its levels.")
    toggle(p, "Fade dungeons outside your level", "levelGlow", nil, { needs = on("dungeons") })
    p:Toggle("Boats and zeppelins", sw("transports"))
    toggle(p, "Profession trainers", "trainers", "Who can teach your professions, on city and zone maps. Click one for the arrow. With no profession yet, you see them all.")
    toggle(p, "...for every profession", "trainersAll", nil, { needs = on("trainers") })
    toggle(p, "Rare monsters", "rares", "A silver skull for each. Point at it for what it drops and where it's known; click it for the arrow. Its level shows once you've met it.")
    toggle(p, "Treasures", "treasures", "Chests, books and other finds with a known spot. Click one for the arrow.")
    toggle(p, "Gathering routes", "gatherRoute", "The best zones for your Herbalism or Mining, and a loop round each with the arrow leading you. It follows your skill as it grows.", { words = "herb herbs herbalism mining ore vein node farm farming route loop gathermate level up" })
    toggle(p, "...past everything, not just skill-ups", "gatherEvery", nil, { needs = on("gatherRoute"), words = "gathering sell every herb" })
    toggle(p, "Remember where I gather", "gatherNote", "Spots you pick or mine join the loops, for all your characters.", { words = "herb ore gathering spots" })
    toggle(p, "My markers", "markersOn", "Alt + click the map to drop one. Click it to follow it again; right-click to name, colour, share or remove it.")
    p:Look()
    toggle(p, "Forge frame round the map", "skin", nil, { reload = true })
    local g, s = function() return ns.db.scale or 1 end, function(v) ns.SetScale(v) end
    p:Slider("Map size", 0.5, 2, 0.05, g, s, "Or drag the corner of the map. The full-screen map keeps the game's own size.", { show = pct })
    g, s = pick("iconSize", 1); p:Choice("Icons and names", { { 0.8, "Small" }, { 1, "Standard" }, { 1.3, "Large" }, { 1.6, "Extra large" } }, g, s, "Dungeons, flight masters, trainers, rares and every other icon Forge puts on the map. A name with no room waits until you zoom in.", { words = "text size bigger smaller pins labels" })
    g, s = pick("cardCorner"); p:Choice("Zone card sits", { { "BOTTOMLEFT", "Bottom left" }, { "BOTTOMRIGHT", "Bottom right" }, { "TOPLEFT", "Top left" }, { "TOPRIGHT", "Top right" } }, g, s)
    toggle(p, "Card beside the map when there's room", "cardBeside", "So it covers none of it.")
    p:Extras()
    toggle(p, "Fishing levels", "fishing", "The skill to fish in the zone, and the skill at which nothing gets away.")
    toggle(p, "Herbs and ores on the zone card", "gather", "For the professions this character has. Red while your skill is too low.")
    toggle(p, "...and for professions you don't have", "gatherAll", nil, { needs = on("gather") })
    toggle(p, "Profession books and quests", "books", "Where to buy the Expert First Aid, Cooking and Fishing books, and where the Artisan quests are.")
    toggle(p, "Hide the game's flight icons", "hideBlizzFlights", "Only if you see two icons on one flight master.")
    p:Buttons({ { "Reset map size and place", function() ns.db.mapPos = nil; ns.SetScale(1); ns.Say("map size reset. Close and reopen the map and the game puts it back in its usual place.") end, "Close and reopen the map afterwards." } })
    p:Note("Zone, flight and dungeon data comes from the OpenMap project (MIT licence). Most built-in zone crossings come from Waypoint Tracker by sanjaygbhat and Mapzeroth by tr0tsky0 (both MIT licence). The numbers of the game's ground pictures come from TerrainWorldMap by Dramacydal (MIT licence). Rares, treasures and trainers come from AllTheThings (MIT licence). Herb and ore spots: Data from ForeverDB.net (https://foreverdb.net), in the separate ForgeAtlas_Spots folder (GPL-3.0 licence), partly from CMaNGOS classic-db. Everything that draws it is Forge Atlas's own.")
    p:Note("Version " .. ns.VERSION .. ". Commands: /fatlas, /fatlas find scarlet, /fatlas status")
  end })
U.AddPage({ app = "atlas", key = "mapquests", cat = "map", tab = "Quests on the map", glyph = "quest", order = 2,
  about = "How quests look on the map, and the quest log beside it.",
  build = function(p)
    p:Everyday()
    toggle(p, "Tracked quests only", "questTracked", "Icons and areas only for quests you've ticked in the log. Quests you haven't picked up yet stay.")
    toggle(p, "Forge quest log", "questLog", "Levels, XP and progress at a glance, and a matching page for each quest. Off: the game's look.")
    toggle(p, "Quest popup", "questCard", "Point at a quest icon for its level and a progress bar for each objective.")
    toggle(p, "Right-click a quest for the arrow", "questCompass", "The arrow on your screen leads you there.")
    toggle(p, "Spread out overlapping icons", "questSpread", "Icons sharing a spot slide apart so you can click each one. Zoom in and they return.")
    p:Look()
    toggle(p, "Clean quest icons", "questIcons", "Three dots in progress, a tick when it's ready to hand in.")
    toggle(p, "Difficulty rings", "questRings", "Red, orange, yellow, green or grey for your level.")
    toggle(p, "Quest areas as fine outlines", "questAreas", "In place of the game's solid blue areas.")
    local g, s = pick("questTint", "colour"); p:Choice("Outline colour", { { "colour", "Difficulty" }, { "white", "White" } }, g, s, nil, { needs = on("questAreas") })
    g, s = pick("questLine"); p:Choice("Outline thickness", { { 0.04, "Fine" }, { 0.07, "Normal" }, { 0.12, "Bold" } }, g, s, nil, { needs = on("questAreas") })
    p:Slider("Quest log size", 0.5, 1, 0.05, function() return ns.db.logSize or 1 end, function(v) ns.SetLogSize(v) end, "The smaller the log, the bigger the map. Or drag the bar between them.", { show = pct })
  end })
U.AddPage({ app = "atlas", key = "travel", cat = "map", tab = "Getting there", glyph = "move", order = 3,
  about = "The arrow on your screen, and the ways between zones. Click two flight masters on the map to plan a flight.",
  build = function(p)
    p:Everyday()
    toggle(p, "Ways to the next zone", "exits", "An arrow at each border, with the next zone's name and levels. Gold is exact, pale blue is built in, faint is a guess. Click one to open that zone; right-click for the arrow.")
    toggle(p, "Arrow to your corpse", "corpseArrow", "While you're a ghost.")
    p:Buttons({ { "Nearest flight master", function() if U.studio then U.studio:Hide() end; ns.GuideNearestFlight() end }, { "Put the arrow away", function() ns.GuideTo(nil) end }, { "Clear flight plan", function() ns.ClearPlan() end } })
    p:Look()
    do local g, s = pick("arrowLook", "dragon"); p:Choice("Arrow look", { { "dragon", "Dragon compass" }, { "theme", "Your theme's colours" } }, g, s, "The letters on the dragon compass turn with you, so its N is always north.") end
    local g, s = pick("arrowSize", 1); p:Choice("Arrow size", { { 0.8, "Small" }, { 1, "Standard" }, { 1.3, "Large" }, { 1.7, "Extra large" } }, g, s, "Drag the arrow itself to move it. Right-click it to put it away.")
    p:Extras()
    p:Buttons({ { "Use built-in ways", function() ns.UseBuiltIn() end, "Puts the zone arrows you placed by hand aside wherever there's a built-in one. Arrows you walked stay." }, { "Bring my arrows back", function() ns.UseMine() end } })
    p:Buttons({ { "Remove all markers", function() ns.ClearMarkers() end, "Every marker you've dropped on any map.", confirm = true }, { "Forget flight masters", function() ns.ForgetFlights(); ns.Say("flight masters forgotten for this character: talk to a flight master to learn them again.") end, "For this character. Open any flight master's map once on each continent and they're learned again.", confirm = true } })
  end })
local gag, gas = sw("gatherRoute"); local trg, trs = sw("trainers"); local rg, rs = sw("rares"); local tg, ts = sw("treasures"); local cg, cs = sw("corpseArrow"); local eg, es = sw("exits"); local kg, ks = sw("skin"); local qg, qs = sw("questTracked"); local dg, ds = sw("dungeons")
U.AddGuide("atlas", { screen = { { "World map", kg, ks, help = "The Forge frame round the map", reload = true } },
  extras = { { "Rare monsters on the map", rg, rs, help = "What they drop and where" }, { "Treasures on the map", tg, ts, help = "Chests and books" }, { "Arrow to your corpse", cg, cs, help = "While you're a ghost" },
    { "Dragon compass arrow", function() return (ns.db.arrowLook or "dragon") == "dragon" end, function(v) ns.Set("arrowLook", v and "dragon" or "theme") end, help = "Off: the arrow in your theme's colours", new = 2 },
    { "Profession trainers", trg, trs, help = "On the map, for your professions", new = 2 },
    { "Gathering routes", gag, gas, help = "Best zones and a loop for herbs and ores", new = 3 } },
  play = { { "Ways to the next zone", eg, es, quest = true, both = true }, { "Dungeon entrances", dg, ds, group = true, both = true } } })
end
function ns.RefreshOptions() if U and U.RefreshStudio then U.RefreshStudio() end end
function ns.OpenSettings(where) if U.OpenSettings and U.AddPage then U.OpenSettings(where or "atlas") else ns.Say("the settings need Forge Library 1.18.0 or newer. Update Forge Library and they open here.") end end

function ns.ToggleMap()
  if ToggleWorldMap then ToggleWorldMap() elseif WorldMapFrame and ToggleFrame then ToggleFrame(WorldMapFrame) end
end

local WORDS = { books = "books", trainers = "trainers", routes = "gatherRoute", alltrainers = "trainersAll", rares = "rares", treasures = "treasures", gather = "gather", markers = "markersOn", fade = "levelGlow", card = "card", fishing = "fishing", reveal = "reveal", tint = "tint", terrain = "terrain", ground = "terrain", coords = "coords", flights = "flights", dungeons = "dungeons", boats = "transports", tracked = "questTracked", spread = "questSpread", areas = "questAreas", rings = "questRings", popup = "questCard", questarrow = "questCompass", corpse = "corpseArrow", exits = "exits", icons = "questIcons", log = "questLog" }
SLASH_FORGEATLAS1, SLASH_FORGEATLAS2 = "/fatlas", "/forgeatlas"
SlashCmdList.FORGEATLAS = function(msg)
  local cmd = (msg or ""):lower():match("^(%S*)")
  if cmd == "" or cmd == "map" then ns.ToggleMap()
  elseif cmd == "settings" or cmd == "options" then ns.OpenSettings()
  elseif WORDS[cmd] then
    local key = WORDS[cmd]
    ns.Set(key, not ns.db[key]); ns.Say(cmd .. " " .. (ns.db[key] and "on" or "off"))
  elseif cmd == "size" then
    local pct = tonumber((msg or ""):match("(%d+)"))
    if pct then ns.SetScale(pct / 100) end
    ns.Say("map size " .. math.floor((ns.db.scale or 1) * 100 + 0.5) .. "%  (/fatlas size 50 to 200)")
  elseif cmd == "icons" then
    local v = ({ small = 0.8, standard = 1, normal = 1, large = 1.3, big = 1.3, extra = 1.6 })[(msg or ""):lower():match("^%S+%s+(%a+)") or ""]
    if v then ns.Set("iconSize", v) end
    ns.Say("map icons at " .. pct(ns.IconScale()) .. "  (/fatlas icons small | standard | large | extra)")
  elseif cmd == "status" then
    -- what Forge Atlas can see right now: for reporting a problem
    ns.Say("version " .. ns.VERSION)
    print("  map size " .. tostring(ns.db.scale) .. ", window scale now " .. tostring(WorldMapFrame and WorldMapFrame:GetScale()) .. ", Offhand: " .. ((ns.offhandScale and ns.offhandScale()) and "sizes the map (Forge Atlas hands it your size)" or "not running"))
    if ns.QuestLogReport then print("  quest log: " .. tostring(ns.QuestLogReport().state)) end
    if ns.QuestPageReport then print("  quest page: " .. tostring(ns.QuestPageReport().state)) end
    local g = ns.TerrainReport and ns.TerrainReport()
    if g then print("  real ground: " .. (g.on and "on" or "off") .. ", pictures placed " .. g.shown .. ", loaded " .. g.ready .. ", open sea " .. g.sea .. (g.ms and (", took " .. string.format("%.1f", g.ms) .. " ms") or "")) end
    if ns.GuestReport then print("  markers from other addons: " .. ns.GuestReport()) end
    local q = ns.QuestReport and ns.QuestReport()
    if q then
      local kinds = {}
      for k in pairs(q.kinds) do kinds[#kinds + 1] = k end
      print("  quests: area-drawers restyled " .. q.blobs .. " (kinds seen: " .. (#kinds > 0 and table.concat(kinds, ", ") or "none") .. "), areas drawn " .. q.draws
        .. ", quest icons found " .. q.pins .. ", last quest " .. tostring(q.lastQuest) .. " level " .. tostring(q.lastLevel) .. " " .. tostring(q.lastBand)
        .. (q.tracked and (", tracked only: " .. q.tracked) or "") .. (q.moved and (", icons spread apart: " .. q.moved) or "") .. ", colour pictures: " .. tostring(q.pics) .. (q.err and ("; error: " .. q.err) or ""))
    end
  elseif cmd == "find" or cmd == "search" then
    local words = (msg or ""):match("^%S+%s+(.+)$")
    if words then ns.FindAndGo(words) else ns.ToggleMap(); ns.Say("type what to look for: /fatlas find scarlet") end
  elseif cmd == "mark" then
    local px, py, name = (msg or ""):match("^%S+%s+([%d%.]+)[%s,]+([%d%.]+)%s*(.*)$")
    ns.MarkAt(tonumber(px), tonumber(py), name)
  elseif cmd == "handin" then ns.GuideNearestHandIn()
  elseif cmd == "pic" then
    local kind = (msg or ""):lower():match("^%S+%s+(%a+)")
    if kind == "color" then kind = "colour" end
    if kind == "colour" or kind == "white" or kind == "game" then ns.Set("questTint", kind) end
    ns.Say("quest areas: " .. (ns.db.questTint or "colour") .. "  (/fatlas pic colour | white | game; point at a quest icon again to see it)")
  elseif cmd == "crossings" then
    local which = (msg or ""):lower():match("^%S+%s+(%S+)")
    if which == "builtin" then ns.UseBuiltIn() elseif which == "mine" then ns.UseMine() else ns.ReportCrossings() end
  elseif cmd == "forgetexits" then ns.ForgetCrossings(); ns.Say("the zone crossings you'd made are forgotten.")
  elseif cmd == "edge" then
    local pct = tonumber((msg or ""):match("(%d+)"))
    if pct then ns.Set("questLine", math.max(1, math.min(100, pct)) / 100) end
    ns.Say("quest outline thickness " .. math.floor((ns.db.questLine or 0.07) * 100 + 0.5) .. "  (/fatlas edge 1 to 100, normal is 7; point at a quest icon again to see it)")
  elseif cmd == "nearest" then ns.GuideNearestFlight()
  elseif cmd == "arrow" then ns.GuideTo(nil); ns.Say("arrow put away.")
  elseif cmd == "clear" then ns.ClearPlan()
  elseif cmd == "forget" then ns.ForgetFlights(); ns.Say("flight masters forgotten for this character: talk to a flight master to learn them again.")
  elseif cmd == "whatsnew" or cmd == "news" then ns.OpenWhatsNew()
  elseif cmd == "version" then ns.Say("version " .. ns.VERSION)
  else
    ns.Say("commands:")
    print("  /fatlas   open the map        /fatlas settings")
    print("  /fatlas reveal | tint | coords | flights | dungeons | boats | fishing | card   switch one on or off")
    print("  /fatlas terrain   the real ground in place of the painted map, on or off (zone maps)")
    print("  /fatlas areas | rings | popup   quest outlines, icon rings and the quest popup on or off        /fatlas edge 7   outline thickness")
    print("  /fatlas find scarlet   jump to a zone, dungeon or flight master        /fatlas mark 45.2 61.8 Name   drop a marker        /fatlas handin   arrow to the nearest finished quest")
    print("  /fatlas tracked   only the quests you're tracking on the map, on or off")
    print("  /fatlas spread   overlapping quest icons slide apart, on or off")
    print("  /fatlas trainers | alltrainers   profession trainers, and whether for every profession or just yours")
    print("  /fatlas crossings   how many ways between zones are exact, built in or still a guess")
    print("  /fatlas crossings builtin | mine   put your hand-placed arrows aside and use the built-in ones, or bring yours back")
    print("  /fatlas log   the Forge quest log beside the map on or off")
    print("  /fatlas questarrow | corpse   right-click quest arrow and the corpse arrow on or off")
    print("  /fatlas size 120   the map's size, 50 to 200 (per cent)")
    print("  /fatlas icons large   the size of the map's icons and names: small, standard, large or extra")
    print("  /fatlas nearest   arrow to the nearest flight master        /fatlas arrow   put the arrow away        /fatlas clear   clear the flight plan")
    print("  /fatlas forget   re-learn your flight masters        /fatlas whatsnew        /fatlas version")
  end
end
