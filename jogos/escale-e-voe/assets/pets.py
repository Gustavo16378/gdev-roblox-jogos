# Pets voadores do Escale e Voe (originais, fofos, pegada de simulador do Roblox): corpo redondinho,
# olhão com brilho, bochecha rosada e o detalhe que conta a piada do bicho. Origem no chão, frente = -Y.
# Cada papel (Body, Belly, Wing, Dark, White, Pink...) sai como malha separada pro jogo pintar.
# Limite: < 3000 triângulos por pet.
#   python3 pets.py render <pasta>   -> EEV_pets.png
#   python3 pets.py export <arquivo.fbx>
import sys, os, math
import bpy  # noqa: F401
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, main  # noqa: E402
from wings import blade, rot2, ellipse  # noqa: E402
from towers import star_pts, arc  # noqa: E402


def face(m, y, z, gap=0.42, eye=(0.34, 0.16, 0.46), blush=True, blush_dx=0.72):
    """Olhos ovais pretos com brilho + bochechas. y = frente do rosto (negativo)."""
    for s in (-1, 1):
        m.ball("Dark", eye, (s * gap, y, z), 10, 8)
        m.ball("White", (eye[0] * 0.36, 0.06, eye[0] * 0.36), (s * gap + 0.07, y - eye[1] * 0.42, z + eye[2] * 0.2), 6, 4)
        if blush:
            m.ball("Pink", (0.26, 0.06, 0.15), (s * blush_dx, y + 0.06, z - 0.32), 8, 4)


def little_wing(m, s, role, origin, length=1.0, width=0.6, ang=35, sweep=25, thick=0.12):
    """Asinha de pena: lâmina arredondada presa no flanco, aberta pra trás e pra cima."""
    sw = math.radians(sweep)
    ox, oy, oz = origin

    def xf(p):
        u, y, v = p.x, p.y, p.z
        return Vector((ox + s * u * math.cos(sw), oy + u * math.sin(sw) + y, oz + v))
    pts = rot2(blade(length, width, 6, base_w=width * 0.6), math.radians(ang))
    m.plate(role, pts, thick, xf, bevel=0.04)


def feet(m, role, xs=(-0.38, 0.38), y=-0.1, size=(0.34, 0.45, 0.18)):
    for x in xs:
        m.ball(role, size, (x, y, size[2] / 2), 8, 5)


# ---------------------------------------------------------------- 1. pássaro gordinho

def chubby_bird(m):
    m.ball("Body", (2.2, 2.0, 2.0), (0, 0, 1.15), 18, 12)
    m.ball("Belly", (1.4, 0.6, 1.3), (0, -0.72, 0.95), 14, 8)
    face(m, -0.88, 1.5, gap=0.42)
    m.cyl("Beak", 0.22, 0.42, (0, -1.12, 1.22), r2=0.02, rot=(math.pi / 2, 0, 0), verts=8, bevel=0)
    for s in (-1, 1):
        little_wing(m, s, "Wing", (s * 0.95, 0.1, 1.15), 0.9, 0.62, ang=-20, sweep=40)
    for k, a in enumerate((-20, 0, 20)):
        m.ball("Accent", (0.18, 0.18, 0.55), (math.sin(math.radians(a)) * 0.3, 0.05, 2.25), 6, 5, rot=(0, math.radians(a), 0))
    m.plate("Accent", [(0, 0), (-0.35, 0.5), (0.35, 0.5)], 0.12, lambda p: Vector((p.x, 1.0 + p.z * 0.6, 0.9 + p.z * 0.6)))
    feet(m, "Beak")


# ---------------------------------------------------------------- 2. dragãozinho

