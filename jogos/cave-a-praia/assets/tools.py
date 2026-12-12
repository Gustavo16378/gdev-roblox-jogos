# Ferramentas de cavar (7 níveis) e baldes/mochilas de areia (4 tamanhos).
# Ferramentas de mão: ORIGEM NA PEGADA (onde a mão fecha), cabo no eixo Z, ponta que cava pra baixo
#   (-Z) ou pra cima no caso da picareta, frente = -Y. No Roblox basta soldar a pegada na mão.
#   Tool_Glove: origem no punho (vai por cima da mão).
# Vehicle_Excavator: escavadeira pequena montável, origem no chão no centro, assento em volta de (0, 0.6, 2.8).
# Bag_*: origem no ponto das costas (encosta no tronco em y=0 e cresce pra +Y, que é pra trás).
#   Papel Sand = areia aparecendo: o jogo pinta com a cor da camada que está cavando.
#   python3 tools.py render <pasta>   ->  <pasta>/CAP_tools.png e CAP_bags.png
#   python3 tools.py export <arquivo.fbx>
import math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, C, render_sheet, export_fbx  # noqa: E402

R90 = math.pi / 2


def glove(m):
    # punho (manga) + palma + 4 dedos gordinhos + dedão, mão aberta de pá
    m.cyl("Cuff", 0.5, 0.55, (0, 0, -0.1), bevel=0.12, verts=16, r2=0.42)
    m.torus("Cuff", 0.47, 0.07, (0, 0, 0.16), maj=16, mn=6)
    m.box("Glove", (1.05, 0.55, 1.0), (0, 0, 0.72), 0.22, segs=3)
    for i, x in enumerate((-0.36, -0.12, 0.12, 0.36)):
        ln = (0.55, 0.65, 0.62, 0.5)[i]
        m.tube("Glove", [(x, 0, 1.15), (x, -0.06, 1.15 + ln * 0.6), (x, -0.16, 1.15 + ln)], 0.13, verts=10)
        m.ball("Glove", (0.26, 0.26, 0.26), (x, -0.16, 1.15 + ln), 10, 6)
    m.tube("Glove", [(0.48, 0, 0.6), (0.72, -0.08, 0.9), (0.82, -0.18, 1.15)], 0.15, verts=10)
    m.ball("Glove", (0.3, 0.3, 0.3), (0.82, -0.18, 1.15), 10, 6)
    # bolinhas de borracha na palma (frente)
    for x in (-0.3, 0, 0.3):
        for z in (0.5, 0.8):
            m.ball("Grip", (0.16, 0.06, 0.16), (x, -0.28, z), 8, 6)


def beach_shovel(m):
    # pazinha de plástico de criança: cabo curto com alça em T, pá larguinha com borda
    m.cyl("Handle", 0.1, 1.9, (0, 0, -0.75), bevel=0.04, verts=10)
    m.tube("Handle", [(-0.32, 0, 0.32), (0, 0, 0.28), (0.32, 0, 0.32)], 0.11, verts=10)
    m.ball("Handle", (0.24, 0.24, 0.24), (-0.32, 0, 0.32), 10, 6)
    m.ball("Handle", (0.24, 0.24, 0.24), (0.32, 0, 0.32), 10, 6)
    blade = [(-0.42, 0), (0.42, 0), (0.48, -0.55), (0.36, -0.95), (0, -1.12), (-0.36, -0.95), (-0.48, -0.55)]
    m.side("Plastic", blade, 0.08, loc=(0, -0.05, -1.65), rot=(math.radians(-12), 0, 0), bevel=0.03)
    for s in (-1, 1):
        m.tube("Plastic", [(s * 0.44, -0.06, -1.62), (s * 0.48, -0.1, -2.2), (s * 0.3, -0.16, -2.62)], 0.05, verts=6)
    m.box("Plastic", (0.3, 0.16, 0.3), (0, -0.02, -1.62), 0.06)


