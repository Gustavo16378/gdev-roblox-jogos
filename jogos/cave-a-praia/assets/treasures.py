# Tesouros enterrados: 3 baús (madeira, prata, ouro), 4 fósseis e 4 conchas/joias raras.
# Origem no chão no centro, frente = -Y.
# Baús: a tampa sai separada (papéis Lid e LidBand) pra o jogo abrir girando na dobradiça, que fica
#   no eixo X em y = +0.85, z = 1.3 (topo de trás da caixa).
#   python3 treasures.py render <pasta>   ->  CAP_chests.png, CAP_fossils.png, CAP_shells.png
#   python3 treasures.py export <arquivo.fbx>
import math, sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, render_sheet, export_fbx  # noqa: E402

R90 = math.pi / 2
W, DEP, HB = 2.6, 1.7, 1.3  # largura, fundura e altura da caixa


def _chest_base(m, lid_r=0.85, plank=False, corners=False):
    m.box("Body", (W, DEP, HB), (0, 0, HB / 2), 0.12)
    # tampa: meio cilindro deitado no X
    half = [(lid_r * math.cos(a), HB + lid_r * 0.75 * math.sin(a)) for a in [i / 10 * math.pi for i in range(11)]]
    m.extrude_x("Lid", half, -W / 2, W / 2, bevel=0.08)
    for x in (-0.85, 0.85):
        m.box("Band", (0.24, DEP + 0.08, HB + 0.02), (x, 0, HB / 2), 0.05)
        ring = [((lid_r + 0.05) * math.cos(a), HB + (lid_r * 0.75 + 0.05) * math.sin(a)) for a in [i / 10 * math.pi for i in range(11)]]
        m.extrude_x("LidBand", ring + [(0, HB)], x - 0.12, x + 0.12, bevel=0.03)
    m.box("Band", (W + 0.06, DEP + 0.06, 0.18), (0, 0, 0.09), 0.05)
    if plank:
        for z in (0.45, 0.85):
            m.box("Band", (W + 0.02, 0.06, 0.05), (0, -DEP / 2 - 0.01, z), 0.02)
    if corners:
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.box("Band", (0.3, 0.3, HB + 0.04), (sx * (W / 2 - 0.1), sy * (DEP / 2 - 0.1), HB / 2), 0.08)
    # fechadura na frente
    m.box("Lock", (0.5, 0.18, 0.6), (0, -DEP / 2 - 0.06, HB - 0.05), 0.08)
    m.cyl("Dark", 0.07, 0.1, (0, -DEP / 2 - 0.16, HB - 0.02), rot=(R90, 0, 0), bevel=0.0, verts=8)
    m.box("Dark", (0.06, 0.08, 0.16), (0, -DEP / 2 - 0.16, HB - 0.14), 0.0)


def chest_wood(m):
    _chest_base(m, plank=True)


def chest_silver(m):
    _chest_base(m, corners=True)
    for x in (-0.85, 0.85):
        for z in (0.35, 0.95):
            m.ball("Lock", (0.12, 0.08, 0.12), (x, -DEP / 2 - 0.06, z), 8, 6)
    m.ball("Gem", (0.22, 0.12, 0.22), (0, -DEP / 2 - 0.16, HB + 0.15), 8, 6)


def chest_gold(m):
    _chest_base(m, corners=True)
    # coroinha no topo da tampa e joias
    zt = HB + 0.85 * 0.75
    for k in range(5):
        x = -0.6 + k * 0.3
        m.cyl("LidBand", 0.1, 0.35 if k % 2 == 0 else 0.25, (x, 0, zt + 0.12), bevel=0.0, verts=4, r2=0.02)
    m.box("LidBand", (1.4, 0.3, 0.12), (0, 0, zt - 0.02), 0.04)
    m.ico("Gem", (0.42, 0.24, 0.42), (0, -0.62, HB + 0.42), sub=1)
    for x in (-0.85, 0.85):
        m.ico("Gem", (0.18, 0.12, 0.18), (x, -DEP / 2 - 0.05, HB * 0.5), sub=1)
    # moedas espalhadas em volta
    rnd = random.Random(4)
    for k in range(9):
        a = rnd.uniform(-math.pi * 0.95, -math.pi * 0.05)
        r = rnd.uniform(1.25, 1.75)
        x, y = r * math.cos(a) * 1.1, r * math.sin(a) * 0.75
        tilt = rnd.uniform(-0.4, 0.4)
        m.cyl("Coin", 0.22, 0.06, (x, y, 0.04 + (k % 3) * 0.06), rot=(tilt, rnd.uniform(-0.3, 0.3), 0), bevel=0.02, verts=12)


