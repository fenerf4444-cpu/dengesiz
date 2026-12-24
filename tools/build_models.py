"""Build all 34 Dengesiz props + environment pieces. Run with the bpy venv:
    /opt/bpyenv/bin/python tools/build_models.py [ONLY_ID ...]
Blender units = meters, Z up, front of object faces -Y (becomes +Z in Godot, toward the camera).
Writes game/assets/models/<id>.glb and game/assets/models/colliders.json (Godot coordinates)."""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from blender_lib import (reset, clear_scene, mat, srgb, lathe, box, extrude_outline, sphere, torus, cyl,  # noqa: E402
                         export, add_bevel, OUT)
from plush_models import ALL_PLUSH  # noqa: E402
from items3 import make as make_items3  # noqa: E402

random.seed(34)
COLLIDERS = {}
SEPARATE = {}


# collider helpers (Blender coords) -> Godot coords (x, z, -y)
def c_box(size, pos=(0, 0, 0)):
    return {"type": "box", "size": [size[0], size[2], size[1]], "pos": [pos[0], pos[2], -pos[1]]}


def c_cyl(r, h, pos=(0, 0, 0), axis="z"):
    # pos = center of the cylinder
    ax = {"z": "y", "x": "x", "y": "z"}[axis]
    return {"type": "cylinder", "radius": r, "height": h, "pos": [pos[0], pos[2], -pos[1]], "axis": ax}


def c_sphere(r, pos=(0, 0, 0)):
    return {"type": "sphere", "radius": r, "pos": [pos[0], pos[2], -pos[1]]}


def c_ring(r_out, r_in, h, z0=0.0, n=10, floor=0.006):
    """hollow container: floor disc + n wall boxes"""
    shapes = [c_cyl(r_out, floor, (0, 0, z0 + floor / 2))]
    wall = r_out - r_in
    seg = 2 * math.pi * (r_out + r_in) / 2 / n * 1.08
    for i in range(n):
        a = i / n * math.tau
        rc = (r_out + r_in) / 2
        p = (math.cos(a) * rc, math.sin(a) * rc, z0 + h / 2)
        # local X tangential, local Z radial; radial dir in Godot = (cos a, 0, -sin a) -> rot_y = a + 90deg
        s = {"type": "box", "size": [seg, h, wall], "pos": [p[0], p[2], -p[1]], "rot_y": math.degrees(a) + 90}
        shapes.append(s)
    return shapes


def save_colliders():
    p = os.path.join(OUT, "colliders.json")
    old = {}
    if os.path.exists(p):
        old = json.load(open(p))
    old.update(COLLIDERS)
    json.dump(old, open(p, "w"), indent=1)


# ------------------------------------------------------------------ shared materials
def M():
    return {
        "glass": mat("GLASS_clear", (0.9, 0.95, 0.95), 0.03),
        "glass_blue": mat("GLASS_cobalt", srgb("#1d3fb8"), 0.05),
        "glass_light": mat("GLASS_lightblue", srgb("#6cc4ee"), 0.05),
        "tea": mat("TEA_liquid", srgb("#8a2a0a"), 0.05),
        "porcelain": mat("porcelain", srgb("#f6f3ec"), 0.12, coat=1.0),
        "gold": mat("gold_trim", srgb("#c99a3c"), 0.25, 1.0),
        "steel": mat("steel", (0.85, 0.86, 0.88), 0.22, 1.0, normal="steel_normal", normal_strength=0.3),
        "steel_dark": mat("steel_dark", (0.35, 0.36, 0.38), 0.35, 1.0),
        "chrome": mat("chrome", (0.95, 0.95, 0.96), 0.08, 1.0),
        "tin": mat("tin", (0.78, 0.78, 0.74), 0.3, 1.0),
        "brass": mat("brass", srgb("#c8a24a"), 0.28, 1.0),
        "copper": mat("copper", (1, 1, 1), 0.3, 1.0, tex="copper_albedo", normal="copper_normal", normal_strength=0.6),
        "black_plastic": mat("black_plastic", srgb("#1e1e22"), 0.45),
        "white_plastic": mat("white_plastic", srgb("#f2efe8"), 0.35),
        "red_plastic": mat("red_plastic", srgb("#d0352c"), 0.35, coat=0.5),
        "yellow_plastic": mat("yellow_plastic", srgb("#f0b51c"), 0.4),
        "rubber": mat("rubber", srgb("#202022"), 0.8),
        "wood_beech": mat("wood_beech", (1, 1, 1), 0.55, tex="wood_beech_albedo", normal="wood_beech_normal", normal_strength=0.4),
        "wood_pine": mat("wood_pine", (1, 1, 1), 0.55, tex="wood_pine_albedo", normal="wood_pine_normal", normal_strength=0.4),
        "wood_walnut": mat("wood_walnut", (1, 1, 1), 0.45, tex="wood_walnut_albedo", normal="wood_walnut_normal", normal_strength=0.4),
        "cardboard": mat("cardboard", srgb("#b88a56"), 0.85),
        "paper": mat("paper", srgb("#efe6d2"), 0.9),
    }


# ================================================================== MUTFAK
def KITAP(m):
    cover = mat("book_cover", (1, 1, 1), 0.55, tex="book_cover")
    spine = mat("book_spine", (1, 1, 1), 0.55, tex="book_spine")
    pages = mat("book_pages", (1, 1, 1), 0.9, tex="book_pages")
    back = mat("book_back", srgb("#a8382c"), 0.6)
    W, D, H = 0.155, 0.225, 0.042
    body = box("pages", (W - 0.006, D - 0.008, H - 0.006), {"all": pages}, center=(0.003, 0, H / 2), bevel=0.001)
    top = box("ctop", (W, D, 0.003), {"+z": cover, "all": back}, center=(0, 0, H - 0.0015), bevel=0.0012, rotate_uv=["+z"])
    bot = box("cbot", (W, D, 0.003), {"all": back}, center=(0, 0, 0.0015), bevel=0.0012)
    sp = box("spine", (0.004, D, H), {"-x": spine, "all": back}, center=(-W / 2 + 0.002, 0, H / 2), bevel=0.0015)
    COLLIDERS["KITAP"] = [c_box((W, D, H), (0, 0, H / 2))]
    return [body, top, bot, sp]


