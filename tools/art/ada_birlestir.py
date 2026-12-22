#!/usr/bin/env python3
"""Boyalı bina resimlerinden ada köyleri, eşkıya yatağı, abideler ve yeni binalar için ara resim üretir.

Kendi çizimleri gelince aynı adlı dosyanın üstüne yazılır. Çalıştırma: python3 tools/art/ada_birlestir.py
"""
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
import os

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "assets")
B = os.path.join(ROOT, "buildings")
M = os.path.join(ROOT, "map")
K = 4  # 4x: 160x130 -> 640x520


def cut(name, box=None):
    path = os.path.join(M, "markers", name + ".webp") if name == "selvi" else os.path.join(B, name + "_lvl1.png")
    im = Image.open(path).convert("RGBA")
    if box:
        im = im.crop(box)
    return im.crop(im.getbbox())


def put(canvas, name, x, base, width, box=None, dark=1.0, flip=False):
    """x: orta, base: taban çizgisi, width: genişlik (mantıksal piksel)."""
    im = cut(name, box)
    w = round(width * K)
    im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    if dark != 1.0:
        a = im.getchannel("A")
        im = ImageEnhance.Brightness(ImageEnhance.Color(im).enhance(0.75)).enhance(dark)
        im.putalpha(a)
    canvas.alpha_composite(im, (max(0, round(x * K - w / 2)), max(0, round(base * K - im.height))))


def ground(size, box, color=(214, 186, 130, 235)):
    g = Image.new("RGBA", size, color[:3] + (0,))
    ImageDraw.Draw(g).ellipse([v * K for v in box], fill=color)
    return g.filter(ImageFilter.GaussianBlur(7))


def scene(path, w, h, box, items, color=(214, 186, 130, 235)):
    im = ground((w * K, h * K), box, color)
    for it in sorted(items, key=lambda i: i[2]):
        put(im, *it[:4], **(it[4] if len(it) > 4 else {}))
    im.save(path, quality=90, method=6)
    print(os.path.relpath(path, ROOT), im.size)


def town(n, items):
    scene(os.path.join(M, "town_%d.webp" % n), 160, 130, (14, 66, 146, 124), items)


town(1, [("neccarhane", 54, 100, 56), ("hafiyehane", 104, 96, 48), ("ambar", 82, 118, 56), ("selvi", 134, 104, 28)])
town(2, [("cami", 80, 88, 60), ("ambar", 38, 102, 54), ("hafiyehane", 122, 100, 46), ("kervansaray", 80, 120, 58), ("selvi", 142, 110, 22)])
town(3, [("cami", 98, 80, 62), ("kervansaray", 44, 86, 58), ("hamam", 126, 102, 54), ("hafiyehane", 34, 110, 44), ("bedesten", 82, 120, 72)])
town(4, [("divan", 82, 78, 84), ("kervansaray", 34, 86, 54), ("sancakbeyi_konagi", 128, 88, 54), ("hamam", 40, 108, 50),
         ("bedesten", 122, 112, 54), ("surlar", 80, 124, 72)])
scene(os.path.join(M, "eskiya.webp"), 160, 130, (18, 70, 142, 122),
      [("korsan_kalesi", 86, 98, 92, {"dark": 0.8}), ("hafiyehane", 42, 106, 46, {"dark": 0.7}), ("neccarhane", 112, 120, 54, {"dark": 0.75}), ("selvi", 142, 100, 26, {"dark": 0.8})],
      (150, 120, 84, 235))

ABIDE = {
    "kandil_kulesi": [("korsan_kalesi", 60, 142, 108)],
    "saat_kulesi": [("divan", 60, 134, 40, {"box": (172, 60, 212, 204)}), ("selvi", 30, 141, 42), ("selvi", 88, 141, 44, {"flip": True}), ("hamam", 60, 146, 50)],
    "sebil": [("palace", 60, 142, 112)],
    "hazine_burcu": [("surlar", 60, 142, 110)],
    "bereket_ambari": [("kilerhane", 60, 142, 106)],
    "lale_bahcesi": [("selvi", 26, 112, 44), ("selvi", 96, 112, 40, {"flip": True}), ("palace", 60, 142, 104)],
    "sancak_kulesi": [("hafiyehane", 60, 142, 96)],
    "yildiz_rasathanesi": [("nakkashane", 60, 142, 108)],
}
for k, items in ABIDE.items():
    scene(os.path.join(M, "abide_%s.webp" % k), 120, 150, (6, 108, 114, 148), items)


def building(name, items):
    """256x256, öbür binalarla aynı ölçü ve taban."""
    global K
    keep, K = K, 2
    im = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    for it in items:
        put(im, *it[:4], **(it[4] if len(it) > 4 else {}))
    im.resize((256, 256), Image.LANCZOS).save(os.path.join(B, name + "_lvl1.png"))
    K = keep
    print(name)


building("haritahane", [("korsan_kalesi", 176, 160, 84), ("mimar_odasi", 118, 200, 126)])
building("karaborsa", [("hafiyehane", 104, 172, 100, {"dark": 0.82}), ("antrepo", 158, 200, 90, {"dark": 0.78})])
building("vakif_dairesi", [("cami", 158, 160, 96), ("nakkashane", 94, 178, 96), ("palace", 146, 204, 90)])
