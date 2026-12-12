# Base comum dos modelos do Colete 1 Milhão (copiada do props_kit/pets do Kick a Ball e adaptada).
# Cada modelo é feito de peças simples agrupadas por PAPEL (Body, Icing, Stick, Eye...). No fim cada
# papel vira uma malha só, Grupo_Papel, com origem no chão no centro do modelo (0,0,0); o jogo pinta
# cada papel por código. Frente do modelo = -Y no Blender (o Roblox gira 180° ao importar).
# 1 unidade do Blender = 1 stud.
#   python3 <script>.py render <pasta> [Grupo ...]   -> folha <pasta>/C1M_<família>.png
#   python3 <script>.py export <arquivo.fbx> [Grupo ...]
# Variáveis: C1M_SAMPLES (amostras do Cycles, padrão 12), C1M_SCALE (0.5 = prévia rápida).
import sys, math, os
import bpy, bmesh
from mathutils import Vector, Matrix, Euler

C = bpy.context
D = bpy.data

MAX_ROLE_TRIS = 2500
MAX_MODEL_TRIS = 5000
PREVIEW_COPY = "/home/claude/gdev-specs/previews/colete-1-milhao"


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def tris_of(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def _apply_mod(o, mod):
    C.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=mod.name)


def round_edges(o, width, segs=1, angle=None):
    """Bisel com normais endurecidas: faces grandes lisas e quinas arredondadas."""
    for p in o.data.polygons:
        p.use_smooth = width > 0
    if width > 0:
        m = o.modifiers.new("b", "BEVEL")
        m.width = width
        m.segments = segs
        if angle:
            m.limit_method = "ANGLE"
            m.angle_limit = math.radians(angle)
        else:
            m.limit_method = "NONE"
        m.harden_normals = True
        m.use_clamp_overlap = True
        _apply_mod(o, m)
    return o


def smooth_by_angle(o, deg=40):
    for p in o.data.polygons:
        p.use_smooth = True
    o.data.set_sharp_from_angle(angle=math.radians(deg))
    return o


def flat(o):
    for p in o.data.polygons:
        p.use_smooth = False
    return o


def _new_obj(name, bm):
    me = D.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = D.objects.new(name, me)
    C.collection.objects.link(o)
    return o


def _track(d, up):
    d = d.normalized()
    up = Vector(up)
    x = up.cross(d)
    if x.length < 1e-6:
        x = Vector((1, 0, 0))
    x.normalize()
    y = d.cross(x)
    return Matrix((x, y, d)).transposed().to_quaternion()


