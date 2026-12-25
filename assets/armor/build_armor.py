# Jalankan: blender --background --factory-startup --python build_armor.py -- <folder_output>
# Berserker Armor. Tiap potongan berpusat di bagian tubuh R15 yang dipasanginya (1 unit = 1 stud).
# Depan = -Y, atas = +Z, sisi kanan karakter = -X. Potongan lengan simetris depan-belakang
# supaya sisi kiri cukup diputar 180 derajat.
import bpy, bmesh, math, random, sys, os
from mathutils import Vector
OUT = sys.argv[sys.argv.index("--") + 1]
random.seed(3)
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
def lin(c): return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
def material(name, rgb, metal, rough, glow=0):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    col = (*[lin(v / 255) for v in rgb], 1)
    b.inputs["Base Color"].default_value = col; b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rough
    if glow: b.inputs["Emission Color"].default_value = col; b.inputs["Emission Strength"].default_value = glow
    return m
DARK = material("Dark", (34, 32, 40), .8, .42); GLOW = material("Glow", (230, 28, 20), 0, .5, 3); CLOTH = material("Cloth", (44, 12, 16), 0, .95)
V = Vector
def spow(v, p): return math.copysign(abs(v) ** p, v)
def loft(bm, secs, axis="z", sides=12, p=.75):
    """secs: (posisi, setengah lebar x, setengah lebar kedua, geser x, geser kedua)"""
    rings = []
    for s in secs:
        z, hx, hy = s[:3]; ox, oy = (s[3], s[4]) if len(s) > 3 else (0, 0); ring = []
        for k in range(sides):
            a = 2 * math.pi * (k + .5) / sides; x = ox + hx * spow(math.cos(a), p); y = oy + hy * spow(math.sin(a), p)
            ring.append(bm.verts.new((x, y, z) if axis == "z" else (x, z, y)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(sides): bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
def spike(bm, a, b, r, bend=(0, 0, 0), sides=5, n=4, flat=1.0, tip=.004):
    a, b, bend = V(a), V(b), V(bend); pts = [a.lerp(b, i / n) + bend * math.sin(math.pi * i / n) for i in range(n + 1)]
    side = (b - a).cross(V((1, .01, 0))); side = side.normalized() if side.length > .01 else V((0, 1, 0)); rings = []
    for i, q in enumerate(pts):
        d = (pts[min(i + 1, n)] - pts[max(i - 1, 0)]).normalized(); u = d.cross(side).normalized(); w = d.cross(u).normalized()
        rr = max(tip, r * (1 - (i / n) ** 1.3))
        rings.append([bm.verts.new(q + (u * math.cos(t) * flat + w * math.sin(t)) * rr) for t in (2 * math.pi * k / sides for k in range(sides))])
    for x, y in zip(rings, rings[1:]):
        for k in range(sides): bm.faces.new((x[k], x[(k + 1) % sides], y[(k + 1) % sides], y[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
def bar(bm, pts, r):
    pts = [V(q) for q in pts]
    for a, b in zip(pts, pts[1:]): spike(bm, a, b, r, sides=4, n=1, tip=r * .8)
PIECES = {}
def piece(name, mat, make):
    bm = bmesh.new(); make(bm); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); PIECES[name] = o
S2 = (1, -1)

def helm(bm):
    loft(bm, [(.74, .3, .26, 0, .1), (.55, .62, .5, 0, .16), (.1, .75, .56, 0, .2), (-.34, .73, .47, 0, .24), (-.62, .56, .29, 0, .2), (-.98, .36, .19, 0, .08), (-1.26, .17, .1, 0, 0)], "y")
    loft(bm, [(-.3, .8, .1, 0, .5), (-.62, .62, .1, 0, .43), (-.78, .3, .07, 0, .32)], "y")           # alis berat
    for s in S2:
        spike(bm, (s * .58, .1, .52), (s * .92, 1.25, 1.35), .2, (s * .16, 0, -.12), 6, 5)             # tanduk
        spike(bm, (s * .68, .2, .2), (s * 1.02, .95, .5), .15, (s * .06, 0, -.05))
        spike(bm, (s * .7, -.1, -.05), (s * .74, -.62, -.62), .2, (s * .07, 0, 0), flat=.5)           # pelindung pipi
        for i in range(5):                                                                             # taring atas
            y = -.55 - i * .15; x = s * (.5 - i * .083); spike(bm, (x, y, .0 - i * .012), (x * .92, y - .02, -.3 + (i % 2) * .09), .062, sides=4, n=2)
    for i in range(4): spike(bm, (0, -.28 + i * .28, .68 - i * .03), (0, .12 + i * .36, 1.02 - i * .1), .11, sides=4, flat=.5)
piece("Helm", DARK, helm)
def jaw(bm):
    loft(bm, [(.3, .62, .1, 0, -.42), (-.2, .64, .16, 0, -.55), (-.7, .4, .13, 0, -.55), (-1.08, .18, .08, 0, -.5)], "y")
    for s in S2:
        for i in range(4):
            y = -.5 - i * .16; x = s * (.45 - i * .085); spike(bm, (x, y, -.46), (x * .95, y - .02, -.2 - (i % 2) * .07), .058, sides=4, n=2)
        spike(bm, (s * .5, -.1, -.6), (s * .62, .3, -.92), .1)
piece("Jaw", DARK, jaw)
def helmglow(bm):
    for s in S2:
        bar(bm, [(s * .2, -.83, .3), (s * .42, -.71, .36), (s * .6, -.5, .5)], .062)
        bar(bm, [(s * .72, -.2, .3), (s * .76, .1, .36), (s * .68, .38, .3)], .026)
piece("HelmGlow", GLOW, helmglow)

def on_chest(x, z):
    t = [(-.92, .72, .55), (-.4, .84, .62), (.2, 1.0, .74), (.6, 1.02, .72), (.9, .7, .52)]
    for (z0, a0, b0), (z1, a1, b1) in zip(t, t[1:]):
        if z <= z1:
            f = (z - z0) / (z1 - z0); a, b = a0 + (a1 - a0) * f, b0 + (b1 - b0) * f; break
    return -b * (max(0, 1 - abs(x / a) ** 2.67)) ** .375
def chest(bm):
    loft(bm, [(-.92, .72, .55), (-.4, .84, .62), (.2, 1.0, .74), (.6, 1.02, .72), (.9, .7, .52)])
    loft(bm, [(.72, .56, .66), (1.0, .7, .72), (1.02, .58, .6)], sides=10)                              # kerah
    for s in S2:
        for i, z in enumerate((.42, .1, -.22, -.54)):                                                # rusuk
            pts = [(s * x, on_chest(x, z - (1 - x) * .2) - .03, z - (1 - x) * .2) for x in (.8, .55, .32, .13)]
            for j, (a, b) in enumerate(zip(pts, pts[1:])): spike(bm, a, b, .1 - .018 * j, sides=5, n=1, tip=.08 - .02 * j)
        for i in range(3): spike(bm, (s * .38, .6, .55 - i * .45), (s * .62, 1.12 - i * .1, .95 - i * .45), .13)
    for i in range(4): spike(bm, (0, -.7, .62 - i * .36), (0, -.93 + i * .03, .5 - i * .36), .11, sides=4, n=2)
piece("Chest", DARK, chest)
def chestglow(bm):
    for s in S2:
        for z in (.27, -.05, -.37): bar(bm, [(s * x, on_chest(x, z - (1 - x) * .2) - .012, z - (1 - x) * .2) for x in (.82, .6, .38, .12)], .034)
        bar(bm, [(s * .1, on_chest(.1, .55) - .01, .5), (s * .35, on_chest(.35, .66) - .01, .64), (s * .6, on_chest(.6, .68) - .01, .68)], .03)
piece("ChestGlow", GLOW, chestglow)
def cape(bm):
    cols, rows = 13, 9; g = {}
    ends = [random.uniform(.68, 1) for _ in range(cols)]
    for i in range(cols):
        for j in range(rows):
            u = i / (cols - 1) * 2 - 1; v = j / (rows - 1) * ends[i]
            x = u * (.85 + .62 * v); z = .82 - 3.5 * v; y = .72 + .75 * v ** .8 + .09 * math.sin(i * 1.9) * (.3 + v) - .22 * u * u
            g[i, j] = [bm.verts.new((x, y + d, z)) for d in (0, .05)]
    for i in range(cols - 1):
        for j in range(rows - 1):
            if (i * 7 + j * 3) % 11 == 0 and j > 4: continue
            q = [g[i, j], g[i + 1, j], g[i + 1, j + 1], g[i, j + 1]]
            bm.faces.new([w[0] for w in q]); bm.faces.new([w[1] for w in q][::-1])
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
piece("Cape", CLOTH, cape)
def pelvis(bm):
    loft(bm, [(-.3, .9, .56), (.02, .94, .6), (.34, .84, .54)])
    for y in S2:
        for x, ln, w in ((0, .95, .26), (.5, .7, .22), (-.5, .7, .22)): spike(bm, (x, y * .56, -.05), (x * 1.1, y * .74, -ln), w, (0, y * .06, 0), 4, 3, .3)
    for s in S2: spike(bm, (s * .88, 0, -.02), (s * 1.12, 0, -.82), .3, (s * .06, 0, 0), 4, 3, .3)
piece("Pelvis", DARK, pelvis)
def pauldron(bm):
    loft(bm, [(.72, .16, .2, -.1, 0), (.58, .44, .5, -.12, 0), (.24, .58, .66, -.16, 0), (.16, .46, .56, -.12, 0)], sides=10)
    loft(bm, [(.24, .42, .54, -.1, 0), (-.06, .5, .58, -.12, 0), (-.12, .38, .48, -.06, 0)], sides=10)
    loft(bm, [(.0, .34, .44), (-.34, .4, .48, -.03, 0), (-.56, .33, .42)], sides=10)
    spike(bm, (-.32, 0, .5), (-1.0, 0, 1.22), .22, (-.12, 0, -.08), 6, 5)
    for y in S2: spike(bm, (-.36, y * .36, .36), (-.95, y * .56, .82), .16, (-.08, 0, -.05))
    spike(bm, (-.4, 0, -.02), (-.88, 0, .22), .13)
piece("Pauldron", DARK, pauldron)
def gauntlet(bm):
    loft(bm, [(.52, .33, .34), (.4, .44, .44, -.02, 0), (.05, .4, .41), (-.5, .37, .38)], sides=10)
    loft(bm, [(-.22, .36, .37), (-.4, .46, .46), (-.52, .4, .41)], sides=10)
    for i in range(3): spike(bm, (-.34, 0, -.28 + i * .28), (-.86 + i * .06, 0, .22 + i * .3), .13, (-.05, 0, -.08), 4, 4, .45)
piece("Gauntlet", DARK, gauntlet)
def hand(bm):
    loft(bm, [(.5, .33, .35), (.2, .37, .39), (-.3, .39, .41), (-.5, .34, .36)], sides=10)
    for y in (-.27, -.09, .09, .27): spike(bm, (-.3, y, -.38), (-.2, y * 1.1, -.86), .085, (-.08, 0, 0), 4, 3)
piece("Hand", DARK, hand)
def thigh(bm):
    loft(bm, [(.55, .4, .41), (.35, .47, .48), (-.1, .44, .45), (-.6, .4, .41)], sides=10)
    loft(bm, [(.05, .42, .44), (-.14, .52, .53), (-.24, .43, .44)], sides=10)
piece("Thigh", DARK, thigh)
def shin(bm):
    loft(bm, [(.5, .38, .42), (.3, .45, .5), (-.1, .42, .47), (-.52, .39, .43)], sides=10)
    loft(bm, [(.62, .2, .2, 0, -.34), (.4, .34, .26, 0, -.36), (.16, .2, .18, 0, -.38)], sides=8)
    spike(bm, (0, -.5, .4), (0, -.98, .8), .15, (0, -.05, -.06))
    for s in S2: spike(bm, (s * .38, .05, .1), (s * .66, .28, .58), .12, flat=.5)
piece("Shin", DARK, shin)
def foot(bm):
    loft(bm, [(.6, .32, .24, 0, .02), (.2, .42, .34, 0, .0), (-.3, .45, .27, 0, -.06), (-.62, .4, .18, 0, -.14)], "y", 10)
    for x in (-.28, 0, .28): spike(bm, (x, -.52, -.12), (x * 1.15, -.98, -.27), .13, (0, 0, .07), 5, 3)
    spike(bm, (0, .5, .05), (0, .92, .3), .12)
piece("Foot", DARK, foot)

for n, o in PIECES.items():
    o.data.validate(); o.data.calc_loop_triangles(); vs = [v.co for v in o.data.vertices]
    lo = [min(v[i] for v in vs) for i in range(3)]; hi = [max(v[i] for v in vs) for i in range(3)]; c = [(a + b) / 2 for a, b in zip(lo, hi)]
    print("PART", n, "tris", len(o.data.loop_triangles), "roblox", [round(v, 4) for v in (-c[0], c[2], c[1])])
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "berserker_armor.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "berserker_armor.glb"), export_format="GLB", export_yup=True)

# --- Pratinjau: dirakit pada posisi tubuh avatar (tidak ikut tersimpan)
R = {"Head": (0, 1.35, -.02), "UpperTorso": (0, .02, -.06), "LowerTorso": (0, -.8, -.1), "UpperArm": (1.17, .17, -.06), "LowerArm": (1.27, -.39, -.02), "Hand": (1.36, -1.05, -.1), "UpperLeg": (.48, -1.45, -.1), "LowerLeg": (.62, -2.27, -.1), "Foot": (.67, -2.63, -.25)}
ON = {"Helm": "Head", "Jaw": "Head", "HelmGlow": "Head", "Chest": "UpperTorso", "ChestGlow": "UpperTorso", "Cape": "UpperTorso", "Pelvis": "LowerTorso", "Pauldron": "UpperArm", "Gauntlet": "LowerArm", "Hand": "Hand", "Thigh": "UpperLeg", "Shin": "LowerLeg", "Foot": "Foot"}
for n, o in PIECES.items():
    x, y, z = R[ON[n]]; o.location = (-x, z, y)
    if x:
        c = o.copy(); bpy.context.collection.objects.link(c); c.location = (x, z, y)
        if n in ("Pauldron", "Gauntlet", "Hand"): c.rotation_euler = (0, 0, math.pi)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.cycles.use_denoising = True
sc.world = sc.world or bpy.data.worlds.new("W"); sc.world.use_nodes = True; sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.2, .22, .26, 1)
for loc, e in (((-5, -6, 6), 900), ((6, -4, 3), 500), ((2, 7, 5), 700)):
    l = bpy.data.lights.new("L", "AREA"); l.energy = e; l.size = 3; lo = bpy.data.objects.new("L", l); sc.collection.objects.link(lo); lo.location = loc
    lo.rotation_euler = (-V(loc)).to_track_quat("-Z", "Y").to_euler()
cam = bpy.data.objects.new("C", bpy.data.cameras.new("C")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
sc.render.resolution_x, sc.render.resolution_y = 560, 700
for name, pos, tgt, scale in (("preview_front", (-4, -12, 1.5), (0, 0, -.2), 7), ("preview_back", (6, 11, 3), (0, .3, -.2), 7), ("preview_helm", (-7, -9, 2), (0, -.1, 1.3), 3.4)):
    cam.location = pos; cam.data.ortho_scale = scale; cam.rotation_euler = (V(tgt) - V(pos)).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.join(OUT, name + ".png"); bpy.ops.render.render(write_still=True)
