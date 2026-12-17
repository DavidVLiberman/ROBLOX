"""Snowball Smash store art: icon (512x512) and 16:9 thumbnails, rendered in Blender (bpy).

    env/bin/python assets/cover/cover.py <outdir> <font.ttf> [--preview] [--only icon,smash,fight]

Genre conventions of the hit simulators' covers (docs/research-v2-growth.md, docs/social-media-kit.md section 9):
a blocky avatar doing the verb, the core object huge, bright icy-blue sky, thick dark outlines,
chunky 3D title text on thumbnails and none on the icon. Every subject is something in the game.
"""
import bpy, math, os, random, sys
from mathutils import Vector, Euler, Matrix

args = [a for a in sys.argv[1:] if not a.startswith("--")]
OUT, FONT = args[-2], args[-1]
PREVIEW = "--preview" in sys.argv
ONLY = None
for a in sys.argv:
    if a.startswith("--only="):
        ONLY = set(a.split("=", 1)[1].split(","))
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))

# The six Snow Buddies come from the pet builder; keep Flake (Mythic mascot) and Lumi.
saved = sys.argv
sys.argv = ["build.py", os.path.join(OUT, "_pets"), "--no-render"]
try:
    exec(compile(open(os.path.join(HERE, "..", "pets", "build.py")).read(), "build.py", "exec"), {"__name__": "pets"})
except SystemExit:
    pass
sys.argv = saved
scene = bpy.context.scene
PETS = {o.name: o for o in bpy.data.objects if o.type == "EMPTY"}

def lin(c):
    return (c / 255) ** 2.2

def mat(name, rgb, rough=0.5, emit=0.0, sss=0.0, coat=0.0, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*map(lin, rgb), 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Subsurface Weight"].default_value = sss
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*map(lin, rgb), 1)
        b.inputs["Emission Strength"].default_value = emit
    return m

def snow_mat(name, rgb=(240, 248, 255), bump=0.35, scale=6.0):
    m = mat(name, rgb, 0.55, sss=0.35)
    nt = m.node_tree
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = scale
    noise.inputs["Detail"].default_value = 6
    bmp = nt.nodes.new("ShaderNodeBump")
    bmp.inputs["Strength"].default_value = bump
    nt.links.new(noise.outputs["Fac"], bmp.inputs["Height"])
    nt.links.new(bmp.outputs["Normal"], nt.nodes["Principled BSDF"].inputs["Normal"])
    return m

M = {
    "snow": snow_mat("Snow"),
    "ball": snow_mat("Ball", (245, 250, 255), 0.5, 3.0),
    "ground": snow_mat("Ground", (225, 240, 255), 0.2, 2.0),
    "wood": mat("Wood", (170, 105, 55), 0.7),
    "wooddark": mat("WoodDark", (120, 70, 35), 0.75),
    "pine": mat("Pine", (40, 140, 90), 0.7),
    "trunk": mat("Trunk", (110, 70, 40), 0.8),
    "skin": mat("Skin", (255, 205, 60), 0.45),
    "black": mat("Black", (25, 25, 40), 0.3, coat=0.5),
    "mouth": mat("Mouth", (150, 30, 45), 0.5),
    "tongue": mat("Tongue", (255, 110, 120), 0.5),
    "white": mat("WhiteEye", (255, 255, 255), 0.3, emit=0.3),
    "hatred": mat("HatRed", (220, 35, 50), 0.7),
    "hatwhite": mat("HatWhite", (250, 250, 255), 0.8),
    "red": mat("TeamRed", (235, 60, 70), 0.5),
    "blue": mat("TeamBlue", (60, 130, 255), 0.5),
    "jeans": mat("Jeans", (50, 70, 140), 0.6),
    "orange": mat("Orange", (255, 140, 40), 0.5),
    "ice": mat("IceRim", (150, 220, 255), 0.1, emit=0.4, coat=1.0),
    "coin": mat("Coin", (255, 200, 40), 0.25, metal=0.8, emit=0.15),
}

