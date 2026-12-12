# Ovos (1 por mundo, todos com asinhas: o tema do jogo é voar) e coletáveis da queda (moeda, gema,
# anéis de voo, estrela de impulso). Origem no chão no centro, frente = -Y.
#   Ovos: EggIron, EggGlass, EggBean, EggCloud, EggMoon (Shell, Detail, Glow, Wing)
#   Coletáveis: Coin, Gem, RingBasic, RingGold, StarBoost
#   python3 eggs.py render <pasta>   -> EEV_eggs.png e EEV_collectibles.png
#   python3 eggs.py export <arquivo.fbx>
import sys, os, math, random
import bpy  # noqa: F401
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
from kit import Model, main  # noqa: E402,F401
from pets import little_wing  # noqa: E402
from towers import star_pts  # noqa: E402

H = 1.35  # meia-altura do ovo
R = 1.0


def egg_r(z):
    """Raio do ovo na altura z (0..2H): mais largo embaixo, mais fino em cima."""
    t = max(-1.0, min(1.0, (z - H) / H))
    return R * math.sqrt(max(0.0, 1 - t * t)) * (1.0 - 0.16 * t)


def on_egg(theta, z, out=0.0):
    r = egg_r(z) + out
    return Vector((math.cos(theta) * r, math.sin(theta) * r, z))


def shell(m):
    prof = [(0, 0)] + [(egg_r(H + H * math.sin(-math.pi / 2 + math.pi * k / 14)), H + H * math.sin(-math.pi / 2 + math.pi * k / 14)) for k in range(1, 14)] + [(0, 2 * H)]
    m.lathe("Shell", prof, steps=24, sharp=80)


def wings(m):
    for s in (-1, 1):
        little_wing(m, s, "Wing", (s * 0.9, 0.25, 1.35), 1.0, 0.62, ang=35, sweep=35, thick=0.1)


def egg_iron(m):
    shell(m)
    for d in (1, -1):  # treliça: duas espirais cruzadas
        for k in range(4):
            ph = k * math.tau / 4
            pts = [on_egg(ph + d * 1.6 * t, 0.35 + 2.0 * t, 0.02) for t in [i / 12 for i in range(13)]]
            m.tube("Detail", pts, 0.05, verts=5)
    for z in (0.5, 1.35):
        m.tube("Detail", [on_egg(a / 20 * math.tau, z, 0.03) for a in range(20)] + [on_egg(0, z, 0.03)], 0.07, verts=5)
    for k in range(8):
        m.ball("Glow", (0.12, 0.12, 0.12), on_egg(k / 8 * math.tau, 1.35, 0.1), 6, 4)
    wings(m)


def egg_glass(m):
    shell(m)
    for row, z in enumerate((0.75, 1.25, 1.75)):
        n = 10 - row * 2
        for k in range(n):
            th = k / n * math.tau + row * 0.2
            p = on_egg(th, z, 0.0)
            w = egg_r(z) * math.tau / n * 0.55
            o = m.box("Detail" if (k + row) % 3 else "Glow", (w, 0.12, 0.32), (0, 0, 0), 0.04, segs=1)
            o.location = p
            o.rotation_euler = (0, 0, th + math.pi / 2)
    wings(m)


def egg_bean(m):
    shell(m)
    pts = [on_egg(t * math.tau * 1.4, 0.2 + 2.2 * t, 0.03) for t in [i / 24 for i in range(25)]]
    m.tube("Detail", pts, 0.08, verts=6)
    for k in range(6):
        t = 0.1 + k * 0.15
        p = on_egg(t * math.tau * 1.4, 0.2 + 2.2 * t, 0.1)
        o = m.ball("Glow" if k == 5 else "Leaf", (0.6, 0.18, 0.34), p, 8, 5)
        o.rotation_euler = (0.3, 0, t * math.tau * 1.4 + 0.6)
    wings(m)


