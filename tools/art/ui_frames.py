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

# İznik paleti: lacivert zemin, turkuaz ve mercan çini, altın kenar.
NAVY, NAVY2, NAVY3 = "#13233f", "#1d3157", "#0b1629"
TURQ, CORAL, CREAM = "#2a9d9f", "#c8442c", "#f6ecd6"


def lale(x, y, s=1.0, flip=1):
    """Küçük çini lalesi: mercan taç, turkuaz yapraklar (köşe süsü)."""
    k = s
    return (f'<g transform="translate({x},{y}) scale({k * flip},{k})">'
            '<path d="M0 10 C-14 4 -16 -10 -10 -20 C-6 -12 -2 -12 0 -22 C2 -12 6 -12 10 -20 C16 -10 14 4 0 10Z" '
            f'fill="{CORAL}" stroke="#5e170c" stroke-width="2"/>'
            f'<path d="M0 10 C-4 18 -14 22 -22 18 C-14 14 -8 12 0 10Z" fill="{TURQ}" stroke="#0d3f40" stroke-width="1.5"/>'
            f'<path d="M0 10 C4 18 14 22 22 18 C14 14 8 12 0 10Z" fill="{TURQ}" stroke="#0d3f40" stroke-width="1.5"/>'
            '<circle cx="0" cy="-4" r="3" fill="#f3d58a"/></g>')


# Kaynak kapsülü: altın kenar, lacivert mine (2x: 240x84, kenar 44/24)
FRAMES["capsule"] = svg(240, 84, GOLD + grad("inset", [("0", NAVY3), ("1", NAVY2)]),
    '<rect x="2" y="4" width="236" height="80" rx="40" fill="#000" fill-opacity="0.35"/>'
    '<rect x="2" y="2" width="236" height="78" rx="39" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    '<rect x="8" y="8" width="224" height="66" rx="33" fill="url(#inset)" stroke="#0b1629" stroke-width="2"/>'
    f'<rect x="12" y="12" width="216" height="58" rx="29" fill="none" stroke="{TURQ}" stroke-opacity="0.55" stroke-width="2"/>'
    '<rect x="24" y="14" width="192" height="12" rx="6" fill="#ffffff" fill-opacity="0.07"/>')

# Oyuncu levhası: lacivert, altında turkuaz şerit (2x: 200x100, kenar 24)
FRAMES["plaque"] = svg(200, 100, GOLD + grad("pl", [("0", "#1f3560"), ("1", NAVY)]),
    '<rect x="2" y="6" width="196" height="92" rx="16" fill="#000" fill-opacity="0.35"/>'
    '<rect x="2" y="2" width="196" height="90" rx="16" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    '<rect x="7" y="7" width="186" height="80" rx="12" fill="url(#pl)"/>'
    f'<rect x="7" y="74" width="186" height="8" fill="{TURQ}"/>'
    f'<rect x="7" y="82" width="186" height="5" rx="2" fill="{CORAL}"/>'
    '<rect x="14" y="11" width="172" height="10" rx="5" fill="#ffffff" fill-opacity="0.07"/>')

# Madalyon: altın halka, mine (2x: 192x192)
def medallion(name, c0, c1, c2):
    import math
    FRAMES[name] = svg(192, 192, GOLD + GOLD_H + rgrad("enamel", [("0", c0), ("0.6", c1), ("1", c2)]),
        '<circle cx="96" cy="100" r="90" fill="#000" fill-opacity="0.35"/>'
        '<circle cx="96" cy="94" r="90" fill="url(#gold)" stroke="#3a230f" stroke-width="4"/>'
        '<circle cx="96" cy="94" r="78" fill="url(#goldh)" stroke="#6b4519" stroke-width="2"/>'
        '<circle cx="96" cy="94" r="70" fill="url(#enamel)" stroke="#2b1a0c" stroke-width="4"/>'
        '<circle cx="96" cy="94" r="62" fill="none" stroke="#ffffff" stroke-opacity="0.18" stroke-width="2" stroke-dasharray="4 7"/>'
        '<ellipse cx="96" cy="58" rx="50" ry="24" fill="#ffffff" fill-opacity="0.13"/>'
        + "".join(f'<circle cx="{96 + 84 * math.cos(a * 0.7854):.1f}" cy="{94 + 84 * math.sin(a * 0.7854):.1f}" r="4" fill="#fff3cf" stroke="#6b4519" stroke-width="1.5"/>' for a in range(8)))