def baby_dragon(m):
    m.box("Body", (1.8, 1.7, 1.7), (0, 0, 1.15), 0.55, segs=3)
    m.ball("Belly", (1.2, 0.4, 1.2), (0, -0.78, 1.0), 12, 8)
    face(m, -0.88, 1.45, gap=0.4)
    for s in (-1, 1):
        m.ball("Dark", (0.08, 0.05, 0.08), (s * 0.16, -0.88, 1.08), 6, 4)
        m.cyl("Horn", 0.17, 0.55, (s * 0.45, 0.1, 2.2), r2=0.03, verts=8, bevel=0, rot=(0.2, s * -0.3, 0))
    # asas de membrana (2 pontas)
    for s in (-1, 1):
        pts = [(0, 0.2), (0.6, 0.9), (1.4, 1.1), (1.15, 0.55), (1.3, 0.15), (0.9, 0.05), (0.85, -0.3), (0.2, -0.25)]

        def xf(p, s=s):
            return Vector((s * (0.7 + p.x * 0.85), 0.45 + p.x * 0.45 + p.y, 1.3 + p.z))
        m.plate("Wing", pts, 0.1, xf)
    for k in range(3):
        m.cyl("Accent", 0.16, 0.3, (0, 0.3 - k * 0.38, 2.02 - k * 0.0), r2=0.02, verts=4, bevel=0)
    m.tube("Body", [(0, 0.8, 0.5), (0, 1.3, 0.4), (0.3, 1.7, 0.55), (0.45, 1.9, 0.85)], 0.28, verts=8, r_end=0.08)
    m.cyl("Accent", 0.22, 0.35, (0.5, 1.95, 1.05), r2=0.0, verts=4, bevel=0)
    for x in (-0.5, 0.5):
        m.box("Body", (0.45, 0.5, 0.45), (x, -0.25, 0.22), 0.15, segs=2)
    m.ball("White", (0.25, 0.1, 0.12), (0.2, -0.86, 0.82), 6, 4)  # dentinho


# ---------------------------------------------------------------- 3. abelha de capacete

def helmet_bee(m):
    m.ball("Body", (2.0, 2.2, 1.85), (0, 0.05, 1.2), 18, 12)
    for z in (0.75, 1.5):  # listras
        m.cyl("Dark", 1.01, 0.28, (0, 0.18, z), verts=18, bevel=0.06, rot=(0.0, 0, 0))
    face(m, -0.98, 1.2, gap=0.4, eye=(0.3, 0.14, 0.4))
    # capacete de aviador/ciclista com viseira
    m.ball("Helmet", (2.1, 2.1, 1.5), (0, 0.05, 1.85), 16, 9)
    m.box("Helmet", (0.4, 2.0, 0.22), (0, 0.05, 2.6), 0.1, segs=2)
    m.plate("Visor", [(-0.9, 0), (0.9, 0), (0.75, 0.35), (-0.75, 0.35)], 0.08, lambda p: Vector((p.x, -1.02 - p.z * 0.2, 1.72 + p.z)))
    for s in (-1, 1):
        m.tube("Dark", [(s * 0.35, -0.3, 2.45), (s * 0.55, -0.5, 2.95), (s * 0.75, -0.55, 3.15)], 0.05, verts=5)
        m.ball("Accent", (0.22, 0.22, 0.22), (s * 0.77, -0.56, 3.2), 8, 5)
        for k, (L, a) in enumerate(((1.25, 30), (0.9, -5))):
            little_wing(m, s, "Wing", (s * 0.55, 0.65, 1.75 - k * 0.15), L, 0.75, ang=a, sweep=55, thick=0.06)
    m.cyl("Dark", 0.18, 0.45, (0, 1.2, 1.0), r2=0.0, verts=8, bevel=0, rot=(-math.pi / 2, 0, 0))
    feet(m, "Dark", y=-0.2, size=(0.28, 0.36, 0.16))


# ---------------------------------------------------------------- 4. pinguim com hélice

