"""Dünya (deniz) haritası için SVG: deniz, harita ızgarası, pusula ve
data/world.json'daki her adanın küçük çizimi.

Adaların yeri sabit olduğu için zemine basılır; bayrak, isim, seçim ve
gemiler oyunda kodla çizilir (scripts/world_map.gd).

Çalıştırma: python3 tools/art/world_plan.py
"""
import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORLD = json.loads((ROOT / "data" / "world.json").read_text())
TILE = (300, 200)
CENTER = (4, 4)
VX, VY, VW, VH = -1450, -1000, 2900, 2000
PIXELS = 1.0
OUT = ROOT / "assets" / "map" / "world_sea.svg"
SPECIAL = {
    "mermer": ("#e6e0d2", "#b7ae9c"), "kahve": ("#6b4a2e", "#2f5a2a"),
    "cini": ("#b87a55", "#5f9fb8"), "guherchile": ("#efe9dc", "#cfc6b2"),
}


def pts(ps):
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in ps)


def island_xy(isl):
    gx, gy = isl["pos"]
    return ((gx - CENTER[0]) * TILE[0], (gy - CENTER[1]) * TILE[1])


def outline(cx, cy, rx, ry, rnd, n=72):
    waves = [(rnd.uniform(0.05, 0.1), k, rnd.uniform(0, 6.28)) for k in (2, 3)]
    waves += [(rnd.uniform(0.02, 0.04), k, rnd.uniform(0, 6.28)) for k in (5, 7)]
    out = []
    for i in range(n):
        a = i / n * math.tau
        r = 1 + sum(w * math.sin(k * a + ph) for w, k, ph in waves)
        out.append((cx + math.cos(a) * rx * r, cy + math.sin(a) * ry * r))
    return out


def scaled(poly, cx, cy, f, dy=0.0):
    return [(cx + (x - cx) * f, cy + (y - cy) * f + dy) for x, y in poly]


def tree(x, y, s, col):
    return (f'<circle cx="{x:.1f}" cy="{y - 5 * s:.1f}" r="{5 * s:.1f}" fill="{col}"/>'
            f'<circle cx="{x - 1.5 * s:.1f}" cy="{y - 6.5 * s:.1f}" r="{2.2 * s:.1f}" fill="#7c9d55"/>')


def island(isl, rnd):
    cx, cy = island_xy(isl)
    shape = outline(cx, cy, 98, 60, rnd)
    out = [
        f'<polygon points="{pts(scaled(shape, cx, cy, 1.32))}" fill="#3aa0ad" fill-opacity="0.45"/>',
        f'<polygon points="{pts(scaled(shape, cx, cy, 1.15))}" fill="#5ab9bd" fill-opacity="0.55"/>',
        f'<polygon points="{pts(scaled(shape, cx, cy, 1.0, 6))}" fill="#8f7a52"/>',
        f'<polygon points="{pts(shape)}" fill="#e3cf9f"/>',
        f'<polygon points="{pts(scaled(shape, cx, cy, 0.86, -2))}" fill="#8fab58"/>',
        f'<ellipse cx="{cx - 6:.0f}" cy="{cy - 10:.0f}" rx="44" ry="20" fill="#a3bd6a" fill-opacity="0.7"/>',
    ]
    # Grove on the west, the special site on the east, the monument on top.
    items = []
    for _ in range(18):
        x, y = cx - 38 + rnd.gauss(0, 13), cy + 6 + rnd.gauss(0, 7)
        items.append((y, tree(x, y, rnd.uniform(0.9, 1.25), rnd.choice(["#3f5f30", "#4f6b3a"]))))
    base, accent = SPECIAL.get(isl["resource"], ("#ccc", "#999"))
    out.append(f'<ellipse cx="{cx + 40:.0f}" cy="{cy + 8:.0f}" rx="24" ry="12" fill="{base}" stroke="{accent}" stroke-width="2"/>')
    for i in range(4):
        out.append(f'<circle cx="{cx + 30 + i * 7:.0f}" cy="{cy + 6 + (i % 2) * 4:.0f}" r="2.6" fill="{accent}"/>')
    # Little white towns around the coast.
    for i in range(7):
        a = i / 7 * math.tau + rnd.uniform(-0.2, 0.2)
        x, y = cx + math.cos(a) * 70, cy + math.sin(a) * 40
        items.append((y, f'<rect x="{x - 4:.1f}" y="{y - 5:.1f}" width="8" height="6" fill="#efe4cc"/>'
                         f'<polygon points="{pts([(x - 5, y - 5), (x, y - 9), (x + 5, y - 5)])}" fill="#b4593c"/>'))
    items.append((cy - 22, f'<rect x="{cx - 3:.0f}" y="{cy - 46:.0f}" width="6" height="24" fill="#efe4cc" stroke="#9c8f78" stroke-width="1"/>'
                            f'<polygon points="{pts([(cx - 5, cy - 46), (cx, cy - 54), (cx + 5, cy - 46)])}" fill="#8b6a3e"/>'))
    for _, svg in sorted(items, key=lambda t: t[0]):
        out.append(svg)
    return out


