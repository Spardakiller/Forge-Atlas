# Changelog

## [1.26.0] - 2026-12-30
### Added
- Herb and ore spots for 48 zones are built in, so gathering loops work without another addon (#21). They come in a second folder, `ForgeAtlas_Spots`, which loads only when you use Gathering. Keep both folders in AddOns.
- Data from ForeverDB.net (https://foreverdb.net), GPL-3.0, partly from CMaNGOS classic-db: about 2,100 spots seen in Forever, the rest from the original game, which may differ.
- A spot you've gathered yourself, or that GatherMate2 also holds, counts once.

## [1.25.1] - 2026-12-30
### Changed
- Gathering routes (#21): a zone where nothing raises your skill yet says what the first herb or ore there is and the skill it needs, or that you've outgrown it, and a button shows your best zone's loop. It used to say no spots were known, beside a grey button.
- The panel no longer sends you to another addon for spots.
### Fixed
- A map name could show through at the bottom edge of the Gathering panel.

## [1.25.0] - 2026-12-30
### Added
- Gathering routes (#21), off until you switch them on under Layers. The best zones for your Herbalism or Mining at your level and side, numbered on the continent map and listed in a panel on the map; on a zone map, a short loop round its known spots, with the arrow leading from stop to stop.
- The loop follows your skill: it stops only for what still raises it, and changes at the next stop as you gain points. It says what unlocks next, when a better zone opens and when you're at your cap, with the arrow to a trainer. "Every herb" loops past everything instead.
- Spots come from what you gather yourself, shared by your characters, and from the GatherMate2 addon if it's installed (read while you play, never copied).
- When something stops raising your skill starts from the original game's steps and is corrected by your own gathering.
### Fixed
- Tiles and switches in the Layers panel show their new state as soon as they're clicked.

## [1.24.1] - 2026-12-30
### Changed
- The setup guide (Forge Library 1.23.0) offers the dragon compass and profession trainers.

## [1.24.0] - 2026-12-30
### Added
- The dragon compass: a new look for the on-screen arrow, with art of its own. Its compass card turns with you so N is true north, and a sign tells a rare, a flight master or a place apart. The plate grows with the name and swaps sides at the edge of the screen.
- Setting "Arrow look" (Getting there page): Dragon compass or Your theme's colours (the arrow as it was).

## [1.23.0] - 2026-12-30
### Added
- With Forge Journal installed, a click on a dungeon opens its page there (the one for your level, where several share a door). Its tooltip says so.
- `ForgeUI.Get("atlas").GoTo(spot)`: opens the map at a spot and points the arrow at it. Forge Journal's "Show the way" uses it.

## [1.22.1] - 2026-12-30
### Fixed
- Markers that other addons put on the map are no longer covered (#30). Quest icons and Forge Atlas's own icons move aside for them, and move again as markers come and go. Works for addons that use the shared HereBeDragons library.
- Names no longer lie over quest icons or other addons' markers, and the names of places on the real ground no longer run into the names of rares.
- Names at the bottom of the map are no longer cut in half by the bar: they go above or beside their icon, or wait until you zoom in (rares).

## [1.22.0] - 2026-12-29
### Added
- Icon and text size (#17): Small, Standard, Large and Extra large, for every icon Forge Atlas puts on the map and the names under them. Settings > World map > Look, or `/fatlas icons small | standard | large | extra`. The game's own icons, quests included, stay as they are.
### Changed
- Names on the map no longer run into each other or under an icon, at any size. One with no room under its icon goes above or beside it, or waits until you zoom in; dungeons come first, then ways to the next zone.

## [1.21.0] - 2026-12-29
### Added
- `ForgeUI.Get("atlas").NextTrainer(line, rank)` and `.GuideToTrainer(line, rank)`: the nearest person who raises a profession to a rank (1 to 4) for your faction, and the arrow to them. Same continent first; zones far above your level last. Past 150 in First Aid, Cooking and Fishing it's the book or quest. For Artisan Enchanting it's Uldaman's entrance, as Annora stands inside. Forge UI's Professions window uses it.
### Data
- `Data/Trainers.lua` now says which ranks each trainer teaches (AllTheThings' lists, which agree with Warcraft Tavern's and wow-professions.com's Forever pages). A title is one step ahead: an "Artisan Tailor" trains you to Expert.

## [1.20.0] - 2026-12-29
### Added
- Profession trainers on zone and city maps (#29): your own faction's, for the professions you have (all of them while you have none, or with "for every profession"). Trainers of one profession who stand together share an icon. Click for the arrow; click the arrow to target the trainer.
- Search finds trainers by profession, name, title and place ("tailoring trainer ironforge"), nearest first.
- `/fatlas trainers` and `/fatlas alltrainers`.
### Changed
- The Professions tile in Layers switches trainers and profession books together; right-click it for every profession's trainers.
### Data
- `Data/Trainers.lua`, written by `tools/make_trainers.py` from AllTheThings (MIT): 307 entries on 40 maps.

## [1.19.1] - 2026-12-29
### Changed
- The on-screen arrow starts at a size that goes by the screen, not by the game's UI Scale: at 100% on a 1080p screen it came out 1.4 times too big. Another size picked in the settings stays as it looked. Needs Forge Library 1.18.2 for this.

## [1.19.0] - 2026-12-29
### Changed
- Settings moved to the Forge settings window (Forge Library 1.18.0, now needed). Three pages through `ForgeUI.AddPage`: World map, Quests on the map, Getting there. The page in the game's AddOns options is gone; saved settings are untouched.

## [1.18.0] - 2026-12-29
- Click the on-screen arrow to target the rare it leads to (#28). A line in chat says so if the rare isn't in sight. Dragging and right-click work as before.
- The arrow to a rare no longer goes away when you reach the spot; right-click it to put it away. Every other arrow still does.
- Targeting from a click is not possible during a fight, so there the arrow only points.

## [1.17.0] - 2026-12-29
- Rare monsters and treasures on zone maps (#19): 381 rares and 77 treasures, from AllTheThings' WoW: Forever database (MIT), written to `Data/Rares.lua` by `tools/make_rares.py`. One icon each, on the middle one of its known spots; pointing at it dots the rest and lists its drops. A click (either button) points the arrow at the spot nearest you. Names show only where they fit. The data has no levels, so a rare's level is noted when you target it or point at it. Things for the other faction are left out. Two tiles in the Layers panel, two switches in the settings, `/fatlas rares` and `/fatlas treasures`, and Search finds them. New files: restart the game fully.

## [1.16.1] - 2026-12-29
- Taken out: the glow on zones that suit your level (#1), with its switch in the Layers panel and its lines in `/fatlas status`. Dungeons outside your level are still faded; that switch is now called "Fade dungeons outside your level" and keeps your choice. `/fatlas glow` is now `/fatlas fade`.

## [1.16.0] - 2026-12-29
- The Layers menu is now a panel (#27): icons as tiles, switches for the map and quests, and shortcuts to the nearest hand-in and the settings. It stays open while you switch, explains what you point at, fits a small map, and closes on Escape or a click elsewhere. In combat Escape closes the map with it. The tint, modern icons, rings, quest popup and quest log look are on the settings page only. New files `Layers.lua` and `Media/LayerGlyphs.tga`.
- Real ground in every zone (#15), still off by default. Cities and continents keep the painted map. `Data/Terrain.lua` is now written by `tools/make_terrain.py` out of TerrainWorldMap (MIT). Open sea the game has no picture of is filled in dark.
- Place names on the real ground keep clear of icons and their names, and a name an icon there already carries isn't written twice.

## [1.15.0] - 2026-12-29
- Trial of a sharper map (#15): Riverglades can be drawn from the ground pictures the game already has for its minimap, in place of the painted map. Off by default; switch in the settings, the Layers menu and `/fatlas terrain`. No pictures ship with the addon, only the game's own file numbers (from TerrainWorldMap, MIT). Place names are written on top, because they were part of the painted map. Quest areas and icons stay above it. `/fatlas status` says how many pictures loaded. New files: restart the game fully.

## [1.14.0] - 2026-12-28
- Overlapping quest icons slide apart on the map, just enough to see and click each one (#24). The game keeps them only about a third of an icon apart. The distance is in icon sizes, so zooming in brings them back to their own spots. Only where the icon is drawn changes: the arrow, the quest's area and the nearest hand-in still use the game's own spot. Icons left out by "Show tracked quests only" take no room. On by default; switch in the settings, the Layers menu and `/fatlas spread`. New-quest markers ("!") and other icons stay where they are.

## [1.13.0] - 2026-12-28
- The page for one quest, beside the map, has the quest log's look (#25): Forge frame, suite font, light text on dark, level and tag at the top, a bar behind each goal, rewards on a dark plate, flat buttons. It's still the game's own page: its art is made see-through and its text restyled, and the text it shares with the quest giver window is put back whenever another window takes it. Same switch as the quest log. New file `QuestPage.lua`: restart the game fully.

## [1.12.1] - 2026-12-28
- "Use built-in ways" (settings and `/fatlas crossings builtin`): hand-placed zone arrows are put aside wherever a built-in spot exists; walked ones stay. "Bring my arrows back" or `/fatlas crossings mine` undoes it (#16).

## [1.12.0] - 2026-12-28
- Built-in zone crossings (#16): `Data/Crossings.lua` is filled in for 56 pairs of neighbouring zones. Most come from Waypoint Tracker, out of Mapzeroth (both MIT, licences and credits added); 6 spots were crossed in the game with Forge Atlas. Order: your own spots, then these, then the guess. Spots not crossed yet are pale blue and say "not confirmed"; crossing there, or "This spot is right" in the right-click menu, makes them yours. Eight spots (four borders) where the source's two sides are over 200 yards apart are shown as a guess.
- A second pass to the same neighbour still shows when you've only crossed the first.
- `/fatlas crossings` counts exact, built-in and guessed ways, and lists the borders still a guess. `tools/make_crossings.py` rebuilds the list and can take in newly walked spots from a saved settings file.

## [1.11.0] - 2026-12-28
- New switch "Show tracked quests only" (#18; settings, the Layers menu and `/fatlas tracked`; off by default): the map leaves out the icons, rings and areas of quests that aren't tracked. The game's icons are hidden, not removed, and are checked every frame while the map is open, so tracking or untracking a quest shows at once. A quest opened or pointed at in the log still shows. When every quest on the map is left out, a note says so, and clicking it shows them all.

## [1.10.0] - 2026-12-28
- The on-screen arrow is smaller and matches the other Forge pieces (#26): a 54 wide compass (was 92) with plain small-size art, on the end of a framed plate with the name and distance in the suite font. New setting "Arrow size". The saved spot is the middle of the compass, so changing the size leaves it in place; older saved spots carry over. New art: `Guide_*.tga` (from `tools/make_compass_art.py`).

## [1.9.0] - 2026-12-28
- The bar between the map and the quest log can be dragged: the log is scaled between 50% and 100% of the game's size and the window keeps its width, so the map gains what the log gives up. Right-click resets. Setting "Quest log size"; default 80%. If the game locks the map window in combat, its own layout is put back until the fight ends.
- Fixed: goals without a count were cut to one line while the game's taller row left a gap. They wrap in full, and each row is made as tall as our own lines, with the rows below moved up.

## [1.8.0] - 2026-12-28
- Forge quest log: the quest log beside the map is drawn in the quest tracker's look (ornate frame, zone lines with quest count and XP, level, tag, XP, progress bar and notches, finished quests in green). The game's own list stays underneath, see-through, and still takes every click; ours is drawn over it and takes none. Falls back to the game's look if the list holds something it can't draw. Switch in settings and the Layers menu; `/fatlas log`.

## [1.7.2] - 2026-12-28
- Fixed: the full-screen map filled the screen's height, so the Forge frame round it was cut off at the top and bottom. Without Offhand it's scaled to fit with its whole frame and centred.
- Added: the windowed map can be dragged by its title (without Offhand, which moves the map itself). The spot is remembered.
- A map brought back onto the screen (1.7.1) now leaves room for its frame.

## [1.7.1] - 2026-12-28
- Fixed: a windowed map placed on a second screen opened off screen when only one was in use (without Offhand, which places the map itself): only the zone card showed. The remembered spot is checked against the screen each time the map opens and brought fully into view when too little of it would show; the saved spot is kept for when both screens are back.

## [1.7.0] - 2026-12-28
- Modern quest icons: our own dark disc, glyph (three dots in progress, tick when ready) and progress ring drawn on a non-clickable frame over each of the game's quest markers. Switch in settings and the Layers menu; `/fatlas icons`.

## [1.6.5] - 2026-12-28
- Fixed: with Offhand, an enlarged windowed map carried its scale into full screen (cropped, oversized). The scale is set to 1 while maximised and handed back to Offhand when windowed again.
- Fixed: enlarging the windowed map magnified our icons, labels, bar and cards with it. They now counter-scale by the window's enlargement (never when full screen, never for a window at or below normal size).

## [1.6.4] - 2026-12-28
- Fixed: with Offhand installed the map opened oversized across both screens in combat. The 1.5.6 scale-owner registration is removed; when Offhand is running Forge Atlas no longer sizes or places the map itself, and the grip and size setting write to Offhand's own map scale.

## [1.6.3] - 2026-12-28
- Fixed: while moving a zone arrow, a click near the border opened the neighbouring zone (the game's own click). A click-catching sheet now covers the map during placing, with an instruction band.

## [1.6.2] - 2026-12-28
- Zone arrows can be placed by hand: right-click an arrow for a menu (open map, compass, move, add another way, forget). `Data/Crossings.lua` added for crossings that ship with the addon (empty for now; to be filled from our own play, never from another addon).

## [1.6.1] - 2026-12-28
- Zone arrows learn the real crossings: crossing a border on foot or mount records the exact spot (account-wide, both zones' maps); learned arrows are bright and can be followed with the compass (right-click), guessed ones are faint. Flight paths, boats and teleports are not counted. `/fatlas forgetexits` clears them.

## [1.6.0] - 2026-12-28
- Ways to the next zone: arrows on a zone map's borders pointing to each neighbouring zone, with name and level range; click to open that map. Worked out from the game's own zone areas (no stored data). Switch in settings and the Layers menu; `/fatlas exits`.

## [1.5.7] - 2026-12-28
- Removed the 1.5.6 safety net that re-applied the map size every moment: it fought the game as the map went full screen, so the full-screen button stopped working.

## [1.5.6] - 2026-12-28
- Fixed: the windowed map lost its size when Offhand was installed (Offhand re-applied its own map scale on open). Forge Atlas registers with Offhand's bridge API as the map's scale owner, and re-applies its size if another addon changes it. `/fatlas status` shows the map size and the Offhand state.

## [1.5.5] - 2026-12-28
- Fixed: right-clicking a quest icon did nothing but zoom the map out (the icon never receives the click). The mouse button is now watched directly, the arrow is set, and the map is put back.

## [1.5.4] - 2026-12-28
- Quest areas coloured by difficulty using the game's own plain colour pictures (addon pictures are refused by the area-drawer); white fallback where a picture is missing; Outline colour choice in settings; `/fatlas pic colour | white | game`.

## [1.5.3] - 2026-12-28
- Quest area wash is white like the line: the game's area-drawer refuses addon pictures in any format, so difficulty colour lives on the icon ring and popup.
- Fixed: the bar's middle text overlapped the "You" coordinates on a narrow windowed map; it now fits the space between them and is cut short. Layers menu grouped under The map, Icons and Quests, with a Progress rings switch.

## [1.5.2] - 2026-12-28
- Quest outline drawn with the game's own plain white picture (the area-drawer shows addon pictures it can't read as bright green); the wash inside is tried as a .tga named with its file type. `/fatlas pic tga | blp | white | game` for testing.

## [1.5.1] - 2026-12-28
- Fixed: quest outlines were far too thick and drew in the game's "missing picture" green: the area colours are now BLP files (the only format the game's area-drawer loads) and the line is about a sixth of the width.
- Quest popup: shorter difficulty wording so the line under the name isn't cut off.

## [1.5.0] - 2026-12-27
- Quest progress rings: the ring round each quest icon fills with the quest's progress; a full green ring when it's ready to hand in.
- Right-click a quest icon for the compass arrow (the hand-in spot for a finished quest); "Arrow to the nearest hand-in" in the Layers menu and `/fatlas handin`.
- Search: a Search button on the map's bar and `/fatlas find` for zones, dungeons, raids, flight masters and your markers.
- Markers: right-click menu to rename, colour, share in chat or remove; `/fatlas mark x y name`.
- Corpse arrow: the compass points to your corpse while you're a ghost, then returns to its previous target.

## [1.4.0] - 2026-12-27
- Quest areas: the game's solid blue area over a quest becomes a thin outline with a faint wash inside, in the quest's difficulty colour for your level (red, orange, yellow, green, grey).
- Quest icons: a ring in the same difficulty colour round each quest icon on the map.
- Forge quest popup: point at a quest icon for its name, level, difficulty in words, and a progress bar for each objective.
- Settings and Layers menu switches for each; outline thickness choice; `/fatlas areas | rings | popup | edge N`; `/fatlas status` reports what the quest code found.

## [1.3.0] - 2026-12-27
- Flight planner: click one flight master, then another, for the route along the real flight lines with its stops, cost and time (exact where Forge UI has timed the flight, "about" otherwise).
- The arrow: right-click a flight master, dungeon or dock for an on-screen arrow with the distance; "Nearest flight" on the map's bar points it at the closest learned flight master. Movable, position remembered.
- Your own markers: Alt + click the map to drop one; the arrow points to it. Click a marker to follow it again, right-click to remove it.
- Profession books and quests: where to buy the Expert First Aid, Cooking and Fishing books and take the Artisan quests, on the map and the zone card.
- Herbs and ores on the zone card with the skill each needs, for the gathering professions the character has (entries two independent sources agree on).
- Fixed: resizing the map stretches from its top-left corner and the window stays where it was left.
- Highlights for your level: zones that suit your level glow on continent maps; dungeons outside your level are faded.
- Zone card scales with the map and docks beside the windowed map when there's room on screen.
- The compass arrow is drawn in layers that take the theme's metal and gem colours.
- The top strip (zone buttons, window buttons) takes the theme's metal colour.
- Icons grow as you point at them. Map icons no longer pass clicks through to the map.

## [1.2.0] - 2026-12-27
First public release.
- Every zone map drawn in full, explored or not, with an optional tint on the parts you haven't visited.
- Flight masters for your faction: learned in colour, the rest grey. Point at one for where it flies direct, drawn along the real flight lines, with the cost.
- Dungeon and raid entrances, boats and zeppelins. Named on zone maps; small plain icons on continent maps.
- Zone card: point at a zone for its territory, quest levels, fishing skill, harder waters, dungeons and raids, flight masters and travel. It sits in the corner you choose and steps aside when the mouse comes near.
- Coordinates bar with a Layers menu, and a resizable map (drag the grip, or /fatlas size).
- The Forge frame and themes round the map. Settings under Forge UI; listed in the Forge hub and minimap menu (Forge Library 1.15.0).