class Model:
    """Junta peças por papel. Tudo é modelado em volta da origem do grupo."""

    def __init__(self, group):
        self.group = group
        self.parts = {}

    def add(self, role, o):
        o.name = f"{self.group}_{role}_part"
        self.parts.setdefault(role, []).append(o)
        return o

    # ------------------------------------------------ primitivas
    def box(self, role, size, loc, bevel=0.1, rot=(0, 0, 0), segs=1):
        bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
        o = C.active_object
        o.scale = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        bevel = min(bevel, min(size) * 0.45)
        round_edges(o, bevel, segs)
        return self.add(role, o)

    def cyl(self, role, r, depth, loc, rot=(0, 0, 0), bevel=0.05, verts=16, r2=None, segs=1):
        """Cilindro (ou tronco de cone com r2) com as bordas das tampas arredondadas."""
        if r2 is None:
            bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
        else:
            bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
        o = C.active_object
        bevel = min(bevel, depth * 0.45, r * 0.45)
        round_edges(o, bevel, segs, angle=40)
        smooth_by_angle(o, 50)
        return self.add(role, o)

    def ball(self, role, size, loc, seg=12, ring=8, rot=(0, 0, 0)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=ring, radius=0.5, location=loc, rotation=rot)
        o = C.active_object
        o.scale = size if hasattr(size, "__len__") else (size, size, size)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        for p in o.data.polygons:
            p.use_smooth = True
        return self.add(role, o)

    def ico(self, role, r, loc, sub=1, rot=(0, 0, 0), scale=(1, 1, 1), smooth=True):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=r, location=loc, rotation=rot)
        o = C.active_object
        o.scale = scale
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        for p in o.data.polygons:
            p.use_smooth = smooth
        return self.add(role, o)

    def torus(self, role, R, r, loc, rot=(0, 0, 0), maj=16, mn=6, scale=(1, 1, 1)):
        bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=maj, minor_segments=mn, location=loc, rotation=rot)
        o = C.active_object
        o.scale = scale
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        for p in o.data.polygons:
            p.use_smooth = True
        return self.add(role, o)

    def bar(self, role, a, b, r, verts=8, caps=True, r2=None):
        """Tubo reto (ou cônico com r2) de a até b."""
        a, b = Vector(a), Vector(b)
        d = b - a
        if r2 is None:
            bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=d.length,
                                                end_fill_type="NGON" if caps else "NOTHING", location=(a + b) / 2)
        else:
            bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=d.length,
                                            end_fill_type="NGON" if caps else "NOTHING", location=(a + b) / 2)
        o = C.active_object
        o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
        smooth_by_angle(o, 50)
        return self.add(role, o)

    def tube(self, role, pts, r, verts=6, closed=False, caps=True):
        """Tubo que segue uma lista de pontos (bengala, alça, fita). Devolve o objeto."""
        pts = [Vector(p) for p in pts]
        bm = bmesh.new()
        rings = []
        n = len(pts)
        prev_x = None
        for i, p in enumerate(pts):
            if closed:
                t = pts[(i + 1) % n] - pts[i - 1]
            else:
                t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
            t.normalize()
            ref = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
            x = (prev_x - t * prev_x.dot(t)) if prev_x is not None else ref.cross(t)
            x.normalize()
            prev_x = x
            y = t.cross(x)
            rr = r(i / max(n - 1, 1)) if callable(r) else r
            rings.append([bm.verts.new(p + (x * math.cos(a) + y * math.sin(a)) * rr)
                          for a in [k / verts * math.tau for k in range(verts)]])
        segs = range(n) if closed else range(n - 1)
        for i in segs:
            r1, r2 = rings[i], rings[(i + 1) % n]
            for k in range(verts):
                j = (k + 1) % verts
                bm.faces.new((r1[k], r1[j], r2[j], r2[k]))
        if caps and not closed:
            bm.faces.new(list(reversed(rings[0])))
            bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        o = _new_obj("tube", bm)
        smooth_by_angle(o, 60)
        return self.add(role, o)

    def lathe(self, role, profile, loc=(0, 0, 0), steps=16, rot=(0, 0, 0), sharp=40, scale=(1, 1, 1)):
        """Gira um perfil [(raio, z), ...] em volta de Z. Raio 0 no começo/fim fecha a ponta."""
        bm = bmesh.new()
        vs = [bm.verts.new((r, 0, z)) for r, z in profile]
        for v1, v2 in zip(vs, vs[1:]):
            bm.edges.new((v1, v2))
        bmesh.ops.spin(bm, geom=bm.verts[:] + bm.edges[:], cent=(0, 0, 0), axis=(0, 0, 1),
                       angle=math.tau, steps=steps, use_merge=True)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        for v in bm.verts:
            v.co = Vector((v.co.x * scale[0], v.co.y * scale[1], v.co.z * scale[2]))
        o = _new_obj("lathe", bm)
        o.location = loc
        o.rotation_euler = rot
        smooth_by_angle(o, sharp)
        return self.add(role, o)

    def prism(self, role, pts2d, z0, z1, bevel=0.06, segs=1, loc=(0, 0, 0), rot=(0, 0, 0)):
        """Extruda um polígono 2D (x, y) de z0 a z1, com bisel. Depois posiciona/gira."""
        bm = bmesh.new()
        lo = [bm.verts.new((x, y, z0)) for x, y in pts2d]
        hi = [bm.verts.new((x, y, z1)) for x, y in pts2d]
        n = len(pts2d)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
        bm.faces.new(list(reversed(lo)))
        bm.faces.new(hi)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        o = _new_obj("prism", bm)
        o.location = loc
        o.rotation_euler = rot
        round_edges(o, bevel, segs, angle=30)
        if bevel <= 0:
            smooth_by_angle(o, 50)
        return self.add(role, o)

    def plate(self, role, pts2d, thick, loc, rot=(math.pi / 2, 0, 0), bevel=0.05, segs=1):
        """Placa de contorno 2D (x, z) em pé, virada pra frente (-Y)."""
        return self.prism(role, pts2d, -thick / 2, thick / 2, bevel, segs, loc=loc, rot=rot)

    def text(self, role, s, size, depth, loc, rot=(math.pi / 2, 0, 0), font="Inter-Black", bevel=0.04, align="CENTER", offset=0.0, fit=None):
        """Letreiro 3D: texto extrudado, de pé e virado pra frente (-Y)."""
        cu = D.curves.new("txt", "FONT")
        cu.body = s
        path = f"/usr/share/fonts/opentype/inter/{font}.otf"
        if os.path.exists(path):
            cu.font = D.fonts.load(path, check_existing=True)
        cu.size = size
        cu.extrude = depth / 2
        cu.bevel_depth = bevel
        cu.bevel_resolution = 0
        cu.resolution_u = 3
        cu.align_x = align
        cu.align_y = "BOTTOM_BASELINE"
        cu.offset = offset
        o = D.objects.new("txt", cu)
        C.collection.objects.link(o)
        o.location = loc
        o.rotation_euler = rot
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        C.view_layer.objects.active = o
        bpy.ops.object.convert(target="MESH")
        o = C.active_object
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
        bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(2), verts=bm.verts[:], edges=bm.edges[:])
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bm.to_mesh(o.data)
        bm.free()
        flat(o)
        if fit:  # encolhe pra caber na largura fit (só no eixo X local do texto)
            xs = [v.co.x for v in o.data.vertices]
            w = max(xs) - min(xs)
            if w > fit:
                for v in o.data.vertices:
                    v.co.x *= fit / w
        return self.add(role, o)

    def ribbon(self, role, pts, width, normal=(0, -1, 0), thick=0.0):
        """Fita chata (2 lados) seguindo pontos num plano; normal = pra onde a face olha."""
        pts = [Vector(p) for p in pts]
        nrm = Vector(normal).normalized()
        bm = bmesh.new()
        a, b = [], []
        for i, p in enumerate(pts):
            t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            side = t.cross(nrm).normalized() * (width / 2)
            a.append(bm.verts.new(p + side))
            b.append(bm.verts.new(p - side))
        for i in range(len(pts) - 1):
            bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
        o = _new_obj("ribbon", bm)
        if thick:
            m = o.modifiers.new("s", "SOLIDIFY")
            m.thickness = thick
            m.offset = 0
            _apply_mod(o, m)
        flat(o)
        return self.add(role, o)

    # ------------------------------------------------ montar
    def build(self, max_role=MAX_ROLE_TRIS):
        out = {}
        for role, objs in self.parts.items():
            bpy.ops.object.select_all(action="DESELECT")
            for o in objs:
                o.select_set(True)
            C.view_layer.objects.active = objs[0]
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
            if len(objs) > 1:
                bpy.ops.object.join()
            o = C.active_object
            name = f"{self.group}_{role}"
            o.name = name
            o.data.name = name
            o.data.materials.clear()
            t = tris_of(o)
            if t > max_role:
                print(f"  ! {name}: {t} tris, simplificando com DECIMATE")
                mod = o.modifiers.new("d", "DECIMATE")
                mod.ratio = max_role / t * 0.97
                _apply_mod(o, mod)
            out[role] = o
        self.parts = {}
        return out


