"""Snow Buddies: all six pets modeled procedurally in Blender (bpy), one shared chibi style.

    python -m venv env && env/bin/pip install bpy        # Blender as a Python module
    env/bin/python assets/pets/build.py assets/pets/out [--no-render] [--export]

Writes, per pet: <Id>.png (render) and <Id>.fbx (game mesh, about 4k triangles), plus
lineup.png and SnowBuddies.fbx (all six in one file: one import in Studio). Every mesh is
named <Id>_<Look>; src/client/PetLooks.luau (also written here) gives each Look its colour,
material and whether Golden/Rainbow recolour it ("tint").
"""
import bpy, math, sys, os, json
from mathutils import Vector

args = [a for a in sys.argv[1:] if not a.startswith("--")]
OUT = args[-1] if args else "out"
RENDER = "--no-render" not in sys.argv
EXPORT = "--export" in sys.argv  # renders only unless asked
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
TRI_BUDGET = 4200

def lin(c):
    return (c / 255) ** 2.2

# Looks: name -> (sRGB, roughness, emission, coat, roblox material, tint by tier)
LOOKS = {}
MATS = {}
def look(name, rgb, rough=0.5, emit=0.0, coat=0.0, roblox="SmoothPlastic", tint=False, sss=0.0):
    LOOKS[name] = dict(rgb=rgb, roblox=roblox, tint=tint)
    m = bpy.data.materials.new(name)
    b = m.node_tree.nodes["Principled BSDF"] if m.node_tree else None
    if b is None:
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*map(lin, rgb), 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Subsurface Weight"].default_value = sss
    if emit:
        b.inputs["Emission Color"].default_value = (*map(lin, rgb), 1)
        b.inputs["Emission Strength"].default_value = emit
    MATS[name] = m
    return name

# Shared looks.
look("Eye", (22, 26, 58), 0.08, coat=1.0)
look("Shine", (255, 255, 255), 0.2, emit=2.0, roblox="Neon")
look("Blush", (255, 150, 175), 0.6)
look("Nose", (40, 40, 70), 0.25, coat=0.6)
look("White", (252, 252, 255), 0.55, sss=0.2)
look("Beak", (255, 160, 70), 0.4, coat=0.3)
look("Gold", (255, 200, 60), 0.25, coat=0.8, roblox="Foil")

class Pet:
    def __init__(self, pid):
        self.id = pid
        bpy.ops.object.empty_add(location=(0, 0, 0))
        self.root = bpy.context.object
        self.root.name = pid
        self.parts = []

    def _finish(self, o, lookname, subdiv):
        o.data.materials.append(MATS[lookname])
        o["look"] = lookname
        if subdiv:
            mod = o.modifiers.new("Sub", "SUBSURF")
            mod.levels = mod.render_levels = subdiv
        bpy.ops.object.shade_smooth()
        o.parent = self.root
        self.parts.append(o)
        return o

    def blob(self, loc, scale, lk, rot=(0, 0, 0), subdiv=2):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=10, location=loc, rotation=rot)
        o = bpy.context.object
        o.scale = scale
        return self._finish(o, lk, subdiv)

    def cone(self, loc, r, depth, lk, rot=(0, 0, 0), r2=0.02, verts=16, subdiv=2):
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
        return self._finish(bpy.context.object, lk, subdiv)

    def cyl(self, loc, r, depth, lk, rot=(0, 0, 0), scale=(1, 1, 1), subdiv=1):
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=r, depth=depth, location=loc, rotation=rot)
        o = bpy.context.object
        o.scale = scale
        bev = o.modifiers.new("Bevel", "BEVEL")
        bev.width, bev.segments = min(r, depth) * 0.3, 2
        return self._finish(o, lk, subdiv)

    def torus(self, loc, R, r, lk, rot=(0, 0, 0), scale=(1, 1, 1), subdiv=1):
        bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=32, minor_segments=10, location=loc, rotation=rot)
        o = bpy.context.object
        o.scale = scale
        return self._finish(o, lk, subdiv)

    def box(self, loc, scale, lk, rot=(0, 0, 0), subdiv=1):
        bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
        o = bpy.context.object
        o.scale = scale
        bev = o.modifiers.new("Bevel", "BEVEL")
        bev.width, bev.segments = 0.05, 3
        return self._finish(o, lk, subdiv)

    def gem(self, loc, r, h, lk):
        for flip, depth in ((0, h), (math.pi, h * 0.65)):
            z = loc[2] if flip == 0 else loc[2] - (h + depth) / 2
            self.cone((loc[0], loc[1], z), r, depth, lk, rot=(flip, 0, 0), r2=0, verts=6, subdiv=0)

    # The house style: huge glossy eyes with a coloured glowing iris, two highlights, blush.
    def face(self, iris, z=1.22, spread=0.4, depth=-0.8, size=1.0, blush=True, nose=True):
        for s in (-1, 1):
            x = s * spread
            self.blob((x, depth, z), (0.25 * size, 0.12, 0.32 * size), "Eye")
            self.blob((x, depth - 0.085, z - 0.12 * size), (0.17 * size, 0.05, 0.15 * size), iris)
            self.blob((x + s * 0.07, depth - 0.13, z + 0.14 * size), (0.085 * size, 0.04, 0.1 * size), "Shine", subdiv=1)
            self.blob((x - s * 0.06, depth - 0.13, z - 0.16 * size), (0.04 * size, 0.03, 0.045 * size), "Shine", subdiv=1)
            if blush:
                self.blob((s * (spread + 0.32), depth + 0.12, z - 0.24), (0.16, 0.06, 0.09), "Blush")
        if nose:
            self.blob((0, depth - 0.1, z - 0.24), (0.09, 0.06, 0.065), "Nose")

