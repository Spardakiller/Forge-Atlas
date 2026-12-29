-- Forge Atlas - where the game keeps its own pictures of the ground (the ones the minimap shows).
-- Only numbers: each is one of the game's own files, so no picture ships with Forge Atlas.
-- File numbers and area centres come from TerrainWorldMap by Dramacydal (MIT, see
-- Licenses\TerrainWorldMap-LICENSE.txt). Trial: Riverglades only (#15).
local ADDON, ns = ...

ns.TERRAIN = {
  [2548] = {   -- Riverglades
    cont = 0,
    -- world edges: top, left, bottom, right (used only if the game doesn't give them)
    edge = { -6466.67, -1891.67, -9700, -6741.67 },
    col = 35, row = 44,          -- the first picture across and down; each covers 533.33 yards
    tiles = {
      { 204611, 204651, 204691, 204731, 204771, 204811, 204849, 204881, 395858, 5313436 },
      { 204612, 204652, 204692, 204732, 204772, 204812, 204850, 204882, 395859, 5313442 },
      { 204613, 204653, 204693, 204733, 204773, 204813, 204851, 204883, 5313777, 5313448 },
      { 204614, 204654, 204694, 204734, 204774, 204814, 204852, 204884, 5313775, 5313488 },
      { 204615, 204655, 204695, 204735, 204775, 204815, 204853, 204885, 5313779, 5313486 },
      { 204616, 204656, 204696, 204736, 204776, 204816, 204854, 204886, 5313781, 5313492 },
      { 204617, 204657, 204697, 204737, 204777, 204817, 204855, 204887, 5313803, 5313498 },
    },
    -- the names painted on the old map: area, world position, English name. Most important first.
    names = {
      { 16724, -9170.30, -4977.82, "Farholde Keep" },
      { 16743, -7951.96, -4747.06, "Rog'mar" },
      { 16723, -8042.35, -4185.80, "Sunnyglade" },
      { 16727, -8211.90, -5656.72, "Powderfuse Port" },
      { 17780, -7303.01, -4238.86, "Krol'dok Stronghold" },
      { 16726, -7035.85, -5062.68, "Bolder'ok" },
      { 16725, -8914.63, -4529.59, "Wheeler's Grange" },
      { 16735, -9080.04, -4055.76, "Meadowsbrook" },
      { 16744, -8897.50, -3729.17, "Southern Watch" },
      { 16736, -8461.75, -3777.62, "Turner's Logging Camp" },
      { 16731, -7638.99, -5587.52, "Windstead" },
      { 17847, -7346.67, -5613.33, "Twilight Hollow" },
      { 16734, -7878.47, -4445.14, "Elbrim's Farm" },
      { 16729, -8560.53, -4792.11, "Terral's Watch" },
      { 16737, -8504.26, -3197.23, "Bristle Hills" },
      { 16728, -8133.73, -5732.43, "Eastwind Shore" },
      { 16685, -7881.94, -3279.34, "Twilight's Shroud" },
    },
  },
}
