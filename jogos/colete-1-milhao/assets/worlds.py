# Kit de cenário dos 5 mundos (cada modelo < 5000 triângulos, tamanho em studs, frente = -Y, origem no chão).
#  1 Vila de Biscoito     Gingerhouse_A (casa de gengibre), Gingerhouse_B (torre), CookieFence, GumdropBush
#  2 Floresta de Pirulito LollipopTree_A (espiral), LollipopTree_B (bola listrada), LollipopTree_C (trio), CandyMushroom
#  3 Rio de Chocolate     WaferBridge (vão de 24 no eixo X), ChocoRock, MallowStones, ChocoFountain
#  4 Vulcão de Bala       CandyVolcano, CandyCrystals, Jawbreaker
#  5 Nuvem de Algodão-doce CottonCloud, CottonCandyTree, RainbowArch
#   python3 worlds.py render <pasta>        -> C1M_world1_cookie.png ... C1M_world5_cotton.png
#   python3 worlds.py export <arquivo.fbx>
import math, os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, main, sparkle, star_pts, render_sheet, PREVIEW_COPY  # noqa: E402,F401

R90 = (math.pi / 2, 0, 0)


def jitter(o, amt, seed=1, keep_bottom=True):
    """Bagunça os vértices de leve (pedra, nuvem) sem soltar a base do chão."""
    random.seed(seed)
    cache = {}
    for v in o.data.vertices:
        k = (round(v.co.x, 3), round(v.co.y, 3), round(v.co.z, 3))
        if k not in cache:
            cache[k] = (random.uniform(-amt, amt), random.uniform(-amt, amt), random.uniform(-amt, amt))
        d = cache[k]
        v.co.x += d[0]
        v.co.y += d[1]
        if not (keep_bottom and v.co.z < 0.05):
            v.co.z += d[2]
    return o


def gumdrop(m, role, loc, s=1.0, sugar=True):
    x, y, z = loc
    prof = [(0, 0), (0.5, 0), (0.56, 0.08), (0.52, 0.38), (0.4, 0.66), (0.22, 0.84), (0, 0.9)]
    m.lathe(role, [(r * s, zz * s * 1.1) for r, zz in prof], loc=loc, steps=10, sharp=70)


def drips(m, role, a, b, n, r=0.25, Lmax=0.9, seed=1):
    """Glacê escorrendo de uma borda reta a->b: cordão + gotas penduradas."""
    random.seed(seed)
    m.bar(role, a, b, r, verts=6)
    for i in range(n):
        t = (i + 0.5) / n
        p = [a[k] + (b[k] - a[k]) * t for k in range(3)]
        L = random.uniform(0.3, Lmax)
        m.bar(role, p, (p[0], p[1], p[2] - L), r * 0.75, verts=5, caps=False)
        m.ball(role, r * 1.9, (p[0], p[1], p[2] - L), 7, 4)


def cane(m, a, b, r, n, roles=("Icing", "Stripe")):
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        p0 = [a[k] + (b[k] - a[k]) * t0 for k in range(3)]
        p1 = [a[k] + (b[k] - a[k]) * t1 for k in range(3)]
        m.tube(roles[i % 2], [p0, p1], r, verts=8, caps=(i in (0, n - 1)))


def frosting_base(m, r, h=0.6, role="Base", steps=16):
    m.lathe(role, [(0, 0), (r, 0), (r * 1.02, h * 0.4), (r * 0.85, h), (0, h * 1.1)], steps=steps, sharp=60)


# ============================================================ 1 Vila de Biscoito

