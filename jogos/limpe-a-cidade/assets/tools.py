# Ferramentas de limpeza, uma por nível: escova de dentes gigante -> esponja -> rodo e balde ->
# mangueira -> lava-jato de costas -> canhão de água com tanque.
# Origem = ponto onde a mão direita segura (vira o Handle da Tool). Ponta/jato aponta pra frente (-Y).
# Mochila do lava-jato: origem no meio da face que encosta nas costas (solda no UpperTorso).
# Papéis: Body (cor principal do nível), Grip (borracha), Accent (detalhe), Metal, Bristle,
# Bubble (espuma, semitransparente), Water, Glass, Glow (neon), Hole (furinhos da esponja), Dark.
#   python3 tools.py render <pasta>  |  python3 tools.py export <arquivo.fbx>
import math
from kit import main


def toothbrush(m):
    # cabo com curvinha, empunhadura de borracha, cabeça com fileiras de cerdas e a pasta em zigue-zague
    m.box("Body", (0.42, 3.6, 0.36), (0, -1.0, 0), 0.16, segs=3)
    m.box("Body", (0.5, 1.2, 0.34), (0, 1.1, 0), 0.15, segs=3)
    m.box("Body", (0.66, 1.5, 0.28), (0, -3.25, 0.02), 0.13, segs=3)  # cabeça
    m.box("Grip", (0.46, 1.6, 0.4), (0, 0.3, 0.02), 0.16, segs=3)
    for k in range(4):
        m.box("Accent", (0.5, 0.1, 0.44), (0, -0.25 + k * 0.36, 0.02), 0.04, segs=1)
    for row in range(6):
        y = -3.85 + row * 0.24
        m.box("Bristle" if row % 2 == 0 else "Accent", (0.58, 0.17, 0.5), (0, y, 0.38), 0.07, segs=1)
    # pasta de dente em onda por cima das cerdas
    pts = [(0.16 * math.sin(i * 1.3), -3.95 + i * 0.22, 0.72 + 0.04 * math.sin(i * 2.1)) for i in range(7)]
    m.pipe("Paste", pts, 0.14, verts=8, res=4)


def sponge(m):
    # bloco de esponja macia com a camada verde de fibra por cima e furinhos
    m.box("Body", (1.5, 1.0, 0.75), (0, 0, 0), 0.22, segs=3)
    m.box("Accent", (1.56, 1.06, 0.26), (0, 0, 0.5), 0.1, segs=2)
    holes = [(-0.45, -0.51, 0.1), (0.1, -0.51, -0.15), (0.48, -0.51, 0.12), (-0.15, -0.51, 0.2),
             (0.3, -0.51, -0.05), (-0.5, -0.51, -0.2), (0.62, -0.1, 0.0), (-0.76, 0.2, -0.1), (0.76, 0.25, 0.15)]
    for x, y, z in holes:
        if abs(x) > 0.7:
            m.ball("Hole", (0.04, 0.16, 0.13), (x + (0.005 if x > 0 else -0.005), y, z), 10, 6)
        else:
            m.ball("Hole", (0.16, 0.04, 0.13), (x, y - 0.005, z), 10, 6)
    for (x, y, z, s) in ((-0.3, 0.1, 0.78, 0.42), (0.15, -0.15, 0.82, 0.5), (0.5, 0.2, 0.74, 0.32),
                         (-0.05, 0.3, 0.92, 0.3), (0.62, -0.25, 0.7, 0.22)):
        m.ball("Bubble", s, (x, y, z), 12, 8)


def squeegee(m):
    # rodo: cabo comprido, suporte e lâmina de borracha larga
    m.cyl("Body", 0.11, 4.2, (0, -1.5, 0), rot=(math.radians(90), 0, 0), bevel=0.05, verts=12)
    m.cyl("Grip", 0.16, 1.0, (0, 0.2, 0), rot=(math.radians(90), 0, 0), bevel=0.06, verts=12)
    m.ball("Grip", (0.36, 0.3, 0.36), (0, 0.75, 0), 12, 8)
    m.box("Accent", (2.6, 0.3, 0.5), (0, -3.7, 0), 0.12, segs=2)  # suporte
    m.box("Metal", (2.7, 0.14, 0.14), (0, -3.85, 0), 0.05, segs=1)
    m.box("Dark", (2.75, 0.16, 0.32), (0, -3.98, -0.02), 0.06, segs=2)  # borracha
    m.box("Accent", (0.4, 0.5, 0.4), (0, -3.45, 0), 0.12, segs=2)


