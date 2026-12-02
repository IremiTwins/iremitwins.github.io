# Makes every sound in the game from scratch (noise, sine waves and filters), so there are no
# sound files to license. Run:  python3 make_sounds.py .   (from inside the audio folder; needs numpy and scipy)
import sys, wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 32000
rng = np.random.default_rng(7)
out = sys.argv[1]

def t(sec): return np.arange(int(SR * sec)) / SR
def noise(sec): return rng.uniform(-1, 1, int(SR * sec))
def lp(x, hz, order=2): return sosfilt(butter(order, hz, 'low', fs=SR, output='sos'), x)
def hp(x, hz, order=2): return sosfilt(butter(order, hz, 'high', fs=SR, output='sos'), x)
def bp(x, lo, hi, order=2): return sosfilt(butter(order, [lo, hi], 'band', fs=SR, output='sos'), x)
def env(n, attack, decay_rate):
    x = np.arange(n) / SR
    return np.minimum(x / max(attack, 1e-4), 1.0) * np.exp(-x * decay_rate)
def sweep(sec, f0, f1, curve=1.0):
    x = t(sec); f = f0 + (f1 - f0) * (x / sec) ** curve
    return np.sin(2 * np.pi * np.cumsum(f) / SR)
def swept_band(x, f0, f1, q=2.0, mid=None):
    """Band-pass whose centre glides from f0 to f1 (through `mid` halfway, if given). A state-variable filter."""
    n = len(x); u = np.arange(n) / n
    f = f0 + (f1 - f0) * u if mid is None else np.where(u < 0.5, f0 + (mid - f0) * u * 2, mid + (f1 - mid) * (u - 0.5) * 2)
    low = band = 0.0; y = np.zeros(n)
    for i in range(n):
        g = 2 * np.sin(np.pi * min(f[i], SR / 6.5) / SR)
        low += g * band; high = x[i] - low - band / q; band += g * high; y[i] = band
    return y
def crackle(sec, rate, decay=0.0):
    n = int(SR * sec); y = np.zeros(n)
    for i in rng.integers(0, n, int(sec * rate)):
        y[i] = rng.uniform(-1, 1) * np.exp(-decay * i / SR)
    return y
def place(total, parts):
    y = np.zeros(int(SR * total))
    for start, x in parts:
        i = int(SR * start); x = x[: len(y) - i]; y[i:i + len(x)] += x
    return y
def fade_out(x, sec=0.03):
    n = min(int(SR * sec), len(x)); x = x.copy(); x[-n:] *= np.linspace(1, 0, n); return x
def loopable(x, sec=1.5):
    """Cross-fades the end into the start so the sound can repeat without a click."""
    n = int(SR * sec); head, tail = x[:n], x[-n:]; r = np.linspace(0, 1, n)
    return np.concatenate([head * r + tail * (1 - r), x[n:-n]])
