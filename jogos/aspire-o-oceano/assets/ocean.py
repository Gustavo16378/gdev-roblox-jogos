# Mundo 5, Oceano. Origem no chão no centro, frente = -Y.
#   OceanRock   rochedo grande de costão (~10 de largura) com cracas
#   Coral       recife: coral galhado, coral-cérebro, leque e tubinhos sobre uma pedra
#   Lighthouse  farol listrado (~22 de altura) na pedra, com sacada e lanterna (Lamp acende em neon)
#   python3 ocean.py render <pasta>   |   python3 ocean.py export <arquivo.fbx>
import math
import random
import bpy  # noqa: F401
from mathutils import Vector
from kit import Model, main  # noqa: F401

PI = math.pi


def ocean_rock(m):
    m.rock("Rock", (6.5, 5.0, 5.5), (0, 0.4, 2.4), seed=21, rough=0.2)
    m.rock("Rock", (4.0, 3.6, 7.5), (-2.6, 0.9, 3.3), seed=22, rough=0.2)
    m.rock("Rock", (3.4, 3.0, 3.0), (3.4, -0.6, 1.2), seed=23)
    m.rock("Rock", (2.2, 2.0, 1.6), (-0.6, -2.4, 0.6), seed=24)
    m.rock("Rock", (1.4, 1.3, 1.0), (4.6, -2.2, 0.35), seed=25)
    m.rock("Top", (3.0, 2.8, 1.0), (-2.6, 0.9, 6.9), seed=26, rough=0.12)
    m.rock("Top", (4.6, 3.6, 0.9), (0.3, 0.4, 4.9), seed=27, rough=0.12)
    rnd = random.Random(5)
    for _ in range(9):  # cracas
        p = Vector((rnd.uniform(-3.5, 4.0), -2.2 + rnd.uniform(-0.2, 0.3), rnd.uniform(0.6, 2.6)))
        m.cyl("Barnacle", 0.22, 0.25, tuple(p), rot=(PI / 2 + 0.3, 0, 0), r2=0.1, bevel=0.0, verts=6)


def coral(m):
    m.rock("Rock", (5.0, 4.0, 1.6), (0, 0, 0.45), seed=31, rough=0.15)
    rnd = random.Random(8)

    def branch(p, d, length, r, depth):
        q = p + d * length
        m.bar("CoralA", tuple(p), tuple(q), r, verts=6)
        m.ball("CoralA", r * 2.3, tuple(q), seg=6, ring=4)
        if depth == 0:
            return
        for s in (-1, 1):
            nd = (d + Vector((s * 0.6, rnd.uniform(-0.4, 0.4), 0.3))).normalized()
            branch(q, nd, length * 0.72, r * 0.78, depth - 1)
    branch(Vector((-1.2, 0.2, 1.0)), Vector((0, 0, 1)), 1.4, 0.24, 3)
    # coral-cérebro
    m.ball("CoralB", (2.0, 2.0, 1.5), (1.2, -0.4, 1.3), seg=16, ring=10)
    for k in range(4):
        m.torus("CoralB2", 0.35 + k * 0.22, 0.07, (1.2, -0.4, 1.95 - k * 0.12), maj=16, mn=4, scale=(1, 1, 1))
    # leque
    pts = [(0.0, 0.0)] + [(math.cos(t) * 1.6, math.sin(t) * 1.6 + 0.4) for t in [0.35 + j / 8 * (PI - 0.7) for j in range(9)]]
    o = m.prism("CoralC", pts, -0.06, 0.06, bevel=0.03, segs=1, plane="XZ")
    o.location = (0.4, 1.2, 0.9)
    o.rotation_euler = (0.15, 0, 0.2)
    # tubinhos
    for k in range(5):
        a = k * 1.25
        p = (1.9 + math.cos(a) * 0.45, 1.0 + math.sin(a) * 0.45, 0.9)
        h = 0.7 + 0.25 * k
        m.cyl("CoralD", 0.2, h, (p[0], p[1], p[2] + h / 2), bevel=0.0, verts=8)
        m.cyl("CoralD2", 0.15, 0.06, (p[0], p[1], p[2] + h + 0.01), bevel=0.0, verts=8)


def lighthouse(m):
    m.rock("Rock", (7.0, 6.0, 3.2), (0, 0, 1.2), seed=41, rough=0.15)
    base = 2.6
    H = 14.0
    n = 6
    r0, r1 = 2.0, 1.4
    for k in range(n):
        z0 = base + k * H / n
        z1 = z0 + H / n
        ra = r0 + (r1 - r0) * k / n
        rb = r0 + (r1 - r0) * (k + 1) / n
        m.cyl("Red" if k % 2 == 0 else "White", ra, H / n, (0, 0, (z0 + z1) / 2), r2=rb, bevel=0.0, verts=20)
    top = base + H
    m.cyl("Dark", 2.1, 0.35, (0, 0, top + 0.17), bevel=0.08, verts=20)
    for k in range(12):
        a = k / 12 * math.tau
        m.bar("Metal", (math.cos(a) * 1.95, math.sin(a) * 1.95, top + 0.35), (math.cos(a) * 1.95, math.sin(a) * 1.95, top + 1.2),
              0.05, verts=4)
    m.torus("Metal", 1.95, 0.07, (0, 0, top + 1.2), maj=24, mn=4)
    m.cyl("Glass", 1.15, 1.9, (0, 0, top + 1.3), bevel=0.0, verts=12)
    m.ball("Lamp", 1.2, (0, 0, top + 1.3), seg=12, ring=8)
    for k in range(6):
        a = k / 6 * math.tau
        m.bar("Dark", (math.cos(a) * 1.17, math.sin(a) * 1.17, top + 0.35), (math.cos(a) * 1.17, math.sin(a) * 1.17, top + 2.25),
              0.06, verts=4)
    m.cone("Red", 1.6, 1.4, (0, 0, top + 2.95), verts=16)
    m.cyl("Dark", 1.6, 0.2, (0, 0, top + 2.3), bevel=0.05, verts=16)
    m.ball("Dark", 0.35, (0, 0, top + 3.75), seg=8, ring=5)
    m.box("Door", (1.0, 0.4, 1.8), (0, -1.92, base + 0.9), 0.1)
    for k in (2, 4):
        z = base + k * H / n - 0.6
        rr = r0 + (r1 - r0) * (z - base) / H
        m.box("Dark", (0.55, 0.3, 0.8), (0, -rr + 0.05, z), 0.1)


BUILDERS = [
    ("OceanRock", ocean_rock),
    ("Coral", coral),
    ("Lighthouse", lighthouse),
]

COLORS = {
    "*": {"Rock": (120, 125, 145), "Metal": (215, 220, 230), "Dark": (55, 60, 75)},
    "OceanRock": {"Top": (150, 200, 110), "Barnacle": (230, 225, 210)},
    "Coral": {"Rock": (150, 140, 160), "CoralA": (255, 110, 150), "CoralB": (255, 160, 70), "CoralB2": (235, 120, 50),
              "CoralC": (170, 110, 240), "CoralD": (255, 220, 70), "CoralD2": (255, 120, 90)},
    "Lighthouse": {"Red": (230, 55, 60), "White": (250, 250, 250), "Glass": (210, 240, 255), "Lamp": (255, 230, 120),
                   "Door": (60, 120, 200)},
}

LABELS = {"OceanRock": "Rochedo", "Coral": "Coral", "Lighthouse": "Farol"}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "ocean", "Aspire o Oceano · Oceano", labels=LABELS, yaw=-25, gap=0.3, scales={"Coral": 1.8},
         view=(0.4, -1.0, 0.45))