def gingerhouse_a(m):
    W, Dp, Hw = 10.0, 9.0, 7.0
    m.box("Wall", (W, Dp, Hw), (0, 0, Hw / 2), 0.35)
    ang = math.radians(40)
    half = Dp / 2 + 0.7
    L = half / math.cos(ang)
    rise = half * math.tan(ang)
    # empenas: triângulo no plano YZ, extrudado ao longo de X (cumeeira corre em X)
    m.prism("Wall", [(-Dp / 2 + 0.05, Hw - 0.1), (Dp / 2 - 0.05, Hw - 0.1), (0, Hw + (Dp / 2) * math.tan(ang) - 0.1)],
            -W / 2 + 0.05, W / 2 - 0.05, bevel=0.2, rot=(math.pi / 2, 0, math.pi / 2))
    for s in (-1, 1):
        m.box("Roof", (W + 1.6, L, 0.9), (0, s * half / 2, Hw + rise / 2 + 0.25), 0.3, rot=(-s * ang, 0, 0))
        # glacê na borda de baixo do telhado
        y = s * (half + 0.05)
        drips(m, "Icing", (-W / 2 - 0.8, y, Hw + 0.05), (W / 2 + 0.8, y, Hw + 0.05), 9, 0.28, 1.0, seed=3 + s)
        # glacê nas beiradas inclinadas (empena)
        for sx in (-1, 1):
            m.bar("Icing", (sx * (W / 2 + 0.8), y, Hw + 0.05), (sx * (W / 2 + 0.8), 0, Hw + rise + 0.45), 0.26, verts=8)
    for i in range(5):
        gumdrop(m, ("GumA", "GumB", "GumC")[i % 3], (-3.6 + i * 1.8, 0, Hw + rise + 0.4), 1.4)
    # porta de barra de chocolate em arco
    arch = [(-1.3, 0), (1.3, 0)] + [(math.cos(a) * 1.3, 2.6 + math.sin(a) * 1.3) for a in [k / 8 * math.pi for k in range(9)]]
    m.plate("Door", arch, 0.5, (0, -Dp / 2 - 0.1, 0))
    for zz in (1.0, 2.2):
        m.box("Door", (2.2, 0.2, 0.08), (0, -Dp / 2 - 0.4, zz), 0.0)
    m.ball("Gold", 0.35, (0.8, -Dp / 2 - 0.45, 1.8), 8, 5)
    m.tube("Icing", [(math.cos(a) * 1.55, -Dp / 2 - 0.3, (2.6 + math.sin(a) * 1.55) if a <= math.pi else 0)
                     for a in [k / 10 * math.pi for k in range(11)]], 0.2, verts=6)
    for s in (-1, 1):
        m.bar("Icing", (s * 1.55, -Dp / 2 - 0.3, 0), (s * 1.55, -Dp / 2 - 0.3, 2.6), 0.2, verts=6)
        cane(m, (s * 2.6, -Dp / 2 - 0.9, 0), (s * 2.6, -Dp / 2 - 0.9, 3.6), 0.28, 6)
        m.tube("Stripe", [(s * 2.6, -Dp / 2 - 0.9, 3.6), (s * 2.6, -Dp / 2 - 0.9, 4.1), (s * 2.9, -Dp / 2 - 0.9, 4.4),
                          (s * 3.3, -Dp / 2 - 0.9, 4.1)], 0.28, verts=8)
        # janela redonda com cruz de glacê
        wx = s * 3.3
        m.cyl("Window", 1.05, 0.3, (wx, -Dp / 2 - 0.05, 4.4), rot=R90, verts=16, bevel=0.05)
        m.torus("Icing", 1.1, 0.2, (wx, -Dp / 2 - 0.2, 4.4), rot=R90, maj=16, mn=5)
        m.bar("Icing", (wx - 1.0, -Dp / 2 - 0.2, 4.4), (wx + 1.0, -Dp / 2 - 0.2, 4.4), 0.12, verts=5)
        m.bar("Icing", (wx, -Dp / 2 - 0.2, 3.4), (wx, -Dp / 2 - 0.2, 5.4), 0.12, verts=5)
    for sx in (-1, 1):  # quinas com glacê ondulado
        for sy in (-1, 1):
            m.tube("Icing", [(sx * (W / 2 + 0.02) + sx * 0.12 * (k % 2), sy * (Dp / 2 + 0.02), k * Hw / 6) for k in range(7)], 0.22, verts=6)
    # chaminé
    m.box("Wall", (1.6, 1.6, 3.2), (2.8, 2.4, Hw + 3.4), 0.2)
    drips(m, "Icing", (2.0, 1.6, Hw + 5.0), (3.6, 1.6, Hw + 5.0), 3, 0.22, 0.6, seed=9)
    m.box("Icing", (1.9, 1.9, 0.4), (2.8, 2.4, Hw + 5.1), 0.15)


