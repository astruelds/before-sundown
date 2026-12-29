"""깊은 물이 흐르는 소리, 작은 폭포 소리(되풀이), 물 빠지는 소리를 코드로 만든다. 임시 소리: 마음에 드는 녹음(CC0·CC BY)을 찾으면 같은 이름으로 바꿔 끼운다.
  python3 tools/sfx/make_water_flow.py"""
import wave
from pathlib import Path
import numpy as np

RATE, SEC = 48000, 8
OUT = Path(__file__).resolve().parents[2] / "assets/audio/before_sundown_sfx_plinkfx/ambient/sfx_water_flow_temp.wav"
n = RATE * SEC
rng = np.random.default_rng(9)
f = np.fft.rfftfreq(n, 1 / RATE)


def band(lo, hi, slope):
    """lo~hi Hz 잡음. 한 바퀴가 딱 맞아 이어 붙여도 끊김이 없다"""
    a = np.where(f > 0, (np.maximum(f, 1) / lo) ** slope, 0) / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6)
    s = np.fft.irfft(a * np.exp(2j * np.pi * rng.random(len(f))), n)
    return s / np.sqrt(np.mean(s ** 2))


def sway(depth, cycles):
    """느린 출렁임 (0에 가까울수록 조용)"""
    t = np.arange(n) / n
    return 1 - depth * (0.5 + 0.5 * sum(np.sin(2 * np.pi * (c * t + rng.random())) for c in cycles) / len(cycles))


s = 1.0 * band(60, 260, -0.4) * sway(0.35, (2, 5)) + 0.55 * band(300, 1100, -0.6) * sway(0.6, (3, 7, 11)) + 0.16 * band(1200, 4200, -0.8) * sway(0.7, (5, 13, 17))
t = np.arange(n)
for _ in range(70):                       # 꾸르륵: 짧게 올라가는 물방울 소리
    at, ln, hz = rng.integers(n), int(RATE * rng.uniform(0.03, 0.09)), rng.uniform(260, 720)
    k = np.arange(ln) / ln
    drop = np.sin(2 * np.pi * hz * (k + 0.35 * k * k) * ln / RATE) * np.sin(np.pi * k) ** 2 * rng.uniform(0.15, 0.6)
    s[(at + np.arange(ln)) % n] += drop


def save(sound, path):
    sound = sound * 0.5 / np.max(np.abs(sound))
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes((sound * 32767).astype("<i2").tobytes())
    print("OK", path)


save(s, OUT)
# 작은 폭포: 쏴아 하는 높은 소리가 많고 고르게
fall = 0.5 * band(120, 500, -0.5) * sway(0.2, (3, 7)) + 0.8 * band(700, 6500, -0.45) * sway(0.25, (5, 11, 19))
save(fall, OUT.with_name("sfx_water_fall_temp.wav"))

# 물이 한꺼번에 빠지는 소리: 촤아아— 크게 터졌다가 3초 동안 잦아들며 낮아진다 (되풀이 아님)
t = np.arange(int(RATE * 3.4)) / RATE
env = np.minimum(t / 0.12, 1.0) * np.exp(-np.maximum(t - 0.7, 0) * 1.15) * np.clip((3.4 - t) / 0.5, 0, 1)
mix = np.clip(t / 2.6, 0, 1)                # 높은 쏴아 → 낮은 우르르
hi, lo = band(900, 7500, -0.4)[:len(t)], band(110, 700, -0.4)[:len(t)]
save((hi * (1 - 0.8 * mix) + lo * (0.7 + 0.5 * mix)) * env, OUT.with_name("sfx_water_drain_temp.wav"))
