# As 8 asas, da mais simples à mais rara (cada nível plana mais e pega mais moeda):
#   WingFeather (pena) -> WingButterfly -> WingBat -> WingAngel -> WingDragon -> WingCrystal -> WingFire -> WingRainbow
# Diferente dos cenários, a ORIGEM da asa é o ponto onde ela prende nas costas (centro do papel Mount):
# o jogo solda o Mount no UpperTorso (atrás, +Y no Blender = costas do boneco, já que a frente é -Y).
# Abrem pros lados (±X), varridas um pouco pra trás e pra cima. Envergadura cresce com o nível (3 a 10 studs).
#   python3 wings.py render <pasta>   -> EEV_wings.png
#   python3 wings.py export <arquivo.fbx>
import sys, os, math, random
import bpy  # noqa: F401
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, main  # noqa: E402

BACK = 0.35  # quanto a asa sai pra trás do ponto de encaixe


def side_xf(s, sweep=18.0, lift=0.0, dy=0.0, roll=0.0):
    """Leva (u, y, v) do desenho da asa (u pra fora, v pra cima) para o lado s (-1 esquerda, 1 direita)."""
    sw = math.radians(sweep)
    rl = math.radians(roll)

    def f(p):
        u, y, v = p.x, p.y, p.z
        # roll: gira no plano (u, v) em volta do encaixe (asa mais aberta pra cima ou pra baixo)
        u, v = u * math.cos(rl) - v * math.sin(rl), u * math.sin(rl) + v * math.cos(rl)
        x = s * u * math.cos(sw)
        yy = BACK + dy + y + u * math.sin(sw)
        return Vector((x, yy, v + lift))
    return f


def mount(m):
    m.box("Mount", (1.3, 0.45, 1.3), (0, 0.1, 0), 0.15, segs=1)
    m.cyl("Mount", 0.45, 0.6, (0, 0.35, 0.0), rot=(math.pi / 2, 0, 0), verts=12, bevel=0.08)


def blade(length, width, n=7, tip=0.0, base_w=None):
    """Contorno de pena/folha: ponta arredondada, base estreita. Eixo ao longo de +u."""
    bw = width * 0.35 if base_w is None else base_w
    up, dn = [], []
    for k in range(n + 1):
        t = k / n
        w = bw + (width - bw) * math.sin(min(1, t * 1.6) * math.pi / 2)
        w *= math.cos(max(0, t - 0.55) / 0.45 * math.pi / 2) ** 0.7 if t > 0.55 else 1
        up.append((t * length, w / 2 + tip * t))
        dn.append((t * length, -w / 2 + tip * t))
    return up + list(reversed(dn[:-1]))


def rot2(pts, ang, ox=0.0, oy=0.0):
    c, s = math.cos(ang), math.sin(ang)
    return [(ox + x * c - y * s, oy + x * s + y * c) for x, y in pts]


def ellipse(cx, cy, rx, ry, n=14, ang=0.0):
    pts = [(rx * math.cos(k / n * math.tau), ry * math.sin(k / n * math.tau)) for k in range(n)]
    return rot2(pts, ang, cx, cy)


# ---------------------------------------------------------------- 1. pena pequena

def wing_feather(m):
    mount(m)
    for s in (-1, 1):
        for k, (L, W, a, dy) in enumerate(((2.0, 0.75, 22, 0.0), (1.55, 0.6, -8, 0.08), (1.1, 0.5, -34, 0.16))):
            pts = rot2(blade(L, W, 7), math.radians(a), 0.4, 0.15)
            m.plate("Main", pts, 0.12, side_xf(s, 20, dy=dy), bevel=0.04)
            q0 = rot2([(0.0, 0)], math.radians(a), 0.4, 0.15)[0]
            q1 = rot2([(L * 0.85, 0)], math.radians(a), 0.4, 0.15)[0]
            f = side_xf(s, 20, dy=dy + 0.08)
            m.bar("Accent", f(Vector((q0[0], 0, q0[1]))), f(Vector((q1[0], 0, q1[1]))), 0.05, verts=5)


# ---------------------------------------------------------------- 2. borboleta

