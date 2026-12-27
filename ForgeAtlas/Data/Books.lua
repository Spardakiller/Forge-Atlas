-- Forge Atlas - the books and quests that raise a secondary profession's cap.
-- First Aid, Cooking and Fishing aren't trained past 150 at a trainer: Expert comes from a book you
-- buy, and Artisan from a quest. These are all six, with who to see and where.
--   { what, who, place, zone map id, x, y (on that zone's map, 0-100), side ("Alliance", "Horde" or nil for both),
--     skill line, skill needed, level needed, kind ("book" or "quest"), note }
-- Places and coordinates are as published for WoW: Forever (the Warcraft Wiki's Forever first aid page,
-- Icy Veins, Method and Warcraft Tavern's Forever guides) and for the original game (Blizzard Watch's
-- secondary profession guide), each checked against at least one other of those.
local _, ns = ...

local FIRST_AID, COOKING, FISHING = 129, 185, 356
ns.SKILL_NAMES = { [FIRST_AID] = "First Aid", [COOKING] = "Cooking", [FISHING] = "Fishing" }

ns.BOOKS = {
	{ "Expert First Aid - Under Wraps", "Deneb Walker", "Stromgarde Keep", 1417, 27.0, 58.8, "Alliance", FIRST_AID, 125, nil, "book",
		"Raises First Aid to 225. He also sells the Heavy Silk and Mageweave bandage manuals: buy all three." },
	{ "Expert First Aid - Under Wraps", "Balai Lok'Wein", "Brackenwall Village", 1445, 36.4, 30.4, "Horde", FIRST_AID, 125, nil, "book",
		"Raises First Aid to 225. She also sells the Heavy Silk and Mageweave bandage manuals: buy all three." },
	{ "Triage (Artisan First Aid)", "Doctor Gustaf VanHowzen", "Theramore Isle", 1445, 67, 48, "Alliance", FIRST_AID, 225, 35, "quest",
		"A quest: save the patients and First Aid goes to 300." },
	{ "Triage (Artisan First Aid)", "Doctor Gregory Victor", "Hammerfall", 1417, 73, 36, "Horde", FIRST_AID, 225, 35, "quest",
		"A quest: save the patients and First Aid goes to 300." },
	{ "Expert Cookbook", "Shandrina", "Mystral Lake", 1440, 49, 67, "Alliance", COOKING, 125, 20, "book", "Raises Cooking to 225." },
	{ "Expert Cookbook", "Wulan", "Shadowprey Village", 1443, 26, 69, "Horde", COOKING, 125, 20, "book", "Raises Cooking to 225." },
	{ "Clamlette Surprise (Artisan Cooking)", "Dirge Quikcleave", "Gadgetzan", 1446, 52.2, 27.6, nil, COOKING, 225, 35, "quest",
		"A quest: bring 12 Giant Eggs, 10 Zesty Clam Meat and 20 Alterac Swiss and Cooking goes to 300." },
	{ "Expert Fishing - The Bass and You", "Old Man Heming", "Booty Bay", 1434, 27.4, 77.0, nil, FISHING, 125, 20, "book", "Raises Fishing to 225." },
	{ "Nat Pagle, Angler Extreme (Artisan Fishing)", "Nat Pagle", "an island off Theramore", 1445, 58, 60, nil, FISHING, 225, 35, "quest",
		"A quest: catch his four rare fish and Fishing goes to 300." },
}
