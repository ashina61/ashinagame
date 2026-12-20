"""Ada görünümü için SVG çizimler: zemin (her özel kaynak için bir tane),
kasaba kümeleri ve 8 abide.

Şehir yerleri, ocaklar ve abide data/world.json'daki koordinatlarda durur;
zemin bu koordinatlar çevresinde çizilir, böylece kod ile çizim hep örtüşür.

Çalıştırma: python3 tools/art/island_plan.py
"""
import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORLD = json.loads((ROOT / "data" / "world.json").read_text())
SPOTS = [tuple(s["pos"]) for s in WORLD["spot_layout"]]
WOOD = tuple(WORLD["site_positions"]["kereste"])
SPECIAL = tuple(WORLD["site_positions"]["special"])
MONUMENT = tuple(WORLD["monument_pos"])
# The island view shows world coordinates -850..850 x -500..500.
VX, VY, VW, VH = -850, -500, 1700, 1000
PIXELS = 1.5   # raster scale; the sprite is drawn at 1 / PIXELS
OUT = ROOT / "assets" / "map"


def shade(hex_color, f):
    c = [int(hex_color[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{max(0, min(255, int(v * f))):02x}" for v in c)


def pts(ps):
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in ps)


def shore(scale=1.0, seed=3):
    """Island outline: an ellipse around the spots with gentle bays and capes."""
    rnd = random.Random(seed)
    waves = [(rnd.uniform(0.04, 0.07), k, rnd.uniform(0, 6.28)) for k in (2, 3, 5)]
    waves += [(rnd.uniform(0.012, 0.025), k, rnd.uniform(0, 6.28)) for k in (7, 11, 13)]
    out = []
    for i in range(240):
        a = i / 240 * math.tau
        r = 1.0 + sum(w * math.sin(k * a + ph) for w, k, ph in waves)
        out.append((math.cos(a) * 650 * r * scale, math.sin(a) * 395 * r * scale))
    return out


def shore_radius(a):
    """Distance from the centre to the coast along angle a (on the ellipse scale)."""
    outline = shore()
    i = int(round((a % math.tau) / math.tau * 240)) % 240
    x, y = outline[i]
    return math.hypot(x / 650, y / 395)


def smooth_closed(points, steps=10):
    out = []
    n = len(points)
    for i in range(n):
        p0, p1, p2, p3 = points[i - 1], points[i], points[(i + 1) % n], points[(i + 2) % n]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * (2 * p1[k] + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                                    + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in (0, 1)))
    return out


def path_d(points, closed=True):
    d = "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in points)
    return d + (" Z" if closed else "")


def tree(x, y, s=1.0, col="#4f6b3a", rnd=None):
    rnd = rnd or random
    c2 = shade(col, rnd.uniform(1.05, 1.25))
    return (f'<ellipse cx="{x + 5 * s:.1f}" cy="{y + 3 * s:.1f}" rx="{13 * s:.1f}" ry="{5 * s:.1f}" fill="#000" fill-opacity="0.18"/>'
            f'<rect x="{x - 2 * s:.1f}" y="{y - 10 * s:.1f}" width="{4 * s:.1f}" height="{10 * s:.1f}" fill="#5a3f26"/>'
            f'<circle cx="{x:.1f}" cy="{y - 18 * s:.1f}" r="{12 * s:.1f}" fill="{col}"/>'
            f'<circle cx="{x - 4 * s:.1f}" cy="{y - 22 * s:.1f}" r="{6.5 * s:.1f}" fill="{c2}"/>')


def cypress(x, y, s=1.0):
    return (f'<ellipse cx="{x + 4 * s:.1f}" cy="{y + 2 * s:.1f}" rx="{8 * s:.1f}" ry="{3 * s:.1f}" fill="#000" fill-opacity="0.18"/>'
            f'<ellipse cx="{x:.1f}" cy="{y - 20 * s:.1f}" rx="{6 * s:.1f}" ry="{22 * s:.1f}" fill="#3d5a30"/>'
            f'<ellipse cx="{x - 2 * s:.1f}" cy="{y - 24 * s:.1f}" rx="{2.5 * s:.1f}" ry="{14 * s:.1f}" fill="#557a40"/>')


def rock(x, y, s=1.0, col="#a59a88"):
    return (f'<polygon points="{pts([(x - 14 * s, y), (x - 8 * s, y - 12 * s), (x + 4 * s, y - 15 * s), (x + 14 * s, y - 4 * s), (x + 10 * s, y + 4 * s), (x - 8 * s, y + 5 * s)])}" '
            f'fill="{col}" stroke="{shade(col, 0.65)}" stroke-width="1.5"/>'
            f'<polygon points="{pts([(x - 8 * s, y - 12 * s), (x + 4 * s, y - 15 * s), (x + 2 * s, y - 4 * s), (x - 5 * s, y - 3 * s)])}" fill="{shade(col, 1.15)}"/>')


def near(p, q, dx, dy):
    return ((p[0] - q[0]) / dx) ** 2 + ((p[1] - q[1]) / dy) ** 2 < 1.0


def inside(p, outline_scale=0.93):
    a = math.atan2(p[1] / 395, p[0] / 650)
    return math.hypot(p[0] / 650, p[1] / 395) < shore_radius(a) * outline_scale


def special_patch(res, rnd):
    x0, y0 = SPECIAL
    parts = []
    if res == "mermer":
        parts.append(f'<ellipse cx="{x0}" cy="{y0 + 4}" rx="120" ry="62" fill="#cfc8b8"/>')
        parts.append(f'<ellipse cx="{x0}" cy="{y0 + 4}" rx="120" ry="62" fill="none" stroke="#a79f8e" stroke-width="3"/>')
        for _ in range(14):
            x, y = x0 + rnd.uniform(-95, 95), y0 + rnd.uniform(-45, 45)
            if near((x, y), (x0, y0), 100, 50):
                parts.append(rock(x, y, rnd.uniform(0.9, 1.6), "#e9e4d8"))
    elif res == "kahve":
        parts.append(f'<ellipse cx="{x0}" cy="{y0 + 4}" rx="125" ry="64" fill="#8a6a40"/>')
        for row in range(-3, 4):
            for col in range(-5, 6):
                x, y = x0 + col * 21 + row * 10, y0 + row * 15
                if near((x, y), (x0, y0 + 4), 112, 54):
                    parts.append(f'<circle cx="{x:.0f}" cy="{y - 6:.0f}" r="8" fill="#2f5a2a"/><circle cx="{x - 2:.0f}" cy="{y - 9:.0f}" r="3" fill="#a3342b"/>')
    elif res == "cini":
        parts.append(f'<ellipse cx="{x0}" cy="{y0 + 4}" rx="120" ry="62" fill="#b87a55"/>')
        for dx, dy in ((-60, -10), (10, -25), (60, 15), (-20, 25)):
            parts.append(f'<ellipse cx="{x0 + dx}" cy="{y0 + dy}" rx="26" ry="13" fill="#7d4a33"/>'
                         f'<ellipse cx="{x0 + dx}" cy="{y0 + dy - 2}" rx="20" ry="9" fill="#5f9fb8"/>')
        parts.append(f'<path d="M {x0 + 70} {y0 - 30} a 22 22 0 0 1 44 0 z" fill="#c38d63" stroke="#7d4a33" stroke-width="2"/>')
    else:
        parts.append(f'<ellipse cx="{x0}" cy="{y0 + 4}" rx="125" ry="62" fill="#e3ddcf"/>')
        for _ in range(26):
            x, y = x0 + rnd.uniform(-105, 105), y0 + rnd.uniform(-48, 48)
            if near((x, y), (x0, y0 + 4), 110, 52):
                parts.append(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{rnd.uniform(6, 14):.0f}" ry="{rnd.uniform(3, 6):.0f}" fill="#f7f3ea" stroke="#c9c0ac" stroke-width="1"/>')
    return parts


def ground(res):
    rnd = random.Random(11)
    p = []
    w, h = VW * PIXELS, VH * PIXELS
    p.append(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:.0f}" height="{h:.0f}" viewBox="{VX} {VY} {VW} {VH}">')
    p.append('<defs>'
             '<radialGradient id="sea" cx="50%" cy="48%" r="70%"><stop offset="0" stop-color="#2f8fa3"/><stop offset="0.6" stop-color="#1d6a86"/><stop offset="1" stop-color="#123f5c"/></radialGradient>'
             '<radialGradient id="grass" cx="48%" cy="42%" r="62%"><stop offset="0" stop-color="#9bb565"/><stop offset="0.7" stop-color="#86a352"/><stop offset="1" stop-color="#6f8f45"/></radialGradient>'
             '</defs>')
    p.append(f'<rect x="{VX}" y="{VY}" width="{VW}" height="{VH}" fill="url(#sea)"/>')
    # Waves far out at sea.
    for _ in range(70):
        x, y = rnd.uniform(VX, VX + VW), rnd.uniform(VY, VY + VH)
        if not inside((x, y), 1.18):
            p.append(f'<path d="M {x:.0f} {y:.0f} q 8 -5 16 0 q 8 5 16 0" stroke="#ffffff" stroke-opacity="0.18" stroke-width="2" fill="none"/>')
    p.append(f'<path d="{path_d(shore(1.12))}" fill="#3aa3b0" fill-opacity="0.55"/>')
    p.append(f'<path d="{path_d(shore(1.06))}" fill="#58bcc0" fill-opacity="0.6"/>')
    p.append(f'<path d="{path_d(shore(1.06))}" fill="none" stroke="#ffffff" stroke-opacity="0.35" stroke-width="3" stroke-dasharray="14 10"/>')
    p.append(f'<path d="{path_d(shore(1.03))}" fill="#e6d3a3"/>')
    p.append(f'<path d="{path_d(shore(0.98))}" fill="url(#grass)"/>')
    # Hills: the monument stands on the highest.
    for (x, y, rx, ry) in ((MONUMENT[0], MONUMENT[1] + 20, 190, 95), (-40, 150, 150, 60), (330, -150, 120, 55), (-380, 40, 110, 50)):
        p.append(f'<ellipse cx="{x}" cy="{y + 10}" rx="{rx}" ry="{ry}" fill="#5f7d3a" fill-opacity="0.35"/>')
        p.append(f'<ellipse cx="{x}" cy="{y}" rx="{rx * 0.92:.0f}" ry="{ry * 0.85:.0f}" fill="#a6bf6c" fill-opacity="0.55"/>')
    # Roads: a ring through the town spots and spokes to the monument and sites.
    ring = smooth_closed([(x * 0.94, y * 0.94 + 6) for x, y in SPOTS], 12)
    road = path_d(ring)
    for target in (WOOD, SPECIAL, (0, 300), (-480, -80), (480, -80)):
        a = (target[0], target[1] + 10)
        road += f" M {MONUMENT[0]} {MONUMENT[1] + 40} Q {(a[0] + MONUMENT[0]) / 2:.0f} {(a[1] + MONUMENT[1]) / 2 + 30:.0f} {a[0]:.0f} {a[1]:.0f}"
    p.append(f'<path d="{road}" fill="none" stroke="#8c7550" stroke-width="22" stroke-linecap="round" stroke-linejoin="round" stroke-opacity="0.55"/>')
    p.append(f'<path d="{road}" fill="none" stroke="#d6c193" stroke-width="15" stroke-linecap="round" stroke-linejoin="round"/>')
    # Town spots: a cleared yard and a pier to the sea.
    for x, y in SPOTS:
        a = math.atan2(y / 395, x / 650)
        r = shore_radius(a)
        cx, cy = math.cos(a) * 650 * r * 1.0, math.sin(a) * 395 * r * 1.0
        ux, uy = cx - x, cy - y
        n = math.hypot(ux, uy) or 1
        ex, ey = cx + ux / n * 40, cy + uy / n * 40
        px, py = -uy / n * 6, ux / n * 6
        p.append(f'<polygon points="{pts([(x + px, y + py), (ex + px, ey + py), (ex - px, ey - py), (x - px, y - py)])}" fill="#8a5f3a" stroke="#5e3b20" stroke-width="2"/>')
        for k in (0.55, 0.8, 1.0):
            qx, qy = x + (ex - x) * k, y + (ey - y) * k
            if not inside((qx, qy), 1.0):
                p.append(f'<rect x="{qx - 2:.1f}" y="{qy:.1f}" width="4" height="9" fill="#5e3b20"/>')
        p.append(f'<ellipse cx="{x}" cy="{y + 8}" rx="78" ry="39" fill="#7a6a45" fill-opacity="0.35"/>')
        p.append(f'<ellipse cx="{x}" cy="{y + 4}" rx="72" ry="35" fill="#cdb98c"/>')
        p.append(f'<ellipse cx="{x}" cy="{y + 4}" rx="72" ry="35" fill="none" stroke="#a48c5c" stroke-width="2.5"/>')
    # Monument plaza.
    mx, my = MONUMENT
    p.append(f'<ellipse cx="{mx}" cy="{my + 10}" rx="92" ry="44" fill="#b7a684"/>')
    p.append(f'<ellipse cx="{mx}" cy="{my + 6}" rx="86" ry="40" fill="#e2d5b6" stroke="#a8977a" stroke-width="3"/>')
    for i in range(12):
        a = i / 12 * math.tau
        p.append(cypress(mx + math.cos(a) * 100, my + 10 + math.sin(a) * 50, 0.8)) if math.sin(a) < -0.2 else None
    # The island's special site and the shared grove.
    p.extend(special_patch(res, rnd))
    items = []
    for _ in range(120):
        x, y = WOOD[0] + rnd.gauss(0, 70), WOOD[1] + rnd.gauss(0, 34)
        if near((x, y), WOOD, 170, 80) and not any(near((x, y), s, 95, 50) for s in SPOTS):
            items.append((y, tree(x, y, rnd.uniform(0.9, 1.3), rnd.choice(["#3f5f30", "#4f6b3a", "#456a35"]), rnd)))
    # Scattered trees, cypresses and rocks, away from yards, sites and the plaza.
    keep_out = [(s, 100, 52) for s in SPOTS] + [(WOOD, 170, 80), (SPECIAL, 140, 72), ((mx, my), 120, 62)]
    for _ in range(900):
        x, y = rnd.uniform(-640, 640), rnd.uniform(-390, 390)
        if not inside((x, y), 0.9) or any(near((x, y), c, dx, dy) for c, dx, dy in keep_out):
            continue
        if any(abs(math.hypot(x - rx, y - ry)) < 16 for rx, ry in ring[::2]):
            continue
        kind = rnd.random()
        if kind < 0.55:
            items.append((y, tree(x, y, rnd.uniform(0.7, 1.0), rnd.choice(["#557a3d", "#4f6b3a", "#62874a"]), rnd)))
        elif kind < 0.8:
            items.append((y, cypress(x, y, rnd.uniform(0.7, 1.0))))
        elif kind < 0.86:
            items.append((y, rock(x, y, rnd.uniform(0.6, 1.0))))
        if len(items) > 330:
            break
    # Rocks along the beach.
    for i in range(0, 240, 7):
        x, y = shore(1.01)[i]
        if rnd.random() < 0.5 and not any(near((x, y), s, 140, 80) for s in SPOTS):
            items.append((y, rock(x, y, rnd.uniform(0.6, 1.1), "#9c907c")))
    for _, svg in sorted(items, key=lambda t: t[0]):
        p.append(svg)
    p.append("</svg>")
    return "\n".join(p)


# --- Kasabalar ve abideler (çizim; kod bayrağı ve yazıyı ekler) --------------

def house(x, y, s=1.0, wall="#e9dcc2", roof="#b4593c"):
    w, d, hgt = 16 * s, 8 * s, 16 * s
    return (f'<polygon points="{pts([(x - w, y), (x, y + d), (x, y + d - hgt), (x - w, y - hgt)])}" fill="{shade(wall, 0.85)}"/>'
            f'<polygon points="{pts([(x, y + d), (x + w, y), (x + w, y - hgt), (x, y + d - hgt)])}" fill="{shade(wall, 0.7)}"/>'
            f'<polygon points="{pts([(x - w - 2, y - hgt + 1), (x, y + d - hgt + 2), (x + w + 2, y - hgt + 1), (x, y - hgt - 12 * s)])}" fill="{roof}" stroke="{shade(roof, 0.65)}" stroke-width="1.2"/>'
            f'<polygon points="{pts([(x, y + d - hgt + 2), (x + w + 2, y - hgt + 1), (x, y - hgt - 12 * s)])}" fill="{shade(roof, 0.8)}"/>')


TOWN_LAYOUT = [(0, -10, 1.15), (-34, 4, 1.0), (34, 4, 1.0), (0, 20, 1.0), (-62, 18, 0.9), (62, 18, 0.9), (-28, 34, 0.9), (28, 34, 0.9)]


def town(size):
    """160x130 canvas, anchor (80, 90) = spot centre."""
    n = {1: 2, 2: 4, 3: 6, 4: 8}[size]
    out = ['<svg xmlns="http://www.w3.org/2000/svg" width="240" height="195" viewBox="-80 -90 160 130">']
    if size >= 3:
        out.append(f'<polygon points="{pts([(-76, 18), (0, -22), (76, 18), (0, 54)])}" fill="none" stroke="#9c8f78" stroke-width="5"/>')
    for x, y, s in sorted(TOWN_LAYOUT[:n], key=lambda t: t[1]):
        out.append(house(x, y, s))
    if size >= 4:
        out.append(f'<ellipse cx="0" cy="-36" rx="13" ry="13" fill="#9aa2a8" stroke="#5f666b" stroke-width="1.5"/>')
    out.append("</svg>")
    return "\n".join(out)


def monument(kind):
    """120x150 canvas, anchor (60, 120) = base centre."""
    o = ['<svg xmlns="http://www.w3.org/2000/svg" width="180" height="225" viewBox="-60 -120 120 150">',
         f'<polygon points="{pts([(-44, 0), (0, -22), (44, 0), (0, 22)])}" fill="#cbbd9c" stroke="#8f8065" stroke-width="2"/>']
    stone, dark = "#eadfc6", "#b9a98a"
    if kind == "kandil_kulesi":
        o.append(f'<polygon points="-14,0 -9,-80 9,-80 14,0" fill="{stone}" stroke="{dark}" stroke-width="2"/>'
                 '<rect x="-12" y="-96" width="24" height="16" fill="#f3c86a" stroke="#8b6a3e" stroke-width="2"/>'
                 '<polygon points="-14,-96 0,-112 14,-96" fill="#8b6a3e"/><circle cx="0" cy="-88" r="16" fill="#ffd76a" fill-opacity="0.35"/>')
    elif kind == "yildiz_rasathanesi":
        o.append(f'<rect x="-26" y="-40" width="52" height="40" fill="{stone}" stroke="{dark}" stroke-width="2"/>'
                 '<path d="M -26 -40 A 26 26 0 0 1 26 -40 Z" fill="#7d8590" stroke="#55606a" stroke-width="2"/>'
                 '<line x1="4" y1="-58" x2="30" y2="-84" stroke="#8b6a3e" stroke-width="6"/>')
    elif kind == "saat_kulesi":
        o.append(f'<rect x="-14" y="-92" width="28" height="92" fill="{stone}" stroke="{dark}" stroke-width="2"/>'
                 '<circle cx="0" cy="-70" r="10" fill="#fffaf0" stroke="#3b2f25" stroke-width="2"/><line x1="0" y1="-70" x2="0" y2="-77" stroke="#3b2f25" stroke-width="2"/><line x1="0" y1="-70" x2="5" y2="-70" stroke="#3b2f25" stroke-width="2"/>'
                 '<polygon points="-18,-92 0,-114 18,-92" fill="#7d8590"/>')
    elif kind == "sebil":
        o.append(f'<polygon points="-28,0 -28,-34 0,-46 28,-34 28,0 0,12" fill="{stone}" stroke="{dark}" stroke-width="2"/>'
                 '<rect x="-20" y="-30" width="12" height="22" fill="#5f9fb8"/><rect x="8" y="-30" width="12" height="22" fill="#5f9fb8"/>'
                 '<path d="M -32 -42 Q 0 -78 32 -42 Z" fill="#7d8590" stroke="#55606a" stroke-width="2"/>')
    elif kind == "hazine_burcu":
        o.append(f'<rect x="-22" y="-70" width="44" height="70" fill="#d9c08a" stroke="#9a7d45" stroke-width="2"/>'
                 '<rect x="-26" y="-80" width="52" height="10" fill="#c4a56a"/>'
                 + "".join(f'<rect x="{x}" y="-88" width="8" height="8" fill="#c4a56a"/>' for x in (-26, -12, 4, 18))
                 + '<circle cx="0" cy="-40" r="9" fill="#f3c84a" stroke="#9a7d45" stroke-width="2"/>')
    elif kind == "bereket_ambari":
        o.append(f'<polygon points="-34,0 -34,-38 0,-52 34,-38 34,0 0,14" fill="#c9a274" stroke="#8a643a" stroke-width="2"/>'
                 '<polygon points="-38,-36 0,-72 38,-36 0,-50" fill="#b4593c" stroke="#7a3b26" stroke-width="2"/>'
                 '<ellipse cx="-18" cy="6" rx="9" ry="7" fill="#d8b25a"/><ellipse cx="20" cy="6" rx="9" ry="7" fill="#d8b25a"/>')
    elif kind == "lale_bahcesi":
        o.append('<path d="M -30 -2 Q 0 -50 30 -2" fill="none" stroke="#8b6a3e" stroke-width="5"/>')
        for x, y in ((-26, 2), (-12, -6), (0, 6), (12, -6), (26, 2), (-18, 12), (18, 12)):
            o.append(f'<line x1="{x}" y1="{y}" x2="{x}" y2="{y - 14}" stroke="#4f6b3a" stroke-width="2"/>'
                     f'<path d="M {x - 5} {y - 14} Q {x} {y - 26} {x + 5} {y - 14} Z" fill="#d23a3a"/>')
    else:  # sancak_kulesi
        o.append(f'<polygon points="-16,0 -12,-64 12,-64 16,0" fill="#a59a88" stroke="#6f6658" stroke-width="2"/>'
                 '<line x1="0" y1="-64" x2="0" y2="-110" stroke="#3b2f25" stroke-width="3"/>'
                 '<path d="M 0 -110 L 34 -102 L 0 -92 Z" fill="#b8262b"/>')
    o.append("</svg>")
    return "\n".join(o)


if __name__ == "__main__":
    for res in ("mermer", "kahve", "cini", "guherchile"):
        (OUT / f"island_{res}.svg").write_text(ground(res))
        print("island", res)
    for size in (1, 2, 3, 4):
        (OUT / f"town_{size}.svg").write_text(town(size))
    abides = json.loads((ROOT / "data" / "abides.json").read_text())["abides"]
    for a in abides:
        (OUT / f"abide_{a['id']}.svg").write_text(monument(a["id"]))
    print("towns and", len(abides), "monuments")
