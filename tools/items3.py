"""3. sürüm eşyaları (13 adet). build_models.py tarafından yüklenir."""
import math
from blender_lib import mat, srgb, lathe, box, sphere, torus, cyl


def make(C, c_box, c_cyl, c_ring):
    """Model fonksiyonlarını döndürür; C = COLLIDERS sözlüğü."""

    def SEMAVER(m):
        br = m["brass"]
        body = lathe("body", [(0, .03, 0, "p"), (.052, .03, 0), (.05, .036, 0), (.03, .046, 0), (.034, .056, 0), (.062, .075, 0), (.07, .1, 0),
                              (.071, .15, 0), (.066, .178, 0), (.072, .184, 0), (.073, .19, 0), (.064, .194, 0), (.05, .204, 0), (.034, .21, 0),
                              (.033, .236, 0), (.044, .24, 0), (.046, .246, 0), (.04, .25, 0), (0, .25, 0, "p")], [br], 64)
        base = box("base", (.12, .12, .014), {"all": br}, center=(0, 0, .025), bevel=.004)
        feet = [sphere("foot", .011, br, center=(x * .048, y * .048, .0105), segments=16, rings=10) for x in (-1, 1) for y in (-1, 1)]
        bands = [torus("band", r, .0022, br, 56, 8, center=(0, 0, z)) for r, z in ((.0712, .1), (.0716, .148))]
        hs = []
        for s in (-1, 1):
            hs.append(torus("h", .02, .0042, br, 24, 10, center=(s * .084, 0, .15), rot=(math.pi / 2, 0, 0)))
            hs.append(cyl("hw", .0072, .03, [m["wood_walnut"], m["wood_walnut"]], center=(s * .104, 0, .135), segments=16, bevel=.002))
        tap = cyl("tap", .0065, .045, [br, br], center=(0, -.064, .085), rot=(math.pi / 2, 0, 0), segments=16, bevel=.0015)
        tapd = cyl("tapd", .005, .02, [br, br], center=(0, -.103, .068), segments=14)
        key = box("key", (.026, .005, .01), {"all": br}, center=(0, -.097, .1), bevel=.0015)
        keys = cyl("keys", .003, .012, [br, br], center=(0, -.097, .088), segments=10)
        C["SEMAVER"] = [c_box((.12, .12, .034), (0, 0, .017)), c_cyl(.04, .04, (0, 0, .054)), c_cyl(.071, .12, (0, 0, .134)), c_cyl(.044, .056, (0, 0, .222)),
                        c_box((.21, .02, .045), (0, 0, .15)), c_box((.012, .05, .03), (0, -.085, .083))]
        return [body, base, tap, tapd, key, keys] + feet + bands + hs

    def KUMBARA(m):
        p = mat("pig_pink", srgb("#ef8fa3"), .14, coat=1.0)
        dk = mat("pig_dark", srgb("#c95f78"), .2, coat=1.0)
        blk = mat("pig_eye", srgb("#1a1416"), .08, coat=1.0)
        o = [sphere("b", .05, p, center=(0, 0, .062), scale=(1.22, 1.0, .94)),
             sphere("hd", .034, p, center=(.056, 0, .073), scale=(.9, 1.05, 1.0), segments=32, rings=16),
             cyl("sn", .0145, .016, [dk, p], center=(.08, 0, .067), rot=(0, math.pi / 2, 0), segments=28, bevel=.004)]
        for y in (-1, 1):
            o.append(sphere("ns", .0032, blk, center=(.0962, y * .0055, .068), scale=(.4, 1, 1.3), segments=12, rings=8))
            o.append(sphere("ey", .0042, blk, center=(.0795, y * .0185, .0875), segments=14, rings=8))
            o.append(sphere("ea", .013, dk, center=(.05, y * .026, .102), scale=(.45, .9, 1.15), segments=18, rings=10))
            for x in (-.032, .034):
                o.append(cyl("lg", .013, .034, [dk, p], center=(x, y * .024, 0), segments=24, bevel=.004))
        o.append(box("slot", (.032, .0035, .003), {"all": blk}, center=(-.004, 0, .1085), bevel=.0008))
        o.append(torus("tail", .0075, .0026, p, 20, 8, center=(-.064, 0, .072), rot=(math.pi / 2, 0, 0)))
        C["KUMBARA"] = [c_box((.09, .072, .026), (.001, 0, .013)), c_cyl(.045, .1, (0, 0, .062), "x"), c_box((.075, .05, .02), (0, 0, .099)),
                        c_box((.045, .06, .055), (.068, 0, .072))]
        return o

    def KARPUZ(m):
        rind = mat("melon_rind", (1, 1, 1), .28, tex="melon_rind", coat=.4)
        flesh = mat("melon_flesh", (1, 1, 1), .22, tex="melon_flesh")
        R = .088
        # alttan üste: hafif düzleşmiş taban, yarım küre kabuk, üstte kesit
        prof = [(0, .0, 0)]
        for i in range(1, 15):
            a = i / 14 * math.pi / 2
            prof.append((R * math.sin(a), max(0.0, R - R * math.cos(a) - .004), 0))
        top = prof[-1][1]
        prof[-1] = (R, top, 1, "p")
        prof += [(0, top + .0006, 1, "p")]
        C["KARPUZ"] = [c_cyl(.034, .012, (0, 0, .006)), c_cyl(.058, .018, (0, 0, .021)), c_cyl(.075, .022, (0, 0, .041)), c_cyl(.087, .032, (0, 0, .068))]
        return [lathe("melon", prof, [rind, flesh], 72)]

    def TAVA(m):
        iron = mat("cast_iron", srgb("#26262a"), .5, .75)
        R, H = .1, .032
        pan = lathe("pan", [(0, 0, 0, "p"), (R - .018, 0, 0), (R - .006, .006, 0), (R, H, 0), (R - .003, H + .001, 0), (R - .0055, H - .002, 0),
                            (R - .012, .009, 0), (R - .022, .005, 0), (0, .005, 0, "p")], [iron], 64)
        h = box("handle", (.13, .022, .011), {"all": m["wood_walnut"]}, center=(R + .085, 0, .031), bevel=.005)
        n = box("neck", (.036, .014, .008), {"all": iron}, center=(R + .012, 0, .029), bevel=.002)
        r = torus("ring", .008, .0022, m["steel"], 20, 8, center=(R + .157, 0, .031))
        C["TAVA"] = c_ring(R - .002, R - .008, H, 0, 14) + [c_box((.15, .02, .012), (R + .072, 0, .03))]
        return [pan, h, n, r]

    def MATRUSKA(m):
        t = mat("matruska", (1, 1, 1), .16, tex="matruska", coat=1.0)
        wood = m["wood_beech"]
        d = lathe("doll", [(0, 0, 1, "p"), (.03, 0, 0), (.034, .004, 0), (.0385, .025, 0), (.04, .045, 0), (.037, .066, 0), (.0305, .082, 0),
                           (.0285, .09, 0), (.0305, .1, 0), (.0305, .11, 0), (.026, .122, 0), (.016, .131, 0), (.006, .1345, 0), (0, .135, 0)],
                  [t, wood], 56, angle_offset=-math.pi / 2 - math.pi)
        seam = torus("seam", .0392, .0007, m["black_plastic"], 56, 6, center=(0, 0, .056))
        C["MATRUSKA"] = [c_cyl(.034, .012, (0, 0, .006)), c_cyl(.039, .055, (0, 0, .04)), c_cyl(.03, .054, (0, 0, .095)), c_cyl(.014, .012, (0, 0, .128))]
        return [d, seam]

    def ZEKA_KUPU(m):
        s = .058
        f = {k: mat(f"cube_{i}", (1, 1, 1), .28, tex=f"cube_{i}", coat=.6) for i, k in enumerate(("-y", "+x", "+y", "-x", "+z", "-z"))}
        o = [box("cube", (s, s, s), f, center=(0, 0, s / 2), bevel=.003)]
        C["ZEKA_KUPU"] = [c_box((s, s, s), (0, 0, s / 2))]
        return o

    def TUGLA(m):
        b = mat("brick", (1, 1, 1), .95, tex="brick_albedo", normal="brick_normal", normal_strength=1.2)
        hole = mat("brick_hole", srgb("#2a110b"), 1.0)
        W, D, H = .19, .09, .056
        o = [box("brick", (W, D, H), {"all": b}, center=(0, 0, H / 2), bevel=.003, segments=2)]
        for x in (-.055, 0, .055):
            o.append(cyl("hole", .0135, .0008, [hole, hole], center=(x, 0, H - .0004), segments=28))
            o.append(torus("rim", .0138, .0012, b, 28, 6, center=(x, 0, H - .0002)))
        C["TUGLA"] = [c_box((W, D, H), (0, 0, H / 2))]
        return o

    def SAKSI(m):
        ter = mat("terracotta", srgb("#b8623a"), .85)
        soil = mat("soil", srgb("#33221a"), 1.0)
        cac = mat("cactus", srgb("#4c8a4a"), .7)
        sp = mat("cactus_spine", srgb("#efe6c4"), .6)
        fl = mat("cactus_flower", srgb("#ea4d86"), .6)
        pot = lathe("pot", [(0, 0, 0, "p"), (.03, 0, 0), (.032, .002, 0), (.041, .056, 0), (.046, .057, 0), (.047, .073, 0), (.0455, .075, 0),
                            (.041, .075, 0), (.04, .066, 1, "p"), (0, .068, 1, "p")], [ter, soil], 56)
        o = [pot]
        # dilimli kaktüs gövdesi
        import bmesh, bpy  # noqa: E401
        ob = sphere("cactus", .03, cac, center=(0, 0, .095), scale=(1, 1, 1.12), segments=72, rings=24)
        for v in ob.data.vertices:
            a = math.atan2(v.co.y, v.co.x)
            k = 1 + .1 * math.cos(a * 12)
            v.co.x *= k
            v.co.y *= k
        o.append(ob)
        for i in range(12):
            a = i / 12 * math.tau
            for j in range(5):
                e = -.5 + j * .36
                r = .033 * math.cos(e)
                x, y, z = math.cos(a) * r, math.sin(a) * r, .095 + .0336 * math.sin(e)
                for t in (-.5, .5):
                    s = cyl("spn", .00035, .006, [sp], center=(x, y, z), segments=4, rot=(0, math.pi / 2 - e + t * .7, a + t * .5))
                    o.append(s)
        o += [sphere("fl", .008, fl, center=(.004, -.004, .131), scale=(1, 1, .6), segments=16, rings=8)]
        C["SAKSI"] = [c_cyl(.034, .03, (0, 0, .015)), c_cyl(.041, .028, (0, 0, .043)), c_cyl(.0465, .018, (0, 0, .066)), c_cyl(.03, .042, (0, 0, .095)),
                      c_cyl(.017, .014, (0, 0, .123))]
        return o

    def GAZOZ_SISESI(m):
        g = mat("GLASS_bottle", srgb("#2f8f5c"), .04)
        liq = mat("soda", srgb("#dff2dc"), .05)
        lab = mat("label_gazoz", (1, 1, 1), .55, tex="label_gazoz")
        cap = mat("crown_cap", srgb("#c62a30"), .3, .6)
        b = lathe("bottle", [(0, .002, 0, "p"), (.024, 0, 0), (.029, .005, 0), (.0295, .1, 0), (.027, .122, 0), (.016, .15, 0), (.0125, .17, 0),
                             (.0125, .19, 0), (.014, .192, 0), (.014, .197, 0), (.0125, .199, 0), (0, .199, 0, "p")], [g], 48)
        lb = lathe("label", [(.0298, .04, 0), (.0298, .088, 0)], [lab], 48)
        lq = lathe("soda", [(0, .006, 0, "p"), (.0265, .006, 0), (.0268, .1, 0), (.0245, .12, 0), (.0165, .142, 0), (0, .142, 0, "p")], [liq], 32)
        c = lathe("cap", [(.0148, .193, 0), (.0152, .195, 0), (.014, .202, 0), (0, .2035, 0)], [cap], 21, smooth=False)
        C["GAZOZ_SISESI"] = [c_cyl(.0292, .12, (0, 0, .06)), c_cyl(.021, .03, (0, 0, .135)), c_cyl(.0145, .054, (0, 0, .1765))]
        return [lq, b, lb, c]

    def KONSERVE(m):
        lab = mat("label_can", (1, 1, 1), .42, tex="label_can")
        R, H = .042, .112
        prof = [(0, .002, 0, "p"), (R - .003, .002, 0), (R - .002, 0, 0), (R + .001, .001, 0), (R + .001, .004, 0), (R - .0006, .006, 1), (R - .0006, H - .006, 0),
                (R + .001, H - .004, 0), (R + .001, H - .001, 0), (R - .002, H, 0), (R - .003, H - .003, 0, "p"), (R * .62, H - .0024, 0, "p"), (R * .6, H - .0034, 0, "p"), (0, H - .003, 0, "p")]
        can = lathe("can", prof, [m["tin"], lab], 64)
        tab = torus("tab", .0075, .0014, m["steel"], 24, 8, center=(0, .017, H - .0012), scale=(.8, 1.25, 1))
        C["KONSERVE"] = [c_cyl(R + .001, H, (0, 0, H / 2))]
        return [can, tab]

    def YUMURTA(m):
        egg = mat("egg_shell", srgb("#e6bd96"), .55)
        cup = lathe("cup", [(0, 0, 0, "p"), (.021, 0, 0), (.022, .003, 0), (.011, .01, 0), (.01, .016, 0), (.019, .026, 0), (.0245, .042, 1), (.0238, .043, 1),
                            (.022, .04, 0), (.016, .028, 0), (0, .022, 0, "p")], [m["porcelain"], m["gold"]], 48)
        prof = []
        for i in range(25):
            a = -math.pi / 2 + i / 24 * math.pi
            z = math.sin(a)
            r = math.cos(a) * (1 - .13 * z)
            prof.append((max(0, .0215 * r), .052 + .0285 * z, 0))
        e = lathe("egg", prof, [egg], 40)
        C["YUMURTA"] = [c_cyl(.0215, .008, (0, 0, .004)), c_cyl(.014, .016, (0, 0, .016)), c_cyl(.024, .02, (0, 0, .034)), c_cyl(.0195, .02, (0, 0, .053)), c_cyl(.012, .016, (0, 0, .0705))]
        return [cup, e]

    def RESEPSIYON_ZILI(m):
        base = cyl("base", .044, .012, [m["black_plastic"], m["black_plastic"]], segments=56, bevel=.004)
        prof = [(.041, .0145, 0)]
        for i in range(1, 13):
            a = i / 12 * math.pi / 2
            prof.append((.041 * math.cos(a) if i < 12 else 0, .0145 + .031 * math.sin(a), 0))
        dome = lathe("dome", prof, [m["chrome"]], 64)
        rim = torus("rim", .041, .0014, m["chrome"], 64, 8, center=(0, 0, .0145))
        st = cyl("st", .0032, .009, [m["steel"], m["steel"]], center=(0, 0, .044), segments=14)
        bt = cyl("bt", .0095, .006, [m["chrome"], m["chrome"]], center=(0, 0, .052), segments=28, bevel=.002)
        C["RESEPSIYON_ZILI"] = [c_cyl(.044, .014, (0, 0, .007)), c_cyl(.039, .014, (0, 0, .021)), c_cyl(.029, .016, (0, 0, .036)), c_cyl(.0095, .014, (0, 0, .051))]
        return [base, dome, rim, st, bt]

    def EKMEK(m):
        cr = mat("bread", (1, 1, 1), .85, tex="bread_albedo", normal="bread_normal", normal_strength=.8)
        cut = mat("bread_cut", srgb("#f0d9ac"), .95)
        L, W, H = .25, .1, .078
        ob = sphere("loaf", 1.0, cr, segments=56, rings=36)
        for v in ob.data.vertices:
            x, y, z = v.co
            # süper-elips: uçları yuvarlak, tabanı düz somun
            f = lambda t, p: math.copysign(abs(t) ** p, t)
            v.co.x = f(x, .72) * L / 2
            v.co.y = f(y, .8) * W / 2
            z2 = f(z, .62)
            v.co.z = H * .38 + z2 * (H * .62 if z2 > 0 else H * .38)
        o = [ob]
        for i, x in enumerate((-.066, -.022, .022, .066)):
            s = sphere("cut", .012, cut, center=(x, 0, H * .955 - abs(x) * .04), scale=(.62, 2.5, .3), segments=20, rings=10)
            s.rotation_euler = (0, 0, .42)
            o.append(s)
        C["EKMEK"] = [c_box((.21, .078, .03), (0, 0, .015)), c_box((.225, .092, .03), (0, 0, .035)), c_box((.17, .06, .03), (0, 0, .063))]
        return o

    return [SEMAVER, KUMBARA, KARPUZ, TAVA, MATRUSKA, ZEKA_KUPU, TUGLA, SAKSI, GAZOZ_SISESI, KONSERVE, YUMURTA, RESEPSIYON_ZILI, EKMEK]
