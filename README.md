# Forge Atlas

The world map for **WoW: Forever** in the Forge style. Part of the Forge UI suite; requires **Forge Library**.

Blizzard's own map, quest log and icons are kept. Forge Atlas adds:

- **Every zone in full**, explored or not
- **Flight masters**: learned in colour, the rest grey; point at one for where it flies and what it costs
- **Dungeon and raid entrances** with level ranges, and **boats and zeppelins**
- **Zone card**: point at a zone for its territory, quest levels, fishing skill, dungeons, flight masters and travel
- **Coordinates bar**, a **Layers** menu on the map, and a **resizable** map
- The Forge frame and themes

## Install

Copy the `ForgeAtlas` folder into `World of Warcraft\_forever_\Interface\AddOns\`.

## Commands

`/fatlas` opens the map. `/fatlas settings`, `/fatlas size 120`, `/fatlas reveal | flights | dungeons | boats | fishing | card`, `/fatlas forget`, `/fatlas whatsnew`.

## Credits

Zone, flight, dungeon and fishing data comes from the [OpenMap](https://github.com/openmap-world/openmap) project (MIT licence, see `ForgeAtlas/Licenses/OpenMap-LICENSE.txt`). Everything that draws it is Forge Atlas's own. Map art is Blizzard's and is not included.

## Branches

`main` holds released versions; `dev` holds work in progress.