def gingerhouse_b(m):
    R, Hw = 3.8, 9.0
    m.cyl("Wall", R, Hw, (0, 0, Hw / 2), verts=20, bevel=0.3)
    m.cyl("Roof", R + 1.2, 6.5, (0, 0, Hw + 3.25), verts=20, r2=0.25, bevel=0.15)
    random.seed(4)
    m.torus("Icing", R + 1.05, 0.32, (0, 0, Hw + 0.05), maj=24, mn=6)
    for k in range(14):
        a = k / 14 * math.tau
        L = random.uniform(0.4, 1.1)
        p = (math.cos(a) * (R + 1.05), math.sin(a) * (R + 1.05), Hw)
        m.bar("Icing", p, (p[0], p[1], p[2] - L), 0.22, verts=5, caps=False)
        m.ball("Icing", 0.45, (p[0], p[1], p[2] - L), 7, 4)
    for k in range(3):  # espiral de glacê no telhado
        pts = [(math.cos(t * 2.2 + k * 2.1) * (R + 1.1) * (1 - t * 0.92), math.sin(t * 2.2 + k * 2.1) * (R + 1.1) * (1 - t * 0.92),
                Hw + 0.2 + t * 6.2) for t in [i / 12 for i in range(13)]]
        m.tube("Icing", pts, 0.2, verts=6)
    gumdrop(m, "GumB", (0, 0, Hw + 6.3), 1.6)
    arch = [(-1.2, 0), (1.2, 0)] + [(math.cos(a) * 1.2, 2.3 + math.sin(a) * 1.2) for a in [k / 8 * math.pi for k in range(9)]]
    m.plate("Door", arch, 0.8, (0, -R + 0.15, 0))
    m.tube("Icing", [(math.cos(a) * 1.45, -R - 0.3, 2.3 + math.sin(a) * 1.45) for a in [k / 10 * math.pi for k in range(11)]], 0.18, verts=6)
    m.cyl("Window", 0.9, 0.6, (0, -R + 0.1, 6.2), rot=R90, verts=16, bevel=0.05)
    m.torus("Icing", 0.95, 0.18, (0, -R - 0.25, 6.2), rot=R90, maj=16, mn=5)
    for a in (-0.75, 0.75, 2.4, -2.4):  # balas de hortelã na parede
        p = (math.sin(a) * (R + 0.05), -math.cos(a) * (R + 0.05), 3.8 + (0.8 if abs(a) > 1 else 0))
        m.cyl("Icing", 0.75, 0.25, p, rot=(math.pi / 2, 0, a), verts=16, bevel=0.08)
        for k in range(3):
            aa = k / 3 * math.pi + 0.3
            off = (math.sin(a) * 0.14, -math.cos(a) * 0.14)
            ux, uz = math.cos(aa), math.sin(aa)
            q0 = (p[0] + off[0] - math.cos(a) * ux * 0.62, p[1] + off[1] - math.sin(a) * ux * 0.62, p[2] - uz * 0.62)
            q1 = (p[0] + off[0] + math.cos(a) * ux * 0.62, p[1] + off[1] + math.sin(a) * ux * 0.62, p[2] + uz * 0.62)
            m.bar("Stripe", q0, q1, 0.09, verts=5)


def cookie_fence(m):
    n, gap = 5, 2.2
    for i in range(n):
        x = (i - (n - 1) / 2) * gap
        pts = [(-0.55, 0), (0.55, 0), (0.55, 3.0), (0, 3.6), (-0.55, 3.0)]
        m.plate("Cookie", pts, 0.4, (x, 0, 0), bevel=0.12)
        m.ball("Icing", (0.35, 0.15, 0.35), (x, -0.22, 2.9), 8, 5)
        m.ball(("GumA", "GumB", "GumC")[i % 3], (0.3, 0.15, 0.3), (x, -0.25, 1.7), 8, 5)
    for zz in (0.9, 2.3):
        m.box("Wafer", ((n - 1) * gap + 1.2, 0.3, 0.45), (0, 0.32, zz), 0.1)


