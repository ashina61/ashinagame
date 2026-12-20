"""Geçici oyun sesleri: gerçek sesler gelene kadar sayısal olarak üretilir.

Hepsi 44.1 kHz mono 16 bit WAV. Gerçek ses gelince aynı adla değiştirilir
(docs/SESLER.md listesine bak).

Çalıştırma: python3 tools/audio/sfx.py
"""
from pathlib import Path
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "audio" / "sfx"
AMB = ROOT / "assets" / "audio" / "ambient"
SR = 44100
RNG = np.random.default_rng(1453)


def t_axis(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, attack=0.005, decay=0.2):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-t / decay)


def tone(freq, sec, decay=0.3, harmonics=((1, 1.0),), attack=0.004, vib=0.0):
    t = t_axis(sec)
    phase = 2 * np.pi * freq * t + (vib * np.sin(2 * np.pi * 5.5 * t) if vib else 0)
    s = sum(a * np.sin(h * phase) for h, a in harmonics)
    return s * env(len(t), attack, decay)


def bell(freq, sec=1.4, decay=0.5):
    # çan: uyumsuz kısmi tonlar
    return tone(freq, sec, decay, ((1, 1.0), (2.76, 0.45), (5.4, 0.25), (8.9, 0.1)))


def noise(sec):
    return RNG.uniform(-1, 1, int(SR * sec))


def lowpass(x, k):
    # basit tek kutuplu süzgeç, k ∈ (0, 1]
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += k * (v - acc)
        y[i] = acc
    return y


def knock(sec=0.12, freq=180):
    n = noise(sec) * env(int(SR * sec), 0.001, 0.02)
    return lowpass(n, 0.25) * 2.2 + tone(freq, sec, 0.03) * 0.6


def mix(parts, total):
    out = np.zeros(int(SR * total))
    for start, sig in parts:
        i = int(SR * start)
        j = min(len(out), i + len(sig))
        out[i:j] += sig[: j - i]
    return out


def save(path, x, peak=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    fade = min(len(x), int(SR * 0.01))
    x[-fade:] *= np.linspace(1, 0, fade)
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


# Hicaz makamına yakın dizi (re kararlı): D Eb F# G A Bb C D
HICAZ = [293.66, 311.13, 369.99, 392.00, 440.00, 466.16, 523.25, 587.33]


def main():
    s = {}
    s["tap"] = knock(0.08, 900) * 0.7
    s["open"] = mix([(0, lowpass(noise(0.18), 0.08) * env(int(SR * 0.18), 0.04, 0.06) * 3), (0.02, tone(660, 0.15, 0.05) * 0.25)], 0.22)
    s["close"] = mix([(0, lowpass(noise(0.14), 0.06) * env(int(SR * 0.14), 0.01, 0.04) * 3), (0, tone(440, 0.12, 0.04) * 0.2)], 0.16)
    s["build"] = mix([(i * 0.17, knock(0.14, 160 + i * 20)) for i in range(3)], 0.6)
    s["build_done"] = mix([(0, bell(587.33, 1.6, 0.6)), (0.12, bell(880.0, 1.4, 0.5) * 0.6), (0, knock(0.2, 90) * 0.8)], 1.8)
    s["coins"] = mix([(i * 0.06 + RNG.uniform(0, 0.02), tone(RNG.uniform(2400, 3400), 0.25, 0.06, ((1, 1), (2.3, 0.4)))) for i in range(6)], 0.6)
    s["research"] = mix([(i * 0.09, tone(f, 0.6, 0.25, ((1, 1), (2, 0.3), (3, 0.15)))) for i, f in enumerate([HICAZ[0], HICAZ[2], HICAZ[4], HICAZ[7]])], 1.0)
    s["train"] = mix([(0, knock(0.15, 110)), (0.18, knock(0.15, 110)), (0.3, tone(220, 0.4, 0.15, ((1, 1), (3, 0.3)))*0.5)], 0.8)
    zurna = ((1, 1.0), (2, 0.6), (3, 0.5), (4, 0.3), (5, 0.25), (6, 0.1))
    s["victory"] = mix([(0, knock(0.3, 70) * 1.5), (0.35, knock(0.3, 70) * 1.5)] +
                       [(0.1 + i * 0.16, tone(f, 0.5 if i < 4 else 1.1, 0.4 if i < 4 else 0.8, zurna, 0.02, 0.004)) for i, f in enumerate([HICAZ[3], HICAZ[4], HICAZ[5], HICAZ[4], HICAZ[7]])], 2.0)
    s["defeat"] = mix([(0, knock(0.4, 60) * 1.5)] + [(0.15 + i * 0.3, tone(f, 0.8, 0.5, zurna[:3], 0.03, 0.003) * 0.7) for i, f in enumerate([HICAZ[4] / 2, HICAZ[2] / 2, HICAZ[1] / 2, HICAZ[0] / 2])], 1.8)
    s["alert"] = mix([(i * 0.22, knock(0.25, 65) * 1.6) for i in range(4)] + [(0.05, tone(HICAZ[1], 0.9, 0.5, zurna, 0.02, 0.006) * 0.5)], 1.2)
    s["notify"] = mix([(0, bell(1174.66, 0.8, 0.25) * 0.7), (0.1, bell(1567.98, 0.8, 0.25) * 0.5)], 0.9)
    s["ship"] = mix([(0, lowpass(noise(1.2), 0.02) * np.sin(np.linspace(0, np.pi, int(SR * 1.2))) * 4), (0.1, tone(110, 1.0, 0.6, ((1, 1), (2, 0.5), (3, 0.3)), 0.15) * 0.4)], 1.3)
    s["reward"] = mix([(i * 0.07, bell(f * 2, 0.9, 0.3) * 0.6) for i, f in enumerate([HICAZ[0], HICAZ[2], HICAZ[4], HICAZ[7]])] + [(0.25, s["coins"] * 0.6)], 1.3)
    s["error"] = mix([(0, tone(150, 0.18, 0.08, ((1, 1), (2, 0.5), (3, 0.3)))), (0.1, tone(130, 0.2, 0.08, ((1, 1), (2, 0.5))))], 0.32)
    for name, sig in s.items():
        save(OUT / f"{name}.wav", sig, 0.7 if name in ("tap", "open", "close") else 0.85)
        print(name)
    # deniz ve şehir uğultusu: 12 sn, başı sonu birbirine ekli döngü
    sec = 12.0
    n = int(SR * sec)
    t = np.arange(n) / SR
    surf = lowpass(noise(sec), 0.015) * (0.6 + 0.4 * np.sin(2 * np.pi * t / 6.0) ** 2)
    hiss = lowpass(noise(sec), 0.25) * 0.08 * (0.5 + 0.5 * np.sin(2 * np.pi * t / 4.0 + 1) ** 2)
    amb = surf * 3 + hiss
    for start in (2.0, 7.5):
        f0 = RNG.uniform(1800, 2400)
        gull = tone(f0, 0.35, 0.2, ((1, 1), (2, 0.3)), 0.03, 30) * 0.12
        amb = amb + mix([(start, gull), (start + 0.4, gull * 0.7)], sec)
    k = int(SR * 1.0)
    amb[:k] = amb[:k] * np.linspace(0, 1, k) + amb[-k:] * np.linspace(1, 0, k)
    amb = amb[: n - k]
    save(AMB / "liman.wav", amb, 0.5)
    print("liman")


if __name__ == "__main__":
    main()
