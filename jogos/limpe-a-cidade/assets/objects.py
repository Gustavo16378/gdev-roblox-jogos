# Objetos sujos pra lavar, na versão LIMPA (a sujeira entra por cima no código, em grade).
# Carro, ônibus, muro com pichação genérica (formas, sem palavras), banco de praça, estátua genérica,
# fonte, avião pequeno e fachadas de casa e loja. Origem no chão no centro, frente = -Y.
# Papéis: Body (pintura), Glass, Trim (plástico escuro/borracha), Tire, Rim, Lamp (farol, neon),
# TailLight, Stripe, Wall, Roof, Door, Window, Frame, Stone, Metal, Wood, Water, Sign (placa onde o
# código põe texto), AwningA/AwningB (toldo listrado), GraffitiA/B/C (manchas da pichação: o código
# pode esconder conforme limpa), Statue, Accent.
#   python3 objects.py render <pasta>  |  python3 objects.py export <arquivo.fbx>
import math
from kit import main, mirror_x  # noqa: F401


# ---------------------------------------------------------------- veículos

def wheel(m, x, y, r, w, side):
    """Pneu com aro e calota, eixo em X. side = +1 (esquerda, +X) ou -1."""
    rot = (0, math.radians(90), 0)
    m.cyl("Tire", r, w, (x, y, r), rot=rot, bevel=r * 0.22, verts=18, segs=2)
    m.cyl("Rim", r * 0.55, w + 0.06, (x + side * 0.02, y, r), rot=rot, bevel=0.06, verts=14)
    m.cyl("Trim", r * 0.2, w + 0.14, (x + side * 0.03, y, r), rot=rot, bevel=0.04, verts=8, segs=1)
    # caixa de roda escura atrás do pneu
    m.cyl("Trim", r * 1.18, 0.08, (x - side * (w / 2 - 0.25), y, r + 0.05), rot=rot, bevel=0.0, verts=18)


def car(m):
    L, W = 10.6, 4.7
    z0 = 0.6
    m.box("Body", (W, L, 1.65), (0, 0, z0 + 0.82), 0.45, segs=3)
    m.box("Body", (W - 0.1, L - 1.0, 0.3), (0, 0.1, z0 + 1.72), 0.14, segs=2)  # cintura
    # cabine: vidro + teto + colunas
    prof = [(3.35, 2.45), (2.75, 4.05), (-0.55, 4.05), (-2.1, 2.45)]
    m.prism("Glass", [(y, z) for y, z in prof], -2.05, 2.05, bevel=0.18, axis="Y")
    m.box("Body", (4.25, 3.6, 0.3), (0, 1.1, 4.1), 0.14, segs=2)
    for s in (-1, 1):
        x = s * 2.06
        m.beam("Body", (x, -2.08, 2.45), (x, -0.62, 4.05), 0.16, 0.32, 0.06)   # coluna A
        m.beam("Body", (x, 1.0, 2.45), (x, 1.0, 4.05), 0.16, 0.38, 0.06)      # coluna B
        m.beam("Body", (x, 3.32, 2.45), (x, 2.7, 4.05), 0.16, 0.5, 0.06)      # coluna C
        m.box("Trim", (0.12, 0.45, 0.12), (s * 2.38, 0.4, 2.0), 0.04, segs=1)  # maçaneta
        m.box("Trim", (0.12, 0.45, 0.12), (s * 2.38, 2.2, 2.0), 0.04, segs=1)
        m.box("Body", (0.4, 0.5, 0.3), (s * 2.45, -1.7, 2.6), 0.1, segs=2)    # retrovisor
        m.box("Trim", (0.06, 4.6, 0.06), (s * 2.36, 0.4, 1.35), 0.02, segs=1)  # friso
    # frente
    m.box("Trim", (W + 0.1, 0.5, 0.6), (0, -L / 2 + 0.05, z0 + 0.3), 0.2, segs=2)   # para-choque
    m.box("Trim", (2.2, 0.2, 0.5), (0, -L / 2 + 0.05, z0 + 1.05), 0.1, segs=2)     # grade
    for s in (-1, 1):
        m.box("Lamp", (1.0, 0.2, 0.42), (s * 1.6, -L / 2 + 0.08, z0 + 1.1), 0.12, segs=2)
        m.box("TailLight", (1.0, 0.2, 0.4), (s * 1.6, L / 2 - 0.06, z0 + 1.15), 0.12, segs=2)
    m.box("Trim", (W + 0.1, 0.5, 0.6), (0, L / 2 - 0.05, z0 + 0.3), 0.2, segs=2)
    m.box("Accent", (1.4, 0.08, 0.4), (0, L / 2 + 0.2, z0 + 0.62), 0.04, segs=1)  # placa (sem texto)
    m.box("Accent", (1.4, 0.08, 0.4), (0, -L / 2 - 0.2, z0 + 0.62), 0.04, segs=1)
    for y in (-3.3, 3.2):
        for s in (-1, 1):
            wheel(m, s * 2.25, y, 0.98, 0.8, s)


