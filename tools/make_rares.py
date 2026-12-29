#!/usr/bin/env python3
"""Writes ForgeAtlas/Data/Rares.lua: rare monsters and treasures, with every spot they're known at, out of
AllTheThings (https://github.com/ATTWoWAddon/AllTheThings, MIT, ForgeAtlas/Licenses/AllTheThings-LICENSE.txt).
Its WoW: Forever database is read as text, never run. Names are in its comments, spots are per cent of the zone's map.

    git clone --depth 1 https://github.com/ATTWoWAddon/AllTheThings <somewhere>
    python3 -I tools/make_rares.py <somewhere>

It has no levels for rares, so none are written: Rares.lua notes the level of each one you meet."""
import glob, os, re, sys
ROOT = os.path.join(sys.argv[1], ".contrib", ".db", "forever")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ForgeAtlas", "Data", "Rares.lua")
TOKEN = re.compile(r'--\[\[.*?\]\]|--[^\n]*|"(?:[^"\\]|\\.)*"|[A-Za-z_][\w.]*|-?\d+\.?\d*|\S', re.S)
MAPS = {k: int(v) for k, v in re.findall(r"^\s+([A-Z_0-9]+)\s*=\s*(\d+)\s*;", open(ROOT + "/.config/constants/maps.lua", encoding="utf-8").read(), re.M)}
GENERIC = re.compile(r"^(Library Book|Mysterious Book|Waterlogged Book|Book|Scrolls|Manual|Spellbook|Research Notes|Gnomish Tome|Goblin Tome)$")
SIDE = {"ALLIANCE_ONLY": 1, "HORDE_ONLY": 2}

def close(t, i):
    depth = 0
    for j in range(i, len(t)):
        if t[j] in "{([": depth += 1
        elif t[j] in "})]":
            depth -= 1
            if depth == 0: return j
def comment(t, i):                                  # the note on the same entry: its name
    for x in t[i:i + 4]:
        if x.startswith("--"): return clean(x[2:])
        if x in ("i", "n", "o"): return None
def clean(s):
    s = re.sub(r"\([A-Z]+!\)|<[^>]*>", "", s)
    parts = [p.strip() for p in s.split(" / ")]
    now = [p for p in parts if "[Classic" in p] or [p for p in parts if not re.search(r"\[(CATA|Cata|Wrath|WRATH|TBC|Mop|MOP|WoD)[^\]]*\+?\]", p)] or parts
    return re.sub(r"\s+", " ", re.sub(r"\[[^\]]*\]|!+$", "", now[0])).strip() or None
def text(s):                                        # a note: no colour codes or links, one paragraph
    s = s[1:-1].replace('\\"', '"').replace("\\n", " ")
    s = re.sub(r"\|c\w{8}|\|r|\|H[^|]*\|h|\|h", "", s)
    return re.sub(r"\s+", " ", s).strip()

def entry(t, a, b, kind):                           # t[a] is n( or o( ; b its closing bracket
    e = dict(kind=kind, id=int(t[a + 2]), name=None, spots={}, items=[], needs=[], note=None, side=0)
    body = next((q for q in range(a + 2, b) if t[q] == "{"), None)
    e["name"] = comment(t, a + 3) or comment(t, b + 1)
    if body is None: return e
    q, end = body + 1, close(t, body)
    while q < end:
        if t[q + 1] != "=": q += 1; continue
        key, v = t[q], q + 2
        while t[v].startswith("--"): v += 1
        ve = close(t, v) if t[v] in "{(" else v
        if ve == v and v + 1 < end and t[v + 1] in "({": ve = close(t, v + 1)
        val = t[v:ve + 1]
        if key in ("coord", "coords"):
            c = [x for x in val if not x.startswith("--")]
            for z in range(len(c) - 5):
                if c[z] == "{" and re.match(r"-?\d", c[z + 1]) and c[z + 5].startswith("MAP."):
                    e["spots"].setdefault(MAPS[c[z + 5][4:]], []).append((float(c[z + 1]), float(c[z + 3])))
        elif key in ("groups", "g"):
            for z in range(len(val) - 2):
                if val[z] == "i" and val[z + 1] == "(":
                    name = comment(val, z + 3)
                    if name and all(name != n for _, n in e["items"]): e["items"].append((int(val[z + 2]), name))
        elif key == "cost":
            for z in range(len(val) - 3):
                if val[z] == '"i"': e["needs"].append(int(val[z + 2]))
        elif key == "description": e["note"] = text(val[0])
        elif key == "races": e["side"] = SIDE.get(val[0], 0)
        q = ve + 1
    return e

