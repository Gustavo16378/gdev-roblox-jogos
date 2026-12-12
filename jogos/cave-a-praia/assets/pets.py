# Pets originais do Cave a Praia: bichinhos redondos de olhão, cada um com o acessório que conta a
# piada (chapéu de praia, capacete de mineiro, óculos de mergulho, gorro, capacete de astronauta...).
# Origem no chão no centro, frente = -Y, ~2.5 a 3.5 studs de altura, cada um abaixo de 3 mil triângulos.
# Papéis comuns: Body, Belly, Dark (olho, boca), White (brilho do olho), Blush (bochecha); os outros
# são do acessório (Hat, Glass, Metal, Glow...). Glow = Neon no Roblox; Glass = vidro meio transparente.
#   python3 pets.py render <pasta>   ->  CAP_pets.png
#   python3 pets.py export <arquivo.fbx>
import math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, render_sheet, export_fbx, face  # noqa: E402

R90 = math.pi / 2


def ell_y(a, b, c, x, dz):
    """Y da frente de um elipsoide (diâmetros a, b, c) na altura dz do centro e no x dado."""
    k = 1 - (2 * x / a) ** 2 - (2 * dz / c) ** 2
    return -b / 2 * math.sqrt(max(0.02, k))


def eyes_on(m, a, b, c, zc, dz=0.15, x=0.42, scale=1.0, **kw):
    y = ell_y(a, b, c, x * scale, dz) + 0.04
    face(m, y, zc + dz, x=x, scale=scale, **kw)


def crab(m):
    a, b, c, zc = 2.3, 1.7, 1.3, 0.95
    m.ball("Body", (a, b, c), (0, 0, zc), 24, 14)
    m.ball("Belly", (1.8, 1.2, 0.5), (0, -0.12, 0.42), 16, 8)
    eyes_on(m, a, b, c, zc, dz=0.05, x=0.4)
    # olhinhos extras na antena (charme de caranguejo)
    for s in (-1, 1):
        m.tube("Body", [(s * 0.45, -0.25, 1.45), (s * 0.55, -0.35, 1.85)], 0.07, verts=6)
        m.ball("Body", (0.26, 0.26, 0.26), (s * 0.55, -0.35, 1.9), 10, 6)
        m.ball("Dark", (0.14, 0.08, 0.14), (s * 0.55, -0.47, 1.92), 8, 6)
    # garras
    for s in (-1, 1):
        m.tube("Body", [(s * 1.0, -0.2, 0.9), (s * 1.45, -0.55, 1.0), (s * 1.5, -0.95, 1.15)], 0.13, verts=8)
        m.ball("Body", (0.75, 0.6, 0.62), (s * 1.5, -1.1, 1.2), 14, 8)
        m.ball("Body", (0.32, 0.5, 0.26), (s * 1.42, -1.42, 1.48), 10, 6, rot=(math.radians(-30), 0, 0))
        m.ball("Belly", (0.22, 0.35, 0.1), (s * 1.5, -1.3, 1.36), 8, 6)
    # perninhas
    for s in (-1, 1):
        for k, y in enumerate((-0.25, 0.15, 0.5)):
            m.tube("Body", [(s * 0.95, y, 0.7), (s * 1.35, y + 0.05, 0.6), (s * 1.5, y + 0.1, 0.05)], 0.07, verts=6, r_end=0.04)
    # chapéu de palha de praia com fita
    m.cyl("Hat", 1.05, 0.08, (0, 0.12, 1.66), bevel=0.03, verts=20, rot=(math.radians(-8), 0, 0))
    m.ball("Hat", (1.0, 1.0, 0.7), (0, 0.18, 1.72), 16, 8)
    m.cyl("Accent", 0.47, 0.12, (0, 0.17, 1.78), bevel=0.02, verts=16, rot=(math.radians(-8), 0, 0))
    m.ball("Flower", (0.22, 0.12, 0.22), (0.4, -0.18, 1.85), 8, 6)


