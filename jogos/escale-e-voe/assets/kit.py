# Base comum dos modelos do Escale e Voe (copiada e adaptada do props_kit.py + pets.py do Kick a Ball).
# Cada modelo é feito de peças simples com quina arredondada, agrupadas por PAPEL (Beam, Glass, Body...).
# No fim cada papel vira uma malha só, Grupo_Papel, com origem no chão no centro do modelo (0,0,0);
# o jogo pinta cada papel por código. Frente do modelo = -Y no Blender (o Roblox gira 180° ao importar).
# 1 unidade do Blender = 1 stud. Nomes de grupo em CamelCase, sem "_", pra não confundir com o papel.
#
# Cada família (towers.py, wings.py...) chama main(BUILDERS, COLORS, ...) e aceita:
#   python3 <familia>.py render <pasta> [grupos...]   -> <pasta>/EEV_<familia>.png
#   python3 <familia>.py export <arquivo.fbx> [grupos...]
# Render em Cycles com poucas amostras + denoise (EEVEE/Workbench não abrem sem GPU nesta máquina).
# EEV_SAMPLES=8 e EEV_SCALE=0.5 deixam o teste mais rápido.
import sys, math, os, json
import bpy, bmesh
from mathutils import Vector, Matrix, Euler

C = bpy.context
D = bpy.data

MAX_ROLE_TRIS = 4000  # acima disso o papel é simplificado (não deveria acontecer: tudo é modelado leve)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def tris_of(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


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

    def cyl(self, role, r, depth, loc, rot=(0, 0, 0), bevel=0.05, verts=24, r2=None, segs=2):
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

    def ball(self, role, size, loc, seg=16, ring=10, rot=(0, 0, 0)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=ring, radius=0.5, location=loc, rotation=rot)
        o = C.active_object
        o.scale = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        for p in o.data.polygons:
            p.use_smooth = True
        return self.add(role, o)

    def ico(self, role, size, loc, sub=1, rot=(0, 0, 0), smooth=False):
        """Bolinha facetada (pedra, cristal, nuvem low poly)."""
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=0.5, location=loc, rotation=rot)
        o = C.active_object
        o.scale = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        for p in o.data.polygons:
            p.use_smooth = smooth
        return self.add(role, o)

    def torus(self, role, R, r, loc, rot=(0, 0, 0), maj=32, mn=8):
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
        if bevel > 0:
            round_edges(o, min(bevel, w * 0.4, h * 0.4), 1)
        else:
            flat(o)
        upv = Vector(up)
        if abs(d.normalized().dot(upv)) > 0.99:
            upv = Vector((0, 1, 0))
        o.rotation_euler = _track(d, upv).to_euler()
        return self.add(role, o)

    def lathe(self, role, profile, loc=(0, 0, 0), steps=32, rot=(0, 0, 0), sharp=40):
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

    def tube(self, role, pts, r, verts=8, caps=True, r_end=None, sharp=50, radii=None):
        """Tubo que segue uma linha de pontos (cipó, corrimão em espiral). r_end afina até a ponta."""
        pts = [Vector(p) for p in pts]
        n = len(pts)
        rings = []
        prev_x = None
        for i, p in enumerate(pts):
            if i == 0:
                t = pts[1] - pts[0]
            elif i == n - 1:
                t = pts[-1] - pts[-2]
            else:
                t = pts[i + 1] - pts[i - 1]
            t.normalize()
            if prev_x is None:
                ref = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
                x = ref.cross(t).normalized()
            else:
                x = (prev_x - t * prev_x.dot(t)).normalized()  # transporte paralelo: o tubo não torce
            y = t.cross(x)
            prev_x = x
            rr = r if r_end is None else r + (r_end - r) * i / (n - 1)
            if radii is not None:
                rr = radii[i]
            rings.append([p + (x * math.cos(a) + y * math.sin(a)) * rr for a in (k / verts * math.tau for k in range(verts))])
        return self.loft(role, rings, cap_bottom=caps, cap_top=caps, sharp=sharp)

    def prism(self, role, pts2d, z0, z1, bevel=0.1, segs=2):
        """Extruda um polígono 2D (x, y) de z0 a z1, com bisel."""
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
        if bevel > 0:
            round_edges(o, bevel, segs, angle=30)
        else:
            flat(o)
        return self.add(role, o)

    def plate(self, role, pts, thick, xform=None, bevel=0.0, segs=1):
        """Placa fina: contorno 2D (u, v) no plano XZ (u = X, v = Z), espessura em Y.
        xform(Vector) -> Vector reposiciona os pontos (asa varrida pra trás, espelho do lado esquerdo)."""
        bm = bmesh.new()
        front = [bm.verts.new((u, -thick / 2, v)) for u, v in pts]
        back = [bm.verts.new((u, thick / 2, v)) for u, v in pts]
        n = len(pts)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((front[i], front[j], back[j], back[i]))
        bm.faces.new(list(reversed(front)))
        bm.faces.new(back)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        if xform:
            for v in bm.verts:
                v.co = xform(v.co.copy())
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        o = _new_obj("plate", bm)
        if bevel > 0:
            round_edges(o, bevel, segs, angle=30)
        else:
            flat(o)
        return self.add(role, o)

    # ------------------------------------------------ montar
    def build(self, max_role=None):
        max_role = max_role or MAX_ROLE_TRIS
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