# ---------------------------------------------------------------- rostinho (pets)

def face(m, cx, y, z, w=0.42, eye=0.34, style="happy", depth=0.16):
    """Olhos grandes com brilho, bochechas e boca na frente (-Y) do ponto (cx, y, z).
    style: happy, angry, closed, wink, boo, derp, smirk, nervous.
    Papéis: Eye (escuro), Shine (branco), Blush (rosa), Mouth (escuro), Brow (escuro), Tongue."""
    for s in (-1, 1):
        ex = cx + s * w
        if style == "closed" or (style == "wink" and s > 0):  # olhinho fechado (arco)
            k0 = 0 if style == "closed" else 1
            arc = [(ex + math.cos(a) * eye * 0.5, y - 0.02, z + (math.sin(a) * eye * 0.32) * (1 if k0 else -1) - eye * 0.1)
                   for a in [k / 6 * math.pi for k in range(7)]]
            m.tube("Eye", arc, 0.05 * eye / 0.34, verts=5)
            continue
        e = eye
        if style == "derp":
            e = eye * (1.3 if s > 0 else 0.75)
        m.ball("Eye", (e, depth, e * 1.3), (ex, y, z), 12, 8)
        m.ball("Shine", (e * 0.38, 0.08, e * 0.38), (ex + e * 0.17, y - depth * 0.42, z + e * 0.3), 8, 5)
        if style == "angry":
            m.box("Brow", (eye * 1.3, 0.12, 0.13), (ex - s * 0.02, y - 0.05, z + eye * 0.9), 0.03,
                  rot=(0, s * math.radians(24), 0))
        if style == "nervous":
            m.box("Brow", (eye * 1.1, 0.1, 0.09), (ex, y - 0.05, z + eye * 0.95), 0.03,
                  rot=(0, -s * math.radians(20), 0))
    for s in (-1, 1):
        m.ball("Blush", (0.28 * eye / 0.34, 0.06, 0.16 * eye / 0.34), (cx + s * (w + eye * 0.85), y + 0.02, z - eye * 0.62), 8, 5)
    mz = z - eye * 0.8
    k = eye / 0.34
    if style in ("happy", "closed", "wink"):
        arc = [(cx + math.cos(a) * 0.17 * k, y - 0.03, mz + math.sin(a) * 0.13 * k) for a in [math.pi * 1.1 + i / 6 * math.pi * 0.8 for i in range(7)]]
        m.tube("Mouth", arc, 0.045 * k, verts=5)
    elif style in ("angry", "nervous"):
        if style == "nervous":
            arc = [(cx + (i - 3) * 0.06 * k, y - 0.03, mz - 0.05 * k + (0.03 * k if i % 2 else -0.03 * k)) for i in range(7)]
        else:
            arc = [(cx + math.cos(a) * 0.17 * k, y - 0.03, mz - 0.12 * k + math.sin(a) * 0.1 * k) for a in [math.pi * 0.1 + i / 6 * math.pi * 0.8 for i in range(7)]]
        m.tube("Mouth", arc, 0.045 * k, verts=5)
    elif style in ("boo", "derp"):
        m.ball("Mouth", (0.26 * k, 0.12, 0.3 * k), (cx, y + 0.02, mz - 0.04 * k), 10, 6)
        if style == "derp":
            m.ball("Tongue", (0.2 * k, 0.14, 0.26 * k), (cx + 0.06 * k, y - 0.05, mz - 0.2 * k), 10, 6)
    elif style == "smirk":
        arc = [(cx + 0.02 + i * 0.055 * k, y - 0.03, mz + 0.022 * k * i * i / 6) for i in range(-3, 5)]
        m.tube("Mouth", arc, 0.045 * k, verts=5)


