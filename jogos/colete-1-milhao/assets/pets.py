# Pets de doce com cara (fofos e meme), ~3 studs de altura, < 3000 triângulos cada.
# Frente = -Y, origem no chão. Rosto sempre com os mesmos papéis pra o jogo pintar igual em todos:
# Eye, Shine, Blush, Mouth, Brow, Tongue. O resto é o doce: Body, BodyB, Chip, Icing, Cup, Frosting,
# Cherry, Glasses, Toast, Ear, Nose, Shell, Filling, Hat, Pompom, Foil, Bow, Drop, Scarf, Button, Zzz, Feet.
#   python3 pets.py render <pasta>   -> C1M_pets_a.png, C1M_pets_b.png
#   python3 pets.py export <arquivo.fbx>
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, main, face, carve, star_pts  # noqa: E402,F401

R90 = (math.pi / 2, 0, 0)


def feet(m, xs=(-0.42, 0.42), y=-0.05, size=(0.5, 0.6, 0.32), role="Feet"):
    for x in xs:
        m.ball(role, size, (x, y, size[2] / 2), 12, 6)


def angry_cookie(m):
    """Biscoito bravo: biscoitão em pé, mordido na quina, sobrancelha franzida e bracinhos na cintura."""
    z = 1.45
    o = m.cyl("Body", 1.15, 0.5, (0, 0, z), rot=R90, bevel=0.16, verts=28, segs=2)
    carve(o, [((0.95, 0, z + 0.85), 0.32), ((0.62, 0, z + 1.08), 0.28), ((1.12, 0, z + 0.5), 0.26)])
    for x, zz, r in ((-0.72, 0.45, 0.0), (0.7, -0.15, 0.5), (-0.55, -0.55, 1.0), (0.32, -0.75, 1.6),
                     (-0.1, 0.78, 2.1), (0.78, 0.4, 2.7), (-0.85, -0.1, 3.0)):
        m.box("Chip", (0.24, 0.14, 0.2), (x, -0.25, z + zz), 0.05, rot=(0, r, 0.3))
    for x, zz in ((0.4, 0.6), (-0.5, 0.2), (0.1, -0.6)):
        m.box("Chip", (0.24, 0.14, 0.2), (x, 0.25, z + zz), 0.05, rot=(0, x * 2, 0))
    face(m, 0, -0.27, z + 0.08, w=0.36, eye=0.3, style="angry")
    for s in (-1, 1):  # bracinhos na cintura
        m.tube("Body", [(s * 1.08, 0, z - 0.1), (s * 1.38, -0.05, z - 0.35), (s * 1.12, -0.1, z - 0.6)], 0.12, verts=8)
    feet(m, xs=(-0.45, 0.45), size=(0.48, 0.62, 0.34), role="Feet")


def gummy_bear(m, cx, role, style):
    m.ball(role, (1.0, 0.85, 1.05), (cx, 0, 0.68), 12, 8)
    m.ball(role, (0.95, 0.85, 0.85), (cx, -0.02, 1.48), 14, 8)
    for s in (-1, 1):
        m.ball(role, 0.32, (cx + s * 0.36, 0.0, 1.86), 8, 5)
        m.ball(role, (0.28, 0.3, 0.45), (cx + s * 0.5, -0.1, 0.85), 8, 5)  # braço
        m.ball(role, (0.36, 0.42, 0.3), (cx + s * 0.27, -0.12, 0.14), 8, 5)  # pé
    m.ball(role, (0.36, 0.2, 0.26), (cx, -0.42, 1.36), 10, 6)  # focinho
    m.ball("Nose", (0.14, 0.08, 0.1), (cx, -0.52, 1.43), 8, 5)
    face(m, cx, -0.4, 1.58, w=0.2, eye=0.15, style=style, depth=0.1)


def gummy_twins(m):
    """Jujuba gêmea: dois ursinhos de goma grudados, um sorrindo e um piscando."""
    gummy_bear(m, -0.5, "Body", "happy")
    gummy_bear(m, 0.5, "BodyB", "wink")


