"""Lays the spots painted by yama.sh into the pictures of the town: v/bin/python v40/yama.py (then oyuna.py zemin, siper, yikik_oyuna.py, yollar.py)"""
import os, re, glob, shutil, numpy as np
from PIL import Image
os.chdir(os.path.dirname(os.path.abspath(__file__)) + '/..'); T = open('v40/yama.sh').read()
V = dict(re.findall(r'\b([TYABCD]\d?)="?(-?\d+,-?\d+,-?\d+,-?\d+)', T)); BOX = {k: [float(v) for v in V[k].split(',')] for k in V}; SETS = {'1': 'A', '2': 'ABCD', '3': 'D'}
os.makedirs('r/yama/once', exist_ok=True)
for log in sorted(glob.glob('r/yama/*.tamam')):
    n = os.path.basename(log)[:-6]; k = n[-1]; home = 'r/yikik/' if n.startswith('yikik') else 'r/yer/'; w = BOX[('Y' if n.startswith('yikik') else 'T') + k]; old = f'r/yama/once/{n}.png'
    if not os.path.exists(old): shutil.copy(home + n + '.png', old)
    a = np.asarray(Image.open(old).convert('RGB')).astype(np.float32); h, W = a.shape[:2]; p = W / (w[2] - w[0]); far = []
    for i, s in enumerate(SETS[k]):
        q = BOX[s]; b = np.asarray(Image.open(f'r/yama/{n}_{i}.png').convert('RGB')).astype(np.float32); x0, y0, x1, y1 = [round(v) for v in ((q[0] - w[0]) * p, (q[1] - w[1]) * p, (q[2] - w[0]) * p, (q[3] - w[1]) * p)]
        y, x = np.mgrid[0:h, 0:W]; e = np.full(a.shape[:2], 1e9, np.float32)      # soft towards every edge that is not the edge of the strip
        for on, d in ((x0 > 0, x - x0), (x1 < W, x1 - x), (y0 > 0, y - y0), (y1 < h, y1 - y)): e = np.minimum(e, d) if on else e
        m = np.clip((e - 3) / 20, 0, 1)[..., None]; f = np.abs(a - b).mean(-1); far.append(round(float(f[(m[..., 0] > 0) & (m[..., 0] < 1)].mean()), 2)); a = a * (1 - m) + b * m
    Image.fromarray(a.clip(0, 255).astype('uint8')).save(home + n + '.png'); print(n, 'difference at the seams', far)
for f in sorted(glob.glob('r/yama/hizli/*.png')):
    n = os.path.basename(f); shutil.copy(f, ('r/yer/' if n[0] == 's' else 'r/yikik/' if n[0] == 'e' else 'r/boy/') + n)