def CAY_BARDAGI(m):
    # ince belli: outer profile then inner
    t = 0.0018
    outer = [(0.0, 0.0, 0, "p"), (0.024, 0.0, 0), (0.0255, 0.004, 0), (0.0245, 0.015, 0), (0.0215, 0.035, 0), (0.0205, 0.048, 0),
             (0.0225, 0.065, 0), (0.0262, 0.088, 0), (0.0285, 0.104, 0), (0.0285 - t, 0.1045, 0)]
    inner = [(r - t, z, 0) for (r, z, *_r) in reversed(outer[2:-1])]
    inner[-1] = (0.0, 0.006, 0)
    prof = outer + inner
    g = lathe("glass", prof, [m["glass"]], 48)
    tea = lathe("tea", [(0, 0.0065, 0, "p"), (0.0225, 0.0065, 0), (0.0195, 0.035, 0), (0.0186, 0.048, 0), (0.0205, 0.065, 0),
                        (0.0236, 0.083, 0), (0.0, 0.083, 0, "p")], [m["tea"]], 40)
    COLLIDERS["CAY_BARDAGI"] = [c_cyl(0.025, 0.035, (0, 0, 0.0175)), c_cyl(0.0215, 0.035, (0, 0, 0.0525)), c_cyl(0.027, 0.035, (0, 0, 0.087))]
    return [g, tea]


def CAY_TABAGI(m):
    prof = [(0, 0.0, 0, "p"), (0.032, 0.0, 0), (0.034, 0.003, 0), (0.030, 0.006, 1, "p"), (0.0, 0.006, 1, "p")]
    prof = [(0, 0.004, 1, "p"), (0.03, 0.004, 1, "p"), (0.055, 0.010, 1, "p"), (0.062, 0.015, 0), (0.0625, 0.0125, 0),
            (0.056, 0.007, 0), (0.034, 0.0012, 0), (0.030, 0.0, 0), (0.0, 0.0, 0, "p")]
    top = mat("saucer_top", (1, 1, 1), 0.12, tex="saucer_top", coat=1.0)
    s = lathe("saucer", prof, [m["porcelain"], top], 56)
    COLLIDERS["CAY_TABAGI"] = [c_cyl(0.06, 0.012, (0, 0, 0.006))]
    return [s]


def CELIK_TENCERE(m):
    R, H, t = 0.10, 0.115, 0.003
    prof = [(0, 0, 0, "p"), (R - 0.01, 0, 0), (R, 0.008, 0), (R, H, 0), (R + 0.004, H + 0.003, 0), (R - t, H + 0.002, 0),
            (R - t, 0.01, 0), (R - 0.012, t, 0), (0, t, 0, "p")]
    pot = lathe("pot", prof, [m["steel"]], 64)
    hs = []
    for sx in (-1, 1):
        h = torus("handle", 0.022, 0.006, m["black_plastic"], 24, 10, center=(sx * (R + 0.012), 0, H - 0.02),
                  rot=(math.pi / 2, 0, 0), scale=(1.0, 0.55, 1.0))
        hs.append(h)
    # çelik kapak: hafif kubbe + siyah topuz; ayrı düğüm -> oyunda tencereden ayrılıp düşebilir
    lr = R + 0.006
    lprof = [(0, H + 0.022, 0, "p"), (0.03, H + 0.021, 0), (0.07, H + 0.014, 0), (lr - 0.006, H + 0.006, 0), (lr, H + 0.003, 0),
             (lr, H + 0.0015, 0), (lr - 0.007, H + 0.004, 0), (0.07, H + 0.0125, 0), (0.03, H + 0.0195, 0), (0, H + 0.0205, 0, "p")]
    lid = lathe("lid", lprof, [m["steel"]], 64)
    knob = cyl("knob", 0.016, 0.018, [m["black_plastic"], m["black_plastic"]], center=(0, 0, H + 0.021), bevel=0.006)
    stem = cyl("stem", 0.006, 0.006, [m["steel"], m["steel"]], center=(0, 0, H + 0.019))
    SEPARATE["CELIK_TENCERE"] = {"lid": [lid, knob, stem]}
    lc = c_cyl(lr, 0.022, (0, 0, H + 0.013))
    lc["tag"] = "lid"
    COLLIDERS["CELIK_TENCERE"] = c_ring(R, R - 0.004, H, 0, 14) + [c_box((0.03, 0.015, 0.012), (sx * (R + 0.02), 0, H - 0.01)) for sx in (-1, 1)] + [lc]
    return [pot] + hs


def ZEYTIN_TENEKESI(m):
    W, D, H = 0.16, 0.11, 0.235
    label = mat("olive_label", (1, 1, 1), 0.35, 0.35, tex="label_olive_tin")
    body = box("tin", (W, D, H), {"-y": label, "+y": label, "all": m["tin"]}, center=(0, 0, H / 2), bevel=0.006)
    rim = box("rim", (W + 0.004, D + 0.004, 0.006), {"all": m["tin"]}, center=(0, 0, H - 0.003), bevel=0.002)
    cap = cyl("cap", 0.016, 0.014, [mat("cap_red", srgb("#c2302a"), 0.35, 0.3), mat("cap_red", srgb("#c2302a"), 0.35)],
              center=(0.045, 0.02, H), bevel=0.003)
    COLLIDERS["ZEYTIN_TENEKESI"] = [c_box((W, D, H), (0, 0, H / 2))]
    return [body, rim, cap]


