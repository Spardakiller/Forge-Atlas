#!/usr/bin/env python3
"""Writes ForgeAtlas/Data/Trainers.lua: who teaches each profession and where they stand, out of AllTheThings
(https://github.com/ATTWoWAddon/AllTheThings, MIT, ForgeAtlas/Licenses/AllTheThings-LICENSE.txt). Its WoW: Forever
database is read as text, never run.

    git clone --depth 1 https://github.com/ATTWoWAddon/AllTheThings <somewhere>
    python3 -I tools/make_trainers.py <somewhere>

A trainer there is a person whose entry picks a profession's list (SymSelector.select "ALCHEMY_EXPERT" and so on).
The title is the one over their head. Which rank they teach is the list they pick: its name, not the title ("Artisan
Tailor" picks TAILORING_EXPERT and trains you on to 225), as wow-professions.com and warcrafttavern.com also say for
Forever. First Aid, Cooking and Fishing trainers stop at Journeyman (150): the rest is in Data/Books.lua. Specialists
(Dragonscale, Goblin...) pick only their speciality, so they get no rank.
The two doctors who teach Artisan First Aid by quest are in Data/Books.lua, so they're left out here."""
import collections, glob, os, re, sys
ROOT = os.path.join(sys.argv[1], ".contrib", ".db", "forever")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ForgeAtlas", "Data", "Trainers.lua")
TOKEN = re.compile(r'--\[\[.*?\]\]|--[^\n]*|"(?:[^"\\]|\\.)*"|[A-Za-z_][\w.]*|-?\d+\.?\d*|\S', re.S)
MAPS = {k: int(v) for k, v in re.findall(r"^\s+([A-Z_0-9]+)\s*=\s*(\d+)\s*;", open(ROOT + "/.config/constants/maps.lua", encoding="utf-8").read(), re.M)}
NAMES = {v: k for k, v in MAPS.items()}
LINE = dict(ALCHEMY=171, BLACKSMITHING=164, COOKING=185, ENCHANTING=333, ENGINEERING=202, FIRST_AID=129, FISHING=356,
            HERBALISM=182, LEATHERWORKING=165, MINING=186, SKINNING=393, TAILORING=197)
# a few are listed under a second profession too; the title over their head decides
OWN = {"Mining": 186, "Miner": 186, "Skinn": 393, "Herbalis": 182, "Cook": 185, "Fish": 356, "First Aid": 129, "Alchemist": 171, "Blacksmith": 164,
       "Enchanter": 333, "Engineer": 202, "Leatherworker": 165, "Tailor": 197}
RANK = {"APPRENTICE": 1, "JOURNEYMAN": 2, "EXPERT": 3, "ARTISAN": 4}
BOOKS = {129, 185, 356}     # past Journeyman only by book and quest
SIDE = {"ALLIANCE_ONLY": 1, "HORDE_ONLY": 2}
CONTINENTS = {MAPS.get("KALIMDOR"), MAPS.get("EASTERN_KINGDOMS")}
def close(t, i):
    depth = 0
    for j in range(i, len(t)):
        if t[j] in "{([": depth += 1
        elif t[j] in "})]":
            depth -= 1
            if depth == 0: return j
zones, seen, left = collections.defaultdict(list), set(), []
for path in sorted(glob.glob(ROOT + "/**/*.lua", recursive=True)):
    t = TOKEN.findall(open(path, encoding="utf-8").read())
    for i in range(len(t) - 3):
        if not (t[i] == "n" and t[i + 1] == "(" and t[i + 2].isdigit()): continue
        body = " ".join(t[i:close(t, i + 1) + 1])
        picks = [m for m in re.findall(r'SymSelector\.select \( "([A-Z_]+)"', body) if "DISCOLORED" not in m]
        lines = {LINE[p] for m in picks for p in LINE if m.startswith(p + "_")}
        if not lines or picks == ["FIRST_AID_ARTISAN"]: continue
        note = next((x for x in t[i + 3:i + 8] if x.startswith("--")), "")
        m = re.match(r"--\s*([^<]+?)\s*(?:<([^>]*)>)?\s*$", note)
        who, title = m.group(1), m.group(2)
        spot = re.search(r"\{ (-?[\d.]+) , (-?[\d.]+) , MAP\.(\w+)", body)
        side = SIDE.get((re.search(r"races = (\w+)", body) or [0, ""])[1], 0)
        for line in sorted(lines):
            own = next((v for k, v in OWN.items() if title and k in title), line)
            if own != line or (int(t[i + 2]), line) in seen: continue
            if not spot or MAPS[spot.group(3)] in CONTINENTS: left.append(who + " (" + os.path.basename(path) + ")"); continue
            seen.add((int(t[i + 2]), line))
            ranks = sorted({RANK[m.rsplit("_", 1)[1]] for m in picks if m.rsplit("_", 1)[0] in LINE and LINE[m.rsplit("_", 1)[0]] == line and m.rsplit("_", 1)[1] in RANK})
            if line in BOOKS: ranks = [r for r in ranks if r < 3]
            zones[MAPS[spot.group(3)]].append((line, who, title, float(spot.group(1)), float(spot.group(2)), side, "".join(map(str, ranks))))
def q(s): return '"' + s.replace('"', '\\"') + '"'
def num(v): return ("%.1f" % v).rstrip("0").rstrip(".")
out = ["-- Forge Atlas - profession trainers, by zone map. Written by tools/make_trainers.py out of",
       "-- AllTheThings (MIT, Licenses/AllTheThings-LICENSE.txt). Don't edit by hand.",
       "-- { skill line, name, title, per cent across, down, side (1 Alliance, 2 Horde, nil both),",
       "--   ranks they teach (1 Apprentice, 2 Journeyman, 3 Expert, 4 Artisan; nil: a speciality only) }",
       "local ADDON, ns = ...", "ns.TRAINERS = {"]
for z in sorted(zones):
    out.append("  [%d] = {  -- %s" % (z, NAMES[z].replace("_", " ").title()))
    for line, who, title, x, y, side, ranks in sorted(zones[z], key=lambda e: (e[0], e[1])):
        out.append("    { %d, %s, %s, %s, %s, %s, %s }," % (line, q(who), q(title) if title else "nil", num(x), num(y), side or "nil", q(ranks) if ranks else "nil"))
    out.append("  },")
out.append("}")
open(OUT, "w", encoding="utf-8").write("\n".join(out) + "\n")
print(sum(map(len, zones.values())), "trainers in", len(zones), "zones; left out (no spot on a zone's map):", left)
