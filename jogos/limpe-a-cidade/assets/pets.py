# Pets originais do Lave a Cidade (multiplicam limpeza): bichinhos de limpeza fofos com olhão.
# Origem no chão no centro, frente = -Y, ~2,5 a 3,5 studs de altura, menos de 3 mil triângulos.
# Papéis comuns: Body, Accent, Eye (preto, também boca), Shine (brilho do olho, neon), Blush,
# Bubble (semitransparente), Water, Glow, Gold. O código pinta cada papel (cores em COLORS).
#   python3 pets.py render <pasta>  |  python3 pets.py export <arquivo.fbx>
import math, random
from kit import main


def face(m, y, z, spread=0.42, size=0.42, smile=True, blush=True, mouth_w=0.22, depth=0.12):
    """Olhos ovais com brilho, bochechas e sorrisinho, na frente em y (negativo)."""
    for s in (-1, 1):
        m.ball("Eye", (size * 0.78, depth, size), (s * spread, y, z), 12, 8)
        m.ball("Shine", (size * 0.3, depth * 0.5, size * 0.3), (s * spread + size * 0.15, y - depth * 0.42, z + size * 0.2), 8, 6)
        if blush:
            m.ball("Blush", (size * 0.6, depth * 0.4, size * 0.34), (s * (spread + size * 0.75), y + 0.02, z - size * 0.62), 8, 6)
    if smile:
        pts = [(mouth_w * math.cos(a), y - 0.01, z - size * 0.75 - mouth_w * 0.7 * math.sin(a))
               for a in [math.radians(d) for d in range(200, 341, 35)]]
        pts = [(x, yy, z - size * 0.62 + (zz - (z - size * 0.75)) * -1) for x, yy, zz in pts]
        m.pipe("Eye", pts, 0.045, verts=4, res=2)


def robovac(m):
    # robô aspirador: disco com para-choque, cúpula com tela e olhinhos de LED, antena e escovinhas
    m.cyl("Body", 1.35, 0.7, (0, 0, 0.55), bevel=0.25, verts=28, segs=3)
    m.torus("Accent", 1.36, 0.12, (0, 0, 0.45), maj=28, mn=6)
    m.cyl("Body", 0.95, 0.9, (0, 0.05, 1.1), r2=0.75, bevel=0.3, verts=24, segs=3)  # cúpula
    m.box("Screen", (1.2, 0.3, 0.6), (0, -0.72, 1.18), 0.2, rot=(math.radians(-12), 0, 0), segs=2)
    for s in (-1, 1):
        m.ball("Glow", (0.2, 0.08, 0.28), (s * 0.24, -0.88, 1.22), 10, 6)
    m.pipe("Glow", [(-0.16, -0.89, 1.0), (0, -0.92, 0.94), (0.16, -0.89, 1.0)], 0.035, verts=4, res=2)
    m.bar("Metal", (0, 0.2, 1.5), (0.15, 0.25, 2.1), 0.04, verts=6)
    m.ball("Accent", 0.26, (0.15, 0.25, 2.15), 10, 6)
    for s in (-1, 1):  # escovinhas laterais
        cx, cy = s * 1.0, -0.85
        m.cyl("Metal", 0.12, 0.1, (cx, cy, 0.2), bevel=0.02, verts=8)
        for k in range(3):
            a = k / 3 * math.tau + 0.3
            m.beam("Bristle", (cx, cy, 0.18), (cx + math.cos(a) * 0.55, cy + math.sin(a) * 0.55, 0.12), 0.06, 0.06, 0.0)
        m.ball("Blush", (0.22, 0.06, 0.12), (s * 0.55, -0.86, 0.95), 8, 6)
    for x, y in ((0.7, 0.6), (-0.7, 0.6), (0, -0.9)):
        m.cyl("Dark", 0.18, 0.2, (x, y, 0.18), rot=(0, math.radians(90), 0), bevel=0.05, verts=10)


def bubble_buddy(m):
    # bolha de sabão com cara: bolhona transparente, rostinho dentro, brilho e bolhinhas em volta
    m.ball("Bubble", 2.3, (0, 0, 1.55), 24, 14)
    m.ball("Body", (1.55, 1.55, 1.55), (0, 0.05, 1.55), 16, 10)  # miolo colorido (dá cor por dentro)
    face(m, -0.72, 1.6, spread=0.36, size=0.36, depth=0.14)
    m.ball("Shine", (0.5, 0.15, 0.28), (-0.62, -0.7, 2.25), 10, 6)
    m.ball("Shine", (0.18, 0.08, 0.12), (-0.25, -0.98, 2.5), 8, 6)
    for (x, y, z, s) in ((1.25, -0.3, 2.55, 0.5), (1.45, 0.2, 1.9, 0.32), (-1.3, 0.3, 0.7, 0.4), (0.9, 0.4, 3.0, 0.26)):
        m.ball("Bubble", s, (x, y, z), 12, 8)
        m.ball("Shine", s * 0.25, (x - s * 0.18, y - s * 0.3, z + s * 0.18), 6, 4)
    m.torus("Accent", 1.2, 0.05, (0, 0, 1.55), rot=(math.radians(70), math.radians(20), 0), maj=32, mn=4)


