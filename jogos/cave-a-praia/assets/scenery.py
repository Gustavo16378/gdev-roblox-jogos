# Kit de cenário dos 5 mundos do Cave a Praia. Origem no chão no centro, frente = -Y, 1 unidade = 1 stud.
# Cada modelo abaixo de 5 mil triângulos. Papéis pintados no jogo (COLORS / colors.json).
#   Praia Tropical (pegada brasileira, sem marca): Beach_Kiosk (quiosque de venda: papel Sign = placa
#     grande pro SurfaceGui do jogo escrever SELL/VENDER, frente -Y), Beach_Umbrella, Beach_Palm,
#     Beach_Chair, Beach_Boardwalk (calçadão de ondas preto e branco, placa 16x16 que emenda
#     repetindo), Beach_SandCastle.
#   Deserto: Desert_Saguaro, Desert_PricklyPear, Desert_RuinColumn, Desert_RuinArch, Desert_Rock.
#   Gelo: Ice_Pine, Ice_Crystals, Ice_Igloo, Ice_Rock, Ice_Snowman.
#   Vulcão: Volcano_Mini, Volcano_LavaRock, Volcano_Obsidian, Volcano_DeadTree, Volcano_LavaPool.
#   Lua: Moon_Crater, Moon_Rocks, Moon_Rover, Moon_Dome, Moon_Dish.
#   python3 scenery.py render <pasta>   ->  CAP_world_beach.png ... CAP_world_moon.png
#   python3 scenery.py export <arquivo.fbx>
import math, sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, render_sheet, export_fbx  # noqa: E402
from mathutils import Vector, Euler  # noqa: E402

R90 = math.pi / 2


# ================================================================ PRAIA

def kiosk(m):
    # deque de madeira
    m.box("Wood", (10, 8, 0.5), (0, 0, 0.25), 0.12)
    for k in range(9):
        m.box("WoodDark", (0.08, 8.02, 0.06), (-4.4 + k * 1.1, 0, 0.5), 0.0)
    # balcão em L na frente com tampo
    m.box("Wall", (7.5, 1.2, 2.6), (0, -2.6, 1.8), 0.15)
    m.box("Wood", (8.0, 1.6, 0.25), (0, -2.6, 3.2), 0.08)
    for k in range(5):  # ripas de madeira na frente do balcão
        m.box("WoodDark", (0.12, 0.08, 2.3), (-3.0 + k * 1.5, -3.22, 1.8), 0.03)
    m.box("Accent", (7.52, 0.1, 0.35), (0, -3.22, 0.8), 0.03)
    # postes e telhado de palha em duas camadas
    for x in (-4.2, 4.2):
        for y in (-3.2, 3.2):
            m.cyl("Wood", 0.22, 6.0, (x, y, 3.5), bevel=0.05, verts=8)
    m.box("Wood", (9.2, 7.2, 0.3), (0, 0, 6.5), 0.08)
    m.cyl("Straw", 7.2, 2.4, (0, 0, 7.75), bevel=0.15, verts=8, r2=1.6)
    m.cyl("Straw", 2.6, 2.0, (0, 0, 9.4), bevel=0.15, verts=8, r2=0.2)
    m.cyl("StrawDark", 7.25, 0.35, (0, 0, 6.65), bevel=0.08, verts=8, r2=7.0)
    # placa grande em cima do telhado, de frente (área lisa Sign pro texto do jogo)
    for x in (-3.0, 3.0):
        m.cyl("Wood", 0.18, 2.6, (x, -3.6, 8.6), bevel=0.04, verts=8)
    m.box("Accent", (8.6, 0.5, 3.0), (0, -3.85, 10.2), 0.2)
    m.box("Sign", (8.0, 0.2, 2.4), (0, -4.12, 10.2), 0.08)
    for x in (-4.3, 4.3):
        m.ball("Accent", (0.55, 0.55, 0.55), (x, -3.85, 11.7), 8, 6)
    # cocos e copos no balcão, cardápio de lado
    for k, x in enumerate((-2.8, -2.2, 2.4)):
        m.ball("Coconut", (0.65, 0.65, 0.62), (x, -2.6, 3.62), 10, 8)
        m.cyl("Leaf", 0.04, 0.6, (x + 0.1, -2.6, 4.05), rot=(0, 0.3, 0), bevel=0.0, verts=4)
    for x in (0.6, 1.0, 1.4):
        m.cyl("Cup", 0.18, 0.45, (x, -2.6, 3.55), bevel=0.02, verts=10, r2=0.22)
    m.box("Sign", (1.6, 0.12, 2.0), (4.6, -3.6, 1.4), 0.05)
    m.box("Wood", (1.8, 0.1, 2.2), (4.6, -3.55, 1.4), 0.04)
    m.bar("Wood", (4.6, -3.4, 0.5), (4.6, -3.0, 2.3), 0.06, verts=6)
    # geladeira/freezer atrás
    m.box("Wall", (2.2, 1.4, 2.4), (-2.5, 2.6, 1.7), 0.15)
    m.box("Accent", (2.0, 0.08, 0.2), (-2.5, 1.88, 2.5), 0.03)