def gumdrop_bush(m):
    frosting_base(m, 2.6, 0.7)
    random.seed(12)
    spots = [(0, 0, 0.5, 2.3), (-1.4, 0.3, 0.4, 1.7), (1.5, 0.2, 0.4, 1.8), (-0.6, -1.2, 0.4, 1.5), (0.8, -1.1, 0.4, 1.4),
             (0.3, 1.2, 0.5, 1.6), (-1.6, -0.9, 0.3, 1.0)]
    for i, (x, y, z, s) in enumerate(spots):
        gumdrop(m, ("GumA", "GumB", "GumC")[i % 3], (x, y, z), s)


# ============================================================ 2 Floresta de Pirulito

def swirl(m, c, R, side, turns=2.3, width=None, role="Swirl", n=46):
    pts = []
    for k in range(n):
        t = k / (n - 1)
        a = t * math.tau * turns
        r = R * (0.08 + 0.9 * t)
        pts.append((c[0] + side * math.cos(a) * r, c[1], c[2] + math.sin(a) * r))
    m.ribbon(role, pts, width or R * 0.2, normal=(0, side, 0))


def lollipop_tree_a(m):
    z = 13.0
    frosting_base(m, 2.2, 0.6)
    m.bar("Stick", (0, 0, 0.3), (0, 0, z - 3.0), 0.45, verts=12)
    m.cyl("Candy", 3.8, 1.2, (0, 0, z), rot=R90, bevel=0.3, verts=32, segs=2)
    for side in (-1, 1):
        swirl(m, (0, side * 0.61, z), 3.5, side)
    m.torus("Bow", 0.6, 0.18, (0, 0, z - 3.6), maj=12, mn=5)
    for s in (-1, 1):
        m.ball("Bow", (1.3, 0.5, 0.8), (s * 0.75, -0.3, z - 3.7), 10, 6, rot=(0, s * 0.35, 0))
        m.tube("Bow", [(s * 0.2, -0.4, z - 3.8), (s * 0.5, -0.5, z - 4.6), (s * 0.7, -0.45, z - 5.4)], 0.18, verts=6)


def lollipop_tree_b(m):
    z = 11.0
    frosting_base(m, 2.0, 0.6)
    m.bar("Stick", (0, 0, 0.3), (0, 0, z - 2.5), 0.4, verts=12)
    m.ball("Candy", 6.0, (0, 0, z), 20, 14)
    for k in range(4):
        pts = []
        for i in range(25):
            t = i / 24
            th = -math.pi / 2 + t * math.pi
            ph = k / 4 * math.tau + t * math.pi * 1.6
            r = 3.02
            pts.append((math.cos(th) * math.cos(ph) * r, math.cos(th) * math.sin(ph) * r, z + math.sin(th) * r))
        m.tube("Swirl", pts, lambda t: 0.08 + 0.5 * math.sin(t * math.pi), verts=8)


def lollipop_tree_c(m):
    frosting_base(m, 2.6, 0.7)
    for i, (x, y, h, r, tilt) in enumerate(((0, 0, 9.0, 2.2, 0.0), (-2.0, 0.6, 6.2, 1.7, -0.25), (2.0, 0.4, 5.0, 1.5, 0.3))):
        top = (x + math.sin(tilt) * h * 0.3, y, h)
        m.bar("Stick", (x, y, 0.4), (top[0], y, h - r * 0.8), 0.25, verts=8)
        role = ("Candy", "CandyB", "CandyC")[i]
        m.cyl(role, r, 0.7, top, rot=(math.pi / 2, tilt, 0), bevel=0.2, verts=24)
        for side in (-1, 1):
            swirl(m, (top[0], y + side * 0.36, top[2]), r * 0.92, side, n=34)


def candy_mushroom(m):
    m.cyl("Stem", 0.9, 3.4, (0, 0, 1.7), verts=14, r2=0.7, bevel=0.2)
    prof = [(0, 2.9), (2.8, 2.9), (3.2, 3.2), (3.0, 3.9), (2.3, 4.7), (1.2, 5.25), (0, 5.4)]
    m.lathe("Cap", prof, steps=20, sharp=60)
    random.seed(6)
    for k in range(9):
        a = k / 9 * math.tau + random.uniform(-0.2, 0.2)
        h = random.choice((3.7, 4.5))
        rr = 3.05 if h < 4 else 2.4
        m.ball("Dots", (0.75, 0.75, 0.3), (math.cos(a) * rr, math.sin(a) * rr, h), 8, 5,
               rot=(0, math.radians(60 if h < 4 else 40), a))
    m.ball("Dots", (0.9, 0.9, 0.3), (0, 0, 5.4), 8, 5)
    face_y = -0.85
    for s in (-1, 1):  # carinha discreta no cogumelo
        m.ball("Eye", (0.22, 0.12, 0.3), (s * 0.3, face_y, 2.2), 8, 5)


