# Texturas de sujeira em camadas (1024x1024, RGBA, repetem sem emenda) pra pôr por cima das
# superfícies limpas: lama, poeira, musgo e graxa. O alfa é a "espessura" da sujeira (o jogo pode usar
# como Decal/Texture com Transparency, ou recortar por célula da grade conforme lava).
# Mais: duas pichações genéricas (só formas, sem palavras) e espuma de sabão pro jato.
#   python3 gen_textures.py [pasta]   (padrão: out/textures)   -> PNGs + folha LAC_textures.png na pasta out/
import os, sys
import numpy as np
import cv2
from scipy.ndimage import gaussian_filter

N = 1024
HERE = os.path.dirname(os.path.abspath(__file__))
OUTDIR = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "out", "textures")
rng = np.random.default_rng(11)


def noise(scale):
    n = rng.random((N, N))
    n = gaussian_filter(n, scale, mode="wrap")
    return (n - n.min()) / (n.max() - n.min())


def fbm(scales, weights):
    out = sum(w * noise(s) for s, w in zip(scales, weights))
    return out / sum(weights)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def colorize(t, stops):
    img = np.zeros((N, N, 3))
    for c in range(3):
        img[..., c] = np.interp(t, [p for p, _ in stops], [col[c] for _, col in stops])
    return img


def wrap_circles(mask, pts, radii, value=1.0):
    """Desenha discos repetindo nas bordas (emenda)."""
    for (x, y), r in zip(pts, radii):
        for dx in (-N, 0, N):
            for dy in (-N, 0, N):
                cx, cy = int(x + dx), int(y + dy)
                if -r <= cx < N + r and -r <= cy < N + r:
                    cv2.circle(mask, (cx, cy), int(r), value, -1, cv2.LINE_AA)


def save(name, rgb, alpha):
    os.makedirs(OUTDIR, exist_ok=True)
    rgba = np.dstack([np.clip(rgb, 0, 255), np.clip(alpha * 255, 0, 255)]).astype(np.uint8)
    cv2.imwrite(os.path.join(OUTDIR, f"{name}.png"), cv2.cvtColor(rgba, cv2.COLOR_RGBA2BGRA))
    print("ok", name, f"alfa médio {alpha.mean():.2f}")
    return rgba


def blur_wrap(a, s):
    return gaussian_filter(a, s, mode="wrap")


def mud():
    base = fbm([70, 25, 6], [0.55, 0.3, 0.15])
    a = smoothstep(0.42, 0.55, base)
    splat = np.zeros((N, N), np.float32)
    k = 260
    pts = rng.integers(0, N, (k, 2))
    wrap_circles(splat, pts, rng.integers(4, 22, k))
    # respingos em volta das manchas grandes
    big = rng.integers(0, N, (14, 2))
    wrap_circles(splat, big, rng.integers(40, 90, 14))
    for (x, y) in big:
        ang = rng.random(18) * 2 * np.pi
        d = rng.integers(70, 150, 18)
        wrap_circles(splat, [(x + np.cos(t) * r, y + np.sin(t) * r) for t, r in zip(ang, d)], rng.integers(4, 12, 18))
    splat = blur_wrap(splat, 1.5)
    a = np.clip(np.maximum(a, splat) * (0.75 + 0.25 * noise(3)), 0, 1)
    a = np.clip(a * 1.05, 0, 0.97)
    t = fbm([40, 8, 2], [0.5, 0.3, 0.2])
    rgb = colorize(t, [(0.0, (78, 52, 32)), (0.45, (110, 76, 46)), (0.8, (140, 102, 66)), (1.0, (160, 122, 84))])
    edge = np.clip(a - blur_wrap(a, 4), 0, 1)  # borda mais escura (lama secando)
    rgb *= (1 - 0.8 * edge[..., None])
    return save("dirt_mud", rgb, a)


def dust():
    base = fbm([120, 40, 10], [0.5, 0.3, 0.2])
    grain = noise(0.6)
    a = 0.25 + 0.55 * smoothstep(0.3, 0.7, base) + 0.15 * (grain - 0.5)
    # manchinhas mais claras (limpas) e acúmulo
    a = np.clip(a, 0.05, 0.85)
    t = 0.6 * base + 0.4 * grain
    rgb = colorize(t, [(0.0, (150, 140, 125)), (0.5, (178, 168, 150)), (1.0, (205, 196, 178))])
    return save("dirt_dust", rgb, a)


