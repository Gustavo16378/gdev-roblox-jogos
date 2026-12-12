# Cenário de chão de cada mundo: praça base em volta da torre (o Base da torre entra no Socket do meio),
# com plataformas de pouso (Pad + anéis de alvo + luzes), 2 placas grandes (SignPanel = painel liso pro
# SurfaceGui do placar/recorde) e decoração do tema. Octógono de ~96 studs, origem no chão no centro,
# frente = -Y (lado da escada da torre fica livre). Também saem peças soltas: LandingPad e BigSign.
#   python3 plazas.py render <pasta>   -> EEV_plazas.png (as 5 praças) e EEV_plaza_parts.png
#   python3 plazas.py export <arquivo.fbx>
import sys, os, math, random
import bpy  # noqa: F401
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
from kit import Model, main  # noqa: E402,F401
from towers import star_pts, arc  # noqa: E402

PR = 48.0  # raio do octógono
SOCKET_R = 21.0


def place(m, fn, x, y, rot=0.0, *a, **k):
    """Chama fn(m, ...) desenhado em volta da origem e leva tudo pra (x, y) girado em rot (rad)."""
    before = {r: len(v) for r, v in m.parts.items()}
    fn(m, *a, **k)
    R = Matrix.Rotation(rot, 3, "Z")
    for role, objs in m.parts.items():
        for o in objs[before.get(role, 0):]:
            o.location = R @ o.location + Vector((x, y, 0))
            o.rotation_euler.z += rot


def octagon(r):
    return [(r * math.cos(math.pi / 8 + k * math.pi / 4), r * math.sin(math.pi / 8 + k * math.pi / 4)) for k in range(8)]


# ---------------------------------------------------------------- peças comuns

def landing_pad(m, r=7.0):
    m.cyl("Pad", r, 1.2, (0, 0, 0.6), verts=24, bevel=0.3)
    m.torus("PadRing", r * 0.72, 0.28, (0, 0, 1.2), maj=28, mn=5)
    m.torus("PadRing", r * 0.36, 0.28, (0, 0, 1.2), maj=20, mn=5)
    m.cyl("PadRing", r * 0.12, 0.1, (0, 0, 1.22), verts=12, bevel=0)
    for k in range(8):
        a = k / 8 * math.tau
        m.ball("Glow", (0.6, 0.6, 0.35), (math.cos(a) * (r - 0.6), math.sin(a) * (r - 0.6), 1.25), 8, 4)
    # setas apontando pro centro (pousar aqui)
    for k in range(4):
        a = k / 4 * math.tau + math.pi / 4
        o = m.prism("PadRing", [(0, 0.9), (1.0, -0.4), (0.35, -0.4), (0.35, -1.0), (-0.35, -1.0), (-0.35, -0.4), (-1.0, -0.4)], 1.2, 1.32, bevel=0)
        o.rotation_euler = (0, 0, a + math.pi / 2)
        o.location = (math.cos(a) * r * 0.54, math.sin(a) * r * 0.54, 0)


def big_sign(m, w=22.0, h=10.0, lift=6.0):
    """Placa grande em 2 postes, painel virado pra frente (-Y)."""
    for s in (-1, 1):
        m.box("Post", (1.2, 1.2, lift + h + 0.5), (s * (w / 2 - 2), 0.4, (lift + h + 0.5) / 2), 0.2, segs=1)
        m.box("Post", (2.6, 2.6, 0.8), (s * (w / 2 - 2), 0.4, 0.4), 0.2, segs=1)
    m.box("Sign", (w + 1.4, 1.2, h + 1.4), (0, 0.15, lift + h / 2), 0.4, segs=2)
    m.box("SignPanel", (w, 0.3, h), (0, -0.5, lift + h / 2), 0.05, segs=1)
    for k in range(9):
        x = -w / 2 + w * (k + 0.5) / 9
        m.ball("Glow", (0.5, 0.5, 0.5), (x, -0.5, lift + h + 0.75), 6, 4)


