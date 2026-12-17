"""13 original plush mini dolls for Dengesiz (Blender/bpy). Z up, front faces -Y.
Fabric materials are named PLUSH_* -> Godot gives them a triplanar fur texture + sheen.
Each function returns a list of objects and registers colliders (Godot coords) in the shared dict."""
import math
import random
from blender_lib import mat, srgb, lathe, sphere, torus, box


def P(name, hexcol):
    return mat("PLUSH_" + name, srgb(hexcol), 0.95)


def bead():
    return mat("plush_eye", srgb("#0d0b0a"), 0.08, coat=1.0)


def thread():
    return mat("plush_thread", srgb("#2a1a14"), 0.8)


def eyes(x, y, z, r=0.0055, mat_=None, out=None):
    out = out if out is not None else []
    for sx in (-1, 1):
        out.append(sphere("eye", r, mat_ or bead(), center=(sx * x, y, z), scale=(1, 0.6, 1.1), segments=16, rings=8))
        out.append(sphere("glint", r * 0.3, mat("plush_glint", (1, 1, 1), 0.1), center=(sx * x + r * 0.35, y - r * 0.55, z + r * 0.4),
                          segments=8, rings=4))
    return out


def smile(y, z, w=0.010, out=None):
    """işlemeli gülümseme: alt yay boyunca sık dikiş boncukları ('w' şeklinde kedi ağzı değil, yumuşak U)"""
    out = out if out is not None else []
    n = 11
    for i in range(n):
        a = math.radians(200 + 140 * i / (n - 1))
        out.append(sphere("stitch", max(0.0011, w * 0.13), thread(), center=(w * math.cos(a), y, z + w * 0.55 + w * 0.6 * math.sin(a)),
                          segments=8, rings=4))
    return out


def cheeks(x, y, z, out):
    pink = P("cheek", "#ff9fae")
    for sx in (-1, 1):
        out.append(sphere("cheek", 0.0065, pink, center=(sx * x, y, z), scale=(1, 0.35, 0.7), segments=16, rings=8))


def cone(name, r, h, m, center, rot=(0, 0, 0), seg=20):
    c = lathe(name, [(0, 0, 0, "p"), (r, 0, 0), (r * 0.15, h * 0.92, 0), (0, h, 0)], [m], seg)
    c.location = center
    c.rotation_euler = rot
    return c


def sph(r, pos):
    return {"type": "sphere", "radius": r, "pos": [pos[0], pos[2], -pos[1]]}


def bx(size, pos):
    return {"type": "box", "size": [size[0], size[2], size[1]], "pos": [pos[0], pos[2], -pos[1]]}


def cyl_c(r, h, pos, axis="z"):
    return {"type": "cylinder", "radius": r, "height": h, "pos": [pos[0], pos[2], -pos[1]], "axis": {"z": "y", "x": "x", "y": "z"}[axis]}


# --------------------------------------------------------------------------- dolls
def PELUS_AYICIK(C):
    fur, cream = P("teddy", "#a8714a"), P("teddy_cream", "#efd9b6")
    o = [sphere("body", 0.04, fur, center=(0, 0, 0.042), scale=(1, 0.88, 1.08)),
         sphere("head", 0.036, fur, center=(0, -0.004, 0.108)),
         sphere("muzzle", 0.016, cream, center=(0, -0.031, 0.1), scale=(1.15, 0.8, 0.85)),
         sphere("nose", 0.0055, bead(), center=(0, -0.044, 0.106), scale=(1.3, 0.8, 0.9)),
         sphere("belly", 0.025, cream, center=(0, -0.026, 0.04), scale=(1, 0.5, 1.15))]
    for sx in (-1, 1):
        o += [sphere("ear", 0.013, fur, center=(sx * 0.027, 0, 0.138), scale=(1, 0.6, 1)),
              sphere("earin", 0.008, cream, center=(sx * 0.027, -0.006, 0.138), scale=(1, 0.4, 1)),
              sphere("arm", 0.013, fur, center=(sx * 0.042, -0.01, 0.055), scale=(0.8, 0.8, 1.5)),
              sphere("leg", 0.016, fur, center=(sx * 0.022, -0.028, 0.014), scale=(1, 1.4, 0.85)),
              sphere("paw", 0.009, cream, center=(sx * 0.022, -0.049, 0.014), scale=(1, 0.4, 1))]
    eyes(0.014, -0.031, 0.117, out=o)
    smile(-0.043, 0.093, 0.006, out=o)
    C["PELUS_AYICIK"] = [cyl_c(0.04, 0.03, (0, 0, 0.015)), sph(0.04, (0, 0, 0.045)), sph(0.036, (0, 0, 0.108))]
    return o


