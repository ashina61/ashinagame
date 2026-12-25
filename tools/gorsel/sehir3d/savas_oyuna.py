"""Savaş resimlerini oyuna koyar: python savas_oyuna.py <çizim klasörü> <assets/map/savas>
gedik.webp, sur yıkılınca değişen parçadır; yeri battle_film.gd GEDIK (alan 600 birim eninde)."""
import sys
import numpy as np
from PIL import Image, ImageFilter
src, out = sys.argv[1:3]
for n in ("meydan", "kusatma", "deniz"):
    Image.open(f"{src}/{n}.png").convert("RGB").save(f"{out}/{n}.webp", quality=86, method=6)
for n in ("er_%s", "agir_%s", "agir_%s_yon", "gemi_%s", "gemi_%s_yon"):
    for t in ("al", "mavi"):
        n_ = n % t
        Image.open(f"{src}/{n_}.png").convert("RGBA").save(f"{out}/{n_}.webp", quality=90, method=6)
a, b = (Image.open(f"{src}/{n}.png").convert("RGB") for n in ("kusatma", "kusatma_yikik"))
d = np.abs(np.asarray(a, int) - np.asarray(b, int)).max(-1) > 26
d = np.asarray(Image.fromarray((d * 255).astype("uint8")).filter(ImageFilter.MedianFilter(5))) > 0
k = a.width / 600
ys, xs = np.where(d)
print("değişen yer (oyun birimi):", [round(v / k) for v in (xs.min(), ys.min(), xs.max(), ys.max())], a.size)
x0, y0, w, h = (int(v) for v in (sys.argv[3].split(",") if len(sys.argv) > 3 else (270, 277, 337, 360)))
box = [round(v * k) for v in (x0, y0, x0 + w, y0 + h)]
m = Image.fromarray((d * 255).astype("uint8")).filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.GaussianBlur(4))
p = b.convert("RGBA"); p.putalpha(m); p.crop(box).save(f"{out}/gedik.webp", quality=88, method=6)