def carve(o, cutters):
    """Morde a peça o: subtrai esferas [(centro, raio), ...] (mordida, marca de dente)."""
    for c, r in cutters:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=r, location=c)
        cut = C.active_object
        mod = o.modifiers.new("bite", "BOOLEAN")
        mod.operation = "DIFFERENCE"
        mod.object = cut
        mod.solver = "EXACT"
        _apply_mod(o, mod)
        D.objects.remove(cut, do_unlink=True)
    return o


def sparkle(m, role, loc, s=0.18, rot=(0, 0, 0)):
    """Estrelinha de 4 pontas (brilho de item raro)."""
    pts = []
    for k in range(8):
        a = k / 8 * math.tau
        r = s if k % 2 == 0 else s * 0.32
        pts.append((math.cos(a) * r, math.sin(a) * r))
    return m.plate(role, pts, s * 0.25, loc, rot=(math.pi / 2 + rot[0], rot[1], rot[2]), bevel=0)


def star_pts(r_out, r_in, n=5, phase=math.pi / 2):
    return [((r_out if k % 2 == 0 else r_in) * math.cos(phase + k * math.pi / n),
             (r_out if k % 2 == 0 else r_in) * math.sin(phase + k * math.pi / n)) for k in range(2 * n)]


# ---------------------------------------------------------------- render da folha

BG = (0xF1, 0xEC, 0xF4)


def _lin(c):
    c = c / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


GLASS_ROLES = ("Glass", "Wrap")
GLOW_ROLES = ("Glow", "Lamp", "Shine", "Bulb")


def srgb_mat(name, rgb, role=""):
    m = D.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    lin = (*[_lin(c) for c in rgb], 1)
    b.inputs["Base Color"].default_value = lin
    b.inputs["Roughness"].default_value = 0.42
    if role in GLOW_ROLES:
        b.inputs["Emission Color"].default_value = lin
        b.inputs["Emission Strength"].default_value = 1.2 if role == "Shine" else 2.2
    if role in GLASS_ROLES:
        b.inputs["Roughness"].default_value = 0.08
        b.inputs["Alpha"].default_value = 0.45
    if role in ("Gold", "Metal", "Foil"):
        b.inputs["Metallic"].default_value = 0.8
        b.inputs["Roughness"].default_value = 0.28
    return m


