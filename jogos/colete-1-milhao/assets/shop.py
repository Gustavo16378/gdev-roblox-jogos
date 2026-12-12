# Loja de doces + contador gigante "1.000.000".
#  CandyShop     loja (~18 de largura) com toldo listrado, vitrine, balcão com potes e placa grande.
#  ShopText_EN / ShopText_PT  letreiro 3D "CANDY SHOP" / "LOJA DE DOCES" já na posição da placa da loja
#                (mesma origem da CandyShop: é só colocar no mesmo CFrame e escolher pelo idioma).
#                SignBoard da loja é a face lisa da placa, serve também pra SurfaceGui se preferir texto dinâmico.
#  SellPad       tapete de venda na frente da loja (Glow pulsando no jogo).
#  Counter_Board letreiro do contador (36 x 9) com lâmpadas; os dígitos entram nas casas de DIGIT_CELLS.
#  Digit_0..9, Digit_Dot, Digit_Comma  um modelo por caractere (Digit + Outline atrás), origem no meio da
#                linha de base, frente -Y. Pra trocar o número o jogo só troca o modelo de cada casa.
#   python3 shop.py render <pasta>   -> C1M_shop.png, C1M_counter.png, C1M_digits.png
#   python3 shop.py export <arquivo.fbx>
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, main, sparkle, star_pts  # noqa: E402,F401

R90 = (math.pi / 2, 0, 0)
SIGN_Z = 13.2       # centro da placa da loja
SIGN_Y = -3.2


def rounded_rect(w, h, r, n=4):
    pts = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n)
            pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return pts


