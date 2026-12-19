"""Şehir yerleşim planı: Gemini'ye "bu düzeni aynen boya" diye verilecek şema.

Gerçek bir liman şehri gibi: kıvrımlı sokaklar, ortada meydan ve büyük Divan arsası,
eşit ölçüde 18 bina arsası, aralarda halkın evleri, şehri saran düzensiz surlar ve
batı kapısı, rıhtımda 3 liman arsası, doğu burnunda Korsan Kalesi yeri.

Çıktılar (docs/referans/):
  yerlesim_plani.png         etiketli (oyuncu ve geliştirici için)
  yerlesim_plani_gemini.png  yazısız (Gemini'ye yüklenir)
  yerlesim_plani.json        arsaların piksel konumları (oyun buradan okur)
"""
from __future__ import annotations

import json
import math

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 2560, 1440
PLOT_W, PLOT_H = 220, 110          # bütün arsalar eşit (2:1 izometrik elmas)
DIVAN_W, DIVAN_H = 330, 165
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"

DIVAN = (1250, 640)
PLOTS = [
    (560, 400), (900, 420), (1160, 330), (1440, 380), (1720, 450), (1980, 470),
    (430, 650), (800, 620), (1690, 660), (1950, 700),
    (640, 840), (930, 860), (1230, 900), (1520, 860), (1800, 870),
    (1060, 190), (1400, 170), (770, 230),
]
HARBOR = [(1000, 1120), (1300, 1150), (1600, 1120)]
GATE = (250, 560)
PIRATE = (2330, 1060)

WALL = [(250, 560), (330, 300), (620, 130), (1000, 70), (1450, 60), (1850, 150), (2170, 330),
        (2230, 620), (2120, 930), (1880, 1010), (1600, 1030), (1300, 1050), (1000, 1030),
        (700, 1000), (420, 900), (250, 760)]
SHORE = [(0, 1080), (300, 1010), (600, 1070), (900, 1180), (1300, 1220), (1700, 1190),
         (2050, 1120), (2200, 1000), (2350, 930), (2560, 900)]

# sokaklar: kapıdan meydana ana yol, meydandan limana iniş, çevre yolu, ara sokaklar
STREETS = [
    [(0, 520), (250, 560), (450, 540), (650, 520), (900, 540), (1080, 600)],
    [(1250, 760), (1260, 900), (1380, 1000), (1300, 1080)],
    [(450, 540), (520, 300), (760, 320), (1050, 280), (1300, 260), (1600, 280), (1850, 360), (2080, 560),
     (2000, 800), (1660, 960), (1300, 1000), (900, 980), (560, 940), (380, 760), (450, 540)],
    [(1420, 600), (1580, 560), (1850, 560), (2080, 560)],
    [(1080, 700), (800, 740), (560, 760)],
    [(1250, 520), (1300, 260)],
    [(1050, 280), (1110, 110)],
    [(1600, 280), (1450, 100)],
    [(760, 320), (700, 150)],
    [(1880, 1010), (2050, 1040), (PIRATE[0] - 60, PIRATE[1] - 20)],
]


def catmull(points, steps=16):
    out = []
    pts = [points[0]] + points + [points[-1]]
    for k in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[k - 1], pts[k], pts[k + 1], pts[k + 2]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[i]) + (-p0[i] + p2[i]) * t + (2 * p0[i] - 5 * p1[i] + 4 * p2[i] - p3[i]) * t2 +
                                    (-p0[i] + 3 * p1[i] - 3 * p2[i] + p3[i]) * t3) for i in range(2)))
    out.append(points[-1])
    return out


def diamond(c, w, h):
    x, y = c
    return [(x - w / 2, y), (x, y - h / 2), (x + w / 2, y), (x, y + h / 2)]


