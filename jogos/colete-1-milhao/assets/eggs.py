# Um ovo por mundo, embrulhado como bombom: casca de ovo, forminha plissada de papel embaixo (Cup),
# papel torcido no topo (Twist) e o detalhe do mundo. ~2.9 studs de altura, origem no chão.
# Papéis: Shell, Cup, Twist, Chip, Stripe, Drip, Glow, Fluff, Wafer.
#   python3 eggs.py render <pasta>   -> C1M_eggs.png
#   python3 eggs.py export <arquivo.fbx>
import math, os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, main, sparkle, _new_obj, smooth_by_angle, flat  # noqa: E402,F401
import bmesh  # noqa: E402

H = 1.3      # meia-altura do ovo
Z0 = 0.12    # o ovo fica um tiquinho acima do chão, dentro da forminha


def egg_r(z):
    """Raio da casca na altura z (z medido do centro do ovo)."""
    t = max(-1.0, min(1.0, z / H))
    return math.sqrt(max(0.0, 1 - t * t)) * 1.02 * (1.0 - 0.15 * t)


def surf(a, z, out=0.0):
    r = egg_r(z) + out
    return (math.cos(a) * r, math.sin(a) * r, z + H + Z0)


def shell(m):
    n = 12
    prof = [(egg_r(-H + 2 * H * k / n) if 0 < k < n else 0.0, -H + 2 * H * k / n + H + Z0) for k in range(n + 1)]
    m.lathe("Shell", prof, steps=20, sharp=80)


