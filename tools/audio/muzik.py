"""Oyunun üç bestesi ve savaşın mehteri.  Çalıştırma: python3 tools/audio/muzik.py [saray carsi deniz mehter]

Ezgiler makam derecesi ve vuruş olarak yazılıdır: (derece, vuruş); None = es.
"""
import sys

import numpy as np

from calgi import *  # noqa: F403


class Track:
    def __init__(self, bars, beats, bpm, root, makam):
        self.beat = 60.0 / bpm
        self.bar = beats * self.beat
        self.root, self.makam = root, makam
        self.len = bars * self.bar + 4.0
        self.parts = {}

    def bus(self, name):
        return self.parts.setdefault(name, np.zeros(n_of(self.len)))

    def hz(self, deg, octave=0):
        return pitch(self.root * 2.0 ** octave, self.makam, deg)

    def blow(self, bar, line, vel=0.9, octave=0, bus="ney"):
        """Bir cümle ney: es gelince nefes alır."""
        at, run, start = bar * self.bar, [], None
        for deg, beats in list(line) + [(None, 0)]:
            sec = beats * self.beat
            if deg is None:
                if run:
                    put(self.bus(bus), ney(run), start)
                run, start = [], None
            else:
                if start is None:
                    start = at
                run.append((self.hz(deg, octave), sec, vel * (1.0 if beats >= 1 else 0.88)))
            at += sec

    def pluck(self, bar, line, tool, vel=0.8, octave=0, bus=None, ring=1.8, roll=False):
        at = bar * self.bar
        for i, (deg, beats) in enumerate(line):
            if deg is not None:
                v = vel * (1.0 if abs((at / self.beat) % 2) < 0.01 else 0.82) * (0.94 + 0.06 * np.sin(i * 2.7))
                late = 0.006 * np.sin(i * 1.9)
                x = tool(self.hz(deg, octave), min(ring + beats * self.beat * 0.4, 3.6), v, 1 + (i % 5) * 11)
                put(self.bus(bus or tool.__name__), x, at + late)
                if roll and beats >= 2:
                    # çırpma: uzun notada tel tekrar tekrar vurulur
                    step = self.beat / 4
                    for k in range(1, int(beats * 4)):
                        put(self.bus(bus or tool.__name__), tool(self.hz(deg, octave), 0.9, v * 0.34, 3 + k % 4), at + k * step)
            at += beats * self.beat

    def hits(self, bar, line, vel=0.6):
        at = bar * self.bar
        for kind, beats in line:
            if kind:
                put(self.bus("vurma"), {"D": dum, "T": tek}[kind](), at, vel * (1.0 if kind == "D" else 0.62))
            at += beats * self.beat

    def mix(self, gains, wet=0.3, sec=2.2):
        # Her saz çaldığı yerde aynı güçte duyulur; denge yalnız gains'ten gelir.
        for name, x in self.parts.items():
            frames = x[:len(x) // 4410 * 4410].reshape(-1, 4410)
            power = np.sqrt((frames ** 2).mean(axis=1))
            heard = power[power > power.max() * 0.08]
            self.parts[name] = high(x, 45) / (np.sqrt((heard ** 2).mean()) + 1e-9) * 0.1
        left = sum(self.parts[k] * g * min(1.0, 1.0 - p) for k, (g, p) in gains.items() if k in self.parts)
        right = sum(self.parts[k] * g * min(1.0, 1.0 + p) for k, (g, p) in gains.items() if k in self.parts)
        out = room(np.array([left, right]), wet, sec)
        out = out[:, :n_of(self.len)]
        end = n_of(3.0)
        out[:, -end:] *= np.linspace(1, 0, end) ** 1.5
        return out


def saray():
    """Hicaz, ağır sofyan: ney söyler, kanun cevap verir, ud yürür."""
    k = Track(34, 4, 62, 293.66, "hicaz")
    a = [(4, 1.5), (3, 0.5), (2, 1), (3, 1), (4, 2), (3, 0.5), (2, 0.5), (1, 1),
         (2, 1), (1, 0.5), (0, 0.5), (1, 1), (2, 1), (1, 3), (None, 1)]
    a2 = [(4, 1.5), (5, 0.5), (4, 1), (3, 1), (2, 1.5), (3, 0.5), (2, 1), (1, 1),
          (2, 0.5), (1, 0.5), (0, 1), (1, 0.5), (0, 0.5), (-1, 1), (0, 3), (None, 1)]
    b = [(7, 2), (6, 0.5), (5, 0.5), (4, 1), (5, 1), (6, 0.5), (5, 0.5), (4, 2),
         (3, 1), (4, 0.5), (5, 0.5), (4, 1), (3, 1), (2, 3), (None, 1)]
    b2 = [(4, 1), (5, 1), (6, 1), (7, 1), (8, 1.5), (7, 0.5), (6, 1), (5, 1),
          (4, 1), (3, 0.5), (2, 0.5), (3, 1), (1, 1), (0, 3), (None, 1)]
    walk = {0: [0, 4, 7, 4], 1: [1, 4, 8, 4], 3: [3, 5, 7, 5], 4: [4, 7, 8, 7], -1: [-1, 3, 6, 3], 2: [2, 4, 7, 4]}
    chords = [0, 0, 1, 1, 0, 3, 1, 0, 4, 4, 3, 1, 4, 3, 1, 0]
    for bar in range(32):
        c = chords[bar % 16] if 2 <= bar else 0
        soft = 0.42 if bar % 4 != 3 else 0.5
        k.pluck(bar, [(d, 0.5) for d in walk[c]] + [(d, 0.5) for d in reversed(walk[c])], kanun, soft, 0, "eslik", 1.6)
        k.pluck(bar, [(c, 2), (c if bar % 2 == 0 else walk[c][1], 2)], ud, 0.8, -2, "bas", 2.4)
    for start, line in ((2, a), (6, a2), (18, b), (22, b2)):
        k.blow(start, line, 0.85)
    k.pluck(10, b, kanun, 0.9, 0, "kanun", 2.0, True)
    k.pluck(14, b2, kanun, 0.9, 0, "kanun", 2.0, True)
    k.blow(26, a, 0.8)
    k.pluck(26, a, ud, 0.75, -1, "ud")
    k.blow(30, [(4, 1), (3, 0.5), (2, 0.5), (3, 1), (1, 1), (0, 5), (None, 1)], 0.75)
    for bar in range(10, 30):
        k.hits(bar, [("D", 1), (None, 0.5), ("T", 0.5), ("D", 1), ("T", 1)], 0.30)
    k.pluck(32, [(0, 4)], kanun, 0.7, 0, "eslik", 3.5)
    k.pluck(32, [(0, 4)], ud, 0.8, -2, "bas", 3.2)
    return k.mix({"ney": (0.80, 0.05), "kanun": (0.85, -0.25), "eslik": (0.42, -0.35), "ud": (0.50, 0.30), "bas": (0.55, 0.15), "vurma": (0.34, 0.0)}, 0.34, 2.6)


def carsi():
    """Rast, düyek: ud ile kanun birlikte, kudüm yürütür."""
    k = Track(50, 4, 104, 293.66, "rast")
    a = [(0, 0.5), (1, 0.5), (2, 1), (2, 0.5), (3, 0.5), (4, 1), (4, 0.5), (3, 0.5), (2, 0.5), (3, 0.5), (4, 2),
         (5, 0.5), (4, 0.5), (3, 1), (4, 0.5), (3, 0.5), (2, 1), (3, 0.5), (2, 0.5), (1, 0.5), (2, 0.5), (0, 2)]
    a2 = a[:11] + [(5, 0.5), (6, 0.5), (7, 1), (6, 0.5), (5, 0.5), (4, 1), (3, 0.5), (2, 0.5), (1, 0.5), (-1, 0.5), (0, 2)]
    b = [(7, 1), (7, 0.5), (8, 0.5), (7, 0.5), (6, 0.5), (5, 1), (6, 0.5), (5, 0.5), (4, 0.5), (5, 0.5), (4, 2),
         (4, 0.5), (5, 0.5), (6, 1), (5, 0.5), (4, 0.5), (3, 1), (4, 0.5), (3, 0.5), (2, 0.5), (1, 0.5), (2, 2)]
    b2 = b[:11] + [(3, 0.5), (4, 0.5), (5, 0.5), (4, 0.5), (3, 0.5), (2, 0.5), (3, 1), (2, 0.5), (1, 0.5), (0, 0.5), (-1, 0.5), (0, 2)]
    c = [(4, 3), (3, 1), (2, 1), (3, 1), (4, 2), (5, 2), (4, 1), (3, 1), (2, 4)]
    c2 = [(4, 3), (5, 1), (6, 1), (5, 1), (4, 2), (3, 1), (2, 1), (1, 1), (2, 1), (0, 4)]
    usul = [("D", 0.5), ("T", 1), ("T", 0.5), ("D", 1), ("T", 1)]
    fill = [("D", 0.5), ("T", 0.5), ("T", 0.5), ("T", 0.5), ("D", 0.5), ("T", 0.25), ("T", 0.25), ("T", 0.5), ("T", 0.5)]
    for bar in range(48):
        k.hits(bar, fill if bar % 8 == 7 else usul, 0.55 if bar >= 2 else 0.4)
    order = [(2, a), (6, a2), (10, a), (14, a2), (18, b), (22, b2), (34, b), (38, b2), (42, a2)]
    for n, (start, line) in enumerate(order):
        k.pluck(start, line, ud, 0.9, -1, "ud", 1.0)
        if n != 0:
            k.pluck(start, line, kanun, 0.75, 0, "kanun", 1.1)
    k.blow(26, c, 0.8)
    k.blow(30, c2, 0.8)
    for start, line in ((26, a), (30, a2)):
        k.pluck(start, [(d, s) for d, s in line], ud, 0.45, -1, "ud", 0.9)
    bas = [0, 0, 4, 0, 3, 3, 4, 0]
    for bar in range(2, 46):
        d = bas[(bar - 2) % 8]
        k.pluck(bar, [(d, 1.5), (d, 0.5), (d - 3 if d > 2 else d + 4, 2)], tanbur, 0.7, -2, "bas", 1.4)
    k.pluck(46, [(4, 0.5), (3, 0.5), (2, 0.5), (1, 0.5), (0, 2), (None, 0)], ud, 0.9, -1, "ud", 1.6)
    k.pluck(46, [(4, 0.5), (3, 0.5), (2, 0.5), (1, 0.5), (0, 2)], kanun, 0.8, 0, "kanun", 2.2)
    return k.mix({"ud": (0.85, 0.22), "kanun": (0.62, -0.30), "ney": (0.72, 0.0), "bas": (0.42, 0.08), "vurma": (0.50, -0.05)}, 0.22, 1.7)


def deniz():
    """Uşşak, serbest: uzun ney cümleleri, derinden tanbur, altta su."""
    k = Track(28, 4, 50, 220.0, "ussak")
    lines = [
        (2, [(0, 1.5), (1, 0.5), (2, 1), (3, 3), (2, 0.5), (1, 0.5), (0, 3), (None, 2)]),
        (5, [(3, 1), (4, 2), (3, 0.5), (2, 0.5), (3, 1), (4, 0.5), (5, 0.5), (4, 3), (None, 2)]),
        (8, [(7, 2.5), (6, 0.5), (5, 0.5), (4, 0.5), (5, 1), (4, 3), (3, 1), (2, 1), (1, 1), (0, 3), (None, 2)]),
        (15, [(4, 1), (5, 1), (7, 2), (8, 1), (7, 0.5), (6, 0.5), (7, 3), (None, 1)]),
        (18, [(6, 1), (5, 0.5), (4, 0.5), (5, 1), (4, 1), (3, 3), (2, 0.5), (3, 0.5), (4, 3), (None, 1)]),
        (21, [(3, 1), (2, 0.5), (1, 0.5), (2, 1), (1, 1), (0, 5), (None, 3)]),
    ]
    for bar, line in lines:
        k.blow(bar, line, 0.8, 1)
    k.pluck(12, [(0, 0.5), (1, 0.5), (2, 0.5), (3, 0.5), (4, 2), (3, 0.5), (4, 0.5), (3, 0.5), (2, 0.5), (3, 2), (2, 0.5), (1, 0.5), (2, 0.5), (1, 0.5), (0, 2)], tanbur, 0.9, 0, "tanbur", 3.0)
    k.pluck(24, [(4, 0.5), (3, 0.5), (2, 0.5), (3, 0.5), (1, 2), (2, 0.5), (1, 0.5), (0, 3)], tanbur, 0.8, 0, "tanbur", 3.4)
    low_notes = [0, 0, 3, 0, 4, 3, 0, 0]
    for bar in range(27):
        d = low_notes[(bar // 2) % 8]
        k.pluck(bar, [(d, 2), (d + 4, 1), (d + 7, 1)], tanbur, 0.7, -1, "bas", 3.4)
        if bar % 2 == 0:
            k.pluck(bar, [(d, 4)], ud, 0.8, -2, "bas", 3.4)
    t = np.arange(n_of(k.len)) / SR
    k.parts["su"] = low(noise(k.len + 0.01, 400)[:len(t)], 900, 1) * (0.35 + 0.65 * np.sin(np.pi * t / 7.3) ** 4) * np.clip(t / 3, 0, 1)
    return k.mix({"ney": (0.78, 0.0), "tanbur": (0.80, 0.22), "bas": (0.52, -0.15), "su": (0.20, 0.0)}, 0.42, 3.2)


def mehter():
    """Cenk havası: davul, kös, nakkare ve zil ayrı; zurnalarla boru ayrı dosyada.

    İkisi aynı boyda ve aynı vuruşta: oyun önce yalnız davulu çalar, savaş kızışınca
    zurnaları üstüne açar.  Kuyruk başa eklenir, döngünün dikişi duyulmaz.
    """
    bars, k = 16, Track(16, 4, 108, 220.0, "hicaz")
    long = n_of(bars * k.bar)
    beats = [("D", 1), ("D", 0.5), ("T", 0.5), ("D", 0.5), ("T", 0.5), ("D", 1)]
    turn = [("D", 0.5), ("D", 0.5), ("T", 0.5), ("T", 0.5), ("D", 0.5), ("D", 0.5), ("D", 0.5), ("T", 0.5)]
    for bar in range(bars):
        at = bar * k.bar
        for kind, n in (turn if bar % 4 == 3 else beats):
            put(k.bus("davul"), davul(1.0 if kind == "D" else 0.45), at)
            if kind == "D" and n >= 1:
                put(k.bus("kos"), drum(41, 1.5, 0.4, 0.5, 9), at)
            at += n * k.beat
        for i in range(16):
            put(k.bus("nakkare"), tek((0.75, 0.3, 0.45, 0.3)[i % 4]), bar * k.bar + i * k.beat / 4 + 0.004 * np.sin(i * 2.1))
        put(k.bus("zil"), zil(1.4, 1.0 if bar % 4 == 0 else 0.55), bar * k.bar)
        if bar % 2:
            put(k.bus("zil"), zil(0.7, 0.5), bar * k.bar + 2 * k.beat)
    a = [(0, 1), (1, 0.5), (2, 0.5), (3, 1), (4, 1), (4, 0.5), (5, 0.5), (4, 0.5), (3, 0.5), (4, 2)]
    a2 = [(4, 0.5), (3, 0.5), (2, 0.5), (3, 0.5), (2, 1), (1, 1), (2, 0.5), (1, 0.5), (0, 0.5), (1, 0.5), (0, 2)]
    b = [(7, 1), (7, 0.5), (6, 0.5), (5, 0.5), (6, 0.5), (7, 1), (6, 0.5), (5, 0.5), (4, 0.5), (5, 0.5), (4, 2)]
    b2 = [(5, 0.5), (4, 0.5), (3, 0.5), (4, 0.5), (3, 1), (2, 1), (3, 0.5), (2, 0.5), (1, 1), (0, 2)]
    for bar, line in ((0, a), (2, a2), (4, a), (6, a2), (8, b), (10, b2), (12, b), (14, a2)):
        at = bar * k.bar
        for deg, n in line:
            for late, cents, bus in ((0.0, 0, "zurna"), (0.013, 11, "zurna2")):
                put(k.bus(bus), zurna([(k.hz(deg, 1) * 2 ** (cents / 1200), n * k.beat * 0.94, 0.9)]), at + late)
            put(k.bus("boru"), zurna([(k.hz(deg, -1), n * k.beat * 0.94, 0.8)]), at)
            at += n * k.beat
    out = []
    for gains in ({"davul": (0.95, -0.1), "kos": (0.8, 0.1), "nakkare": (0.34, 0.3), "zil": (0.26, -0.3)},
                  {"zurna": (0.52, -0.25), "zurna2": (0.46, 0.3), "boru": (0.5, 0.0)}):
        part = Track(16, 4, 108, 220.0, "hicaz")
        part.parts = {n: k.parts[n] for n in gains}
        x = part.mix(gains, 0.24, 1.6)
        loop = x[:, :long].copy()
        tail = x[:, long:]
        loop[:, :tail.shape[1]] += tail
        out.append(loop)
    return out


if __name__ == "__main__":
    if not sys.argv[1:] or "mehter" in sys.argv[1:]:
        for name, x in zip(("davul", "mehter"), mehter()):
            save_ogg("savas/%s.ogg" % name, level(x, 0.72, 0.12), 3)
            print(name, round(x.shape[1] / SR, 2), "sn")
    for name in [n for n in sys.argv[1:] if n != "mehter"] or ([] if sys.argv[1:] else ["saray", "carsi", "deniz"]):
        x = {"saray": saray, "carsi": carsi, "deniz": deniz}[name]()
        save_ogg("music/%s.ogg" % name, level(x, 0.72, 0.12), 3)
        print(name, round(x.shape[1] / SR, 1), "sn")
