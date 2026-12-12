# Ferramentas do jogador, do nível 1 ao 6 (aspiram a água). Origem na empunhadura (onde a mão
# fecha), bico apontando pra -Y (frente). Papéis: Body, Accent, Metal, Dark, Grip, Glass (vidro do
# reservatório), Water (água dentro do vidro), Glow (neon).
#   1 Tool_Straw       canudo de dobrinha listrado
#   2 Tool_HandVac     aspirador de mão com copinho de água
#   3 Tool_PoolVac     cabo de aspirar piscina com escova larga
#   4 Tool_VacBlaster  bazuca de sucção com boca larga
#   5 Tool_TwinTurbo   turbo duplo com hélices aparentes
#   6 Tool_Industrial  aspirador industrial gigante (duas mãos)
#   python3 tools.py render <pasta>   |   python3 tools.py export <arquivo.fbx>
import math
import bpy  # noqa: F401
from mathutils import Vector
from kit import Model, main  # noqa: F401

PI = math.pi


def _dir(pitch_deg):
    """Direção pra frente (-Y) inclinada pra baixo pitch graus."""
    p = math.radians(pitch_deg)
    return Vector((0, -math.cos(p), -math.sin(p)))


def straw(m):
    r = 0.16
    pts = [Vector((0, 0.9, 0))]
    for i in range(1, 9):
        pts.append(Vector((0, 0.9 - i * 0.3, 0)))
    bend0 = pts[-1]
    d = _dir(50)
    tail = [bend0 + Vector((0, -0.12, -0.04)), bend0 + Vector((0, -0.2, -0.12))]
    tail += [tail[-1] + d * (0.3 * k) for k in range(1, 4)]
    path = pts + tail
    for i, (a, b) in enumerate(zip(path, path[1:])):
        m.bar("Body" if i % 2 == 0 else "Accent", a, b + (b - a).normalized() * 0.01, r, verts=12, caps=(i in (0, len(path) - 2)))
    for k in range(3):  # sanfoninha da dobra
        p = bend0 + Vector((0, -0.04 - 0.06 * k, -0.02 * k))
        m.torus("Accent", r, 0.04, tuple(p), rot=(PI / 2 - 0.4 * k, 0, 0), maj=12, mn=4)
    m.torus("Glow", r * 0.75, 0.035, tuple(path[-1]), rot=(d.to_track_quat("Z", "Y").to_euler()), maj=12, mn=4)


def hand_vac(m):
    m.beam("Body", (0, 0.2, -0.45), (0, -0.05, 0.4), 0.32, 0.38, bevel=0.1)
    m.box("Grip", (0.36, 0.3, 0.55), (0, 0.13, -0.15), 0.12, rot=(-0.28, 0, 0))
    m.cyl("Body", 0.45, 1.5, (0, -0.25, 0.68), rot=(PI / 2, 0, 0), bevel=0.15, verts=18)
    m.ball("Body", (0.9, 0.5, 0.9), (0, 0.5, 0.68), seg=16, ring=8)
    m.bar("Body", (0, 0.55, 0.65), (0, 0.25, -0.45), 0.15, verts=10)
    for k in range(4):
        m.box("Dark", (0.94, 0.08, 0.12), (0, 0.25 - k * 0.18, 0.85), 0.03)
    m.box("Glow", (0.18, 0.3, 0.08), (0, -0.4, 1.13), 0.04)
    m.cyl("Glass", 0.47, 0.75, (0, -1.35, 0.65), rot=(PI / 2, 0, 0), bevel=0.06, verts=18)
    m.cyl("Water", 0.4, 0.68, (0, -1.35, 0.52), rot=(PI / 2, 0, 0), bevel=0.04, verts=16, segs=1)
    m.cyl("Accent", 0.5, 0.12, (0, -1.0, 0.65), rot=(PI / 2, 0, 0), bevel=0.04, verts=18)
    d = _dir(18)
    a = Vector((0, -1.75, 0.6))
    m.cyl("Accent", 0.42, 1.0, tuple(a + d * 0.5), rot=d.to_track_quat("Z", "Y").to_euler(), r2=0.17, bevel=0.04, verts=16)
    m.torus("Dark", 0.17, 0.05, tuple(a + d * 1.0), rot=d.to_track_quat("Z", "Y").to_euler(), maj=12, mn=4)


