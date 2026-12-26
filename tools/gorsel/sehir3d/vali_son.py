# The pictures of the governor's page from arma.py's renders: vali_son.py <render dir> <game dir>/assets/ui/vali
import sys, os
from PIL import Image, ImageEnhance, ImageFilter
src, dst = sys.argv[1:3]; os.makedirs(dst, exist_ok=True)
load = lambda n: Image.open(f"{src}/{n}.png").convert("RGBA")
box = lambda a: a.getchannel("A").point(lambda v: 255 * (v > 12)).getbbox()
coins = box(load("agir"))                       # the three heaps of coins keep their size to one another
for n in ("ekmek", "ambar", "asker", "altin_sandik", "hafif", "orta", "agir"):
    a = load(n)
    b = box(a)
    if n in ("hafif", "orta", "agir"):
        c = (b[0] + b[2]) // 2; w = (coins[2] - coins[0]) * (.62 if n == "hafif" else .84 if n == "orta" else 1); b = (round(c - w / 2), b[1], round(c + w / 2), b[3])
    a = a.crop(b); s = min((250 if n[0] == "a" and n[1] == "l" else 184) / max(a.size), 1.2)
    a = a.resize((round(a.width * s), round(a.height * s)), Image.LANCZOS)
    a = Image.merge("RGBA", (*ImageEnhance.Contrast(ImageEnhance.Color(a.convert("RGB")).enhance(1.15)).enhance(1.12).split(), a.getchannel("A"))).filter(ImageFilter.UnsharpMask(1, 60, 1))
    a.save(f"{dst}/{n}.webp", quality=92, method=6); print(n, a.size)
# The three governors: men of the divan in robes of another colour (skin, gold and white stay as they are).
import colorsys, numpy as np
def robe(a, lo, hi, to, sat=1., val=1.):
    f = np.asarray(a).astype(float) / 255; r, g, b, al = [f[..., i] for i in range(4)]
    mx, mn = f[..., :3].max(-1), f[..., :3].min(-1); d = mx - mn + 1e-6; s = d / (mx + 1e-6)
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    k = (h - lo) % 360; w = np.clip(np.minimum(k, (hi - lo) % 360 - k) / 5, 0, 1) * np.where(k <= (hi - lo) % 360, 1, 0) * np.clip((s - .42) / .12, 0, 1)
    h2 = np.full_like(h, to) + (h - lo) * 0; s2 = np.clip(s * sat, 0, 1); v2 = np.clip(mx * val, 0, 1); i = (h2 / 60) % 6; c = v2 * s2; x = c * (1 - np.abs(i % 2 - 1)); m = v2 - c; z = np.zeros_like(c); n = i.astype(int)
    rgb = np.stack([np.choose(n, [c, x, z, z, x, c]), np.choose(n, [x, c, c, x, z, z]), np.choose(n, [z, z, x, c, c, x])], -1) + m[..., None]
    f[..., :3] = f[..., :3] * (1 - w[..., None]) + rgb * w[..., None]; return Image.fromarray((f * 255).clip(0, 255).astype("uint8"))
men = dst + "/../characters/%s_boy.webp"
for n, who, lo, hi, to, sat, val in (("defterdar", "kethuda", 330, 13, 152, .85, .8), ("muhafiz", "serasker", 330, 13, 214, .85, .95), ("kadi", "muderris", 140, 215, 352, .95, 1.)):
    a = robe(Image.open(men % who).convert("RGBA"), lo, hi, to, sat, val); a = a.crop(a.getchannel("A").getbbox()); a = a.resize((round(a.width * .8), round(a.height * .8)), Image.LANCZOS); a.save(f"{dst}/{n}.webp", quality=90, method=6); print(n, a.size)
