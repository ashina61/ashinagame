"""Oyunun kısa sesleri ve liman ortam sesi.  Çalıştırma: python3 tools/audio/efekt.py"""
import numpy as np

from calgi import *  # noqa: F403


def buf(sec):
    return np.zeros(n_of(sec))


def paper(sec, lo, hi, seed, rise):
    t = times(sec)
    grain = noise(sec, seed) * (0.35 + 0.65 * (noise(sec, seed + 1) > 0.55))
    shape = np.sin(np.pi * np.clip(t / sec, 0, 1) ** (0.55 if rise else 1.6)) ** 1.5
    return band(grain, lo, hi) * shape


def tap():
    return knock(520, 0.07, 3800) * 0.7


def open_():
    x = paper(0.24, 900, 7000, 41, True)
    put(x, knock(300, 0.08, 1800) * 0.25, 0.0)
    return x


def close():
    x = paper(0.17, 700, 5200, 43, False)
    put(x, knock(210, 0.07, 1500) * 0.45, 0.09)
    return x


def build():
    x = buf(0.9)
    for at, f, v in ((0.0, 330, 0.9), (0.21, 350, 0.75), (0.42, 318, 1.0)):
        put(x, knock(f, 0.18, 3600, int(f)), at, v)
        put(x, metal(1750, 0.2, ((1, 1, 0.03), (1.62, 0.6, 0.02), (2.7, 0.4, 0.012))), at, 0.16 * v)
    return room(x, 0.22, 0.7)


def build_done():
    x = buf(2.0)
    put(x, dum(), 0.0, 0.9)
    put(x, tek(), 0.24, 0.6)
    put(x, dum(), 0.36, 0.9)
    for i, d in enumerate((0, 2, 4, 7)):
        put(x, kanun(pitch(587.3, "rast", d), 1.4, seed=60 + i), 0.36 + i * 0.075, 0.55)
    put(x, can(880, 1.5), 0.62, 0.30)
    return room(x, 0.28, 1.4)


def train():
    x = buf(1.3)
    put(x, davul(), 0.0, 0.9)
    put(x, davul(), 0.26, 0.9)
    put(x, zurna([(440, 0.13, 0.7), (587, 0.12, 0.8), (660, 0.36, 0.9)]), 0.30, 0.42)
    return room(x, 0.22, 1.0)


def research():
    x = buf(1.7)
    for i, d in enumerate((0, 1, 2, 4, 7)):
        put(x, kanun(pitch(440, "hicaz", d), 1.5, seed=80 + i), i * 0.095, 0.5 + 0.08 * i)
    return room(x, 0.32, 1.6)


def coins():
    x = buf(0.75)
    r = np.random.default_rng(12)
    for i in range(9):
        put(x, coin(r.uniform(3300, 5600)), i * 0.038 + r.uniform(0, 0.025), r.uniform(0.4, 1.0) * (1 - i * 0.06))
    return room(x, 0.12, 0.5)


def reward():
    x = buf(2.0)
    for i, d in enumerate((0, 2, 4, 7, 9)):
        put(x, kanun(pitch(523.3, "rast", d), 1.5, seed=90 + i), i * 0.07, 0.6)
    put(x, can(1046.5, 1.6), 0.32, 0.34)
    put(x, coins().mean(axis=0), 0.36, 0.35)
    put(x, dum(), 0.32, 0.5)
    return room(x, 0.28, 1.4)


def sea(sec, seed):
    t = times(sec)
    swell = np.sin(np.pi * np.clip(t / sec, 0, 1)) ** 2
    return band(noise(sec, seed), 180, 2600, 1) * swell


def ship():
    x = sea(1.7, 51) * 0.55
    put(x, can(392, 1.5), 0.10, 0.50)
    put(x, can(392, 1.3), 0.52, 0.36)
    put(x, knock(150, 0.25, 700) * 0.5, 0.95)
    return room(x, 0.25, 1.4)


def victory():
    x = buf(2.9)
    for at in (0.0, 0.36, 0.72, 0.90, 1.08, 1.44):
        put(x, davul(), at, 0.85)
    for at in (0.18, 0.54, 1.26):
        put(x, tek(), at, 0.7)
    for at in (0.0, 0.72, 1.44):
        put(x, zil(1.3), at, 0.32)
    tune = [(0, 0.18), (2, 0.18), (3, 0.18), (4, 0.36), (3, 0.18), (4, 0.18), (5, 0.18), (7, 0.85)]
    put(x, zurna([(pitch(392, "rast", d), s, 0.9) for d, s in tune]), 0.0, 0.42)
    put(x, zurna([(pitch(196, "rast", d), s, 0.9) for d, s in tune]), 0.0, 0.25)
    return room(x, 0.24, 1.5)


def defeat():
    x = buf(3.0)
    put(x, ney([(pitch(293.7, "ussak", d), s, v) for d, s, v in ((4, 0.55, 0.9), (3, 0.35, 0.85), (2, 0.35, 0.8), (1, 0.45, 0.7), (0, 0.75, 0.6))]), 0.0, 0.8)
    put(x, davul(), 0.0, 0.55)
    put(x, davul(), 1.7, 0.45)
    return room(x, 0.36, 2.0)


def alert():
    x = buf(1.9)
    for i in range(7):
        put(x, davul(), i * 0.16, 0.75 if i % 2 == 0 else 0.5)
    put(x, zurna([(587, 0.20, 1.0), (622, 0.20, 1.0), (587, 0.20, 1.0), (622, 0.55, 1.0)]), 0.12, 0.5)
    return room(x, 0.2, 1.2)


