"""The town in ruins into the game (after yikik.sh): v/bin/python v40/yikik_oyuna.py <game folder>
assets/map/akin/sehir_yikik.webp  every house fallen, from y -1270 to 1070 of the town
assets/map/akin/sehir_ev_1..3.png which house drew each point at the first three stages (red + 200 green, 0 = none)
data/akin_evler.json              each house by that number, less one: [middle x, foot y, width, height, first stage]"""
import sys, os, json, numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__)) + '/..')
from PIL import Image; from scipy import ndimage as nd
G = sys.argv[1]; J = json.load(open('r/kent.json')); T = [(-1270, -420), (-440, 330), (310, 1070)]; Y0, Y1 = -1270, 1070; X0 = -1380
def join(names, mode):
    im = [np.asarray(Image.open(f'r/yikik/{f}.png').convert('RGB')) for f in names]; px = im[0].shape[1] / 2760; out = np.zeros((round((Y1 - Y0) * px), im[0].shape[1], 3), np.float32)
    for a, (y, _) in zip(im, T):
        y = round((y - Y0) * px); h = min(a.shape[0], out.shape[0] - y); a = a[:h].astype(np.float32); k = 20 * px
        w = np.ones(h) if y == 0 else np.clip(np.arange(h) / k, 0, 1) if mode == 'soft' else (np.arange(h) >= k / 2) * 1.; w = w[:, None, None]; out[y:y + h] = out[y:y + h] * (1 - w) + a * w
    return out.clip(0, 255).astype('uint8'), px
a, px = join(['yikik1', 'yikik2', 'yikik3'], 'soft'); Image.fromarray(a).resize((2712, round(a.shape[0] * 2712 / a.shape[1])), Image.LANCZOS).save(f'{G}/assets/map/akin/sehir_yikik.webp', quality=86, method=6)
many = len(J['houses']) + len(J['harbour']); info = [None] * many
for n in 1, 2, 3:
    m, px = join([f'ev{n}{k}' for k in (1, 2, 3)], 'hard'); q = m[..., 0].astype(int) + m[..., 1].astype(int) * 200; q[(q > many) | (m[..., 0] > 200) | (m[..., 0] == 0)] = 0
    for i, s in enumerate(nd.find_objects(q, many)):
        if s is None or (q[s] == i + 1).sum() < 130 * px * px: q[q == i + 1] = 0; continue
        y, x = s; info[i] = [round(X0 + (x.start + x.stop) / 2 / px), round(Y0 + y.stop / px), round((x.stop - x.start) / px), round((y.stop - y.start) / px), info[i][4] if info[i] else n]
    o = np.zeros((*q.shape, 3), 'uint8'); o[..., 0] = np.where(q > 0, (q - 1) % 200 + 1, 0); o[..., 1] = np.where(q > 0, (q - 1) // 200, 0); Image.fromarray(o).save(f'{G}/assets/map/akin/sehir_ev_{n}.png', optimize=True)
    print(n, 'houses seen', len(np.unique(q)) - 1, 'share', (q > 0).mean())
rows = [json.dumps(i or [0, 0, 0, 0, 9]) for i in info]
open(f'{G}/data/akin_evler.json', 'w').write('{\n "top": %d,\n "bottom": %d,\n "houses": [\n  %s\n ]\n}\n' % (Y0, Y1, ',\n  '.join(', '.join(rows[i:i + 8]) for i in range(0, many, 8)))); print(many, sum(1 for i in info if i))
