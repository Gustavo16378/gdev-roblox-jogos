# Ovos dos 5 mundos no estilo frasco/bolha de sabão: casca de vidro em forma de ovo com gargalo e
# tampa, líquido colorido dentro, bolhinhas e o enfeite do mundo. Base redonda embaixo.
# Origem no chão no centro, frente = -Y, ~5 studs de altura.
# Papéis: Shell (vidro, semitransparente), Liquid, Bubble, Cap (tampa), Stand (base), Detail, Accent, Glow.
#   python3 eggs.py render <pasta>  |  python3 eggs.py export <arquivo.fbx>
import math
from kit import main

H = 1.7      # meia-altura da casca
Z0 = 0.75    # altura do centro da casca... somado à base
R = 1.35     # raio máximo


def egg_r(t):
    """t de -1 (base) a 1 (topo) -> raio do ovo (mais largo embaixo)."""
    t = max(-1.0, min(1.0, t))
    return R * math.sqrt(max(0.0, 1 - t * t)) * (1.0 - 0.14 * t)


def shell(m, zc):
    # casca com gargalo: o topo abre num pescoço de raio 0.42
    prof = [(0.0, zc - H)]
    for i in range(1, 15):
        t = -1 + i / 14 * 1.8
        prof.append((max(egg_r(t), 0.42), zc + t * H))
    prof += [(0.42, zc + H * 0.98), (0.42, zc + H + 0.25)]
    prof += [(0.36, zc + H + 0.25), (0.36, zc + H * 0.9)]
    m.lathe("Shell", prof, steps=24, sharp=60)
    # líquido até um pouco abaixo do meio, com a superfície levemente côncava
    liq = [(0.0, zc - H + 0.08)]
    for i in range(1, 9):
        t = -1 + i / 8 * 0.95
        liq.append((egg_r(t) - 0.08, zc + t * H))
    top = zc - 0.05 * H
    liq += [(egg_r(-0.05) - 0.08, top), (0.0, top - 0.06)]
    m.lathe("Liquid", liq, steps=20, sharp=60)
    for (x, y, z, s) in ((0.4, -0.5, -0.9, 0.32), (-0.5, -0.4, -0.5, 0.24), (0.1, -0.6, -0.3, 0.18), (-0.2, 0.3, 0.3, 0.3),
                         (0.45, 0.1, 0.65, 0.22), (-0.35, -0.2, 0.95, 0.16)):
        m.ball("Bubble", s, (x, y, zc + z), 10, 6)
    m.ball("Glow", (0.32, 0.12, 0.6), (-0.68, -0.95, zc + 0.5), 8, 6, rot=(0, math.radians(-20), math.radians(-35)))  # reflexo


def stand(m):
    m.cyl("Stand", 1.25, 0.35, (0, 0, 0.18), r2=1.05, bevel=0.1, verts=24)
    m.torus("Accent", 1.08, 0.08, (0, 0, 0.38), maj=24, mn=6)


def cap(m, zc, h=0.55, r=0.55):
    top = zc + H + 0.2
    m.cyl("Cap", r, h, (0, 0, top + h / 2), bevel=0.14, verts=18, segs=2)
    return top + h


def egg_quintal(m):
    zc = 0.4 + H
    stand(m)
    shell(m, zc)
    t = cap(m, zc)
    for k in range(4):  # folhinhas e florzinha na tampa
        a = k / 4 * math.tau + 0.4
        m.ball("Detail", (0.85, 0.3, 0.14), (math.cos(a) * 0.5, math.sin(a) * 0.5, t + 0.05), 10, 6, rot=(0, math.radians(-15), a))
    m.ball("Accent", 0.34, (0, 0, t + 0.2), 10, 6)
    for k in range(5):
        a = k / 5 * math.tau
        m.ball("Flower", (0.26, 0.26, 0.12), (math.cos(a) * 0.22, math.sin(a) * 0.22, t + 0.22), 8, 6)


def egg_rua(m):
    zc = 0.4 + H
    stand(m)
    shell(m, zc)
    t = cap(m, zc, h=0.4, r=0.6)
    m.cyl("Detail", 0.5, 0.9, (0, 0, t + 0.45), r2=0.08, bevel=0.06, verts=16)  # tampa de cone de trânsito
    m.cyl("Accent", 0.34, 0.18, (0, 0, t + 0.42), r2=0.29, bevel=0.0, verts=16)
    m.box("Detail", (1.3, 1.3, 0.12), (0, 0, t + 0.04), 0.05, segs=1)
    m.torus("Accent", egg_r(0.0) + 0.04, 0.06, (0, 0, zc), maj=28, mn=4)  # faixa refletiva
    m.torus("Accent", egg_r(-0.45) + 0.04, 0.06, (0, 0, zc - 0.45 * H), maj=28, mn=4)


