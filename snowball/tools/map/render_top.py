"""Top-down preview of map parts exported by tools/map/export_parts.luau.

    lune run tools/map/export_parts.luau 1200 1440 /tmp/z6.json
    python3 tools/map/render_top.py /tmp/z6.json out.png [zmin zmax]

Parts are drawn as their footprints, lowest top first, tinted darker the lower they are.
Prop models get a thin outline (red for living mini-bosses), sell pads a gold ring.
"""
import json
import math
import sys

from PIL import Image, ImageDraw

import os

CEILING = float(os.environ.get("CEILING", "1e9"))


def corners(p):
    x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = p["cf"]
    sx, sy, sz = (s / 2 for s in p["size"])
    out = []
    for a in (-1, 1):
        for b in (-1, 1):
            for c in (-1, 1):
                lx, ly, lz = a * sx, b * sy, c * sz
                out.append((x + r00 * lx + r01 * ly + r02 * lz,
                            y + r10 * lx + r11 * ly + r12 * lz,
                            z + r20 * lx + r21 * ly + r22 * lz))
    return out


def hull(points):
    pts = sorted(set(points))
    if len(pts) <= 2:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def render(parts, out, zmin, zmax, xmin=-140, xmax=140, scale=3.0, bosses=()):
    w, h = int((xmax - xmin) * scale), int((zmax - zmin) * scale)
    img = Image.new("RGB", (w, h), (30, 34, 44))
    d = ImageDraw.Draw(img, "RGBA")

    def px(x, z):
        return ((x - xmin) * scale, (zmax - z) * scale)

    items = []
    for p in parts:
        if p["t"] >= 0.99 or p["name"] == "Horizon":
            continue
        cs = corners(p)
        top = max(c[1] for c in cs)
        if min(c[1] for c in cs) > CEILING:
            continue  # overhead pieces (arches, floating isles) hide the ground plan
        items.append((top, p, cs))
    items.sort(key=lambda i: i[0])
    for top, p, cs in items:
        r, g, b = (int(c * 255) for c in p["color"])
        k = 0.55 + 0.45 * min(1.0, max(0.0, (top + 2) / 50))
        a = int(255 * (1 - p["t"] * 0.8))
        fill = (int(r * k), int(g * k), int(b * k), a)
        outline = (0, 0, 0, 60)
        if p["model"] in bosses and p["prop"]:
            outline = (255, 40, 40, 255)
        elif p["prop"]:
            outline = (20, 20, 20, 140)
        if p["name"] == "SellPad":
            outline = (255, 200, 40, 255)
        x, y, z = p["cf"][:3]
        if p["shape"] == "Ball" or (p["shape"] == "Cylinder" and abs(p["cf"][6]) > 0.7):
            rad = (p["size"][0] if p["shape"] == "Ball" else p["size"][1]) / 2
            cx, cy = px(x, z)
            d.ellipse([cx - rad * scale, cy - rad * scale, cx + rad * scale, cy + rad * scale], fill=fill, outline=outline)
        else:
            poly = hull([(c[0], c[2]) for c in cs])
            if len(poly) >= 3:
                d.polygon([px(a, b) for a, b in poly], fill=fill, outline=outline)
        if p["light"]:
            cx, cy = px(x, z)
            d.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], outline=(255, 255, 160, 255))
    # Zone borders.
    for zb in range(int(math.ceil(zmin / 240)) * 240, int(zmax) + 1, 240):
        y = (zmax - zb) * scale
        d.line([(0, y), (w, y)], fill=(255, 255, 255, 90), width=1)
    img.save(out)


if __name__ == "__main__":
    data = json.load(open(sys.argv[1]))
    data = data["parts"] if isinstance(data, dict) else data
    zmin = float(sys.argv[3]) if len(sys.argv) > 3 else min(p["cf"][2] for p in data)
    zmax = float(sys.argv[4]) if len(sys.argv) > 4 else max(p["cf"][2] for p in data)
    bosses = tuple(sys.argv[5].split(",")) if len(sys.argv) > 5 else ()
    render(data, sys.argv[2], zmin, zmax, bosses=bosses)
