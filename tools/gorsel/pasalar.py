"""Paşa portreleri: asker ve danışman çizimlerinden, kumaşı ve sakalı değişmiş yuvarlak madalyonlar.
Kullanım: python3 tools/gorsel/pasalar.py  ->  assets/ui/pasalar/<kim>.webp (256x256)"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, colorsys, os
KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
N = 256
# kim: çizim, baş çevresindeki kare (x, y, en), ayna, kumaş rengi kayması, sakal (0 kara .. 1 ak), madalyon rengi
KIM = {
    "kartal": ("units/sipahi", (30, 4, 200), 0, .58, .0, (38, 58, 84)),
    "poyraz": ("ui/characters/kaptan_boy", (128, 0, 262), 1, .0, .0, (24, 84, 92)),
    "demirdoven": ("units/topcu", (52, 6, 190), 1, .42, .0, (96, 56, 30)),
    "kaplan": ("units/deli", (34, 0, 196), 0, .0, .0, (110, 34, 32)),
    "barut": ("units/humbaraci", (44, 2, 186), 1, .30, .0, (64, 60, 52)),
    "sessiz": ("units/tufekci", (44, 0, 176), 0, .52, .25, (38, 58, 62)),
    "molla": ("ui/advisor_muderris", (34, 2, 186), 1, .16, .0, (56, 70, 44)),
    "kalem": ("ui/advisor_reisulkuttap", (36, 0, 188), 1, .62, .0, (96, 48, 34)),
    "celik": ("ui/advisor_serasker", (34, 0, 214), 1, .37, .0, (34, 66, 48)),
    "aksakal": ("units/cerrah", (18, 0, 178), 0, .50, .0, (84, 70, 40)),
    "tuglu": ("units/yeniceri", (34, 0, 206), 1, .60, .35, (30, 50, 92)),
    "defter": ("ui/advisor_kethuda", (52, 0, 180), 0, .46, .45, (30, 78, 74)),
}

def renk(a, kay, ak):
    rgb = np.asarray(a)[..., :3].astype(float) / 255
    mx, mn = rgb.max(-1), rgb.min(-1)
    v, s = mx, np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    d = np.maximum(mx - mn, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6
    # Ten ve altın (turuncu-sarı) kalır; kırmızı, yeşil, mavi, mor kumaş boyanır.
    kirmizi = np.clip((.030 - np.minimum(h, 1 - h)) / .018, 0, 1) * np.clip((s - .60) / .12, 0, 1)
    soguk = np.clip((h - .24) / .05, 0, 1) * np.clip((.95 - h) / .02, 0, 1) * np.clip((s - .12) / .1, 0, 1)
    kumas = np.maximum(kirmizi, soguk)
    if kay == 0: kumas = kumas * 0
    kumas = np.asarray(Image.fromarray((kumas * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(.8))).astype(float) / 255
    h2 = np.full_like(h, kay)
    i = np.floor(h2 * 6) % 6; f = h2 * 6 - np.floor(h2 * 6); s2 = s * .66
    p, q, t = v * (1 - s2), v * (1 - f * s2), v * (1 - (1 - f) * s2)
    yeni = np.stack([np.choose(i.astype(int), [v, q, p, p, t, v]), np.choose(i.astype(int), [t, v, v, q, p, p]), np.choose(i.astype(int), [p, p, t, v, v, q])], -1)
    out = rgb * (1 - kumas[..., None]) + yeni * kumas[..., None]
    if ak:
        # Kırlaşan bıyık ve sakal: baştaki koyu, renksiz kıllar.
        H, W = v.shape; yy, xx = np.mgrid[0:H, 0:W] / float(H)
        yer = np.clip(1 - ((xx - .50) / .24) ** 2 - ((yy - .50) / .2) ** 2, 0, 1) ** .5
        kil = np.clip((.42 - v) / .2, 0, 1) * np.clip((.75 - s) / .2, 0, 1) * yer * ak
        out = out + kil[..., None] * (np.array([.62, .60, .57]) - out)
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype('uint8'))

def madalyon(kim):
    yol, (x, y, en), ayna, kay, ak, zemin = KIM[kim]
    B = N * 3
    a = Image.open(f'{KOK}/assets/{yol}.webp').convert('RGBA')
    kare = Image.new('RGBA', (en, en)); kare.paste(a, (-x, -y))
    kare = kare.resize((B, B), Image.LANCZOS)
    alfa = kare.split()[3]
    yuz = renk(kare, kay, ak); yuz.putalpha(alfa)
    if ayna: yuz = yuz.transpose(Image.FLIP_LEFT_RIGHT)
    yy, xx = np.mgrid[0:B, 0:B] / float(B)
    isik = np.clip(1.5 - 1.35 * np.hypot(xx - .36, yy - .30), .35, 1.5)
    arka = Image.fromarray(np.clip(isik[..., None] * np.array(zemin), 0, 255).astype('uint8')).convert('RGBA')
    gol = Image.new('RGBA', (B, B)); gol.paste((0, 0, 0, 120), (18, 14), yuz.split()[3]); arka = Image.alpha_composite(arka, gol.filter(ImageFilter.GaussianBlur(14)))
    ic = int(B * .90); of = (B - ic) // 2
    yz = Image.new('RGBA', (B, B)); yz.paste(yuz.resize((ic, ic), Image.LANCZOS), (of, B - ic - int(B * .03)))
    arka = Image.alpha_composite(arka, yz)
    m = Image.new('L', (B, B)); ImageDraw.Draw(m).ellipse((26, 26, B - 26, B - 26), fill=255)
    out = Image.new('RGBA', (B, B)); out.paste(arka, (0, 0), m)
    d = ImageDraw.Draw(out)
    for r, en_, c in [(8, 10, (52, 30, 14)), (16, 22, (214, 164, 72)), (22, 8, (250, 220, 140)), (36, 6, (92, 56, 20))]:
        d.ellipse((r, r, B - r, B - r), outline=c + (255,), width=en_)
    return out.resize((N, N), Image.LANCZOS)

if __name__ == '__main__':
    hepsi = []
    for kim in KIM:
        o = madalyon(kim); o.save(f'{KOK}/assets/ui/pasalar/{kim}.webp', quality=90, method=6); hepsi.append(o)
    if os.environ.get('BAK'):
        W = Image.new('RGB', (6 * 260, 2 * 260), (240, 228, 200))
        for i, o in enumerate(hepsi): W.paste(o, (i % 6 * 260, i // 6 * 260), o)
        W.save(os.environ['BAK'])
