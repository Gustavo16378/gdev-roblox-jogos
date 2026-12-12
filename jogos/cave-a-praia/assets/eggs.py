# Ovos de cada mundo (1 por mundo): casca lisa + o detalhe que conta o tema.
# Origem no chão no centro, ~2.8 studs de altura, frente = -Y. Papéis: Shell, Detail, Accent, Glow.
#   python3 eggs.py render <pasta>   ->  CAP_eggs.png
#   python3 eggs.py export <arquivo.fbx>
import math, sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, render_sheet, export_fbx, egg_profile  # noqa: E402

H, Wd = 2.8, 1.05
PROF = egg_profile(H, Wd, n=16, pointy=0.16)


def rad(z):
    for (r1, z1), (r2, z2) in zip(PROF, PROF[1:]):
        if z1 <= z <= z2:
            return r1 + (r2 - r1) * (z - z1) / (z2 - z1)
    return 0.0


def surf(a, z, out=0.0):
    r = rad(z) + out
    return (r * math.cos(a), r * math.sin(a), z)


def normal_rot(a, z):
    """Rotação que deixa o eixo Z do objeto apontando pra fora da casca."""
    from mathutils import Vector
    dz = (rad(z - 0.05) - rad(z + 0.05)) / 0.1
    n = Vector((math.cos(a), math.sin(a), dz * 0.9)).normalized()
    return n.to_track_quat("Z", "Y").to_euler()


def shell(m):
    m.lathe("Shell", PROF, steps=28, sharp=80)


def band(m, role, z, r=0.07, wave=0.0, freq=6, n=40):
    pts = []
    for i in range(n):
        a = i / n * math.tau
        zz = z + wave * math.sin(a * freq)
        pts.append(surf(a, zz, 0.0))
    pts.append(pts[0])
    m.tube(role, pts, r, verts=6, caps=False)


def beach(m):
    shell(m)
    for z in (0.75, 1.3, 1.85):
        band(m, "Detail", z, 0.09)
    band(m, "Accent", 0.45, 0.06, wave=0.08, freq=8)
    # estrela-do-mar no topo, meio de lado
    pts = []
    for k in range(10):
        a = k / 10 * math.tau
        r = 0.55 if k % 2 == 0 else 0.24
        pts.append((r * math.cos(a), r * math.sin(a)))
    o = m.prism("Star", pts, -0.08, 0.08, bevel=0.06)
    o.location = (0.15, -0.15, H - 0.05)
    o.rotation_euler = (0.35, -0.3, 0.2)
    for k in range(4):
        a = k / 4 * math.tau + 0.4
        m.ball("Accent", (0.16, 0.16, 0.08), surf(a, 2.3, -0.02), 8, 6, rot=normal_rot(a, 2.3))


def desert(m):
    shell(m)
    band(m, "Detail", 0.9, 0.07, wave=0.18, freq=7, n=56)
    band(m, "Detail", 1.55, 0.07, wave=0.18, freq=7, n=56)
    for k in range(7):
        a = k / 7 * math.tau + 0.22
        m.ball("Accent", (0.2, 0.2, 0.08), surf(a, 1.22, -0.02), 8, 6, rot=normal_rot(a, 1.22))
    # cactinho brotando do topo
    m.cyl("Plant", 0.17, 0.55, (0, 0, H + 0.12), bevel=0.06, verts=10)
    m.ball("Plant", (0.34, 0.34, 0.3), (0, 0, H + 0.38), 10, 6)
    m.tube("Plant", [(0.1, 0, H + 0.15), (0.3, 0, H + 0.15), (0.32, 0, H + 0.36)], 0.08, verts=8)
    m.ball("Flower", (0.16, 0.16, 0.1), (0, 0, H + 0.55), 8, 6)


