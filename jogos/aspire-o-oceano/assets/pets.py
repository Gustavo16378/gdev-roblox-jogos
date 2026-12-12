# Pets aquáticos do Aspire o Oceano: bichinhos originais, gordinhos e com cara de meme.
# Origem no chão no centro, frente = -Y, ~3 studs de altura (o jogo escala). Papéis em comum:
# Dark (olho/boca), White (brilho do olho, dentes), Pink (bochecha, boca); o resto é por bicho.
#   python3 pets.py render <pasta>        -> <pasta>/ASO_pets.png
#   python3 pets.py export <arquivo.fbx>
import math
import bpy  # noqa: F401
from mathutils import Vector
from kit import Model, main, eyes, blush, smile  # noqa: F401

PI = math.pi


def fish_sunglasses(m):
    """Peixe de Óculos: peixe redondo de óculos escuros e boquinha de beijo."""
    m.ball("Body", (1.9, 2.6, 2.0), (0, 0, 1.4), seg=18, ring=12)
    m.ball("Belly", (1.45, 2.1, 1.25), (0, -0.25, 1.0), seg=16, ring=10)
    m.prism("Fin", [(1.05, 1.45), (2.05, 2.3), (1.8, 1.4), (2.05, 0.5)], -0.12, 0.12, bevel=0.08, plane="YZ")
    m.prism("Fin", [(-0.5, 2.25), (0.1, 2.95), (0.75, 2.7), (0.65, 2.2)], -0.1, 0.1, bevel=0.07, plane="YZ")
    for sx in (-1, 1):
        m.ball("Fin", (0.16, 0.75, 0.45), (sx * 0.98, 0.25, 1.05), seg=10, ring=6, rot=(0.5, sx * 0.35, 0))
    # óculos escuros envolventes
    for sx in (-1, 1):
        m.box("Lens", (0.72, 0.14, 0.5), (sx * 0.43, -1.16, 1.72), 0.16, rot=(0, 0, sx * 0.3))
        m.box("White", (0.1, 0.03, 0.34), (sx * 0.43 - 0.12, -1.27 - 0.03, 1.75), 0.02, rot=(0, 0.6, sx * 0.3))
        m.bar("Frame", (sx * 0.78, -1.02, 1.85), (sx * 0.93, -0.25, 1.8), 0.05, verts=6)
    m.bar("Frame", (-0.12, -1.28, 1.86), (0.12, -1.28, 1.86), 0.07, verts=6)
    m.torus("Pink", 0.17, 0.08, (0, -1.24, 1.03), rot=(PI / 2, 0, 0), maj=16, mn=6)


def duck_float(m):
    """Pato-Boia: boia de patinho com listras e cara de quem já viu de tudo."""
    R, r, zc = 1.25, 0.55, 0.58
    m.torus("Body", R, r, (0, 0, zc), maj=26, mn=10)
    for deg in (0, 50, 130, 180, 230, 310):
        a = math.radians(deg)
        c = Vector((R * math.cos(a), R * math.sin(a), zc))
        t = Vector((-math.sin(a), math.cos(a), 0))
        m.torus("Accent", r + 0.02, 0.11, tuple(c), rot=t.to_track_quat("Z", "Y").to_euler(), maj=12, mn=4)
    m.bar("Body", (0, -1.2, 0.9), (0, -1.38, 2.15), 0.4, verts=12)
    m.ball("Body", 1.25, (0, -1.35, 2.55), seg=16, ring=10)
    m.ball("Beak", (0.8, 0.75, 0.26), (0, -1.98, 2.42), seg=12, ring=6)
    m.ball("Beak", (0.62, 0.55, 0.2), (0, -1.9, 2.24), seg=12, ring=6)
    eyes(m, 2.78, -1.86, dx=0.27, s=0.55)
    # sobrancelha caída (cara de tédio de meme)
    for sx in (-1, 1):
        m.box("Body", (0.42, 0.2, 0.14), (sx * 0.28, -1.86, 3.0), 0.06, rot=(0, sx * 0.25, 0))
    m.cone("Body", 0.45, 0.9, (0, 1.45, 1.15), rot=(-0.7, 0, 0), verts=10)
    for sx in (-1, 1):
        m.ball("Body", (0.25, 0.95, 0.5), (sx * 1.82, 0.2, 0.75), seg=10, ring=6, rot=(0.3, 0, sx * 0.2))
    m.cyl("White", 0.12, 0.3, (1.78, -0.35, 0.9), rot=(0, PI / 2, 0), bevel=0.03, verts=10)


