"""Static brand images: profile pic, X header, zone map (X post + 9:16 photo), countdown cards."""
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(__file__))
from common import *

OUT = os.path.join(ROOT, "social", "out")

def snowball(d, cx, cy, r, shade=True):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(232, 244, 255), outline=NAVY, width=max(4, r // 14))
    if shade:
        d.ellipse([cx - r * 0.55, cy - r * 0.7, cx - r * 0.05, cy - r * 0.3], fill=(255, 255, 255))
        d.arc([cx - r * 0.85, cy - r * 0.85, cx + r * 0.85, cy + r * 0.85], 20, 120, fill=(170, 205, 235), width=max(3, r // 9))

def kid(d, x, y, s=1.0, shirt=(255, 90, 60)):
    u = 10 * s
    d.rectangle([x - 1.6 * u, y - 7 * u, x + 1.6 * u, y - 3 * u], fill=shirt, outline=NAVY, width=max(2, int(u / 3)))
    d.rectangle([x - 1.4 * u, y - 3 * u, x + 1.4 * u, y], fill=(40, 70, 160), outline=NAVY, width=max(2, int(u / 3)))
    d.rectangle([x - 1.3 * u, y - 9.8 * u, x + 1.3 * u, y - 7 * u], fill=(255, 215, 170), outline=NAVY, width=max(2, int(u / 3)))
    d.rectangle([x - 1.4 * u, y - 10.6 * u, x + 1.4 * u, y - 9.4 * u], fill=(220, 40, 50))

def debris(d, cx, cy, r, n=14, seed=2):
    import random
    rr = random.Random(seed)
    for _ in range(n):
        a = rr.uniform(math.pi * 0.9, math.pi * 2.1)
        dist = r * rr.uniform(1.0, 1.6)
        x, y = cx + math.cos(a) * dist, cy + math.sin(a) * dist
        s = r * rr.uniform(0.06, 0.14)
        col = rr.choice([SNOW, SNOW, (150, 95, 55)])
        d.rectangle([x - s, y - s, x + s, y + s], fill=col, outline=NAVY, width=3)

def profile():
    S = 1024
    img = vgradient(S, S, (90, 190, 255), (30, 110, 210)).convert("RGBA")
    d = ImageDraw.Draw(img)
    for i in range(12):  # burst rays
        a0 = i * 30
        d.pieslice([-300, -300, S + 300, S + 300], a0, a0 + 13, fill=(255, 255, 255, 40))
    d.rectangle([0, 820, S, S], fill=(240, 248, 255))
    # fence being smashed
    for i, x in enumerate((90, 190, 830, 930)):
        d.rectangle([x, 700 - (i % 2) * 30, x + 50, 860], fill=(170, 110, 60), outline=NAVY, width=6)
    debris(d, 540, 560, 360, 18)
    snowball(d, 540, 560, 330)
    kid(d, 200, 860, 1.5)
    img = img.convert("RGB")
    img.save(os.path.join(OUT, "profile_1024.png"))
    # circle preview for sanity
    return img

def x_header():
    w, h = 1500, 500
    img = vgradient(w, h, (120, 200, 255), (200, 235, 255)).convert("RGBA")
    d = ImageDraw.Draw(img)
    d.polygon([(0, 380), (200, 220), (360, 330), (560, 150), (760, 320), (960, 180), (1160, 330), (1320, 230), (1500, 340), (1500, h), (0, h)], fill=(230, 242, 255), outline=(150, 190, 230))
    for x in range(40, 1500, 120):
        d.polygon([(x, 430), (x + 30, 360), (x + 60, 430)], fill=(40, 120, 80))
    d.rectangle([0, 430, w, h], fill=(248, 252, 255))
    snowball(d, 1250, 330, 150)
    kid(d, 1060, 470, 1.0)
    outlined_text(img, (560, 190), "SNOWBALL SMASH", 110)
    outlined_text(img, (560, 320), "Roll it. Grow it. SMASH it.", 56, path=FONT_BODY, fill=ORANGE, stroke=6)
    img.convert("RGB").save(os.path.join(OUT, "x_header_1500x500.png"))

ZONES = [("SNOWY MEADOW", (150, 225, 140), "FREE"), ("PINE FOREST", (60, 150, 90), "500"), ("FROZEN LAKE", (120, 200, 240), "8K"), ("GLACIER PEAKS", (90, 160, 230), "120K"), ("BLIZZARD SUMMIT", (110, 90, 180), "2.5M")]
MULTS = ["x1", "x5", "x25", "x120", "x600"]

def zone_map(w, h, name):
    img = vgradient(w, h, (20, 40, 80), (60, 120, 190)).convert("RGBA")
    d = ImageDraw.Draw(img)
    vertical = h > w
    top = 360 if vertical else 150
    outlined_text(img, (w / 2, top - (190 if vertical else 90)), "5 ZONES.", 150 if vertical else 92)
    outlined_text(img, (w / 2, top - (50 if vertical else 20)), "Unlock them all. Snow is worth MORE in each!", 54 if vertical else 38, path=FONT_BODY, fill=ICE, stroke=5)
    n = len(ZONES)
    for i, (zn, col, cost) in enumerate(ZONES):
        if vertical:
            x0, y0 = 90, top + 60 + i * 270
            x1, y1 = w - 90, y0 + 230
        else:
            cw = (w - 120) / n
            x0, y0 = 60 + i * cw + 8, top + 40
            x1, y1 = x0 + cw - 16, h - 60
        d.rounded_rectangle([x0, y0, x1, y1], 36, fill=col, outline=NAVY, width=8)
        r = int((22 + i * 16) * (1.15 if vertical else 1.0))
        bx = x1 - r - 30 if vertical else (x0 + x1) / 2
        by = (y0 + y1) / 2 if vertical else y1 - r - 40
        snowball(d, bx, by, r)
        tx = x0 + 40 if vertical else (x0 + x1) / 2
        anchor = "lm" if vertical else "mm"
        outlined_text(img, (tx, (y0 + y1) / 2 - (25 if vertical else 0) if vertical else y0 + 70), f"{i+1}. {zn}" if vertical else zn, 62 if vertical else 27, anchor=anchor)
        outlined_text(img, (tx, (y0 + y1) / 2 + 50 if vertical else y0 + 130), ("🪙 " if False else "") + (("Unlock: " + cost + " coins") if cost != "FREE" else "Start here") + ("   •   snow " + MULTS[i] if vertical else ""), 44 if vertical else 28, path=FONT_BODY, fill=GOLD if cost != "FREE" else SNOW, anchor=anchor, stroke=5)
        if i >= 3:
            outlined_text(img, (x1 - (40 if vertical else 0) - (0 if vertical else (x1 - x0) / 2) if not vertical else x0 + 40, y1 - 40 if vertical else y0 + 180), "⚔ PvP", 1, anchor=anchor) if False else None
            pill_y = y0 + 185 if not vertical else y0 + 30
            px = (x0 + x1) / 2 if not vertical else x1 - 2 * r - 140
            d.rounded_rectangle([px - 70, pill_y - 24, px + 70, pill_y + 24], 24, fill=(220, 50, 60), outline=NAVY, width=4)
            outlined_text(img, (px, pill_y + 2), "PvP ZONE", 30, path=FONT_BODY, shadow=False, stroke=3)
    outlined_text(img, (w / 2, h - (110 if vertical else 30)), "DEC 19 • ROBLOX", 70 if vertical else 1, path=FONT_BODY, fill=ORANGE, stroke=6) if vertical else None
    img.convert("RGB").save(os.path.join(OUT, name))

def card(text1, text2, name, w=1080, h=1920):
    img = vgradient(w, h, (90, 190, 255), (20, 90, 190)).convert("RGBA")
    snow = Snow(w, h, 160, seed=5)
    snow.draw(img, 1.0, 220)
    d = ImageDraw.Draw(img)
    snowball(d, w / 2, h * 0.62, 300)
    kid(d, w / 2 - 420, h * 0.62 + 300, 2.0)
    outlined_text(img, (w / 2, h * 0.2), text1, 165, fill=ORANGE)
    outlined_text(img, (w / 2, h * 0.32), text2, 80, path=FONT_BODY, stroke=8)
    outlined_text(img, (w / 2, h * 0.88), "SNOWBALL SMASH • ROBLOX", 64, path=FONT_BODY, stroke=7)
    img.convert("RGB").save(os.path.join(OUT, name))

if __name__ == "__main__":
    profile(); x_header()
    zone_map(1600, 900, "2026-12-17_zones_x_1600x900.png")
    zone_map(1080, 1920, "2026-12-17_zones_vertical.png")
    card("TOMORROW", "Launch codes drop in Discord", "2026-12-18_tomorrow_card.png")
    print("ok")