def bucket(m):
    # balde com água e espuma; origem no meio da alça (pendura na mão esquerda)
    top, bot = -0.55, -2.35
    m.lathe("Body", [(0.0, bot), (0.78, bot), (0.84, bot + 0.08), (1.05, top - 0.05), (1.14, top), (1.14, top + 0.1),
                     (1.0, top + 0.1), (0.95, top - 0.05), (0.72, bot + 0.18), (0.0, bot + 0.18)], steps=24, sharp=50)
    for z in (bot + 0.55, bot + 1.15):
        r = 0.84 + (z - bot) / (top - bot) * 0.21
        m.torus("Accent", r + 0.03, 0.05, (0, 0, z), maj=24, mn=6)
    m.cyl("Water", 0.94, 0.1, (0, 0, top - 0.32), bevel=0.0, verts=24)
    for (x, y, s) in ((-0.3, 0.2, 0.5), (0.35, -0.1, 0.55), (0.0, 0.5, 0.4), (0.5, 0.42, 0.36), (-0.45, -0.35, 0.4),
                      (0.05, -0.5, 0.38), (-0.6, 0.35, 0.3)):
        m.ball("Bubble", (s, s, s * 0.55), (x, y, top - 0.22), 12, 6)
    # alça em arco
    pts = [(-1.08, 0, top - 0.05)] + [(-math.cos(a) * 1.08, 0, top - 0.05 + math.sin(a) * 0.55) for a in
                                     [math.radians(d) for d in range(20, 180, 20)]] + [(1.08, 0, top - 0.05)]
    for a, b in zip(pts, pts[1:]):
        m.bar("Metal", a, b, 0.045, verts=6)
    m.cyl("Grip", 0.11, 0.7, (0, 0, 0.0), rot=(0, math.radians(90), 0), bevel=0.04, verts=10)
    for s in (-1, 1):
        m.cyl("Accent", 0.1, 0.1, (s * 1.12, 0, top - 0.05), rot=(0, math.radians(90), 0), bevel=0.02, verts=10)


def hose(m):
    # pistola de mangueira: punho, gatilho, cano com bico de latão e a mangueira saindo por baixo
    m.box("Body", (0.42, 0.55, 1.25), (0, 0.1, -0.15), 0.16, rot=(math.radians(-12), 0, 0), segs=3)
    for k in range(3):
        m.box("Grip", (0.46, 0.2, 0.18), (0, 0.18 + k * 0.03, -0.45 + k * 0.32), 0.07, rot=(math.radians(-12), 0, 0), segs=1)
    m.box("Body", (0.5, 1.8, 0.5), (0, -0.85, 0.55), 0.18, segs=3)  # corpo/cano
    m.cyl("Accent", 0.26, 0.5, (0, -1.95, 0.55), rot=(math.radians(90), 0, 0), bevel=0.06, verts=16)
    m.cyl("Metal", 0.22, 0.55, (0, -2.45, 0.55), r2=0.13, rot=(math.radians(90), 0, 0), bevel=0.04, verts=16)
    m.cyl("Dark", 0.09, 0.08, (0, -2.74, 0.55), rot=(math.radians(90), 0, 0), bevel=0.02, verts=12)
    m.prism("Accent", [(-0.4, 0.15), (-0.15, -0.6), (0.1, -0.65), (-0.05, 0.15)], -0.12, 0.12, bevel=0.05, axis="Y")
    m.cyl("Metal", 0.16, 0.3, (0, 0.2, -0.85), bevel=0.04, verts=12)
    m.pipe("Hose", [(0, 0.2, -0.9), (0, 0.4, -1.7), (0, 1.3, -2.3), (0, 2.4, -2.5)], 0.13, verts=8, res=4)


