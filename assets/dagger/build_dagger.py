# Jalankan: blender --background --factory-startup --python build_dagger.py -- <folder_output>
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

BASE, TIP = .42, 3.05
def spine(t): return -.15 - .07 * math.sin(math.pi * t) + .36 * t ** 2.3
def width(t): return .33 * (1 + .22 * math.sin(math.pi * t)) * (1 - t ** 3.2) + .004
def at(t): return BASE + (TIP - BASE) * t
def body(bm):                                                          # badan bilah gelap dengan punggung tebal
    rings = []
    for i in range(29):
        t = i / 28; z, s, w = at(t), spine(t), width(t); d = .05 * (1 - .6 * t)
        if .12 < t < .42 and i % 2 == 0: s += .035; w -= .035          # gerigi di punggung
        rings.append([(d * .5, s, z), (d, s + w * .2, z), (d * .9, s + w * .64, z), (-d * .9, s + w * .64, z), (-d, s + w * .2, z), (-d * .5, s, z)])
    loft(bm, rings)
piece("DaggerBlade", material("Dark steel", (44, 52, 58), 1, .3), body, 25)
def edge(bm):
    rings = []
    for i in range(29):
        t = i / 28; z, s, w = at(t), spine(t), width(t); d = .05 * (1 - .6 * t) * .9
        rings.append([(d, s + w * .62, z), (d * .55, s + w * .82, z), (0, s + w, z), (-d * .55, s + w * .82, z), (-d, s + w * .62, z)])
    loft(bm, rings)
piece("DaggerEdge", material("Edge", (206, 222, 220), 1, .12), edge, 25)
def glow(bm):
    for s in (1, -1):
        pts = []
        for i in range(15):
            t = .06 + .6 * i / 14; pts.append((s * (.05 * (1 - .6 * t) + .003), spine(t) + width(t) * .4, at(t)))
        tube(bm, pts, [.004] + [.02] * 12 + [.012, .003], 4)
        gem(bm, (s * .085, 0, .33), .04, .07, .09)
piece("DaggerGlow", material("Glow", (40, 240, 150), 0, .3, 3), glow, 10)
def metal(bm):
    for s in (1, -1):                                                 # tanduk pelindung
        tube(bm, [(0, s * (.04 + .3 * q), .32 + s * .0 + .22 * q ** 2) for q in (i / 8 for i in range(9))], [.075 - .06 * (i / 8) for i in range(9)], 8, .85)
    loft(bm, [[(sx * x, sy * y, z) for sx, sy in ((1, .4), (.5, 1), (-.5, 1), (-1, .4), (-1, -.4), (-.5, -1), (.5, -1), (1, -.4))] for z, x, y in ((.2, .07, .08), (.28, .09, .14), (.4, .085, .17), (.56, .05, .1))])
    n, m = 24, 8; vs = []                                             # pommel cincin
    for k in range(n):
        q = 2 * math.pi * k / n; c = V((0, math.cos(q), math.sin(q)))
        vs.append([bm.verts.new(V((0, 0, -.72)) + c * (.15 + .038 * math.cos(p)) + V((1, 0, 0)) * .038 * math.sin(p)) for p in (2 * math.pi * j / m for j in range(m))])
    for k in range(n):
        for j in range(m): bm.faces.new((vs[k][j], vs[(k + 1) % n][j], vs[(k + 1) % n][(j + 1) % m], vs[k][(j + 1) % m]))
    tube(bm, [(0, 0, -.6), (0, 0, -.5)], [.05, .085], 10)
piece("DaggerMetal", material("Gunmetal", (70, 78, 84), 1, .3), metal, 40)
def grip(bm):
    n = 60; tube(bm, [(0, 0, -.52 + .76 * i / n) for i in range(n + 1)], [.068 + .014 * math.sin(math.pi * i / n) + .009 * ((i * 9 / n) % 1) for i in range(n + 1)], 12)
piece("DaggerGrip", material("Wrap", (22, 34, 32), 0, .85), grip, 60)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "belati.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "belati.glb"), export_format="GLB", export_yup=True)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.cycles.use_denoising = True
sc.world = sc.world or bpy.data.worlds.new("W"); sc.world.use_nodes = True; sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.25, .28, .34, 1)
for loc, e in (((6, 4, 7), 700), ((6, -6, 2), 500), ((3, 1, -3), 150)):
    l = bpy.data.lights.new("L", "AREA"); l.energy = e; l.size = 3; q = bpy.data.objects.new("L", l); sc.collection.objects.link(q); q.location = loc; q.rotation_euler = (V((0, 0, 2)) - V(loc)).to_track_quat("-Z", "Y").to_euler()
cam = bpy.data.objects.new("C", bpy.data.cameras.new("C")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
for name, pos, tgt, sc_, w, h in (("preview_full", (12, 3, 4), (0, 0, 1.1), 4.6, 420, 900), ("preview_guard", (8, 3.5, 2.5), (0, .1, .35), 2.6, 800, 900)):
    cam.location = pos; cam.data.ortho_scale = sc_; cam.rotation_euler = (V(tgt) - V(pos)).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.filepath = os.path.join(OUT, name + ".png"); bpy.ops.render.render(write_still=True)
