"""Mavna'nın birlik resmi: kalın gövdeli kadırga, güvertesinde iki top, koyu yeşil yelken.
Levazım Gemisi eski Mavna resmini (fıçılı yük gemisi) kullanır. Çalıştır: python3 tools/gorsel/mavna_resmi.py"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

U = "assets/units/"
ship = Image.open(U + "kadirga.webp").convert("RGBA")
gun = Image.open(U + "sahi.webp").convert("RGBA")

# Sail: cream to deep green, shadows kept. The sail is the pale part above the deck.
a = np.asarray(ship).astype(float)
rgb, al = a[..., :3], a[..., 3:]
yy = np.arange(a.shape[0])[:, None]
sail = (rgb.mean(-1) > 112) & (al[..., 0] > 200) & (yy < 166)
sail = nd.binary_opening(sail, iterations=2)
names, _ = nd.label(sail)
sail = names == np.bincount(names[names > 0]).argmax()
sail = nd.binary_dilation(nd.binary_fill_holes(nd.binary_closing(sail, iterations=4)), iterations=1)
pale = nd.gaussian_filter(sail.astype(float), 0.8)
light = (rgb.mean(-1) / 215.0)[..., None]
green = np.clip(light ** 1.1 * np.array([66, 122, 88]), 0, 255)
rgb = rgb * (1 - pale[..., None]) + green * pale[..., None]
ship = Image.fromarray(np.concatenate([rgb, al], -1).astype("uint8"))

box = gun.getbbox()
gun = gun.crop(box)
out = Image.new("RGBA", ship.size)
out.alpha_composite(ship)
for x, wide in ((74, 50), (124, 56)):
    g = gun.resize((wide, round(gun.height * wide / gun.width)), Image.LANCZOS)
    out.alpha_composite(g, (x, 178 - g.height))
hull = ship.copy()
m = np.asarray(hull).copy()
m[:170, :, 3] = 0                      # the rail stands before the wheels
out.alpha_composite(Image.fromarray(m))
# a stouter hull: a little wider and lower than the galley
b = out.getbbox()
c = out.crop(b)
c = c.resize((244, round(c.height * 244 / c.width * 0.95)), Image.LANCZOS)
end = Image.new("RGBA", (256, 256))
end.alpha_composite(c, (6, 246 - c.height))
end.save(U + "mavna.webp", quality=92, method=6)
