# Base comum dos modelos do Aspire o Oceano (copiada e adaptada do props_kit.py/pets.py do Kick a Ball).
# Cada modelo é feito de peças simples agrupadas por PAPEL (Body, Water, Metal, Glow...). No fim cada
# papel vira uma malha só, Grupo_Papel, e o jogo pinta cada papel por código (cores sugeridas no
# COLORS de cada script e no .colors.json que sai junto do FBX).
# Convenções: 1 unidade do Blender = 1 stud. Frente do modelo = -Y (o Roblox gira 180° ao importar).
# Cenário, pets e ovos: origem no chão no centro. Ferramentas: origem na empunhadura, bico pra -Y.
# Tanques de costas: origem no ponto que encosta nas costas, tanque cresce pra +Y.
#   python3 <script>.py render <pasta> [Grupo ...]   -> <pasta>/ASO_<família>.png
#   python3 <script>.py export <arquivo.fbx> [Grupo ...] -> FBX + triângulos por papel
import sys, math, os, json, random
import bpy, bmesh
from mathutils import Vector, Matrix, Euler

C = bpy.context
D = bpy.data

MAX_ROLE_TRIS = 2500
LIMITS = {"Pet": 3000, "Egg": 3000, "Tool": 5000, "Tank": 5000}  # o resto (cenário): 5000
DEFAULT_LIMIT = 5000


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def tris_of(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def limit_of(group):
    return LIMITS.get(group.split("_")[0], DEFAULT_LIMIT)


def _apply_mod(o, mod):
    C.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=mod.name)