def egg_cloud(m):
    shell(m)
    for k in range(9):
        th = k / 9 * math.tau
        s = 0.42 + 0.1 * (k % 2)
        m.ball("Detail", (s, s, s * 0.8), on_egg(th, 0.55, 0.05), 10, 6)
    for k, z in enumerate((1.3, 1.45)):
        m.tube("Glow" if k == 0 else "Leaf", [on_egg(a / 24 * math.tau, z, 0.02) for a in range(24)] + [on_egg(0, z, 0.02)], 0.07, verts=5)
    wings(m)


def egg_moon(m):
    shell(m)
    rnd = random.Random(4)
    for k in range(7):
        th = rnd.uniform(0, math.tau)
        z = rnd.uniform(0.5, 2.1)
        s = rnd.uniform(0.25, 0.42)
        o = m.cyl("Detail", s, 0.12, (0, 0, 0), verts=10, bevel=0.04)
        o.location = on_egg(th, z, -0.02)
        o.rotation_euler = Vector((math.cos(th), math.sin(th), 0.2 * (z - H))).to_track_quat("Z", "Y").to_euler()
    m.torus("Leaf", 1.45, 0.07, (0, 0, H), rot=(math.radians(72), math.radians(12), 0), maj=28, mn=5)
    for k in range(6):
        th = rnd.uniform(0, math.tau)
        z = rnd.uniform(0.4, 2.3)
        m.ball("Glow", (0.1, 0.1, 0.1), on_egg(th, z, 0.02), 6, 4)
    wings(m)


# ---------------------------------------------------------------- coletáveis

def coin(m):
    m.cyl("Coin", 0.75, 0.22, (0, 0, 0.8), rot=(math.pi / 2, 0, 0), verts=20, bevel=0.06)
    m.torus("Rim", 0.68, 0.06, (0, -0.11, 0.8), rot=(math.pi / 2, 0, 0), maj=20, mn=4)
    m.torus("Rim", 0.68, 0.06, (0, 0.11, 0.8), rot=(math.pi / 2, 0, 0), maj=20, mn=4)
    for y in (-0.12, 0.12):
        o = m.prism("Rim", star_pts(0.4, 0.18), -0.04, 0.04, bevel=0)
        o.rotation_euler = (math.pi / 2, 0, 0)
        o.location = (0, y, 0.8)


