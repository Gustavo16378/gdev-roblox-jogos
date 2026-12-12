# Recipientes de doce (o "ímã/mochila" que o jogador carrega nas costas), 4 níveis:
# pote de vidro -> saco de doces -> mochila de pirulito -> baú voador. Mais o ímã listrado.
# Frente = -Y (mesma direção do jogador): alças no lado -Y (encostam nas costas), arte no lado +Y.
# Origem no chão (fundo do recipiente), no centro. Papéis: Glass (vidro, deixar transparente),
# Lid, Label, CandyA/B/C (doces dentro), Strap, Body, Rope, Pocket, Swirl, Stick, Gold, Wing, Glow, Tip.
#   python3 bags.py render <pasta>   -> C1M_bags.png
#   python3 bags.py export <arquivo.fbx>
import math, os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, main, sparkle, star_pts  # noqa: E402,F401
from mathutils import Matrix  # noqa: E402

R90 = (math.pi / 2, 0, 0)


def straps(m, top, bottom, w=0.5, y=-0.75, r=0.09):
    for s in (-1, 1):
        m.tube("Strap", [(s * w, y + 0.45, top), (s * w * 1.05, y - 0.05, top - 0.15), (s * w * 1.1, y - 0.12, (top + bottom) / 2),
                         (s * w, y + 0.0, bottom + 0.1), (s * w * 0.95, y + 0.4, bottom)], r, verts=6)


def candies_inside(m, n, rad, z0, z1, seed=1, size=0.32):
    random.seed(seed)
    roles = ("CandyA", "CandyB", "CandyC")
    for i in range(n):
        a = random.uniform(0, math.tau)
        r = random.uniform(0, rad)
        z = random.uniform(z0, z1)
        kind = i % 3
        loc = (math.cos(a) * r, math.sin(a) * r, z)
        if kind == 0:
            m.ball(roles[i % 3], (size * 1.3, size, size), loc, 8, 5, rot=(0, 0, a))
        elif kind == 1:
            m.cyl(roles[i % 3], size * 0.55, size * 0.4, loc, rot=(a, 0.6, a), bevel=0.04, verts=8)
        else:
            m.ico(roles[i % 3], size * 0.5, loc, sub=1)


def jar(m):
    prof = [(0, 0.0), (0.7, 0.0), (0.82, 0.12), (0.86, 0.9), (0.8, 1.55), (0.62, 1.72), (0.6, 1.85)]
    m.lathe("Glass", prof, steps=18, sharp=50)
    candies_inside(m, 18, 0.55, 0.25, 1.3, seed=4)
    m.cyl("Lid", 0.68, 0.32, (0, 0, 1.95), verts=18, bevel=0.08)
    m.cyl("Lid", 0.5, 0.14, (0, 0, 2.15), verts=18, bevel=0.05)
    m.cyl("Label", 0.875, 0.42, (0, 0, 0.78), verts=18, bevel=0.0)
    m.plate("Label", star_pts(0.28, 0.13), 0.08, (0, 0.88, 0.78), bevel=0.02)
    straps(m, 1.8, 0.3, w=0.42, y=-0.75)


def sack(m):
    prof = [(0, 0.0), (0.7, 0.0), (0.95, 0.2), (1.02, 0.7), (0.9, 1.3), (0.55, 1.75), (0.38, 1.9)]
    m.lathe("Body", prof, steps=18, sharp=50)
    m.lathe("Body", [(0.38, 1.88), (0.5, 2.05), (0.75, 2.3), (0.72, 2.34), (0.5, 2.22), (0.32, 2.05)], steps=12, sharp=20)
    m.torus("Rope", 0.4, 0.07, (0, 0, 1.92), maj=16, mn=5)
    m.tube("Rope", [(0.35, -0.15, 1.9), (0.5, -0.4, 1.7), (0.42, -0.5, 1.5)], 0.05, verts=5)
    # doces pulando pra fora
    m.bar("Stick", (-0.15, 0.05, 1.9), (-0.35, 0.1, 2.75), 0.05, verts=6)
    m.cyl("CandyA", 0.38, 0.14, (-0.38, 0.1, 2.95), rot=(math.pi / 2, 0, 0.3), bevel=0.04, verts=14)
    m.ball("CandyB", (0.55, 0.36, 0.36), (0.25, 0.0, 2.35), 10, 6, rot=(0, 0.4, 0.2))
    m.ico("CandyC", 0.22, (0.05, -0.25, 2.3), sub=1)
    # remendo com um docinho embrulhado na frente de trás (+Y)
    m.ball("Label", (0.55, 0.15, 0.36), (0, 1.0, 0.85), 10, 6)
    for s in (-1, 1):
        m.bar("Label", (s * 0.25, 1.0, 0.85), (s * 0.5, 1.0, 0.85), 0.05, verts=6, r2=0.17)
    straps(m, 1.6, 0.3, w=0.45, y=-0.9)