def octopus_dj(m):
    """Polvo DJ: fone de ouvido neon e mesinha de som nos tentáculos."""
    m.lathe("Body", [(0, 3.25), (0.6, 3.15), (1.0, 2.88), (1.22, 2.4), (1.24, 1.9), (1.08, 1.4), (0.85, 1.12), (0, 1.1)],
            steps=18)
    for k in range(7):
        a = -PI / 2 + (k + 0.5) / 7 * math.tau
        ca, sa = math.cos(a), math.sin(a)
        path = []
        for i in range(8):
            t = i / 7
            rad = 0.65 + 1.25 * t
            z = 1.25 - 1.05 * math.sin(min(t * 1.6, 1) * PI / 2) + 0.45 * max(0, t - 0.7) / 0.3
            tw = 0.35 * t * t
            path.append((rad * math.cos(a + tw), rad * math.sin(a + tw), max(z, 0.2)))
        prof = [(math.cos(j / 6 * math.tau) * 0.3, math.sin(j / 6 * math.tau) * 0.3) for j in range(6)]
        m.sweep("Body", path, prof, scales=[1.15 - 0.85 * i / 7 for i in range(8)])
    # fone
    arc = [(-1.32 * math.cos(t), 0.05, 2.25 + 1.12 * math.sin(t)) for t in [i / 10 * PI for i in range(11)]]
    m.tube("Dark", arc, 0.1, res=6)
    for sx in (-1, 1):
        m.cyl("Dark", 0.46, 0.38, (sx * 1.32, 0.05, 2.2), rot=(0, PI / 2, 0), bevel=0.08, verts=12, segs=1)
        m.cyl("Glow", 0.3, 0.08, (sx * 1.53, 0.05, 2.2), rot=(0, PI / 2, 0), bevel=0.02, verts=14)
    eyes(m, 2.42, -1.12, dx=0.42, s=0.85)
    blush(m, 2.0, -1.2, dx=0.75)
    smile(m, 1.85, -1.17, w=0.22)
    # mesinha de DJ
    m.box("Deck", (2.3, 1.0, 0.32), (0, -2.05, 0.95), 0.1)
    for sx in (-1, 1):
        m.cyl("Dark", 0.38, 0.08, (sx * 0.55, -2.05, 1.13), bevel=0.02, verts=16)
        m.cyl("Glow", 0.1, 0.1, (sx * 0.55, -2.05, 1.15), bevel=0.0, verts=8)
    m.box("Glow", (0.18, 0.5, 0.08), (0, -2.05, 1.13), 0.03)


def shark_cap(m):
    """Tubarãozinho de Boné: boné pra trás e sorriso cheio de dentinho."""
    body = m.lathe("Body", [(0, -1.9), (0.25, -1.7), (0.5, -1.2), (0.85, -0.4), (1.0, 0.4), (0.97, 1.05), (0.78, 1.42),
                            (0.42, 1.62), (0, 1.68)], loc=(0, 0, 1.3), rot=(PI / 2, 0, 0), steps=18, scale=(1.0, 1.0, 0.95))
    m.ball("Belly", (1.45, 2.5, 0.95), (0, -0.45, 0.98), seg=16, ring=8)
    m.prism("Body", [(0.55, 1.75), (1.05, 2.85), (1.3, 2.8), (1.35, 1.7)], -0.1, 0.1, bevel=0.07, plane="YZ")
    m.prism("Body", [(1.55, 1.35), (2.35, 2.4), (2.2, 1.35), (2.45, 0.45)], -0.1, 0.1, bevel=0.07, plane="YZ")
    for sx in (-1, 1):
        m.ball("Body", (0.95, 0.5, 0.15), (sx * 1.0, -0.1, 0.85), seg=10, ring=6, rot=(0, sx * 0.45, 0))
    m.ball("Dark", (1.0, 0.28, 0.42), (0, -1.47, 0.98), seg=14, ring=8)
    for x in (-0.3, -0.1, 0.1, 0.3):
        m.cone("White", 0.075, 0.2, (x, -1.6, 1.08), rot=(PI, 0, 0), verts=6)
    eyes(m, 1.66, m.front_y(body, 0.42, 1.66) + 0.04, dx=0.42, s=0.72)
    # boné pra trás
    m.lathe("Cap", [(0, 0.6), (0.45, 0.56), (0.74, 0.38), (0.86, 0.08), (0.86, 0.0), (0, 0.0)], loc=(0, -0.65, 2.02),
            steps=16)
    m.ball("Cap", (1.0, 1.05, 0.09), (0, 0.15, 2.07), seg=14, ring=6)
    m.ball("Accent", 0.17, (0, -0.65, 2.63), seg=8, ring=5)