def pool_vac(m):
    a = Vector((0, 0.8, 0.25))
    d = _dir(22)
    L = 4.4
    b = a + d * L
    m.bar("Metal", a, b, 0.09, verts=10)
    m.cyl("Grip", 0.15, 1.1, tuple(a + d * 0.75), rot=d.to_track_quat("Z", "Y").to_euler(), bevel=0.05, verts=12)
    m.cyl("Accent", 0.13, 0.2, tuple(a + d * 2.2), rot=d.to_track_quat("Z", "Y").to_euler(), bevel=0.04, verts=12)
    m.ball("Accent", 0.3, tuple(a), seg=10, ring=6)
    # cabeça de aspirar: corpo largo + escova + rodinhas
    h = b + Vector((0, -0.25, -0.15))
    m.box("Body", (2.0, 0.75, 0.32), tuple(h), 0.13)
    m.box("Body", (0.55, 0.55, 0.45), tuple(h + Vector((0, 0.15, 0.3))), 0.15, rot=(0.3, 0, 0))
    m.box("Accent", (1.9, 0.18, 0.18), tuple(h + Vector((0, -0.42, -0.12))), 0.06)
    for k in range(12):
        x = -0.88 + k * 0.16
        m.box("Dark", (0.08, 0.1, 0.16), tuple(h + Vector((x, -0.42, -0.27))), 0.0)
    for sx in (-1, 1):
        m.cyl("Dark", 0.14, 0.12, tuple(h + Vector((sx * 1.04, 0.15, -0.12))), rot=(0, PI / 2, 0), bevel=0.04, verts=12)
    # mangueira enrolada saindo da cabeça
    hp = h + Vector((0, 0.45, 0.35))
    pts = [hp + Vector((0.25 * math.sin(t * 1.3), 0.35 * t, 0.12 * math.sin(t * 2.6))) for t in [i * 0.35 for i in range(9)]]
    m.tube("Hose", [tuple(p) for p in pts], 0.1, cyclic=False)


def vac_blaster(m):
    m.beam("Grip", (0, 0.2, -0.55), (0, -0.05, 0.35), 0.3, 0.42, bevel=0.12)
    m.box("Dark", (0.12, 0.28, 0.12), (0, -0.25, 0.1), 0.04)
    m.cyl("Body", 0.58, 2.4, (0, -0.45, 0.72), rot=(PI / 2, 0, 0), bevel=0.18, verts=20)
    m.ball("Accent", (1.05, 0.7, 1.05), (0, 0.78, 0.72), seg=16, ring=8)
    for y in (0.25, -0.5, -1.25):
        m.cyl("Accent", 0.61, 0.14, (0, y, 0.72), rot=(PI / 2, 0, 0), bevel=0.04, verts=20)
    m.lathe("Accent", [(0.5, 0), (0.62, 0.35), (0.9, 0.7), (1.08, 0.95), (1.0, 1.0), (0.82, 0.8), (0.5, 0.45), (0.45, 0.3)],
            loc=(0, -1.6, 0.72), rot=(PI / 2, 0, 0), steps=20, sharp=50)
    m.torus("Glow", 0.98, 0.06, (0, -2.55, 0.72), rot=(PI / 2, 0, 0), maj=20, mn=5)
    m.cyl("Dark", 0.55, 0.1, (0, -2.0, 0.72), rot=(PI / 2, 0, 0), bevel=0.02, verts=16)
    # reservatório de vidro em cima
    m.cyl("Glass", 0.3, 1.5, (0, -0.5, 1.45), rot=(PI / 2, 0, 0), bevel=0.08, verts=14)
    m.cyl("Water", 0.25, 1.4, (0, -0.5, 1.4), rot=(PI / 2, 0, 0), bevel=0.04, verts=12, segs=1)
    for y in (0.3, -1.3):
        m.box("Metal", (0.3, 0.16, 0.5), (0, y, 1.2), 0.05)
    for sx in (-1, 1):
        m.prism("Body", [(0.3, 0.2), (0.9, 0.2), (0.55, 0.75)], sx * 0.55, sx * 0.55 + sx * 0.12, bevel=0.04, plane="YZ")
        m.box("Body", (0.12, 0.8, 0.5), (sx * 0.58, 0.1, 0.72), 0.05)


