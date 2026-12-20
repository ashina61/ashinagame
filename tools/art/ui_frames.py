"""Arayüz çerçeveleri (SVG, 2x çizilir; oyunda yarı boyda dokuz parçalı kullanılır).

Aynı adla bir PNG gelirse (assets/ui/frames/<ad>.png, yine 2x) oyun onu kullanır.
Çalıştırma: python3 tools/art/ui_frames.py
"""
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets/ui/frames"

GOLD = """<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="#fbe7a6"/><stop offset="0.35" stop-color="#e2b456"/>
<stop offset="0.7" stop-color="#a8752c"/><stop offset="1" stop-color="#f0cf7c"/></linearGradient>"""
GOLD_H = """<linearGradient id="goldh" x1="0" y1="0" x2="1" y2="1">
<stop offset="0" stop-color="#fbe7a6"/><stop offset="0.5" stop-color="#c8923a"/><stop offset="1" stop-color="#f3d58a"/></linearGradient>"""


def svg(w, h, defs, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            f'<defs>{defs}</defs>{body}</svg>')


def grad(gid, stops, vertical=True):
    x2, y2 = ("0", "1") if vertical else ("1", "0")
    s = "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops)
    return f'<linearGradient id="{gid}" x1="0" y1="0" x2="{x2}" y2="{y2}">{s}</linearGradient>'


def rgrad(gid, stops, cx="0.5", cy="0.35", r="0.7"):
    s = "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops)
    return f'<radialGradient id="{gid}" cx="{cx}" cy="{cy}" r="{r}">{s}</radialGradient>'


def corner_flourish(x, y, sx, sy):
    """Small gilded rumi leaf in a corner (sx, sy = ±1 mirror)."""
    p = (f"M{x},{y + sy * 34} C{x + sx * 4},{y + sy * 14} {x + sx * 14},{y + sy * 4} {x + sx * 34},{y} "
         f"C{x + sx * 22},{y + sy * 10} {x + sx * 14},{y + sy * 14} {x + sx * 12},{y + sy * 12} "
         f"C{x + sx * 14},{y + sy * 14} {x + sx * 10},{y + sy * 22} {x},{y + sy * 34}Z")
    return (f'<path d="{p}" fill="url(#gold)" stroke="#5a3a17" stroke-width="2"/>'
            f'<circle cx="{x + sx * 14}" cy="{y + sy * 14}" r="5" fill="#b8362b" stroke="#5a3a17" stroke-width="2"/>')


FRAMES = {}

# Üst bar: koyu cilalı ahşap, altta altın şerit (2x: 256x140, kenar 40/20/40/30)
FRAMES["topbar"] = svg(256, 140, GOLD + grad("wood", [("0", "#4a3020"), ("0.55", "#2a1a10"), ("1", "#1a100a")]),
    '<rect width="256" height="140" fill="url(#wood)"/>'
    '<rect y="0" width="256" height="4" fill="#6e4b30"/>'
    '<rect y="112" width="256" height="16" fill="url(#gold)"/>'
    '<rect y="110" width="256" height="3" fill="#3a230f"/><rect y="128" width="256" height="3" fill="#3a230f"/>'
    '<rect y="131" width="256" height="9" fill="#000" fill-opacity="0.35"/>'
    '<path d="M0 60h256" stroke="#ffffff" stroke-opacity="0.04" stroke-width="30"/>')

# Kaynak kapsülü: içi koyu, altın kenar (2x: 240x84, kenar 44/24)
FRAMES["capsule"] = svg(240, 84, GOLD + grad("inset", [("0", "#0e0805"), ("1", "#2c1c12")]),
    '<rect x="2" y="2" width="236" height="80" rx="40" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    '<rect x="9" y="9" width="222" height="66" rx="33" fill="url(#inset)" stroke="#5a3a17" stroke-width="2"/>'
    '<rect x="20" y="13" width="200" height="12" rx="6" fill="#ffffff" fill-opacity="0.06"/>')

# Madalyon: altın halka, çini mavisi mine (2x: 192x192)
def medallion(name, c0, c1, c2):
    FRAMES[name] = svg(192, 192, GOLD + GOLD_H + rgrad("enamel", [("0", c0), ("0.6", c1), ("1", c2)]),
        '<circle cx="96" cy="100" r="90" fill="#000" fill-opacity="0.35"/>'
        '<circle cx="96" cy="94" r="90" fill="url(#gold)" stroke="#3a230f" stroke-width="4"/>'
        '<circle cx="96" cy="94" r="78" fill="url(#goldh)" stroke="#6b4519" stroke-width="2"/>'
        '<circle cx="96" cy="94" r="70" fill="url(#enamel)" stroke="#2b1a0c" stroke-width="4"/>'
        '<ellipse cx="96" cy="58" rx="50" ry="24" fill="#ffffff" fill-opacity="0.12"/>'
        + "".join(f'<circle cx="{96 + 84 * __import__("math").cos(a * 0.7854):.1f}" cy="{94 + 84 * __import__("math").sin(a * 0.7854):.1f}" r="4" fill="#fff3cf" stroke="#6b4519" stroke-width="1.5"/>' for a in range(8)))

