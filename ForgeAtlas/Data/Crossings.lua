-- Forge Atlas - where the roads cross from one zone to the next.
-- [zone map] = { [neighbouring zone map] = { { x = 0..1 across, y = 0..1 down, cont, wx, wy }, ... } }
-- These are our own: spots walked or placed in the game with Forge Atlas itself and gathered from
-- its saved settings. Nothing here is copied from another addon. A zone with no entry gets a
-- rough arrow on the middle of its shared border until somebody crosses it (see Exits.lua).
local ADDON, ns = ...
ns.CROSSINGS = {
}
