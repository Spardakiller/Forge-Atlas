-- Forge Atlas - release notes, features and commands for the shared What's New window
-- (the window itself lives in Forge Library). Edit only the three tables below for a new release.
local ADDON, ns = ...

local CHANGES = {
  { version = "1.26.0", items = {
    { tag = "NEW", title = "Herb and ore spots built in", text = "Gathering routes now know where herbs and ore veins grow in every zone, so loops work from the start with no other addon. What you gather yourself still counts. Data from ForeverDB.net (https://foreverdb.net): some spots are from the original game and may have moved." },
  } },
  { version = "1.25.1", items = {
    { tag = "IMPROVED", title = "A zone that's no use to you says why", text = "Gathering routes used to say no spots were known in a zone whose herbs or ores are still too hard for you. It now names the first one you'll be able to gather there and the skill it needs, with a button to your best zone's loop." },
  } },
  { version = "1.25.0", items = {
    { tag = "NEW", title = "Gathering routes", text = "Turn on Gathering under Layers and the map shows the best zones for your Herbalism or Mining, for your level and side. Open one for a loop round its spots, press Start the loop, and the arrow leads you from stop to stop." },
    { tag = "NEW", title = "It follows your skill", text = "The loop stops only for what still raises your skill. As you gain points, herbs and ores that no longer help drop off and new ones join in. It tells you what unlocks next, when a better zone opens, and when you're at your cap, with the arrow to a trainer. Gathering to sell? Press Every herb." },
    { tag = "NEW", title = "Learns your spots", text = "Every herb and vein you gather is remembered for all your characters. If you happen to use the GatherMate2 addon, its spots count too." },
    { tag = "FIXED", title = "Layers tiles light up at once", text = "Clicking a tile or switch in the Layers panel now shows its new state straight away." },
  } },
  { version = "1.24.1", items = {
    { tag = "IMPROVED", title = "In the setup guide", text = "The setup guide now offers the dragon compass arrow and profession trainers on the map." },
  } },
  { version = "1.24.0", items = {
    { tag = "NEW", title = "The dragon compass", text = "The arrow that leads you to a quest, flight master or rare has a new look: a gold arrow over a compass guarded by a dragon. The letters turn with you, so N is always north, and a sign shows if it's a rare or a flight master. Prefer the old one? Pick Your theme's colours under Arrow look, on the Getting there page of the settings." },
  } },
  { version = "1.23.0", items = {
    { tag = "NEW", title = "Dungeons open in Forge Journal", text = "With the new Forge Journal addon, click a dungeon on the map for its bosses, loot, quests and the gear you need from it. Its Show the way button opens this map and points the arrow at the entrance." },
  } },
  { version = "1.22.1", items = {
    { tag = "FIXED", title = "Room for other addons' markers", text = "Markers from other addons, such as a levelling guide's steps, are no longer hidden under quest icons or Forge icons. Ours move aside for them." },
    { tag = "FIXED", title = "Names that ran together", text = "Place names no longer run into the names of rares or lie over quest icons, and names at the bottom of the map aren't cut off by the bar." },
  } },
  { version = "1.22.0", items = {
    { tag = "NEW", title = "Bigger or smaller map icons", text = "Pick Small, Standard, Large or Extra large for the icons Forge puts on the map and the names under them. It's in the settings under World map, or type /fatlas icons large. Small shrinks the icons only, so names stay easy to read." },
    { tag = "IMPROVED", title = "Names you can read", text = "Names on the map no longer run into each other. One with no room under its icon goes above or beside it, or waits until you zoom in." },
  } },
  { version = "1.21.0", items = {
    { tag = "NEW", title = "Knows who teaches your next rank", text = "With Forge UI, its Professions window can send the arrow to the nearest trainer who takes your profession up a rank, or to the person with the book or quest for First Aid, Cooking and Fishing." },
  } },
  { version = "1.20.0", items = {
    { tag = "NEW", title = "Profession trainers on the map", text = "City and zone maps show who can teach your professions. Point at an icon for names and titles; click it and the arrow leads you there. Click the arrow to target the trainer. No profession yet? You see them all. For every profession at any time, right-click the Professions tile under Layers." },
    { tag = "NEW", title = "Search for a trainer", text = "Type \"tailoring trainer\" in the map's search, or a trainer's name. The nearest come first. Who stands where comes from AllTheThings, with thanks." },
  } },
  { version = "1.19.1", items = {
    { tag = "IMPROVED", title = "The arrow is the right size", text = "The on-screen arrow now starts at a size that suits your screen, instead of growing with the game's UI Scale. If you'd picked another size, it stays as it was." },
  } },
  { version = "1.19.0", items = {
    { tag = "NEW", title = "Settings in one place", text = "Forge Atlas's settings are in the new Forge settings window with every other Forge app: right-click the Forge button on the minimap, or type /fatlas settings. Three short pages: World map, Quests on the map and Getting there." },
  } },
  { version = "1.18.0", items = {
    { tag = "NEW", title = "Click the arrow to target a rare", text = "When the on-screen arrow leads to a rare monster, click it to target that rare. It stays up when you reach the spot, and tells you if the rare isn't in sight. The game doesn't allow this during a fight." },
  } },
  { version = "1.17.0", items = {
    { tag = "NEW", title = "Rare monsters on the map", text = "Every zone's rares, each with a silver skull. Point at one for what it can drop and dots on every spot it's known at. Click it and the arrow leads to the spot nearest you. A rare's level shows once you've targeted it." },
    { tag = "NEW", title = "Treasures too", text = "A gold chest marks chests, books and other finds with a known spot. Both have a tile in the Layers panel, and Search finds them by name. The spots come from AllTheThings, with thanks." },
  } },
  { version = "1.16.1", items = {
    { tag = "IMPROVED", title = "No more zone glow", text = "The glow on zones that suit your level never showed up properly, so it's gone. Dungeons outside your level are still faded; there's a switch for that in the settings." },
  } },
  { version = "1.16.0", items = {
    { tag = "NEW", title = "The Layers panel", text = "Click Layers on the map for a clean new panel. Tiles light up for each kind of icon, and switches cover the rest. It stays open while you try things, and the map changes behind it. Click anywhere else to close it." },
    { tag = "NEW", title = "Real ground in every zone", text = "See every zone as it really looks: the sharp ground pictures the minimap uses, in place of the painted map. It's off until you turn it on under Layers. Cities and continents keep the painted map." },
  } },
  { version = "1.15.0", items = {
    { tag = "NEW", title = "Trial: the real ground in Riverglades", text = "See Riverglades as it really looks: sharp pictures of the ground, the same ones the minimap uses, in place of the painted map. It's off until you turn it on. Click Layers on the map, then Real ground. Every other zone stays as it is for now." },
  } },
  { version = "1.14.0", items = {
    { tag = "NEW", title = "Quest icons spread apart", text = "Several quests in one town? Their icons now slide apart just enough to see and click each one. Zoom in and they return to their own spots. The arrow and the quest's area still use the real place. Switch it off in Layers, under Quests." },
  } },
  { version = "1.13.0", items = {
    { tag = "IMPROVED", title = "The quest page matches the log", text = "Click a quest and its page now has the Forge look too: light text on dark, the quest's level and type at the top, a bar behind each goal for how far you are, and tidy rewards. The buttons, tooltips and scrolling work as before." },
  } },
  { version = "1.12.1", items = {
    { tag = "NEW", title = "Use built-in ways", text = "Placed some zone arrows by hand before the built-in ones came along? Use built-in ways, in the settings under Getting there, puts yours aside and shows the built-in ones. You can bring yours back at any time." },
  } },
  { version = "1.12.0", items = {
    { tag = "NEW", title = "Built-in ways between zones", text = "Most roads between zones are now on the map from the start. Gold arrows are exact, pale blue ones are built in but not confirmed, and faint ones are a guess. Cross on foot or mount and the arrow turns gold on the exact spot. Or right-click a pale blue one and choose This spot is right." },
    { tag = "NEW", title = "See what's still a guess", text = "Type /fatlas crossings for a count, and a list of the borders with no known crossing yet." },
  } },
  { version = "1.11.0", items = {
    { tag = "NEW", title = "Tracked quests only", text = "A busy map? Show only the quests you've ticked in the quest log. Click Layers on the map, then Quests on the map. It's off until you turn it on, and the log still lists every quest." },
  } },
  { version = "1.10.0", items = {
    { tag = "IMPROVED", title = "A smaller arrow that matches", text = "The arrow that leads you to a flight master, quest or your corpse is much smaller, with the name and distance on a Forge plate beside it. Pick its size in the settings under Getting there. It stays where you put it." },
  } },
  { version = "1.9.0", items = {
    { tag = "NEW", title = "Slide the bar between map and quests", text = "Drag the bar to share the room: a smaller quest log makes a bigger map. Right-click it to reset. There's a size setting too, and your choice is remembered." },
    { tag = "IMPROVED", title = "Smaller quest log", text = "The quest log beside the map starts at 80% of the game's size, so it takes less room and shows more quests at once." },
    { tag = "FIXED", title = "Gaps in the quest log", text = "Long quest instructions were cut short with a big empty space below. They now show in full, and the gaps are gone." },
  } },
  { version = "1.8.0", items = {
    { tag = "NEW", title = "Forge quest log", text = "The quest log beside the map now matches the Forge quest tracker: each quest's level, type, XP and progress at a glance, with finished quests in green. Clicking, tracking, searching and the right-click menu work as before. Switch it off under Layers on the map." },
  } },
  { version = "1.7.2", items = {
    { tag = "FIXED", title = "Full screen fits its frame", text = "The full-screen map was as tall as the screen, so the top and bottom of its frame were cut off. It's now a touch smaller, so the whole frame shows." },
    { tag = "NEW", title = "Move the map", text = "Drag the windowed map by its title to put it where you like. It stays there. (With Offhand installed, Offhand still moves the map.)" },
  } },
  { version = "1.7.1", items = {
    { tag = "FIXED", title = "Map opening off the screen", text = "If you'd placed the map on a second screen, opening it with only one screen put it out of sight, with just the zone card showing. It now comes back onto the screen you have, and keeps your old spot for when the second screen is back." },
  } },
  { version = "1.7.0", items = {
    { tag = "NEW", title = "Modern quest icons", text = "The game's quest markers get a clean dark icon of ours: three dots while a quest is in progress, a tick when it's ready to hand in, in the quest's difficulty colour, with the progress ring round the edge." },
  } },
  { version = "1.6.5", items = {
    { tag = "FIXED", title = "Full screen after resizing", text = "With Offhand installed, an enlarged windowed map went into full screen far too big, with the map cropped. Full screen now always opens at its proper size and the windowed size comes back afterwards." },
    { tag = "FIXED", title = "A bigger map, not bigger icons", text = "When the windowed map is made larger, the icons, their names, the bar and the cards now stay their usual size, so a bigger map gives you more room to see." },
  } },
  { version = "1.6.4", items = {
    { tag = "FIXED", title = "Map opening huge in combat", text = "With Offhand installed, the map could open across both screens in combat. Offhand is back in charge of sizing the map; the resize grip now hands your size to Offhand, which remembers it." },
  } },
  { version = "1.6.3", items = {
    { tag = "FIXED", title = "Moving a zone arrow near the border", text = "Clicking close to the border while moving an arrow opened the zone next door. The map now waits for your click, with a line across the top saying what to do." },
  } },
  { version = "1.6.2", items = {
    { tag = "NEW", title = "Put a zone arrow on the road", text = "Right-click a zone arrow and choose Move this arrow, then click the map where the road crosses. You can add a second way to the same zone, follow a placed arrow with the compass, or forget it." },
  } },
  { version = "1.6.1", items = {
    { tag = "IMPROVED", title = "Zone arrows that learn", text = "A faint arrow is a rough guess at where two zones meet. Walk or ride across a border once and the arrow turns bright and moves to the exact spot, for all your characters. Right-click a bright one and the compass leads you there." },
  } },
  { version = "1.6.0", items = {
    { tag = "NEW", title = "Ways to the next zone", text = "On a zone's map, an arrow sits on each border shared with a neighbouring zone, pointing out towards it, with the neighbour's name and level range. Click one to open that zone's map." },
  } },
  { version = "1.5.6", items = {
    { tag = "FIXED", title = "The map forgetting its size", text = "With the Offhand addon installed, the windowed map went back to Offhand's size each time it opened. Forge Atlas now tells Offhand it looks after the map's size." },
  } },
  { version = "1.5.5", items = {
    { tag = "FIXED", title = "Right-click a quest icon", text = "Right-clicking a quest icon now sets the arrow and keeps you on the same map. Before, the map stepped out to the bigger map and no arrow was set." },
  } },
  { version = "1.5.4", items = {
    { tag = "IMPROVED", title = "Quest areas in difficulty colours", text = "The outline and wash over a quest's area take the quest's colour for your level: red, yellow-orange, green or grey. White is a choice in settings." },
  } },
  { version = "1.5.3", items = {
    { tag = "FIXED", title = "The bar on a small map", text = "The text in the middle of the bar no longer runs over your coordinates when the windowed map is narrow: it is cut short there. The Layers menu is grouped into The map, Icons and Quests." },
    { tag = "FIXED", title = "Quest outlines", text = "The outline round a quest's area is now a fine white line with a faint wash inside; the ring round the icon and the popup carry the difficulty colour. It was far too thick, and bright green." },
  } },
  { version = "1.5.0", items = {
    { tag = "NEW", title = "Quest progress rings", text = "The ring round each quest icon fills as you go: 7 of 10 is about three-quarters of the way round. A quest that's ready to hand in gets a full green ring." },
    { tag = "NEW", title = "Arrow to a quest", text = "Right-click a quest icon and the arrow leads you there. For a finished quest that's where you hand it in. The Layers menu and /fatlas handin point it at the nearest finished quest on the open map." },
    { tag = "NEW", title = "Search", text = "The Search button on the map finds a zone, dungeon, raid, flight master or one of your markers and jumps to it; for a place, the arrow points to it too. /fatlas find does the same." },
    { tag = "NEW", title = "Better markers", text = "Right-click a marker to rename it, give it a colour, put it in the chat box to share, or remove it. /fatlas mark 45.2 61.8 Name drops one at coordinates somebody gave you." },
    { tag = "NEW", title = "Arrow to your corpse", text = "When you die and release, the arrow points to your corpse, then goes back to whatever it was pointing at before." },
  } },
  { version = "1.4.0", items = {
    { tag = "NEW", title = "Quest areas you can see through", text = "The solid blue area over a quest is now a thin outline with a faint wash inside, so roads, lakes and place names stay readable." },
    { tag = "NEW", title = "Difficulty colours", text = "The outline, and a ring round each quest icon, take the quest's colour for your level: red, orange, yellow, green or grey, as in the quest log." },
    { tag = "NEW", title = "Forge quest popup", text = "Point at a quest icon for its name, level, how hard it is for you, and a progress bar for each objective. Each part has its own switch in settings." },
  } },
  { version = "1.3.0", items = {
    { tag = "NEW", title = "Flight planner", text = "Click one flight master, then another. The route is drawn along the real flight lines, and the bar shows its stops, cost and time: exact where Forge UI has timed the flight, \"about\" where it hasn't yet." },
    { tag = "NEW", title = "The arrow", text = "Right-click a flight master, dungeon or dock and an arrow on your screen points the way, with the distance. The Nearest flight button on the map points it at the closest flight master you've learned. Drag it to move it; right-click to put it away." },
    { tag = "NEW", title = "Profession books and quests", text = "Where to buy the Expert First Aid, Cooking and Fishing books and where to take the Artisan quests, on the map and the zone card, with whether your skill is ready for each." },
    { tag = "NEW", title = "Herbs and ores", text = "The zone card lists the herbs and ores in each zone with the skill each needs, for the gathering professions your character has. Red means your skill is too low." },
    { tag = "FIXED", title = "Resizing the map", text = "Dragging the corner now stretches the window from its top-left corner, and it stays where you left it." },
    { tag = "NEW", title = "Your own markers", text = "Alt + click anywhere on the map to drop a marker. The arrow points to it straight away. Click a marker to follow it again; right-click to remove it." },
    { tag = "NEW", title = "Highlights for your level", text = "Zones that suit your level glow on continent maps, and dungeons outside your level are faded." },
    { tag = "IMPROVED", title = "A themed top strip", text = "The zone buttons and window buttons along the top of the map take your theme's metal colour in place of Blizzard's red." },
    { tag = "IMPROVED", title = "Icons that react", text = "Icons grow a little as you point at them." },
  } },
  { version = "1.2.0", items = {
    { tag = "NEW", title = "Zone card", text = "Point at a zone on a continent map for one tidy card: whose territory it is, quest levels, fishing for your skill, its dungeons and raids, its flight masters and whether you've learned them, and its boats and zeppelins. On a zone map it shows that zone. It sits in the corner you choose and steps aside if the mouse comes near." },
    { tag = "IMPROVED", title = "Calmer continent maps", text = "Small plain icons and no words on continent maps; the card and tooltips carry the detail." },
    { tag = "IMPROVED", title = "Named icons on zone maps", text = "Flight masters and dungeons are named on zone maps, on a dark disc with a ring: green for a flight master you've learned, grey for one you haven't, gold for dungeons and docks." },
  } },
  { version = "1.1.0", items = {
    { tag = "NEW", title = "Resize the map", text = "Drag the grip in the map's bottom-right corner, or pick a size in settings. The size is remembered." },
    { tag = "NEW", title = "Fishing levels", text = "The bar shows the skill to fish in each zone and the skill at which nothing gets away, coloured for your own fishing. Point at it for the harder waters inside a zone." },
    { tag = "NEW", title = "Zones on continent maps", text = "Point at a zone on a continent map and the bar shows its levels and fishing." },
  } },
  { version = "1.0.0", items = {
    { tag = "NEW", title = "Forge Atlas", text = "The world map in the Forge style. Blizzard's own map, quest log and icons are kept; Forge Atlas adds to them. Press M." },
    { tag = "NEW", title = "Every zone in full", text = "Areas you haven't explored are drawn as if you had, in every zone." },
    { tag = "NEW", title = "Flight masters", text = "Every flight master you can use: learned in colour, the rest grey. Point at one to see where it flies direct and what it costs." },
    { tag = "NEW", title = "Dungeons, boats and zeppelins", text = "Each dungeon and raid entrance with its level range, and every dock." },
    { tag = "NEW", title = "Coordinates bar", text = "Your position, the cursor's, the zone's levels and how many flight masters you've learned, along the bottom of the map." },
  } },
}