def scene_setup():
    sc = C.scene
    sc.render.engine = "CYCLES"  # EEVEE/Workbench precisam de GPU: aqui só tem CPU
    sc.cycles.device = "CPU"
    sc.cycles.samples = int(os.environ.get("C1M_SAMPLES", "12"))
    sc.cycles.max_bounces = 4
    sc.cycles.transparent_max_bounces = 6
    sc.cycles.use_denoising = True
    sc.render.threads_mode = "FIXED"
    sc.render.threads = 2
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    w = D.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.86, 0.84, 0.95, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    bpy.ops.object.light_add(type="SUN")
    sun = C.active_object
    sun.data.energy = 3.0
    sun.data.angle = math.radians(10)
    sun.rotation_euler = Euler((math.radians(36), math.radians(6), math.radians(-30)))
    bpy.ops.object.light_add(type="SUN")
    fill = C.active_object
    fill.data.energy = 0.8
    fill.data.color = (1.0, 0.9, 0.95)
    fill.rotation_euler = Euler((math.radians(65), 0, math.radians(-140)))
    bpy.ops.object.camera_add()
    cam = C.active_object
    sc.camera = cam
    return cam


def _fit_camera(cam, objs, aspect, margin=1.08, pad_top=0.0, pad_bottom=0.0):
    C.view_layer.update()
    inv = cam.matrix_world.inverted()
    us, vs = [], []
    for o in objs:
        mw = o.matrix_world
        for v in o.data.vertices:
            p = inv @ (mw @ v.co)
            us.append(p.x / -p.z)
            vs.append(p.y / -p.z)
    vmin, vmax = min(vs), max(vs)
    span = vmax - vmin
    vs = [vmin - span * pad_bottom, vmax + span * pad_top]
    uc, vc = (max(us) + min(us)) / 2, (max(vs) + min(vs)) / 2
    hu, hv = (max(us) - min(us)) / 2, (max(vs) - min(vs)) / 2
    S = 36.0
    cam.data.sensor_fit = "HORIZONTAL"
    cam.data.sensor_width = S
    half = max(hu * margin, hv * margin * aspect)
    f = (S / 2) / half
    cam.data.lens = f
    cam.data.shift_x = uc / (S / f)
    cam.data.shift_y = vc / (S / f)


def render_sheet(builders, colors, out_png, title=None, res=(1600, 900), view=(0.0, -1.0, 0.45), yaw=-25,
                 gap=0.22, yaws=None, scales=None, subtitle=None):
    """builders: lista de (grupo, função(Model)). colors: {grupo: {papel: rgb}} com '*' de padrão."""
    reset()
    cam = scene_setup()
    sc = C.scene
    sc.render.resolution_x, sc.render.resolution_y = res
    built = []
    for group, fn in builders:
        m = Model(group)
        fn(m)
        parts = m.build()
        tot = sum(tris_of(o) for o in parts.values())
        for o in parts.values():
            o.rotation_euler.z = math.radians((yaws or {}).get(group, yaw))
            s_ = (scales or {}).get(group, 1.0)
            o.scale = (s_, s_, s_)
        built.append((group, parts, tot))
    C.view_layer.update()
    widths = []
    for group, parts, _ in built:
        xs = [(o.matrix_world @ Vector(c)).x for o in parts.values() for c in o.bound_box]
        widths.append((min(xs), max(xs)))
    span = max(b - a for a, b in widths)
    x = 0.0
    centers = []
    for (group, parts, tot), (a, b) in zip(built, widths):
        off = x - a
        for role, o in parts.items():
            o.location.x += off
            col = colors.get(group, {}).get(role) or colors.get("*", {}).get(role) or (200, 200, 200)
            o.data.materials.append(srgb_mat(f"{group}_{role}_m", col, role))
        ys = [(o.matrix_world @ Vector(c)).y for o in parts.values() for c in o.bound_box]
        s_ = (scales or {}).get(group, 1.0)
        label = group
        for pre in ("Candy_", "Pet_", "Bag_", "Egg_", "Digit_"):
            if group.startswith(pre) and group != "Candy_" and "_" in group:
                label = group[len(pre):]
                break
        sub = f"{tot} tris" + ("" if s_ == 1.0 else f" · ampliado {s_:g}x")
        centers.append((label, sub, off + (a + b) / 2, min(ys)))
        x += (b - a) + span * gap
    total = x - span * gap
    for o in D.objects:
        if o.type == "MESH":
            o.location.x -= total / 2
    centers = [(g, s, c - total / 2, y) for g, s, c, y in centers]
    objs = [o for o in D.objects if o.type == "MESH"]
    zs = [(o.matrix_world @ Vector(c)).z for o in objs for c in o.bound_box]
    height = max(zs)
    size = max(total, height)
    target = Vector((0, 0, height * 0.45))
    d = Vector(view).normalized()
    cam.location = target + d * (size * 3.0)
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = size * 10
    _fit_camera(cam, objs, res[0] / res[1], margin=1.1, pad_top=0.14, pad_bottom=0.14)
    bpy.ops.mesh.primitive_plane_add(size=size * 6, location=(0, 0, 0))
    g = C.active_object
    g.is_shadow_catcher = True
    sc.render.filepath = out_png
    bpy.ops.render.render(write_still=True)
    _composite(out_png, cam, centers, title, subtitle)
    print("sheet", out_png)


