"""3. sürüm eşyalarının dokuları: karpuz, matruşka, zekâ küpü, tuğla, konserve, gazoz, ekmek."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from texlib import fft_noise, to_img, normal_from_height, save, font, grime, gradient_map

rng = np.random.default_rng(77)


def karpuz():
    # kabuk: u = çevre; dalgalı koyu şeritler
    h, w = 256, 1024
    n = fft_noise((h, w), 2.0, 11)
    yy, xx = np.mgrid[0:h, 0:w]
    u = xx / w * 11 + (n - 0.5) * 1.1
    s = np.abs((u % 1) - 0.5) * 2
    jag = fft_noise((h, w), 1.2, 12)
    t = np.clip((s + (jag - 0.5) * 0.7 - 0.42) * 6, 0, 1)
    a = np.array([22, 66, 26]) / 255.0
    b = np.array([112, 160, 74]) / 255.0
    c = a * (1 - t[..., None]) + b * t[..., None]
    save(to_img(c * (0.9 + 0.2 * fft_noise((h, w), 1.0, 13))[..., None]), "melon_rind")
    # kesit: kırmızı et, beyaz-yeşil kenar, çekirdekler
    S = 512
    yy, xx = np.mgrid[0:S, 0:S]
    r = np.hypot(xx - S / 2, yy - S / 2) / (S / 2)
    f = fft_noise(S, 1.6, 14)
    col = gradient_map(r + (f - 0.5) * 0.03, [(0, (238, 74, 66)), (0.6, (226, 44, 48)), (0.82, (232, 84, 78)), (0.88, (244, 206, 176)),
                                              (0.93, (226, 236, 190)), (0.965, (96, 146, 66)), (1.0, (26, 72, 30))])
    col *= (0.86 + 0.24 * fft_noise(S, 1.0, 15))[..., None]
    im = to_img(col)
    d = ImageDraw.Draw(im)
    for ring, k in ((0.42, 9), (0.62, 15), (0.72, 11)):
        for i in range(k):
            a = i / k * 2 * np.pi + rng.uniform(-0.15, 0.15)
            q = ring + rng.uniform(-0.05, 0.05)
            x, y = S / 2 + np.cos(a) * q * S / 2, S / 2 + np.sin(a) * q * S / 2
            dx, dy = np.cos(a) * 7, np.sin(a) * 7
            nx, ny = -np.sin(a) * 4, np.cos(a) * 4
            d.polygon([(x - dx, y - dy), (x + nx, y + ny), (x + dx, y + dy), (x - nx, y - ny)], fill=(34, 18, 14))
            d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(34, 18, 14))
    save(im.filter(ImageFilter.GaussianBlur(0.7)), "melon_flesh")


def matruska():
    # u=0.5 ön yüz (lathe açı kaydırması ile); v=0 taban
    w, h = 1024, 768
    im = Image.new("RGB", (w, h), (190, 34, 44))
    d = ImageDraw.Draw(im)
    Y = lambda v: h * (1 - v)
    d.rectangle((0, Y(0.10), w, h), fill=(24, 62, 96))
    for i in range(24):
        x = (i + 0.5) * w / 24
        d.ellipse((x - 9, Y(0.05) - 9, x + 9, Y(0.05) + 9), fill=(246, 200, 70))
    d.rectangle((0, Y(0.105), w, Y(0.09)), fill=(246, 200, 70))
    # önlük
    d.ellipse((w * .30, Y(0.56), w * .70, Y(0.10)), fill=(250, 240, 214))
    def flower(x, y, r, c):
        for k in range(6):
            a = k / 6 * 2 * np.pi
            d.ellipse((x + np.cos(a) * r - r * .62, y + np.sin(a) * r - r * .62, x + np.cos(a) * r + r * .62, y + np.sin(a) * r + r * .62), fill=c)
        d.ellipse((x - r * .55, y - r * .55, x + r * .55, y + r * .55), fill=(246, 200, 70))
    for a, b in ((-60, 0), (40, 24), (-10, -60)):
        d.ellipse((w * .5 + a - 34, Y(.32) + b + 22, w * .5 + a + 6, Y(.32) + b + 46), fill=(58, 128, 72))
    flower(w * .5 - 48, Y(.34), 26, (210, 44, 60)); flower(w * .5 + 46, Y(.31), 24, (42, 104, 176)); flower(w * .5 + 2, Y(.23), 22, (232, 120, 150))
    # başörtüsü
    d.rectangle((0, 0, w, Y(0.60)), fill=(242, 184, 48))
    for i in range(16):
        for j in range(4):
            x = (i + (j % 2) * .5) * w / 16; y = 24 + j * 72
            d.ellipse((x - 11, y - 11, x + 11, y + 11), fill=(200, 40, 48))
    d.rectangle((0, Y(0.605), w, Y(0.585)), fill=(200, 40, 48))
    # yüz
    cx, cy = w * .5, Y(.755)
    d.ellipse((cx - 112, cy - 92, cx + 112, cy + 92), fill=(250, 222, 192))
    d.pieslice((cx - 112, cy - 92, cx + 112, cy + 92), 200, 340, fill=(96, 52, 26))
    d.ellipse((cx - 92, cy - 48, cx + 92, cy + 92), fill=(250, 222, 192))
    for s in (-1, 1):
        d.ellipse((cx + s * 36 - 11, cy - 12, cx + s * 36 + 11, cy + 14), fill=(38, 28, 26))
        d.ellipse((cx + s * 36 - 6, cy - 8, cx + s * 36 + 1, cy - 1), fill=(255, 255, 255))
        d.arc((cx + s * 36 - 20, cy - 36, cx + s * 36 + 20, cy - 12), 200, 340, fill=(96, 52, 26), width=5)
        d.ellipse((cx + s * 62 - 19, cy + 18, cx + s * 62 + 19, cy + 50), fill=(244, 160, 142))
    d.arc((cx - 24, cy + 22, cx + 24, cy + 54), 15, 165, fill=(190, 36, 44), width=8)
    save(im.filter(ImageFilter.GaussianBlur(0.8)), "matruska")


def zeka_kupu():
    pal = [(200, 34, 40), (28, 92, 190), (40, 158, 80), (248, 206, 36), (240, 120, 28), (246, 246, 242)]
    for f in range(6):
        S = 256
        im = Image.new("RGB", (S, S), (18, 18, 20))
        d = ImageDraw.Draw(im)
        for i in range(3):
            for j in range(3):
                c = pal[f] if (i, j) == (1, 1) else pal[rng.integers(0, 6)]
                x, y = i * S / 3, j * S / 3
                d.rounded_rectangle((x + 6, y + 6, x + S / 3 - 6, y + S / 3 - 6), 13, fill=c)
        save(im, f"cube_{f}")


def tugla():
    w, h = 512, 256
    a = fft_noise((h, w), 1.5, 31); b = fft_noise((h, w), .7, 32)
    c = gradient_map(np.clip(a * .7 + b * .3, 0, 1), [(0, (112, 44, 28)), (.5, (166, 74, 48)), (1, (198, 112, 78))])
    im = to_img(c)
    d = ImageDraw.Draw(im)
    for _ in range(170):
        x, y = rng.uniform(0, w), rng.uniform(0, h); r = rng.uniform(.6, 2.6)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(80, 34, 24) if rng.random() < .7 else (214, 170, 140))
    save(im, "brick_albedo")
    hgt = np.asarray(im.convert("L"), dtype=np.float64) / 255
    save(normal_from_height(hgt * .5 + b * .5, 3.0), "brick_normal")


def konserve():
    w, h = 1024, 512
    im = Image.new("RGB", (w, h), (186, 30, 34)); d = ImageDraw.Draw(im)
    d.rectangle((0, 0, w, 54), fill=(244, 232, 204)); d.rectangle((0, h - 54, w, h), fill=(244, 232, 204))
    d.rectangle((0, 54, w, 64), fill=(212, 160, 52)); d.rectangle((0, h - 64, w, h - 54), fill=(212, 160, 52))
    for ox in (0, w // 2):
        cx = ox + w // 4
        d.text((cx, 150), "TARLA", font=font("Alfa_Slab_One", 96), fill=(250, 240, 214), anchor="mm")
        d.text((cx, 226), "DOMATES SALÇASI", font=font("Oswald_600", 44), fill=(248, 208, 90), anchor="mm")
        for k in (-88, 0, 88):
            y = 338
            d.ellipse((cx + k - 52, y - 46, cx + k + 52, y + 46), fill=(226, 58, 40))
            d.ellipse((cx + k - 30, y - 30, cx + k - 8, y - 14), fill=(250, 170, 150))
            for q in range(5):
                an = q / 5 * 2 * np.pi - 1.57
                d.line((cx + k, y - 40, cx + k + np.cos(an) * 24, y - 40 + np.sin(an) * 13), fill=(52, 120, 48), width=8)
        d.text((cx, 420), "830 g", font=font("Rubik_800", 34), fill=(250, 240, 214), anchor="mm")
    save(grime(im, .1, 41), "label_can")


def gazoz():
    w, h = 1024, 256
    im = Image.new("RGB", (w, h), (250, 244, 224)); d = ImageDraw.Draw(im)
    d.rectangle((0, 0, w, 26), fill=(18, 108, 78)); d.rectangle((0, h - 26, w, h), fill=(18, 108, 78))
    for cx in (w // 4, 3 * w // 4):
        d.text((cx, 112), "ŞIPIR", font=font("Alfa_Slab_One", 104), fill=(206, 40, 44), anchor="mm")
        d.text((cx, 194), "SADE GAZOZ", font=font("Oswald_600", 40), fill=(18, 108, 78), anchor="mm")
    save(grime(im, .08, 42), "label_gazoz")


def ekmek():
    w, h = 512, 512
    a = fft_noise((h, w), 2.2, 51); b = fft_noise((h, w), 1.0, 52)
    t = np.clip(a * .75 + b * .25, 0, 1)
    c = gradient_map(t, [(0, (120, 62, 22)), (.45, (182, 110, 46)), (.75, (214, 150, 78)), (1, (240, 206, 150))])
    save(to_img(c), "bread_albedo")
    save(normal_from_height(t, 5.0), "bread_normal")


for f in (karpuz, matruska, zeka_kupu, tugla, konserve, gazoz, ekmek):
    f()
print("ok")
