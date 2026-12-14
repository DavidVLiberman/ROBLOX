#!/usr/bin/env python3
"""Synthesizes every sound in Snowball Smash into one audio sprite.

Output: assets/SnowballSmashAudio.ogg (upload this once to Roblox) and
src/shared/SoundSprite.luau (the time region of each sound inside the sprite).
Run: python3 tools/sfx/make_sfx.py   (needs numpy and ffmpeg)
"""
import os, subprocess, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(7)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def t(d): return np.arange(int(d * SR)) / SR
def note(n): return 440.0 * 2 ** ((n - 69) / 12)  # midi -> Hz

def env(d, a=0.005, decay=None, r=0.02):
    x = t(d); e = np.minimum(1, x / max(a, 1e-4))
    if decay: e = e * np.exp(-x / decay)
    rel = int(r * SR)
    if rel: e[-rel:] *= np.linspace(1, 0, rel)
    return e

def fft_filter(x, lo=None, hi=None, soft=200.0):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); m = np.ones_like(f)
    if lo: m *= 1 / (1 + np.exp(-(f - lo) / soft))
    if hi: m *= 1 / (1 + np.exp((f - hi) / soft))
    return np.fft.irfft(X * m, len(x))

def noise(d): return rng.standard_normal(int(d * SR))

def bell(freq, d, amp=1.0, bright=1.0):
    x = t(d); out = np.zeros_like(x)
    for ratio, a, dec in [(1, 1, 0.9), (2.0, 0.35 * bright, 0.5), (2.76, 0.25 * bright, 0.35), (5.4, 0.12 * bright, 0.18), (8.93, 0.06 * bright, 0.1)]:
        out += a * np.sin(2 * np.pi * freq * ratio * x) * np.exp(-x / (dec * d))
    return amp * out * env(d, 0.002, None, 0.03)

def sweep(f0, f1, d, shape="sine"):
    x = t(d); f = f0 * (f1 / f0) ** (x / d); ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) if shape == "sine" else 2 / np.pi * np.arcsin(np.sin(ph))

def place(buf, sig, at):
    i = int(at * SR); end = min(len(buf), i + len(sig)); buf[i:end] += sig[: end - i]; return buf

def reverb(x, size=1.2, mix=0.25):
    ir_len = int(size * SR); ir = rng.standard_normal(ir_len) * np.exp(-np.arange(ir_len) / (0.25 * size * SR))
    ir = fft_filter(ir, hi=6000); ir /= np.sqrt(np.sum(ir ** 2))
    n = len(x) + ir_len; y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    out = np.zeros(n); out[: len(x)] += x * (1 - mix); return out + y * mix

def norm(x, peak=0.9):
    m = np.max(np.abs(x)); return x if m == 0 else x / m * peak

def crunch(d, density=900, lo=700, hi=5000):
    """Granular snow crunch: many tiny filtered noise grains."""
    out = np.zeros(int(d * SR)); n = int(density * d)
    for _ in range(n):
        at = rng.uniform(0, d * 0.95); g = rng.uniform(0.002, 0.012)
        grain = noise(g) * np.hanning(int(g * SR)) * rng.uniform(0.2, 1.0)
        place(out, grain, at)
    return fft_filter(out, lo=lo, hi=hi)

# --- Sounds ------------------------------------------------------------------
S = {}

S["Click"] = norm(sweep(1500, 900, 0.045) * env(0.045, 0.001, 0.012) + 0.15 * fft_filter(noise(0.045), lo=3000) * env(0.045, 0.0005, 0.004), 0.7)

def coin():
    b = np.zeros(int(0.9 * SR))
    place(b, bell(note(88), 0.5, 1.0), 0.0)   # E6
    place(b, bell(note(95), 0.7, 1.0), 0.07)  # B6
    sp = fft_filter(noise(0.4), lo=7000) * env(0.4, 0.001, 0.08) * 0.15
    place(b, sp, 0.05)
    return norm(reverb(b, 0.8, 0.2), 0.85)
S["Sell"] = coin()