def gem(m):
    import bmesh
    from kit import _new_obj, flat
    bm = bmesh.new()
    n = 8
    top = [bm.verts.new((0.45 * math.cos(k / n * math.tau), 0.45 * math.sin(k / n * math.tau), 1.25)) for k in range(n)]
    mid = [bm.verts.new((0.75 * math.cos((k + 0.5) / n * math.tau), 0.75 * math.sin((k + 0.5) / n * math.tau), 1.0)) for k in range(n)]
    bot = bm.verts.new((0, 0, 0.1))
    bm.faces.new(top)
    for k in range(n):
        j = (k + 1) % n
        bm.faces.new((top[k], mid[k], top[j]))
        bm.faces.new((top[j], mid[k], mid[j]))
        bm.faces.new((mid[k], bot, mid[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    o = _new_obj("gem", bm)
    flat(o)
    m.add("Gem", o)
    m.ico("Glow", (0.35, 0.35, 0.35), (0, 0, 0.9), sub=1)


def ring_basic(m):
    """Anel de voo (atravessar na queda): 10 studs de diâmetro, em pé, de frente pra -Y."""
    m.torus("Ring", 5.0, 0.45, (0, 0, 5.6), rot=(math.pi / 2, 0, 0), maj=32, mn=8)
    m.torus("Glow", 4.45, 0.14, (0, 0, 5.6), rot=(math.pi / 2, 0, 0), maj=32, mn=5)
    for k in range(4):
        a = k / 4 * math.tau + math.pi / 4
        m.ball("Trim", (1.25, 1.25, 1.25), (math.cos(a) * 5.0, 0, 5.6 + math.sin(a) * 5.0), 10, 6)


def ring_gold(m):
    m.torus("Ring", 5.0, 0.55, (0, 0, 5.7), rot=(math.pi / 2, 0, 0), maj=32, mn=8)
    m.torus("Glow", 4.35, 0.16, (0, 0, 5.7), rot=(math.pi / 2, 0, 0), maj=32, mn=5)
    for k in range(6):
        a = k / 6 * math.tau + math.pi / 2
        o = m.prism("Trim", star_pts(1.1, 0.48), -0.2, 0.2, bevel=0.05, segs=1)
        o.rotation_euler = (math.pi / 2, 0, 0)
        o.location = (math.cos(a) * 5.0, -0.6, 5.7 + math.sin(a) * 5.0)


def star_boost(m):
    o = m.prism("Star", star_pts(1.0, 0.45), -0.28, 0.28, bevel=0.12, segs=2)
    o.rotation_euler = (math.pi / 2, 0, 0)
    o.location = (0, 0, 1.2)
    for s in (-1, 1):
        little_wing(m, s, "Wing", (s * 0.45, 0.1, 1.1), 0.8, 0.5, ang=30, sweep=25, thick=0.08)
    m.ico("Glow", (0.3, 0.3, 0.3), (0, 0, 1.2), sub=1)


EGGS = [("EggIron", egg_iron), ("EggGlass", egg_glass), ("EggBean", egg_bean), ("EggCloud", egg_cloud), ("EggMoon", egg_moon)]
ITEMS = [("Coin", coin), ("Gem", gem), ("StarBoost", star_boost), ("RingBasic", ring_basic), ("RingGold", ring_gold)]
BUILDERS = EGGS + ITEMS
LIMITS = {g: 3000 for g, _ in BUILDERS}

COLORS = {
    "*": {"Wing": (255, 255, 255)},
    "EggIron": {"Shell": (235, 205, 160), "Detail": (150, 98, 66), "Glow": (255, 220, 120)},
    "EggGlass": {"Shell": (110, 196, 245), "Detail": (240, 245, 255), "Glow": (255, 236, 150)},
    "EggBean": {"Shell": (190, 235, 130), "Detail": (70, 150, 60), "Leaf": (110, 200, 80), "Glow": (255, 210, 60)},
    "EggCloud": {"Shell": (255, 225, 240), "Detail": (255, 255, 255), "Glow": (255, 160, 200), "Leaf": (150, 200, 255)},
    "EggMoon": {"Shell": (70, 64, 150), "Detail": (120, 110, 200), "Leaf": (255, 210, 110), "Glow": (255, 255, 220), "Wing": (200, 230, 255)},
    "Coin": {"Coin": (255, 196, 40), "Rim": (255, 228, 120)},
    "Gem": {"Gem": (90, 220, 255), "Glow": (220, 250, 255)},
    "StarBoost": {"Star": (255, 215, 60), "Glow": (255, 250, 200)},
    "RingBasic": {"Ring": (80, 170, 255), "Glow": (190, 235, 255), "Trim": (255, 255, 255)},
    "RingGold": {"Ring": (255, 190, 40), "Glow": (255, 240, 160), "Trim": (255, 255, 255)},
}
CAPTIONS = {"EggIron": "Ovo de Ferro", "EggGlass": "Ovo de Vidro", "EggBean": "Ovo de Feijão", "EggCloud": "Ovo de Nuvem",
            "EggMoon": "Ovo da Lua", "Coin": "Moeda", "Gem": "Gema", "StarBoost": "Estrela (impulso)",
            "RingBasic": "Anel de voo", "RingGold": "Anel dourado"}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if args[0] == "render":
        os.makedirs(args[1], exist_ok=True)
        k = float(os.environ.get("EEV_SCALE", "1"))
        kit.render_sheet(EGGS, COLORS, os.path.join(args[1], "EEV_eggs.png"), title="Ovos (1 por mundo, com asinhas)",
                         res=(int(1600 * k), int(520 * k)), yaw=-20, view=(0, -1, 0.3), gap=0.6, captions=CAPTIONS)
        kit.render_sheet(ITEMS, COLORS, os.path.join(args[1], "EEV_collectibles.png"),
                         title="Coletáveis da queda", res=(int(1600 * k), int(560 * k)),
                         yaw=-20, view=(0, -1, 0.25), gap=0.3, captions=CAPTIONS,
                         scales={"Coin": 3.0, "Gem": 3.0, "StarBoost": 3.0}, emit_strength=1.6)
    else:
        main(BUILDERS, COLORS, "eggs", "", limits=LIMITS)