def twin_turbo(m):
    m.beam("Grip", (0, 0.25, -0.55), (0, 0.0, 0.35), 0.32, 0.42, bevel=0.12)
    m.box("Body", (1.9, 2.0, 0.95), (0, -0.3, 0.8), 0.32)
    m.box("Accent", (1.95, 0.25, 1.0), (0, 0.3, 0.8), 0.1)
    m.box("Dark", (1.0, 0.6, 0.12), (0, -0.2, 1.3), 0.05)
    m.box("Glow", (0.7, 0.35, 0.06), (0, -0.2, 1.36), 0.03)
    for sx in (-1, 1):
        x = sx * 0.55
        m.lathe("Metal", [(0.42, 0), (0.46, 0.2), (0.58, 1.0), (0.66, 1.25), (0.6, 1.3), (0.5, 1.05), (0.38, 0.25)],
                loc=(x, -1.15, 0.8), rot=(PI / 2, 0, 0), steps=18, sharp=50)
        m.torus("Glow", 0.6, 0.05, (x, -2.45, 0.8), rot=(PI / 2, 0, 0), maj=18, mn=4)
        m.cyl("Dark", 0.42, 0.08, (x, -1.6, 0.8), rot=(PI / 2, 0, 0), bevel=0.0, verts=14)
        m.ball("Accent", (0.24, 0.3, 0.24), (x, -1.7, 0.8), seg=10, ring=6)
        for k in range(6):  # pás da hélice
            a = k / 6 * math.tau
            m.box("Accent", (0.12, 0.04, 0.38), (x + 0.2 * math.cos(a), -1.68, 0.8 + 0.2 * math.sin(a)), 0.0,
                  rot=(0.5, -a + PI / 2, 0))
    m.bar("Metal", (0, 0.65, 1.0), (0, 1.0, 1.55), 0.1)
    m.box("Grip", (0.3, 0.9, 0.3), (0, 0.6, 1.65), 0.12)


