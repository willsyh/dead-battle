# Jalankan: blender --background --factory-startup --python build_rapier.py -- <folder_output>
# 1 unit = 1 stud. Panjang = +Z, mata pedang = +Y/-Y, tebal = X. Titik nol = genggaman tangan kanan.
import bpy, bmesh, math, sys, os
from mathutils import Vector as V, Matrix
OUT = sys.argv[sys.argv.index("--") + 1]
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
lin = lambda c: c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
def material(name, rgb, metal, rough, glow=0):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; col = (*[lin(v / 255) for v in rgb], 1)
    b.inputs["Base Color"].default_value = col; b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rough
    if glow: b.inputs["Emission Color"].default_value = col; b.inputs["Emission Strength"].default_value = glow
    return m
def piece(name, mat, make, smooth=35):
    bm = bmesh.new(); make(bm); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    for p in me.polygons: p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(smooth))
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); me.validate(); me.calc_loop_triangles()
    vs = [v.co for v in me.vertices]; lo = [min(v[i] for v in vs) for i in range(3)]; hi = [max(v[i] for v in vs) for i in range(3)]; c = [(a + b) / 2 for a, b in zip(lo, hi)]
    print("PART", name, "tris", len(me.loop_triangles), "roblox", [round(v, 4) for v in (-c[0], c[2], c[1])], "size", [round(b - a, 3) for a, b in zip(lo, hi)])
def loft(bm, rings):
    rings = [[bm.verts.new(p) for p in r] for r in rings]; n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for k in range(n): bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
def tube(bm, pts, radii, sides=10, flat=1.0):
    rings = []; pts = [V(p) for p in pts]
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); s = V((1, 0, 0)); n = d.cross(s).normalized()
        rings.append([p + (s * math.cos(a) * flat + n * math.sin(a)) * radii[i] for a in (2 * math.pi * k / sides for k in range(sides))])
    loft(bm, rings)
def gem(bm, c, sx, sy, sz):
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1, matrix=Matrix.Translation(c) @ Matrix.Diagonal((sx, sy, sz, 1)))

BASE, TIP = .5, 6.25
def half(z):
    a = (z - BASE) / (TIP - BASE)
    return (.062 - .036 * a) * min(1, (1 - a) / .03 + .04)
def blade(bm):                                                         # penampang belah ketupat, setipis jarum
    rings = []
    for i in range(41):
        z = BASE + (TIP - BASE) * i / 40; w = half(z); d = w * .62
        rings.append([(0, w, z), (d * .55, w * .3, z), (d, 0, z), (d * .55, -w * .3, z), (0, -w, z), (-d * .55, -w * .3, z), (-d, 0, z), (-d * .55, w * .3, z)])
    loft(bm, rings)
piece("RapierBlade", material("Silver", (226, 226, 240), 1, .12), blade, 18)
def bowl(bm, center, radius, depth, thick, open_down=True, n=28, m=9):   # mangkuk: cembung ke arah bilah, terbuka ke tangan
    prof = []
    for i in range(m + 1):
        a = math.pi / 2 * i / m; prof.append((max(.03, radius * math.sin(a)), center + depth * math.cos(a)))
    inner = [(max(.02, r - thick), z - thick * .9) for r, z in reversed(prof)]
    prof += inner
    rings = [[(r * math.cos(2 * math.pi * k / n), r * math.sin(2 * math.pi * k / n), z) for k in range(n)] for r, z in prof]
    vs = [[bm.verts.new(p) for p in r] for r in rings]
    for p, q in zip(vs, vs[1:]):
        for k in range(n): bm.faces.new((p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]))
def ringz(bm, z, r, w, n=28):
    pts = [(r * math.cos(2 * math.pi * k / n), r * math.sin(2 * math.pi * k / n), z) for k in range(n)]
    vs = []
    for k in range(n):
        c = V(pts[k]); o = V((c.x, c.y, 0)).normalized()
        vs.append([bm.verts.new(c + (o * math.cos(q) + V((0, 0, 1)) * math.sin(q)) * w) for q in (2 * math.pi * j / 6 for j in range(6))])
    for k in range(n):
        for j in range(6): bm.faces.new((vs[k][j], vs[(k + 1) % n][j], vs[(k + 1) % n][(j + 1) % 6], vs[k][(j + 1) % 6]))
