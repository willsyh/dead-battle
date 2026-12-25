# Jalankan: blender --background --factory-startup --python build_knightsword.py -- <folder_output>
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

BASE, TIP = .62, 5.75
def width(z):
    t = (z - BASE) / (TIP - BASE)
    return .155 - .05 * t if t < .86 else .112 * (1 - ((t - .86) / .14) ** 1.6) + .002
def blade(bm):
    rings = []
    for i in range(31):
        z = BASE + (TIP - BASE) * i / 30; w = width(z); f = max(0, min(1, (3.9 - z) / .5)); t = .052 - .02 * (z - BASE) / (TIP - BASE); t = min(t, w * .55)
        g = t * (1 - .55 * f)                                          # alur tengah (fuller)
        rings.append([(0, w, z), (t, w * .42, z), (g, w * .2, z), (g, -w * .2, z), (t, -w * .42, z), (0, -w, z), (-t, -w * .42, z), (-g, -w * .2, z), (-g, w * .2, z), (-t, w * .42, z)])
    loft(bm, rings)
piece("KnightBlade", material("Silver", (214, 224, 238), 1, .16), blade, 20)
def rune(bm):
    for s in (1, -1):
        zs = [.95 + i * .1 for i in range(28)]
        for i, z in enumerate(zs):
            if i % 7 == 6: continue
            h, w = .042, .011 if i % 7 not in (0, 5) else .02
            t = .052 - .02 * (z - BASE) / (TIP - BASE); x = s * (t * .45 + .004)
            loft(bm, [[(x - s * .012, -w, z - h), (x + s * .006, -w, z - h), (x + s * .006, w, z - h), (x - s * .012, w, z - h)], [(x - s * .012, -w, z + h), (x + s * .006, -w, z + h), (x + s * .006, w, z + h), (x - s * .012, w, z + h)]])
    for s in (1, -1): gem(bm, (s * .1, 0, .5), .05, .085, .13)
    gem(bm, (0, 0, -.79), .06, .06, .075)
piece("KnightRune", material("Rune", (90, 190, 255), 0, .3, 3), rune, 10)
def guard(bm):
    for s in (1, -1):                                                 # sayap pelindung melengkung
        pts = [(0, s * (.04 + .74 * a), .5 + .05 * math.sin(a * math.pi) - .0 + .3 * a ** 2.4) for a in (i / 12 for i in range(13))]
        tube(bm, pts, [.085 - .055 * (i / 12) for i in range(13)], 8, .8)
        pts = [(0, s * (.12 + .44 * a), .44 - .2 * a ** 1.5) for a in (i / 8 for i in range(9))]
        tube(bm, pts, [.05 - .038 * (i / 8) for i in range(9)], 8, .8)
        gem(bm, (0, s * .79, .83), .05, .05, .07)
    loft(bm, [[(sx * x, sy * y, z) for sx, sy in ((1, .4), (.5, 1), (-.5, 1), (-1, .4), (-1, -.4), (-.5, -1), (.5, -1), (1, -.4))] for z, x, y in ((.3, .07, .09), (.38, .1, .13), (.55, .105, .19), (.72, .075, .15), (.92, .045, .02))])
    tube(bm, [(0, 0, z) for z in (-.5, -.54, -.6, -.68, -.74, -.78)], [.07, .105, .12, .11, .08, .04], 12)
    for z in (-.18, .06): tube(bm, [(0, 0, z - .02), (0, 0, z + .02)], [.092, .092], 12)
piece("KnightGuard", material("Gold", (222, 184, 108), 1, .25), guard)
def grip(bm):
    n = 60; tube(bm, [(0, 0, -.52 + .84 * i / n) for i in range(n + 1)], [.066 + .012 * math.sin(math.pi * i / n) + .009 * ((i * 11 / n) % 1) for i in range(n + 1)], 12)
piece("KnightGrip", material("Leather", (28, 44, 92), 0, .8), grip, 60)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "pedang_ksatria.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "pedang_ksatria.glb"), export_format="GLB", export_yup=True)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.cycles.use_denoising = True
sc.world = sc.world or bpy.data.worlds.new("W"); sc.world.use_nodes = True; sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.25, .28, .34, 1)
for loc, e in (((6, 4, 7), 700), ((6, -6, 2), 500), ((3, 1, -3), 150)):
    l = bpy.data.lights.new("L", "AREA"); l.energy = e; l.size = 3; q = bpy.data.objects.new("L", l); sc.collection.objects.link(q); q.location = loc; q.rotation_euler = (V((0, 0, 2)) - V(loc)).to_track_quat("-Z", "Y").to_euler()
cam = bpy.data.objects.new("C", bpy.data.cameras.new("C")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
for name, pos, tgt, sc_, w, h in (("preview_full", (12, 3, 4), (0, 0, 2.5), 7, 420, 900), ("preview_guard", (8, 3.5, 2.5), (0, 0, .35), 2.6, 800, 900)):
    cam.location = pos; cam.data.ortho_scale = sc_; cam.rotation_euler = (V(tgt) - V(pos)).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.filepath = os.path.join(OUT, name + ".png"); bpy.ops.render.render(write_still=True)
