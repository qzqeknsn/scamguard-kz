"""audio.py - SFX track (synthesized, original) + final mix for the ScamGuard film.

    python audio.py                  # -> out/sfx.wav, out/mix.wav (music + sfx [+ voice-over if out/vo.wav exists])
Scene times are read from the T = {...} block in index.html so sound and picture share one timeline.
Music: Mixkit "Ramp It Up" (Ahjay Stelino), Mixkit Stock Music Free License. MUSIC_OFFSET puts its drop on the reveal.
"""
import re, subprocess, wave, pathlib
import numpy as np
from scipy.signal import butter, sosfilt

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE / "out"; OUT.mkdir(exist_ok=True)
SR = 48000
MUSIC = HERE.parent / "music" / "02_ramp_it_up.mp3"
MUSIC_DROP = 16.625          # drop inside the music file (measured)
rng = np.random.default_rng(3)

src = (HERE / "index.html").read_text()
T = {k: float(v) for k, v in re.findall(r"(\w+):\s*([\d.]+)", re.search(r"const T = \{(.*?)\};", src, re.S).group(1))}
DUR = T["end"] + 0.5
N = int(DUR * SR)
MUSIC_OFFSET = MUSIC_DROP - T["reveal"]


def lp(x, f, o=2): return sosfilt(butter(o, f, "low", fs=SR, output="sos"), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, "high", fs=SR, output="sos"), x)
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, hi], "band", fs=SR, output="sos"), x)
def tt(d): return np.arange(int(d * SR)) / SR


def whoosh(d=0.7, lo=300, hi=6000, up=True):
    t = tt(d); x = rng.standard_normal(len(t)); out = np.zeros(len(t)); k = 20; seg = len(t) // k
    for i in range(k):
        f = lo * (hi / lo) ** ((i / k) if up else 1 - i / k)
        s = x[i * seg:(i + 1) * seg + 600]
        y = bp(s, f * .7, min(f * 1.5, 22000)); out[i * seg:i * seg + len(y)] += y[: len(out) - i * seg]
    env = np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.5
    return out * env * 0.5


def click(f=2200, d=0.04):
    t = tt(d); return (np.sin(2 * np.pi * f * t) * np.exp(-t / 0.006) + hp(rng.standard_normal(len(t)), 4000) * np.exp(-t / 0.002) * .3) * .5


def pop(f=520, d=0.18):
    t = tt(d); fr = f * (1 + 0.8 * np.exp(-t / 0.02)); return np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t / 0.05) * .45


def ding():
    t = tt(1.6); x = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, a, d in [(1318, 1, .5), (1976, .5, .35), (2637, .25, .2)])
    t2 = tt(1.6); x2 = sum(a * np.sin(2 * np.pi * f * t2) * np.exp(-t2 / d) for f, a, d in [(1760, .8, .5), (2637, .3, .3)])
    out = x.copy(); k = int(.12 * SR); out[k:] += x2[: len(out) - k]; return out * .22


def impact(d=2.5, f0=42):
    t = tt(d); f = f0 + 70 * np.exp(-t / .07)
    boom = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .7)
    crack = lp(rng.standard_normal(len(t)), 3000) * np.exp(-t / .12) * .5
    return np.tanh(1.8 * (boom + crack)) * .55


def glitch(d=0.45):
    t = tt(d); x = np.sign(np.sin(2 * np.pi * 110 * t)) * .3 + bp(rng.standard_normal(len(t)), 800, 6000) * .6
    gate = (np.floor(t * 38) % 2 == 0) * 1.0
    return x * gate * np.exp(-t / .25) * .45


def type_ticks(d, rate=26):
    out = np.zeros(int(d * SR))
    for i in range(int(d * rate)):
        s = click(3000 + rng.integers(-500, 500), .025) * (.25 + .15 * rng.random()); k = int(i / rate * SR + rng.integers(0, 600))
        out[k:k + len(s)] += s[: max(0, len(out) - k)]
    return out


def chime_up():
    t = tt(1.2); return sum(np.sin(2 * np.pi * f * t) * np.exp(-np.maximum(0, t - dt) / .35) * (t >= dt) for f, dt in [(880, 0), (1108, .08), (1318, .16)]) * .15


def riser(d=1.2):
    return whoosh(d, 200, 9000, True) * np.linspace(.2, 1, int(d * SR))


L = np.zeros(N); R = np.zeros(N)


def put(sig, t, g=1.0, pan=0.0):
    i = int(t * SR); sig = sig[: max(0, N - i)] * g
    L[i:i + len(sig)] += sig * np.cos((pan + 1) * np.pi / 4) * 1.414
    R[i:i + len(sig)] += sig * np.sin((pan + 1) * np.pi / 4) * 1.414