def obj_finish(o, m, smooth=True, parent=None):
    o.data.materials.append(m)
    if smooth:
        bpy.ops.object.shade_smooth()
    if parent:
        o.parent = parent
    return o

def sphere(loc, r, m, scale=(1, 1, 1), subdiv=2, parent=None, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=r, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = scale
    if subdiv:
        mod = o.modifiers.new("Sub", "SUBSURF")
        mod.levels = mod.render_levels = 1
    return obj_finish(o, m, parent=parent)

def rbox(loc, size, m, rot=(0, 0, 0), bevel=0.12, parent=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel:
        b = o.modifiers.new("Bevel", "BEVEL")
        b.width, b.segments = bevel, 3
    return obj_finish(o, m, parent=parent)

def cone(loc, r1, depth, m, r2=0.0, rot=(0, 0, 0), parent=None, verts=24):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    return obj_finish(bpy.context.object, m, parent=parent)

def empty(loc=(0, 0, 0), rot=(0, 0, 0)):
    bpy.ops.object.empty_add(location=loc, rotation=rot)
    return bpy.context.object

# A blocky avatar (5 studs tall, the classic proportions) built around an empty. pose: arm angles.
def avatar(loc, yaw, shirt, pants, arms=((-80, 0), (-80, 0)), legs=((15, 0), (-15, 0)), hat=False, face="grin", lean=0):
    root = empty(loc, (math.radians(lean), 0, math.radians(yaw)))
    rbox((0, 0, 3.0), (2, 1, 2), M[shirt], parent=root)
    head = rbox((0, 0, 4.6), (1.25, 1.15, 1.2), M["skin"], bevel=0.35, parent=root)
    for i, s in enumerate((-1, 1)):
        ax, az = arms[i]
        piv = Vector((s * 1.5, 0, 3.85))
        e = Euler((math.radians(ax), 0, math.radians(az) * s))
        c = piv + e.to_matrix() @ Vector((0, 0, -0.95))
        rbox(tuple(c), (0.95, 0.95, 2), M["skin"], rot=tuple(e), parent=root)
        lx, lz = legs[i]
        piv = Vector((s * 0.5, 0, 2.0))
        e = Euler((math.radians(lx), 0, math.radians(lz) * s))
        c = piv + e.to_matrix() @ Vector((0, 0, -1.0))
        rbox(tuple(c), (0.98, 0.98, 2), M[pants], rot=tuple(e), parent=root)
    # Face on the front (-Y).
    for s in (-1, 1):
        sphere((s * 0.28, -0.58, 4.78), 0.16, M["black"], scale=(0.8, 0.4, 1.3), subdiv=0, parent=root)
        sphere((s * 0.28 + 0.05, -0.64, 4.86), 0.05, M["white"], subdiv=0, parent=root)
    if face == "grin":
        sphere((0, -0.56, 4.33), 0.3, M["mouth"], scale=(1.25, 0.35, 0.75), subdiv=0, parent=root)
        sphere((0, -0.62, 4.24), 0.16, M["tongue"], scale=(1.2, 0.3, 0.6), subdiv=0, parent=root)
    elif face == "shock":
        sphere((0, -0.58, 4.3), 0.17, M["mouth"], scale=(0.8, 0.35, 1.2), subdiv=0, parent=root)
    if hat:
        cone((0, 0.1, 5.55), 0.72, 1.2, M["hatred"], r2=0.12, rot=(math.radians(-18), 0, 0), parent=root)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.7, minor_radius=0.17, location=(0, 0, 5.12))
        obj_finish(bpy.context.object, M["hatwhite"], parent=root)
        sphere((0, 0.42, 6.08), 0.2, M["hatwhite"], subdiv=0, parent=root)
    return root

def pine(loc, h=8, r=2.6, parent=None):
    x, y, z = loc
    cone((x, y, z + 0.8), 0.4, 1.6, M["trunk"], r2=0.35)
    for i in range(3):
        zz = z + 1.6 + i * h * 0.22
        rr = r * (1 - i * 0.27)
        cone((x, y, zz + h * 0.17), rr, h * 0.38, M["pine"])
        cone((x, y, zz + h * 0.25), rr * 0.75, h * 0.2, M["snow"], r2=0.0)

def fence(x0, x1, y, broken_at=None, rng=None):
    n = int((x1 - x0) / 2.4) + 1
    for i in range(n):
        x = x0 + i * 2.4
        if broken_at and abs(x - broken_at[0]) < broken_at[1]:
            continue
        rbox((x, y, 1.2), (0.45, 0.45, 2.4), M["wooddark"], bevel=0.06)
        cone((x, y, 2.55), 0.32, 0.3, M["snow"], r2=0.0, verts=4, rot=(0, 0, math.pi / 4))
    for z in (0.8, 1.8):
        segs = [(x0, x1)]
        if broken_at:
            segs = [(x0, broken_at[0] - broken_at[1]), (broken_at[0] + broken_at[1], x1)]
        for a, b in segs:
            if b > a:
                rbox(((a + b) / 2, y - 0.3, z), (b - a, 0.25, 0.5), M["wood"], bevel=0.05)

def debris(center, n, spread, rng, wood=0):
    for i in range(n):
        d = Vector((rng.uniform(-1, 1) * 1.7, rng.uniform(-1, -0.35), rng.uniform(-0.1, 1))).normalized()
        p = Vector(center) + d * rng.uniform(0.35, 1) * spread
        if i < wood:
            rbox(tuple(p), (rng.uniform(1.2, 2.2), 0.22, 0.45), M["wood"], bevel=0.04,
                 rot=(rng.uniform(0, 6), rng.uniform(0, 6), rng.uniform(0, 6)))
        else:
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=rng.uniform(0.18, 0.6), location=tuple(p))
            o = bpy.context.object
            o.rotation_euler = (rng.uniform(0, 6), rng.uniform(0, 6), 0)
            o.scale = (1, rng.uniform(0.6, 1), rng.uniform(0.6, 1))
            obj_finish(o, M["snow"], smooth=False)