def cup(m, z1=0.95, pleats=14):
    """Forminha plissada: anel em zigue-zague de baixo até z1 (altura acima do chão)."""
    bm = bmesh.new()
    rings = []
    for z in (0.0, z1):
        zc = z - H - Z0
        base = (egg_r(zc) if z > 0 else egg_r(-H + 0.35)) + 0.08
        ring = []
        for k in range(pleats * 2):
            a = k / (pleats * 2) * math.tau
            r = base * (1.0 if k % 2 == 0 else 0.93) + (0.12 if z > 0 else 0)
            ring.append(bm.verts.new((math.cos(a) * r, math.sin(a) * r, z)))
        rings.append(ring)
    n = pleats * 2
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
    bm.faces.new(list(reversed(rings[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    o = _new_obj("cup", bm)
    from kit import _apply_mod
    mod = o.modifiers.new("s", "SOLIDIFY")
    mod.thickness = 0.05
    _apply_mod(o, mod)
    flat(o)
    m.add("Cup", o)


def twist(m):
    top = 2 * H + Z0
    m.ball("Twist", (0.32, 0.32, 0.22), (0, 0, top - 0.02), 10, 6)
    o = m.cyl("Twist", 0.1, 0.5, (0, 0, top + 0.3), verts=10, r2=0.42, bevel=0.0)
    flat(o)
    for v in o.data.vertices:  # leque torcido: a boca do cone gira um pouco
        if v.co.z > 0:
            a = math.atan2(v.co.y, v.co.x) + 0.35
            r = math.hypot(v.co.x, v.co.y) * (1.0 if (round(math.degrees(math.atan2(v.co.y, v.co.x)) / 36) % 2) else 0.82)
            v.co.x, v.co.y = math.cos(a) * r, math.sin(a) * r


def egg_cookie(m):
    shell(m); cup(m); twist(m)
    random.seed(2)
    for k in range(16):
        a = random.uniform(0, math.tau)
        z = random.uniform(-0.2, 1.0)
        p = surf(a, z, -0.02)
        m.box("Chip", (0.24, 0.24, 0.2), p, 0.05, rot=(random.random(), random.random(), a))


def egg_lollipop(m):
    shell(m); cup(m); twist(m)
    for band in range(3):
        pts = []
        for k in range(44):
            t = k / 43
            a = t * math.tau * 1.4 + band * math.tau / 3
            z = -0.3 + t * 1.45
            pts.append(surf(a, z, 0.0))
        m.tube("Stripe", pts, 0.1, verts=6)


def egg_chocolate(m):
    shell(m); cup(m); twist(m)
    # calda escorrendo do topo
    ring = 0.55
    m.lathe("Drip", [(egg_r(ring) + 0.04, ring + H + Z0), (egg_r(ring + 0.25) + 0.05, ring + 0.25 + H + Z0),
                     (egg_r(0.95) + 0.05, 0.95 + H + Z0), (egg_r(1.15) + 0.04, 1.15 + H + Z0), (0.0, 2 * H + Z0 + 0.04)],
            steps=20, sharp=70)
    random.seed(5)
    for k in range(9):
        a = k / 9 * math.tau + 0.2
        L = random.uniform(0.25, 0.6)
        z = ring - L
        p0 = surf(a, ring + 0.05, 0.04)
        p1 = surf(a, z, 0.05)
        m.bar("Drip", p0, p1, 0.11, verts=8)
        m.ball("Drip", 0.24, p1, 8, 6)
    m.bar("Wafer", (0.1, 0.1, 2 * H + Z0 - 0.1), (0.25, 0.3, 2 * H + Z0 + 0.6), 0.12, verts=8)


def egg_volcano(m):
    shell(m); cup(m); twist(m)
    random.seed(11)
    for zc in (-0.1, 0.45, 0.95):
        pts = []
        for k in range(30):
            a = k / 30 * math.tau
            z = zc + 0.1 * math.sin(k * 1.9) + 0.06 * math.sin(k * 3.3)
            pts.append(surf(a, z, -0.01))
        m.tube("Glow", pts + pts[:1], 0.05, verts=5)
    for _ in range(5):
        a = random.uniform(0, math.tau)
        z0 = random.uniform(-0.1, 0.6)
        m.tube("Glow", [surf(a + i * 0.06, z0 + i * 0.1, -0.01) for i in range(5)], 0.04, verts=5)


def egg_cotton(m):
    shell(m); cup(m); twist(m)
    random.seed(8)
    for k in range(12):
        a = k / 12 * math.tau + random.uniform(-0.2, 0.2)
        z = random.choice((0.45, 0.75, 1.0))
        s = random.uniform(0.32, 0.45)
        m.ico("Fluff", s, surf(a, z, -0.05), sub=2)
    for p in ((1.25, -0.2, 2.2), (-1.2, -0.2, 1.4), (0.9, -0.5, 0.9)):
        sparkle(m, "Glow", p, 0.2)


BUILDERS = [
    ("Egg_Cookie", egg_cookie),
    ("Egg_Lollipop", egg_lollipop),
    ("Egg_Chocolate", egg_chocolate),
    ("Egg_Volcano", egg_volcano),
    ("Egg_Cotton", egg_cotton),
]

COLORS = {
    "Egg_Cookie": {"Shell": (236, 186, 116), "Cup": (255, 205, 70), "Twist": (255, 205, 70), "Chip": (92, 52, 36)},
    "Egg_Lollipop": {"Shell": (255, 248, 252), "Cup": (120, 220, 140), "Twist": (120, 220, 140), "Stripe": (255, 90, 170)},
    "Egg_Chocolate": {"Shell": (150, 90, 56), "Cup": (230, 50, 70), "Twist": (230, 50, 70), "Drip": (88, 48, 30), "Wafer": (240, 200, 130)},
    "Egg_Volcano": {"Shell": (150, 40, 50), "Cup": (60, 46, 56), "Twist": (60, 46, 56), "Glow": (255, 150, 40)},
    "Egg_Cotton": {"Shell": (170, 215, 255), "Cup": (255, 170, 220), "Twist": (255, 170, 220), "Fluff": (255, 205, 235),
                   "Glow": (255, 250, 200)},
}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "eggs", "Ovos dos 5 mundos  ·  embrulhados como bombom", limit=3000, yaw=-20, gap=0.35,
         subtitle="Vila de Biscoito · Floresta de Pirulito · Rio de Chocolate · Vulcão de Bala · Nuvem de Algodão-doce")
