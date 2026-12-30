#!/usr/bin/env python3
"""Paints ForgeAtlas/Media/LayerGlyphs.tga: the Layers panel's own icons, white on clear (tinted in
the game), eight cells of 64 px: flight, dungeon, boat, way out, profession, marker, rare, treasure (the last two
are also the map's own icons for them)."""
import math, os
from PIL import Image, ImageDraw
S = 8                                   # painted at 8x, then shrunk
N = 64 * S
W, C = 255, 0
def cell(fn):
    im = Image.new("L", (N, N), 0); d = ImageDraw.Draw(im)
    fn(d, lambda *p: [(x * N / 100, y * N / 100) for x, y in p])
    return im
def curve(p0, p1, p2, n=24):
    return [((1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * p1[0] + t * t * p2[0], (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * p1[1] + t * t * p2[1]) for t in (i / n for i in range(n + 1))]
def flight(d, P):                       # a spread wing: a leading edge with five feathers under it
    d.polygon(P(*curve((6, 58), (14, 16), (52, 14)), *curve((52, 14), (76, 13), (96, 8)), *curve((96, 8), (84, 27), (56, 31)), *curve((56, 31), (30, 34), (6, 58))), fill=W)
    for x0, y0, x1, y1, w in ((74, 27, 90, 32, 7), (60, 33, 80, 47, 7), (45, 37, 66, 61, 7), (31, 43, 50, 73, 7), (18, 52, 33, 82, 6.5)):
        a = math.atan2(y1 - y0, x1 - x0); nx, ny = -math.sin(a) * w, math.cos(a) * w
        d.polygon(P(*curve((x0 + nx, y0 + ny), (x1 + nx * .9, y1 + ny * .9), (x1 + 5 * math.cos(a), y1 + 5 * math.sin(a))), *curve((x1 + 5 * math.cos(a), y1 + 5 * math.sin(a)), (x1 - nx, y1 - ny), (x0 - nx * .7, y0 - ny * .7))), fill=W)
def dungeon(d, P):                      # an arch with its portcullis
    d.polygon(P((14, 90), (14, 46), *[(50 + 36 * math.cos(a), 46 - 36 * math.sin(a)) for a in [math.pi - i * math.pi / 40 for i in range(41)]], (86, 46), (86, 90)), fill=W)
    d.polygon(P((25, 90), (25, 47), *[(50 + 25 * math.cos(a), 47 - 25 * math.sin(a)) for a in [math.pi - i * math.pi / 40 for i in range(41)]], (75, 47), (75, 90)), fill=C)
    for x in (37, 50, 63): d.polygon(P((x - 3, 24), (x + 3, 24), (x + 3, 72), (x, 80), (x - 3, 72)), fill=W)
    for y in (44, 60): d.polygon(P((25, y - 2.5), (75, y - 2.5), (75, y + 2.5), (25, y + 2.5)), fill=W)
def boat(d, P):
    d.polygon(P(*curve((8, 66), (50, 72), (94, 62)), *curve((82, 88), (50, 92), (20, 88))), fill=W)
    d.polygon(P((47, 8), (52, 8), (52, 66), (47, 66)), fill=W)
    d.polygon(P(*curve((56, 14), (92, 34), (84, 57)), (56, 59)), fill=W)
    d.polygon(P(*curve((43, 22), (22, 38), (18, 57)), (43, 59)), fill=W)
def way(d, P):                          # an arrow out through a gap in a border
    d.polygon(P((28, 10), (38, 10), (38, 32), (28, 32)), fill=W); d.polygon(P((28, 68), (38, 68), (38, 90), (28, 90)), fill=W)
    d.polygon(P((8, 43), (58, 43), (58, 26), (92, 50), (58, 74), (58, 57), (8, 57)), fill=W)
def book(d, P):
    for m in (1, -1):
        f = lambda x: 50 + m * x
        page = [(f(2.5), 26)] + [(f(x), y) for x, y in curve((2.5, 26), (20, 12), (43, 18))] + [(f(43), 76)] + [(f(x), y) for x, y in curve((43, 76), (20, 71), (2.5, 86))]
        d.polygon(P(*page), fill=W)
        for y in (34, 47, 60): d.line(P(*[(f(x), yy) for x, yy in curve((10, y + 3), (22, y - 4), (35, y - 2))]), fill=C, width=int(3.6 * N / 100))
def marker(d, P):
    r, cx, cy = 29, 50, 38
    a0 = math.radians(28)
    arc = [(cx + r * math.cos(a), cy + r * math.sin(a)) for a in [a0 - i * (math.pi + 2 * a0) / 60 for i in range(61)]]
    d.polygon(P(*arc, (50, 94)), fill=W)
    d.ellipse(P((39, 27), (61, 49)), fill=C)
def rare(d, P):                         # a skull
    d.ellipse(P((13, 8), (87, 72)), fill=W)
    d.rounded_rectangle([v * N / 100 for v in (30, 56, 70, 92)], radius=6 * N / 100, fill=W)
    for m in (-1, 1):
        d.ellipse(P((50 + m * 18 - 11, 34), (50 + m * 18 + 11, 57)), fill=C)
        d.rectangle(P((50 + m * 7 - 2, 78), (50 + m * 7 + 2, 93)), fill=C)
    d.polygon(P((50, 56), (56, 68), (44, 68)), fill=C)
def treasure(d, P):                     # a chest: domed lid, band and lock
    d.polygon(P((10, 45), *curve((10, 45), (11, 18), (32, 18)), *curve((68, 18), (89, 18), (90, 45)), (90, 45)), fill=W)
    d.polygon(P((10, 52), (90, 52), (90, 84), (10, 84)), fill=W)
    for x in (26, 74): d.rectangle(P((x - 2.2, 16), (x + 2.2, 86)), fill=C)
    d.rounded_rectangle([v * N / 100 for v in (38, 38, 62, 68)], radius=4 * N / 100, fill=C)
    d.rounded_rectangle([v * N / 100 for v in (42, 42, 58, 64)], radius=3 * N / 100, fill=W)
    d.ellipse(P((47, 48), (53, 54)), fill=C); d.rectangle(P((48.6, 52), (51.4, 60)), fill=C)
def gather(d, P):                       # a sprig: a stem with leaves in pairs
    d.line(P(*curve((50, 94), (47, 60), (50, 26))), fill=W, width=int(5 * N / 100))
    d.polygon(P(*curve((50, 34), (34, 20), (50, 4)), *curve((50, 4), (66, 20), (50, 34))), fill=W)
    for y, r in ((52, 34), (76, 40)):
        for m in (1, -1):
            d.polygon(P(*curve((50 + m * 2, y), (50 + m * r * .35, y - 30), (50 + m * r, y - 26)), *curve((50 + m * r, y - 26), (50 + m * r * .95, y + 2), (50 + m * 2, y))), fill=W)
            d.line(P((50 + m * 6, y - 3), (50 + m * r * .72, y - 19)), fill=C, width=int(2.4 * N / 100))
here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ForgeAtlas", "Media")
one = Image.new("L", (64, 64), 0); one.paste(cell(gather).resize((56, 56), Image.LANCZOS), (4, 4))
Image.merge("RGBA", (Image.new("L", one.size, 255),) * 3 + (one,)).save(os.path.join(here, "GatherGlyph.tga"))
sheet = Image.new("L", (512, 64), 0)
for i, fn in enumerate((flight, dungeon, boat, way, book, marker, rare, treasure)):
    sheet.paste(cell(fn).resize((56, 56), Image.LANCZOS), (i * 64 + 4, 4))
out = Image.merge("RGBA", (Image.new("L", sheet.size, 255),) * 3 + (sheet,))
out.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ForgeAtlas", "Media", "LayerGlyphs.tga"))
