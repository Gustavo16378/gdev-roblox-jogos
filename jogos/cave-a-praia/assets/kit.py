# Base comum dos modelos do Cave a Praia (copiada e adaptada do props_kit.py / pets.py do Kick a Ball).
# Cada modelo é feito de peças simples agrupadas por PAPEL (Body, Metal, Wood, Glow...). No fim cada
# papel vira UMA malha, Grupo_Papel, com origem no chão no centro do modelo (0,0,0); o jogo pinta cada
# papel por código (cores em COLORS de cada script e no colors.json que o export gera).
# Frente do modelo = -Y no Blender. 1 unidade do Blender = 1 stud.
# Exceção: ferramentas de mão (Tool_*) e mochilas (Bag_*) têm a origem no ponto de encaixe (pegada da
# mão / costas do personagem), descrito no topo de tools.py.
#
# Render das folhas: Workbench (OpenGL por software, ~1 s por modelo) em vez de Cycles/EEVEE, porque a
# máquina tem 2 CPUs e o EEVEE trava sem placa de vídeo. Cada modelo vira um quadrinho e o PIL monta a
# folha (até 1600 px de largura) com nome e triângulos.
import sys, math, os, json, tempfile
import bpy, bmesh
from mathutils import Vector, Matrix, Euler

C = bpy.context
D = bpy.data

