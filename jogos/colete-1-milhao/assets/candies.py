# Doces coletáveis: aparecem às centenas no mapa, então cada um fica abaixo de 500 triângulos
# (bolas com poucos gomos, bisel de 1 segmento, sombreado chapado onde não faz falta).
# Todos com ~1.6 stud de altura, de pé e virados pra frente (-Y), origem no chão.
# Papéis: Body, Wrapper, Stripe, Swirl, Stick, Sugar, Chip, Icing, Sprinkle, Cup, Frosting,
# Cherry, Gold, Glow, Shell, Filling, Choco, Foil, Shine, Button, Eye, Mouth.
#   python3 candies.py render <pasta>   -> C1M_candies_a.png e C1M_candies_b.png
#   python3 candies.py export <arquivo.fbx>
import math, os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, main, star_pts, sparkle, render_sheet  # noqa: E402,F401

R90 = (math.pi / 2, 0, 0)  # deixa cilindro/placa de pé, virado pra frente


def wrapped(m):
    m.ball("Body", (1.15, 0.78, 0.78), (0, 0, 0.45), 12, 8)
    for s in (-1, 1):
        m.bar("Wrapper", (s * 0.5, 0, 0.45), (s * 0.98, 0, 0.45), 0.1, verts=6, r2=0.36)
        m.torus("Stripe", 0.355, 0.055, (s * 0.24, 0, 0.45), rot=(0, math.pi / 2, 0), maj=12, mn=4)


def lollipop(m):
    z = 1.05
    m.cyl("Body", 0.58, 0.24, (0, 0, z), rot=R90, bevel=0.07, verts=16)
    for side in (-1, 1):
        pts = []
        for k in range(34):
            t = k / 33
            a = t * math.tau * 2.1
            r = 0.04 + 0.5 * t
            pts.append((side * math.cos(a) * r, side * 0.125, z + math.sin(a) * r))
        m.ribbon("Swirl", pts, 0.13, normal=(0, side, 0))
    m.bar("Stick", (0, 0, 0.0), (0, 0, z - 0.4), 0.055, verts=6)


def gumdrop(m):
    prof = [(0, 0), (0.5, 0), (0.56, 0.08), (0.52, 0.38), (0.4, 0.66), (0.22, 0.84), (0, 0.9)]
    m.lathe("Body", prof, steps=10, sharp=70, scale=(1, 1, 1.15))
    random.seed(3)
    for k in range(7):
        a = k / 7 * math.tau + 0.3
        h = random.uniform(0.25, 0.8)
        r = 0.53 * (1 - (h / 1.05) ** 2) ** 0.5 + 0.01
        m.box("Sugar", (0.09, 0.09, 0.09), (math.cos(a) * r, math.sin(a) * r, h), 0, rot=(a, a * 2, a))


def cookie(m):
    z = 0.72
    m.cyl("Body", 0.68, 0.2, (0, 0, z), rot=R90, bevel=0.08, verts=12)
    spots = [(-0.3, 0.25), (0.22, 0.32), (0.35, -0.12), (-0.08, -0.05), (-0.35, -0.28), (0.1, -0.4)]
    for i, (x, zz) in enumerate(spots):
        m.box("Chip", (0.17, 0.1, 0.15), (x, -0.1, z + zz), 0.0, rot=(0, i * 0.7, 0))
    for x, zz in ((0.25, 0.2), (-0.2, -0.2), (0.15, -0.35)):
        m.box("Chip", (0.17, 0.1, 0.15), (x, 0.1, z + zz), 0.0, rot=(0, x * 3, 0))


def donut(m):
    z = 0.68
    m.torus("Body", 0.42, 0.24, (0, 0, z), rot=R90, maj=14, mn=6)
    m.torus("Icing", 0.42, 0.2, (0, -0.08, z), rot=R90, maj=14, mn=6, scale=(1.02, 0.75, 1.02))
    for k in range(9):
        a = k / 9 * math.tau + 0.2
        r = 0.42 + (0.07 if k % 2 else -0.06)
        m.box("Sprinkle", (0.17, 0.05, 0.05), (math.cos(a) * r, -0.28, z + math.sin(a) * r), 0, rot=(0, a * 1.7, 0))