def bus(m):
    L, W, H = 24.0, 7.0, 8.4
    z0 = 1.0
    m.box("Body", (W, L, H - z0), (0, 0, z0 + (H - z0) / 2), 0.55, segs=3)
    m.box("Trim", (W + 0.05, L + 0.05, 0.6), (0, 0, z0 + 0.3), 0.2, segs=2)  # saia
    m.box("Stripe", (W + 0.08, L - 1.2, 0.55), (0, 0.4, z0 + 2.6), 0.08, segs=1)
    # janelas laterais com colunas
    for s in (-1, 1):
        n = 6
        y0, y1 = -7.5, 10.8
        step = (y1 - y0) / n
        for i in range(n):
            yc = y0 + step * (i + 0.5)
            if s == -1 and i == 0:
                continue  # porta da frente no lugar da 1ª janela (lado direito = -X)
            m.box("Glass", (0.2, step - 0.45, 2.3), (s * (W / 2 + 0.02), yc, z0 + 4.55), 0.12, segs=2)
        m.box("Trim", (0.12, y1 - y0 + 0.2, 0.18), (s * (W / 2 + 0.06), (y0 + y1) / 2, z0 + 3.3), 0.05, segs=1)
    # portas (lado direito, -X)
    for yc in (-8.5, 2.0):
        m.box("Frame", (0.14, 2.6, 5.4), (-W / 2 - 0.02, yc, z0 + 3.0), 0.1, segs=1)
        for k in (-1, 1):
            m.box("Glass", (0.18, 1.1, 4.8), (-W / 2 - 0.06, yc + k * 0.62, z0 + 3.1), 0.1, segs=1)
    # para-brisa, letreiro, faróis
    m.box("Glass", (W - 0.9, 0.2, 3.4), (0, -L / 2 - 0.02, z0 + 4.2), 0.25, segs=2)
    m.box("Trim", (W - 0.9, 0.24, 0.9), (0, -L / 2 - 0.02, z0 + 6.5), 0.15, segs=2)
    m.box("Lamp", (W - 1.8, 0.28, 0.55), (0, -L / 2 - 0.05, z0 + 6.5), 0.1, segs=1)  # letreiro de destino
    m.box("Glass", (W - 0.9, 0.2, 2.4), (0, L / 2 + 0.02, z0 + 5.0), 0.25, segs=2)
    m.box("Trim", (W + 0.1, 0.5, 0.9), (0, -L / 2 - 0.05, z0 + 0.6), 0.25, segs=2)
    m.box("Trim", (W + 0.1, 0.5, 0.9), (0, L / 2 + 0.05, z0 + 0.6), 0.25, segs=2)
    for s in (-1, 1):
        m.box("Lamp", (1.1, 0.24, 0.6), (s * 2.6, -L / 2 - 0.05, z0 + 1.65), 0.14, segs=2)
        m.box("TailLight", (0.6, 0.24, 1.4), (s * 3.0, L / 2 + 0.05, z0 + 2.0), 0.14, segs=2)
        m.beam("Trim", (s * 3.3, -L / 2 + 0.2, z0 + 5.6), (s * 4.1, -L / 2 - 0.6, z0 + 5.4), 0.14, 0.14, 0.04)
        m.box("Trim", (0.3, 0.6, 1.2), (s * 4.15, -L / 2 - 0.65, z0 + 4.9), 0.1, segs=2)  # retrovisor
    m.box("Trim", (4.2, 5.0, 0.8), (0, 3.0, H + 0.35), 0.25, segs=2)  # ar-condicionado
    for i in range(3):
        m.box("Metal", (3.4, 0.25, 0.1), (0, 1.3 + i * 1.6, H + 0.78), 0.04, segs=1)
    for y in (-6.6, 6.6):
        for s in (-1, 1):
            wheel(m, s * 3.2, y, 1.35, 1.1, s)


