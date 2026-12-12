# Tanques de costas em 3 tamanhos. Origem no ponto que encosta no meio das costas do boneco
# (altura do meio do tronco), o tanque cresce pra +Y (pra trás do jogador, que olha pra -Y).
# O vidro (Glass) é a casca transparente e a água (Water) é um cilindro separado dentro dele:
# o jogo encolhe a Water no eixo vertical (mantendo a base no lugar) pra mostrar o nível do tanque.
# Papéis: Glass, Water, Metal (tampas e cintas), Strap (alças e placa das costas), Accent, Glow.
#   python3 tanks.py render <pasta>   |   python3 tanks.py export <arquivo.fbx>
import math
import bpy  # noqa: F401
from kit import Model, main  # noqa: F401

PI = math.pi


def _straps(m, w=0.75, top=0.85, bot=-0.75):
    m.box("Strap", (1.5, 0.18, 1.7), (0, 0.1, 0.05), 0.08)
    for sx in (-1, 1):
        x = sx * w * 0.6
        m.tube("Strap", [(x, 0.05, top - 0.1), (x, -0.25, top + 0.12), (x, -0.85, top), (x, -1.15, top - 0.6),
                         (x, -1.1, bot + 0.3), (x, -0.6, bot), (x, 0.05, bot + 0.1)], 0.07, bevel_res=0)


def _jar(m, x, y, r, h, z0, cap=0.22, bands=1):
    """Cilindro de vidro com tampas de metal e água dentro (base da água na base do vidro)."""
    m.cyl("Glass", r, h, (x, y, z0 + h / 2), bevel=0.06, verts=18)
    m.cyl("Water", r - 0.07, h - 0.12, (x, y, z0 + 0.06 + (h - 0.12) / 2), bevel=0.04, verts=16, segs=1)
    m.cyl("Metal", r + 0.05, cap, (x, y, z0 - cap / 2 + 0.04), bevel=0.06, verts=18)
    m.cyl("Metal", r + 0.05, cap, (x, y, z0 + h + cap / 2 - 0.04), bevel=0.06, verts=18)
    for k in range(bands):
        z = z0 + h * (k + 1) / (bands + 1)
        m.cyl("Accent", r + 0.03, 0.1, (x, y, z), bevel=0.03, verts=18, segs=1)


def tank_small(m):
    _straps(m)
    _jar(m, 0, 0.75, 0.55, 1.4, -0.7)
    m.cyl("Metal", 0.18, 0.25, (0, 0.75, 0.95), bevel=0.05, verts=10)
    m.ball("Accent", (0.4, 0.4, 0.22), (0, 0.75, 1.1), seg=10, ring=6)


def tank_medium(m):
    _straps(m)
    for sx in (-1, 1):
        _jar(m, sx * 0.5, 0.65, 0.46, 1.8, -0.9, bands=1)
    m.box("Metal", (1.9, 0.5, 0.2), (0, 0.65, -0.25), 0.06)
    m.box("Metal", (1.9, 0.5, 0.2), (0, 0.65, 0.5), 0.06)
    m.bar("Metal", (-0.5, 0.65, 1.12), (0.5, 0.65, 1.12), 0.09, verts=10)
    m.cyl("Metal", 0.12, 0.35, (0, 0.65, 1.27), bevel=0.03, verts=10)
    m.cyl("Accent", 0.22, 0.1, (0, 0.65, 1.47), bevel=0.03, verts=12)
    m.cyl("Dark", 0.24, 0.1, (0, 1.12, 0.5), rot=(PI / 2, 0, 0), bevel=0.03, verts=14)
    m.cyl("Glow", 0.18, 0.04, (0, 1.17, 0.5), rot=(PI / 2, 0, 0), bevel=0.0, verts=12)


def tank_large(m):
    _straps(m, top=1.0, bot=-0.85)
    y, r, h, z0 = 1.05, 0.95, 2.1, -1.0
    m.cyl("Glass", r, h, (0, y, z0 + h / 2), bevel=0.08, verts=22)
    m.cyl("Water", r - 0.08, h - 0.14, (0, y, z0 + 0.07 + (h - 0.14) / 2), bevel=0.05, verts=18, segs=1)
    m.lathe("Metal", [(0, -0.5), (0.55, -0.45), (0.88, -0.25), (1.0, 0.0), (1.0, 0.08), (0, 0.08)], loc=(0, y, z0), steps=22)
    m.lathe("Metal", [(0, 0.5), (0.55, 0.45), (0.88, 0.25), (1.0, 0.0), (1.0, -0.08), (0, -0.08)], loc=(0, y, z0 + h),
            steps=22)
    for k in range(6):  # gaiola
        a = k / 6 * math.tau + PI / 6
        x, yy = math.cos(a) * (r + 0.1), y + math.sin(a) * (r + 0.1)
        m.bar("Accent", (x, yy, z0 - 0.05), (x, yy, z0 + h + 0.05), 0.07, verts=8)
    for z in (z0 + 0.6, z0 + h - 0.6):
        m.torus("Accent", r + 0.1, 0.07, (0, y, z), maj=22, mn=5)
    m.cyl("Metal", 0.22, 0.4, (0, y, z0 + h + 0.6), bevel=0.05, verts=12)
    m.torus("Glow", 0.28, 0.07, (0, y, z0 + h + 0.82), maj=14, mn=5)
    for sx in (-1, 1):
        m.ball("Glow", 0.2, (sx * 0.75, y + 0.65, z0 + h + 0.25), seg=8, ring=5)
    m.cyl("Dark", 0.32, 0.12, (0, y + r + 0.08, z0 + 0.35), rot=(PI / 2, 0, 0), bevel=0.03, verts=16)
    m.cyl("Glow", 0.24, 0.05, (0, y + r + 0.15, z0 + 0.35), rot=(PI / 2, 0, 0), bevel=0.0, verts=14)


BUILDERS = [
    ("Tank_Small", tank_small),
    ("Tank_Medium", tank_medium),
    ("Tank_Large", tank_large),
]

COLORS = {
    "*": {"Glass": (205, 238, 255), "Water": (35, 165, 255), "Metal": (190, 200, 215), "Strap": (60, 64, 82),
          "Dark": (45, 48, 62), "Glow": (90, 245, 255)},
    "Tank_Small": {"Accent": (255, 90, 110)},
    "Tank_Medium": {"Accent": (255, 200, 50)},
    "Tank_Large": {"Accent": (255, 140, 40), "Glow": (120, 255, 160)},
}

LABELS = {"Tank_Small": "Tanque P", "Tank_Medium": "Tanque M", "Tank_Large": "Tanque G"}

if __name__ == "__main__":
    # de costas pra câmera (+Y), que é como o jogador vê o tanque
    main(BUILDERS, COLORS, "tanks", "Aspire o Oceano · tanques de costas", labels=LABELS, yaw=160, gap=0.5,
         view=(0.5, -1.0, 0.45))