def umbrella(m):
    m.cyl("Pole", 0.09, 6.0, (0, 0, 3.0), bevel=0.02, verts=8)
    n = 10
    for k in range(n):
        a0, a1 = k / n * math.tau, (k + 1) / n * math.tau
        role = "Canopy" if k % 2 == 0 else "Accent"
        # gomo do guarda-sol (folha com espessura), cores alternadas
        def fn(u, v, a0=a0, a1=a1):
            r = 0.05 + 3.3 * v
            a = a0 + (a1 - a0) * u
            return (r * math.cos(a), r * math.sin(a), 5.7 - 1.1 * v ** 1.4 + 0.18 * math.sin(u * math.pi) * v)
        m.sheet(role, fn, 3, 5, thick=0.06)
    for k in range(n):
        a = k / n * math.tau
        m.ball("Pole", (0.14, 0.14, 0.14), (3.32 * math.cos(a), 3.32 * math.sin(a), 4.6), 6, 4)
    m.ball("Pole", (0.3, 0.3, 0.3), (0, 0, 5.85), 8, 6)
    m.cyl("Pole", 0.35, 0.2, (0, 0, 0.1), bevel=0.05, verts=10)


def palm(m):
    rnd = random.Random(1)
    pts = [(0.25 * math.sin(t * 1.3) + 1.2 * t * t, 0.3 * t, 9.5 * t) for t in [i / 10 for i in range(11)]]
    # tronco com anéis: raio alterna gordinho/fininho
    from mathutils import Vector
    P = [Vector(p) for p in pts]
    fine = []
    for i in range(len(P) - 1):
        for f in (0.0, 0.5):
            fine.append(P[i].lerp(P[i + 1], f))
    fine.append(P[-1])
    for i in range(len(fine) - 1):
        r0 = 0.55 - 0.2 * i / len(fine)
        m.bar("Trunk" if i % 2 == 0 else "TrunkDark", fine[i], fine[i + 1], r0, verts=10, r2=r0 * 0.82)
    top = P[-1]
    for k in range(8):
        a = k / 8 * math.tau + rnd.uniform(-0.15, 0.15)
        ln = rnd.uniform(4.2, 5.2)
        droop = rnd.uniform(1.6, 2.4)

        def frond(u, v, a=a, ln=ln, droop=droop):
            s = u * ln
            w = 0.9 * math.sin(u * math.pi) ** 0.7 * (v - 0.5) * 2
            x = s
            z = 0.9 * s / ln - droop * (s / ln) ** 2 * 1.6
            # vinco no meio da folha
            z -= 0.18 * abs(w)
            ca, sa = math.cos(a), math.sin(a)
            return (top.x + x * ca - w * sa, top.y + x * sa + w * ca, top.z + 0.2 + z)
        m.sheet("Leaf", frond, 10, 2, thick=0.08)
    for k in range(4):
        a = k / 4 * math.tau + 0.5
        m.ball("Coconut", (0.6, 0.6, 0.62), (top.x + 0.42 * math.cos(a), top.y + 0.42 * math.sin(a), top.z - 0.25), 8, 6)
    m.ico("Sand", (2.2, 2.2, 0.5), (0, 0, 0.1), sub=1, jitter=0.1, seed=3)


def chair(m):
    # cadeira de praia dobrável com lona listrada
    for s in (-1, 1):
        x = s * 0.95
        m.bar("Frame", (x, -1.2, 0.0), (x, 0.9, 2.7), 0.07, verts=6)
        m.bar("Frame", (x, 1.0, 0.0), (x, -0.9, 1.3), 0.07, verts=6)
        m.bar("Frame", (x, -0.9, 1.3), (x, 0.0, 1.3), 0.06, verts=6)  # braço
        m.box("Wood", (0.25, 1.1, 0.1), (x, -0.45, 1.38), 0.04)
    m.bar("Frame", (-0.95, -1.15, 0.05), (0.95, -1.15, 0.05), 0.06, verts=6)
    m.bar("Frame", (-0.95, 0.88, 2.65), (0.95, 0.88, 2.65), 0.06, verts=6)
    n = 5
    for k in range(n):
        x0, x1 = -0.9 + 1.8 * k / n, -0.9 + 1.8 * (k + 1) / n
        role = "Cloth" if k % 2 == 0 else "Accent"

        def fn(u, v, x0=x0, x1=x1):
            # do assento (frente, baixo) até o encosto (trás, alto), com barriga
            y = -0.95 + 1.8 * v
            z = 0.75 + 1.85 * v ** 1.6 - 0.25 * math.sin(v * math.pi)
            return (x0 + (x1 - x0) * u, y, z)
        m.sheet(role, fn, 1, 8, thick=0.05)


def boardwalk(m):
    # placa de 16x16 studs do calçadão de ondas: listras onduladas que emendam ao repetir
    S, n, A, L = 16.0, 8, 0.75, 8.0
    w = S / n
    steps = 32

    def curve(k):
        return [(-S / 2 + S * i / steps, -S / 2 + k * w + A * math.sin(2 * math.pi * (S * i / steps) / L)) for i in range(steps + 1)]
    for k in range(n):
        lo, hi = curve(k), curve(k + 1)
        poly = []
        for x, y in lo:
            poly.append((x, max(-S / 2, min(S / 2, y))))
        for x, y in reversed(hi):
            poly.append((x, max(-S / 2, min(S / 2, y))))
        # limpa pontos repetidos (onde a onda bate na borda)
        clean = [poly[0]]
        for p in poly[1:]:
            if abs(p[0] - clean[-1][0]) + abs(p[1] - clean[-1][1]) > 1e-4:
                clean.append(p)
        m.prism("Black" if k % 2 == 0 else "White", clean, 0.0, 0.2, bevel=0.0)
    # a primeira listra "vaza" da borda de baixo: completa a faixa de cima pra emendar
    top = curve(n)
    poly = [(x, min(S / 2, y)) for x, y in top] + [(S / 2, S / 2), (-S / 2, S / 2)]
    poly2 = [poly[0]]
    for p in poly[1:]:
        if abs(p[0] - poly2[-1][0]) + abs(p[1] - poly2[-1][1]) > 1e-4:
            poly2.append(p)
    m.prism("Black", poly2, 0.0, 0.2, bevel=0.0)


