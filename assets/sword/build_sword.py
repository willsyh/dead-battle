# Jalankan: blender --background --factory-startup --python build_sword.py -- <folder_output>
# 1 unit = 1 stud. Panjang pedang = +Z, mata tajam = +Y, tebal = X. Titik nol = tengah gagang.
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix
OUT = sys.argv[sys.argv.index("--") + 1]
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
M = {
    "Blade": material("Blade", (52, 54, 64), .9, .38), "Edge": material("Edge", (190, 196, 208), 1, .22),
    "Glow": material("Glow", (255, 38, 44), 0, .5, 5), "Metal": material("Metal", (40, 36, 42), .9, .42),
    "Bone": material("Bone", (206, 196, 170), 0, .65), "Grip": material("Grip", (70, 28, 28), 0, .8),
}
def finish(name, bm, mat, smooth=0):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    me.materials.append(M[mat])
    if smooth:
        for p in me.polygons: p.use_smooth = True
        me.set_sharp_from_angle(angle=math.radians(smooth))
    return o
def join(name, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join()
    objs[0].name = name; objs[0].data.name = name; return objs[0]
def tube(bm, pts, radii, sides=8, flat=1.0, side=Vector((1, 0, 0))):
    """Tabung meruncing sepanjang titik di bidang Y-Z."""
    rings = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); n = d.cross(side).normalized()
        rings.append([bm.verts.new(p + (side * math.cos(a) * flat + n * math.sin(a)) * radii[i])
                      for a in (2 * math.pi * k / sides for k in range(sides))])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides): bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])

# --- Bilah: (z, tepi tajam +y, punggung -y, setengah tebal)
S = [(.86,.30,-.30,.085),(1.05,.34,-.33,.085),(1.2,.27,-.27,.08),(1.34,.29,-.42,.08),(1.44,.31,-.27,.08),
     (1.6,.33,-.28,.078),(1.74,.35,-.45,.078),(1.84,.36,-.29,.077),(2.0,.38,-.29,.076),(2.14,.39,-.44,.076),(2.24,.40,-.29,.075),
     (2.6,.42,-.27,.073),(3.0,.43,-.24,.07),(3.4,.43,-.19,.067),(3.8,.42,-.12,.063),(4.2,.40,-.02,.058),
     (4.5,.40,.07,.052),(4.72,.44,.05,.047),(4.86,.45,.13,.042),(5.1,.43,.24,.03),(5.38,.40,.385,.006)]
body, edge = bmesh.new(), bmesh.new()
rows = []
for z, f, b, t in S:
    w = f - b; bf = min(.15, w * .34); bb = min(.09, w * .22)
    rows.append([(0, f, z), (t, f - bf, z), (t, b + bb, z), (0, b, z), (-t, b + bb, z), (-t, f - bf, z)])
vb = [[body.verts.new(p) for p in r] for r in rows]; ve = [[edge.verts.new(p) for p in r] for r in rows]
for i in range(len(rows) - 1):
    for k in range(6):
        bm, v = (edge, ve) if k in (0, 5) else (body, vb)
        bm.faces.new((v[i][k], v[i][(k + 1) % 6], v[i + 1][(k + 1) % 6], v[i + 1][k]))
body.faces.new(vb[0]); body.faces.new(vb[-1][::-1])
bmesh.ops.delete(edge, geom=[v for v in edge.verts if not v.link_faces], context="VERTS")
blade = finish("Blade", body, "Blade"); edge = finish("Edge", edge, "Edge")

# --- Inti menyala dan rune di kedua sisi
def mid(z):
    for a, b in zip(S, S[1:]):
        if a[0] <= z <= b[0]:
            k = (z - a[0]) / (b[0] - a[0]); L = lambda i: a[i] + (b[i] - a[i]) * k
            # abaikan gerigi punggung supaya garis inti tetap mulus
            return .06 + max(0, z - 2.6) ** 2 * .03, L(3)
