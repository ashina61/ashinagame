"""Açık denizdeki adacığı şehir zemininden keser: python adacik.py assets/map/city_ground.webp assets/map/savas/adacik.webp
Yeri deniz_yer.gd PIECE (şehir birimi); kıyıdan uzaklaştıkça saydamlaşır, denize dikişsiz oturur."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as N
a = Image.open(sys.argv[1]).convert("RGB")
k = a.width / 2760
a = np.asarray(a.crop((round(1781.8 * k), round(2705.8 * k), round(2281.7 * k), round(3025.6 * k)))).astype(float)
land = N.binary_opening(a[..., 0] > a[..., 2] * .95, iterations=2)
land = N.binary_fill_holes(N.binary_closing(land, iterations=4))
near, _ = N.label(N.binary_dilation(land, iterations=14))
land &= near == np.argmax(np.bincount(near.ravel())[1:]) + 1
h, w = land.shape
y, x = np.mgrid[:h, :w]
al = np.clip(1 - (N.distance_transform_edt(~land) - 10) / 46, 0, 1)
al = N.gaussian_filter(al * al * (3 - 2 * al) * np.clip(np.minimum.reduce([x, y, w - 1 - x, h - 1 - y]) / 14, 0, 1), 3)
al[land] = 1
Image.fromarray(np.dstack([a, al * 255]).astype("uint8"), "RGBA").save(sys.argv[2], quality=92, method=6, exact=True)
