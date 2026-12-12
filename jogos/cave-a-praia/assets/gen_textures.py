# Texturas estilizadas das camadas de terreno do Cave a Praia (1024x1024, repetem sem emenda).
# Ruído em várias escalas com borda "wrap" + pedrinhas/rachaduras desenhadas nos 9 deslocamentos.
#   python3 gen_textures.py [pasta]   (padrão: out/textures)
# Saída: sand_light, sand_wet, clay, stone, ice, volcanic, regolith (.png) + _sheet.png (prévia 2x2 de cada).
import os, sys
import numpy as np, cv2
from scipy.ndimage import gaussian_filter

N = 1024
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "textures")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)
yy, xx = np.mgrid[0:N, 0:N]


def noise(scale):
    n = rng.random((N, N))
    n = gaussian_filter(n, scale, mode="wrap")
    return (n - n.min()) / (n.max() - n.min())


def fbm(scales, weights):
    out = sum(w * noise(s) for s, w in zip(scales, weights))
    return out / sum(weights)


def colorize(t, stops):
    img = np.zeros((N, N, 3))
    for c in range(3):
        img[..., c] = np.interp(t, [p for p, _ in stops], [col[c] for _, col in stops])
    return img


def wrapped(fn):
    for dx in (-N, 0, N):
        for dy in (-N, 0, N):
            fn(dx, dy)


def dots(img, count, rmin, rmax, colors, probs=None):
    for _ in range(count):
        x, y = rng.integers(0, N, 2)
        r = int(rng.integers(rmin, rmax + 1))
        col = colors[rng.choice(len(colors), p=probs)]
        if x - r - 2 < 0 or y - r - 2 < 0 or x + r + 2 >= N or y + r + 2 >= N:
            wrapped(lambda dx, dy: cv2.circle(img, (int(x + dx), int(y + dy)), r, col, -1, cv2.LINE_AA))
        else:
            cv2.circle(img, (int(x), int(y)), r, col, -1, cv2.LINE_AA)


def cracks(img, count, lmin, lmax, color, thick=2, wobble=0.6, seg=6):
    for _ in range(count):
        x, y = rng.random(2) * N
        a = rng.random() * 6.28
        pts = [(x, y)]
        for _ in range(seg):
            a += rng.normal(0, wobble)
            ln = rng.uniform(lmin, lmax) / seg
            x, y = x + np.cos(a) * ln, y + np.sin(a) * ln
            pts.append((x, y))
        arr = np.array(pts)
        wrapped(lambda dx, dy: cv2.polylines(img, [np.int32(arr + (dx, dy))], False, color, thick, cv2.LINE_AA))


def save(name, img):
    img = np.clip(img, 0, 255).astype(np.uint8)
    cv2.imwrite(os.path.join(OUT, f"{name}.png"), cv2.cvtColor(img, cv2.COLOR_RGB2BGR))
    print("ok", name)
    return img


made = {}

# ---- areia clara (praia seca): ondinhas de vento + grãozinhos
t = fbm([150, 50, 12], [0.5, 0.3, 0.2])
ripple = 0.5 + 0.5 * np.sin(yy / N * 2 * np.pi * 12 + np.sin(xx / N * 2 * np.pi * 2) * 2.0)
t = 0.72 * t + 0.28 * ripple
img = colorize(t, [(0.2, (228, 200, 140)), (0.55, (244, 218, 160)), (0.9, (254, 236, 190))])
dots(img, 2500, 1, 2, [(214, 182, 122), (255, 246, 214)], [0.6, 0.4])
made["sand_light"] = save("sand_light", cv2.GaussianBlur(img, (3, 3), 0))

# ---- areia molhada: mais escura, lisa, com poças/brilho e conchinhas
t = fbm([120, 40, 10], [0.55, 0.3, 0.15])
img = colorize(t, [(0.2, (170, 140, 98)), (0.55, (190, 158, 112)), (0.85, (206, 176, 128))])
wet = noise(60)
img = img * (1 - 0.18 * (wet > 0.62)[..., None]) + np.array([170, 200, 215]) * 0.18 * (wet > 0.62)[..., None]
dots(img, 160, 3, 6, [(240, 220, 205), (250, 190, 180), (230, 230, 236)])
made["sand_wet"] = save("sand_wet", cv2.GaussianBlur(img, (3, 3), 0))

# ---- argila: laranja-tijolo com estratos horizontais e torrões
t = fbm([90, 30, 8], [0.5, 0.3, 0.2])
strata = 0.5 + 0.5 * np.sin(yy / N * 2 * np.pi * 6 + 2.0 * np.sin(xx / N * 2 * np.pi * 1) + noise(40) * 2)
t = 0.6 * t + 0.4 * strata
img = colorize(t, [(0.15, (168, 92, 58)), (0.5, (196, 116, 72)), (0.85, (218, 142, 92))])
dots(img, 900, 3, 7, [(150, 80, 50), (226, 160, 110)], [0.5, 0.5])
made["clay"] = save("clay", cv2.GaussianBlur(img, (3, 3), 0))