def plane(m):
    # aviãozinho de asa alta (genérico): fuselagem em anéis, asa por cima, cauda, hélice e trem de pouso
    rings = []
    secs = [(-7.2, 0.6, 0.6, 1.9), (-6.6, 1.25, 1.3, 1.95), (-5.4, 1.6, 1.7, 2.05), (-2.0, 1.7, 1.85, 2.15),
            (1.0, 1.5, 1.6, 2.25), (4.0, 0.9, 1.0, 2.55), (6.8, 0.38, 0.5, 2.85)]
    N = 14
    for y, rx, rz, zc in secs:
        rings.append([(math.cos(a) * rx, y, zc + math.sin(a) * rz) for a in [i / N * math.tau for i in range(N)]])
    m.loft("Body", rings, sharp=55)
    m.cyl("Accent", 0.6, 0.4, (0, -7.35, 1.9), r2=0.25, rot=(math.radians(90), 0, 0), bevel=0.1, verts=14)  # cubo da hélice
    for a in (0, 180):
        m.box("Trim", (0.4, 0.14, 3.4), (0, -7.62, 1.9), 0.1, rot=(0, math.radians(a + 20), 0), segs=1)
    # janelas
    for s in (-1, 1):
        for y, w in ((-3.4, 1.4), (-1.6, 1.4)):
            m.box("Glass", (0.3, w, 0.95), (s * 1.6, y, 2.75), 0.18, rot=(0, s * math.radians(-12), 0), segs=2)
    m.prism("Glass", [(-4.8, 2.6), (-3.9, 3.55), (-3.0, 3.6), (-3.0, 2.6)], -1.3, 1.3, bevel=0.15, axis="Y")  # para-brisa
    # asa alta e suportes
    m.box("Wing", (21.0, 3.0, 0.38), (0, -2.1, 3.85), 0.17, segs=2)
    for s in (-1, 1):
        m.box("Stripe", (2.0, 3.04, 0.42), (s * 9.5, -2.1, 3.85), 0.17, segs=2)  # pontas da asa
        m.beam("Metal", (s * 1.3, -1.8, 1.4), (s * 5.0, -2.0, 3.65), 0.18, 0.4, 0.06)
        m.box("Lamp", (0.3, 0.3, 0.3), (s * 10.55, -2.4, 3.85), 0.1, segs=1)
    m.box("Stripe", (0.1, 9.0, 0.45), (1.75, 0.0, 2.1), 0.03, rot=(0, math.radians(-5), 0), segs=1)
    m.box("Stripe", (0.1, 9.0, 0.45), (-1.75, 0.0, 2.1), 0.03, rot=(0, math.radians(5), 0), segs=1)
    # cauda
    m.prism("Wing", [(4.8, 2.9), (7.1, 2.9), (7.4, 6.2), (6.5, 6.2)], -0.18, 0.18, bevel=0.12, axis="Y")
    m.prism("Stripe", [(6.4, 5.5), (7.3, 5.5), (7.4, 6.25), (6.5, 6.25)], -0.2, 0.2, bevel=0.1, axis="Y")
    m.box("Wing", (7.0, 1.7, 0.25), (0, 6.5, 2.95), 0.11, segs=2)
    # trem de pouso
    for s in (-1, 1):
        m.beam("Metal", (s * 1.0, -2.6, 0.9), (s * 2.6, -2.6, 0.6), 0.2, 0.3, 0.06)
        m.cyl("Tire", 0.55, 0.45, (s * 2.6, -2.6, 0.55), rot=(0, math.radians(90), 0), bevel=0.15, verts=14)
        m.cyl("Rim", 0.28, 0.5, (s * 2.6, -2.6, 0.55), rot=(0, math.radians(90), 0), bevel=0.05, verts=10)
    m.beam("Metal", (0, -6.0, 1.1), (0, -6.1, 0.5), 0.18, 0.18, 0.05)
    m.cyl("Tire", 0.4, 0.35, (0, -6.1, 0.4), rot=(0, math.radians(90), 0), bevel=0.12, verts=12)


# ---------------------------------------------------------------- praça

def bench(m):
    L = 7.0
    for k in range(3):  # assento
        m.box("Wood", (L, 0.55, 0.22), (0, -0.75 + k * 0.62, 1.55), 0.08, segs=2)
    for k in range(3):  # encosto inclinado
        z = 2.2 + k * 0.62
        m.box("Wood", (L, 0.22, 0.48), (0, 0.85 + (z - 2.2) * 0.18, z), 0.08, rot=(math.radians(-10), 0, 0), segs=2)
    for s in (-1, 1):  # pés de ferro fundido com braço
        x = s * (L / 2 - 0.6)
        m.prism("Metal", [(-0.9, 0), (-0.55, 0), (-0.4, 1.4), (0.55, 1.4), (0.7, 0), (1.05, 0), (0.85, 1.45),
                          (1.25, 3.7), (0.95, 3.75), (0.55, 1.65), (-0.75, 1.65)], x - 0.14, x + 0.14, bevel=0.06, axis="X")
        m.beam("Metal", (x, -1.05, 1.75), (x, -1.0, 2.45), 0.26, 0.26, 0.08)
        m.box("Metal", (0.4, 1.9, 0.22), (x, -0.25, 2.55), 0.08, segs=2)  # braço
        m.ball("Metal", (0.42, 0.42, 0.34), (x, -1.15, 2.55), 10, 6)
    # rebites
    for x in (-2.9, 2.9):
        for k in range(3):
            m.ball("Metal", 0.1, (x, -0.75 + k * 0.62, 1.67), 6, 4)