def sandcastle(m):
    m.box("Sand", (4.2, 4.2, 1.2), (0, 0, 0.6), 0.25)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 1.7, sy * 1.7
            m.cyl("Sand", 0.75, 2.6, (x, y, 1.3), bevel=0.1, verts=12, r2=0.68)
            for k in range(6):
                a = k / 6 * math.tau
                m.box("Sand", (0.32, 0.32, 0.35), (x + 0.58 * math.cos(a), y + 0.58 * math.sin(a), 2.75), 0.06, segs=1)
    m.cyl("Sand", 1.2, 3.2, (0, 0, 2.4), bevel=0.15, verts=14, r2=1.05)
    m.cyl("SandDark", 1.25, 0.25, (0, 0, 4.1), bevel=0.06, verts=14)
    m.cyl("Sand", 0.65, 1.4, (0, 0, 4.9), bevel=0.1, verts=12, r2=0.5)
    m.box("SandDark", (0.9, 0.3, 1.2), (0, -1.15, 1.5), 0.3)  # portinha
    m.bar("Frame", (0, 0, 5.6), (0, 0, 7.0), 0.04, verts=6)
    m.side("Flag", [(0, 0), (1.0, -0.25), (0, -0.55)], 0.05, loc=(0.04, 0, 7.0), bevel=0.01)
    for k in range(5):
        a = k / 5 * math.tau + 0.3
        m.ball("Shell", (0.3, 0.12, 0.25), (1.2 * math.cos(a) * 1.12, 1.2 * math.sin(a) * 1.12, 2.0), 8, 4)


# ================================================================ DESERTO

def saguaro(m):
    def ribbed(r, h, z, x=0.0, y=0.0):
        o = m.lathe("Cactus", [(0, z), (r, z + 0.05), (r, z + h - r), (r * 0.7, z + h - r * 0.3), (0, z + h)], loc=(x, y, 0), steps=12,
                    sharp=180)
        for v in o.data.vertices:
            a = math.atan2(v.co.y, v.co.x)
            k = 0.88 + 0.12 * abs(math.cos(a * 6))
            v.co.x *= k
            v.co.y *= k
    ribbed(0.75, 7.5, 0)
    for s, z0, z1 in ((-1, 2.6, 5.4), (1, 3.6, 6.0)):
        m.tube("Cactus", [(0, 0, z0), (s * 1.4, 0, z0 - 0.1), (s * 1.8, 0, z0 + 0.5)], 0.45, verts=10)
        ribbed(0.45, z1 - z0 - 0.4, z0 + 0.4, x=s * 1.8)
    m.ball("Flower", (0.5, 0.5, 0.3), (0, 0, 7.5), 8, 6)
    m.ico("Sand", (2.4, 2.4, 0.5), (0, 0, 0.05), sub=1, jitter=0.12, seed=2)


def prickly(m):
    rnd = random.Random(4)
    pads = [((0, 0, 1.2), 0, 1.0), ((-0.9, 0.0, 2.5), -0.5, 0.8), ((0.85, 0.1, 2.7), 0.5, 0.85), ((0.1, 0, 3.4), 0.05, 0.7),
            ((1.5, -0.1, 3.8), 0.9, 0.55), ((-1.6, 0.1, 3.5), -1.0, 0.5)]
    for (x, y, z), tilt, s in pads:
        m.ball("Cactus", (1.5 * s, 0.45 * s, 1.9 * s), (x, y, z), 14, 8, rot=(0, tilt, 0))
        for k in range(4):
            m.ball("Spot", (0.08, 0.06, 0.08), (x + rnd.uniform(-0.4, 0.4) * s, y - 0.23 * s, z + rnd.uniform(-0.5, 0.5) * s), 6, 4)
    for (x, y, z) in ((0.1, 0, 4.15), (1.85, -0.1, 4.35), (-0.95, 0, 3.25)):
        m.ball("Flower", (0.35, 0.35, 0.3), (x, y, z), 8, 6)
    m.ico("Sand", (2.6, 2.0, 0.5), (0, 0, 0.05), sub=1, jitter=0.12, seed=4)