def iris(name, rgb):
    return look(name, rgb, 0.15, emit=0.7, roblox="Neon")

# ---------------------------------------------------------------------------------------------
def pip():
    p = Pet("Pip")
    body = look("Pip_Body", (255, 200, 40), 0.5, sss=0.2, tint=True)
    hat = look("Pip_Hat", (80, 150, 255), 0.8)
    stripe = look("Pip_HatStripe", (255, 255, 255), 0.8)
    p.blob((0, 0, 0.95), (1.05, 1.0, 0.98), body)  # one round chick
    p.blob((0, -0.55, 0.42), (0.55, 0.36, 0.32), "White")  # fluffy belly
    for s in (-1, 1):
        p.blob((s * 1.0, 0.05, 0.85), (0.22, 0.45, 0.32), body, rot=(0.3, s * 0.6, 0))  # stubby wings
        p.blob((s * 0.35, -0.3, 0.05), (0.22, 0.3, 0.1), "Beak")  # feet
    p.face(iris("Pip_Iris", (255, 170, 60)), z=1.05, spread=0.38, depth=-0.86, nose=False)
    p.cone((0, -1.02, 0.84), 0.2, 0.36, "Beak", rot=(math.radians(90), 0, 0), r2=0.0)
    # Pom-pom beanie, tipped to one side.
    p.blob((0.05, 0, 1.78), (0.78, 0.78, 0.42), hat, rot=(0, 0.12, 0))
    p.torus((0.02, 0, 1.6), 0.74, 0.14, stripe, rot=(0, 0.12, 0))
    p.blob((0.22, 0, 2.25), (0.24, 0.24, 0.24), "White")
    for i in range(3):  # head feathers poking out
        p.cone((-0.45 + i * 0.12, -0.2, 1.72), 0.07, 0.35, body, rot=(0.3, -0.6 + i * 0.25, 0))
    return p

def tuck():
    p = Pet("Tuck")
    back = look("Tuck_Back", (70, 150, 220), 0.45, coat=0.2, tint=True)
    muff = look("Tuck_Muffs", (255, 120, 170), 0.85)
    p.blob((0, 0.05, 0.95), (1.0, 0.95, 1.05), back)
    p.blob((0, -0.35, 0.85), (0.82, 0.7, 0.88), "White")  # white face and belly
    for s in (-1, 1):
        p.blob((s * 0.98, 0.0, 0.65), (0.2, 0.42, 0.55), back, rot=(0, s * -0.5, 0))  # flippers
        p.blob((s * 0.32, -0.35, 0.05), (0.24, 0.34, 0.1), "Beak")
        p.blob((s * 0.98, 0.1, 1.35), (0.24, 0.24, 0.26), muff)  # earmuffs
    p.torus((0, 0.1, 1.0), 1.02, 0.07, look("Tuck_Band", (240, 240, 255), 0.4), rot=(math.radians(90), 0, 0), scale=(1, 1, 0.6))
    p.face(iris("Tuck_Iris", (80, 200, 255)), z=1.12, spread=0.36, depth=-0.98, nose=False)
    p.cone((0, -1.18, 0.92), 0.12, 0.26, "Beak", rot=(math.radians(90), 0, 0), r2=0.0)
    p.blob((0, 0.95, 0.25), (0.3, 0.2, 0.15), back)  # little tail
    return p