# ---- pedra: cinza-azulado com lajes e rachaduras
t = fbm([60, 20, 6], [0.45, 0.35, 0.2])
img = colorize(t, [(0.25, (118, 122, 138)), (0.55, (150, 154, 168)), (0.85, (184, 188, 200))])
cracks(img, 140, 60, 160, (92, 94, 108), 3)
cracks(img, 260, 20, 60, (104, 106, 120), 2)
dots(img, 500, 2, 4, [(196, 200, 212), (110, 112, 126)])
made["stone"] = save("stone", cv2.GaussianBlur(img, (3, 3), 0))

# ---- gelo: azul claro com rachaduras brancas e bolhas
t = fbm([110, 35, 9], [0.5, 0.3, 0.2])
img = colorize(t, [(0.2, (150, 205, 240)), (0.55, (182, 226, 252)), (0.9, (226, 246, 255))])
cracks(img, 90, 120, 300, (240, 252, 255), 3, wobble=0.35)
cracks(img, 200, 30, 80, (205, 238, 255), 2)
dots(img, 400, 2, 5, [(240, 250, 255), (130, 190, 235)], [0.7, 0.3])
made["ice"] = save("ice", cv2.GaussianBlur(img, (3, 3), 0))

# ---- rocha vulcânica: quase preta, poros e veios de lava
t = fbm([70, 22, 6], [0.45, 0.35, 0.2])
img = colorize(t, [(0.2, (40, 34, 40)), (0.55, (62, 54, 60)), (0.85, (88, 76, 82))])
lava = np.zeros((N, N, 3))
cracks(lava, 70, 80, 220, (255, 120, 30), 4, wobble=0.5)
glow = cv2.GaussianBlur(lava, (0, 0), 6)
img = np.maximum(img, glow * 0.8)
img = np.maximum(img, lava)
dots(img, 1600, 1, 3, [(24, 20, 24), (100, 88, 92)], [0.7, 0.3])
made["volcanic"] = save("volcanic", cv2.GaussianBlur(img, (3, 3), 0))

# ---- regolito lunar: cinza claro com crateras (anel claro + miolo escuro)
t = fbm([100, 30, 8], [0.5, 0.3, 0.2])
img = colorize(t, [(0.2, (150, 150, 162)), (0.55, (178, 178, 190)), (0.9, (204, 204, 214))])
for _ in range(120):
    x, y = rng.integers(0, N, 2)
    r = int(rng.choice([6, 9, 14, 22, 34], p=[0.35, 0.3, 0.2, 0.1, 0.05]))
    def crater(dx, dy, x=x, y=y, r=r):
        cv2.circle(img, (int(x + dx), int(y + dy)), r + max(2, r // 5), (214, 214, 224), -1, cv2.LINE_AA)
        cv2.circle(img, (int(x + dx), int(y + dy)), r, (132, 132, 146), -1, cv2.LINE_AA)
        cv2.circle(img, (int(x + dx - r // 4), int(y + dy - r // 4)), max(1, int(r * 0.7)), (150, 150, 164), -1, cv2.LINE_AA)
    wrapped(crater)
dots(img, 1500, 1, 2, [(120, 120, 132), (220, 220, 230)])
made["regolith"] = save("regolith", cv2.GaussianBlur(img, (3, 3), 0))

# ---- folha de prévia: cada textura repetida 2x2 (mostra que não tem emenda), com nome
from PIL import Image, ImageDraw, ImageFont
names = list(made)
cell = 384
sheet = Image.new("RGB", (cell * 4 + 50, 80 + 2 * (cell + 40)), (0xEE, 0xF0, 0xF5))
dr = ImageDraw.Draw(sheet)
try:
    ft = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Black.otf", 30)
    f = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Bold.otf", 19)
except Exception:
    ft = f = ImageFont.load_default()
dr.text((24, 20), "Texturas das camadas  ·  1024x1024, repetidas 2x2 pra mostrar a emenda", font=ft, fill=(36, 44, 66))
for i, nm in enumerate(names):
    tile = np.tile(made[nm], (2, 2, 1))
    im = Image.fromarray(tile).resize((cell, cell), Image.LANCZOS)
    r, c = divmod(i, 4)
    x, y = 10 + c * (cell + 10), 80 + r * (cell + 40)
    sheet.paste(im, (x, y))
    tw = dr.textlength(nm, font=f)
    dr.text((x + (cell - tw) / 2, y + cell + 8), nm, font=f, fill=(40, 48, 72))
sheet.save(os.path.join(OUT, "_sheet.png"))
print("sheet", os.path.join(OUT, "_sheet.png"))
