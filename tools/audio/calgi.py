"""Sazlar: kanun, ud, ney, zurna, kudüm, davul, zil, çan ve küçük sesler.

Hiçbir kayıt ya da örnek kullanılmaz; her ses burada hesaplanır, telifi oyunundur.
Teller Karplus-Strong ile (gecikmeli geri besleme), ney ve zurna harmoniklerle,
vurmalılar zar ve metal titreşimleriyle kurulur. Perdeler koma ile verilir
(bir sekizli 53 koma), böylece Rast, Hicaz ve Uşşak kendi aralıklarıyla çalınır.
"""
from functools import lru_cache
from pathlib import Path
import subprocess
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100
ROOT = Path(__file__).resolve().parents[2] / "assets" / "audio"
RNG = np.random.default_rng(1453)

MAKAM = {
    "rast": [0, 9, 17, 22, 31, 40, 48],
    "hicaz": [0, 5, 17, 22, 31, 35, 44],
    "ussak": [0, 8, 13, 22, 31, 35, 44],
}


def pitch(root, makam, deg):
    s = MAKAM[makam]
    return root * 2 ** ((deg // 7) + s[deg % 7] / 53)


def n_of(sec):
    return int(SR * sec)


def times(sec):
    return np.arange(n_of(sec)) / SR


def noise(sec, seed=None):
    r = RNG if seed is None else np.random.default_rng(seed)
    return r.uniform(-1, 1, n_of(sec))


def band(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, min(hi, SR * 0.49)], "bandpass", fs=SR, output="sos"), x)


def low(x, hz, order=2):
    return sosfilt(butter(order, hz, "lowpass", fs=SR, output="sos"), x)


def high(x, hz, order=2):
    return sosfilt(butter(order, hz, "highpass", fs=SR, output="sos"), x)


def put(buf, x, at, gain=1.0):
    i = max(0, int(at * SR))
    m = min(len(x), len(buf) - i)
    if m > 0:
        buf[i:i + m] += x[:m] * gain


# --- Teller -------------------------------------------------------------------

@lru_cache(maxsize=600)
def string(freq, sec, damp, sustain, pick, seed):
    """Bir tel: kısa bir gürültü, telin boyu kadar gecikmeyle dönüp durur."""
    n = n_of(sec)
    delay = SR / freq - 1.0
    whole = int(delay)
    frac = delay - whole
    r = np.random.default_rng(seed)
    burst = np.zeros(n)
    size = whole + 1
    burst[:size] = low(r.uniform(-1, 1, size + 64), 7500)[64:64 + size]
    burst[:size] -= burst[:size].mean()
    comb = max(1, int(size * pick))
    burst[comb:] -= burst[:-comb].copy() * 0.85
    loss = 10 ** (-3.0 / (freq * sustain))
    taps = np.convolve([damp / 2, 1 - damp, damp / 2], [1 - frac, frac]) * loss
    a = np.zeros(whole + 4)
    a[0] = 1.0
    a[whole:whole + 4] = -taps
    out = lfilter([1.0], a, burst)
    fade = min(n, n_of(0.03))
    out[-fade:] *= np.linspace(1, 0, fade)
    return out / (np.abs(out).max() + 1e-9)


def kanun(freq, sec=2.2, vel=1.0, seed=1):
    # her perdede üç tel; aralarında küçücük akort farkı sesi parlatır
    x = sum(string(round(freq * 2 ** (c / 1200), 4), sec, 0.10, 2.6, 0.11, seed + k) for k, c in enumerate((-2.2, 0.4, 2.6)))
    pluck = high(noise(0.012, seed), 2500) * np.linspace(1, 0, n_of(0.012)) * 0.25
    x = high(x / 3, 160)
    put(x, pluck, 0)
    return x * vel


def ud(freq, sec=1.8, vel=1.0, seed=5):
    x = sum(string(round(freq * 2 ** (c / 1200), 4), sec, 0.34, 1.5, 0.22, seed + k) for k, c in enumerate((-1.5, 1.7))) / 2
    body = band(x, 90, 130) * 0.7 + band(x, 190, 260) * 0.8 + band(x, 380, 520) * 0.4
    return low(x * 0.7 + body, 3800) * vel