def bramble():
    p = Pet("Bramble")
    fur = look("Bramble_Fur", (255, 180, 210), 0.55, sss=0.2, tint=True)
    antler = look("Bramble_Antler", (150, 100, 70), 0.6)
    red = look("Bramble_RedNose", (240, 40, 60), 0.1, coat=1.0, emit=0.4)
    collar = look("Bramble_Collar", (200, 30, 60), 0.6)
    p.blob((0, 0, 1.25), (1.0, 0.92, 0.9), fur)
    p.blob((0, 0.08, 0.45), (0.66, 0.62, 0.55), fur)
    p.blob((0, -0.72, 0.96), (0.42, 0.3, 0.26), "White")  # muzzle
    p.blob((0, -1.0, 1.06), (0.13, 0.1, 0.11), red)
    for s in (-1, 1):
        p.blob((s * 0.95, 0.05, 1.45), (0.4, 0.14, 0.18), fur, rot=(0, s * -0.45, 0))  # floppy ears
        p.blob((s * 0.95, -0.03, 1.45), (0.28, 0.08, 0.1), look("Bramble_EarIn", (255, 130, 170), 0.6), rot=(0, s * -0.45, 0))
        p.cone((s * 0.38, 0.05, 2.25), 0.1, 0.8, antler, rot=(0, s * 0.3, 0), r2=0.06)
        p.cone((s * 0.62, 0.05, 2.38), 0.07, 0.45, antler, rot=(0, s * 1.0, 0), r2=0.04)
        p.cone((s * 0.36, -0.1, 2.55), 0.06, 0.35, antler, rot=(-0.4, s * 0.1, 0), r2=0.03)
        p.blob((s * 0.3, -0.38, 0.08), (0.18, 0.22, 0.12), antler)  # hooves
    p.face(iris("Bramble_Iris", (255, 110, 160)), z=1.32, spread=0.38, nose=False)
    p.torus((0, 0.05, 0.78), 0.62, 0.1, collar, scale=(1, 0.95, 0.8))
    p.blob((0, -0.66, 0.56), (0.2, 0.2, 0.2), "Gold")  # jingle bell
    p.blob((0, -0.82, 0.5), (0.05, 0.05, 0.05), "Nose")
    p.blob((0, 0.7, 0.55), (0.22, 0.2, 0.22), "White")  # cotton tail
    return p

def sleet():
    p = Pet("Sleet")
    fur = look("Sleet_Fur", (255, 140, 70), 0.55, sss=0.15, tint=True)
    dark = look("Sleet_Dark", (90, 45, 35), 0.6)
    lens = look("Sleet_Lens", (110, 220, 255), 0.05, coat=1.0, emit=0.5, roblox="Glass")
    p.blob((0, 0, 1.22), (1.08, 0.95, 0.88), fur)
    p.blob((0, 0.08, 0.45), (0.66, 0.6, 0.55), fur)
    p.blob((0, -0.45, 0.45), (0.45, 0.25, 0.38), dark)  # dark chest like a red panda
    for s in (-1, 1):
        p.blob((s * 0.5, -0.65, 1.0), (0.38, 0.22, 0.25), "White")  # white cheeks
        p.blob((s * 0.4, -0.78, 1.5), (0.18, 0.06, 0.08), "White")  # white brows
        p.cone((s * 0.68, 0.0, 1.95), 0.34, 0.6, fur, rot=(0, s * 0.45, 0))
        p.cone((s * 0.7, -0.05, 2.08), 0.18, 0.32, dark, rot=(0, s * 0.45, 0))
        p.blob((s * 0.32, -0.4, 0.08), (0.2, 0.24, 0.13), dark)
    p.face(iris("Sleet_Iris", (255, 190, 60)), z=1.15, spread=0.4, depth=-0.82)
    # Ringed tail curling up behind.
    for i, (x, y, z) in enumerate([(0.55, 0.5, 0.3), (0.95, 0.65, 0.5), (1.22, 0.7, 0.85), (1.3, 0.62, 1.22), (1.2, 0.5, 1.55)]):
        p.blob((x, y, z), (0.32, 0.32, 0.3), fur if i % 2 == 0 else dark)
    # Aviator goggles pushed up on the forehead.
    p.torus((0, 0.0, 1.72), 0.87, 0.06, dark, scale=(1, 0.9, 1))
    for s in (-1, 1):
        p.cyl((s * 0.3, -0.7, 1.74), 0.2, 0.12, "Gold", rot=(math.radians(70), 0, 0))
        p.cyl((s * 0.3, -0.77, 1.76), 0.15, 0.06, lens, rot=(math.radians(70), 0, 0))
    return p