def candy_shop(m):
    W, Dp, Hw = 16.0, 9.0, 8.0
    m.box("Wall", (W, Dp, Hw), (0, 0, Hw / 2), 0.4)
    m.box("Trim", (W + 0.3, Dp + 0.3, 0.8), (0, 0, 0.4), 0.2)
    # vitrine + moldura
    m.box("Window", (8.4, 0.3, 3.6), (-2.6, -Dp / 2 - 0.05, 3.4), 0.1)
    for zz in (1.5, 5.3):
        m.box("Trim", (9.0, 0.5, 0.35), (-2.6, -Dp / 2 - 0.15, zz), 0.12)
    for xx in (-7.0, -2.6, 1.8):
        m.box("Trim", (0.35, 0.5, 4.1), (xx, -Dp / 2 - 0.15, 3.4), 0.12)
    # porta em arco à direita
    arch = [(-1.3, 0), (1.3, 0)] + [(math.cos(a) * 1.3, 3.2 + math.sin(a) * 1.3) for a in [k / 8 * math.pi for k in range(9)]]
    m.plate("Door", arch, 0.4, (5.0, -Dp / 2 - 0.05, 0))
    m.ball("Gold", 0.3, (5.8, -Dp / 2 - 0.35, 2.2), 8, 5)
    m.cyl("Window", 0.6, 0.2, (5.0, -Dp / 2 - 0.3, 3.4), rot=R90, verts=12, bevel=0.04)
    # toldo listrado com borda de bolinhas
    n = 12
    seg = (W + 1.0) / n
    for i in range(n):
        x = -W / 2 - 0.5 + seg * (i + 0.5)
        role = "AwningA" if i % 2 == 0 else "AwningB"
        m.box(role, (seg + 0.02, 3.2, 0.25), (x, -Dp / 2 - 1.4, 6.55), 0.06, rot=(math.radians(-28), 0, 0))
        m.ball(role, (seg * 0.95, 0.4, 0.75), (x, -Dp / 2 - 2.8, 5.8), 8, 4)
    # telhado de glacê
    m.box("Roof", (W + 1.2, Dp + 1.2, 1.2), (0, 0, Hw + 0.6), 0.45)
    import random
    random.seed(3)
    m.bar("Icing", (-W / 2 - 0.6, -Dp / 2 - 0.62, Hw + 0.3), (W / 2 + 0.6, -Dp / 2 - 0.62, Hw + 0.3), 0.3, verts=6)
    for i in range(11):
        x = -W / 2 + 0.4 + i * (W - 0.8) / 10
        L = random.uniform(0.4, 1.0)
        m.bar("Icing", (x, -Dp / 2 - 0.62, Hw + 0.3), (x, -Dp / 2 - 0.62, Hw + 0.3 - L), 0.22, verts=5, caps=False)
        m.ball("Icing", 0.48, (x, -Dp / 2 - 0.62, Hw + 0.3 - L), 7, 4)
    # balcão com potes de doce
    m.box("Counter", (7.0, 1.8, 2.3), (-2.6, -Dp / 2 - 3.6, 1.15), 0.2)
    m.box("Trim", (7.4, 2.1, 0.3), (-2.6, -Dp / 2 - 3.6, 2.45), 0.1)
    for k, x in enumerate((-5.2, -3.4, -1.6, 0.2)):
        m.cyl("Glass", 0.55, 1.2, (x, -Dp / 2 - 3.6, 3.2), verts=10, bevel=0.15)
        m.cyl("Lid", 0.45, 0.25, (x, -Dp / 2 - 3.6, 3.9), verts=12, bevel=0.0)
        m.ico(("CandyA", "CandyB", "CandyC", "CandyA")[k], 0.38, (x, -Dp / 2 - 3.6, 3.0), sub=1)
    # placa grande no telhado
    bw, bh = 15.0, 4.8
    m.plate("SignBoard", rounded_rect(bw, bh, 1.0), 0.6, (0, SIGN_Y, SIGN_Z))
    frame = rounded_rect(bw + 0.4, bh + 0.4, 1.2, n=5)
    m.tube("SignFrame", [(x, SIGN_Y - 0.1, SIGN_Z + z) for x, z in frame], 0.35, verts=8, closed=True)
    for k in range(0, len(frame), 1):
        x, z = frame[k]
        m.ico("Bulb", 0.22, (x, SIGN_Y - 0.45, SIGN_Z + z), sub=1)
    for s in (-1, 1):  # postes de bengala segurando a placa
        x = s * 5.0
        for i in range(4):
            z0 = Hw + 1.2 + i * (SIGN_Z - bh / 2 - Hw - 1.2) / 4
            z1 = Hw + 1.2 + (i + 1) * (SIGN_Z - bh / 2 - Hw - 1.2) / 4
            m.bar("AwningA" if i % 2 else "AwningB", (x, SIGN_Y + 0.4, z0), (x, SIGN_Y + 0.4, z1 + 0.05), 0.35, verts=10)
    # pirulitão e bala gigante enfeitando a placa
    lx, lz = -bw / 2 - 0.4, SIGN_Z + 2.6
    m.bar("Stick", (lx, SIGN_Y + 0.3, Hw + 1.2), (lx, SIGN_Y + 0.3, lz - 1.5), 0.25, verts=8)
    m.cyl("CandyD", 2.0, 0.6, (lx, SIGN_Y + 0.3, lz), rot=R90, verts=24, bevel=0.15)
    pts = []
    for k in range(36):
        t = k / 35
        a = t * math.tau * 2.1
        r = 0.12 + 1.75 * t
        pts.append((lx + math.cos(a) * r, SIGN_Y + 0.3 - 0.31, lz + math.sin(a) * r))
    m.ribbon("Swirl", pts, 0.38)
    wx, wz = bw / 2 + 0.2, SIGN_Z + 2.4
    m.ball("CandyB", (2.6, 1.7, 1.7), (wx, SIGN_Y + 0.3, wz), 12, 8, rot=(0, -0.35, 0))
    for s in (-1, 1):
        m.bar("Trim", (wx + s * 1.1, SIGN_Y + 0.3, wz + s * 0.4), (wx + s * 2.0, SIGN_Y + 0.3, wz + s * 0.72), 0.2, verts=6, r2=0.8)
    for p in ((-bw / 2 + 2.0, SIGN_Y - 0.6, SIGN_Z + bh / 2 + 0.9), (bw / 2 - 3.5, SIGN_Y - 0.6, SIGN_Z + bh / 2 + 1.0)):
        sparkle(m, "Glow", p, 0.6)


