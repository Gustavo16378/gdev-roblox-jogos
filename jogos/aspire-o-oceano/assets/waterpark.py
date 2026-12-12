# Mundo 3, Parque Aquático. Origem no chão no centro, frente = -Y.
#   SlideShort   tobogã curto: torre com deck a 6 de altura, escada atrás (+Y) e calha que desce
#                fazendo curva e termina em -Y
#   WaterCastle  castelinho de água: deck sobre pilares, torrinhas, balde gigante que vira em cima
#                (Bucket separado pro jogo girar) e escorregador lateral
#   python3 waterpark.py render <pasta>   |   python3 waterpark.py export <arquivo.fbx>
import math
import bpy  # noqa: F401
from mathutils import Vector
from kit import Model, main  # noqa: F401

PI = math.pi
U = [(-0.95, 0.55), (-0.85, -0.15), (-0.45, -0.45), (0.45, -0.45), (0.85, -0.15), (0.95, 0.55), (0.75, 0.55),
     (0.65, 0.0), (0.35, -0.22), (-0.35, -0.22), (-0.65, 0.0), (-0.75, 0.55)]  # calha em U com espessura


def slide_short(m):
    H = 6.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.cyl("Post", 0.22, H, (sx * 1.6, 1.5 + sy * 1.4, H / 2), bevel=0.05, verts=10)
    m.box("Deck", (3.8, 3.4, 0.35), (0, 1.5, H), 0.1)
    for x0, y0, x1, y1 in ((-1.7, 3.1, -1.7, 0.1), (1.7, 3.1, 1.7, 0.1)):
        m.bar("Rail", (x0, y0, H + 1.4), (x1, y1, H + 1.4), 0.08, verts=8)
        for t in (0, 0.5, 1):
            m.bar("Rail", (x0, y0 + (y1 - y0) * t, H), (x0, y0 + (y1 - y0) * t, H + 1.4), 0.07, verts=8)
    m.bar("Rail", (-1.7, 3.1, H + 1.4), (-0.9, 3.1, H + 1.4), 0.08, verts=8)
    m.bar("Rail", (0.9, 3.1, H + 1.4), (1.7, 3.1, H + 1.4), 0.08, verts=8)
    # escada atrás
    n = 10
    for k in range(n):
        t = (k + 1) / (n + 1)
        m.box("Step", (1.6, 0.6, 0.18), (0, 3.4 + (1 - t) * 4.2, t * H), 0.05, segs=1)
    for sx in (-1, 1):
        m.beam("Post", (sx * 0.85, 7.6, 0), (sx * 0.85, 3.2, H), 0.18, 0.4, bevel=0.05)
        m.bar("Rail", (sx * 0.95, 7.6, 1.4), (sx * 0.95, 3.2, H + 1.4), 0.07, verts=8)
    # calha descendo com curva
    path = []
    for i in range(15):
        t = i / 14
        a = t * PI * 0.65
        x = 2.6 * (1 - math.cos(a)) * 1.2
        y = 0.1 - 7.0 * math.sin(a) * 0.95 - 1.5 * t
        z = H + 0.4 - (H - 0.2) * (t ** 1.1)
        path.append((x, y, max(z, 0.55)))
    path[-1] = (path[-1][0], path[-1][1] - 0.3, 0.6)
    m.sweep("Slide", path, U, sharp=50)
    m.box("Accent", (1.9, 1.0, 0.3), (0, 0.1, H + 0.3), 0.1)
    for sx in (-1, 1):
        m.bar("Rail", (sx * 0.95, 0.6, H + 0.4), (sx * 0.95, 0.6, H + 1.8), 0.09, verts=8)
    m.bar("Rail", (-0.95, 0.6, H + 1.8), (0.95, 0.6, H + 1.8), 0.09, verts=8)