def lumi():
    p = Pet("Lumi")
    body = look("Lumi_Body", (190, 160, 255), 0.5, sss=0.2, tint=True)
    deep = look("Lumi_Wing", (120, 90, 220), 0.45)
    aurora = look("Lumi_Aurora", (120, 255, 220), 0.2, emit=2.5, roblox="Neon")
    p.blob((0, 0, 0.98), (1.02, 0.92, 1.05), body)
    for s in (-1, 1):
        p.blob((s * 0.38, -0.6, 1.2), (0.45, 0.25, 0.45), "White")  # facial discs
        p.cone((s * 0.6, 0.0, 1.98), 0.2, 0.55, body, rot=(0, s * 0.5, 0))  # ear tufts
        w = p.blob((s * 1.02, 0.1, 0.9), (0.24, 0.55, 0.72), deep, rot=(0.2, s * 0.25, 0))  # wings
        for k in range(3):
            p.blob((s * 1.12, 0.15 + k * 0.18, 0.4 + k * 0.08), (0.07, 0.12, 0.14), aurora)  # glowing tips
        p.blob((s * 0.3, -0.35, 0.06), (0.18, 0.26, 0.1), "Gold")  # talons
    p.blob((0, -0.62, 0.55), (0.55, 0.25, 0.45), "White")  # belly
    for i in range(3):
        p.cone((-0.2 + i * 0.2, -0.86, 0.6 - abs(i - 1) * 0.05), 0.08, 0.14, deep, rot=(math.radians(-80), 0, 0), r2=0.0)
    p.face(iris("Lumi_Iris", (255, 210, 80)), z=1.22, spread=0.38, depth=-0.84, size=1.05, nose=False)
    p.cone((0, -1.0, 1.0), 0.09, 0.22, "Gold", rot=(math.radians(100), 0, 0), r2=0.0)
    # Floating star charm.
    star = look("Lumi_Star", (255, 235, 130), 0.2, emit=2.2, roblox="Neon")
    for k in range(5):
        a = k / 5 * math.tau
        p.cone((math.sin(a) * 0.14, 0, 2.55 + math.cos(a) * 0.14), 0.07, 0.3, star, rot=(0, -a, 0), r2=0.0, subdiv=0)
    p.blob((0, 0, 2.55), (0.12, 0.08, 0.12), star, subdiv=1)
    return p

def flake():
    p = Pet("Flake")
    fur = look("Flake_Fur", (250, 252, 255), 0.55, sss=0.25, tint=True)
    inner = look("Flake_Inner", (120, 195, 255), 0.45, emit=0.15)
    scarf = look("Flake_Scarf", (235, 30, 60), 0.75)
    ice = look("Flake_Ice", (140, 220, 255), 0.05, emit=1.2, coat=1.0, roblox="Glass")
    p.blob((0, 0, 1.25), (1.05, 0.95, 0.92), fur)
    p.blob((0, 0.05, 0.45), (0.68, 0.62, 0.55), fur)
    for s in (-1, 1):
        p.blob((s * 0.92, -0.15, 1.0), (0.28, 0.24, 0.22), fur, rot=(0, s * 0.5, 0))
        rot = (math.radians(-12), math.radians(s * 24), 0)
        p.cone((s * 0.6, 0.05, 2.08), 0.44, 1.15, fur, rot)
        p.cone((s * 0.58, -0.1, 2.04), 0.27, 0.8, inner, rot)
        p.blob((s * 0.32, -0.42, 0.08), (0.2, 0.24, 0.13), fur)
    p.face(iris("Flake_Iris", (90, 170, 255)), z=1.22, spread=0.4)
    for x, y, z, r in [(0.55, 0.45, 0.35, 0.34), (0.95, 0.55, 0.55, 0.38), (1.2, 0.55, 0.9, 0.36), (1.25, 0.45, 1.25, 0.3)]:
        p.blob((x, y, z), (r, r, r * 1.1), fur)
    p.blob((1.22, 0.4, 1.55), (0.24, 0.24, 0.28), inner)
    p.torus((0, 0.02, 0.68), 0.72, 0.22, scarf, scale=(1, 0.95, 0.8))
    p.box((0.42, -0.66, 0.38), (0.3, 0.12, 0.6), scarf, rot=(math.radians(12), math.radians(-16), math.radians(-24)))
    p.gem((0, 0, 2.75), 0.2, 0.45, ice)
    return p