def cool_cupcake(m):
    """Cupcake de óculos escuros e sorrisinho de lado."""
    m.cyl("Cup", 0.8, 1.15, (0, 0, 0.575), verts=18, r2=1.0, bevel=0.0)
    for p in m.parts["Cup"][-1].data.polygons:
        p.use_smooth = False
    prof = [(0.96, 1.05), (1.08, 1.2), (1.06, 1.38), (0.86, 1.52), (0.8, 1.58), (0.86, 1.72), (0.7, 1.95),
            (0.6, 2.02), (0.62, 2.12), (0.42, 2.38), (0.15, 2.55), (0, 2.57)]
    m.lathe("Frosting", prof, steps=18, sharp=60)
    m.ball("Cherry", 0.42, (0, 0, 2.72), 12, 8)
    m.bar("Stick", (0, 0, 2.88), (0.18, 0.08, 3.18), 0.035, verts=5)
    for k in range(10):
        a = k / 10 * math.tau
        r = 0.9 if k % 2 else 0.68
        zz = 1.38 if k % 2 else 1.85
        m.box("Sprinkle", (0.22, 0.07, 0.07), (math.cos(a) * r, math.sin(a) * r, zz), 0.02, rot=(0.3, 0.2, a + 1))
    y = -0.95
    for s in (-1, 1):  # óculos escuros
        m.box("Glasses", (0.5, 0.1, 0.32), (s * 0.3, y - 0.02, 0.82), 0.12, segs=2)
        m.bar("Glasses", (s * 0.55, y, 0.92), (s * 0.95, -0.2, 0.95), 0.035, verts=5)
    m.box("Glasses", (0.16, 0.06, 0.07), (0, y - 0.04, 0.9), 0.02)
    m.box("Shine", (0.14, 0.03, 0.05), (-0.38, y - 0.08, 0.9), 0.0, rot=(0, -0.5, 0))
    arc = [(0.05 + i * 0.06, -0.86, 0.45 + 0.02 * i * i / 4) for i in range(-3, 4)]
    m.tube("Mouth", arc, 0.045, verts=5)
    for s in (-1, 1):
        m.ball("Blush", (0.22, 0.06, 0.12), (s * 0.6, -0.86, 0.55), 8, 5)


def ghost_mallow(m):
    """Marshmallow fantasma: flutua, topo tostadinho, boca de 'BUU' e bracinhos pra cima."""
    zb = 0.45
    m.cyl("Body", 0.85, 1.3, (0, 0, zb + 0.65), verts=24, bevel=0.3, segs=3)
    m.cyl("Toast", 0.852, 0.5, (0, 0, zb + 1.3), verts=24, bevel=0.32, segs=3)
    for k in range(8):  # barra ondulada de fantasma
        a = k / 8 * math.tau + math.pi / 8
        m.ball("Body", (0.48, 0.48, 0.5), (math.cos(a) * 0.62, math.sin(a) * 0.62, zb + 0.05), 10, 6)
    for s in (-1, 1):
        m.tube("Body", [(s * 0.8, 0, zb + 0.8), (s * 1.12, -0.05, zb + 1.05), (s * 1.2, -0.1, zb + 1.38)],
               lambda t: 0.2 - 0.06 * t, verts=8)
    face(m, 0, -0.86, zb + 1.0, w=0.3, eye=0.27, style="boo")


def donut_pup(m):
    """Donut cachorrinho: o furo vira o focinho, orelhas caídas e linguinha pra fora."""
    z = 1.32
    m.torus("Body", 0.78, 0.46, (0, 0, z), rot=R90, maj=24, mn=10)
    m.torus("Icing", 0.78, 0.4, (0, -0.15, z), rot=R90, maj=24, mn=10, scale=(1.03, 0.7, 1.03))
    for k in range(14):
        a = k / 14 * math.tau + 0.4
        if -2.2 < (a % math.tau) - math.pi * 1.5 < 0.9:
            continue
        r = 0.78 + (0.16 if k % 2 else -0.14)
        m.box("Sprinkle", (0.24, 0.07, 0.07), (math.cos(a) * r, -0.52, z + math.sin(a) * r), 0.02, rot=(0, a * 1.7, 0))
    m.ball("Nose", (0.5, 0.36, 0.38), (0, -0.18, z), 12, 8)
    m.ball("Shine", (0.14, 0.06, 0.08), (-0.08, -0.37, z + 0.1), 8, 4)
    for s in (-1, 1):
        m.ball("Eye", (0.24, 0.12, 0.32), (s * 0.48, -0.66, z + 0.52), 12, 8)
        m.ball("Shine", (0.09, 0.05, 0.09), (s * 0.48 + 0.05, -0.72, z + 0.6), 8, 4)
        m.ball("Blush", (0.24, 0.06, 0.14), (s * 0.78, -0.58, z + 0.12), 8, 5)
        m.ball("Ear", (0.38, 0.3, 0.95), (s * 1.22, 0.0, z + 0.15), 12, 8, rot=(0, -s * 0.35, 0))
    m.ball("Tongue", (0.26, 0.12, 0.36), (0.06, -0.52, z - 0.62), 10, 6, rot=(0.3, 0, 0))
    feet(m, xs=(-0.45, 0.45), size=(0.42, 0.52, 0.3), role="Feet")


