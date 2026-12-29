#!/usr/bin/env python3
"""Writes ForgeAtlas/Data/Terrain.lua: the file numbers of the game's own ground pictures, each
zone's edges and its area names. Source: a checkout of TerrainWorldMap (MIT, by Dramacydal).

    python3 -I tools/make_terrain.py path/to/TerrainWorldMap
"""
import collections, math, os, re, sys
SRC = os.path.join(sys.argv[1], "Data_Forever")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ForgeAtlas", "Data", "Terrain.lua")
YARDS = 1600 / 3
CONT = {"Azeroth": 0, "Kalimdor": 1, "2991": 2991}
def read(name): return open(os.path.join(SRC, name), encoding="utf-8").read()
def blocks(text, table):
    """{ map name: the text of its block } for every  table["name"] = { ... }  in a file"""
    return {m[1]: m[2] for m in re.finditer(re.escape(table) + r'\["([^"]+)"\] = \{\n(.*?)\n\}', text, re.S)}

tiles_txt, cont_txt, grid_txt = read("mapdata_tiles_continents.lua"), read("mapdata_continents.lua"), read("mapdata_area_grid.lua")
valid = {k: {(int(a), int(b)) for a, b in re.findall(r'"(\d+)x(\d+)"', v)} for k, v in blocks(tiles_txt, "Twm_WDTValidTiles").items()}
files = {k: {(int(a), int(b)): int(f) for a, b, f in re.findall(r'\["map(\d+)_(\d+)"\] = (\d+)', v)} for k, v in blocks(tiles_txt, "Twm_TileFileID").items()}
boxes = {k: {int(m[0]): (tuple(map(float, m[1:5])), m[5]) for m in re.findall(r'\[(\d+)\] = \{([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+)\},\s*--(.*)', v)} for k, v in blocks(cont_txt, "Twm_mapareas").items()}
cities = set(map(int, re.findall(r'\[(\d+)\] = true', cont_txt)))
zones = [(int(a), m, int(z)) for a, m, z in re.findall(r'\[(\d+)\] = \{"(\w+)", (\d+)\}', cont_txt)]
parent = {int(a): int(b) for a, b in re.findall(r'\[(\d+)\]\s*=\s*(\d+)', grid_txt[grid_txt.index("Twm_areazones = "):])}
size = collections.Counter()
for v in blocks(grid_txt, "Twm_areagrid").values():
    for a, n in re.findall(r'(\d+)\*(\d+)', v): size[int(a)] += int(n)
names = {k: [(int(a), n, float(x), float(y)) for a, n, x, y in re.findall(r'\{(\d+), "((?:[^"\\]|\\.)*)", ([-\d.]+), ([-\d.]+)\}', v)] for k, v in blocks(read("mapdata_poi_areas.lua"), "Twm_poi_areas").items()}
CITY = {1519: "Stormwind City", 1537: "Ironforge", 1497: "Undercity", 1637: "Orgrimmar", 1638: "Thunder Bluff", 1657: "Darnassus"}

used, zone_out, report = collections.defaultdict(set), [], []
for ui, m, z in sorted(zones):
    if ui in cities: continue                       # a city's streets are clearer on the painted map
    (l, r, t, b), zname = boxes[m][z]
    cols = range(math.floor(32 - l / YARDS), math.ceil(32 - r / YARDS))
    rows = range(math.floor(32 - t / YARDS), math.ceil(32 - b / YARDS))
    have = {(c, w) for c in cols for w in rows if (c, w) in valid[m] and (c, w) in files[m]}
    used[m] |= have
    inside = lambda x, y: r < x < l and b < y < t
    seen, lst = set(), []
    for cid, cname in CITY.items():                 # the capital inside this zone, first
        if cid in boxes[m]:
            cl, cr, ct, cb = boxes[m][cid][0]; x, y = (cl + cr) / 2, (ct + cb) / 2
            owner = {1519: 1429, 1537: 1426, 1497: 1420, 1637: 1411, 1638: 1412, 1657: 1438}[cid]
            if owner == ui and inside(x, y): lst.append((cid, cname, x, y)); seen.add(cname)
    for a, n, x, y in sorted(names[m], key=lambda e: -size[e[0]]):
        if parent.get(a) == z and n not in seen and inside(x, y): seen.add(n); lst.append((a, n, x, y))
    report.append((ui, zname, len(cols) * len(rows), len(have), len(lst)))
    zone_out.append(f'  [{ui}] = {{ cont = {CONT[m]}, edge = {{ {t:.2f}, {l:.2f}, {b:.2f}, {r:.2f} }}, names = {{   -- {zname}\n'
        + "".join(f'    {{ {a}, {y:.0f}, {x:.0f}, "{n}" }},\n' for a, n, x, y in lst) + "  } },\n")

out = ['''-- Forge Atlas - where the game keeps its own pictures of the ground (the ones the minimap shows).
-- Written by tools/make_terrain.py. Only numbers: each is one of the game's own files, so no
-- picture ships with Forge Atlas. File numbers, zone edges and area centres come from
-- TerrainWorldMap by Dramacydal (MIT, see Licenses\\TerrainWorldMap-LICENSE.txt).
local ADDON, ns = ...

-- for each continent, row by row: the first picture's column, then the pictures (0: none).
-- Each covers 533.33 yards each way.
ns.GROUND = {
''']
for m, cid in CONT.items():
    out.append(f"  [{cid}] = {{\n")
    for w in sorted({w for _, w in used[m]}):
        cs = [c for c, ww in used[m] if ww == w]
        out.append(f"    [{w}] = {{ {min(cs)}, " + ", ".join(str(files[m][(c, w)]) if (c, w) in used[m] else "0" for c in range(min(cs), max(cs) + 1)) + " },\n")
    out.append("  },\n")
out.append('''}

-- each zone: its edges in the world (top, left, bottom, right; used only if the game doesn't give
-- them) and the names painted on the old map: area, world position, English name; biggest first
ns.TERRAIN = {
''')
open(OUT, "w", encoding="utf-8", newline="\n").write("".join(out + zone_out) + "}\n")
for x in report: print(*x)
