-- Forge Atlas - herbs and ores in each zone, and the skill each needs.
-- An entry is only listed where at least two independent sources agree it's in that zone:
--   the Warcraft Wiki's "Herbs by area" and "List of ore by zone" pages, its WoW: Forever mining page
--   (which ores appear in which zone level bands), a published WoW: Forever herb reference, the original
--   game's well-known lists for the Plaguelands, and Zone Info: Forever's listing. Anything only one of
--   them names is left out, so a list may be short but shouldn't be wrong.
-- Skills are the original game's (the skill at which you can first gather it), checked against Zone Info: Forever's.
local _, ns = ...

ns.HERB_SKILL = { ["Peacebloom"] = 1, ["Silverleaf"] = 1, ["Earthroot"] = 15, ["Mageroyal"] = 50, ["Briarthorn"] = 70, ["Stranglekelp"] = 85, ["Bruiseweed"] = 100, ["Wild Steelbloom"] = 115, ["Grave Moss"] = 120, ["Kingsblood"] = 125, ["Liferoot"] = 150, ["Fadeleaf"] = 160, ["Goldthorn"] = 170, ["Khadgar's Whisker"] = 185, ["Wintersbite"] = 195, ["Firebloom"] = 205, ["Purple Lotus"] = 210, ["Arthas' Tears"] = 220, ["Sungrass"] = 230, ["Blindweed"] = 235, ["Ghost Mushroom"] = 245, ["Gromsblood"] = 250, ["Golden Sansam"] = 260, ["Dreamfoil"] = 270, ["Mountain Silversage"] = 280, ["Plaguebloom"] = 285, ["Icecap"] = 290, ["Black Lotus"] = 300 }
ns.ORE_SKILL = { ["Copper"] = 1, ["Tin"] = 65, ["Silver"] = 75, ["Iron"] = 125, ["Gold"] = 155, ["Mithril"] = 175, ["Truesilver"] = 230, ["Dark Iron"] = 230, ["Thorium"] = 245 }