medallion("medallion", "#3f8fb0", "#1d5a7a", "#0f3149")
medallion("medallion_active", "#e0664a", "#b23a24", "#5e170c")
medallion("medallion_teal", "#5fd0cc", "#2a9d9f", "#11585a")
medallion("medallion_dark", "#2f4a78", "#1b2d4e", "#0b1629")

# Pencere: altın kenar, çini bordür (lacivert, turkuaz, mercan), köşelerde lale (2x: 256x256, kenar 64)
FRAMES["panel"] = svg(256, 256, GOLD + grad("deep", [("0", "#1c3055"), ("0.5", "#15274a"), ("1", "#0f1d38")]),
    '<rect x="2" y="2" width="252" height="252" rx="16" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    f'<rect x="8" y="8" width="240" height="240" rx="12" fill="{NAVY3}"/>'
    f'<rect x="13" y="13" width="230" height="230" rx="10" fill="none" stroke="{TURQ}" stroke-width="5"/>'
    f'<rect x="20" y="20" width="216" height="216" rx="8" fill="none" stroke="{CORAL}" stroke-width="2"/>'
    '<rect x="24" y="24" width="208" height="208" rx="6" fill="url(#deep)" stroke="#c89a4a" stroke-width="2"/>'
    + lale(30, 34, 0.9) + lale(226, 34, 0.9, -1)
    + '<g transform="translate(0,256) scale(1,-1)">' + lale(30, 34, 0.9) + lale(226, 34, 0.9, -1) + '</g>')

# Liste satırı (2x: 96x80, kenar 20)
FRAMES["row"] = svg(96, 80, grad("rowg", [("0", "#24406d"), ("1", "#1a2f53")]),
    '<rect x="2" y="2" width="92" height="76" rx="14" fill="url(#rowg)" stroke="#b8924a" stroke-width="2.5"/>'
    f'<rect x="6" y="70" width="84" height="4" rx="2" fill="{TURQ}" fill-opacity="0.55"/>'
    '<rect x="8" y="6" width="80" height="6" rx="3" fill="#ffffff" fill-opacity="0.06"/>')

# Düğmeler (2x: 120x96, kenar 28/24/28/32)
def button(name, top, mid, bottom, rim, pressed=False):
    dy = 6 if pressed else 0
    lip = "" if pressed else '<rect x="4" y="12" width="112" height="80" rx="20" fill="#000" fill-opacity="0.4"/>'
    FRAMES[name] = svg(120, 96, GOLD + grad("face", [("0", top), ("0.5", mid), ("1", bottom)]),
        lip +
        f'<rect x="4" y="{4 + dy}" width="112" height="80" rx="20" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
        f'<rect x="10" y="{10 + dy}" width="100" height="68" rx="15" fill="url(#face)" stroke="{rim}" stroke-width="2"/>'
        + ("" if pressed else f'<rect x="18" y="{14 + dy}" width="84" height="16" rx="8" fill="#ffffff" fill-opacity="0.18"/>'))

button("button_primary", "#e06446", "#c8442c", "#7a2112", "#5e170c")
button("button_primary_pressed", "#a8361f", "#8a2a1b", "#6a1c10", "#5e170c", True)
button("button", "#2f8f95", "#1f6a78", "#163f5c", "#0b1629")
button("button_pressed", "#1d5f6c", "#184d60", "#123349", "#0b1629", True)
FRAMES["button_disabled"] = svg(120, 96, grad("face", [("0", "#46526a"), ("1", "#2a3245")]),
    '<rect x="4" y="4" width="112" height="80" rx="20" fill="#6d7284" stroke="#1a1f2b" stroke-width="3"/>'
    '<rect x="10" y="10" width="100" height="68" rx="15" fill="url(#face)"/>')

