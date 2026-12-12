# Coisas do fundo que aparecem quando a água baixa (viram moeda/pet). Origem no chão no centro, frente = -Y.
#   Chest       baú do tesouro fechado (Lid separada pro jogo abrir: dobradiça em y=+0.85, z=1.3)
#   Seashell    concha de vieira
#   Conch       búzio em espiral
#   Starfish    estrela-do-mar gordinha
#   BottomFish  peixinho perdido no fundo (fica de lado, se debatendo no jogo)
#   PearlClam   ostra aberta com pérola (Pearl em neon)
#   python3 loot.py render <pasta>   |   python3 loot.py export <arquivo.fbx>
import math
import bpy  # noqa: F401
from mathutils import Vector
from kit import Model, main, eyes  # noqa: F401

PI = math.pi


def chest(m):
    W, Dp, H = 2.4, 1.7, 1.3
    m.box("Wood", (W, Dp, H), (0, 0, H / 2), 0.1)
    m.cyl("Lid", Dp / 2 + 0.02, W, (0, 0, H), rot=(0, PI / 2, 0), bevel=0.08, verts=18)
    for x in (-0.8, 0.8):
        m.box("Metal", (0.22, Dp + 0.06, H + 0.04), (x, 0, H / 2), 0.04, segs=1)
        m.cyl("Metal", Dp / 2 + 0.07, 0.24, (x, 0, H), rot=(0, PI / 2, 0), bevel=0.03, verts=18, segs=1)
    m.box("Gold", (0.45, 0.2, 0.55), (0, -Dp / 2 - 0.05, H - 0.05), 0.08)
    m.box("Dark", (0.1, 0.05, 0.18), (0, -Dp / 2 - 0.16, H - 0.1), 0.02)
    for x in (-0.5, 0.0, 0.5):  # moedas escapando
        m.cyl("Gold", 0.22, 0.07, (x, -1.2, 0.04 + 0.05 * (x == 0)), bevel=0.02, verts=12, segs=1, rot=(0.1 * x, 0, 0))


def _scallop(m, role, R=1.0, cup=0.5, ribs=7):
    rings = []
    for i in range(1, 7):
        rr = i / 6 * R
        ring = []
        for j in range(ribs * 2 + 1):
            th = -PI * 0.42 + j / (ribs * 2) * PI * 0.84
            rib = 0.06 * R * math.cos(j * PI) * (rr / R)
            ring.append(Vector((math.sin(th) * rr, -math.cos(th) * rr, cup * (rr / R) ** 2 + rib)))
        rings.append(ring)
    o = m.loft(role, rings, cap_bottom=False, cap_top=False, closed=False, sharp=30)
    m.solid(o, 0.08 * R)
    return o


def seashell(m):
    o = _scallop(m, "Shell", R=1.8, cup=-0.55)
    o.rotation_euler = (0.2, 0, 0)
    o.location = (0, 0.8, 0.75)
    m.box("Shell", (0.7, 0.35, 0.3), (0, 0.85, 0.7), 0.1)


def conch(m):
    prof = [(0, 0.0), (0.55, 0.1), (0.95, 0.55), (1.0, 0.9), (0.85, 1.3), (0.55, 1.75), (0.25, 2.2), (0, 2.5)]
    o = m.lathe("Shell", prof, steps=16, sharp=50)
    o.rotation_euler = (PI / 2, 0, PI / 2 + 0.25)
    o.location = (-1.0, 0.25, 0.95)
    pts = []
    for i in range(31):
        t = i / 30
        z = 0.2 + t * 2.1
        r = 0.98 - 0.85 * t if t > 0.3 else 0.98
        a = t * 4 * math.tau
        pts.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
    tub = m.tube("Accent", [tuple(p) for p in pts], 0.07)
    tub.rotation_euler = (PI / 2, 0, PI / 2 + 0.25)
    tub.location = (-1.0, 0.25, 0.95)
    m.ball("Inner", (1.3, 0.35, 1.2), (-0.45, -0.75, 0.95), seg=12, ring=6, rot=(0, 0, 0.25))