def shovel(m):
    # pá de verdade: cabo de madeira, alça em D, pá de aço com pisante
    m.cyl("Wood", 0.085, 2.9, (0, 0, -1.05), bevel=0.03, verts=10)
    m.tube("Grip", [(0, 0, 0.35), (-0.3, 0, 0.55), (-0.3, 0, 0.95), (0.3, 0, 0.95), (0.3, 0, 0.55), (0, 0, 0.35)], 0.06, verts=8)
    m.cyl("Grip", 0.1, 0.5, (0, 0, 0.95), rot=(0, R90, 0), bevel=0.03, verts=10)
    m.cyl("Metal", 0.11, 0.55, (0, 0, -2.45), bevel=0.03, verts=10, r2=0.17)
    blade = [(-0.5, 0), (0.5, 0), (0.52, -0.7), (0.3, -1.15), (0, -1.38), (-0.3, -1.15), (-0.52, -0.7)]
    m.side("Metal", blade, 0.07, loc=(0, 0, -2.7), rot=(math.radians(-8), 0, 0), bevel=0.025)
    m.box("Metal", (1.08, 0.2, 0.08), (0, 0.02, -2.68), 0.03)  # pisante
    m.cyl("Band", 0.1, 0.18, (0, 0, -2.1), bevel=0.03, verts=10)


def pickaxe(m):
    m.cyl("Wood", 0.1, 3.0, (0, 0, 0.75), bevel=0.04, verts=10)
    m.cyl("Band", 0.13, 0.7, (0, 0, -0.05), bevel=0.05, verts=10)  # fita da pegada
    m.cyl("Wood", 0.13, 0.12, (0, 0, -0.68), bevel=0.04, verts=10)
    # cabeça em crescente: duas pontas curvadas, mais grossa no meio
    zc = 2.25
    for s in (-1, 1):
        pts = [(s * (0.2 + 1.3 * i / 6), 0, zc + 0.05 - 0.38 * (i / 6) ** 1.6) for i in range(7)]
        m.tube("Metal", pts, 0.2, verts=8, r_end=0.03, caps=True)
    m.box("Metal", (0.62, 0.48, 0.55), (0, 0, zc), 0.1)
    m.box("Band", (0.68, 0.52, 0.12), (0, 0, zc - 0.2), 0.04)
    m.ball("Gem", (0.2, 0.1, 0.2), (0, -0.25, zc + 0.04), 8, 6)


def jackhammer(m):
    # britadeira: T de pegada no topo, corpo amarelo, ponteira de aço embaixo, mangueira
    m.cyl("Metal", 0.08, 1.5, (0, 0, 0.05), rot=(0, R90, 0), bevel=0.03, verts=8)
    for s in (-1, 1):
        m.cyl("Grip", 0.13, 0.5, (s * 0.55, 0, 0.05), rot=(0, R90, 0), bevel=0.05, verts=10)
    m.box("Body", (0.75, 0.62, 0.45), (0, 0, -0.25), 0.14)
    m.cyl("Body", 0.34, 1.25, (0, 0, -1.05), bevel=0.08, verts=16)
    for z in (-0.65, -0.9, -1.15, -1.4):
        m.torus("Accent", 0.34, 0.045, (0, 0, z), maj=16, mn=4)
    m.cyl("Metal", 0.26, 0.35, (0, 0, -1.8), bevel=0.05, verts=12, r2=0.14)
    m.cyl("Metal", 0.1, 0.9, (0, 0, -2.4), bevel=0.02, verts=8)
    m.cyl("Metal", 0.1, 0.25, (0, 0, -2.95), bevel=0.0, verts=8, r2=0.01)
    m.box("Accent", (0.12, 0.66, 0.24), (0, 0, -0.25), 0.04)
    m.tube("Hose", [(0, 0.32, -0.4), (0, 0.6, -0.6), (0.1, 0.8, -1.2), (0.2, 0.75, -1.9)], 0.07, verts=8)


