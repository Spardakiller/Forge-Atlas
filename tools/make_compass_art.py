"""Draws the arrow's small compass (Plan.lua): the big compass's runes and tick marks turn to mush at
44 units, so the small one is plain. Shaded grey, tinted in game with SetVertexColor.
Run: python3 tools/make_compass_art.py -> ForgeAtlas/Media/Guide_*.tga (128x128, 32-bit)."""
import math, os
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ForgeAtlas", "Media")
N, C = 1024, 512

def disc(r):
    m = Image.new("L", (N, N), 0); ImageDraw.Draw(m).ellipse([C - r, C - r, C + r, C + r], fill=255); return m
def save(grey, alpha, name):
    im = Image.merge("RGBA", (grey, grey, grey, alpha)).resize((128, 128), Image.LANCZOS); im.save(os.path.join(OUT, name))

# the bezel: a rounded metal ring, lit from the top left, with a dark line on each edge
ring = ImageChops.subtract(disc(440), disc(330))
light = Image.linear_gradient("L").resize((N, N)).rotate(-45, expand=False, fillcolor=128)
light = light.point(lambda v: int(235 - v * 0.43))
mid = ImageChops.subtract(disc(418), disc(352)).filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v * 0.24))
shade = ImageChops.add(light, mid)
for a, b in ((440, 424), (346, 330)):
    shade.paste(38, mask=ImageChops.subtract(disc(a), disc(b)))
save(shade, ring, "Guide_Bezel.tga")

# the dial: near black, a little lighter in the middle, one fine ring
dial = Image.new("L", (N, N), 16); glow = disc(210).filter(ImageFilter.GaussianBlur(110)).point(lambda v: int(v * 0.14))
dial = ImageChops.add(dial, glow)
dial.paste(70, mask=ImageChops.subtract(disc(300), disc(290)))
save(dial, disc(336), "Guide_Dial.tga")

# four gems, each in a dark setting, cut in four facets
g, a = Image.new("L", (N, N), 0), Image.new("L", (N, N), 0)
dg, da = ImageDraw.Draw(g), ImageDraw.Draw(a)
for k in range(4):
    t = math.radians(90 * k); x, y = C + 385 * math.sin(t), C - 385 * math.cos(t)
    def at(w, h): return [(x, y - h), (x + w, y), (x, y + h), (x - w, y)]
    long, wide = (104, 72) if k % 2 == 0 else (72, 104)
    da.polygon(at(wide, long), fill=255); dg.polygon(at(wide, long), fill=26)
    p = at(wide - 20, long - 24)
    for i, v in enumerate((205, 120, 165, 255)): dg.polygon([p[i], p[(i + 1) % 4], (x, y)], fill=v)
save(g, a, "Guide_Gems.tga")
print("done")