# ---------------------------------------------------------------- fósseis

def ammonite(m):
    # concha espiral (amonite) em pé sobre uma laje de pedra
    m.ico("Stone", (2.4, 1.4, 0.5), (0, 0, 0.22), sub=1, jitter=0.12, seed=2)
    pts = []
    n = 46
    for i in range(n + 1):
        t = i / n
        a = t * 2.3 * math.tau
        r = 0.12 * math.exp(t * 2.1)
        pts.append((r * math.cos(a), -0.05, 1.25 + r * math.sin(a)))
    rads = [0.05 + 0.32 * (i / n) ** 1.6 for i in range(n + 1)]
    # tubo com raio crescente: um anel por ponto
    from mathutils import Vector
    rings = []
    P = [Vector(p) for p in pts]
    for i, p in enumerate(P):
        d = (P[min(i + 1, n)] - P[max(i - 1, 0)]).normalized()
        x = Vector((0, 1, 0))
        y = d.cross(x).normalized()
        rr = rads[i]
        rings.append([p + (x * math.cos(b) * 0.85 + y * math.sin(b)) * rr for b in [k / 10 * math.tau for k in range(10)]])
    m.loft("Bone", rings, sharp=70)
    for i in range(8, n, 3):  # costelas
        p = P[i]
        d = (P[min(i + 1, n)] - P[i - 1]).normalized()
        o = m.torus("Bone", rads[i] * 0.98, 0.035 + rads[i] * 0.06, tuple(p), maj=10, mn=4)
        o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()


def skull(m):
    # caveira de dinossauro desenho: crânio, focinho, buracos dos olhos, dentes e mandíbula
    m.box("Bone", (1.5, 1.6, 1.3), (0, 0.45, 1.3), 0.4, segs=3)
    m.box("Bone", (1.1, 1.6, 0.8), (0, -0.75, 1.15), 0.3, segs=3)
    m.box("Bone", (1.0, 1.9, 0.35), (0, -0.4, 0.42), 0.15)  # mandíbula
    m.box("Bone", (0.5, 0.4, 0.6), (0.62, 0.7, 0.7), 0.15)
    m.box("Bone", (0.5, 0.4, 0.6), (-0.62, 0.7, 0.7), 0.15)
    for s in (-1, 1):
        m.ball("Dark", (0.42, 0.5, 0.5), (s * 0.62, 0.1, 1.55), 10, 8)
        m.ball("Dark", (0.14, 0.12, 0.1), (s * 0.22, -1.52, 1.35), 8, 6)  # narinas
        m.ball("Dark", (0.3, 0.6, 0.35), (s * 0.55, 0.85, 1.25), 8, 6)
    for k in range(6):
        y = -1.35 + k * 0.28
        for s in (-1, 1):
            m.cyl("Bone", 0.08, 0.3, (s * 0.46, y, 0.76), rot=(math.pi, 0, 0), bevel=0.0, verts=6, r2=0.01)
    m.ico("Stone", (2.6, 3.0, 0.4), (0, -0.2, 0.15), sub=1, jitter=0.12, seed=5)


def bone(m):
    # ossão de desenho deitado, com uma ponta pra cima
    m.cyl("Bone", 0.32, 2.6, (0, 0, 0.45), rot=(0, R90, 0.15), bevel=0.05, verts=14)
    for s in (-1, 1):
        x = s * 1.3
        y = s * 0.2
        for dy in (-0.32, 0.32):
            m.ball("Bone", (0.72, 0.72, 0.72), (x + s * 0.12, y + dy, 0.45), 14, 10)
    m.ico("Stone", (0.5, 0.4, 0.3), (0.5, -0.9, 0.12), sub=1, jitter=0.2, seed=1)
    m.ico("Stone", (0.4, 0.35, 0.25), (-0.9, 0.9, 0.1), sub=1, jitter=0.2, seed=3)