def starfish(m):
    pts = []
    for k in range(10):
        a = PI / 2 + k / 10 * math.tau
        r = 1.6 if k % 2 == 0 else 0.62
        pts.append((math.cos(a) * r, math.sin(a) * r))
    m.prism("Body", pts, 0.0, 0.45, bevel=0.2, segs=3, angle=20)
    for k in range(5):
        a = PI / 2 + k / 5 * math.tau
        for d in (0.55, 0.95, 1.3):
            m.ball("Dots", 0.16, (math.cos(a) * d, math.sin(a) * d, 0.46 - 0.04 * d), seg=6, ring=4)
    for sx in (-1, 1):
        m.ball("Dark", (0.2, 0.26, 0.1), (sx * 0.2, 0.05, 0.47), seg=10, ring=5)
        m.ball("White", (0.07, 0.08, 0.04), (sx * 0.2 + 0.05, 0.0, 0.52), seg=6, ring=4)
    m.tube("Dark", [(math.sin(a) * 0.17, -0.25 - math.cos(a) * 0.08, 0.47) for a in [(-1 + i / 4) * 1.1 for i in range(9)]],
           0.03)


def bottom_fish(m):
    body = m.ball("Body", (0.9, 2.2, 1.3), (0, 0, 0.5), seg=14, ring=8, rot=(0, PI / 2 - 0.15, 0))
    m.prism("Fin", [(0.9, 0.6), (1.6, 1.2), (1.5, 0.5), (1.6, -0.1)], -0.07, 0.07, bevel=0.05, plane="YZ")
    m.ball("Fin", (0.12, 0.6, 0.4), (0, 0.1, 1.1), seg=8, ring=4)
    m.ball("White", 0.42, (0.05, -0.65, 0.95), seg=10, ring=6)
    m.ball("Dark", 0.2, (0.05, -0.75, 1.1), seg=8, ring=5)
    m.torus("Pink", 0.1, 0.05, (0.0, -1.08, 0.55), rot=(PI / 2, 0, 0), maj=10, mn=4)


def pearl_clam(m):
    lo = _scallop(m, "Shell", R=1.4, cup=0.5, ribs=6)
    lo.rotation_euler = (0, 0, PI)
    lo.location = (0, -0.6, 0.12)
    hi = _scallop(m, "Shell", R=1.4, cup=-0.5, ribs=6)
    hi.rotation_euler = (1.95, 0, PI)
    hi.location = (0, -0.6, 0.35)
    m.ball("Inner", (1.6, 1.3, 0.25), (0, 0.0, 0.32), seg=12, ring=6)
    m.ball("Pearl", 0.75, (0, 0.05, 0.75), seg=14, ring=8)


BUILDERS = [
    ("Chest", chest),
    ("Seashell", seashell),
    ("Conch", conch),
    ("Starfish", starfish),
    ("BottomFish", bottom_fish),
    ("PearlClam", pearl_clam),
]

COLORS = {
    "*": {"Dark": (40, 36, 52), "White": (255, 255, 255), "Pink": (255, 120, 150)},
    "Chest": {"Wood": (175, 105, 60), "Lid": (190, 115, 65), "Metal": (120, 125, 145), "Gold": (255, 205, 50)},
    "Seashell": {"Shell": (255, 190, 160)},
    "Conch": {"Shell": (250, 225, 190), "Accent": (215, 150, 110), "Inner": (255, 160, 170)},
    "Starfish": {"Body": (255, 120, 70), "Dots": (255, 220, 150)},
    "BottomFish": {"Body": (110, 200, 255), "Fin": (60, 150, 240)},
    "PearlClam": {"Shell": (190, 170, 230), "Inner": (255, 200, 215), "Pearl": (255, 250, 245)},
}

LABELS = {"Chest": "Baú", "Seashell": "Concha", "Conch": "Búzio", "Starfish": "Estrela-do-mar",
          "BottomFish": "Peixe do fundo", "PearlClam": "Ostra com pérola"}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "loot", "Aspire o Oceano · tesouros do fundo", labels=LABELS, yaw=-25, gap=0.4, scales={"Seashell": 1.3, "Conch": 1.3},
         view=(0.3, -1.0, 0.6))
