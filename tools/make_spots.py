#!/usr/bin/env python3
# Writes ForgeAtlas_Spots/Spots.lua from the Forager addon's Spawns_Data.lua, a copy of ForeverDB's Data\Gather.lua.
# Data from ForeverDB.net (https://foreverdb.net). This script and what it writes: GPL-3.0 with ForeverDB.net's
# attribution term, see ForgeAtlas_Spots/NOTICE.txt.
#   curl -o /tmp/Spawns_Data.lua https://raw.githubusercontent.com/DrKlampz/forager/main/Spawns_Data.lua
#   python3 -I tools/make_spots.py /tmp/Spawns_Data.lua
import os, re, sys
src = open(sys.argv[1], encoding='utf8').read()
ORES = ['Copper', 'Tin', 'Silver', 'Iron', 'Gold', 'Mithril', 'Truesilver', 'Dark Iron', 'Thorium']
head = src.split('\n', 1)[0]
assert head.startswith('-- Data: ForeverDB.net (https://foreverdb.net)'), 'the credit line has to stay'
kinds = {}
for i, n, p in re.findall(r'\[(\d+)\] = \{ n = "([^"]+)", p = "(\w+)"', src):
    if p == 'mine': n = max((o for o in ORES if re.search(r'\b' + o + r'\b', n)), key=len)
    kinds[int(i)] = n
zones, seen, classic = {}, 0, 0
body = src[src.index('  zones = {'):]
zone = None
for line in body.split('\n'):
    m = re.match(r'    \[(\d+)\] = \{$', line)
    if m: zone = zones.setdefault(int(m[1]), {}); continue
    m = re.match(r'      \[(\d+)\] = \{ c = "(\w*)", f = "(\w*)" \}', line)
    if m:
        pts = zone.setdefault(kinds[int(m[1])], {})
        for text in (m[3], m[2]):
            assert len(text) % 4 == 0
            for i in range(0, len(text), 4): pts[text[i:i + 4]] = True
        seen += len(m[3]) // 4; classic += len(m[2]) // 4
out = [head, '-- Data from ForeverDB.net (https://foreverdb.net), GPL-3.0 with an attribution term: see NOTICE.txt beside this file.',
       '-- Spots players saw in WoW: Forever, and those of the original game from CMaNGOS classic-db (GPL-3.0), which may differ.',
       '-- Written by tools/make_spots.py. Four base-36 characters a spot: x then y, in tenths of a percent of the zone\'s map.', 'ForgeAtlasSpots = {']
n = 0
for z in sorted(zones):
    out.append('  [%d] = {' % z)
    for name in sorted(zones[z]):
        p = ''.join(sorted(zones[z][name]))
        if p: out.append('    [%s] = "%s",' % ('"' + name + '"', p)); n += len(p) // 4
    out.append('  },')
out.append('}\n')
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../ForgeAtlas_Spots/Spots.lua')
open(path, 'w').write('\n'.join(out))
print(len(zones), 'zones', n, 'spots;', seen, 'seen in Forever,', classic, 'from the original game')