def pressure_washer(m):
    # lança do lava-jato: pistola com gatilho, lança comprida de metal, bico turbo e mangueira
    m.box("Body", (0.44, 0.6, 1.2), (0, 0.1, -0.2), 0.16, rot=(math.radians(-10), 0, 0), segs=3)
    m.box("Grip", (0.48, 0.3, 0.9), (0, 0.18, -0.3), 0.12, rot=(math.radians(-10), 0, 0), segs=2)
    m.box("Body", (0.55, 1.6, 0.6), (0, -0.6, 0.5), 0.2, segs=3)
    m.box("Accent", (0.6, 0.5, 0.66), (0, -0.25, 0.5), 0.2, segs=2)
    m.prism("Dark", [(-0.35, 0.1), (-0.12, -0.55), (0.12, -0.6), (-0.02, 0.1)], -0.11, 0.11, bevel=0.04, axis="Y")
    m.cyl("Metal", 0.09, 3.2, (0, -2.95, 0.5), rot=(math.radians(90), 0, 0), bevel=0.02, verts=10)
    m.cyl("Grip", 0.2, 0.9, (0, -1.9, 0.5), rot=(math.radians(90), 0, 0), bevel=0.06, verts=12)  # segunda mão
    m.cyl("Accent", 0.2, 0.45, (0, -4.6, 0.5), r2=0.14, rot=(math.radians(90), 0, 0), bevel=0.05, verts=12)
    m.cyl("Glow", 0.07, 0.06, (0, -4.84, 0.5), rot=(math.radians(90), 0, 0), bevel=0.0, verts=10)
    m.cyl("Metal", 0.14, 0.25, (0, 0.25, -0.88), bevel=0.04, verts=10)
    m.pipe("Hose", [(0, 0.25, -0.95), (0, 0.5, -1.5), (0.3, 1.4, -1.6), (0.6, 2.2, -0.8)], 0.1, verts=8, res=4)


def pressure_pack(m):
    # mochila do lava-jato: tanque + motor, alças, manômetro e mangueira enrolada do lado
    m.box("Dark", (1.7, 0.18, 2.1), (0, 0.09, 0), 0.08, segs=2)  # placa das costas
    m.cyl("Body", 0.62, 2.0, (0, 0.85, 0.15), bevel=0.25, verts=20, segs=3)  # tanque
    m.cyl("Accent", 0.66, 0.16, (0, 0.85, 0.75), bevel=0.04, verts=20)
    m.cyl("Accent", 0.66, 0.16, (0, 0.85, -0.45), bevel=0.04, verts=20)
    m.cyl("Metal", 0.22, 0.25, (0, 0.85, 1.25), bevel=0.05, verts=14)  # tampa
    m.box("Grip", (1.4, 0.9, 0.55), (0, 0.6, -0.9), 0.16, segs=2)  # motor
    for k in range(4):
        m.box("Dark", (0.08, 0.92, 0.36), (-0.45 + k * 0.3, 0.6, -0.9), 0.03, segs=1)
    m.cyl("Metal", 0.22, 0.1, (0.55, 0.62, 0.55), rot=(0, math.radians(90), 0), bevel=0.03, verts=16)
    m.cyl("Glass", 0.17, 0.04, (0.6, 0.62, 0.55), rot=(0, math.radians(90), 0), bevel=0.0, verts=16)
    m.box("Glow", (0.04, 0.03, 0.14), (0.63, 0.6, 0.58), 0.0, rot=(math.radians(30), 0, 0))
    for s in (-1, 1):  # alças
        m.box("Grip", (0.28, 0.12, 1.9), (s * 0.5, -0.08, 0.05), 0.05, segs=1)
    for k in range(3):  # mangueira enrolada do lado
        m.torus("Hose", 0.45 - k * 0.02, 0.065, (-0.86 - k * 0.11, 0.75, -0.15), rot=(0, math.radians(90), 0), maj=18, mn=6)