def puffer_angry(m):
    """Baiacu Bravo: estufado, sobrancelha franzida e espinhos."""
    m.ball("Body", 2.4, (0, 0, 1.4), seg=18, ring=12)
    m.ball("Belly", (1.95, 1.9, 1.5), (0, -0.28, 1.1), seg=16, ring=10)
    n = 34
    for i in range(n):
        z = 1 - 2 * (i + 0.5) / n
        rr = math.sqrt(1 - z * z)
        th = i * 2.39996
        d = Vector((rr * math.cos(th), rr * math.sin(th), z))
        if d.z < -0.55 or (d.y < -0.55 and abs(d.z) < 0.75) :
            continue
        p = Vector((0, 0, 1.4)) + d * 1.12
        m.cone("Spike", 0.13, 0.5, tuple(p + d * 0.18), rot=d.to_track_quat("Z", "Y").to_euler(), verts=6)
    eyes(m, 1.7, -1.04, dx=0.42, s=0.8)
    for sx in (-1, 1):
        m.box("Dark", (0.5, 0.12, 0.13), (sx * 0.42, -0.98, 2.12), 0.05, rot=(0.25, sx * -0.45, 0))
    m.torus("Pink", 0.14, 0.075, (0, -1.15, 1.02), rot=(PI / 2, 0, 0), maj=14, mn=6)
    m.prism("Fin", [(1.05, 1.4), (1.7, 1.95), (1.55, 1.4), (1.7, 0.85)], -0.08, 0.08, bevel=0.05, plane="YZ")
    for sx in (-1, 1):
        m.ball("Fin", (0.14, 0.55, 0.38), (sx * 1.2, 0.0, 1.2), seg=8, ring=5, rot=(0.4, sx * 0.3, 0))


