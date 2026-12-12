# Base comum dos modelos do Lave a Cidade (mesmo padrão do Kick a Ball, helpers copiados de lá).
# Cada modelo é feito de peças simples com quina arredondada, agrupadas por PAPEL (Body, Glass,
# Metal...). No fim cada papel vira uma malha só, Grupo_Papel, com origem no chão no centro do
# modelo (0,0,0); o jogo pinta cada papel por código (cores sugeridas em out/LAC_colors.json).
# Frente do modelo = -Y no Blender (o Roblox gira 180° ao importar). 1 unidade = 1 stud.
# Ferramentas de mão são exceção: origem no ponto onde a mão segura (vira o Handle da Tool).
#
# Cada script de família chama main(FAMILY, TITLE, BUILDERS, COLORS):
#   python3 <script>.py render <pasta>          -> <pasta>/LAC_<família>.png (folha de prévia)
#   python3 <script>.py export <arquivo.fbx>    -> FBX + triângulos por papel
#   (nomes de grupo no fim filtram: python3 pets.py render out Pet_Duck)
import sys, os, math, json
import bpy, bmesh
from mathutils import Vector, Matrix, Euler

C = bpy.context
D = bpy.data

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
MAX_ROLE_TRIS = 2500
LIMITS = {"Pet": 3000, "*": 6000}  # pet < 3k, resto < 6k triângulos


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def tris_of(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def limit_of(group):
    return LIMITS.get(group.split("_")[0], LIMITS["*"])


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

    def cyl(self, role, r, depth, loc, rot=(0, 0, 0), bevel=0.05, verts=20, r2=None, segs=2):
        """Cilindro (ou tronco de cone com r2) com as bordas das tampas arredondadas."""
        if r2 is None:
            bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
        else:
            bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
        o = C.active_object
        bevel = min(bevel, depth * 0.45, max(r, r2 or 0) * 0.45)
        round_edges(o, bevel, segs, angle=40)
        smooth_by_angle(o, 50)
        return self.add(role, o)

    def ball(self, role, size, loc, seg=16, ring=10, rot=(0, 0, 0)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=ring, radius=0.5, location=loc, rotation=rot)
        o = C.active_object
        o.scale = size if not isinstance(size, (int, float)) else (size, size, size)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        for p in o.data.polygons:
            p.use_smooth = True
        return self.add(role, o)

    def torus(self, role, R, r, loc, rot=(0, 0, 0), maj=24, mn=8):
        bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=maj, minor_segments=mn, location=loc, rotation=rot)
        o = C.active_object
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
            for p in o.data.polygons:
                p.use_smooth = False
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

    def pipe(self, role, pts, r, verts=8, res=3):
        """Mangueira/cano curvo passando pelos pontos (curva suave virada malha)."""
        cu = D.curves.new("pipe", "CURVE")
        cu.dimensions = "3D"
        sp = cu.splines.new("BEZIER")
        sp.bezier_points.add(len(pts) - 1)
        for bp, p in zip(sp.bezier_points, pts):
            bp.co = p
            bp.handle_left_type = bp.handle_right_type = "AUTO"
        cu.resolution_u = res
        cu.bevel_depth = r
        cu.bevel_resolution = max(0, verts // 4 - 1)
        cu.use_fill_caps = True
        o = D.objects.new("pipe", cu)
        C.collection.objects.link(o)
        C.view_layer.objects.active = o
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.ops.object.convert(target="MESH")
        o = C.active_object
        smooth_by_angle(o, 60)
        return self.add(role, o)

    def lathe(self, role, profile, loc=(0, 0, 0), steps=24, rot=(0, 0, 0), sharp=40):
        """Gira um perfil [(raio, z), ...] em volta de Z. Raio 0 no começo/fim fecha a ponta."""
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
        smooth_by_angle(o, sharp)
        return self.add(role, o)

    def loft(self, role, rings, cap_bottom=True, cap_top=True, sharp=40):
        """Liga anéis de pontos (mesmo número de pontos cada) numa casca fechada."""
        bm = bmesh.new()
        vr = [[bm.verts.new(p) for p in ring] for ring in rings]
        n = len(rings[0])
        for r1, r2 in zip(vr, vr[1:]):
            for i in range(n):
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

    def prism(self, role, pts2d, z0, z1, bevel=0.1, segs=2, axis="Z"):
        """Extruda um polígono 2D de z0 a z1, com bisel. axis="Y": o polígono é (x, z) e extruda em Y;
        axis="X": o polígono é (y, z) e extruda em X."""
        bm = bmesh.new()

        def P(a, b, h):
            return {"Z": (a, b, h), "Y": (a, h, b), "X": (h, a, b)}[axis]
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
        round_edges(o, bevel, segs, angle=30)
        if bevel <= 0:
            smooth_by_angle(o, 50)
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


def mirror_x(pts):
    return [(-x, y, z) for x, y, z in pts]


# ---------------------------------------------------------------- cores

def _lin(c):
    c = c / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


GLOW_ROLES = ("Glow", "Lamp", "Neon")
CLEAR_ROLES = {"Bubble": 0.55, "Glass": 0.25, "Water": 0.35, "Shell": 0.72}  # transparência sugerida


def role_mat(name, rgb, role):
    m = D.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    lin = (*[_lin(c) for c in rgb], 1)
    b.inputs["Base Color"].default_value = lin
    b.inputs["Roughness"].default_value = 0.2 if role in CLEAR_ROLES or role in ("Window", "Chrome") else 0.5
    if role in ("Metal", "Chrome"):
        b.inputs["Metallic"].default_value = 0.6
    if role in GLOW_ROLES:
        b.inputs["Emission Color"].default_value = lin
        b.inputs["Emission Strength"].default_value = 2.5
    if role in CLEAR_ROLES:
        b.inputs["Alpha"].default_value = 1 - CLEAR_ROLES[role]
        b.inputs["Specular IOR Level"].default_value = 0.9
        b.inputs["Coat Weight"].default_value = 0.6
    return m


def color_for(colors, group, role):
    return colors.get(group, {}).get(role) or colors.get("*", {}).get(role) or (200, 200, 200)


# ---------------------------------------------------------------- render da folha (grade de tiles)

BG = (0xE7, 0xEC, 0xF5)
TILE_BG_TOP = (0xF4, 0xF7, 0xFC)
TILE_BG_BOT = (0xDC, 0xE3, 0xEF)


def _scene(res):
    sc = C.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = int(os.environ.get("LAC_SAMPLES", "20"))
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.max_bounces = 4
    sc.cycles.transparent_max_bounces = 8
    sc.cycles.use_denoising = True
    sc.render.threads_mode = "FIXED"
    sc.render.threads = 2
    sc.render.resolution_x = res[0]
    sc.render.resolution_y = res[1]
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    w = D.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.80, 0.85, 0.95, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    bpy.ops.object.light_add(type="SUN")
    sun = C.active_object
    sun.data.energy = 2.6
    sun.data.angle = math.radians(10)
    sun.rotation_euler = Euler((math.radians(48), math.radians(8), math.radians(-38)))
    bpy.ops.object.light_add(type="SUN")
    fill = C.active_object
    fill.data.energy = 0.7
    fill.data.angle = math.radians(30)
    fill.rotation_euler = Euler((math.radians(65), 0, math.radians(140)))
    bpy.ops.object.camera_add()
    cam = C.active_object
    sc.camera = cam
    return cam


def _fit_camera(cam, objs, aspect, margin=1.1):
    """Mantém a direção da câmera e acerta lente + shift pra enquadrar tudo."""
    C.view_layer.update()
    inv = cam.matrix_world.inverted()
    us, vs = [], []
    for o in objs:
        mw = o.matrix_world
        for v in o.data.vertices:
            p = inv @ (mw @ v.co)
            us.append(p.x / -p.z)
            vs.append(p.y / -p.z)
    uc, vc = (max(us) + min(us)) / 2, (max(vs) + min(vs)) / 2
    hu, hv = (max(us) - min(us)) / 2, (max(vs) - min(vs)) / 2
    S = 36.0
    cam.data.sensor_fit = "HORIZONTAL"
    cam.data.sensor_width = S
    half = max(hu * margin, hv * margin * aspect)
    f = (S / 2) / half
    cam.data.lens = f
    cam.data.shift_x = uc / (S / f)
    cam.data.shift_y = vc / (S / f) * 1.0


def render_tile(group, fn, colors, path, size, opts):
    reset()
    cam = _scene(size)
    m = Model(group)
    fn(m)
    parts = m.build()
    yaw = math.radians(opts.get("yaw", -32))
    for o in parts.values():
        o.rotation_euler.z = yaw  # só na prévia: mostra frente e lado
        o.data.materials.append(role_mat(f"{o.name}_m", color_for(colors, group, o.name.split("_")[-1]), o.name.split("_")[-1]))
    C.view_layer.update()
    objs = list(parts.values())
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    ctr = (lo + hi) / 2
    ext = (hi - lo).length
    d = Vector(opts.get("view", (0.0, -1.0, 0.45))).normalized()
    cam.location = ctr + d * ext * 3
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = ext * 10
    _fit_camera(cam, objs, size[0] / size[1], margin=opts.get("margin", 1.12))
    if opts.get("ground", True):
        bpy.ops.mesh.primitive_plane_add(size=ext * 8, location=(0, 0, min(0.0, lo.z)))
        C.active_object.is_shadow_catcher = True
    C.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    dims = hi - lo
    # tamanho real (sem o giro da prévia)
    for o in objs:
        o.rotation_euler.z = 0
    C.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    dims = Vector((max(p.x for p in pts) - min(p.x for p in pts), max(p.y for p in pts) - min(p.y for p in pts),
                   max(p.z for p in pts) - min(p.z for p in pts)))
    return sum(tris_of(o) for o in objs), dims


def render_sheet(family, title, builders, colors, folder, cols=4, width=1600, aspect=1.0):
    from PIL import Image, ImageDraw, ImageFont
    import tempfile
    n = len(builders)
    cols = min(cols, n)
    rows = (n + cols - 1) // cols
    tw = width // cols
    th = int(tw * aspect)
    label_h = 46
    head = 64
    W, H = tw * cols, head + rows * (th + label_h) + 12
    sheet = Image.new("RGB", (W, H), BG)
    dr = ImageDraw.Draw(sheet)
    try:
        f = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Bold.otf", 17)
        fs = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Bold.otf", 13)
        ft = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Black.otf", 30)
    except Exception:
        f = fs = ft = ImageFont.load_default()
    dr.text((22, 16), title, font=ft, fill=(36, 44, 66))
    tmp = tempfile.mkdtemp(prefix="lac_")
    tile_bg = Image.new("RGBA", (tw - 12, th - 12))
    for yy in range(th - 12):
        t = yy / (th - 12)
        c = tuple(int(a + (b - a) * t) for a, b in zip(TILE_BG_TOP, TILE_BG_BOT))
        ImageDraw.Draw(tile_bg).line([(0, yy), (tw, yy)], fill=c + (255,))
    report = []
    for i, b in enumerate(builders):
        group, fn = b[0], b[1]
        opts = b[2] if len(b) > 2 else {}
        p = os.path.join(tmp, f"{group}.png")
        tris, dims = render_tile(group, fn, colors, p, (tw - 12, th - 12), opts)
        img = Image.open(p).convert("RGBA")
        tile = tile_bg.copy()
        tile.alpha_composite(img)
        x0 = (i % cols) * tw + 6
        y0 = head + (i // cols) * (th + label_h)
        mask = Image.new("L", tile.size, 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, tile.size[0] - 1, tile.size[1] - 1], 14, fill=255)
        sheet.paste(tile.convert("RGB"), (x0, y0), mask)
        lim = limit_of(group)
        name = opts.get("label", group)
        dr.text((x0 + 4, y0 + th - 6), name, font=f, fill=(44, 52, 76))
        info = f"{tris} tris   {dims.x:.1f} x {dims.y:.1f} x {dims.z:.1f} studs"
        dr.text((x0 + 4, y0 + th + 15), info, font=fs, fill=(200, 60, 60) if tris > lim else (100, 110, 135))
        report.append((group, tris))
        print(f"tile {group}: {tris} tris")
    out = os.path.join(folder, f"LAC_{family}.png")
    sheet.save(out)
    print("sheet", out)
    return out, report


# ---------------------------------------------------------------- exportar

def build_all(builders):
    """Monta todos os grupos na cena atual e devolve {grupo: {papel: tris}}."""
    res = {}
    for b in builders:
        group, fn = b[0], b[1]
        m = Model(group)
        fn(m)
        parts = m.build()
        res[group] = {role: tris_of(o) for role, o in parts.items()}
    return res


def print_report(res):
    bad = []
    for group, roles in res.items():
        tot = sum(roles.values())
        lim = limit_of(group)
        flag = "" if tot <= lim else f"  (ACIMA DE {lim})"
        if flag:
            bad.append(group)
        print(f"{group:32s} {tot:6d} tris  " + ", ".join(f"{r}:{t}" for r, t in roles.items()) + flag)
    return bad


def export_fbx(path):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=False, object_types={"MESH"}, apply_scale_options="FBX_SCALE_ALL")
    print("exported", path)


def main(family, title, builders, colors, cols=4, aspect=1.0):
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    action, out = args[0], args[1]
    only = args[2:]
    sel = [b for b in builders if not only or b[0] in only]
    if action == "render":
        os.makedirs(out, exist_ok=True)
        render_sheet(family, title, sel, colors, out, cols=cols, aspect=aspect)
    elif action == "export":
        os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
        reset()
        res = build_all(sel)
        print_report(res)
        export_fbx(out)