def water_castle(m):
    W, Hd = 7.0, 2.6
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.cyl("Post", 0.3, Hd, (sx * (W / 2 - 0.4), sy * (W / 2 - 0.4), Hd / 2), bevel=0.06, verts=12)
    m.box("Deck", (W, W, 0.4), (0, 0, Hd), 0.12)
    # muretas de castelo com ameias
    for side in range(4):
        a = side * PI / 2
        c, s = math.cos(a), math.sin(a)
        if side == 3:
            continue  # lado -Y fica aberto pra entrar
        for k in range(5):
            u = -W / 2 + 0.7 + k * (W - 1.4) / 4
            px, py = c * (W / 2 - 0.15) - s * u, s * (W / 2 - 0.15) + c * u
            m.box("Wall", (0.3 if abs(c) > 0.5 else 0.7, 0.7 if abs(c) > 0.5 else 0.3, 0.55), (px, py, Hd + 1.5), 0.06, segs=1)
        m.box("Wall", (0.3 if abs(c) > 0.5 else W - 0.4, W - 0.4 if abs(c) > 0.5 else 0.3, 1.1),
              (c * (W / 2 - 0.15), s * (W / 2 - 0.15), Hd + 0.75), 0.08, segs=1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p = (sx * (W / 2 - 0.2), sy * (W / 2 - 0.2))
            m.cyl("Wall", 0.75, 2.6, (p[0], p[1], Hd + 1.3), bevel=0.08, verts=14, segs=1)
            m.cone("Roof", 1.0, 1.6, (p[0], p[1], Hd + 3.4), verts=14)
            m.ball("Accent", 0.3, (p[0], p[1], Hd + 4.25), seg=8, ring=5)
    # pórtico com o balde gigante
    for sx in (-1, 1):
        m.bar("Post", (sx * 1.6, 0.6, Hd + 0.2), (sx * 1.6, 0.6, Hd + 5.0), 0.18, verts=10)
    m.bar("Post", (-1.8, 0.6, Hd + 5.0), (1.8, 0.6, Hd + 5.0), 0.15, verts=10)
    m.lathe("Bucket", [(0.0, -0.5), (0.95, -0.5), (1.35, 0.9), (1.45, 0.95), (1.35, 1.0), (1.2, 0.9), (0.85, -0.35),
                       (0.0, -0.35)], loc=(0, 0.6, Hd + 3.4), steps=18, sharp=50)
    m.cyl("Water", 1.18, 0.15, (0, 0.6, Hd + 4.15), bevel=0.0, verts=16)
    for sx in (-1, 1):
        m.cyl("Metal", 0.18, 0.3, (sx * 1.42, 0.6, Hd + 4.6), rot=(0, PI / 2, 0), bevel=0.04, verts=10)
        m.bar("Metal", (sx * 1.35, 0.6, Hd + 4.3), (sx * 1.5, 0.6, Hd + 5.0), 0.06, verts=6)
    # escorregadorzinho pro lado +X e escada na frente
    path = [(W / 2 - 0.3 + i * 0.55, -1.0, Hd + 0.2 - i * 0.42 - 0.03 * i * i) for i in range(7)]
    path[-1] = (path[-1][0] + 0.4, -1.0, 0.5)
    m.sweep("Slide", path, U, sharp=50)
    for k in range(5):
        t = (k + 1) / 6
        m.box("Step", (1.6, 0.55, 0.16), (-1.2, -W / 2 - (1 - t) * 2.4, t * Hd), 0.05, segs=1)
    for sx in (-1, 1):
        m.beam("Post", (-1.2 + sx * 0.85, -W / 2 - 2.6, 0), (-1.2 + sx * 0.85, -W / 2 + 0.1, Hd + 0.1), 0.16, 0.35, bevel=0.04)
    # esguichos de água
    for p in ((0, -W / 2 - 0.2, Hd + 2.6), (W / 2 + 0.3, 1.8, Hd + 1.2)):
        m.ball("Water", (0.35, 0.35, 0.55), p, seg=8, ring=6)


BUILDERS = [
    ("SlideShort", slide_short),
    ("WaterCastle", water_castle),
]

COLORS = {
    "*": {"Metal": (205, 212, 225), "Water": (60, 190, 255), "Step": (255, 255, 255), "Rail": (255, 255, 255)},
    "SlideShort": {"Post": (255, 140, 50), "Deck": (60, 175, 235), "Slide": (255, 215, 40), "Accent": (255, 90, 110)},
    "WaterCastle": {"Post": (60, 175, 235), "Deck": (255, 210, 60), "Wall": (255, 245, 225), "Roof": (255, 85, 100),
                    "Accent": (255, 215, 40), "Bucket": (255, 140, 50), "Slide": (120, 220, 90), "Step": (255, 210, 60)},
}

LABELS = {"SlideShort": "Tobogã curto", "WaterCastle": "Castelo de água"}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "waterpark", "Aspire o Oceano · Parque Aquático", labels=LABELS, yaw=-30, gap=0.25,
         view=(0.45, -1.0, 0.55))
