-- Forge Atlas - Core
-- The world map (M) in the Forge style. Blizzard's own map is kept exactly as it is - its quest
-- log, its zoom, its icons - and Forge Atlas adds to it:
--   Reveal.lua   every zone drawn in full, whether you've explored it or not
--   Pins.lua     every flight master (learned in colour, the rest grey), dungeon and raid
--                entrances with their levels, boats and zeppelins
--   Card.lua     the zone card: levels, fishing, dungeons, flight masters and boats for the zone
--                you point at, in a corner of the map
--   Plan.lua     the flight planner (click two flight masters) and the arrow that points the way
--   Markers.lua  your own markers (Alt + click the map), which the arrow can lead you to
--   Quests.lua   quest areas as outlines in difficulty colours, rings on quest icons, the quest popup
--   QuestLog.lua the quest log beside the map, drawn like the Forge UI quest tracker
--   QuestPage.lua the page for one quest, in the same look
--   Map.lua      the Forge frame round the map, and the bar along the bottom: your coordinates,
--                the cursor's, the zone's levels and how many flight masters you've learned
-- This file: settings, what's remembered for each character, and the helpers the others share.
local ADDON, ns = ...
ns = ns or {}
ns.ADDON = ADDON or "ForgeAtlas"
local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
ns.VERSION = (getMeta and getMeta(ns.ADDON, "Version")) or "dev"
function ns.Say(t) print("|cffffd36bForge Atlas:|r " .. t) end

local U = ForgeUI
ns.U = U
-- the game can lock some values mid-fight ("secret" values): they must never be compared or used
-- in sums. Every position read from the game goes through this check first.
local issecret = issecretvalue or function() return false end
function ns.IsSecret(v) return v ~= nil and issecret(v) end