def giant_ball(loc, r, rng):
    b = sphere(loc, r, M["ball"])
    # Packed-snow clumps stuck to the surface, like the in-game ball.
    for i in range(40):
        d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized()
        sphere(tuple(Vector(loc) + d * r * 0.97), rng.uniform(0.25, 0.6) * r / 4, M["snow"], subdiv=0)
    return b

def place_pet(name, loc, yaw, scale):
    root = PETS[name]
    root.location = loc
    root.rotation_euler = (0, 0, math.radians(yaw))
    root.scale = (scale, scale, scale)

def ground():
    bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, 0))
    obj_finish(bpy.context.object, M["ground"], smooth=False)

def sky(top=(40, 120, 235), horizon=(175, 225, 255)):
    w = bpy.data.worlds.new("Sky")
    scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (*map(lin, horizon), 1)
    ramp.color_ramp.elements[1].position = 0.45
    ramp.color_ramp.elements[1].color = (*map(lin, top), 1)
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], nt.nodes["Background"].inputs["Color"])
    nt.nodes["Background"].inputs["Strength"].default_value = 1.0

def sun(rot=(50, 0, -35), energy=4.0):
    bpy.ops.object.light_add(type="SUN", rotation=tuple(math.radians(a) for a in rot))
    l = bpy.context.object
    l.data.energy = energy
    l.data.color = (1, 0.96, 0.9)
    l.data.angle = math.radians(8)

