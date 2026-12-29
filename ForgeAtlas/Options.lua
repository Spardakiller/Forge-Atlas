-- Forge Atlas - settings page (under Forge UI in Options > AddOns) and the /fatlas commands
local ADDON, ns = ...
local U = ns.U

local panel = CreateFrame("Frame")
panel.name = "Forge Atlas"
local page, category

local function get(key) return function() return ns.db and ns.db[key] end end
local function set(key) return function(v) ns.Set(key, v) end end

local function build()
  if page or not (U.SettingsPage and ns.db) then return end
  page = U.SettingsPage(panel)
  page:Title("Forge Atlas", "Version " .. ns.VERSION .. "  ·  Press M for the map. The Layers button on the map has the same switches.")
  page:Section("The map")
  page:Toggle("Show every zone in full", get("reveal"), set("reveal"), "Areas you haven't explored are drawn as if you had.")
  page:Toggle("Tint the areas you haven't explored", get("tint"), set("tint"), "A cooler tone on them, so you can still tell where you haven't been.")
  page:Toggle("Real ground (trial, Riverglades only)", get("terrain"), set("terrain"), "Draws Riverglades from the sharp ground pictures the game uses for its minimap, in place of the painted map. A trial in one zone: every other zone stays as it is.")
  page:Toggle("Coordinates bar", get("coords"), set("coords"), "Your position, the cursor's, the zone's levels and flight masters learned.")
  page:Toggle("Fishing levels", get("fishing"), set("fishing"), "The skill to fish in the zone, and the skill at which nothing gets away. Coloured for your own fishing.")
  page:Toggle("Highlights for your level", get("levelGlow"), set("levelGlow"), "A glow on zones that suit your level on continent maps; dungeons outside your level are faded.")
  page:Toggle("Profession books and quests", get("books"), set("books"), "Where to buy the Expert First Aid, Cooking and Fishing books, and where to take the Artisan quests.")
  page:Toggle("Herbs and ores on the zone card", get("gather"), set("gather"), "For the gathering professions this character has, with the skill each needs. Red while your skill is too low.")
  page:Toggle("Show herbs and ores for professions I don't have", get("gatherAll"), set("gatherAll"))
  page:Toggle("Zone card", get("card"), set("card"), "Point at a zone for its levels, fishing, dungeons, flight masters and boats. It moves aside if the mouse comes near.")
  page:Toggle("Card beside the windowed map", get("cardBeside"), set("cardBeside"), "When the map isn't full screen and there's room, the card sits beside the window and covers none of the map. Off: it always sits in its corner of the map.")
  page:Choice("Card corner", { { "BOTTOMLEFT", "Bottom left" }, { "BOTTOMRIGHT", "Bottom right" }, { "TOPLEFT", "Top left" }, { "TOPRIGHT", "Top right" } },
    function() return ns.db.cardCorner end, function(v) ns.Set("cardCorner", v) end)
  page:Choice("Map size", { { 0.75, "75%" }, { 1, "100%" }, { 1.25, "125%" }, { 1.5, "150%" } },
    function() return ns.db.scale end, function(v) ns.SetScale(v) end)
  page:Note("Or drag the grip in the map's bottom-right corner for any size from 50% to 200% (right-click it to reset). The full-screen map keeps the game's own size.")
  page:Toggle("Forge frame round the map", get("skin"), set("skin"), "Turning it off takes effect after a /reload.")
  page:Section("Icons")
  page:Toggle("Flight masters", get("flights"), set("flights"), "Learned in colour, the rest grey. Point at one to see where it flies.")
  page:Toggle("Dungeon and raid entrances", get("dungeons"), set("dungeons"), "With each one's level range.")
  page:Toggle("Boats and zeppelins", get("transports"), set("transports"))
  page:Toggle("Hide the game's own flight icons", get("hideBlizzFlights"), set("hideBlizzFlights"), "Only if you see two icons on one flight master.")
  page:Section("Quests")
  page:Toggle("Forge quest log", get("questLog"), set("questLog"), "The quest log beside the map looks like the Forge quest tracker: levels, XP and progress at a glance. The page that opens when you click a quest matches. Clicks and right-click menus are the game's own. Off: the game's look.")
  page:Choice("Quest log size", { { 0.5, "50%" }, { 0.65, "65%" }, { 0.8, "80%" }, { 1, "100%" } },
    function() return ns.db.logSize end, function(v) ns.SetLogSize(v) end)
  page:Note("Or drag the bar between the map and the quest log: the smaller the log, the bigger the map (right-click the bar to reset). 100% is the game's own size.")
  page:Toggle("Show tracked quests only", get("questTracked"), set("questTracked"), "The map shows icons and areas only for the quests you've ticked in the quest log. The log still lists them all, and pointing at a quest there still shows its area. Quests you haven't picked up yet stay on the map.")
  page:Toggle("Spread out overlapping quest icons", get("questSpread"), set("questSpread"), "When several quests share a spot, such as a town, their icons slide apart just enough to see and click each one. Zoom in and they return to their own spots. The arrow and the quest's area always use the real place.")
  page:Toggle("Quest areas as fine outlines", get("questAreas"), set("questAreas"), "A fine outline with a faint wash, in the quest's difficulty colour, in place of the game's solid blue area, so the map stays readable underneath.")
  page:Toggle("Modern quest icons", get("questIcons"), set("questIcons"), "A clean dark icon over each of the game's quest markers: three dots while the quest is in progress, a tick when it's ready to hand in, coloured for how hard it is for you.")
  page:Toggle("Difficulty rings on quest icons", get("questRings"), set("questRings"), "Red, orange, yellow, green or grey for your level: the same colours as the quest log.")
  page:Toggle("Forge quest popup", get("questCard"), set("questCard"), "Point at a quest icon for its name, level, how hard it is for you and a progress bar for each objective.")
  page:Toggle("Right-click a quest icon for the arrow", get("questCompass"), set("questCompass"), "The arrow on your screen leads you to the quest. For a quest that's ready, the game puts its icon where you hand it in.")
  page:Choice("Outline colour", { { "colour", "Quest difficulty" }, { "white", "White" } },
    function() return ns.db.questTint or "colour" end, function(v) ns.Set("questTint", v) end)
  page:Choice("Outline thickness", { { 0.04, "Fine" }, { 0.07, "Normal" }, { 0.12, "Bold" } },
    function() return ns.db.questLine end, function(v) ns.Set("questLine", v) end)
  page:Section("Getting there")
  page:Note("Flight planner: on the map, click one flight master and then another for the route, its stops, cost and time. Arrow: right-click a flight master, dungeon or dock and an arrow on your screen points the way. Drag the arrow to move it; right-click it to put it away.")
  page:Choice("Arrow size", { { 0.8, "Small" }, { 1, "Standard" }, { 1.3, "Large" }, { 1.7, "Extra large" } },
    function() return ns.db.arrowSize end, function(v) ns.Set("arrowSize", v) end)
  page:Toggle("My markers", get("markersOn"), set("markersOn"), "Alt + click the map to drop a marker; the arrow points to it. Click a marker to follow it again; right-click it to rename it, give it a colour, share it in chat or remove it.")
  page:Toggle("Ways to the next zone", get("exits"), set("exits"), "On a zone's map, an arrow towards each neighbouring zone, with its name and levels. Click one to open that zone's map; right-click for the compass. Gold is exact: you crossed there or placed it. Pale blue is built in but not confirmed. Faint is a guess. Cross on foot or mount and the arrow turns gold on the exact spot.")
  page:Buttons({ { "Use built-in ways", function() ns.UseBuiltIn() end }, { "Bring my arrows back", function() ns.UseMine() end } })
  page:Note("Use built-in ways puts the zone arrows you placed by hand aside wherever there's a built-in one. Arrows you walked stay.")
  page:Toggle("Arrow to my corpse when I die", get("corpseArrow"), set("corpseArrow"), "While you're a ghost the arrow points to your corpse. It goes back to what it was pointing at once you're alive.")
  page:Note("Search: the Search button on the map finds a zone, dungeon, raid, flight master or one of your markers and jumps to it. /fatlas find scarlet does the same from chat.")
  page:Buttons({ { "Nearest flight master", function() if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end; ns.GuideNearestFlight() end },
    { "Put the arrow away", function() ns.GuideTo(nil) end }, { "Clear flight plan", function() ns.ClearPlan() end }, { "Remove all markers", function() ns.ClearMarkers() end } })
  page:Section("Flight masters you've learned")
  page:Note("The game only says which flight paths you have while you're at a flight master. Open any flight master's map once on each continent and Forge Atlas remembers the rest for this character.")
  page:Buttons({ { "Reset map size and place", function() ns.db.mapPos = nil; ns.SetScale(1); ns.Say("map size reset. Close and reopen the map and the game puts it back in its usual place.") end } })
  page:Buttons({ { "Forget and re-learn", function() ns.ForgetFlights(); ns.Say("flight masters forgotten for this character: talk to a flight master to learn them again.") end } })
  page:Section("Credits")
  page:Note("Zone, flight and dungeon data comes from the OpenMap project (MIT licence). Most built-in zone crossings come from Waypoint Tracker by sanjaygbhat and Mapzeroth by tr0tsky0 (both MIT licence). The numbers of the game's ground pictures come from TerrainWorldMap by Dramacydal (MIT licence). Everything that draws it is Forge Atlas's own.")
  page:Finish()
