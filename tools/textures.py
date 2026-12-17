"""Generate every texture for Dengesiz. Run: python3 tools/textures.py"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps
from texlib import (fft_noise, to_img, colorize, gradient_map, normal_from_height, save, paper,
                    grime, font, fit_font, halftone_dots, rng)

RED = (196, 48, 38)
CREAM = (244, 234, 212)
INK = (40, 32, 28)
NAVY = (34, 58, 94)
GOLD = (214, 160, 52)
GREEN = (46, 110, 72)


# =============================================================== surfaces
def wood(name, size=1024, light=(186, 128, 78), dark=(110, 64, 34), rings=26, seed=1, rough=0.55):
    h = w = size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    warp = fft_noise((h, w), 3.0, seed, aspect=(6.0, 1.0))
    warp2 = fft_noise((h, w), 2.0, seed + 7, aspect=(12.0, 1.0))
    v = (yy / h) * rings + warp * 6.0 + warp2 * 1.5
    grain = (np.sin(v * math.pi * 2) * 0.5 + 0.5) ** 2.2
    fine = fft_noise((h, w), 1.2, seed + 3, aspect=(30.0, 1.0))
    t = np.clip(grain * 0.55 + fine * 0.45, 0, 1)
    # knots
    for _ in range(2):
        cx, cy = rng().uniform(0.15, 0.85) * w, rng().uniform(0.15, 0.85) * h
        d = np.sqrt(((xx - cx) / 2.6) ** 2 + (yy - cy) ** 2)
        t = np.clip(t + 0.55 * np.exp(-(d / 14.0) ** 2) + 0.18 * (np.sin(d / 3.0) * 0.5 + 0.5) * np.exp(-(d / 40) ** 2), 0, 1)
    col = colorize(t, light, dark)
    save(to_img(col), name + "_albedo")
    save(to_img(np.clip(rough + (t - 0.5) * 0.25, 0, 1)), name + "_rough")
    save(normal_from_height(grain * 0.6 + fine * 0.4, 1.6), name + "_normal")


def plaster(name="wall_plaster", size=1024):
    n = fft_noise(size, 2.2, 11)
    m = fft_noise(size, 1.1, 12)
    t = np.clip(n * 0.7 + m * 0.3, 0, 1)
    col = colorize(t, (214, 196, 168), (236, 222, 196))
    save(to_img(col), name + "_albedo")
    save(normal_from_height(n * 0.5 + m * 0.5, 3.0), name + "_normal")


def tiles(name="wall_tiles", size=1024, cols=4, rows=8, color=(236, 230, 214), grout=(170, 160, 142)):
    """subway tiles, tileable. (cols x rows) bricks per texture."""
    h = w = size
    img = Image.new("RGB", (w, h), grout)
    hm = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(img)
    dh = ImageDraw.Draw(hm)
    tw, th = w / cols, h / rows
    g = 5
    for r in range(rows):
        off = (tw / 2) if r % 2 else 0
        for c in range(-1, cols + 1):
            x0 = c * tw + off + g / 2
            y0 = r * th + g / 2
            jitter = rng().uniform(-8, 8)
            cc = tuple(int(min(255, max(0, v + jitter))) for v in color)
            d.rounded_rectangle((x0, y0, x0 + tw - g, y0 + th - g), radius=6, fill=cc)
            dh.rounded_rectangle((x0, y0, x0 + tw - g, y0 + th - g), radius=10, fill=255)
    hm = hm.filter(ImageFilter.GaussianBlur(3))
    noise = fft_noise(size, 2.6, 21)
    a = np.asarray(img).astype(np.float32) / 255 * (0.94 + 0.06 * noise[..., None])
    save(to_img(a), name + "_albedo")
    hh = np.asarray(hm).astype(np.float32) / 255
    save(normal_from_height(hh * 0.9 + noise * 0.05, 3.5), name + "_normal")
    rough = 0.12 + (1 - hh) * 0.75
    save(to_img(rough), name + "_rough")


def brushed_steel(name="steel", size=512):
    n = fft_noise(size, 1.0, 31, aspect=(60.0, 1.0))
    m = fft_noise(size, 2.0, 32)
    t = np.clip(n * 0.6 + m * 0.4, 0, 1)
    save(to_img(colorize(t, (168, 170, 174), (214, 216, 220))), name + "_albedo")
    save(to_img(0.22 + t * 0.18), name + "_rough")
    save(normal_from_height(n, 0.8), name + "_normal")


def hammered_copper(name="copper", size=512):
    h = w = size
    img = np.zeros((h, w), np.float32)
    for _ in range(420):
        cx, cy, r = int(rng().uniform(0, w)), int(rng().uniform(0, h)), rng().uniform(10, 22)
        R = int(r) + 1
        yy, xx = np.mgrid[-R:R + 1, -R:R + 1].astype(np.float32)
        dimple = np.clip(1 - (xx * xx + yy * yy) / (r * r), 0, 1) ** 2 * 0.5
        iy = (np.arange(cy - R, cy + R + 1) % h)[:, None]
        ix = (np.arange(cx - R, cx + R + 1) % w)[None, :]
        img[iy, ix] += dimple
    img = (img - img.min()) / (img.max() - img.min())
    n = fft_noise(size, 2.0, 41)
    save(to_img(gradient_map(np.clip(img * 0.5 + n * 0.5, 0, 1), [(0, (150, 70, 38)), (0.5, (196, 110, 62)), (1, (226, 150, 96))])), name + "_albedo")
    save(normal_from_height(img, 2.2), name + "_normal")
    save(to_img(0.25 + n * 0.2), name + "_rough")


def felt(name, color, size=512, seed=51):
    n = fft_noise(size, 0.6, seed)
    m = fft_noise(size, 2.0, seed + 1)
    t = np.clip(n * 0.5 + m * 0.5, 0, 1)
    c0 = tuple(int(c * 0.82) for c in color)
    c1 = tuple(min(255, int(c * 1.08)) for c in color)
    save(to_img(colorize(t, c0, c1)), name + "_albedo")
    save(normal_from_height(n, 0.9), name + "_normal")


def marble(name="marble", size=1024):
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / size
    n = fft_noise(size, 2.6, 61)
    v = np.abs(np.sin((xx * 3 + yy * 2 + n * 4.0) * math.pi))
    veins = np.clip(1 - v, 0, 1) ** 9
    fine = fft_noise(size, 1.6, 62)
    t = np.clip(veins * 0.8 + fine * 0.15, 0, 1)
    save(to_img(colorize(t, (238, 236, 232), (120, 118, 122))), name + "_albedo")
    save(to_img(0.12 + fine * 0.08), name + "_rough")


def travertine(name="travertine", size=1024):
    n = fft_noise(size, 2.2, 71, aspect=(5.0, 1.0))
    pits = (fft_noise(size, 0.4, 72) > 0.80).astype(np.float32)
    t = np.clip(n * 0.85 + pits * 0.3, 0, 1)
    save(to_img(colorize(t, (222, 204, 176), (176, 150, 116))), name + "_albedo")
    save(normal_from_height(n * 0.3 - pits * 0.6, 3.0), name + "_normal")


def rubber_tread(name="tire", size=512):
    h = w = size
    img = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(img)
    for i in range(24):
        x = i * w / 24
        d.polygon([(x, 0), (x + 10, 0), (x + 22, h / 2), (x + 10, h), (x, h), (x + 12, h / 2)], fill=255)
    d.rectangle((0, h * 0.47, w, h * 0.53), fill=0)
    hm = np.asarray(img.filter(ImageFilter.GaussianBlur(2))).astype(np.float32) / 255
    save(to_img(colorize(fft_noise(size, 1.5, 81) * 0.3 + hm * 0.2, (22, 22, 24), (52, 52, 56))), name + "_albedo")
    save(normal_from_height(hm, 4.0), name + "_normal")


def perforated(name="perforated", size=512, color=(52, 56, 62)):
    img = Image.new("RGBA", (size, size), color + (255,))
    d = ImageDraw.Draw(img)
    step = size // 16
    for y in range(step // 2, size, step):
        for x in range(step // 2 + ((y // step) % 2) * step // 2, size + step, step):
            d.ellipse((x - 9, y - 9, x + 9, y + 9), fill=(0, 0, 0, 0))
    save(img, name + "_albedo")


# =============================================================== labels / prints
def olive_tin():
    w, h = 1024, 1024
    img = Image.new("RGB", (w, h), (226, 206, 120))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w, h), fill=(32, 92, 60))
    d.rectangle((40, 40, w - 40, h - 40), outline=GOLD, width=10)
    d.rectangle((62, 62, w - 62, h - 62), outline=GOLD, width=3)
    # olive branch
    for i in range(7):
        a = -0.5 + i * 0.17
        x, y = 512 + 300 * math.cos(a + 3.6) * 0.3 + i * 34 - 110, 300 - i * 6
        d.ellipse((x - 34, y - 13, x + 34, y + 13), fill=(120, 160, 70))
        d.ellipse((x - 8, y + 18, x + 16, y + 48), fill=(48, 40, 30))
    d.line((380, 300, 650, 270), fill=(90, 70, 40), width=6)
    d.text((512, 150), "AYVALIK", font=font("Alfa_Slab_One", 120), fill=GOLD, anchor="mm")
    d.rounded_rectangle((110, 420, 914, 650), radius=30, fill=(244, 230, 190))
    d.text((512, 480), "NATÜREL SIZMA", font=font("Oswald_600", 80), fill=(32, 92, 60), anchor="mm")
    d.text((512, 585), "ZEYTİNYAĞI", font=font("Alfa_Slab_One", 108), fill=RED, anchor="mm")
    d.text((512, 770), "5 LT", font=font("Archivo_Black", 150), fill=GOLD, anchor="mm")
    d.text((512, 910), "Erken Hasat · Soğuk Sıkım · 1994'ten beri", font=font("Rubik_500", 38), fill=(244, 230, 190), anchor="mm")
    save(grime(img, 0.14, 101), "label_olive_tin")


def motor_oil():
    w, h = 1024, 512
    img = Image.new("RGB", (w, h), (232, 180, 30))
    d = ImageDraw.Draw(img)
    d.polygon([(0, 300), (w, 180), (w, 260), (0, 380)], fill=(28, 28, 30))
    d.text((w / 2, 120), "MOTOYAĞ", font=font("Archivo_Black", 140), fill=(28, 28, 30), anchor="mm")
    d.text((w / 2, 300), "20W-50", font=font("Bebas_Neue", 110), fill=(232, 180, 30), anchor="mm")
    d.text((w / 2, 440), "MİNERAL MOTOR YAĞI · 1 LİTRE", font=font("Oswald_600", 44), fill=(28, 28, 30), anchor="mm")
    save(grime(img, 0.16, 102), "label_motor_oil")


def spray_paint():
    w, h = 1024, 512
    img = Image.new("RGB", (w, h), (30, 30, 34))
    d = ImageDraw.Draw(img)
    for i in range(10):
        x = rng().uniform(0, w)
        d.ellipse((x - 80, 120 + i * 10, x + 80, 300 + i * 6), fill=(214 - i * 4, 40, 34))
    img = img.filter(ImageFilter.GaussianBlur(10))
    d = ImageDraw.Draw(img)
    d.text((w / 2, 210), "BOYAMAX", font=font("Archivo_Black", 150), fill=(250, 246, 236), anchor="mm")
    d.text((w / 2, 360), "SPREY BOYA · ATEŞ KIRMIZISI", font=font("Oswald_600", 52), fill=(250, 210, 60), anchor="mm")
    d.text((w / 2, 450), "400 ml", font=font("Rubik_800", 46), fill=(250, 246, 236), anchor="mm")
    save(img, "label_spray")


def book():
    # cover (front), spine and page edge in one 1024x1024 atlas area each saved separately
    w, h = 768, 1024
    img = paper((w, h), (176, 56, 44), age=0.6, seed=111)
    d = ImageDraw.Draw(img)
    d.rectangle((40, 40, w - 40, h - 40), outline=(236, 206, 140), width=6)
    d.text((w / 2, 300), "SABIR", font=font("Alfa_Slab_One", 150), fill=(244, 226, 180), anchor="mm")
    d.text((w / 2, 450), "TAŞI", font=font("Alfa_Slab_One", 150), fill=(244, 226, 180), anchor="mm")
    d.line((200, 560, 568, 560), fill=(236, 206, 140), width=4)
    d.text((w / 2, 630), "roman", font=font("Pacifico", 70), fill=(244, 226, 180), anchor="mm")
    d.text((w / 2, 900), "NERMİN DENGE", font=font("Oswald_600", 52), fill=(244, 226, 180), anchor="mm")
    save(img.convert("RGB"), "book_cover")
    sp = paper((256, 1024), (164, 50, 40), age=0.7, seed=112)
    d = ImageDraw.Draw(sp)
    for y in (80, 944):
        d.rectangle((0, y, 256, y + 14), fill=(236, 206, 140))
    tmp = Image.new("RGBA", (700, 200), (0, 0, 0, 0))
    ImageDraw.Draw(tmp).text((350, 100), "SABIR TAŞI", font=font("Alfa_Slab_One", 110), fill=(244, 226, 180), anchor="mm")
    tmp = tmp.rotate(90, expand=True)
    sp.alpha_composite(tmp, (28, 162))
    save(sp.convert("RGB"), "book_spine")
    pg = Image.new("RGB", (512, 128), (236, 226, 204))
    d = ImageDraw.Draw(pg)
    for y in range(0, 128, 2):
        c = 214 + int(rng().uniform(-14, 10))
        d.line((0, y, 512, y), fill=(c, c - 8, c - 26))
    save(pg, "book_pages")


def folder():
    w, h = 384, 1024
    img = Image.new("RGB", (w, h), (36, 84, 156))
    n = fft_noise((h, w), 1.0, 121)
    a = np.asarray(img).astype(np.float32) / 255 * (0.88 + 0.12 * n[..., None])
    img = to_img(a)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((60, 120, w - 60, 520), radius=12, fill=(246, 242, 230))
    d.text((w / 2, 200), "FATURA", font=font("Bebas_Neue", 96), fill=INK, anchor="mm")
    d.text((w / 2, 300), "2026", font=font("Special_Elite", 80), fill=(40, 70, 150), anchor="mm")
    for i in range(4):
        d.line((90, 370 + i * 34, w - 90, 370 + i * 34), fill=(170, 170, 170), width=2)
    d.ellipse((w / 2 - 50, 760, w / 2 + 50, 860), fill=(20, 40, 80))
    d.ellipse((w / 2 - 38, 772, w / 2 + 38, 848), fill=(150, 150, 156))
    save(img, "folder_spine")
    side = Image.new("RGB", (512, 512), (36, 84, 156))
    a = np.asarray(side).astype(np.float32) / 255 * (0.9 + 0.1 * fft_noise(512, 1.0, 122)[..., None])
    save(to_img(a), "folder_side")


def letter_cubes():
    letters = ["D", "E", "N", "G", "Ş", "Ç"]
    cols = [(226, 64, 52), (40, 120, 206), (240, 180, 40), (54, 160, 96), (140, 80, 190), (240, 120, 40)]
    for i, (L, c) in enumerate(zip(letters, cols)):
        img = Image.new("RGB", (256, 256), (236, 214, 170))
        d = ImageDraw.Draw(img)
        d.rounded_rectangle((14, 14, 242, 242), radius=18, outline=c, width=12)
        d.text((128, 136), L, font=font("Alfa_Slab_One", 170), fill=c, anchor="mm")
        save(grime(img, 0.1, 130 + i), f"letter_{i}")


def dice():
    pips = {1: [(0.5, 0.5)], 2: [(0.27, 0.27), (0.73, 0.73)], 3: [(0.25, 0.25), (0.5, 0.5), (0.75, 0.75)],
            4: [(0.27, 0.27), (0.73, 0.27), (0.27, 0.73), (0.73, 0.73)],
            5: [(0.25, 0.25), (0.75, 0.25), (0.5, 0.5), (0.25, 0.75), (0.75, 0.75)],
            6: [(0.27, 0.22), (0.73, 0.22), (0.27, 0.5), (0.73, 0.5), (0.27, 0.78), (0.73, 0.78)]}
    for k, ps in pips.items():
        img = Image.new("RGB", (256, 256), (246, 240, 226))
        d = ImageDraw.Draw(img)
        for x, y in ps:
            r = 26 if k != 1 else 34
            col = (190, 30, 30) if k in (1, 4) else (24, 24, 28)
            d.ellipse((x * 256 - r, y * 256 - r, x * 256 + r, y * 256 + r), fill=col)
        save(img, f"dice_{k}")


def radio_front():
    w, h = 1024, 640
    img = Image.new("RGB", (w, h), (232, 222, 200))
    d = ImageDraw.Draw(img)
    # speaker grille cloth
    d.rounded_rectangle((50, 60, 560, 580), radius=40, fill=(176, 150, 110))
    for y in range(70, 575, 8):
        d.line((60, y, 550, y), fill=(150, 124, 86), width=3)
    for x in range(60, 550, 8):
        d.line((x, 70, x, 570), fill=(160, 134, 96), width=1)
    # dial window
    d.rounded_rectangle((610, 70, 980, 260), radius=20, fill=(240, 214, 150), outline=(120, 90, 50), width=6)
    for i in range(11):
        x = 640 + i * 31
        d.line((x, 200, x, 230 if i % 2 else 240), fill=INK, width=3)
    for i, s in enumerate(["88", "92", "96", "100", "104", "108"]):
        d.text((645 + i * 62, 170), s, font=font("Oswald_600", 30), fill=INK, anchor="mm")
    d.line((760, 90, 760, 250), fill=RED, width=5)
    d.text((795, 115), "DENGE FM", font=font("Bebas_Neue", 44), fill=RED, anchor="mm")
    # knobs drawn as rings (geometry adds 3D knobs)
    for cx in (700, 890):
        d.ellipse((cx - 70, 340, cx + 70, 480), fill=(120, 90, 50))
        d.ellipse((cx - 56, 354, cx + 56, 466), fill=(210, 176, 110))
    d.text((795, 540), "TRANZİSTÖRLÜ · 1974", font=font("Oswald_600", 34), fill=(120, 90, 50), anchor="mm")
    save(grime(img, 0.12, 141), "radio_front")


def truck_cargo():
    w, h = 1024, 512
    img = Image.new("RGB", (w, h), (196, 150, 74))
    a = np.asarray(img).astype(np.float32) / 255 * (0.9 + 0.1 * fft_noise((h, w), 1.0, 151, aspect=(1, 10))[..., None])
    img = to_img(a)
    d = ImageDraw.Draw(img)
    for x in range(0, w, 128):
        d.line((x, 0, x, h), fill=(150, 108, 50), width=6)
    d.rounded_rectangle((180, 120, 844, 392), radius=26, fill=(244, 232, 200), outline=(130, 40, 32), width=8)
    d.text((512, 210), "Nº 34", font=font("Alfa_Slab_One", 120), fill=(130, 40, 32), anchor="mm")
    d.text((512, 330), "DENGE NAKLİYAT", font=font("Oswald_600", 62), fill=INK, anchor="mm")
    save(grime(img, 0.12, 152), "truck_cargo")


def mug_print():
    w, h = 1024, 512
    img = Image.new("RGB", (w, h), (248, 244, 236))
    d = ImageDraw.Draw(img)
    d.text((w * 0.30, 230), "DENGESİZ", font=font("Alfa_Slab_One", 92), fill=RED, anchor="mm")
    d.text((w * 0.30, 330), "ama mutlu", font=font("Pacifico", 54), fill=NAVY, anchor="mm")
    # little tower icon on other side
    x0 = w * 0.75
    for i, (bw, c) in enumerate([(150, NAVY), (110, RED), (130, GOLD), (80, GREEN)]):
        d.rounded_rectangle((x0 - bw / 2 + (i % 2) * 14 - 7, 390 - i * 62, x0 + bw / 2 + (i % 2) * 14 - 7, 440 - i * 62), radius=8, fill=c)
    save(img, "mug_print")


def tea_saucer():
    # radial pattern for saucer top (planar UV)
    s = 1024
    img = Image.new("RGB", (s, s), (250, 248, 244))
    d = ImageDraw.Draw(img)
    c = s / 2
    d.ellipse((c - 500, c - 500, c + 500, c + 500), outline=(196, 150, 60), width=22)
    d.ellipse((c - 455, c - 455, c + 455, c + 455), outline=(170, 30, 40), width=14)
    for i in range(12):
        a = i / 12 * math.tau
        x, y = c + math.cos(a) * 390, c + math.sin(a) * 390
        # tulip motif
        d.ellipse((x - 26, y - 26, x + 26, y + 26), fill=(170, 30, 40))
        d.ellipse((x - 12, y - 34, x + 12, y - 6), fill=(196, 150, 60))
    d.ellipse((c - 250, c - 250, c + 250, c + 250), outline=(196, 150, 60), width=8)
    save(img, "saucer_top")


def clock_face():
    s = 512
    img = Image.new("RGB", (s, s), (246, 238, 220))
    d = ImageDraw.Draw(img)
    c = s / 2
    for i in range(60):
        a = i / 60 * math.tau
        r0 = 210 if i % 5 else 190
        d.line((c + math.cos(a) * r0, c + math.sin(a) * r0, c + math.cos(a) * 225, c + math.sin(a) * 225), fill=INK, width=6 if i % 5 == 0 else 2)
    for n in range(1, 13):
        a = n / 12 * math.tau - math.pi / 2
        d.text((c + math.cos(a) * 160, c + math.sin(a) * 160), str(n), font=font("Oswald_600", 46), fill=INK, anchor="mm")
    d.text((c, c + 70), "DENGE", font=font("Bebas_Neue", 34), fill=RED, anchor="mm")
    # hands 10:10
    for ang, L, wd in ((-math.pi / 2 - math.tau * (50 / 60), 120, 10), (-math.pi / 2 + math.tau * (10 / 60), 170, 6)):
        d.line((c, c, c + math.cos(ang) * L, c + math.sin(ang) * L), fill=INK, width=wd)
    d.ellipse((c - 12, c - 12, c + 12, c + 12), fill=RED)
    save(img, "clock_face")


def weight_label():
    img = Image.new("RGB", (512, 512), (58, 58, 62))
    n = fft_noise(512, 2.0, 161)
    a = np.asarray(img).astype(np.float32) / 255 * (0.75 + 0.35 * n[..., None])
    img = to_img(a)
    d = ImageDraw.Draw(img)
    d.text((256, 256), "5 KG", font=font("Archivo_Black", 150), fill=(96, 96, 100), anchor="mm")
    save(img, "weight_side")
    h = np.asarray(Image.new("L", (512, 512), 0)).copy()
    hm = Image.new("L", (512, 512), 0)
    ImageDraw.Draw(hm).text((256, 256), "5 KG", font=font("Archivo_Black", 150), fill=255, anchor="mm")
    hm = np.asarray(hm.filter(ImageFilter.GaussianBlur(2))).astype(np.float32) / 255
    save(normal_from_height(hm * 0.8 + n * 0.3, 3.0), "weight_side_normal")


def eraser():
    img = Image.new("RGB", (512, 256), (250, 250, 248))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 512, 128), fill=(48, 110, 200))
    d.text((256, 64), "SINAV", font=font("Archivo_Black", 70), fill=(250, 250, 248), anchor="mm")
    d.text((256, 190), "yumuşak silgi · 1 adet", font=font("Rubik_500", 34), fill=(48, 110, 200), anchor="mm")
    save(img, "eraser_sleeve")


def tape_roll():
    img = Image.new("RGB", (512, 128), (196, 160, 104))
    d = ImageDraw.Draw(img)
    for x in range(0, 512, 4):
        c = 180 + int(rng().uniform(-10, 12))
        d.line((x, 0, x, 128), fill=(c, int(c * 0.82), int(c * 0.55)))
    save(img, "tape_side")


def toolbox_label():
    img = Image.new("RGB", (1024, 512), (196, 40, 34))
    n = fft_noise((512, 1024), 2.0, 171)
    a = np.asarray(img).astype(np.float32) / 255 * (0.85 + 0.18 * n[..., None])
    img = to_img(a)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((330, 180, 694, 330), radius=16, fill=(232, 228, 220))
    d.text((512, 255), "USTA", font=font("Archivo_Black", 96), fill=(40, 40, 44), anchor="mm")
    save(img, "toolbox_side")


def jar_lid():
    s = 512
    img = Image.new("RGB", (s, s), (250, 248, 240))
    d = ImageDraw.Draw(img)
    st = 32
    for y in range(0, s, st):
        for x in range(0, s, st):
            if (x // st + y // st) % 2 == 0:
                d.rectangle((x, y, x + st, y + st), fill=(214, 64, 58))
            elif (y // st) % 2 == 0:
                d.rectangle((x, y, x + st, y + st), fill=(236, 168, 160))
    save(img, "jar_lid")


def ball_texture():
    w, h = 1024, 512
    img = Image.new("RGB", (w, h), (226, 106, 38))
    n = fft_noise((h, w), 0.4, 181)
    a = np.asarray(img).astype(np.float32) / 255 * (0.86 + 0.18 * n[..., None])
    img = to_img(a)
    d = ImageDraw.Draw(img)
    d.line((0, h / 2, w, h / 2), fill=(30, 24, 20), width=8)
    for x in (w * 0.25, w * 0.75):
        d.line((x, 0, x, h), fill=(30, 24, 20), width=8)
    for cx in (0, w / 2, w):
        d.arc((cx - 200, -60, cx + 200, h + 60), 0, 360, fill=(30, 24, 20), width=8)
    save(img, "ball_basket")


def slipper_strap():
    img = Image.new("RGB", (512, 256), (40, 150, 200))
    d = ImageDraw.Draw(img)
    for i in range(6):
        d.text((40 + i * 90, 128), "✿", font=font("Rubik_800", 60), fill=(250, 250, 250), anchor="mm") if False else d.ellipse((30 + i * 88, 100, 80 + i * 88, 150), fill=(250, 220, 70))
    save(img, "slipper_strap")


# =============================================================== wall decor
def poster_cay():
    w, h = 768, 1024
    img = paper((w, h), (238, 222, 188), age=0.9, seed=201)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w, 300), fill=(180, 44, 36))
    halftone_dots(d, (0, 0, w, 300), (160, 36, 30), 14, 3)
    d.text((w / 2, 110), "TAZE DEMLİ", font=font("Oswald_600", 66), fill=(244, 228, 190), anchor="mm")
    d.text((w / 2, 220), "ÇAY OCAĞI", font=font("Alfa_Slab_One", 110), fill=(250, 214, 120), anchor="mm")
    # tea glass illustration (ince belli)
    cx, top = w / 2, 360
    glass = [(cx - 95, top), (cx + 95, top), (cx + 60, top + 190), (cx + 92, top + 370), (cx - 92, top + 370), (cx - 60, top + 190)]
    d.polygon(glass, fill=(214, 232, 236), outline=(60, 50, 40), width=5)
    tea = [(cx - 88, top + 40), (cx + 88, top + 40), (cx + 60, top + 190), (cx + 86, top + 360), (cx - 86, top + 360), (cx - 60, top + 190)]
    d.polygon(tea, fill=(168, 52, 22))
    d.polygon([(cx - 70, top + 60), (cx - 50, top + 60), (cx - 40, top + 180), (cx - 56, top + 180)], fill=(214, 110, 60))
    d.ellipse((cx - 190, top + 360, cx + 190, top + 420), fill=(250, 244, 232), outline=(60, 50, 40), width=5)
    d.ellipse((cx - 140, top + 372, cx + 140, top + 408), outline=(196, 150, 60), width=5)
    for i in range(3):  # steam
        x = cx - 40 + i * 40
        d.arc((x - 20, top - 120, x + 20, top - 60), 90, 270, fill=(120, 100, 80), width=5)
        d.arc((x - 20, top - 70, x + 20, top - 10), 270, 90, fill=(120, 100, 80), width=5)
    d.text((w / 2, 850), "Her saat başı · 5 kuruş", font=font("Special_Elite", 42), fill=INK, anchor="mm")
    d.text((w / 2, 930), "KIRAATHANE · EST. 1958", font=font("Oswald_600", 40), fill=(180, 44, 36), anchor="mm")
    save(grime(img, 0.18, 202).convert("RGB"), "poster_cay")


def poster_konser():
    w, h = 768, 1024
    img = paper((w, h), (236, 224, 196), age=1.0, seed=211)
    d = ImageDraw.Draw(img)
    d.rectangle((40, 40, w - 40, 680), fill=(222, 92, 62))
    halftone_dots(d, (40, 40, w - 40, 680), (206, 76, 50), 12, 3)
    d.text((w / 2, 120), "THE", font=font("Oswald_600", 50), fill=(250, 240, 220), anchor="mm")
    d.text((w / 2, 220), "DENGESİZLER", font=fit_font("Alfa_Slab_One", "DENGESİZLER", w - 120, 130), fill=(250, 240, 220), anchor="mm")
    # speaker stack
    for i, (bw, bh) in enumerate([(220, 150), (180, 130), (140, 110)]):
        y = 620 - sum(b[1] for b in [(220, 150), (180, 130), (140, 110)][:i + 1]) + 0
        x0 = w / 2 - bw / 2 + (i - 1) * 12
        d.rectangle((x0, y, x0 + bw, y + bh), fill=(40, 34, 30))
        r = bh * 0.32
        d.ellipse((x0 + bw / 2 - r, y + bh / 2 - r, x0 + bw / 2 + r, y + bh / 2 + r), fill=(110, 96, 86))
        d.ellipse((x0 + bw / 2 - r / 3, y + bh / 2 - r / 3, x0 + bw / 2 + r / 3, y + bh / 2 + r / 3), fill=(40, 34, 30))
    d.text((w / 2, 760), "YERÇEKİMİ TURNESİ '94", font=fit_font("Archivo_Black", "YERÇEKİMİ TURNESİ '94", w - 100, 70), fill=INK, anchor="mm")
    d.text((w / 2, 840), "Konuk: Sallantı Kardeşler", font=font("Special_Elite", 38), fill=INK, anchor="mm")
    d.text((w / 2, 910), "CUMARTESİ 20:00 · KIRAATHANE SAHNESİ", font=font("Oswald_600", 34), fill=(200, 60, 40), anchor="mm")
    save(grime(img, 0.2, 212).convert("RGB"), "poster_konser")


def calendar():
    w, h = 512, 720
    img = Image.new("RGB", (w, h), (250, 248, 242))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w, 150), fill=(150, 30, 30))
    d.text((w / 2, 50), "GÜNLÜK TAKVİM", font=font("Oswald_600", 44), fill=(250, 230, 200), anchor="mm")
    d.text((w / 2, 112), "2026", font=font("Bebas_Neue", 60), fill=(250, 230, 200), anchor="mm")
    d.text((w / 2, 210), "ARALIK", font=font("Archivo_Black", 64), fill=INK, anchor="mm")
    d.text((w / 2, 400), "15", font=font("Alfa_Slab_One", 260), fill=(190, 30, 30), anchor="mm")
    d.text((w / 2, 570), "SALI", font=font("Archivo_Black", 64), fill=INK, anchor="mm")
    d.text((w / 2, 650), "\"Sabreden derviş muradına ermiş.\"", font=font("Special_Elite", 24), fill=(90, 80, 70), anchor="mm")
    save(grime(img, 0.1, 221), "calendar")


def plate():
    w, h = 1024, 220
    img = Image.new("RGB", (w, h), (246, 246, 242))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((4, 4, w - 4, h - 4), radius=18, outline=(20, 20, 20), width=8)
    d.rectangle((12, 12, 120, h - 12), fill=(28, 72, 170))
    d.text((66, 150), "TR", font=font("Archivo_Black", 52), fill=(250, 250, 250), anchor="mm")
    d.text((570, 118), "34 DNG 1994", font=fit_font("Archivo_Black", "34 DNG 1994", 820, 150), fill=(20, 20, 22), anchor="mm")
    save(grime(img, 0.15, 231), "plate")


def pennant():
    w, h = 1024, 384
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(0, 0), (w, h / 2), (0, h)], fill=(40, 96, 84, 255))
    d.rectangle((0, 0, 60, h), fill=(236, 226, 200, 255))
    d.text((380, h / 2), "DENGE", font=font("Alfa_Slab_One", 110), fill=(244, 232, 200, 255), anchor="mm")
    save(img, "pennant")


def sticker_logo():
    w, h = 512, 384
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((8, 8, w - 8, h - 8), radius=26, fill=(250, 244, 230, 255), outline=(196, 48, 38, 255), width=12)
    d.text((w / 2, 150), "DENGESİZ", font=font("Alfa_Slab_One", 82), fill=(196, 48, 38, 255), anchor="mm")
    d.text((w / 2, 255), "KULE SİMÜLATÖRÜ", font=font("Oswald_600", 42), fill=INK + (255,), anchor="mm")
    save(img, "sticker_logo")
    img = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((10, 10, 374, 374), fill=(248, 240, 222, 255), outline=(196, 48, 38, 255), width=10)
    d.text((192, 120), "DİKKAT", font=font("Archivo_Black", 70), fill=(196, 48, 38, 255), anchor="mm")
    d.text((192, 230), "KIRILIR", font=font("Archivo_Black", 70), fill=INK + (255,), anchor="mm")
    d.text((192, 320), "üstüne koyma", font=font("Special_Elite", 34), fill=INK + (255,), anchor="mm")
    save(img, "sticker_kirilir")


def tally():
    w, h = 384, 384
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for row in range(3):
        for g in range(2):
            x0, y0 = 30 + g * 170, 40 + row * 110
            for i in range(4):
                d.line((x0 + i * 26, y0, x0 + i * 26 + 4, y0 + 80), fill=(60, 52, 46, 230), width=7)
            d.line((x0 - 14, y0 + 60, x0 + 100, y0 + 18), fill=(60, 52, 46, 230), width=7)
    save(img, "tally")


def main():
    wood("wood_walnut", light=(150, 98, 60), dark=(84, 50, 30), rings=22, seed=1, rough=0.48)
    wood("wood_pine", light=(222, 174, 112), dark=(176, 118, 64), rings=30, seed=5, rough=0.6)
    wood("wood_beech", light=(230, 196, 150), dark=(196, 150, 100), rings=40, seed=9, rough=0.6)
    plaster()
    tiles()
    brushed_steel()
    hammered_copper()
    felt("felt_green", (40, 110, 70))
    felt("felt_brown", (120, 76, 48), seed=55)
    marble()
    travertine()
    rubber_tread()
    perforated()
    olive_tin(); motor_oil(); spray_paint(); book(); folder(); letter_cubes(); dice()
    radio_front(); truck_cargo(); mug_print(); tea_saucer(); clock_face(); weight_label()
    eraser(); tape_roll(); toolbox_label(); jar_lid(); ball_texture(); slipper_strap()
    poster_cay(); poster_konser(); calendar(); plate(); pennant(); sticker_logo(); tally()
    print("textures done")


if __name__ == "__main__":
    main()