# ============================================================ 3 Rio de Chocolate

def wafer_bridge(m):
    span, wdt, rise, n = 24.0, 8.0, 2.6, 13
    def zf(x):
        return 1.0 + rise * math.cos(x / span * math.pi)
    for i in range(n):
        x = (i - (n - 1) / 2) * (span / n)
        x0, x1 = x - 0.9, x + 0.9
        slope = math.atan2(zf(x1) - zf(x0), 1.8)
        z = zf(x)
        m.box("Wafer", (span / n - 0.12, wdt, 0.55), (x, 0, z), 0.08, rot=(0, -slope, 0))
        m.box("Cream", (span / n - 0.3, wdt - 0.3, 0.3), (x, 0, z - 0.42), 0.04, rot=(0, -slope, 0))
    for s in (-1, 1):
        y = s * (wdt / 2 - 0.3)
        rail = [(x, y, zf(x) + 2.2) for x in [(-span / 2 + 0.5) + k * (span - 1) / 12 for k in range(13)]]
        m.tube("Stick", rail, 0.32, verts=8)
        for k in range(0, 13, 2):
            x = rail[k][0]
            m.bar("Stick", (x, y, zf(x)), (x, y, zf(x) + 2.2), 0.3, verts=8)
            m.ball("Cream", 0.7, (x, y, zf(x) + 2.4), 8, 5)
    for sx in (-1, 1):  # pilares de bloco de chocolate
        m.box("Choco", (2.6, wdt + 0.8, 1.4), (sx * (span / 2 - 0.5), 0, 0.5), 0.25)
        for yy in (-2.2, 0, 2.2):
            m.box("Choco", (1.0, 1.6, 0.35), (sx * (span / 2 - 0.5), yy, 1.25), 0.12)


def choco_rock(m):
    random.seed(21)
    for i, (x, y, r) in enumerate(((0, 0, 2.2), (2.3, 0.6, 1.4), (-2.0, 0.5, 1.2))):
        o = m.ico("Choco", r, (x, y, r * 0.7), sub=1, smooth=False, scale=(1.1, 1.0, 0.85))
        jitter(o, r * 0.12, seed=i + 3)
    pts = [(-1.6 + k * 0.4, -1.75 + 0.1 * (k % 2), 2.4 - 0.12 * k + 0.25 * math.sin(k * 1.7)) for k in range(9)]
    m.tube("Drizzle", pts, 0.16, verts=6)
    for k in range(5):
        a = k * 1.3
        m.box("Nut", (0.45, 0.35, 0.3), (math.cos(a) * 1.9, math.sin(a) * 1.6 - 0.4, 2.5 + 0.3 * math.sin(a)), 0.1, rot=(a, a, a))


def mallow_stones(m):
    random.seed(7)
    for i in range(5):
        x = (i - 2) * 2.8
        y = 0.6 * math.sin(i * 1.7)
        m.cyl("MallowA" if i % 2 == 0 else "MallowB", 1.1, 1.3, (x, y, 0.65), verts=14, bevel=0.35, segs=2)


def choco_fountain(m):
    m.lathe("Bowl", [(0, 0), (4.2, 0), (4.4, 0.4), (4.3, 1.2), (4.0, 1.25), (3.9, 0.7), (0, 0.7)], steps=24, sharp=50)
    m.cyl("Choco", 3.95, 0.3, (0, 0, 0.95), verts=24, bevel=0.0)
    m.cyl("Bowl", 0.6, 6.5, (0, 0, 3.6), verts=12, bevel=0.1)
    for zc, R in ((3.6, 2.6), (6.0, 1.6)):
        m.lathe("Bowl", [(0, zc - 0.6), (R * 0.4, zc - 0.6), (R, zc), (R * 1.05, zc + 0.3), (R * 0.95, zc + 0.32), (0, zc + 0.1)],
                steps=20, sharp=45)
        m.cyl("Choco", R * 0.95, 0.12, (0, 0, zc + 0.26), verts=20, bevel=0.0)
        # cortina de chocolate escorrendo da borda
        m.lathe("Choco", [(R * 1.05, zc + 0.3), (R * 1.12, zc), (R * 1.1, zc - 0.6), (R * 0.98, zc - 2.0 if zc > 4 else 1.0)],
                steps=20, sharp=30)
    m.ball("Berry", (0.9, 0.9, 1.1), (0, 0, 7.2), 10, 7)
    for a in range(5):
        aa = a / 5 * math.tau
        m.bar("Leaf", (0, 0, 7.75), (math.cos(aa) * 0.35, math.sin(aa) * 0.35, 7.85), 0.12, verts=4)