def title(text, cam, size, offset, colors=((255, 245, 120), (255, 140, 30))):
    cu = bpy.data.curves.new("Title", "FONT")
    cu.body = text
    cu.font = bpy.data.fonts.load(FONT)
    cu.align_x, cu.align_y = "CENTER", "CENTER"
    cu.extrude, cu.bevel_depth, cu.bevel_resolution = 0.12, 0.035, 3
    o = bpy.data.objects.new("Title", cu)
    scene.collection.objects.link(o)
    m = mat("TitleMat", colors[0], 0.35, coat=0.6)
    nt = m.node_tree
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*map(lin, colors[1]), 1)
    ramp.color_ramp.elements[1].color = (*map(lin, colors[0]), 1)
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.15, 0.75
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Y"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], nt.nodes["Principled BSDF"].inputs["Base Color"])
    nt.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (*map(lin, colors[0]), 1)
    nt.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.25
    o.data.materials.append(m)
    o.parent = cam
    o.location = offset
    o.scale = (size, size, size)
    back = o.copy()
    back.data = cu.copy()
    back.data.offset = 0.06
    back.data.extrude = 0.05
    back.data.bevel_depth = 0.0
    back.data.materials.clear()
    back.data.materials.append(mat("TitleInk", (15, 25, 70), 0.6))
    scene.collection.objects.link(back)
    back.parent = cam
    back.location = (offset[0], offset[1] - size * 0.025, offset[2] - 0.15)
    return o

def camera(loc, target, lens):
    bpy.ops.object.camera_add(location=loc)
    cam = bpy.context.object
    cam.data.lens = lens
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    return cam

NOLINE = bpy.data.collections.new("NoLine")
bpy.context.scene.collection.children.link(NOLINE)

def smear(start, end, r):
    """A soft white motion streak behind a flying snowball (no outline)."""
    a, b = Vector(start), Vector(end)
    mid, d = (a + b) / 2, (b - a)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=1, location=tuple(mid))
    o = bpy.context.object
    o.scale = (d.length / 2, r, r)
    o.rotation_euler = d.to_track_quat("X", "Z").to_euler()
    m = mat("Smear", (235, 245, 255), 0.5, emit=0.4)
    m.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.45
    o.data.materials.append(m)
    bpy.ops.object.shade_smooth()
    for c in o.users_collection:
        c.objects.unlink(o)
    NOLINE.objects.link(o)

def outlines(px):
    scene.render.use_freestyle = True
    vl = bpy.context.view_layer
    vl.use_freestyle = True
    fs = vl.freestyle_settings
    ls = fs.linesets[0] if fs.linesets else fs.linesets.new("Lines")
    ls.select_by_visibility = True
    ls.select_silhouette, ls.select_border, ls.select_crease = True, True, False
    ls.select_by_collection = True
    ls.collection = NOLINE
    ls.collection_negation = "EXCLUSIVE"
    if ls.linestyle is None:
        ls.linestyle = bpy.data.linestyles.new("Ink")
    style = ls.linestyle
    style.color = (0.03, 0.05, 0.15)
    style.thickness = px
    scene.render.line_thickness_mode = "ABSOLUTE"

def render(name, w, h, samples):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 12 if PREVIEW else samples
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "Medium High Contrast"
    scene.view_settings.exposure = -0.35
    scale = 0.4 if PREVIEW else 1
    scene.render.resolution_x, scene.render.resolution_y = int(w * scale), int(h * scale)
    outlines(max(1.0, (3.2 if w > 1200 else 2.4) * scale * (w / 1920 if w > 1200 else 1)))
    scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)

def clear_scene_keep_pets():
    keep = set()
    for root in PETS.values():
        keep.add(root.name)
        for c in root.children_recursive:
            keep.add(c.name)
    for o in list(bpy.data.objects):
        if o.name not in keep:
            bpy.data.objects.remove(o, do_unlink=True)
    for root in PETS.values():
        root.location = (0, -500, -500)  # parked out of view until placed

# ---------------------------------------------------------------------------------------------
def shot_icon(santa):
    clear_scene_keep_pets()
    rng = random.Random(7)
    sky()
    sun((38, 0, -55), 3.2)
    ground()
    giant_ball((2.6, 2.5, 5.6), 5.6, rng)
    fence(-14, 18, -3.2, broken_at=(2.6, 4.2))
    debris((2.6, -4.0, 2.6), 30, 6.5, rng, wood=4)
    avatar((-4.6, -1.2, 0), 45, "blue", "jeans", arms=((-92, 6), (-86, -2)), legs=((28, 0), (-32, 0)), hat=santa, lean=-14)
    pine((-12, 12, 0), 11, 3.4)
    pine((14, 16, 0), 13, 3.8)
    pine((-19, 20, 0), 12, 3.5)
    place_pet("Flake", (-7.2, -6.0, 0), 20, 1.35)
    camera((-6.5, -22, 5.6), (-0.4, 0, 5.4), 38)
    render("icon-santa" if santa else "icon", 1024, 1024, 96)