def CAYDANLIK(m):
    enamel = mat("enamel_red", srgb("#b8261f"), 0.18, coat=1.0)
    white = mat("enamel_white", srgb("#f3efe6"), 0.2, coat=1.0)
    # bottom kettle
    p1 = [(0, 0, 0, "p"), (0.068, 0, 0), (0.078, 0.012, 0), (0.08, 0.06, 0), (0.07, 0.095, 0), (0.052, 0.108, 0), (0.05, 0.11, 1), (0, 0.11, 1, "p")]
    k = lathe("kettle", p1, [enamel, white], 56)
    # top demlik
    p2 = [(0, 0.108, 0, "p"), (0.038, 0.108, 0), (0.05, 0.13, 0), (0.052, 0.16, 0), (0.042, 0.182, 0), (0.03, 0.188, 1), (0.03, 0.19, 1),
          (0.033, 0.19, 1), (0.02, 0.205, 1), (0.006, 0.212, 1), (0.007, 0.222, 1), (0.0, 0.224, 1, "p")]
    d = lathe("demlik", p2, [enamel, white], 48)
    # spouts (tapered cylinders rotated)
    sp1 = lathe("sp1", [(0.0, 0, 0, "p"), (0.012, 0, 0), (0.007, 0.075, 0), (0.0, 0.075, 0, "p")], [enamel], 20)
    sp1.location = (0.06, 0, 0.035)
    sp1.rotation_euler = (0, math.radians(55), 0)
    sp2 = lathe("sp2", [(0.0, 0, 0, "p"), (0.008, 0, 0), (0.005, 0.05, 0), (0.0, 0.05, 0, "p")], [enamel], 16)
    sp2.location = (0.04, 0, 0.13)
    sp2.rotation_euler = (0, math.radians(58), 0)
    h1 = torus("h1", 0.05, 0.005, m["black_plastic"], 32, 10, center=(0, 0, 0.11), rot=(math.pi / 2, 0, 0), scale=(1, 1, 0.9))
    h1.scale = (0.9, 1.0, 1.0)
    h2 = torus("h2", 0.026, 0.004, enamel, 24, 8, center=(-0.05, 0, 0.16), rot=(math.pi / 2, 0, 0))
    COLLIDERS["CAYDANLIK"] = [c_cyl(0.078, 0.108, (0, 0, 0.054)), c_cyl(0.05, 0.1, (0, 0, 0.16))]
    return [k, d, sp1, sp2, h1, h2]


def CAM_KAVANOZ(m):
    R, H, t = 0.046, 0.12, 0.003
    prof = [(0, 0, 0, "p"), (R - 0.008, 0, 0), (R, 0.008, 0), (R, H - 0.025, 0), (R - 0.01, H - 0.012, 0), (R - 0.01, H, 0),
            (R - 0.01 - t, H, 0), (R - 0.01 - t, H - 0.012, 0), (R - t, H - 0.025, 0), (R - t, 0.01, 0), (R - 0.01, t + 0.002, 0), (0, t + 0.002, 0, "p")]
    j = lathe("jar", prof, [m["glass"]], 48)
    lid_top = mat("jar_lid", (1, 1, 1), 0.4, 0.5, tex="jar_lid")
    lid = cyl("lid", R - 0.006, 0.016, [lid_top, mat("lid_side", srgb("#c8322c"), 0.35, 0.6)], center=(0, 0, H - 0.004), bevel=0.003)
    COLLIDERS["CAM_KAVANOZ"] = c_ring(R, R - 0.005, H, 0, 12)
    return [j, lid]


def SEKERLIK(m):
    prof = [(0, 0, 0, "p"), (0.035, 0, 0), (0.045, 0.01, 0), (0.035, 0.02, 0), (0.06, 0.07, 0), (0.062, 0.075, 0), (0.056, 0.075, 0),
            (0.032, 0.026, 0), (0.0, 0.026, 0, "p")]
    b = lathe("bowl", prof, [m["glass"]], 14, smooth=False)  # faceted crystal
    sug = []
    for i in range(5):
        c = box("cube", (0.014, 0.014, 0.012), {"all": mat("sugar", (0.97, 0.97, 0.95), 0.9)},
                center=(random.uniform(-0.02, 0.02), random.uniform(-0.02, 0.02), 0.034 + i * 0.004), bevel=0.001)
        c.rotation_euler = (0, 0, random.uniform(0, 1.5))
        sug.append(c)
    COLLIDERS["SEKERLIK"] = c_ring(0.06, 0.055, 0.075, 0, 10)
    return [b] + sug


def CEZVE(m):
    prof = [(0, 0, 0, "p"), (0.04, 0, 0), (0.044, 0.006, 0), (0.045, 0.03, 0), (0.036, 0.07, 0), (0.038, 0.085, 0), (0.042, 0.088, 0),
            (0.039, 0.088, 0), (0.034, 0.072, 0), (0.042, 0.03, 0), (0.038, 0.004, 0), (0.0, 0.004, 0, "p")]
    c = lathe("cezve", prof, [m["copper"]], 48)
    handle = box("handle", (0.15, 0.014, 0.01), {"all": m["wood_walnut"]}, center=(0.11, 0, 0.075), bevel=0.003)
    handle.rotation_euler = (0, math.radians(-14), 0)
    rivet = box("conn", (0.03, 0.012, 0.008), {"all": m["brass"]}, center=(0.045, 0, 0.068), bevel=0.002)
    COLLIDERS["CEZVE"] = [c_cyl(0.044, 0.088, (0, 0, 0.044)), c_box((0.15, 0.014, 0.012), (0.11, 0, 0.08))]
    return [c, handle, rivet]


def MERDANE(m):
    L = 0.42
    prof = [(0, -L / 2, 0, "p"), (0.008, -L / 2, 0), (0.011, -L / 2 + 0.02, 0), (0.009, -L / 2 + 0.07, 0), (0.024, -L / 2 + 0.08, 0),
            (0.025, -L / 2 + 0.09, 0), (0.025, L / 2 - 0.09, 0), (0.024, L / 2 - 0.08, 0), (0.009, L / 2 - 0.07, 0), (0.011, L / 2 - 0.02, 0),
            (0.008, L / 2, 0), (0, L / 2, 0, "p")]
    r = lathe("rolling", prof, [m["wood_beech"]], 32)
    r.rotation_euler = (0, math.pi / 2, 0)
    r.location = (0, 0, 0.025)
    COLLIDERS["MERDANE"] = [c_cyl(0.025, L - 0.16, (0, 0, 0.025), "x"), c_cyl(0.011, L, (0, 0, 0.025), "x")]
    return [r]