def drill(m):
    # broca de chão: motor no topo, duas alças laterais e trado em espiral descendo
    m.cyl("Body", 0.45, 0.8, (0, 0, 0.35), bevel=0.14, verts=16)
    m.cyl("Accent", 0.47, 0.14, (0, 0, 0.12), bevel=0.04, verts=16)
    m.box("Body", (0.5, 0.3, 0.3), (0, 0.42, 0.45), 0.1)  # caixinha do motor atrás
    m.cyl("Glow", 0.16, 0.06, (0, -0.44, 0.45), rot=(R90, 0, 0), bevel=0.02, verts=10)
    for s in (-1, 1):
        m.tube("Metal", [(s * 0.4, 0, 0.1), (s * 0.75, 0, 0.0), (s * 1.05, 0, 0.0)], 0.06, verts=8)
        m.cyl("Grip", 0.12, 0.5, (s * 1.05, 0, 0.0), rot=(0, R90, 0), bevel=0.05, verts=10)
    m.cyl("Metal", 0.2, 0.3, (0, 0, -0.17), bevel=0.04, verts=12, r2=0.12)
    m.cyl("Metal", 0.07, 2.4, (0, 0, -1.45), bevel=0.0, verts=8)
    # espiral: fita contínua em hélice (trado)
    m.helix("Metal", 0.06, 0.38, -0.4, -2.5, 3.2, 72, 0.06, taper=0.45)
    m.cyl("Metal", 0.12, 0.35, (0, 0, -2.72), bevel=0.0, verts=8, r2=0.0)


def excavator(m):
    # esteiras
    for s in (-1, 1):
        x = s * 1.25
        m.box("Track", (0.8, 4.4, 0.85), (x, 0, 0.45), 0.35, segs=3)
        for y in (-1.4, -0.47, 0.47, 1.4):
            m.cyl("Metal", 0.26, 0.86, (x, y, 0.42), rot=(0, R90, 0), bevel=0.05, verts=10)
        m.box("Body", (0.84, 3.2, 0.12), (x, 0, 0.92), 0.04)
    # base giratória + chassi
    m.box("Body", (1.8, 3.0, 0.4), (0, 0, 1.05), 0.1)
    m.cyl("Metal", 1.05, 0.3, (0, 0, 1.38), bevel=0.06, verts=20)
    # casco superior
    m.box("Body", (2.7, 3.2, 1.1), (0, 0.35, 2.05), 0.3, segs=3)
    m.box("Accent", (2.74, 0.9, 0.9), (0, 1.75, 2.05), 0.25, segs=3)  # contrapeso
    m.box("Accent", (2.76, 0.12, 0.2), (0, -0.6, 2.25), 0.04)  # faixa
    # assento aberto (montável) e cobertura com 4 colunas
    m.box("Seat", (1.0, 0.9, 0.22), (0, 0.6, 2.72), 0.08)
    m.box("Seat", (1.0, 0.22, 0.95), (0, 1.1, 3.15), 0.1)
    m.box("Metal", (0.5, 0.6, 0.12), (0, -0.25, 2.66), 0.04)  # pedaleira
    for x in (-1.15, 1.15):
        for y in (-0.55, 1.55):
            m.cyl("Metal", 0.07, 2.1, (x, y, 3.65), bevel=0.0, verts=8)
    m.box("Body", (2.7, 2.5, 0.18), (0, 0.5, 4.75), 0.08)
    m.cyl("Light", 0.16, 0.1, (-0.9, -0.62, 4.6), rot=(R90, 0, 0), bevel=0.02, verts=10)
    m.cyl("Light", 0.16, 0.1, (0.9, -0.62, 4.6), rot=(R90, 0, 0), bevel=0.02, verts=10)
    # alavancas
    for s in (-1, 1):
        m.bar("Metal", (s * 0.4, 0.1, 2.7), (s * 0.45, -0.05, 3.25), 0.04, verts=6)
        m.ball("Seat", (0.14, 0.14, 0.14), (s * 0.45, -0.05, 3.28), 8, 6)
    # lança (boom) saindo pela frente direita, braço e caçamba
    bx = 0.85
    p0, p1, p2 = (bx, -1.0, 2.2), (bx, -2.6, 3.7), (bx, -3.9, 3.2)
    m.beam("Body", p0, p1, 0.42, 0.5, bevel=0.1)
    m.beam("Body", p1, p2, 0.42, 0.45, bevel=0.1)
    m.beam("Body", p2, (bx, -4.3, 1.75), 0.36, 0.36, bevel=0.08)
    m.bar("Metal", (bx, -1.0, 1.7), (bx, -2.2, 3.15), 0.09, verts=8)  # pistão
    m.bar("Metal", (bx, -2.5, 4.05), (bx, -3.7, 3.65), 0.08, verts=8)
    for p in (p1, p2, (bx, -4.3, 1.75)):
        m.cyl("Metal", 0.14, 0.6, p, rot=(0, R90, 0), bevel=0.03, verts=10)
    # caçamba: concha em C (abre pra trás, como escavadeira de verdade), laterais e dentes
    cy, cz, R, T = -4.75, 1.05, 0.72, 0.14
    angs = [math.radians(70 + 200 * i / 10) for i in range(11)]
    outer = [(cy + R * math.cos(a), cz + R * math.sin(a)) for a in angs]
    inner = [(cy + (R - T) * math.cos(a), cz + (R - T) * math.sin(a)) for a in angs]
    o = m.prism("Metal", [(z, y) for y, z in outer + list(reversed(inner))], -0.55, 0.55, bevel=0.03)
    o.rotation_euler = (0, -R90, 0)
    o.location = (bx, 0, 0)
    for sx in (-1, 1):
        o = m.prism("Body", [(z, y) for y, z in outer] + [(cz, cy)], -0.05, 0.05, bevel=0.02)
        o.rotation_euler = (0, -R90, 0)
        o.location = (bx + sx * 0.55, 0, 0)
    for k in range(5):
        x = bx - 0.44 + k * 0.22
        m.cyl("Teeth", 0.08, 0.32, (x, cy + 0.12, cz - R - 0.02), rot=(math.radians(-95), 0, 0), bevel=0.0, verts=6, r2=0.015)
    # escapamento
    m.cyl("Metal", 0.09, 0.7, (-1.0, 1.4, 2.9), bevel=0.02, verts=8)