def pillbug(m):
    # tatuzinho: placas da carapaça uma atrás da outra, cabecinha na frente
    n = 6
    for k in range(n):
        t = k / (n - 1)
        w = 1.75 - 0.55 * abs(t - 0.4) ** 1.2
        h = 1.55 - 0.6 * abs(t - 0.35) ** 1.3
        y = -0.75 + k * 0.36
        role = "Body" if k % 2 == 0 else "Belly"
        m.ball(role, (w, 0.62, h), (0, y, 0.25 + h * 0.32), 18, 10)
    zc = 0.75
    m.ball("Head", (1.25, 0.8, 0.95), (0, -1.0, zc), 16, 10)
    face(m, ell_y(1.25, 0.8, 0.95, 0.3, 0.08) - 1.0 + 0.04, zc + 0.08, x=0.3, scale=0.8)
    for s in (-1, 1):
        m.tube("Head", [(s * 0.25, -1.25, 1.1), (s * 0.45, -1.55, 1.55), (s * 0.7, -1.6, 1.8)], 0.045, verts=6)
        m.ball("Accent", (0.2, 0.2, 0.2), (s * 0.72, -1.6, 1.82), 8, 6)
        for k in range(4):
            y = -0.6 + k * 0.42
            m.tube("Head", [(s * 0.6, y, 0.3), (s * 0.8, y, 0.12), (s * 0.85, y - 0.05, 0.02)], 0.06, verts=6)
    m.ball("Body", (0.6, 0.5, 0.45), (0, 1.3, 0.4), 12, 8)  # rabinho


def mole(m):
    # toupeira de capacete de mineiro com lanterna
    a, b, c, zc = 2.0, 1.8, 2.3, 1.2
    m.ball("Body", (a, b, c), (0, 0, zc), 24, 14)
    m.ball("Belly", (1.3, 0.6, 1.4), (0, -0.62, 0.95), 16, 10)
    eyes_on(m, a, b, c, zc, dz=0.25, x=0.36, eye=(0.26, 0.1, 0.34), smile=False)
    m.ball("Nose", (0.42, 0.34, 0.3), (0, -0.98, 1.08), 12, 8)
    m.box("White", (0.24, 0.06, 0.2), (0, -0.88, 0.85), 0.04)  # dentinhos
    m.box("Dark", (0.02, 0.07, 0.18), (0, -0.92, 0.85), 0.0)
    for s in (-1, 1):  # mãozonas de cavar
        m.ball("Hand", (0.6, 0.35, 0.5), (s * 0.95, -0.55, 0.65), 12, 8, rot=(0, 0, s * 0.4))
        for k in range(3):
            m.ball("Hand", (0.16, 0.24, 0.16), (s * (0.82 + k * 0.17), -0.8, 0.5), 8, 6)
        m.ball("Body", (0.55, 0.65, 0.3), (s * 0.55, -0.15, 0.12), 10, 6)  # pezinhos
    # capacete
    m.lathe("Hat", [(0, 2.62), (0.45, 2.58), (0.78, 2.4), (0.95, 2.1), (1.02, 1.95), (0, 1.95)], steps=20)
    m.cyl("Hat", 1.12, 0.08, (0, 0.05, 1.95), bevel=0.03, verts=20)
    m.box("Hat", (0.18, 1.6, 0.12), (0, 0.15, 2.58), 0.05)
    m.cyl("Metal", 0.24, 0.24, (0, -0.95, 2.22), rot=(R90 + 0.2, 0, 0), bevel=0.04, verts=12)
    m.cyl("Glow", 0.18, 0.05, (0, -1.08, 2.25), rot=(R90 + 0.2, 0, 0), bevel=0.01, verts=12)


