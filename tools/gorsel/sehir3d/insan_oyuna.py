"""Every picture with people in it into the game (after insanlar.sh): v/bin/python v40/insan_oyuna.py <game folder>; then eskiya_renk.py"""
import sys, os, numpy as np
from PIL import Image; from scipy import ndimage as nd
CELL = dict(er=(176, 168), agir=(288, 176), halk=(112, 128), eylem=(128, 150), asker=(112, 144), isci=(128, 144), isgalci=(128, 168))
def tidy(im, name):
    """A hoof or a tray that reaches over the edge of its cell leaves a crumb in the next one: sweep it out."""
    size = CELL.get(name.split('_')[0]); a = np.array(im); n = 0
    if size is None: return im
    for y in range(0, a.shape[0], size[1]):
        for x in range(0, a.shape[1], size[0]):
            c = a[y:y + size[1], x:x + size[0]]; m, k = nd.label(c[..., 3] > 12, np.ones((3, 3)))
            if k < 2: continue
            big = np.bincount(m.ravel()); big[0] = 0; rim = set(np.unique(np.r_[m[0], m[-1], m[:, 0], m[:, -1]])) - {0}
            for i in rim:
                if big[i] < big.max() * .08: c[m == i] = 0; n += 1
    print(name, 'crumbs', n); return Image.fromarray(a)
os.chdir(os.path.dirname(os.path.abspath(__file__)) + '/..'); G = sys.argv[1] + '/assets/map/'
for src, to in (('sav2', 'savas'), ('insan2', 'halk')):
    for f in sorted(os.listdir('r/' + src)):
        n = f[:-4]; dst = G + ('kusatma/asker' if n == 'isgalci' else f'{to}/{n}') + '.webp'; tidy(Image.open(f'r/{src}/{f}').convert('RGBA'), n).save(dst, quality=90, method=6); print(dst.split('map/')[1], os.path.getsize(dst) // 1024, 'KB')