MAX_ROLE_TRIS = 2500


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
        self.lod = 1.0  # < 1 tira gomos das bolinhas e anéis (pra caber no limite de triângulos)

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
        bevel = min(bevel, depth * 0.45, r * 0.45)
        round_edges(o, bevel, segs, angle=40)
        smooth_by_angle(o, 50)
        return self.add(role, o)

    def ball(self, role, size, loc, seg=16, ring=10, rot=(0, 0, 0)):
        seg, ring = max(6, int(seg * self.lod)), max(4, int(ring * self.lod))
        bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=ring, radius=0.5, location=loc, rotation=rot)
        o = C.active_object
        o.scale = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        for p in o.data.polygons:
            p.use_smooth = True
        return self.add(role, o)

    def ico(self, role, size, loc, sub=1, rot=(0, 0, 0), jitter=0.0, seed=0):
        """Pedra/cristal facetado (icosfera achatada, com tremida opcional nos vértices)."""
        import random
        rnd = random.Random(seed)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=0.5, location=loc, rotation=rot)
        o = C.active_object
        for v in o.data.vertices:
            v.co *= 1 + rnd.uniform(-jitter, jitter)
        o.scale = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        flat(o)
        return self.add(role, o)

    def torus(self, role, R, r, loc, rot=(0, 0, 0), maj=24, mn=8):
        bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=maj, minor_segments=mn, location=loc, rotation=rot)
        o = C.active_object
        for p in o.data.polygons:
            p.use_smooth = True
        return self.add(role, o)

    def bar(self, role, a, b, r, verts=8, caps=True, square=False, r2=None):
        """Tubo reto de a até b (r2 = afina na ponta b)."""
        a, b = Vector(a), Vector(b)
        d = b - a
        if r2 is None:
            bpy.ops.mesh.primitive_cylinder_add(vertices=4 if square else verts, radius=r, depth=d.length,
                                                end_fill_type="NGON" if caps else "NOTHING", location=(a + b) / 2)
        else:
            bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=d.length, location=(a + b) / 2)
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

    def lathe(self, role, profile, loc=(0, 0, 0), steps=24, rot=(0, 0, 0), sharp=40, scale=(1, 1, 1)):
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
        o.scale = scale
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
        round_edges(o, bevel, segs, angle=30)
        if bevel <= 0:
            smooth_by_angle(o, 50)
        return self.add(role, o)

    def extrude_x(self, role, pts_yz, x0, x1, bevel=0.05, segs=2):
        """Polígono desenhado de lado (y, z) extrudado no eixo X de x0 a x1 (tampa de baú, caçamba)."""
        o = self.prism(role, [(z, y) for y, z in pts_yz], -x1, -x0, bevel=bevel, segs=segs)
        o.rotation_euler = (0, -math.pi / 2, 0)
        return o

    def sheet(self, role, fn, nu, nv, thick=0.06, sharp=60):
        """Superfície fn(u, v) -> (x, y, z) com u, v de 0 a 1, com espessura (concha, folha, pano)."""
        bm = bmesh.new()
        grid = [[bm.verts.new(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
        for i in range(nu):
            for j in range(nv):
                bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
        o = _new_obj("sheet", bm)
        if thick:
            mod = o.modifiers.new("s", "SOLIDIFY")
            mod.thickness = thick
            mod.offset = 0
            _apply_mod(o, mod)
        smooth_by_angle(o, sharp)
        return self.add(role, o)

    def side(self, role, pts_xz, thick, loc=(0, 0, 0), rot=(0, 0, 0), bevel=0.05, segs=2):
        """Polígono desenhado de frente (x, z) com espessura em Y (placa, aleta, lâmina)."""
        o = self.prism(role, pts_xz, -thick / 2, thick / 2, bevel=bevel, segs=segs)
        o.rotation_euler = Euler((math.pi / 2, 0, 0))
        C.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        o.location = loc
        o.rotation_euler = rot
        return o

    def tube(self, role, pts, r, verts=8, caps=True, r_end=None, sharp=60):
        """Tubo que segue uma linha de pontos (perninha, antena, mangueira). r_end afina até a ponta."""
        pts = [Vector(p) for p in pts]
        n = len(pts)
        rings = []
        prev_x = None
        for i, p in enumerate(pts):
            if i == 0:
                d = pts[1] - pts[0]
            elif i == n - 1:
                d = pts[-1] - pts[-2]
            else:
                d = (pts[i + 1] - pts[i - 1])
            d.normalize()
            ref = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
            x = ref.cross(d).normalized() if prev_x is None else (prev_x - d * prev_x.dot(d)).normalized()
            y = d.cross(x)
            prev_x = x
            rr = r if r_end is None else r + (r_end - r) * i / (n - 1)
            rings.append([p + (x * math.cos(a) + y * math.sin(a)) * rr for a in [k / verts * math.tau for k in range(verts)]])
        return self.loft(role, rings, cap_bottom=caps, cap_top=caps, sharp=sharp)

    def helix(self, role, r_in, r_out, z0, z1, turns, steps, thick, taper=0.0):
        """Fita em hélice contínua (rosca de trado/broca)."""
        bm = bmesh.new()
        rings = []
        for i in range(steps + 1):
            t = i / steps
            a = t * turns * math.tau
            z = z0 + (z1 - z0) * t
            ro = r_out * (1 - taper * t * t)
            ca, sa = math.cos(a), math.sin(a)
            rings.append([bm.verts.new((r_in * ca, r_in * sa, z + thick / 2)), bm.verts.new((ro * ca, ro * sa, z + thick / 2)),
                          bm.verts.new((ro * ca, ro * sa, z - thick / 2)), bm.verts.new((r_in * ca, r_in * sa, z - thick / 2))])
        for r1, r2 in zip(rings, rings[1:]):
            for j in range(4):
                k = (j + 1) % 4
                bm.faces.new((r1[j], r1[k], r2[k], r2[j]))
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        o = _new_obj("helix", bm)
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


# ---------------------------------------------------------------- ajudas de forma

def arc_pts(cx, cz, r, a0, a1, n):
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cz + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


def egg_profile(h, w, n=12, bottom=0.0, pointy=0.16):
    """Perfil de ovo (raio, z) de baixo pra cima, z de bottom até bottom+h."""
    pts = []
    for i in range(n + 1):
        t = -1 + 2 * i / n
        r = math.sqrt(max(0.0, 1 - t * t)) * (1 - pointy * t) * w
        pts.append((0.0 if i in (0, n) else r, bottom + (t + 1) / 2 * h))
    return pts


def face(m, y, z, x=0.42, eye=(0.32, 0.12, 0.42), blush=True, smile=True, dark="Dark", white="White", pink="Blush", scale=1.0):
    """Rosto padrão dos pets: olhão preto com brilho, bochecha rosa e sorrisinho. y = frente do rosto."""
    s = scale
    for sx in (-1, 1):
        m.ball(dark, (eye[0] * s, eye[1] * s, eye[2] * s), (sx * x * s, y, z), 12, 8)
        m.ball(white, (0.11 * s, 0.05 * s, 0.11 * s), (sx * x * s + 0.06 * s, y - eye[1] * s * 0.42, z + 0.1 * s), 8, 6)
        if blush:
            m.ball(pink, (0.24 * s, 0.05 * s, 0.13 * s), (sx * (x + 0.3) * s, y + 0.06 * s, z - 0.3 * s), 10, 6)
    if smile:
        pts = [(0.13 * s * math.cos(a), y + 0.005, z - 0.2 * s + 0.1 * s * math.sin(a))
               for a in [math.radians(200 + 140 * i / 6) for i in range(7)]]
        m.tube(dark, pts, 0.03 * s, verts=6)
    return m


# ---------------------------------------------------------------- render da folha (Workbench)

BG = (0xEE, 0xF0, 0xF5)


def _lin(c):
    c = c / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def wb_mat(name, rgb, alpha=1.0):
    m = D.materials.new(name)
    m.diffuse_color = (*[_lin(c) for c in rgb], alpha)
    if alpha < 1:
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            m.blend_method = "BLEND"
    m.roughness = 0.45
    m.metallic = 0.0
    return m


def _setup_workbench(res):
    sc = C.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    disp = sc.display
    disp.render_aa = "16"
    disp.light_direction = (-0.45, -0.55, 0.7)
    disp.shadow_shift = 0.08
    disp.shadow_focus = 0.9
    s = disp.shading
    s.light = "STUDIO"
    s.studio_light = "paint.sl"
    s.studiolight_intensity = 1.1
    s.color_type = "MATERIAL"
    s.show_shadows = True
    s.shadow_intensity = 0.32
    s.show_cavity = True
    s.cavity_type = "BOTH"
    s.cavity_ridge_factor = 0.6
    s.cavity_valley_factor = 0.9
    s.curvature_ridge_factor = 0.5
    s.curvature_valley_factor = 0.6
    s.show_specular_highlight = True
    s.show_object_outline = True
    s.object_outline_color = (0.12, 0.13, 0.18)
    w = D.worlds.new("w")
    sc.world = w
    bpy.ops.object.camera_add()
    cam = C.active_object
    cam.data.type = "ORTHO"
    sc.camera = cam
    return cam


def _frame_ortho(cam, objs, view, aspect, margin=1.12):
    d = Vector(view).normalized()
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    center = sum(pts, Vector()) / len(pts)
    size = max((p - center).length for p in pts)
    cam.location = center + d * (size * 4 + 10)
    cam.data.clip_end = size * 10 + 50
    C.view_layer.update()
    inv = cam.matrix_world.inverted()
    us, vs = [], []
    for o in objs:
        mw = o.matrix_world
        for v in o.data.vertices:
            p = inv @ (mw @ v.co)
            us.append(p.x)
            vs.append(p.y)
    uc, vc = (max(us) + min(us)) / 2, (max(vs) + min(vs)) / 2
    w, h = max(us) - min(us), max(vs) - min(vs)
    rot = cam.matrix_world.to_3x3()
    cam.location += rot @ Vector((uc, vc, 0))
    cam.data.ortho_scale = max(w, h * aspect) * margin
    C.view_layer.update()


def render_sheet(builders, colors, out_png, title, cols=4, tile=(400, 360), view=(0.55, -1.0, 0.55),
                 views=None, label_h=46, head_h=74):
    """Uma folha: um quadrinho por modelo (câmera ortográfica 3/4 de frente) + nome + triângulos."""
    from PIL import Image, ImageDraw, ImageFont, ImageFilter
    from bpy_extras.object_utils import world_to_camera_view

    reset()
    cam = _setup_workbench(tile)
    built = []
    for i, (group, fn) in enumerate(builders):
        m = Model(group)
        fn(m)
        parts = m.build()
        for role, o in parts.items():
            o.location.x += i * 400.0  # bem longe um do outro: cada quadrinho só vê o seu
            col = colors.get(group, {}).get(role) or colors.get("*", {}).get(role) or (200, 200, 200)
            o.data.materials.append(wb_mat(f"{group}_{role}_m", col, 0.35 if role == "Glass" else 1.0))
        built.append((group, parts))
    tmp = tempfile.mkdtemp()
    tiles = []
    for i, (group, parts) in enumerate(built):
        objs = list(parts.values())
        C.view_layer.update()
        v = (views or {}).get(group, view)
        _frame_ortho(cam, objs, v, tile[0] / tile[1])
        p = os.path.join(tmp, f"{i}.png")
        C.scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        # sombra de contato desenhada embaixo (pegada no chão)
        pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
        zmin = min(q.z for q in pts)
        xs = [q.x for q in pts]
        ys = [q.y for q in pts]
        foot = []
        for fx in (min(xs), max(xs)):
            for fy in (min(ys), max(ys)):
                c = world_to_camera_view(C.scene, cam, Vector((fx, fy, zmin)))
                foot.append((c.x * tile[0], (1 - c.y) * tile[1]))
        tris = sum(tris_of(o) for o in objs)
        dims = Vector((max(xs) - min(xs), max(ys) - min(ys), max(q.z for q in pts) - zmin))
        tiles.append((group, p, foot, tris, dims))
        print(f"  tile {group}: {tris} tris")
    rows = math.ceil(len(tiles) / cols)
    ncols = min(cols, len(tiles))
    W = ncols * tile[0]
    H = head_h + rows * (tile[1] + label_h) + 10
    sheet = Image.new("RGBA", (W, H), BG + (255,))
    dr = ImageDraw.Draw(sheet)
    try:
        f = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Bold.otf", 19)
        fs = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Regular.otf", 15)
        ft = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Black.otf", 30)
    except Exception:
        f = fs = ft = ImageFont.load_default()
    dr.text((24, 20), title, font=ft, fill=(36, 44, 66))
    for k, (group, p, foot, tris, dims) in enumerate(tiles):
        r, c = divmod(k, ncols)
        ox, oy = c * tile[0], head_h + r * (tile[1] + label_h)
        card = Image.new("RGBA", tile, (0, 0, 0, 0))
        cd = ImageDraw.Draw(card)
        cd.rounded_rectangle((8, 4, tile[0] - 8, tile[1] - 2), 18, fill=(255, 255, 255, 255))
        sh = Image.new("RGBA", tile, (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        fx = [q[0] for q in foot]
        fy = [q[1] for q in foot]
        cx, cy = (min(fx) + max(fx)) / 2, (min(fy) + max(fy)) / 2
        rx, ry = (max(fx) - min(fx)) / 2 * 0.9, max(6, (max(fy) - min(fy)) / 2 * 0.8)
        sd.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(30, 35, 60, 60))
        sh = sh.filter(ImageFilter.GaussianBlur(8))
        card.alpha_composite(sh)
        card.alpha_composite(Image.open(p).convert("RGBA"))
        sheet.alpha_composite(card, (ox, oy))
        name = group
        tw = dr.textlength(name, font=f)
        dr.text((ox + (tile[0] - tw) / 2, oy + tile[1] + 4), name, font=f, fill=(40, 48, 72))
        sub = f"{tris} tris  ·  {dims.x:.1f} x {dims.y:.1f} x {dims.z:.1f} studs"
        tw = dr.textlength(sub, font=fs)
        dr.text((ox + (tile[0] - tw) / 2, oy + tile[1] + 26), sub, font=fs, fill=(110, 118, 140))
    sheet.convert("RGB").save(out_png)
    print("sheet", out_png)


# ---------------------------------------------------------------- exportar

def build_all(builders):
    rows = []
    for group, fn in builders:
        m = Model(group)
        fn(m)
        parts = m.build()
        tot = 0
        for role, o in parts.items():
            tot += tris_of(o)
        rows.append((group, tot, sorted(parts)))
    return rows


def export_fbx(builders, path, limit=None):
    reset()
    rows = build_all(builders)
    for group, tot, roles in rows:
        flag = "" if not limit or tot <= limit(group) else "  (ACIMA DO LIMITE %d)" % limit(group)
        print(f"{group:28s} {tot:6d} tris  {','.join(roles)}{flag}")
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=False, object_types={"MESH"},
                             apply_scale_options="FBX_SCALE_ALL", mesh_smooth_type="FACE")
    print("exported", path, sum(r[1] for r in rows), "tris")
    return rows


def main(builders, colors, family, title, **sheet):
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    action, out = args[0], args[1]
    only = args[2:]  # opcional: só alguns grupos (pra testar rápido)
    sel = [b for b in builders if not only or b[0] in only]
    if action == "render":
        os.makedirs(out, exist_ok=True)
        render_sheet(sel, colors, os.path.join(out, f"CAP_{family}.png"), title, **sheet)
    elif action == "export":
        os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
        export_fbx(sel, out)
