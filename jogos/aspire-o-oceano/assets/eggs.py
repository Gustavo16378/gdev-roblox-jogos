# Ovos dos 5 mundos (um por mundo), ~3 studs de altura, origem no chão no centro, frente = -Y.
#   Egg_Pool       Piscina do Quintal: ovo dentro de uma bolha, com boia listrada
#   Egg_Club       Clube: ovo com listras de toalha de piscina e guarda-chuvinha de drink
#   Egg_Waterpark  Parque Aquático: tobogã em espiral enrolado no ovo
#   Egg_Lake       Lago: vitórias-régias na base e flor de lótus no topo
#   Egg_Ocean      Oceano: pérola-ovo dentro de uma concha aberta
# Papéis: Shell (casca, pintada com a cor do ovo), Accent, Detail, Glow, Bubble (transparente).
#   python3 eggs.py render <pasta>   |   python3 eggs.py export <arquivo.fbx>
import math
import bpy  # noqa: F401
from mathutils import Vector
from kit import Model, main  # noqa: F401

PI = math.pi
H = 2.6  # altura do ovo


def egg_profile(h=H, w=1.0, n=10, z0=0.0):
    pts = []
    for i in range(n + 1):
        t = i / n  # 0 embaixo, 1 em cima
        a = t * PI
        r = math.sin(a) * w * (1.0 - 0.22 * t) * (1.0 + 0.08 * math.sin(a))
        z = z0 + (1 - math.cos(a)) / 2 * h
        pts.append((max(r, 0.0), z))
    pts[0] = (0, z0)
    pts[-1] = (0, z0 + h)
    return pts


def shell(m, h=H, w=1.0, z0=0.0, role="Shell", steps=20):
    return m.lathe(role, egg_profile(h, w, 10, z0), steps=steps, sharp=80)


def egg_r(z, h=H, w=1.0, z0=0.0):
    """Raio aproximado da casca na altura z (pra colar enfeite)."""
    prof = egg_profile(h, w, 40, z0)
    for (r1, z1), (r2, z2) in zip(prof, prof[1:]):
        if z1 <= z <= z2:
            return r1 + (r2 - r1) * (z - z1) / max(z2 - z1, 1e-6)
    return 0.0


def egg_pool(m):
    shell(m, h=2.1, w=0.8, z0=0.45)
    m.ball("Bubble", 3.0, (0, 0, 1.5), seg=22, ring=14)
    m.ball("Glow", (0.5, 0.12, 0.28), (-0.6, -1.32, 2.25), seg=8, ring=5, rot=(0, 0.6, -0.3))
    m.ball("Glow", (0.18, 0.08, 0.18), (-0.25, -1.42, 2.55), seg=6, ring=4)
    R, r = 1.25, 0.38
    m.torus("Accent", R, r, (0, 0, 0.38), maj=24, mn=8)
    for k in range(6):
        a = k / 6 * math.tau
        c = Vector((R * math.cos(a), R * math.sin(a), 0.38))
        t = Vector((-math.sin(a), math.cos(a), 0))
        m.torus("Detail", r + 0.02, 0.1, tuple(c), rot=t.to_track_quat("Z", "Y").to_euler(), maj=10, mn=4)


def egg_club(m):
    shell(m)
    for z, role in ((0.75, "Accent"), (1.05, "Detail"), (1.35, "Accent")):
        r = egg_r(z)
        m.cyl(role, r + 0.03, 0.2, (0, 0, z), bevel=0.04, verts=20, segs=1)
    # guarda-chuvinha de drink espetado no topo
    m.bar("Detail", (0, 0, 2.3), (0.35, -0.1, 3.4), 0.04, verts=6)
    top = Vector((0.35, -0.1, 3.4))
    m.cone("Glow", 0.75, 0.35, tuple(top + Vector((0, 0, 0.1))), rot=(0.1, 0.3, 0), verts=8, sharp=20)
    m.ball("Accent", 0.14, tuple(top + Vector((0.06, 0, 0.3))), seg=8, ring=5)
    m.ball("Accent", (0.55, 0.55, 0.16), (0.55, -0.55, 2.0), seg=10, ring=6, rot=(0.6, 0.7, 0))


def egg_waterpark(m):
    shell(m)
    pts = []
    for i in range(43):
        t = i / 42
        z = 0.25 + t * 2.0
        a = t * 2.4 * math.tau
        r = egg_r(z) + 0.12
        pts.append((math.cos(a) * r, math.sin(a) * r, z))
    prof = [(-0.2, 0.1), (-0.17, -0.06), (0.0, -0.1), (0.17, -0.06), (0.2, 0.1), (0.13, 0.1), (0.1, 0.0), (-0.1, 0.0),
            (-0.13, 0.1)]
    # calha do tobogã: perfil em U deitado na casca
    rings = []
    for i, p in enumerate(pts):
        p = Vector(p)
        out = Vector((p.x, p.y, 0)).normalized()
        a = Vector(pts[max(i - 1, 0)])
        b = Vector(pts[min(i + 1, len(pts) - 1)])
        tng = (b - a).normalized()
        up = out
        side = tng.cross(up).normalized()
        rings.append([p + side * u + up * v for u, v in prof])
    m.loft("Accent", rings, sharp=50)
    for p in ((0.9, -0.7, 2.6), (-0.8, -0.8, 2.3), (0.2, -1.1, 2.9)):
        m.ball("Glow", (0.18, 0.18, 0.26), p, seg=8, ring=5)


