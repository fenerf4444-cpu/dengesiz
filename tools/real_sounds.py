"""Gerçek kayıtlardan (CC0 / kamu malı) oyun sesleri üretir.
    python3 tools/real_sounds.py KAYNAK_KLASORU
Kaynak: github.com/lavenderdotpet/CC0-Public-Domain-Sounds (Kenney, rubberduck/OpenGameArt, BB & CaptSubtle paketleri; hepsi CC0).
Her tarif: katmanlar [(dosya, mod, kazanç_dB, süre)] ; mod "hit" = kayıttaki en güçlü tek vuruşu ayıkla, "all" = tamamını al."""
import os, subprocess, sys, wave
import numpy as np

SR = 44100
SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "game", "assets", "sounds")
K = "kenney_impactsounds/Audio/impact"
R = "kenney_rpgaudio/Audio/"
B = "75-cc0-breaking-falling-hit-sfx/bfh1_"
A = "100-CC0-SFX/"
A2 = "100-cc0-sfx-2/sfx100v2_"
WM = "100-CC0-wood-metal-SFX/"
RT = "BB_Retail Therapy Sample Pack/"
ME = "Micro Pack - CaptSubtle - Melon/"
CAN = "Micro Pack - Small Can/"
TB = "bb - Toolbox Rummaging (Sept 2021)/"
BK = "bb - Books, Paper, Writing (Jan 2021)/"
PB = "bb - Pill Bottles (Jun 2021)/"
RC = "bb - Rubik's Cube (Feb 2021)/"
SL = "40-cc0-water-splash-slime-sfx/"
_cache = {}


def load(p):
    if p not in _cache:
        r = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(SRC, p), "-af", "highpass=f=42", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True)
        x = np.frombuffer(r.stdout, np.float32).astype(np.float64)
        if len(x) < 100:
            raise SystemExit("okunamadı: " + p + r.stderr.decode()[:200])
        _cache[p] = x
    return _cache[p]