# ============================================================ 4 Vulcão de Bala

def candy_volcano(m):
    prof = [(0, 0), (14.0, 0), (13.0, 1.5), (10.5, 5.0), (8.0, 9.5), (6.0, 13.5), (4.8, 16.0), (4.0, 16.3), (3.2, 15.4), (0, 15.0)]
    o = m.lathe("Rock", prof, steps=22, sharp=35)
    random.seed(2)
    for v in o.data.vertices:
        if 0.2 < v.co.z < 16.0:
            a = math.atan2(v.co.y, v.co.x)
            f = 1 + 0.06 * math.sin(a * 5 + v.co.z * 0.5) + random.uniform(-0.02, 0.02)
            v.co.x *= f
            v.co.y *= f
    m.cyl("Glow", 3.6, 0.3, (0, 0, 15.6), verts=20, bevel=0.0)
    random.seed(5)
    for k in range(6):  # lava de bala escorrendo
        a = k / 6 * math.tau + 0.3
        pts = []
        for i in range(8):
            t = i / 7
            z = 16.0 - t * (8 + 3 * (k % 2))
            r = 4.6 + (16.0 - z) * 0.55 + 0.25
            aa = a + 0.12 * math.sin(i * 1.3)
            pts.append((math.cos(aa) * r, math.sin(aa) * r, z))
        m.tube("Lava", pts, lambda t: 0.75 - 0.25 * t, verts=8)
        m.ball("Lava", 1.2, pts[-1], 8, 5)
    for k in range(10):  # pedras de bala dura em volta da base
        a = k / 10 * math.tau + 0.2
        r = 13.5 + random.uniform(-0.5, 1.5)
        s = random.uniform(0.9, 1.6)
        oo = m.ico(("CrystalA", "CrystalB")[k % 2], s, (math.cos(a) * r, math.sin(a) * r, s * 0.6), sub=1, smooth=False)
        jitter(oo, s * 0.15, seed=k)
    for p in ((0, 0, 18.5), (1.8, 0.5, 20.0), (-1.5, -0.4, 21.2)):  # bolhas de lava saindo
        m.ball("Glow", 0.9, p, 8, 5)


def candy_crystals(m):
    o = m.ico("Rock", 2.4, (0, 0, 0.9), sub=1, smooth=False, scale=(1.3, 1.1, 0.6))
    jitter(o, 0.25, seed=4)
    random.seed(9)
    for i in range(7):
        a = i / 7 * math.tau
        tilt = random.uniform(0.15, 0.5) if i else 0.0
        h = random.uniform(2.5, 4.5) if i else 5.5
        r = random.uniform(0.45, 0.7) if i else 0.85
        base = (math.cos(a) * 1.3 * (i > 0), math.sin(a) * 1.0 * (i > 0), 1.0)
        tip = (base[0] + math.cos(a) * math.sin(tilt) * h, base[1] + math.sin(a) * math.sin(tilt) * h, base[2] + math.cos(tilt) * h)
        mid = tuple(base[k] + (tip[k] - base[k]) * 0.78 for k in range(3))
        role = ("CrystalA", "CrystalB", "CrystalC")[i % 3]
        oo = m.bar(role, base, mid, r, verts=6)
        oo2 = m.bar(role, mid, tip, r, verts=6, r2=0.02)
        for x in (oo, oo2):
            for p in x.data.polygons:
                p.use_smooth = False


