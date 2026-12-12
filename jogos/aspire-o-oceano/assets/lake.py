# Mundo 4, Lago. Origem no chão no centro, frente = -Y.
#   Pier       píer de tábuas (3 x 10) entrando na água pra -Y; os pilares descem 2.5 abaixo da origem
#   LakeRocks  grupinho de pedras com musgo
#   Reeds      touceira de taboa (juncos com a "salsicha" marrom) e folhas
#   LilyPads   vitórias-régias com uma flor (ficam boiando: origem na linha d'água)
#   python3 lake.py render <pasta>   |   python3 lake.py export <arquivo.fbx>
import math
import random
import bpy  # noqa: F401
from kit import Model, main  # noqa: F401

PI = math.pi


def pier(m):
    L, W = 10.0, 3.2
    n = 14
    rnd = random.Random(3)
    for k in range(n):
        y = L / 2 - 0.35 - k * (L - 0.5) / (n - 1)
        m.box("Wood", (W + rnd.uniform(-0.1, 0.1), 0.62, 0.2), (rnd.uniform(-0.05, 0.05), y, 0.9), 0.05, segs=1,
              rot=(0, 0, rnd.uniform(-0.02, 0.02)))
    for sx in (-1, 1):
        m.box("WoodDark", (0.3, L, 0.35), (sx * (W / 2 - 0.35), 0, 0.62), 0.05, segs=1)
    posts = []
    for sx in (-1, 1):
        for y in (L / 2 - 0.3, 0.0, -L / 2 + 0.3):
            m.cyl("WoodDark", 0.24, 4.2, (sx * (W / 2 + 0.05), y, -0.4), bevel=0.06, verts=10)
            posts.append((sx * (W / 2 + 0.05), y))
    for sx in (-1, 1):  # corda entre os pilares
        ys = [L / 2 - 0.3, 0.0, -L / 2 + 0.3]
        for y0, y1 in zip(ys, ys[1:]):
            pts = [(sx * (W / 2 + 0.05), y0 + (y1 - y0) * t, 1.55 - 0.35 * math.sin(t * PI)) for t in [i / 6 for i in range(7)]]
            m.tube("Rope", pts, 0.06)
    m.torus("Accent", 0.55, 0.2, (W / 2 + 0.3, -L / 2 + 0.3, 0.9), rot=(0, PI / 2, 0), maj=16, mn=6)


def lake_rocks(m):
    m.rock("Rock", (3.2, 2.6, 2.2), (0, 0, 0.8), seed=1)
    m.rock("Rock", (2.0, 1.8, 1.4), (2.1, -0.7, 0.5), seed=2)
    m.rock("Rock", (1.3, 1.2, 0.9), (-1.9, -0.9, 0.35), seed=3)
    m.rock("Rock", (0.8, 0.7, 0.6), (0.9, -1.7, 0.2), seed=4)
    m.rock("Moss", (2.4, 1.9, 0.6), (-0.15, 0.15, 1.75), seed=5, rough=0.12)
    m.rock("Moss", (1.4, 1.2, 0.4), (2.15, -0.6, 1.05), seed=6, rough=0.12)


def reeds(m):
    rnd = random.Random(11)
    for k in range(7):
        a = k / 7 * math.tau + rnd.uniform(-0.3, 0.3)
        r = rnd.uniform(0.2, 0.9)
        x, y = math.cos(a) * r, math.sin(a) * r
        h = rnd.uniform(3.4, 4.8)
        lean = (x * 0.25, y * 0.25)
        top = (x + lean[0], y + lean[1], h)
        m.bar("Stem", (x, y, 0), top, 0.06, verts=6)
        if k % 3 != 2:
            hz = h - 0.9
            m.cyl("Head", 0.16, 0.8, (x + lean[0] * hz / h, y + lean[1] * hz / h, hz), bevel=0.07, verts=8, segs=1)
    for k in range(9):  # folhas compridas
        a = k / 9 * math.tau + 0.2
        h = rnd.uniform(2.2, 3.4)
        c, s = math.cos(a), math.sin(a)
        pts = [(-0.18, 0.0), (0.18, 0.0), (0.05, h), (-0.02, h)]
        o = m.prism("Leaf", pts, -0.03, 0.03, bevel=0.0, plane="XZ")
        o.rotation_euler = (rnd.uniform(-0.25, 0.25), 0, a)
        o.location = (c * 0.5, s * 0.5, 0)
        o.rotation_euler.x = 0.25 * (1 if k % 2 else -1)


def lily_pads(m):
    for (x, y, r, a) in ((0, 0, 1.4, 0.3), (2.3, 0.7, 1.0, 2.0), (-1.9, 1.1, 0.85, 4.0), (0.8, -2.0, 0.7, 1.0)):
        pts = [(x, y)] + [(x + math.cos(t) * r, y + math.sin(t) * r) for t in [a + 0.3 + j / 14 * (math.tau - 0.6) for j in range(15)]]
        m.prism("Pad", pts, 0.0, 0.12, bevel=0.03, segs=1)
    for k in range(8):
        a = k / 8 * math.tau
        m.ball("Flower", (0.35, 0.75, 0.2), (0.3 + math.cos(a) * 0.35, 0.2 + math.sin(a) * 0.35, 0.35), seg=8, ring=5,
               rot=(0.75, 0, a + PI / 2))
    m.ball("Center", 0.35, (0.3, 0.2, 0.45), seg=8, ring=5)


BUILDERS = [
    ("Pier", pier),
    ("LakeRocks", lake_rocks),
    ("Reeds", reeds),
    ("LilyPads", lily_pads),
]

COLORS = {
    "Pier": {"Wood": (205, 150, 95), "WoodDark": (140, 95, 60), "Rope": (235, 215, 170), "Accent": (255, 90, 80)},
    "LakeRocks": {"Rock": (150, 150, 165), "Moss": (110, 185, 90)},
    "Reeds": {"Stem": (120, 170, 80), "Head": (135, 85, 50), "Leaf": (95, 165, 75)},
    "LilyPads": {"Pad": (80, 175, 85), "Flower": (255, 170, 210), "Center": (255, 225, 90)},
}

LABELS = {"Pier": "Píer", "LakeRocks": "Pedras", "Reeds": "Juncos", "LilyPads": "Vitórias-régias"}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "lake", "Aspire o Oceano · Lago", labels=LABELS, yaw=-35, gap=0.3,
         view=(0.4, -1.0, 0.6))
