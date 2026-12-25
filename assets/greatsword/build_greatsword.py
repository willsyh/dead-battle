# Jalankan: blender --background --factory-startup --python build_greatsword.py -- <folder_output>
# 1 unit = 1 stud. Panjang = +Z, mata tajam = +Y, tebal = X. Titik nol = genggaman tangan kanan.
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Matrix
OUT = sys.argv[sys.argv.index("--") + 1]
random.seed(7)
for o in list(bpy.data.objects): bpy.data.objects.remove(o)

def srgb(r, g, b):
    f = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (f(r / 255), f(g / 255), f(b / 255), 1)
def material(name, rgb, metal, rough, glow=0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = srgb(*rgb)
    b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rough
    if glow:
        b.inputs["Emission Color"].default_value = srgb(*rgb); b.inputs["Emission Strength"].default_value = glow
    return m
M = {"Slab": material("Slab", (74, 74, 80), .85, .55), "SlabEdge": material("SlabEdge", (158, 160, 168), .95, .35),
     "Ember": material("Ember", (190, 34, 22), 0, .5, 2.5), "Iron": material("Iron", (42, 40, 44), .85, .5),
     "Wrap": material("Wrap", (150, 132, 108), 0, .95)}
def finish(name, bm, mat, smooth=0):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); me.materials.append(M[mat])
    if smooth:
        for p in me.polygons: p.use_smooth = True
        me.set_sharp_from_angle(angle=math.radians(smooth))
    return o
def tube(bm, pts, radii, sides=10, flat=1.0, side=Vector((1, 0, 0))):
    rings = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); n = d.cross(side).normalized()
        rings.append([bm.verts.new(p + (side * math.cos(a) * flat + n * math.sin(a)) * radii[i]) for a in (2 * math.pi * k / sides for k in range(sides))])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides): bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])

# --- Lempengan besi: tepi sejajar, ujung miring, mata pedang gompal di sana-sini
BASE, SHOULDER, TIP, W, T = .72, 6.05, 7.15, .74, .17
notch = {9: .10, 17: .14, 24: .08}; back_notch = {13: .09, 21: .07}
rows = []; n = 30
for i in range(n + 1):
    z = BASE + (SHOULDER - BASE) * i / n
    f = W - random.uniform(0, .025) - notch.get(i, 0); b = -W + random.uniform(0, .02) + back_notch.get(i, 0)
    rows.append((z, f, b, T - .03 * i / n))
for z, f, b, t in ((6.35, .70, -.52, .135), (6.7, .58, -.18, .115), (6.95, .46, .06, .085)): rows.append((z, f, b, t))
bm = bmesh.new(); rings = []
for z, f, b, t in rows:
    w = f - b; bf, bb = min(.24, w * .32), min(.13, w * .2)
    rings.append([bm.verts.new(p) for p in ((.012, f, z), (t, f - bf, z), (t, b + bb, z), (.02, b, z), (-.02, b, z), (-t, b + bb, z), (-t, f - bf, z), (-.012, f, z))])
for a, b in zip(rings, rings[1:]):
    for k in range(8):
        face = bm.faces.new((a[k], a[(k + 1) % 8], b[(k + 1) % 8], b[k])); face.material_index = 1 if k in (0, 6, 7) else 0
bm.faces.new(rings[0])
tip = bm.verts.new((0, .33, TIP))
for k in range(8):
    face = bm.faces.new((rings[-1][k], rings[-1][(k + 1) % 8], tip)); face.material_index = 1 if k in (0, 6, 7) else 0
slab = finish("Slab", bm, "Slab"); slab.data.materials.append(M["SlabEdge"])

# --- Bekas pertempuran: goresan dangkal di kedua sisi
cut = bmesh.new()
for s in (1, -1):
    for z, y, ang, ln in ((1.9, -.1, .5, .8), (2.5, .15, -.35, .6), (3.3, -.2, .7, .9), (4.2, .1, .3, .7), (4.6, -.15, -.6, .55), (5.4, .1, .55, .8)):
        z += .25 * (s < 0)
        bmesh.ops.create_cube(cut, size=1, matrix=Matrix.Translation((s * (T + .005 - .03 * (z - BASE) / (SHOULDER - BASE)), y * s, z)) @ Matrix.Rotation(ang * s, 4, "X") @ Matrix.Rotation(math.pi / 4, 4, "Y") @ Matrix.Diagonal((.035, ln, .035, 1)))
bmesh.ops.recalc_face_normals(cut, faces=cut.faces)
c = finish("Cut", cut, "Slab")
md = slab.modifiers.new("b", "BOOLEAN"); md.object = c; md.operation = "DIFFERENCE"; md.solver = "EXACT"
bpy.context.view_layer.objects.active = slab; bpy.ops.object.modifier_apply(modifier="b"); bpy.data.objects.remove(c)
bpy.ops.object.select_all(action="DESELECT"); slab.select_set(True); bpy.context.view_layer.objects.active = slab
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.separate(type="MATERIAL"); bpy.ops.object.mode_set(mode="OBJECT")
parts = {}
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    m = o.data.materials[o.data.polygons[0].material_index]; o.name = o.data.name = m.name; o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.material_index = 0
    parts[m.name] = o