# ---------------------------------------------------------------- baldes e mochilas

def _straps(m, w, top, bottom):
    """Alças de ombro: saem da bolsa, passam por cima do ombro e descem pela frente do peito (y=-1)."""
    for s in (-1, 1):
        m.tube("Strap", [(s * w, 0.05, top), (s * w, -0.05, top + 0.28), (s * w, -0.5, top + 0.42), (s * w, -1.0, top + 0.2),
                         (s * w, -1.08, top - 0.3), (s * w, -1.08, bottom + 0.3), (s * w, -0.6, bottom - 0.05), (s * w, 0.05, bottom)],
               0.07, verts=6)


def _sand_heap(m, r, z, h, seed=0, yc=0.6):
    m.lathe("Sand", [(0, z + h), (r * 0.4, z + h * 0.9), (r * 0.8, z + h * 0.5), (r, z), (0, z)], loc=(0, yc, 0), steps=16)
    import random
    rnd = random.Random(seed)
    for k in range(4):
        a = k / 4 * math.tau + rnd.uniform(-0.3, 0.3)
        rr = rnd.uniform(0.45, 0.65) * r
        s = rnd.uniform(0.38, 0.5) * r
        m.ball("Sand", (s, s, s * 0.8), (rr * math.cos(a), yc + rr * math.sin(a), z + h * 0.38), 8, 6)


