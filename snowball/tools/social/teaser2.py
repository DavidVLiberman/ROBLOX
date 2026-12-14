"""Teaser 2 (Wed Dec 16): 'Day 1 snowball' -> MASSIVE. Ball grows and smashes fence, trees, cabin. 12 s, 1080x1920."""
import math, os, random, shutil, sys
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(__file__))
from common import *
from brand import snowball, kid

W, H, FPS, DUR = 1080, 1920, 30, 12.0
OUT = os.path.join(ROOT, "social", "out", "2026-12-16_teaser2_tiny_to_massive.mp4")
TMP = os.path.join(os.environ.get("SOCIAL_TMP", "/tmp"), "teaser2_frames")
GROUND = 1500

# obstacles: (world_x, kind, smash_time)
OBST = [(1300, "fence", None), (2300, "tree", None), (2750, "tree", None), (3600, "cabin", None)]

def radius(t):
    # pebble -> massive, with punches on smashes
    base = 18 * math.exp(0.55 * max(0, t - 0.8))
    return min(base, 700)

def cam_x(t):
    return 140 + 420 * t

def draw_obst(d, x, kind, broken, k):
    if broken:
        return
    if kind == "fence":
        for i in range(4):
            d.rectangle([x + i * 50, GROUND - 120, x + i * 50 + 22, GROUND], fill=(170, 110, 60), outline=NAVY, width=5)
        d.rectangle([x - 10, GROUND - 95, x + 180, GROUND - 75], fill=(150, 95, 50), outline=NAVY, width=5)
    elif kind == "tree":
        d.rectangle([x + 70, GROUND - 120, x + 110, GROUND], fill=(110, 70, 40), outline=NAVY, width=5)
        for j in range(3):
            w = 170 - j * 40
            y = GROUND - 110 - j * 110
            d.polygon([(x + 90 - w, y), (x + 90, y - 170), (x + 90 + w, y)], fill=(40, 130, 80), outline=NAVY, width=6)
    else:
        d.rectangle([x, GROUND - 330, x + 460, GROUND], fill=(160, 95, 55), outline=NAVY, width=8)
        d.polygon([(x - 40, GROUND - 330), (x + 230, GROUND - 520), (x + 500, GROUND - 330)], fill=(200, 60, 60), outline=NAVY, width=8)
        d.polygon([(x - 40, GROUND - 330), (x + 230, GROUND - 520), (x + 500, GROUND - 330), (x + 470, GROUND - 350), (x + 230, GROUND - 490), (x - 10, GROUND - 350)], fill=(250, 252, 255))
        d.rectangle([x + 60, GROUND - 230, x + 160, GROUND - 140], fill=(255, 220, 120), outline=NAVY, width=6)
        d.rectangle([x + 300, GROUND - 200, x + 390, GROUND], fill=(110, 60, 35), outline=NAVY, width=6)