def TERLIK(m):
    pts = []
    for i in range(36):
        a = i / 36 * math.tau
        # footprint: wider at front (y<0 is front)
        y = math.sin(a) * 0.13
        wfront = 0.048 if y < 0 else 0.038
        x = math.cos(a) * wfront * (1 - 0.15 * math.sin(a * 2) ** 2)
        pts.append((x, y))
    sole = extrude_outline("sole", pts, 0.022, mat("eva_sole", srgb("#2c8fc0"), 0.7), mat("eva_side", srgb("#f3f0e8"), 0.75), bevel=0.006)
    strap_mat = mat("slipper_strap", (1, 1, 1), 0.6, tex="slipper_strap")
    strap = torus("strap", 0.05, 0.012, strap_mat, 40, 10, center=(0, -0.045, 0.022), rot=(0, math.pi / 2, 0), scale=(1.0, 0.9, 1))
    strap.scale = (1, 1.0, 0.75)
    # keep only upper half of strap: crude: squash into table later via collider; visual ok
    COLLIDERS["TERLIK"] = [c_box((0.095, 0.26, 0.022), (0, 0, 0.011)), c_box((0.1, 0.05, 0.035), (0, -0.045, 0.04))]
    return [sole, strap]


def NOSTALJIK_RADYO(m):
    W, D, H = 0.27, 0.11, 0.17
    front = mat("radio_front", (1, 1, 1), 0.5, tex="radio_front")
    shell = mat("radio_shell", srgb("#3a5a86"), 0.32, coat=0.6)
    body = box("radio", (W, D, H), {"-y": front, "all": shell}, center=(0, 0, H / 2), bevel=0.018, segments=4)
    knobs = []
    for x in (0.03, 0.105):
        k = cyl("knob", 0.016, 0.012, [m["brass"], m["brass"]], center=(x - 0.0, -D / 2 - 0.006, 0.065), bevel=0.003, rot=(math.pi / 2, 0, 0))
        knobs.append(k)
    feet = [box("foot", (0.03, 0.06, 0.008), {"all": m["black_plastic"]}, center=(sx * 0.1, 0, -0.004), bevel=0.002) for sx in (-1, 1)]
    # katlanmış taşıma sapı (üstte yatık) + arkaya yatırılmış anten
    handle = torus("handle", 0.1, 0.005, m["chrome"], 48, 10, center=(0, 0.012, H + 0.002), scale=(1, 0.32, 0.6))
    ant = cyl("antenna", 0.0022, 0.2, [m["chrome"]], center=(0.11, 0.045, H - 0.01), rot=(math.radians(-62), math.radians(14), 0))
    COLLIDERS["NOSTALJIK_RADYO"] = [c_box((W, D, H + 0.006), (0, 0, (H + 0.006) / 2))]
    return [body] + knobs + feet + [handle, ant]


# ================================================================== OYUNCAK
def DENGE_BLOKU(m):
    b = box("block", (0.15, 0.05, 0.03), {"all": m["wood_beech"]}, center=(0, 0, 0.015), bevel=0.003)
    COLLIDERS["DENGE_BLOKU"] = [c_box((0.15, 0.05, 0.03), (0, 0, 0.015))]
    return [b]


def TAHTA_KAMYON(m):
    cargo = mat("truck_cargo", (1, 1, 1), 0.6, tex="truck_cargo")
    cab_paint = mat("truck_cab", srgb("#ece4d2"), 0.4, coat=0.5)
    parts = [box("chassis", (0.24, 0.085, 0.02), {"all": m["wood_walnut"]}, center=(0, 0, 0.03), bevel=0.003),
             box("cargo", (0.15, 0.09, 0.085), {"-y": cargo, "+y": cargo, "all": mat("cargo_wood", srgb("#c49650"), 0.6)}, center=(0.04, 0, 0.083), bevel=0.004),
             box("cab", (0.07, 0.085, 0.07), {"all": cab_paint}, center=(-0.085, 0, 0.075), bevel=0.008),
             box("hood", (0.035, 0.08, 0.04), {"all": cab_paint}, center=(-0.13, 0, 0.06), bevel=0.008),
             box("win", (0.04, 0.087, 0.03), {"all": mat("truck_win", srgb("#2a3440"), 0.15)}, center=(-0.082, 0, 0.088), bevel=0.003)]
    wheels = {}
    for xi, x in enumerate((-0.09, 0.07)):
        for yi, y in enumerate((-0.047, 0.047)):
            w = cyl("wheel", 0.026, 0.02, [m["wood_walnut"], m["rubber"]], center=(x, y - 0.01, 0.026), bevel=0.004, rot=(math.pi / 2, 0, 0))
            hub = cyl("hub", 0.009, 0.022, [m["chrome"]], center=(x, y - 0.011, 0.026), rot=(math.pi / 2, 0, 0))
            # tekerlek göbeğine boyalı çentik: dönüş gözle görülsün
            nub = box("nub", (0.006, 0.024, 0.006), {"all": mat("truck_nub", srgb("#c0392b"), 0.4)}, center=(x, y - 0.011, 0.026 + 0.017), bevel=0.001)
            wheels[f"wheel_{'fr'[xi]}{'lr'[yi]}"] = [w, hub, nub]
    SEPARATE["TAHTA_KAMYON"] = wheels
    COLLIDERS["TAHTA_KAMYON"] = [c_box((0.25, 0.1, 0.05), (0, 0, 0.026)), c_box((0.15, 0.09, 0.085), (0.04, 0, 0.083)), c_box((0.1, 0.085, 0.07), (-0.1, 0, 0.07))]
    return parts


def OYUNCAK_ROKET(m):
    white = mat("rocket_white", srgb("#f1ede4"), 0.3, coat=0.7)
    prof = [(0, 0.03, 0, "p"), (0.028, 0.03, 0), (0.03, 0.05, 1), (0.03, 0.14, 1), (0.028, 0.17, 0), (0.02, 0.2, 0), (0.008, 0.222, 0), (0, 0.228, 0)]
    body = lathe("rocket", prof, [m["red_plastic"], white], 40)
    nozzle = lathe("nozzle", [(0, 0, 0, "p"), (0.024, 0.0, 0), (0.018, 0.032, 0), (0, 0.032, 0, "p")], [m["steel_dark"]], 24)
    win = cyl("win", 0.011, 0.006, [m["glass_light"], m["chrome"]], center=(0, -0.027, 0.125), rot=(math.pi / 2, 0, 0), bevel=0.002)
    fins = []
    for i in range(3):
        a = i / 3 * math.tau + math.pi / 2
        pts = [(0, 0), (0.045, -0.01), (0.04, 0.03), (0.0, 0.07)]
        f = extrude_outline("fin", pts, 0.006, m["red_plastic"], bevel=0.0015)
        f.rotation_euler = (math.pi / 2, 0, a)
        f.location = (math.cos(a) * 0.026, math.sin(a) * 0.026, 0.012)
        f.location = (math.cos(a) * 0.024 - math.sin(a) * 0.003, math.sin(a) * 0.024 + math.cos(a) * 0.003, 0.01)
        fins.append(f)
    COLLIDERS["OYUNCAK_ROKET"] = [c_cyl(0.07, 0.02, (0, 0, 0.012)), c_cyl(0.03, 0.2, (0, 0, 0.12))]
    return [body, nozzle, win] + fins