def mirror(fn):
    """Chama fn(s) para s = -1 e 1 (lado esquerdo e direito)."""
    for s in (-1, 1):
        fn(s)


# ---------------------------------------------------------------- render da folha

BG = (0xE9, 0xEE, 0xF8)


def _lin(c):
    c = c / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def srgb_mat(name, rgb, rough=0.5, emit=0.0, metal=0.0):
    """Material com a cor em sRGB de verdade."""
    m = D.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    lin = (*[_lin(c) for c in rgb], 1)
    b.inputs["Base Color"].default_value = lin
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = lin
        b.inputs["Emission Strength"].default_value = emit
    return m


def scene_setup():
    sc = C.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = int(os.environ.get("EEV_SAMPLES", "16"))
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.max_bounces = 4
    try:
        sc.cycles.use_denoising = True
        sc.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        pass
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    w = D.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.82, 0.86, 0.95, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.5
    bpy.ops.object.light_add(type="SUN")
    sun = C.active_object
    sun.data.energy = 2.6
    sun.data.angle = math.radians(8)
    sun.rotation_euler = Euler((math.radians(50), math.radians(10), math.radians(-35)))
    bpy.ops.object.light_add(type="SUN")
    fill = C.active_object
    fill.data.energy = 0.7
    fill.rotation_euler = Euler((math.radians(60), 0, math.radians(-150)))
    bpy.ops.object.camera_add()
    cam = C.active_object
    sc.camera = cam
    return cam


def _fit_camera(cam, objs, aspect, margin=1.08, pad_top=0.0, pad_bottom=0.0):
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


GLOW_ROLES = ("Glow", "Lamp", "Fire", "Beacon")
SHINY_ROLES = ("Glass", "Window", "Crystal", "Gem", "Visor")
METAL_ROLES = ("Coin", "Gold", "Metal")


def render_sheet(builders, colors, out_png, title=None, res=(1600, 900), view=(0.0, -1.0, 0.42), yaw=-30,
                 gap=0.22, labels=True, ground=True, yaws=None, scales=None, lift=False, captions=None,
                 rows=1, emit_strength=2.5):
    """builders: lista de (grupo, função(Model)). colors: {grupo: {papel: rgb}} com '*' de padrão.
    rows > 1 quebra os modelos em linhas (folha de muitos itens pequenos)."""
    reset()
    cam = scene_setup()
    sc = C.scene
    sc.render.resolution_x, sc.render.resolution_y = res
    built = []
    for group, fn in builders:
        m = Model(group)
        fn(m)
        parts = m.build()
        for o in parts.values():
            o.rotation_euler.z = math.radians((yaws or {}).get(group, yaw))  # só no render
            s_ = (scales or {}).get(group, 1.0)
            o.scale = (s_, s_, s_)
        built.append((group, parts))
    C.view_layer.update()
    if lift:  # modelos com origem no meio (asas): sobe até encostar no chão
        for group, parts in built:
            z0 = min((o.matrix_world @ Vector(c)).z for o in parts.values() for c in o.bound_box)
            for o in parts.values():
                o.location.z -= z0
        C.view_layer.update()
    # lado a lado no X; com rows > 1 cada linha fica numa "prateleira" mais alta (Z), sem se cobrir
    per_row = math.ceil(len(built) / rows)
    boxes = []
    for group, parts in built:
        xs = [(o.matrix_world @ Vector(c)).x for o in parts.values() for c in o.bound_box]
        zs = [(o.matrix_world @ Vector(c)).z for o in parts.values() for c in o.bound_box]
        boxes.append((min(xs), max(xs), max(zs)))
    span = max(b - a for a, b, _ in boxes)
    hmax = max(z for _, _, z in boxes)
    ydep = max((max((o.matrix_world @ Vector(c)).y for o in p.values() for c in o.bound_box) -
                min((o.matrix_world @ Vector(c)).y for o in p.values() for c in o.bound_box)) for _, p in built)
    vz = Vector(view).normalized()
    tan_el = vz.z / max(1e-3, math.hypot(vz.x, vz.y))
    row_d = ydep * 1.2 + hmax / tan_el * 0.75  # a linha de trás aparece acima da da frente
    centers = []
    for r in range(rows):
        chunk = list(range(r * per_row, min(len(built), (r + 1) * per_row)))
        yoff = (rows - 1 - r) * row_d
        x = 0.0
        placed = []
        for i in chunk:
            a, b, _ = boxes[i]
            placed.append((i, x - a))
            x += (b - a) + span * gap
        total = x - span * gap
        for i, off in placed:
            group, parts = built[i]
            a, b, _ = boxes[i]
            for o in parts.values():
                o.location.x += off - total / 2
                o.location.y += yoff
            C.view_layer.update()
            ys = [(o.matrix_world @ Vector(c)).y for o in parts.values() for c in o.bound_box]
            s_ = (scales or {}).get(group, 1.0)
            label = (captions or {}).get(group, group)
            if s_ != 1.0:
                label += f"  (ampliado {s_:g}x)"
            centers.append((label, off - total / 2 + (a + b) / 2, min(ys), 0.0))
    for group, parts in built:
        for role, o in parts.items():
            col = colors.get(group, {}).get(role) or colors.get("*", {}).get(role) or (200, 200, 200)
            base_role = role[1:] if role[:1] == "T" and role[1:] in GLOW_ROLES else role
            emit = emit_strength if base_role in GLOW_ROLES else 0.0
            rough = 0.2 if role in SHINY_ROLES else (0.3 if role in METAL_ROLES else 0.55)
            metal = 0.6 if role in METAL_ROLES else 0.0
            o.data.materials.append(srgb_mat(f"{group}_{role}_m", col, rough=rough, emit=emit, metal=metal))
    C.view_layer.update()
    objs = [o for o in D.objects if o.type == "MESH"]
    xs = [(o.matrix_world @ Vector(c)).x for o in objs for c in o.bound_box]
    zs = [(o.matrix_world @ Vector(c)).z for o in objs for c in o.bound_box]
    height = max(zs)
    size = max(max(xs) - min(xs), height)
    ysall = [(o.matrix_world @ Vector(c)).y for o in objs for c in o.bound_box]
    target = Vector((0, (max(ysall) + min(ysall)) / 2, height * 0.45))
    size = max(size, max(ysall) - min(ysall))
    d = Vector(view).normalized()
    cam.location = target + d * (size * 3.0)
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = size * 10
    _fit_camera(cam, objs, res[0] / res[1], margin=1.08, pad_top=0.1 if labels else 0, pad_bottom=0.08 if labels else 0)
    if ground:
        bpy.ops.mesh.primitive_plane_add(size=size * 8, location=(0, 0, 0))
        C.active_object.is_shadow_catcher = True
    sc.render.filepath = out_png
    bpy.ops.render.render(write_still=True)
    _composite(out_png, cam, centers, title if labels else None)
    print("sheet", out_png)


