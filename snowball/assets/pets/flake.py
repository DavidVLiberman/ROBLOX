"""Flake (Mythic Snow Buddy): a chibi snow fox, modeled procedurally in Blender.
Run: blendenv/bin/python pets/flake.py <outdir>
Writes flake.png (render), flake.fbx (one object per colour, for the Roblox 3D Importer)."""
import bpy, bmesh, math, sys, os
from mathutils import Vector, Euler

out = sys.argv[-1] if len(sys.argv) > 1 else "."
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def mat(name, rgb, rough=0.45, emit=0.0, coat=0.0, sss=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Subsurface Weight"].default_value = sss
    if emit:
        b.inputs["Emission Color"].default_value = (*rgb, 1)
        b.inputs["Emission Strength"].default_value = emit
    return m

def srgb(r, g, b):  # 0-255 sRGB -> linear
    f = lambda c: (c / 255) ** 2.2
    return (f(r), f(g), f(b))

M = {
    "fur": mat("Fur", srgb(250, 252, 255), 0.55, sss=0.25),
    "inner": mat("Inner", srgb(120, 195, 255), 0.45, emit=0.15),
    "eye": mat("Eye", srgb(22, 26, 58), 0.08, coat=1.0),
    "iris": mat("Iris", srgb(90, 170, 255), 0.15, emit=0.6),
    "shine": mat("Shine", srgb(255, 255, 255), 0.2, emit=2.0),
    "nose": mat("Nose", srgb(40, 40, 70), 0.25, coat=0.6),
    "blush": mat("Blush", srgb(255, 150, 175), 0.6),
    "scarf": mat("Scarf", srgb(235, 30, 60), 0.75),
    "stripe": mat("Stripe", srgb(255, 240, 240), 0.7),
    "ice": mat("Ice", srgb(140, 220, 255), 0.05, emit=1.2, coat=1.0),
}

parts = []
def finish(obj, material, subdiv=2):
    obj.data.materials.append(material)
    if subdiv:
        mod = obj.modifiers.new("Sub", "SUBSURF")
        mod.levels = mod.render_levels = subdiv
    bpy.ops.object.shade_smooth()
    parts.append(obj)
    return obj

def blob(name, loc, scale, material, rot=(0, 0, 0), subdiv=2):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=10, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    return finish(o, material, subdiv)

def cone(name, loc, r, depth, material, rot):
    bpy.ops.mesh.primitive_cone_add(vertices=16, radius1=r, radius2=0.02, depth=depth, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    return finish(o, material, 2)

# Body: one squishy bean (big head, tiny body) - the chibi rule.
head = blob("Head", (0, 0, 1.25), (1.05, 0.95, 0.92), M["fur"])
body = blob("Body", (0, 0.05, 0.45), (0.68, 0.62, 0.55), M["fur"])
# Cheek fluff tufts.
for s in (-1, 1):
    blob("Fluff", (s * 0.92, -0.15, 1.0), (0.28, 0.24, 0.22), M["fur"], rot=(0, s * 0.5, 0))
# Ears: tall pointed fox ears with an icy inner.
for s in (-1, 1):
    rot = (math.radians(-12), math.radians(s * 24), 0)
    cone("Ear", (s * 0.6, 0.05, 2.08), 0.44, 1.15, M["fur"], rot)
    cone("EarInner", (s * 0.58, -0.1, 2.04), 0.27, 0.8, M["inner"], rot)
# Eyes: huge glossy ovals, blue iris glow, two highlights each.
for s in (-1, 1):
    x = s * 0.4
    blob("Eye", (x, -0.8, 1.22), (0.25, 0.12, 0.32), M["eye"])
    blob("Iris", (x, -0.885, 1.1), (0.17, 0.05, 0.15), M["iris"])
    blob("Shine", (x + s * 0.07, -0.93, 1.36), (0.085, 0.04, 0.1), M["shine"], subdiv=1)
    blob("Shine2", (x - s * 0.06, -0.93, 1.06), (0.04, 0.03, 0.045), M["shine"], subdiv=1)
    blob("Blush", (s * 0.72, -0.68, 0.98), (0.16, 0.06, 0.09), M["blush"])
blob("Nose", (0, -0.9, 0.98), (0.09, 0.06, 0.065), M["nose"])
# Little paws and a big fluffy tail curling up behind.
for s in (-1, 1):
    blob("Paw", (s * 0.32, -0.42, 0.08), (0.2, 0.24, 0.13), M["fur"])
for i, (x, y, z, r) in enumerate([(0.55, 0.45, 0.35, 0.34), (0.95, 0.55, 0.55, 0.38), (1.2, 0.55, 0.9, 0.36), (1.25, 0.45, 1.25, 0.3)]):
    blob("Tail", (x, y, z), (r, r, r * 1.1), M["fur"])
blob("TailTip", (1.22, 0.4, 1.55), (0.24, 0.24, 0.28), M["inner"])

# Knitted scarf: a fat torus at the neck with stripes, plus a hanging end.
bpy.ops.mesh.primitive_torus_add(major_radius=0.72, minor_radius=0.22, major_segments=40, minor_segments=12, location=(0, 0.02, 0.68))
scarf = bpy.context.object
scarf.name = "Scarf"
scarf.scale = (1, 0.95, 0.8)
finish(scarf, M["scarf"], 1)
for i in range(6):
    a = i / 6 * math.tau + 0.3
    blob("Stripe", (math.cos(a) * 0.72, 0.02 + math.sin(a) * 0.69, 0.68), (0.08, 0.08, 0.2), M["stripe"], rot=(0, 0, a), subdiv=1)
bpy.ops.mesh.primitive_cube_add(size=1, location=(0.42, -0.66, 0.38), rotation=(math.radians(12), math.radians(-16), math.radians(-24)))
tail = bpy.context.object
tail.name = "ScarfEnd"
tail.scale = (0.3, 0.12, 0.6)
bev = tail.modifiers.new("Bevel", "BEVEL")
bev.width, bev.segments = 0.05, 3
finish(tail, M["scarf"], 1)

# Mythic gimmick: a floating ice crystal above the head.
bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.2, radius2=0, depth=0.45, location=(0, 0, 2.75))
c1 = bpy.context.object
c1.name = "Crystal"
c1.data.materials.append(M["ice"])
parts.append(c1)
bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.2, radius2=0, depth=0.3, location=(0, 0, 2.39), rotation=(math.pi, 0, 0))
c2 = bpy.context.object
c2.name = "Crystal"
c2.data.materials.append(M["ice"])
parts.append(c2)

