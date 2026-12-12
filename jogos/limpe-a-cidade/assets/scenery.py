# Kit de cenário dos 5 mundos: Quintal, Rua, Praça, Centro e Aeroporto.
# Origem no chão no centro, frente = -Y. Calçada e pista são peças que emendam (encaixe pelo tamanho).
# Papéis: Wood, Leaf, Trunk, Metal, Lamp (neon), Slab (piso), Curb (meio-fio), Stripe (faixa pintada),
# Stone, Glass, Wall, Roof, Sign, Accent, Dark, Water, Flower, Cloth.
#   python3 scenery.py render <pasta>  |  python3 scenery.py export <arquivo.fbx>
import math, random
from kit import main


# ---------------------------------------------------------------- Quintal

def fence(m):
    L = 8.0
    for k in range(9):
        x = -L / 2 + 0.45 + k * (L - 0.9) / 8
        m.prism("Wood", [(x - 0.32, 0.0), (x + 0.32, 0.0), (x + 0.32, 3.0), (x, 3.45), (x - 0.32, 3.0)], -0.12, 0.12, bevel=0.05, axis="Y")
    for z in (0.9, 2.3):
        m.box("Accent", (L, 0.22, 0.4), (0, 0.22, z), 0.08, segs=1)


def tree_round(m):
    m.cyl("Trunk", 0.55, 4.0, (0, 0, 2.0), r2=0.4, bevel=0.1, verts=10)
    for (x, y, z) in ((0.9, 0.2, 3.2), (-0.9, -0.3, 3.6)):
        m.beam("Trunk", (0, 0, z - 0.6), (x, y, z + 0.6), 0.3, 0.3, 0.1)
    for (x, y, z, s) in ((0, 0, 5.6, 4.4), (1.4, 0.4, 4.6, 3.0), (-1.5, -0.3, 4.9, 3.2), (0.3, -1.2, 4.5, 2.6), (-0.4, 1.3, 6.6, 2.6)):
        m.ball("Leaf", (s, s, s * 0.9), (x, y, z), 12, 8)
    for (x, y, z) in ((1.2, -1.4, 5.1), (-1.7, -1.0, 5.5), (0.4, -1.9, 6.3)):
        m.ball("Fruit", 0.4, (x, y, z), 8, 6)


def bush(m):
    for (x, y, z, s) in ((0, 0, 0.9, 2.2), (1.1, 0.2, 0.7, 1.6), (-1.1, 0.1, 0.75, 1.7), (0.4, -0.5, 1.5, 1.4)):
        m.ball("Leaf", (s, s, s * 0.85), (x, y, z), 10, 8)
    for (x, y, z) in ((0.6, -0.95, 1.1), (-0.7, -0.8, 1.0), (0.0, -0.7, 1.9), (1.4, -0.4, 0.9)):
        m.ball("Flower", 0.3, (x, y, z), 8, 6)


def hose_reel(m):
    # carretel de mangueira de jardim (enfeite do Quintal)
    for s in (-1, 1):
        m.prism("Accent", [(-0.9, 0.0), (-0.5, 0.0), (0.0, 1.5), (0.5, 0.0), (0.9, 0.0), (0.15, 2.1), (-0.15, 2.1)],
                s * 0.85 - 0.1, s * 0.85 + 0.1, bevel=0.05, axis="X")
        m.cyl("Accent", 0.95, 0.12, (s * 0.72, 0, 1.6), rot=(0, math.radians(90), 0), bevel=0.04, verts=18)
    for k in range(4):
        m.torus("Hose", 0.68, 0.14, (-0.42 + k * 0.28, 0, 1.6), rot=(0, math.radians(90), 0), maj=18, mn=6)
    m.cyl("Metal", 0.12, 2.2, (0, 0, 1.6), rot=(0, math.radians(90), 0), bevel=0.02, verts=8)
    m.beam("Metal", (1.1, 0, 1.6), (1.1, 0, 1.0), 0.12, 0.12, 0.03)
    m.cyl("Dark", 0.12, 0.5, (1.25, 0, 1.0), rot=(0, math.radians(90), 0), bevel=0.04, verts=8)
    m.pipe("Hose", [(0, -0.6, 1.0), (0, -1.4, 0.2), (0.5, -2.4, 0.14), (1.6, -2.8, 0.14)], 0.14, verts=6, res=3)


