"""Where soldiers cannot walk in a town under attack: houses, shops and mosques at the first three stages.
v/bin/python v40/yollar.py <game folder> (after yikik_oyuna.py) -> data/akin_yollar.json; the named buildings and the wall are added by core/akin.gd"""
import sys, os, json, base64, numpy as np
os.chdir(os.path.dirname(os.path.abspath(__file__)) + '/..'); sys.path[:0] = ['v40']
from PIL import Image, ImageDraw; from scipy import ndimage as nd
import kent as C
G = sys.argv[1]; J = json.load(open('r/kent.json')); CELL = 12; out = []
A = json.load(open(G + '/data/akin.json'))['town']['around']; X0, Y0 = -1380 - A[0], -1560 - A[1]; W, H = (2760 + A[0] + A[2]) // CELL, (3120 + A[1] + A[3]) // CELL      # the field of the raid, in cells
TOP = json.load(open(G + '/data/akin_evler.json'))['top']; COAST = json.load(open(G + '/data/akin.json'))['town']['coast']; S = lambda u, v: C.scr(*C.warp(u, v))
for n in 1, 2, 3:
    im = np.asarray(Image.open(f'{G}/assets/map/akin/sehir_ev_{n}.png').convert('RGB'))[..., 0] > 0; px = im.shape[1] / 2760
    full = np.zeros((round((3120 + A[1] + A[3]) * px), round((2760 + A[0] + A[2]) * px)), np.float32); x, y = round(A[0] * px), round((TOP - Y0) * px); full[y:y + im.shape[0], x:x + im.shape[1]] = im
    g = np.asarray(Image.fromarray(full).resize((W, H), Image.BOX)) > .4
    m = Image.new('L', (W * 4, H * 4)); d = ImageDraw.Draw(m); e = 38
    for q in J['yards']:
        if 'mosque' in q and q['ks'] <= n:
            a, b, c, f = q['r']; d.polygon([((x - X0) / CELL * 4, (y - Y0) / CELL * 4) for x, y in (S(a + e, b + e), S(c - e, b + e), S(c - e, f - e), S(a + e, f - e))], fill=255)
    g = g | (np.asarray(m.resize((W, H), Image.BOX)) > 100)
    xs = X0 + (np.arange(W) + .5) * CELL; ys = Y0 + (np.arange(H) + .5) * CELL; shore = np.interp(xs, [p[0] for p in COAST], [p[1] for p in COAST]); g |= ys[:, None] > shore[None] + 6
    lab, k = nd.label(~g); size = np.bincount(lab.ravel()); size[0] = 0; shut = ~g & (lab != size.argmax()); g |= shut                      # a courtyard nobody can enter
    print(n, 'solid', g.mean().round(3), 'shut in', int(shut.sum())); out.append(base64.b64encode(np.packbits(g.ravel(), bitorder='little').tobytes()).decode())
    Image.fromarray((~g * 255).astype('uint8')).resize((W * 4, H * 4), 0).save(f'../my/yol{n}.png')
json.dump(dict(cell=CELL, columns=W, rows=H, stages=out), open(G + '/data/akin_yollar.json', 'w'), indent=1); print(os.path.getsize(G + '/data/akin_yollar.json'))