def industrial(m):
    m.beam("Grip", (0, 0.3, -0.6), (0, 0.0, 0.4), 0.34, 0.46, bevel=0.13)
    R = 1.15
    zc = 1.05
    m.cyl("Body", R, 3.2, (0, -1.2, zc), rot=(PI / 2, 0, 0), bevel=0.25, verts=24)
    m.ball("Metal", (2.0, 1.0, 2.0), (0, 0.4, zc), seg=18, ring=8)
    for k in range(5):  # faixas de perigo
        m.cyl("Accent" if k % 2 == 0 else "Dark", R + 0.04, 0.32, (0, -0.15 - k * 0.32, zc), rot=(PI / 2, 0, 0),
              bevel=0.03, verts=24, segs=1)
    m.lathe("Metal", [(1.0, 0), (1.12, 0.25), (1.45, 0.75), (1.9, 1.25), (2.05, 1.4), (1.95, 1.48), (1.75, 1.3),
                      (1.25, 0.8), (0.95, 0.3)], loc=(0, -2.75, zc), rot=(PI / 2, 0, 0), steps=24, sharp=50)
    m.torus("Glow", 1.98, 0.09, (0, -4.18, zc), rot=(PI / 2, 0, 0), maj=24, mn=5)
    m.cyl("Dark", 1.05, 0.1, (0, -3.05, zc), rot=(PI / 2, 0, 0), bevel=0.0, verts=20)
    for k in range(5):  # grade da boca
        x = -0.8 + k * 0.4
        h = math.sqrt(max(0.0, 1.5 ** 2 - x * x))
        m.beam("Metal", (x, -3.6, zc - h * 0.82), (x, -3.6, zc + h * 0.82), 0.09, 0.09, bevel=0.02)
    m.ball("Glow", (0.5, 0.3, 0.5), (0, -3.1, zc), seg=12, ring=6)
    # alça de cima e escapamentos
    for y in (-0.5, -2.0):
        m.bar("Metal", (0, y, zc + R - 0.05), (0, y, zc + R + 0.55), 0.1, verts=10)
    m.cyl("Grip", 0.17, 1.8, (0, -1.25, zc + R + 0.6), rot=(PI / 2, 0, 0), bevel=0.06, verts=12)
    for sx in (-1, 1):
        a = Vector((sx * 0.6, 0.75, zc + 0.5))
        b = Vector((sx * 0.85, 1.2, zc + 1.7))
        m.bar("Metal", a, b, 0.16, verts=12)
        m.cyl("Dark", 0.2, 0.2, tuple(b), rot=(b - a).to_track_quat("Z", "Y").to_euler(), bevel=0.04, verts=12)
        for k in range(4):  # aletas
            m.box("Metal", (0.12, 0.25, 1.3), (sx * (R + 0.05), -1.6 - k * 0.3, zc), 0.04)
    m.cyl("Dark", 0.32, 0.12, (R + 0.02, -0.6 + 0.5, zc + 0.45), rot=(0, PI / 2, 0), bevel=0.03, verts=14)
    m.cyl("Glow", 0.24, 0.06, (R + 0.1, -0.1, zc + 0.45), rot=(0, PI / 2, 0), bevel=0.0, verts=12)


BUILDERS = [
    ("Tool_Straw", straw),
    ("Tool_HandVac", hand_vac),
    ("Tool_PoolVac", pool_vac),
    ("Tool_VacBlaster", vac_blaster),
    ("Tool_TwinTurbo", twin_turbo),
    ("Tool_Industrial", industrial),
]

COLORS = {
    "*": {"Dark": (45, 48, 62), "Metal": (185, 195, 210), "Grip": (55, 58, 75), "Glass": (200, 235, 255),
          "Water": (40, 170, 255), "Glow": (80, 245, 255), "Hose": (70, 90, 120)},
    "Tool_Straw": {"Body": (255, 255, 255), "Accent": (255, 80, 110)},
    "Tool_HandVac": {"Body": (90, 200, 255), "Accent": (255, 200, 50)},
    "Tool_PoolVac": {"Body": (40, 120, 230), "Accent": (255, 210, 60), "Grip": (255, 120, 60)},
    "Tool_VacBlaster": {"Body": (120, 230, 120), "Accent": (255, 120, 40)},
    "Tool_TwinTurbo": {"Body": (180, 110, 255), "Accent": (255, 220, 70)},
    "Tool_Industrial": {"Body": (255, 150, 40), "Accent": (255, 215, 40), "Dark": (40, 42, 52)},
}

LABELS = {
    "Tool_Straw": "1 Canudo", "Tool_HandVac": "2 Aspirador de Mão", "Tool_PoolVac": "3 Aspirador de Piscina",
    "Tool_VacBlaster": "4 Bazuca de Sucção", "Tool_TwinTurbo": "5 Turbo Duplo", "Tool_Industrial": "6 Industrial Gigante",
}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "tools", "Aspire o Oceano · ferramentas (nível 1 a 6)", labels=LABELS, yaw=-55,
         view=(0.4, -1.0, 0.6), rows=2, row_gap=0.5, scales={"Tool_Straw": 1.6, "Tool_HandVac": 1.3})
