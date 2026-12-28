#!/usr/bin/env python3
"""Writes ForgeAtlas/Data/Crossings.lua, the built-in zone crossings.

  tools/make_crossings.py                      rebuild from tools/data/
  tools/make_crossings.py path/to/ForgeAtlas.lua   first take in the crossings WALKED in game from a
                                               saved settings file (WTF/Account/<name>/SavedVariables)

tools/data/waypoint-tracker-crossings.json   from Waypoint Tracker (MIT), out of Mapzeroth (MIT)
tools/data/walked.json                       crossed in game with Forge Atlas; these win
Only zone ids and positions are taken from a settings file, never names or anything else in it.
Spots placed by hand are left out (a click on the map can be a few hundred yards off) and listed.
"""
import json, math, os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "tools", "data")
NEAR = 150      # yards: a walked spot this close to a built-in one is the same crossing
ROUGH = 200     # yards between the two zones' own spots for one crossing: too far apart to trust

def load(name):
    p = os.path.join(DATA, name)
    return json.load(open(p)) if os.path.exists(p) else {}

def table(text, i):
    """a small reader for the tables the game writes: gives back (value, next position)"""
    out, n = {}, 1
    i += 1
    while True:
        i = re.compile(r"[\s,]*").match(text, i).end()
        if text[i] == "}": return out, i + 1
        m = re.compile(r'\[(?:"((?:[^"\\]|\\.)*)"|(-?[\d.]+))\]\s*=\s*').match(text, i)
        if m: key, i = m.group(1) if m.group(1) is not None else m.group(2), m.end()
        else: key, n = str(n), n + 1
        if text[i] == "{": out[key], i = table(text, i)
        else:
            m = re.compile(r'"(?:[^"\\]|\\.)*"|[^,}\s]+').match(text, i)
            out[key], i = m.group(0), m.end()

def yards(a, b): return math.hypot(a["wx"] - b["wx"], a["wy"] - b["wy"])

def take_in(path, walked):
    text = open(path, encoding="utf-8").read()
    m = re.search(r"ForgeAtlasDB\s*=\s*", text)
    db, _ = table(text, m.end())
    for a, zone in db.get("crossings", {}).items():
        for b, spots in zone.items():
            for s in spots.values():
                c = {k: round(float(s[k]), 5 if k in "xy" else 1) for k in ("x", "y", "wx", "wy")}
                c["cont"] = int(s["cont"])
                if s.get("hand") == "true": print("placed by hand, left out:", a, "->", b, c); continue
                have = walked.setdefault(a, {}).setdefault(b, [])
                have[:] = [h for h in have if yards(h, c) > 60] + [c]

def main():
    built, walked = load("waypoint-tracker-crossings.json"), load("walked.json")
    if len(sys.argv) > 1:
        take_in(sys.argv[1], walked)
        json.dump(walked, open(os.path.join(DATA, "walked.json"), "w"), indent=1, sort_keys=True)
    out, count = [], {"walked": 0, "built in": 0, "rough": 0}
    for a in sorted(set(built) | set(walked), key=int):
        rows = []
        for b in sorted(set(built.get(a, {})) | set(walked.get(a, {})), key=int):
            own = walked.get(a, {}).get(b, [])
            spots = [dict(c, tag="walked = true") for c in own]
            for c in built.get(a, {}).get(b, []):
                if any(yards(c, w) < NEAR for w in own): continue
                spots.append(dict(c, tag="rough = true" if c["gap_yards"] > ROUGH else ""))
            for c in spots:
                count["walked" if "walked" in c["tag"] else "rough" if c["tag"] else "built in"] += 1
            rows.append("    [%s] = { %s }," % (b, ", ".join("{ x = %g, y = %g, cont = %d, wx = %g, wy = %g%s }" % (
                c["x"], c["y"], c["cont"], c["wx"], c["wy"], c["tag"] and ", " + c["tag"]) for c in spots)))
        out.append("  [%s] = {\n%s\n  }," % (a, "\n".join(rows)))
    open(os.path.join(ROOT, "ForgeAtlas", "Data", "Crossings.lua"), "w").write(HEAD + "\n".join(out) + "\n}\n")
    print(count)

HEAD = """-- Forge Atlas - where the roads cross from one zone to the next.
-- Written by tools/make_crossings.py: change it there, not here.
-- [zone map] = { [neighbouring zone map] = { { x = 0..1 across, y = 0..1 down, cont, wx, wy }, ... } }
--   walked = true   crossed in the game with Forge Atlas itself
--   rough = true    the two zones' own spots for this crossing are far apart: shown as a guess
-- The rest come from Waypoint Tracker by sanjaygbhat, whose crossings come from Mapzeroth by
-- tr0tsky0. Both are MIT licensed: see Licenses/WaypointTracker-LICENSE.txt and
-- Licenses/Mapzeroth-LICENSE.txt. A border with no entry gets a rough arrow (see Exits.lua).
local ADDON, ns = ...
ns.CROSSINGS = {
"""
main()