# ---- hook
put(ding(), T["hook"] + 0.5, 1.0)
for i in range(4): put(ding() * .45, T["hook"] + 2.1 + i * .45, 1, [-.6, .6, -.5, .5][i])
put(whoosh(.6, 400, 3000), T["real"] - 0.35, .5, .3)
put(whoosh(.5, 400, 3000), T["urgent"] - 0.3, .45, -.3)
put(glitch(), T["scam"] + 0.05, 1.0); put(impact(1.2, 70) * .5, T["scam"] + 0.7, .8)
put(impact(1.8, 55), T["scam"] + 0.68, .7)
put(whoosh(1.0, 6000, 200, False), T["collapse"], .8)
# ---- reveal
put(riser(1.1), T["reveal"] - 1.1, .6)
put(impact(3.0), T["reveal"], 1.0)
put(whoosh(.9, 300, 5000), T["shield"] - 0.3, .55)
put(chime_up(), T["iphone"] + 0.1, .8)
# ---- check
for i, k in enumerate(["paste", "shot", "link"]): put(pop(520 + 90 * i), T[k], .9, .35)
put(type_ticks(2.2), T["paste"] + 0.1, .55, -.3)
put(click(1500, .06), T["second"] - 0.3, 1.0)
put(whoosh(.8, 300, 6000), T["second"] + 0.1, .6)
put(chime_up() * 1.2, T["second"] + 1.5, .7)
for i in range(4): put(pop(700 + 60 * i, .14), T["why"] + 0.25 + i * .32, .7, .3)
put(whoosh(.8, 5000, 300, False), T["outCheck"], .5)
# ---- background protection
put(whoosh(.9, 300, 4000), T["bg"], .5)
put(whoosh(1.2, 250, 5000), T["sms"] - 0.6, .6, .4)
put(ding() * .6, T["sms"] + 0.2, .7, .3)
put(whoosh(.8, 2000, 300, False), T["sms"] + 1.3, .5); put(pop(300, .25), T["sms"] + 2.2, 1.0)
for k in ["call", "safari", "share"]: put(whoosh(1.3, 250, 5000), T[k] - 0.7, .6, .4)
put(pop(900, .2), T["call"] + 0.6, .8); put(glitch(.3) * .5, T["call"] + 1.4, .6)
put(type_ticks(.9, 22), T["safari"] + 0.1, .5); put(impact(1.2, 70) * .6, T["safari"] + 1.2, .7)
put(whoosh(.5, 500, 3000), T["share"] + 1.2, .4); put(click(1800), T["share"] + 2.6, .9); put(pop(800), T["share"] + 2.65, .6)
put(whoosh(1.0, 5000, 200, False), T["outBg"], .5)
# ---- privacy
put(impact(3.5, 36) * .6, T["priv"] + 0.1, .6)
put(chime_up() * .8, T["priv"] + 1.0, .6)
put(whoosh(.9, 300, 3000), T["servers"], .35); put(whoosh(.9, 300, 3000), T["never"], .3)
# ---- learn
put(whoosh(1.2, 250, 5000), T["learn"], .55)
for i in range(3): put(pop(600 + 120 * i), T["langs"] + i * .75 + 0.2, .9, [-.5, 0, .5][i])
# ---- team
put(whoosh(1.0, 300, 4000), T["team"], .4)
for i in range(4): put(pop(500 + 80 * i, .2), T["mates"] + i * .45 + .3, .8, [-.6, -.2, .2, .6][i])
# ---- final
put(riser(1.0), T["fin"] - 0.8, .5)
put(impact(3.5, 40), T["fin"] + 0.2, .9)
put(chime_up() * 1.3, T["think"], .8)

sfx = np.stack([L, R], 1)


def write(path, x):
    x = np.clip(x, -1, 1); pcm = (x * 32767).astype(np.int16)
    with wave.open(str(path), "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())


write(OUT / "sfx.wav", sfx * 0.9)
# music, cut so its drop lands on the reveal, fade at the end
raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", f"{MUSIC_OFFSET:.3f}", "-i", str(MUSIC), "-t", f"{DUR:.3f}", "-ac", "2", "-ar", str(SR), "-f", "s16le", "-"],
                     capture_output=True, check=True).stdout
mus = np.frombuffer(raw, np.int16).astype(float).reshape(-1, 2) / 32768
m = np.zeros((N, 2)); m[: len(mus)] = mus[:N]
fade = int(1.2 * SR); e = int((T["end"]) * SR); m[e - fade:e] *= np.linspace(1, 0, fade)[:, None]; m[e:] = 0
m[: int(.05 * SR)] *= np.linspace(0, 1, int(.05 * SR))[:, None]
vo_path = OUT / "vo.wav"


def lufs(x):
    tmp = OUT / "_l.wav"; write(tmp, x / max(1e-9, np.abs(x).max()) * 0.9)
    r = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(tmp), "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
    v = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", r)[-1]); return v + 20 * np.log10(np.abs(x).max() / 0.9)

gm = 0.8
if vo_path.exists():                                  # duck music under the voice
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(vo_path), "-ac", "2", "-ar", str(SR), "-f", "s16le", "-"], capture_output=True, check=True).stdout
    vo = np.zeros((N, 2)); v = np.frombuffer(raw, np.int16).astype(float).reshape(-1, 2) / 32768; vo[: min(N, len(v))] = v[:N]
    env = np.abs(vo).mean(1); env = lp(env, 6, 1); duck = 1 - 0.55 * np.clip(env / (env.max() * 0.25 + 1e-9), 0, 1)
    vo *= 10 ** ((-16 - lufs(vo)) / 20)               # voice to -16 LUFS before the mix
    duck = 1 - 0.6 * np.clip(env / (env.max() * 0.25 + 1e-9), 0, 1)
    m *= duck[:, None]; m *= 10 ** ((-22 - lufs(m)) / 20) / gm   # music bed ~-22 LUFS under the voice
    write(OUT / "bed.wav", m * gm); write(OUT / "vo_n.wav", vo)
    mix = m * gm + sfx * .6 + vo
else:
    mix = m * gm + sfx * .75
write(OUT / "mix_raw.wav", mix / np.abs(mix).max() * 0.95)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(OUT / "mix_raw.wav"), "-af", "loudnorm=I=-14:TP=-1.0:LRA=11", "-ar", str(SR), str(OUT / "mix.wav")], check=True)
print("music offset", round(MUSIC_OFFSET, 3), "-> out/mix.wav", round(DUR, 2), "s")