# ---------------------------------------------------------------- Rua

def sidewalk(m):
    # trecho de calçada 16 x 8 com meio-fio (a face de cima é a superfície suja/lavável)
    m.box("Slab", (16, 7.2, 0.6), (0, 0.4, 0.3), 0.06, segs=1)
    m.box("Curb", (16, 0.8, 0.75), (0, -3.6, 0.375), 0.12, segs=2)
    for x in (-4, 0, 4):
        m.box("Stripe", (0.12, 7.2, 0.04), (x, 0.4, 0.61), 0.0)
    m.box("Stripe", (16, 0.12, 0.04), (0, 0.4, 0.61), 0.0)


def street_lamp(m):
    m.cyl("Metal", 0.55, 0.6, (0, 0, 0.3), r2=0.4, bevel=0.08, verts=12)
    m.cyl("Metal", 0.2, 9.0, (0, 0, 4.8), r2=0.16, bevel=0.03, verts=10)
    m.pipe("Metal", [(0, 0, 9.2), (0, -0.3, 9.9), (0, -1.3, 10.2), (0, -2.4, 10.0)], 0.15, verts=8, res=4)
    m.box("Metal", (0.9, 1.6, 0.4), (0, -2.6, 9.85), 0.15, segs=2)
    m.box("Lamp", (0.7, 1.3, 0.12), (0, -2.6, 9.62), 0.05, segs=1)


def hydrant(m):
    m.cyl("Body", 0.55, 0.3, (0, 0, 0.15), bevel=0.06, verts=14)
    m.cyl("Body", 0.42, 1.9, (0, 0, 1.2), bevel=0.06, verts=14)
    m.cyl("Accent", 0.5, 0.2, (0, 0, 2.1), bevel=0.05, verts=14)
    m.ball("Body", (0.85, 0.85, 0.7), (0, 0, 2.25), 14, 8)
    m.cyl("Accent", 0.12, 0.3, (0, 0, 2.65), bevel=0.03, verts=6)
    for a in (0, 90, 270):
        r = math.radians(a)
        m.cyl("Accent", 0.2, 0.5, (math.cos(r) * 0.5, math.sin(r) * 0.5 - (0.0), 1.45), rot=(0, math.radians(90), r), bevel=0.04, verts=10)
    m.cyl("Accent", 0.28, 0.4, (0, -0.5, 1.2), rot=(math.radians(90), 0, 0), bevel=0.05, verts=12)


def traffic_light(m):
    m.cyl("Metal", 0.45, 0.4, (0, 0, 0.2), bevel=0.06, verts=12)
    m.cyl("Metal", 0.18, 8.0, (0, 0, 4.2), bevel=0.03, verts=10)
    m.box("Dark", (1.1, 0.9, 3.0), (0, -0.4, 7.0), 0.2, segs=2)
    for k, role in enumerate(("Red", "Yellow", "Green")):
        z = 7.9 - k * 0.9
        m.cyl(role, 0.32, 0.12, (0, -0.86, z), rot=(math.radians(90), 0, 0), bevel=0.03, verts=14)
        m.box("Dark", (0.8, 0.5, 0.1), (0, -1.05, z + 0.32), 0.03, rot=(math.radians(-25), 0, 0), segs=1)


def trash_bin(m):
    m.cyl("Body", 0.95, 2.6, (0, 0, 1.4), r2=0.85, bevel=0.1, verts=16)
    m.cyl("Accent", 1.05, 0.35, (0, 0, 2.85), bevel=0.1, verts=16)
    m.ball("Accent", (1.9, 1.9, 0.7), (0, 0, 3.0), 14, 6)
    for z in (0.8, 1.9):
        m.torus("Dark", 0.93, 0.06, (0, 0, z), maj=18, mn=4)
    m.box("Sign", (0.9, 0.1, 0.9), (0, -0.92, 1.4), 0.05, rot=(math.radians(-2), 0, 0), segs=1)


# ---------------------------------------------------------------- Praça

