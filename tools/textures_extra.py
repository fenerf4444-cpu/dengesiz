"""Ek dokular: peluş kumaş (minky/fur) ve pencere ışık maskesi (cookie)."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from texlib import fft_noise, to_img, normal_from_height, save

S = 512
# --- peluş tüyü: çok sayıda kısa lif (yönü bölgesel olarak dalgalanan), ince taneli yükseklik
rng = np.random.default_rng(5)
h = np.zeros((S, S))
flow = fft_noise(S, 3.0, seed=2) * np.pi * 2
img = Image.new("L", (S, S), 0)
d = ImageDraw.Draw(img)
for _ in range(26000):
    x, y = rng.uniform(0, S, 2)
    a = flow[int(y), int(x)] + rng.normal(0, 0.35)
    L = rng.uniform(3, 7)
    v = int(rng.uniform(90, 255))
    for ox in (-S, 0, S):
        for oy in (-S, 0, S):
            d.line([(x + ox, y + oy), (x + ox + np.cos(a) * L, y + oy + np.sin(a) * L)], fill=v, width=1)
fib = np.asarray(img.filter(ImageFilter.GaussianBlur(0.6)), dtype=np.float64) / 255.0
clump = fft_noise(S, 2.2, seed=9)
height = fib * 0.7 + clump * 0.3
save(normal_from_height(height, 3.5), "plush_normal")
alb = 0.78 + 0.22 * (fib * 0.6 + clump * 0.4)  # tüy uçları açık, dipler koyu
save(to_img(np.clip(alb, 0, 1)), "plush_albedo")

# --- pencere ışık maskesi: 2x3 cam bölmeli pencere, yumuşak kenarlı, perde dalgası
W = 512
c = Image.new("L", (W, W), 0)
d = ImageDraw.Draw(c)
x0, y0, x1, y1 = 70, 40, 442, 472
bar = 16
cols, rows = 2, 3
for i in range(cols):
    for j in range(rows):
        px0 = x0 + i * (x1 - x0) / cols + bar / 2
        px1 = x0 + (i + 1) * (x1 - x0) / cols - bar / 2
        py0 = y0 + j * (y1 - y0) / rows + bar / 2
        py1 = y0 + (j + 1) * (y1 - y0) / rows - bar / 2
        d.rectangle([px0, py0, px1, py1], fill=255)
arr = np.asarray(c.filter(ImageFilter.GaussianBlur(5)), dtype=np.float64) / 255.0
# saksı bitkisi gölgesi (alt köşe) ve tül perdenin yumuşak dokusu
leaf = Image.new("L", (W, W), 0)
ld = ImageDraw.Draw(leaf)
for k in range(9):
    a = -2.4 + k * 0.33
    cx, cy = 120 + np.cos(a) * 70, 470 + np.sin(a) * 120
    ld.ellipse([cx - 26, cy - 11, cx + 26, cy + 11], fill=255)
    ld.line([(120, 470), (cx, cy)], fill=255, width=4)
leafa = np.asarray(leaf.filter(ImageFilter.GaussianBlur(7)), dtype=np.float64) / 255.0
tulle = 0.86 + 0.14 * fft_noise(W, 2.0, seed=4, aspect=(1, 12))
arr = arr * (1 - leafa * 0.85) * tulle
save(to_img(np.clip(arr, 0, 1)), "window_cookie")
print("ok")
