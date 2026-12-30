# Forge Atlas - working notes for Claude

WoW: Forever addon, part of the Forge UI suite. Owner: Spardakiller. Addon folder: `ForgeAtlas`. Separate project: never mix with other repos.

## Forge Library
- Requires **Forge Library** (repo Spardakiller/forge-library, folder `ForgeLibrary`, 1.18.0 or newer: the settings pages are in its Forge settings window). Themes, fonts, frames, What's New and the settings kit live there. Don't copy them in.

## Data
- `ForgeAtlas/Data/*` comes from OpenMap (MIT, `Licenses/OpenMap-LICENSE.txt`). Keep the credit. `Data/Crossings.lua` is written by `tools/make_crossings.py` (Waypoint Tracker and Mapzeroth, MIT, plus spots walked in game). `Data/Terrain.lua` is written by `tools/make_terrain.py` (TerrainWorldMap, MIT). `Data/Rares.lua` is written by `tools/make_rares.py` and `Data/Trainers.lua` by `tools/make_trainers.py` (AllTheThings, MIT). `ForgeAtlas_Spots/` is an addon folder of its own (load on demand, GPL-3.0, from ForeverDB.net and CMaNGOS; the owner's yes, 2026-12-30), written by `tools/make_spots.py`: keep its credit line and licences, never move its data into `ForgeAtlas`, and give its two .toc files the same version. Never copy from Leatrix Maps, Forever Fishing or other all-rights-reserved addons.

## Branches
- `dev`: all work happens here first. `main`: what's live. Only merge `dev` into `main` when the owner says so.

## Before any commit
- **Sizes** (the owner's rule: everything on screen considers scaling). A new window, menu or floating piece gets `ForgeUI.Fit(frame)`, or a size of its own that starts at `ForgeUI.PieceScale()`; save its spot with `ForgeUI.SpotOf` / `ForgeUI.PlaceAt`. Check its starting size at 1080p first, with the game's UI Scale at 64%, 71% (the owner's setting) and 100%. The tests find any frame that has neither; a real exception goes in `tools/size_exceptions.lua` with its reason.
- **Look** (the owner's rule: high-end UI, the player's experience first, WCAG in mind): follow `LOOK.md` in forge-library. `tools/test.sh` fails on text that touches, is cut off, too small or too faint, and on buttons under 24 by 24 with another beside them; exceptions go in `tools/look_exceptions.lua` with a reason. Picture every new screen in the tests, with long names and big prices, and go through the by-eye list before handing over.
- `tools/test.sh` must print `ALL TESTS PASSED` (sizes, settings pages, the arrow; needs LuaJIT and forge-library next to this repo).
- Bump `## Version:` in BOTH `ForgeAtlas/ForgeAtlas.toc` and `ForgeAtlas/ForgeAtlas_Forever.toc` (they must match), add a CHANGELOG.md entry and a News.lua entry.
- `## Interface:` for WoW: Forever is `16001`. SemVer, no leading zeros.

## "Push live" routine (when the owner says "push live")
1. On `dev`: `tools/build.sh` (builds `dist/ForgeAtlas-<version>.zip`).
2. Merge `dev` into `main` (fast-forward) and push both.
3. Install on the owner's PC: `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\ForgeAtlas` and `...\AddOns\ForgeAtlas_Spots` beside it, both with device_commit_files. New files need a full game restart.
4. Remind the owner to publish the GitHub release (tag `vX.Y.Z` on `main`, attach the zip) and upload the zip to CurseForge with `curseforge/changelog-<version>.md`.

## CurseForge
- `curseforge/` holds the summary, description and per-version changelog; `branding/` the banner, suite grid, advert and logo.
- CurseForge rejects description images 850px wide or more: banner, suite grid and `forge-atlas-advert-840.png` are 840px. The 1280px advert is for the screenshot gallery and Discord.