def trilobite(m):
    # trilobita em relevo numa pedra
    m.ico("Stone", (2.6, 3.0, 0.7), (0, 0, 0.32), sub=2, jitter=0.06, seed=8)
    z = 0.62
    m.ball("Bone", (1.5, 0.9, 0.5), (0, -0.85, z), 14, 8)  # cabeça (meia lua)
    for s in (-1, 1):
        m.ball("Dark", (0.2, 0.2, 0.15), (s * 0.35, -0.95, z + 0.22), 8, 6)
    for k in range(7):
        w = 1.25 - k * 0.11
        m.box("Bone", (w, 0.26, 0.28), (0, -0.4 + k * 0.24, z + 0.02), 0.11)
    m.ball("Bone", (0.5, 0.5, 0.26), (0, 1.35, z), 10, 6)
    m.box("Bone", (0.28, 2.0, 0.34), (0, 0.4, z + 0.12), 0.12)  # espinha do meio


# ---------------------------------------------------------------- conchas e joias

def scallop(m):
    # vieira em leque, em pé, com nervuras
    def fn(u, v):
        th = math.radians(-75 + 150 * u)
        r = 0.05 + 1.25 * v
        rib = 0.07 * abs(math.sin(u * math.pi * 9)) * v
        bulge = 0.45 * math.sin(v * math.pi * 0.85) * math.cos(th * 0.8)
        return (r * math.sin(th), -bulge - rib, 0.25 + r * math.cos(th))
    m.sheet("Shell", fn, 36, 8, thick=0.07)
    # orelhinhas da dobradiça
    m.side("Shell", [(-0.42, 0.08), (0.42, 0.08), (0.28, 0.45), (-0.28, 0.45)], 0.12, loc=(0, 0, 0.12), bevel=0.03)
    m.ball("Pearl", (0.34, 0.34, 0.34), (0.55, -0.6, 0.18), 12, 8)
    m.ico("Sand", (1.5, 0.9, 0.2), (0, 0.05, 0.06), sub=1, jitter=0.15, seed=2)


def conch(m):
    # concha caracol deitada: fuso girado (ponta da espiral pra +X), rosca subindo a ponta, boca rosa
    prof = [(0.0, -1.45), (0.14, -1.3), (0.3, -0.9), (0.62, -0.45), (0.78, -0.1), (0.74, 0.15), (0.55, 0.45),
            (0.38, 0.8), (0.22, 1.1), (0.08, 1.35), (0.0, 1.45)]
    zc = 0.78
    o = m.lathe("Shell", prof, steps=18, sharp=50)
    o.rotation_euler = (0, -R90, 0)
    o.location = (0, 0, zc)
    o.scale = (-1, 1, 1)  # o giro manda z do perfil pra -X: espelha pra ponta da espiral ficar em +X

    def rad(x):
        zz = x  # depois do espelho, x = z do perfil
        for (r1, z1), (r2, z2) in zip(prof, prof[1:]):
            if z1 <= zz <= z2:
                return r1 + (r2 - r1) * (zz - z1) / (z2 - z1)
        return 0.0
    pts = []
    n = 60
    for i in range(n + 1):
        t = i / n
        x = 0.05 + t * 1.3
        a = t * 4.5 * math.tau
        r = rad(x) + 0.03
        pts.append((x, r * math.cos(a), zc + r * math.sin(a)))
    m.tube("Shell", pts, 0.07, verts=6, r_end=0.02)
    for k in range(6):  # botões no ombro
        a = math.radians(30 + 120 * k / 5)
        m.cyl("Shell", 0.13, 0.4, (0.0, 0.8 * math.cos(a), zc + 0.8 * math.sin(a)), rot=(-(a - R90), 0, 0), bevel=0.0, verts=6, r2=0.02)

    # boca rosa aberta de lado (frente)
    m.ball("Inner", (1.5, 0.35, 0.75), (-0.4, -0.66, zc - 0.08), 14, 8, rot=(0, math.radians(8), 0))