medallion("medallion", "#3f8fb0", "#1d5a7a", "#0f3149")
medallion("medallion_active", "#e0664a", "#a8321f", "#5e170c")
medallion("medallion_dark", "#5a4232", "#33231a", "#1a110b")

# Panel: koyu deri/ahşap, çift altın çerçeve, köşe süsleri (2x: 256x256, kenar 64)
FRAMES["panel"] = svg(256, 256, GOLD + grad("leather", [("0", "#3a271b"), ("0.5", "#2a1c14"), ("1", "#1e140e")]),
    '<rect x="2" y="2" width="252" height="252" rx="18" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    '<rect x="9" y="9" width="238" height="238" rx="13" fill="url(#leather)" stroke="#3a230f" stroke-width="2"/>'
    '<rect x="18" y="18" width="220" height="220" rx="8" fill="none" stroke="#c99a5b" stroke-opacity="0.55" stroke-width="2"/>'
    + corner_flourish(14, 14, 1, 1) + corner_flourish(242, 14, -1, 1)
    + corner_flourish(14, 242, 1, -1) + corner_flourish(242, 242, -1, -1))

# Liste satırı (2x: 96x80, kenar 20)
FRAMES["row"] = svg(96, 80, grad("rowg", [("0", "#3b2a1e"), ("1", "#2a1d15")]),
    '<rect x="2" y="2" width="92" height="76" rx="14" fill="url(#rowg)" stroke="#7a5a38" stroke-width="2.5"/>'
    '<rect x="8" y="6" width="80" height="6" rx="3" fill="#ffffff" fill-opacity="0.05"/>')

# Düğmeler (2x: 120x96, kenar 28/24/28/32)
def button(name, top, mid, bottom, rim, pressed=False):
    dy = 6 if pressed else 0
    lip = "" if pressed else '<rect x="4" y="12" width="112" height="80" rx="20" fill="#000" fill-opacity="0.4"/>'
    FRAMES[name] = svg(120, 96, GOLD + grad("face", [("0", top), ("0.5", mid), ("1", bottom)]),
        lip +
        f'<rect x="4" y="{4 + dy}" width="112" height="80" rx="20" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
        f'<rect x="10" y="{10 + dy}" width="100" height="68" rx="15" fill="url(#face)" stroke="{rim}" stroke-width="2"/>'
        + ("" if pressed else f'<rect x="18" y="{14 + dy}" width="84" height="16" rx="8" fill="#ffffff" fill-opacity="0.18"/>'))

button("button_primary", "#e06446", "#b23a24", "#7a2112", "#5e170c")
button("button_primary_pressed", "#9e3420", "#8a2a1b", "#6a1c10", "#5e170c", True)
button("button", "#7a5a40", "#56402e", "#3a2a1e", "#2a1a10")
button("button_pressed", "#4a3626", "#3e2d20", "#2e2118", "#2a1a10", True)
FRAMES["button_disabled"] = svg(120, 96, grad("face", [("0", "#4a4038"), ("1", "#2e2722")]),
    '<rect x="4" y="4" width="112" height="80" rx="20" fill="#6b5d4c" stroke="#2a221c" stroke-width="3"/>'
    '<rect x="10" y="10" width="100" height="68" rx="15" fill="url(#face)"/>')

# Başlık kurdelesi (2x: 480x96, kenar 80/0)
FRAMES["ribbon"] = svg(480, 96, GOLD + grad("red", [("0", "#d0523a"), ("0.5", "#a8321f"), ("1", "#6e1c10")]),
    '<path d="M0 30h60v56H0l22-28z" fill="#7a2112" stroke="#3a1008" stroke-width="3"/>'
    '<path d="M480 30h-60v56h60l-22-28z" fill="#7a2112" stroke="#3a1008" stroke-width="3"/>'
    '<rect x="40" y="8" width="400" height="70" rx="6" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    '<rect x="46" y="14" width="388" height="58" rx="4" fill="url(#red)"/>'
    '<rect x="46" y="18" width="388" height="10" fill="#ffffff" fill-opacity="0.12"/>')

# Görev tomarı (Vezir'in tavsiyesi): açık parşömen (2x: 200x120, kenar 40/28)
FRAMES["scroll"] = svg(200, 120, GOLD + grad("paper", [("0", "#f6e7c4"), ("1", "#dcc293")]),
    '<rect x="14" y="10" width="172" height="100" rx="6" fill="url(#paper)" stroke="#6b4519" stroke-width="3"/>'
    '<rect x="2" y="4" width="22" height="112" rx="11" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    '<rect x="176" y="4" width="22" height="112" rx="11" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    '<path d="M30 22h140M30 98h140" stroke="#b08a52" stroke-width="2" stroke-dasharray="6 6"/>')


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, body in FRAMES.items():
        (OUT / f"{name}.svg").write_text(body)
    print(len(FRAMES), "çerçeve")


if __name__ == "__main__":
    main()