def smash(big=False):
    d = 0.9 if big else 0.45
    c = crunch(d, 1600 if big else 1100, 500 if big else 900, 4500) * env(d, 0.002, d * 0.28)
    th = sweep(110 if big else 160, 38 if big else 70, d) * env(d, 0.002, d * (0.35 if big else 0.22))
    sub = fft_filter(noise(d), hi=180) * env(d, 0.005, d * 0.4) * (0.6 if big else 0.2)
    return norm(reverb(c * 0.9 + th * (1.1 if big else 0.7) + sub, 0.9 if big else 0.5, 0.18), 0.92)
S["Smash"] = smash(False)
S["BigSmash"] = smash(True)

def arp(notes, step, d, bright=1.0, tail=0.9, rv=0.25):
    b = np.zeros(int((step * len(notes) + d) * SR))
    for i, n in enumerate(notes):
        place(b, bell(note(n), d, 1.0, bright), i * step)
    return norm(reverb(b, tail, rv), 0.85)
S["Upgrade"] = arp([84, 88, 91], 0.06, 0.45)
def fanfare():
    b = np.zeros(int(2.2 * SR))
    place(b, arp([72, 76, 79, 84, 88], 0.08, 0.7, 1.0, 1.2, 0.0), 0)
    x = t(1.8); pad = sum(np.sin(2 * np.pi * note(n) * x * (1 + dt)) for n in (60, 64, 67, 72) for dt in (-0.002, 0.002))
    place(b, 0.12 * pad * env(1.8, 0.25, None, 0.8), 0.2)
    sp = fft_filter(noise(1.2), lo=6000) * env(1.2, 0.3, 0.3) * 0.06
    place(b, sp, 0.3)
    return norm(reverb(b, 1.5, 0.3), 0.85)
S["Fanfare"] = fanfare()

def err():
    b = np.zeros(int(0.32 * SR))
    for i, f in enumerate((330, 247)):
        place(b, sweep(f, f * 0.98, 0.11, "tri") * env(0.11, 0.004, 0.06), i * 0.12)
    return norm(fft_filter(b, hi=2500), 0.5)
S["Error"] = err()

def pop():
    b = np.zeros(int(0.2 * SR)); place(b, sweep(380, 1100, 0.07) * env(0.07, 0.002, 0.03), 0); place(b, 0.4 * bell(note(96), 0.15, 0.5), 0.02)
    return norm(b, 0.6)
S["Pop"] = pop()

def whoosh(d=0.6, lo=250, hi=3000):
    n = noise(d); x = t(d); out = np.zeros_like(n); seg = 2048
    for s in range(0, len(n), seg):  # moving band-pass sweep
        p = s / len(n); c = lo * (hi / lo) ** p
        out[s:s + seg] = fft_filter(n[max(0, s - seg):s + seg], lo=c * 0.6, hi=c * 1.6, soft=c * 0.2)[-len(out[s:s + seg]):]
    return norm(out * np.sin(np.pi * x / d) ** 2, 0.75)
S["Whoosh"] = whoosh()

def gift():
    b = np.zeros(int(1.4 * SR))
    for i, n in enumerate([96, 93, 91, 88, 86, 84, 91, 96]):
        place(b, bell(note(n), 0.5, 0.7 - i * 0.04), i * 0.07)
    return norm(reverb(b, 1.0, 0.3), 0.8)
S["Gift"] = gift()

def blizzard():
    d = 3.0; w = fft_filter(noise(d), lo=200, hi=1800) * np.sin(np.pi * t(d) / d) ** 1.5
    b = 0.6 * norm(w, 1.0)
    place(b, 0.5 * arp([67, 71, 74, 79], 0.12, 0.9, 0.8, 0.1, 0.0)[: int(2 * SR)], 0.6)
    return norm(reverb(b, 1.4, 0.3), 0.85)
S["Blizzard"] = blizzard()

def seamless(x, fade=0.25):
    f = int(fade * SR); head, body = x[:f], x[f:]
    body[-f:] = body[-f:] * np.linspace(1, 0, f) + head * np.linspace(0, 1, f)
    return body

S["RollLoop"] = norm(seamless(crunch(2.25, 1300, 400, 3500) + 0.25 * fft_filter(noise(2.25), hi=400)), 0.7)

def wind():
    d = 12.25; n = fft_filter(noise(d), hi=900); x = t(d)
    lfo = 0.55 + 0.45 * np.sin(2 * np.pi * x / d * 3) * np.sin(2 * np.pi * x / d * 2 + 1)
    gust = fft_filter(noise(d), lo=500, hi=1600) * (0.5 + 0.5 * np.sin(2 * np.pi * x / d * 4)) ** 3
    return norm(seamless(n * lfo + 0.35 * gust), 0.6)