def moss():
    base = fbm([55, 18, 5], [0.5, 0.32, 0.18])
    clumps = smoothstep(0.5, 0.6, base)
    speck = (noise(1.2) > 0.72).astype(np.float32) * smoothstep(0.38, 0.5, base)
    a = np.clip(np.maximum(clumps, speck * 0.85), 0, 0.96)
    a = blur_wrap(a, 0.8)
    t = fbm([20, 4, 1], [0.4, 0.35, 0.25])
    rgb = colorize(t, [(0.0, (52, 92, 40)), (0.4, (78, 128, 52)), (0.75, (110, 158, 66)), (1.0, (150, 185, 85))])
    inner = smoothstep(0.55, 0.75, base)
    rgb = rgb * (0.8 + 0.25 * inner[..., None])
    return save("dirt_moss", rgb, a)


def grease():
    m = np.zeros((N, N), np.float32)
    k = 22
    pts = rng.integers(0, N, (k, 2))
    wrap_circles(m, pts, rng.integers(30, 85, k))
    small = rng.integers(0, N, (120, 2))
    wrap_circles(m, small, rng.integers(5, 18, 120))
    warp = fbm([30, 8], [0.7, 0.3])
    m = blur_wrap(m, 9) + 0.6 * (warp - 0.5)
    a = smoothstep(0.35, 0.5, m)
    ring = np.clip(smoothstep(0.3, 0.38, m) - smoothstep(0.42, 0.55, m), 0, 1)  # auréola de óleo
    a = np.clip(np.maximum(a * 0.95, ring * 0.6), 0, 0.97)
    t = fbm([25, 5], [0.6, 0.4])
    rgb = colorize(t, [(0.0, (22, 20, 22)), (0.5, (40, 34, 30)), (1.0, (62, 52, 40))])
    rgb = rgb + ring[..., None] * np.array([45, 40, 25])  # borda amarelada
    sheen = np.clip(noise(12) - 0.6, 0, 1) * 2.5 * smoothstep(0.5, 0.7, m)  # reflexo arco-íris fraco
    rgb = rgb + sheen[..., None] * np.array([40, 30, 70])
    return save("dirt_grease", rgb, a)


def foam():
    a = np.zeros((N, N), np.float32)
    k = 900
    pts = rng.integers(0, N, (k, 2))
    wrap_circles(a, pts, rng.integers(6, 30, k))
    a = blur_wrap(a, 2.5)
    a = np.clip(a * (0.65 + 0.35 * fbm([40, 10], [0.6, 0.4])), 0, 0.95)
    rgb = np.ones((N, N, 3)) * np.array([240, 248, 255])
    rgb = rgb - (1 - a)[..., None] * np.array([30, 15, 0])
    return save("soap_foam", rgb, a)


