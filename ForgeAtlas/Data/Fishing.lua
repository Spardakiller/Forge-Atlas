-- Forge Atlas - each zone's fishing level: [zone map id] = the zone's base fishing skill.
-- The game's files don't hold it (the server rolls each catch), so these are the original game's
-- server values as the cMaNGOS project keeps them (classic-db, skill_fishing_base_level).
--   You need the base skill to fish at all; a cast then lands with (your skill - base + 5)% chance,
--   so from base + 95 no fish gets away. That is the range shown: "130-225".
-- From OpenMap (MIT, see Licenses/OpenMap-LICENSE.txt). Checked against Zone Info: Forever, an addon
-- made for WoW: Forever, which lists the same figure for every zone here, and the same harder
-- waters inside three zones (FISHING_AREAS). WoW: Forever's own zones have no known figure, so
-- they have no entry rather than a guess.
local _, ns = ...

ns.FISHING = {
	-- Eastern Kingdoms
	[1416] = 130,   -- Alterac Mountains
	[1417] = 130,   -- Arathi Highlands
	[1420] = -70,   -- Tirisfal Glades
	[1421] = -20,   -- Silverpine Forest
	[1422] = 205,   -- Western Plaguelands
	[1423] = 330,   -- Eastern Plaguelands
	[1424] = 55,    -- Hillsbrad Foothills
	[1425] = 205,   -- The Hinterlands
	[1426] = -70,   -- Dun Morogh
	[1428] = 330,   -- Burning Steppes
	[1429] = -70,   -- Elwynn Forest
	[1430] = 330,   -- Deadwind Pass
	[1431] = 55,    -- Duskwood
	[1432] = -20,   -- Loch Modan
	[1433] = 55,    -- Redridge Mountains
	[1434] = 130,   -- Stranglethorn Vale
	[1435] = 130,   -- Swamp of Sorrows
	[1436] = -20,   -- Westfall
	[1437] = 55,    -- Wetlands
	-- Kalimdor
	[1411] = -70,   -- Durotar
	[1412] = -70,   -- Mulgore
	[1413] = -20,   -- The Barrens
	[1438] = -70,   -- Teldrassil
	[1439] = -20,   -- Darkshore
	[1440] = 55,    -- Ashenvale
	[1441] = 130,   -- Thousand Needles
	[1442] = 55,    -- Stonetalon Mountains
	[1443] = 130,   -- Desolace
	[1444] = 205,   -- Feralas
	[1445] = 130,   -- Dustwallow Marsh
	[1446] = 205,   -- Tanaris
	[1447] = 205,   -- Azshara
	[1448] = 205,   -- Felwood
	[1449] = 205,   -- Un'Goro Crater
	[1450] = 205,   -- Moonglade
	[1451] = 330,   -- Silithus
	[1452] = 330,   -- Winterspring
	-- cities
	[1453] = -20,   -- Stormwind City
	[1454] = -20,   -- Orgrimmar
	[1455] = -20,   -- Ironforge
	[1456] = -20,   -- Thunder Bluff
	[1457] = -20,   -- Darnassus
	[1458] = -20,   -- Undercity
}

-- harder waters inside a zone: [zone map id] = { { base skill, { area ids } }, ... }
-- (the areas' names come from the game itself)
ns.FISHING_AREAS = {
	[1434] = { { 205, { 297 } } },                 -- Stranglethorn Vale
	[1447] = { { 330, { 1227, 1222, 3140 } } },    -- Azshara
	[1444] = { { 330, { 1112 } } },                -- Feralas
}