def round_edges(o, width, segs=2, angle=None):
    """Bisel com normais endurecidas: faces grandes ficam lisas e as quinas arredondadas."""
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
    def box(self, role, size, loc, bevel=0.1, rot=(0, 0, 0), segs=2):
        bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
        o = C.active_object
        o.scale = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        bevel = min(bevel, min(size) * 0.45)
        round_edges(o, bevel, segs)
        return self.add(role, o)

    def cyl(self, role, r, depth, loc, rot=(0, 0, 0), bevel=0.05, verts=16, r2=None, segs=2):
        """Cilindro (ou tronco de cone com r2) com as bordas das tampas arredondadas."""
        if r2 is None:
            bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
        else:
            bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
        o = C.active_object
        bevel = min(bevel, depth * 0.45, r * 0.45, (r2 if r2 else r) * 0.45 if r2 else r)
        if bevel > 0:
            round_edges(o, bevel, segs, angle=40)
        smooth_by_angle(o, 50)
        return self.add(role, o)

    def cone(self, role, r, depth, loc, rot=(0, 0, 0), verts=12, r2=0.0, sharp=50):
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
        o = C.active_object
        smooth_by_angle(o, sharp)
        return self.add(role, o)

    def ball(self, role, size, loc, seg=16, ring=10, rot=(0, 0, 0)):
        if isinstance(size, (int, float)):
            size = (size, size, size)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=ring, radius=0.5, location=loc, rotation=rot)
        o = C.active_object
        o.scale = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        for p in o.data.polygons:
            p.use_smooth = True
        return self.add(role, o)

    def torus(self, role, R, r, loc, rot=(0, 0, 0), maj=24, mn=8, scale=None):
        bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=maj, minor_segments=mn,
                                         location=loc, rotation=rot)
        o = C.active_object
        if scale:
            o.scale = scale
        for p in o.data.polygons:
            p.use_smooth = True
        return self.add(role, o)

    def bar(self, role, a, b, r, verts=8, caps=True, square=False):
        """Tubo reto de a até b."""
        a, b = Vector(a), Vector(b)
        d = b - a
        bpy.ops.mesh.primitive_cylinder_add(vertices=4 if square else verts, radius=r, depth=d.length,
                                            end_fill_type="NGON" if caps else "NOTHING", location=(a + b) / 2)
        o = C.active_object
        q = d.to_track_quat("Z", "Y")
        if square:
            q = q @ Euler((0, 0, math.pi / 4)).to_quaternion()
        o.rotation_euler = q.to_euler()
        if square:
            flat(o)
        else:
            smooth_by_angle(o, 50)
        return self.add(role, o)

    def beam(self, role, a, b, w, h, bevel=0.03, up=(0, 0, 1)):
        """Viga de seção retangular de a até b."""
        a, b = Vector(a), Vector(b)
        d = b - a
        bpy.ops.mesh.primitive_cube_add(size=1, location=(a + b) / 2)
        o = C.active_object
        o.scale = (w, h, d.length)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        round_edges(o, min(bevel, w * 0.4, h * 0.4), 1)
        upv = Vector(up)
        if abs(d.normalized().dot(upv)) > 0.99:
            upv = Vector((0, 1, 0))
        o.rotation_euler = _track(d, upv).to_euler()
        return self.add(role, o)

    def lathe(self, role, profile, loc=(0, 0, 0), steps=20, rot=(0, 0, 0), sharp=40, scale=None):
        """Gira um perfil [(raio, z), ...] em volta de Z. Raio 0 no começo/fim fecha a ponta.
        Dica: rot=(pi/2, 0, 0) deita o perfil com o z alto apontando pra frente (-Y)."""
        bm = bmesh.new()
        vs = [bm.verts.new((r, 0, z)) for r, z in profile]
        for v1, v2 in zip(vs, vs[1:]):
            bm.edges.new((v1, v2))
        bmesh.ops.spin(bm, geom=bm.verts[:] + bm.edges[:], cent=(0, 0, 0), axis=(0, 0, 1),
                       angle=math.tau, steps=steps, use_merge=True)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        o = _new_obj("lathe", bm)
        o.location = loc
        o.rotation_euler = rot
        if scale:
            o.scale = scale
        smooth_by_angle(o, sharp)
        return self.add(role, o)

    def loft(self, role, rings, cap_bottom=True, cap_top=True, sharp=40, closed=True):
        """Liga anéis de pontos (mesmo número de pontos cada) numa casca."""
        bm = bmesh.new()
        vr = [[bm.verts.new(p) for p in ring] for ring in rings]
        n = len(rings[0])
        for r1, r2 in zip(vr, vr[1:]):
            for i in range(n if closed else n - 1):
                j = (i + 1) % n
                bm.faces.new((r1[i], r1[j], r2[j], r2[i]))
        if cap_bottom:
            bm.faces.new(list(reversed(vr[0])))
        if cap_top:
            bm.faces.new(vr[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        o = _new_obj("loft", bm)
        smooth_by_angle(o, sharp)
        return self.add(role, o)

    def sweep(self, role, path, profile, up=(0, 0, 1), caps=True, sharp=40, closed=True, scales=None):
        """Passa um perfil 2D [(u, v)] ao longo de um caminho 3D (u = lado, v = cima)."""
        path = [Vector(p) for p in path]
        rings = []
        upv = Vector(up)
        for i, p in enumerate(path):
            a = path[max(i - 1, 0)]
            b = path[min(i + 1, len(path) - 1)]
            t = (b - a).normalized()
            side = t.cross(upv)
            if side.length < 1e-5:
                side = Vector((1, 0, 0))
            side.normalize()
            nup = side.cross(t).normalized()
            s = scales[i] if scales else 1.0
            rings.append([p + side * u * s + nup * v * s for u, v in profile])
        return self.loft(role, rings, cap_bottom=caps, cap_top=caps, sharp=sharp, closed=closed)

    def prism(self, role, pts2d, z0, z1, bevel=0.1, segs=2, plane="XY", offset=0.0, angle=30):
        """Extruda um polígono 2D de z0 a z1, com bisel. plane='YZ' põe o polígono em (y, z) e extruda em X;
        plane='XZ' põe em (x, z) e extruda em Y."""
        def P(a, b, c):
            if plane == "YZ":
                return (c + offset, a, b)
            if plane == "XZ":
                return (a, c + offset, b)
            return (a, b, c + offset)
        bm = bmesh.new()
        lo = [bm.verts.new(P(x, y, z0)) for x, y in pts2d]
        hi = [bm.verts.new(P(x, y, z1)) for x, y in pts2d]
        n = len(pts2d)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
        bm.faces.new(list(reversed(lo)))
        bm.faces.new(hi)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        o = _new_obj("prism", bm)
        if bevel > 0:
            round_edges(o, bevel, segs, angle=angle)
        else:
            flat(o)
        return self.add(role, o)

    def rock(self, role, size, loc, seed=1, subdiv=2, rough=0.22, rot=(0, 0, 0), flatten_bottom=True):
        """Pedra low poly: icosfera amassada, faces retas."""
        rnd = random.Random(seed)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=0.5, location=(0, 0, 0))
        o = C.active_object
        for v in o.data.vertices:
            k = 1 + rnd.uniform(-rough, rough)
            v.co = v.co * k
            if flatten_bottom and v.co.z < -0.25:
                v.co.z = -0.25 - (v.co.z + 0.25) * 0.2
        o.scale = size if not isinstance(size, (int, float)) else (size, size, size)
        o.rotation_euler = rot
        o.location = loc
        flat(o)
        return self.add(role, o)

    def tube(self, role, pts, r, res=6, cyclic=False, bevel_res=1):
        """Tubo curvo passando pelos pontos (curva com bisel convertida em malha)."""
        cu = D.curves.new("tube", "CURVE")
        cu.dimensions = "3D"
        sp = cu.splines.new("POLY")
        sp.points.add(len(pts) - 1)
        for p, v in zip(sp.points, pts):
            p.co = (v[0], v[1], v[2], 1)
        sp.use_cyclic_u = cyclic
        cu.bevel_depth = r
        cu.bevel_resolution = bevel_res
        cu.use_fill_caps = True
        o = D.objects.new("tube", cu)
        C.collection.objects.link(o)
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        C.view_layer.objects.active = o
        bpy.ops.object.convert(target="MESH")
        o = C.active_object
        smooth_by_angle(o, 60)
        return self.add(role, o)

    def solid(self, o, t=0.1):
        """Dá espessura a uma casca aberta (concha, lona do guarda-sol)."""
        mod = o.modifiers.new("s", "SOLIDIFY")
        mod.thickness = t
        _apply_mod(o, mod)
        return o

    def fan(self, role, apex, rim, sharp=30):
        """Leque de triângulos do ápice até uma linha de pontos (gomo do guarda-sol)."""
        bm = bmesh.new()
        a = bm.verts.new(apex)
        vs = [bm.verts.new(p) for p in rim]
        for v1, v2 in zip(vs, vs[1:]):
            bm.faces.new((a, v1, v2))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        o = _new_obj("fan", bm)
        smooth_by_angle(o, sharp)
        return self.add(role, o)

    def front_y(self, obj, x, z, default=-1.0):
        """Y da superfície da frente de obj na altura (x, z): pra colar olho/boca na casca certinho."""
        C.view_layer.update()
        mw = obj.matrix_world
        inv = mw.inverted()
        o = inv @ Vector((x, -50, z))
        d = (inv.to_3x3() @ Vector((0, 1, 0))).normalized()
        ok, loc, _n, _i = obj.ray_cast(o, d)
        return (mw @ loc).y if ok else default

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


# ---------------------------------------------------------------- rostinho (pets e peças com cara)

def eyes(m, z, y, dx=0.42, s=1.0, tilt=0.0):
    """Par de olhos grandes de pet de simulador: oval escuro + brilho branco. y = superfície da frente."""
    for sx in (-1, 1):
        m.ball("Dark", (0.34 * s, 0.16 * s, 0.46 * s), (sx * dx, y, z), seg=14, ring=8,
               rot=(0, sx * tilt, 0))
        m.ball("White", (0.12 * s, 0.06 * s, 0.13 * s), (sx * dx + 0.07 * s, y - 0.07 * s, z + 0.12 * s), seg=8, ring=5)


def blush(m, z, y, dx=0.72, s=1.0):
    for sx in (-1, 1):
        m.ball("Pink", (0.26 * s, 0.05, 0.15 * s), (sx * dx, y, z), seg=10, ring=6)


def smile(m, z, y, w=0.22, role="Dark", r=0.045):
    pts = [(math.sin(a) * w, y, z - math.cos(a) * w * 0.6) for a in [(-1 + 2 * i / 8) * 1.1 for i in range(9)]]
    m.tube(role, pts, r, res=4)


# ---------------------------------------------------------------- render da folha

BG = (0xE6, 0xEC, 0xF4)


def _lin(c):
    c = c / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def srgb_mat(name, rgb, rough=0.5, emit=0.0, alpha=1.0):
    m = D.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    lin = (*[_lin(c) for c in rgb], 1)
    b.inputs["Base Color"].default_value = lin
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = lin
        b.inputs["Emission Strength"].default_value = emit
    if alpha < 1:
        b.inputs["Alpha"].default_value = alpha
    return m


def scene_setup():
    sc = C.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = int(os.environ.get("ASO_SAMPLES", "20"))
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 4
    sc.cycles.diffuse_bounces = 2
    sc.cycles.glossy_bounces = 2
    sc.cycles.transparent_max_bounces = 6
    sc.render.threads_mode = "FIXED"
    sc.render.threads = 2
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    try:
        sc.view_settings.look = "Medium High Contrast"
    except Exception:
        pass
    w = D.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.80, 0.86, 0.96, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.75
    bpy.ops.object.light_add(type="SUN")
    sun = C.active_object
    sun.data.energy = 2.6
    sun.data.angle = math.radians(14)
    sun.rotation_euler = Euler((math.radians(38), 0, math.radians(-35)))  # sol da frente-esquerda: sombra pra trás
    bpy.ops.object.light_add(type="SUN")
    fill = C.active_object
    fill.data.energy = 0.8
    fill.data.color = (0.85, 0.92, 1.0)
    fill.rotation_euler = Euler((math.radians(65), 0, math.radians(-150)))
    fill.data.use_shadow = False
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


GLOW = ("Glow", "Lamp", "Bulb", "Pearl")
GLASS = ("Glass", "Water", "Bubble", "Lens")


def material_for(group, role, colors):
    col = colors.get(group, {}).get(role) or colors.get("*", {}).get(role) or (200, 200, 200)
    emit = 1.1 if role in GLOW else 0.0
    rough = 0.15 if role in GLASS else (0.3 if role in ("Metal", "Gold", "Chrome", "White", "Dark") else 0.5)
    alpha = 0.55 if role in ("Glass", "Bubble") else 1.0
    return srgb_mat(f"{group}_{role}_m", col, rough=rough, emit=emit, alpha=alpha)


def render_sheet(builders, colors, out_png, title=None, res=(1600, 900), view=(0.55, -1.0, 0.5), yaw=-22,
                 gap=0.25, labels=None, ground=True, yaws=None, scales=None, rows=1, row_gap=0.9):
    """builders: lista de (grupo, função(Model)). Coloca em grade (rows linhas) e renderiza."""
    reset()
    cam = scene_setup()
    sc = C.scene
    sc.render.resolution_x, sc.render.resolution_y = res
    built = []
    for group, fn in builders:
        m = Model(group)
        fn(m)
        parts = m.build()
        s = (scales or {}).get(group, 1.0)
        for o in parts.values():
            o.rotation_euler.z = math.radians((yaws or {}).get(group, yaw))
            o.scale = (s, s, s)
        built.append((group, parts))
    C.view_layer.update()
    for group, parts in built:
        for role, o in parts.items():
            o.data.materials.append(material_for(group, role, colors))

    def bounds(parts, axis):
        vals = [(o.matrix_world @ Vector(c))[axis] for o in parts.values() for c in o.bound_box]
        return min(vals), max(vals)

    per_row = math.ceil(len(built) / rows)
    grid = [built[i:i + per_row] for i in range(0, len(built), per_row)]
    span = max(bounds(p, 0)[1] - bounds(p, 0)[0] for _, p in built)
    depth_all = max(bounds(p, 1)[1] - bounds(p, 1)[0] for _, p in built)
    centers = []
    rows_w = []
    for r, row in enumerate(grid):
        x = 0.0
        yoff = r * (depth_all + span * row_gap)
        for group, parts in row:
            a, b = bounds(parts, 0)
            ya, yb = bounds(parts, 1)
            off = x - a
            za, _zb = bounds(parts, 2)
            for o in parts.values():
                o.location.x += off
                o.location.y += yoff - (ya + yb) / 2
                o.location.z -= za  # só no render: apoia no chão o que fica abaixo da origem (ferramentas)
            s = (scales or {}).get(group, 1.0)
            lab = (labels or {}).get(group, group)
            if s != 1.0:
                lab += f" (x{s:g})"
            centers.append([lab, off + (a + b) / 2, 0, parts])
            x += (b - a) + span * gap
        rows_w.append(x - span * gap)
    # centraliza cada linha
    idx = 0
    for r, row in enumerate(grid):
        for _ in row:
            for o in centers[idx][3].values():
                o.location.x -= rows_w[r] / 2
            centers[idx][1] -= rows_w[r] / 2
            idx += 1
    objs = [o for o in D.objects if o.type == "MESH"]
    C.view_layer.update()
    zs = [(o.matrix_world @ Vector(c)).z for o in objs for c in o.bound_box]
    height = max(zs)
    size = max(max(rows_w), height)
    yc = (rows - 1) * (depth_all + span * row_gap) / 2
    target = Vector((0, yc, height * 0.4))
    d = Vector(view).normalized()
    cam.location = target + d * (size * 3.0)
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = size * 12
    _fit_camera(cam, objs, res[0] / res[1], margin=1.08, pad_top=0.12, pad_bottom=0.08)
    if ground:
        bpy.ops.mesh.primitive_plane_add(size=size * 8, location=(0, yc, 0))
        C.active_object.is_shadow_catcher = True
    sc.render.filepath = out_png
    bpy.ops.render.render(write_still=True)
    _composite(out_png, cam, [(c[0], c[3]) for c in centers], title)
    print("sheet", out_png)


def _composite(path, cam, centers, title):
    from PIL import Image, ImageDraw, ImageFont
    from bpy_extras.object_utils import world_to_camera_view

    img = Image.open(path).convert("RGBA")
    W, H = img.size
    # fundo neutro com degradê leve (mais claro em cima)
    bg = Image.new("RGBA", img.size)
    top, bot = (0xF2, 0xF5, 0xFA), BG
    px = bg.load()
    for yy in range(H):
        t = yy / (H - 1)
        c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)) + (255,)
        for xx in range(W):
            px[xx, yy] = c
    bg.alpha_composite(img)
    dr = ImageDraw.Draw(bg)
    try:
        f = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Bold.otf", int(H * 0.024))
        ft = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Black.otf", int(H * 0.036))
    except Exception:
        f = ft = ImageFont.load_default()
    for g, parts in centers:
        pts = [world_to_camera_view(C.scene, cam, o.matrix_world @ v.co) for o in parts.values() for v in o.data.vertices]
        pxx = (min(p.x for p in pts) + max(p.x for p in pts)) / 2 * W
        pyy = (1 - min(p.y for p in pts)) * H
        tw = dr.textlength(g, font=f)
        dr.text((pxx - tw / 2, min(pyy + H * 0.012, H * 0.955)), g, font=f, fill=(70, 80, 105))
    if title:
        dr.text((W * 0.025, H * 0.03), title, font=ft, fill=(30, 44, 70))
    bg.convert("RGB").save(path)


