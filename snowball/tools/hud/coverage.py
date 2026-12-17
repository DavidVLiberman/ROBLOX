#!/usr/bin/env python3
"""HUD coverage simulator: renders and reports how much of each device screen the HUD covers.

The geometry comes from tools/hud/sim.luau, which runs the same HudLayout.plan() that
src/client/UI.luau's rescale() applies, so this script never drifts from the game.

    python3 tools/hud/coverage.py            # report + PNGs in tools/hud/out/
    python3 tools/hud/coverage.py --check    # also exit 1 if a phone/tablet breaks a rule
    python3 tools/hud/coverage.py --plan other.luau --tag before   # compare another plan

Run from the game folder (snowball/). Needs Python 3 + Pillow and Lune ($LUNE or `lune`).
"""
import argparse
import json
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.dirname(os.path.dirname(HERE))

GROUP_COLORS = {
    "stats": (245, 180, 30),
    "spirit": (70, 140, 230),
    "event": (150, 95, 235),
    "rail": (240, 120, 60),
    "menu": (60, 190, 110),
    "bottom": (90, 200, 255),
    "join": (130, 110, 240),
    "toast": (200, 200, 200),
    "fight top": (70, 140, 230),
    "shield": (120, 210, 255),
    "throw": (90, 180, 255),
    "leave": (240, 85, 85),
    "hint": (255, 245, 180),
}


def run_sim(plan):
    lune = os.environ.get("LUNE", "lune")
    cmd = [lune, "run", "tools/hud/dump.luau"] + ([os.path.abspath(plan)] if plan else [])
    out = subprocess.run(cmd, cwd=GAME, check=True, capture_output=True, text=True).stdout
    return json.loads(out)


def font(size):
    for path in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/TTF/DejaVuSans-Bold.ttf"):
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def render(res, k):
    """One screen at k pixels per point."""
    w, h = res["w"], res["h"]
    img = Image.new("RGB", (int(w * k), int(h * k)), (150, 200, 150))
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(int(h * k)):  # sky to snow
        t = y / (h * k)
        d.line([(0, y), (w * k, y)], fill=(int(150 + 90 * t), int(195 + 50 * t), int(235 + 15 * t)))
    R = lambda r: [r["x0"] * k, r["y0"] * k, r["x1"] * k, r["y1"] * k]
    a = res["area"]
    d.rectangle([0, 0, w * k, a["y0"] * k], fill=(20, 20, 30, 150))
    d.text((6, 4), "Roblox top bar", fill=(255, 255, 255), font=font(max(10, int(11 * k))))
    if a["x0"] > 0:
        d.rectangle([0, 0, a["x0"] * k, h * k], fill=(20, 20, 30, 90))
        d.rectangle([a["x1"] * k, 0, w * k, h * k], fill=(20, 20, 30, 90))
    if a["y1"] < h:
        d.rectangle([0, a["y1"] * k, w * k, h * k], fill=(20, 20, 30, 90))
    if res.get("zones"):
        for name, z in res["zones"].items():
            d.rectangle(R(z), fill=(255, 40, 40, 55), outline=(200, 0, 0, 200), width=2)
            d.text((z["x0"] * k + 4, z["y1"] * k - 16), name, fill=(140, 0, 0), font=font(max(10, int(11 * k))))
    small = font(max(8, int(9 * k)))
    for it in res["items"]:
        col = GROUP_COLORS.get(it["group"], (255, 255, 255))
        r = R(it["rect"])
        if it["kind"] == "text":
            continue
        if it["kind"] == "hit":  # invisible tap area around a small icon
            d.rectangle(r, outline=(255, 255, 255, 170) if it["core"] else col + (120,), width=1)
            continue
        if not it["core"]:
            d.rectangle(r, outline=col + (255,), width=2)
            continue
        if it["kind"] == "ink":
            d.rectangle(r, fill=(255, 255, 255, 150), outline=(30, 30, 60, 200))
        else:
            d.rectangle(r, fill=col + (215,), outline=(14, 30, 64, 255), width=2 if it["kind"] == "button" else 1)
        if it["kind"] == "button" and r[2] - r[0] > 28 * k:
            d.text((r[0] + 3, r[1] + 2), it["name"][:9], fill=(10, 10, 30), font=small)
    return img