def turtle(m):
    # tartaruga de óculos de mergulho e snorkel
    m.lathe("Shell", [(0, 2.05), (0.6, 1.98), (1.1, 1.72), (1.38, 1.3), (1.45, 0.95), (0, 0.95)], steps=20, scale=(1, 1.1, 1))
    m.torus("Belly", 1.42, 0.14, (0, 0, 0.95), maj=24, mn=6)
    m.ball("Belly", (2.6, 2.8, 0.7), (0, 0, 0.75), 18, 8)
    # placas do casco
    m.ball("Accent", (0.85, 0.85, 0.3), (0, 0, 2.0), 12, 6)
    for k in range(6):
        ang = k / 6 * math.tau
        x, y = 0.95 * math.cos(ang), 1.05 * math.sin(ang)
        o = m.ball("Accent", (0.7, 0.7, 0.25), (x, y, 1.6), 10, 6)
        o.rotation_euler = (-math.sin(ang) * 0.75, math.cos(ang) * 0.75, 0)
    # cabeça pra fora na frente
    hz = 1.35
    m.ball("Body", (1.35, 1.2, 1.15), (0, -1.55, hz), 16, 10)
    yf = -1.55 + ell_y(1.35, 1.2, 1.15, 0.0, 0) + 0.02
    # óculos de mergulho: duas lentes num aro e a tira em volta da cabeça
    m.box("Mask", (1.05, 0.22, 0.48), (0, yf - 0.02, hz + 0.18), 0.12)
    for s in (-1, 1):
        m.ball("Dark", (0.24, 0.1, 0.3), (s * 0.24, yf - 0.1, hz + 0.18), 10, 6)
        m.ball("White", (0.08, 0.04, 0.08), (s * 0.24 + 0.06, yf - 0.15, hz + 0.26), 6, 4)
        m.box("Glass", (0.42, 0.06, 0.36), (s * 0.25, yf - 0.14, hz + 0.18), 0.08)
    m.torus("Mask", 0.62, 0.06, (0, -1.5, hz + 0.18), rot=(0, 0, 0), maj=20, mn=4)
    m.tube("Dark", [(0.13 * math.cos(a), yf + 0.02, hz - 0.22 + 0.06 * math.sin(a)) for a in [math.radians(200 + 140 * i / 6) for i in range(7)]], 0.03, verts=6)
    # snorkel
    m.tube("Snorkel", [(0.62, -1.45, hz + 0.1), (0.72, -1.45, hz + 0.5), (0.72, -1.4, hz + 1.05)], 0.08, verts=8)
    m.cyl("Mask", 0.11, 0.12, (0.72, -1.4, hz + 1.1), bevel=0.02, verts=8)
    # nadadeiras
    for sx in (-1, 1):
        for sy, ln in ((-1, 0.95), (1, 0.7)):
            o = m.ball("Body", (ln, 0.55, 0.35), (sx * 1.25, sy * 0.95, 0.42), 12, 6)
            o.rotation_euler = (0, 0, sx * sy * -0.6)
    m.ball("Body", (0.3, 0.5, 0.25), (0, 1.55, 0.6), 8, 6)


def cactus(m):
    # cactinho no vaso que anda: corpo com gomos, bracinhos, florzinha e espinhos brancos
    m.lathe("Pot", [(0, 0.0), (0.72, 0.0), (0.9, 0.85), (1.02, 0.88), (1.02, 1.12), (0, 1.12)], steps=18)
    m.cyl("Soil", 0.9, 0.06, (0, 0, 1.1), bevel=0.0, verts=18)
    prof = [(0.0, 1.0), (0.78, 1.05), (0.82, 1.8), (0.78, 2.5), (0.55, 2.95), (0.0, 3.08)]
    o = m.lathe("Body", prof, steps=10, sharp=180)
    for v in o.data.vertices:  # gomos: puxa os vértices do meio de cada lado pra dentro
        ang = math.atan2(v.co.y, v.co.x)
        k = 0.92 + 0.08 * abs(math.cos(ang * 5))
        v.co.x *= k
        v.co.y *= k
    zc = 2.05
    face(m, -0.8, zc, x=0.3, scale=0.85)
    for s in (-1, 1):
        z0 = 1.85 if s < 0 else 2.15
        m.tube("Body", [(s * 0.7, 0, z0), (s * 1.2, 0, z0 + 0.05), (s * 1.3, 0, z0 + 0.5)], 0.22, verts=10)
        m.ball("Body", (0.44, 0.44, 0.44), (s * 1.3, 0, z0 + 0.5), 10, 6)
    for k in range(5):
        a = k / 5 * math.tau
        m.ball("Flower", (0.32, 0.32, 0.14), (0.2 * math.cos(a), 0.2 * math.sin(a), 3.1), 8, 6)
    m.ball("Accent", (0.2, 0.2, 0.15), (0, 0, 3.15), 8, 6)
    import random
    rnd = random.Random(3)
    for k in range(14):
        a = rnd.uniform(0, math.tau)
        if -2.2 < a < -0.9 and True:
            a += 1.6  # deixa o rosto livre
        z = rnd.uniform(1.3, 2.8)
        r = 0.8 if z < 2.5 else 0.7
        m.cyl("White", 0.035, 0.18, (r * math.cos(a), r * math.sin(a), z), rot=(0, R90, a), bevel=0.0, verts=4, r2=0.0)