def sleepy_macaron(m):
    """Macaron dorminhoco: olhinho fechado, touca de dormir e Zzz flutuando."""
    m.lathe("Shell", [(0, 1.1), (1.0, 1.1), (1.1, 1.18), (1.12, 1.35), (1.08, 1.55), (0.9, 1.76), (0.55, 1.9), (0, 1.95)], steps=28, sharp=50)
    m.lathe("Shell", [(0, 0.0), (0.9, 0.0), (1.06, 0.08), (1.12, 0.3), (1.1, 0.55), (1.0, 0.62), (0, 0.62)], steps=28, sharp=50)
    m.cyl("Filling", 1.02, 0.52, (0, 0, 0.86), verts=28, bevel=0.12, segs=2)
    for zz in (1.1, 0.62):  # 'pezinho' rendado do macaron
        m.torus("Shell", 1.06, 0.06, (0, 0, zz), maj=28, mn=4)
    face(m, 0, -1.08, 1.4, w=0.36, eye=0.26, style="closed")
    # touca de dormir caída pro lado
    pts = [(0, 0, 1.85), (0.12, 0, 2.35), (0.45, 0, 2.7), (0.85, 0, 2.62)]
    m.tube("Hat", pts, lambda t: 0.62 * (1 - t) + 0.05, verts=14)
    m.torus("Pompom", 0.6, 0.12, (0, 0, 1.88), maj=20, mn=6)
    m.ball("Pompom", 0.3, (0.92, 0, 2.55), 10, 6)
    for i, (x, zz, s) in enumerate(((-0.75, 2.25, 0.32), (-1.05, 2.65, 0.42), (-1.45, 3.1, 0.52))):
        m.text("Zzz", "Z", s, 0.1, (x, -0.2, zz), rot=(math.pi / 2, 0.25, 0), bevel=0.015)


def choco_bunny(m):
    """Coelho de chocolate com a orelha mordida, suando de nervoso. Base de papel dourado e laço."""
    m.lathe("Body", [(0, 0.3), (0.82, 0.3), (0.95, 0.6), (0.9, 1.05), (0.7, 1.38), (0.45, 1.55), (0, 1.6)], steps=20, sharp=60)
    m.ball("Body", (1.3, 1.15, 1.15), (0, -0.05, 2.05), 16, 10)
    m.ball("Body", (0.5, 0.4, 0.34), (0, -0.62, 1.88), 12, 8)  # focinho
    m.ball("Nose", (0.16, 0.1, 0.12), (0, -0.82, 1.98), 8, 5)
    for s in (-1, 1):
        e = m.ball("Body", (0.4, 0.26, 1.25), (s * 0.32, 0.05, 3.0), 14, 10, rot=(0, s * 0.18, 0))
        if s > 0:
            carve(e, [((0.42, -0.1, 3.62), 0.22), ((0.26, -0.1, 3.7), 0.2), ((0.5, 0.05, 3.48), 0.17)])
        m.ball("EarIn", (0.2, 0.08, 0.8), (s * 0.32, -0.08, 2.92 - (0.1 if s > 0 else 0)), 10, 6, rot=(0, s * 0.18, 0))
    face(m, 0, -0.52, 2.18, w=0.3, eye=0.2, style="nervous", depth=0.12)
    m.ball("Drop", (0.16, 0.1, 0.24), (0.62, -0.42, 2.5), 10, 6)
    m.bar("Drop", (0.62, -0.42, 2.6), (0.62, -0.42, 2.72), 0.08, verts=8, r2=0.0)
    m.cyl("Foil", 0.98, 0.55, (0, 0, 0.275), verts=16, r2=0.86, bevel=0.0)
    for p in m.parts["Foil"][-1].data.polygons:
        p.use_smooth = False
    m.torus("Bow", 0.5, 0.08, (0, 0, 1.52), maj=20, mn=6)
    for s in (-1, 1):
        m.ball("Bow", (0.38, 0.14, 0.26), (s * 0.22, -0.55, 1.5), 10, 6, rot=(0, s * 0.3, 0))
    m.ball("Bow", 0.14, (0, -0.58, 1.5), 8, 5)


