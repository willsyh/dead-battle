# Membuat aset VFX finisher: goresan kuas (mesh) dan langit lukisan (6 sisi skybox).
# blender --background --factory-startup --python build_vfx.py -- <folder keluaran> [mesh|sky]
import bpy, bmesh, math, random, sys, os
from mathutils import Vector as V, noise

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT, MODE = ARGS[0], (ARGS[1] if len(ARGS) > 1 else "all")
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


# ---------- goresan kuas ----------
def wob(x, s, seed):
    return noise.noise(V((x * s, seed * 7.3, seed * 1.7)))


def ribbon(bm, path, width, seed, rag=.35, u0=0.0, u1=1.0, shift=0.0, n=48, thick=.05):
    """Pita bergerigi di bidang XZ: tepinya sobek seperti kuas kering, tebalnya tipis di Y."""
    rings = []
    for i in range(n + 1):
        u = u0 + (u1 - u0) * i / n
        p, q = path(u), path(min(1.02, u + .01))
        d = (q - p).normalized(); s = V((-d.z, 0, d.x))
        w = width((i / n))
        a = w * (1 + rag * (wob(u, 9, seed) + .7 * wob(u, 31, seed + 3)))
        b = w * (1 + rag * (wob(u, 9, seed + 9) + .7 * wob(u, 31, seed + 5)))
        c = p + s * shift
        rings.append([c + s * a, c + V((0, thick * w, 0)), c - s * b, c - V((0, thick * w, 0))])
    vs = [[bm.verts.new(p) for p in r] for r in rings]
    for r0, r1 in zip(vs, vs[1:]):
        for k in range(4):
            bm.faces.new((r0[k], r0[(k + 1) % 4], r1[(k + 1) % 4], r1[k]))
    bm.faces.new(vs[0][::-1]); bm.faces.new(vs[-1])


def blob(bm, center, along, across, seed, angle=0.0, n=26, thick=.06):
    ca, sa = math.cos(angle), math.sin(angle); ring = []
    for i in range(n):
        q = 2 * math.pi * i / n
        r = 1 + .55 * noise.noise(V((math.cos(q) * 1.7, math.sin(q) * 1.7, seed * 3.1)))
        x, z = math.cos(q) * along * r, math.sin(q) * across * r
        ring.append(bm.verts.new((center[0] + x * ca - z * sa, 0, center[1] + x * sa + z * ca)))
    t, b = bm.verts.new((center[0], thick * across, center[1])), bm.verts.new((center[0], -thick * across, center[1]))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((ring[i], ring[j], t)); bm.faces.new((ring[j], ring[i], b))


parts = []
def piece(name, build, color):
    bm = bmesh.new(); build(bm)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me); scene.collection.objects.link(ob)
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    e, o = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeOutputMaterial")
    e.inputs[0].default_value = (*color, 1); nt.links.new(e.outputs[0], o.inputs[0]); me.materials.append(m)
    c = [(min(v.co[k] for v in me.vertices) + max(v.co[k] for v in me.vertices)) / 2 for k in range(3)]
    s = [max(v.co[k] for v in me.vertices) - min(v.co[k] for v in me.vertices) for k in range(3)]
    me.calc_loop_triangles()
    print("PART", name, "tris", len(me.loop_triangles), "roblox", [round(v, 4) for v in (-c[0], c[2], c[1])], "size", [round(v, 3) for v in (s[0], s[2], s[1])])
    parts.append(ob)
    return ob


BLUE, WHITE, ORANGE = (.02, .12, .9), (.75, 1, 1), (1, .3, .03)
def arc(radius, sweep):                                                # busur di sekitar titik nol, ujung tajam
    return lambda u: V((math.sin((u - .5) * sweep) * radius, 0, math.cos((u - .5) * sweep) * radius))