def lamp_classic(m):
    m.cyl("Metal", 0.6, 0.5, (0, 0, 0.25), bevel=0.08, verts=12)
    m.cyl("Metal", 0.4, 1.2, (0, 0, 1.1), r2=0.22, bevel=0.06, verts=12)
    m.cyl("Metal", 0.14, 5.0, (0, 0, 4.0), bevel=0.03, verts=8)
    m.torus("Metal", 0.22, 0.07, (0, 0, 3.0), maj=12, mn=4)
    m.cyl("Metal", 0.45, 0.2, (0, 0, 6.55), bevel=0.05, verts=12)
    m.cyl("Lamp", 0.4, 1.0, (0, 0, 7.15), r2=0.55, bevel=0.05, verts=8)
    m.cyl("Metal", 0.65, 0.5, (0, 0, 7.85), r2=0.1, bevel=0.05, verts=8)
    m.ball("Metal", 0.25, (0, 0, 8.15), 8, 6)


def planter(m):
    m.cyl("Stone", 2.2, 1.2, (0, 0, 0.6), bevel=0.15, verts=20)
    m.cyl("Dirt", 1.95, 0.1, (0, 0, 1.15), bevel=0.0, verts=20)
    rnd = random.Random(3)
    for k in range(9):
        a = k / 9 * math.tau
        r = 1.3 if k % 2 else 0.7
        m.ball("Leaf", 0.8, (math.cos(a) * r, math.sin(a) * r, 1.45), 8, 6)
        m.ball("Flower" if k % 3 else "Accent", 0.38, (math.cos(a) * r + rnd.uniform(-0.2, 0.2), math.sin(a) * r, 1.95), 8, 6)


def gazebo(m):
    # coreto de praça: base octogonal com degraus, colunas, guarda-corpo e telhado
    R = 5.0
    oct_ = [(math.cos(a) * R, math.sin(a) * R) for a in [i / 8 * math.tau + math.pi / 8 for i in range(8)]]
    m.prism("Stone", oct_, 0, 1.2, bevel=0.1)
    m.box("Stone", (3.0, 1.5, 0.6), (0, -R - 0.4, 0.3), 0.06, segs=1)
    m.box("Stone", (3.0, 0.8, 0.6), (0, -R + 0.1, 0.9), 0.06, segs=1)
    for i, (x, y) in enumerate(oct_):
        x, y = x * 0.9, y * 0.9
        m.cyl("Wall", 0.25, 5.0, (x, y, 3.7), bevel=0.05, verts=10)
        nx, ny = oct_[(i + 1) % 8]
        nx, ny = nx * 0.9, ny * 0.9
        if not (y < -3 and ny < -3):  # deixa a entrada da frente livre
            m.beam("Wall", (x, y, 2.3), (nx, ny, 2.3), 0.18, 0.18, 0.04)
            m.beam("Wall", (x, y, 1.45), (nx, ny, 1.45), 0.12, 0.12, 0.03)
            for t in (0.25, 0.5, 0.75):
                px, py = x + (nx - x) * t, y + (ny - y) * t
                m.bar("Wall", (px, py, 1.3), (px, py, 2.3), 0.07, verts=6)
        m.beam("Accent", (x, y, 6.1), (nx, ny, 6.1), 0.3, 0.3, 0.06)
    roof = [(math.cos(a) * (R + 0.6), math.sin(a) * (R + 0.6)) for a in [i / 8 * math.tau + math.pi / 8 for i in range(8)]]
    m.loft("Roof", [[(x, y, 6.2) for x, y in roof], [(x * 0.55, y * 0.55, 7.6) for x, y in roof], [(x * 0.05, y * 0.05, 8.8) for x, y in roof]], sharp=30)
    m.cyl("Accent", 0.1, 1.0, (0, 0, 9.2), bevel=0.0, verts=6)
    m.ball("Accent", 0.35, (0, 0, 9.75), 8, 6)


# ---------------------------------------------------------------- Centro