def derp_lollipop(m):
    """Pirulito doidão: um olho grande e um pequeno, língua de fora, corpinho de palito."""
    z = 2.0
    m.cyl("Body", 1.05, 0.4, (0, 0, z), rot=R90, bevel=0.12, verts=28, segs=2)
    for side in (-1, 1):
        pts = []
        for k in range(48):
            t = k / 47
            a = t * math.tau * 2.3
            r = 0.08 + 0.9 * t
            pts.append((side * math.cos(a) * r, side * 0.205, z + math.sin(a) * r))
        m.ribbon("Swirl", pts, 0.2, normal=(0, side, 0))
    m.bar("Stick", (0, 0, 0.3), (0, 0, z - 0.8), 0.1, verts=10)
    face(m, 0, -0.3, z + 0.12, w=0.38, eye=0.3, style="derp")
    for s in (-1, 1):
        m.tube("Stick", [(0, 0, 0.85), (s * 0.4, -0.05, 0.75), (s * 0.55, -0.1, 0.95)], 0.06, verts=6)
        m.tube("Stick", [(0, 0, 0.35), (s * 0.22, -0.02, 0.15), (s * 0.24, -0.15, 0.06)], 0.06, verts=6)
    feet(m, xs=(-0.25, 0.25), size=(0.3, 0.42, 0.18))
    m.box("Bow", (0.5, 0.12, 0.3), (0, -0.05, z - 0.95), 0.08)


def xmas_gingerbread(m):
    """LIMITADO de Natal: bonequinho de gengibre de gorro de Papai Noel e cachecol."""
    def arc(cx, cz, r, a0, a1, n):
        return [(cx + math.cos(a0 + (a1 - a0) * k / n) * r, cz + math.sin(a0 + (a1 - a0) * k / n) * r) for k in range(n + 1)]
    right = [(0.3, 1.75)] + arc(0.98, 1.42, 0.27, math.pi / 2, -math.pi / 2, 6) + [(0.55, 1.05), (0.6, 0.62)] + \
        arc(0.52, 0.26, 0.26, 0.2, -math.pi, 6) + [(0.1, 0.5)]
    left = [(-x, z) for x, z in reversed(right)]
    m.plate("Body", right + left, 0.5, (0, 0, 0), rot=R90, bevel=0.12, segs=2)
    m.cyl("Body", 0.6, 0.5, (0, 0, 2.12), rot=R90, bevel=0.12, verts=24, segs=2)
    for s in (-1, 1):
        m.tube("Icing", [(s * (0.86 + 0.08 * (k % 2)), -0.27, 1.25 + k * 0.08) for k in range(5)], 0.04, verts=5)
        m.tube("Icing", [(s * (0.32 + k * 0.09), -0.27, 0.18 + 0.08 * (k % 2)) for k in range(5)], 0.04, verts=5)
    for zz, col in ((1.25, "Button"), (0.9, "ButtonB")):
        m.ball(col, (0.22, 0.14, 0.2), (0, -0.27, zz), 10, 6)
    face(m, 0, -0.27, 2.18, w=0.24, eye=0.18, style="happy", depth=0.1)
    # gorro: cone torto + barra + pompom
    m.tube("Hat", [(0, 0, 2.5), (0.05, 0, 2.85), (0.3, 0, 3.15), (0.65, 0, 3.1)], lambda t: 0.56 * (1 - t) + 0.05, verts=14)
    m.torus("Pompom", 0.56, 0.13, (0, 0, 2.52), maj=22, mn=6, rot=(0.08, 0, 0))
    m.ball("Pompom", 0.32, (0.72, 0, 3.05), 10, 6)
    # cachecol
    m.torus("Scarf", 0.42, 0.13, (0, 0, 1.6), maj=20, mn=6, scale=(1, 0.75, 1))
    m.box("Scarf", (0.26, 0.1, 0.7), (0.25, -0.3, 1.28), 0.05, rot=(0.15, 0.2, 0))
    m.box("Icing", (0.27, 0.11, 0.06), (0.27, -0.3, 1.0), 0.02, rot=(0.15, 0.2, 0))