def compass(x, y, r):
    o = [f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="#e8d7ae" stroke-opacity="0.5" stroke-width="3"/>',
         f'<circle cx="{x}" cy="{y}" r="{r * 0.82:.0f}" fill="none" stroke="#e8d7ae" stroke-opacity="0.3" stroke-width="1.5"/>']
    for i in range(16):
        a = i / 16 * math.tau
        long = r * (1.0 if i % 4 == 0 else 0.62 if i % 2 == 0 else 0.4)
        w = r * (0.16 if i % 4 == 0 else 0.09)
        tip = (x + math.cos(a) * long, y + math.sin(a) * long)
        l = (x + math.cos(a + 1.57) * w, y + math.sin(a + 1.57) * w)
        rr = (x + math.cos(a - 1.57) * w, y + math.sin(a - 1.57) * w)
        o.append(f'<polygon points="{pts([l, tip, (x, y)])}" fill="#f3e3c2" fill-opacity="0.75"/>'
                 f'<polygon points="{pts([rr, tip, (x, y)])}" fill="#b89b62" fill-opacity="0.75"/>')
    o.append(f'<text x="{x}" y="{y - r - 12}" text-anchor="middle" font-family="serif" font-size="34" font-weight="bold" fill="#f3e3c2" fill-opacity="0.8">K</text>')
    return o


def main():
    rnd = random.Random(7)
    w, h = VW * PIXELS, VH * PIXELS
    p = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:.0f}" height="{h:.0f}" viewBox="{VX} {VY} {VW} {VH}">',
         '<defs><radialGradient id="deep" cx="50%" cy="50%" r="75%"><stop offset="0" stop-color="#1f7590"/>'
         '<stop offset="0.65" stop-color="#155a78"/><stop offset="1" stop-color="#0b3350"/></radialGradient></defs>',
         f'<rect x="{VX}" y="{VY}" width="{VW}" height="{VH}" fill="url(#deep)"/>']
    # Lighter shoals and darker deeps.
    for _ in range(26):
        x, y = rnd.uniform(VX, VX + VW), rnd.uniform(VY, VY + VH)
        p.append(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{rnd.uniform(120, 300):.0f}" ry="{rnd.uniform(60, 150):.0f}" '
                 f'fill="{rnd.choice(["#2a86a0", "#0f4866"])}" fill-opacity="0.25"/>')
    # Sea chart grid with column letters and row numbers.
    for gx in range(10):
        x = (gx - CENTER[0] - 0.5) * TILE[0]
        p.append(f'<line x1="{x}" y1="{VY}" x2="{x}" y2="{VY + VH}" stroke="#e8d7ae" stroke-opacity="0.09" stroke-width="2"/>')
    for gy in range(10):
        y = (gy - CENTER[1] - 0.5) * TILE[1]
        p.append(f'<line x1="{VX}" y1="{y}" x2="{VX + VW}" y2="{y}" stroke="#e8d7ae" stroke-opacity="0.09" stroke-width="2"/>')
    for gx in range(9):
        x = (gx - CENTER[0]) * TILE[0]
        p.append(f'<text x="{x}" y="{VY + 36}" text-anchor="middle" font-family="serif" font-size="26" fill="#e8d7ae" fill-opacity="0.35">{"ABCDEFGHI"[gx]}</text>')
    for gy in range(9):
        y = (gy - CENTER[1]) * TILE[1]
        p.append(f'<text x="{VX + 22}" y="{y + 9}" font-family="serif" font-size="26" fill="#e8d7ae" fill-opacity="0.35">{gy + 1}</text>')
    # Waves.
    for _ in range(260):
        x, y = rnd.uniform(VX, VX + VW), rnd.uniform(VY, VY + VH)
        s = rnd.uniform(0.7, 1.4)
        p.append(f'<path d="M {x:.0f} {y:.0f} q {7 * s:.1f} {-4 * s:.1f} {14 * s:.1f} 0 q {7 * s:.1f} {4 * s:.1f} {14 * s:.1f} 0" '
                 f'stroke="#ffffff" stroke-opacity="{rnd.uniform(0.08, 0.2):.2f}" stroke-width="2" fill="none"/>')
    # Islets and reefs in empty cells.
    taken = {tuple(isl["pos"]) for isl in WORLD["islands"]}
    for gx in range(9):
        for gy in range(9):
            if (gx, gy) in taken or rnd.random() > 0.35:
                continue
            x = (gx - CENTER[0]) * TILE[0] + rnd.uniform(-90, 90)
            y = (gy - CENTER[1]) * TILE[1] + rnd.uniform(-50, 50)
            shape = outline(x, y, rnd.uniform(14, 26), rnd.uniform(8, 14), rnd, 24)
            p.append(f'<polygon points="{pts(scaled(shape, x, y, 1.6))}" fill="#3aa0ad" fill-opacity="0.35"/>')
            p.append(f'<polygon points="{pts(shape)}" fill="#a59a88" stroke="#776d5e" stroke-width="1.5"/>')
    p.extend(compass(VX + VW - 150, VY + VH - 150, 90))
    for isl in WORLD["islands"]:
        p.extend(island(isl, random.Random(isl["id"])))
    p.append("</svg>")
    OUT.write_text("\n".join(p))
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