def seal(m):
    # foca bebê de gorro com pompom
    m.lathe("Body", [(0, 0.0), (0.7, 0.05), (1.05, 0.5), (1.05, 1.1), (0.85, 1.75), (0.45, 2.15), (0, 2.25)], steps=20,
            scale=(1, 1.05, 1))
    zc = 1.4
    face(m, -0.98, zc, x=0.36, eye=(0.34, 0.12, 0.42), scale=0.9)
    m.ball("Dark", (0.24, 0.12, 0.16), (0, -1.0, zc - 0.12), 8, 6)  # nariz
    for s in (-1, 1):
        for k in range(3):
            m.ball("Dark", (0.05, 0.03, 0.05), (s * (0.2 + k * 0.1), -0.98, zc - 0.25 + (k % 2) * 0.06), 4, 3)
        o = m.ball("Belly", (0.4, 0.9, 0.22), (s * 0.95, -0.35, 0.3), 10, 6)
        o.rotation_euler = (0, s * 0.5, s * 0.5)
    m.ball("Belly", (0.95, 0.7, 0.2), (0, 1.0, 0.12), 10, 6)
    m.ball("Belly", (1.2, 0.5, 1.2), (0, -0.82, 0.8), 14, 8)
    # gorro
    m.lathe("Hat", [(0, 2.65), (0.4, 2.6), (0.72, 2.35), (0.85, 2.0), (0, 2.0)], steps=18)
    m.torus("Accent", 0.85, 0.13, (0, 0, 2.0), maj=20, mn=6)
    m.ball("Accent", (0.45, 0.45, 0.45), (0, 0, 2.75), 10, 8)


def magma(m):
    # bolinha de magma: pedra escura facetada com rachaduras acesas e chaminha no topo
    m.ico("Body", (2.1, 1.9, 1.9), (0, 0, 1.0), sub=2, jitter=0.07, seed=11)
    zc = 1.05
    # rachaduras brilhantes (tubos finos na superfície, longe do rosto)
    import random
    rnd = random.Random(5)
    for k in range(6):
        a0 = rnd.uniform(0.25, 2.9) if k % 2 else rnd.uniform(3.4, 6.0)
        z0 = rnd.uniform(0.5, 1.6)
        pts = []
        for i in range(5):
            a = a0 + i * 0.16
            z = z0 + math.sin(i * 1.7) * 0.12
            dz = (z - 1.0) / 0.95
            r = 1.03 * math.sqrt(max(0.05, 1 - dz * dz))
            pts.append((r * math.cos(a), 0.92 * r * math.sin(a) * 0.95 + 0.0, z))
        m.tube("Glow", pts, 0.05, verts=5)
    face(m, ell_y(2.1, 1.9, 1.9, 0.38, 0.05) + 0.02, zc + 0.05, x=0.38, white="Glow", pink="Blush")
    for s in (-1, 1):
        m.cyl("Horn", 0.18, 0.5, (s * 0.55, 0.1, 1.95), rot=(0, s * -0.4, 0), bevel=0.0, verts=6, r2=0.02)
        m.ball("Body", (0.55, 0.6, 0.35), (s * 0.5, -0.1, 0.12), 8, 6)
    for k, (x, h) in enumerate(((0, 0.9), (-0.25, 0.55), (0.27, 0.6))):
        m.cyl("Glow", 0.22, h, (x, 0.2, 1.9 + h / 2), bevel=0.0, verts=6, r2=0.0)
    m.cyl("Flame", 0.12, 0.45, (0, 0.2, 2.05), bevel=0.0, verts=6, r2=0.0)