def jawbreaker(m):
    m.ball("JawA", 5.0, (0, 0, 2.5), 20, 14)
    for k, (tilt, z) in enumerate(((0.0, 2.5), (0.0, 3.6), (0.0, 1.4))):
        r = math.sqrt(max(0.1, 2.5 ** 2 - (z - 2.5) ** 2)) + 0.04
        m.torus("JawB" if k != 1 else "JawC", r, 0.22, (0, 0, z), maj=28, mn=5)
    random.seed(3)
    for k in range(10):
        a, b = random.uniform(0, math.tau), random.uniform(-1.1, 1.1)
        p = (math.cos(b) * math.cos(a) * 2.5, math.cos(b) * math.sin(a) * 2.5, 2.5 + math.sin(b) * 2.5)
        m.ball("Speck", (0.35, 0.35, 0.35), p, 6, 4)


# ============================================================ 5 Nuvem de Algodão-doce

def puff_cluster(m, role, center, spread, n, rmin, rmax, seed, flat_top=None, sub=2, role_b=None):
    random.seed(seed)
    for i in range(n):
        a = random.uniform(0, math.tau)
        d = random.uniform(0, 1) ** 0.6
        r = random.uniform(rmin, rmax)
        p = (center[0] + math.cos(a) * spread[0] * d, center[1] + math.sin(a) * spread[1] * d,
             center[2] + random.uniform(-spread[2], spread[2]))
        rr = role_b if (role_b and i % 4 == 3) else role
        o = m.ico(rr, r, p, sub=sub, scale=(1, 1, 0.75))
        jitter(o, r * 0.06, seed=seed + i, keep_bottom=False)


def cotton_cloud(m):
    puff_cluster(m, "Cloud", (0, 0, 2.0), (6.0, 3.6, 0.5), 11, 2.0, 3.0, seed=4, role_b="CloudB")
    m.cyl("Cloud", 6.4, 1.2, (0, 0, 2.8), verts=20, bevel=0.5, segs=2)  # topo andável
    for p in ((5.5, -2.0, 5.0), (-4.8, -1.5, 4.6)):
        sparkle(m, "Glow", p, 0.6)


def cotton_candy_tree(m):
    frosting_base(m, 1.8, 0.5, role="Cloud")
    m.bar("Stick", (0, 0, 0.3), (0, 0, 7.0), 0.35, verts=10)
    pts = [(math.cos(t * 14) * 0.37, math.sin(t * 14) * 0.37, 0.4 + t * 6.4) for t in [i / 30 for i in range(31)]]
    m.tube("Stripe", pts, 0.12, verts=5)
    m.cyl("Cone", 0.4, 1.6, (0, 0, 6.6), verts=12, r2=1.4, bevel=0.0)
    puff_cluster(m, "Fluff", (0, 0, 9.6), (2.2, 2.2, 1.4), 9, 1.6, 2.2, seed=8, role_b="FluffB")


def rainbow_arch(m):
    roles = ["BandA", "BandB", "BandC", "BandD", "BandE"]
    for i, role in enumerate(roles):
        R = 8.0 - i * 0.75
        pts = [(math.cos(a) * R, 0, math.sin(a) * R) for a in [k / 20 * math.pi for k in range(21)]]
        m.tube(role, pts, 0.4, verts=8)
    for sx in (-1, 1):
        puff_cluster(m, "Cloud", (sx * 6.5, 0, 1.0), (2.2, 1.6, 0.4), 6, 1.2, 1.8, seed=10 + sx)


# ============================================================ catálogo

WORLDS = [
    ("world1_cookie", "Mundo 1  ·  Vila de Biscoito", [
        ("Gingerhouse_A", gingerhouse_a), ("Gingerhouse_B", gingerhouse_b), ("CookieFence", cookie_fence), ("GumdropBush", gumdrop_bush)]),
    ("world2_lollipop", "Mundo 2  ·  Floresta de Pirulito", [
        ("LollipopTree_A", lollipop_tree_a), ("LollipopTree_B", lollipop_tree_b), ("LollipopTree_C", lollipop_tree_c),
        ("CandyMushroom", candy_mushroom)]),
    ("world3_chocolate", "Mundo 3  ·  Rio de Chocolate", [
        ("WaferBridge", wafer_bridge), ("ChocoRock", choco_rock), ("MallowStones", mallow_stones), ("ChocoFountain", choco_fountain)]),
    ("world4_volcano", "Mundo 4  ·  Vulcão de Bala", [
        ("CandyVolcano", candy_volcano), ("CandyCrystals", candy_crystals), ("Jawbreaker", jawbreaker)]),
    ("world5_cotton", "Mundo 5  ·  Nuvem de Algodão-doce", [
        ("CottonCloud", cotton_cloud), ("CottonCandyTree", cotton_candy_tree), ("RainbowArch", rainbow_arch)]),
]
BUILDERS = [b for _, _, bs in WORLDS for b in bs]