def save(name, x, peak=0.9, top=None, drive=0.0):
    x = np.asarray(x, dtype=float)
    if top: x = lp(x, top, 3)          # take the hiss off
    if drive: x = np.tanh(x / np.max(np.abs(x)) * drive)   # squash the peaks so the body is louder
    x = fade_out(x); x = x / max(np.max(np.abs(x)), 1e-9) * peak
    with wave.open(f"{out}/{name}.wav", "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x * 32767).astype(np.int16).tobytes())
def note(freq, sec, decay=6.0, bright=0.3):
    x = t(sec)
    return (np.sin(2 * np.pi * freq * x) + bright * np.sin(2 * np.pi * freq * 2.01 * x) + bright * 0.5 * np.sin(2 * np.pi * freq * 3.0 * x)) * env(len(x), 0.004, decay)

# --- Casting ---
n = noise(0.38); save("cast_bolt", swept_band(n, 500, 900, 3.0, mid=2600) * env(len(n), 0.05, 7) + 0.25 * sweep(0.38, 500, 180) * env(len(n), 0.01, 12), top=3200)
n = noise(0.5); save("cast_burst", swept_band(n, 200, 300, 2.0, mid=1100) * env(len(n), 0.12, 6) + 0.5 * sweep(0.5, 140, 60) * env(len(n), 0.02, 9), top=2400)
n = noise(0.3); save("fizzle", lp(n, 2500) * env(len(n), 0.01, 16) * 0.6 + sweep(0.3, 520, 140) * env(len(n), 0.005, 12) * 0.5, 0.6)

# --- The six essences ---
x = t(1.1)
fire = sweep(1.1, 110, 38, 0.5) * env(len(x), 0.004, 5.5) + 0.9 * lp(noise(1.1), 900) * env(len(x), 0.01, 5) + 0.35 * lp(crackle(1.1, 260, 2.5), 5000) + 0.25 * bp(noise(1.1), 300, 1500) * env(len(x), 0.15, 3)
save("fire", fire, drive=2.0)
x = t(0.8)
frost = hp(noise(0.8), 3500) * env(len(x), 0.001, 38) * 1.2
for f in [2140, 2890, 3760, 4630, 5980, 7210]:
    frost += 0.22 * np.sin(2 * np.pi * f * x + rng.uniform(0, 6)) * env(len(x), 0.002, rng.uniform(5, 11))
frost += 0.5 * hp(crackle(0.8, 90, 4), 2500) + 0.35 * sweep(0.8, 900, 300) * env(len(x), 0.002, 25)
save("frost", frost)
x = t(0.9)
bubbles = 1 + 0.6 * np.sin(2 * np.pi * 23 * x + 3 * np.sin(2 * np.pi * 5 * x))
water = bp(noise(0.9), 400, 3800) * env(len(x), 0.012, 6) * bubbles + 0.6 * sweep(0.9, 190, 420, 0.4) * env(len(x), 0.004, 14) + 0.3 * hp(noise(0.9), 4500) * env(len(x), 0.03, 9)
save("water", water, top=5000)
n = noise(1.0); x = t(1.0)
save("wind", swept_band(n, 250, 350, 1.6, mid=1500) * np.sin(np.pi * np.minimum(x / 1.0, 1)) ** 1.5 + 0.4 * swept_band(noise(1.0), 900, 700, 4.0, mid=3200) * np.sin(np.pi * x) ** 3, top=3000)
x = t(1.5)
lightning = hp(noise(1.5), 1200) * env(len(x), 0.0005, 30) * 1.5 + lp(crackle(1.5, 500, 6), 7000) * 0.8 + lp(noise(1.5), 180, 3) * env(len(x), 0.06, 2.4) * (1 + 0.5 * np.sin(2 * np.pi * 7 * x)) * 2.2 + 0.4 * bp(noise(1.5), 1500, 6000) * env(len(x), 0.001, 12)
save("lightning", lightning, top=9000, drive=3.5)
x = t(1.2)
earth = sweep(1.2, 70, 34, 0.6) * env(len(x), 0.006, 4.5) * 1.3 + lp(noise(1.2), 220, 3) * env(len(x), 0.04, 3.2) * 2.5 + 0.5 * bp(crackle(1.2, 70, 2), 300, 1800) + 0.3 * bp(noise(1.2), 200, 900) * env(len(x), 0.02, 7)
save("earth", earth, drive=2.0)
x = t(0.7)
shatter = hp(noise(0.7), 2500) * env(len(x), 0.0005, 22) * 1.4 + hp(crackle(0.7, 420, 6), 3000) * 1.1
for f in [3100, 4300, 5700, 6900, 8200]:
    shatter += 0.18 * np.sin(2 * np.pi * f * x + rng.uniform(0, 6)) * env(len(x), 0.001, rng.uniform(9, 18))
save("shatter", shatter)

# --- Creatures and the mage ---
def knock(freq, sec=0.12):
    x = t(sec); return (sweep(sec, freq, freq * 0.55) * env(len(x), 0.001, 38) + 0.5 * bp(noise(sec), 800, 4000) * env(len(x), 0.0005, 70))
save("hit", knock(620) + 0.6 * lp(noise(0.12), 500) * env(int(SR * 0.12), 0.001, 30), 0.8)
save("bones", place(0.75, [(st, knock(f, 0.1) * a) for st, f, a in [(0.0, 700, 1.0), (0.07, 520, 0.8), (0.13, 880, 0.7), (0.21, 460, 0.8), (0.3, 640, 0.6), (0.36, 980, 0.5), (0.47, 540, 0.5), (0.58, 760, 0.35)]]), 0.8)
x = t(0.11); save("step", lp(noise(0.11), 700) * env(len(x), 0.003, 45) + 0.4 * bp(noise(0.11), 1500, 5000) * env(len(x), 0.004, 60) + 0.5 * sweep(0.11, 120, 60) * env(len(x), 0.002, 40), 0.5)
n = noise(0.22); save("jump", swept_band(n, 300, 1400, 2.5) * env(len(n), 0.03, 12), 0.4, top=2500)
x = t(0.2); save("land", lp(noise(0.2), 400) * env(len(x), 0.002, 22) + sweep(0.2, 95, 45) * env(len(x), 0.002, 20), 0.6)

# --- The board ---
n = noise(0.3); save("ui_open", swept_band(n, 700, 2600, 2.5) * env(len(n), 0.08, 9) + 0.25 * note(660, 0.3, 9), 0.45, top=3500)
x = t(0.06); save("ui_click", sweep(0.06, 1500, 1000) * env(len(x), 0.001, 70) + 0.3 * hp(noise(0.06), 3000) * env(len(x), 0.0005, 120), 0.4)
x = t(0.2); save("ui_error", (np.sign(np.sin(2 * np.pi * 150 * x)) * 0.5 + np.sin(2 * np.pi * 112 * x)) * env(len(x), 0.004, 14), 0.4)
save("ui_seal", place(0.9, [(0.0, lp(noise(0.12), 600) * env(int(SR * 0.12), 0.001, 30) * 1.2), (0.03, note(523, 0.8, 5)), (0.12, note(784, 0.75, 5) * 0.8)]), 0.6)
save("chime_lesson", place(1.3, [(0.0, note(523, 0.9, 5)), (0.11, note(659, 0.9, 5)), (0.22, note(784, 0.9, 5)), (0.36, note(1047, 0.9, 4))]), 0.6)
save("chime_blend", place(1.4, [(i * 0.07, note(f, 0.9, 5, 0.5) * 0.8) for i, f in enumerate([784, 988, 1175, 1568, 1976, 2349])]), 0.55)

# --- Places ---
def wind_bed(sec, lo, hi):
    x = t(sec); n = noise(sec)
    swell = 0.55 + 0.25 * np.sin(2 * np.pi * x / 7.3) + 0.2 * np.sin(2 * np.pi * x / 3.1 + 1.0)
    return bp(n, lo, hi) * swell + 0.5 * lp(noise(sec), 300) * (0.6 + 0.4 * np.sin(2 * np.pi * x / 11.0))
def chirp(f0, f1, sec, trill=0.0):
    x = t(sec); f = f0 + (f1 - f0) * (x / sec) + trill * np.sin(2 * np.pi * 28 * x)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * x / sec) ** 2