def prop_penguin(m):
    m.ball("Body", (1.9, 1.7, 2.3), (0, 0, 1.25), 18, 12)
    m.ball("Belly", (1.35, 0.6, 1.75), (0, -0.6, 1.1), 14, 9)
    face(m, -0.86, 1.62, gap=0.34, eye=(0.28, 0.14, 0.38), blush_dx=0.6)
    m.cyl("Beak", 0.2, 0.4, (0, -1.05, 1.35), r2=0.03, rot=(math.pi / 2, 0, 0), verts=8, bevel=0)
    for s in (-1, 1):
        m.ball("Body", (0.32, 0.6, 1.15), (s * 0.95, 0.0, 1.15), 10, 6, rot=(0, s * 0.35, 0))
    feet(m, "Beak", y=-0.35, size=(0.42, 0.6, 0.18))
    # bonézinho de hélice
    m.ball("Cap", (1.2, 1.2, 0.7), (0, 0.05, 2.4), 14, 7)
    m.box("Accent", (0.6, 0.7, 0.1), (0, -0.55, 2.4), 0.05, segs=1)  # aba
    m.cyl("Metal", 0.07, 0.4, (0, 0.05, 2.85), verts=8, bevel=0)
    m.cyl("Metal", 0.12, 0.12, (0, 0.05, 3.06), verts=10, bevel=0.03)
    for a in (0, math.pi):
        pts = ellipse(0.55, 0, 0.55, 0.16, 10)
        m.plate("Prop", pts, 0.05, lambda p, a=a: Vector((math.cos(a) * p.x - math.sin(a) * p.z, math.sin(a) * p.x + math.cos(a) * p.z + 0.05, 3.08 + p.y)))
    m.box("Scarf", (1.6, 1.3, 0.3), (0, -0.05, 1.95), 0.14, segs=2)
    m.box("Scarf", (0.35, 0.1, 0.7), (0.4, -0.72, 1.6), 0.05, segs=1, rot=(0, 0.25, 0))


# ---------------------------------------------------------------- 5. coruja aviadora

def pilot_owl(m):
    m.box("Body", (1.9, 1.7, 2.0), (0, 0, 1.2), 0.75, segs=3)
    m.ball("Belly", (1.3, 0.5, 1.2), (0, -0.7, 0.95), 12, 8)
    for z in (0.75, 1.05):
        for x in (-0.25, 0.25):
            m.cyl("Accent", 0.18, 0.08, (x + (0.12 if z > 1 else 0), -0.92, z), rot=(math.pi / 2, 0, 0), verts=8, bevel=0, r2=0.0)
    # olhos grandes dentro de óculos de aviador
    for s in (-1, 1):
        m.torus("Metal", 0.42, 0.09, (s * 0.42, -0.85, 1.6), rot=(math.pi / 2, 0, 0), maj=16, mn=5)
        m.ball("White", (0.72, 0.18, 0.72), (s * 0.42, -0.83, 1.6), 12, 6)
        m.ball("Dark", (0.42, 0.14, 0.46), (s * 0.42, -0.9, 1.6), 10, 6)
        m.ball("White", (0.14, 0.05, 0.14), (s * 0.42 + 0.09, -0.98, 1.7), 6, 4)
        m.cyl("Ear", 0.25, 0.5, (s * 0.65, 0.0, 2.25), r2=0.02, verts=4, bevel=0, rot=(0, s * -0.45, 0))
        m.ball("Pink", (0.24, 0.05, 0.14), (s * 0.78, -0.86, 1.15), 8, 4)
        little_wing(m, s, "Wing", (s * 0.92, 0.1, 1.45), 0.95, 0.7, ang=-55, sweep=35)
    m.beam("Metal", (-0.85, -0.8, 1.62), (0.85, -0.8, 1.62), 1.75, 0.08, bevel=0)
    m.cyl("Beak", 0.15, 0.3, (0, -0.98, 1.28), r2=0.0, rot=(math.pi / 2 + 0.4, 0, 0), verts=6, bevel=0)
    # cachecol voando
    m.box("Scarf", (1.95, 1.75, 0.32), (0, 0, 1.0), 0.14, segs=2)
    m.tube("Scarf", [(0.6, 0.8, 1.0), (0.9, 1.3, 1.15), (1.3, 1.6, 1.0)], 0.18, verts=6, r_end=0.1)
    feet(m, "Beak", y=-0.3)


# ---------------------------------------------------------------- 6. nuvenzinha

def cloud_puff(m):
    for (x, y, z, s) in ((0, 0, 1.2, 1.9), (-0.85, 0.05, 0.95, 1.3), (0.85, 0.05, 0.95, 1.3), (-0.4, 0.2, 1.75, 1.2),
                         (0.45, 0.2, 1.8, 1.2), (0, 0.45, 1.0, 1.4)):
        m.ball("Body", (s, s * 0.95, s * 0.85), (x, y, z), 14, 9)
    face(m, -0.85, 1.25, gap=0.35, eye=(0.26, 0.12, 0.32), blush_dx=0.62)
    m.tube("Dark", arc(0, 1.05, 0.15, 0.1, math.pi, 2 * math.pi, 5, -0.9), 0.04, verts=4)
    for s in (-1, 1):
        little_wing(m, s, "Wing", (s * 1.25, 0.2, 1.3), 0.9, 0.6, ang=30, sweep=30)
    # arco-íris pequeno pendurado embaixo (rabinho)
    for k, role in enumerate(("Red", "Yellow", "Blue")):
        m.tube(role, arc(0, 0.75, 0.55 - k * 0.14, 0.45 - k * 0.12, math.pi, 2 * math.pi, 8, 0.9), 0.07, verts=5)
    m.prism("Glow", star_pts(0.28, 0.12), -0.05, 0.05, bevel=0).location = (0.9, -0.3, 2.3)


