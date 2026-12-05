"""Procedural placeholder SFX (CC0, made here). Run: python3 tools/audio/gen_sfx.py
Writes 16-bit mono WAVs into audio/sfx/."""
import numpy as np, wave, pathlib

SR = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "audio" / "sfx"
rng = np.random.default_rng(42)

def env(n, a=0.005, r=0.2):
    t = np.arange(n) / SR
    e = np.minimum(1, t / max(a, 1e-4)) * np.exp(-t / max(r, 1e-4))
    return e

def noise(n):
    return rng.uniform(-1, 1, n)

def lowpass(x, k):
    # simple one-pole
    y = np.zeros_like(x); a = k; acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc); y[i] = acc
    return y

def sweep(f0, f1, dur, shape="sin"):
    n = int(SR * dur)
    f = np.geomspace(f0, f1, n)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) if shape == "sin" else np.sign(np.sin(ph))

def save(name, x, gain=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    data = (x * 32767).astype(np.int16)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())

OUT.mkdir(parents=True, exist_ok=True)
n = int(SR * 0.6)
save("break", lowpass(noise(n), 0.25) * env(n, 0.002, 0.12) + 0.6 * sweep(180, 60, 0.6) * env(n, 0.001, 0.08))
n = int(SR * 0.35)
save("throw", lowpass(noise(n), 0.08) * np.sin(np.linspace(0, np.pi, n)), 0.6)
n = int(SR * 0.3)
save("crunch", lowpass(noise(n), 0.4) * env(n, 0.001, 0.06) + 0.5 * sweep(300, 90, 0.3) * env(n, 0.001, 0.05))
n = int(SR * 0.7)
save("gulp", sweep(420, 55, 0.7) * env(n, 0.01, 0.25) + 0.3 * lowpass(noise(n), 0.05) * env(n, 0.01, 0.3))
n = int(SR * 3.0)
save("rumble", lowpass(noise(n), 0.01) * np.minimum(1, np.arange(n) / (SR * 2.5)), 0.9)
n = int(SR * 4.0)
t = np.arange(n) / SR
boom = lowpass(noise(n), 0.02) * env(n, 0.002, 1.2) + sweep(90, 25, 4.0) * env(n, 0.002, 1.5)
save("collapse", boom + 0.4 * sweep(2000, 80, 4.0) * env(n, 0.3, 0.8))
n = int(SR * 0.8)
save("pop", sweep(200, 1600, 0.8) * env(n, 0.002, 0.15) + lowpass(noise(n), 0.3) * env(n, 0.001, 0.1))
# Seamless mining beam loop (1 s): buzzy saw with wobble.
n = SR
t = np.arange(n) / SR
f = 110
saw = 2 * ((t * f) % 1) - 1
wob = 0.6 + 0.4 * np.sin(2 * np.pi * 6 * t)
save("mine_loop", (0.6 * saw + 0.4 * np.sin(2 * np.pi * 330 * t)) * wob, 0.4)
# Jetpack loop (1 s): filtered noise.
x = lowpass(noise(n), 0.15)
save("jetpack_loop", x, 0.35)
print("ok", sorted(p.name for p in OUT.iterdir()))

# Footsteps (soft gravelly crunches, 4 variations) and a landing thud.
for k in range(4):
    n = int(SR * 0.16)
    x = lowpass(noise(n), 0.18 + 0.05 * k) * env(n, 0.002, 0.035 + 0.01 * k)
    x += 0.4 * sweep(140 - 15 * k, 70, 0.16) * env(n, 0.001, 0.03)
    save(f"step_{k}", x, 0.5)
n = int(SR * 0.35)
save("land", lowpass(noise(n), 0.06) * env(n, 0.002, 0.08) + 0.7 * sweep(120, 40, 0.35) * env(n, 0.001, 0.07), 0.7)
print("steps ok")