def tower_glass(m):
    W, D, H = 14.0, 14.0, 40.0
    m.box("Wall", (W, D, 3.0), (0, 0, 1.5), 0.15, segs=1)
    m.box("Glass", (W - 0.6, D - 0.6, H - 3.0), (0, 0, 3.0 + (H - 3.0) / 2), 0.1, segs=1)
    for k in range(1, 9):
        z = 3.0 + k * (H - 3.0) / 9
        m.box("Wall", (W, D, 0.5), (0, 0, z), 0.08, segs=1)
    for x in (-W / 2, -W / 6, W / 6, W / 2):
        for y in (-D / 2, D / 2):
            m.box("Wall", (0.6, 0.6, H - 3.0), (x * 0.98, y * 0.98, 3.0 + (H - 3.0) / 2), 0.05, segs=1)
    for y in (-D / 6, D / 6):
        for x in (-W / 2, W / 2):
            m.box("Wall", (0.6, 0.6, H - 3.0), (x * 0.98, y, 3.0 + (H - 3.0) / 2), 0.05, segs=1)
    m.box("Wall", (W + 0.4, D + 0.4, 0.8), (0, 0, H + 0.2), 0.1, segs=1)
    m.box("Roof", (5.0, 5.0, 2.5), (1.5, 1.5, H + 1.8), 0.12, segs=1)
    m.cyl("Metal", 0.12, 5.0, (-4, -4, H + 3.0), bevel=0.0, verts=6)
    m.ball("Lamp", 0.35, (-4, -4, H + 5.6), 8, 6)
    m.box("Glass", (4.0, 0.3, 2.6), (0, -D / 2 - 0.1, 1.4), 0.05, segs=1)
    m.box("Accent", (5.5, 2.0, 0.3), (0, -D / 2 - 1.0, 2.9), 0.08, segs=1)


def bus_stop(m):
    m.box("Slab", (8.0, 3.6, 0.3), (0, 0, 0.15), 0.06, segs=1)
    for x in (-3.6, 3.6):
        m.box("Metal", (0.25, 0.25, 4.2), (x, 1.3, 2.4), 0.05, segs=1)
        m.box("Metal", (0.25, 0.25, 4.0), (x, -1.2, 2.3), 0.05, segs=1)
    m.box("Roof", (8.6, 3.8, 0.3), (0, 0.0, 4.5), 0.1, rot=(math.radians(-4), 0, 0), segs=1)
    m.box("Glass", (7.0, 0.12, 3.2), (0, 1.3, 2.2), 0.03, segs=1)
    m.box("Glass", (0.12, 2.3, 3.2), (3.6, 0.05, 2.2), 0.03, segs=1)
    m.box("Sign", (2.0, 0.2, 3.0), (-2.5, 1.38, 2.2), 0.05, segs=1)  # painel de anúncio (sem marca)
    m.box("Wood", (5.0, 0.9, 0.2), (0.8, 0.8, 1.3), 0.06, segs=1)
    for x in (-1.4, 3.0):
        m.box("Metal", (0.15, 0.6, 1.2), (x, 0.8, 0.75), 0.03, segs=1)
    m.cyl("Metal", 0.1, 5.0, (-4.6, -1.5, 2.5), bevel=0.0, verts=8)
    m.cyl("Accent", 0.6, 0.15, (-4.6, -1.5, 5.0), rot=(math.radians(90), 0, 0), bevel=0.04, verts=16)


def billboard(m):
    for x in (-3.0, 3.0):
        m.box("Metal", (0.5, 0.5, 8.0), (x, 0.3, 4.0), 0.06, segs=1)
    m.box("Frame", (13.0, 0.6, 6.2), (0, 0, 10.5), 0.15, segs=2)
    m.box("Sign", (12.2, 0.2, 5.4), (0, -0.32, 10.5), 0.05, segs=1)
    m.box("Metal", (12.6, 1.5, 0.2), (0, -0.8, 7.3), 0.04, segs=1)
    for x in (-4, 0, 4):
        m.beam("Metal", (x, -0.9, 7.4), (x, -1.7, 8.1), 0.12, 0.12, 0.03)
        m.box("Lamp", (0.9, 0.5, 0.35), (x, -1.8, 8.2), 0.08, rot=(math.radians(-30), 0, 0), segs=1)


# ---------------------------------------------------------------- Aeroporto

def runway(m):
    # trecho de pista 40 x 24 (emenda no comprimento Y), faixas e luzinhas de borda
    m.box("Slab", (24, 40, 0.4), (0, 0, 0.2), 0.05, segs=1)
    for y in range(-16, 17, 8):
        m.box("Stripe", (0.9, 4.5, 0.05), (0, y, 0.42), 0.0)
    for s in (-1, 1):
        m.box("Stripe", (0.5, 40, 0.05), (s * 11, 0, 0.42), 0.0)
        for y in range(-18, 19, 6):
            m.cyl("Metal", 0.18, 0.3, (s * 12.4, y, 0.55), bevel=0.0, verts=8)
            m.ball("Lamp", 0.32, (s * 12.4, y, 0.8), 8, 6)