def moon(peak, at=.62):                                                # lebar sabit: menebal lalu meruncing
    k = math.log(.5) / math.log(at)
    return lambda u: max(.002, peak * math.sin(math.pi * min(1, max(0, u)) ** k) ** 1.25)
def arcs(core, seed, sweep, width):
    def build(bm):
        a = arc(5, sweep)
        ribbon(bm, a, moon(width * (.52 if core else 1)), seed, .34 if core else .48, n=84)
        rng = random.Random(seed)
        for k in range(5 if core else 11):                              # helai kuas yang terlepas
            s = rng.uniform(.02, .55); e = s + rng.uniform(.2, .42)
            ribbon(bm, a, moon(rng.uniform(.05, .12) * (.7 if core else 1), .5), seed + k + 1, .5, s, e,
                   rng.choice((-1, 1)) * width * rng.uniform(.7 if core else .9, 2.1), 26)
    return build
def lines(core, seed, bend, width, tail):
    path = lambda u: V(((u - .5) * 10, 0, bend * math.sin(u * math.pi)))
    def build(bm):
        ribbon(bm, path, moon(width * (.5 if core else 1), .4), seed, .5, n=70)
        rng = random.Random(seed)
        for k in range(tail // (2 if core else 1)):
            s = rng.uniform(.0, .6); e = min(1, s + rng.uniform(.25, .4))
            ribbon(bm, path, moon(rng.uniform(.04, .1), .5), seed + k + 1, .5, s, e, rng.choice((-1, 1)) * width * rng.uniform(.8, 1.9), 22)
    return build
def splash(seed, drops):
    def build(bm):
        rng = random.Random(seed); blob(bm, (0, 0), 4.6, .62, seed, n=56)
        for k in range(drops):
            x = rng.uniform(-5, 5); blob(bm, (x, rng.uniform(-1.9, 1.9)), rng.uniform(.5, 2.4), rng.uniform(.05, .2), seed + k, rng.uniform(-.07, .07), 18)
    return build
def streaks(bm):
    rng = random.Random(4)
    for k in range(7):
        x, z, l = rng.uniform(-1.6, 1.6), rng.uniform(-.5, .5), rng.uniform(4, 8); g = rng.uniform(-.05, .05)
        ribbon(bm, lambda u: V((x + (u - .5) * l, 0, z + g * (u - .5) * l)), moon(rng.uniform(.03, .085), .5), k, .25, n=14, thick=.5)
def chips(bm):
    rng = random.Random(9)
    for k in range(15): blob(bm, (rng.gauss(0, 1.3), rng.gauss(0, .6)), rng.uniform(.12, .34), rng.uniform(.05, .1), k, rng.uniform(.2, .9), 7, .8)
def ring(bm):
    rng = random.Random(6)
    for k in range(9):
        s = rng.uniform(0, .75); r = rng.uniform(4.2, 5.2)
        ribbon(bm, lambda u: V((math.sin(u * 2 * math.pi) * r, 0, math.cos(u * 2 * math.pi) * r)), moon(rng.uniform(.03, .1), .5), k, .3, s, s + rng.uniform(.12, .3), 0, 40, .4)
def star(core):
    def build(bm):
        rng = random.Random(12); n = 22; r = []
        for i in range(n * 2):
            q = math.pi * i / n + rng.uniform(-.05, .05); d = (rng.uniform(2.6, 5) if i % 2 == 0 else rng.uniform(.8, 1.3)) * (.6 if core else 1)
            r.append(bm.verts.new((math.cos(q) * d, 0, math.sin(q) * d)))
        t, b = bm.verts.new((0, .25, 0)), bm.verts.new((0, -.25, 0))
        for i in range(n * 2):
            j = (i + 1) % (n * 2); bm.faces.new((r[i], r[j], t)); bm.faces.new((r[j], r[i], b))
    return build


if MODE != "sky":
    for name, build, color in (
        ("VfxArcA", arcs(False, 3, 2.7, .62), BLUE), ("VfxArcACore", arcs(True, 3, 2.7, .62), WHITE),
        ("VfxArcB", arcs(False, 8, 4.0, .42), BLUE), ("VfxArcBCore", arcs(True, 8, 4.0, .42), WHITE),
        ("VfxLineA", lines(False, 5, .25, .3, 7), BLUE), ("VfxLineACore", lines(True, 5, .25, .3, 7), WHITE),
        ("VfxLineB", lines(False, 11, 1.1, .46, 10), BLUE), ("VfxLineBCore", lines(True, 11, 1.1, .46, 10), WHITE),
        ("VfxSplashA", splash(2, 16), BLUE), ("VfxSplashB", splash(7, 24), WHITE),
        ("VfxStreaks", streaks, ORANGE), ("VfxChips", chips, (1, .6, .2)), ("VfxRing", ring, WHITE),
        ("VfxStar", star(False), BLUE), ("VfxStarCore", star(True), WHITE)):
        piece(name, build, color)
    # Lembar pratinjau.
    for i, ob in enumerate(parts): ob.location = ((i % 4) * 13, 0, -(i // 4) * 11)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scene.collection.objects.link(cam); scene.camera = cam
    cam.data.type, cam.data.ortho_scale = "ORTHO", 54
    cam.location, cam.rotation_euler = (19.5, -60, -16), (math.pi / 2, 0, 0)
    world = bpy.data.worlds.new("w"); scene.world = world; world.use_nodes = True; world.node_tree.nodes["Background"].inputs[0].default_value = (.02, .02, .05, 1)
    scene.render.engine = "BLENDER_EEVEE"; scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = 1200, 1000
    scene.render.filepath = os.path.join(OUT, "preview_goresan.png"); bpy.ops.render.render(write_still=True)
    for ob in parts: ob.location = (0, 0, 0)
    bpy.data.objects.remove(cam)


# ---------- langit lukisan ----------
def sky():
    for ob in list(scene.collection.objects): bpy.data.objects.remove(ob)
    rng = random.Random(21)
    sun = V((.62, .3, .72)).normalized()
    mat = bpy.data.materials.new("Awan"); mat.use_nodes = True
    nt = mat.node_tree; nt.nodes.clear(); N, L = nt.nodes.new, nt.links.new
    geo = N("ShaderNodeNewGeometry"); dot = N("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"; dot.inputs[1].default_value = sun
    grain = N("ShaderNodeTexNoise"); grain.inputs["Scale"].default_value = .55; grain.inputs["Detail"].default_value = 5; grain.inputs["Distortion"].default_value = 1.6
    L(geo.outputs["Position"], grain.inputs["Vector"]); L(geo.outputs["Normal"], dot.inputs[0])
    add = N("ShaderNodeMath"); add.operation = "MULTIPLY_ADD"; add.inputs[1].default_value = .95; add.inputs[2].default_value = -.45; L(grain.outputs[0], add.inputs[0])
    tot = N("ShaderNodeMath"); L(dot.outputs["Value"], tot.inputs[0]); L(add.outputs[0], tot.inputs[1])
    ramp = N("ShaderNodeValToRGB"); el = ramp.color_ramp.elements
    el[0].position, el[0].color = 0, (.03, .14, .62, 1); el[1].position, el[1].color = 1, (1, 1, 1, 1)
    for p, c in ((.24, (.05, .24, .78, 1)), (.29, (.12, .44, .9, 1)), (.45, (.2, .6, .95, 1)), (.5, (.45, .84, .97, 1)), (.63, (.62, .93, .98, 1)), (.67, (.95, 1, 1, 1))):
        e = ramp.color_ramp.elements.new(p); e.color = c
    half = N("ShaderNodeMath"); half.operation = "MULTIPLY_ADD"; half.inputs[1].default_value = .5; half.inputs[2].default_value = .5
    L(tot.outputs[0], half.inputs[0]); L(half.outputs[0], ramp.inputs[0])
    # Kaki awan larut ke kabut cakrawala.
    sep = N("ShaderNodeSeparateXYZ"); L(geo.outputs["Position"], sep.inputs[0])
    mist = N("ShaderNodeMapRange"); mist.inputs[1].default_value, mist.inputs[2].default_value = -1, 11; L(sep.outputs[2], mist.inputs[0])
    mix = N("ShaderNodeMix"); mix.data_type = "RGBA"; mix.inputs[6].default_value = (.05, .3, .9, 1); L(mist.outputs[0], mix.inputs[0]); L(ramp.outputs[0], mix.inputs[7])
    em, out = N("ShaderNodeEmission"), N("ShaderNodeOutputMaterial"); L(mix.outputs[2], em.inputs[0]); L(em.outputs[0], out.inputs[0])

    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=5, radius=1); ball = bpy.context.object.data; bpy.data.objects.remove(bpy.context.object)
    balls = []
    for k in range(6):                                                 # enam gumpal dasar, tepinya bergelombang
        me = ball.copy()
        for v in me.vertices:
            d = v.co.normalized(); q = d * 1.9 + V((k * 9, 0, 0))
            v.co = d * (1 + .3 * noise.noise(q) + .17 * abs(noise.noise(q * 2.4)) + .09 * abs(noise.noise(q * 5.5)) + .04 * noise.noise(q * 13))
        for p in me.polygons: p.use_smooth = True
        me.materials.append(mat); balls.append(me)
    def puff(x, y, z, r):
        ob = bpy.data.objects.new("p", rng.choice(balls)); scene.collection.objects.link(ob)
        ob.location, ob.scale = (x, y, z), (r, r, r * rng.uniform(.8, 1)); ob.rotation_euler = (0, 0, rng.uniform(0, 6.3))
    def bank(angle, dist, height, wide):
        height *= 1.22; wide *= 1.2
        c, s = math.cos(angle), math.sin(angle)
        for k in range(int(34 * wide / 24)):
            side = rng.gauss(0, .42) * wide; top = height * math.exp(-(side / (wide * .55)) ** 2) * rng.uniform(.2, 1)
            r = (1 - .55 * top / height) * height * rng.uniform(.17, .3); d = dist + rng.uniform(-4, 4)
            puff(c * d - s * side, s * d + c * side, top - r * .3, r)
    for a, d, h, w in ((.25, 80, 40, 30), (1.15, 92, 18, 40), (1.95, 84, 34, 26), (2.85, 90, 22, 38), (3.6, 80, 42, 28), (4.45, 94, 17, 42), (5.25, 82, 30, 28), (5.95, 92, 20, 34)):
        bank(a, d, h, w)
    for k in range(26): bank(k * .2417, 104, rng.uniform(6, 11), 16)    # barisan awan jauh di cakrawala

    # Laut menutup kaki awan di bawah cakrawala.
    bpy.ops.mesh.primitive_circle_add(vertices=96, radius=900, fill_type="NGON", location=(0, 0, -.2)); sea = bpy.context.object
    sm = bpy.data.materials.new("Laut"); sm.use_nodes = True; st = sm.node_tree; st.nodes.clear()
    se, so = st.nodes.new("ShaderNodeEmission"), st.nodes.new("ShaderNodeOutputMaterial"); se.inputs[0].default_value = (.012, .08, .5, 1); st.links.new(se.outputs[0], so.inputs[0]); sea.data.materials.append(sm)

    world = bpy.data.worlds.new("Langit"); scene.world = world; world.use_nodes = True
    nt = world.node_tree; nt.nodes.clear(); N, L = nt.nodes.new, nt.links.new
    tc = N("ShaderNodeTexCoord"); sep = N("ShaderNodeSeparateXYZ"); L(tc.outputs["Generated"], sep.inputs[0])
    grad = N("ShaderNodeValToRGB"); el = grad.color_ramp.elements
    el[0].position, el[0].color = 0, (.01, .06, .42, 1); el[1].position, el[1].color = 1, (.005, .16, .68, 1)
    for p, c in ((.495, (.01, .08, .55, 1)), (.505, (.02, .2, .95, 1)), (.56, (.01, .42, .9, 1)), (.68, (.01, .68, .72, 1)), (.8, (.008, .4, .78, 1))):
        e = grad.color_ramp.elements.new(p); e.color = c
    m = N("ShaderNodeMath"); m.operation = "MULTIPLY_ADD"; m.inputs[1].default_value = .5; m.inputs[2].default_value = .5; L(sep.outputs[2], m.inputs[0]); L(m.outputs[0], grad.inputs[0])
    # Serabut awan tipis, hanya di ketinggian yang tidak menyentuh sisi atas kotak langit.
    mp = N("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (2.2, 2.2, 11); mp.inputs["Rotation"].default_value = (.12, .08, 0); L(tc.outputs["Generated"], mp.inputs[0])
    wisp = N("ShaderNodeTexNoise"); wisp.inputs["Scale"].default_value = 2.3; wisp.inputs["Detail"].default_value = 7; wisp.inputs["Distortion"].default_value = 1.1; L(mp.outputs[0], wisp.inputs["Vector"])
    cut = N("ShaderNodeValToRGB"); cut.color_ramp.elements[0].position, cut.color_ramp.elements[1].position = .565, .61; L(wisp.outputs[0], cut.inputs[0])
    band = N("ShaderNodeValToRGB"); be = band.color_ramp.elements; be[0].position, be[0].color = .08, (0, 0, 0, 1); be[1].position, be[1].color = .55, (0, 0, 0, 1)
    for p in (.2, .42): be.new(p).color = (1, 1, 1, 1)
    L(sep.outputs[2], band.inputs[0])
    mul = N("ShaderNodeMath"); mul.operation = "MULTIPLY"; L(cut.outputs[0], mul.inputs[0]); L(band.outputs[0], mul.inputs[1])
    mix = N("ShaderNodeMix"); mix.data_type = "RGBA"; mix.inputs[7].default_value = (.8, 1, 1, 1); L(mul.outputs[0], mix.inputs[0]); L(grad.outputs[0], mix.inputs[6])
    bg, out = N("ShaderNodeBackground"), N("ShaderNodeOutputWorld"); L(mix.outputs[2], bg.inputs[0]); L(bg.outputs[0], out.inputs[0])

    scene.render.engine = "BLENDER_EEVEE"; scene.eevee.taa_render_samples = 16
    scene.view_settings.view_transform = "Standard"; scene.render.image_settings.file_format = "PNG"
    scene.render.resolution_x = scene.render.resolution_y = 1024
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scene.collection.objects.link(cam); scene.camera = cam
    cam.data.angle, cam.data.clip_end, cam.location = math.pi / 2, 1000, (0, 0, 1)
    H = math.pi / 2
    for name, rot in (("S0", (H, 0, 0)), ("S1", (H, 0, H)), ("S2", (H, 0, 2 * H)), ("S3", (H, 0, 3 * H)), ("Up", (2 * H, 0, 0)), ("Dn", (0, 0, 0))):
        cam.rotation_euler = rot; scene.render.filepath = os.path.join(OUT, f"langit_{name}.png"); bpy.ops.render.render(write_still=True)


if MODE != "mesh":
    keep = [(o.name, o.data) for o in parts]; sky()
    for ob in list(scene.collection.objects): bpy.data.objects.remove(ob)
    parts = []
    for n, d in keep:
        ob = bpy.data.objects.new(n, d); scene.collection.objects.link(ob); parts.append(ob)

# ---------- ekspor (mesh saja; gambar langit diunggah terpisah) ----------
if MODE != "sky": bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "vfx_mewah.blend"))
if MODE != "sky": bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "vfx_mewah.glb"), export_format="GLB", export_yup=True)