def HARF_KUPU(m):
    s = 0.06
    faces = {"-y": mat("letter_0", (1, 1, 1), 0.55, tex="letter_0"), "+x": mat("letter_1", (1, 1, 1), 0.55, tex="letter_1"),
             "+y": mat("letter_2", (1, 1, 1), 0.55, tex="letter_2"), "-x": mat("letter_3", (1, 1, 1), 0.55, tex="letter_3"),
             "+z": mat("letter_4", (1, 1, 1), 0.55, tex="letter_4"), "-z": mat("letter_5", (1, 1, 1), 0.55, tex="letter_5")}
    b = box("cube", (s, s, s), faces, center=(0, 0, s / 2), bevel=0.004)
    COLLIDERS["HARF_KUPU"] = [c_box((s, s, s), (0, 0, s / 2))]
    return [b]


def TAVLA_ZARI(m):
    s = 0.05
    faces = {"+z": 1, "-z": 6, "-y": 2, "+y": 5, "+x": 3, "-x": 4}
    fm = {k: mat(f"dice_{v}", (1, 1, 1), 0.3, tex=f"dice_{v}", coat=0.8) for k, v in faces.items()}
    b = box("dice", (s, s, s), fm, center=(0, 0, s / 2), bevel=0.007, segments=4)
    COLLIDERS["TAVLA_ZARI"] = [c_box((s, s, s), (0, 0, s / 2))]
    return [b]


def TOPAC(m):
    cols = [mat("top_red", srgb("#d63a2e"), 0.25, coat=1), mat("top_yel", srgb("#f2c230"), 0.25, coat=1), mat("top_blue", srgb("#2f6fd0"), 0.25, coat=1)]
    prof = [(0, 0, 0), (0.006, 0.006, 0), (0.02, 0.018, 1), (0.035, 0.03, 2), (0.045, 0.042, 0), (0.046, 0.05, 1), (0.03, 0.058, 2), (0.012, 0.062, 2),
            (0.008, 0.07, 0), (0.008, 0.095, 0), (0, 0.097, 0)]
    t = lathe("top", prof, cols + [m["wood_beech"]], 48)
    COLLIDERS["TOPAC"] = [c_cyl(0.012, 0.02, (0, 0, 0.01)), c_cyl(0.046, 0.04, (0, 0, 0.04)), c_cyl(0.008, 0.035, (0, 0, 0.078))]
    return [t]


def OYUNCAK_ORDEK(m):
    yel = mat("duck_yellow", srgb("#f6c21a"), 0.35, coat=0.6)
    orange = mat("duck_beak", srgb("#f07a1a"), 0.35, coat=0.6)
    eye = mat("duck_eye", srgb("#101012"), 0.1)
    body = sphere("body", 0.05, yel, center=(0, 0, 0.042), scale=(1.25, 1.0, 0.85))
    tail = sphere("tail", 0.02, yel, center=(0.06, 0, 0.065), scale=(1.2, 1, 0.9))
    head = sphere("head", 0.032, yel, center=(-0.035, 0, 0.105))
    beak = sphere("beak", 0.016, orange, center=(-0.066, 0, 0.1), scale=(1.4, 1.1, 0.5))
    eyes = [sphere("eye", 0.0055, eye, center=(-0.055, sy * 0.018, 0.115)) for sy in (-1, 1)]
    COLLIDERS["OYUNCAK_ORDEK"] = [c_sphere(0.048, (0, 0, 0.044)), c_sphere(0.031, (-0.035, 0, 0.105))]
    return [body, tail, head, beak] + eyes


def BASKET_TOPU(m):
    bm = mat("ball_basket", (1, 1, 1), 0.7, tex="ball_basket")
    b = sphere("ball", 0.11, bm, center=(0, 0, 0.11), segments=48, rings=24)
    COLLIDERS["BASKET_TOPU"] = [c_sphere(0.11, (0, 0, 0.11))]
    return [b]


def KUCUK_TOP(m):
    g = sphere("marble", 0.014, m["glass"], center=(0, 0, 0.014), segments=24, rings=12)
    core = sphere("core", 0.008, mat("marble_core", srgb("#e0482c"), 0.2), center=(0, 0, 0.014), scale=(1.4, 0.35, 1.0))
    COLLIDERS["KUCUK_TOP"] = [c_sphere(0.014, (0, 0, 0.014))]
    return [g, core]


# ================================================================== TAMIRHANE
def TAKIM_CANTASI(m):
    side = mat("toolbox_side", (1, 1, 1), 0.4, 0.4, tex="toolbox_side")
    red = mat("toolbox_red", srgb("#c22a22"), 0.38, 0.4)
    W, D, H = 0.36, 0.17, 0.15
    body = box("box", (W, D, H * 0.72), {"-y": side, "all": red}, center=(0, 0, H * 0.36), bevel=0.006)
    lid = box("lid", (W + 0.004, D + 0.004, H * 0.28), {"all": red}, center=(0, 0, H * 0.86), bevel=0.01)
    latch = [box("latch", (0.025, 0.006, 0.03), {"all": m["chrome"]}, center=(sx * 0.12, -D / 2 - 0.003, H * 0.72), bevel=0.002) for sx in (-1, 1)]
    hb = [box("hb", (0.012, 0.03, 0.03), {"all": m["steel_dark"]}, center=(sx * 0.07, 0, H + 0.012), bevel=0.003) for sx in (-1, 1)]
    grip = cyl("grip", 0.011, 0.15, [m["black_plastic"]], center=(-0.075, 0, H + 0.03), rot=(0, math.pi / 2, 0), bevel=0.004)
    COLLIDERS["TAKIM_CANTASI"] = [c_box((W, D, H), (0, 0, H / 2)), c_box((0.15, 0.025, 0.03), (0, 0, H + 0.025))]
    return [body, lid, grip] + latch + hb