def wing_butterfly(m):
    mount(m)
    for s in (-1, 1):
        f = side_xf(s, 15)
        up = ellipse(1.45, 0.95, 1.5, 1.05, 18, math.radians(28))
        lo = ellipse(1.05, -0.65, 0.95, 0.8, 16, math.radians(-30))
        m.plate("Edge", [(x, y) for x, y in rot2(ellipse(0, 0, 1.6, 1.15, 18), math.radians(28), 1.45, 0.95)], 0.08, f)
        m.plate("Main", up, 0.16, f, bevel=0.05)
        m.plate("Edge", rot2(ellipse(0, 0, 1.05, 0.9, 16), math.radians(-30), 1.05, -0.65), 0.08, f)
        m.plate("Main2", lo, 0.16, f, bevel=0.05)
        for g in (side_xf(s, 15, dy=0.1), side_xf(s, 15, dy=-0.1)):  # pintas dos dois lados
            for cx, cy, r in ((1.9, 1.3, 0.38), (1.1, 0.75, 0.25), (2.4, 0.75, 0.2), (1.1, -0.75, 0.28)):
                m.plate("Spot", ellipse(cx, cy, r, r * 0.85, 10), 0.06, g)
        m.bar("Body", f(Vector((0.1, 0, 0.2))), f(Vector((0.35, 0, 0.0))), 0.12, verts=6)
    # anteninhas no encaixe
    for s in (-1, 1):
        m.tube("Body", [(s * 0.2, 0.35, 0.5), (s * 0.4, 0.4, 1.2), (s * 0.7, 0.42, 1.6)], 0.05, verts=5, caps=True)
        m.ball("Body", (0.22, 0.22, 0.22), (s * 0.72, 0.42, 1.65), 8, 6)


# ---------------------------------------------------------------- 3. morcego / 5. dragão (membrana com dedos)

def membrane(m, s, span, height, fingers, sweep, role_m="Main", role_b="Bone", bone_r=0.12, scallop=0.35, droop=0.0):
    """Asa de membrana: braço até o 'pulso', dedos abrindo em leque, borda de trás recortada."""
    f = side_xf(s, sweep)
    wrist = (span * 0.42, height * 0.62)
    tips = []
    for k in range(fingers):
        t = k / (fingers - 1)
        a = math.radians(30 - 95 * t)
        L = span * (0.62 - 0.12 * t)
        tips.append((wrist[0] + math.cos(a) * L, wrist[1] + math.sin(a) * L - droop * t))
    outline = [(0.2, 0.25), wrist]
    outline.append((tips[0][0] - span * 0.06, tips[0][1] + 0.12))
    outline.append(tips[0])
    for k in range(1, fingers):
        a, b = tips[k - 1], tips[k]
        mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        to_w = (wrist[0] - mid[0], wrist[1] - mid[1])
        ln = math.hypot(*to_w)
        sc = scallop * math.hypot(b[0] - a[0], b[1] - a[1])
        outline.append((mid[0] + to_w[0] / ln * sc, mid[1] + to_w[1] / ln * sc))
        outline.append(b)
    outline.append((0.35, -height * 0.15))
    m.plate(role_m, outline, 0.12, f)
    g = side_xf(s, sweep, dy=0.08)
    W = Vector((wrist[0], 0, wrist[1]))
    m.tube(role_b, [g(Vector((0.2, 0, 0.3))), g(Vector((span * 0.2, 0, height * 0.55))), g(W)], bone_r * 1.5, verts=6)
    for tx, ty in tips:
        m.tube(role_b, [g(W), g(Vector((tx, 0, ty)))], bone_r, verts=5, r_end=bone_r * 0.4)
    return g, W, tips


def wing_bat(m):
    mount(m)
    for s in (-1, 1):
        g, W, tips = membrane(m, s, 3.4, 2.0, 4, 16, scallop=0.32)
        m.cyl("Bone", 0.16, 0.45, g(W + Vector((0, 0, 0.25))), r2=0.02, verts=6, bevel=0)  # garrinha


def wing_dragon(m):
    mount(m)
    for s in (-1, 1):
        g, W, tips = membrane(m, s, 5.0, 2.8, 5, 14, bone_r=0.2, scallop=0.38, droop=0.4)
        # chifrinhos ao longo do braço e garra no pulso
        for k in range(3):
            t = 0.3 + k * 0.25
            p = g(Vector((W.x * t, 0, 0.3 + (W.z - 0.3) * t)))
            m.cyl("Spike", 0.16, 0.6, p + Vector((0, 0, 0.3)), r2=0.0, verts=5, bevel=0)
        m.cyl("Spike", 0.24, 0.8, g(W + Vector((0.1, 0, 0.45))), r2=0.0, verts=6, bevel=0, rot=(0, s * 0.4, 0))
        for tx, ty in tips:
            m.ball("Spike", (0.28, 0.28, 0.28), g(Vector((tx, 0, ty))), 6, 4)
        # escamas: losangos de tom diferente perto do corpo
        for k, (u, v) in enumerate(((1.0, 0.9), (1.6, 1.3), (1.4, 0.3), (2.2, 0.8))):
            m.plate("Scale", [(u, v + 0.25), (u + 0.25, v), (u, v - 0.25), (u - 0.25, v)], 0.05, side_xf(s, 14, dy=0.1))


# ---------------------------------------------------------------- 4. anjo

