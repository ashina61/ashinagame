"""Eşkıya askerleri: mavi takımın resimlerinden, mavi kumaşı yıpranmış koyu kahveye çevirerek.
python eskiya_renk.py <assets/map/savas>  ->  er_eskiya.webp, agir_eskiya.webp"""
import sys
import numpy as np
from PIL import Image
for kind in ("er", "agir"):
    a = np.asarray(Image.open(f"{sys.argv[1]}/{kind}_mavi.webp").convert("RGBA")).astype(float) / 255
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    top, low = a[..., :3].max(-1), a[..., :3].min(-1)
    sat = (top - low) / np.maximum(top, 1e-3)
    blue = np.clip((b - r) * 6, 0, 1) * np.clip(sat * 3, 0, 1)
    blue = np.maximum(blue, np.clip((g - np.maximum(r, b)) * 8, 0, 1) * np.clip(sat * 3, 0, 1))      # the green too
    white = np.clip((low - .55) * 4, 0, 1) * (1 - blue)
    light = top * .5 + low * .5
    cloth = np.stack([light * .62, light * .44, light * .32], -1)
    rag = a[..., :3] * np.array([.50, .43, .36])
    out = a.copy()
    out[..., :3] = a[..., :3] * (1 - blue - white)[..., None] + cloth * blue[..., None] + rag * white[..., None]
    Image.fromarray((np.clip(out, 0, 1) * 255).astype("uint8")).save(f"{sys.argv[1]}/{kind}_eskiya.webp", quality=90, method=6)
