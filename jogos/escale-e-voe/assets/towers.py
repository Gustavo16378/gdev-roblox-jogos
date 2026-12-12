# As 5 torres escaláveis, uma por mundo. Cada torre é MODULAR: Base (térreo) + Seg (segmento que
# empilha quantas vezes quiser) + Top (ponta). O Seg começa em z=0 e termina em z=SEG_H (40 studs) e
# encaixa nele mesmo; Base termina na altura BASE_H da torre (onde entra o 1º Seg); o Top entra em cima
# do último Seg. Face de escalada: papel Climb, sempre na frente (-Y), no meio (x de -CLIMB_HALF a +CLIMB_HALF),
# do chão até o topo: o jogo põe a treliça invisível de escalar ali (TOWER_META diz a posição exata).
#   python3 towers.py render <pasta>    -> EEV_towers.png (montadas) e EEV_tower_segments.png (só os Seg)
#   python3 towers.py export <arquivo.fbx>
# Grupos: <Torre>Base, <Torre>Seg, <Torre>Top para Iron, Glass, Bean, Cloud, Moon.
import sys, os, math, json, random
import bpy  # noqa: F401  (carrega o mathutils)
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
from kit import Model  # noqa: E402

SEG_H = 40.0
CLIMB_HALF = 2.0

# meta pro código do jogo (também sai em <fbx>_meta.json no export)
TOWER_META = {
    "Iron": {"base_h": 30.0, "seg_h": SEG_H, "top_h": 46.0, "half": 12.0, "climb_y": -13.0},
    "Glass": {"base_h": 14.0, "seg_h": SEG_H, "top_h": 30.0, "half": 12.0, "climb_y": -12.9},
    "Bean": {"base_h": 8.0, "seg_h": SEG_H, "top_h": 26.0, "half": 7.0, "climb_y": -6.6},
    "Cloud": {"base_h": 12.0, "seg_h": SEG_H, "top_h": 24.0, "half": 7.0, "climb_y": -7.4},
    "Moon": {"base_h": 8.0, "seg_h": SEG_H, "top_h": 30.0, "half": 4.0, "climb_y": -4.4},
}


# ---------------------------------------------------------------- helpers

def ladder(m, y, z0, z1, half=CLIMB_HALF, step=2.0, rail=0.55, rung=0.2, role="Climb", rail_role=None):
    """Escada de marinheiro: 2 trilhos + degraus. Fica saltada na frente da torre (y negativo)."""
    rr = rail_role or role
    m.beam(rr, (-half, y, z0), (-half, y, z1), rail, rail, bevel=0)
    m.beam(rr, (half, y, z0), (half, y, z1), rail, rail, bevel=0)
    n = int((z1 - z0) / step)
    for k in range(n):
        z = z0 + step * (k + 0.5)
        m.bar(role, (-half, y, z), (half, y, z), rung, verts=6)


def arc(cx, cz, rx, rz, a0, a1, n, y):
    return [(cx + rx * math.cos(a0 + (a1 - a0) * i / (n - 1)), y, cz + rz * math.sin(a0 + (a1 - a0) * i / (n - 1))) for i in range(n)]


def face_xform(face, half):
    """Converte (u, w, z) de uma face (u ao longo da face, w pra fora) para mundo. face 0 = frente (-Y)."""
    a = face * math.pi / 2

    def f(u, w, z):
        y = -(half + w)
        return (math.cos(a) * u - math.sin(a) * y, math.sin(a) * u + math.cos(a) * y, z)
    return f


def shifted(fn, dz):
    """Chama fn(m) e sobe tudo o que ela criou em dz (pra montar a torre empilhada na folha)."""
    def g(m):
        before = {k: len(v) for k, v in m.parts.items()}
        fn(m)
        for role, objs in m.parts.items():
            for o in objs[before.get(role, 0):]:
                o.location.z += dz
    return g


def star_pts(r_out, r_in, n=5, rot=math.pi / 2):
    return [((r_out if k % 2 == 0 else r_in) * math.cos(rot + k * math.pi / n),
             (r_out if k % 2 == 0 else r_in) * math.sin(rot + k * math.pi / n)) for k in range(2 * n)]


# ================================================================ 1. Torre de Ferro (treliça)
IH = 12.0  # meia largura do fuste