def _composite(path, cam, centers, title):
    from PIL import Image, ImageDraw, ImageFont
    from bpy_extras.object_utils import world_to_camera_view

    img = Image.open(path).convert("RGBA")
    bg = Image.new("RGBA", img.size, BG + (255,))
    bg.alpha_composite(img)
    if title is not None:
        dr = ImageDraw.Draw(bg)
        W, H = bg.size
        try:
            f = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Bold.otf", max(12, int(H * 0.022)))
            ft = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Black.otf", max(14, int(H * 0.034)))
        except Exception:
            f = ft = ImageFont.load_default()
        for g, cx, y, z in centers:
            p = world_to_camera_view(C.scene, cam, Vector((cx, y, z)))
            px, py = p.x * W, (1 - p.y) * H
            for k, line in enumerate(g.split("\n")):
                tw = dr.textlength(line, font=f)
                dr.text((px - tw / 2, min(py + H * 0.02 + k * H * 0.026, H * 0.96)), line, font=f, fill=(70, 80, 105))
        dr.text((W * 0.025, H * 0.03), title, font=ft, fill=(40, 48, 70))
    bg.convert("RGB").save(path)


# ---------------------------------------------------------------- exportar

def build_all(builders, limits=None, report=None):
    """Monta os grupos na cena (para o FBX) e imprime os triângulos. limits: {grupo: máx}."""
    total_all = 0
    for group, fn in builders:
        m = Model(group)
        fn(m)
        parts = m.build()
        tot = 0
        for role, o in parts.items():
            t = tris_of(o)
            tot += t
            print(f"  {o.name:32s} {t:6d} tris")
        lim = (limits or {}).get(group)
        flag = "" if not lim or tot <= lim else f"  (ACIMA DO LIMITE {lim})"
        print(f"{group:30s} {tot:6d} tris total{flag}")
        if report is not None:
            report[group] = {"tris": tot, "limit": lim, "roles": {r: tris_of(o) for r, o in parts.items()}}
        total_all += tot
    return total_all


def export_fbx(path):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=False, object_types={"MESH"},
                             apply_scale_options="FBX_SCALE_ALL", mesh_smooth_type="FACE")
    print("exported", path)


def main(builders, colors, family, title, limits=None, **sheet):
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    action, out = args[0], args[1]
    only = args[2:]
    sel = [b for b in builders if not only or b[0] in only]
    if action == "render":
        os.makedirs(out, exist_ok=True)
        k = float(os.environ.get("EEV_SCALE", "1"))
        res = sheet.pop("res", (1600, 900))
        render_sheet(sel, colors, os.path.join(out, f"EEV_{family}.png"), title=title,
                     res=(int(res[0] * k), int(res[1] * k)), **sheet)
    elif action == "export":
        d = os.path.dirname(os.path.abspath(out))
        os.makedirs(d, exist_ok=True)
        reset()
        rep = {}
        build_all(sel, limits, rep)
        export_fbx(out)
        with open(os.path.splitext(out)[0] + "_tris.json", "w") as fh:
            json.dump(rep, fh, indent=1)
