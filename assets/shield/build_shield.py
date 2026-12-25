# Jalankan: blender --background --factory-startup --python build_shield.py -- <folder_output>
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

LOW, TOP = -2.7, 2.15                                                  # ujung runcing bawah dan tepi atas
def half(z):                                                           # setengah lebar pada tinggi z
    if z < -.7: return 1.46 * (max(0, (z - LOW) / (-.7 - LOW)) ** .62) + .03
    return 1.49 + .09 * math.sin((z + .7) / 2.85 * math.pi)
def front(x, z): return .66 - .15 * x * x - .012 * z * z               # permukaan cembung
def peak(x): return .2 * (1 - abs(x) / 1.5)                            # tepi atas meninggi di tengah
def grid(z, x): return z + (peak(x) * max(0, (z - .8) / (TOP - .8)))
def panel(bm):
    rings = []
    for i in range(41):
        z = LOW + (TOP - LOW) * (i / 40); w = half(z); xs = [w * (k / 6 - 1) for k in range(13)]
        rings.append([(x, front(x, z), grid(z, x)) for x in xs] + [(x, front(x, z) - .1, grid(z, x)) for x in xs[::-1]])
    loft(bm, rings)
piece("ShieldPlate", material("Plate", (92, 100, 116), 1, .34), panel, 25)
def outline(s=1.0, n=26):                                              # garis tepi searah jarum jam
    zs = [LOW + (TOP - LOW) * i / n for i in range(n + 1)]
    right = [(half(z) * s, z) for z in zs]; top = [(half(TOP) * s * (1 - k / 4), TOP) for k in range(1, 8)]
    return right + top + [(-x, z) for x, z in right[::-1]]
def ribbon(bm, pts, wide, thick, closed=False, back=.07):                        # pita timbul di permukaan perisai
    n = len(pts)
    P = [V((x, front(x, z), grid(z, x))) for x, z in pts]; rings = []
    for i, p in enumerate(P):
        d = (P[(i + 1) % n if closed else min(i + 1, n - 1)] - P[(i - 1) % n if closed else max(i - 1, 0)]).normalized()
        o = V((.3 * p.x, 1, 0)).normalized(); s = d.cross(o).normalized() * wide
        rings.append([p + s + o * thick * .3, p + s * .6 + o * thick, p - s * .6 + o * thick, p - s + o * thick * .3, p - s - o * back, p + s - o * back])
    loft(bm, rings)
def trim(bm):
    ribbon(bm, outline(.985), .12, .1, back=.13); gem(bm, (0, front(0, LOW) - .02, LOW - .02), .17, .13, .26)
    ribbon(bm, [(0, LOW + .15 + (TOP - LOW - .2) * i / 20) for i in range(21)], .11, .09)                    # tulang tengah
    for s in (1, -1):
        ribbon(bm, [(s * (.16 + 1.22 * i / 8), 1.12 + .5 * i / 8) for i in range(9)], .07, .07)               # sayap atas
        ribbon(bm, [(s * (.16 + 1.22 * i / 8), .8 + .36 * i / 8) for i in range(9)], .05, .06)
        ribbon(bm, [(s * (.16 + 1.1 * i / 8), -1.05 + .55 * i / 8) for i in range(9)], .07, .07)              # sayap bawah
    c = [(math.cos(2 * math.pi * k / 8 + math.pi / 8), math.sin(2 * math.pi * k / 8 + math.pi / 8)) for k in range(8)]
    loft(bm, [[(x * r, y, z * r) for x, z in c] for y, r in ((.6, .56), (.78, .54), (.84, .42), (.74, .34))])   # umbo
    for x, z in [(s * 1.42, z) for s in (1, -1) for z in (-.6, .1, .8, 1.5)]: gem(bm, (x, front(x, z) + .1, grid(z, x)), .085, .07, .085)
piece("ShieldTrim", material("Gold", (214, 164, 74), 1, .28), trim, 35)
def glow(bm):
    gem(bm, (0, .82, 0), .3, .16, .3)
    for k in range(8):                                                 # pancaran matahari
        q = 2 * math.pi * k / 8 + math.pi / 8
        ribbon(bm, [(math.cos(q) * r, math.sin(q) * r) for r in (.62, .74, .92)], .05, .035)
    for s in (1, -1):
        ribbon(bm, [(s * (.2 + 1.1 * i / 8), 1.38 + .42 * i / 8) for i in range(9)], .025, .04)
        ribbon(bm, [(s * (.2 + .8 * i / 8), -1.4 + .42 * i / 8) for i in range(9)], .025, .04)
piece("ShieldGlow", material("Glow", (255, 206, 96), 0, .3, 3), glow, 20)
def grip(bm):
    n = 40; tube(bm, [(0, 0, -.55 + 1.1 * i / n) for i in range(n + 1)], [.09 + .01 * ((i * 8 / n) % 1) for i in range(n + 1)], 12)
    for z in (-.55, .55): tube(bm, [(0, 0, z), (0, .3, z * 1.12), (0, .6, z * 1.2)], [.11, .1, .13], 8)
piece("ShieldGrip", material("Leather", (70, 40, 30), 0, .8), grip, 50)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "tameng_besar.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "tameng_besar.glb"), export_format="GLB", export_yup=True)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.cycles.use_denoising = True
sc.world = sc.world or bpy.data.worlds.new("W"); sc.world.use_nodes = True; sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.25, .28, .34, 1)
for loc, e in (((6, 7, 7), 900), ((-6, 7, 2), 500), ((5, -7, 3), 500)):
    l = bpy.data.lights.new("L", "AREA"); l.energy = e; l.size = 3; q = bpy.data.objects.new("L", l); sc.collection.objects.link(q); q.location = loc; q.rotation_euler = (V((0, 0, 0)) - V(loc)).to_track_quat("-Z", "Y").to_euler()
cam = bpy.data.objects.new("C", bpy.data.cameras.new("C")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
for name, pos, tgt, sc_, w, h in (("preview_full", (5, 12, 3), (0, 0, -.2), 5.6, 620, 900), ("preview_guard", (7, -9, 3), (0, 0, -.2), 5.6, 600, 900)):
    cam.location = pos; cam.data.ortho_scale = sc_; cam.rotation_euler = (V(tgt) - V(pos)).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.filepath = os.path.join(OUT, name + ".png"); bpy.ops.render.render(write_still=True)
