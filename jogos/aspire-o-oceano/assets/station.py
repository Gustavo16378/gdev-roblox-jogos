# Estação de bomba / venda (uma por mundo, o jogo troca a cor). Origem no chão no centro, frente = -Y.
#   PumpStation  plataforma com a área de venda (Pad, anel em neon no chão à frente), bomba com
#                tanque de vidro (Glass + Water), canos, manômetro, roda da bomba (Wheel, separada pro
#                jogo girar; eixo em X, centro em (3.3, 0.2, 3.0)) e placa grande no alto: Sign é o
#                painel liso virado pra -Y onde o jogo cola o texto (SurfaceGui, ~9 x 3.2), com
#                lâmpadas de letreiro (Bulb) em volta
#   python3 station.py render <pasta>   |   python3 station.py export <arquivo.fbx>
import math
import bpy  # noqa: F401
from kit import Model, main  # noqa: F401

PI = math.pi


def pump_station(m):
    # base
    m.box("Base", (12.0, 7.0, 0.6), (0, 0.8, 0.3), 0.15, segs=1)
    m.cyl("Base", 2.6, 0.3, (0, -5.2, 0.15), bevel=0.08, verts=24, segs=1)
    m.torus("Glow", 2.3, 0.14, (0, -5.2, 0.32), maj=28, mn=4)
    m.cyl("Pad", 2.0, 0.12, (0, -5.2, 0.33), bevel=0.0, verts=24)
    # corpo da bomba
    m.box("Body", (5.2, 3.2, 3.6), (0, 1.6, 2.4), 0.35)
    m.box("Accent", (5.3, 3.3, 0.45), (0, 1.6, 4.1), 0.15)
    m.box("Dark", (2.6, 0.2, 1.1), (0, -0.02, 2.6), 0.08)  # visor
    m.box("Glow", (2.3, 0.1, 0.8), (0, -0.1, 2.6), 0.05)
    m.box("Dark", (1.2, 0.25, 0.35), (0, -0.05, 1.35), 0.08)  # boca de descarga
    # tanque de vidro grande ao lado
    for x in (-4.0,):
        m.cyl("Glass", 1.5, 4.6, (x, 1.4, 2.9), bevel=0.1, verts=20)
        m.cyl("Water", 1.38, 3.4, (x, 1.4, 2.35), bevel=0.05, verts=18, segs=1)
        m.cyl("Metal", 1.6, 0.4, (x, 1.4, 0.8), bevel=0.08, verts=20)
        m.lathe("Metal", [(0, 0.7), (0.8, 0.6), (1.4, 0.3), (1.6, 0.0), (0, 0.0)], loc=(x, 1.4, 5.2), steps=20)
        for k in range(2):
            m.torus("Accent", 1.53, 0.08, (x, 1.4, 2.0 + k * 1.8), maj=20, mn=4)
    # cano do tanque pra bomba e pro funil
    m.tube("Metal", [(-4.0, 1.4, 5.8), (-4.0, 1.4, 6.6), (-3.4, 1.4, 7.0), (-1.2, 1.4, 7.0), (-0.8, 1.4, 6.6),
                     (-0.8, 1.4, 4.4)], 0.28)
    m.tube("Metal", [(2.6, 1.6, 2.0), (3.3, 1.6, 2.0), (3.3, 0.9, 2.0)], 0.25)
    # roda da bomba
    m.cyl("Metal", 0.2, 0.9, (3.0, 0.2, 3.0), rot=(0, PI / 2, 0), bevel=0.04, verts=10)
    m.torus("Wheel", 1.0, 0.13, (3.4, 0.2, 3.0), rot=(0, PI / 2, 0), maj=20, mn=5)
    for k in range(4):
        a = k / 4 * PI
        m.beam("Wheel", (3.4, 0.2 + math.cos(a) * 1.0, 3.0 + math.sin(a) * 1.0),
               (3.4, 0.2 - math.cos(a) * 1.0, 3.0 - math.sin(a) * 1.0), 0.12, 0.12, bevel=0.03)
    m.cyl("Accent", 0.25, 0.3, (3.45, 0.2, 3.0), rot=(0, PI / 2, 0), bevel=0.05, verts=12)
    # manômetro
    m.cyl("Metal", 0.6, 0.25, (1.6, -0.05, 4.0 - 0.9), rot=(PI / 2, 0, 0), bevel=0.06, verts=16)
    m.cyl("Glow", 0.48, 0.05, (1.6, -0.18, 3.1), rot=(PI / 2, 0, 0), bevel=0.0, verts=16)
    m.box("Dark", (0.06, 0.04, 0.4), (1.68, -0.22, 3.2), 0.0, rot=(0, -0.5, 0))
    # placa grande
    W, Hs, zc = 9.6, 3.6, 9.3
    for sx in (-1, 1):
        m.cyl("Post", 0.28, zc - Hs / 2 + 0.3, (sx * (W / 2 - 0.6), 2.9, (zc - Hs / 2 + 0.3) / 2 + 0.6), bevel=0.06, verts=12)
    m.box("Trim", (W + 0.5, 0.7, Hs + 0.5), (0, 2.9, zc), 0.2)
    m.box("Sign", (W - 0.3, 0.2, Hs - 0.4), (0, 2.5, zc), 0.06, segs=1)
    nb = 11
    for k in range(nb):
        x = -W / 2 + 0.1 + k * (W - 0.2) / (nb - 1)
        for z in (zc + Hs / 2 + 0.02, zc - Hs / 2 - 0.02):
            m.ball("Bulb", 0.26, (x, 2.5, z), seg=6, ring=4)
    for k in range(3):
        z = zc - Hs / 2 + 0.6 + k * (Hs - 1.2) / 2
        for sx in (-1, 1):
            m.ball("Bulb", 0.26, (sx * (W / 2 + 0.02), 2.5, z), seg=6, ring=4)
    # gota de água no topo da placa
    m.lathe("Water", [(0, 0), (0.55, 0.35), (0.75, 0.8), (0.55, 1.3), (0.2, 1.75), (0, 2.1)], loc=(0, 2.9, zc + Hs / 2 + 0.2),
            steps=16)


BUILDERS = [("PumpStation", pump_station)]

COLORS = {
    "PumpStation": {"Base": (215, 220, 230), "Pad": (40, 160, 240), "Glow": (90, 245, 255), "Body": (40, 140, 235),
                    "Accent": (255, 210, 50), "Dark": (40, 45, 62), "Glass": (205, 238, 255), "Water": (40, 170, 255),
                    "Metal": (200, 208, 222), "Wheel": (255, 90, 80), "Post": (60, 66, 88), "Trim": (255, 210, 50),
                    "Sign": (25, 90, 190), "Bulb": (255, 245, 180)},
}

LABELS = {"PumpStation": "Estação de bomba / venda"}
GLOWS = ("Glow", "Bulb")

if __name__ == "__main__":
    main(BUILDERS, COLORS, "station", "Aspire o Oceano · estação de bomba e venda", labels=LABELS, yaw=-28,
         view=(0.4, -1.0, 0.4))