glow = bmesh.new()
def slab(poly):
    for s in (1, -1):
        lo = [glow.verts.new((s * (mid(z)[1] - .02), y, z)) for y, z in poly]
        hi = [glow.verts.new((s * (mid(z)[1] + .012), y, z)) for y, z in poly]
        glow.faces.new(hi); glow.faces.new(lo[::-1])
        for k in range(len(poly)): glow.faces.new((lo[k], lo[(k+1) % len(poly)], hi[(k+1) % len(poly)], hi[k]))
Z = [1.25 + i * .25 for i in range(12)]
for a, b in zip(Z, Z[1:]):
    wa, wb = [.045 * (1 - max(0, z - 3) / 1.3) + .004 for z in (a, b)]
    slab([(mid(a)[0] - wa, a), (mid(a)[0] + wa, a), (mid(b)[0] + wb, b), (mid(b)[0] - wb, b)])
for z in (1.62, 2.12, 2.62, 3.12):
    c = mid(z)[0]
    slab([(c + .04, z), (c + .17, z + .13), (c + .17, z + .20), (c + .04, z + .07)])
    slab([(c - .04, z), (c - .17, z + .13), (c - .17, z + .20), (c - .04, z + .07)])

# --- Gagang dengan lilitan
g = bmesh.new(); n = 57
tube(g, [Vector((0, 0, -.62 + 1.12 * i / (n - 1))) for i in range(n)],
     [.125 + .022 * abs(math.sin(math.pi * 7 * i / (n - 1))) for i in range(n)], 12)
grip = finish("Grip", g, "Grip", 50)

# --- Pelindung tangan: tanduk logam, kerah, dan duri pommel
m = bmesh.new()
for s in (1, -1):
    pts, rad = [], []
    for i in range(12):
        a = i / 11; pts.append(Vector((0, s * (.12 + 1.02 * math.sin(a * 1.45)), .62 - .14 * math.sin(a * math.pi) + .62 * a ** 2.4)))
        rad.append(.15 * (1 - a) ** .7 + .008)
    tube(m, pts, rad, 8, .8)
    tube(m, [Vector((0, s * .55, .5)), Vector((0, s * .66, .36)), Vector((0, s * .70, .2))], [.08, .05, .006], 6)
tube(m, [Vector((0, 0, z)) for z in (.46, .52, .6, .7)], [.15, .2, .2, .16], 12)
tube(m, [Vector((0, 0, z)) for z in (.74, .84, 1.0, 1.1)], [.2, .26, .2, .10], 6, .55)
tube(m, [Vector((0, 0, z)) for z in (-.56, -.62, -.7, -.74)], [.14, .19, .19, .13], 12)
for k in range(4):
    a = k * math.pi / 2 + math.pi / 4; q = Vector((math.cos(a), math.sin(a), 0))
    tube(m, [q * .13 + Vector((0, 0, -.7)), q * .2 + Vector((0, 0, -.84)), q * .16 + Vector((0, 0, -.98)), q * .03 + Vector((0, 0, -1.12))],
         [.05, .045, .03, .006], 6, 1, q.cross(Vector((0, 0, 1))))
guard = finish("Metal", m, "Metal", 35)
bmesh.ops.create_icosphere(glow, subdivisions=2, radius=.125, matrix=Matrix.Translation((0, 0, -.86)))