def water_cannon(m):
    # canhão de água: cano grosso com anéis de neon, duas alças, tanque de vidro com água por cima
    m.cyl("Body", 0.55, 2.6, (0, -1.6, 0.55), rot=(math.radians(90), 0, 0), bevel=0.2, verts=20, segs=3)
    m.cyl("Accent", 0.68, 0.5, (0, -0.35, 0.55), rot=(math.radians(90), 0, 0), bevel=0.12, verts=20)
    m.cyl("Accent", 0.62, 0.7, (0, -3.15, 0.55), r2=0.75, rot=(math.radians(90), 0, 0), bevel=0.12, verts=20)
    m.cyl("Dark", 0.42, 0.1, (0, -3.52, 0.55), rot=(math.radians(90), 0, 0), bevel=0.02, verts=20)
    m.cyl("Glow", 0.3, 0.12, (0, -3.53, 0.55), rot=(math.radians(90), 0, 0), bevel=0.0, verts=16)
    for y in (-1.2, -2.0, -2.7):
        m.torus("Glow", 0.57, 0.06, (0, y, 0.55), rot=(math.radians(90), 0, 0), maj=24, mn=6)
    # punho de trás (origem) e alça da frente
    m.box("Body", (0.44, 0.55, 1.1), (0, 0.05, -0.15), 0.16, rot=(math.radians(-10), 0, 0), segs=3)
    m.box("Grip", (0.48, 0.3, 0.8), (0, 0.12, -0.25), 0.12, rot=(math.radians(-10), 0, 0), segs=2)
    m.box("Grip", (0.36, 0.36, 0.9), (0, -2.1, -0.25), 0.14, segs=2)
    m.box("Metal", (0.3, 0.4, 0.3), (0, -2.1, 0.12), 0.08, segs=1)
    # tanque em cima
    m.cyl("Metal", 0.1, 0.5, (0, -1.0, 1.15), bevel=0.03, verts=10)
    m.cyl("Metal", 0.1, 0.5, (0, -2.2, 1.15), bevel=0.03, verts=10)
    m.cyl("Glass", 0.5, 1.9, (0, -1.6, 1.85), rot=(math.radians(90), 0, 0), bevel=0.2, verts=20, segs=3)
    m.cyl("Water", 0.42, 1.7, (0, -1.6, 1.75), rot=(math.radians(90), 0, 0), bevel=0.15, verts=16)
    for y in (-0.62, -2.58):
        m.cyl("Accent", 0.56, 0.18, (0, y, 1.85), rot=(math.radians(90), 0, 0), bevel=0.05, verts=20)
    m.cyl("Accent", 0.18, 0.2, (0, -1.6, 2.4), bevel=0.05, verts=12)  # tampa do tanque
    for (y, z, s) in ((-1.2, 1.9, 0.14), (-1.8, 2.05, 0.1), (-2.1, 1.7, 0.12)):
        m.ball("Bubble", s, (0.2, y, z), 10, 6)


BUILDERS = [
    ("Tool_Toothbrush", toothbrush, {"label": "1 Tool_Toothbrush (escova gigante)", "view": (-1, -0.6, 0.6), "yaw": 0}),
    ("Tool_Sponge", sponge, {"label": "2 Tool_Sponge (esponja)"}),
    ("Tool_Squeegee", squeegee, {"label": "3 Tool_Squeegee (rodo)", "view": (-1, -0.9, 0.7), "yaw": 0}),
    ("Tool_Bucket", bucket, {"label": "3 Tool_Bucket (balde)"}),
    ("Tool_Hose", hose, {"label": "4 Tool_Hose (mangueira)", "view": (-1, -0.5, 0.35), "yaw": 0}),
    ("Tool_PressureWasher", pressure_washer, {"label": "5 Tool_PressureWasher (lança)", "view": (-1, -0.6, 0.4), "yaw": 0}),
    ("Tool_PressureWasher_Pack", pressure_pack, {"label": "5 ..._Pack (mochila)", "yaw": 150}),
    ("Tool_WaterCannon", water_cannon, {"label": "6 Tool_WaterCannon (canhão)", "view": (-1, -0.6, 0.45), "yaw": 0}),
]

COLORS = {
    "*": {"Grip": (52, 58, 74), "Metal": (190, 198, 210), "Bubble": (235, 248, 255), "Water": (70, 180, 255),
          "Glass": (200, 235, 255), "Glow": (90, 230, 255), "Dark": (45, 48, 60), "Hose": (60, 190, 90),
          "Bristle": (255, 255, 255), "Hole": (196, 130, 20), "Paste": (240, 255, 250)},
    "Tool_Toothbrush": {"Body": (90, 200, 255), "Grip": (255, 255, 255), "Accent": (255, 120, 170)},
    "Tool_Sponge": {"Body": (255, 214, 64), "Accent": (60, 185, 95)},
    "Tool_Squeegee": {"Body": (255, 140, 40), "Accent": (255, 140, 40)},
    "Tool_Bucket": {"Body": (255, 140, 40), "Accent": (255, 190, 90), "Grip": (52, 58, 74)},
    "Tool_Hose": {"Body": (60, 190, 90), "Accent": (255, 210, 60), "Metal": (230, 180, 70), "Hose": (60, 190, 90)},
    "Tool_PressureWasher": {"Body": (230, 50, 60), "Accent": (255, 200, 40), "Hose": (40, 44, 56)},
    "Tool_PressureWasher_Pack": {"Body": (230, 50, 60), "Accent": (255, 200, 40), "Hose": (40, 44, 56), "Glow": (255, 80, 60)},
    "Tool_WaterCannon": {"Body": (130, 80, 230), "Accent": (255, 200, 60), "Glow": (80, 240, 255)},
}

if __name__ == "__main__":
    main("tools", "Ferramentas de limpeza (6 níveis)", BUILDERS, COLORS, cols=4)
