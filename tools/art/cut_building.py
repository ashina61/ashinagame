"""Gemini'den gelen macenta arka planlı bina görselini oyuna hazırlar.

- Macentayı saydamlaştırır, kenardaki pembe yansımayı temizler.
- Taş temelin sol/sağ köşelerini bulur, binayı 512x512 tuvale oturtur:
  temel 360 px genişliğinde, köşeleri y=372'de, ortası x=256'da
  (oyunun 180/256 ve 186/256 kuralının 2 katı).

Kullanım: python3 tools/art/cut_building.py girdi.jpg cikti.png
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = 512
FOOT_W, ANCHOR_Y = 360, 372


def cut(src: str, dst: str) -> None:
    im = np.asarray(Image.open(src).convert("RGB"), np.float32) / 255
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    m = np.minimum(r, b) - g                       # macentalık
    alpha = 1 - np.clip((m - 0.22) / 0.3, 0, 1)
    a_img = Image.fromarray((alpha * 255).astype(np.uint8), "L").filter(ImageFilter.MinFilter(3))
    alpha = np.asarray(a_img, np.float32) / 255
    spill = np.clip(m, 0, None) * np.clip(1.5 - alpha, 0, 1)
    rgb = im.copy()
    rgb[..., 0] -= spill
    rgb[..., 2] -= spill
    rgb = np.clip(rgb, 0, 1)
    solid = alpha > 0.5
    ys, xs = np.nonzero(solid)
    left, right = xs.min(), xs.max()
    # köşe yüksekliği: en sol ve en sağ sütundaki dolu piksellerin ortası
    yl = np.median(ys[xs <= left + 3])
    yr = np.median(ys[xs >= right - 3])
    corner_y = (yl + yr) / 2
    cx = (left + right) / 2
    scale = FOOT_W / (right - left)
    rgba = Image.fromarray((np.dstack([rgb, alpha]) * 255).astype(np.uint8), "RGBA")
    w, h = rgba.size
    rgba = rgba.resize((round(w * scale), round(h * scale)), Image.LANCZOS)
    canvas = Image.new("RGBA", (OUT, OUT))
    canvas.alpha_composite(rgba, (round(OUT / 2 - cx * scale), round(ANCHOR_Y - corner_y * scale)))
    canvas.save(dst)
    top = np.nonzero(np.asarray(canvas)[..., 3].max(1) > 0)[0]
    print(f"{dst}: temel {right - left}px -> {FOOT_W}, köşe y={corner_y:.0f}, dolu satırlar {top.min()}-{top.max()}")


if __name__ == "__main__":
    cut(sys.argv[1], sys.argv[2])