BUILDERS = [pip, tuck, bramble, sleet, lumi, flake]

# ---------------------------------------------------------------------------------------------
pets = [b() for b in BUILDERS]

def setup_scene():
    world = bpy.data.worlds.new("W")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (lin(120), lin(175), lin(245), 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, -0.05))
    floor = bpy.context.object
    floor.name = "Floor"
    m = bpy.data.materials.new("Floor")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (lin(175), lin(215), lin(255), 1)
    floor.data.materials.append(m)
    def light(loc, energy, size, color):
        bpy.ops.object.light_add(type="AREA", location=loc)
        l = bpy.context.object
        l.data.energy, l.data.size, l.data.color = energy, size, color
        l.rotation_euler = (Vector((0, 0, 1)) - l.location).to_track_quat("-Z", "Y").to_euler()
    light((-3, -4, 5), 900, 4, (1, 1, 1))
    light((4, -2, 3), 300, 3, (0.8, 0.9, 1))
    light((1, 4, 4), 500, 3, (0.7, 0.85, 1))
    bpy.ops.object.camera_add()
    cam = bpy.context.object
    scene.camera = cam
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Punchy"
    return floor, cam

if RENDER:
    floor, cam = setup_scene()
    def aim(loc, target, lens):
        cam.location = loc
        cam.data.lens = lens
        cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    def show(only):
        for p in pets:
            hidden = only is not None and p is not only
            for o in p.parts:
                o.hide_render = hidden
    scene.render.resolution_x = scene.render.resolution_y = 700
    for p in pets:
        show(p)
        aim((2.6, -5.4, 2.3), (0.2, 0, 1.25), 52)
        scene.render.filepath = os.path.join(OUT, p.id + ".png")
        bpy.ops.render.render(write_still=True)
    # Lineup: Common -> Mythic, left to right, gently arced toward the camera.
    show(None)
    for i, p in enumerate(pets):
        x = (i - 2.5) * 2.9
        p.root.location = (x, abs(i - 2.5) * 0.5, 0)
        p.root.rotation_euler = (0, 0, -x * 0.04)
    scene.render.resolution_x, scene.render.resolution_y = 1800, 640
    aim((0, -21, 3.6), (0, 0, 1.15), 44)
    scene.render.filepath = os.path.join(OUT, "lineup.png")
    bpy.ops.render.render(write_still=True)
    for p in pets:
        p.root.location = (0, 0, 0)
        p.root.rotation_euler = (0, 0, 0)

if not EXPORT:
    print("RENDERED (no export)")
    sys.exit(0)

# Game meshes: subdivision 1, join per look, then decimate the pet to the triangle budget.
def tri_count(o):
    return sum(len(f.vertices) - 2 for f in o.data.polygons)

def select(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]

report = {}
for i, p in enumerate(pets):
    for o in p.parts:
        for m in list(o.modifiers):
            if m.type == "SUBSURF":
                m.levels = 1
        select([o])
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
    groups = {}
    for o in p.parts:
        groups.setdefault(o["look"], []).append(o)
    joined = []
    for lk, objs in groups.items():
        select(objs)
        if len(objs) > 1:
            bpy.ops.object.join()
        o = bpy.context.object
        o.name = p.id + "_" + lk.replace(p.id + "_", "")
        joined.append(o)
    total = sum(tri_count(o) for o in joined)
    ratio = min(1.0, TRI_BUDGET / total)
    for o in joined:
        if ratio < 1 and tri_count(o) > 60:
            d = o.modifiers.new("Dec", "DECIMATE")
            d.ratio = ratio
            select([o])
            bpy.ops.object.modifier_apply(modifier="Dec")
    p.parts = joined
    report[p.id] = sum(tri_count(o) for o in joined)
    # Per-pet file, at the origin.
    select([p.root] + joined)
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, p.id + ".fbx"), use_selection=True,
        object_types={"EMPTY", "MESH"}, mesh_smooth_type="FACE", apply_scale_options="FBX_SCALE_ALL")

# One file with all six, spread out, for a single import.
for i, p in enumerate(pets):
    p.root.location = ((i - 2.5) * 4, 0, 0)
select([o for p in pets for o in [p.root] + p.parts])
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "SnowBuddies.fbx"), use_selection=True,
    object_types={"EMPTY", "MESH"}, mesh_smooth_type="FACE", apply_scale_options="FBX_SCALE_ALL")

with open(os.path.join(OUT, "looks.json"), "w") as f:
    json.dump(LOOKS, f, indent=1)
print("TRIANGLES", json.dumps(report))