def ice(m):
    shell(m)
    rnd = random.Random(2)
    for k in range(9):
        a = rnd.uniform(0, math.tau)
        z = rnd.uniform(0.5, 2.0)
        o = m.cyl("Detail", rnd.uniform(0.14, 0.24), rnd.uniform(0.45, 0.7), surf(a, z, 0.12), verts=5, bevel=0.0, r2=0.01,
                  rot=normal_rot(a, z))
    m.lathe("Snow", [(0, H + 0.06), (0.4, H + 0.02), (0.62, H - 0.22), (0.72, H - 0.5), (0.68, H - 0.56), (0, H - 0.5)], steps=20)
    for k in range(6):
        a = k / 6 * math.tau + 0.3
        z = H - 0.55 - 0.18 * (k % 2)
        m.ball("Snow", (0.24, 0.24, 0.3), surf(a, z, -0.02), 8, 6)
    band(m, "Accent", 0.32, 0.05)


def volcano(m):
    shell(m)
    rnd = random.Random(7)
    for k in range(5):
        a0 = rnd.uniform(0, math.tau)
        z0 = rnd.uniform(0.35, 1.6)
        pts = []
        for i in range(8):
            pts.append(surf(a0 + i * 0.13, z0 + i * 0.1 + 0.08 * math.sin(i * 2.1), -0.01))
        m.tube("Glow", pts, 0.05, verts=5)
    # lava escorrendo do topo
    m.lathe("Glow", [(0, H + 0.04), (0.35, H - 0.02), (0.55, H - 0.25), (0.6, H - 0.38), (0, H - 0.38)], steps=20)
    for k in range(6):
        a = k / 6 * math.tau + 0.2
        ln = 0.3 + 0.25 * (k % 3)
        z = H - 0.4 - ln / 2
        m.ball("Glow", (0.22, 0.22, ln), surf(a, z, -0.06), 8, 6)
    band(m, "Detail", 0.3, 0.08)


def moon(m):
    shell(m)
    rnd = random.Random(9)
    for k in range(8):
        a = rnd.uniform(0, math.tau)
        z = rnd.uniform(0.45, 2.3)
        r = rnd.uniform(0.14, 0.26)
        m.torus("Detail", r, 0.05, surf(a, z, -0.01), rot=normal_rot(a, z), maj=12, mn=4)
        m.ball("Dark", (r * 1.6, r * 1.6, 0.06), surf(a, z, -0.03), 10, 4, rot=normal_rot(a, z))
    m.torus("Glow", 1.38, 0.07, (0, 0, 1.3), rot=(math.radians(68), math.radians(18), 0), maj=32, mn=6)
    for k in range(10):
        a = rnd.uniform(0, math.tau)
        z = rnd.uniform(0.4, 2.5)
        m.ico("Star", (0.1, 0.1, 0.1), surf(a, z, 0.0), sub=0)


BUILDERS = [("Egg_Beach", beach), ("Egg_Desert", desert), ("Egg_Ice", ice), ("Egg_Volcano", volcano), ("Egg_Moon", moon)]

COLORS = {
    "Egg_Beach": {"Shell": (255, 246, 222), "Detail": (40, 196, 220), "Accent": (255, 120, 150), "Star": (255, 150, 70)},
    "Egg_Desert": {"Shell": (244, 206, 140), "Detail": (196, 110, 60), "Accent": (60, 170, 170), "Plant": (90, 190, 100),
                   "Flower": (255, 120, 180)},
    "Egg_Ice": {"Shell": (186, 230, 255), "Detail": (120, 200, 255), "Snow": (255, 255, 255), "Accent": (90, 150, 230)},
    "Egg_Volcano": {"Shell": (70, 58, 66), "Glow": (255, 130, 30), "Detail": (40, 34, 42)},
    "Egg_Moon": {"Shell": (196, 190, 220), "Detail": (160, 152, 190), "Dark": (120, 112, 150), "Glow": (120, 230, 255),
                 "Star": (255, 240, 150)},
}

if __name__ == "__main__":
    args = sys.argv[1:]
    if args[0] == "render":
        os.makedirs(args[1], exist_ok=True)
        render_sheet(BUILDERS, COLORS, os.path.join(args[1], "CAP_eggs.png"), "Ovos  ·  1 por mundo", cols=5, tile=(320, 340),
                     view=(0.4, -1.0, 0.3))
    elif args[0] == "export":
        export_fbx(BUILDERS, args[1])