def main():
    shutil.rmtree(TMP, ignore_errors=True); os.makedirs(TMP)
    sky = vgradient(W, H, (110, 195, 255), (215, 238, 255)).convert("RGBA")
    snow = Snow(W, H, 120, seed=4)
    rng = random.Random(7)
    parts = []  # (x, y, vx, vy, size, color, born)
    n = int(DUR * FPS)
    smashed = set()
    events = []
    for i in range(n):
        t = i / FPS
        img = sky.copy()
        d = ImageDraw.Draw(img)
        cx = cam_x(t)
        # zoom out as ball grows
        r = radius(t)
        zoom = max(0.34, min(1.0, 260 / max(260, r * 1.05)))
        # far hills (parallax)
        for k in range(-1, 6):
            hx = k * 500 - (cx * 0.2) % 500
            d.ellipse([hx - 200, GROUND - 330, hx + 500, GROUND + 260], fill=(230, 242, 255), outline=(170, 205, 235), width=4)
        world = Image.new("RGBA", (int(W / zoom) + 2, int(H / zoom) + 2), (0, 0, 0, 0))
        wd = ImageDraw.Draw(world)
        oy = int(H / zoom) - H  # keep ground anchored at bottom
        ox = cx - 300 / zoom
        for oi, (wx, kind, st) in enumerate(OBST):
            if st is None and cx + r * 0.9 >= wx:
                OBST[oi] = (wx, kind, t); st = t
            if st is not None and t >= st and (wx, kind) not in smashed:
                smashed.add((wx, kind))
                events.append(("Smash" if kind != "cabin" else "BigSmash", st, 0.9 if kind != "cabin" else 1.0))
                for _ in range(60 if kind == "cabin" else 14):
                    parts.append([wx + rng.uniform(0, 120) - ox, GROUND - rng.uniform(40, 300), rng.uniform(6, 20) * 60, -rng.uniform(8, 22) * 60, rng.uniform(14, 40) * (2.2 if kind == 'cabin' else 1), rng.choice([(170, 110, 60), SNOW, (200, 60, 60), (40, 130, 80)]), t])
            draw_obst(wd, wx - ox, kind, (wx, kind) in smashed, 0)
        # ground
        wd.rectangle([0, GROUND + oy if False else GROUND, world.size[0], world.size[1]], fill=(248, 252, 255))
        # ball rolls at a fixed screen x
        bx = 300 / zoom
        by = GROUND - r
        snowball(wd, bx, by, int(r))
        # rolling stripe
        ang = t * 6
        wd.arc([bx - r * 0.8, by - r * 0.8, bx + r * 0.8, by + r * 0.8], math.degrees(ang) % 360, math.degrees(ang) % 360 + 40, fill=(190, 215, 240), width=max(3, int(r / 10)))
        kid(wd, bx - r - 40, GROUND, max(0.8, 1.6))
        # particles
        alive = []
        for p in parts:
            dt = t - p[6]
            if dt > 1.8:
                continue
            x = p[0] + p[2] * dt; y = p[1] + p[3] * dt + 0.5 * 1500 * dt * dt
            s = p[4]
            wd.rectangle([x - s, y - s, x + s, y + s], fill=p[5], outline=NAVY, width=3)
            alive.append(p)
        parts[:] = alive
        # world was drawn with ground at GROUND; shift so ground sits at H-420 after zoom
        world_s = world.resize((W + 2, H + 2), Image.BILINEAR) if zoom < 1 else world.crop((0, 0, W, H))
        shift_y = int((H - 420) - GROUND * zoom) if zoom < 1 else (H - 420) - GROUND
        img.alpha_composite(world_s.crop((0, 0, W, H)), (0, 0)) if False else None
        canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        canvas.alpha_composite(world_s.crop((0, max(0, -shift_y), W, min(world_s.size[1], H - shift_y))), (0, max(0, shift_y)))
        img.alpha_composite(canvas)
        snow.draw(img, t, 200)
        # shake on smashes
        for wx, kind, st in OBST:
            if st is not None and 0 <= t - st < 0.3:
                amp = (24 if kind == "cabin" else 10) * (1 - (t - st) / 0.3)
                img = img.transform(img.size, Image.AFFINE, (1, 0, amp * math.sin(t * 80), 0, 1, amp * math.cos(t * 70)), resample=Image.BILINEAR)
        # text
        if t < 2.6:
            outlined_text(img, (W / 2, 330), "Day 1 snowball 🥲".replace(" 🥲", ""), 120)
            outlined_text(img, (W / 2, 470), "(it's tiny)", 70, path=FONT_BODY, stroke=7)
        elif t < 8.6:
            nxt = [k for (wx, k, st) in OBST if st is None or t - st < 0.6]
            label = {"fence": "FENCE?", "tree": "TREES?", "cabin": "A HOUSE?!"}[nxt[0]] if nxt else "A HOUSE?!" 
            outlined_text(img, (W / 2, 330), label, 150, fill=ORANGE)
        else:
            k = ease_out_back((t - 8.6) / 0.45)
            outlined_text(img, (W / 2, 300), "SNOWBALL", max(10, int(170 * k)))
            outlined_text(img, (W / 2, 470), "SMASH!", max(10, int(210 * k)), fill=ORANGE)
            if t > 9.3:
                outlined_text(img, (W / 2, 640), "How big can YOURS get?", 72, path=FONT_BODY, stroke=8)
            if t > 10.0:
                outlined_text(img, (W / 2, 760), "DEC 19 • ROBLOX", 78, path=FONT_BODY, fill=ICE, stroke=8)
        img.convert("RGB").save(os.path.join(TMP, f"{i:05d}.png"), compress_level=1)
    events += [("Pop", 0.3, 0.6), ("Upgrade", 2.6, 0.6), ("Fanfare", 8.6, 0.8), ("Sell", 10.0, 0.7)]
    audio = sfx_mix(events, DUR, bed="RollLoop", bed_vol=0.55)
    encode(TMP, FPS, OUT, audio)
    print(OUT)

if __name__ == "__main__":
    main()
