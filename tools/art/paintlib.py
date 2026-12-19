"""Payitaht için kodla boyanan zemin görsellerinin ortak araçları.

Gürültü, ışık gölgesi, taş döşeme ve ağaç/kaya çizimleri. Yalnız numpy ve Pillow.
Bütün çizimler tohumlu (seed) rastgelelik kullanır: aynı komut aynı görseli verir.
"""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RNG = np.random.default_rng(1453)


def hexc(h: str) -> np.ndarray:
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.asarray(t, dtype=np.float32)
    if t.ndim == 2:
        t = t[..., None]
    return a * (1 - t) + b * t


def _upscale(grid: np.ndarray, w: int, h: int) -> np.ndarray:
    return np.asarray(Image.fromarray(grid.astype(np.float32), "F").resize((w, h), Image.BICUBIC), dtype=np.float32)


def fbm(w: int, h: int, base: float, octaves: int = 5, gain: float = 0.5, rng=RNG) -> np.ndarray:
    """0..1 arası çok katlı değer gürültüsü; `base` en kaba hücrenin piksel boyu."""
    out = np.zeros((h, w), np.float32)
    amp, total, cell = 1.0, 0.0, base
    for _ in range(octaves):
        gw, gh = max(2, int(w / cell) + 3), max(2, int(h / cell) + 3)
        out += amp * _upscale(rng.random((gh, gw)), w, h)
        total += amp
        amp *= gain
        cell /= 2
        if cell < 2:
            break
    out /= total
    lo, hi = np.percentile(out, 1), np.percentile(out, 99)
    return np.clip((out - lo) / (hi - lo + 1e-6), 0, 1)


def hillshade(height: np.ndarray, strength: float, light=(-0.7, -0.7)) -> np.ndarray:
    """Sol üstten gelen ışıkla tepe gölgesi; 1 = düz."""
    gy, gx = np.gradient(height)
    shade = -(gx * light[0] + gy * light[1]) * strength
    return 1.0 + shade


def voronoi_edges(a: np.ndarray, b: np.ndarray, cell: float, seed: int = 7) -> tuple[np.ndarray, np.ndarray]:
    """Arnavut kaldırımı: (kenar yakınlığı 0..1, taş başına rastgele ton)."""
    rng = np.random.default_rng(seed)
    ua, ub = a / cell, b / cell
    ia, ib = np.floor(ua).astype(np.int32), np.floor(ub).astype(np.int32)
    size = 4096
    jit = rng.random((size, size, 2)).astype(np.float32) * 0.8 + 0.1
    tone = rng.random((size, size)).astype(np.float32)
    d1 = np.full(a.shape, 9.0, np.float32)
    d2 = np.full(a.shape, 9.0, np.float32)
    best = np.zeros(a.shape, np.float32)
    for da in (-1, 0, 1):
        for db in (-1, 0, 1):
            ca, cb = (ia + da) % size, (ib + db) % size
            pa = ia + da + jit[ca, cb, 0]
            pb = ib + db + jit[ca, cb, 1]
            d = np.hypot(ua - pa, ub - pb)
            closer = d < d1
            d2 = np.where(closer, d1, np.minimum(d2, d))
            best = np.where(closer, tone[ca, cb], best)
            d1 = np.where(closer, d, d1)
    edge = 1 - smoothstep(0.0, 0.12, d2 - d1)
    return edge, best


# --- Sprite çizimleri (RGBA PIL görüntüleri) ---------------------------------

def _shade_disc(draw_img: Image.Image, cx, cy, r, base, light, dark):
    """Işığı sol üstten alan yumuşak gölgeli küre/yaprak öbeği."""
    size = int(r * 2) + 2
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    dx, dy = (xx - size / 2) / r, (yy - size / 2) / r
    d = np.hypot(dx, dy)
    inside = d <= 1.0
    lam = np.clip(-(dx * 0.6 + dy * 0.75) * 0.9 + 0.35, 0, 1)
    col = mix(mix(dark, base, smoothstep(0.0, 0.5, lam)), light, smoothstep(0.55, 1.0, lam))
    alpha = np.clip((1.0 - d) * r * 0.9, 0, 1) * inside
    rgba = np.dstack([col, alpha]).astype(np.float32)
    tile = Image.fromarray((rgba * 255).astype(np.uint8), "RGBA")
    draw_img.alpha_composite(tile, (int(cx - size / 2), int(cy - size / 2)))


