"""Billows of smoke for the battles: python3 tools/gorsel/duman.py  ->  assets/map/savas/duman.webp
Four clouds in a row, white and lit from the upper left; the game tints them (scripts/ui/war_air.gd)."""
import sys
import numpy as np
from PIL import Image

N, CELL = 4, 192
out = Image.new("RGBA", (N * CELL, CELL))
rng = np.random.default_rng(1453)
yy, xx = np.mgrid[0:CELL, 0:CELL].astype(float)
c = CELL / 2


def noise(cells):
    big = CELL * 3 // 2
    g = Image.fromarray((rng.random((cells * 3 // 2, cells * 3 // 2)) * 255).astype(np.uint8)).resize((big, big), Image.BICUBIC)
    g = g.rotate(rng.uniform(10, 80), Image.BICUBIC).crop((CELL // 4, CELL // 4, CELL // 4 + CELL, CELL // 4 + CELL))
    return np.asarray(g).astype(float) / 255


def cloud():
    """Billows: round tops with creases between them."""
    f = np.zeros((CELL, CELL))
    for cells, much in ((5, .46), (9, .30), (16, .16), (30, .08)):
        f += much * np.sqrt(np.abs(noise(cells) * 2 - 1))
    return f


for k in range(N):
    f = cloud()
    r = np.hypot(xx - c + (noise(4) - .5) * 70, yy - c + (noise(4) - .5) * 70) / (CELL * .40)
    d = np.clip(1.18 - r + (f - .60) * 1.1, 0, 1.3)
    lit = f - np.roll(np.roll(f, 5, 0), 5, 1)      # brighter where it falls away towards the light
    tone = np.clip(.80 + lit * .95 - (yy - c) / CELL * .30 - (xx - c) / CELL * .12, .42, 1)
    a = np.clip(d * 1.1, 0, 1) ** 1.5 * np.clip((CELL * .49 - np.hypot(xx - c, yy - c)) / (CELL * .16), 0, 1)
    out.paste(Image.fromarray(np.dstack([tone * 255] * 3 + [a * 255]).astype(np.uint8), "RGBA"), (k * CELL, 0))
out.save(sys.argv[1] if len(sys.argv) > 1 else "assets/map/savas/duman.webp", quality=88)