S["WindLoop"] = wind()

def music():
    bpm = 92; beat = 60 / bpm; bars = 16; d = bars * 4 * beat
    b = np.zeros(int((d + 3) * SR))
    chords = [(60, 64, 67), (57, 60, 64), (53, 57, 60), (55, 59, 62)] * 4  # C Am F G
    for i, ch in enumerate(chords):
        x = t(4 * beat + 0.6)
        pad = sum(np.sin(2 * np.pi * note(n) * x * (1 + dt)) for n in ch for dt in (-0.003, 0.003))
        place(b, 0.05 * pad * env(len(x) / SR, 0.5, None, 0.6), i * 4 * beat)
        place(b, 0.22 * np.sin(2 * np.pi * note(ch[0] - 24) * t(4 * beat)) * env(4 * beat, 0.02, 1.6), i * 4 * beat)
    mel = [76, 79, 81, 79, 76, None, 74, 76, 72, None, 74, 76, 74, 72, 69, None,
           72, 74, 76, 79, 81, 79, 76, None, 77, 76, 74, 72, 74, None, None, None,
           76, 79, 84, 83, 81, 79, 76, None, 74, 76, 72, 69, 72, None, 74, None,
           72, 76, 79, 81, 79, 76, 74, 72, 71, 72, 74, 71, 72, None, None, None]
    for i, n in enumerate(mel):
        if n is not None:
            place(b, 0.32 * bell(note(n), 1.1, 1.0, 0.7), i * 2 * beat / 2 * 1.0)
    for i in range(int(d / (beat / 2))):  # soft sleigh-bell shimmer on off-beats
        if i % 2 == 1:
            place(b, 0.02 * fft_filter(noise(0.08), lo=8000) * env(0.08, 0.001, 0.02), i * beat / 2)
    b = reverb(b, 1.6, 0.28)
    tail = b[int(d * SR):]; out = b[: int(d * SR)].copy(); out[: len(tail)] += tail[: len(out)]  # wrap reverb tail
    return norm(out, 0.7)
S["Music"] = music()

# --- Sprite --------------------------------------------------------------------
order = ["Click", "Pop", "Sell", "Smash", "BigSmash", "Upgrade", "Fanfare", "Error", "Whoosh", "Gift", "Blizzard", "RollLoop", "WindLoop", "Music"]
GAP = 0.6
parts, regions, pos = [], {}, 0.0
for name in order:
    s = S[name].astype(np.float64)
    regions[name] = (round(pos, 4), round(pos + len(s) / SR, 4))
    parts += [s, np.zeros(int(GAP * SR))]
    pos += len(s) / SR + GAP
sprite = np.concatenate(parts)
os.makedirs(os.path.join(ROOT, "assets"), exist_ok=True)
wav = os.path.join(ROOT, "assets", "SnowballSmashAudio.wav")
with wave.open(wav, "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((np.clip(sprite, -1, 1) * 32767).astype("<i2").tobytes())
ogg = wav[:-4] + ".ogg"
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", ogg], check=True)
os.remove(wav)
# individual previews for listening
prev = os.path.join(ROOT, "assets", "preview"); os.makedirs(prev, exist_ok=True)
for name in order:
    pw = os.path.join(prev, name + ".wav")
    with wave.open(pw, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(S[name], -1, 1) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", pw, "-c:a", "libmp3lame", "-q:a", "4", pw[:-4] + ".mp3"], check=True)
    os.remove(pw)

lua = ["--!nonstrict", "-- Generated by tools/sfx/make_sfx.py: where each sound lives inside the audio sprite.", "-- After uploading assets/SnowballSmashAudio.ogg to Roblox, put its asset id in Config.SoundSpriteId.", "return {"]
for name in order:
    a, b = regions[name]
    lua.append(f"\t{name} = {{ {a}, {b} }},")
lua.append("}")
open(os.path.join(ROOT, "src", "shared", "SoundSprite.luau"), "w").write("\n".join(lua) + "\n")
print(f"sprite: {pos:.1f}s, {os.path.getsize(ogg)//1024} KB -> {ogg}")