def rubber_duck(m):
    # pato de borracha com touquinha de banho e bolhinha na cabeça
    m.ball("Body", (2.3, 2.6, 1.5), (0, 0.2, 0.8), 18, 10)
    m.cyl("Body", 0.55, 0.9, (0, 1.45, 1.3), r2=0.1, rot=(math.radians(-55), 0, 0), bevel=0.15, verts=12)  # rabinho
    m.ball("Body", (1.65, 1.6, 1.6), (0, -0.55, 1.95), 18, 12)  # cabeça
    m.ball("Beak", (0.95, 0.75, 0.32), (0, -1.38, 1.78), 14, 8)
    m.ball("Beak", (0.8, 0.55, 0.22), (0, -1.28, 1.6), 12, 6)
    face(m, -1.24, 2.15, spread=0.38, size=0.36, smile=False, depth=0.12)
    for s in (-1, 1):
        m.ball("Accent", (0.4, 1.2, 0.75), (s * 1.08, 0.35, 0.95), 12, 8, rot=(0, s * math.radians(-15), 0))
    m.ball("Cap", (1.7, 1.6, 0.9), (0, -0.5, 2.55), 16, 8)  # touca
    m.torus("Cap", 0.78, 0.12, (0, -0.5, 2.45), maj=20, mn=6)
    for (x, y, z, s) in ((0.35, -0.4, 3.05, 0.45), (-0.2, -0.2, 3.15, 0.3)):
        m.ball("Bubble", s, (x, y, z), 12, 8)


def sponge_buddy(m):
    # esponjinha viva: pão de esponja macio cor de pêssego, camada de fibra no topo, furinhos e pés
    m.box("Body", (2.6, 1.7, 1.55), (0, 0, 1.05), 0.55, segs=3)
    m.box("Accent", (2.66, 1.76, 0.42), (0, 0, 1.92), 0.2, segs=2)
    for (x, z) in ((-1.0, 1.35), (0.95, 0.6), (-0.75, 0.55), (1.05, 1.4)):
        m.ball("Hole", (0.2, 0.06, 0.16), (x, -0.86, z), 8, 6)
    for (x, y, z) in ((1.31, 0.3, 1.0), (1.31, -0.3, 0.6), (-1.31, 0.1, 0.8), (0.3, 0.86, 0.9), (-0.5, 0.86, 1.3)):
        sz = (0.06, 0.2, 0.16) if abs(x) > 1.2 else (0.2, 0.06, 0.16)
        m.ball("Hole", sz, (x, y, z), 8, 6)
    face(m, -0.86, 1.15, spread=0.42, size=0.4, depth=0.12)
    for s in (-1, 1):
        m.ball("Body", (0.55, 0.65, 0.4), (s * 0.7, -0.1, 0.2), 10, 6)  # pezinhos
        m.ball("Body", (0.4, 0.45, 0.55), (s * 1.38, -0.1, 1.0), 10, 6, rot=(0, s * math.radians(25), 0))  # bracinhos
    for (x, y, z, s) in ((-0.6, 0.0, 2.35, 0.5), (0.1, 0.2, 2.45, 0.42), (0.7, -0.1, 2.3, 0.36)):
        m.ball("Bubble", s, (x, y, z), 12, 8)


