"""Görseli henüz gelmemiş binalar için SVG yer tutucu binalar.

Oyunun bina kuralına uyar: 512x512 tuval, taş temel elması 360 px genişliğinde,
köşeleri y=372'de, ortası x=256'da. Gerçek görsel gelince dosya değiştirilir.

Çalıştırma: python3 tools/art/building_svg.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CX, CY, HW, HH = 256, 372, 180, 90


def P(u, v, z=0.0):
    """Temel üzerindeki (u, v) ∈ [-1, 1] noktası, z yüksekliğinde (piksel)."""
    return (CX + (u - v) * HW / 2 * 1.0 + 0, CY + (u + v) * HH / 2 - z)


def pts(ps):
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in ps)


def shade(hex_color, f):
    c = [int(hex_color[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{max(0, min(255, int(v * f))):02x}" for v in c)


class B:
    def __init__(self):
        self.parts = []

    def poly(self, ps, fill, stroke=None, sw=2, op=1.0):
        s = f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"' if stroke else ""
        self.parts.append(f'<polygon points="{pts(ps)}" fill="{fill}" fill-opacity="{op}"{s}/>')

    def raw(self, s):
        self.parts.append(s)

    def foundation(self, color="#d9ccb0"):
        self.poly([P(-1, 1, -10), P(1, 1, -10), P(1, 1), P(-1, 1)], shade(color, 0.62))
        self.poly([P(1, -1, -10), P(1, 1, -10), P(1, 1), P(1, -1)], shade(color, 0.75))
        self.poly([P(-1, -1), P(1, -1), P(1, 1), P(-1, 1)], color, shade(color, 0.7), 3)

    def box(self, u0, v0, u1, v1, h, wall, z0=0.0):
        """Duvar kutusu: ön iki yüz ve üst yüz."""
        self.poly([P(u0, v1, z0), P(u1, v1, z0), P(u1, v1, z0 + h), P(u0, v1, z0 + h)], shade(wall, 0.82), shade(wall, 0.6), 2)
        self.poly([P(u1, v0, z0), P(u1, v1, z0), P(u1, v1, z0 + h), P(u1, v0, z0 + h)], shade(wall, 0.66), shade(wall, 0.5), 2)
        self.poly([P(u0, v0, z0 + h), P(u1, v0, z0 + h), P(u1, v1, z0 + h), P(u0, v1, z0 + h)], wall, shade(wall, 0.7), 2)

    def gable(self, u0, v0, u1, v1, z, rise, roof):
        """Mahya v yönünde uzanan kırma çatı."""
        um = (u0 + u1) / 2
        self.poly([P(u0, v0, z), P(u0, v1, z), P(um, v1, z + rise), P(um, v0, z + rise)], shade(roof, 1.1), shade(roof, 0.6), 2)
        self.poly([P(um, v0, z + rise), P(um, v1, z + rise), P(u1, v1, z), P(u1, v0, z)], shade(roof, 0.78), shade(roof, 0.55), 2)
        self.poly([P(u0, v1, z), P(u1, v1, z), P(um, v1, z + rise)], shade(roof, 0.9), shade(roof, 0.55), 2)

    def dome(self, u, v, z, r, color="#7d8590"):
        x, y = P(u, v, z)
        self.raw(f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{r:.1f}" ry="{r * 0.5:.1f}" fill="{shade(color, 0.7)}"/>')
        self.raw(f'<path d="M {x - r:.1f} {y:.1f} A {r:.1f} {r * 0.95:.1f} 0 0 1 {x + r:.1f} {y:.1f} A {r:.1f} {r * 0.5:.1f} 0 0 1 {x - r:.1f} {y:.1f} Z" fill="{color}" stroke="{shade(color, 0.6)}" stroke-width="2"/>')
        self.raw(f'<path d="M {x - r * 0.55:.1f} {y - r * 0.55:.1f} A {r * 0.6:.1f} {r * 0.6:.1f} 0 0 1 {x - r * 0.05:.1f} {y - r * 0.9:.1f}" fill="none" stroke="#ffffff" stroke-opacity="0.45" stroke-width="4" stroke-linecap="round"/>')

    def window_left(self, u, v, z, w=0.12, h=26, color="#3b2f25"):
        """Sol (v=sabit) yüze pencere."""
        self.poly([P(u, v, z), P(u + w, v, z), P(u + w, v, z + h), P(u, v, z + h)], color)

    def window_right(self, u, v, z, w=0.12, h=26, color="#3b2f25"):
        self.poly([P(u, v, z), P(u, v + w, z), P(u, v + w, z + h), P(u, v, z + h)], color)

    def svg(self):
        return ('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">\n'
                + "\n".join(self.parts) + "\n</svg>\n")


def kahvehane():
    b = B(); b.foundation()
    b.box(-0.7, -0.6, 0.5, 0.6, 70, "#c9a274")
    b.gable(-0.78, -0.68, 0.58, 0.68, 70, 55, "#b65a3c")
    for u in (-0.5, -0.15, 0.2):
        b.window_left(u, 0.6, 22, 0.16, 30)
    b.window_right(0.5, -0.3, 0, 0.25, 44, "#5a3b24")
    # asma çardağı ve tabureler
    b.poly([P(0.55, -0.7, 60), P(0.95, -0.7, 60), P(0.95, 0.7, 60), P(0.55, 0.7, 60)], "#6f8a3c", "#4d6129", 2, 0.85)
    for v in (-0.6, 0.6):
        b.poly([P(0.93, v, 0), P(0.96, v, 0), P(0.96, v, 60), P(0.93, v, 60)], "#6b4a2e")
    for v in (-0.3, 0.1, 0.45):
        x, y = P(0.78, v, 10)
        b.raw(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="12" ry="6" fill="#8a5a34"/>')
    return b


def hamam():
    b = B(); b.foundation()
    b.box(-0.75, -0.75, 0.65, 0.65, 60, "#efe4cc")
    for u, v, r in ((-0.15, -0.15, 70), (-0.55, 0.35, 34), (0.4, -0.5, 34), (0.4, 0.35, 34), (-0.55, -0.5, 30)):
        b.dome(u, v, 60, r)
    for u in (-0.6, -0.2, 0.2):
        b.window_left(u, 0.65, 18, 0.1, 24)
    x, y = P(0.5, 0.5, 150)
    b.raw(f'<ellipse cx="{x:.0f}" cy="{y - 20:.0f}" rx="22" ry="14" fill="#ffffff" fill-opacity="0.5"/>')
    return b


def iskele():
    b = B(); b.foundation("#cfc3a8")
    b.box(-0.9, -0.9, -0.2, -0.1, 55, "#d8cbb0")
    b.gable(-0.95, -0.95, -0.15, -0.05, 55, 40, "#a9533a")
    # ahşap iskele denize doğru
    b.box(-0.1, 0.1, 1.0, 0.55, 8, "#9a6a40")
    for u in (0.1, 0.4, 0.7, 0.95):
        b.box(u, 0.1, u + 0.04, 0.14, 26, "#6b4a2e", -18)
    # vinç
    b.poly([P(-0.05, -0.6, 0), P(0.02, -0.6, 0), P(0.02, -0.6, 150), P(-0.05, -0.6, 150)], "#6b4a2e")
    x0, y0 = P(-0.02, -0.6, 150); x1, y1 = P(0.6, 0.0, 150)
    b.raw(f'<line x1="{x0:.0f}" y1="{y0:.0f}" x2="{x1:.0f}" y2="{y1:.0f}" stroke="#6b4a2e" stroke-width="8"/>')
    x2, y2 = P(0.6, 0.0, 70)
    b.raw(f'<line x1="{x1:.0f}" y1="{y1:.0f}" x2="{x2:.0f}" y2="{y2:.0f}" stroke="#333" stroke-width="2"/>')
    b.box(0.5, -0.1, 0.7, 0.1, 22, "#b5885a", 48)
    for u, v in ((0.3, -0.7), (0.5, -0.5), (0.3, -0.45)):
        b.box(u, v, u + 0.16, v + 0.16, 22, "#b5885a")
    return b


def kervansaray():
    b = B(); b.foundation()
    wall = "#e3d2b0"
    b.box(-0.85, -0.85, 0.75, -0.55, 75, wall)
    b.box(-0.85, -0.55, -0.55, 0.75, 75, wall)
    b.box(0.45, -0.55, 0.75, 0.75, 75, wall)
    b.box(-0.55, 0.45, 0.45, 0.75, 75, wall)
    # taç kapı
    b.box(-0.2, 0.62, 0.2, 0.85, 110, "#d4bf98")
    b.poly([P(-0.08, 0.85, 0), P(0.08, 0.85, 0), P(0.08, 0.85, 60), P(0, 0.85, 75), P(-0.08, 0.85, 60)], "#4a3626")
    for u in (-0.75, -0.45, 0.35, 0.6):
        b.window_left(u, 0.75, 35, 0.08, 18)
    b.dome(-0.7, -0.7, 75, 22); b.dome(0.6, -0.7, 75, 22)
    # deve
    x, y = P(0.6, 0.95, 0)
    b.raw(f'<ellipse cx="{x:.0f}" cy="{y - 26:.0f}" rx="24" ry="13" fill="#b88a55"/><rect x="{x - 16:.0f}" y="{y - 20:.0f}" width="5" height="20" fill="#8a643a"/><rect x="{x + 11:.0f}" y="{y - 20:.0f}" width="5" height="20" fill="#8a643a"/><path d="M {x + 20:.0f} {y - 30:.0f} L {x + 30:.0f} {y - 50:.0f} L {x + 38:.0f} {y - 48:.0f}" stroke="#b88a55" stroke-width="7" fill="none"/>')
    return b


def hafiyehane():
    b = B(); b.foundation("#cdbf9f")
    b.box(-0.45, -0.45, 0.35, 0.35, 130, "#8f8274")
    b.box(-0.5, -0.5, 0.4, 0.4, 12, "#6d6155", 130)
    b.gable(-0.55, -0.55, 0.45, 0.45, 142, 40, "#5c3a2e")
    for z in (25, 80):
        b.window_left(-0.3, 0.35, z, 0.18, 28, "#3c2c20")
        b.window_right(0.35, -0.25, z, 0.2, 28, "#3c2c20")
    x, y = P(0.35, 0.3, 70)
    b.raw(f'<circle cx="{x + 8:.0f}" cy="{y:.0f}" r="7" fill="#ffcf5a"/><circle cx="{x + 8:.0f}" cy="{y:.0f}" r="16" fill="#ffcf5a" fill-opacity="0.25"/>')
    return b


def korsan_kalesi():
    b = B(); b.foundation("#8f8574")
    stone = "#7d7568"
    b.box(-0.85, -0.85, 0.75, -0.6, 70, stone)
    b.box(-0.85, -0.6, -0.6, 0.75, 70, stone)
    b.box(-0.3, -0.3, 0.45, 0.45, 110, "#6e675c")
    x, y = P(0.45, 0.6, 0)
    b.raw(f'<rect x="{x - 40:.0f}" y="{y - 150:.0f}" width="80" height="150" fill="#6a6358" stroke="#4a443c" stroke-width="2"/>')
    b.raw(f'<ellipse cx="{x:.0f}" cy="{y - 150:.0f}" rx="40" ry="20" fill="#857d70" stroke="#4a443c" stroke-width="2"/>')
    b.raw(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="40" ry="20" fill="#5a544b"/>')
    b.raw(f'<rect x="{x - 40:.0f}" y="{y - 20:.0f}" width="80" height="20" fill="#5a544b"/>')
    fx, fy = P(0.05, 0.05, 110)
    b.raw(f'<line x1="{fx:.0f}" y1="{fy:.0f}" x2="{fx:.0f}" y2="{fy - 120:.0f}" stroke="#3b2f25" stroke-width="5"/>')
    b.raw(f'<path d="M {fx:.0f} {fy - 120:.0f} L {fx + 70:.0f} {fy - 105:.0f} L {fx:.0f} {fy - 85:.0f} Z" fill="#1d1d1d"/>')
    b.raw(f'<circle cx="{fx + 26:.0f}" cy="{fy - 104:.0f}" r="7" fill="#e8e0cc"/>')
    return b


def _logs(b, u, v, n=3, z=0):
    for i in range(n):
        x, y = P(u, v + i * 0.12, z)
        b.raw(f'<rect x="{x - 34:.0f}" y="{y - 12:.0f}" width="68" height="14" rx="7" fill="#8a5a34" stroke="#5e3b20" stroke-width="2"/>'
              f'<circle cx="{x + 34:.0f}" cy="{y - 5:.0f}" r="7" fill="#d7aa72" stroke="#5e3b20" stroke-width="2"/>')


def _blocks(b, items, color="#e9e4d8"):
    for u, v, s in items:
        b.box(u, v, u + s, v + s, s * 120, color)


def _minaret(b, u, v, h, color="#efe6d2"):
    x, y = P(u, v, 0)
    b.raw(f'<rect x="{x - 11:.0f}" y="{y - h:.0f}" width="22" height="{h:.0f}" fill="{color}" stroke="{shade(color, 0.6)}" stroke-width="2"/>')
    b.raw(f'<rect x="{x - 16:.0f}" y="{y - h * 0.72:.0f}" width="32" height="8" fill="{shade(color, 0.8)}"/>')
    b.raw(f'<path d="M {x - 11:.0f} {y - h:.0f} L {x:.0f} {y - h - 42:.0f} L {x + 11:.0f} {y - h:.0f} Z" fill="#7d8590" stroke="#555" stroke-width="2"/>')


def baltaci_ocagi():
    b = B(); b.foundation("#cdbf9f")
    b.box(-0.85, -0.85, 0.05, -0.05, 60, "#a8784a")
    b.gable(-0.9, -0.9, 0.1, 0.0, 60, 45, "#7a4f2c")
    b.window_left(-0.55, -0.05, 15, 0.2, 30)
    _logs(b, 0.45, -0.75, 3)
    _logs(b, 0.45, -0.75, 2, 14)
    # testere tezgâhı ve kütük
    b.box(-0.6, 0.35, 0.2, 0.55, 22, "#8a5a34")
    x, y = P(0.6, 0.6, 0)
    b.raw(f'<ellipse cx="{x:.0f}" cy="{y - 18:.0f}" rx="26" ry="13" fill="#d7aa72" stroke="#5e3b20" stroke-width="2"/><rect x="{x - 26:.0f}" y="{y - 18:.0f}" width="52" height="18" fill="#8a5a34"/>')
    return b


def tascibasi():
    b = B(); b.foundation("#d6d0c2")
    b.box(-0.85, -0.85, 0.0, 0.0, 65, "#cfc6b4")
    b.gable(-0.9, -0.9, 0.05, 0.05, 65, 40, "#9a4b33")
    b.window_left(-0.6, 0.0, 15, 0.22, 34, "#4a3e33")
    _blocks(b, [(0.2, -0.8, 0.3), (0.55, -0.8, 0.3), (0.35, -0.45, 0.25), (-0.7, 0.3, 0.3), (-0.3, 0.45, 0.22), (0.4, 0.3, 0.35)])
    return b


def kahve_degirmeni():
    b = B(); b.foundation("#cdbf9f")
    b.box(-0.45, -0.45, 0.35, 0.35, 120, "#e2d2b4")
    b.gable(-0.5, -0.5, 0.4, 0.4, 120, 50, "#7a4a30")
    x, y = P(0.38, 0.0, 135)
    for ang in (20, 110, 200, 290):
        b.raw(f'<rect x="{x - 6:.0f}" y="{y - 95:.0f}" width="12" height="95" fill="#f2ead8" stroke="#6b4a2e" stroke-width="2" transform="rotate({ang} {x:.0f} {y:.0f})"/>')
    b.raw(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="9" fill="#6b4a2e"/>')
    b.window_left(-0.2, 0.35, 20, 0.16, 32)
    for u, v in ((-0.8, 0.5), (-0.6, 0.65), (0.6, 0.6)):
        px, py = P(u, v, 0)
        b.raw(f'<ellipse cx="{px:.0f}" cy="{py - 16:.0f}" rx="18" ry="20" fill="#a07a50" stroke="#6b4a2e" stroke-width="2"/>')
    return b


def cinihane():
    b = B(); b.foundation("#d7cdb6")
    b.box(-0.85, -0.6, 0.3, 0.2, 70, "#f0ebe0")
    b.gable(-0.9, -0.65, 0.35, 0.25, 70, 42, "#a9533a")
    for i, u in enumerate((-0.7, -0.45, -0.2, 0.05)):
        b.poly([P(u, 0.2, 18), P(u + 0.18, 0.2, 18), P(u + 0.18, 0.2, 48), P(u, 0.2, 48)], "#2f6aa3" if i % 2 == 0 else "#3e9c9a", "#1d3f63", 2)
    b.box(0.45, -0.3, 0.9, 0.2, 40, "#b98a62")
    b.dome(0.68, -0.05, 40, 40, "#b98a62")
    x, y = P(0.68, -0.05, 120)
    b.raw(f'<ellipse cx="{x:.0f}" cy="{y - 10:.0f}" rx="16" ry="10" fill="#999" fill-opacity="0.45"/>')
    for u in (-0.6, -0.2, 0.2):
        b.box(u, 0.45, u + 0.25, 0.75, 6, "#2f6aa3")
    return b


def baruthane():
    b = B(); b.foundation("#bfb5a2")
    b.box(-0.8, -0.8, 0.4, 0.2, 55, "#8f877a")
    b.box(-0.85, -0.85, 0.45, 0.25, 10, "#6f685d", 55)
    b.dome(-0.2, -0.3, 65, 50, "#6f6a62")
    b.poly([P(-0.35, 0.2, 0), P(-0.05, 0.2, 0), P(-0.05, 0.2, 40), P(-0.35, 0.2, 40)], "#3a2f25")
    for u, v in ((0.6, -0.6), (0.75, -0.3), (0.6, 0.0), (0.4, 0.55), (0.7, 0.5)):
        x, y = P(u, v, 0)
        b.raw(f'<rect x="{x - 15:.0f}" y="{y - 36:.0f}" width="30" height="36" rx="8" fill="#8a5a34" stroke="#4a2f1a" stroke-width="2"/><line x1="{x - 15:.0f}" y1="{y - 24:.0f}" x2="{x + 15:.0f}" y2="{y - 24:.0f}" stroke="#4a2f1a" stroke-width="2"/><line x1="{x - 15:.0f}" y1="{y - 12:.0f}" x2="{x + 15:.0f}" y2="{y - 12:.0f}" stroke="#4a2f1a" stroke-width="2"/>')
    return b


def neccarhane():
    b = B(); b.foundation("#cdbf9f")
    b.box(-0.85, -0.85, 0.2, 0.1, 62, "#b98d5c")
    b.gable(-0.9, -0.9, 0.25, 0.15, 62, 44, "#8a4a2e")
    for u in (-0.75, -0.45, -0.15):
        b.poly([P(u, 0.1, 0), P(u + 0.04, 0.1, 0), P(u + 0.04, 0.1, 62), P(u, 0.1, 62)], "#7a5332")
    b.window_left(-0.62, 0.1, 18, 0.14, 26)
    for i in range(4):
        b.box(0.35, -0.8 + i * 0.02, 0.95, -0.25 + i * 0.02, 7, "#d2a46c", i * 7)
    b.box(-0.5, 0.4, 0.3, 0.65, 26, "#8a5a34")
    return b


def mimar_odasi():
    b = B(); b.foundation("#d9ccb0")
    b.box(-0.85, -0.85, 0.15, 0.15, 85, "#eadcc0")
    b.box(-0.9, -0.9, 0.2, 0.2, 8, "#b9a789", 85)
    b.dome(-0.35, -0.35, 93, 42)
    for u in (-0.7, -0.4, -0.1):
        b.window_left(u, 0.15, 25, 0.12, 32)
    # iskele (yapı iskelesi) ve yarım duvar
    b.box(0.35, -0.7, 0.9, -0.45, 70, "#d6c7a7")
    for u in (0.35, 0.62, 0.9):
        for v in (-0.7, -0.15):
            x0, y0 = P(u, v, 0); x1, y1 = P(u, v, 130)
            b.raw(f'<line x1="{x0:.0f}" y1="{y0:.0f}" x2="{x1:.0f}" y2="{y1:.0f}" stroke="#7a5332" stroke-width="5"/>')
    for z in (65, 130):
        x0, y0 = P(0.35, -0.15, z); x1, y1 = P(0.9, -0.15, z)
        b.raw(f'<line x1="{x0:.0f}" y1="{y0:.0f}" x2="{x1:.0f}" y2="{y1:.0f}" stroke="#7a5332" stroke-width="5"/>')
    x, y = P(-0.2, 0.55, 0)
    b.raw(f'<rect x="{x - 40:.0f}" y="{y - 30:.0f}" width="80" height="30" fill="#dfe6ee" stroke="#556" stroke-width="2"/><line x1="{x - 30:.0f}" y1="{y - 20:.0f}" x2="{x + 25:.0f}" y2="{y - 10:.0f}" stroke="#2f4f7a" stroke-width="2"/>')
    return b


def sancakbeyi_konagi():
    b = B(); b.foundation("#d4c6a8")
    b.box(-0.8, -0.8, 0.6, 0.5, 55, "#e9dcc2")
    # cumbalı üst kat
    b.box(-0.88, -0.88, 0.68, 0.62, 55, "#c98b5a", 55)
    b.gable(-0.95, -0.95, 0.75, 0.7, 110, 55, "#a9533a")
    for u in (-0.7, -0.4, -0.1, 0.2, 0.45):
        b.window_left(u, 0.62, 70, 0.12, 28, "#3b2f25")
    b.box(-0.3, 0.62, 0.1, 0.85, 50, "#c98b5a", 60)
    b.poly([P(-0.15, 0.5, 0), P(0.05, 0.5, 0), P(0.05, 0.5, 42), P(-0.15, 0.5, 42)], "#5a3b24")
    fx, fy = P(0.6, -0.7, 165)
    b.raw(f'<line x1="{fx:.0f}" y1="{fy:.0f}" x2="{fx:.0f}" y2="{fy - 70:.0f}" stroke="#3b2f25" stroke-width="4"/><path d="M {fx:.0f} {fy - 70:.0f} L {fx + 50:.0f} {fy - 60:.0f} L {fx:.0f} {fy - 48:.0f} Z" fill="#b8262b"/>')
    return b


def cami():
    b = B(); b.foundation("#ddd3bf")
    _minaret(b, -0.85, -0.85, 230)
    _minaret(b, 0.85, -0.85, 210)
    b.box(-0.55, -0.6, 0.65, 0.6, 85, "#efe6d2")
    b.dome(0.05, 0.0, 85, 85)
    for u, v in ((-0.45, 0.45), (0.5, -0.45), (0.5, 0.45)):
        b.dome(u, v, 85, 24)
    for u in (-0.4, -0.1, 0.2, 0.45):
        b.poly([P(u, 0.6, 20), P(u + 0.12, 0.6, 20), P(u + 0.12, 0.6, 52), P(u + 0.06, 0.6, 60), P(u, 0.6, 52)], "#3b4a5a")
    return b


def antrepo():
    b = B(); b.foundation("#cfc3a8")
    b.box(-0.9, -0.75, 0.9, 0.35, 75, "#d8c3a0")
    b.gable(-0.95, -0.8, 0.95, 0.4, 75, 50, "#9a4b33")
    for u in (-0.75, -0.25, 0.25):
        b.poly([P(u, 0.35, 0), P(u + 0.28, 0.35, 0), P(u + 0.28, 0.35, 52), P(u, 0.35, 52)], "#6b4a2e", "#4a2f1a", 2)
    for u, v in ((-0.8, 0.6), (-0.4, 0.7), (0.4, 0.6), (0.7, 0.72)):
        b.box(u, v, u + 0.2, v + 0.2, 24, "#b5885a")
    return b


def tophane():
    b = B(); b.foundation("#bfb5a2")
    b.box(-0.85, -0.85, 0.25, 0.05, 70, "#a8998a")
    b.box(-0.9, -0.9, 0.3, 0.1, 8, "#857a6c", 70)
    for u, v in ((-0.55, -0.6), (-0.15, -0.6)):
        b.dome(u, v, 78, 30, "#6f6a62")
    # ocak bacası ve duman
    b.box(0.0, -0.75, 0.15, -0.6, 150, "#8a5a44")
    x, y = P(0.08, -0.68, 150)
    b.raw(f'<ellipse cx="{x:.0f}" cy="{y - 18:.0f}" rx="16" ry="11" fill="#888" fill-opacity="0.5"/><ellipse cx="{x + 12:.0f}" cy="{y - 38:.0f}" rx="20" ry="13" fill="#999" fill-opacity="0.35"/>')
    b.poly([P(-0.55, 0.05, 0), P(-0.25, 0.05, 0), P(-0.25, 0.05, 45), P(-0.55, 0.05, 45)], "#3a2f25")
    b.raw(f'<ellipse cx="{P(-0.4, 0.05, 15)[0]:.0f}" cy="{P(-0.4, 0.05, 15)[1]:.0f}" rx="12" ry="8" fill="#ff8a3a" fill-opacity="0.8"/>')
    # dökülmüş toplar
    for u, v in ((0.45, -0.5), (0.5, 0.0), (0.0, 0.55)):
        x0, y0 = P(u, v, 10)
        b.raw(f'<line x1="{x0 - 30:.0f}" y1="{y0 - 6:.0f}" x2="{x0 + 26:.0f}" y2="{y0 + 8:.0f}" stroke="#3d3d3d" stroke-width="12" stroke-linecap="round"/>'
              f'<circle cx="{x0 - 8:.0f}" cy="{y0 + 8:.0f}" r="9" fill="#6b4a2e" stroke="#3b2f25" stroke-width="2"/><circle cx="{x0 + 14:.0f}" cy="{y0 + 12:.0f}" r="9" fill="#6b4a2e" stroke="#3b2f25" stroke-width="2"/>')
    for u, v in ((0.75, 0.5), (0.82, 0.62), (0.68, 0.62)):
        x0, y0 = P(u, v, 0)
        b.raw(f'<circle cx="{x0:.0f}" cy="{y0 - 6:.0f}" r="7" fill="#2b2b2b"/>')
    return b


BUILDINGS = {
    "kahvehane": kahvehane, "hamam": hamam, "iskele": iskele,
    "kervansaray": kervansaray, "hafiyehane": hafiyehane, "korsan_kalesi": korsan_kalesi,
    "baltaci_ocagi": baltaci_ocagi, "tascibasi": tascibasi, "kahve_degirmeni": kahve_degirmeni,
    "cinihane": cinihane, "baruthane": baruthane, "neccarhane": neccarhane, "mimar_odasi": mimar_odasi,
    "sancakbeyi_konagi": sancakbeyi_konagi, "cami": cami, "antrepo": antrepo, "tophane": tophane,
}

if __name__ == "__main__":
    for name, fn in BUILDINGS.items():
        (ROOT / "assets" / "buildings" / f"{name}_lvl1.svg").write_text(fn().svg())
        print(name)