def statue(m):
    # estátua genérica: pedestal em degraus, plaquinha, figura de capa erguendo uma estrela, pombo na cabeça
    m.box("Stone", (6.4, 6.4, 0.6), (0, 0, 0.3), 0.12, segs=2)
    m.box("Stone", (5.4, 5.4, 0.6), (0, 0, 0.9), 0.12, segs=2)
    m.box("Stone", (4.0, 4.0, 3.6), (0, 0, 3.0), 0.14, segs=2)
    m.box("Stone", (4.6, 4.6, 0.5), (0, 0, 5.05), 0.12, segs=2)
    m.box("Stone", (4.3, 4.3, 0.3), (0, 0, 1.35), 0.08, segs=1)
    m.box("Metal", (2.2, 0.12, 1.0), (0, -2.04, 3.2), 0.05, segs=1)  # placa sem texto
    z = 5.3
    m.box("Statue", (2.4, 2.4, 0.4), (0, 0, z + 0.2), 0.12, segs=2)  # base da figura
    for s in (-1, 1):  # pernas e botas
        m.cyl("Statue", 0.34, 2.0, (s * 0.42, 0, z + 1.4), bevel=0.1, verts=12)
        m.box("Statue", (0.6, 0.95, 0.4), (s * 0.42, -0.15, z + 0.6), 0.15, segs=2)
    m.cyl("Statue", 1.15, 2.8, (0, 0.05, z + 3.3), r2=0.8, bevel=0.25, verts=16, segs=2)  # casaco
    m.cyl("Statue", 0.95, 1.9, (0, 0.35, z + 2.8), r2=0.6, bevel=0.2, verts=16)  # capa atrás
    m.box("Statue", (1.9, 0.9, 0.5), (0, 0, z + 4.75), 0.22, segs=2)  # ombros
    m.cyl("Statue", 0.3, 0.4, (0, 0, z + 5.1), bevel=0.08, verts=12)
    m.ball("Statue", (1.15, 1.2, 1.25), (0, 0, z + 5.8), 16, 10)  # cabeça (sem rosto)
    m.cyl("Statue", 0.72, 0.18, (0, 0, z + 6.3), bevel=0.06, verts=16)  # chapéu
    m.cyl("Statue", 0.5, 0.55, (0, 0, z + 6.6), r2=0.45, bevel=0.1, verts=16)
    # braço erguido com estrela, outro na cintura
    m.beam("Statue", (0.95, 0, z + 4.6), (1.45, -0.2, z + 6.2), 0.5, 0.5, 0.2)
    m.beam("Statue", (1.45, -0.2, z + 6.2), (1.5, -0.3, z + 7.3), 0.42, 0.42, 0.18)
    m.ball("Statue", 0.55, (1.5, -0.3, z + 7.5), 10, 8)
    pts = [(math.cos(a) * (0.75 if i % 2 == 0 else 0.32), math.sin(a) * (0.75 if i % 2 == 0 else 0.32))
           for i, a in enumerate([math.pi / 2 + i * math.pi / 5 for i in range(10)])]
    m.prism("Accent", [(x + 1.5, zz + z + 8.5) for x, zz in pts], -0.62, -0.18, bevel=0.06, axis="Y")
    m.beam("Statue", (-0.95, 0, z + 4.6), (-1.5, -0.2, z + 3.6), 0.48, 0.48, 0.2)
    m.beam("Statue", (-1.5, -0.2, z + 3.6), (-0.9, -0.4, z + 3.0), 0.42, 0.42, 0.18)
    # pombo
    pz = z + 6.95
    m.ball("Pigeon", (0.55, 0.85, 0.5), (0.05, 0.1, pz), 12, 8)
    m.ball("Pigeon", (0.4, 0.4, 0.4), (0.05, -0.35, pz + 0.3), 10, 8)
    m.cyl("Accent", 0.08, 0.2, (0.05, -0.6, pz + 0.27), r2=0.02, rot=(math.radians(90), 0, 0), bevel=0, verts=6)
    m.box("Pigeon", (0.3, 0.5, 0.1), (0.05, 0.6, pz + 0.05), 0.04, rot=(math.radians(-20), 0, 0), segs=1)