# ---------------------------------------------------------------- exportar

def build_all(builders):
    """Monta todos os grupos na cena e devolve [(grupo, {papel: obj}, total)]."""
    out = []
    for group, fn in builders:
        m = Model(group)
        fn(m)
        parts = m.build()
        tot = sum(tris_of(o) for o in parts.values())
        out.append((group, parts, tot))
    return out


def report(built):
    lines = []
    for group, parts, tot in built:
        lim = limit_of(group)
        flag = "" if tot <= lim else f"  (ACIMA DE {lim})"
        roles = ", ".join(f"{r} {tris_of(o)}" for r, o in parts.items())
        lines.append(f"{group:24s} {tot:6d} tris{flag}   [{roles}]")
    return lines


def export_fbx(builders, colors, path):
    reset()
    built = build_all(builders)
    for line in report(built):
        print(line)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=False, object_types={"MESH"},
                             apply_scale_options="FBX_SCALE_ALL", mesh_smooth_type="FACE")
    pal = {}
    for group, parts, _ in built:
        pal[group] = {r: list(colors.get(group, {}).get(r) or colors.get("*", {}).get(r) or (200, 200, 200)) for r in parts}
    with open(os.path.splitext(path)[0] + ".colors.json", "w") as fh:
        json.dump(pal, fh, indent=1, sort_keys=True)
    print("exported", path, sum(t for _, _, t in built), "tris")
    return built


def main(builders, colors, family, title, **sheet):
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    action, out = args[0], args[1]
    only = args[2:]
    sel = [b for b in builders if not only or b[0] in only]
    if action == "render":
        os.makedirs(out, exist_ok=True)
        k = float(os.environ.get("ASO_SCALE", "1"))  # ASO_SCALE=0.5 pra testar rápido
        render_sheet(sel, colors, os.path.join(out, f"ASO_{family}.png"), title=title,
                     res=(int(1600 * k), int(900 * k)), **sheet)
    elif action == "export":
        os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
        export_fbx(sel, colors, out)