def feather_fan(m, s, rows, sweep, role_by_row, dy_step=0.07, bevel=0.0):
    """Leque de penas em fileiras (primárias, secundárias, coberteiras)."""
    for r, (n, L, W, a0, a1, origin, rot_scale) in enumerate(rows):
        role = role_by_row[r]
        for k in range(n):
            t = k / max(1, n - 1)
            a = math.radians(a0 + (a1 - a0) * t)
            ox = origin[0] + origin[2] * t
            oy = origin[1] + origin[3] * t
            Lk = L * (1 - rot_scale * t)
            pts = rot2(blade(Lk, W, 6), a, ox, oy)
            m.plate(role, pts, 0.1, side_xf(s, sweep, dy=r * dy_step + k * 0.004), bevel=bevel)


def wing_angel(m):
    mount(m)
    rows = [
        # n, comprimento, largura, ângulo inicial, final, origem (x, y, dx, dy), afinamento
        (7, 3.2, 0.8, 18, -62, (1.7, 1.2, 1.2, 0.0), 0.25),
        (6, 2.2, 0.75, 30, -50, (0.8, 0.95, 1.4, 0.35), 0.15),
        (5, 1.3, 0.7, 40, -30, (0.4, 1.0, 1.6, 0.6), 0.1),
    ]
    for s in (-1, 1):
        feather_fan(m, s, rows, 20, ("Main", "Main", "Accent"))
        f = side_xf(s, 20, dy=0.25)
        m.tube("Gold", [f(Vector((0.3, 0, 0.6))), f(Vector((1.5, 0, 1.45))), f(Vector((2.8, 0, 1.65))), f(Vector((3.4, 0, 1.4)))], 0.13, verts=6)
    m.torus("Glow", 0.8, 0.09, (0, BACK + 0.2, 2.3), rot=(math.radians(75), 0, 0), maj=20, mn=5)  # aureolazinha


# ---------------------------------------------------------------- 6. cristal

def shard(m, role, base, direction, length, r, sides=5):
    """Cristal: bipirâmide alongada facetada."""
    d = Vector(direction).normalized()
    b = Vector(base)
    ref = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
    x = ref.cross(d).normalized()
    y = d.cross(x)
    ring = [b + d * (length * 0.22) + (x * math.cos(k / sides * math.tau) + y * math.sin(k / sides * math.tau)) * r for k in range(sides)]
    import bmesh
    from kit import _new_obj, flat
    bm = bmesh.new()
    v0 = bm.verts.new(b)
    v1 = bm.verts.new(b + d * length)
    vr = [bm.verts.new(p) for p in ring]
    for k in range(sides):
        j = (k + 1) % sides
        bm.faces.new((v0, vr[j], vr[k]))
        bm.faces.new((vr[k], vr[j], v1))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    o = _new_obj("shard", bm)
    flat(o)
    return m.add(role, o)


def wing_crystal(m):
    mount(m)
    for s in (-1, 1):
        f = side_xf(s, 18)
        arm = [Vector((0.3, 0, 0.4)), Vector((1.8, 0, 1.7)), Vector((3.6, 0, 2.2))]
        m.tube("Gold", [f(p) for p in arm], 0.16, verts=6)
        rnd = random.Random(5)
        for k in range(8):
            t = k / 7
            base = arm[0].lerp(arm[1], min(1, t * 2)) if t < 0.5 else arm[1].lerp(arm[2], (t - 0.5) * 2)
            a = math.radians(70 - 150 * t)
            L = 1.8 + 2.4 * math.sin(math.pi * (0.25 + 0.6 * t)) + rnd.uniform(-0.2, 0.2)
            dvec = Vector((math.cos(a), 0, math.sin(a)))
            p0, p1 = f(base), f(base + dvec)
            shard(m, "Crystal", p0, p1 - p0, L, 0.32 + 0.12 * math.sin(math.pi * t))
            if k % 2 == 0:
                q0, q1 = f(base + Vector((0, 0.12, 0))), f(base + Vector((0, 0.12, 0)) + dvec)
                shard(m, "Glow", q0, q1 - q0, L * 0.55, 0.16)
        m.ico("Gem", (0.6, 0.4, 0.6), f(arm[1] + Vector((0, 0.15, 0))), sub=1)


# ---------------------------------------------------------------- 7. fogo

def flame(L, W, n=10, waves=3, amp=0.18):
    """Contorno de labareda: base larga, ondas nas bordas e ponta fina curvada."""
    up, dn = [], []
    for k in range(n + 1):
        t = k / n
        w = W * (1 - t) ** 0.8 * (0.6 + 0.4 * math.sin(math.pi * min(1, t * 2.5)))
        bend = 0.25 * W * t * t
        wob = amp * W * math.sin(t * waves * math.pi) * (1 - t)
        up.append((t * L, w / 2 + bend + wob))
        dn.append((t * L, -w / 2 + bend - wob * 0.6))
    return up + list(reversed(dn[:-1]))