def lamp(m, style="classic", h=9.0):
    if style == "classic":
        m.cyl("Post", 0.35, h, (0, 0, h / 2), verts=8, bevel=0.05)
        m.cyl("Post", 0.8, 1.0, (0, 0, 0.5), r2=0.45, verts=8, bevel=0.1)
        m.bar("Post", (0, 0, h - 0.6), (1.4, 0, h - 0.2), 0.14, verts=6)
        m.cyl("Post", 0.6, 0.5, (1.4, 0, h - 0.2), r2=0.2, verts=8, bevel=0.05)
        m.ball("Glow", (0.8, 0.8, 0.9), (1.4, 0, h - 0.75), 8, 6)
    elif style == "modern":
        m.box("Post", (0.5, 0.5, h), (0, 0, h / 2), 0.1, segs=1)
        m.box("Glow", (0.35, 0.6, h * 0.4), (0, -0.2, h * 0.65), 0.05, segs=1)
    elif style == "star":
        m.cyl("Post", 0.3, h, (0, 0, h / 2), verts=8, bevel=0.05)
        o = m.prism("Glow", star_pts(1.2, 0.55), -0.3, 0.3, bevel=0.1, segs=1)
        o.rotation_euler = (math.pi / 2, 0, 0)
        o.location = (0, 0, h + 0.8)
    elif style == "crystal":
        for k, (dx, dy, hh, t) in enumerate(((0, 0, 4.0, 0), (0.8, 0.3, 2.6, 0.35), (-0.7, 0.4, 2.2, -0.4))):
            m.cyl("Glow", 0.55, hh, (dx, dy, hh / 2), r2=0.05, verts=5, bevel=0, rot=(0, t, 0))
        m.ico("Deco1", (2.4, 2.0, 1.0), (0, 0, 0.3), sub=1)


def bench(m, role="Deco1", leg="Post"):
    for s in (-1, 1):
        m.box(leg, (0.4, 1.6, 1.0), (s * 2.2, 0, 0.5), 0.1, segs=1)
    m.box(role, (5.4, 1.8, 0.35), (0, 0, 1.15), 0.12, segs=1)
    m.box(role, (5.4, 0.3, 1.2), (0, 0.85, 1.9), 0.12, segs=1)


def tree_ball(m, h=6.0, r=2.8):
    m.cyl("Trunk", 0.5, h * 0.6, (0, 0, h * 0.3), r2=0.35, verts=8, bevel=0.05)
    m.ico("Leaves", (r * 2, r * 2, r * 1.8), (0, 0, h * 0.6 + r * 0.6), sub=2)


def planter(m, role="Border", size=4.4, tree=True):
    m.box(role, (size, size, 1.6), (0, 0, 0.8), 0.25, segs=1)
    if tree:
        tree_ball(m)


def base_floor(m, sides=8, ring_role="Trim"):
    m.prism("Floor", octagon(PR), 0, 1.0, bevel=0.3, segs=1)
    # moldura do octógono
    pts = octagon(PR - 0.9)
    for k in range(8):
        a, b = pts[k], pts[(k + 1) % 8]
        m.beam("Border", (a[0], a[1], 1.1), (b[0], b[1], 1.1), 1.8, 0.6, bevel=0.1)
    m.cyl("Socket", SOCKET_R, 0.4, (0, 0, 1.2), verts=32, bevel=0.1)
    m.torus(ring_role, SOCKET_R + 1.2, 0.5, (0, 0, 1.1), maj=40, mn=6)
    # caminho da frente até a escada (fica livre de decoração)
    m.box(ring_role, (8, PR - SOCKET_R - 2, 0.25), (0, -(SOCKET_R + PR) / 2, 1.1), 0.1, segs=1)


# ---------------------------------------------------------------- as 5 praças

def _ring_of(m, fn, n, r, a0=0.0, skip_front=True, face_in=True, *args, **kw):
    for k in range(n):
        a = a0 + k / n * math.tau
        d = (a + math.pi / 2 + math.pi) % math.tau - math.pi
        if skip_front and abs(d) < math.radians(22):
            continue
        place(m, fn, math.cos(a) * r, math.sin(a) * r, (a + math.pi / 2) if face_in else 0.0, *args, **kw)


def _on_floor(fn):
    """Decoração desenhada com z=0 no chão: sobe 1 stud (espessura do piso)."""
    def g(m, *a, **k):
        before = {r: len(v) for r, v in m.parts.items()}
        fn(m, *a, **k)
        for role, objs in m.parts.items():
            for o in objs[before.get(role, 0):]:
                o.location.z += 1.0
    return g


F = _on_floor
pad_f, sign_f, lamp_f, bench_f, planter_f = F(landing_pad), F(big_sign), F(lamp), F(bench), F(planter)
kit.MAX_ROLE_TRIS = 12000  # praça é cenário grande: papel pode passar de 4000 sem simplificar