def spray_bot(m):
    # borrifador vivo: frasco com líquido, gatilho e bico, carinha e pezinhos
    m.lathe("Glass", [(0, 0.15), (0.95, 0.15), (1.05, 0.3), (1.05, 1.8), (0.85, 2.15), (0.45, 2.35), (0.45, 2.55), (0, 2.55)], steps=20, sharp=40)
    m.cyl("Water", 0.98, 0.9, (0, 0, 0.75), bevel=0.15, verts=20)
    m.cyl("Accent", 0.52, 0.35, (0, 0, 2.62), bevel=0.08, verts=16)  # tampa
    m.box("Head", (0.8, 1.5, 0.75), (0, -0.3, 3.1), 0.25, segs=2)  # cabeça do borrifador
    m.box("Head", (0.4, 0.5, 0.45), (0, -1.15, 3.15), 0.12, segs=2)
    m.cyl("Dark", 0.08, 0.06, (0, -1.41, 3.17), rot=(math.radians(90), 0, 0), bevel=0, verts=8)
    m.prism("Accent", [(-0.55, 2.95), (-1.0, 2.25), (-0.85, 2.15), (-0.35, 2.75)], -0.18, 0.18, bevel=0.06, axis="X")  # gatilho
    face(m, -1.03, 1.3, spread=0.38, size=0.38, depth=0.12)
    for s in (-1, 1):
        m.ball("Dark", (0.55, 0.7, 0.3), (s * 0.5, -0.15, 0.13), 10, 6)
    for (x, y, z, s) in ((0.2, -1.8, 3.3, 0.34), (-0.1, -2.15, 3.55, 0.24), (0.2, -2.45, 3.85, 0.16)):
        m.ball("Bubble", s, (x, y, z), 10, 6)


def dust_bunny(m):
    # coelhinho de poeira: bolota fofa (superfície irregular), orelhonas, olhão e pezinhos
    import bpy
    o = m.ball("Body", 2.4, (0, 0, 1.3), 20, 12)
    rnd = random.Random(5)
    for v in o.data.vertices:
        n = v.co.normalized()
        k = 1 + 0.07 * math.sin(n.x * 9 + n.z * 5) + 0.06 * math.cos(n.y * 11 + n.x * 3) + rnd.uniform(-0.02, 0.02)
        v.co = n * (v.co.length * k)
    for s in (-1, 1):
        m.ball("Body", (0.55, 0.38, 1.5), (s * 0.5, 0.15, 2.85), 10, 8, rot=(0, s * math.radians(14), 0))
        m.ball("Accent", (0.3, 0.12, 1.05), (s * 0.5, -0.04, 2.85), 8, 6, rot=(0, s * math.radians(14), 0))
        m.ball("Body", (0.6, 0.75, 0.38), (s * 0.55, -0.35, 0.2), 10, 6)
    for (x, y, z, s) in ((1.1, -0.5, 1.9, 0.5), (-1.15, -0.3, 0.9, 0.45), (0.6, 0.9, 2.0, 0.5), (-0.9, 0.7, 2.0, 0.42)):
        m.ball("Body", s, (x, y, z), 8, 6)  # tufos
    face(m, -1.15, 1.45, spread=0.42, size=0.46, depth=0.14)
    m.ball("Accent", (0.22, 0.1, 0.16), (0, -1.2, 1.12), 8, 6)  # narizinho


def soap_bar(m):
    # sabonete sonolento: barra arredondada, faixa e espuminha na cabeça
    m.box("Body", (2.6, 1.6, 1.3), (0, 0, 0.75), 0.6, segs=4)
    for s in (-1, 1):  # olhos fechadinhos (arquinhos)
        pts = [(s * 0.45 + 0.2 * math.cos(a), -0.81, 1.0 + 0.12 * math.sin(a)) for a in [math.radians(d) for d in (180, 135, 90, 45, 0)]]
        m.pipe("Eye", pts, 0.05, verts=4, res=2)
        m.ball("Blush", (0.36, 0.06, 0.2), (s * 0.85, -0.8, 0.72), 8, 6)
    m.ball("Eye", (0.22, 0.06, 0.16), (0, -0.82, 0.62), 8, 6)  # boquinha
    for (x, y, z, s) in ((-0.5, 0, 1.5, 0.75), (0.25, 0.1, 1.6, 0.9), (0.85, -0.1, 1.45, 0.6), (-0.05, -0.3, 1.95, 0.55),
                         (0.5, 0.3, 2.05, 0.4)):
        m.ball("Bubble", s, (x, y, z), 12, 8)


