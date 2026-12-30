"""새끼 멧돼지 꽥꽥 소리를 코드로 만든다. 임시 소리: 마음에 드는 녹음(CC0·CC BY)을 찾으면 같은 이름으로 바꿔 끼운다.
  python3 tools/sfx/make_piglet.py"""
import wave
from pathlib import Path
import numpy as np

RATE = 48000
OUT = Path(__file__).resolve().parents[2] / "assets/audio/before_sundown_sfx_plinkfx/creature/sfx_piglet_temp.wav"
rng = np.random.default_rng(6)


def squeal(sec, lo, hi):
    """짧은 꽥: 높이가 솟았다 떨어지고, 콧소리처럼 거칠게 떨린다"""
    n = int(RATE * sec)
    k = np.arange(n) / n
    hz = lo + (hi - lo) * np.sin(np.pi * k ** 0.7) + 40 * np.sin(2 * np.pi * 38 * k * sec)
    ph = 2 * np.pi * np.cumsum(hz) / RATE
    tone = sum(np.sin(h * ph) * a for h, a in ((1, 0.5), (2, 1.0), (3, 0.7), (4, 0.35), (5, 0.2)))
    rough = 1 - 0.45 * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 62 * k * sec)))
    return (tone * rough + rng.normal(0, 0.25, n)) * np.minimum(k / 0.08, 1) * (1 - k) ** 0.8


gap = np.zeros(int(RATE * 0.05))
s = np.concatenate([squeal(0.16, 420, 760), gap, squeal(0.24, 460, 980)])
s = np.convolve(s, np.ones(5) / 5, "same")
s = s * 0.5 / np.max(np.abs(s))
with wave.open(str(OUT), "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
    w.writeframes((s * 32767).astype("<i2").tobytes())