def moon_bunny(m):
    # coelhinho astronauta: capacete-bolha (vidro), orelhas pra fora, mochila de oxigênio
    m.ball("Suit", (1.7, 1.5, 1.4), (0, 0, 0.8), 18, 10)
    m.box("Accent", (0.55, 0.12, 0.4), (0, -0.74, 0.85), 0.08)  # painel no peito
    m.ball("Glow", (0.12, 0.06, 0.12), (-0.12, -0.8, 0.88), 6, 4)
    m.ball("Accent", (0.12, 0.06, 0.12), (0.12, -0.8, 0.88), 6, 4)
    for s in (-1, 1):
        m.ball("Suit", (0.5, 0.6, 0.35), (s * 0.45, -0.1, 0.12), 10, 6)
        m.ball("Suit", (0.4, 0.4, 0.6), (s * 0.85, -0.2, 0.75), 10, 6)
    m.box("Metal", (1.1, 0.6, 1.1), (0, 0.8, 1.05), 0.2)  # mochila
    m.cyl("Glow", 0.1, 0.08, (0, 1.12, 1.25), rot=(R90, 0, 0), bevel=0.0, verts=8)
    zc = 2.05
    m.ball("Body", (1.4, 1.25, 1.2), (0, 0, zc), 18, 10)
    face(m, ell_y(1.4, 1.25, 1.2, 0.3, 0.05) + 0.03, zc + 0.05, x=0.3, scale=0.8)
    m.ball("Blush", (0.16, 0.08, 0.1), (0, -0.62, zc - 0.05), 6, 4)  # narizinho
    for s in (-1, 1):
        m.ball("Body", (0.36, 0.25, 1.15), (s * 0.32, 0.05, zc + 1.2), 10, 8, rot=(0, s * 0.18, 0))
        m.ball("Blush", (0.2, 0.1, 0.8), (s * 0.32, -0.06, zc + 1.2), 8, 6, rot=(0, s * 0.18, 0))
    m.ball("Glass", (1.9, 1.85, 1.75), (0, -0.05, zc + 0.05), 20, 12)
    m.torus("Metal", 0.82, 0.1, (0, 0, zc - 0.78), maj=20, mn=6)
    m.tube("Metal", [(0.75, 0.2, zc + 0.6), (0.85, 0.25, zc + 1.2)], 0.03, verts=4)
    m.ball("Glow", (0.14, 0.14, 0.14), (0.85, 0.25, zc + 1.25), 6, 4)


def sand_dragon(m):
    # LIMITADO: dragãozinho de areia dourada com coroa, asas de cristal e joia no peito
    a, b, c, zc = 1.9, 1.8, 1.7, 1.0
    m.ball("Body", (a, b, c), (0, 0, zc), 20, 12)
    m.ball("Belly", (1.2, 0.5, 1.15), (0, -0.7, 0.9), 14, 8)
    hz = 2.2
    m.ball("Body", (1.55, 1.4, 1.3), (0, -0.25, hz), 18, 10)
    m.ball("Body", (0.85, 0.6, 0.55), (0, -0.95, hz - 0.25), 12, 8)  # focinho
    for s in (-1, 1):
        m.ball("Dark", (0.08, 0.05, 0.06), (s * 0.15, -1.24, hz - 0.18), 6, 4)
    face(m, -0.25 + ell_y(1.55, 1.4, 1.3, 0.36, 0.15) + 0.04, hz + 0.15, x=0.42, scale=0.8, smile=False)
    for s in (-1, 1):
        m.cyl("Horn", 0.14, 0.6, (s * 0.45, 0.05, hz + 0.65), rot=(-0.4, s * -0.35, 0), bevel=0.0, verts=8, r2=0.02)
        # asas de cristal: duas placas facetadas
        m.side("Wing", [(0, 0), (0.9, 0.55), (1.25, 1.2), (0.7, 0.85), (0.55, 0.3)], 0.08, loc=(s * 0.75, 0.55, 1.35),
               rot=(0, 0, s * 0.45 + (math.pi if s < 0 else 0)), bevel=0.02)
        m.ball("Body", (0.5, 0.6, 0.35), (s * 0.5, -0.2, 0.15), 8, 6)
        m.ball("Body", (0.35, 0.35, 0.5), (s * 0.72, -0.55, 0.8), 8, 6)
    # coroa
    m.cyl("Crown", 0.42, 0.22, (0, -0.15, hz + 0.68), bevel=0.02, verts=10)
    for k in range(5):
        ang = k / 5 * math.tau
        m.cyl("Crown", 0.08, 0.25, (0.38 * math.cos(ang), -0.15 + 0.38 * math.sin(ang), hz + 0.88), bevel=0.0, verts=4, r2=0.0)
    m.ico("Gem", (0.3, 0.18, 0.34), (0, -0.98, 1.2), sub=1)
    m.ico("Gem", (0.14, 0.1, 0.14), (0, -0.52, hz + 0.72), sub=0)
    # rabo com ponta de cristal
    m.tube("Body", [(0, 0.8, 0.5), (0.3, 1.35, 0.35), (0.7, 1.6, 0.55), (0.95, 1.6, 0.9)], 0.25, verts=8, r_end=0.08)
    m.ico("Wing", (0.38, 0.2, 0.5), (1.0, 1.6, 1.05), sub=0)
    for k in range(3):
        m.cyl("Horn", 0.12, 0.3, (0, 0.45 + k * 0.32, 1.85 - k * 0.3), rot=(-0.5 - k * 0.25, 0, 0), bevel=0.0, verts=4, r2=0.0)