def pearl(m):
    # ostra aberta com pérola grande
    def bottom(u, v):
        a = u * math.tau
        r = 1.1 * v
        return (r * math.cos(a) * 1.1, r * math.sin(a), 0.3 - 0.28 * (1 - v * v) + 0.05 * math.sin(a * 9) * v)
    m.sheet("Shell", bottom, 28, 6, thick=0.1)
    def top(u, v):
        a = u * math.tau
        r = 1.05 * v
        x, y, z = r * math.cos(a) * 1.1, r * math.sin(a), 0.3 * (1 - v * v) + 0.04 * math.sin(a * 9) * v
        # gira em volta da dobradiça (atrás, y=+1) pra abrir
        ang = math.radians(55)
        yy = y - 1.0
        return (x, 1.0 + yy * math.cos(ang) + z * math.sin(ang), 0.35 - yy * math.sin(ang) + z * math.cos(ang))
    m.sheet("Shell", top, 28, 6, thick=0.1)
    m.ball("Inner", (1.7, 1.5, 0.2), (0, 0, 0.12), 16, 8)
    m.ball("Pearl", (0.85, 0.85, 0.85), (0, 0.05, 0.55), 16, 12)


def diamond(m):
    # joia lapidada (brilhante) sobre um pedestal de pedra
    m.ico("Stone", (1.6, 1.6, 0.6), (0, 0, 0.25), sub=1, jitter=0.12, seed=6)
    z = 0.55
    prof = [(0.0, z), (0.95, z + 0.9), (1.0, z + 1.0), (0.65, z + 1.38), (0.0, z + 1.38)]
    o = m.lathe("Gem", prof, steps=8, sharp=5)
    o.rotation_euler = (0, 0, math.pi / 8)
    for p in o.data.polygons:
        p.use_smooth = False
    for k in range(4):
        a = k / 4 * math.tau + 0.4
        m.ico("Gem", (0.3, 0.3, 0.55), (1.0 * math.cos(a), 1.0 * math.sin(a) * 0.6, 0.6), sub=0, rot=(0.3, 0.2, a))


CHESTS = [("Chest_Wood", chest_wood), ("Chest_Silver", chest_silver), ("Chest_Gold", chest_gold)]
FOSSILS = [("Fossil_Ammonite", ammonite), ("Fossil_Skull", skull), ("Fossil_Bone", bone), ("Fossil_Trilobite", trilobite)]
SHELLS = [("Shell_Scallop", scallop), ("Shell_Conch", conch), ("Gem_Pearl", pearl), ("Gem_Diamond", diamond)]
BUILDERS = CHESTS + FOSSILS + SHELLS

COLORS = {
    "*": {"Dark": (44, 40, 52), "Stone": (150, 132, 112), "Bone": (246, 232, 200), "Sand": (240, 214, 150),
          "Pearl": (250, 246, 255), "Gem": (90, 230, 255), "Coin": (255, 205, 50)},
    "Chest_Wood": {"Body": (176, 112, 62), "Lid": (196, 128, 70), "Band": (88, 84, 96), "LidBand": (88, 84, 96), "Lock": (255, 200, 60)},
    "Chest_Silver": {"Body": (200, 210, 226), "Lid": (218, 226, 240), "Band": (110, 122, 150), "LidBand": (110, 122, 150),
                     "Lock": (140, 150, 175), "Gem": (80, 160, 255)},
    "Chest_Gold": {"Body": (255, 196, 40), "Lid": (255, 214, 70), "Band": (200, 50, 80), "LidBand": (200, 50, 80),
                   "Lock": (255, 240, 160), "Gem": (90, 240, 200)},
    "Fossil_Skull": {"Stone": (196, 160, 110)},
    "Shell_Scallop": {"Shell": (255, 150, 160)},
    "Shell_Conch": {"Shell": (255, 214, 170), "Inner": (255, 130, 160)},
    "Gem_Pearl": {"Shell": (150, 140, 180), "Inner": (255, 196, 210)},
    "Gem_Diamond": {"Gem": (120, 220, 255), "Stone": (110, 100, 130)},
}

if __name__ == "__main__":
    args = sys.argv[1:]
    if args[0] == "render":
        os.makedirs(args[1], exist_ok=True)
        render_sheet(CHESTS, COLORS, os.path.join(args[1], "CAP_chests.png"), "Baús enterrados  ·  madeira, prata e ouro", cols=3,
                     tile=(520, 400))
        render_sheet(FOSSILS, COLORS, os.path.join(args[1], "CAP_fossils.png"), "Fósseis", cols=4)
        render_sheet(SHELLS, COLORS, os.path.join(args[1], "CAP_shells.png"), "Conchas e joias raras", cols=4)
    elif args[0] == "export":
        export_fbx(BUILDERS, args[1])