def control_tower(m):
    m.cyl("Wall", 2.6, 2.0, (0, 0, 1.0), bevel=0.15, verts=16)
    m.cyl("Wall", 1.6, 16.0, (0, 0, 10.0), r2=1.4, bevel=0.1, verts=16)
    for z in (5, 9, 13):
        m.box("Glass", (0.8, 0.2, 1.2), (0, -1.55 + (z - 5) * 0.012, z), 0.05, segs=1)
    m.cyl("Wall", 3.6, 0.6, (0, 0, 18.2), r2=3.2, bevel=0.1, verts=16)
    m.cyl("Glass", 3.2, 2.6, (0, 0, 19.8), r2=3.7, bevel=0.05, verts=16)
    m.cyl("Roof", 3.9, 0.6, (0, 0, 21.4), r2=3.3, bevel=0.1, verts=16)
    m.cyl("Metal", 0.1, 2.0, (1.4, 0, 22.6), bevel=0.0, verts=6)
    m.ball("Lamp", 0.3, (1.4, 0, 23.7), 8, 6)
    m.cyl("Accent", 1.0, 0.8, (-1.0, 0.8, 22.1), bevel=0.15, verts=12)


def windsock(m):
    m.cyl("Stone", 0.8, 0.4, (0, 0, 0.2), bevel=0.06, verts=12)
    m.cyl("Metal", 0.12, 7.0, (0, 0, 3.8), bevel=0.0, verts=8)
    m.torus("Metal", 0.6, 0.06, (0, 0.6, 7.2), rot=(math.radians(90), 0, 0), maj=14, mn=4)
    rings = []
    N = 12
    for k in range(6):
        y = 0.6 + k * 0.9
        r = 0.6 - k * 0.07
        z = 7.2 - k * 0.12
        rings.append([(math.cos(a) * r, y, z + math.sin(a) * r) for a in [i / N * math.tau for i in range(N)]])
    for k in range(5):
        m.loft("Cloth" if k % 2 == 0 else "Accent", [rings[k], rings[k + 1]], cap_bottom=False, cap_top=False, sharp=60)


# ---------------------------------------------------------------- vendas, melhorias e portal

def sell_truck(m):
    # caminhão-pipa de venda: cabine, tanque grande (onde despeja a água suja) e placa grande em cima
    m.box("Dark", (6.4, 20.0, 1.0), (0, 0, 1.9), 0.15, segs=1)  # chassi
    m.box("Body", (6.4, 5.2, 5.0), (0, -7.2, 4.2), 0.5, segs=3)  # cabine
    m.box("Glass", (5.6, 0.3, 2.0), (0, -9.82, 5.2), 0.2, segs=2)
    for s in (-1, 1):
        m.box("Glass", (0.3, 2.6, 1.8), (s * 3.22, -7.6, 5.2), 0.15, segs=2)
        m.box("Lamp", (1.0, 0.3, 0.6), (s * 2.3, -9.85, 2.9), 0.12, segs=1)
    m.box("Dark", (6.6, 0.6, 1.0), (0, -9.9, 2.1), 0.2, segs=1)
    m.cyl("Tank", 3.0, 13.0, (0, 2.6, 5.4), rot=(math.radians(90), 0, 0), bevel=0.6, verts=24, segs=3)
    for y in (-2.5, 2.6, 7.7):
        m.torus("Accent", 3.02, 0.14, (0, y, 5.4), rot=(math.radians(90), 0, 0), maj=24, mn=6)
    m.cyl("Accent", 1.0, 0.5, (0, 2.6, 8.5), bevel=0.12, verts=16)  # boca do tanque
    m.cyl("Water", 0.85, 0.1, (0, 2.6, 8.76), bevel=0.0, verts=16)
    for y in (-5.0, 5.0, 8.4):
        for s in (-1, 1):
            m.cyl("Tire", 1.4, 1.1, (s * 3.0, y, 1.4), rot=(0, math.radians(90), 0), bevel=0.3, verts=16)
            m.cyl("Rim", 0.75, 1.2, (s * 3.0, y, 1.4), rot=(0, math.radians(90), 0), bevel=0.06, verts=12)
    # placa grande em cima (o código escreve SELL / VENDER)
    for y in (0.0, 5.2):
        m.box("Metal", (0.3, 0.3, 3.2), (0, y, 9.4), 0.05, segs=1)
    m.box("Frame", (9.0, 0.6, 3.4), (0, 2.6, 12.2), 0.25, segs=2)
    m.box("Sign", (8.4, 0.3, 2.8), (0, 2.25, 12.2), 0.15, segs=2)
    m.pipe("Hose", [(-3.0, 7.0, 3.5), (-4.0, 7.5, 1.2), (-4.5, 5.0, 0.2), (-5.5, 2.0, 0.2)], 0.25, verts=8, res=3)


