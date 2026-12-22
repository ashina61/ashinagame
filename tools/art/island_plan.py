"""Ada görünümü için SVG çizimler: kasaba kümeleri ve 8 abide.
Zemin artık boyalı: tools/gorsel/ada.py.

Çalıştırma: python3 tools/art/island_plan.py
"""
import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# The island view shows world coordinates -850..850 x -500..500.
VX, VY, VW, VH = -850, -500, 1700, 1000
PIXELS = 1.5   # raster scale; the sprite is drawn at 1 / PIXELS
OUT = ROOT / "assets" / "map"


def shade(hex_color, f):
    c = [int(hex_color[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{max(0, min(255, int(v * f))):02x}" for v in c)


def pts(ps):
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in ps)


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
    for size in (1, 2, 3, 4):
        (OUT / f"town_{size}.svg").write_text(town(size))
    abides = json.loads((ROOT / "data" / "abides.json").read_text())["abides"]
    for a in abides:
        (OUT / f"abide_{a['id']}.svg").write_text(monument(a["id"]))
    print("towns and", len(abides), "monuments")