def shop_text(label):
    def fn(m):
        m.text("Outline", label, 2.6, 0.5, (0, SIGN_Y - 0.25, SIGN_Z - 0.95), offset=0.12, bevel=0.0, fit=13.4)
        m.text("Text", label, 2.6, 0.5, (0, SIGN_Y - 0.55, SIGN_Z - 0.95), bevel=0.06, fit=13.0)
    return fn


def sell_pad(m):
    m.cyl("Pad", 4.0, 0.4, (0, 0, 0.2), verts=28, bevel=0.15)
    m.torus("Glow", 3.6, 0.18, (0, 0, 0.42), maj=32, mn=5)
    # moedinha/bala no meio
    m.ball("Icon", (2.4, 1.6, 0.4), (0, 0, 0.55), 12, 6)
    for s in (-1, 1):
        m.bar("Icon", (s * 1.0, 0, 0.55), (s * 2.0, 0, 0.55), 0.15, verts=6, r2=0.7)
    for k in range(3):  # setinhas apontando pro centro
        a = k / 3 * math.tau + math.pi / 2
        p = (math.cos(a) * 2.9, math.sin(a) * 2.9, 0.42)
        tri = [(0.5, 0), (-0.35, 0.45), (-0.35, -0.45)]
        m.prism("Glow", tri, 0.0, 0.12, bevel=0.03, loc=p, rot=(0, 0, a + math.pi))


# ------------------------------------------------------------ contador

DIGIT_SIZE = 6.0     # tamanho da fonte (o "0" fica com ~4.4 de altura)
CELL_DIGIT = 4.3
CELL_SEP = 1.9
BOARD_W, BOARD_H, BOARD_Z = 37.0, 9.0, 4.0   # placa: base em BOARD_Z
BASELINE_Z = BOARD_Z + 2.7
DIGIT_Y = -0.8


def digit_cells(text="1.000.000"):
    """Centro X de cada casa (o jogo usa isso pra montar o número)."""
    widths = [CELL_SEP if c in ".," else CELL_DIGIT for c in text]
    total = sum(widths)
    x = -total / 2
    out = []
    for c, w in zip(text, widths):
        out.append((c, round(x + w / 2, 3)))
        x += w
    return out


def glyph(ch, loc=(0, 0, 0)):
    def fn(m):
        x, y, z = loc
        m.text("Outline", ch, DIGIT_SIZE, 1.0, (x, y + 0.35, z - 0.35), offset=0.35, bevel=0.0)
        m.text("Digit", ch, DIGIT_SIZE, 1.0, (x, y - 0.1, z), bevel=0.12)
    return fn


def counter_board(m):
    m.plate("Panel", rounded_rect(BOARD_W, BOARD_H, 1.6), 1.0, (0, 0, BOARD_Z + BOARD_H / 2))
    frame = rounded_rect(BOARD_W + 0.6, BOARD_H + 0.6, 1.9, n=5)
    m.tube("Frame", [(x, -0.2, BOARD_Z + BOARD_H / 2 + z) for x, z in frame], 0.55, verts=8, closed=True)
    # lâmpadas espaçadas na moldura
    import bmesh  # noqa
    from mathutils import Vector
    pts = [Vector((x, 0, z)) for x, z in frame]
    L = sum((pts[i + 1] - pts[i]).length for i in range(len(pts) - 1)) + (pts[0] - pts[-1]).length
    n = 40
    step = L / n
    acc, i, cur = 0.0, 0, pts[0].copy()
    bulbs = []
    seq = pts[1:] + [pts[0]]
    target = 0.0
    walk = 0.0
    for a, b in zip([pts[0]] + seq[:-1], seq):
        seg = (b - a).length
        while target <= walk + seg and len(bulbs) < n:
            t = (target - walk) / seg
            bulbs.append(a + (b - a) * t)
            target += step
        walk += seg
    for p in bulbs:
        m.ico("Bulb", 0.32, (p.x, -0.75, BOARD_Z + BOARD_H / 2 + p.z), sub=1)
    for s in (-1, 1):  # pernas de bengala
        x = s * (BOARD_W / 2 - 4)
        for k in range(5):
            z0, z1 = k * BOARD_Z / 5, (k + 1) * BOARD_Z / 5 + 0.05
            m.bar("LegA" if k % 2 == 0 else "LegB", (x, 0.3, z0), (x, 0.3, z1), 0.6, verts=10)
        m.cyl("Base", 1.6, 0.5, (x, 0.3, 0.25), verts=16, bevel=0.15)
    # coroa de estrela no topo (meta!)
    m.prism("Gold", star_pts(2.0, 0.9), -0.3, 0.3, bevel=0.12, loc=(0, -0.1, BOARD_Z + BOARD_H + 1.6), rot=R90)
    m.ico("Glow", 0.35, (0, -0.5, BOARD_Z + BOARD_H + 1.6), sub=1)
    # trilhos dos marcos 1K, 10K, 100K, 1M: 4 bolinhas embaixo do número
    for k in range(4):
        m.cyl("Milestone", 0.5, 0.3, ((k - 1.5) * 2.2, -0.6, BOARD_Z + 0.9), rot=R90, verts=14, bevel=0.08)