def iron_base(m):
    HB = TOWER_META["Iron"]["base_h"]
    for sx in (-1, 1):
        for sy in (-1, 1):
            b0 = Vector((sx * 20, sy * 20, 0))
            b1 = Vector((sx * IH, sy * IH, HB))
            hb, ht = 3.6, 1.2
            cb = [b0 + Vector((dx * hb, dy * hb, 0)) for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            ct = [b1 + Vector((dx * ht, dy * ht, 0)) for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            for a, b in zip(cb, ct):
                m.beam("Beam", a, b, 0.9, 0.9, bevel=0)
            lv = [0.0, 0.34, 0.67, 1.0]
            ring = lambda t: [a.lerp(b, t) for a, b in zip(cb, ct)]
            for t in lv[1:]:
                r = ring(t)
                for i in range(4):
                    m.beam("Beam", r[i], r[(i + 1) % 4], 0.55, 0.55, bevel=0)
            for t0, t1 in zip(lv, lv[1:]):
                r0, r1 = ring(t0), ring(t1)
                for i in range(4):
                    j = (i + 1) % 4
                    m.beam("Beam", r0[i], r1[j], 0.35, 0.35, bevel=0)
                    m.beam("Beam", r0[j], r1[i], 0.35, 0.35, bevel=0)
            # sapata de pedra
            m.box("Deck", (9, 9, 1.6), (b0.x, b0.y, 0.8), 0.3, segs=1)
    # arcos entre as pernas (uma em cada lado)
    for face in range(4):
        f = face_xform(face, 12.0)
        pts = [f(u, 5.0, z) for u, _, z in arc(0, 8, 14.6, 15, 0, math.pi, 14, 0)]
        m.tube("Trim", pts, 0.6, verts=6)
    # deck do 1º andar com guarda-corpo
    m.box("Deck", (31, 31, 1.4), (0, 0, HB - 0.7), 0.35, segs=1)
    for face in range(4):
        f = face_xform(face, 15.0)
        m.beam("Trim", f(-15, 0, HB + 1.6), f(15, 0, HB + 1.6), 0.35, 0.35, bevel=0)
        for u in (-10, -5, 5, 10):
            m.bar("Trim", f(u, 0, HB), f(u, 0, HB + 1.6), 0.15, verts=6)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.ball("Glow", (0.9, 0.9, 0.9), (sx * 15, sy * 15, HB + 2.1), 8, 6)
    # escada de subida até o deck
    ladder(m, TOWER_META["Iron"]["climb_y"], 0, HB, rail_role="Climb")


def iron_seg(m):
    H = SEG_H
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box("Beam", (1.8, 1.8, H), (sx * IH, sy * IH, H / 2), 0.25, segs=1)
    for z in (0.0, 10.0, 20.0, 30.0):
        for face in range(4):
            f = face_xform(face, IH)
            m.beam("Beam", f(-IH, 0, z + 0.5), f(IH, 0, z + 0.5), 0.9, 0.9, bevel=0)
            m.beam("Beam", f(-IH, 0, z + 0.8), f(IH, 0, z + 10.3), 0.4, 0.4, bevel=0)
            m.beam("Beam", f(IH, 0, z + 0.8), f(-IH, 0, z + 10.3), 0.4, 0.4, bevel=0)
            # rendinha de ferro: arco embaixo da barra de cima
            if face != 0:
                pts = [f(u, 0.15, zz) for u, _, zz in arc(0, z + 10, IH * 0.95, 3.2, math.pi, 2 * math.pi, 9, 0)]
                m.tube("Trim", pts, 0.22, verts=4)
    # rebites (placas) nos cantos de cada anel
    for z in (0.5, 20.5):
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.box("Trim", (2.4, 2.4, 1.6), (sx * IH, sy * IH, z + 0.3), 0.2, segs=1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.ball("Glow", (0.8, 0.8, 0.8), (sx * (IH + 1.1), sy * (IH + 1.1), 10.5), 8, 6)
    ladder(m, TOWER_META["Iron"]["climb_y"], 0, H)


def iron_top(m):
    m.box("Deck", (29, 29, 1.2), (0, 0, 0.6), 0.3, segs=1)
    for face in range(4):
        f = face_xform(face, 14.0)
        m.beam("Trim", f(-14, 0, 2.6), f(14, 0, 2.6), 0.35, 0.35, bevel=0)
        for u in (-9, -3, 3, 9):
            m.bar("Trim", f(u, 0, 1.2), f(u, 0, 2.6), 0.15, verts=6)
    top = 26.0
    lv = [1.2, 9.0, 17.0, top]
    hw = lambda z: IH + (3.0 - IH) * (z - 1.2) / (top - 1.2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.beam("Beam", (sx * IH, sy * IH, 1.2), (sx * 3.0, sy * 3.0, top), 1.4, 1.4, bevel=0)
    for face in range(4):
        f = face_xform(face, 0)
        for z0, z1 in zip(lv, lv[1:]):
            a, b = hw(z0), hw(z1)
            m.beam("Beam", f(-b, b, z1), f(b, b, z1), 0.6, 0.6, bevel=0)
            m.beam("Beam", f(-a, a, z0), f(b, b, z1), 0.35, 0.35, bevel=0)
            m.beam("Beam", f(a, a, z0), f(-b, b, z1), 0.35, 0.35, bevel=0)
    # mirante, cúpula e agulha
    m.box("Deck", (8, 8, 4), (0, 0, top + 2), 0.4, segs=1)
    for face in range(4):
        f = face_xform(face, 4.05)
        for u in (-2.2, 0, 2.2):
            m.box("Glow", (1.4, 0.2, 2.2), f(u, 0, top + 2.1), 0.05, segs=1, rot=(0, 0, face * math.pi / 2))
    m.box("Trim", (9.4, 9.4, 0.8), (0, 0, top + 4.4), 0.25, segs=1)
    m.cyl("Trim", 3.4, 3.0, (0, 0, top + 6.3), r2=1.0, verts=12, bevel=0.1)
    m.cyl("Beam", 0.6, 12.0, (0, 0, top + 13.8), r2=0.18, verts=8, bevel=0.05)
    m.ball("Glow", (1.6, 1.6, 1.6), (0, 0, top + 13.0), 10, 8)
    ladder(m, TOWER_META["Iron"]["climb_y"], 0, 0.0001 + 1.2, step=1.2)


# ================================================================ 2. Arranha-céu de vidro
GH = 12.0


def glass_base(m):
    HB = TOWER_META["Glass"]["base_h"]
    m.box("Frame", (34, 34, 1.0), (0, 0, 0.5), 0.3, segs=1)  # calçada
    m.box("Glass", (24, 24, HB - 2), (0, 0, 1 + (HB - 2) / 2), 0.15, segs=1)
    m.box("Frame", (30, 30, 1.4), (0, 0, HB - 0.7), 0.35, segs=1)  # laje do pódio
    for sx in (-1, 1):
        for u in (4.5, 10.5):
            for face in range(4):
                f = face_xform(face, 13.0)
                m.box("Frame", (1.4, 1.4, HB - 2), f(sx * u, 0, 1 + (HB - 2) / 2), 0.2, segs=1)
    # marquise e degraus da entrada (fica de lado: a frente é da escada de escalar)
    for face in (1, 3):
        f = face_xform(face, 12.0)
        m.box("Trim", (10, 0.6, 4), f(0, 3.0, 5.0), 0.15, segs=1, rot=(0, 0, face * math.pi / 2))
        m.box("Trim", (11, 5, 0.6), f(0, 2.6, 7.2), 0.2, segs=1, rot=(0, 0, face * math.pi / 2))
    # canteiros nos cantos
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box("Frame", (5, 5, 1.6), (sx * 14.5, sy * 14.5, 1.3), 0.3, segs=1)
            m.ico("Plant", (4.4, 4.4, 3.6), (sx * 14.5, sy * 14.5, 3.6), sub=1)
    m.box("Glow", (24.4, 24.4, 0.4), (0, 0, HB - 2.1), 0.1, segs=1)  # faixa de luz do lobby
    ladder(m, TOWER_META["Glass"]["climb_y"], 1.0, HB, rail_role="Frame")


def glass_seg(m):
    H = SEG_H
    m.box("Glass", (23, 23, H), (0, 0, H / 2), 0.1, segs=1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box("Frame", (2.0, 2.0, H), (sx * GH, sy * GH, H / 2), 0.3, segs=1)
    for k in range(10):
        z = k * 4.0 + 0.3
        m.box("Trim", (24.6, 24.6, 0.6), (0, 0, z), 0.15, segs=1)
    for face in range(4):
        f = face_xform(face, 11.6)
        for u in (-6, 6) if face == 0 else (-6, 0, 6):
            m.box("Frame", (0.5, 0.6, H), f(u, 0, H / 2), 0, rot=(0, 0, face * math.pi / 2))
    # trilho de manutenção (onde se escala): moldura laranja saltada na frente
    y = TOWER_META["Glass"]["climb_y"]
    m.box("Frame", (CLIMB_HALF * 2 + 2.4, 1.0, H), (0, -12.0, H / 2), 0, rot=(0, 0, 0))
    ladder(m, y, 0, H, rail_role="Climb")
    # algumas janelas acesas
    rnd = random.Random(3)
    for k in range(9):
        face = rnd.choice((1, 2, 3))
        f = face_xform(face, 11.55)
        u = rnd.choice((-9, -3, 3, 9))
        z = rnd.randrange(0, 10) * 4 + 2.3
        m.box("Glow", (5.2, 0.12, 3.2), f(u, 0, z), 0, rot=(0, 0, face * math.pi / 2))


def glass_top(m):
    m.box("Trim", (25.4, 25.4, 1.2), (0, 0, 0.6), 0.3, segs=1)
    m.box("Glass", (18, 18, 8), (0, 0, 5.2), 0.1, segs=1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box("Frame", (1.6, 1.6, 8), (sx * 9, sy * 9, 5.2), 0.25, segs=1)
    m.box("Trim", (20, 20, 1.0), (0, 0, 9.7), 0.3, segs=1)
    # coroa em degraus com heliponto
    m.box("Frame", (14, 14, 3.0), (0, 0, 11.7), 0.3, segs=1)
    m.cyl("Trim", 6.0, 0.5, (0, 0, 13.45), verts=24, bevel=0.1)
    m.cyl("Glow", 5.0, 0.12, (0, 0, 13.72), verts=24, bevel=0)
    m.cyl("Trim", 4.2, 0.16, (0, 0, 13.75), verts=24, bevel=0)
    # antena com bolinha de luz
    m.cyl("Frame", 0.7, 14.0, (4.5, 4.5, 20.5), r2=0.25, verts=8, bevel=0.05)
    for z in (16, 20):
        m.bar("Frame", (3.5, 4.5, z), (5.5, 4.5, z), 0.12, verts=6)
    m.ball("Glow", (1.2, 1.2, 1.2), (4.5, 4.5, 27.8), 10, 8)
    m.ball("Glow", (0.9, 0.9, 0.9), (-6.5, -6.5, 11.0), 8, 6)


# ================================================================ 3. Pé de feijão gigante
BR = 5.0  # raio do caule


def _helix(phase, r_orb, z0, z1, turns, n):
    return [(r_orb * math.cos(phase + turns * math.tau * i / (n - 1)), r_orb * math.sin(phase + turns * math.tau * i / (n - 1)),
             z0 + (z1 - z0) * i / (n - 1)) for i in range(n)]


def leaf(m, ang, z, length, width, tilt=12, role="Leaf", rib="Vein"):
    """Folha deitada (dá pra pisar) saindo do caule no ângulo ang."""
    pts = []
    for k in range(13):
        t = k / 12
        x = BR * 0.6 + t * length
        w = width * math.sin(math.pi * t) ** 0.75 * (1 - 0.25 * t)
        pts.append((x, w))
    for k in range(11, 0, -1):
        t = k / 12
        x = BR * 0.6 + t * length
        w = width * math.sin(math.pi * t) ** 0.75 * (1 - 0.25 * t)
        pts.append((x, -w))
    o = m.prism(role, pts, -0.25, 0.25, bevel=0.12, segs=1)
    o.rotation_euler = (0, -math.radians(tilt), ang)
    o.location = (0, 0, z)
    x0, x1 = BR * 0.6, BR * 0.6 + length * 0.88
    r = m.prism(rib, [(x0, -0.3), (x1, -0.08), (x1, 0.08), (x0, 0.3)], 0.15, 0.42, bevel=0)
    r.rotation_euler = o.rotation_euler
    r.location = o.location


def bean_climb(m, z0, z1):
    y = TOWER_META["Bean"]["climb_y"]
    m.tube("Climb", [(0, y + 0.4, z0), (0.4, y, (z0 + z1) / 2), (0, y + 0.4, z1)], 0.9, verts=8, caps=False)
    n = int((z1 - z0) / 3)
    for k in range(n):
        z = z0 + 3 * (k + 0.5)
        s = 1 if k % 2 else -1
        m.ball("Climb", (3.2, 1.4, 0.7), (s * 0.9, y - 0.4, z), 8, 5, rot=(0, s * 0.25, 0))


def bean_base(m):
    HB = TOWER_META["Bean"]["base_h"]
    m.lathe("Dirt", [(0, 0), (17, 0), (16.5, 1.2), (13, 3.2), (8, 4.6), (5.6, 5.4), (0, 5.6)], steps=20, sharp=60)
    m.cyl("Stalk", BR * 1.25, HB, (0, 0, HB / 2), r2=BR, verts=14, bevel=0)
    for k in range(6):
        a = k / 6 * math.tau + 0.3
        pts = [(math.cos(a) * r, math.sin(a) * r, z) for r, z in ((5.0, 4.5), (9, 3.4), (12.5, 2.0), (15.5, 0.6))]
        m.tube("Stalk", pts, 1.3, verts=6, r_end=0.4)
    for k in range(7):
        a = k / 7 * math.tau
        m.ico("Grass", (3.2, 3.2, 2.0), (math.cos(a) * 14.5, math.sin(a) * 14.5, 1.0), sub=1)
    for k in range(3):
        a = 0.7 + k * 2.1
        for j in range(3):
            m.box("Pebble", (1.4, 1.1, 0.8), (math.cos(a + j * 0.2) * 11, math.sin(a + j * 0.2) * 11, 2.6 - j * 0.3), 0.3, segs=1, rot=(0.2, 0.1, a))
    leaf(m, math.radians(140), 5.8, 9, 4.2, tilt=-8)
    leaf(m, math.radians(20), 6.5, 8, 3.6, tilt=-10)
    bean_climb(m, 1.0, HB)


def bean_seg(m):
    H = SEG_H
    m.cyl("Stalk", BR, H, (0, 0, H / 2), verts=14, bevel=0)
    for k in range(3):  # 3 cipós em espiral, 1 volta por segmento: encaixa no próximo
        m.tube("Vine", _helix(k * math.tau / 3 + math.pi / 2, BR + 0.4, 0, H, 1.0, 22), 1.1, verts=7, caps=False)
    for i, (a, z, L, W) in enumerate(((35, 6, 11, 4.8), (150, 15, 12, 5.2), (260, 24, 10.5, 4.6), (100, 33, 11, 4.8))):
        leaf(m, math.radians(a), z, L, W)
    for a, z in ((210, 9), (330, 29)):
        aa = math.radians(a)
        pts = [(math.cos(aa) * (BR + 0.5) + math.cos(aa) * 3 * t + math.sin(aa) * math.sin(t * 5) * 1.2,
                math.sin(aa) * (BR + 0.5) + math.sin(aa) * 3 * t - math.cos(aa) * math.sin(t * 5) * 1.2,
                z + t * 2.5) for t in [i / 9 for i in range(10)]]
        m.tube("Vine", pts, 0.35, verts=5, r_end=0.1)
    bean_climb(m, 0, H)


def bean_top(m):
    m.cyl("Stalk", BR, 8, (0, 0, 4), r2=BR * 0.7, verts=14, bevel=0)
    # flor gigante: pétalas em volta e miolo
    for k in range(8):
        a = k / 8 * math.tau
        pts = [(math.cos(t) * 3.2 + 4.2, math.sin(t) * 2.6) for t in [j / 12 * math.tau for j in range(12)]]
        o = m.prism("Petal", pts, -0.3, 0.3, bevel=0.2, segs=1)
        o.rotation_euler = (0, -math.radians(25), a)
        o.location = (0, 0, 9.2)
    m.ball("Center", (6.5, 6.5, 3.6), (0, 0, 10.0), 14, 8)
    # vagem dourada em cima, com folhinhas
    m.ball("Gold", (2.6, 2.6, 5.6), (0, 0, 14.6), 12, 8, rot=(0.25, 0, 0))
    for k, z in enumerate((13.0, 14.6, 16.2)):
        m.ball("Gold", (1.5, 1.5, 1.5), (0, -1.25 - 0.15 * (k == 1), z), 8, 6)
    leaf(m, math.radians(-30), 7.0, 6, 2.6, tilt=-25)
    leaf(m, math.radians(210), 7.4, 6, 2.6, tilt=-25)
    m.tube("Vine", [(0, 0, 16.4), (0.6, 0.4, 18.5), (0.2, 1.2, 20.5), (-0.9, 0.8, 21.6), (-0.8, -0.2, 22.2)], 0.35, verts=6, r_end=0.12)
    bean_climb(m, 0, 7.5)


# ================================================================ 4. Torre de nuvens
CR = 6.0


def puff_cluster(m, cx, cy, cz, s, n=5, role="Cloud", seed=0):
    rnd = random.Random(seed)
    m.ball(role, (s * 2.2, s * 2.2, s * 1.4), (cx, cy, cz), 10, 6)
    for k in range(n - 1):
        a = k / (n - 1) * math.tau + rnd.uniform(-0.3, 0.3)
        r = s * rnd.uniform(0.9, 1.15)
        sz = s * rnd.uniform(1.1, 1.5)
        m.ball(role, (sz, sz, sz * 0.85), (cx + math.cos(a) * r, cy + math.sin(a) * r, cz + s * 0.25), 10, 6)


def cloud_core(m, z0, z1):
    """Coluna lisa com barriguinhas que se repetem a cada 10 studs (encaixa no empilhamento)."""
    prof = []
    n = int((z1 - z0) / 10)
    for k in range(n):
        for t, r in ((0.0, CR), (0.3, CR * 1.08), (0.7, CR * 1.08), (1.0, CR)):
            prof.append((r, z0 + 10 * (k + t)))
    clean = [prof[0]] + [p for i, p in enumerate(prof[1:], 1) if abs(p[1] - prof[i - 1][1]) > 1e-4]
    m.lathe("Main", clean, steps=16, sharp=70)


def cloud_climb(m, z0, z1):
    y = TOWER_META["Cloud"]["climb_y"]
    ladder(m, y, z0, z1, half=CLIMB_HALF, step=2.5, rail=0.6, rung=0.28, role="Climb", rail_role="Rail")


def cloud_base(m):
    HB = TOWER_META["Cloud"]["base_h"]
    cloud_core(m, 0, HB - 2)
    m.cyl("Main", CR, 2, (0, 0, HB - 1), verts=16, bevel=0)
    for k in range(7):
        a = k / 7 * math.tau + 0.4
        if abs(((a + math.pi / 2) % math.tau) - math.pi) > 2.6:  # deixa a frente livre (escada)
            continue
        puff_cluster(m, math.cos(a) * 11, math.sin(a) * 11, 2.2, 3.0, n=4, seed=k)
    m.cyl("Trim", 13, 1.2, (0, 0, 0.6), verts=24, bevel=0.3)
    m.torus("Rainbow", CR + 0.6, 0.55, (0, 0, HB - 0.6), maj=24, mn=6)
    cloud_climb(m, 1.2, HB)


def cloud_seg(m):
    H = SEG_H
    cloud_core(m, 0, H)
    # duas "ilhas" de nuvem por segmento (dá pra parar em cima), longe da frente
    for z, a, s, seed in ((7, 15, 3.4, 1), (17, 120, 3.0, 2), (27, 205, 3.4, 3), (36, 330, 2.8, 4), (31, 60, 2.4, 5)):
        a = math.radians(a)
        puff_cluster(m, math.cos(a) * (CR + s * 1.2), math.sin(a) * (CR + s * 1.2), z, s, n=5 if s > 3 else 4, seed=seed)
    m.torus("Rainbow", CR * 1.08 + 0.3, 0.5, (0, 0, 15), maj=20, mn=6)
    m.torus("Trim", CR * 1.08 + 0.3, 0.4, (0, 0, 35), maj=20, mn=5)
    # estrelinhas penduradas
    for k, (a, z) in enumerate(((60, 24), (200, 12), (300, 33))):
        aa = math.radians(a)
        x, yy = math.cos(aa) * (CR + 2.2), math.sin(aa) * (CR + 2.2)
        o = m.prism("Glow", star_pts(1.1, 0.5), -0.25, 0.25, bevel=0.08, segs=1)
        o.rotation_euler = (math.pi / 2, 0, aa + math.pi / 2)
        o.location = (x, yy, z)
    cloud_climb(m, 0, H)


def cloud_top(m):
    cloud_core(m, 0, 10)
    puff_cluster(m, 0, 0, 11.5, 4.2, n=6, seed=9)
    m.cyl("Trim", 1.0, 5, (0, 0, 16.5), verts=10, bevel=0.1)
    o = m.prism("Glow", star_pts(4.2, 1.9), -0.7, 0.7, bevel=0.3, segs=1)
    o.rotation_euler = (math.pi / 2, 0, 0)
    o.location = (0, 0, 21.0)
    cloud_climb(m, 0, 8)


# ================================================================ 5. Escada pra Lua
MR = 3.4
STEP_OUT = 11.0
FRONT_GAP = math.radians(38)  # a frente fica livre: é por onde se escala


def _front_free(a):
    d = (a - (-math.pi / 2) + math.pi) % math.tau - math.pi
    return abs(d) > FRONT_GAP


def moon_core(m, z0, z1):
    m.cyl("Main", MR, z1 - z0, (0, 0, (z0 + z1) / 2), verts=16, bevel=0)


def moon_climb(m, z0, z1):
    y = TOWER_META["Moon"]["climb_y"]
    ladder(m, y, z0, z1, half=1.8, step=2.0, rail=0.45, rung=0.22, role="Climb", rail_role="Rail")


def moon_steps(m, z0, z1):
    n = int((z1 - z0) / 2.0)
    for k in range(n):
        a = k / 20 * math.tau - math.pi / 2 + FRONT_GAP + 0.15
        if not _front_free(a) or not _front_free(a + 0.28) or not _front_free(a - 0.28):
            continue
        z = z0 + k * 2.0 + 1.0
        rm = (MR + STEP_OUT) / 2
        m.box("Step", (STEP_OUT - MR + 0.6, 2.9, 0.7), (math.cos(a) * rm, math.sin(a) * rm, z), 0.2, segs=1, rot=(0, 0, a))
        if k % 2 == 0:
            m.bar("Rail", (math.cos(a) * (STEP_OUT - 0.4), math.sin(a) * (STEP_OUT - 0.4), z + 0.35),
                  (math.cos(a) * (STEP_OUT - 0.4), math.sin(a) * (STEP_OUT - 0.4), z + 3.2), 0.14, verts=6)
            m.ball("Glow", (0.55, 0.55, 0.55), (math.cos(a) * (STEP_OUT - 0.4), math.sin(a) * (STEP_OUT - 0.4), z + 3.4), 6, 4)
    # corrimão em espiral (só onde tem degrau)
    pts = []
    for k in range(n * 3):
        a = (k / 3) / 20 * math.tau - math.pi / 2 + FRONT_GAP + 0.15
        if not _front_free(a) or not _front_free(a + 0.28) or not _front_free(a - 0.28):
            if len(pts) > 2:
                m.tube("Rail", pts, 0.18, verts=5)
            pts = []
            continue
        z = z0 + (k / 3) * 2.0 + 1.0 + 3.2
        pts.append((math.cos(a) * (STEP_OUT - 0.4), math.sin(a) * (STEP_OUT - 0.4), z))
    if len(pts) > 2:
        m.tube("Rail", pts, 0.18, verts=5)


def moon_base(m):
    HB = TOWER_META["Moon"]["base_h"]
    m.cyl("Rock", 16, 2.0, (0, 0, 1.0), verts=12, bevel=0.5, r2=15)
    m.cyl("Trim", 13, 0.4, (0, 0, 2.2), verts=24, bevel=0.1)
    for k in range(10):
        a = k / 10 * math.tau
        m.ball("Glow", (0.8, 0.8, 0.5), (math.cos(a) * 14.4, math.sin(a) * 14.4, 2.1), 6, 4)
    moon_core(m, 2.0, HB)
    m.cyl("Trim", MR + 1.2, 1.4, (0, 0, 2.7), verts=16, bevel=0.3)
    for k, a in enumerate((0.5, 2.2, 3.6, 5.0)):
        m.ico("Rock", (3.5 - k * 0.4, 3.0, 2.4), (math.cos(a) * 11, math.sin(a) * 11, 3.0), sub=1, rot=(0.2, 0.3, a))
    moon_steps(m, 2.0, HB)
    moon_climb(m, 2.0, HB)


def moon_seg(m):
    H = SEG_H
    moon_core(m, 0, H)
    for z in (0.4, 20.4):
        m.cyl("Trim", MR + 0.5, 0.8, (0, 0, z), verts=16, bevel=0.15)
    # estrelinhas embutidas no núcleo (brilho)
    for k in range(6):
        a = math.radians(30 + k * 55)
        o = m.prism("Glow", star_pts(0.8, 0.35), -0.15, 0.15, bevel=0.05, segs=1)
        o.rotation_euler = (math.pi / 2, 0, a + math.pi / 2)
        o.location = (math.cos(a) * (MR + 0.05), math.sin(a) * (MR + 0.05), 4 + k * 6.3)
    moon_steps(m, 0, H)
    moon_climb(m, 0, H)


def crescent_pts(R, r_in, off, n=20):
    """Contorno de lua crescente (círculo grande menos círculo deslocado)."""
    pts = []
    # arco externo de -150° a 150° (passando por 0 = direita)
    a0 = math.radians(-140)
    for k in range(n + 1):
        a = a0 + (2 * abs(a0)) * k / n
        pts.append((R * math.cos(a), R * math.sin(a)))
    # arco interno de volta
    ex, ey = pts[-1]
    for k in range(n - 1, 0, -1):
        a = math.radians(-120) + math.radians(240) * k / n
        pts.append((off + r_in * math.cos(a) * 0.98, r_in * math.sin(a)))
    return pts


def moon_top(m):
    moon_core(m, 0, 6)
    m.cyl("Trim", 7.5, 1.0, (0, 0, 6.5), verts=20, bevel=0.3)
    # lua crescente em pé, de cara pra frente: tubo em arco, grosso no meio e fino nas pontas
    n = 17
    pts, radii = [], []
    for i in range(n):
        u = i / (n - 1)
        a = math.radians(-125 + 250 * u) + math.pi  # abre pra direita (+X)
        pts.append((7.0 * math.cos(a), 0, 16.5 + 7.0 * math.sin(a)))
        radii.append(0.35 + 2.6 * math.sin(math.pi * u) ** 1.2)
    m.tube("Moon", pts, 1, verts=12, radii=radii, sharp=70)
    # rostinho dormindo
    m.tube("Dark", arc(-7.2 + 1.6, 18.2, 0.75, 0.4, math.pi, 2 * math.pi, 6, -2.5), 0.15, verts=5)
    m.ball("Blush", (1.0, 0.3, 0.6), (-5.4, -2.2, 16.4), 8, 5)
    # estrelas em volta
    for (x, z, s) in ((3, 25, 1.5), (5.5, 13, 1.0), (8, 21, 1.1)):
        o = m.prism("Glow", star_pts(s, s * 0.45), -0.3, 0.3, bevel=0.1, segs=1)
        o.rotation_euler = (math.pi / 2, 0, 0)
        o.location = (x, 0, z)
    moon_climb(m, 0, 6)


# ---------------------------------------------------------------- tabelas

PARTS = {
    "Iron": (iron_base, iron_seg, iron_top),
    "Glass": (glass_base, glass_seg, glass_top),
    "Bean": (bean_base, bean_seg, bean_top),
    "Cloud": (cloud_base, cloud_seg, cloud_top),
    "Moon": (moon_base, moon_seg, moon_top),
}
NAMES = {"Iron": "Torre de Ferro", "Glass": "Arranha-céu", "Bean": "Pé de Feijão", "Cloud": "Torre de Nuvens", "Moon": "Escada pra Lua"}

BUILDERS = []
for key, (b, s, t) in PARTS.items():
    BUILDERS += [(f"{key}Base", b), (f"{key}Seg", s), (f"{key}Top", t)]

LIMITS = {f"{k}Seg": 4000 for k in PARTS}
LIMITS.update({f"{k}Base": 6000 for k in PARTS})
LIMITS.update({f"{k}Top": 6000 for k in PARTS})

PAL = {
    "Iron": {"Beam": (150, 98, 66), "Trim": (226, 176, 84), "Deck": (118, 90, 74), "Glow": (255, 226, 140), "Climb": (255, 200, 40)},
    "Glass": {"Glass": (110, 196, 245), "Frame": (238, 242, 250), "Trim": (70, 92, 140), "Glow": (255, 236, 150),
              "Climb": (255, 140, 40), "Plant": (90, 190, 90)},
    "Bean": {"Stalk": (92, 176, 70), "Vine": (64, 140, 56), "Leaf": (120, 206, 80), "Vein": (180, 236, 120), "Climb": (176, 226, 88),
             "Dirt": (140, 98, 66), "Grass": (96, 186, 80), "Pebble": (170, 160, 150), "Petal": (255, 140, 190),
             "Center": (255, 210, 80), "Gold": (255, 200, 50)},
    "Cloud": {"Main": (200, 220, 255), "Cloud": (252, 252, 255), "Rainbow": (255, 150, 200), "Trim": (160, 200, 255),
              "Glow": (255, 220, 90), "Climb": (255, 200, 120), "Rail": (255, 160, 200)},
    "Moon": {"Main": (70, 64, 150), "Step": (196, 204, 232), "Rail": (150, 160, 220), "Trim": (255, 210, 110), "Glow": (160, 230, 255),
             "Climb": (255, 230, 120), "Rock": (150, 150, 170), "Moon": (255, 232, 140), "Dark": (60, 50, 80), "Blush": (255, 160, 170)},
}
COLORS = {}
for key in PARTS:
    for part in ("Base", "Seg", "Top", ""):
        COLORS[f"{key}{part}"] = PAL[key]


def assembled(key, segs=2):
    b, s, t = PARTS[key]
    meta = TOWER_META[key]

    def fn(m):
        b(m)
        z = meta["base_h"]
        for _ in range(segs):
            shifted(s, z)(m)
            z += SEG_H
        shifted(t, z)(m)
    return fn


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    action, out = args[0], args[1]
    only = args[2:]
    if action == "render":
        os.makedirs(out, exist_ok=True)
        k = float(os.environ.get("EEV_SCALE", "1"))
        keys = [k_ for k_ in PARTS if not only or k_ in only]
        if not only or "sheet1" in only or not any(o in PARTS for o in only):
            pass
        kit.render_sheet([(key, assembled(key)) for key in keys], COLORS, os.path.join(out, "EEV_towers.png"),
                         title="Escale e Voe: torres montadas (Base + 2 Seg + Top)", res=(int(1600 * k), int(1000 * k)),
                         yaw=-28, gap=0.35, view=(0.0, -1.0, 0.28),
                         captions={key: NAMES[key] for key in keys})
        kit.render_sheet([(f"{key}Seg", PARTS[key][1]) for key in keys], COLORS, os.path.join(out, "EEV_tower_segments.png"),
                         title="Segmentos empilháveis (40 studs, escada na frente)", res=(int(1600 * k), int(900 * k)),
                         yaw=-25, gap=0.3, view=(0.0, -1.0, 0.3),
                         captions={f"{key}Seg": f"{key}Seg" for key in keys})
        kit.render_sheet([(f"{key}{p}", fn) for key in keys for p, fn in zip(("Base", "Top"), (PARTS[key][0], PARTS[key][2]))],
                         COLORS, os.path.join(out, "EEV_tower_ends.png"),
                         title="Bases e pontas das torres", res=(int(1600 * k), int(900 * k)), yaw=-25, gap=0.25,
                         view=(0.0, -1.0, 0.75), rows=2)
    elif action == "export":
        kit.reset()
        rep = {}
        kit.build_all([b for b in BUILDERS if not only or b[0] in only], LIMITS, rep)
        kit.export_fbx(out)
        base = os.path.splitext(out)[0]
        json.dump(rep, open(base + "_tris.json", "w"), indent=1)
        json.dump({k: dict(v, climb_half=CLIMB_HALF) for k, v in TOWER_META.items()}, open(base + "_meta.json", "w"), indent=1)