def sell_station(m):
    # estação de venda: plataforma com ralo grande, bomba e placa
    m.cyl("Slab", 6.0, 0.6, (0, 0, 0.3), bevel=0.15, verts=24)
    m.cyl("Accent", 6.1, 0.2, (0, 0, 0.55), bevel=0.05, verts=24)
    m.cyl("Dark", 2.2, 0.08, (0, 0, 0.64), bevel=0.0, verts=20)
    for k in range(-3, 4):
        m.box("Metal", (0.22, 2 * math.sqrt(max(0.1, 2.2 ** 2 - (k * 0.55) ** 2)) - 0.2, 0.08), (k * 0.55, 0, 0.68), 0.0)
    m.box("Body", (2.4, 1.8, 4.5), (3.4, 3.2, 2.85), 0.35, segs=2)  # bomba
    m.box("Glass", (1.6, 0.15, 1.2), (3.4, 2.25, 3.9), 0.1, segs=1)
    m.box("Glow", (1.3, 0.1, 0.4), (3.4, 2.25, 2.5), 0.05, segs=1)
    m.pipe("Hose", [(4.5, 3.0, 3.0), (5.2, 2.6, 1.5), (4.8, 1.6, 0.9)], 0.18, verts=6, res=3)
    for x in (-4.0, 0.0):
        m.box("Metal", (0.4, 0.4, 7.0), (x, 4.2, 4.0), 0.06, segs=1)
    m.box("Frame", (6.6, 0.6, 3.0), (-2.0, 4.2, 8.2), 0.25, segs=2)
    m.box("Sign", (6.0, 0.3, 2.4), (-2.0, 3.85, 8.2), 0.15, segs=2)
    for k in range(5):
        a = k / 5 * math.pi + math.pi
        m.ball("Bubble", 0.6 + 0.15 * (k % 2), (math.cos(a) * 1.0 - 2.0, 4.0, 10.2 + math.sin(-a) * 0.5), 10, 6)


def upgrade_shop(m):
    # loja de melhorias: barraca com balcão, parede de ferramentas e placa grande
    W = 12.0
    m.box("Slab", (W, 7.0, 0.5), (0, 0.5, 0.25), 0.08, segs=1)
    m.box("Wall", (W, 1.0, 8.0), (0, 3.5, 4.5), 0.15, segs=2)
    for x in (-W / 2 + 0.3, W / 2 - 0.3):
        m.box("Wall", (0.6, 7.0, 8.0), (x, 0.5, 4.5), 0.12, segs=2)
    m.box("Counter", (W - 1.2, 1.4, 2.8), (0, -1.8, 1.9), 0.2, segs=2)
    m.box("Accent", (W - 1.0, 1.7, 0.3), (0, -1.8, 3.4), 0.1, segs=1)
    n = 8
    for i in range(n):
        x = -W / 2 + (W) * (i + 0.5) / n
        role = "AwningA" if i % 2 == 0 else "AwningB"
        m.box(role, (W / n + 0.01, 4.6, 0.18), (x, -1.2, 8.3), 0.04, rot=(math.radians(-14), 0, 0), segs=1)
        m.box(role, (W / n + 0.01, 0.14, 0.9), (x, -3.45, 7.35), 0.03, segs=1)
    # ferramentas penduradas (silhuetas simples) na parede do fundo
    for k, x in enumerate((-3.6, -1.2, 1.2, 3.6)):
        m.box("Board", (1.8, 0.15, 3.2), (x, 2.95, 4.9), 0.1, segs=1)
        m.box("Accent", (0.3, 0.2, 2.2), (x, 2.8, 4.9), 0.08, segs=1)
        if k % 2 == 0:
            m.ball("Glow", 0.6, (x, 2.75, 6.2), 8, 6)
        else:
            m.box("Glow", (1.1, 0.2, 0.5), (x, 2.75, 6.1), 0.1, segs=1)
    m.box("Frame", (10.0, 0.6, 3.2), (0, 3.4, 10.8), 0.25, segs=2)
    m.box("Sign", (9.4, 0.3, 2.6), (0, 3.05, 10.8), 0.15, segs=2)
    for x in (-3.5, 3.5):
        m.box("Metal", (0.3, 0.3, 1.6), (x, 3.6, 8.9), 0.05, segs=1)