def ruin_column(m):
    m.box("Stone", (2.6, 2.6, 0.7), (0, 0, 0.35), 0.1)
    m.box("Stone", (2.2, 2.2, 0.4), (0, 0, 0.9), 0.08)
    o = m.cyl("Stone", 0.85, 5.5, (0, 0, 3.8), bevel=0.05, verts=16)
    # topo quebrado: corta torto com vértices de cima em alturas diferentes
    rnd = random.Random(6)
    for v in o.data.vertices:
        if v.co.z > 6.0:
            v.co.z += -abs(math.sin(math.atan2(v.co.y, v.co.x) * 1.5)) * 1.1 + rnd.uniform(-0.05, 0.05)
    for k in range(8):  # caneluras
        a = k / 8 * math.tau
        m.box("StoneDark", (0.12, 0.12, 4.4), (0.84 * math.cos(a), 0.84 * math.sin(a), 3.4), 0.03)
    m.box("Stone", (1.1, 0.9, 0.8), (1.7, -1.2, 0.4), 0.15, rot=(0.2, 0.1, 0.5))  # pedaço caído
    m.ico("Sand", (3.8, 3.4, 0.6), (0, 0, 0.0), sub=1, jitter=0.1, seed=6)


def ruin_arch(m):
    for x in (-2.6, 2.6):
        m.box("Stone", (1.4, 1.4, 4.6), (x, 0, 2.3), 0.12)
        for z in (1.2, 2.4, 3.6):
            m.box("StoneDark", (1.44, 1.44, 0.08), (x, 0, z), 0.0)
    pts = []
    for i in range(9):
        a = math.pi * i / 8
        pts.append((3.3 * math.cos(a), 4.6 + 1.8 * math.sin(a)))
    inner = [(1.9 * math.cos(math.pi * i / 8), 4.6 + 1.3 * math.sin(math.pi * i / 8)) for i in range(9)]
    m.side("Stone", pts + list(reversed(inner)), 1.4, bevel=0.1)
    m.box("Stone", (1.0, 1.4, 0.8), (0, 0, 6.6), 0.1)  # pedra-chave
    m.box("Glyph", (0.5, 0.06, 0.5), (-2.6, -0.72, 3.0), 0.05)
    m.box("Glyph", (0.5, 0.06, 0.5), (2.6, -0.72, 3.0), 0.05)
    m.box("Stone", (1.2, 1.0, 0.7), (-1.0, -1.4, 0.35), 0.15, rot=(0, 0.2, 0.6))
    m.ico("Sand", (8.0, 3.4, 0.6), (0, 0, 0.0), sub=1, jitter=0.1, seed=7)


def desert_rock(m):
    m.ico("Rock", (4.5, 3.6, 3.0), (0, 0, 1.3), sub=1, jitter=0.18, seed=12)
    m.ico("Rock", (2.4, 2.2, 1.8), (2.4, -0.8, 0.8), sub=1, jitter=0.2, seed=13)
    m.ico("RockDark", (1.3, 1.2, 1.0), (-2.2, -1.2, 0.4), sub=1, jitter=0.2, seed=14)


# ================================================================ GELO

def ice_pine(m):
    m.cyl("Trunk", 0.38, 1.6, (0, 0, 0.8), bevel=0.05, verts=8)
    for k, (r, z) in enumerate(((2.6, 1.4), (2.1, 3.0), (1.55, 4.5), (1.0, 5.8))):
        m.cyl("Leaf", r, 2.2, (0, 0, z + 1.1), bevel=0.15, verts=8, r2=0.15)
        m.cyl("Snow", r * 0.75, 0.6, (0, 0, z + 1.55), bevel=0.15, verts=8, r2=r * 0.35)
    m.ball("Snow", (0.6, 0.6, 0.5), (0, 0, 7.1), 8, 6)
    m.ico("Snow", (3.4, 3.4, 0.4), (0, 0, 0.05), sub=1, jitter=0.12, seed=1)


def ice_crystals(m):
    rnd = random.Random(8)
    for k in range(7):
        a = k / 7 * math.tau + rnd.uniform(-0.3, 0.3)
        d = 0.0 if k == 0 else rnd.uniform(0.7, 1.3)
        h = 5.0 if k == 0 else rnd.uniform(1.8, 3.4)
        r = 0.75 if k == 0 else rnd.uniform(0.35, 0.55)
        tilt = 0.0 if k == 0 else 0.45
        o = m.lathe("Crystal" if k % 2 == 0 else "CrystalLight", [(0, 0), (r, 0.05), (r, h * 0.75), (0, h)], steps=6, sharp=10)
        o.location = (d * math.cos(a), d * math.sin(a), -0.2)
        o.rotation_euler = (-math.sin(a) * tilt, math.cos(a) * tilt, rnd.uniform(0, 1))
        for p in o.data.polygons:
            p.use_smooth = False
    m.ico("Snow", (3.4, 3.4, 0.5), (0, 0, 0.05), sub=1, jitter=0.12, seed=2)


def igloo(m):
    m.lathe("Snow", [(0, 3.3), (1.5, 3.0), (2.6, 2.1), (3.2, 1.0), (3.3, 0.0), (0, 0)], steps=24)
    for z in (0.75, 1.55, 2.3, 2.9):  # fileiras de blocos (frisos)
        r = 3.3 * math.sqrt(max(0, 1 - (z / 3.3) ** 2)) + 0.02
        m.torus("Ice", r, 0.06, (0, 0, z), maj=24, mn=4)
    # túnel de entrada
    half = [(1.15 * math.cos(a), 1.3 * math.sin(a)) for a in [i / 10 * math.pi for i in range(11)]]
    m.side("Snow", [(x, z) for x, z in half], 2.4, loc=(0, -3.3, 0), bevel=0.15)
    inner = [(0.75 * math.cos(a), 0.95 * math.sin(a)) for a in [i / 10 * math.pi for i in range(11)]]
    m.side("Dark", inner, 0.1, loc=(0, -4.5, 0), bevel=0.0)
    m.ico("Snow", (8.0, 8.0, 0.4), (0, -0.6, 0.0), sub=1, jitter=0.08, seed=3)