def crab_snorkel(m):
    """Siri Mergulhador: máscara de mergulho, snorkel e uma garra gigante."""
    m.ball("Body", (2.6, 1.9, 1.15), (0, 0, 1.05), seg=18, ring=10)
    for sx in (-1, 1):
        for k, y in enumerate((-0.35, 0.15, 0.6)):
            m.tube("Legs", [(sx * 1.05, y, 0.95), (sx * 1.65, y + 0.1 * k, 0.75), (sx * 1.85, y + 0.2 * k, 0.05)], 0.11, res=5)
    # garras: a direita é gigante
    for sx, s in ((1, 1.0), (-1, 0.62)):
        a = Vector((sx * 1.0, -0.55, 1.1))
        c = Vector((sx * (1.35 + 0.35 * s), -1.25 - 0.3 * s, 1.15 + 0.25 * s))
        m.tube("Legs", [tuple(a), tuple((a + c) / 2 + Vector((sx * 0.2, 0, -0.1))), tuple(c)], 0.14, res=5)
        palm = c + Vector((0, -0.35 * s, 0.1 * s))
        m.ball("Body", (0.95 * s, 1.05 * s, 0.85 * s), tuple(palm), seg=14, ring=8)
        for k, tilt in ((1, 0.35), (-1, -0.3)):  # pinça: dedo de cima e de baixo, com a boca aberta
            d = Vector((0, -1, tilt)).normalized()
            base_ = palm + Vector((0, -0.35 * s, k * 0.2 * s))
            m.cone("Body", 0.3 * s * (1.1 if k > 0 else 0.9), 0.95 * s, tuple(base_ + d * 0.45 * s),
                   rot=d.to_track_quat("Z", "Y").to_euler(), verts=10, r2=0.06 * s)
    for sx in (-1, 1):
        m.bar("Legs", (sx * 0.38, -0.45, 1.5), (sx * 0.42, -0.6, 2.05), 0.1, verts=8)
        m.ball("White", 0.6, (sx * 0.42, -0.62, 2.28), seg=12, ring=8)
        m.ball("Dark", (0.28, 0.12, 0.32), (sx * 0.4, -0.9, 2.26), seg=10, ring=6)
    # máscara: moldura + vidro + snorkel
    W, H, y = 1.7, 0.85, -1.05
    for x, z, sx_, sz_ in ((0, 2.27 + H / 2, W, 0.16), (0, 2.27 - H / 2, W, 0.16), (-W / 2, 2.27, 0.16, H + 0.16),
                           (W / 2, 2.27, 0.16, H + 0.16)):
        m.box("Mask", (sx_, 0.28, sz_), (x, y + 0.05, z), 0.06)
    m.box("Glass", (W - 0.1, 0.06, H - 0.05), (0, y + 0.08, 2.27), 0.03)
    m.bar("Mask", (-W / 2, y + 0.15, 2.3), (-0.75, 0.1, 2.15), 0.07, verts=6)
    m.bar("Mask", (W / 2, y + 0.15, 2.3), (0.75, 0.1, 2.15), 0.07, verts=6)
    m.tube("Accent", [(W / 2 + 0.12, -0.95, 1.95), (W / 2 + 0.25, -0.8, 2.4), (W / 2 + 0.2, -0.65, 3.1),
                      (W / 2 + 0.05, -0.55, 3.25)], 0.1, res=6)
    smile(m, 0.95, -0.95, w=0.25)


def turtle_surf(m):
    """Tartaruga Surfista: em cima da prancha, com faixa na cabeça."""
    m.ball("Board", (1.7, 4.3, 0.24), (0, 0, 0.16), seg=20, ring=8)
    m.ball("Accent", (0.32, 3.9, 0.26), (0, 0, 0.165), seg=10, ring=6)
    m.lathe("Shell", [(0, 1.02), (0.55, 0.97), (0.95, 0.78), (1.2, 0.42), (1.3, 0.1), (1.25, 0.0), (0, 0.0)],
            loc=(0, 0.15, 0.78), steps=18, scale=(1, 1.12, 1), sharp=60)
    m.torus("Rim", 1.27, 0.13, (0, 0.15, 0.8), maj=20, mn=6, scale=(1, 1.12, 1))
    for x, y, zz, s in ((0, 0.15, 1.78, 0.7), (0.62, -0.35, 1.48, 0.5), (-0.62, -0.35, 1.48, 0.5),
                         (0.62, 0.7, 1.48, 0.5), (-0.62, 0.7, 1.48, 0.5)):
        n = Vector((x * 0.9, (y - 0.15) * 0.9, 1.0)).normalized()
        m.ball("Plate", (s, s, 0.2), (x, y, zz), seg=6, ring=4, rot=n.to_track_quat("Z", "Y").to_euler())
    m.ball("Skin", (1.15, 1.15, 1.05), (0, -1.55, 1.3), seg=16, ring=10)
    eyes(m, 1.45, -2.03, dx=0.23, s=0.5)
    smile(m, 1.12, -2.05, w=0.18, r=0.04)
    m.torus("Accent", 0.5, 0.08, (0, -1.55, 1.62), rot=(-0.15, 0, 0), maj=18, mn=5)
    for sx in (-1, 1):
        m.ball("Skin", (0.55, 0.75, 0.28), (sx * 1.15, -0.65, 0.5), seg=10, ring=6, rot=(0, 0, sx * 0.5))
        m.ball("Skin", (0.5, 0.6, 0.26), (sx * 1.0, 1.05, 0.48), seg=10, ring=6, rot=(0, 0, -sx * 0.5))
    m.cone("Skin", 0.18, 0.5, (0, 1.55, 0.6), rot=(-PI / 2 + 0.3, 0, 0), verts=8)