# Scene: soft studio light, pastel backdrop, 3/4 camera.
world = bpy.data.worlds.new("W")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (*srgb(120, 175, 245), 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, -0.05))
floor = bpy.context.object
floor.data.materials.append(mat("Floor", srgb(175, 215, 255), 0.9))
def light(kind, loc, energy, size=3, color=(1, 1, 1)):
    bpy.ops.object.light_add(type=kind, location=loc)
    l = bpy.context.object
    l.data.energy = energy
    l.data.color = color
    if kind == "AREA":
        l.data.size = size
    l.rotation_euler = (Vector((0, 0, 1)) - l.location).to_track_quat("-Z", "Y").to_euler()
light("AREA", (-3, -4, 5), 900, 4)
light("AREA", (4, -2, 3), 300, 3, (0.8, 0.9, 1))
light("AREA", (1, 4, 4), 500, 3, (0.7, 0.85, 1))
bpy.ops.object.camera_add(location=(2.6, -5.4, 2.3))
cam = bpy.context.object
cam.data.lens = 55
cam.rotation_euler = (Vector((0.2, 0, 1.25)) - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.camera = cam
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 64
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 900
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Punchy"
scene.render.filepath = os.path.join(out, "flake.png")
bpy.ops.render.render(write_still=True)

# Export for Roblox: apply modifiers, join parts per material (fewer MeshParts), count triangles.
floor.select_set(False)
bpy.ops.object.select_all(action="DESELECT")
by_mat = {}
for o in parts:
    bpy.context.view_layer.objects.active = o
    for m in list(o.modifiers):
        if m.type == "SUBSURF":
            m.levels = 1  # lighter for the game
        bpy.ops.object.modifier_apply(modifier=m.name)
    by_mat.setdefault(o.data.materials[0].name, []).append(o)
tris = 0
for name, objs in by_mat.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.object
    o.name = "Flake_" + name
    tris += sum(len(p.vertices) - 2 for p in o.data.polygons)
bpy.ops.object.select_all(action="DESELECT")
for objs in by_mat.values():
    bpy.data.objects[objs[0].name].select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(out, "flake.fbx"), use_selection=True, apply_scale_options="FBX_SCALE_ALL", mesh_smooth_type="FACE")
print("TRIANGLES", tris, "PARTS", len(by_mat))