def ice_rock(m):
    m.ico("Rock", (4.2, 3.4, 2.8), (0, 0, 1.2), sub=1, jitter=0.18, seed=21)
    m.ico("Rock", (2.0, 1.8, 1.5), (2.3, 0.6, 0.6), sub=1, jitter=0.2, seed=22)
    m.lathe("Snow", [(0, 2.75), (1.0, 2.65), (1.7, 2.2), (1.5, 2.05), (0, 2.1)], loc=(-0.1, 0.0, 0), steps=10, scale=(1.1, 0.95, 1))
    m.ico("Ice", (1.1, 1.0, 1.6), (-1.9, -1.0, 0.6), sub=0, rot=(0.2, -0.3, 0))


def snowman(m):
    m.ball("Snow", (3.0, 3.0, 2.7), (0, 0, 1.3), 16, 10)
    m.ball("Snow", (2.2, 2.2, 2.0), (0, 0, 3.3), 16, 10)
    m.ball("Snow", (1.6, 1.6, 1.5), (0, 0, 4.85), 14, 8)
    for z in (1.6, 2.4, 3.3):
        m.ball("Dark", (0.2, 0.12, 0.2), (0, -(1.5 if z < 2 else 1.08 if z < 3 else 1.1), z), 6, 4)
    for s in (-1, 1):
        m.ball("Dark", (0.2, 0.12, 0.24), (s * 0.3, -0.72, 5.0), 6, 4)
    m.cyl("Carrot", 0.15, 0.8, (0, -1.1, 4.8), rot=(R90, 0, 0), bevel=0.0, verts=8, r2=0.01)
    m.torus("Scarf", 0.82, 0.2, (0, 0, 4.15), maj=16, mn=6)
    m.box("Scarf", (0.4, 0.15, 1.0), (0.5, -0.75, 3.7), 0.06, rot=(0, -0.2, 0))
    m.cyl("Hat", 0.9, 0.12, (0, 0, 5.55), bevel=0.04, verts=14)
    m.cyl("Hat", 0.6, 0.9, (0, 0, 6.05), bevel=0.06, verts=14)
    m.cyl("Scarf", 0.62, 0.18, (0, 0, 5.75), bevel=0.02, verts=14)
    for s in (-1, 1):
        m.tube("Twig", [(s * 1.0, 0, 3.5), (s * 1.8, 0, 4.1), (s * 2.1, 0, 4.6)], 0.07, verts=5, r_end=0.03)


# ================================================================ VULCÃO

def mini_volcano(m):
    o = m.lathe("Rock", [(0, 0), (6.0, 0), (5.0, 1.4), (3.6, 3.4), (2.4, 5.6), (1.9, 6.2), (1.5, 6.0), (1.0, 5.5), (0, 5.5)],
                steps=14, sharp=30)
    rnd = random.Random(31)
    for v in o.data.vertices:
        if 0.1 < v.co.z < 6.1:
            k = 1 + rnd.uniform(-0.07, 0.07)
            v.co.x *= k
            v.co.y *= k
    for p in o.data.polygons:
        p.use_smooth = False
    m.cyl("Glow", 1.55, 0.2, (0, 0, 5.75), bevel=0.0, verts=14)
    # rios de lava descendo
    for a in (-1.9, -1.1, 0.5, 2.6):
        pts = []
        for i in range(9):
            t = i / 8
            z = 6.0 - 5.9 * t
            r = 1.95 + (5.95 - 1.95) * (1 - z / 6.0) ** 0.9 * 1.0
            aa = a + 0.12 * math.sin(t * 7)
            pts.append((r * math.cos(aa), r * math.sin(aa), z + 0.05))
        m.tube("Glow", pts, 0.28, verts=6, r_end=0.42)
    m.ball("Smoke", (1.6, 1.6, 1.0), (0.2, 0.1, 7.2), 10, 6)
    m.ball("Smoke", (1.2, 1.2, 0.8), (0.9, 0.5, 8.0), 8, 6)


def lava_rock(m):
    m.ico("Rock", (3.6, 3.0, 2.6), (0, 0, 1.1), sub=1, jitter=0.2, seed=41)
    m.ico("RockDark", (1.8, 1.6, 1.4), (1.9, 0.8, 0.6), sub=1, jitter=0.2, seed=42)
    rnd = random.Random(43)
    for k in range(4):  # veios de lava saindo da pedra
        a = rnd.uniform(0, math.tau)
        pts = [((1.45 - 0.05 * i) * math.cos(a + i * 0.15), (1.2 - 0.05 * i) * math.sin(a + i * 0.15), 0.4 + i * 0.32) for i in range(5)]
        m.tube("Glow", pts, 0.09, verts=5)
    m.ico("Glow", (1.4, 1.0, 0.2), (-1.6, -1.2, 0.05), sub=1, jitter=0.15, seed=44)