def lollipack(m):
    m.box("Body", (1.7, 1.0, 2.0), (0, 0, 1.0), 0.4, segs=2)
    m.box("Pocket", (1.25, 0.35, 0.85), (0, 0.55, 0.62), 0.22, segs=2)
    m.box("Gold", (1.0, 0.06, 0.06), (0, 0.73, 1.0), 0.02)
    m.ball("Gold", (0.12, 0.1, 0.18), (0.35, 0.75, 0.95), 8, 4)
    m.torus("Strap", 0.22, 0.06, (0, 0, 2.05), rot=R90, maj=12, mn=5)
    # pirulitão amarrado nas costas
    z = 2.85
    m.bar("Stick", (0.45, 0.25, 0.4), (0.45, 0.25, z - 0.4), 0.08, verts=8)
    m.cyl("CandyA", 0.85, 0.3, (0.45, 0.32, z), rot=R90, bevel=0.1, verts=24)
    pts = []
    for k in range(40):
        t = k / 39
        a = t * math.tau * 2.2
        r = 0.06 + 0.74 * t
        pts.append((0.45 + math.cos(a) * r, 0.32 + 0.155, z + math.sin(a) * r))
    m.ribbon("Swirl", pts, 0.17, normal=(0, 1, 0))
    m.box("Strap", (0.25, 0.25, 0.9), (0.45, 0.42, 1.45), 0.06)  # fita prendendo o palito
    for s in (-1, 1):  # bolsinhos laterais com bala
        m.box("Pocket", (0.3, 0.6, 0.55), (s * 0.92, 0.0, 0.55), 0.12)
        m.ball("CandyB", (0.28, 0.4, 0.28), (s * 0.95, 0.0, 0.9), 8, 5)
    straps(m, 1.9, 0.35, w=0.5, y=-0.65)


def fly_chest(m):
    w, d, h = 2.2, 1.4, 1.2
    m.box("Body", (w, d, h), (0, 0, h / 2 + 0.25), 0.12)
    # tampa abaulada meio aberta
    lid_pts = [(math.cos(a) * w / 2 * 0.98, math.sin(a) * 0.55) for a in [k / 10 * math.pi for k in range(11)]]
    lid = m.prism("Lid", lid_pts, -d / 2, d / 2, bevel=0.08)
    # dobradiça atrás (+Y): fecha em cima da caixa e abre ~55° pra trás
    lid.data.transform(Matrix.Translation((0, h + 0.25, -d / 2)) @ Matrix.Rotation(math.radians(-55), 4, "X") @
                       Matrix.Translation((0, 0, d / 2)))
    lid.data.transform(Matrix.Rotation(math.pi / 2, 4, "X"))
    for x in (-0.75, 0, 0.75):  # cintas douradas
        m.box("Gold", (0.18, d + 0.06, h + 0.04), (x, 0, h / 2 + 0.25), 0.04)
    m.box("Gold", (w + 0.06, d + 0.06, 0.14), (0, 0, 0.3), 0.04)
    m.box("Gold", (0.42, 0.14, 0.5), (0, -d / 2 - 0.05, h * 0.75), 0.06)
    m.ico("Glow", 0.14, (0, -d / 2 - 0.15, h * 0.78), sub=1)
    candies_inside(m, 22, 0.75, h + 0.15, h + 0.65, seed=9, size=0.36)
    m.ball("Pile", (1.9, 1.1, 0.55), (0, 0, h + 0.25), 14, 6)  # monte de doce
    for s in (-1, 1):  # asas
        for k in range(4):
            L = 1.5 - k * 0.28
            a = math.radians(20 + k * 22)
            cx = s * (w / 2 + 0.1 + L / 2 * math.cos(a) * 0.9)
            cz = 1.15 + L / 2 * math.sin(a) * 0.9
            m.box("Wing", (L, 0.12, 0.32), (cx, 0.25, cz), 0.14, rot=(0, -s * a, 0))
    for p in ((1.6, 0.0, 2.3), (-1.5, 0.1, 2.5), (0.9, -0.6, 2.7)):
        sparkle(m, "Glow", p, 0.22)
    m.cyl("Body", 0.5, 0.2, (0, 0, 0.1), verts=12, bevel=0.05)  # pezinho flutuando