def graffiti(name, seed, palette):
    r = np.random.default_rng(seed)
    img = np.zeros((N, N, 3), np.float32)
    a = np.zeros((N, N), np.float32)

    def blob(cx, cy, rx, ry, col, wob=0.25):
        ang = np.linspace(0, 2 * np.pi, 40, endpoint=False)
        ph = r.random(3) * 6
        rr = 1 + wob * (0.5 * np.sin(3 * ang + ph[0]) + 0.3 * np.sin(5 * ang + ph[1]) + 0.2 * np.sin(7 * ang + ph[2]))
        p = np.stack([cx + np.cos(ang) * rx * rr, cy + np.sin(ang) * ry * rr], 1).astype(np.int32)
        cv2.fillPoly(img, [p], col, cv2.LINE_AA)
        cv2.fillPoly(a, [p], 1.0, cv2.LINE_AA)
        cv2.polylines(img, [p], True, (30, 30, 40), 10, cv2.LINE_AA)
        cv2.polylines(a, [p], True, 1.0, 10, cv2.LINE_AA)
        for _ in range(r.integers(2, 5)):  # escorridos
            x = int(cx + r.uniform(-0.7, 0.7) * rx)
            y0 = int(cy + ry * 0.6)
            h = int(r.integers(60, 200))
            cv2.line(img, (x, y0), (x, y0 + h), col, 12, cv2.LINE_AA)
            cv2.line(a, (x, y0), (x, y0 + h), 1.0, 12, cv2.LINE_AA)
            cv2.circle(img, (x, y0 + h), 11, col, -1, cv2.LINE_AA)
            cv2.circle(a, (x, y0 + h), 11, 1.0, -1, cv2.LINE_AA)

    def star(cx, cy, R, col, rot):
        ang = rot + np.arange(10) * np.pi / 5 - np.pi / 2
        rr = np.where(np.arange(10) % 2 == 0, R, R * 0.45)
        p = np.stack([cx + np.cos(ang) * rr, cy + np.sin(ang) * rr], 1).astype(np.int32)
        cv2.fillPoly(img, [p], col, cv2.LINE_AA)
        cv2.fillPoly(a, [p], 1.0, cv2.LINE_AA)
        cv2.polylines(img, [p], True, (30, 30, 40), 8, cv2.LINE_AA)

    def swirl(cx, cy, R, col):
        t = np.linspace(0, 3.4 * np.pi, 120)
        rr = R * t / t.max()
        p = np.stack([cx + np.cos(t) * rr, cy + np.sin(t) * rr * 0.8], 1).astype(np.int32)
        cv2.polylines(img, [p], False, col, 16, cv2.LINE_AA)
        cv2.polylines(a, [p], False, 1.0, 16, cv2.LINE_AA)

    blob(330, 420, 260, 170, palette[0])
    blob(700, 560, 230, 150, palette[1])
    star(300, 420, 120, palette[2], 0.2)
    swirl(720, 540, 120, palette[3])
    for _ in range(40):  # respingos de spray
        x, y = r.integers(80, N - 80, 2)
        rad = int(r.integers(3, 9))
        cv2.circle(img, (int(x), int(y)), rad, palette[int(r.integers(0, 4))], -1, cv2.LINE_AA)
        cv2.circle(a, (int(x), int(y)), rad, 1.0, -1, cv2.LINE_AA)
    a = np.clip(a, 0, 1) * 0.95
    return save(name, img, a)


def preview(textures):
    """Folha de prévia: cada textura repetida 2x2 por cima de um concreto limpo."""
    from PIL import Image, ImageDraw, ImageFont
    tile = 360
    labels = list(textures.keys())
    cols = 4
    rows = (len(labels) + cols - 1) // cols
    W, H = 1600, 70 + rows * (tile + 50)
    sheet = Image.new("RGB", (W, H), (0xE7, 0xEC, 0xF5))
    dr = ImageDraw.Draw(sheet)
    try:
        ft = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Black.otf", 30)
        f = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Bold.otf", 17)
    except Exception:
        ft = f = ImageFont.load_default()
    dr.text((22, 16), "Texturas de sujeira (1024, RGBA, sem emenda) sobre superfície limpa", font=ft, fill=(36, 44, 66))
    yy, xx = np.mgrid[0:tile, 0:tile]
    clean = np.dstack([np.full((tile, tile), c, np.uint8) for c in (222, 226, 232)])
    clean[(yy % 90 < 3) | (xx % 90 < 3)] = (200, 205, 214)  # rejunte
    for i, name in enumerate(labels):
        rgba = textures[name]
        small = cv2.resize(rgba, (tile // 2, tile // 2), interpolation=cv2.INTER_AREA)
        tiled = np.tile(small, (2, 2, 1)).astype(np.float32)
        al = tiled[..., 3:4] / 255
        comp = clean * (1 - al) + tiled[..., :3] * al
        im = Image.fromarray(comp.astype(np.uint8))
        x0 = 20 + (i % cols) * (tile + 30)
        y0 = 70 + (i // cols) * (tile + 50)
        sheet.paste(im, (x0, y0))
        dr.text((x0, y0 + tile + 8), name, font=f, fill=(44, 52, 76))
    out = os.path.join(os.path.dirname(OUTDIR.rstrip("/")), "LAC_textures.png")
    sheet.save(out)
    print("sheet", out)


if __name__ == "__main__":
    tex = {}
    tex["dirt_mud"] = mud()
    tex["dirt_dust"] = dust()
    tex["dirt_moss"] = moss()
    tex["dirt_grease"] = grease()
    tex["soap_foam"] = foam()
    tex["graffiti_a"] = graffiti("graffiti_a", 5, [(255, 80, 160), (60, 200, 255), (255, 220, 60), (130, 230, 70)])
    tex["graffiti_b"] = graffiti("graffiti_b", 9, [(255, 140, 40), (170, 100, 255), (80, 240, 200), (255, 80, 90)])
    preview(tex)