def obsidian(m):
    rnd = random.Random(51)
    for k in range(6):
        a = k / 6 * math.tau + rnd.uniform(-0.3, 0.3)
        d = 0.0 if k == 0 else rnd.uniform(0.6, 1.1)
        h = 4.2 if k == 0 else rnd.uniform(1.6, 2.8)
        r = 0.7 if k == 0 else rnd.uniform(0.35, 0.5)
        o = m.lathe("Crystal", [(0, 0), (r, 0.05), (r * 0.9, h * 0.7), (0, h)], steps=5, sharp=10)
        o.location = (d * math.cos(a), d * math.sin(a), -0.1)
        o.rotation_euler = (-math.sin(a) * 0.4 * (k > 0), math.cos(a) * 0.4 * (k > 0), rnd.uniform(0, 1))
        for p in o.data.polygons:
            p.use_smooth = False
    m.ico("Glow", (0.9, 0.9, 0.5), (0, 0, 0.05), sub=1)
    m.ico("Rock", (3.2, 3.2, 0.6), (0, 0, 0.0), sub=1, jitter=0.15, seed=52)


def dead_tree(m):
    m.tube("Wood", [(0, 0, 0), (0.1, 0, 1.5), (-0.2, 0.1, 3.0), (0.1, 0, 4.2)], 0.45, verts=8, r_end=0.2)
    for (a, z, ln, up) in ((0.3, 2.4, 2.2, 1.2), (3.4, 3.0, 1.8, 1.0), (1.9, 3.6, 1.4, 1.2), (5.0, 1.8, 1.5, 0.5)):
        pts = [(0, 0, z), (ln * 0.5 * math.cos(a), ln * 0.5 * math.sin(a), z + up * 0.4), (ln * math.cos(a), ln * math.sin(a), z + up)]
        m.tube("Wood", pts, 0.18, verts=6, r_end=0.05)
    for k in range(3):
        a = k / 3 * math.tau
        m.tube("Wood", [(0, 0, 0.2), (0.7 * math.cos(a), 0.7 * math.sin(a), 0.05), (1.1 * math.cos(a), 1.1 * math.sin(a), -0.05)], 0.16,
               verts=6, r_end=0.06)
    for z in (1.0, 2.6):
        m.box("Glow", (0.06, 0.5, 0.06), (0.0, -0.4, z), 0.0, rot=(0.3, 0, 0))  # brasa nas rachaduras
    m.ico("Rock", (2.6, 2.6, 0.4), (0, 0, 0.0), sub=1, jitter=0.15, seed=61)


def lava_pool(m):
    rnd = random.Random(71)
    pts = []
    for k in range(16):
        a = k / 16 * math.tau
        r = 3.0 + rnd.uniform(-0.4, 0.4)
        pts.append((r * math.cos(a) * 1.2, r * math.sin(a)))
    m.prism("Glow", pts, 0.0, 0.3, bevel=0.1)
    for k in range(16):
        a = k / 16 * math.tau
        r = 3.3 + rnd.uniform(-0.2, 0.3)
        m.ico("Rock" if k % 3 else "RockDark", (rnd.uniform(1.2, 1.8), rnd.uniform(1.0, 1.4), rnd.uniform(0.7, 1.2)),
              (r * math.cos(a) * 1.2, r * math.sin(a), 0.3), sub=1, jitter=0.2, seed=k)
    for k in range(4):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.5, 2.0)
        m.ball("GlowLight", (0.5, 0.5, 0.35), (r * math.cos(a) * 1.2, r * math.sin(a), 0.35), 8, 6)


# ================================================================ LUA

def crater(m):
    o = m.lathe("Regolith", [(0, 0.0), (1.8, 0.05), (2.8, 0.45), (3.5, 1.1), (3.9, 1.25), (4.6, 0.7), (5.6, 0.05), (0, 0.05)],
                steps=24, sharp=50)
    m.cyl("RegolithDark", 2.2, 0.12, (0, 0, 0.06), bevel=0.0, verts=24)
    rnd = random.Random(81)
    for k in range(6):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(4.2, 5.4)
        m.ico("Rock", (rnd.uniform(0.5, 0.9),) * 2 + (0.5,), (r * math.cos(a), r * math.sin(a), 0.3), sub=1, jitter=0.2, seed=k + 80)


def moon_rocks(m):
    rnd = random.Random(91)
    for k, (x, y, s) in enumerate(((0, 0, 2.6), (2.0, 0.8, 1.5), (-1.8, -0.6, 1.2), (0.8, -1.8, 0.8), (-0.6, 1.9, 0.9))):
        m.ico("Rock" if k % 2 == 0 else "RockDark", (s * 1.3, s * 1.1, s), (x, y, s * 0.4), sub=1, jitter=0.18, seed=k + 90)
    m.ico("Glow", (0.5, 0.5, 0.9), (0.6, -0.5, 1.6), sub=0, rot=(0.3, 0.2, 0))
    m.ico("Glow", (0.35, 0.35, 0.6), (0.95, -0.4, 1.3), sub=0, rot=(-0.2, 0.5, 0))