end
function ns.RefreshOptions() if page and page.Refresh then pcall(page.Refresh, page) end end

panel:SetScript("OnShow", function() build() end)
do
  local lf = CreateFrame("Frame"); lf:RegisterEvent("PLAYER_LOGIN")
  lf:SetScript("OnEvent", function(self) self:UnregisterEvent("PLAYER_LOGIN"); pcall(build) end)
end
category = U.AddSettings and U.AddSettings(panel, "Forge Atlas")
if not category and Settings and Settings.RegisterCanvasLayoutCategory then
  category = Settings.RegisterCanvasLayoutCategory(panel, "Forge Atlas"); Settings.RegisterAddOnCategory(category)
end
function ns.OpenSettings()
  build()
  if Settings and Settings.OpenToCategory and category then Settings.OpenToCategory(category:GetID()) end
end
function ns.ToggleMap()
  if ToggleWorldMap then ToggleWorldMap() elseif WorldMapFrame and ToggleFrame then ToggleFrame(WorldMapFrame) end
end

local WORDS = { books = "books", gather = "gather", markers = "markersOn", glow = "levelGlow", card = "card", fishing = "fishing", reveal = "reveal", tint = "tint", terrain = "terrain", ground = "terrain", coords = "coords", flights = "flights", dungeons = "dungeons", boats = "transports", tracked = "questTracked", spread = "questSpread", areas = "questAreas", rings = "questRings", popup = "questCard", questarrow = "questCompass", corpse = "corpseArrow", exits = "exits", icons = "questIcons", log = "questLog" }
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
  elseif cmd == "status" then
    -- what Forge Atlas can see right now: for reporting a problem
    local z = ns.ZoneReport and ns.ZoneReport()
    ns.Say("version " .. ns.VERSION .. ", level highlights " .. (ns.db.levelGlow and "on" or "off"))
    if not z then
      print("  No continent map looked at yet this session: open Eastern Kingdoms or Kalimdor on the map (zones only glow there), then type /fatlas status again.")
    else
      print("  last continent map " .. tostring(z.map) .. ": your level " .. tostring(z.level) .. ", zones listed " .. tostring(z.zones)
        .. ", suit your level " .. tostring(z.suit) .. ", outlines " .. tostring(z.outlines) .. ", soft glows " .. tostring(z.soft))
      print("  outline sample (file / atlas): " .. tostring(z.sample) .. (z.why and ("; note: " .. z.why) or ""))
    end
    print("  map size " .. tostring(ns.db.scale) .. ", window scale now " .. tostring(WorldMapFrame and WorldMapFrame:GetScale()) .. ", Offhand: " .. ((ns.offhandScale and ns.offhandScale()) and "sizes the map (Forge Atlas hands it your size)" or "not running"))
    if ns.QuestLogReport then print("  quest log: " .. tostring(ns.QuestLogReport().state)) end
    if ns.QuestPageReport then print("  quest page: " .. tostring(ns.QuestPageReport().state)) end
    local g = ns.TerrainReport and ns.TerrainReport()
    if g then print("  real ground: " .. (g.on and "on" or "off") .. ", pictures placed " .. g.shown .. ", loaded " .. g.ready .. (g.ms and (", took " .. string.format("%.1f", g.ms) .. " ms") or "")) end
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
    print("  /fatlas terrain   the real ground in place of the painted map, on or off (a trial, in Riverglades only)")
    print("  /fatlas areas | rings | popup   quest outlines, icon rings and the quest popup on or off        /fatlas edge 7   outline thickness")
    print("  /fatlas find scarlet   jump to a zone, dungeon or flight master        /fatlas mark 45.2 61.8 Name   drop a marker        /fatlas handin   arrow to the nearest finished quest")
    print("  /fatlas tracked   only the quests you're tracking on the map, on or off")
    print("  /fatlas spread   overlapping quest icons slide apart, on or off")
    print("  /fatlas crossings   how many ways between zones are exact, built in or still a guess")
    print("  /fatlas crossings builtin | mine   put your hand-placed arrows aside and use the built-in ones, or bring yours back")
    print("  /fatlas log   the Forge quest log beside the map on or off")
    print("  /fatlas questarrow | corpse   right-click quest arrow and the corpse arrow on or off")
    print("  /fatlas size 120   the map's size, 50 to 200 (per cent)")
    print("  /fatlas nearest   arrow to the nearest flight master        /fatlas arrow   put the arrow away        /fatlas clear   clear the flight plan")
    print("  /fatlas forget   re-learn your flight masters        /fatlas whatsnew        /fatlas version")
  end
end