---------------------------------------------------------------------------------------
-- Settings (shared by all your characters) and what each character has learned
---------------------------------------------------------------------------------------
local DEFAULTS = {
  skin = true,          -- the Forge frame round the map
  reveal = true,        -- draw the parts of each zone you haven't explored
  tint = false,         -- ...in a cooler tone, so you can still tell where you haven't been
  terrain = false,      -- the real ground in place of the painted map, on zone maps (#15)
  coords = true,        -- the bar along the bottom of the map
  flights = true,       -- flight masters
  dungeons = true,      -- dungeon and raid entrances
  transports = true,    -- boats and zeppelins
  fishing = true,       -- each zone's fishing level in the bar
  levelGlow = true,     -- dungeons outside your level are faded
  markersOn = true,     -- your own markers (Alt + click the map)
  books = true,         -- where to buy the Expert books and take the Artisan quests (First Aid, Cooking, Fishing)
  trainers = true,      -- profession trainers on zone and city maps (#29)
  trainersAll = false,  -- ...for every profession, not just yours
  rares = true,         -- rare monsters on zone maps (#19)
  treasures = true,     -- chests, books and other finds
  gather = true,        -- herbs and ores on the zone card, for the gathering professions you have
  gatherAll = false,    -- ...and for the ones you don't
  gatherRoute = false,  -- gathering routes: the best zones for your skill, and a loop round each (#21)
  gatherEvery = false,  -- ...past everything you can gather, not only what raises your skill
  gatherNote = true,    -- remember where you gather
  card = true,          -- the zone card
  cardCorner = "BOTTOMLEFT",
  cardBeside = true,    -- on the windowed map, dock the card beside the window when there's room
  scale = 1,            -- the windowed map's size (1 = the game's own)
  exits = true,         -- arrows on a zone's borders to the zones next door
  questTracked = false, -- only the quests you're tracking on the map
  questSpread = true,   -- quest icons that overlap slide a little apart
  questAreas = true,    -- quest areas as outlines in the quest's difficulty colour (not blue blobs)
  questIcons = true,    -- our own clean icon over each of the game's quest markers
  questRings = true,    -- a ring in that colour round each quest icon
  questCard = true,     -- the Forge quest popup
  questCompass = true,  -- right-click a quest icon: the arrow points to it
  iconSize = 1,         -- the icons on the map and their names (0.8 small, 1.3 large, 1.6 extra large)
  arrowLook = "dragon",  -- the on-screen arrow: the dragon compass, or "theme" for your theme's colours
  arrowSize = 1,        -- the on-screen arrow's size
  corpseArrow = true,   -- when you die, the arrow points to your corpse
  questLog = true,      -- the quest log beside the map in the quest tracker's look
  logSize = 0.8,        -- the quest log's size beside the map (1 = the game's own); drag the bar between them
  questLine = 0.07,     -- how thick the outline is (1 = the game's own blob edge)
  hideBlizzFlights = false,   -- take the game's own flight icons off the map (ours replace them)
}
ns.SETTING_KEYS = { "skin", "reveal", "tint", "terrain", "coords", "flights", "dungeons", "transports", "fishing", "card", "cardCorner", "cardBeside", "levelGlow", "markersOn", "books", "trainers", "trainersAll", "rares", "treasures", "gather", "gatherAll", "gatherRoute", "gatherEvery", "gatherNote", "gatherKind", "gatherFold", "scale", "hideBlizzFlights", "questTracked", "questSpread", "questAreas", "questRings", "questCard", "questCompass", "corpseArrow", "exits", "questIcons", "questLog", "logSize", "arrowSize", "arrowLook", "iconSize" }

function ns.InitDB()
  ForgeAtlasDB = type(ForgeAtlasDB) == "table" and ForgeAtlasDB or {}
  local db = ForgeAtlasDB
  for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = v end end
  db.chars = type(db.chars) == "table" and db.chars or {}
  ns.db = db
end
-- this character's own record: the flight masters it has learned, and the continents where a
-- flight master's map has been read (so "not learned" can be told apart from "not checked yet")
function ns.InitChar()
  local name, realm = UnitName("player"), GetRealmName and GetRealmName() or ""
  local key = (name or "?") .. "-" .. (realm or "")
  local c = ns.db.chars[key]
  if type(c) ~= "table" then c = {}; ns.db.chars[key] = c end
  c.flights = type(c.flights) == "table" and c.flights or {}
  c.checked = type(c.checked) == "table" and c.checked or {}
  ns.char = c
end

-- a setting changed (settings page, the map's Layers menu or a slash command): everything redraws
function ns.Set(key, value)
  if type(value) == "string" or type(value) == "number" then ns.db[key] = value else ns.db[key] = value and true or false end
  if ns.Apply then ns.Apply(key) end
end

---------------------------------------------------------------------------------------
-- Small helpers
---------------------------------------------------------------------------------------
function ns.Theme() return U.Theme() end
function ns.Gem() local g = U.GlowColour and U.GlowColour() or { 1, 0.8, 0.4 }; return g[1], g[2], g[3] end
-- a texture from one of the game's own named pictures (an "atlas"), or a plain file where this
-- client doesn't have that picture
function ns.Look(tex, atlas, file)
  tex:SetTexCoord(0, 1, 0, 1)
  local has = atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
  if has then tex:SetAtlas(atlas) else tex:SetTexture(file) end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED"); f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event, name)
  if event == "ADDON_LOADED" then
    if name == ns.ADDON then ns.InitDB() end
  elseif event == "PLAYER_LOGIN" then
    if not ns.db then ns.InitDB() end
    ns.InitChar()
    if ns.StartPins then ns.StartPins() end
    if ns.StartRares then ns.StartRares() end
    if ns.StartMap then ns.StartMap() end
    if ns.StartGather then ns.StartGather() end
    if ns.StartMarkers then ns.StartMarkers() end
    if ns.StartQuests then ns.StartQuests() end
    if ns.StartExits then ns.StartExits() end
    if ns.StartQuestLog then ns.StartQuestLog() end
    if ns.StartQuestPage then ns.StartQuestPage() end
  end
end)