def TERAZI_AGIRLIGI(m):
    iron = mat("cast_iron", (0.32, 0.32, 0.34), 0.62, 0.85, normal="weight_side_normal", normal_strength=0.8)
    prof = [(0, 0, 0, "p"), (0.052, 0, 0), (0.056, 0.006, 0), (0.056, 0.05, 0), (0.05, 0.058, 0), (0.035, 0.064, 0), (0.026, 0.078, 0),
            (0.022, 0.09, 0), (0, 0.092, 0, "p")]
    w = lathe("weight", prof, [iron], 48)
    ring = torus("ring", 0.022, 0.006, iron, 32, 10, center=(0, 0, 0.11), rot=(math.pi / 2, 0, 0))
    COLLIDERS["TERAZI_AGIRLIGI"] = [c_cyl(0.056, 0.064, (0, 0, 0.032)), c_cyl(0.026, 0.06, (0, 0, 0.094))]
    return [w, ring]


def TAS(m):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=1.0)
    s = bpy.context.active_object
    s.name = "stone"
    for v in s.data.vertices:
        co = v.co
        n = (math.sin(co.x * 4.1 + 1) * 0.06 + math.sin(co.y * 5.3 + 2) * 0.05 + math.sin(co.z * 6.7) * 0.04 + random.uniform(-0.015, 0.015))
        co *= 1 + n
        co.x = max(-0.95, min(0.95, co.x * 1.1))
        co.y = max(-0.8, min(0.8, co.y))
        co.z = max(-0.6, min(0.65, co.z * 0.9))
    s.scale = (0.065, 0.06, 0.055)
    s.location = (0, 0, 0.033)
    s.data.materials.append(mat("stone", srgb("#8d8a82"), 0.85, tex="travertine_albedo", normal="travertine_normal", normal_strength=1.2))
    for p in s.data.polygons:
        p.use_smooth = True
    # planar uv
    s.data.uv_layers.new(name="UVMap")
    for loop in s.data.loops:
        co = s.data.vertices[loop.vertex_index].co
        s.data.uv_layers[0].data[loop.index].uv = (co.x * 0.5 + 0.5 + co.z * 0.2, co.y * 0.5 + 0.5)
    COLLIDERS["TAS"] = [c_box((0.12, 0.096, 0.066), (0, 0, 0.033))]
    return [s]


def SPREY_BOYA(m):
    label = mat("spray_label", (1, 1, 1), 0.3, 0.5, tex="label_spray")
    prof = [(0, 0, 0, "p"), (0.03, 0, 0), (0.033, 0.004, 0), (0.033, 0.012, 1), (0.033, 0.15, 1), (0.033, 0.16, 0), (0.026, 0.175, 0),
            (0.014, 0.18, 0), (0, 0.18, 0, "p")]
    can = lathe("can", prof, [m["chrome"], label], 48)
    cap = cyl("cap", 0.031, 0.045, [m["red_plastic"], m["red_plastic"]], center=(0, 0, 0.163), bevel=0.004)
    COLLIDERS["SPREY_BOYA"] = [c_cyl(0.033, 0.208, (0, 0, 0.104))]
    return [can, cap]


def SARJLI_MATKAP(m):
    yel = mat("drill_yellow", srgb("#f2b11e"), 0.42)
    blk = m["black_plastic"]
    parts = [box("bat", (0.11, 0.075, 0.055), {"all": blk}, center=(0, 0, 0.0275), bevel=0.008),
             box("grip", (0.045, 0.05, 0.12), {"all": yel}, center=(0.01, 0, 0.115), bevel=0.012),
             box("head", (0.17, 0.06, 0.07), {"all": yel}, center=(-0.03, 0, 0.2), bevel=0.016)]
    ch = cyl("chuck", 0.018, 0.045, [m["steel_dark"], blk], center=(-0.115, 0, 0.2), rot=(0, -math.pi / 2, 0), bevel=0.004)
    bit = cyl("bit", 0.004, 0.05, [m["chrome"]], center=(-0.16, 0, 0.2), rot=(0, -math.pi / 2, 0))
    trig = box("trig", (0.015, 0.02, 0.03), {"all": blk}, center=(-0.02, 0, 0.15), bevel=0.003)
    COLLIDERS["SARJLI_MATKAP"] = [c_box((0.11, 0.075, 0.055), (0, 0, 0.0275)), c_box((0.045, 0.05, 0.12), (0.01, 0, 0.115)),
                                 c_box((0.2, 0.06, 0.07), (-0.05, 0, 0.2))]
    return parts + [ch, bit, trig]


def INGILIZ_ANAHTARI(m):
    pts = []
    # handle (long rounded bar) + open jaw at -x end
    L = 0.2
    for i in range(10):
        a = math.pi / 2 + i / 9 * math.pi
        pts.append((-L / 2 + 0.02 * math.cos(a) + 0.0, 0.012 * math.sin(a) * 1.0 + 0.0))
    pts = [(-L / 2 + 0.02, -0.011), (L / 2 - 0.02, -0.009)]
    # ring end at +x
    for i in range(14):
        a = -math.pi / 2 + i / 13 * math.pi
        pts.append((L / 2 - 0.02 + 0.022 * math.cos(a), 0.022 * math.sin(a)))
    pts.append((L / 2 - 0.02, 0.009))
    pts.append((-L / 2 + 0.02, 0.011))
    # jaw
    pts += [(-L / 2 + 0.005, 0.026), (-L / 2 - 0.012, 0.024), (-L / 2 - 0.006, 0.009), (-L / 2 - 0.02, 0.009), (-L / 2 - 0.02, -0.009),
            (-L / 2 - 0.006, -0.009), (-L / 2 - 0.012, -0.024), (-L / 2 + 0.005, -0.026)]
    w = extrude_outline("wrench", pts, 0.008, m["chrome"], bevel=0.002)
    COLLIDERS["INGILIZ_ANAHTARI"] = [c_box((0.25, 0.045, 0.008), (0, 0, 0.004))]
    return [w]