def magnet(m):
    """Ímã de ferradura listrado como bengala de doce (ícone do upgrade de ímã)."""
    pts = []
    for k in range(17):
        a = math.pi + k / 16 * math.pi
        pts.append((math.cos(a) * 0.7, 0, 1.3 - math.sin(a) * 0.7 * -1))
    pts = [(-0.7, 0, 0.45)] + [(math.cos(math.pi - k / 16 * math.pi) * 0.7, 0, 1.3 + math.sin(math.pi - k / 16 * math.pi) * 0.7)
                                for k in range(17)] + [(0.7, 0, 0.45)]
    for i in range(len(pts) - 1):
        m.tube("Body" if (i // 2) % 2 == 0 else "Stripe", [pts[i], pts[i + 1]], 0.26, verts=10, caps=False)
    for s in (-1, 1):
        m.cyl("Tip", 0.27, 0.45, (s * 0.7, 0, 0.225), verts=10, bevel=0.05)
    for p, sz in (((1.25, -0.1, 0.4), 0.25), ((-1.2, -0.1, 0.65), 0.18), ((1.05, -0.1, 2.15), 0.16)):
        sparkle(m, "Glow", p, sz)


BUILDERS = [
    ("Bag_Jar", jar),
    ("Bag_Sack", sack),
    ("Bag_Lollipack", lollipack),
    ("Bag_FlyChest", fly_chest),
    ("Magnet", magnet),
]

COLORS = {
    "*": {"CandyA": (255, 90, 140), "CandyB": (90, 210, 255), "CandyC": (255, 210, 60), "Strap": (110, 70, 160),
          "Stick": (250, 245, 235), "Gold": (255, 196, 50), "Glow": (255, 236, 150)},
    "Bag_Jar": {"Glass": (210, 240, 255), "Lid": (255, 110, 160), "Label": (255, 236, 200)},
    "Bag_Sack": {"Body": (240, 180, 120), "Rope": (235, 60, 90), "Label": (90, 210, 255), "CandyA": (255, 255, 255)},
    "Bag_Lollipack": {"Body": (130, 110, 240), "Pocket": (255, 130, 190), "CandyA": (255, 255, 255), "Swirl": (255, 80, 130)},
    "Bag_FlyChest": {"Body": (255, 120, 170), "Lid": (255, 120, 170), "Wing": (255, 255, 255), "Pile": (255, 200, 225)},
    "Magnet": {"Body": (235, 45, 60), "Stripe": (255, 255, 255), "Tip": (200, 210, 225)},
}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "bags", "Ímã e mochilas de doce  ·  4 níveis", limit=3000, yaw=-25, gap=0.3,
         yaws={"Bag_Jar": 160, "Bag_Sack": 150, "Bag_Lollipack": 150, "Bag_FlyChest": -20},
         subtitle="pote → saco → mochila de pirulito → baú voador · arte virada pra trás (+Y), alças pro jogador")
