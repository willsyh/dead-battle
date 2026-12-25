# Jalankan: blender --background --factory-startup --python build_hammer.py -- <folder_output>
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

C = 1.85                                                                # tinggi pusat kepala palu
def octo(y, x, z, cut=.3):                                             # penampang segi delapan tegak lurus sumbu Y
    k = 1 - cut
    return [(x * i, y, C + z * j) for i, j in ((1, k), (k, 1), (-k, 1), (-1, k), (-1, -k), (-k, -1), (k, -1), (1, -k))]
def head(bm):
    half = [(0, .5, .5), (.5, .5, .5), (.56, .6, .59), (1.02, .64, .63), (1.2, .5, .49)]
    loft(bm, [octo(-y, x, z) for y, x, z in half[::-1]] + [octo(y, x, z) for y, x, z in half[1:]])
piece("HammerHead", material("Steel", (126, 134, 148), 1, .32), head, 25)
def trim(bm):
    for s in (1, -1):
        for y0, y1 in ((.6, .72), (.9, .97)):                          # gelang di kedua ujung kepala
            loft(bm, [octo(s * y0, .655, .645), octo(s * (y0 + .02), .69, .68), octo(s * (y1 - .02), .69, .68), octo(s * y1, .655, .645)])
    tube(bm, [(0, 0, z) for z in (1.02, 1.08, 1.2, 1.3, 1.4)], [.12, .2, .17, .26, .3], 8)       # leher
    tube(bm, [(0, 0, z) for z in (2.3, 2.42, 2.5, 2.62)], [.3, .26, .14, .03], 8)                # mahkota
    tube(bm, [(0, 0, z) for z in (-.78, -.7, -.58, -.5)], [.08, .17, .17, .1], 8)                # pommel
    for s in (1, -1):                                                 # jalinan simpul di badan kepala
        for p in (0, math.pi):
            tube(bm, [(s * .52, -.46 + .92 * i / 24, C - .36 + .05 * math.sin(6 * math.pi * i / 24 + p)) for i in range(25)], [.028] * 25, 5)
            tube(bm, [(s * .52, -.46 + .92 * i / 24, C + .36 + .05 * math.sin(6 * math.pi * i / 24 + p)) for i in range(25)], [.028] * 25, 5)
piece("HammerTrim", material("Bronze", (206, 158, 78), 1, .3), trim, 35)
def rune(bm):
    for s in (1, -1):
        x = s * .515                                                  # rune petir di sisi kepala
        tube(bm, [(x, .1, C + .27), (x, -.12, C + .02), (x, .1, C + .02), (x, -.1, C - .27)], [.03, .04, .04, .012], 5)
        for q in (1, -1):
            tube(bm, [(x, q * .2, C + .17), (x, q * .38, C), (x, q * .2, C - .17)], [.018, .03, .018], 5)
        pts = [V((x_, s * 1.203, z_)) for x_, _, z_ in octo(0, .34, .33)]                       # cincin di muka pukul
        for i in range(8):
            u, w = pts[i], pts[(i + 1) % 8]; n = (w - u).cross(V((0, 1, 0))).normalized() * .028; d = V((0, .028, 0))
            loft(bm, [[q + n + d, q - n + d, q - n - d, q + n - d] for q in (u, w)])
    for z in (.92, .99): tube(bm, [(0, 0, z - .015), (0, 0, z + .015)], [.125, .125], 12)
piece("HammerRune", material("Rune", (120, 214, 255), 0, .3, 3), rune, 20)
def grip(bm):
    n = 90; tube(bm, [(0, 0, -.52 + 1.6 * i / n) for i in range(n + 1)], [.098 + .012 * ((i * 13 / n) % 1) for i in range(n + 1)], 12)
    pts = [(0, .16 * math.sin(q), -.98 + .24 * math.cos(q)) for q in (2 * math.pi * i / 20 for i in range(21))]   # tali pergelangan
    for i in range(20): tube(bm, [pts[i], pts[i + 1]], [.03, .03], 6)
piece("HammerGrip", material("Leather", (78, 48, 32), 0, .8), grip, 50)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "palu_petir.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "palu_petir.glb"), export_format="GLB", export_yup=True)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.cycles.use_denoising = True
sc.world = sc.world or bpy.data.worlds.new("W"); sc.world.use_nodes = True; sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.25, .28, .34, 1)
for loc, e in (((6, 4, 7), 700), ((6, -6, 2), 500), ((3, 1, -3), 150)):
    l = bpy.data.lights.new("L", "AREA"); l.energy = e; l.size = 3; q = bpy.data.objects.new("L", l); sc.collection.objects.link(q); q.location = loc; q.rotation_euler = (V((0, 0, 2)) - V(loc)).to_track_quat("-Z", "Y").to_euler()
cam = bpy.data.objects.new("C", bpy.data.cameras.new("C")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
for name, pos, tgt, sc_, w, h in (("preview_full", (12, 3, 4), (0, 0, .85), 4.4, 420, 900), ("preview_guard", (8, 3.5, 2.5), (0, 0, 1.7), 3, 800, 900)):
    cam.location = pos; cam.data.ortho_scale = sc_; cam.rotation_euler = (V(tgt) - V(pos)).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.filepath = os.path.join(OUT, name + ".png"); bpy.ops.render.render(write_still=True)