def MOTOR_YAGI(m):
    label = mat("oil_label", (1, 1, 1), 0.4, tex="label_motor_oil")
    body = box("bottle", (0.11, 0.06, 0.18), {"-y": label, "+y": label, "all": mat("oil_plastic", srgb("#e8b21c"), 0.4)}, center=(0, 0, 0.09), bevel=0.014, segments=4)
    neck = cyl("neck", 0.016, 0.03, [m["black_plastic"], m["black_plastic"]], center=(0.025, 0, 0.175), bevel=0.003)
    handle = box("h", (0.03, 0.03, 0.09), {"all": mat("oil_plastic", srgb("#e8b21c"), 0.4)}, center=(-0.035, 0, 0.13), bevel=0.01)
    COLLIDERS["MOTOR_YAGI"] = [c_box((0.11, 0.06, 0.18), (0, 0, 0.09)), c_cyl(0.016, 0.03, (0.025, 0, 0.19))]
    return [body, neck]


def ARABA_TEKERI(m):
    tire = mat("tire", (1, 1, 1), 0.85, tex="tire_albedo", normal="tire_normal", normal_strength=1.4)
    prof = []
    for i in range(24):
        a = i / 24 * math.tau
        prof.append((0.12 + 0.055 * math.cos(a) * (1.0 if math.cos(a) > 0 else 0.6), 0.05 + 0.05 * math.sin(a), 0))
    t = lathe("tire", prof, [tire], 64, closed=True)
    rim = lathe("rim", [(0.0, 0.03, 0, "p"), (0.06, 0.03, 0), (0.095, 0.02, 0), (0.1, 0.05, 0), (0.095, 0.08, 0), (0.06, 0.07, 0), (0.0, 0.07, 0, "p")],
                [m["chrome"]], 48)
    COLLIDERS["ARABA_TEKERI"] = c_ring(0.175, 0.09, 0.1, 0, 14, 0.06)
    return [t, rim]


# ================================================================== OFIS
def ZIMBA(m):
    blk = m["black_plastic"]
    base = box("base", (0.15, 0.04, 0.012), {"all": blk}, center=(0, 0, 0.006), bevel=0.004)
    arm = box("arm", (0.15, 0.036, 0.022), {"all": m["chrome"]}, center=(0.0, 0, 0.026), bevel=0.006)
    arm.rotation_euler = (0, math.radians(-3), 0)
    top = box("top", (0.12, 0.038, 0.012), {"all": blk}, center=(-0.005, 0, 0.042), bevel=0.005)
    COLLIDERS["ZIMBA"] = [c_box((0.15, 0.04, 0.048), (0, 0, 0.024))]
    return [base, arm, top]


def KLASOR(m):
    spine = mat("folder_spine", (1, 1, 1), 0.6, tex="folder_spine")
    side = mat("folder_side", (1, 1, 1), 0.6, tex="folder_side")
    edge = mat("folder_pages", srgb("#ece6d6"), 0.9)
    W, D, H = 0.32, 0.285, 0.075
    b = box("folder", (W, D, H), {"-y": spine, "+z": side, "-z": side, "all": edge}, center=(0, 0, H / 2), bevel=0.004, rotate_uv=["-y"])
    COLLIDERS["KLASOR"] = [c_box((W, D, H), (0, 0, H / 2))]
    return [b]


def MASA_SAATI(m):
    face = mat("clock_face", (1, 1, 1), 0.3, tex="clock_face", coat=1.0)
    shell = mat("clock_shell", srgb("#c8322c"), 0.25, 0.3, coat=1.0)
    R, D = 0.055, 0.045
    body = cyl("body", R, D, [face, shell], center=(0, D / 2, R + 0.016), rot=(math.pi / 2, 0, 0), bevel=0.008)
    bells = [sphere("bell", 0.026, m["brass"], center=(sx * 0.032, 0, R * 2 + 0.018), scale=(1, 1, 0.75)) for sx in (-1, 1)]
    legs = [cyl("leg", 0.005, 0.022, [m["brass"]], center=(sx * 0.035, 0, 0.0), rot=(0, sx * math.radians(18), 0)) for sx in (-1, 1)]
    hammer = cyl("ham", 0.003, 0.03, [m["brass"]], center=(0, 0, R * 2 + 0.014))
    COLLIDERS["MASA_SAATI"] = [c_cyl(R, D, (0, 0, R + 0.016), "y"), c_box((0.1, 0.03, 0.04), (0, 0, R * 2 + 0.03)), c_box((0.08, 0.02, 0.016), (0, 0, 0.008))]
    return [body, hammer] + bells + legs


def NAZAR_BONCUGU(m):
    white = mat("GLASS_white", srgb("#f4f4f4"), 0.05)
    blk = mat("GLASS_black", srgb("#0a0c14"), 0.05)
    prof = [(0, 0.0, 0, "p"), (0.03, 0.0, 0), (0.036, 0.006, 0), (0.037, 0.012, 0), (0.035, 0.018, 0), (0.03, 0.022, 0, "p"),
            (0.021, 0.0225, 1, "p"), (0.013, 0.023, 2, "p"), (0.006, 0.0235, 3, "p"), (0.0, 0.024, 3, "p")]
    n = lathe("nazar", prof, [m["glass_blue"], white, m["glass_light"], blk], 56)
    COLLIDERS["NAZAR_BONCUGU"] = [c_cyl(0.037, 0.024, (0, 0, 0.012))]
    return [n]


def KUM_SAATI(m):
    wood = m["wood_walnut"]
    plates = [cyl("plate", 0.048, 0.014, [wood, wood], center=(0, 0, z), bevel=0.004) for z in (0.0, 0.176)]
    posts = [cyl("post", 0.0045, 0.164, [wood], center=(math.cos(a) * 0.038, math.sin(a) * 0.038, 0.014)) for a in (0.3, 0.3 + math.tau / 3, 0.3 + 2 * math.tau / 3)]
    prof = [(0, 0.014, 0, "p"), (0.024, 0.014, 0), (0.03, 0.03, 0), (0.028, 0.06, 0), (0.012, 0.085, 0), (0.004, 0.095, 0), (0.012, 0.105, 0),
            (0.028, 0.13, 0), (0.03, 0.16, 0), (0.024, 0.176, 0), (0, 0.176, 0, "p")]
    g = lathe("glass", prof, [m["glass"]], 40)
    sand = mat("SAND_hourglass", srgb("#e2b866"), 0.9)
    s1 = lathe("sand1", [(0, 0.016, 0, "p"), (0.024, 0.016, 0), (0.027, 0.03, 0), (0.024, 0.05, 0), (0, 0.06, 0)], [sand], 32)
    s2 = lathe("sand2", [(0, 0.1, 0, "p"), (0.01, 0.1, 0), (0.02, 0.115, 0), (0.0, 0.118, 0)], [sand], 24)
    COLLIDERS["KUM_SAATI"] = [c_cyl(0.048, 0.19, (0, 0, 0.095))]
    return plates + posts + [g, s1, s2]