found, left = [], []
for path in sorted(glob.glob(ROOT + "/zones/**/*.lua", recursive=True)):
    t = [m[0] for m in TOKEN.finditer(open(path, encoding="utf-8").read())]
    for i in range(2, len(t) - 2):
        if t[i] in ("RARES", "TREASURES") and t[i - 1] == "(" and t[i - 2] == "n" and t[i + 2] == "{":
            j, end = i + 3, close(t, i + 2)
            while j < end:
                if t[j] in ("n", "o") and t[j + 1] == "(" and t[j + 2].isdigit():
                    b = close(t, j + 1); e = entry(t, j, b, "rare" if t[i] == "RARES" else "chest"); j = b + 1
                    (found if e["spots"] and e["name"] else left).append(e)
                else: j += 1

zones, seen = {}, set()
for e in found:
    if e["kind"] == "chest" and len(e["items"]) == 1 and GENERIC.match(e["name"]): e["name"] = e["items"][0][1]
    for m, spots in e["spots"].items():
        spots = list(dict.fromkeys(spots))
        if (e["id"], m, tuple(spots)) in seen: continue
        seen.add((e["id"], m, tuple(spots)))
        # the icon goes on the spot nearest all the others, so it comes first
        spots.sort(key=lambda s: sum(((s[0] - o[0]) * 1.5) ** 2 + (s[1] - o[1]) ** 2 for o in spots)) if len(spots) > 1 else None
        zones.setdefault(m, {"rare": [], "chest": []})[e["kind"]].append((e, spots))
def q(s): return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'
def num(v): return ("%.1f" % v).rstrip("0").rstrip(".")
names = {v: k for k, v in MAPS.items()}
out = ["-- Forge Atlas - rare monsters and treasures, by zone map. Written by tools/make_rares.py out of",
       "-- AllTheThings (MIT, Licenses/AllTheThings-LICENSE.txt). Don't edit by hand.",
       "-- { id, name, { spots, per cent across and down, the middle one first }, side (1 Alliance, 2 Horde), note, { item, name, ... }, needs }",
       "local ADDON, ns = ...", "ns.RARES = {"]
def write(L, field):
    for e, spots in sorted(L, key=lambda p: p[0]["name"]):
        f = [str(e["id"]), q(e["name"]), "{ " + ", ".join(num(a) + "," + num(b) for a, b in spots) + " }",
             str(e["side"]) if e["side"] else "nil", q(e["note"]) if e["note"] else "nil",
             "{ " + ", ".join("%d,%s" % (i, q(n)) for i, n in e["items"][:8]) + " }" if e["items"] else "nil",
             str(e["needs"][0]) if len(e["needs"]) == 1 else "nil"]
        while f[-1] == "nil": f.pop()
        out.append("    { " + ", ".join(f) + " },")
for table, kind in (("RARES", "rare"), ("TREASURES", "chest")):
    if table == "TREASURES": out += ["}", "ns.TREASURES = {"]
    for m in sorted(zones):
        if zones[m][kind]:
            out.append("  [%d] = {  -- %s" % (m, names[m].replace("_", " ").title())); write(zones[m][kind], kind); out.append("  },")
out.append("}")
open(OUT, "w", encoding="utf-8").write("\n".join(out) + "\n")
for k in ("rare", "chest"):
    print(k, sum(e["kind"] == k for e in found), "in", sum(bool(z[k]) for z in zones.values()), "zones;", "left out (no spot):", [e["name"] for e in left if e["kind"] == k])