local FEATURES = {
  { icon = "Interface\\Icons\\INV_Misc_Map_01", title = "The whole world, uncovered",
    text = "Every zone map drawn in full from your first login. An optional tint still shows where you haven't been." },
  { icon = "Interface\\Icons\\Ability_Mount_Gryphon_01", title = "Flight masters, learned and not",
    text = "Open a flight master's map once on each continent and Forge Atlas remembers which paths that character has." },
  { icon = "Interface\\Icons\\INV_Misc_Key_03", title = "Dungeons with levels",
    text = "Entrances on zone and continent maps, with level ranges coloured like quest levels for your character." },
  { icon = "Interface\\Icons\\INV_Misc_Spyglass_02", title = "Layers",
    text = "The Layers button on the map opens a panel to choose what the map shows, without leaving the map." },
}

local COMMANDS = {
  { "M", "Open the map (the game's own key)" },
  { "/fatlas", "Open the map" },
  { "/fatlas settings", "The settings page" },
  { "/fatlas reveal | flights | dungeons | boats", "Switch one on or off" },
  { "/fatlas rares | treasures", "Rare monsters or treasures on zone maps, on or off" },
  { "/fatlas routes", "Gathering routes on the map, on or off" },
  { "/fatlas terrain", "The real ground on zone maps, on or off" },
  { "/fatlas tracked", "Only the quests you're tracking on the map, on or off" },
  { "/fatlas crossings", "How many ways between zones are exact, built in or a guess" },
  { "/fatlas size 120", "The map's size, 50 to 200 per cent" },
  { "/fatlas nearest", "Arrow to the nearest flight master you've learned" },
  { "/fatlas arrow", "Put the arrow away" },
  { "/fatlas forget", "Re-learn your flight masters" },
  { "/fatlas whatsnew", "Open this window again" },
}

if ForgeUI and ForgeUI.RegisterNews then
  ForgeUI.RegisterNews("atlas", {
    addon = ns.ADDON, name = "Forge Atlas", order = 7,
    tagline = "The world map in the Forge style: every zone, every flight master.",
    icon = "Interface\\Icons\\INV_Misc_Map_01",
    savedVar = "ForgeAtlasDB",
    slash = "/fatlas whatsnew",
    changes = CHANGES, features = FEATURES, commands = COMMANDS,
  })
end
function ns.OpenWhatsNew() if ForgeUI and ForgeUI.OpenNews then ForgeUI.OpenNews("atlas") end end
