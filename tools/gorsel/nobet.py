#!/usr/bin/env python3
"""The small sheet of the strongholds on the world map: assets/map/dunya/nobet.webp.

Cut from the battle pictures (assets/map/savas): janissaries and musketeers walking and standing,
seen from the front and from behind, and two ships in seven courses. The red of the ships' cloth
is bleached, for the flag they fly is the alliance's own and drawn by the game (scripts/world_fort.gd).
"""
import os
import numpy as np
from PIL import Image

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/map/")
MAN, SHIP = (88, 84), (224, 176)
out = Image.new("RGBA", (SHIP[0] * 7, MAN[1] * 2 + SHIP[1] * 2))
for y, (sheet, row) in enumerate((("er_al", 1), ("er_al_arka", 1))):
    a = Image.open(D + "savas/%s.webp" % sheet).convert("RGBA")
    for x in range(7):
        c = a.crop((x * 176, row * 168, x * 176 + 176, row * 168 + 168)).resize(MAN, Image.LANCZOS)
        out.paste(c, (x * MAN[0], y * MAN[1]))
    for x in range(7):
        c = a.crop((x * 176, 3 * 168, x * 176 + 176, 4 * 168)).resize(MAN, Image.LANCZOS)
        out.paste(c, ((x + 7) * MAN[0], y * MAN[1]))
ships = Image.open(D + "savas/gemi_al_yon.webp").convert("RGBA")
for y, row in enumerate((2, 4)):      # kadırga, baştarda
    for x in range(7):
        c = np.asarray(ships.crop((x * 256, row * 224, x * 256 + 256, row * 224 + 224))).astype(np.float32)
        r, g, b = c[..., 0], c[..., 1], c[..., 2]
        cloth = np.clip((r - np.maximum(g, b) * 1.45) / 60.0, 0, 1) * (np.arange(c.shape[0])[:, None] < c.shape[0] * 0.62)
        pale = np.clip(r * 1.04, 0, 255)
        for i, k in enumerate((1.0, 0.94, 0.82)):
            c[..., i] = c[..., i] * (1 - cloth) + pale * k * cloth
        im = Image.fromarray(c.clip(0, 255).astype("uint8")).resize(SHIP, Image.LANCZOS)
        out.paste(im, (x * SHIP[0], MAN[1] * 2 + y * SHIP[1]))
out.save(D + "dunya/nobet.webp", quality=90, method=6)
print(out.size)