def portal_gate(m):
    # portal entre mundos: arco com moldura, miolo de bolha (neon) e placa de preço
    R = 6.0
    pts_o = [(math.cos(a) * R, math.sin(a) * R) for a in [math.pi * i / 16 for i in range(17)]]
    for (x1, z1), (x2, z2) in zip(pts_o, pts_o[1:]):
        m.beam("Frame", (x1, 0, z1 + 4.0), (x2, 0, z2 + 4.0), 1.4, 1.6, 0.2)
    for s in (-1, 1):
        m.box("Frame", (1.6, 1.8, 4.6), (s * R, 0, 2.3), 0.2, segs=2)
        m.box("Accent", (2.2, 2.4, 0.8), (s * R, 0, 0.4), 0.15, segs=1)
    disc = [(math.cos(a) * (R - 0.6), math.sin(a) * (R - 0.6) + 4.0) for a in [math.pi * i / 16 for i in range(17)]]
    disc += [(-(R - 0.6), 0.6), ((R - 0.6), 0.6)]
    m.prism("Glow", disc, -0.15, 0.15, bevel=0.0, axis="Y")
    m.box("Sign", (5.0, 0.5, 1.8), (0, -0.9, 10.8), 0.15, segs=2)
    for k in range(6):
        a = math.pi * (k + 0.5) / 6
        m.ball("Bubble", 0.9, (math.cos(a) * (R + 0.9), -0.2, math.sin(a) * (R + 0.9) + 4.0), 10, 6)


BUILDERS = [
    ("Q_Fence", fence, {"label": "Quintal: Q_Fence (cerca 8)"}),
    ("Q_Tree", tree_round, {"label": "Quintal: Q_Tree (árvore)"}),
    ("Q_Bush", bush, {"label": "Quintal: Q_Bush (arbusto)"}),
    ("Q_HoseReel", hose_reel, {"label": "Quintal: Q_HoseReel"}),
    ("R_Sidewalk", sidewalk, {"label": "Rua: R_Sidewalk (calçada 16x8)", "view": (0, -1, 0.9)}),
    ("R_StreetLamp", street_lamp, {"label": "Rua: R_StreetLamp (poste)", "yaw": 60}),
    ("R_Hydrant", hydrant, {"label": "Rua: R_Hydrant (hidrante)"}),
    ("R_TrafficLight", traffic_light, {"label": "Rua: R_TrafficLight (semáforo)"}),
    ("R_TrashBin", trash_bin, {"label": "Rua: R_TrashBin (lixeira)"}),
    ("P_LampClassic", lamp_classic, {"label": "Praça: P_LampClassic"}),
    ("P_Planter", planter, {"label": "Praça: P_Planter (canteiro)"}),
    ("P_Gazebo", gazebo, {"label": "Praça: P_Gazebo (coreto)"}),
    ("C_TowerGlass", tower_glass, {"label": "Centro: C_TowerGlass (prédio)"}),
    ("C_BusStop", bus_stop, {"label": "Centro: C_BusStop (ponto)"}),
    ("C_Billboard", billboard, {"label": "Centro: C_Billboard (outdoor)"}),
    ("A_Runway", runway, {"label": "Aeroporto: A_Runway (pista 24x40)", "view": (0.3, -1, 0.8)}),
    ("A_ControlTower", control_tower, {"label": "Aeroporto: A_ControlTower"}),
    ("A_Windsock", windsock, {"label": "Aeroporto: A_Windsock (biruta)", "yaw": -70}),
    ("Shop_SellTruck", sell_truck, {"label": "Shop_SellTruck (venda, caminhão)", "yaw": -40}),
    ("Shop_SellStation", sell_station, {"label": "Shop_SellStation (venda, estação)", "yaw": -20}),
    ("Shop_Upgrades", upgrade_shop, {"label": "Shop_Upgrades (melhorias)", "yaw": -25}),
    ("Portal_Gate", portal_gate, {"label": "Portal_Gate (portal de mundo)", "yaw": -20}),
]