# --- Tengkorak di kedua sisi pelindung
def skull(s):
    b = bmesh.new(); bmesh.ops.create_uvsphere(b, u_segments=20, v_segments=14, radius=1)
    for v in b.verts:
        x, y, z = v.co
        if z < -.1: y *= 1 - .38 * min(1, (-z - .1) / .6)
        if z < -.55: z = -.55 + (z + .55) * .4
        v.co = (x * .2, y * .235, z * .27)
    o = finish("Skull", b, "Bone", 40)
    jaw = bmesh.new(); bmesh.ops.create_cube(jaw, size=1)
    for v in jaw.verts:
        t = .75 if v.co.z < 0 else 1
        v.co = (v.co.x * .22 + .06, v.co.y * .23 * t, v.co.z * .15 - .2)
    j = finish("Jaw", jaw, "Bone")
    cut = bmesh.new()
    for y in (.09, -.09):
        bmesh.ops.create_icosphere(cut, subdivisions=2, radius=1, matrix=Matrix.Translation((.19, y, -.0)) @ Matrix.Rotation(-.3 * (1 if y > 0 else -1), 4, "X") @ Matrix.Diagonal((.1, .064, .058, 1)))
    bmesh.ops.create_cone(cut, cap_ends=True, segments=3, radius1=.042, radius2=.042, depth=.2, matrix=Matrix.Translation((.17, 0, -.1)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Rotation(math.pi, 4, "Z"))
    c = finish("Cut", cut, "Bone")
    teeth = bmesh.new()
    for i in range(5):
        bmesh.ops.create_cube(teeth, size=1, matrix=Matrix.Translation((.19, (i - 2) * .042, -.2)) @ Matrix.Diagonal((.12, .009, .13, 1)))
    t = finish("Teeth", teeth, "Bone")
    for target, cutter in ((o, c), (j, t)):
        md = target.modifiers.new("b", "BOOLEAN"); md.object = cutter; md.operation = "DIFFERENCE"; md.solver = "EXACT"
        bpy.context.view_layer.objects.active = target; bpy.ops.object.modifier_apply(modifier="b"); bpy.data.objects.remove(cutter)
    o = join("Skull", [o, j])
    mat = Matrix.Translation((s * .1, 0, .66)) @ Matrix.Rotation(0 if s > 0 else math.pi, 4, "Z") @ Matrix.Diagonal((.82, 1.15, 1.15, 1))
    o.data.transform(mat)
    for y in (.09, -.09):
        bmesh.ops.create_icosphere(glow, subdivisions=1, radius=.036, matrix=mat @ Matrix.Translation((.155, y, 0)))
    return o
bone = join("Bone", [skull(1), skull(-1)])
core = finish("Glow", glow, "Glow")

objs = [blade, edge, core, guard, bone, grip]
info = {}
for o in objs:
    o.data.validate(); o.data.calc_loop_triangles()
    vs = [v.co for v in o.data.vertices]; lo = [min(v[i] for v in vs) for i in range(3)]; hi = [max(v[i] for v in vs) for i in range(3)]
    print("PART", o.name, "tris", len(o.data.loop_triangles), "min", [round(x, 3) for x in lo], "max", [round(x, 3) for x in hi])
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "pedang_reaper.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "pedang_reaper.glb"), export_format="GLB", export_yup=True, export_cameras=False, export_lights=False)

# --- Pratinjau (tidak ikut tersimpan di .blend/.glb)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.cycles.use_denoising = True
sc.world = sc.world or bpy.data.worlds.new("W"); sc.world.use_nodes = True
sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.10, .11, .14, 1)
for loc, e, sz in (((5, 4, 7), 500, 4), ((6, -5, 1), 350, 5), ((-4, 1, 5), 300, 3)):
    l = bpy.data.lights.new("L", "AREA"); l.energy = e; l.size = sz; lo = bpy.data.objects.new("L", l); sc.collection.objects.link(lo)
    lo.location = loc; lo.rotation_euler = (Vector((0, 0, 2)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
cam = bpy.data.objects.new("C", bpy.data.cameras.new("C")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
def shot(name, pos, tgt, scale, w, h):
    cam.location = pos; cam.data.ortho_scale = scale
    cam.rotation_euler = (Vector(tgt) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.filepath = os.path.join(OUT, name); bpy.ops.render.render(write_still=True)
shot("preview_full.png", (10, 2, 3), (0, 0, 2.1), 6.9, 520, 1100)
shot("preview_guard.png", (8, 3.5, 2.2), (0, 0, .5), 3.0, 900, 800)