def fountain(m):
    # fonte redonda: tanque baixo com borda, água, coluna com duas bacias e jatos
    R = 5.2
    m.lathe("Stone", [(0, 0), (R, 0), (R + 0.1, 0.15), (R + 0.1, 1.35), (R - 0.05, 1.55), (R - 0.7, 1.55),
                      (R - 0.75, 1.35), (R - 0.75, 0.3), (0, 0.3)], steps=28, sharp=40)
    m.cyl("Water", R - 0.72, 0.1, (0, 0, 1.0), bevel=0.0, verts=28)
    m.lathe("Stone", [(0, 0.3), (1.1, 0.3), (1.1, 0.6), (0.7, 0.8), (0.55, 2.6), (0.75, 2.9), (2.4, 3.3),
                      (2.5, 3.6), (2.2, 3.7), (0.5, 3.6), (0.35, 4.4), (0.55, 4.6), (1.4, 4.9), (1.45, 5.15),
                      (1.2, 5.2), (0.3, 5.15), (0.25, 5.7), (0, 5.7)], steps=24, sharp=40)
    m.cyl("Water", 2.15, 0.08, (0, 0, 3.55), bevel=0.0, verts=24)
    m.cyl("Water", 1.18, 0.08, (0, 0, 5.1), bevel=0.0, verts=20)
    m.ball("Accent", 0.75, (0, 0, 6.05), 14, 8)
    # jato no topo e cortinas d'água das bacias
    m.cyl("Water", 0.12, 1.2, (0, 0, 6.9), r2=0.3, bevel=0.0, verts=10)
    for i in range(8):
        a = i / 8 * math.tau
        x, y = math.cos(a), math.sin(a)
        m.pipe("Water", [(x * 2.45, y * 2.45, 3.6), (x * 2.8, y * 2.8, 3.1), (x * 3.0, y * 3.0, 1.05)], 0.16, verts=6, res=3)
        m.pipe("Water", [(x * 1.4, y * 1.4, 5.15), (x * 1.75, y * 1.75, 4.6), (x * 1.9, y * 1.9, 3.6)], 0.13, verts=6, res=3)
    # bicos na borda
    for i in range(4):
        a = i / 4 * math.tau + math.pi / 4
        m.box("Metal", (0.4, 0.4, 0.4), (math.cos(a) * (R - 0.35), math.sin(a) * (R - 0.35), 1.75), 0.12, segs=1)