def egg_lake(m):
    shell(m)
    for k in range(5):  # pintinhas
        a = k * 1.3 + 0.4
        z = 0.9 + 0.3 * math.sin(k * 2.1) + 0.25 * k / 5
        r = egg_r(z)
        n = Vector((math.cos(a), math.sin(a), 0.15))
        m.ball("Detail", (0.36, 0.36, 0.1), (math.cos(a) * r, math.sin(a) * r, z), seg=8, ring=4,
               rot=n.to_track_quat("Z", "Y").to_euler())
    for k in range(4):  # vitórias-régias
        a = k / 4 * math.tau + 0.4
        c = (math.cos(a) * 1.15, math.sin(a) * 1.15, 0.06)
        pts = [(0.0, 0.0)] + [(math.cos(t) * 0.62, math.sin(t) * 0.62) for t in [0.35 + j / 10 * (math.tau - 0.7) for j in range(11)]]
        pts = [(c[0] + x * math.cos(a) - y * math.sin(a), c[1] + x * math.sin(a) + y * math.cos(a)) for x, y in pts]
        m.prism("Accent", pts, 0.02, 0.12, bevel=0.03, segs=1)
    # lótus no topo
    for k in range(6):
        a = k / 6 * math.tau
        m.ball("Glow", (0.32, 0.6, 0.16), (math.cos(a) * 0.28, math.sin(a) * 0.28, 2.62), seg=8, ring=5,
               rot=(0.9, 0, a + PI / 2))
    m.ball("Detail", 0.28, (0, 0, 2.68), seg=8, ring=5)


def egg_ocean(m):
    # concha de baixo (vasilha) e de cima (aberta pra trás)
    def scallop(role, cup, tilt, z, y=0.0):
        rings = []
        for i in range(1, 8):
            rr = i / 7 * 1.65
            ring = []
            for j in range(15):
                th = -PI * 0.42 + j / 14 * PI * 0.84
                rib = 0.07 * math.cos(j * PI) * (rr / 1.65)
                x, yy = math.sin(th) * rr, math.cos(th) * rr
                ring.append(Vector((x, yy, cup * (rr / 1.65) ** 2 * 0.8 + rib)))
            rings.append(ring)
        o = m.loft(role, rings, cap_bottom=False, cap_top=False, closed=False, sharp=30)
        mod = o.modifiers.new("s", "SOLIDIFY")
        mod.thickness = 0.1
        C = bpy.context
        C.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier="s")
        o.rotation_euler = (tilt, 0, PI)
        o.location = (0, y, z)
        return o
    scallop("Accent", 0.6, 0.12, 0.2, y=0.85)
    scallop("Accent", -0.6, 1.95, 0.35, y=0.95)
    m.ball("Detail", (0.8, 0.5, 0.4), (0, 1.0, 0.3), seg=10, ring=6)
    shell(m, h=2.3, w=0.92, z0=0.35)
    for p in ((1.0, -0.6, 0.55), (-1.05, -0.4, 0.6), (0.6, -1.0, 2.6)):
        m.ball("Glow", (0.2, 0.2, 0.2), p, seg=8, ring=5)


BUILDERS = [
    ("Egg_Pool", egg_pool),
    ("Egg_Club", egg_club),
    ("Egg_Waterpark", egg_waterpark),
    ("Egg_Lake", egg_lake),
    ("Egg_Ocean", egg_ocean),
]

COLORS = {
    "*": {"Glow": (255, 255, 255)},
    "Egg_Pool": {"Shell": (120, 215, 255), "Bubble": (215, 245, 255), "Accent": (255, 255, 255), "Detail": (255, 80, 90),
                 "Glow": (255, 255, 255)},
    "Egg_Club": {"Shell": (255, 240, 200), "Accent": (40, 170, 230), "Detail": (255, 255, 255), "Glow": (255, 90, 140)},
    "Egg_Waterpark": {"Shell": (255, 150, 90), "Accent": (255, 230, 70), "Glow": (90, 220, 255)},
    "Egg_Lake": {"Shell": (170, 230, 150), "Detail": (255, 230, 120), "Accent": (60, 160, 80), "Glow": (255, 140, 200)},
    "Egg_Ocean": {"Shell": (225, 215, 255), "Accent": (255, 170, 150), "Detail": (230, 120, 110), "Glow": (130, 240, 255)},
}

LABELS = {"Egg_Pool": "Piscina", "Egg_Club": "Clube", "Egg_Waterpark": "Parque Aquático", "Egg_Lake": "Lago",
          "Egg_Ocean": "Oceano"}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "eggs", "Aspire o Oceano · ovos dos mundos", labels=LABELS, yaw=-15, gap=0.45,
         view=(0.3, -1.0, 0.4))