def env(x, n=220):
    m = max(len(x) // n, 1)
    return np.array([np.sqrt(np.mean(x[i * n:(i + 1) * n] ** 2) + 1e-14) for i in range(m)])


def take(p, mode, dur):
    x = load(p)
    n = 220                                   # 5 ms
    e = env(x, n)
    if mode in ("hit", "from"):            # "from": en güçlü vuruştan başla, ardını kesme (tıkırtılar)
        k = int(np.argmax(e))
        a = k
        while a > 0 and k - a < 6 and e[a - 1] > 0.06 * e[k]:
            a -= 1
        b = min(len(e), a + int(dur * SR / n))
        for i in range(k + 22, b if mode == "hit" else 0):             # sonraki vuruş başlarsa kes
            if e[i] > 3.0 * e[max(k, i - 6):i].min() and e[i] > 0.4 * e[k]:
                b = i - 1
                break
        y = x[a * n:b * n].copy()
    else:
        k = int(np.argmax(e > 0.05 * e.max()))
        y = x[max(0, k * n - 100):][:int(dur * SR)].copy()
    y = y / (np.abs(y).max() + 1e-9)
    f = min(len(y) // 3, int(.06 * SR))
    y[-f:] *= np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    y[:44] *= np.linspace(0, 1, 44)
    return y


def mix(layers):
    parts = [(take(p, m, d) * 10 ** (g / 20), int(o * SR)) for (p, m, g, d, *r) in layers for o in [r[0] if r else 0.0]]
    out = np.zeros(max(len(y) + o for y, o in parts))
    for y, o in parts:
        out[o:o + len(y)] += y
    return out


def phone(x):
    """Telefon hoparlörü ~200 Hz altını duyuramaz: tok seslere doygunlukla üst harmonik ekle, dipteki uğultuyu kıs."""
    n = len(x) * 2
    S = np.fft.rfft(x, n)
    f = np.fft.rfftfreq(n, 1 / SR)
    P = np.abs(S) ** 2
    cen = (P * f).sum() / P.sum()
    if cen > 700:
        return x
    k = min(1.0, (700 - cen) / 450)
    x = x / np.abs(x).max()
    h = np.fft.rfft(np.tanh(x * 7.0), n)
    band = (f / 260) ** 2 / (1 + (f / 260) ** 2) / (1 + (f / 3200) ** 2)      # 260-3200 Hz
    low = (f / 85) ** 2 / (1 + (f / 85) ** 2)
    return np.fft.irfft(S * low, n)[:len(x)] * (1 - .35 * k) + np.fft.irfft(h * band, n)[:len(x)] * .8 * k


def write(name, x, peak=0.88):
    x = phone(x)
    x = x / (np.abs(x).max() + 1e-9) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def H(p, g=0.0, d=.6):
    return (p, "hit", g, d)


def L(p, g=0.0, d=.4):
    return (p, "from", g, d)


def group(name, recipes):
    for i, r in enumerate(recipes):
        write(f"{name}_{i}", mix(r if isinstance(r, list) else [r]))


def loop(name, p, dur, start=0.0):
    x = load(p)
    e = env(x)
    s = int(start * SR)
    f = int(.12 * SR)
    y = x[s:s + int(dur * SR) + f].copy()
    # düzeyi dengele, uçları çapraz geçişle birleştir -> dikişsiz döngü
    t = np.linspace(0, 1, f)
    body = y[:len(y) - f]
    body[:f] = body[:f] * np.sqrt(t) + y[len(y) - f:] * np.sqrt(1 - t)
    write(name, body, .7)


def k(name, n=4):
    return [H(f"{K}{name}_{i:03d}.ogg") for i in range(n)]


def main():
    group("hit_glass_soft", k("Glass_light"))
    group("hit_glass_hard", [H(A + "glass_01.ogg"), H(A + "glass_02.ogg"), H(A2 + "glass_01.ogg"), H(A2 + "glass_04.ogg")])
    group("hit_ceramic_soft", [H(RT + "Ceramic Bowl 2.wav", d=.4), H(RT + "Ceramic Bowl 5.wav", d=.35), H(A + "dishes_04.ogg", d=.3), H(A2 + "glass_02.ogg", d=.3)])
    group("hit_ceramic_hard", [H(RT + "Ceramic Bowl 1.wav"), H(RT + "Ceramic Bowl 3.wav"), H(A + "dishes_01.ogg"), H(RT + "Ceramic Bowl 4.wav")])
    group("hit_metal_soft", k("Metal_light"))
    group("hit_metal_hard", [H(K + "Metal_medium_000.ogg"), H(K + "Metal_heavy_001.ogg"), [H(WM + "metal_hit_03.ogg"), H(K + "Plate_medium_001.ogg", -8)],
                             [H(B + "metal_hit_03.ogg"), H(K + "Plate_medium_000.ogg", -8)]])
    group("hit_tin_soft", [H(CAN + "Small Can - Dent 1.wav"), H(CAN + "Small Can - Flick.wav"), H(CAN + "Small Can - Flick Tab.wav"), H(K + "Tin_medium_001.ogg")])
    group("hit_tin_hard", [[H(CAN + "Small Can - Dent 2.wav"), H(K + "Tin_medium_000.ogg", -4)], [H(CAN + "Small Crushed Can - Dropping.wav", d=.35), H(K + "Tin_medium_003.ogg", -3)],
                           H(K + "Tin_medium_002.ogg"), [H(CAN + "Small Can - Tap on Tile.wav"), H(K + "Tin_medium_003.ogg", -5)]])
    group("hit_wood_soft", k("Wood_light"))
    group("hit_wood_hard", [H(K + "Wood_medium_000.ogg"), H(WM + "wood_hit_03.ogg"), H(K + "Wood_medium_002.ogg"), H(WM + "wood_hit_07.ogg")])
    group("hit_plastic_soft", [H(RT + "Plastic Thump 3.wav"), H(RT + "Plastic Thump 6.wav"), H(RT + "Plastic Case 3.wav"), H(K + "Generic_light_000.ogg")])
    group("hit_plastic_hard", [H(RT + "Plastic Clatter 1.wav"), H(RT + "Plastic Case 2.wav"), H(RT + "Plastic Rattle 2.wav"), H(RT + "Plastic Thump 8.wav")])
    group("hit_paper_soft", [H(R + "bookPlace1.ogg"), H(R + "bookPlace3.ogg"), H(BK + "Softcover Tap 1.wav"), H(BK + "Softcover Tap 2.wav")])
    group("hit_paper_hard", [H(R + "bookClose.ogg"), H(R + "bookPlace2.ogg"), [H(BK + "Hardcover Tap 1.wav"), H(K + "Soft_medium_001.ogg", -5)], [H(BK + "Hardcover Tap 2.wav"), H(K + "Soft_medium_002.ogg", -5)]])
    cloth = [R + "cloth2.ogg", R + "cloth4.ogg", R + "cloth1.ogg", R + "cloth3.ogg"]
    group("hit_plush_soft", [[H(K + f"Soft_medium_{i:03d}.ogg"), H(cloth[i], -12, .2)] for i in range(4)])
    group("hit_plush_hard", [[H(K + f"Soft_heavy_{i:03d}.ogg", d=.3), H(cloth[i], -8, .25)] for i in range(4)])
    group("hit_bread_soft", [[H(K + f"Soft_medium_{(i + 1) % 4:03d}.ogg"), H(BK + "Softcover Tap 1.wav", -12, .2)] for i in range(4)])
    group("hit_bread_hard", [[H(K + f"Soft_heavy_{(i + 2) % 4:03d}.ogg", d=.25), H(R + "bookPlace1.ogg", -10, .2)] for i in range(4)])
    group("hit_rubber_soft", k("Punch_medium"))
    group("hit_rubber_hard", k("Punch_heavy"))
    group("hit_stone_soft", [H(B + "rock_falling_02.ogg", d=.25), H(B + "rock_falling_04.ogg", d=.25), H(B + "rock_hit_01.ogg"), H(B + "rock_falling_06.ogg", d=.25)])
    group("hit_stone_hard", [[H(B + f"rock_falling_{n}.ogg", d=.35), H(K + f"Mining_00{i}.ogg", -5, .35)] for i, n in enumerate(("08", "07", "09", "02"))])
    group("hit_melon_soft", [H(ME + "Tap the Melon 1.wav", d=.25), H(ME + "Knock the Melon 2.wav", d=.25), H(ME + "Knock the Melon 3.wav", d=.25), H(ME + "Tap the Melon 2.wav", d=.25)])
    group("hit_melon_hard", [H(ME + "Hammer Strike.wav", d=.4), H(ME + "Slap the Melon 1.wav"), H(ME + "Slap the Melon 2.wav"), H(ME + "Slap the Melon 3.wav")])
    # masa ve zemin gövde sesi (eşyanın kendi sesinin altına eklenir)
    group("table_ceviz_masa", [H(K + f"Wood_heavy_{i:03d}.ogg") for i in range(4)])
    group("table_mermer_tezgah", [H(K + f"Mining_{i:03d}.ogg", d=.22) for i in range(4)])
    group("table_dogal_traverten", [H(K + f"Mining_{3 - i:03d}.ogg", d=.26) for i in range(4)])
    group("table_celik_tezgah", [H(K + f"Plate_medium_{i:03d}.ogg", d=.4) for i in range(4)])
    group("table_cuha_ortu", [H(K + f"Soft_medium_{i:03d}.ogg") for i in range(4)])
    group("floor_thud", [[H(K + f"Plank_medium_{i:03d}.ogg", d=.4), H(K + f"Punch_heavy_{i:03d}.ogg", -6, .3)] for i in range(4)])
    # kırılmalar
    G = lambda n, d=1.0: (B + n + ".ogg", "all", 0, d)
    group("shatter_glass", [[G("glass_breaking_03"), (B + "glass_falling_02.ogg", "all", -7, 1, .16)], [G("glass_breaking_04"), (B + "glass_hit_01.ogg", "all", -2, 1)],
                            [G("glass_breaking_06"), (B + "glass_falling_04.ogg", "all", -8, 1, .22)], [G("glass_breaking_01"), (B + "glass_falling_03.ogg", "all", -5, 1, .12)]])
    group("shatter_ceramic", [[G("breaking_01"), (B + "falling_01.ogg", "all", -8, 1, .12)], [G("breaking_03"), (B + "falling_07.ogg", "all", -8, 1, .1)],
                              [G("breaking_02"), (B + "falling_04.ogg", "all", -6, 1, .08)]])
    group("shatter_melon", [[(ME + "Hammer Strike.wav", "hit", 0, .4), (ME + "Rip and Tear 2.wav", "all", -3, .9), (SL + "splash_10.ogg", "all", -7, 1, .05)],
                            [(ME + "Slap the Melon 3.wav", "hit", 0, .4), (SL + "slime_05.ogg", "all", -3, 1, .03), (SL + "splash_12.ogg", "all", -8, 1, .08)]])
    group("shatter_egg", [[(WM + "wood_cracking_01.ogg", "all", 0, .4), (SL + "slime_01.ogg", "all", -4, .6, .04)], [(WM + "wood_cracking_03.ogg", "all", 0, .4), (SL + "slime_02.ogg", "all", -4, .6, .08)]])
    group("coins", [("80-CC0-RPG-SFX/item_coins_04.ogg", "all", 0, 1.6), ("80-CC0-RPG-SFX/item_coins_02.ogg", "all", 0, 1), ("80-CC0-RPG-SFX/item_coins_03.ogg", "all", 0, 1)])
    # eşyaya özel
    group("ball_bounce", [H(RT + "Bouncy Ball 2.wav", d=.35), H(RT + "Bouncy Ball 3.wav", d=.35), H(RT + "Bouncy Ball 1.wav", d=.35)])
    group("lid_clang", [(R + f"metalPot{i}.ogg", "from", 0, .8) for i in (1, 2, 3)])
    group("lid_rattle", [L(RT + "Metal Lid 1.wav", d=.4), L(RT + "Metal Lid 2.wav", d=.4), L(RT + "Metal Lid 3.wav", d=.4)])
    write("lid_wobble", mix([(WM + "metal_falling_01.ogg", "all", 0, 1.8)]))
    group("bell_ding", [(A + "bell_01.ogg", "all", 0, 1.3), (A + "bell_02.ogg", "all", 0, .5)])
    group("glass_tink", [H(B + "glass_hit_01.ogg"), H(B + "glass_hit_02.ogg"), H(A2 + "glass_06.ogg")])
    group("spray_rattle", [L(RT + "Rattle 1.wav", d=.4), L(RT + "Rattle 2.wav", d=.4)])
    group("pencil_rattle", [L(RT + "Plastic Rattle 3.wav", d=.4), L(RT + "Rattling Cheap Wood 1.wav", d=.4)])
    group("tool_rattle", [(TB + "Rummage 4.wav", "from", 0, .6), (TB + "Shake Nail Box 1.wav", "from", 0, .5)])
    group("sugar_rattle", [(PB + "Vitamin B - Shake 1.wav", "from", 0, .4), (PB + "Prescription - Shake 1.wav", "from", 0, .4)])
    group("cube_rattle", [(RC + "Small Cube - Twist 2.wav", "all", 0, .4), (RC + "Small Cube - Twist 9.wav", "all", 0, .5)])
    write("staple_click", mix([(TB + "SNAP.wav", "hit", 0, .3)]))
    group("slide_paper", [(R + "bookFlip2.ogg", "all", 0, .5)])
    group("creak", [(R + f"creak{i}.ogg", "all", 0, 1.4) for i in (1, 2, 3)])
    group("tick", [H(A + "switch_01.ogg"), H(A + "switch_02.ogg")])
    loop("roll_tin", CAN + "Small Can - Roll on Tile 2.wav", 2.0, .3)
    loop("roll_wood", RT + "Muted Rolling 1.wav", 1.6, .2)
    # kalp atışı: iki gerçek yumuşak vuruş ("lap-dap")
    a, b = take(K + "Soft_heavy_003.ogg", "hit", .3), take(K + "Soft_heavy_002.ogg", "hit", .3)
    hb = np.zeros(int(.62 * SR)); hb[:len(a)] += a; o = int(.24 * SR); hb[o:o + len(b)] += b * .7
    write("heartbeat", hb)
    w = "Micro Pack - Organic Wooshes"
    fs = ["Swish 1.wav", "Swish 3.wav", "Classic Swish 1.wav"]
    group("whoosh", [(f"{w}/{f}", "all", 0, .6) for f in fs])
    print("ok", fs)


main()