def cupcake(m):
    m.cyl("Cup", 0.36, 0.55, (0, 0, 0.275), verts=10, r2=0.5, bevel=0)
    for p in m.parts["Cup"][-1].data.polygons:
        p.use_smooth = False
    prof = [(0.53, 0.5), (0.58, 0.62), (0.5, 0.76), (0.44, 0.8), (0.46, 0.9), (0.33, 1.04), (0.3, 1.07),
            (0.2, 1.2), (0.06, 1.3), (0, 1.31)]
    m.lathe("Frosting", prof, steps=10, sharp=55)
    m.ball("Cherry", 0.26, (0, 0, 1.42), 8, 6)
    m.bar("Stick", (0, 0, 1.52), (0.1, 0.05, 1.72), 0.025, verts=4)


def candy_cane(m):
    pts = [(0, 0, 0.06 + k * 0.17) for k in range(7)]
    for k in range(1, 11):
        a = math.pi - k / 10 * math.pi * 1.12
        pts.append((0.3 + math.cos(a) * 0.3, 0, 1.08 + math.sin(a) * 0.3))
    for i in range(len(pts) - 1):
        m.tube("Body" if i % 2 == 0 else "Stripe", [pts[i], pts[i + 1]], 0.1, verts=7, caps=(i == 0 or i == len(pts) - 2))


def golden(m):
    z = 0.85
    m.prism("Gold", star_pts(0.72, 0.34), -0.15, 0.15, bevel=0.07, loc=(0, 0, z), rot=R90)
    m.torus("Glow", 0.88, 0.035, (0, 0.06, z), rot=R90, maj=18, mn=4)
    for x, zz, s in ((0.7, 0.65, 0.2), (-0.72, 0.45, 0.15), (0.55, -0.55, 0.13)):
        sparkle(m, "Glow", (x, -0.05, z + zz), s)


def macaron(m):
    z = 0.62
    for s in (-1, 1):
        m.cyl("Shell", 0.5, 0.24, (0, s * 0.16, z), rot=R90, bevel=0.1, verts=14)
    m.cyl("Filling", 0.45, 0.12, (0, 0, z), rot=R90, bevel=0, verts=14)


def choco_bar(m):
    m.box("Choco", (0.82, 0.18, 1.3), (0, 0, 0.7), 0.04)
    for i in range(2):
        for j in range(2):
            m.box("Choco", (0.32, 0.08, 0.3), (-0.19 + i * 0.38, -0.11, 0.98 + j * 0.34 - 0.12), 0.05)
    m.box("Wrapper", (0.9, 0.26, 0.62), (0, 0, 0.31), 0.04)
    m.box("Foil", (0.92, 0.28, 0.07), (0, 0, 0.64), 0.02)


def heart(m):
    pts = []
    for k in range(22):
        t = k / 22 * math.tau
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x / 24, y / 24))
    m.prism("Body", pts, -0.16, 0.16, bevel=0.08, loc=(0, 0, 0.78), rot=R90)
    m.ball("Shine", (0.16, 0.06, 0.1), (-0.32, -0.2, 0.98), 8, 4, rot=(0, 0.6, 0))


