"""What the moving sea needs (scripts/water.gdshaderinc): v/bin/python v40/su.py <game folder>  (after oyuna.py zemin)
assets/map/su_dalga.png  a tile of soft noise: r height, g b its slope, a small bubbles
assets/map/su_kiyi.png   over the whole ground: r how much of a spot is sea, g how far the shore is (1 = 160 units)"""
import sys, numpy as np
from PIL import Image; from scipy import ndimage as nd
G = sys.argv[1]; N = 512; R = np.random.default_rng(7)
def noise(s, sx=1.): a = nd.gaussian_filter(R.standard_normal((N, N)), (s, s * sx), mode='wrap'); return a / a.std()
def even(a): r = np.argsort(np.argsort(a.ravel())).reshape(a.shape) / a.size; return r                    # every value as often as the next
h = noise(34, 1.5) * .9 + noise(15, 1.6) * .55 + noise(6.5, 1.7) * .28; h = even(h) * .5 + (h - h.min()) / (h.max() - h.min()) * .5
gy = np.roll(h, -1, 0) - np.roll(h, 1, 0); gx = np.roll(h, -1, 1) - np.roll(h, 1, 1); s = lambda g: np.clip(.5 + g / g.std() * .16, 0, 1)
P = R.random((900, 2)) * N; y, x = np.mgrid[0:N, 0:N]; d = np.full((2, N, N), 1e9)
for py, px in P:
    dy, dx = np.abs(y - py), np.abs(x - px); q = np.hypot(np.minimum(dy, N - dy), np.minimum(dx, N - dx)); d[1] = np.minimum(d[1], np.maximum(q, d[0])); d[0] = np.minimum(d[0], q)
b = np.clip(1 - (d[1] - d[0]) / 7, 0, 1) * .6 + even(noise(9)) * .4
Image.fromarray((np.stack([h, s(gx), s(gy), nd.gaussian_filter(b, .7, mode='wrap')], -1) * 255).round().astype('uint8')).save(G + '/assets/map/su_dalga.png', optimize=True)
im = Image.open(sys.argv[2] if len(sys.argv) > 2 else G + '/assets/map/city_ground.webp').convert('RGB'); W, H = 690, 780; a = np.asarray(im.resize((W * 2, H * 2), Image.BOX)).astype(float) / 255
sea = (a[..., 2] - a[..., 0] > .06); sea[:H] = False; lab, _ = nd.label(sea); n = np.bincount(lab.ravel()); n[0] = 0; sea = lab == n.argmax()
sea = nd.binary_closing(np.pad(sea, 40, 'edge'), iterations=14)[40:-40, 40:-40]                         # ships, boats and piers lie on water
u = 2760 / (W * 2); far = nd.distance_transform_edt(np.pad(sea, ((0, 400), (400, 400)), 'edge'))[:-400, 400:-400] * u; o = np.stack([nd.gaussian_filter(sea.astype(float), 2.), np.clip(nd.gaussian_filter(far, 2) / 160, 0, 1), 0 * far], -1)
o = o[::2, ::2]; Image.fromarray((o * 255).round().astype('uint8')).save(G + '/assets/map/su_kiyi.png', optimize=True); print(o.shape, sea.mean())