def PELUS_VAN_KEDISI(C):
    white, pink = P("van_white", "#f7f4ee"), P("van_pink", "#f6b3bd")
    o = [sphere("body", 0.042, white, center=(0, 0.006, 0.04), scale=(1, 1.05, 1.0)),
         sphere("head", 0.036, white, center=(0, -0.012, 0.102), scale=(1.12, 0.95, 0.92)),
         sphere("nose", 0.004, pink, center=(0, -0.045, 0.098), scale=(1.4, 0.7, 0.9))]
    for sx in (-1, 1):
        o.append(cone("ear", 0.014, 0.024, white, (sx * 0.024, -0.008, 0.124), rot=(0, sx * -0.35, 0)))
        o.append(cone("earin", 0.008, 0.016, pink, (sx * 0.024, -0.013, 0.126), rot=(0, sx * -0.35, 0)))
        o.append(sphere("paw", 0.012, white, center=(sx * 0.02, -0.036, 0.012), scale=(1, 1.3, 0.8)))
        for k in range(3):  # bıyık (whiskers)
            w = box("whisker", (0.028, 0.0008, 0.0008), {"all": thread()}, center=(sx * 0.032, -0.04, 0.097 + (k - 1) * 0.004), bevel=0)
            w.rotation_euler = (0, sx * (k - 1) * 0.18, sx * 0.25)
            o.append(w)
    # Van kedisi: bir göz mavi, bir göz kehribar
    blue = mat("plush_eye_blue", srgb("#2f7fe0"), 0.08, coat=1.0)
    amber = mat("plush_eye_amber", srgb("#e0a020"), 0.08, coat=1.0)
    o.append(sphere("eyeL", 0.0065, blue, center=(-0.015, -0.041, 0.108), scale=(1, 0.5, 1.15), segments=16, rings=8))
    o.append(sphere("eyeR", 0.0065, amber, center=(0.015, -0.041, 0.108), scale=(1, 0.5, 1.15), segments=16, rings=8))
    for sx in (-1, 1):
        o.append(sphere("pupil", 0.0028, bead(), center=(sx * 0.015, -0.0445, 0.108), scale=(0.6, 0.4, 1.3), segments=12, rings=6))
    # kuyruk: küçük kürelerden kıvrık zincir
    for i in range(7):
        a = i / 6 * 2.2
        o.append(sphere("tail", 0.011 - i * 0.0006, P("van_tail", "#c9874a") if i > 4 else white,
                        center=(0.03 + math.sin(a) * 0.03, 0.03 + math.cos(a) * 0.012, 0.012 + i * 0.004), segments=14, rings=8))
    C["PELUS_VAN_KEDISI"] = [cyl_c(0.042, 0.03, (0, 0, 0.015)), sph(0.04, (0, 0.006, 0.045)), sph(0.035, (0, -0.012, 0.102))]
    return o