def jelly_bow(m):
    """Água-viva Gelatina: sino de gelatina com laço e tentáculos ondulados."""
    m.lathe("Body", [(0, 3.15), (0.6, 3.1), (1.0, 2.9), (1.27, 2.52), (1.36, 2.05), (1.3, 1.78), (1.05, 1.72), (0, 1.82)],
            steps=20)
    m.torus("Frill", 1.22, 0.15, (0, 0, 1.78), maj=20, mn=6)
    for k in range(6):
        a = (k + 0.5) / 6 * math.tau
        r0 = 0.75
        path = [((r0 - 0.06 * i) * math.cos(a) + 0.12 * math.sin(i * 1.4 + k) * math.cos(a + PI / 2),
                 (r0 - 0.06 * i) * math.sin(a) + 0.12 * math.sin(i * 1.4 + k) * math.sin(a + PI / 2),
                 1.75 - 0.22 * i) for i in range(7)]
        prof = [(math.cos(j / 5 * math.tau) * 0.14, math.sin(j / 5 * math.tau) * 0.14) for j in range(5)]
        m.sweep("Frill", path, prof, scales=[1.0 - 0.1 * i for i in range(7)])
    for x, y, z, s in ((0.55, 0.3, 2.95, 0.3), (-0.7, 0.45, 2.75, 0.25), (0.15, 0.75, 2.9, 0.22)):
        m.ball("Accent", (s, s, s * 0.5), (x, y, z), seg=8, ring=5)
    eyes(m, 2.38, -1.24, dx=0.46, s=0.82)
    blush(m, 2.08, -1.27, dx=0.85)
    smile(m, 1.98, -1.29, w=0.2)
    # laço
    for sx in (-1, 1):
        m.cone("Bow", 0.32, 0.6, (sx * 0.32, -0.3, 3.15), rot=(0, sx * -PI / 2, 0), verts=8)
    m.ball("Bow", 0.3, (0, -0.3, 3.15), seg=10, ring=6)


def narwhal_xmas(m):
    """Narval Natalino (LIMITADO): chifre de bengala doce e gorro de Natal."""
    body = m.lathe("Body", [(0, -1.8), (0.3, -1.6), (0.62, -1.1), (1.05, -0.3), (1.2, 0.5), (1.02, 1.15), (0.62, 1.52),
                            (0, 1.62)], loc=(0, 0, 1.3), rot=(PI / 2, 0, 0), steps=18, scale=(1.0, 1.0, 0.95))
    m.ball("Belly", (1.55, 2.4, 1.0), (0, -0.4, 0.95), seg=16, ring=8)
    m.prism("Body", [(-0.15, 1.55), (-1.05, 2.0), (-0.9, 2.45), (0, 2.1), (0.9, 2.45), (1.05, 2.0), (0.15, 1.55)],
            1.12, 1.3, bevel=0.07)
    for sx in (-1, 1):
        m.ball("Body", (0.9, 0.5, 0.15), (sx * 1.08, -0.2, 0.9), seg=10, ring=6, rot=(0, sx * 0.45, 0))
    # chifre listrado
    base = Vector((0, -1.25, 2.1))
    d = Vector((0, -0.55, 0.84)).normalized()
    L = 1.75
    m.cone("White", 0.2, L, tuple(base + d * L / 2), rot=d.to_track_quat("Z", "Y").to_euler(), verts=10)
    side = Vector((1, 0, 0))
    up = d.cross(side).normalized()
    pts = []
    for i in range(29):
        t = i / 28
        rr = 0.2 * (1 - t) + 0.015
        ang = t * 3.5 * math.tau
        pts.append(tuple(base + d * (L * t) + (side * math.cos(ang) + up * math.sin(ang)) * rr))
    m.tube("Red", pts[:-2], 0.05, res=4)
    eyes(m, 1.52, m.front_y(body, 0.47, 1.52) + 0.04, dx=0.47, s=0.72)
    blush(m, 1.2, -1.45, dx=0.78)
    smile(m, 1.12, -1.55, w=0.2)
    # gorro
    m.lathe("Red", [(0.72, 0.0), (0.6, 0.4), (0.36, 0.88), (0.12, 1.25), (0.0, 1.35)], loc=(0, -0.15, 2.18),
            rot=(-0.55, 0, 0), steps=16)
    m.torus("White", 0.72, 0.17, (0, -0.15, 2.2), rot=(-0.55, 0, 0), maj=18, mn=6)
    tip = Vector((0, -0.15, 2.18)) + Vector((0, math.sin(0.55), math.cos(0.55))) * 1.35
    m.ball("White", 0.42, tuple(tip), seg=10, ring=6)
    for p in ((1.3, -0.9, 2.8), (-1.35, -0.2, 2.5), (1.1, 1.0, 2.4)):
        m.ball("Glow", (0.16, 0.16, 0.16), p, seg=6, ring=4)