def pail(m):
    # baldinho de praia com borda, alça e areia em cima
    yc = 0.6
    m.lathe("Plastic", [(0, -0.55), (0.42, -0.55), (0.55, 0.45), (0.62, 0.5), (0.62, 0.58), (0.5, 0.58), (0.44, -0.4), (0, -0.4)],
            loc=(0, yc, 0), steps=20)
    m.torus("Accent", 0.5, 0.05, (0, yc, -0.1), maj=20, mn=4)
    m.tube("Handle", [(-0.6, yc, 0.45)] + [(-0.6 * math.cos(t), yc - 0.0, 0.45 + 0.45 * math.sin(t)) for t in [i / 8 * math.pi for i in range(1, 8)]] + [(0.6, yc, 0.45)], 0.04, verts=6)
    o = m.lathe("Sand", [(0, 0.78), (0.25, 0.7), (0.45, 0.55), (0.55, 0.45), (0, 0.45)], loc=(0, yc, 0), steps=16)
    m.ball("Accent", (0.3, 0.3, 0.12), (0.25, yc - 0.08, 0.72), 8, 6)  # estrelinha? conchinha em cima
    _straps(m, 0.32, 0.4, -0.45)


def bucket(m):
    # balde de obra grande: metal com aro, areia transbordando
    yc = 0.85
    m.lathe("Metal", [(0, -0.85), (0.62, -0.85), (0.8, 0.7), (0.86, 0.75), (0.86, 0.82), (0.74, 0.82), (0.58, -0.7), (0, -0.7)],
            loc=(0, yc, 0), steps=24)
    for z in (-0.4, 0.2):
        m.torus("Accent", 0.68 + 0.1 * (z + 0.85), 0.05, (0, yc, z), maj=24, mn=4)
    m.lathe("Sand", [(0, 1.3), (0.35, 1.18), (0.65, 0.95), (0.84, 0.75), (0, 0.75)], loc=(0, yc, 0), steps=18)
    for k, a in enumerate((0.5, 2.1, 3.9)):
        m.ball("Sand", (0.38, 0.38, 0.25), (0.55 * math.cos(a), yc + 0.55 * math.sin(a), 0.95), 8, 6)
    _straps(m, 0.42, 0.6, -0.65)


def backpack(m):
    # mochila de lona com bolso, abas e areia saindo pela boca
    m.box("Bag", (1.9, 1.1, 2.1), (0, 0.6, 0), 0.38, segs=3)
    m.box("Accent", (1.3, 0.35, 0.9), (0, 1.22, -0.45), 0.18, segs=2)  # bolso
    m.box("Bag", (1.4, 0.12, 0.35), (0, 1.38, -0.05), 0.06)  # aba do bolso
    m.box("Strap", (0.22, 0.12, 0.7), (0, 1.43, -0.25), 0.05)
    for s in (-1, 1):
        m.box("Accent", (0.3, 0.8, 0.8), (s * 1.0, 0.6, -0.4), 0.12)  # bolsos laterais
    m.torus("Accent", 0.62, 0.08, (0, 0.6, 1.02), maj=16, mn=6)  # boca com cordão
    _sand_heap(m, 0.62, 1.0, 0.75, seed=3)
    _straps(m, 0.55, 0.75, -0.8)
    m.cyl("Accent", 0.1, 0.1, (0, 0.6, 1.4), bevel=0.0, verts=6)