# ---------------------------------------------------------------- 7. torrada alada

def toast_wing(m):
    # pão de forma: contorno com "cogumelo" em cima
    pts = []
    for k in range(9):
        a = math.pi * k / 8
        pts.append((1.05 * math.cos(a), 1.55 + 0.55 * math.sin(a)))
    pts += [(-0.85, 1.5), (-0.85, 0.0), (0.85, 0.0), (0.85, 1.5)]
    pts = [pts[8]] + pts[9:] + pts[:8]
    crust = m.plate("Crust", [(x, z) for x, z in reversed(pts)], 0.55, lambda p: Vector((p.x, p.y, p.z + 0.35)), bevel=0.15, segs=2)  # noqa
    inner = [(x * 0.84, 0.18 + (z - 0.0) * 0.86) for x, z in reversed(pts)]
    m.plate("Body", inner, 0.62, lambda p: Vector((p.x, p.y, p.z + 0.35)), bevel=0.1, segs=1)
    # manteiga derretendo
    m.box("Butter", (0.6, 0.66, 0.5), (0.25, -0.05, 2.05), 0.12, segs=2, rot=(0, 0, 0.3))
    face(m, -0.33, 1.15, gap=0.32, eye=(0.24, 0.1, 0.3), blush_dx=0.55)
    m.tube("Dark", arc(0, 0.92, 0.14, 0.1, math.pi, 2 * math.pi, 5, -0.33), 0.04, verts=4)
    for s in (-1, 1):
        little_wing(m, s, "Wing", (s * 0.85, 0.1, 1.5), 1.1, 0.7, ang=25, sweep=20)
    feet(m, "Dark", y=0.0, size=(0.22, 0.3, 0.35))


# ---------------------------------------------------------------- LIMITADO: Rena-Cometa (Natal)

def comet_reindeer(m):
    m.box("Body", (1.7, 2.1, 1.5), (0, 0.15, 1.1), 0.55, segs=3)
    m.box("Body", (1.5, 1.4, 1.3), (0, -0.85, 2.0), 0.5, segs=3)  # cabeça
    m.ball("Belly", (1.1, 0.4, 0.75), (0, -1.5, 1.8), 10, 6)
    face(m, -1.55, 2.25, gap=0.36, eye=(0.26, 0.12, 0.34), blush_dx=0.55)
    m.ball("Glow", (0.42, 0.36, 0.4), (0, -1.75, 1.85), 10, 7)  # nariz que brilha
    for s in (-1, 1):
        m.cyl("Body", 0.18, 0.4, (s * 0.8, -0.75, 2.45), r2=0.05, verts=6, bevel=0, rot=(0, s * 1.1, 0))
        # galhada
        base = Vector((s * 0.45, -0.7, 2.6))
        m.tube("Antler", [base, base + Vector((s * 0.25, 0.1, 0.5)), base + Vector((s * 0.55, 0.25, 0.95)), base + Vector((s * 0.65, 0.4, 1.3))], 0.1, verts=6, r_end=0.06)
        m.tube("Antler", [base + Vector((s * 0.33, 0.15, 0.65)), base + Vector((s * 0.05, 0.1, 1.05))], 0.07, verts=5, r_end=0.04)
        for y in (-0.35, 0.6):
            m.box("Body", (0.38, 0.4, 0.5), (s * 0.5, y, 0.25), 0.12, segs=1)
            m.box("Dark", (0.4, 0.42, 0.14), (s * 0.5, y, 0.07), 0.05, segs=1)
    # cachecol de Natal
    m.box("Scarf", (1.65, 1.5, 0.3), (0, -0.75, 1.4), 0.13, segs=2)
    m.box("Scarf", (0.35, 0.12, 0.65), (-0.45, -1.5, 1.1), 0.05, segs=1)
    # cauda de cometa: rastro de estrelas
    for k, (y, z, s_) in enumerate(((1.4, 1.5, 0.5), (2.1, 1.9, 0.4), (2.7, 2.3, 0.32), (3.2, 2.65, 0.24))):
        o = m.prism("Comet", star_pts(s_, s_ * 0.45), -0.1, 0.1, bevel=0)
        o.rotation_euler = (math.pi / 2, 0, 0.0)
        o.location = (0, y, z)
    m.tube("Comet", [(0, 1.0, 1.25), (0, 1.8, 1.65), (0, 2.6, 2.1), (0, 3.3, 2.6)], 0.32, verts=8, r_end=0.04)
    for s in (-1, 1):
        little_wing(m, s, "Wing", (s * 0.75, 0.3, 1.5), 1.15, 0.7, ang=30, sweep=35)