def wing_fire(m):
    mount(m)
    for s in (-1, 1):
        for k in range(6):
            t = k / 5
            a = math.radians(55 - 105 * t)
            L = 3.0 + 1.8 * math.sin(math.pi * (0.2 + 0.7 * t))
            o = (0.3 + 1.0 * t, 0.6 + 0.6 * math.sin(math.pi * t))
            m.plate("Fire", rot2(flame(L, 1.3, 10), a, *o), 0.14, side_xf(s, 18, dy=-k * 0.01))
            m.plate("Glow", rot2(flame(L * 0.62, 0.7, 8, amp=0.1), a, o[0] + math.cos(a) * 0.15, o[1] + math.sin(a) * 0.15),
                    0.1, side_xf(s, 18, dy=0.1 - k * 0.01))
        f = side_xf(s, 18, dy=0.2)
        for p in ((1.2, 1.9), (2.8, 2.4), (3.6, 0.6), (2.2, -0.9)):
            m.ico("Ember", (0.3, 0.3, 0.3), f(Vector((p[0], 0, p[1]))), sub=1)


# ---------------------------------------------------------------- 8. arco-íris

RAINBOW_ROLES = ("Red", "Orange", "Yellow", "Green", "Blue", "Purple")


def wing_rainbow(m):
    mount(m)
    for s in (-1, 1):
        # cada fileira de penas tem uma cor: de fora (vermelho) pra dentro (roxo)
        for r, role in enumerate(RAINBOW_ROLES):
            n = 7 - r // 2
            L = 4.2 - r * 0.55
            for k in range(n):
                t = k / (n - 1)
                a = math.radians(40 - 115 * t)
                o = (0.5 + r * 0.12, 0.8 + r * 0.05)
                pts = rot2(blade(L, 0.9 - r * 0.05, 6), a, *o)
                m.plate(role, pts, 0.09, side_xf(s, 18, dy=r * 0.07 + k * 0.003))
        f = side_xf(s, 18, dy=0.55)
        for (u, v, sz) in ((2.0, 2.2, 0.35), (3.5, 0.4, 0.3), (1.4, -1.2, 0.25), (3.0, 1.6, 0.22)):
            from towers import star_pts
            m.plate("Glow", [(u + x, v + y) for x, y in star_pts(sz, sz * 0.45)], 0.08, f)


BUILDERS = [
    ("WingFeather", wing_feather),
    ("WingButterfly", wing_butterfly),
    ("WingBat", wing_bat),
    ("WingAngel", wing_angel),
    ("WingDragon", wing_dragon),
    ("WingCrystal", wing_crystal),
    ("WingFire", wing_fire),
    ("WingRainbow", wing_rainbow),
]
LIMITS = {g: 4000 for g, _ in BUILDERS}

COLORS = {
    "*": {"Mount": (90, 96, 120)},
    "WingFeather": {"Main": (250, 250, 255), "Accent": (150, 200, 255)},
    "WingButterfly": {"Main": (255, 150, 60), "Main2": (255, 110, 120), "Edge": (60, 40, 80), "Spot": (255, 245, 210), "Body": (60, 40, 80)},
    "WingBat": {"Main": (120, 70, 170), "Bone": (60, 36, 90)},
    "WingAngel": {"Main": (252, 252, 255), "Accent": (255, 236, 190), "Gold": (255, 200, 70), "Glow": (255, 230, 120)},
    "WingDragon": {"Main": (220, 60, 60), "Bone": (120, 30, 40), "Spike": (255, 220, 160), "Scale": (255, 130, 80)},
    "WingCrystal": {"Crystal": (120, 230, 255), "Glow": (200, 250, 255), "Gold": (220, 230, 255), "Gem": (180, 120, 255)},
    "WingFire": {"Fire": (255, 110, 30), "Glow": (255, 220, 80), "Ember": (255, 160, 40)},
    "WingRainbow": {"Red": (255, 80, 90), "Orange": (255, 160, 60), "Yellow": (255, 225, 70), "Green": (90, 210, 110),
                    "Blue": (80, 160, 255), "Purple": (170, 110, 255), "Glow": (255, 255, 220)},
}
CAPTIONS = {
    "WingFeather": "1 Pena", "WingButterfly": "2 Borboleta", "WingBat": "3 Morcego", "WingAngel": "4 Anjo",
    "WingDragon": "5 Dragão", "WingCrystal": "6 Cristal", "WingFire": "7 Fogo", "WingRainbow": "8 Arco-íris",
}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "wings", "Asas (vistas de costas, origem = encaixe nas costas)", limits=LIMITS,
         res=(1600, 440), yaw=180, view=(0.15, -1.0, 0.22), gap=0.1, lift=True, captions=CAPTIONS)