def KUPA_BARDAK(m):
    pr = mat("mug_print", (1, 1, 1), 0.12, tex="mug_print", coat=1.0)
    R, H, t = 0.042, 0.095, 0.004
    prof = [(0, 0, 0, "p"), (R - 0.006, 0, 0), (R, 0.006, 1), (R, H, 0), (R - t, H, 0), (R - t, 0.01, 0), (0, 0.01, 0, "p")]
    mug = lathe("mug", prof, [m["porcelain"], pr], 56, angle_offset=-math.pi / 2)
    handle = torus("handle", 0.026, 0.0065, m["porcelain"], 32, 12, center=(R + 0.008, 0, 0.05), rot=(math.pi / 2, 0, 0), scale=(0.8, 1, 1.1))
    COLLIDERS["KUPA_BARDAK"] = c_ring(R, R - t, H, 0, 12) + [c_box((0.03, 0.012, 0.05), (R + 0.015, 0, 0.05))]
    return [mug, handle]


def KALEMLIK(m):
    R, H = 0.04, 0.105
    perf = mat("CUTOUT_perforated", (1, 1, 1), 0.4, 0.8, tex="perforated_albedo")
    tube = lathe("tube", [(R, 0.004, 0), (R, H, 0)], [perf], 48)
    tube2 = lathe("tube_in", [(R - 0.001, H, 0), (R - 0.001, 0.004, 0)], [perf], 48)
    base = cyl("base", R, 0.006, [m["steel_dark"], m["steel_dark"]], bevel=0.002)
    rim = torus("rim", R, 0.0018, m["steel_dark"], 48, 8, center=(0, 0, H))
    pencils = []
    cols = ["#f2c230", "#2f6fd0", "#d63a2e", "#3aa060"]
    for i, c in enumerate(cols):
        a = i / 4 * math.tau + 0.4
        p = cyl("pencil", 0.0045, 0.15, [mat(f"pencil_{i}", srgb(c), 0.5), mat(f"pencil_{i}", srgb(c), 0.5)], center=(math.cos(a) * 0.018, math.sin(a) * 0.018, 0.006), segments=6)
        p.rotation_euler = (math.sin(a) * 0.15, -math.cos(a) * 0.15, 0)
        tip = lathe("tip", [(0.0045, 0, 0), (0.0, 0.015, 0)], [m["wood_beech"]], 6)
        tip.location = p.location
        tip.rotation_euler = p.rotation_euler
        tip.location = (p.location.x - math.cos(a) * 0.15 * 0.15 * 0, p.location.y, 0.156)
        pencils += [p]
    COLLIDERS["KALEMLIK"] = c_ring(R, R - 0.003, H, 0, 12)
    return [tube, tube2, base, rim] + pencils


def SILGI(m):
    sleeve = mat("eraser_sleeve", (1, 1, 1), 0.6, tex="eraser_sleeve")
    b = box("eraser", (0.065, 0.025, 0.013), {"-y": sleeve, "+y": sleeve, "+z": sleeve, "all": mat("eraser_white", srgb("#f6f6f2"), 0.8)},
            center=(0, 0, 0.0065), bevel=0.002)
    COLLIDERS["SILGI"] = [c_box((0.065, 0.025, 0.013), (0, 0, 0.0065))]
    return [b]


def BANT_RULOSU(m):
    tape = mat("TAPE_amber", srgb("#d9a85c"), 0.2)
    core = mat("tape_core", (1, 1, 1), 0.85, tex="tape_side")
    prof = [(0.038, 0, 1), (0.055, 0, 0), (0.055, 0.048, 0), (0.038, 0.048, 1), (0.034, 0.048, 1), (0.034, 0.0, 1)]
    t = lathe("tape", prof, [tape, core], 56, closed=True)
    COLLIDERS["BANT_RULOSU"] = c_ring(0.055, 0.034, 0.048, 0, 12, 0.0001)[1:]
    return [t]


ALL = [KITAP, CAY_BARDAGI, CAY_TABAGI, CELIK_TENCERE, ZEYTIN_TENEKESI, CAYDANLIK, CAM_KAVANOZ, SEKERLIK, CEZVE, MERDANE, TERLIK,
       NOSTALJIK_RADYO, DENGE_BLOKU, TAHTA_KAMYON, OYUNCAK_ROKET, HARF_KUPU, TAVLA_ZARI, TOPAC, OYUNCAK_ORDEK, BASKET_TOPU, KUCUK_TOP,
       TAKIM_CANTASI, TERAZI_AGIRLIGI, TAS, SPREY_BOYA, SARJLI_MATKAP, INGILIZ_ANAHTARI, MOTOR_YAGI, ARABA_TEKERI,
       ZIMBA, KLASOR, MASA_SAATI, NAZAR_BONCUGU, KUM_SAATI, KUPA_BARDAK, KALEMLIK, SILGI, BANT_RULOSU] + make_items3(COLLIDERS, c_box, c_cyl, c_ring) + ALL_PLUSH


def main():
    only = set(a.upper() for a in sys.argv[1:] if not a.startswith('--'))
    reset()
    for fn in ALL:
        if only and fn.__name__ not in only:
            continue
        clear_scene()
        objs = fn(COLLIDERS) if fn in ALL_PLUSH else fn(M())
        path, dims = export(fn.__name__, objs, separate=SEPARATE.get(fn.__name__), ao="--no-ao" not in sys.argv)
        print(f"{fn.__name__:18s} {dims[0]:.3f} x {dims[1]:.3f} x {dims[2]:.3f}")
    save_colliders()


if __name__ == "__main__":
    main()