GUMS = {"GumA": (255, 80, 120), "GumB": (90, 210, 120), "GumC": (255, 200, 60)}
COLORS = {
    "*": {**GUMS, "Icing": (255, 255, 255), "Stripe": (235, 45, 60), "Base": (140, 220, 140), "Stick": (250, 245, 235),
          "Glow": (255, 236, 150), "Eye": (60, 30, 40), "Gold": (255, 200, 60)},
    "Gingerhouse_A": {"Wall": (200, 120, 62), "Roof": (120, 66, 42), "Door": (100, 56, 36), "Window": (255, 220, 120)},
    "Gingerhouse_B": {"Wall": (214, 138, 74), "Roof": (255, 150, 190), "Door": (100, 56, 36), "Window": (150, 220, 255)},
    "CookieFence": {"Cookie": (232, 176, 104), "Wafer": (245, 210, 150)},
    "GumdropBush": {"Base": (120, 210, 130)},
    "LollipopTree_A": {"Candy": (255, 255, 255), "Swirl": (255, 80, 150), "Bow": (120, 200, 255)},
    "LollipopTree_B": {"Candy": (255, 225, 90), "Swirl": (255, 110, 60)},
    "LollipopTree_C": {"Candy": (255, 255, 255), "CandyB": (255, 255, 255), "CandyC": (255, 255, 255), "Swirl": (150, 100, 255)},
    "CandyMushroom": {"Stem": (255, 246, 232), "Cap": (240, 60, 90), "Dots": (255, 255, 255)},
    "WaferBridge": {"Wafer": (236, 190, 112), "Cream": (255, 240, 220), "Stick": (196, 130, 70), "Choco": (96, 54, 34)},
    "ChocoRock": {"Choco": (110, 64, 40), "Drizzle": (255, 245, 235), "Nut": (210, 160, 100)},
    "MallowStones": {"MallowA": (255, 250, 252), "MallowB": (255, 196, 220)},
    "ChocoFountain": {"Bowl": (255, 210, 230), "Choco": (110, 62, 40), "Berry": (235, 40, 60), "Leaf": (80, 170, 70)},
    "CandyVolcano": {"Rock": (150, 46, 66), "Lava": (255, 120, 40), "Glow": (255, 190, 60), "CrystalA": (255, 90, 160), "CrystalB": (255, 170, 60)},
    "CandyCrystals": {"Rock": (110, 50, 70), "CrystalA": (255, 90, 160), "CrystalB": (120, 200, 255), "CrystalC": (180, 120, 255)},
    "Jawbreaker": {"JawA": (120, 200, 255), "JawB": (255, 120, 180), "JawC": (255, 230, 90), "Speck": (255, 255, 255)},
    "CottonCloud": {"Cloud": (255, 214, 236), "CloudB": (200, 225, 255)},
    "CottonCandyTree": {"Cloud": (255, 225, 240), "Stripe": (120, 200, 255), "Cone": (255, 255, 255), "Fluff": (255, 170, 215), "FluffB": (170, 210, 255)},
    "RainbowArch": {"BandA": (255, 90, 120), "BandB": (255, 170, 70), "BandC": (255, 230, 90), "BandD": (110, 220, 140), "BandE": (110, 170, 255),
                    "Cloud": (255, 245, 252)},
}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if args and args[0] == "render":
        only = args[2:]
        for fam, title, bs in WORLDS:
            if only and fam not in only:
                continue
            sys.argv = [sys.argv[0], "render", args[1]]
            main(bs, COLORS, fam, title, yaw=-28, gap=0.18, subtitle="kit de cenário · cada modelo < 5000 triângulos")
    else:
        main(BUILDERS, COLORS, "worlds", "Cenário", limit=5000)