# --- Retakan membara di pangkal bilah
em = bmesh.new()
def crack(pts, w0):
    for s in (1, -1):
        for i in range(len(pts) - 1):
            (y0, z0), (y1, z1) = pts[i], pts[i + 1]; d = Vector((y1 - y0, z1 - z0)).normalized(); nn = Vector((-d.y, d.x))
            wa, wb = w0 * (1 - i / (len(pts) - 1)) + .005, w0 * (1 - (i + 1) / (len(pts) - 1)) + .005
            q = [(y0 - nn.x * wa, z0 - nn.y * wa), (y0 + nn.x * wa, z0 + nn.y * wa), (y1 + nn.x * wb, z1 + nn.y * wb), (y1 - nn.x * wb, z1 - nn.y * wb)]
            lvl = lambda z: T - .03 * (z - BASE) / (SHOULDER - BASE)
            lo = [em.verts.new((s * (lvl(z) - .02), y, z)) for y, z in q]; hi = [em.verts.new((s * (lvl(z) + .01), y, z)) for y, z in q]
            em.faces.new(hi); em.faces.new(lo[::-1])
            for k in range(4): em.faces.new((lo[k], lo[(k + 1) % 4], hi[(k + 1) % 4], hi[k]))
crack([(0, 1.3), (.09, 1.6), (-.05, 1.95), (.08, 2.35), (0, 2.7), (.1, 3.1), (.02, 3.5), (.07, 3.9)], .04)
crack([(-.05, 1.95), (-.22, 2.2), (-.2, 2.5), (-.32, 2.8)], .026)
crack([(0, 2.7), (.2, 2.95), (.24, 3.25)], .022)
crack([(.02, 3.5), (-.14, 3.75), (-.12, 4.05)], .018)
ember = finish("Ember", em, "Ember")

# --- Pelindung tangan balok, plat berpaku, dan pommel
ir = bmesh.new()
def block(size, loc, bevel):
    b = bmesh.new(); bmesh.ops.create_cube(b, size=1, matrix=Matrix.Translation(loc) @ Matrix.Diagonal((*size, 1)))
    bmesh.ops.bevel(b, geom=b.edges[:], offset=bevel, segments=1, affect="EDGES")
    me = bpy.data.meshes.new("t"); b.to_mesh(me); b.free(); ir.from_mesh(me); bpy.data.meshes.remove(me)
block((.5, 1.95, .3), (0, 0, .6), .06)
block((.42, 1.0, .5), (0, 0, .9), .05)
for s in (1, -1): block((.6, .3, .42), (0, s * .92, .6), .07)
for s in (1, -1):
    for y in (-.34, 0, .34):
        bmesh.ops.create_uvsphere(ir, u_segments=8, v_segments=6, radius=.062, matrix=Matrix.Translation((s * .21, y, .97)))
tube(ir, [Vector((0, 0, z)) for z in (.36, .42, .5)], [.17, .22, .22], 12)
tube(ir, [Vector((0, 0, z)) for z in (-1.56, -1.62, -1.74, -1.9, -1.98)], [.15, .23, .27, .23, .12], 10)
iron = finish("Iron", ir, "Iron", 30)

# --- Gagang panjang berbalut kain, dengan ujung kain terurai
wr = bmesh.new(); k = 97
tube(wr, [Vector((.012 * math.sin(i * .9), .012 * math.cos(i * 1.3), -1.58 + 1.96 * i / (k - 1))) for i in range(k)],
     [.128 + .024 * ((i * 12 / (k - 1)) % 1) for i in range(k)], 12)
for s, ln in ((1, 1.0), (-1, .72)):
    prev = None
    for i in range(9):
        a = i / 8; y = .1 * s + s * .34 * a + .05 * math.sin(a * 7); z = -1.5 - ln * a; x = .15 + .07 * math.sin(a * 5 + s)
        w = .085 * (1 - .35 * a)
        cur = [wr.verts.new((x + dx, y + dy, z)) for dx, dy in ((-.012, -w), (.012, -w), (.012, w), (-.012, w))]
        if prev:
            for j in range(4): wr.faces.new((prev[j], prev[(j + 1) % 4], cur[(j + 1) % 4], cur[j]))
        else: wr.faces.new(cur)
        prev = cur
    wr.faces.new(prev[::-1])
wrap = finish("Wrap", wr, "Wrap", 60)

for o in (parts["Slab"], parts["SlabEdge"], ember, iron, wrap):
    o.data.validate(); o.data.calc_loop_triangles(); vs = [v.co for v in o.data.vertices]
    lo = [min(v[i] for v in vs) for i in range(3)]; hi = [max(v[i] for v in vs) for i in range(3)]
    print("PART", o.name, "tris", len(o.data.loop_triangles), "center", [round((a + b) / 2, 4) for a, b in zip(lo, hi)], "size", [round(b - a, 3) for a, b in zip(lo, hi)])
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "pedang_raksasa.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "pedang_raksasa.glb"), export_format="GLB", export_yup=True, export_cameras=False, export_lights=False)

# --- Pratinjau (tidak ikut tersimpan)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.cycles.use_denoising = True
sc.world = sc.world or bpy.data.worlds.new("W"); sc.world.use_nodes = True
sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.12, .13, .16, 1)
for loc, e, sz in (((6, 5, 8), 900, 4), ((7, -6, 2), 600, 5), ((3, 1, -3), 200, 3)):
    l = bpy.data.lights.new("L", "AREA"); l.energy = e; l.size = sz; lo = bpy.data.objects.new("L", l); sc.collection.objects.link(lo)
    lo.location = loc; lo.rotation_euler = (Vector((0, 0, 3)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
cam = bpy.data.objects.new("C", bpy.data.cameras.new("C")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
def shot(name, pos, tgt, scale, w, h):
    cam.location = pos; cam.data.ortho_scale = scale; cam.rotation_euler = (Vector(tgt) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.filepath = os.path.join(OUT, name); bpy.ops.render.render(write_still=True)
shot("preview_full.png", (12, 3, 4), (0, 0, 2.4), 10, 480, 1000)
shot("preview_guard.png", (9, 4.5, 3), (0, 0, .9), 4.2, 800, 750)
