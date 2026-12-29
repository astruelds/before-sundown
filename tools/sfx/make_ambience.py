"""주변 소리(앰비언스) 원본을 게임에 맞게 자르고 다듬는다. 2026-12-29
받은 원본(mp3) 폴더를 주면 assets/audio/before_sundown_sfx_plinkfx/ambient/ 에 32kHz 모노 16bit wav로 만든다.
  되풀이(amb_): 끝과 처음을 겹쳐 이음매가 들리지 않게 / 한 번씩 나는 소리: 앞뒤를 짧게 줄이며 자르기
원본 주소와 라이선스(모두 CC0)는 license_log.csv. 다시 만들기: python3 tools/sfx/make_ambience.py <원본 폴더>   (맥의 afconvert 사용)
"""
import subprocess, sys, tempfile, wave
from pathlib import Path
import numpy as np

SRC = Path(sys.argv[1])
PACK = Path(__file__).resolve().parents[2] / "assets/audio/before_sundown_sfx_plinkfx"
OUT = PACK / "ambient"
R = 32000


def load(name, a, b):
    """name의 a초~b초"""
    with tempfile.TemporaryDirectory() as d:
        w = Path(d) / "x.wav"
        src = SRC / f"{name}.mp3" if "/" not in name else PACK / name
        subprocess.run(["afconvert", "-f", "WAVE", "-d", f"LEI16@{R}", "-c", "1", str(src), str(w)], check=True)
        f = wave.open(str(w))
        x = np.frombuffer(f.readframes(f.getnframes()), "<i2") / 32768.0
    return x[int(a * R):int(b * R)].copy()


def band(x, lo=0, hi=R):
    """lo~hi Hz 바깥을 부드럽게 줄인다"""
    s = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / R)
    g = 1 / (1 + (f / hi) ** 6)
    if lo:
        g *= 1 - 1 / (1 + (f / lo) ** 6)
    return np.fft.irfft(s * g, len(x))


def level(x, rms_db, peak=0.7):
    x = x * 10 ** (rms_db / 20) / max(1e-9, np.sqrt((x ** 2).mean()))
    return peak * np.tanh(x / peak)          # 튀는 봉우리를 둥글게


def loop(x, seam=2.0):
    n = int(seam * R); k = np.linspace(0, 1, n)
    head = x[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k)
    return np.concatenate([head, x[n:-n]])


def shot(x, fi=0.01, fo=0.15, peak=0.6):
    x = x * peak / np.abs(x).max()
    a, b = int(fi * R), int(fo * R)
    x[:a] *= np.linspace(0, 1, a); x[-b:] *= np.linspace(1, 0, b) ** 2
    return x


def save(name, x):
    f = wave.open(str(OUT / f"sfx_{name}.wav"), "wb")
    f.setnchannels(1); f.setsampwidth(2); f.setframerate(R)
    f.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()); f.close()
    print(f"sfx_{name}.wav {len(x) / R:.1f}s")


# 되풀이
save("amb_wind_grass", level(loop(load("b0908", 10, 34)), -24))
save("amb_wind_trees", level(loop(load("b0904", 116.8, 140.8)), -24))
save("amb_wind_howl", level(loop(band(load("b0155", 5, 29), 60, 5000)), -24))
save("amb_crickets", level(loop(band(load("b1469", 30, 54), 1800)), -24))       # 먼 찻길 소리(낮은 음)는 뺀다
save("amb_insects", level(loop(load("b3187", 1, 21)), -26))
save("amb_river", level(loop(load("vistula", 60, 84)), -24))
save("amb_flag", level(loop(load("b1632", 10, 30)), -24))
n = band(load("b2728", 20, 44), 150, 1400) + band(load("b2728", 90, 114), 150, 1400)[::-1]  # 겹치고 뒤집고 먹먹하게: 무슨 말인지 모르게
save("amb_crowd", level(loop(n), -24))
# 한 번씩
save("owl_01", shot(load("b1763", 0.1, 8.0)))
save("owl_02", shot(load("b1764", 0.1, 8.0)))
save("wolf_far_01", shot(band(load("wolf", 1.5, 11.0), 150, 2500), 0.3, 1.0))
save("wolf_far_02", shot(band(load("wolf", 29.0, 38.5), 150, 2500), 0.3, 1.0))
save("rooster_01", shot(band(load("b0104", 1.5, 4.1), 250)))
save("rooster_02", shot(band(load("b0440", 0.1, 2.1), 250, 6000)))
save("hen_01", shot(band(load("b0978", 0.2, 3.4), 200)))
save("hen_02", shot(band(load("b0978", 8.0, 11.2), 200)))
save("frog_01", shot(band(load("b0819", 2.2, 3.7), 200, 6000)))
save("frog_02", shot(band(load("b0819", 6.3, 9.9), 200, 6000)))
save("anvil_far", shot(band(load("b3590", 0.05, 5.6), 200, 3500), 0.005, 0.8))
save("bell_far", shot(band(load("b0135", 9.9, 16.5), 80, 1800), 0.01, 2.0))
save("claw_far", shot(band(load("b0857", 1.0, 3.2), 200, 2600), 0.2, 0.5))
x = load("vehicle/sfx_carriage_roll.wav", 4, 11)
save("cart_pass", shot(band(x, 60, 4000) * np.sin(np.linspace(0, np.pi, len(x))) ** 1.5, 0.1, 0.5))   # 수레가 다가왔다 멀어진다
