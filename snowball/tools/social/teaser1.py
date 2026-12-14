"""Teaser 1 (Tue Dec 15): 'Something big is rolling in…' Giant Snowman wakes. 10 s, 1080x1920."""
import math, os, random, shutil, sys
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(__file__))
from common import *

W, H, FPS, DUR = 1080, 1920, 30, 10.0
OUT = os.path.join(ROOT, "social", "out", "2026-12-15_teaser1_snowman.mp4")
TMP = os.path.join(os.environ.get("SOCIAL_TMP", "/tmp"), "teaser1_frames")

def snowman_layer():
    L = Image.new("RGBA", (1500, 2300), (0, 0, 0, 0))
    d = ImageDraw.Draw(L)
    body, rim = (28, 46, 82, 255), (70, 110, 165, 255)
    cx = 750
    parts = [(1820, 560), (1130, 400), (640, 290)]  # (center y, radius)
    for cy, r in parts:
        d.ellipse([cx - r - 10, cy - r - 14, cx + r - 10, cy + r - 14], fill=rim)   # rim light
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=body)
    # scarf
    d.rounded_rectangle([cx - 300, 880, cx + 300, 980], 50, fill=(120, 30, 40, 255))
    d.rounded_rectangle([cx + 120, 930, cx + 230, 1220], 40, fill=(105, 25, 35, 255))
    # stick arms
    d.line([(cx - 360, 1080), (cx - 700, 820), (cx - 760, 700)], fill=(40, 30, 30, 255), width=34, joint="curve")
    d.line([(cx + 360, 1080), (cx + 700, 840), (cx + 780, 760)], fill=(40, 30, 30, 255), width=34, joint="curve")
    # buttons
    for y in (1060, 1180, 1300):
        d.ellipse([cx - 28, y - 28, cx + 28, y + 28], fill=(14, 22, 40, 255))
    return L

EYES = [(640, 600), (860, 600)]