def tanbur(freq, sec=3.5, vel=1.0, seed=9):
    x = string(round(freq, 4), sec, 0.18, 4.0, 0.07, seed)
    return low(x, 5200) * vel


# --- Nefesliler ---------------------------------------------------------------

def _voice(notes, partials, vib_cents, vib_hz, glide, attack):
    """Bağlı çalınan notalar [(frekans, saniye, şiddet)]: perde kayar, nefes kesilmez."""
    total = n_of(sum(d for _, d, _ in notes) + 0.25)
    f = np.zeros(total)
    amp = np.zeros(total)
    vib = np.zeros(total)
    at = 0
    for i, (hz, sec, vel) in enumerate(notes):
        m = n_of(sec) if i < len(notes) - 1 else total - at
        f[at:at + m] = hz
        amp[at:at + m] = vel
        vib[at:at + m] = np.clip((np.arange(m) / SR - 0.25) / 0.6, 0, 1)
        at += m
    k = max(1, n_of(glide))
    win = np.hanning(k)
    win /= win.sum()
    pad = np.pad(np.log2(np.maximum(f, 20)), (k, k), "edge")
    f = 2 ** np.convolve(pad, win, "same")[k:-k]
    amp = np.convolve(np.pad(amp, (k, k), "edge"), win, "same")[k:-k]
    t = np.arange(total) / SR
    f *= 2 ** (vib * vib_cents * np.sin(2 * np.pi * vib_hz * t + 0.4) / 1200)
    edge = np.clip(t / attack, 0, 1) * np.clip((t[-1] - t) / 0.22, 0, 1)
    amp *= edge * (1 - 0.10 * vib * np.sin(2 * np.pi * vib_hz * t))
    phase = 2 * np.pi * np.cumsum(f) / SR
    out = np.zeros(total)
    for h, a in partials:
        ok = f * h < SR * 0.45
        out += a * np.sin(h * phase + h * 0.7) * ok
    return out * amp, amp, f


def ney(notes):
    x, amp, f = _voice(notes, ((1, 0.62), (2, 0.85), (3, 0.34), (4, 0.16), (5, 0.07), (6, 0.03)), 16, 4.7, 0.07, 0.11)
    mid = float(np.median(f))
    air = noise(len(x) / SR + 0.01, 77)[:len(x)]
    breath = band(air, mid * 1.6, mid * 3.4) * 0.32 + band(air, 2500, 7000) * 0.05
    start = np.exp(-np.arange(len(x)) / SR / 0.07) * band(air, 900, 4200) * 0.25
    return (x * 0.55 + breath * amp + start * amp.max()) * 0.8


def zurna(notes):
    x, amp, _ = _voice(notes, tuple((h, 0.75 ** abs(h - 3) / 1.6) for h in range(1, 11)), 22, 6.0, 0.035, 0.03)
    return np.tanh(band(x, 380, 6500) * 1.4) * 0.6


# --- Vurmalılar ---------------------------------------------------------------

def drum(freq, sec, drop, slap, seed=3):
    t = times(sec)
    x = np.zeros(len(t))
    for ratio, a, d in ((1, 1.0, 1.0), (1.59, 0.42, 0.55), (2.14, 0.25, 0.4), (2.30, 0.16, 0.35), (2.92, 0.10, 0.25)):
        f = freq * ratio * (1 + drop * np.exp(-t / 0.035))
        x += a * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (sec * 0.28 * d))
    hit = band(noise(sec, seed), 700, 4500) * np.exp(-t / 0.012) * slap
    return (x * np.clip(t / 0.0015, 0, 1) + hit) * 0.7


def dum(vel=1.0):
    return drum(98, 0.75, 0.35, 0.30) * vel


def tek(vel=1.0):
    return drum(196, 0.34, 0.12, 0.55, 4) * 0.8 * vel