def graffiti_wall(m):
    # muro de concreto com pilares e chapéu; pichação genérica (estrela, coração, gota, raio, setas)
    L, H = 18.0, 6.0
    m.box("Wall", (L, 1.0, H), (0, 0, H / 2), 0.08, segs=1)
    for x in (-L / 2, -L / 6, L / 6, L / 2):
        m.box("Trim", (1.2, 1.4, H + 0.3), (x, 0, (H + 0.3) / 2), 0.1, segs=2)
        m.box("Trim", (1.5, 1.7, 0.3), (x, 0, H + 0.45), 0.08, segs=1)
    m.box("Trim", (L + 0.4, 1.3, 0.3), (0, 0, H + 0.08), 0.08, segs=1)
    m.box("Trim", (L, 1.2, 0.5), (0, 0, 0.25), 0.06, segs=1)
    yf = -0.53  # rente à face da frente

    def flat(role, pts, cx, cz, s=1.0, rot=0.0, t=0.04):
        ca, sa = math.cos(rot), math.sin(rot)
        P = [(cx + (x * ca - z * sa) * s, cz + (x * sa + z * ca) * s) for x, z in pts]
        return m.prism(role, P, yf - t, yf, bevel=0.0, axis="Y")

    def circle(n, r=1.0, cx=0, cz=0):
        return [(cx + math.cos(a) * r, cz + math.sin(a) * r) for a in [i / n * math.tau for i in range(n)]]
    star = [(math.cos(a) * (1 if i % 2 == 0 else 0.45), math.sin(a) * (1 if i % 2 == 0 else 0.45))
            for i, a in enumerate([math.pi / 2 + i * math.pi / 5 for i in range(10)])]
    heart = [(16 * math.sin(t) ** 3 / 17, (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17)
             for t in [i / 24 * math.tau for i in range(24)]]
    bolt = [(-0.3, 1), (0.5, 1), (0.1, 0.2), (0.6, 0.2), (-0.4, -1.1), (-0.05, -0.15), (-0.55, -0.15)]
    arrow = [(-1.4, -0.25), (0.4, -0.25), (0.4, -0.7), (1.4, 0), (0.4, 0.7), (0.4, 0.25), (-1.4, 0.25)]
    # manchas grandes de fundo
    blob = [(math.cos(a) * (1 + 0.18 * math.sin(3 * a) + 0.1 * math.cos(5 * a)), math.sin(a) * 0.62 * (1 + 0.15 * math.cos(4 * a)))
            for a in [i / 20 * math.tau for i in range(20)]]
    flat("GraffitiA", blob, -4.6, 3.1, 2.6, 0.05, 0.03)
    flat("GraffitiB", blob, 4.4, 2.9, 2.4, -0.1, 0.03)
    flat("GraffitiC", star, -5.2, 3.2, 1.25, 0.15, 0.06)
    flat("GraffitiB", heart, -2.6, 2.4, 0.9, -0.2, 0.06)
    flat("GraffitiC", bolt, 0.0, 3.3, 1.5, 0.12, 0.06)
    flat("GraffitiA", arrow, 4.2, 3.0, 1.3, 0.25, 0.06)
    flat("GraffitiC", circle(14, 0.55), 6.6, 4.4, 1.0, 0, 0.06)
    flat("GraffitiA", star, 1.8, 4.6, 0.7, -0.3, 0.06)
    # escorridos (gotas pingando)
    for x, h, role in ((-5.6, 1.4, "GraffitiA"), (-4.0, 1.0, "GraffitiA"), (3.6, 1.2, "GraffitiB"), (5.2, 0.8, "GraffitiB"),
                       (0.3, 0.9, "GraffitiC")):
        top = 2.4 if role != "GraffitiC" else 2.2
        flat(role, [(-0.1, 0), (0.1, 0), (0.1, -h), (-0.1, -h)], x, top, 1.0, 0, 0.035)
        flat(role, circle(8, 0.17), x, top - h, 1.0, 0, 0.035)
    # rabisco em espiral
    sp = []
    for i in range(30):
        t = i / 29 * 3.2 * math.pi
        r = 0.15 + 0.12 * t
        sp.append((7.0 + math.cos(t) * r, yf - 0.03, 2.0 + math.sin(t) * r * 0.8))
    m.pipe("GraffitiC", sp, 0.09, verts=4, res=2)


# ---------------------------------------------------------------- fachadas

def _window(m, x, y, z, w, h, shutters=False):
    m.box("Window", (w, 0.2, h), (x, y, z), 0.05, segs=1)
    m.box("Frame", (w + 0.4, 0.3, 0.22), (x, y - 0.05, z + h / 2 + 0.11), 0.06, segs=1)
    m.box("Frame", (w + 0.5, 0.45, 0.22), (x, y - 0.1, z - h / 2 - 0.11), 0.06, segs=1)
    for s in (-1, 1):
        m.box("Frame", (0.16, 0.26, h), (x + s * (w / 2 + 0.08), y - 0.03, z), 0.0, segs=1)
    m.box("Frame", (0.1, 0.24, h), (x, y - 0.02, z), 0.0, segs=1)
    m.box("Frame", (w, 0.24, 0.1), (x, y - 0.02, z + 0.1), 0.0, segs=1)
    if shutters:
        for s in (-1, 1):
            m.box("Accent", (w * 0.42, 0.14, h + 0.1), (x + s * (w * 0.5 + 0.4), y - 0.06, z), 0.05, segs=1)


def house_facade(m):
    # sobrado: térreo com varanda e porta, andar de cima com janelas de veneziana, telhado de duas águas
    W, D, H1, H2 = 14.0, 8.0, 5.5, 4.8
    m.box("Wall", (W, D, H1 + H2), (0, 0, (H1 + H2) / 2), 0.15, segs=2)
    m.box("Trim", (W + 0.2, D + 0.2, 0.6), (0, 0, 0.3), 0.08, segs=1)
    m.box("Trim", (W + 0.3, D + 0.3, 0.3), (0, 0, H1), 0.08, segs=1)
    y = -D / 2
    # telhado
    rp = [(-W / 2 - 0.8, H1 + H2 - 0.1), (W / 2 + 0.8, H1 + H2 - 0.1), (0, H1 + H2 + 4.0)]
    m.prism("Roof", [(x, z) for x, z in rp], -D / 2 - 0.8, D / 2 + 0.8, bevel=0.15, axis="Y")
    m.prism("Wall", [(-W / 2 + 0.1, H1 + H2 - 0.2), (W / 2 - 0.1, H1 + H2 - 0.2), (0, H1 + H2 + 3.4)], -D / 2 + 0.05, D / 2 - 0.05, bevel=0.05, axis="Y")
    m.box("Window", (1.3, 0.2, 1.3), (0, y - 0.6, H1 + H2 + 1.2), 0.3, segs=2)  # olho de boi
    m.cyl("Frame", 0.8, 0.2, (0, y - 0.62, H1 + H2 + 1.2), rot=(math.radians(90), 0, 0), bevel=0.05, verts=16)
    m.box("Roof", (1.0, 1.0, 2.5), (3.6, 1.2, H1 + H2 + 2.6), 0.1, segs=1)  # chaminé
    m.box("Trim", (1.3, 1.3, 0.3), (3.6, 1.2, H1 + H2 + 3.9), 0.06, segs=1)
    # porta e varanda
    m.box("Door", (2.0, 0.25, 3.6), (-3.2, y - 0.05, 2.4), 0.08, segs=1)
    for k in (1.55, 3.0):
        m.box("Door", (1.5, 0.12, 1.0), (-3.2, y - 0.18, k), 0.04, segs=1)
    m.ball("Metal", 0.22, (-2.55, y - 0.25, 2.3), 8, 6)
    m.box("Frame", (2.6, 0.35, 0.3), (-3.2, y - 0.1, 4.35), 0.06, segs=1)
    m.box("Trim", (5.4, 2.2, 0.4), (-3.2, y - 1.1, 0.2), 0.08, segs=1)  # piso da varanda
    m.box("Roof", (5.8, 2.6, 0.3), (-3.2, y - 1.2, H1 - 0.2), 0.08, rot=(math.radians(8), 0, 0), segs=1)
    for s in (-1, 1):
        m.cyl("Frame", 0.18, H1 - 0.6, (-3.2 + s * 2.5, y - 2.1, (H1 - 0.6) / 2 + 0.3), bevel=0.05, verts=10)
    # janelas
    _window(m, 3.0, y, 2.6, 3.4, 2.2)
    for x in (-3.2, 0.6, 4.2):
        _window(m, x, y, H1 + 2.3, 1.7, 2.0, shutters=True)
    # floreira
    m.box("Accent", (3.6, 0.8, 0.6), (3.0, y - 0.45, 1.0), 0.1, segs=1)
    for k in range(5):
        m.ball("Plant", 0.6, (1.6 + k * 0.7, y - 0.45, 1.45), 8, 6)


def shop_facade(m):
    # loja de esquina: vitrine grande, porta de vidro, toldo listrado, placa grande, andar de cima
    W, D, H = 14.0, 8.0, 11.0
    m.box("Wall", (W, D, H), (0, 0, H / 2), 0.15, segs=2)
    m.box("Trim", (W + 0.4, D + 0.4, 0.6), (0, 0, H + 0.1), 0.1, segs=1)  # platibanda
    y = -D / 2
    m.box("Trim", (W + 0.2, 0.5, 5.2), (0, y - 0.05, 2.6), 0.08, segs=1)  # moldura do térreo
    m.box("Window", (7.2, 0.3, 3.6), (-2.6, y - 0.25, 2.4), 0.06, segs=1)  # vitrine
    m.box("Frame", (7.6, 0.6, 0.3), (-2.6, y - 0.3, 0.45), 0.06, segs=1)
    for x in (-6.2, -2.6, 1.0):
        m.box("Frame", (0.25, 0.45, 3.6), (x, y - 0.3, 2.4), 0.04, segs=1)
    m.box("Window", (2.4, 0.3, 3.8), (3.6, y - 0.25, 2.1), 0.06, segs=1)  # porta de vidro
    m.box("Frame", (2.8, 0.45, 0.3), (3.6, y - 0.3, 4.1), 0.05, segs=1)
    for s in (-1, 1):
        m.box("Frame", (0.25, 0.45, 3.9), (3.6 + s * 1.3, y - 0.3, 2.15), 0.04, segs=1)
    m.box("Metal", (0.1, 0.15, 1.4), (3.0, y - 0.48, 2.2), 0.04, segs=1)
    m.box("Accent", (1.8, 0.4, 0.6), (5.9, y - 0.4, 0.35), 0.1, segs=1)  # vaso
    for k in range(3):
        m.ball("Plant", 0.65, (5.3 + k * 0.6, y - 0.4, 0.9), 8, 6)
    # toldo listrado (gomos inclinados alternando cor)
    n = 10
    for i in range(n):
        x = -W / 2 + 0.6 + (W - 1.2) * (i + 0.5) / n
        role = "AwningA" if i % 2 == 0 else "AwningB"
        m.box(role, ((W - 1.2) / n + 0.01, 2.5, 0.16), (x, y - 1.25, 4.95), 0.04, rot=(math.radians(-20), 0, 0), segs=1)
        m.box(role, ((W - 1.2) / n + 0.01, 0.12, 0.7), (x, y - 2.42, 4.2), 0.03, segs=1)  # barrado do toldo
    # placa grande
    m.box("Sign", (10.0, 0.4, 1.8), (0, y - 0.3, 6.6), 0.15, segs=2)
    m.box("Frame", (10.5, 0.3, 2.3), (0, y - 0.1, 6.6), 0.12, segs=2)
    # andar de cima
    for x in (-4.5, 0, 4.5):
        _window(m, x, y, 9.0, 2.2, 2.2)
    m.box("Trim", (W + 0.2, 0.4, 0.3), (0, y - 0.1, 7.9), 0.06, segs=1)


def apartment(m):
    # predinho do centro: 4 andares, faixas de janela, sacadas e caixa d'água no teto
    W, D, H = 12.0, 10.0, 18.0
    m.box("Wall", (W, D, H), (0, 0, H / 2), 0.2, segs=2)
    m.box("Trim", (W + 0.4, D + 0.4, 0.5), (0, 0, H + 0.15), 0.1, segs=1)
    m.box("Trim", (W + 0.2, D + 0.2, 3.6), (0, 0, 1.8), 0.1, segs=1)
    y = -D / 2
    m.box("Window", (3.0, 0.3, 2.8), (0, y - 0.15, 1.6), 0.06, segs=1)  # entrada
    m.box("Roof", (4.4, 1.8, 0.3), (0, y - 0.9, 3.25), 0.08, segs=1)
    m.box("Sign", (3.6, 0.2, 0.7), (0, y - 1.8, 3.25), 0.06, segs=1)
    for fl in range(4):
        z = 5.2 + fl * 3.2
        for x in (-3.4, 3.4):
            _window(m, x, y, z, 2.6, 2.0)
        m.box("Accent", (2.2, 1.4, 0.2), (0, y - 0.7, z - 1.2), 0.06, segs=1)  # sacada
        m.box("Window", (1.6, 0.2, 2.3), (0, y - 0.05, z - 0.05), 0.05, segs=1)
        for k in range(5):
            m.bar("Metal", (-1.0 + k * 0.5, y - 1.35, z - 1.1), (-1.0 + k * 0.5, y - 1.35, z - 0.2), 0.04, verts=6)
        m.box("Metal", (2.2, 0.1, 0.1), (0, y - 1.35, z - 0.15), 0.03, segs=1)
    m.box("Roof", (3.0, 3.0, 1.8), (2.8, 2.0, H + 1.2), 0.15, segs=2)


BUILDERS = [
    ("Car", car, {"label": "Car (carro)"}),
    ("Bus", bus, {"label": "Bus (ônibus)"}),
    ("Plane_Small", plane, {"label": "Plane_Small (avião pequeno)", "yaw": -40, "view": (0, -1, 0.6)}),
    ("Wall_Graffiti", graffiti_wall, {"label": "Wall_Graffiti (muro pichado)", "yaw": -15}),
    ("Bench", bench, {"label": "Bench (banco de praça)"}),
    ("Statue", statue, {"label": "Statue (estátua genérica)"}),
    ("Fountain", fountain, {"label": "Fountain (fonte)"}),
    ("Facade_House", house_facade, {"label": "Facade_House (sobrado)"}),
    ("Facade_Shop", shop_facade, {"label": "Facade_Shop (loja)"}),
    ("Facade_Apartment", apartment, {"label": "Facade_Apartment (predinho)"}),
]

COLORS = {
    "*": {"Glass": (150, 210, 245), "Trim": (55, 60, 72), "Tire": (40, 42, 50), "Rim": (215, 220, 230), "Lamp": (255, 248, 210),
          "TailLight": (240, 60, 60), "Metal": (120, 125, 140), "Stone": (205, 200, 190), "Water": (110, 200, 255),
          "Window": (150, 210, 245), "Frame": (250, 250, 248), "Door": (165, 95, 60), "Plant": (90, 180, 80),
          "Accent": (255, 205, 60), "Wood": (190, 125, 75), "Sign": (255, 255, 255)},
    "Car": {"Body": (240, 70, 80), "Accent": (245, 245, 245)},
    "Bus": {"Body": (255, 200, 50), "Stripe": (40, 140, 230), "Frame": (60, 66, 80), "Lamp": (255, 240, 170)},
    "Plane_Small": {"Body": (250, 250, 252), "Wing": (250, 250, 252), "Stripe": (230, 70, 70), "Accent": (230, 70, 70),
                    "Trim": (60, 64, 78), "Metal": (170, 176, 190), "Lamp": (120, 255, 140)},
    "Wall_Graffiti": {"Wall": (225, 220, 210), "Trim": (180, 172, 160), "GraffitiA": (255, 80, 160),
                      "GraffitiB": (60, 200, 255), "GraffitiC": (130, 230, 70)},
    "Bench": {"Metal": (50, 70, 60)},
    "Statue": {"Statue": (190, 130, 80), "Accent": (255, 205, 60), "Pigeon": (150, 155, 175), "Metal": (200, 160, 70)},
    "Fountain": {"Accent": (215, 210, 200)},
    "Facade_House": {"Wall": (255, 225, 180), "Roof": (210, 90, 70), "Trim": (225, 200, 160), "Accent": (190, 120, 80),
                     "Door": (70, 130, 200)},
    "Facade_Shop": {"Wall": (130, 200, 190), "Trim": (245, 245, 240), "Frame": (50, 56, 70), "AwningA": (255, 255, 255),
                    "AwningB": (240, 80, 90), "Sign": (255, 220, 80), "Accent": (190, 120, 80)},
    "Facade_Apartment": {"Wall": (240, 175, 140), "Trim": (225, 215, 200), "Roof": (90, 160, 220), "Accent": (225, 215, 200),
                         "Metal": (70, 76, 90), "Sign": (90, 160, 220)},
}

if __name__ == "__main__":
    main("objects", "Objetos pra lavar (versão limpa; a sujeira entra por cima no jogo)", BUILDERS, COLORS, cols=4)