def PELUS_KAPLUMBAGA(C):
    shell, skin, rim = P("turtle_shell", "#6b8f3a"), P("turtle_skin", "#a9cf6a"), P("turtle_rim", "#e7d28c")
    o = [sphere("shell", 0.05, shell, center=(0, 0, 0.02), scale=(1, 1.15, 0.62)),
         torus("rim", 0.048, 0.007, rim, 40, 10, center=(0, 0, 0.018), scale=(1, 1.15, 1)),
         sphere("head", 0.02, skin, center=(0, -0.068, 0.03), scale=(1, 1.1, 0.95))]
    # kabuk desen pulları
    for i in range(6):
        a = i / 6 * math.tau
        o.append(sphere("scute", 0.013, P("turtle_scute", "#557a2c"), center=(math.cos(a) * 0.026, math.sin(a) * 0.03, 0.045), scale=(1, 1, 0.35)))
    o.append(sphere("scute", 0.015, P("turtle_scute", "#557a2c"), center=(0, 0, 0.052), scale=(1, 1, 0.3)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            o.append(sphere("flip", 0.014, skin, center=(sx * 0.045, sy * 0.04, 0.009), scale=(1.4, 0.8, 0.45)))
    eyes(0.009, -0.084, 0.036, 0.0045, out=o)
    smile(-0.087, 0.024, 0.005, out=o)
    C["PELUS_KAPLUMBAGA"] = [cyl_c(0.055, 0.032, (0, 0, 0.016)), sph(0.02, (0, -0.068, 0.03))]
    return o


def PELUS_SIMIT(C):
    dough = P("simit", "#c47a35")
    o = [torus("ring", 0.042, 0.018, dough, 48, 18, center=(0, 0, 0.018), scale=(1, 1, 0.85))]
    seed = mat("PLUSH_sesame", srgb("#f4e3b8"), 0.9)
    rnd = random.Random(7)
    for i in range(60):
        a = rnd.uniform(0, math.tau)
        b = rnd.uniform(-0.2, 1.4)
        r = 0.042 + 0.0185 * math.cos(b)
        o.append(sphere("seed", 0.0028, seed, center=(math.cos(a) * r, math.sin(a) * r, 0.018 + 0.0158 * math.sin(b)),
                        scale=(1.6, 0.8, 0.6), segments=8, rings=4))
    eyes(0.013, -0.058, 0.026, 0.005, out=o)
    smile(-0.06, 0.017, 0.006, out=o)
    cheeks(0.024, -0.057, 0.02, o)
    C["PELUS_SIMIT"] = [cyl_c(0.06, 0.03, (0, 0, 0.015))]  # halka: üstüne bilye vb. merkezden düşebilir
    return o


def PELUS_LOKUM(C):
    pink = P("lokum", "#f4a3c0")
    o = [box("lokum", (0.07, 0.07, 0.055), {"all": pink}, center=(0, 0, 0.0275), bevel=0.016, segments=5)]
    sugar = mat("PLUSH_sugar", srgb("#fff9f6"), 0.95)
    rnd = random.Random(3)
    for i in range(40):  # pudra şekeri
        o.append(sphere("powder", 0.0035, sugar, center=(rnd.uniform(-0.03, 0.03), rnd.uniform(-0.03, 0.03), 0.055), scale=(1.4, 1.4, 0.4),
                        segments=8, rings=4))
    eyes(0.013, -0.0355, 0.032, 0.0052, out=o)
    smile(-0.0365, 0.022, 0.006, out=o)
    cheeks(0.024, -0.035, 0.024, o)
    C["PELUS_LOKUM"] = [bx((0.07, 0.07, 0.055), (0, 0, 0.0275))]
    return o


def PELUS_TAVSAN(C):
    fur, inner = P("bunny", "#e9e2d8"), P("bunny_pink", "#f6c2c8")
    o = [sphere("body", 0.038, fur, center=(0, 0.004, 0.038), scale=(1, 1, 1.05)),
         sphere("head", 0.032, fur, center=(0, -0.008, 0.096)),
         sphere("tail", 0.011, P("bunny_tail", "#ffffff"), center=(0, 0.042, 0.02)),
         sphere("nose", 0.0035, inner, center=(0, -0.04, 0.094))]
    for sx in (-1, 1):
        e = sphere("ear", 0.012, fur, center=(sx * 0.014, 0.0, 0.145), scale=(0.85, 0.5, 2.6))
        e.rotation_euler = (0.1, sx * 0.25, 0)
        ei = sphere("earin", 0.008, inner, center=(sx * 0.0145, -0.005, 0.145), scale=(0.7, 0.3, 2.4))
        ei.rotation_euler = (0.1, sx * 0.25, 0)
        o += [e, ei, sphere("foot", 0.012, fur, center=(sx * 0.02, -0.03, 0.01), scale=(1, 1.6, 0.7))]
    eyes(0.013, -0.028, 0.102, out=o)
    cheeks(0.02, -0.028, 0.088, o)
    C["PELUS_TAVSAN"] = [cyl_c(0.038, 0.03, (0, 0, 0.015)), sph(0.036, (0, 0, 0.042)), sph(0.031, (0, -0.008, 0.096))]
    return o


def PELUS_PENGUEN(C):
    blk, wht, org = P("peng_black", "#2a2d36"), P("peng_white", "#f5f3ee"), P("peng_orange", "#f39a2b")
    o = [sphere("body", 0.042, blk, center=(0, 0, 0.055), scale=(1, 0.95, 1.3)),
         sphere("belly", 0.034, wht, center=(0, -0.012, 0.05), scale=(1, 0.75, 1.25)),
         sphere("face", 0.024, wht, center=(0, -0.026, 0.092), scale=(1.15, 0.6, 0.85)),
         sphere("beak", 0.007, org, center=(0, -0.042, 0.088), scale=(1.3, 1.3, 0.6))]
    for sx in (-1, 1):
        o += [sphere("wing", 0.013, blk, center=(sx * 0.042, 0, 0.055), scale=(0.5, 1, 2.0)),
              sphere("foot", 0.01, org, center=(sx * 0.017, -0.03, 0.005), scale=(1.2, 1.7, 0.45))]
    eyes(0.012, -0.039, 0.097, 0.005, out=o)
    cheeks(0.02, -0.038, 0.085, o)
    C["PELUS_PENGUEN"] = [cyl_c(0.04, 0.035, (0, 0, 0.0175)), sph(0.04, (0, 0, 0.065))]
    return o


def PELUS_AHTAPOT(C):
    purple, light = P("octo", "#9a6fd6"), P("octo_light", "#d8c2f4")
    o = [sphere("head", 0.042, purple, center=(0, 0, 0.055), scale=(1, 1, 1.05))]
    for i in range(8):
        a = i / 8 * math.tau + 0.2
        for k in range(4):
            r = 0.03 + k * 0.012
            curl = k * 0.25
            o.append(sphere("tent", 0.011 - k * 0.0018, purple if k < 3 else light,
                            center=(math.cos(a + curl * 0.3) * r, math.sin(a + curl * 0.3) * r, 0.012 + (k == 3) * 0.008), scale=(1, 1, 0.75),
                            segments=14, rings=8))
    eyes(0.014, -0.039, 0.064, 0.006, out=o)
    smile(-0.042, 0.048, 0.007, out=o)
    cheeks(0.025, -0.036, 0.052, o)
    C["PELUS_AHTAPOT"] = [cyl_c(0.065, 0.024, (0, 0, 0.012)), sph(0.042, (0, 0, 0.055))]
    return o


def PELUS_DINOZOR(C):
    grn, belly, spike = P("dino", "#58b86a"), P("dino_belly", "#d6efb0"), P("dino_spike", "#f2c230")
    o = [sphere("body", 0.04, grn, center=(0, 0.01, 0.038), scale=(1, 1.25, 0.95)),
         sphere("belly", 0.028, belly, center=(0, -0.02, 0.034), scale=(1, 0.6, 1.0)),
         sphere("neck", 0.022, grn, center=(0, -0.03, 0.075)),
         sphere("head", 0.029, grn, center=(0, -0.045, 0.1), scale=(1.0, 1.25, 0.9))]
    for i in range(6):
        t = i / 5
        o.append(cone("spike", 0.0085, 0.015, spike, (0, 0.06 - t * 0.1, 0.07 + math.sin(t * math.pi) * 0.02), rot=(0.3 - t * 0.6, 0, 0)))
    for i in range(5):  # kuyruk
        o.append(sphere("tail", 0.018 - i * 0.003, grn, center=(0, 0.055 + i * 0.016, 0.02 - i * 0.002), segments=16, rings=8))
    for sx in (-1, 1):
        o.append(sphere("leg", 0.014, grn, center=(sx * 0.03, -0.012, 0.012), scale=(1, 1.2, 0.85)))
    eyes(0.013, -0.074, 0.11, 0.0055, out=o)
    smile(-0.082, 0.092, 0.006, out=o)
    C["PELUS_DINOZOR"] = [bx((0.075, 0.12, 0.05), (0, 0.02, 0.025)), sph(0.028, (0, -0.045, 0.1))]
    return o


def PELUS_KUZU(C):
    wool, face = P("lamb_wool", "#f3ede0"), P("lamb_face", "#4a3c34")
    o = []
    rnd = random.Random(11)
    for i in range(26):  # yün bulutu
        a = rnd.uniform(0, math.tau)
        b = rnd.uniform(-0.3, 1.2)
        o.append(sphere("wool", 0.02, wool, center=(math.cos(a) * math.cos(b) * 0.032, math.sin(a) * math.cos(b) * 0.036 + 0.006,
                                                     0.045 + math.sin(b) * 0.025), segments=16, rings=8))
    o.append(sphere("core", 0.038, wool, center=(0, 0.006, 0.045), scale=(1, 1.1, 0.95)))
    o.append(sphere("face", 0.022, face, center=(0, -0.04, 0.07), scale=(1, 0.9, 1.15)))
    for sx in (-1, 1):
        o.append(sphere("ear", 0.009, face, center=(sx * 0.026, -0.035, 0.08), scale=(1.7, 0.6, 0.8)))
        o.append(sphere("leg", 0.009, face, center=(sx * 0.02, sx * 0.0 - 0.012, 0.009), scale=(1, 1, 1.2)))
        o.append(sphere("legb", 0.009, face, center=(sx * 0.02, 0.03, 0.009), scale=(1, 1, 1.2)))
    o.append(sphere("tuft", 0.013, wool, center=(0, -0.034, 0.092)))
    eyes(0.009, -0.058, 0.075, 0.0042, mat_=mat("plush_eye_white", srgb("#fefaf2"), 0.1, coat=1), out=o)
    C["PELUS_KUZU"] = [cyl_c(0.045, 0.024, (0, 0, 0.012)), sph(0.04, (0, 0.006, 0.048)), sph(0.022, (0, -0.04, 0.07))]
    return o


def PELUS_YUNUS(C):
    blue, light = P("dolphin", "#4aa3de"), P("dolphin_belly", "#d7eefa")
    o = [sphere("body", 0.03, blue, center=(0, 0, 0.03), scale=(1.0, 2.4, 1.0)),
         sphere("belly", 0.022, light, center=(0, -0.01, 0.021), scale=(1, 2.2, 0.6)),
         sphere("snout", 0.012, blue, center=(0, -0.078, 0.026), scale=(1, 1.4, 0.8)),
         cone("fin", 0.014, 0.024, blue, (0, 0.005, 0.054), rot=(-0.45, 0, 0))]
    for sx in (-1, 1):
        o.append(sphere("flipper", 0.012, blue, center=(sx * 0.03, -0.018, 0.012), scale=(1.4, 0.8, 0.35)))
        o.append(sphere("fluke", 0.013, blue, center=(sx * 0.014, 0.078, 0.025), scale=(1.4, 0.8, 0.35)))
    eyes(0.017, -0.045, 0.04, 0.0045, out=o)
    smile(-0.07, 0.018, 0.006, out=o)
    C["PELUS_YUNUS"] = [bx((0.06, 0.17, 0.05), (0, 0, 0.025))]
    return o


def PELUS_KELOGLAN(C):
    skin, vest, shirt, pants = P("kel_skin", "#f0c9a0"), P("kel_vest", "#c0392b"), P("kel_shirt", "#f5efe2"), P("kel_pants", "#3b4f7a")
    o = [sphere("head", 0.034, skin, center=(0, 0, 0.115), scale=(1, 0.95, 1.02)),
         sphere("body", 0.03, shirt, center=(0, 0, 0.06), scale=(1, 0.85, 1.2)),
         sphere("vest", 0.031, vest, center=(0, 0.002, 0.062), scale=(1.03, 0.86, 1.05)),
         sphere("sash", 0.032, P("kel_sash", "#e6a92a"), center=(0, 0, 0.04), scale=(1.02, 0.88, 0.3)),
         sphere("nose", 0.006, skin, center=(0, -0.034, 0.11))]
    for sx in (-1, 1):
        o += [sphere("ear", 0.009, skin, center=(sx * 0.034, 0, 0.113), scale=(0.5, 0.8, 1)),
              sphere("arm", 0.011, shirt, center=(sx * 0.036, -0.004, 0.065), scale=(0.9, 0.9, 1.7)),
              sphere("hand", 0.008, skin, center=(sx * 0.038, -0.008, 0.042)),
              sphere("leg", 0.014, pants, center=(sx * 0.014, -0.01, 0.018), scale=(1, 1, 1.3)),
              sphere("shoe", 0.011, P("kel_shoe", "#5a3a22"), center=(sx * 0.014, -0.02, 0.006), scale=(1, 1.5, 0.55))]
    eyes(0.012, -0.03, 0.12, 0.0048, out=o)
    smile(-0.033, 0.1, 0.008, out=o)
    cheeks(0.02, -0.028, 0.104, o)
    C["PELUS_KELOGLAN"] = [cyl_c(0.03, 0.03, (0, 0, 0.015)), sph(0.03, (0, 0, 0.058)), sph(0.033, (0, 0, 0.115))]
    return o


def PELUS_MANTAR(C):
    cap, stem, dot = P("mush_cap", "#e2483a"), P("mush_stem", "#f2e6cf"), P("mush_dot", "#fffaf0")
    o = [lathe("stem", [(0, 0, 0, "p"), (0.026, 0, 0), (0.028, 0.006, 0), (0.024, 0.05, 0), (0.0, 0.05, 0, "p")], [stem], 32),
         sphere("cap", 0.05, cap, center=(0, 0, 0.05), scale=(1, 1, 0.62))]
    o.append(sphere("under", 0.046, stem, center=(0, 0, 0.049), scale=(1, 1, 0.12)))
    rnd = random.Random(5)
    for i in range(9):
        a = rnd.uniform(0, math.tau)
        b = rnd.uniform(0.25, 1.1)
        o.append(sphere("dot", 0.008, dot, center=(math.cos(a) * math.cos(b) * 0.05, math.sin(a) * math.cos(b) * 0.05, 0.05 + math.sin(b) * 0.031),
                        scale=(1, 1, 0.45), segments=12, rings=6))
    eyes(0.009, -0.026, 0.03, 0.0045, out=o)
    smile(-0.0275, 0.019, 0.005, out=o)
    cheeks(0.016, -0.025, 0.024, o)
    C["PELUS_MANTAR"] = [cyl_c(0.027, 0.05, (0, 0, 0.025)), {"type": "cylinder", "radius": 0.05, "height": 0.032, "pos": [0, 0.066, 0], "axis": "y"}]
    return o


ALL_PLUSH = [PELUS_AYICIK, PELUS_VAN_KEDISI, PELUS_KAPLUMBAGA, PELUS_SIMIT, PELUS_LOKUM, PELUS_TAVSAN, PELUS_PENGUEN,
             PELUS_AHTAPOT, PELUS_DINOZOR, PELUS_KUZU, PELUS_YUNUS, PELUS_KELOGLAN, PELUS_MANTAR]