def foliage(w: int, h: int, blobs, leaf: np.ndarray, rng, speckle: float = 0.25) -> np.ndarray:
    """Küre öbeklerinden yükseklik alanı kurar, sol üstten ışıkla boyar. RGBA float dizi döner."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    height = np.full((h, w), -1.0, np.float32)
    for bx, by, r, lift in blobs:
        d2 = r * r - (xx - bx) ** 2 - (yy - by) ** 2
        z = np.where(d2 > 0, np.sqrt(np.maximum(d2, 0)) + lift, -1.0)
        height = np.maximum(height, z)
    mask = height > 0
    gy, gx = np.gradient(np.where(mask, height, 0))
    n = np.dstack([-gx, -gy, np.ones_like(gx) * 1.2])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    light = np.array([-0.55, -0.65, 0.55]); light /= np.linalg.norm(light)
    lam = np.clip((n * light).sum(2), 0, 1)
    noise = fbm(w, h, 6, 3, rng=rng)
    lam = np.clip(lam + (noise - 0.5) * speckle, 0, 1)
    ao = smoothstep(0, 10, height)
    col = mix(mix(leaf * 0.32, leaf, smoothstep(0.1, 0.6, lam)), np.minimum(leaf * 1.55 + 0.04, 1), smoothstep(0.6, 1.0, lam))
    col = col * (0.6 + 0.4 * ao[..., None])
    edge = np.clip(height / 2.5, 0, 1) * (0.75 + 0.25 * (noise > 0.35))
    return np.dstack([col, edge * mask]).astype(np.float32)


def _to_img(rgba: np.ndarray) -> Image.Image:
    return Image.fromarray((np.clip(rgba, 0, 1) * 255).astype(np.uint8), "RGBA")


def olive_tree(scale: float, rng) -> Image.Image:
    """Zeytin ağacı: gümüşi yeşil, dağınık öbekler, eğri gövde."""
    s = 3
    w, h = int(64 * scale * s), int(70 * scale * s)
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    cx, base = w / 2, h - 2
    k = scale * s
    d.line([(cx, base), (cx - 3 * k, base - 12 * k), (cx + 1 * k, base - 26 * k)], fill=(84, 66, 46, 255), width=int(4.5 * k))
    d.line([(cx - 2 * k, base - 14 * k), (cx + 8 * k, base - 24 * k)], fill=(84, 66, 46, 255), width=int(3 * k))
    leaf = hexc(rng.choice(["#76854c", "#808d55", "#6c7d47", "#8a9660"]))
    blobs = []
    for _ in range(26):
        ang, rad = rng.uniform(0, np.pi * 2), rng.uniform(0, 1) ** 0.6
        blobs.append((cx + np.cos(ang) * rad * 22 * k, base - 36 * k + np.sin(ang) * rad * 13 * k, rng.uniform(5, 8.5) * k, rng.uniform(0, 4) * k))
    img.alpha_composite(_to_img(foliage(w, h, blobs, leaf, rng)))
    return img.resize((w // s, h // s), Image.LANCZOS)


def stone_pine(scale: float, rng) -> Image.Image:
    """Fıstık çamı: düz, şemsiye gibi geniş tepe."""
    s = 3
    w, h = int(84 * scale * s), int(96 * scale * s)
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    cx, base = w / 2, h - 2
    k = scale * s
    d.line([(cx, base), (cx + 2 * k, base - 30 * k), (cx - 1 * k, base - 58 * k)], fill=(96, 66, 44, 255), width=int(4 * k))
    d.line([(cx + 1 * k, base - 40 * k), (cx + 12 * k, base - 58 * k)], fill=(96, 66, 44, 255), width=int(2.5 * k))
    leaf = hexc(rng.choice(["#4f6a3a", "#57713e", "#4a6337"]))
    blobs = []
    for _ in range(34):
        ang, rad = rng.uniform(0, np.pi * 2), rng.uniform(0, 1) ** 0.5
        blobs.append((cx + np.cos(ang) * rad * 34 * k, base - 66 * k + np.sin(ang) * rad * 10 * k, rng.uniform(5, 9) * k, (1 - rad) * 5 * k))
    img.alpha_composite(_to_img(foliage(w, h, blobs, leaf, rng)))
    return img.resize((w // s, h // s), Image.LANCZOS)


def bush(scale: float, rng) -> Image.Image:
    s = 3
    w, h = int(36 * scale * s), int(24 * scale * s)
    k = scale * s
    leaf = hexc(rng.choice(["#6a7b40", "#5e7040", "#7a8448"]))
    blobs = [(w / 2 + rng.normal(0, 6) * k, h - 9 * k + rng.normal(0, 2) * k, rng.uniform(4, 7) * k, 0) for _ in range(9)]
    img = _to_img(foliage(w, h, blobs, leaf, rng))
    return img.resize((w // s, h // s), Image.LANCZOS)


def cypress(scale: float, rng) -> Image.Image:
    """Servi: ince, uzun, koyu yeşil."""
    s = 4
    w, h = int(30 * scale * s), int(100 * scale * s)
    img = Image.new("RGBA", (w, h))
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, top, base = w / 2, h * 0.04, h * 0.95
    t = np.clip((yy - top) / (base - top), 0, 1)
    half = (w * 0.42) * np.sin(np.clip(t, 0, 1) * np.pi * 0.95) ** 0.7
    dx = (xx - cx) / np.maximum(half, 1e-3)
    inside = (np.abs(dx) <= 1) & (yy >= top) & (yy <= base * 0.97)
    leaf = hexc(rng.choice(["#3a5232", "#34492d", "#40583a"]))
    lam = np.clip(-dx * 0.8 + 0.2 - t * 0.2, 0, 1)
    tex = fbm(w, h, 10 * s, 3, rng=rng)
    col = mix(leaf * 0.5, np.minimum(leaf * 1.6, 1), lam * 0.8 + tex * 0.25)
    alpha = inside.astype(np.float32)
    img = Image.fromarray((np.dstack([col, alpha]) * 255).astype(np.uint8), "RGBA")
    return img.resize((w // s, h // s), Image.LANCZOS)


def rock(scale: float, rng) -> Image.Image:
    s = 4
    w, h = int(40 * scale * s), int(30 * scale * s)
    img = Image.new("RGBA", (w, h))
    base = hexc(rng.choice(["#a39a87", "#958c7a", "#b0a690"]))
    for _ in range(3):
        _shade_disc(img, w / 2 + rng.normal(0, 4) * scale * s, h * 0.6 + rng.normal(0, 2) * scale * s, rng.uniform(8, 12) * scale * s, base, np.minimum(base * 1.3, 1), base * 0.45)
    return img.resize((w // s, h // s), Image.LANCZOS)


def ground_shadow(w: int, alpha: float = 0.3) -> Image.Image:
    """Sağ alta düşen yumuşak elips gölge."""
    blur = max(1.5, w * 0.06)
    pad = int(blur * 3) + 2
    ew, eh = int(w * 0.95), int(w * 0.3)
    img = Image.new("L", (ew + pad * 2, eh + pad * 2))
    ImageDraw.Draw(img).ellipse((pad, pad, pad + ew, pad + eh), fill=int(255 * alpha))
    img = img.filter(ImageFilter.GaussianBlur(blur))
    out = Image.new("RGBA", img.size, (28, 30, 14, 0))
    out.putalpha(img)
    return out


def stamp(img: Image.Image, sprite: Image.Image, x: float, y: float, with_shadow: bool = True) -> None:
    """Sprite'ı tabanı (alt orta) (x, y) noktasına gelecek şekilde basar."""
    w, h = sprite.size
    if with_shadow:
        sh = ground_shadow(w)
        img.alpha_composite(sh, (int(x - sh.size[0] / 2 + w * 0.22), int(y - sh.size[1] / 2 + 1)))
    img.alpha_composite(sprite, (int(x - w / 2), int(y - h)))