def _composite(path, cam, centers, title, subtitle):
    from PIL import Image, ImageDraw, ImageFont
    from bpy_extras.object_utils import world_to_camera_view

    img = Image.open(path).convert("RGBA")
    W, H = img.size
    bg = Image.new("RGBA", img.size, BG + (255,))
    # leve degradê de cima pra baixo
    top, bot = (250, 247, 252), (233, 226, 240)
    dr0 = ImageDraw.Draw(bg)
    for yy in range(H):
        t = yy / H
        dr0.line([(0, yy), (W, yy)], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bot)) + (255,))
    bg.alpha_composite(img)
    dr = ImageDraw.Draw(bg)
    try:
        f = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Bold.otf", int(H * 0.024))
        fs = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Medium.otf", int(H * 0.018))
        ft = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Black.otf", int(H * 0.036))
    except Exception:
        f = fs = ft = ImageFont.load_default()
    for g, sub, cx, y in centers:
        p = world_to_camera_view(C.scene, cam, Vector((cx, y, 0)))
        px, py = p.x * W, (1 - p.y) * H
        py = min(py + H * 0.03, H * 0.93)
        tw = dr.textlength(g, font=f)
        dr.text((px - tw / 2, py), g, font=f, fill=(70, 62, 96))
        tw = dr.textlength(sub, font=fs)
        dr.text((px - tw / 2, py + H * 0.03), sub, font=fs, fill=(130, 122, 150))
    if title:
        dr.text((W * 0.025, H * 0.03), title, font=ft, fill=(52, 40, 78))
    if subtitle:
        dr.text((W * 0.025, H * 0.03 + H * 0.05), subtitle, font=fs, fill=(120, 110, 140))
    bg.convert("RGB").save(path)


# ---------------------------------------------------------------- exportar

def build_all(builders, verbose=True):
    """Monta os grupos na cena atual e devolve [(grupo, total_tris)]."""
    report = []
    for group, fn in builders:
        m = Model(group)
        fn(m)
        parts = m.build()
        tot = 0
        for role, o in parts.items():
            t = tris_of(o)
            tot += t
            if verbose:
                print(f"  {o.name:34s} {t:6d} tris")
        report.append((group, tot))
    return report


def export_fbx(builders, path, limit=MAX_MODEL_TRIS):
    reset()
    rep = build_all(builders)
    for group, tot in rep:
        flag = "" if tot <= limit else f"  (ACIMA DE {limit})"
        print(f"{group:34s} {tot:6d} tris total{flag}")
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=False, object_types={"MESH"}, apply_scale_options="FBX_SCALE_ALL")
    print("exported", path, sum(t for _, t in rep), "tris")


def main(builders, colors, family, title, limit=MAX_MODEL_TRIS, **sheet):
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if not args:
        return
    action, out = args[0], args[1]
    only = args[2:]
    sel = [b for b in builders if not only or b[0] in only]
    if action == "render":
        os.makedirs(out, exist_ok=True)
        k = float(os.environ.get("C1M_SCALE", "1"))
        png = os.path.join(out, f"C1M_{family}.png")
        render_sheet(sel, colors, png, title=title, res=(int(1600 * k), int(900 * k)), **sheet)
        if os.path.isdir(os.path.dirname(PREVIEW_COPY)) and k == 1:
            import shutil
            os.makedirs(PREVIEW_COPY, exist_ok=True)
            shutil.copy(png, PREVIEW_COPY)
    elif action == "export":
        os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
        export_fbx(sel, out, limit)