def counter_preview(m):
    counter_board(m)
    for ch, x in digit_cells("1.000.000"):
        glyph(ch, (x, DIGIT_Y, BASELINE_Z))(m)


DIGITS = [(f"Digit_{c}", glyph(c)) for c in "0123456789"] + [("Digit_Dot", glyph(".")), ("Digit_Comma", glyph(","))]

BUILDERS = [
    ("CandyShop", candy_shop),
    ("ShopText_EN", shop_text("CANDY SHOP")),
    ("ShopText_PT", shop_text("LOJA DE DOCES")),
    ("SellPad", sell_pad),
    ("Counter_Board", counter_board),
] + DIGITS

DIG = {"Digit": (255, 255, 255), "Outline": (255, 70, 140)}
COLORS = {
    "*": {"Glow": (255, 236, 150), "Bulb": (255, 240, 170), "Gold": (255, 200, 50), **DIG},
    "CandyShop": {"Wall": (255, 196, 214), "Trim": (255, 255, 255), "Window": (170, 225, 255), "Door": (130, 80, 160),
                  "AwningA": (235, 55, 90), "AwningB": (255, 255, 255), "Roof": (255, 248, 238), "Icing": (255, 130, 180),
                  "Counter": (130, 80, 160), "Glass": (210, 240, 255), "Lid": (255, 120, 170), "CandyA": (255, 90, 140),
                  "CandyB": (90, 210, 255), "CandyC": (255, 210, 60), "CandyD": (255, 255, 255), "Swirl": (150, 90, 255),
                  "Stick": (250, 245, 235), "SignBoard": (110, 60, 160), "SignFrame": (255, 210, 60),
                  "Text": (255, 255, 255), "Outline": (235, 55, 90)},
    "SellPad": {"Pad": (110, 60, 160), "Icon": (255, 200, 50)},
    "Counter_Board": {"Panel": (70, 40, 110), "Frame": (255, 120, 180), "LegA": (255, 255, 255), "LegB": (235, 55, 90),
                      "Base": (110, 60, 160), "Milestone": (255, 200, 50)},
}


def _shop_preview(m):
    candy_shop(m)
    shop_text("CANDY SHOP")(m)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if args and args[0] == "render" and len(args) == 2:
        out = args[1]
        sys.argv = [sys.argv[0], "render", out]
        COLORS["Counter_1M"] = COLORS["Counter_Board"]
        main([("CandyShop", _shop_preview), ("SellPad", sell_pad)], COLORS, "shop",
             "Loja de doces  ·  placa com letreiro 3D (EN/PT) e tapete de venda", yaw=-22, gap=0.15,
             subtitle="ShopText_EN / ShopText_PT encaixam na placa (mesma origem da loja)")
        main([("Counter_1M", counter_preview)], COLORS, "counter", "Contador gigante rumo ao 1.000.000", yaw=-12,
             subtitle="Counter_Board + um modelo de dígito por casa (troca o modelo pra mudar o número)")
        main(DIGITS, COLORS, "digits", "Dígitos do contador  ·  0-9, ponto e vírgula", yaw=-15, gap=0.3,
             subtitle="Digit (frente) + Outline (contorno atrás) · origem no meio da linha de base")
    else:
        main(BUILDERS, COLORS, "shop", "Loja e contador")