def common(m, lamp_style):
    for a in (-145, -35, 90):
        aa = math.radians(a)
        place(m, pad_f, math.cos(aa) * 34, math.sin(aa) * 34, 0, r=7.0)
    for s in (-1, 1):
        place(m, sign_f, s * 27, 31, s * math.radians(-20), 22, 10, 6)
    _ring_of(m, lamp_f, 8, SOCKET_R + 4.5, a0=math.pi / 8, style=lamp_style)


def plaza_iron(m):
    base_floor(m)
    common(m, "classic")
    for a in (-90 + 40, -90 - 40):  # bancos na frente olhando pra torre
        aa = math.radians(a)
        place(m, bench_f, math.cos(aa) * 30, math.sin(aa) * 30, aa + math.pi / 2)
    for a in (20, 160, 200, 340):
        aa = math.radians(a)
        place(m, planter_f, math.cos(aa) * 40, math.sin(aa) * 40, aa)
    # canteiros de flor em volta do socket
    for k in range(12):
        a = k / 12 * math.tau
        if abs(((a + math.pi / 2 + math.pi) % math.tau) - math.pi) < 0.4:
            continue
        m.ico("Deco2", (1.4, 1.4, 0.9), (math.cos(a) * (SOCKET_R + 2.0), math.sin(a) * (SOCKET_R + 2.0), 1.6), sub=1)


def tree_cube(m):
    m.box("Border", (4.2, 4.2, 1.8), (0, 0, 0.9), 0.2, segs=1)
    m.cyl("Trunk", 0.4, 3.0, (0, 0, 3.0), verts=8, bevel=0.05)
    m.box("Leaves", (3.6, 3.6, 3.6), (0, 0, 5.8), 0.6, segs=2)


def fountain(m):
    m.cyl("Border", 6.0, 1.4, (0, 0, 0.7), verts=24, bevel=0.3)
    m.cyl("Water", 5.3, 0.2, (0, 0, 1.3), verts=24, bevel=0)
    m.cyl("Border", 0.8, 3.0, (0, 0, 2.0), verts=12, bevel=0.1)
    m.cyl("Border", 2.2, 0.4, (0, 0, 3.5), verts=16, bevel=0.1)
    m.ball("Water", (1.6, 1.6, 2.4), (0, 0, 4.6), 10, 6)


def plaza_glass(m):
    base_floor(m)
    common(m, "modern")
    for a in (15, 165, 205, 335):
        aa = math.radians(a)
        place(m, F(tree_cube), math.cos(aa) * 40, math.sin(aa) * 40, aa)
    place(m, F(fountain), 0, 36, 0)
    for a in (-90 + 40, -90 - 40):
        aa = math.radians(a)
        place(m, bench_f, math.cos(aa) * 30, math.sin(aa) * 30, aa + math.pi / 2)
    # faixas de luz no piso (bem cidade grande)
    for k in range(8):
        a = math.pi / 8 + k * math.pi / 4
        if k in (5, 6):
            continue
        o = m.box("Glow", (0.4, 11, 0.12), (0, 0, 1.06), 0, segs=1)
        o.rotation_euler = (0, 0, a + math.pi / 2)
        o.location = (math.cos(a) * 33, math.sin(a) * 33, 1.06)


def fence(m, length=10.0):
    for x in (-length / 2, 0, length / 2):
        m.box("Deco1", (0.7, 0.7, 2.6), (x, 0, 1.3), 0.15, segs=1)
    for z in (0.9, 1.9):
        m.box("Deco1", (length + 0.8, 0.35, 0.45), (0, 0, z), 0.1, segs=1)


def hay(m):
    m.cyl("Deco2", 1.6, 2.6, (0, 0, 1.6), rot=(0, math.pi / 2, 0), verts=12, bevel=0.3)
    m.cyl("Deco1", 1.65, 0.25, (0.6, 0, 1.6), rot=(0, math.pi / 2, 0), verts=12, bevel=0)
    m.cyl("Deco1", 1.65, 0.25, (-0.6, 0, 1.6), rot=(0, math.pi / 2, 0), verts=12, bevel=0)


def mushroom(m, s=1.0):
    m.cyl("Trunk", 0.5 * s, 1.6 * s, (0, 0, 0.8 * s), r2=0.4 * s, verts=8, bevel=0.1)
    m.ball("Deco3", (2.6 * s, 2.6 * s, 1.5 * s), (0, 0, 1.7 * s), 12, 6)
    for k in range(4):
        a = k / 4 * math.tau + 0.4
        m.ball("Spot", (0.5 * s, 0.5 * s, 0.25 * s), (math.cos(a) * 0.8 * s, math.sin(a) * 0.8 * s, 2.25 * s), 6, 4)