BUILDERS = [
    ("Pet_CoolFish", fish_sunglasses),
    ("Pet_DuckFloat", duck_float),
    ("Pet_DJOctopus", octopus_dj),
    ("Pet_CapShark", shark_cap),
    ("Pet_GrumpyPuffer", puffer_angry),
    ("Pet_SnorkelCrab", crab_snorkel),
    ("Pet_SurfTurtle", turtle_surf),
    ("Pet_JellyBow", jelly_bow),
    ("Pet_XmasNarwhal", narwhal_xmas),
]

DARK, WHITE, PINK = (38, 34, 52), (255, 255, 255), (255, 135, 165)
COLORS = {
    "*": {"Dark": DARK, "White": WHITE, "Pink": PINK, "Glow": (90, 240, 255)},
    "Pet_CoolFish": {"Body": (255, 145, 45), "Belly": (255, 228, 175), "Fin": (255, 95, 70), "Lens": (25, 25, 38),
                     "Frame": (25, 25, 38), "Pink": (255, 95, 140)},
    "Pet_DuckFloat": {"Body": (255, 214, 50), "Accent": (255, 80, 80), "Beak": (255, 140, 30)},
    "Pet_DJOctopus": {"Body": (170, 110, 245), "Deck": (60, 64, 84), "Glow": (60, 255, 220)},
    "Pet_CapShark": {"Body": (110, 160, 215), "Belly": (240, 246, 255), "Cap": (235, 60, 60), "Accent": (255, 220, 60)},
    "Pet_GrumpyPuffer": {"Body": (255, 205, 70), "Belly": (255, 242, 200), "Spike": (255, 250, 235), "Fin": (255, 150, 50),
                         "Pink": (255, 120, 90)},
    "Pet_SnorkelCrab": {"Body": (245, 80, 60), "Legs": (225, 65, 50), "Mask": (40, 200, 190), "Glass": (190, 240, 255),
                        "Accent": (190, 240, 60)},
    "Pet_SurfTurtle": {"Board": (250, 250, 245), "Accent": (255, 90, 80), "Shell": (70, 175, 90), "Rim": (200, 230, 110),
                       "Plate": (50, 140, 75), "Skin": (150, 220, 120)},
    "Pet_JellyBow": {"Body": (255, 150, 210), "Frill": (255, 195, 235), "Accent": (255, 225, 245), "Bow": (255, 215, 60)},
    "Pet_XmasNarwhal": {"Body": (150, 195, 240), "Belly": (240, 248, 255), "Red": (225, 40, 55), "White": WHITE,
                        "Glow": (255, 220, 90)},
}

LABELS = {
    "Pet_CoolFish": "Peixe de Óculos", "Pet_DuckFloat": "Pato-Boia", "Pet_DJOctopus": "Polvo DJ",
    "Pet_CapShark": "Tubarãozinho de Boné", "Pet_GrumpyPuffer": "Baiacu Bravo", "Pet_SnorkelCrab": "Siri Mergulhador",
    "Pet_SurfTurtle": "Tartaruga Surfista", "Pet_JellyBow": "Água-viva Gelatina", "Pet_XmasNarwhal": "Narval Natalino (LIMITADO)",
}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "pets", "Aspire o Oceano · pets", labels=LABELS, rows=2, yaw=-25, view=(0.3, -1.0, 0.75))
