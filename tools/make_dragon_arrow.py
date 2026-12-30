#!/usr/bin/env python3
"""Cuts the on-screen arrow's art out of the owner's picture (tools/art/dragon-compass.png) into the pieces
the addon moves on their own: the ring, the compass card (turns to true north), the arrow, the plate, the signs."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "..", "ForgeAtlas", "Media")
im = Image.open(os.path.join(HERE, "art", "dragon-compass.png")).convert("RGBA")
A = np.array(im).astype(float); H, W = A.shape[:2]
Y, X = np.mgrid[0:H, 0:W].astype(float); CX, CY = 325.0, 380.0
RR = np.hypot(X - CX, Y - CY); INNER = 163.0

def resize(img, w, h):                       # with the colour kept clean at see-through edges
    a = np.array(img).astype("float32"); al = a[..., 3:4] / 255; a[..., :3] *= al
    ch = np.stack([np.array(Image.fromarray(a[..., i]).resize((w, h), Image.LANCZOS)) for i in range(4)], -1)
    al = np.clip(ch[..., 3:4], 0, 255); rgb = np.where(al > 0.5, ch[..., :3] * 255 / np.maximum(al, 0.5), 0)
    return Image.fromarray(np.clip(np.concatenate([rgb, al], -1), 0, 255).round().astype("uint8"), "RGBA")
def mask(poly, soft=0.7):
    m = Image.new("L", (W * 4, H * 4)); ImageDraw.Draw(m).polygon([(x * 4, y * 4) for x, y in poly], fill=255)
    return np.array(m.resize((W, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(soft))).astype(float) / 255
def Z(pts): return [(70 + x / 3, 120 + y / 3) for x, y in pts]
def sample(src, x, y):                       # bilinear
    x = np.clip(x, 0, W - 2); y = np.clip(y, 0, H - 2); x0, y0 = x.astype(int), y.astype(int); fx, fy = (x - x0)[..., None], (y - y0)[..., None]
    return (src[y0, x0] * (1 - fx) + src[y0, x0 + 1] * fx) * (1 - fy) + (src[y0 + 1, x0] * (1 - fx) + src[y0 + 1, x0 + 1] * fx) * fy

# --- the ring, with the dragon and the gems; the trail and glow outside it are left behind
B = 262
gems = np.maximum.reduce([mask(Z(p)) for p in [
    [(15, 780), (193, 693), (330, 780), (193, 868)], [(1200, 783), (1335, 693), (1512, 783), (1335, 868)],
    [(765, 1215), (853, 1360), (765, 1532), (677, 1360)],
    [(247, 263), (345, 290), (440, 460), (355, 440), (328, 398), (268, 362)], [(1283, 263), (1185, 290), (1092, 460), (1175, 440), (1200, 398), (1262, 362)],
    [(247, 1300), (345, 1270), (440, 1102), (355, 1125), (328, 1165), (268, 1203)], [(1280, 1300), (1185, 1270), (1090, 1102), (1175, 1125), (1200, 1165), (1262, 1203)]]])
dragon = mask(Z([(436, 225), (470, 140), (520, 85), (640, 10), (670, 25), (690, 100), (690, 10), (840, 10), (850, 100), (870, 10), (915, 20), (1040, 90), (1090, 225), (870, 160), (870, 215), (800, 290), (765, 325), (725, 290), (660, 215), (650, 160)]))
disc = np.clip(221.5 - RR, 0, 1)
hole = np.clip(RR - INNER, 0, 1)
ring = A.copy()
TH = np.degrees(np.arctan2(CY - Y, X - CX)) % 360; sw = (TH > 188) & (TH < 262)            # where the trail washes over it: from the other side
ring[sw] = sample(A, 2 * CX - X[sw], Y[sw]); ring[..., 3] *= np.maximum.reduce([disc * hole, gems, dragon])
cut = Image.fromarray(ring.round().astype("uint8"), "RGBA").crop((int(CX - B), int(CY - B), int(CX + B), int(CY + B)))
resize(cut, 256, 256).save(os.path.join(OUT, "Dragon_Ring.tga"))

# --- the compass card: what the arrow, its trail and the ring's gems hide is filled from its clean side
K = 176; y, x = np.mgrid[-K:K, -K:K].astype(float); x += .5; y += .5; r = np.hypot(x, y); th = np.degrees(np.arctan2(-y, x)) % 360
sx, sy = x.copy(), y.copy()
def flip(lo, hi, fx, fy):
    m = (th > lo) & (th < hi); sx[m] = x[m] * fx; sy[m] = y[m] * fy
flip(12, 78, -1, 1)                          # north-east from north-west
flip(192, 258, -1, 1)                        # south-west from south-east
card = sample(A, CX + sx, CY + sy)
inner = 107.0; mid = sample(A, CX + sx, CY + sy)
band = (r > 100) & (r < 108) & (((th > 105) & (th < 165)) | ((th > 285) & (th < 345)))
base = np.median(mid[band][:, :3], axis=0)
glow = np.clip(1 - r / 115, 0, 1)[..., None]; fill = base * (0.92 + 0.05 * glow) + np.array([10, 30, 48]) * glow
for rad, w, s in [(82, 0.9, .55), (113, 1.1, .8)]:
    line = np.clip(1 - abs(r - rad) / w, 0, 1)[..., None] * s; fill = fill * (1 - line) + np.array([95, 190, 250]) * line
t = np.clip((r - inner) / 4, 0, 1)[..., None]; rgb = fill * (1 - t) + card[..., :3] * t
sp = np.zeros((2 * K, 2 * K))                # the four points
for q in range(4):
    c, s = [(0, 1), (1, 0), (0, -1), (-1, 0)][q]; along = x * c - y * s; side = abs(-y * c - x * s) if False else abs(x * s + y * c)
    sp = np.maximum(sp, np.clip(7.5 * (113 - along) / 30 - side, 0, 1) * np.clip((along - 82) / 1.5, 0, 1) * 0.75)
rgb = rgb * (1 - sp[..., None]) + np.array([75, 165, 235]) * sp[..., None]
def pure(lo, hi): return (th > lo) & (th < hi) & (r > 113)
# the ring's gem points and the dragon's chin reach in at the rim: a plain rim in their place, the same all round
rim = r > 143
clean = rim & (((th > 104) & (th < 120)) | ((th > 285) & (th < 300)))
for rr in range(143, K):
    m = (r >= rr) & (r < rr + 1); c = m & clean
    if c.any(): rgb[m] = np.median(rgb[c], axis=0)
al = np.clip(INNER + 5 - r, 0, 1) * 255
img = Image.fromarray(np.clip(np.concatenate([rgb, al[..., None]], -1), 0, 255).round().astype("uint8"), "RGBA")
resize(img, 256, 256).save(os.path.join(OUT, "Dragon_Card.tga"))

# --- the arrow, turned to point up, with a gold glow of its own
m = mask(Z([(1046, 474), (440, 775), (606, 823), (602, 852), (576, 868), (574, 912), (517, 1017), (674, 967), (680, 943), (716, 933), (767, 1098)]))
arr = A.copy(); arr[..., 3] *= m; arr = Image.fromarray(arr.round().astype("uint8"), "RGBA")
g = np.array(Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(5))).astype(float)
halo = np.zeros_like(A); halo[..., :3] = (255, 205, 95); halo[..., 3] = np.clip(g * 1.0, 0, 255) * 0.75
halo = Image.fromarray(halo.round().astype("uint8"), "RGBA"); halo.alpha_composite(arr)
px, py, R = 322, 378, 128
big = halo.crop((px - 200, py - 200, px + 200, py + 200)).rotate(44.2, Image.BICUBIC).crop((200 - R, 200 - R, 200 + R, 200 + R))
big.save(os.path.join(OUT, "Dragon_Arrow.tga"))

# --- the plate, its words wiped; its right end starts at 500. Laid at half size on 512 x 256
pl = A.copy(); pl[..., 3] *= np.clip(RR - 214, 0, 1)
pl[(X < 575) & (gems > 0.02)] = 0
yy = slice(322, 442)
def bed(row):
    seg = pl[row, 640:1190, :3]; return np.median(seg[seg.sum(1) < 130], axis=0)
top, low = np.median([bed(r) for r in range(318, 330)], axis=0), np.median([bed(r) for r in range(432, 444)], axis=0)
for row in range(yy.start, yy.stop):
    base = top + (low - top) * (row - yy.start) / (yy.stop - yy.start)
    lo, hi = (584, 1200) if 330 < row < 430 else (640, 1120)
    pl[row, lo:hi, :3] = base; pl[row, lo:hi, 3] = 255
pl[(X < 505) & (Y < 192)] = 0
out = (Y < 262) | (Y > 498); pl[..., 3] = np.where(out, np.clip((pl[..., 3] - 150) * 255 / 105, 0, 255), pl[..., 3])      # the soft glow round the wings
sheet = Image.new("RGBA", (512, 256)); sheet.alpha_composite(resize(Image.fromarray(pl.round().astype("uint8"), "RGBA").crop((500, 180, 1276, 580)), 388, 200))
sheet.save(os.path.join(OUT, "Dragon_Plate.tga"))

# --- the signs: a rare's skull, a flight master's wings, a place
signs = Image.new("RGBA", (256, 64))
for i, (box, seat) in enumerate([((588, 331, 638, 381), 1), ((441, 144, 492, 195), 0), ((588, 386, 638, 436), 1)]):
    c = np.array(im.crop(box)).astype(float)
    if seat: lum = c[..., :3].max(-1); c[..., 3] = np.clip((lum - 60) * 2.2, 0, 255)      # lifted off the dark plate
    else: c[..., 3] = np.clip((c[..., 3] - 110) * 255 / 145, 0, 255)
    signs.paste(resize(Image.fromarray(c.round().astype("uint8"), "RGBA"), 64, 64), (i * 64, 0))
signs.save(os.path.join(OUT, "Dragon_Signs.tga"))

if len(sys.argv) > 1:
    M = lambda n: Image.open(os.path.join(OUT, "Dragon_" + n + ".tga")).convert("RGBA")
    o = Image.new("RGBA", (1400, 560), (40, 60, 40, 255)); s = 524 / 524
    P = M("Plate").crop((0, 0, 388, 200)).resize((776, 400), Image.LANCZOS); o.alpha_composite(P, (450, 80))
    ci = M("Card").rotate(-30, Image.BICUBIC).resize((352, 352), Image.LANCZOS); o.alpha_composite(ci, (275 - 176, 280 - 176))
    ar = M("Arrow").rotate(20, Image.BICUBIC); o.alpha_composite(ar, (275 - 128, 280 - 128))
    o.alpha_composite(M("Ring").resize((524, 524), Image.LANCZOS), (275 - 262, 280 - 262)); o.alpha_composite(M("Signs"), (1130, 490)); o.save(sys.argv[1])