def _lite(fn, lod):
    def f(m):
        m.lod = lod
        fn(m)
    return f


crab, pillbug, mole, turtle, moon_bunny = (_lite(f, 0.75) for f in (crab, pillbug, mole, turtle, moon_bunny))

BUILDERS = [("Pet_Crab", crab), ("Pet_Pillbug", pillbug), ("Pet_Mole", mole), ("Pet_Turtle", turtle), ("Pet_Cactus", cactus),
            ("Pet_Seal", seal), ("Pet_Magma", magma), ("Pet_MoonBunny", moon_bunny), ("Pet_SandDragon_Limited", sand_dragon)]

COLORS = {
    "*": {"Dark": (40, 36, 50), "White": (255, 255, 255), "Blush": (255, 150, 170), "Glow": (255, 170, 40), "Metal": (190, 198, 214),
          "Glass": (190, 235, 255)},
    "Pet_Crab": {"Body": (255, 96, 70), "Belly": (255, 196, 160), "Hat": (246, 214, 130), "Accent": (60, 170, 230),
                 "Flower": (255, 120, 190)},
    "Pet_Pillbug": {"Body": (110, 124, 160), "Belly": (140, 156, 196), "Head": (84, 94, 124), "Accent": (255, 200, 90)},
    "Pet_Mole": {"Body": (126, 98, 86), "Belly": (196, 166, 146), "Nose": (255, 130, 160), "Hand": (255, 170, 180),
                 "Hat": (255, 206, 40), "Glow": (255, 250, 200)},
    "Pet_Turtle": {"Shell": (70, 180, 100), "Accent": (46, 140, 80), "Belly": (240, 220, 150), "Body": (150, 222, 120),
                   "Mask": (255, 120, 50), "Glass": (150, 225, 255), "Snorkel": (255, 210, 50)},
    "Pet_Cactus": {"Body": (90, 190, 100), "Pot": (226, 120, 80), "Soil": (110, 76, 56), "Flower": (255, 120, 180), "Accent": (255, 220, 70)},
    "Pet_Seal": {"Body": (232, 238, 248), "Belly": (206, 216, 236), "Hat": (230, 60, 70), "Accent": (255, 255, 255)},
    "Pet_Magma": {"Body": (72, 60, 70), "Glow": (255, 140, 30), "Horn": (40, 34, 42), "Flame": (255, 230, 90), "Blush": (255, 110, 80)},
    "Pet_MoonBunny": {"Suit": (240, 242, 250), "Body": (226, 214, 255), "Accent": (90, 120, 230), "Glow": (110, 255, 210)},
    "Pet_SandDragon_Limited": {"Body": (255, 200, 60), "Belly": (255, 240, 190), "Horn": (255, 250, 230), "Wing": (120, 230, 255),
                               "Crown": (255, 160, 40), "Gem": (255, 70, 140)},
}

if __name__ == "__main__":
    args = sys.argv[1:]
    only = args[2:]
    if args[0] == "render":
        os.makedirs(args[1], exist_ok=True)
        render_sheet([b for b in BUILDERS if not only or b[0] in only], COLORS, os.path.join(args[1], "CAP_pets.png"),
                     "Pets  ·  8 do jogo + 1 limitado", cols=5, tile=(320, 320), view=(0.45, -1.0, 0.4))
    elif args[0] == "export":
        export_fbx(BUILDERS, args[1])