def shot_smash():
    clear_scene_keep_pets()
    rng = random.Random(11)
    sky()
    sun((35, 0, -50), 3.2)
    ground()
    giant_ball((5, 4, 8.5), 8.5, rng)
    fence(-30, 34, -2.5, broken_at=(5, 6))
    debris((5, -4.5, 3.5), 44, 10, rng, wood=12)
    avatar((-12, -5, 0), 25, "red", "jeans", arms=((170, 30), (170, 30)), legs=((10, 0), (-10, 0)), face="shock")
    for x, y, h in [(-22, 18, 14), (-30, 28, 16), (22, 20, 15), (30, 30, 17), (-8, 30, 13), (14, 34, 16)]:
        pine((x, y, 0), h, h * 0.3)
    place_pet("Flake", (-16, -7, 0), -40, 1.3)
    place_pet("Lumi", (-8.5, -8, 0), 20, 1.1)
    cam = camera((-4, -40, 7), (0, 0, 7.5), 40)
    title("SMASH IT!", cam, 4.4, (0, 5.0, -32))
    render("thumb-smash", 1920, 1080, 96)

def shot_fight():
    clear_scene_keep_pets()
    rng = random.Random(5)
    sky((60, 110, 230), (190, 225, 255))
    sun((35, 0, 25), 3.2)
    ground()
    # Snow forts, like the duel arenas.
    for x, y, yaw in [(-12.5, 3, 20), (12.5, 3, -20)]:
        for row in range(2):
            for k in range(4 - row):
                off = (k - (3 - row) / 2) * 1.7
                a = math.radians(yaw)
                px, py = x + math.cos(a) * off, y + math.sin(a) * off
                rbox((px, py, 0.55 + row * 1.0), (1.6, 1.1, 1.0), M["snow"], rot=(0, 0, a + rng.uniform(-0.1, 0.1)), bevel=0.3)
    red = avatar((-8, 0, 0), 62, "red", "jeans", arms=((-75, 5), (150, 10)), legs=((20, 0), (-20, 0)), lean=-6)
    blue = avatar((8, 1, 0), -62, "blue", "jeans", arms=((150, 10), (-75, 5)), legs=((-20, 0), (20, 0)), face="shock", lean=-6)
    # Snowballs mid-flight with puffs.
    for p, back in [((-1.5, -0.4, 6.4), (-6.0, -0.2, 5.6)), ((2.5, 0.2, 5.6), (6.8, 0.6, 5.2))]:
        sphere(p, 0.8, M["ball"], subdiv=1)
        smear(back, p, 0.55)
    # A direct hit on Blue's shoulder: a burst of snow.
    debris((6.6, 0.4, 4.2), 16, 1.8, rng)
    for x, y, h in [(-24, 22, 14), (24, 24, 15), (-14, 30, 13), (16, 32, 16)]:
        pine((x, y, 0), h, h * 0.3)
    place_pet("Flake", (-10.2, -2.5, 0), 25, 1.15)
    place_pet("Lumi", (10.2, -2.0, 0), -25, 1.15)
    cam = camera((0, -27, 5.5), (0, 0, 4.6), 40)
    title("SNOWBALL FIGHT!", cam, 3.3, (0, 5.2, -32), colors=((255, 255, 255), (90, 190, 255)))
    render("thumb-fight", 1920, 1080, 96)

shots = {"icon": lambda: shot_icon(False), "icon-santa": lambda: shot_icon(True), "smash": shot_smash, "fight": shot_fight}
for k, fn in shots.items():
    if ONLY is None or k in ONLY:
        fn()
print("COVER DONE")