def gingerbread(m):
    def arc(cx, cz, r, a0, a1, n):
        return [(cx + math.cos(a0 + (a1 - a0) * k / n) * r, cz + math.sin(a0 + (a1 - a0) * k / n) * r) for k in range(n + 1)]
    right = [(0.16, 1.0)] + arc(0.5, 0.8, 0.14, math.pi / 2, -math.pi / 2, 4) + [(0.27, 0.62), (0.3, 0.38)] + \
        arc(0.28, 0.14, 0.14, 0.15, -math.pi, 4) + [(0.06, 0.3)]
    left = [(-x, z) for x, z in reversed(right)]
    m.plate("Body", right + left, 0.22, (0, 0, 0), rot=R90, bevel=0)
    m.cyl("Body", 0.3, 0.22, (0, 0, 1.22), rot=R90, bevel=0.0, verts=12)
    for s in (-1, 1):  # glacê nos braços e pés (zigue-zague)
        m.tube("Icing", [(s * (0.47 + 0.05 * (k % 2)), -0.13, 0.7 + k * 0.05) for k in range(5)], 0.025, verts=4)
        m.tube("Icing", [(s * (0.17 + k * 0.05), -0.13, 0.1 + 0.05 * (k % 2)) for k in range(5)], 0.025, verts=4)
    for zz in (0.72, 0.5):
        m.ico("Button", 0.07, (0, -0.14, zz), sub=1, smooth=True)
    for s in (-1, 1):
        m.ico("Eye", 0.05, (s * 0.1, -0.13, 1.27), sub=1)
    m.tube("Mouth", [(math.cos(a) * 0.12, -0.13, 1.17 + math.sin(a) * 0.08) for a in [math.pi * 1.15 + k / 4 * math.pi * 0.7 for k in range(5)]], 0.025, verts=4)


BUILDERS_A = [
    ("Candy_Wrapped", wrapped),
    ("Candy_Lollipop", lollipop),
    ("Candy_Gumdrop", gumdrop),
    ("Candy_Cookie", cookie),
    ("Candy_Donut", donut),
    ("Candy_Cupcake", cupcake),
]
BUILDERS_B = [
    ("Candy_Macaron", macaron),
    ("Candy_ChocoBar", choco_bar),
    ("Candy_Heart", heart),
    ("Candy_CandyCane", candy_cane),
    ("Candy_Gingerbread", gingerbread),
    ("Candy_Golden", golden),
]
BUILDERS = BUILDERS_A + BUILDERS_B

COLORS = {
    "*": {"Eye": (45, 30, 40), "Mouth": (45, 30, 40), "Shine": (255, 255, 255), "Stick": (250, 246, 240)},
    "Candy_Wrapped": {"Body": (255, 92, 130), "Wrapper": (255, 196, 214), "Stripe": (255, 255, 255)},
    "Candy_Lollipop": {"Body": (255, 255, 255), "Swirl": (190, 90, 255)},
    "Candy_Gumdrop": {"Body": (90, 215, 120), "Sugar": (245, 255, 245)},
    "Candy_Cookie": {"Body": (226, 168, 98), "Chip": (92, 52, 36)},
    "Candy_Donut": {"Body": (232, 170, 100), "Icing": (255, 130, 185), "Sprinkle": (90, 200, 255)},
    "Candy_Cupcake": {"Cup": (90, 190, 255), "Frosting": (255, 214, 232), "Cherry": (235, 40, 60), "Stick": (90, 150, 60)},
    "Candy_CandyCane": {"Body": (255, 255, 255), "Stripe": (235, 40, 55)},
    "Candy_Golden": {"Gold": (255, 196, 40), "Glow": (255, 236, 150)},
    "Candy_Macaron": {"Shell": (175, 220, 255), "Filling": (255, 250, 240)},
    "Candy_ChocoBar": {"Choco": (110, 62, 40), "Wrapper": (235, 50, 70), "Foil": (220, 220, 235)},
    "Candy_Heart": {"Body": (255, 70, 110), "Shine": (255, 220, 230)},
    "Candy_Gingerbread": {"Body": (196, 116, 60), "Icing": (255, 255, 255), "Button": (60, 200, 110)},
}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if args and args[0] == "render" and len(args) == 2:
        sys.argv = [sys.argv[0], "render", args[1]]
        main(BUILDERS_A, COLORS, "candies_a", "Doces coletáveis (1/2)", limit=500, yaw=-20, gap=0.35,
             subtitle="cada um < 500 triângulos, aparecem às centenas")
        main(BUILDERS_B, COLORS, "candies_b", "Doces coletáveis (2/2)  ·  Natal e dourado raro", limit=500, yaw=-20, gap=0.35,
             subtitle="cada um < 500 triângulos, aparecem às centenas")
    else:
        main(BUILDERS, COLORS, "candies", "Doces coletáveis", limit=500)