def plaza_bean(m):
    base_floor(m, ring_role="Trim")
    common(m, "classic")
    for a, L in ((10, 10), (170, 10), (35, 8), (145, 8)):
        aa = math.radians(a)
        place(m, F(fence), math.cos(aa) * 43, math.sin(aa) * 43, aa + math.pi / 2, L)
    for (x, y, r) in ((-38, 10, 0.3), (38, 12, -0.4), (-15, 40, 0.1)):
        place(m, F(hay), x, y, r)
    for (x, y, s) in ((-40, -8, 1.3), (40, -6, 1.0), (14, 41, 1.5), (-44, 20, 0.9)):
        place(m, F(mushroom), x, y, 0, s)
    for (x, y) in ((-28, -30), (28, -28)):
        place(m, F(tree_ball), x, y, 0)


def puff(m, s=1.0):
    for (x, y, z, r) in ((0, 0, 1.2, 2.6), (1.8, 0.3, 0.9, 1.9), (-1.8, 0.2, 0.9, 1.9), (0.3, -1.4, 0.9, 1.7), (0, 1.4, 1.0, 1.8)):
        m.ball("Deco1", (r * s, r * s, r * 0.8 * s), (x * s, y * s, z * s), 10, 6)


def mini_rainbow(m):
    for k, role in enumerate(("Deco2", "Deco3", "Trim")):
        m.tube(role, [(p[0], 0, p[2]) for p in arc(0, 0, 7 - k * 1.1, 7 - k * 1.1, 0, math.pi, 14, 0)], 0.55, verts=6)
    place(m, puff, -7, 0, 0, 0.9)
    place(m, puff, 7, 0, 0, 0.9)


def plaza_cloud(m):
    base_floor(m)
    common(m, "star")
    # nuvens fofas na borda
    for k in range(10):
        a = k / 10 * math.tau + 0.2
        if abs(((a + math.pi / 2 + math.pi) % math.tau) - math.pi) < 0.45:
            continue
        place(m, puff, math.cos(a) * (PR - 1), math.sin(a) * (PR - 1), a, 2.0)
    place(m, F(mini_rainbow), 0, 40, 0)


def rover(m):
    m.box("Deco2", (4, 6, 1.8), (0, 0, 2.0), 0.4, segs=2)
    for sx in (-1, 1):
        for y in (-2, 0, 2):
            m.cyl("Post", 0.9, 0.7, (sx * 2.3, y, 0.9), rot=(0, math.pi / 2, 0), verts=10, bevel=0.15)
    m.cyl("Post", 0.15, 2.6, (1.2, 1.8, 4.0), verts=6, bevel=0)
    m.cyl("Deco3", 1.3, 0.4, (1.2, 1.8, 5.4), r2=0.3, rot=(0.6, 0, 0), verts=12, bevel=0.05)
    m.box("Deco3", (2.2, 0.4, 1.0), (0, -3.0, 2.3), 0.1, segs=1)
    m.ball("Glow", (0.5, 0.3, 0.5), (-1.0, -3.2, 2.4), 6, 4)


def crater(m, r=4.0):
    m.torus("Deco1", r, r * 0.22, (0, 0, 0.0), maj=16, mn=5)


def plaza_moon(m):
    base_floor(m)
    common(m, "crystal")
    for (x, y, r) in ((-36, 6, 4.5), (39, 14, 3.5), (-20, 38, 3.0), (24, -40, 2.5)):
        o_before = len(m.parts.get("Deco1", []))
        place(m, F(crater), x, y, 0, r)
        for o in m.parts["Deco1"][o_before:]:
            o.scale = (1, 1, 0.5)
    place(m, F(rover), 14, 38, math.radians(-25))
    rnd = random.Random(2)
    for (x, y) in ((-42, -12), (44, -2), (-30, 30), (36, 30), (-14, -42)):
        m.ico("Deco1", (rnd.uniform(3, 5), rnd.uniform(3, 4.5), rnd.uniform(2, 3)), (x, y, 1.6), sub=1, rot=(0.2, 0.1, rnd.uniform(0, 3)))


PLAZAS = [("PlazaIron", plaza_iron), ("PlazaGlass", plaza_glass), ("PlazaBean", plaza_bean), ("PlazaCloud", plaza_cloud), ("PlazaMoon", plaza_moon)]
PARTS = [("LandingPad", landing_pad), ("BigSign", big_sign)]
BUILDERS = PLAZAS + PARTS
LIMITS = {g: 20000 for g, _ in PLAZAS}
LIMITS.update({"LandingPad": 3000, "BigSign": 3000})

