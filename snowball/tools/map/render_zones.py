"""Angled Blender (Cycles) previews of map zones from tools/map/export_parts.luau output.

    lune run tools/map/export_parts.luau -300 5000 /tmp/map.json
    <blender-python> tools/map/render_zones.py /tmp/map.json assets/preview/zones 1 6 12 20
    (add --quick for small, fast check renders)

Parts are rebuilt as boxes, wedges, balls and cylinders in their Roblox colours; the reviewed
meshes are stood in for by simple shapes (pine = cone, rock = squashed ball ...). Roblox is
Y-up, Blender Z-up: (x, y, z) -> (x, -z, y).
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

args = [a for a in sys.argv[1:] if not a.startswith("--")]
QUICK = "--quick" in sys.argv
data = json.load(open(args[0]))
OUT = args[1]
ZONES = [int(z) for z in args[2:]] or [1]
PARTS, ZINFO, LEN = data["parts"], data["zones"], data["length"]
os.makedirs(OUT, exist_ok=True)

C = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox -> Blender


def lin(c):
    return [((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c]


_mesh, _mats = {}, {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mesh.clear()  # the factory reset frees the cached meshes and materials
    _mats.clear()


def mesh(kind):
    if kind in _mesh:
        return _mesh[kind]
    if kind == "Block":
        bpy.ops.mesh.primitive_cube_add(size=1)
    elif kind == "Ball":
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, segments=20, ring_count=12)
        bpy.ops.object.shade_smooth()
    elif kind == "Cylinder":
        bpy.ops.mesh.primitive_cylinder_add(radius=0.5, depth=1, vertices=20, rotation=(0, math.pi / 2, 0))
        bpy.ops.object.transform_apply(rotation=True)
    elif kind == "Cone":
        bpy.ops.mesh.primitive_cone_add(radius1=0.5, depth=1, vertices=10, rotation=(-math.pi / 2, 0, 0))
        bpy.ops.object.transform_apply(rotation=True)
    elif kind == "Wedge":
        me = bpy.data.meshes.new("wedge")
        v = [(-0.5, -0.5, -0.5), (0.5, -0.5, -0.5), (0.5, -0.5, 0.5), (-0.5, -0.5, 0.5), (-0.5, 0.5, 0.5), (0.5, 0.5, 0.5)]
        f = [(0, 1, 2, 3), (3, 2, 5, 4), (0, 3, 4), (1, 5, 2), (0, 4, 5, 1)]
        me.from_pydata(v, [], f)
        me.update()
        o = bpy.data.objects.new("wedge", me)
        bpy.context.scene.collection.objects.link(o)
        bpy.context.view_layer.objects.active = o
    o = bpy.context.active_object
    o.name = "proto_" + kind
    o.data.materials.append(None)
    o.hide_render = True
    o.hide_viewport = True
    _mesh[kind] = o.data
    return o.data


def material(color, mat, t):
    key = (tuple(round(c, 2) for c in color), mat, round(t, 1))
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new("m%d" % len(_mats))
    m.use_nodes = True
    nt = m.node_tree
    nodes = nt.nodes
    bsdf = nodes["Principled BSDF"]
    col = lin(color) + [1]
    bsdf.inputs["Base Color"].default_value = col
    rough = {"Ice": 0.15, "Glass": 0.05, "Glacier": 0.25, "Metal": 0.35, "Foil": 0.2, "Marble": 0.3, "SmoothPlastic": 0.45}.get(mat, 0.75)
    bsdf.inputs["Roughness"].default_value = rough
    if mat in ("Metal", "Foil"):
        bsdf.inputs["Metallic"].default_value = 0.8
    if mat == "Neon":
        bsdf.inputs["Emission Color"].default_value = col
        bsdf.inputs["Emission Strength"].default_value = 1.6
    if mat == "Glass":
        bsdf.inputs["Transmission Weight"].default_value = 0.6
    alpha = 1 - t
    if mat == "Glass":
        alpha = min(alpha, 0.75)
    if alpha < 0.999:
        bsdf.inputs["Alpha"].default_value = max(alpha, 0.08)
    _mats[key] = m
    return m


def roblox_matrix(cf, size):
    x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf
    m = Matrix(((r00, r01, r02, x), (r10, r11, r12, y), (r20, r21, r22, z), (0, 0, 0, 1)))
    return C @ m @ Matrix.Diagonal(Vector((size[0], size[1], size[2], 1)))


def add(p, coll):
    shape, size = p["shape"], list(p["size"])
    color, mat = p["color"], p["mat"]
    kind = shape
    if shape.startswith("Mesh:"):
        what = shape[5:]
        if what == "pine":
            kind, color = "Cone", [0.22, 0.45, 0.33]
            # Trunk-less cone with a white tip is close enough for a preview.
        elif what == "rock":
            kind = "Ball"
            size = [size[0], size[1] * 1.2, size[2]]
        else:
            kind = "Block"
    if kind == "Ball" and not shape.startswith("Mesh:"):
        d = size[0]
        size = [d, d, d]
    if kind == "Cylinder":
        d = min(size[1], size[2])
        size = [size[0], d, d]
    if kind not in ("Block", "Ball", "Cylinder", "Cone", "Wedge"):
        kind = "Block"
    o = bpy.data.objects.new(p["name"], mesh(kind))
    o.matrix_world = roblox_matrix(p["cf"], size)
    coll.objects.link(o)
    o.material_slots[0].link = "OBJECT"
    o.material_slots[0].material = material(color, mat, p["t"])
    if p.get("light") and not QUICK:
        ld = bpy.data.lights.new("pl", "POINT")
        ld.energy = 30000
        ld.color = lin(color)
        ld.shadow_soft_size = 2
        lo = bpy.data.objects.new("pl", ld)
        x, y, z = p["cf"][:3]
        lo.location = (x, -z, y)
        coll.objects.link(lo)


CAMERAS = {
    1: (85, 75, 8, -25, 4, 120),  # from the right so the big tree by the spawn is in view
    6: (50, 66, 60, 0, 10, 190),  # under the cavern arches
}


def render_zone(i):
    reset()
    scene = bpy.context.scene
    coll = scene.collection
    z0 = (i - 1) * LEN
    zmin, zmax = z0 - 250, z0 + LEN + 300
    for p in PARTS:
        z = p["cf"][2]
        big = max(p["size"]) > 600
        if p["t"] >= 0.99:
            continue
        if big or zmin <= z <= zmax:
            add(p, coll)
    info = ZINFO[i - 1]
    sky = lin(info["sky"])
    hour = info["hour"]
    night = hour >= 19.5 or hour < 5
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = sky + [1]
    bg.inputs["Strength"].default_value = 0.35 if night else 1.0
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 0.6 if night else 3.2
    sun.color = (0.7, 0.75, 1.0) if night else (1.0, 0.95, 0.88)
    so = bpy.data.objects.new("sun", sun)
    elev = 25 if night else max(18, 70 - abs(hour - 13) * 9)
    so.rotation_euler = (math.radians(90 - elev), 0, math.radians(35))
    coll.objects.link(so)
    cam = bpy.data.cameras.new("cam")
    cam.lens = 24
    cam.clip_end = 6000
    co = bpy.data.objects.new("cam", cam)
    # Roblox (x, y, z-from-zone-start) of the eye and the target; a few zones need their own view.
    ex, ey, ez, tx, ty, tz = CAMERAS.get(i, (55, 100, 12, 0, 6, 150))
    eye = Vector((ex, -(z0 + ez), ey))
    target = Vector((tx, -(z0 + tz), ty))
    co.location = eye
    co.rotation_euler = (target - eye).to_track_quat("-Z", "Y").to_euler()
    coll.objects.link(co)
    scene.camera = co
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 8 if QUICK else 48
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.view_settings.view_transform = "AgX" if "AgX" in [v.name for v in bpy.types.ColorManagedViewSettings.bl_rna.properties["view_transform"].enum_items] else "Standard"
    w, h = (640, 360) if QUICK else (1600, 900)
    scene.render.resolution_x, scene.render.resolution_y = w, h
    scene.render.resolution_percentage = 100
    name = "zone%02d_%s.png" % (i, info["name"].lower().replace(" ", "-"))
    scene.render.filepath = os.path.join(OUT, name)
    bpy.ops.render.render(write_still=True)
    print("rendered", scene.render.filepath)


for i in ZONES:
    render_zone(i)