def mega_tank(m):
    # mochila mega: tanque com janela de vidro mostrando a areia, tampa e alças de metal
    yc = 1.15
    m.cyl("Body", 1.05, 3.0, (0, yc, 0), bevel=0.3, verts=24, segs=3)
    m.cyl("Glass", 0.98, 2.1, (0, yc - 0.12, 0.0), bevel=0.05, verts=24)
    m.cyl("Sand", 0.9, 1.4, (0, yc - 0.18, -0.35), bevel=0.05, verts=20)
    for z in (-1.1, 1.1):
        m.torus("Metal", 1.07, 0.09, (0, yc, z), maj=24, mn=6)
    m.cyl("Metal", 0.55, 0.3, (0, yc, 1.6), bevel=0.08, verts=16)
    m.cyl("Accent", 0.35, 0.3, (0, yc, 1.85), bevel=0.08, verts=16)
    m.lathe("Sand", [(0, 2.3), (0.22, 2.2), (0.35, 2.0), (0, 2.0)], loc=(0, yc, 0), steps=12)
    m.cyl("Metal", 0.55, 0.3, (0, yc, -1.6), bevel=0.08, verts=16)
    m.box("Strap", (1.6, 0.25, 2.6), (0, 0.1, 0), 0.1)
    _straps(m, 0.6, 0.85, -0.9)
    for s in (-1, 1):
        m.tube("Hose", [(s * 1.05, yc, 1.4), (s * 1.35, yc - 0.3, 0.6), (s * 1.3, yc - 0.4, -0.6), (s * 1.0, yc, -1.4)], 0.08, verts=8)
    for k in range(3):
        m.cyl("Glow", 0.07, 0.06, (-0.5 + k * 0.25, yc - 1.04, 1.3), rot=(R90, 0, 0), bevel=0.0, verts=8)


TOOLS = [("Tool_Glove", glove), ("Tool_BeachShovel", beach_shovel), ("Tool_Shovel", shovel), ("Tool_Pickaxe", pickaxe),
         ("Tool_Jackhammer", jackhammer), ("Tool_Drill", drill), ("Vehicle_Excavator", excavator)]
BAGS = [("Bag_Pail", pail), ("Bag_Bucket", bucket), ("Bag_Backpack", backpack), ("Bag_MegaTank", mega_tank)]
BUILDERS = TOOLS + BAGS

SAND = (240, 210, 140)
COLORS = {
    "*": {"Metal": (170, 180, 196), "Grip": (48, 52, 64), "Sand": SAND, "Strap": (60, 66, 84), "Glass": (150, 220, 255),
          "Glow": (90, 240, 255), "Light": (255, 240, 150), "Teeth": (210, 215, 225), "Hose": (50, 54, 66)},
    "Tool_Glove": {"Glove": (255, 196, 60), "Cuff": (40, 140, 230), "Grip": (230, 80, 60)},
    "Tool_BeachShovel": {"Plastic": (255, 90, 140), "Handle": (255, 214, 60)},
    "Tool_Shovel": {"Wood": (196, 132, 78), "Grip": (40, 44, 56), "Band": (232, 70, 60)},
    "Tool_Pickaxe": {"Wood": (176, 112, 64), "Band": (60, 140, 230), "Gem": (90, 240, 255)},
    "Tool_Jackhammer": {"Body": (255, 200, 40), "Accent": (40, 44, 56)},
    "Tool_Drill": {"Body": (255, 110, 40), "Accent": (40, 44, 56)},
    "Vehicle_Excavator": {"Body": (255, 196, 40), "Accent": (52, 56, 70), "Track": (58, 62, 76), "Seat": (220, 60, 60)},
    "Bag_Pail": {"Plastic": (40, 190, 230), "Accent": (255, 120, 160), "Handle": (255, 220, 70)},
    "Bag_Bucket": {"Metal": (150, 196, 230), "Accent": (60, 110, 180)},
    "Bag_Backpack": {"Bag": (240, 110, 70), "Accent": (255, 190, 70), "Strap": (70, 60, 80)},
    "Bag_MegaTank": {"Body": (130, 90, 230), "Accent": (255, 200, 60)},
}

if __name__ == "__main__":
    args = sys.argv[1:]
    only = args[2:]
    if args[0] == "render":
        os.makedirs(args[1], exist_ok=True)
        render_sheet([b for b in TOOLS if not only or b[0] in only], COLORS, os.path.join(args[1], "CAP_tools.png"),
                     "Ferramentas de cavar  ·  nível 1 a 7", cols=4)
        render_sheet([b for b in BAGS if not only or b[0] in only], COLORS, os.path.join(args[1], "CAP_bags.png"),
                     "Baldes e mochilas de areia  ·  4 tamanhos", cols=4, view=(1.0, 0.7, 0.5))
    elif args[0] == "export":
        export_fbx(BUILDERS, args[1])