# Başlık kurdelesi (2x: 480x96, kenar 80/0)
FRAMES["ribbon"] = svg(480, 96, GOLD + grad("red", [("0", "#e0664a"), ("0.5", CORAL), ("1", "#7a2112")]),
    '<path d="M0 30h60v56H0l22-28z" fill="#7a2112" stroke="#3a1008" stroke-width="3"/>'
    '<path d="M480 30h-60v56h60l-22-28z" fill="#7a2112" stroke="#3a1008" stroke-width="3"/>'
    '<rect x="40" y="8" width="400" height="70" rx="6" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    '<rect x="46" y="14" width="388" height="58" rx="4" fill="url(#red)"/>'
    '<rect x="46" y="18" width="388" height="10" fill="#ffffff" fill-opacity="0.14"/>')

# Sivri kemer tepeliği: pencerenin üstünde başlığın arkasında durur (2x: 360x120, tek parça)
FRAMES["crest"] = svg(360, 120, GOLD + grad("archf", [("0", "#24406d"), ("1", NAVY)]),
    '<path d="M8 120 C8 80 120 64 180 6 C240 64 352 80 352 120Z" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    '<path d="M22 120 C24 88 128 74 180 22 C232 74 336 88 338 120Z" fill="url(#archf)"/>'
    f'<path d="M40 120 C44 94 134 82 180 38 C226 82 316 94 320 120" fill="none" stroke="{TURQ}" stroke-width="4"/>'
    + lale(180, 70, 0.9))

# Görev tomarı (Vezir'in sözü): açık parşömen (2x: 200x120, kenar 40/28)
FRAMES["scroll"] = svg(200, 120, GOLD + grad("paper", [("0", "#fbf1dc"), ("1", "#e6d2a8")]),
    '<rect x="14" y="10" width="172" height="100" rx="6" fill="url(#paper)" stroke="#6b4519" stroke-width="3"/>'
    '<rect x="2" y="4" width="22" height="112" rx="11" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    '<rect x="176" y="4" width="22" height="112" rx="11" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    f'<path d="M30 20h140M30 100h140" stroke="{TURQ}" stroke-opacity="0.6" stroke-width="2" stroke-dasharray="6 6"/>')

# Alt şerit (inşa menüsü): üstünde çini bordürlü lacivert levha (2x: 128x128, kenar 40/24)
FRAMES["sheet"] = svg(128, 128, GOLD + grad("sh", [("0", "#1a2d50"), ("1", "#0d1a31")]),
    '<rect x="0" y="0" width="128" height="128" fill="url(#sh)"/>'
    '<rect x="0" y="0" width="128" height="8" fill="url(#gold)"/>'
    f'<rect x="0" y="8" width="128" height="10" fill="{TURQ}"/>'
    f'<rect x="0" y="18" width="128" height="4" fill="{CORAL}"/>'
    '<rect x="0" y="22" width="128" height="3" fill="url(#gold)"/>')

# Resimli kart: krem zemin, altın kenar (2x: 120x160, kenar 28)
FRAMES["card"] = svg(120, 160, GOLD + grad("cr", [("0", "#fbf3e2"), ("1", "#ead9b5")]),
    '<rect x="2" y="6" width="116" height="152" rx="14" fill="#000" fill-opacity="0.35"/>'
    '<rect x="2" y="2" width="116" height="152" rx="14" fill="url(#gold)" stroke="#3a230f" stroke-width="3"/>'
    '<rect x="8" y="8" width="104" height="140" rx="10" fill="url(#cr)"/>')
FRAMES["card_locked"] = svg(120, 160, grad("cl", [("0", "#b9bcc4"), ("1", "#8d919c")]),
    '<rect x="2" y="2" width="116" height="152" rx="14" fill="#5d6170" stroke="#262a35" stroke-width="3"/>'
    '<rect x="8" y="8" width="104" height="140" rx="10" fill="url(#cl)"/>')


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, body in FRAMES.items():
        (OUT / f"{name}.svg").write_text(body)
    print(len(FRAMES), "çerçeve")


if __name__ == "__main__":
    main()