BUILDERS_A = [
    ("Pet_AngryCookie", angry_cookie),
    ("Pet_GummyTwins", gummy_twins),
    ("Pet_CoolCupcake", cool_cupcake),
    ("Pet_GhostMallow", ghost_mallow),
    ("Pet_DonutPup", donut_pup),
]
BUILDERS_B = [
    ("Pet_SleepyMacaron", sleepy_macaron),
    ("Pet_ChocoBunny", choco_bunny),
    ("Pet_DerpLollipop", derp_lollipop),
    ("Pet_XmasGingerbread", xmas_gingerbread),
]
BUILDERS = BUILDERS_A + BUILDERS_B

FACE = {"Eye": (40, 26, 36), "Mouth": (60, 26, 36), "Brow": (60, 34, 30), "Shine": (255, 255, 255),
        "Blush": (255, 130, 160), "Tongue": (255, 100, 130), "Nose": (40, 26, 36), "Feet": (180, 110, 60)}
COLORS = {
    "*": FACE,
    "Pet_AngryCookie": {"Body": (228, 166, 92), "Chip": (88, 50, 34), "Feet": (190, 120, 60)},
    "Pet_GummyTwins": {"Body": (255, 70, 90), "BodyB": (80, 220, 110), "Nose": (60, 26, 36)},
    "Pet_CoolCupcake": {"Cup": (255, 120, 170), "Frosting": (255, 245, 228), "Cherry": (235, 35, 55), "Stick": (80, 150, 60),
                        "Sprinkle": (80, 190, 255), "Glasses": (30, 28, 40)},
    "Pet_GhostMallow": {"Body": (255, 250, 252), "Toast": (246, 212, 150)},
    "Pet_DonutPup": {"Body": (226, 162, 92), "Icing": (110, 64, 40), "Sprinkle": (255, 220, 80), "Ear": (180, 110, 60),
                     "Feet": (200, 130, 70)},
    "Pet_SleepyMacaron": {"Shell": (190, 160, 255), "Filling": (255, 240, 250), "Hat": (90, 120, 230), "Pompom": (255, 255, 255),
                          "Zzz": (120, 100, 200)},
    "Pet_ChocoBunny": {"Body": (124, 72, 46), "EarIn": (160, 100, 68), "Nose": (70, 36, 26), "Drop": (120, 200, 255),
                       "Foil": (255, 196, 60), "Bow": (235, 40, 70)},
    "Pet_DerpLollipop": {"Body": (255, 255, 255), "Swirl": (60, 200, 230), "Stick": (250, 244, 232), "Feet": (255, 120, 170),
                         "Bow": (255, 120, 170)},
    "Pet_XmasGingerbread": {"Body": (196, 116, 60), "Icing": (255, 255, 255), "Button": (235, 40, 60), "ButtonB": (60, 190, 100),
                            "Hat": (225, 35, 50), "Pompom": (255, 255, 255), "Scarf": (40, 160, 90)},
}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if args and args[0] == "render" and len(args) == 2:
        sys.argv = [sys.argv[0], "render", args[1]]
        main(BUILDERS_A, COLORS, "pets_a", "Pets de doce (1/2)", limit=3000, yaw=-18, gap=0.3,
             subtitle="cada um < 3000 triângulos · rosto com papéis Eye, Shine, Blush, Mouth")
        main(BUILDERS_B, COLORS, "pets_b", "Pets de doce (2/2)  ·  Gingerbread de Natal é LIMITADO", limit=3000, yaw=-18, gap=0.3,
             subtitle="cada um < 3000 triângulos · rosto com papéis Eye, Shine, Blush, Mouth")
    else:
        main(BUILDERS, COLORS, "pets", "Pets de doce", limit=3000)
