# Mundo 1, Piscina do Quintal. Origem no chão no centro, frente (lado da água) = -Y.
#   PoolWall_Tile    parede de azulejo modular 8 x 6 (8 de largura, 6 de altura); a fileira de cima é a
#                    faixa de mosaico da linha d'água (Accent); Grout é o rejunte atrás
#   PoolEdge         borda (pedra de acabamento) reta de 8, com o boleado virado pra água
#   PoolEdge_Corner  canto da borda (1.8 x 1.8), boleado nos lados -X e -Y
#   PoolLadder       escada de inox: a origem fica no nível do deck, os degraus descem 4 studs pra dentro da água
#   PoolFloat        boia redonda listrada (diâmetro ~4.4)
#   Parasol          guarda-sol de gomos com base pesada (~9 de altura)
#   python3 pool.py render <pasta>   |   python3 pool.py export <arquivo.fbx>
import math
import bpy  # noqa: F401
from mathutils import Vector
from kit import Model, main  # noqa: F401

PI = math.pi


def wall_tile(m):
    W, H = 8.0, 6.0
    m.box("Grout", (W, 0.5, H), (0, 0.1, H / 2), 0.05, segs=1)
    cols, rows = 8, 6
    tw, th = W / cols, H / rows
    for r in range(rows):
        for c in range(cols):
            role = "Accent" if r == rows - 1 else "Tile"
            m.box(role, (tw - 0.1, 0.16, th - 0.1), (-W / 2 + tw * (c + 0.5), -0.2, th * (r + 0.5)), 0.05, segs=1)


def edge(m):
    L = 8.0
    m.box("Stone", (L, 1.5, 0.42), (0, 0.15, 0.21), 0.1, segs=1)
    m.cyl("Stone", 0.28, L, (0, -0.55, 0.3), rot=(0, PI / 2, 0), bevel=0.05, verts=12, segs=1)
    for x in (-L / 4, 0, L / 4):  # juntas
        m.box("Grout", (0.06, 1.52, 0.44), (x, 0.15, 0.21), 0.0)


def edge_corner(m):
    S = 1.8
    m.box("Stone", (S - 0.3, S - 0.3, 0.42), (0.15, 0.15, 0.21), 0.1, segs=1)
    m.cyl("Stone", 0.28, S - 0.6, (0.3, -0.6, 0.3), rot=(0, PI / 2, 0), bevel=0.05, verts=12, segs=1)
    m.cyl("Stone", 0.28, S - 0.6, (-0.6, 0.3, 0.3), rot=(PI / 2, 0, 0), bevel=0.05, verts=12, segs=1)
    m.ball("Stone", 0.56, (-0.6, -0.6, 0.3), seg=12, ring=6)


def ladder(m):
    for sx in (-1, 1):
        x = sx * 0.9
        pts = [(x, 1.2, 0.0), (x, 1.2, 2.2), (x, 1.05, 2.75), (x, 0.6, 3.0), (x, 0.0, 2.85), (x, -0.45, 2.3),
               (x, -0.6, 1.5), (x, -0.6, -4.2)]
        m.tube("Metal", pts, 0.1)
        m.cyl("Metal", 0.22, 0.08, (x, 1.2, 0.04), bevel=0.02, verts=12)
    for k in range(4):
        z = -0.6 - k * 1.0
        m.box("Step", (1.8, 0.55, 0.16), (0, -0.85, z), 0.06)


def pool_float(m):
    R, r, zc = 1.6, 0.6, 0.6
    n = 8
    prof = [(math.cos(j / 10 * math.tau) * r, math.sin(j / 10 * math.tau) * r) for j in range(10)]
    for k in range(n):
        a0, a1 = k / n * math.tau, (k + 1) / n * math.tau
        path = [(R * math.cos(a), R * math.sin(a), zc) for a in [a0 + (a1 - a0) * i / 4 for i in range(5)]]
        m.sweep("Body" if k % 2 == 0 else "Accent", path, prof, caps=False, sharp=70)
    m.cyl("Accent", 0.13, 0.3, (R + r - 0.05, 0.4, zc + 0.15), rot=(0, PI / 2, 0), bevel=0.03, verts=10)


def parasol(m):
    H = 8.0
    m.cyl("Base", 0.9, 0.35, (0, 0, 0.17), bevel=0.1, verts=18)
    m.cyl("Base", 0.45, 0.4, (0, 0, 0.5), r2=0.2, bevel=0.05, verts=14)
    m.bar("Metal", (0, 0, 0.3), (0, 0, H + 0.3), 0.08, verts=10)
    m.cyl("Metal", 0.14, 0.4, (0, 0, 4.0), bevel=0.04, verts=10)
    n, Rr, drop = 8, 4.2, 1.3
    apex = Vector((0, 0, H + 0.35))
    for k in range(n):
        a0, a1 = k / n * math.tau, (k + 1) / n * math.tau
        rim = []
        for i in range(5):
            a = a0 + (a1 - a0) * i / 4
            sag = 0.18 * math.sin(i / 4 * PI)
            rim.append((Rr * math.cos(a), Rr * math.sin(a), H - drop + 0.1 + sag * 0 - 0.0))
        o = m.fan("Canopy" if k % 2 == 0 else "Accent", tuple(apex), rim)
        m.solid(o, 0.08)
        for j in range(3):  # babado
            a = a0 + (a1 - a0) * (j + 0.5) / 3
            m.ball("Canopy" if k % 2 == 0 else "Accent", (0.6, 0.18, 0.35),
                   (Rr * 0.97 * math.cos(a), Rr * 0.97 * math.sin(a), H - drop - 0.05), seg=8, ring=4,
                   rot=(0, 0, a + PI / 2))
    for k in range(n):  # varetas
        a = (k + 0.5) / n * math.tau
        m.bar("Metal", (0, 0, H - 1.6), (Rr * 0.6 * math.cos(a), Rr * 0.6 * math.sin(a), H - 0.55), 0.035, verts=4)
    m.ball("Accent", 0.4, tuple(apex + Vector((0, 0, 0.15))), seg=10, ring=6)


BUILDERS = [
    ("PoolWall_Tile", wall_tile),
    ("PoolEdge", edge),
    ("PoolEdge_Corner", edge_corner),
    ("PoolLadder", ladder),
    ("PoolFloat", pool_float),
    ("Parasol", parasol),
]

COLORS = {
    "*": {"Metal": (205, 212, 225), "Grout": (225, 232, 240), "Stone": (238, 228, 205)},
    "PoolWall_Tile": {"Tile": (95, 200, 240), "Accent": (30, 110, 200)},
    "PoolLadder": {"Step": (245, 250, 255)},
    "PoolFloat": {"Body": (255, 255, 255), "Accent": (255, 85, 95)},
    "Parasol": {"Canopy": (255, 255, 255), "Accent": (35, 170, 220), "Base": (90, 95, 115)},
}

LABELS = {"PoolWall_Tile": "Azulejo (parede)", "PoolEdge": "Borda", "PoolEdge_Corner": "Borda (canto)",
          "PoolLadder": "Escada", "PoolFloat": "Boia", "Parasol": "Guarda-sol"}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "pool", "Aspire o Oceano · Piscina do Quintal", labels=LABELS, yaw=-25, gap=0.2,
         view=(0.35, -1.0, 0.55))