def eyes_layer(glow):
    L = Image.new("RGBA", (1500, 2300), (0, 0, 0, 0))
    if glow <= 0:
        d = ImageDraw.Draw(L)
        for x, y in EYES:
            d.ellipse([x - 46, y - 46, x + 46, y + 46], fill=(10, 16, 30, 255))
        return L
    big = Image.new("RGBA", L.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    for x, y in EYES:
        r = 150
        d.ellipse([x - r, y - r, x + r, y + r], fill=(127, 211, 255, int(200 * glow)))
    big = big.filter(ImageFilter.GaussianBlur(60))
    d2 = ImageDraw.Draw(big)
    for x, y in EYES:
        d2.ellipse([x - 52, y - 52, x + 52, y + 52], fill=(200, 240, 255, int(255 * glow)))
        d2.ellipse([x - 26, y - 26, x + 26, y + 26], fill=(255, 255, 255, int(255 * glow)))
    return big

def mountains():
    L = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(L)
    d.polygon([(0, 1250), (180, 1050), (330, 1180), (520, 960), (700, 1150), (880, 1000), (1080, 1200), (1080, H), (0, H)], fill=(22, 38, 70, 255))
    d.polygon([(0, 1500), (260, 1330), (480, 1460), (760, 1300), (1080, 1480), (1080, H), (0, H)], fill=(35, 58, 98, 255))
    d.rectangle([0, 1700, W, H], fill=(210, 230, 248, 255))
    d.ellipse([-300, 1620, W + 300, 1820], fill=(210, 230, 248, 255))
    return L

def aurora(t):
    L = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(L)
    for i in range(3):
        pts = [(x, 380 + i * 90 + 70 * math.sin(x / 180 + t * 0.6 + i)) for x in range(-50, W + 60, 40)]
        d.line(pts, fill=(80, 255, 180, 70) if i != 1 else (170, 110, 255, 60), width=70)
    return L.filter(ImageFilter.GaussianBlur(40))

def main():
    shutil.rmtree(TMP, ignore_errors=True); os.makedirs(TMP)
    sky = vgradient(W, H, (6, 10, 28), (30, 55, 100)).convert("RGBA")
    mt = mountains()
    sm = snowman_layer()
    snow = Snow(W, H, 220, seed=3)
    snow_front = Snow(W, H, 40, seed=9, big=2.2)
    n = int(DUR * FPS)
    for i in range(n):
        t = i / FPS
        if t < 2.4:
            img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
            if t >= 0.9:
                k = (t - 0.9) / 0.35
                s = 1 + 0.25 * (1 - min(1, k)) if k < 1 else 1 + 0.02 * (t - 1.25)
                a = clamp01((2.4 - t) / 0.3)
                txt = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                outlined_text(txt, (W / 2, H / 2), "DEC 19.", int(200 * s), fill=SNOW)
                txt.putalpha(txt.getchannel("A").point(lambda v: int(v * a)))
                img.alpha_composite(txt)
        else:
            u = (t - 2.4) / (DUR - 2.4)
            img = sky.copy()
            img.alpha_composite(aurora(t))
            img.alpha_composite(mt)
            # snowman: rises and camera pushes in
            sc = 0.74 + 0.10 * u
            rise = int(260 * (1 - clamp01((t - 2.4) / 3.0)))
            shake = 0
            if 5.6 <= t <= 6.5:
                shake = int(18 * math.sin(t * 90) * (6.5 - t))
            glow = clamp01((t - 5.6) / 0.25)
            layer = sm.copy()
            layer.alpha_composite(eyes_layer(glow))
            lw, lh = int(1500 * sc), int(2300 * sc)
            layer = layer.resize((lw, lh), Image.BILINEAR)
            x = (W - lw) // 2 + shake
            y = H - lh + 430 + rise
            img.alpha_composite(layer, (x, y))
            # tiny player + snowball for scale
            d = ImageDraw.Draw(img)
            px, py = 250, 1760
            d.rectangle([px - 14, py - 70, px + 14, py - 30], fill=(255, 90, 60))
            d.rectangle([px - 12, py - 30, px + 12, py], fill=(40, 70, 160))
            d.rectangle([px - 12, py - 98, px + 12, py - 72], fill=(255, 215, 170))
            d.ellipse([px + 20, py - 36, px + 56, py], fill=SNOW, outline=NAVY, width=3)
            snow.draw(img, t, 230, wind=60 + 140 * glow)
            # vignette darken before glow
            if t < 6.6:
                a = clamp01((t - 2.4) / 0.5)
                txt = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                outlined_text(txt, (W / 2, 300), "Something big", 104, path=FONT_TITLE)
                outlined_text(txt, (W / 2, 430), "is rolling in…", 104, path=FONT_TITLE)
                fade = a * clamp01((6.6 - t) / 0.3)
                txt.putalpha(txt.getchannel("A").point(lambda v: int(v * fade)))
                img.alpha_composite(txt)
            if t >= 6.6:
                k = ease_out_back((t - 6.6) / 0.45)
                txt = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                outlined_text(txt, (W / 2, 330), "SNOWBALL", max(10, int(190 * k)))
                outlined_text(txt, (W / 2, 520), "SMASH!", max(10, int(230 * k)), fill=ORANGE)
                if t >= 7.4:
                    k2 = ease_out_back((t - 7.4) / 0.4)
                    d = ImageDraw.Draw(txt)
                    pw, ph = int(620 * k2), int(130 * k2)
                    d.rounded_rectangle([W / 2 - pw / 2, 700 - ph / 2, W / 2 + pw / 2, 700 + ph / 2], 60, fill=(*NAVY, 235), outline=SNOW, width=6)
                    outlined_text(txt, (W / 2, 704), "DEC 19 • ROBLOX", max(10, int(76 * k2)), path=FONT_BODY, shadow=False, stroke=0)
                img.alpha_composite(txt)
            snow_front.draw(img, t, 180, wind=80 + 200 * glow)
            # white flash on eye glow
            if 5.6 <= t < 5.85:
                fl = Image.new("RGBA", (W, H), (200, 240, 255, int(140 * (5.85 - t) / 0.25)))
                img.alpha_composite(fl)
        img.convert("RGB").save(os.path.join(TMP, f"{i:05d}.png"), compress_level=1)
    audio = sfx_mix([("BigSmash", 0.9, 0.9), ("Whoosh", 2.3, 0.7), ("BigSmash", 5.55, 1.0), ("Blizzard", 5.7, 0.6), ("Fanfare", 6.6, 0.8), ("Pop", 7.4, 0.8)], DUR, bed="WindLoop", bed_vol=0.45)
    encode(TMP, FPS, OUT, audio)
    print(OUT)

if __name__ == "__main__":
    main()