def rover(m):
    # jipinho lunar de desenho (sem marca): chassi, 6 rodas, antena, painel solar e câmera
    for s in (-1, 1):
        for y in (-1.6, 0.0, 1.6):
            m.cyl("Tire", 0.62, 0.5, (s * 1.65, y, 0.62), rot=(0, R90, 0), bevel=0.15, verts=14)
            m.cyl("Metal", 0.3, 0.54, (s * 1.65, y, 0.62), rot=(0, R90, 0), bevel=0.04, verts=10)
        m.bar("Metal", (s * 1.4, -1.6, 0.62), (s * 1.1, 0, 1.25), 0.08, verts=6)
        m.bar("Metal", (s * 1.4, 1.6, 0.62), (s * 1.1, 0, 1.25), 0.08, verts=6)
    m.box("Body", (2.4, 4.0, 0.9), (0, 0, 1.4), 0.25)
    m.box("Accent", (2.44, 0.3, 0.4), (0, -1.6, 1.5), 0.08)
    m.box("Panel", (3.0, 2.2, 0.12), (0, 0.6, 2.05), 0.04)
    for x in (-0.75, 0.0, 0.75):
        m.box("Metal", (0.04, 2.22, 0.14), (x, 0.6, 2.06), 0.0)
    m.bar("Metal", (0, -1.4, 1.8), (0, -1.4, 2.9), 0.08, verts=6)
    m.box("Body", (0.8, 0.6, 0.5), (0, -1.45, 3.1), 0.15)
    for s in (-1, 1):
        m.cyl("Glass", 0.15, 0.1, (s * 0.2, -1.76, 3.12), rot=(R90, 0, 0), bevel=0.02, verts=10)
    m.bar("Metal", (0.9, 1.6, 1.8), (1.1, 1.8, 4.0), 0.04, verts=6)
    m.ball("Glow", (0.22, 0.22, 0.22), (1.1, 1.8, 4.05), 8, 6)


def dome(m):
    m.lathe("Dome", [(0, 4.2), (2.0, 3.8), (3.4, 2.8), (4.2, 1.4), (4.4, 0.0), (0, 0)], steps=24)
    dome_prof = [(4.4, 0.0), (4.2, 1.4), (3.4, 2.8), (2.0, 3.8)]
    for r, z in dome_prof[1:]:
        m.torus("Metal", r + 0.03, 0.08, (0, 0, z), maj=24, mn=4)
    for k in range(6):
        a = k / 6 * math.tau
        m.bar("Metal", (4.42 * math.cos(a), 4.42 * math.sin(a), 0.0), (0, 0, 4.2), 0.06, verts=4)
    # porta com câmara
    m.box("Body", (2.2, 2.0, 2.4), (0, -4.3, 1.2), 0.3)
    m.box("Glass", (1.2, 0.1, 1.6), (0, -5.32, 1.15), 0.06)
    m.box("Accent", (2.24, 0.2, 0.3), (0, -5.25, 2.25), 0.06)
    m.ball("Glow", (0.3, 0.2, 0.3), (0.85, -5.35, 2.0), 8, 6)
    for k in range(3):
        a = -0.6 + k * 0.6 + math.pi / 2
        m.cyl("Glass", 0.45, 0.1, (3.6 * math.cos(a), 3.6 * math.sin(a), 2.1), rot=(R90, 0, a + R90),
              bevel=0.02, verts=12)


def dish(m):
    m.box("Body", (2.2, 2.2, 0.6), (0, 0, 0.3), 0.15)
    m.cyl("Metal", 0.3, 3.0, (0, 0, 2.0), bevel=0.05, verts=10)
    m.ball("Metal", (0.7, 0.7, 0.7), (0, 0, 3.6), 10, 6)

    def bowl(u, v):
        a = u * math.tau
        r = 2.6 * v
        return (r * math.cos(a), r * math.sin(a), 0.75 * v * v)
    o = m.sheet("Dish", bowl, 24, 5, thick=0.12)
    o.location = (0, 0, 3.6)
    o.rotation_euler = (math.radians(-35), 0, 0)
    for k in range(3):
        a = k / 3 * math.tau
        rot = Euler((math.radians(-35), 0, 0))
        base = Vector((2.4 * math.cos(a), 2.4 * math.sin(a), 0.62))
        base.rotate(rot)
        tip = Vector((0, 0, 2.0))
        tip.rotate(rot)
        b = Vector((0, 0, 3.6))
        m.bar("Metal", tuple(b + base), tuple(b + tip), 0.05, verts=4)
    tip = Vector((0, 0, 2.1))
    tip.rotate(Euler((math.radians(-35), 0, 0)))
    m.ball("Glow", (0.35, 0.35, 0.35), tuple(Vector((0, 0, 3.6)) + tip), 8, 6)


WORLDS = {
    "beach": ("Praia Tropical  ·  quiosque, guarda-sol, coqueiro, cadeira, calçadão e castelinho",
              [("Beach_Kiosk", kiosk), ("Beach_Umbrella", umbrella), ("Beach_Palm", palm), ("Beach_Chair", chair),
               ("Beach_Boardwalk", boardwalk), ("Beach_SandCastle", sandcastle)]),
    "desert": ("Deserto  ·  cactos, ruínas e pedra", [("Desert_Saguaro", saguaro), ("Desert_PricklyPear", prickly),
                                                     ("Desert_RuinColumn", ruin_column), ("Desert_RuinArch", ruin_arch),
                                                     ("Desert_Rock", desert_rock)]),
    "ice": ("Gelo  ·  pinheiro, cristais, iglu, pedra e boneco de neve",
            [("Ice_Pine", ice_pine), ("Ice_Crystals", ice_crystals), ("Ice_Igloo", igloo), ("Ice_Rock", ice_rock),
             ("Ice_Snowman", snowman)]),
    "volcano": ("Vulcão  ·  vulcãozinho, pedras de lava, obsidiana, árvore queimada e poça",
                [("Volcano_Mini", mini_volcano), ("Volcano_LavaRock", lava_rock), ("Volcano_Obsidian", obsidian),
                 ("Volcano_DeadTree", dead_tree), ("Volcano_LavaPool", lava_pool)]),
    "moon": ("Lua  ·  cratera, pedras com cristal, jipinho, base e antena",
             [("Moon_Crater", crater), ("Moon_Rocks", moon_rocks), ("Moon_Rover", rover), ("Moon_Dome", dome), ("Moon_Dish", dish)]),
}
BUILDERS = [b for _, (_, bs) in WORLDS.items() for b in bs]