def check_overlaps():
    allp = [(p, PLOT_W, PLOT_H) for p in PLOTS + HARBOR + [GATE, PIRATE]] + [(DIVAN, DIVAN_W, DIVAN_H)]
    for a in range(len(allp)):
        for b in range(a + 1, len(allp)):
            (pa, wa, ha), (pb, wb, hb) = allp[a], allp[b]
            dx, dy = abs(pa[0] - pb[0]), abs(pa[1] - pb[1])
            # iki elmas ayrık mı: Minkowski toplamı da elmastır
            if dx / ((wa + wb) / 2) + dy / ((ha + hb) / 2) < 1.15:
                raise SystemExit(f"çakışma: {pa} ve {pb}")


def draw(labels: bool, out: str) -> None:
    img = Image.new("RGB", (W, H), (150, 170, 95))
    d = ImageDraw.Draw(img)
    font = ImageFont.truetype(FONT, 40)
    small = ImageFont.truetype(FONT, 28)
    # tepeler
    for c, r in [((150, 150), 260), ((2450, 200), 240), ((1250, -120), 260)]:
        d.ellipse((c[0] - r * 1.6, c[1] - r * 0.8, c[0] + r * 1.6, c[1] + r * 0.8), fill=(118, 140, 78))
    # deniz ve kumsal
    sea = catmull(SHORE) + [(W, H), (0, H)]
    d.polygon([(x, y - 18) for x, y in catmull(SHORE)] + [(W, H), (0, H)], fill=(222, 205, 150))
    d.polygon(sea, fill=(38, 120, 150))
    # korsan burnu
    d.ellipse((PIRATE[0] - 200, PIRATE[1] - 110, PIRATE[0] + 200, PIRATE[1] + 110), fill=(140, 128, 108))
    # sur içi: evler (kiremit dokulu)
    inner = catmull(WALL + [WALL[0]], 10)
    d.polygon(inner, fill=(178, 112, 82))
    house = Image.new("L", (W, H), 0)
    hd = ImageDraw.Draw(house)
    for y in range(0, H, 34):
        for x in range((y // 34) % 2 * 30, W, 60):
            hd.rectangle((x, y, x + 34, y + 18), fill=255)
    img.paste((150, 90, 64), mask=Image.composite(house, Image.new("L", (W, H), 0), _poly_mask(inner)))
    # rıhtım
    quay = [(780, 1030), (1880, 1030), (1880, 1150), (1700, 1190), (1300, 1225), (900, 1180), (780, 1120)]
    d.polygon(quay, fill=(205, 196, 176))
    for x in (870, 1150, 1450, 1760):
        d.polygon([(x, 1170), (x + 30, 1170), (x + 120, 1290), (x + 90, 1290)], fill=(120, 85, 55))
    # sokaklar
    for s in STREETS:
        line = catmull(s)
        d.line(line, fill=(200, 190, 168), width=70, joint="curve")
        for p in (line[0], line[-1]):
            d.ellipse((p[0] - 35, p[1] - 35, p[0] + 35, p[1] + 35), fill=(200, 190, 168))
    # meydan
    d.ellipse((DIVAN[0] - 300, DIVAN[1] - 150, DIVAN[0] + 300, DIVAN[1] + 150), fill=(214, 206, 188))
    # surlar ve kuleler
    d.line(inner, fill=(105, 90, 70), width=30, joint="curve")
    for p in WALL[1:]:
        d.ellipse((p[0] - 34, p[1] - 22, p[0] + 34, p[1] + 22), fill=(90, 76, 60))
    # arsalar
    def plot(c, w, h, fill, label, f=font, ink=(40, 30, 20)):
        d.polygon(diamond(c, w, h), fill=fill, outline=(60, 50, 40), width=4)
        if labels:
            d.text(c, label, fill=ink, font=f, anchor="mm")
    plot(DIVAN, DIVAN_W, DIVAN_H, (236, 214, 160), "DİVAN")
    for n, p in enumerate(PLOTS, 1):
        plot(p, PLOT_W, PLOT_H, (232, 222, 196), str(n))
    for n, p in enumerate(HARBOR, 1):
        plot(p, PLOT_W, PLOT_H, (170, 205, 225), f"L{n}", small)
    plot(GATE, PLOT_W, PLOT_H, (200, 120, 90), "SUR", small)
    plot(PIRATE, PLOT_W, PLOT_H, (60, 50, 50), "KORSAN", small, (240, 230, 210))
    if labels:
        legend = ["DİVAN: merkezde, meydanın ortasında", "1-18: eşit bina arsaları",
                  "Kiremit dokulu alan: halkın evleri (süs, nüfusla büyür)",
                  "L1-L3: liman arsaları", "SUR: sur kapısı yeri", "KORSAN: korsan kalesi yeri"]
        for k, line in enumerate(legend):
            d.text((30, 1180 + k * 38), line, fill=(255, 255, 255), font=small)
    img.save(out)


def _poly_mask(poly):
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    return m


def main() -> None:
    check_overlaps()
    draw(True, "docs/referans/yerlesim_plani.png")
    draw(False, "docs/referans/yerlesim_plani_gemini.png")
    data = {"size": [W, H], "plot_size": [PLOT_W, PLOT_H], "divan": DIVAN, "plots": PLOTS,
            "harbor": HARBOR, "gate": GATE, "pirate": PIRATE}
    with open("docs/referans/yerlesim_plani.json", "w") as f:
        json.dump(data, f, indent=1)


if __name__ == "__main__":
    main()


# --- Oyun zemini (SVG) ve arsa verisi -------------------------------------------

def _pts(points):
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in points)


def _inside(poly, x, y):
    c = False
    for k in range(len(poly)):
        x1, y1 = poly[k]
        x2, y2 = poly[(k + 1) % len(poly)]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1 + 1e-9) + x1:
            c = not c
    return c