COLORS = {
    "*": {"Wood": (205, 150, 95), "Leaf": (95, 190, 85), "Trunk": (140, 95, 60), "Metal": (70, 78, 95), "Lamp": (255, 240, 180),
          "Slab": (205, 205, 210), "Curb": (175, 175, 185), "Stripe": (160, 160, 170), "Stone": (210, 205, 195),
          "Glass": (140, 205, 245), "Wall": (245, 245, 240), "Roof": (90, 160, 220), "Sign": (255, 255, 255),
          "Accent": (255, 200, 60), "Dark": (45, 48, 60), "Water": (90, 190, 255), "Flower": (255, 120, 170),
          "Cloth": (255, 120, 40), "Hose": (60, 190, 90), "Tire": (40, 42, 50), "Rim": (215, 220, 230), "Frame": (255, 200, 60),
          "Bubble": (220, 240, 255), "Glow": (90, 230, 255), "Body": (60, 160, 240), "Dirt": (120, 85, 60), "Fruit": (240, 70, 70)},
    "Q_Fence": {"Wood": (250, 250, 245), "Accent": (235, 235, 230)},
    "Q_HoseReel": {"Accent": (255, 140, 40), "Metal": (150, 155, 170)},
    "R_Hydrant": {"Body": (235, 60, 60), "Accent": (255, 210, 60)},
    "R_TrafficLight": {"Metal": (60, 66, 80), "Red": (255, 70, 70), "Yellow": (255, 210, 60), "Green": (80, 230, 110)},
    "R_TrashBin": {"Body": (70, 170, 110), "Accent": (60, 140, 90), "Sign": (240, 240, 240)},
    "P_LampClassic": {"Metal": (40, 60, 55)},
    "P_Planter": {"Stone": (230, 200, 160), "Flower": (255, 120, 170), "Accent": (255, 215, 60)},
    "P_Gazebo": {"Wall": (255, 255, 255), "Roof": (230, 90, 80), "Accent": (255, 200, 60)},
    "C_TowerGlass": {"Wall": (230, 235, 245), "Glass": (110, 180, 235), "Roof": (180, 190, 205), "Accent": (60, 160, 240)},
    "C_BusStop": {"Roof": (60, 160, 240), "Metal": (150, 160, 175), "Sign": (255, 220, 80), "Accent": (60, 160, 240)},
    "C_Billboard": {"Frame": (60, 66, 80), "Metal": (120, 128, 145), "Sign": (255, 255, 255)},
    "A_Runway": {"Slab": (80, 86, 98), "Stripe": (250, 250, 250), "Metal": (150, 155, 170), "Lamp": (120, 220, 255)},
    "A_ControlTower": {"Wall": (240, 240, 245), "Roof": (230, 80, 70), "Glass": (110, 190, 240), "Lamp": (255, 80, 80),
                       "Accent": (200, 205, 215)},
    "A_Windsock": {"Metal": (220, 220, 225), "Cloth": (255, 120, 40), "Accent": (255, 255, 255)},
    "Shop_SellTruck": {"Body": (255, 200, 50), "Tank": (60, 160, 240), "Accent": (255, 255, 255), "Frame": (255, 200, 50)},
    "Shop_SellStation": {"Body": (60, 160, 240), "Slab": (225, 230, 240), "Accent": (60, 160, 240), "Metal": (120, 128, 145)},
    "Shop_Upgrades": {"Wall": (255, 245, 225), "Counter": (205, 150, 95), "AwningA": (255, 255, 255), "AwningB": (60, 160, 240),
                      "Board": (120, 90, 70), "Accent": (255, 200, 60), "Frame": (60, 160, 240), "Slab": (225, 215, 200)},
    "Portal_Gate": {"Frame": (255, 255, 255), "Accent": (60, 160, 240), "Glow": (120, 220, 255), "Sign": (255, 220, 80)},
}

if __name__ == "__main__":
    main("scenery", "Cenário dos 5 mundos + venda, melhorias e portal", BUILDERS, COLORS, cols=5)