def egg_praca(m):
    zc = 0.4 + H
    stand(m)
    shell(m, zc)
    t = cap(m, zc)
    m.cyl("Detail", 0.12, 0.55, (0, 0, t + 0.27), bevel=0.0, verts=8)  # chafariz na tampa
    for k in range(6):
        a = k / 6 * math.tau
        m.pipe("Detail", [(0, 0, t + 0.5), (math.cos(a) * 0.35, math.sin(a) * 0.35, t + 0.72), (math.cos(a) * 0.6, math.sin(a) * 0.6, t + 0.15)],
               0.06, verts=4, res=2)
    for k in range(5):  # estrelinhas em volta
        a = k / 5 * math.tau + 0.3
        z = zc + 0.3 * math.sin(k * 2.1)
        m.ball("Accent", 0.2, (math.cos(a) * (egg_r((z - zc) / H) + 0.02), math.sin(a) * (egg_r((z - zc) / H) + 0.02), z), 8, 6)


def egg_centro(m):
    zc = 0.4 + H
    stand(m)
    shell(m, zc)
    t = cap(m, zc, h=0.4, r=0.6)
    # tampa de predinho dourado com janelinhas
    m.box("Detail", (0.8, 0.8, 0.9), (0, 0, t + 0.45), 0.08, segs=1)
    m.box("Detail", (0.5, 0.5, 0.5), (0, 0, t + 1.12), 0.06, segs=1)
    m.cyl("Detail", 0.05, 0.4, (0, 0, t + 1.55), bevel=0.0, verts=6)
    m.ball("Glow", 0.14, (0, 0, t + 1.78), 8, 6)
    for s in range(4):
        a = s * math.pi / 2
        for zz in (0.3, 0.62):
            m.box("Glow", (0.2, 0.04, 0.18), (math.sin(a) * 0.41, -math.cos(a) * 0.41, t + zz), 0.0, rot=(0, 0, a))
    m.torus("Accent", egg_r(0.15) + 0.04, 0.09, (0, 0, zc + 0.15 * H), maj=28, mn=6)


def egg_aeroporto(m):
    zc = 0.4 + H
    stand(m)
    shell(m, zc)
    t = cap(m, zc)
    for s in (-1, 1):  # asinhas
        m.prism("Detail", [(s * 0.9, zc + 0.75), (s * 2.5, zc + 1.25), (s * 2.65, zc + 0.75), (s * 1.0, zc - 0.45)],
                -0.12, 0.12, bevel=0.06, axis="Y")
        m.box("Accent", (0.3, 0.3, 0.55), (s * 2.55, 0, zc + 0.95), 0.08, rot=(0, s * math.radians(-20), 0), segs=1)
    m.cyl("Accent", 0.12, 0.25, (0, 0, t + 0.12), bevel=0.0, verts=8)  # hélice
    m.ball("Accent", 0.25, (0, 0, t + 0.3), 8, 6)
    for a in (0, 120, 240):
        r = math.radians(a)
        m.box("Detail", (0.95, 0.24, 0.06), (math.cos(r) * 0.5, math.sin(r) * 0.5, t + 0.32), 0.03, rot=(math.radians(15), 0, r), segs=1)


BUILDERS = [
    ("Egg_Quintal", egg_quintal, {"label": "Egg_Quintal (mundo 1)"}),
    ("Egg_Rua", egg_rua, {"label": "Egg_Rua (mundo 2)"}),
    ("Egg_Praca", egg_praca, {"label": "Egg_Praca (mundo 3)"}),
    ("Egg_Centro", egg_centro, {"label": "Egg_Centro (mundo 4)"}),
    ("Egg_Aeroporto", egg_aeroporto, {"label": "Egg_Aeroporto (mundo 5)"}),
]

COLORS = {
    "*": {"Shell": (225, 245, 255), "Bubble": (255, 255, 255), "Glow": (255, 255, 255), "Stand": (250, 250, 252)},
    "Egg_Quintal": {"Liquid": (110, 215, 90), "Cap": (175, 120, 70), "Detail": (70, 175, 80), "Accent": (255, 215, 70),
                    "Flower": (255, 255, 255), "Stand": (255, 235, 200)},
    "Egg_Rua": {"Liquid": (255, 130, 30), "Cap": (60, 64, 78), "Detail": (255, 120, 40), "Accent": (255, 255, 255),
                "Stand": (60, 64, 78)},
    "Egg_Praca": {"Liquid": (70, 175, 255), "Cap": (205, 200, 190), "Detail": (120, 210, 255), "Accent": (255, 215, 70),
                  "Stand": (205, 200, 190)},
    "Egg_Centro": {"Liquid": (175, 100, 255), "Cap": (60, 64, 78), "Detail": (255, 200, 60), "Accent": (255, 200, 60),
                   "Glow": (255, 250, 200), "Stand": (60, 64, 78)},
    "Egg_Aeroporto": {"Liquid": (60, 225, 210), "Cap": (240, 70, 70), "Detail": (250, 250, 252), "Accent": (240, 70, 70),
                      "Stand": (130, 200, 255)},
}

if __name__ == "__main__":
    main("eggs", "Ovos dos 5 mundos (frasco de bolha de sabão)", BUILDERS, COLORS, cols=5, aspect=1.25)
