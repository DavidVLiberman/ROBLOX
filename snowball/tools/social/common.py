"""Shared helpers for Snowball Smash social graphics (no AI services, pure code)."""
import math, os, random, subprocess
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
FONT_TITLE = os.path.join(HERE, "fonts", "LuckiestGuy-Regular.ttf")
FONT_BODY = os.path.join(HERE, "fonts", "LilitaOne-Regular.ttf")
SFX = os.path.join(ROOT, "assets", "preview")

NAVY = (19, 35, 63)
ICE = (127, 211, 255)
SNOW = (245, 251, 255)
ORANGE = (255, 122, 26)
GOLD = (255, 200, 60)

_fonts = {}
def font(path, size):
    key = (path, size)
    if key not in _fonts:
        _fonts[key] = ImageFont.truetype(path, size)
    return _fonts[key]

def outlined_text(img, xy, text, size, fill=SNOW, outline=NAVY, stroke=None, path=FONT_TITLE, anchor="mm", shadow=True):
    d = ImageDraw.Draw(img)
    f = font(path, size)
    stroke = stroke if stroke is not None else max(4, size // 9)
    if shadow:
        d.text((xy[0], xy[1] + stroke), text, font=f, fill=NAVY, anchor=anchor, stroke_width=stroke, stroke_fill=NAVY)
    d.text(xy, text, font=f, fill=fill, anchor=anchor, stroke_width=stroke, stroke_fill=outline)

def vgradient(w, h, top, bottom):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return img

class Snow:
    def __init__(self, w, h, n, seed=1, big=1.0):
        r = random.Random(seed)
        self.w, self.h = w, h
        self.p = [(r.uniform(0, w), r.uniform(0, h), r.uniform(2, 7) * big, r.uniform(60, 220), r.uniform(0, 6.28)) for _ in range(n)]
    def draw(self, img, t, alpha=255, wind=40):
        d = ImageDraw.Draw(img, "RGBA")
        for x, y, s, v, ph in self.p:
            yy = (y + v * t * (s / 4)) % (self.h + 20) - 10
            xx = (x + wind * t + 25 * math.sin(t * 1.3 + ph)) % (self.w + 20) - 10
            a = int(alpha * min(1, s / 6))
            d.ellipse([xx - s, yy - s, xx + s, yy + s], fill=(255, 255, 255, a))

def ease_out_back(t):
    c1 = 1.70158; c3 = c1 + 1
    t = max(0.0, min(1.0, t))
    return 1 + c3 * (t - 1) ** 3 + c1 * (t - 1) ** 2

def clamp01(x):
    return max(0.0, min(1.0, x))

def encode(frames_dir, fps, out, audio_cmd=None, duration=None):
    """frames_dir/%05d.png -> mp4 (H.264, yuv420p, AAC) suitable for TikTok/Shorts."""
    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(fps), "-i", os.path.join(frames_dir, "%05d.png")]
    if audio_cmd:
        cmd += audio_cmd
    cmd += ["-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p", "-r", str(fps), "-movflags", "+faststart"]
    if audio_cmd:
        cmd += ["-c:a", "aac", "-b:a", "192k", "-shortest"]
    if duration:
        cmd += ["-t", str(duration)]
    cmd.append(out)
    subprocess.run(cmd, check=True)

def sfx_mix(events, duration, bed=None, bed_vol=0.5):
    """events: list of (name, start_seconds, volume). Returns ffmpeg args adding a mixed audio track as input 1."""
    inputs, filters, labels = [], [], []
    idx = 1
    if bed:
        inputs += ["-stream_loop", "-1", "-i", os.path.join(SFX, bed + ".mp3")]
        filters.append(f"[{idx}:a]atrim=0:{duration},volume={bed_vol},afade=t=in:d=1,afade=t=out:st={duration-1.2}:d=1.2[a{idx}]")
        labels.append(f"[a{idx}]"); idx += 1
    for name, start, vol in events:
        inputs += ["-i", os.path.join(SFX, name + ".mp3")]
        ms = int(start * 1000)
        filters.append(f"[{idx}:a]adelay={ms}|{ms},volume={vol}[a{idx}]")
        labels.append(f"[a{idx}]"); idx += 1
    filters.append("".join(labels) + f"amix=inputs={len(labels)}:normalize=0,atrim=0:{duration},alimiter=limit=0.95[aout]")
    return inputs + ["-filter_complex", ";".join(filters), "-map", "0:v", "-map", "[aout]"]
