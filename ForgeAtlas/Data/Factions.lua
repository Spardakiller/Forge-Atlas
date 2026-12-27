-- Forge Atlas - whose territory each zone is: [zone map id] = "Alliance" | "Horde" | "Contested" | "Sanctuary".
-- The original game's own zone list, checked against Zone Info: Forever's for every zone here.
local _, ns = ...

ns.FACTIONS = {
	-- Eastern Kingdoms
	[1416] = "Contested", [1417] = "Contested", [1418] = "Contested", [1419] = "Contested", [1420] = "Horde",
	[1421] = "Horde", [1422] = "Contested", [1423] = "Contested", [1424] = "Contested", [1425] = "Contested",
	[1426] = "Alliance", [1427] = "Contested", [1428] = "Contested", [1429] = "Alliance", [1430] = "Contested",
	[1431] = "Contested", [1432] = "Alliance", [1433] = "Contested", [1434] = "Contested", [1435] = "Contested",
	[1436] = "Alliance", [1437] = "Contested",
	-- Kalimdor
	[1411] = "Horde", [1412] = "Horde", [1413] = "Horde", [1438] = "Alliance", [1439] = "Alliance",
	[1440] = "Contested", [1441] = "Contested", [1442] = "Contested", [1443] = "Contested", [1444] = "Contested",
	[1445] = "Contested", [1446] = "Contested", [1447] = "Contested", [1448] = "Contested", [1449] = "Contested",
	[1450] = "Sanctuary", [1451] = "Contested", [1452] = "Contested",
	-- cities
	[1453] = "Alliance", [1454] = "Horde", [1455] = "Alliance", [1456] = "Horde", [1457] = "Alliance", [1458] = "Horde",
	-- WoW: Forever's own
	[2482] = "Contested", [2521] = "Contested", [2548] = "Contested", [2652] = "Contested",
}