def jet_whale(m):
    # LIMITADO: baleinha de jato d'água com coroa dourada e auréola de neon
    rings = []
    N = 16
    secs = [(-1.35, 0.3, 0.3, 1.3), (-1.2, 0.95, 0.9, 1.3), (-0.6, 1.3, 1.2, 1.35), (0.4, 1.2, 1.1, 1.35),
            (1.2, 0.75, 0.7, 1.4), (1.8, 0.3, 0.3, 1.45)]
    for y, rx, rz, zc in secs:
        rings.append([(math.cos(a) * rx, y, zc + math.sin(a) * rz) for a in [i / N * math.tau for i in range(N)]])
    m.loft("Body", rings, sharp=70)
    m.ball("Accent", (1.9, 2.0, 1.0), (0, -0.3, 0.75), 16, 8)  # barriga clara
    for s in (-1, 1):
        m.ball("Body", (0.9, 0.3, 0.5), (s * 1.2, 0.0, 0.9), 10, 6, rot=(0, s * math.radians(-30), math.radians(20) * s))
        m.ball("Body", (1.0, 0.55, 0.22), (s * 0.5, 2.0, 1.75), 10, 6, rot=(0, s * math.radians(-25), 0))  # cauda
    face(m, -1.36, 1.45, spread=0.4, size=0.4, depth=0.16)
    # jato d'água
    m.cyl("Water", 0.12, 0.9, (0, -0.3, 2.95), r2=0.22, bevel=0, verts=10)
    for a in range(5):
        t = a / 5 * math.tau
        m.pipe("Water", [(0, -0.3, 3.35), (math.cos(t) * 0.45, -0.3 + math.sin(t) * 0.45, 3.7), (math.cos(t) * 0.75, -0.3 + math.sin(t) * 0.75, 3.35)], 0.09, verts=4, res=2)
    # coroa
    m.cyl("Gold", 0.5, 0.3, (0.55, 0.15, 2.65), bevel=0.05, verts=16)
    for k in range(5):
        t = k / 5 * math.tau
        m.cyl("Gold", 0.13, 0.35, (0.55 + math.cos(t) * 0.42, 0.15 + math.sin(t) * 0.42, 2.95), r2=0.02, bevel=0, verts=6)
        m.ball("Gem", 0.12, (0.55 + math.cos(t) * 0.5, 0.15 + math.sin(t) * 0.5, 2.65), 6, 4)
    m.torus("Glow", 0.75, 0.06, (0, 0.1, 4.25), maj=24, mn=4)


BUILDERS = [
    ("Pet_RoboVac", robovac, {"label": "Pet_RoboVac (robozinho aspirador)"}),
    ("Pet_BubbleBuddy", bubble_buddy, {"label": "Pet_BubbleBuddy (bolha com cara)"}),
    ("Pet_RubberDuck", rubber_duck, {"label": "Pet_RubberDuck (pato de borracha)"}),
    ("Pet_SpongeBuddy", sponge_buddy, {"label": "Pet_SpongeBuddy (esponja viva)"}),
    ("Pet_SprayBot", spray_bot, {"label": "Pet_SprayBot (borrifador vivo)"}),
    ("Pet_DustBunny", dust_bunny, {"label": "Pet_DustBunny (coelho de poeira)"}),
    ("Pet_SoapBar", soap_bar, {"label": "Pet_SoapBar (sabonete sonolento)"}),
    ("Pet_JetWhale", jet_whale, {"label": "Pet_JetWhale (LIMITADO)", "yaw": -20}),
]

COLORS = {
    "*": {"Eye": (35, 32, 48), "Shine": (255, 255, 255), "Blush": (255, 150, 175), "Bubble": (215, 240, 255),
          "Water": (90, 195, 255), "Glow": (90, 240, 255), "Gold": (255, 200, 50), "Metal": (180, 186, 200),
          "Dark": (50, 54, 66), "Hole": (200, 120, 90), "Bristle": (255, 210, 70)},
    "Pet_RoboVac": {"Body": (245, 247, 252), "Accent": (60, 200, 170), "Screen": (35, 40, 58), "Glow": (110, 255, 220)},
    "Pet_BubbleBuddy": {"Body": (150, 215, 255), "Accent": (255, 170, 230), "Bubble": (225, 245, 255)},
    "Pet_RubberDuck": {"Body": (255, 214, 50), "Beak": (255, 140, 40), "Accent": (255, 190, 40), "Cap": (110, 200, 255)},
    "Pet_SpongeBuddy": {"Body": (255, 180, 140), "Accent": (90, 200, 120), "Hole": (220, 130, 100)},
    "Pet_SprayBot": {"Glass": (200, 240, 255), "Water": (120, 230, 170), "Accent": (255, 120, 150), "Head": (255, 120, 150)},
    "Pet_DustBunny": {"Body": (190, 185, 200), "Accent": (255, 170, 190)},
    "Pet_SoapBar": {"Body": (200, 170, 255), "Accent": (255, 255, 255), "Bubble": (240, 250, 255)},
    "Pet_JetWhale": {"Body": (70, 130, 240), "Accent": (200, 230, 255), "Gem": (255, 70, 120)},
}

if __name__ == "__main__":
    main("pets", "Pets (7 + 1 limitado)", BUILDERS, COLORS, cols=4)