SAND = (242, 214, 150)
COLORS = {
    "*": {"Sand": SAND, "SandDark": (214, 178, 112), "Metal": (176, 184, 200), "Glow": (255, 130, 30), "Dark": (52, 56, 76),
          "Glass": (150, 220, 255), "Snow": (246, 250, 255), "Ice": (170, 225, 255), "Leaf": (70, 180, 90), "Trunk": (150, 104, 70),
          "Wood": (190, 132, 82), "WoodDark": (150, 100, 60), "Coconut": (120, 84, 56), "Flower": (255, 120, 180),
          "Cactus": (90, 186, 100), "Stone": (226, 196, 150), "StoneDark": (196, 162, 116), "Rock": (190, 150, 110),
          "RockDark": (160, 120, 90), "Crystal": (110, 200, 255), "CrystalLight": (190, 240, 255), "Frame": (240, 240, 245)},
    "Beach_Kiosk": {"Wall": (40, 190, 200), "Accent": (255, 214, 60), "Sign": (255, 255, 255), "Straw": (236, 196, 110),
                    "StrawDark": (200, 150, 80), "Cup": (255, 130, 90), "Leaf": (240, 240, 240)},
    "Beach_Umbrella": {"Canopy": (255, 214, 60), "Accent": (40, 170, 90), "Pole": (255, 255, 255)},
    "Beach_Palm": {"Trunk": (170, 120, 76), "TrunkDark": (140, 96, 60), "Leaf": (60, 180, 80)},
    "Beach_Chair": {"Cloth": (40, 120, 220), "Accent": (255, 255, 255), "Frame": (230, 232, 240), "Wood": (200, 140, 90)},
    "Beach_Boardwalk": {"Black": (40, 40, 46), "White": (246, 244, 238)},
    "Beach_SandCastle": {"Flag": (255, 80, 90), "Frame": (150, 104, 70), "Shell": (255, 160, 170)},
    "Desert_RuinArch": {"Glyph": (60, 160, 180)},
    "Ice_Pine": {"Leaf": (40, 130, 110), "Trunk": (120, 84, 60)},
    "Ice_Rock": {"Rock": (130, 140, 160), "Ice": (150, 215, 255)},
    "Ice_Snowman": {"Carrot": (255, 140, 40), "Scarf": (230, 60, 70), "Hat": (52, 56, 76), "Twig": (120, 84, 60)},
    "Ice_Crystals": {"Snow": (240, 248, 255)},
    "Volcano_Mini": {"Rock": (90, 74, 78), "Smoke": (170, 160, 165)},
    "Volcano_LavaRock": {"Rock": (78, 64, 70), "RockDark": (52, 44, 50)},
    "Volcano_Obsidian": {"Crystal": (70, 50, 110), "Rock": (70, 58, 64)},
    "Volcano_DeadTree": {"Wood": (60, 48, 46), "Rock": (80, 66, 70)},
    "Volcano_LavaPool": {"Rock": (82, 68, 74), "RockDark": (56, 46, 52), "GlowLight": (255, 220, 80)},
    "Moon_Crater": {"Regolith": (196, 196, 210), "RegolithDark": (160, 160, 178), "Rock": (170, 170, 186)},
    "Moon_Rocks": {"Rock": (176, 176, 192), "RockDark": (140, 140, 158), "Glow": (110, 255, 210)},
    "Moon_Rover": {"Body": (246, 246, 250), "Accent": (255, 150, 40), "Tire": (60, 64, 80), "Panel": (50, 90, 190), "Glow": (255, 80, 80)},
    "Moon_Dome": {"Dome": (236, 238, 246), "Body": (210, 214, 226), "Accent": (255, 150, 40), "Glow": (110, 255, 210)},
    "Moon_Dish": {"Body": (210, 214, 226), "Dish": (246, 246, 250), "Glow": (255, 80, 80)},
}

if __name__ == "__main__":
    args = sys.argv[1:]
    only = args[2:]
    if args[0] == "render":
        os.makedirs(args[1], exist_ok=True)
        for key, (title, bs) in WORLDS.items():
            if only and key not in only:
                continue
            render_sheet(bs, COLORS, os.path.join(args[1], f"CAP_world_{key}.png"), title, cols=3 if len(bs) == 6 else 5,
                         tile=(520, 400) if len(bs) == 6 else (320, 340), view=(0.6, -1.0, 0.6))
    elif args[0] == "export":
        export_fbx(BUILDERS, args[1])