COMMON = {"Pad": (240, 242, 250), "PadRing": (255, 140, 40), "Glow": (255, 230, 140), "Sign": (60, 70, 100),
          "SignPanel": (30, 36, 56), "Post": (90, 96, 120), "Trunk": (140, 100, 70), "Leaves": (100, 200, 90), "Spot": (255, 255, 255)}
COLORS = {
    "*": COMMON,
    "PlazaIron": {"Floor": (226, 214, 196), "Border": (180, 140, 110), "Socket": (196, 180, 160), "Trim": (150, 98, 66),
                  "Deco1": (150, 98, 66), "Deco2": (255, 120, 160), "Post": (60, 66, 80)},
    "PlazaGlass": {"Floor": (200, 210, 225), "Border": (240, 244, 252), "Socket": (170, 185, 205), "Trim": (70, 92, 140),
                   "Deco1": (240, 244, 252), "Water": (110, 196, 245), "Leaves": (80, 190, 110), "Glow": (140, 220, 255)},
    "PlazaBean": {"Floor": (120, 196, 90), "Border": (150, 110, 75), "Socket": (160, 120, 85), "Trim": (205, 170, 120),
                  "Deco1": (170, 120, 80), "Deco2": (240, 210, 110), "Deco3": (235, 80, 70)},
    "PlazaCloud": {"Floor": (235, 240, 255), "Border": (200, 215, 255), "Socket": (215, 225, 255), "Trim": (255, 225, 90),
                   "Deco1": (255, 255, 255), "Deco2": (255, 150, 190), "Deco3": (150, 200, 255), "Post": (255, 200, 120),
                   "Glow": (255, 225, 90), "Pad": (255, 255, 255), "PadRing": (255, 150, 200)},
    "PlazaMoon": {"Floor": (150, 150, 170), "Border": (100, 96, 130), "Socket": (120, 116, 150), "Trim": (255, 210, 110),
                  "Deco1": (120, 120, 140), "Deco2": (230, 232, 240), "Deco3": (255, 210, 110), "Glow": (160, 230, 255),
                  "Post": (70, 70, 90), "PadRing": (120, 220, 255)},
    "LandingPad": {}, "BigSign": {},
}
CAPTIONS = {"PlazaIron": "Praça de Ferro", "PlazaGlass": "Praça da Cidade", "PlazaBean": "Praça da Fazenda",
            "PlazaCloud": "Praça das Nuvens", "PlazaMoon": "Base Lunar", "LandingPad": "LandingPad", "BigSign": "BigSign"}

def with_tower(plaza_fn, key):
    """Só pra folha de prévia: praça + Base da torre do mundo no círculo do meio (papéis da torre com prefixo T)."""
    import towers

    def fn(m):
        plaza_fn(m)
        t = Model("tmp")
        towers.PARTS[key][0](t)
        for role, objs in t.parts.items():
            for o in objs:
                o.location.z += 1.4
                m.add("T" + role, o)
    return fn


def preview_colors():
    import towers
    cols = {g: dict(v) for g, v in COLORS.items()}
    for (g, _), key in zip(PLAZAS, towers.PARTS):
        cols[g].update({"T" + r: c for r, c in towers.PAL[key].items()})
    return cols


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if args[0] == "render":
        os.makedirs(args[1], exist_ok=True)
        k = float(os.environ.get("EEV_SCALE", "1"))
        import towers
        prev = [(g, with_tower(fn, key)) for (g, fn), key in zip(PLAZAS, towers.PARTS)]
        kit.render_sheet(prev, preview_colors(), os.path.join(args[1], "EEV_plazas.png"),
                         title="Praças de cada mundo, com o Base da torre no círculo do meio (escada na frente)",
                         res=(int(1600 * k), int(900 * k)), yaw=0, view=(0.0, -1.0, 0.9), gap=0.08, captions=CAPTIONS, rows=2,
                         emit_strength=1.5)
        kit.render_sheet(PARTS, COLORS, os.path.join(args[1], "EEV_plaza_parts.png"), title="Peças soltas: plataforma de pouso e placa grande",
                         res=(int(1200 * k), int(600 * k)), yaw=-20, view=(0.0, -1.0, 0.45), gap=0.3, captions=CAPTIONS, emit_strength=1.5)
    else:
        main(BUILDERS, COLORS, "plazas", "", limits=LIMITS)