def caption(res):
    pts = lambda v: "-" if v is None else f"{v:.0f}pt"
    t = f"{res['name']} {res['w']}x{res['h']}  {res['mode']}  ({res['kind']}, uiScale {res['scale']:.2f})\n"
    t += f"coverage {res['coverage']:.1f}%   min target {pts(res.get('minTarget'))}   min text {res.get('minText', 0):.1f}pt ({res.get('minTextName', '')})\n"
    t += f"icon captions {res.get('minCaption') or 0:.1f}pt   coin '+' {pts(res.get('plusTarget'))}\n"
    probs = res["problems"]
    t += ("problems: " + "; ".join(probs[:3]) + (f" (+{len(probs) - 3} more)" if len(probs) > 3 else "")) if probs else "no overlaps / off-screen"
    return t


def framed(res, width):
    k = width / res["w"]
    shot = render(res, k)
    pad = 90
    out = Image.new("RGB", (shot.width, shot.height + pad), (25, 28, 40))
    out.paste(shot, (0, 0))
    ImageDraw.Draw(out).multiline_text((8, shot.height + 6), caption(res), fill=(240, 240, 240), font=font(13), spacing=4)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true", help="exit 1 if any phone/tablet breaks a HudLayout.TARGETS rule")
    ap.add_argument("--plan", help="Luau module with plan(vpX, vpY, touch, areaW, areaH) to measure instead")
    ap.add_argument("--tag", default="", help="suffix for the PNG names")
    ap.add_argument("--out", default=os.path.join(HERE, "out"))
    ap.add_argument("--no-png", action="store_true")
    args = ap.parse_args()
    data = run_sim(args.plan)
    results = data["results"]
    os.makedirs(args.out, exist_ok=True)
    tag = f"-{args.tag}" if args.tag else ""

    print(f"{'device':<16}{'mode':<9}{'cover%':>7}{'target':>8}{'+':>5}{'text':>7}  problems")
    for r in results:
        tgt = r.get("minTarget")
        print(f"{r['name']:<16}{r['mode']:<9}{r['coverage']:>7.1f}{(tgt or 0):>8.0f}{(r.get('plusTarget') or 0):>5.0f}{r.get('minText', 0):>7.1f}  "
              + ("; ".join(r["problems"]) or "-"))

    if not args.no_png:
        by_dev = {}
        for r in results:
            by_dev.setdefault(r["device"], []).append(r)
        rows = []
        for dev, rs in by_dev.items():
            panes = [framed(r, 900) for r in rs]
            img = Image.new("RGB", (sum(p.width for p in panes) + 10 * (len(panes) - 1), max(p.height for p in panes)), (10, 10, 16))
            x = 0
            for p in panes:
                img.paste(p, (x, 0))
                x += p.width + 10
            img.save(os.path.join(args.out, f"{dev}{tag}.png"))
            rows.append([framed(r, 560) for r in rs])
        cw = max(sum(p.width for p in row) + 10 for row in rows)
        sheet = Image.new("RGB", (cw, sum(max(p.height for p in row) + 10 for row in rows)), (10, 10, 16))
        y = 0
        for row in rows:
            x = 0
            for p in row:
                sheet.paste(p, (x, y))
                x += p.width + 10
            y += max(p.height for p in row) + 10
        path = os.path.join(args.out, f"contact-sheet{tag}.png")
        sheet.save(path)
        print("wrote", path)

    if args.check:
        fails = [(r["name"], r["mode"], f) for r in results for f in r.get("fails") or []]
        for name, mode, f in fails:
            print(f"FAIL {name} {mode}: {f}")
        if fails:
            sys.exit(1)
        print("HUD layout ok on every phone and tablet")


if __name__ == "__main__":
    main()