BUILDERS = [
    ("PetChubbyBird", chubby_bird),
    ("PetBabyDragon", baby_dragon),
    ("PetHelmetBee", helmet_bee),
    ("PetPropPenguin", prop_penguin),
    ("PetPilotOwl", pilot_owl),
    ("PetCloudPuff", cloud_puff),
    ("PetToastWing", toast_wing),
    ("PetCometReindeer", comet_reindeer),
]
LIMITS = {g: 3000 for g, _ in BUILDERS}

DARK, WHITE, PINK = (40, 36, 48), (255, 255, 255), (255, 150, 170)
COLORS = {
    "*": {"Dark": DARK, "White": WHITE, "Pink": PINK, "Beak": (255, 170, 50), "Metal": (190, 196, 210)},
    "PetChubbyBird": {"Body": (110, 190, 255), "Belly": (255, 245, 220), "Wing": (70, 150, 235), "Accent": (255, 120, 150)},
    "PetBabyDragon": {"Body": (110, 210, 120), "Belly": (255, 230, 160), "Wing": (255, 140, 90), "Horn": (255, 240, 200), "Accent": (255, 140, 90)},
    "PetHelmetBee": {"Body": (255, 210, 60), "Helmet": (240, 70, 70), "Visor": (120, 210, 255), "Wing": (220, 240, 255), "Accent": (255, 210, 60)},
    "PetPropPenguin": {"Body": (60, 70, 100), "Belly": (250, 250, 255), "Cap": (255, 200, 60), "Accent": (80, 150, 255),
                       "Prop": (255, 90, 90), "Scarf": (80, 150, 255)},
    "PetPilotOwl": {"Body": (180, 130, 90), "Belly": (240, 215, 180), "Accent": (150, 100, 70), "Ear": (150, 100, 70),
                    "Wing": (150, 100, 70), "Metal": (120, 90, 60), "Scarf": (255, 255, 255)},
    "PetCloudPuff": {"Body": (250, 252, 255), "Wing": (200, 225, 255), "Red": (255, 110, 130), "Yellow": (255, 225, 90),
                     "Blue": (120, 190, 255), "Glow": (255, 230, 120)},
    "PetToastWing": {"Body": (255, 225, 160), "Crust": (205, 140, 70), "Butter": (255, 240, 130), "Wing": (255, 255, 255)},
    "PetCometReindeer": {"Body": (170, 110, 70), "Belly": (240, 215, 180), "Glow": (255, 60, 60), "Antler": (240, 210, 160),
                         "Scarf": (220, 40, 60), "Comet": (140, 220, 255), "Wing": (200, 235, 255)},
}
CAPTIONS = {
    "PetChubbyBird": "Pássaro Gordinho", "PetBabyDragon": "Dragãozinho", "PetHelmetBee": "Abelha Capacete",
    "PetPropPenguin": "Pinguim Hélice", "PetPilotOwl": "Coruja Aviadora", "PetCloudPuff": "Nuvenzinha",
    "PetToastWing": "Torrada Alada", "PetCometReindeer": "Rena-Cometa\n(limitado)",
}

if __name__ == "__main__":
    main(BUILDERS, COLORS, "pets", "Pets voadores (7 + 1 limitado de Natal)", limits=LIMITS,
         res=(1600, 480), yaw=-22, view=(0.0, -1.0, 0.3), gap=0.4, captions=CAPTIONS, emit_strength=1.5)
