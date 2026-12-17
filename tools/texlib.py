"""Shared helpers for procedural texture generation (PIL + numpy)."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = os.path.join(ROOT, "game", "assets", "fonts")
OUT_DIR = os.path.join(ROOT, "game", "assets", "textures")
os.makedirs(OUT_DIR, exist_ok=True)

_rng = np.random.default_rng(1994)


def font(name, size):
    return ImageFont.truetype(os.path.join(FONT_DIR, name + ".ttf"), size)


def rng():
    return _rng


# ---------------------------------------------------------------- noise
def fft_noise(size, beta=2.0, seed=None, aspect=(1.0, 1.0)):
    """Tileable 1/f^beta noise in [0,1]. aspect stretches frequencies (x, y)."""
    r = np.random.default_rng(seed) if seed is not None else _rng
    h, w = (size, size) if isinstance(size, int) else size
    white = r.standard_normal((h, w))
    fy = np.fft.fftfreq(h)[:, None] * aspect[1]
    fx = np.fft.fftfreq(w)[None, :] * aspect[0]
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    spec = np.fft.fft2(white) / (f ** (beta / 2.0))
    spec[0, 0] = 0
    n = np.real(np.fft.ifft2(spec))
    n = (n - n.min()) / (n.max() - n.min() + 1e-9)
    return n


def to_img(arr):
    """float array (h,w) or (h,w,3) in 0..1 -> PIL image"""
    a = np.clip(arr, 0, 1)
    a = (a * 255 + 0.5).astype(np.uint8)
    return Image.fromarray(a)


def colorize(t, c0, c1):
    """lerp between two RGB tuples (0..255) by t (h,w) -> (h,w,3) float"""
    c0 = np.array(c0, dtype=np.float32) / 255.0
    c1 = np.array(c1, dtype=np.float32) / 255.0
    return c0[None, None, :] * (1 - t[..., None]) + c1[None, None, :] * t[..., None]


def gradient_map(t, stops):
    """stops: list of (pos, (r,g,b)) sorted"""
    out = np.zeros(t.shape + (3,), dtype=np.float32)
    pos = [s[0] for s in stops]
    cols = [np.array(s[1], dtype=np.float32) / 255.0 for s in stops]
    for ch in range(3):
        out[..., ch] = np.interp(t, pos, [c[ch] for c in cols])
    return out


def normal_from_height(h, strength=2.0):
    """height (h,w) 0..1 -> OpenGL-style normal map PIL image (tileable gradients)."""
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * strength
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    nx, ny, nz = -dx, dy, np.ones_like(h)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / ln, ny / ln, nz / ln], axis=-1)
    return to_img(n * 0.5 + 0.5)


def save(img, name):
    p = os.path.join(OUT_DIR, name + ".png")
    if img.mode not in ("RGB", "RGBA", "L"):
        img = img.convert("RGB")
    img.save(p, optimize=True)
    return p


def paper(size, base=(239, 228, 204), age=0.5, seed=None):
    """aged paper background"""
    w, h = size
    n1 = fft_noise((h, w), 2.4, seed)
    n2 = fft_noise((h, w), 1.0, None if seed is None else seed + 1)
    t = 0.5 + (n1 - 0.5) * 0.35 * age + (n2 - 0.5) * 0.10
    col = colorize(np.clip(t, 0, 1), tuple(int(c * 0.86) for c in base), tuple(min(255, int(c * 1.06)) for c in base))
    # vignette / edge darkening
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.maximum(np.abs(xx / w - 0.5), np.abs(yy / h - 0.5)) * 2
    vig = 1 - age * 0.22 * np.clip((d - 0.7) / 0.3, 0, 1) ** 2
    col *= vig[..., None]
    return to_img(col).convert("RGBA")


def grime(img, amount=0.12, seed=None):
    """multiply image by soft noise to break up flatness"""
    w, h = img.size
    n = fft_noise((h, w), 1.8, seed)
    m = 1 - amount * (1 - n)
    a = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0 * m[..., None]
    out = to_img(a)
    if img.mode == "RGBA":
        out.putalpha(img.getchannel("A"))
    return out


def text_center(draw, xy, text, fnt, fill, anchor="mm", **kw):
    draw.text(xy, text, font=fnt, fill=fill, anchor=anchor, **kw)


def fit_font(name, text, max_w, start=200, min_size=8):
    s = start
    while s > min_size:
        f = font(name, s)
        if f.getlength(text) <= max_w:
            return f
        s -= 2
    return font(name, min_size)


def halftone_dots(draw, box, color, step=10, r=2):
    x0, y0, x1, y1 = box
    for y in range(y0, y1, step):
        for x in range(x0 + (step // 2 if (y // step) % 2 else 0), x1, step):
            draw.ellipse((x - r, y - r, x + r, y + r), fill=color)


def rough_from_value(v, size):
    return Image.new("L", size, int(v * 255))