def write_svg(path: str) -> None:
    import random
    rnd = random.Random(1453)
    inner = catmull(WALL + [WALL[0]], 10)
    shore = catmull(SHORE)
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
           '<defs>',
           '<linearGradient id="sea" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3fa7b5"/><stop offset="1" stop-color="#145a78"/></linearGradient>',
           '<linearGradient id="grass" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8fa060"/><stop offset="1" stop-color="#a7a865"/></linearGradient>',
           '<radialGradient id="plaza"><stop offset="0" stop-color="#e6dcc6"/><stop offset="1" stop-color="#cfc3a8"/></radialGradient>',
           '</defs>',
           f'<rect width="{W}" height="{H}" fill="url(#grass)"/>']
    for c, r in [((150, 150), 260), ((2450, 200), 240), ((1250, -120), 260), ((2480, 640), 160)]:
        out.append(f'<ellipse cx="{c[0]}" cy="{c[1]}" rx="{r * 1.6}" ry="{r * 0.8}" fill="#7f9455"/>')
    out.append(f'<polygon points="{_pts([(x, y - 22) for x, y in shore] + [(W, H), (0, H)])}" fill="#dcc896"/>')
    out.append(f'<polygon points="{_pts(shore + [(W, H), (0, H)])}" fill="url(#sea)"/>')
    for k in range(3):
        off = 18 + k * 26
        out.append(f'<polyline points="{_pts([(x, y + off) for x, y in shore])}" fill="none" stroke="#ffffff" stroke-opacity="{0.35 - k * 0.1:.2f}" stroke-width="3"/>')
    px, py = PIRATE
    out.append(f'<ellipse cx="{px}" cy="{py + 14}" rx="215" ry="120" fill="#6d6353"/>')
    out.append(f'<ellipse cx="{px}" cy="{py}" rx="205" ry="110" fill="#9a8e78"/>')
    # ağaçlar: sur dışında, kıyıdan uzakta
    for _ in range(420):
        x, y = rnd.uniform(0, W), rnd.uniform(0, H)
        if _inside(inner, x, y) or _inside(shore + [(W, H), (0, H)], x, y - 40):
            continue
        if abs(y - 540 - (x - 0) * 0.0) < 40 and x < 300:
            continue
        r = rnd.uniform(14, 24)
        out.append(f'<ellipse cx="{x + 6:.0f}" cy="{y + r * 0.6:.0f}" rx="{r:.0f}" ry="{r * 0.45:.0f}" fill="#000" fill-opacity="0.15"/>')
        col = rnd.choice(["#5f7a3c", "#6b8444", "#56703a", "#7b8a50"])
        out.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r:.0f}" fill="{col}"/>')
        out.append(f'<circle cx="{x - r * 0.3:.0f}" cy="{y - r * 0.3:.0f}" r="{r * 0.45:.0f}" fill="#ffffff" fill-opacity="0.12"/>')
    # şehir zemini
    out.append(f'<polygon points="{_pts(inner)}" fill="#c7a98a"/>')
    quay = [(780, 1030), (1880, 1030), (1880, 1150), (1700, 1190), (1300, 1225), (900, 1180), (780, 1120)]
    out.append(f'<polygon points="{_pts([(x, y + 16) for x, y in quay])}" fill="#8c8270"/>')
    out.append(f'<polygon points="{_pts(quay)}" fill="#d3cab6"/>')
    for x in (870, 1150, 1450, 1760):
        out.append(f'<polygon points="{_pts([(x, 1170), (x + 30, 1170), (x + 120, 1290), (x + 90, 1290)])}" fill="#7a5638"/>')
    # sokaklar (önce koyu kenar, sonra taş)
    lines = [catmull(s) for s in STREETS]
    for width, col in ((84, "#9f927a"), (70, "#d6ccb6")):
        for ln in lines:
            out.append(f'<polyline points="{_pts(ln)}" fill="none" stroke="{col}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>')
    dx, dy = DIVAN
    out.append(f'<ellipse cx="{dx}" cy="{dy}" rx="300" ry="150" fill="url(#plaza)" stroke="#9f927a" stroke-width="8"/>')
    # evler: boş kalan sur içi
    pads = [(p, PLOT_W, PLOT_H) for p in PLOTS + HARBOR + [GATE]] + [(DIVAN, DIVAN_W, DIVAN_H)]
    def free(x, y):
        if not _inside(inner, x, y):
            return False
        if ((x - dx) / 330) ** 2 + ((y - dy) / 175) ** 2 < 1:
            return False
        for (cx, cy), w, h in pads:
            if abs(x - cx) / (w / 2 + 30) + abs(y - cy) / (h / 2 + 15) < 1:
                return False
        for ln in lines:
            for (lx, ly) in ln[::2]:
                if (x - lx) ** 2 + ((y - ly) * 1.2) ** 2 < 58 ** 2:
                    return False
        return True
    houses = []
    for y in range(80, 1060, 30):
        for x in range(260 + (y // 30) % 2 * 26, 2240, 52):
            jx, jy = x + rnd.uniform(-6, 6), y + rnd.uniform(-4, 4)
            if free(jx, jy):
                houses.append((jy, jx))
    for y, x in sorted(houses):
        w, h = rnd.uniform(40, 48), rnd.uniform(26, 30)
        wall_c = rnd.choice(["#efe4cc", "#e8d9b9", "#f2e8d5", "#e3d2b0"])
        roof = rnd.choice(["#b65a3c", "#a9533a", "#c0674a", "#9e4c34"])
        top = y - 16
        out.append(f'<polygon points="{_pts([(x - w / 2, top + h / 2), (x, top + h), (x, top + h + 14), (x - w / 2, top + h / 2 + 14)])}" fill="{wall_c}"/>')
        out.append(f'<polygon points="{_pts([(x, top + h), (x + w / 2, top + h / 2), (x + w / 2, top + h / 2 + 14), (x, top + h + 14)])}" fill="#c9b48f"/>')
        out.append(f'<polygon points="{_pts([(x - w / 2, top + h / 2), (x, top), (x + w / 2, top + h / 2), (x, top + h)])}" fill="{roof}"/>')
        out.append(f'<polygon points="{_pts([(x, top), (x + w / 2, top + h / 2), (x, top + h)])}" fill="#000" fill-opacity="0.18"/>')
    # surlar
    out.append(f'<polyline points="{_pts([(x, y + 14) for x, y in inner])}" fill="none" stroke="#5e5040" stroke-width="30" stroke-linejoin="round"/>')
    out.append(f'<polyline points="{_pts(inner)}" fill="none" stroke="#a38f70" stroke-width="28" stroke-linejoin="round"/>')
    out.append(f'<polyline points="{_pts(inner)}" fill="none" stroke="#cdb894" stroke-width="10" stroke-dasharray="12 10" stroke-linejoin="round"/>')
    for x, y in WALL[1:]:
        out.append(f'<ellipse cx="{x}" cy="{y + 12}" rx="38" ry="24" fill="#5e5040"/>')
        out.append(f'<ellipse cx="{x}" cy="{y}" rx="36" ry="22" fill="#b19c7b" stroke="#7d6a52" stroke-width="4"/>')
    # arsa taşları
    def pad(c, w, h, fill):
        x, y = c
        out.append(f'<polygon points="{_pts([(x - w / 2, y), (x, y + h / 2), (x + w / 2, y), (x + w / 2, y + 10), (x, y + h / 2 + 10), (x - w / 2, y + 10)])}" fill="#8f8268"/>')
        out.append(f'<polygon points="{_pts(diamond(c, w, h))}" fill="{fill}" stroke="#a5977c" stroke-width="3"/>')
        out.append(f'<polygon points="{_pts(diamond(c, w * 0.8, h * 0.8))}" fill="none" stroke="#ffffff" stroke-opacity="0.25" stroke-width="2"/>')
    pad(DIVAN, DIVAN_W, DIVAN_H, "#e9dfc6")
    for p in PLOTS:
        pad(p, PLOT_W, PLOT_H, "#e2d6bb")
    for p in HARBOR:
        pad(p, PLOT_W, PLOT_H, "#d9d3c2")
    pad(GATE, PLOT_W, PLOT_H, "#d2c3a3")
    pad(PIRATE, PLOT_W, PLOT_H, "#867a66")
    out.append("</svg>")
    with open(path, "w") as f:
        f.write("\n".join(out))


SCALE = 169 / PLOT_W   # oyundaki arsa genişliği 169 birim


def write_layout(path: str) -> None:
    """data/city_layout.json: arsa konumları (dünya birimi, merkez = resim ortası)."""
    def world(p):
        return [round((p[0] - W / 2) * SCALE, 1), round((p[1] - H / 2) * SCALE, 1)]
    land = sorted(PLOTS, key=lambda p: math.hypot(p[0] - DIVAN[0], (p[1] - DIVAN[1]) * 2))
    land_ids = ["slot_02", "slot_03", "slot_05", "slot_06", "slot_07"] + [f"slot_{n:02d}" for n in range(9, 22)]
    plots = [{"id": "slot_01", "kind": "land", "pos": world(DIVAN), "size": round(DIVAN_W / PLOT_W, 3), "start": {"building": "divan", "level": 1}}]
    plots += [{"id": i, "kind": "land", "pos": world(p)} for i, p in zip(land_ids, land)]
    plots += [{"id": i, "kind": "coast", "pos": world(p)} for i, p in zip(["slot_23", "slot_04", "slot_24"], HARBOR)]
    plots += [{"id": "slot_08", "kind": "wall", "pos": world(GATE)}, {"id": "slot_22", "kind": "pirate", "pos": world(PIRATE)}]
    plots.sort(key=lambda p: p["id"])
    # canlı şehir: halkın yürüdüğü sokaklar ve gemilerin rotaları (dünya birimi)
    streets = []
    for st in STREETS:
        line = catmull(st, 6)
        streets.append([world(q) for q in line])
    piers = [world((x + 105, 1280)) for x in (870, 1150, 1450, 1760)]
    sea_lane = [world((x, 1360)) for x in range(-200, W + 201, 200)]
    data = {"version": 3, "ground": "res://assets/map/city_ground.svg", "ground_size": [round(W * SCALE), round(H * SCALE)],
            "ground_scale": round(SCALE, 5), "plots": plots,
            "life": {"streets": streets, "piers": piers, "sea_lane": sea_lane}}
    with open(path, "w") as f:
        f.write(json.dumps(data, ensure_ascii=False, indent="\t") + "\n")


if __name__ == "__main__":
    write_svg("assets/map/city_ground.svg")
    write_layout("data/city_layout.json")
