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


# Şehir büyüdükçe zemin değişir (Divan seviyesine göre): az ev ve toprak yollardan,
# taş sokaklı, kuleli surlu, çeşmeli meydanlı büyük şehre.
STAGES = [
    {"level": 1, "houses": 0.32, "paved": False, "wall": "palisade", "quay": False, "plaza": "dirt", "ground": "#b9a77c"},
    {"level": 5, "houses": 0.58, "paved": True, "wall": "low", "quay": True, "plaza": "stone", "ground": "#c1a685"},
    {"level": 10, "houses": 0.84, "paved": True, "wall": "towers", "quay": True, "plaza": "stone", "ground": "#c7a98a"},
    {"level": 16, "houses": 1.0, "paved": True, "wall": "grand", "quay": True, "plaza": "grand", "ground": "#c9ab8c"},
]


def ground_path(stage: int) -> str:
    return f"assets/map/city_ground_{stage + 1}.svg"


def write_svg(path: str, stage: int = 3) -> None:
    import random
    st = STAGES[stage]
    inner = catmull(WALL + [WALL[0]], 10)
    shore = catmull(SHORE)
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
           '<defs>',
           '<linearGradient id="sea" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3fa7b5"/><stop offset="1" stop-color="#145a78"/></linearGradient>',
           '<linearGradient id="grass" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8fa060"/><stop offset="1" stop-color="#a7a865"/></linearGradient>',
           '<radialGradient id="plaza"><stop offset="0" stop-color="#e6dcc6"/><stop offset="1" stop-color="#cfc3a8"/></radialGradient>',
           '<radialGradient id="dirt"><stop offset="0" stop-color="#cdb48a"/><stop offset="1" stop-color="#b39a70"/></radialGradient>',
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
    # ağaçlar: sur dışında, kıyıdan uzakta (her aşamada aynı yerde)
    rnd = random.Random(1453)
    for _ in range(420):
        x, y = rnd.uniform(0, W), rnd.uniform(0, H)
        r = rnd.uniform(14, 24)
        col = rnd.choice(["#5f7a3c", "#6b8444", "#56703a", "#7b8a50"])
        if _inside(inner, x, y) or _inside(shore + [(W, H), (0, H)], x, y - 40):
            continue
        if abs(y - 540) < 40 and x < 300:
            continue
        _tree(out, x, y, r, col)
    # şehir zemini
    out.append(f'<polygon points="{_pts(inner)}" fill="{st["ground"]}"/>')
    if st["quay"]:
        quay = [(780, 1030), (1880, 1030), (1880, 1150), (1700, 1190), (1300, 1225), (900, 1180), (780, 1120)]
        out.append(f'<polygon points="{_pts([(x, y + 16) for x, y in quay])}" fill="#8c8270"/>')
        out.append(f'<polygon points="{_pts(quay)}" fill="#d3cab6"/>')
        piers = (870, 1150, 1450, 1760)
    else:
        piers = (1150, 1450)
    for x in piers:
        out.append(f'<polygon points="{_pts([(x, 1170), (x + 30, 1170), (x + 120, 1290), (x + 90, 1290)])}" fill="#7a5638"/>')
    # sokaklar (önce koyu kenar, sonra taş ya da toprak)
    lines = [catmull(s) for s in STREETS]
    widths = ((84, "#9f927a"), (70, "#d6ccb6")) if st["paved"] else ((74, "#a68d66"), (60, "#c9b088"))
    for width, col in widths:
        for ln in lines:
            out.append(f'<polyline points="{_pts(ln)}" fill="none" stroke="{col}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>')
    if st["paved"]:
        for ln in lines:
            out.append(f'<polyline points="{_pts(ln)}" fill="none" stroke="#b9ad95" stroke-width="2" stroke-dasharray="3 18" stroke-linecap="round"/>')
    dx, dy = DIVAN
    if st["plaza"] == "dirt":
        out.append(f'<ellipse cx="{dx}" cy="{dy}" rx="300" ry="150" fill="url(#dirt)" stroke="#a68d66" stroke-width="8"/>')
    else:
        out.append(f'<ellipse cx="{dx}" cy="{dy}" rx="300" ry="150" fill="url(#plaza)" stroke="#9f927a" stroke-width="8"/>')
    if st["plaza"] == "grand":
        out.append(f'<ellipse cx="{dx}" cy="{dy}" rx="282" ry="141" fill="none" stroke="#b7a37c" stroke-width="5" stroke-dasharray="20 12"/>')
        for k in range(16):
            a = k / 16 * 2 * math.pi
            x, y = dx + 270 * math.cos(a), dy + 135 * math.sin(a)
            if abs(y - dy) < 60 and x < dx:
                continue
            _cypress(out, x, y)
    # evler: boş kalan sur içi; şehir büyüdükçe meydandan dışa doğru dolar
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
    hr = random.Random(1071)
    houses = []
    for y in range(80, 1060, 30):
        for x in range(260 + (y // 30) % 2 * 26, 2240, 52):
            jx, jy = x + hr.uniform(-6, 6), y + hr.uniform(-4, 4)
            look = (hr.uniform(40, 48), hr.uniform(26, 30), hr.choice(["#efe4cc", "#e8d9b9", "#f2e8d5", "#e3d2b0"]),
                    hr.choice(["#b65a3c", "#a9533a", "#c0674a", "#9e4c34"]), hr.random())
            if free(jx, jy):
                houses.append((jy, jx, look))
    # meydana yakın olanlar önce; sıra küçük bir gürültüyle karışır ki halka gibi durmasın
    ranked = sorted(houses, key=lambda h: math.hypot(h[1] - dx, (h[0] - dy) * 1.8) * (0.85 + 0.3 * h[2][4]))
    keep = int(len(ranked) * st["houses"])
    built, empty = ranked[:keep], ranked[keep:]
    for y, x, look in sorted(empty):
        if look[4] < 0.35:
            _field(out, x, y, look[4])
        elif look[4] < 0.55:
            _tree(out, x, y, 15, "#6b8444")
    # mahalle mescitleri: evlerin arasında, birbirinden uzak boş köşelerde
    mosques = []
    want = [0, 1, 2, 3][stage]
    mr = random.Random(1299)
    cands = built[:]
    mr.shuffle(cands)
    for y, x, look in cands:
        if len(mosques) >= want:
            break
        if all(free(x + ox, y + oy) for ox, oy in ((-46, 0), (46, 0), (0, -26), (0, 26))) and \
                all(math.hypot(x - mx, (y - my) * 2) > 700 for mx, my in mosques):
            mosques.append((x, y))
    def near_mosque(x, y):
        return any(abs(x - mx) < 62 and abs(y - my) < 40 for mx, my in mosques)
    items = []
    for y, x, look in built:
        if near_mosque(x, y):
            continue
        if look[4] > 0.9:      # bahçe: servi ya da meyve ağacı
            items.append((y, 0, x, look, "garden"))
        else:
            items.append((y, 0, x, look, "house"))
    for x, y in mosques:
        items.append((y + 20, 1, x, None, "mosque"))
    for y, _, x, look, kind in sorted(items, key=lambda t: (t[0], t[1])):
        if kind == "house":
            _house(out, x, y, look)
        elif kind == "garden":
            if look[3] in ("#b65a3c", "#c0674a"):
                _cypress(out, x, y + 8)
            else:
                _tree(out, x, y, 16, "#5f7a3c")
        else:
            _mescit(out, x, y)
    # sokak çeşmeleri (taş yollu şehirde)
    if st["paved"]:
        ring = catmull(STREETS[2])
        for k in range(1 + stage, len(ring), max(1, len(ring) // (2 + 2 * stage))):
            fx, fy = ring[k]
            if ((fx - dx) / 380) ** 2 + ((fy - dy) / 200) ** 2 < 1:
                continue
            _fountain(out, fx, fy)
    # surlar: çit, alçak taş duvar, kuleli sur, bayraklı büyük sur
    if st["wall"] == "palisade":
        out.append(f'<polyline points="{_pts([(x, y + 6) for x, y in inner])}" fill="none" stroke="#5a4330" stroke-width="12" stroke-linejoin="round"/>')
        out.append(f'<polyline points="{_pts(inner)}" fill="none" stroke="#8a6a46" stroke-width="10" stroke-linejoin="round"/>')
        out.append(f'<polyline points="{_pts(inner)}" fill="none" stroke="#b08a5c" stroke-width="6" stroke-dasharray="4 7" stroke-linejoin="round"/>')
    else:
        thick = 18 if st["wall"] == "low" else 28
        out.append(f'<polyline points="{_pts([(x, y + thick // 2) for x, y in inner])}" fill="none" stroke="#5e5040" stroke-width="{thick + 2}" stroke-linejoin="round"/>')
        out.append(f'<polyline points="{_pts(inner)}" fill="none" stroke="#a38f70" stroke-width="{thick}" stroke-linejoin="round"/>')
        out.append(f'<polyline points="{_pts(inner)}" fill="none" stroke="#cdb894" stroke-width="{thick // 3}" stroke-dasharray="12 10" stroke-linejoin="round"/>')
    if st["wall"] in ("towers", "grand"):
        for x, y in WALL[1:]:
            out.append(f'<ellipse cx="{x}" cy="{y + 12}" rx="38" ry="24" fill="#5e5040"/>')
            out.append(f'<ellipse cx="{x}" cy="{y}" rx="36" ry="22" fill="#b19c7b" stroke="#7d6a52" stroke-width="4"/>')
            if st["wall"] == "grand":
                out.append(f'<ellipse cx="{x}" cy="{y - 2}" rx="22" ry="13" fill="#8b6f4f"/>')
                out.append(f'<line x1="{x}" y1="{y - 4}" x2="{x}" y2="{y - 64}" stroke="#4a3a2a" stroke-width="4" stroke-linecap="round"/>')
                out.append(f'<polygon points="{_pts([(x + 2, y - 64), (x + 40, y - 56), (x + 2, y - 46)])}" fill="#b8262b"/>')
    # arsa taşları
    def pad(c, w, h, fill):
        x, y = c
        out.append(f'<polygon points="{_pts([(x - w / 2, y), (x, y + h / 2), (x + w / 2, y), (x + w / 2, y + 10), (x, y + h / 2 + 10), (x - w / 2, y + 10)])}" fill="#8f8268"/>')
        out.append(f'<polygon points="{_pts(diamond(c, w, h))}" fill="{fill}" stroke="#a08a63" stroke-width="3"/>')
        # pegs and a builder's string mark the free ground instead of a bright slab
        out.append(f'<polygon points="{_pts(diamond(c, w * 0.82, h * 0.82))}" fill="none" stroke="#7a5f3c" stroke-opacity="0.55" stroke-width="2" stroke-dasharray="10 8"/>')
        for px, py in diamond(c, w * 0.82, h * 0.82):
            out.append(f'<circle cx="{px:.0f}" cy="{py:.0f}" r="4" fill="#6b4a2c"/>')
    pad(DIVAN, DIVAN_W, DIVAN_H, "#e9dfc6")
    for p in PLOTS:
        pad(p, PLOT_W, PLOT_H, "#cdb88f")
    for p in HARBOR:
        pad(p, PLOT_W, PLOT_H, "#d9d3c2")
    pad(GATE, PLOT_W, PLOT_H, "#d2c3a3")
    pad(PIRATE, PLOT_W, PLOT_H, "#867a66")
    out.append("</svg>")
    with open(path, "w") as f:
        f.write("\n".join(out))


def _tree(out, x, y, r, col):
    out.append(f'<ellipse cx="{x + 6:.0f}" cy="{y + r * 0.6:.0f}" rx="{r:.0f}" ry="{r * 0.45:.0f}" fill="#000" fill-opacity="0.15"/>')
    out.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r:.0f}" fill="{col}"/>')
    out.append(f'<circle cx="{x - r * 0.3:.0f}" cy="{y - r * 0.3:.0f}" r="{r * 0.45:.0f}" fill="#ffffff" fill-opacity="0.12"/>')


def _house(out, x, y, look):
    """Kırma çatılı, pencereli ev; bazıları iki katlı ve çıkmalı."""
    w, h, wall_c, roof, seed = look
    two = seed > 0.62
    wh = 22 if two else 13
    base = y + 2
    L, B, R = (x - w / 2, base), (x, base + h / 2), (x + w / 2, base)
    T = (x, base - h / 2)
    up = lambda p, z: (p[0], p[1] - z)
    out.append(f'<ellipse cx="{x + 5:.0f}" cy="{base + 5:.0f}" rx="{w * 0.62:.0f}" ry="{h * 0.5:.0f}" fill="#000" fill-opacity="0.13"/>')
    out.append(f'<polygon points="{_pts([L, B, up(B, wh), up(L, wh)])}" fill="{wall_c}"/>')
    out.append(f'<polygon points="{_pts([B, R, up(R, wh), up(B, wh)])}" fill="{_mix(wall_c, 0.8)}"/>')
    if two:   # kat arası ahşap kuşak
        out.append(f'<polyline points="{_pts([up(L, 12), up(B, 12), up(R, 12)])}" fill="none" stroke="#8a5a3a" stroke-width="2"/>')
    # pencereler
    rows = (4, 15) if two else (4,)
    for z in rows:
        for t in (0.3, 0.7):
            px, py = L[0] + (B[0] - L[0]) * t, L[1] + (B[1] - L[1]) * t - z
            out.append(f'<polygon points="{_pts([(px - 3, py - 1.5), (px + 3, py + 1.5), (px + 3, py - 4.5), (px - 3, py - 7.5)])}" fill="#4a3426"/>')
        px, py = B[0] + (R[0] - B[0]) * 0.5, B[1] + (R[1] - B[1]) * 0.5 - z
        out.append(f'<polygon points="{_pts([(px - 3, py + 1.5), (px + 3, py - 1.5), (px + 3, py - 7.5), (px - 3, py - 4.5)])}" fill="#3e2c20"/>')
    # kırma çatı (saçaklı)
    e = 1.18
    cx, cy = x, base - wh
    def roof_pt(p):
        return (cx + (p[0] - x) * e, cy + (p[1] - base) * e)
    rl, rb, rr, rt = roof_pt(L), roof_pt(B), roof_pt(R), roof_pt(T)
    rise = h * 0.55
    if seed % 0.1 < 0.05:   # mahya L-B yönünde
        a = (cx - w * 0.12, cy - h * 0.06 - rise)
        b = (cx + w * 0.12, cy + h * 0.06 - rise)
        out.append(f'<polygon points="{_pts([rt, rr, b, a])}" fill="{_mix(roof, 0.75)}"/>')
        out.append(f'<polygon points="{_pts([rl, rt, a])}" fill="{_mix(roof, 1.08)}"/>')
        out.append(f'<polygon points="{_pts([rl, rb, b, a])}" fill="{roof}"/>')
        out.append(f'<polygon points="{_pts([rb, rr, b])}" fill="{_mix(roof, 0.72)}"/>')
    else:                    # mahya B-R yönünde
        a = (cx - w * 0.12, cy + h * 0.06 - rise)
        b = (cx + w * 0.12, cy - h * 0.06 - rise)
        out.append(f'<polygon points="{_pts([rl, rt, b, a])}" fill="{_mix(roof, 1.08)}"/>')
        out.append(f'<polygon points="{_pts([rt, rr, b])}" fill="{_mix(roof, 0.8)}"/>')
        out.append(f'<polygon points="{_pts([rl, rb, a])}" fill="{roof}"/>')
        out.append(f'<polygon points="{_pts([rb, rr, b, a])}" fill="{_mix(roof, 0.72)}"/>')
    out.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{_mix(roof, 1.25)}" stroke-width="2" stroke-linecap="round"/>')
    if seed > 0.8:   # baca
        out.append(f'<rect x="{b[0] - 3:.0f}" y="{b[1] - 8:.0f}" width="5" height="9" fill="#d8ccb4" stroke="#8a7a60" stroke-width="1"/>')


def _mescit(out, x, y):
    """Mahalle mescidi: kesme taş küp, kurşun kubbe, ince minare."""
    w, h, wh = 84, 42, 30
    L, B, R, T = (x - w / 2, y), (x, y + h / 2), (x + w / 2, y), (x, y - h / 2)
    up = lambda p, z: (p[0], p[1] - z)
    out.append(f'<ellipse cx="{x + 8}" cy="{y + 8}" rx="{w * 0.62:.0f}" ry="{h * 0.55:.0f}" fill="#000" fill-opacity="0.16"/>')
    out.append(f'<polygon points="{_pts([L, B, up(B, wh), up(L, wh)])}" fill="#ece2cc"/>')
    out.append(f'<polygon points="{_pts([B, R, up(R, wh), up(B, wh)])}" fill="#cbbd9f"/>')
    out.append(f'<polygon points="{_pts([up(L, wh), up(T, wh), up(R, wh), up(B, wh)])}" fill="#ddd2b8"/>')
    for t in (0.3, 0.7):  # sivri kemerli pencereler
        px, py = L[0] + (B[0] - L[0]) * t, L[1] + (B[1] - L[1]) * t - 8
        out.append(f'<path d="M{px - 4:.1f},{py:.1f} L{px - 4:.1f},{py - 9:.1f} Q{px:.1f},{py - 16:.1f} {px + 4:.1f},{py - 7:.1f} L{px + 4:.1f},{py + 2:.1f} Z" fill="#3a4a5a"/>')
    cy = y - wh
    out.append(f'<rect x="{x - 16}" y="{cy - 12}" width="32" height="12" fill="#d6c9ad"/>')
    out.append(f'<path d="M{x - 20},{cy - 10} A20,20 0 0 1 {x + 20},{cy - 10} Z" fill="#6f7f86"/>')
    out.append(f'<path d="M{x - 12},{cy - 22} A12,12 0 0 1 {x - 2},{cy - 29}" fill="none" stroke="#a9b6bb" stroke-width="3" stroke-linecap="round"/>')
    out.append(f'<line x1="{x}" y1="{cy - 30}" x2="{x}" y2="{cy - 40}" stroke="{GOLD_HEX}" stroke-width="2.5"/>')
    # minare
    mx, my = R[0] - 6, R[1] - 2
    out.append(f'<rect x="{mx - 5}" y="{my - 92}" width="10" height="92" fill="#f2ead8" stroke="#b9ab8c" stroke-width="1.5"/>')
    out.append(f'<rect x="{mx - 8}" y="{my - 70}" width="16" height="5" fill="#cdbf9f"/>')
    out.append(f'<polygon points="{_pts([(mx - 6, my - 92), (mx, my - 122), (mx + 6, my - 92)])}" fill="#6f7f86"/>')
    out.append(f'<line x1="{mx}" y1="{my - 122}" x2="{mx}" y2="{my - 130}" stroke="{GOLD_HEX}" stroke-width="2"/>')


def _fountain(out, x, y):
    """Sokak çeşmesi: sekizgen taş havuz, turkuaz su, küçük kubbeli taş."""
    out.append(f'<ellipse cx="{x + 4:.0f}" cy="{y + 6:.0f}" rx="30" ry="14" fill="#000" fill-opacity="0.14"/>')
    out.append(f'<ellipse cx="{x:.0f}" cy="{y + 4:.0f}" rx="28" ry="13" fill="#9f927a"/>')
    out.append(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="28" ry="13" fill="#e2d6bb" stroke="#9f927a" stroke-width="2"/>')
    out.append(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="20" ry="9" fill="#3fb1b3"/>')
    out.append(f'<ellipse cx="{x - 5:.0f}" cy="{y - 2:.0f}" rx="8" ry="3" fill="#ffffff" fill-opacity="0.45"/>')
    out.append(f'<rect x="{x - 5:.0f}" y="{y - 22:.0f}" width="10" height="20" fill="#efe6d2" stroke="#a89a7c" stroke-width="1.2"/>')
    out.append(f'<path d="M{x - 7:.0f},{y - 21:.0f} A7,7 0 0 1 {x + 7:.0f},{y - 21:.0f} Z" fill="#6f7f86"/>')


GOLD_HEX = "#d9a441"


def _mix(hex_color, f):
    c = [int(hex_color[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{max(0, min(255, int(v * f))):02x}" for v in c)


def _cypress(out, x, y):
    out.append(f'<ellipse cx="{x + 5:.0f}" cy="{y + 4:.0f}" rx="12" ry="5" fill="#000" fill-opacity="0.18"/>')
    out.append(f'<ellipse cx="{x:.0f}" cy="{y - 22:.0f}" rx="9" ry="26" fill="#3f5a2e"/>')
    out.append(f'<ellipse cx="{x - 3:.0f}" cy="{y - 28:.0f}" rx="4" ry="14" fill="#ffffff" fill-opacity="0.1"/>')


def _field(out, x, y, seed):
    """Boş arsalarda bostan: çizgili küçük tarla (şehir büyüyünce yerini eve bırakır)."""
    col = "#9a9a55" if seed < 0.18 else "#a8945a"
    out.append(f'<polygon points="{_pts(diamond((x, y), 46, 23))}" fill="{col}" stroke="#7d7440" stroke-width="1.5"/>')
    for k in (-0.5, 0.0, 0.5):
        a, b = (x - 23 * (0.5 - k * 0.5) + 0, y), (x + k * 23, y + 11.5 * (1 - abs(k)))
        out.append(f'<line x1="{x + k * 23 - 11:.0f}" y1="{y - 5 + k * 0:.0f}" x2="{x + k * 23 + 6:.0f}" y2="{y + 4:.0f}" stroke="#6f6a3a" stroke-width="1.5" stroke-opacity="0.6"/>')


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
    stages = [{"level": st["level"], "art": "res://" + ground_path(i)} for i, st in enumerate(STAGES)]
    data = {"version": 3, "ground": stages[0]["art"], "ground_stages": stages, "ground_size": [round(W * SCALE), round(H * SCALE)],
            "ground_scale": round(SCALE, 5), "plots": plots,
            "life": {"streets": streets, "piers": piers, "sea_lane": sea_lane}}
    with open(path, "w") as f:
        f.write(json.dumps(data, ensure_ascii=False, indent="\t") + "\n")


if __name__ == "__main__":
    for i in range(len(STAGES)):
        write_svg(ground_path(i), i)
    write_layout("data/city_layout.json")