-- [zone map id] = { names, lowest skill first }
ns.HERBS = {
	[1411] = { "Peacebloom", "Silverleaf", "Earthroot", "Mageroyal" },   -- Durotar
	[1412] = { "Peacebloom", "Silverleaf", "Earthroot" },   -- Mulgore
	[1413] = { "Peacebloom", "Silverleaf", "Earthroot", "Mageroyal", "Briarthorn", "Stranglekelp", "Bruiseweed", "Wild Steelbloom", "Kingsblood" },   -- The Barrens
	[1416] = { "Bruiseweed", "Wild Steelbloom", "Kingsblood", "Liferoot", "Fadeleaf", "Goldthorn", "Khadgar's Whisker" },   -- Alterac Mountains
	[1417] = { "Bruiseweed", "Wild Steelbloom", "Kingsblood", "Liferoot", "Fadeleaf", "Goldthorn", "Khadgar's Whisker" },   -- Arathi Highlands
	[1418] = { "Wild Steelbloom", "Kingsblood", "Fadeleaf", "Goldthorn", "Khadgar's Whisker", "Firebloom" },   -- Badlands
	[1419] = { "Firebloom", "Sungrass", "Gromsblood" },   -- Blasted Lands
	[1420] = { "Peacebloom", "Silverleaf", "Earthroot" },   -- Tirisfal Glades
	[1421] = { "Peacebloom", "Silverleaf", "Earthroot", "Mageroyal", "Briarthorn", "Stranglekelp", "Bruiseweed" },   -- Silverpine Forest
	[1422] = { "Arthas' Tears", "Sungrass", "Dreamfoil", "Mountain Silversage", "Plaguebloom" },   -- Western Plaguelands
	[1423] = { "Arthas' Tears", "Sungrass", "Golden Sansam", "Dreamfoil", "Mountain Silversage", "Plaguebloom", "Black Lotus" },   -- Eastern Plaguelands
	[1424] = { "Mageroyal", "Briarthorn", "Stranglekelp", "Bruiseweed", "Wild Steelbloom", "Kingsblood", "Liferoot" },   -- Hillsbrad Foothills
	[1425] = { "Fadeleaf", "Goldthorn", "Khadgar's Whisker", "Purple Lotus", "Sungrass", "Ghost Mushroom", "Golden Sansam" },   -- The Hinterlands
	[1426] = { "Peacebloom", "Silverleaf", "Earthroot" },   -- Dun Morogh
	[1427] = { "Firebloom" },   -- Searing Gorge
	[1428] = { "Golden Sansam", "Dreamfoil", "Mountain Silversage", "Black Lotus" },   -- Burning Steppes
	[1429] = { "Peacebloom", "Silverleaf", "Earthroot" },   -- Elwynn Forest
	[1431] = { "Mageroyal", "Briarthorn", "Bruiseweed", "Wild Steelbloom", "Grave Moss", "Kingsblood" },   -- Duskwood
	[1432] = { "Peacebloom", "Silverleaf", "Earthroot", "Mageroyal", "Briarthorn", "Bruiseweed" },   -- Loch Modan
	[1433] = { "Earthroot", "Mageroyal", "Briarthorn", "Bruiseweed" },   -- Redridge Mountains
	[1434] = { "Stranglekelp", "Wild Steelbloom", "Kingsblood", "Liferoot", "Fadeleaf", "Goldthorn", "Khadgar's Whisker", "Purple Lotus" },   -- Stranglethorn Vale
	[1435] = { "Stranglekelp", "Kingsblood", "Liferoot", "Fadeleaf", "Goldthorn", "Khadgar's Whisker", "Blindweed" },   -- Swamp of Sorrows
	[1436] = { "Peacebloom", "Silverleaf", "Earthroot", "Mageroyal", "Briarthorn", "Stranglekelp", "Bruiseweed" },   -- Westfall
	[1437] = { "Mageroyal", "Briarthorn", "Stranglekelp", "Bruiseweed", "Wild Steelbloom", "Grave Moss", "Kingsblood", "Liferoot" },   -- Wetlands
	[1438] = { "Peacebloom", "Silverleaf", "Earthroot", "Mageroyal" },   -- Teldrassil
	[1439] = { "Peacebloom", "Silverleaf", "Earthroot", "Mageroyal", "Briarthorn", "Stranglekelp", "Bruiseweed" },   -- Darkshore
	[1440] = { "Mageroyal", "Briarthorn", "Stranglekelp", "Bruiseweed", "Wild Steelbloom", "Kingsblood", "Liferoot", "Purple Lotus" },   -- Ashenvale
	[1441] = { "Bruiseweed", "Wild Steelbloom", "Kingsblood" },   -- Thousand Needles
	[1442] = { "Mageroyal", "Briarthorn", "Bruiseweed", "Wild Steelbloom", "Kingsblood" },   -- Stonetalon Mountains
	[1443] = { "Stranglekelp", "Bruiseweed", "Wild Steelbloom", "Grave Moss", "Kingsblood", "Liferoot", "Gromsblood" },   -- Desolace
	[1444] = { "Liferoot", "Fadeleaf", "Goldthorn", "Khadgar's Whisker", "Purple Lotus", "Sungrass", "Golden Sansam" },   -- Feralas
	[1445] = { "Stranglekelp", "Kingsblood", "Liferoot", "Fadeleaf", "Goldthorn", "Khadgar's Whisker" },   -- Dustwallow Marsh
	[1446] = { "Firebloom", "Purple Lotus" },   -- Tanaris
	[1447] = { "Stranglekelp", "Khadgar's Whisker", "Purple Lotus", "Sungrass", "Golden Sansam", "Dreamfoil", "Mountain Silversage" },   -- Azshara
	[1448] = { "Arthas' Tears", "Sungrass", "Gromsblood", "Golden Sansam", "Dreamfoil", "Mountain Silversage", "Plaguebloom" },   -- Felwood
	[1449] = { "Sungrass", "Blindweed", "Golden Sansam", "Dreamfoil", "Mountain Silversage" },   -- Un'Goro Crater
	[1451] = { "Sungrass", "Golden Sansam", "Dreamfoil", "Mountain Silversage", "Black Lotus" },   -- Silithus
	[1452] = { "Mountain Silversage", "Icecap", "Black Lotus" },   -- Winterspring
	[2482] = { "Mountain Silversage" },   -- Hyjal
	[2521] = { "Peacebloom", "Silverleaf" },   -- Zephras Isle
	[2548] = { "Kingsblood", "Liferoot" },   -- Riverglades
	[2652] = { "Khadgar's Whisker" },   -- Shen'dralas
}
ns.ORES = {
	[1411] = { "Copper", "Tin" },   -- Durotar
	[1412] = { "Copper", "Tin" },   -- Mulgore
	[1413] = { "Copper", "Tin", "Silver", "Iron" },   -- The Barrens
	[1416] = { "Copper", "Tin", "Silver", "Iron", "Gold", "Mithril", "Truesilver" },   -- Alterac Mountains
	[1417] = { "Tin", "Silver", "Iron", "Gold", "Mithril", "Truesilver" },   -- Arathi Highlands
	[1418] = { "Silver", "Iron", "Gold", "Mithril", "Truesilver" },   -- Badlands
	[1419] = { "Iron", "Gold", "Mithril", "Truesilver", "Thorium" },   -- Blasted Lands
	[1420] = { "Copper", "Tin" },   -- Tirisfal Glades
	[1421] = { "Copper", "Tin", "Silver" },   -- Silverpine Forest
	[1422] = { "Gold", "Mithril", "Truesilver", "Thorium" },   -- Western Plaguelands
	[1423] = { "Mithril", "Truesilver", "Thorium" },   -- Eastern Plaguelands
	[1424] = { "Copper", "Tin", "Silver", "Iron", "Gold", "Mithril", "Truesilver" },   -- Hillsbrad Foothills
	[1425] = { "Iron", "Gold", "Mithril", "Truesilver", "Thorium" },   -- The Hinterlands
	[1426] = { "Copper" },   -- Dun Morogh
	[1427] = { "Silver", "Iron", "Gold", "Mithril", "Truesilver", "Dark Iron", "Thorium" },   -- Searing Gorge
	[1428] = { "Iron", "Gold", "Mithril", "Truesilver", "Dark Iron", "Thorium" },   -- Burning Steppes
	[1429] = { "Copper" },   -- Elwynn Forest
	[1430] = { "Mithril", "Truesilver", "Thorium" },   -- Deadwind Pass
	[1431] = { "Copper", "Tin", "Silver", "Iron", "Gold" },   -- Duskwood
	[1432] = { "Copper", "Tin", "Silver" },   -- Loch Modan
	[1433] = { "Copper", "Tin", "Silver" },   -- Redridge Mountains
	[1434] = { "Tin", "Silver", "Iron", "Gold", "Mithril", "Truesilver" },   -- Stranglethorn Vale
	[1435] = { "Silver", "Iron", "Gold", "Mithril", "Truesilver" },   -- Swamp of Sorrows
	[1436] = { "Copper", "Tin", "Silver" },   -- Westfall
	[1437] = { "Copper", "Tin", "Silver", "Iron", "Gold" },   -- Wetlands
	[1438] = { "Copper" },   -- Teldrassil
	[1439] = { "Copper", "Tin", "Silver" },   -- Darkshore
	[1440] = { "Copper", "Tin", "Silver", "Iron" },   -- Ashenvale
	[1441] = { "Copper", "Tin", "Silver", "Iron", "Mithril" },   -- Thousand Needles
	[1442] = { "Copper", "Tin", "Silver", "Iron" },   -- Stonetalon Mountains
	[1443] = { "Copper", "Tin", "Silver", "Iron", "Mithril", "Truesilver" },   -- Desolace
	[1444] = { "Iron", "Mithril", "Truesilver" },   -- Feralas
	[1445] = { "Tin", "Silver", "Iron", "Mithril", "Truesilver" },   -- Dustwallow Marsh
	[1446] = { "Silver", "Iron", "Mithril", "Truesilver", "Thorium" },   -- Tanaris
	[1447] = { "Mithril", "Truesilver", "Thorium" },   -- Azshara
	[1448] = { "Mithril", "Truesilver", "Thorium" },   -- Felwood
	[1449] = { "Mithril", "Truesilver", "Thorium" },   -- Un'Goro Crater
	[1451] = { "Mithril", "Truesilver", "Thorium" },   -- Silithus
	[1452] = { "Mithril", "Truesilver", "Thorium" },   -- Winterspring
	[2521] = { "Copper" },   -- Zephras Isle
	[2548] = { "Tin", "Silver", "Iron", "Mithril", "Truesilver" },   -- Riverglades
}
