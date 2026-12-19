"""Şehir yerleşim planı: Gemini'ye "bu düzeni aynen boya" diye verilecek şema.

Ortada büyük Divan meydanı, eşit 18 arsa, surlar ve kapı yeri, limanda 3 arsa,
burunda Korsan Kalesi yeri. Çıktılar: docs/referans/yerlesim_plani.png (etiketli),
yerlesim_plani_gemini.png (yazısız, Gemini için)
"""
from PIL import Image, ImageDraw, ImageFont

W, H = 2560, 1440
CX, CY = 1180, 610
S = 175
PLOT = 0.32          # arsa yarı genişliği (ızgara biriminde)
DIVAN = 0.62
WALL = 2.72


def P(i, j):
    return (CX + S * (i + j), CY + S * (i - j) / 2)


def square(i, j, h):
    return [P(i - h, j - h), P(i - h, j + h), P(i + h, j + h), P(i + h, j - h)]


LAND = [(i, j) for i in range(-1, 2) for j in range(-1, 2) if (i, j) != (0, 0)]
LAND += [(-2, -2), (-2, -1), (-2, 0), (-2, 1), (-1, 2), (0, 2), (1, 2), (2, 2), (2, 1), (-1, -2)]
HARBOR = [(3.35, -1.3), (3.35, 0.0), (3.35, 1.3)]
GATE = (-WALL, 0.0)
PIRATE = (3.85, 3.45)


def main(labels: bool, out: str):
    img = Image.new("RGB", (W, H), (38, 120, 150))
    d = ImageDraw.Draw(img)
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 44)
    small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 30)
    # kara: surların çevresinde geniş arazi, sahil sağ altta
    d.polygon([P(-9, -9), P(-9, 9), P(3.95, 9), P(3.95, -9)], fill=(150, 170, 95))
    d.polygon([P(3.75, -9), P(3.75, 9), P(4.05, 9), P(4.05, -9)], fill=(222, 205, 150))
    # korsan burnu ve geçit
    d.polygon(square(*PIRATE, 0.75), fill=(140, 130, 110))
    d.polygon([P(3.0, 2.55), P(3.0, 2.85), P(PIRATE[0], PIRATE[1] - 0.15), P(PIRATE[0], PIRATE[1] - 0.45)], fill=(160, 150, 130))
    # tepeler (sol üst)
    for c, r in [((-5.5, 1.5), 1.6), ((-4.8, -2.5), 1.3), ((-3.5, 4.8), 1.4)]:
        d.polygon(square(*c, r), fill=(120, 140, 80))
    # sur içi taş zemin + rıhtım
    d.polygon(square(0, 0, WALL), fill=(196, 186, 165))
    d.polygon([P(WALL, -2.4), P(WALL, 2.4), P(3.8, 2.4), P(3.8, -2.4)], fill=(200, 190, 170))
    # kapıdan çıkan yol
    d.polygon([P(-9, -0.18), P(-9, 0.18), P(-WALL, 0.18), P(-WALL, -0.18)], fill=(190, 170, 130))
    # surlar: kalın şerit, köşelerde kule
    t = 0.1
    for a, b in [((-WALL, -WALL), (-WALL, WALL)), ((-WALL, WALL), (WALL, WALL)), ((WALL, -WALL), (-WALL, -WALL))]:
        (i0, j0), (i1, j1) = a, b
        d.polygon([P(min(i0, i1) - t, min(j0, j1) - t), P(min(i0, i1) - t, max(j0, j1) + t), P(max(i0, i1) + t, max(j0, j1) + t), P(max(i0, i1) + t, min(j0, j1) - t)], fill=(110, 95, 75))
    # deniz tarafı sur: liman kapısı boşluğu bırakılır
    for j0, j1 in [(-WALL, -0.5), (0.5, WALL)]:
        d.polygon([P(WALL - t, j0), P(WALL - t, j1), P(WALL + t, j1), P(WALL + t, j0)], fill=(110, 95, 75))
    for c in [(-WALL, -WALL), (-WALL, WALL), (WALL, WALL), (WALL, -WALL)]:
        d.polygon(square(*c, 0.22), fill=(95, 80, 62))
    # arsalar
    def plot(i, j, h, fill, label, f=font):
        d.polygon(square(i, j, h), fill=fill, outline=(60, 50, 40), width=4)
        if labels:
            x, y = P(i, j)
            d.text((x, y), label, fill=(40, 30, 20), font=f, anchor="mm")
    d.polygon(square(0, 0, DIVAN + 0.18), fill=(214, 206, 188))
    plot(0, 0, DIVAN, (236, 214, 160), "DİVAN")
    for n, (i, j) in enumerate(sorted(LAND, key=lambda p: (P(*p)[1], P(*p)[0])), 1):
        plot(i, j, PLOT, (232, 222, 196), str(n))
    for n, (i, j) in enumerate(HARBOR, 1):
        plot(i, j, PLOT, (170, 205, 225), f"L{n}", small)
    plot(GATE[0], GATE[1], 0.34, (200, 120, 90), "SUR", small)
    plot(PIRATE[0], PIRATE[1], 0.36, (60, 50, 50), "", small)
    if not labels:
        img.save(out)
        return
    x, y = P(*PIRATE)
    d.text((x, y), "KORSAN", fill=(240, 230, 210), font=small, anchor="mm")
    # açıklama
    legend = ["DİVAN: merkez, büyük meydan", "1-18: eşit bina arsaları", "L1-L3: liman arsaları (rıhtım)",
              "SUR: sur kapısı yeri, surlar şehri sarar", "KORSAN: burunda korsan kalesi yeri"]
    for k, line in enumerate(legend):
        d.text((40, 40 + k * 40), line, fill=(255, 255, 255), font=small)
    img.save(out)


if __name__ == "__main__":
    main(True, "docs/referans/yerlesim_plani.png")
    main(False, "docs/referans/yerlesim_plani_gemini.png")
