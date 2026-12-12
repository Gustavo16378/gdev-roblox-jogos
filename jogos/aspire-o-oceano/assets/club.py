# Mundo 2, Clube. Origem no chão no centro, frente = -Y.
#   DivingBoard     trampolim: base de concreto, prancha saindo pra -Y (pra cima da piscina), escadinha atrás
#   Lounger         espreguiçadeira com almofada listrada e encosto inclinado
#   LifeguardChair  cadeira alta de salva-vidas com guarda-solzinho
#   python3 club.py render <pasta>   |   python3 club.py export <arquivo.fbx>
import math
import bpy  # noqa: F401
from mathutils import Vector
from kit import Model, main  # noqa: F401

PI = math.pi


def diving_board(m):
    m.box("Base", (2.6, 3.0, 1.4), (0, 1.2, 0.7), 0.15)
    m.box("Base", (2.0, 2.2, 0.5), (0, 0.6, 1.6), 0.12)
    m.cyl("Metal", 0.35, 2.2, (0, -0.6, 2.0), rot=(0, PI / 2, 0), bevel=0.06, verts=14)
    for sx in (-1, 1):
        m.box("Metal", (0.25, 0.5, 0.6), (sx * 1.05, -0.6, 1.75), 0.06)
    # prancha com leve curva pra cima na ponta
    path = [(0, 1.6 - i * 1.0, 2.3 + 0.012 * i * i) for i in range(9)]
    prof = [(-0.75, -0.12), (0.75, -0.12), (0.8, 0.0), (0.75, 0.12), (-0.75, 0.12), (-0.8, 0.0)]
    m.sweep("Board", path, prof, sharp=50)
    # escada e corrimão
    for sx in (-1, 1):
        x = sx * 0.9
        m.tube("Metal", [(x, 3.6, 0.0), (x, 2.6, 2.4), (x, 2.4, 3.3), (x, 1.6, 3.4), (x, 1.2, 2.6)], 0.09)
    for k in range(3):
        t = (k + 1) / 4
        m.box("Step", (1.7, 0.5, 0.12), (0, 3.6 - t * 1.0, t * 2.4), 0.04)


def lounger(m):
    L = 5.6
    for sx in (-1, 1):
        x = sx * 0.95
        m.tube("Metal", [(x, -L / 2, 0.05), (x, -L / 2 + 0.2, 1.0), (x, L / 2 - 1.8, 1.0), (x, L / 2 - 0.2, 1.0),
                         (x, L / 2, 0.05)], 0.08)
        m.tube("Metal", [(x, L / 2 - 1.9, 1.1), (x, L / 2 - 0.5, 2.6)], 0.07)
        m.cyl("Dark", 0.25, 0.15, (x, L / 2 - 0.1, 0.25), rot=(0, PI / 2, 0), bevel=0.04, verts=12)
    # assento: gomos de almofada alternando cor
    for k in range(6):
        y = -L / 2 + 0.55 + k * 0.62
        m.box("Cushion" if k % 2 == 0 else "Accent", (1.95, 0.62, 0.32), (0, y, 1.2), 0.13)
    # encosto inclinado
    ang = 0.75
    for k in range(3):
        d = 0.35 + k * 0.62
        c = Vector((0, L / 2 - 1.75 + math.sin(ang) * d, 1.25 + math.cos(ang) * d))
        m.box("Cushion" if k % 2 == 1 else "Accent", (1.95, 0.32, 0.62), tuple(c), 0.13, rot=(ang - PI / 2 + PI / 2, 0, 0))
    m.box("Cushion", (1.4, 0.35, 0.5), (0, L / 2 - 0.2, 2.75), 0.17, rot=(ang, 0, 0))


def lifeguard_chair(m):
    H = 5.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.beam("Wood", (sx * 1.3, sy * 1.2, 0), (sx * 0.85, sy * 0.75, H), 0.3, 0.3, bevel=0.05)
    for z in (1.5, 3.0):
        m.beam("Wood", (-1.15, -1.05, z), (1.15, -1.05, z), 0.3, 0.2, bevel=0.04)
        m.beam("Wood", (-1.1, 1.0, z), (1.1, 1.0, z), 0.3, 0.2, bevel=0.04)
    m.box("Paint", (2.2, 2.0, 0.3), (0, 0, H + 0.15), 0.08)
    m.box("Paint", (2.0, 0.3, 1.6), (0, 0.85, H + 1.1), 0.1, rot=(-0.15, 0, 0))
    for sx in (-1, 1):
        m.box("Paint", (0.25, 1.6, 0.25), (sx * 1.0, -0.1, H + 0.95), 0.08)
    m.box("Accent", (1.6, 0.06, 0.5), (0, 0.68, H + 1.2), 0.03, rot=(-0.15, 0, 0))
    m.ball("Accent", (1.4, 1.4, 0.4), (0, -1.55, 1.6), seg=12, ring=6, rot=(PI / 2, 0, 0))
    m.torus("Paint", 0.55, 0.2, (0, -1.6, 1.6), rot=(PI / 2, 0, 0), maj=16, mn=6)
    m.bar("Metal", (0.9, 0.9, H), (0.9, 0.9, H + 3.6), 0.06, verts=8)
    apex = Vector((0.9, 0.9, H + 3.8))
    for k in range(6):
        a0, a1 = k / 6 * math.tau, (k + 1) / 6 * math.tau
        rim = [(0.9 + 1.7 * math.cos(a), 0.9 + 1.7 * math.sin(a), H + 3.15) for a in [a0 + (a1 - a0) * i / 3 for i in range(4)]]
        o = m.fan("Accent" if k % 2 == 0 else "Cloth", tuple(apex), rim)
        m.solid(o, 0.06)


BUILDERS = [
    ("DivingBoard", diving_board),
    ("Lounger", lounger),
    ("LifeguardChair", lifeguard_chair),
]

COLORS = {
    "*": {"Metal": (205, 212, 225), "Dark": (60, 64, 80)},
    "DivingBoard": {"Base": (235, 235, 240), "Board": (40, 150, 235), "Accent": (230, 245, 255), "Step": (245, 248, 255)},
    "Lounger": {"Cushion": (255, 255, 255), "Accent": (255, 150, 60)},
    "LifeguardChair": {"Wood": (245, 245, 250), "Paint": (240, 60, 60), "Accent": (255, 255, 255), "Cloth": (240, 60, 60)},
}

LABELS = {"DivingBoard": "Trampolim", "Lounger": "Espreguiçadeira", "LifeguardChair": "Cadeira do salva-vidas"}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "club", "Aspire o Oceano · Clube", labels=LABELS, yaw=-40, gap=0.3,
         view=(0.35, -1.0, 0.5))