def notify():
    x = buf(1.4)
    put(x, can(1174.7, 1.1), 0.0, 0.5)
    put(x, can(1568, 1.1), 0.14, 0.42)
    return room(x, 0.25, 1.0)


def error():
    x = buf(0.5)
    put(x, ud(146.8, 0.4), 0.0, 0.8)
    put(x, ud(138.6, 0.4, seed=17), 0.10, 0.8)
    return low(room(x, 0.12, 0.5).mean(axis=0), 1500)


def study():
    x = paper(0.30, 900, 5200, 47, True) * 0.5
    x = np.concatenate([x, buf(1.0)])
    for i, d in enumerate((4, 5, 4, 2)):
        put(x, ud(pitch(220, "hicaz", d), 0.9, seed=30 + i), 0.10 + i * 0.12, 0.6)
    return room(x, 0.3, 1.4)


def muster():
    x = buf(1.1)
    for at, f, v in ((0.0, dum, 1.0), (0.15, tek, 0.7), (0.30, tek, 0.7), (0.45, dum, 1.0), (0.60, tek, 0.8)):
        put(x, f(), at, v)
    put(x, metal(2350, 0.7, ((1, 1, 0.22), (1.41, 0.7, 0.16), (2.09, 0.5, 0.1))), 0.60, 0.12)
    return room(x, 0.2, 1.0)


def court():
    x = buf(1.6)
    for i, d in enumerate((7, 6, 4)):
        put(x, kanun(pitch(293.7, "rast", d), 1.3, seed=70 + i), i * 0.12, 0.6)
    put(x, tanbur(146.8, 1.4), 0.24, 0.5)
    return room(x, 0.32, 1.6)


def liman():
    """Kırk saniyelik döngü: kıyıya vuran dalga, uzak martılar, gıcırdayan halat."""
    sec, cross = 40.0, 3.0
    total = sec + cross
    out = np.zeros((2, n_of(total)))
    t = times(total)
    for ch in (0, 1):
        deep = low(noise(total, 100 + ch), 420, 1) * 0.9
        out[ch] += deep * (0.55 + 0.25 * np.sin(2 * np.pi * t / 9.1 + ch))
        for i in range(9):
            at = i * 4.6 + 0.7 * np.sin(i * 2.3 + ch)
            out[ch][:] += _wave(total, at, 200 + i * 7 + ch)
    r = np.random.default_rng(5)
    for i in range(7):
        side = r.uniform(0.2, 0.8)
        cry = room(_gull(int(r.integers(1000))), 0.55, 1.8)
        for ch, g in ((0, 1 - side), (1, side)):
            put(out[ch], cry[ch], 2.0 + i * 5.3 + r.uniform(0, 2), 0.10 * g)
    for i in range(5):
        c = _creak(int(300 + i))
        put(out[i % 2], c, 4.0 + i * 7.4, 0.05)
        put(out[1 - i % 2], c, 4.0 + i * 7.4, 0.02)
    m = n_of(cross)
    fade = np.linspace(0, 1, m)
    loop = out[:, m:].copy()
    loop[:, -m:] = loop[:, -m:] * np.sqrt(1 - fade) + out[:, :m] * np.sqrt(fade)
    return loop


def _wave(total, at, seed):
    x = np.zeros(n_of(total))
    sec = 4.4
    t = times(sec)
    shape = np.clip(t / 1.3, 0, 1) ** 2 * np.exp(-np.clip(t - 1.3, 0, None) / 1.1)
    wash = low(band(noise(sec, seed), 250, 1700, 1), 3200) * shape * 0.42
    put(x, wash, max(0.0, at))
    return x


def _gull(seed):
    r = np.random.default_rng(seed)
    x = np.zeros(n_of(1.6))
    for i in range(int(r.integers(2, 5))):
        sec = r.uniform(0.18, 0.32)
        t = times(sec)
        f = r.uniform(1050, 1350) * (1 + 0.28 * np.sin(np.pi * t / sec)) * (1 + 0.012 * np.sin(2 * np.pi * 38 * t))
        ph = 2 * np.pi * np.cumsum(f) / SR
        cry = (np.sin(ph) + 0.6 * np.sin(2 * ph) + 0.35 * np.sin(3 * ph)) * np.sin(np.pi * t / sec) ** 0.8
        put(x, cry, i * 0.36, r.uniform(0.6, 1.0))
    return x


def _creak(seed):
    sec = 0.8
    t = times(sec)
    rate = 34 + 16 * np.sin(2 * np.pi * 1.1 * t)
    ticks = (np.diff(np.floor(np.cumsum(rate) / SR), prepend=0) > 0).astype(float)
    return band(np.convolve(ticks, knock(420, 0.03, 1800, seed))[:len(t)], 300, 1600) * np.sin(np.pi * t / sec)


if __name__ == "__main__":
    names = {"open": open_}
    for f in (tap, close, build, build_done, train, research, coins, reward, ship, victory, defeat, alert, notify, error, study, muster, court):
        names[f.__name__] = f
    soft = {"tap": 0.35, "open": 0.35, "close": 0.35, "error": 0.5, "notify": 0.5, "study": 0.55, "court": 0.55, "coins": 0.55}
    for name, f in names.items():
        save_wav("sfx/%s.wav" % name, f(), soft.get(name, 0.72))
    save_ogg("ambient/liman.ogg", level(liman(), 0.6, 0.09), 2)
