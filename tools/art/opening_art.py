"""Açılış ekranı yer tutucusu: gün batımında denizden görülen bir Osmanlı liman şehri.

Gemini'den `acilis.png` gelince oyun onu kullanır (docs/GEMINI_KOMUTLARI.md, 26).
Çıktı: assets/ui/acilis.svg (1920x1080). Çalıştırma: python3 tools/art/opening_art.py
"""
import math
import random

W, H = 1920, 1080
HORIZON = 640


def pts(ps):
    return " ".join(f"{x:.0f},{y:.0f}" for x, y in ps)


def main() -> None:
    rnd = random.Random(1453)
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">', "<defs>",
         '<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#13233f"/><stop offset="0.45" stop-color="#7a3b5a"/>'
         '<stop offset="0.75" stop-color="#e0703f"/><stop offset="1" stop-color="#f6c46a"/></linearGradient>',
         '<linearGradient id="sea" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c8693f"/><stop offset="0.25" stop-color="#5b3a5c"/>'
         '<stop offset="1" stop-color="#0b1629"/></linearGradient>',
         '<radialGradient id="sun"><stop offset="0" stop-color="#fff3c4"/><stop offset="0.5" stop-color="#ffd27a"/><stop offset="1" stop-color="#ffd27a" stop-opacity="0"/></radialGradient>',
         "</defs>",
         f'<rect width="{W}" height="{HORIZON}" fill="url(#sky)"/>',
         f'<circle cx="1180" cy="{HORIZON - 40}" r="260" fill="url(#sun)" opacity="0.8"/>',
         f'<circle cx="1180" cy="{HORIZON - 40}" r="70" fill="#fff0c0"/>']
    for k in range(6):   # thin clouds
        y = 150 + k * 55
        x = rnd.uniform(0, W)
        o.append(f'<ellipse cx="{x:.0f}" cy="{y}" rx="{rnd.uniform(160, 320):.0f}" ry="10" fill="#f6c46a" opacity="{0.12 + 0.04 * k:.2f}"/>')
    # far hills and the city on them
    hill = [(0, HORIZON)] + [(x, HORIZON - 70 - 60 * math.sin(x / 300) - 40 * math.sin(x / 130 + 1)) for x in range(0, W + 1, 40)] + [(W, HORIZON)]
    o.append(f'<polygon points="{pts(hill)}" fill="#3a2440"/>')
    city = "#2a1a33"
    base = HORIZON - 120
    for k in range(70):   # houses
        x = 260 + k * 19 + rnd.uniform(-6, 6)
        h = rnd.uniform(20, 46)
        o.append(f'<rect x="{x:.0f}" y="{base + 40 - h:.0f}" width="24" height="{h + 80:.0f}" fill="{city}"/>')
    for cx, r, mins in [(820, 95, 2), (1420, 70, 2), (560, 55, 1), (1100, 48, 0), (1640, 44, 1)]:
        y = base - 10
        o.append(f'<rect x="{cx - r - 10}" y="{y - 30}" width="{2 * r + 20}" height="200" fill="{city}"/>')
        o.append(f'<path d="M{cx - r},{y - 30} A{r},{r * 0.95} 0 0 1 {cx + r},{y - 30} Z" fill="{city}"/>')
        o.append(f'<line x1="{cx}" y1="{y - 30 - r * 0.95}" x2="{cx}" y2="{y - 60 - r * 0.95}" stroke="{city}" stroke-width="5"/>')
        for s in ([-1, 1] if mins == 2 else [1] if mins == 1 else []):
            mx = cx + s * (r + 60)
            o.append(f'<rect x="{mx - 9}" y="{y - 190}" width="18" height="260" fill="{city}"/>')
            o.append(f'<rect x="{mx - 14}" y="{y - 140}" width="28" height="8" fill="{city}"/>')
            o.append(f'<polygon points="{pts([(mx - 10, y - 190), (mx, y - 250), (mx + 10, y - 190)])}" fill="{city}"/>')
    o.append(f'<rect x="0" y="{HORIZON - 30}" width="{W}" height="30" fill="{city}"/>')
    # the sea, the sun's path and waves
    o.append(f'<rect y="{HORIZON}" width="{W}" height="{H - HORIZON}" fill="url(#sea)"/>')
    for k in range(26):
        y = HORIZON + 8 + k * k * 0.9
        w = 40 + k * 14
        o.append(f'<rect x="{1180 - w / 2 + rnd.uniform(-20, 20):.0f}" y="{y:.0f}" width="{w:.0f}" height="{2 + k * 0.25:.1f}" rx="2" fill="#ffd98a" opacity="{0.7 - k * 0.024:.2f}"/>')
    for k in range(40):
        y = HORIZON + 20 + rnd.uniform(0, H - HORIZON - 40)
        x = rnd.uniform(0, W)
        o.append(f'<path d="M{x:.0f},{y:.0f} q12,-6 24,0" fill="none" stroke="#f6c46a" stroke-opacity="0.18" stroke-width="2"/>')
    # galleys with red sails
    for x, y, s in [(420, HORIZON + 70, 1.0), (1560, HORIZON + 110, 1.3), (900, HORIZON + 40, 0.6)]:
        hull = [(x - 90 * s, y), (x + 90 * s, y), (x + 70 * s, y + 18 * s), (x - 70 * s, y + 18 * s)]
        o.append(f'<polygon points="{pts(hull)}" fill="#1a0f14"/>')
        o.append(f'<line x1="{x}" y1="{y}" x2="{x}" y2="{y - 110 * s}" stroke="#1a0f14" stroke-width="{4 * s:.1f}"/>')
        o.append(f'<polygon points="{pts([(x + 3 * s, y - 105 * s), (x + 70 * s, y - 40 * s), (x + 3 * s, y - 20 * s)])}" fill="#b8262b"/>')
        for k in range(8):
            ox = x - 70 * s + k * 18 * s
            o.append(f'<line x1="{ox:.0f}" y1="{y + 14 * s:.0f}" x2="{ox - 10 * s:.0f}" y2="{y + 34 * s:.0f}" stroke="#1a0f14" stroke-width="2"/>')
    for k in range(7):   # seagulls
        x, y = rnd.uniform(300, 1700), rnd.uniform(120, 380)
        s = rnd.uniform(0.6, 1.2)
        o.append(f'<path d="M{x - 14 * s:.0f},{y:.0f} q{7 * s:.0f},-8 {14 * s:.0f},0 q{7 * s:.0f},-8 {14 * s:.0f},0" fill="none" stroke="#2a1a33" stroke-width="3"/>')
    o.append("</svg>")
    with open("assets/ui/acilis.svg", "w") as f:
        f.write("\n".join(o))


if __name__ == "__main__":
    main()