def guard(bm):
    bowl(bm, .3, .43, .24, .022)
    ringz(bm, .3, .425, .028); ringz(bm, .47, .3, .014)
    for s in (1, -1):                                                 # palang lurus tipis
        tube(bm, [(0, s * (.05 + .7 * i / 8), .2) for i in range(9)], [.03 - .008 * (i / 8) for i in range(9)], 8)
        gem(bm, (0, s * .79, .2), .05, .05, .05)
    pts = [(0, .42 * math.sin(a) ** .8 if a < math.pi / 2 else .42 * max(0, math.sin(a)) ** .6, -.24 + .54 * math.cos(a)) for a in (.02 + (math.pi - .06) * i / 20 for i in range(21))]
    tube(bm, [(0, -y, z) for _, y, z in pts], [.026] * 21, 8)          # busur pelindung jari
    tube(bm, [(0, 0, z) for z in (.42, .5, .58, .7)], [.1, .085, .06, .035], 10)
    tube(bm, [(0, 0, z) for z in (-.66, -.7, -.76, -.84, -.9, -.93)], [.05, .09, .105, .09, .055, .02], 12)
    for z in (-.62, .16): tube(bm, [(0, 0, z - .02), (0, 0, z + .02)], [.082, .082], 12)
piece("RapierGuard", material("Dark silver", (156, 150, 176), 1, .2), guard, 40)
def glow(bm):
    for k in range(5):                                                 # permata mengelilingi mangkuk
        a = 2 * math.pi * k / 5 + .3; gem(bm, (.31 * math.cos(a), .31 * math.sin(a), .485), .035, .035, .05)
    for s in (1, -1):                                                 # garis kilat di pangkal bilah
        pts = [(s * (half(z) * .62 + .004), y, z) for z, y in ((.72, 0), (.95, .016), (1.0, -.016), (1.3, .014), (1.36, -.014), (1.7, .01), (1.76, -.01), (2.3, 0))]
        tube(bm, pts, [.01, .013, .013, .012, .012, .01, .01, .003], 4)
    ringz(bm, -.79, .108, .012, 16)
piece("RapierGlow", material("Glow", (178, 110, 255), 0, .3, 3), glow, 10)
def grip(bm):
    n = 70; tube(bm, [(0, 0, -.66 + .84 * i / n) for i in range(n + 1)], [.058 + .014 * math.sin(math.pi * i / n) + .007 * ((i * 16 / n) % 1) for i in range(n + 1)], 12)
piece("RapierGrip", material("Leather", (34, 26, 48), 0, .8), grip, 60)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "rapier.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "rapier.glb"), export_format="GLB", export_yup=True)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.cycles.use_denoising = True
sc.world = sc.world or bpy.data.worlds.new("W"); sc.world.use_nodes = True; sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.25, .28, .34, 1)
for loc, e in (((6, 4, 7), 700), ((6, -6, 2), 500), ((3, 1, -3), 150)):
    l = bpy.data.lights.new("L", "AREA"); l.energy = e; l.size = 3; q = bpy.data.objects.new("L", l); sc.collection.objects.link(q); q.location = loc; q.rotation_euler = (V((0, 0, 2)) - V(loc)).to_track_quat("-Z", "Y").to_euler()
cam = bpy.data.objects.new("C", bpy.data.cameras.new("C")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
for name, pos, tgt, sc_, w, h in (("preview_full", (12, 3, 4), (0, 0, 2.6), 7.8, 420, 900), ("preview_guard", (8, 3.5, 2.5), (0, 0, .1), 2.5, 800, 900)):
    cam.location = pos; cam.data.ortho_scale = sc_; cam.rotation_euler = (V(tgt) - V(pos)).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.filepath = os.path.join(OUT, name + ".png"); bpy.ops.render.render(write_still=True)