forest = wind_bed(26.0, 250, 2200) * 0.5
birds = []
for start in np.sort(rng.uniform(0.5, 22.0, 13)):
    kind = rng.integers(0, 3); loud = rng.uniform(0.05, 0.16)
    if kind == 0:   # two or three falling notes
        for k in range(rng.integers(2, 4)): birds.append((start + k * 0.19, chirp(rng.uniform(3600, 4400), rng.uniform(2600, 3100), 0.13) * loud))
    elif kind == 1: # a quick rising trill
        for k in range(rng.integers(4, 8)): birds.append((start + k * 0.085, chirp(rng.uniform(2400, 2700), rng.uniform(3300, 3700), 0.06) * loud))
    else:           # one long warble
        birds.append((start, chirp(rng.uniform(1900, 2300), rng.uniform(2500, 2900), 0.45, 350) * loud))
forest += place(26.0, birds)
save("ambient_forest", loopable(forest), 0.5)
save("ambient_yard", loopable(wind_bed(14.0, 200, 1200) * 0.5), 0.3)
# The frozen ruins (run 186): no birds; a colder, thinner wind that rises into long hollow
# gusts whistling over the broken stones, and now and then a faint creak of ice.
ruins = wind_bed(18.0, 350, 3000) * 0.4
gusts = []
for start, sec, mid, loud in ((0.6, 4.2, 880, 0.5), (5.9, 5.6, 960, 0.35), (12.3, 3.6, 780, 0.45)):   # uneven, so the loop does not tick
    n = noise(sec); sh = np.sin(np.pi * np.arange(len(n)) / len(n)) ** 2
    gusts.append((start, swept_band(n, 420, 520, 14.0, mid=mid) * sh * loud))
for start in np.sort(rng.uniform(1.0, 16.0, 4)):
    x = t(0.5); gusts.append((start, sweep(0.5, rng.uniform(1700, 2100), rng.uniform(2300, 2700)) * np.sin(np.pi * x / 0.5) ** 4 * 0.025))
ruins += place(18.0, gusts)
save("ambient_ruins", loopable(ruins), 0.45, top=5000)
# A boss rises (run 207): a low horn, two notes a fifth apart swelling and fading, with a breathy edge.
x = t(1.6)
horn = sum(np.sin(2 * np.pi * f * k * x) * a for f in (73.4, 110.0) for k, a in ((1, 1.0), (2, 0.45), (3, 0.25), (4, 0.12)))
horn = lp(horn, 900, 2) * (np.minimum(x / 0.25, 1.0) * np.exp(-np.maximum(x - 0.6, 0.0) * 2.4)) + 0.05 * bp(noise(1.6), 200, 900) * np.exp(-x * 2.0)
save("horn", horn, 0.7)
# The Knight's shield bash (run 227): a short heavy wooden thud with a ring of metal over it.
x = t(0.45)
thud = sweep(0.45, 150, 70) * env(len(x), 0.002, 16) + 0.7 * lp(noise(0.45), 380) * env(len(x), 0.001, 28)
ring = sum(np.sin(2 * np.pi * f * x) * a for f, a in ((880.0, 1.0), (1320.0, 0.55), (2210.0, 0.3))) * env(len(x), 0.002, 9)
save("bash", thud + 0.22 * ring, 0.8)
# The mana bar fills right up (run 282): a soft, short rising pair of glassy notes.
save("chime_full", place(0.7, [(0.0, note(880, 0.55, 7, 0.15) * 0.8), (0.08, note(1319, 0.55, 7, 0.15) * 0.6)]), 0.35)
