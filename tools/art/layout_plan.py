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