def davul(vel=1.0):
    return drum(58, 1.1, 0.55, 0.9, 6) * vel


def metal(freq, sec, partials, seed=0):
    t = times(sec)
    r = np.random.default_rng(seed)
    x = np.zeros(len(t))
    for ratio, a, d in partials:
        x += a * np.sin(2 * np.pi * freq * ratio * t + r.uniform(0, 6)) * np.exp(-t / d)
    return x * np.clip(t / 0.001, 0, 1)


def can(freq, sec=2.2):
    return metal(freq, sec, ((0.5, 0.25, 1.1), (1, 1.0, 0.8), (1.19, 0.35, 0.6), (1.5, 0.22, 0.5), (2.0, 0.5, 0.45), (2.74, 0.25, 0.25), (3.76, 0.14, 0.14), (5.4, 0.08, 0.08)), int(freq)) * 0.5


def zil(sec=1.6, vel=1.0):
    t = times(sec)
    r = np.random.default_rng(21)
    x = sum(np.sin(2 * np.pi * f * t + r.uniform(0, 6)) for f in r.uniform(2400, 9800, 38)) / 10
    x = x + high(noise(sec, 22), 5000) * 0.6
    return x * np.exp(-t / (sec * 0.24)) * np.clip(t / 0.002, 0, 1) * 0.5 * vel


def coin(freq, sec=0.35):
    return metal(freq, sec, ((1, 1.0, 0.09), (1.52, 0.7, 0.07), (2.31, 0.5, 0.05), (3.9, 0.25, 0.03)), int(freq)) * 0.4


def knock(freq=240, sec=0.16, bright=2600, seed=8):
    t = times(sec)
    body = sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t / d) for r, a, d in ((1, 1, 0.028), (2.4, 0.5, 0.016), (4.1, 0.25, 0.009)))
    return body * np.clip(t / 0.0007, 0, 1) + band(noise(sec, seed), 500, bright) * np.exp(-t / 0.006) * 0.8


# --- Oda ve kayıt -------------------------------------------------------------

def room(x, wet=0.25, sec=1.6, seed=31, pre=0.012):
    """İki kanallı taş avlu yankısı."""
    t = times(sec)
    out = []
    for ch in (0, 1):
        r = np.random.default_rng(seed + ch)
        ir = r.normal(0, 1, len(t))
        ir = low(ir, 5200, 1) * np.exp(-t / (sec * 0.16)) + low(ir, 1400, 1) * np.exp(-t / (sec * 0.30)) * 0.8
        ir = np.concatenate([np.zeros(n_of(pre)), high(ir, 180, 1)])
        ir /= np.sqrt((ir ** 2).sum())
        src = x if x.ndim == 1 else x[ch]
        tail = fftconvolve(src, ir)
        dry = np.pad(src, (0, len(tail) - len(src)))
        out.append(dry * (1 - wet) + tail * wet)
    return np.array(out)


def level(x, peak=0.8, rms=None):
    x = x - x.mean(axis=-1, keepdims=True)
    if rms:
        now = np.sqrt((x ** 2).mean())
        x = np.tanh(x * rms / (now + 1e-9) * 0.9) / 0.9
    top = np.abs(x).max()
    return x * (peak / top) if (rms is None or top > peak) else x


def save_wav(name, x, peak=0.7, rate=SR):
    """Kısa efektler tek kanal: yankının iki kanalı toplanır, sondaki sessizlik kesilir."""
    if x.ndim == 2:
        x = x.mean(axis=0)
    x = level(x, peak)
    loud = np.nonzero(np.abs(x) > 0.004)[0]
    x = x[loud[0]:loud[-1] + 1]
    end = min(len(x), n_of(0.02))
    x[-end:] *= np.linspace(1, 0, end)
    with wave.open(str(ROOT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def save_ogg(name, x, quality=3):
    pcm = (np.clip(x, -1, 1).T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", str(x.shape[0]), "-i", "-",
                    "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", str(quality), str(ROOT / name)], input=pcm, check=True)
