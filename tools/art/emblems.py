"""Oyuncu armaları (profil madalyonu). Krem renkli siluet, koyu ince kontur, 128x128.

Oyun armayı oyuncunun sancak rengindeki yuvarlak zeminin üstüne çizer.
Aynı adla bir PNG gelirse (assets/ui/emblems/<ad>.png) oyun onu kullanır.
Çalıştırma: python3 tools/art/emblems.py
"""
import math
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets/ui/emblems"
FILL = "#f6ecd6"
GOLD = "#e2b456"
INK = "#2b1a0c"


def svg(body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">'
            f'<g fill="{FILL}" stroke="{INK}" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">{body}</g></svg>')


def star(cx, cy, r_out, r_in, n, rot=-90.0):
    pts = []
    for k in range(n * 2):
        r = r_out if k % 2 == 0 else r_in
        a = math.radians(rot + k * 180.0 / n)
        pts.append(f"{cx + r * math.cos(a):.1f},{cy + r * math.sin(a):.1f}")
    return " ".join(pts)


EMBLEMS = {
    # ay yıldız
    "hilal": '<path d="M86 30.1A44 44 0 1 0 86 97.9A36 36 0 1 1 86 30.1Z"/>'
             f'<polygon points="{star(101, 64, 16, 6.5, 5, -90)}"/>',
    # sekiz köşeli yıldız (iki kare)
    "yildiz": f'<polygon points="{star(64, 64, 48, 30, 8, -90)}"/><circle cx="64" cy="64" r="13" fill="{GOLD}"/>',
    # lale
    "lale": '<path d="M64 84C40 78 34 52 40 30c8 10 14 14 18 14 2-12 4-20 6-26 2 6 4 14 6 26 4 0 10-4 18-14 6 22 0 48-24 54z"/>'
            '<path d="M64 84v32" fill="none" stroke-width="5"/>'
            '<path d="M64 108c-10-2-22-10-26-22 12 0 22 8 26 22zM64 102c8-2 18-10 22-20-10 0-20 8-22 20z"/>',
    # nar
    "nar": '<path d="M64 32c26 0 44 18 44 42s-20 42-44 42-44-18-44-42 18-42 44-42z"/>'
           '<path d="M50 34l4-16 10 10 10-10 4 16z"/>'
           f'<circle cx="52" cy="72" r="5" fill="{GOLD}"/><circle cx="70" cy="66" r="5" fill="{GOLD}"/><circle cx="64" cy="86" r="5" fill="{GOLD}"/><circle cx="80" cy="84" r="5" fill="{GOLD}"/>',
    # selvi
    "selvi": '<path d="M64 10c14 24 22 50 22 74 0 14-10 24-22 24s-22-10-22-24c0-24 8-50 22-74z"/>'
             '<path d="M64 108v12" fill="none" stroke-width="6"/><path d="M64 30v70M52 56l12 10 12-10M50 78l14 10 14-10" fill="none" stroke-width="2"/>',
    # kadırga
    "gemi": '<path d="M14 80h100l-14 24H28z"/><path d="M62 20v60" fill="none" stroke-width="5"/>'
            '<path d="M64 24c20 10 30 26 30 46H64z"/><path d="M60 30c-14 8-22 22-22 40h22z"/>'
            '<path d="M62 14l14 6-14 6z" fill="#c8442c"/><path d="M30 104l-6 12M46 104l-4 12M62 104v12M78 104l4 12M94 104l6 12" fill="none" stroke-width="3"/>',
    # kule
    "kule": '<path d="M38 116V48h52v68z"/><path d="M32 48V30h12v8h10v-8h20v8h10v-8h12v18z"/>'
            f'<path d="M56 116V92c0-10 16-10 16 0v24z" fill="{INK}"/><path d="M58 58h12v14H58z" fill="{INK}"/>',
    # pala
    "pala": '<path d="M28 108l12-12c24-20 46-46 58-82 6 36-10 70-46 98l-12 4z"/>'
            f'<path d="M22 92l18 18" fill="none" stroke-width="7"/><path d="M22 92l18 18" fill="none" stroke="{GOLD}" stroke-width="3"/>'
            '<path d="M14 116l14-14" fill="none" stroke-width="7"/><circle cx="12" cy="118" r="5"/>',
    # kalkan
    "kalkan": '<circle cx="64" cy="64" r="48"/><circle cx="64" cy="64" r="34" fill="none" stroke-width="3"/>'
              f'<circle cx="64" cy="64" r="12" fill="{GOLD}"/>'
              + "".join(f'<circle cx="{64 + 41 * math.cos(a * math.pi / 4):.1f}" cy="{64 + 41 * math.sin(a * math.pi / 4):.1f}" r="4" fill="{GOLD}"/>' for a in range(8)),
    # kartal
    "kartal": '<path d="M64 40c-8 0-12 6-12 12 0 8 6 12 12 14 6-2 12-6 12-14 0-6-4-12-12-12z"/>'
              '<path d="M52 56C36 44 20 40 6 44c10 6 14 12 18 20-6 0-10 2-12 6 12 2 22 4 30 10z"/>'
              '<path d="M76 56c16-12 32-16 46-12-10 6-14 12-18 20 6 0 10 2 12 6-12 2-22 4-30 10z"/>'
              '<path d="M52 66l-4 40 16-10 16 10-4-40z"/><path d="M64 46l10 4-10 4z" fill="#e2b456"/>',
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, body in EMBLEMS.items():
        (OUT / f"{name}.svg").write_text(svg(body))
    print(len(EMBLEMS), "arma")


if __name__ == "__main__":
    main()
