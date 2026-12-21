"""Physically-modelled impact sounds for Dengesiz (modal synthesis), 44.1 kHz 16-bit WAV.
Each material: an exciter (filtered noise click whose brightness grows with impact force) feeding a bank of
damped, slightly detuned inharmonic modes. Several variations per material so no two hits sound the same.
Run: python3 tools/sounds.py"""
import os
import wave
import numpy as np

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "assets", "sounds")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(34)


def write_wav(name, x, stereo=False):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) + 1e-9
    x = x / peak * 0.89
    x = np.tanh(x * 1.1) / np.tanh(1.1)
    data = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(2 if stereo else 1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def onepole_lp(x, fc):
    a = np.exp(-2 * np.pi * fc / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def svf_bp(x, fc, q=2.0):
    """Chamberlin state-variable band-pass (2x oversampled for stability)"""
    f = 2 * np.sin(np.pi * fc / (SR * 2))
    low = band = 0.0
    y = np.zeros_like(x)
    damp = 1.0 / q
    for i in range(len(x)):
        for _ in range(2):
            low += f * band
            high = x[i] - low - damp * band
            band += f * high
        y[i] = band
    return y


def exciter(dur, brightness, sharp=0.0015):
    n = int(SR * dur)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    env = np.exp(-t / sharp)
    x = noise * env
    return onepole_lp(x, brightness)


def modes(freqs, decays, amps, dur, detune=0.003, beat=True):
    n = int(SR * dur)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for f, d, a in zip(freqs, decays, amps):
        ph = rng.uniform(0, 2 * np.pi)
        out += a * np.exp(-t / d) * np.sin(2 * np.pi * f * t + ph)
        if beat:  # slightly detuned twin mode -> natural beating of real objects
            f2 = f * (1 + rng.uniform(-detune, detune))
            out += a * 0.45 * np.exp(-t / (d * 0.9)) * np.sin(2 * np.pi * f2 * t + ph * 1.3)
    return out


def attack(x, ms=0.6):
    n = max(1, int(SR * ms / 1000))
    x[:n] *= np.linspace(0, 1, n)
    return x


def pad(x, dur):
    n = int(SR * dur)
    if len(x) < n:
        x = np.concatenate([x, np.zeros(n - len(x))])
    return x[:n]


MATERIALS = {
    # base mode freqs (Hz), decay (s), amps, exciter brightness, click mix, length
    "GLASS": ([1850, 3320, 5150, 7240, 9600], [0.55, 0.38, 0.26, 0.17, 0.11], [1, 0.7, 0.55, 0.35, 0.2], 9000, 0.35, 1.1),
    "CERAMIC": ([1420, 2610, 3950, 5480], [0.22, 0.15, 0.10, 0.07], [1, 0.75, 0.5, 0.3], 7000, 0.45, 0.6),
    "METAL": ([410, 1090, 1980, 3150, 4560, 6200], [0.9, 0.62, 0.45, 0.32, 0.22, 0.14], [1, 0.8, 0.6, 0.42, 0.3, 0.18], 6000, 0.3, 1.4),
    "WOOD": ([205, 470, 830, 1290], [0.07, 0.045, 0.03, 0.02], [1, 0.6, 0.35, 0.2], 3500, 0.6, 0.25),
    "PLASTIC": ([310, 880, 1760, 2900], [0.05, 0.035, 0.025, 0.015], [1, 0.55, 0.35, 0.2], 4500, 0.55, 0.2),
    "RUBBER": ([95, 170, 320], [0.05, 0.035, 0.02], [1, 0.4, 0.15], 900, 0.4, 0.18),
    "PAPER": ([140, 310, 620], [0.04, 0.025, 0.015], [1, 0.4, 0.2], 1500, 0.75, 0.18),
    "STONE": ([760, 1540, 2620, 3900], [0.035, 0.025, 0.018, 0.012], [1, 0.7, 0.45, 0.3], 5500, 0.7, 0.18),
}


def impact(mat, hard=False):
    freqs, decays, amps, bright, click, dur = MATERIALS[mat]
    scale = rng.uniform(0.9, 1.12)
    f = [x * scale * rng.uniform(0.985, 1.015) for x in freqs]
    d = [x * rng.uniform(0.85, 1.15) * (1.0 if hard else 0.8) for x in decays]
    a = [x * rng.uniform(0.7, 1.0) for x in amps]
    if hard:  # stronger hits excite higher modes more (brighter)
        a = [ai * (1 + 0.6 * i / len(a)) for i, ai in enumerate(a)]
    body = modes(f, d, a, dur)
    ex = exciter(dur, bright * (1.6 if hard else 0.8), 0.0012 if hard else 0.002)
    ex = ex / (np.max(np.abs(ex)) + 1e-9)
    x = body / (np.max(np.abs(body)) + 1e-9) + ex * click * (1.3 if hard else 0.8)
    if mat == "METAL":  # thin-shell rattle (pot lid / tin seam) a few ms later
        r = modes([2300 * scale, 3700 * scale], [0.05, 0.03], [0.3, 0.2], dur)
        off = int(SR * rng.uniform(0.018, 0.04))
        x[off:] += r[:len(x) - off] * (0.6 if hard else 0.3)
    if mat == "WOOD" and rng.random() < 0.5:  # small secondary bounce
        off = int(SR * rng.uniform(0.05, 0.09))
        x[off:] += x[:len(x) - off] * 0.25
    return attack(x)


def table_thud(kind):
    # masa yüzeyi tok sesi: kalın ahşap / mermer / çelik / çuha / traverten
    params = {
        "CEVIZ_MASA": ([92, 210, 395], [0.09, 0.05, 0.03], 1800, 0.5),
        "MERMER_TEZGAH": ([180, 520, 1240, 2300], [0.05, 0.03, 0.02, 0.012], 6000, 0.7),
        "CELIK_TEZGAH": ([150, 640, 1500, 2900], [0.3, 0.2, 0.12, 0.08], 5000, 0.4),
        "CUHA_ORTU": ([80, 170], [0.05, 0.03], 700, 0.3),
        "DOGAL_TRAVERTEN": ([160, 430, 980], [0.05, 0.03, 0.018], 4200, 0.7),
    }[kind]
    f, d, br, click = params
    body = modes(f, d, [1, 0.5, 0.3, 0.2][:len(f)], 0.4)
    ex = exciter(0.4, br, 0.002)
    x = body / np.max(np.abs(body)) + ex / np.max(np.abs(ex)) * click
    return attack(x)


def shatter(kind="GLASS", dur=1.6):
    """multi-stage break: crack burst + falling shards tinkling with decreasing density"""
    n = int(SR * dur)
    L = np.zeros(n)
    R = np.zeros(n)
    crack = exciter(0.25, 12000, 0.006)
    crack = crack / np.max(np.abs(crack))
    first = impact(kind, hard=True)[:int(SR * 0.5)]
    first = first / np.max(np.abs(first))
    L[:len(crack)] += crack * 0.9
    R[:len(crack)] += crack * 0.9
    L[:len(first)] += first * 0.8
    R[:len(first)] += first * 0.8
    count = 34 if kind == "GLASS" else 18
    for i in range(count):
        t0 = 0.02 + (rng.random() ** 1.8) * (dur - 0.3)
        freqs, decays, amps, *_ = MATERIALS[kind]
        sc = rng.uniform(1.3, 3.2)
        tink = modes([f * sc for f in freqs[:3]], [dd * 0.25 for dd in decays[:3]], amps[:3], 0.25, beat=False)
        tink += exciter(0.25, 11000, 0.0006) * 0.5
        tink = attack(tink / (np.max(np.abs(tink)) + 1e-9))
        g = (1 - t0 / dur) ** 1.4 * rng.uniform(0.15, 0.55)
        pan = rng.uniform(-1, 1)
        s = int(t0 * SR)
        e = min(n, s + len(tink))
        L[s:e] += tink[:e - s] * g * (1 - pan) * 0.7
        R[s:e] += tink[:e - s] * g * (1 + pan) * 0.7
    st = np.stack([L, R], axis=1).reshape(-1)
    return st


def squeak():
    dur = 0.32
    t = np.arange(int(SR * dur)) / SR
    f = 1650 + 900 * np.sin(np.pi * t / dur) ** 0.7
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph)
    env = np.sin(np.pi * t / dur) ** 0.5
    x = x * env
    x = svf_bp(x, 2400, 1.5) * 0.7 + x * 0.3
    return attack(x, 3)


def slide(mat):
    dur = 0.6
    n = int(SR * dur)
    noise = rng.standard_normal(n)
    fc = {"RUBBER": 900, "WOOD": 1800, "METAL": 3500, "GLASS": 4500, "PAPER": 2400}.get(mat, 2000)
    x = svf_bp(noise, fc, 1.2)
    t = np.arange(n) / SR
    env = np.minimum(t / 0.05, 1) * np.exp(-t / 0.35)
    return x * env


def music_loop():
    """sakin, sıcak elektrik piyano akorları (Dm9 - G13 - Cmaj9 - Am11), 92 BPM, 4 ölçü, döngü"""
    bpm = 92
    beat = 60 / bpm
    bars = 4
    dur = bars * 4 * beat
    n = int(SR * dur)
    L = np.zeros(n)
    R = np.zeros(n)
    chords = [[50, 57, 60, 64, 69], [43, 53, 59, 64, 67], [48, 55, 59, 62, 64], [45, 55, 60, 62, 67]]
    t_note = np.arange(int(SR * beat * 4)) / SR
    for b, ch in enumerate(chords):
        for k, midi in enumerate(ch):
            f = 440 * 2 ** ((midi - 69) / 12)
            # Rhodes-like: sine + soft bell partial, slow decay
            env = np.exp(-t_note / 2.2) * np.minimum(t_note / 0.01, 1)
            tone = np.sin(2 * np.pi * f * t_note) + 0.25 * np.sin(2 * np.pi * f * 2 * t_note) * np.exp(-t_note / 0.4) \
                + 0.08 * np.sin(2 * np.pi * f * 7.03 * t_note) * np.exp(-t_note / 0.12)
            tone *= env * (0.22 if k == 0 else 0.13)
            s = int(SR * (b * 4 * beat + k * 0.012))
            e = min(n, s + len(tone))
            pan = (k / len(ch)) - 0.5
            L[s:e] += tone[:e - s] * (1 - pan * 0.6)
            R[s:e] += tone[:e - s] * (1 + pan * 0.6)
        # soft brushed hat on off-beats
        for q in range(4):
            s = int(SR * (b * 4 * beat + q * beat + beat / 2))
            hat = exciter(0.08, 9000, 0.01) * 0.05
            e = min(n, s + len(hat))
            L[s:e] += hat[:e - s]
            R[s:e] += hat[:e - s] * 0.8
    # tape warmth
    L = onepole_lp(L, 6000)
    R = onepole_lp(R, 6000)
    return np.stack([L, R], axis=1).reshape(-1)


def plush(hard=False):
    """peluş: dolgu elyafı içeri çöker (alçak, boğuk tok ses) + kumaş hışırtısı, hiç tını yok"""
    dur = 0.35
    n = int(SR * dur)
    t = np.arange(n) / SR
    f0 = rng.uniform(70, 95) * (1.15 if hard else 1.0)
    thump = np.sin(2 * np.pi * f0 * t * (1 - 0.25 * t / dur)) * np.exp(-t / (0.035 if hard else 0.025))
    rust = svf_bp(rng.standard_normal(n), rng.uniform(2600, 3600), 0.9)
    renv = np.minimum(t / 0.004, 1) * np.exp(-t / (0.07 if hard else 0.05))
    puff = onepole_lp(rng.standard_normal(n), 500) * np.exp(-t / 0.02)
    x = thump * 1.0 + rust * renv * (0.22 if hard else 0.14) / (np.std(rust) * 3 + 1e-9) + puff * 0.6 / (np.max(np.abs(puff)) + 1e-9)
    return attack(x, 2)


def bell_ring(dur=2.2):
    """çift çanlı saat: tokmak iki çan arasında ~16 Hz vurur; çanlar inharmonik metal modlar"""
    n = int(SR * dur)
    t = np.arange(n) / SR
    out = np.zeros(n)
    bells = [[2350, 4910, 6780, 9200], [2620, 5480, 7400, 10100]]
    ring = int(SR * 1.3)
    k = 0
    pos = 0
    while pos < ring:
        b = bells[k % 2]
        amp = 0.8 + 0.2 * rng.random()
        m = modes([f * rng.uniform(0.998, 1.002) for f in b], [0.5, 0.25, 0.12, 0.07], [1, 0.5, 0.3, 0.15], dur - pos / SR)
        ex = exciter(dur - pos / SR, 9000, 0.0006)
        out[pos:] += (m / (np.max(np.abs(m)) + 1e-9) + ex / (np.max(np.abs(ex)) + 1e-9) * 0.5)[: n - pos] * amp
        pos += int(SR / rng.uniform(15.5, 17.0))
        k += 1
    return attack(out * np.minimum(1, (dur - t) / 0.3))


def spin_hum(dur=3.0):
    """topaç dönerken uğultu + masaya sürtünen ucun tıkırtısı"""
    n = int(SR * dur)
    t = np.arange(n) / SR
    f = 38 * np.exp(-t / 4.0)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = svf_bp(rng.standard_normal(n), 1400, 3) * (0.5 + 0.5 * np.sin(ph)) * 0.5
    x += np.sin(ph * 6) * 0.15
    return x * np.minimum(t / 0.05, 1) * np.minimum(1, (dur - t) / 0.6)


def rumble(dur=3.0):
    """masa/zemin sarsıntısı: çok alçak gürültü + tahta gıcırtısı + üstteki eşyaların tıkırtısı"""
    n = int(SR * dur)
    t = np.arange(n) / SR
    env = np.sin(np.pi * t / dur) ** 0.6
    low = onepole_lp(onepole_lp(rng.standard_normal(n), 90), 90)
    low = low / (np.max(np.abs(low)) + 1e-9)
    x = low * env
    # tıkırtılar: rastgele küçük darbeler (bardaklar, kaşıklar)
    for _ in range(int(dur * 22)):
        i = int(rng.uniform(0, n - 4000))
        f = rng.uniform(2500, 6500)
        k = np.arange(3000) / SR
        x[i:i + 3000] += np.sin(2 * np.pi * f * k) * np.exp(-k / 0.008) * 0.12 * env[i]
    creak = svf_bp(rng.standard_normal(n), 420, 6) * (0.5 + 0.5 * np.sin(2 * np.pi * 1.7 * t)) * env
    return x + creak * 0.25 / (np.std(creak) * 3 + 1e-9)


def wind(dur=2.6):
    """pencereden esen cereyan: süpürülen bant geçiren gürültü, ıslık gibi rezonans"""
    n = int(SR * dur)
    t = np.arange(n) / SR
    env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.2
    noise = rng.standard_normal(n)
    out = np.zeros(n)
    blk = 2048
    for s0 in range(0, n, blk):
        fc = 500 + 900 * env[s0] + 200 * np.sin(s0 / SR * 3.1)
        out[s0:s0 + blk] = svf_bp(noise[s0:s0 + blk], fc, 1.4)
    whistle = np.sin(2 * np.pi * np.cumsum(1300 + 300 * env) / SR) * 0.04 * env
    return out * env / (np.max(np.abs(out)) + 1e-9) + whistle


def chain_swing(dur=1.6):
    """zincir şakırtısı + gülle havayı yarar (vınnn)"""
    n = int(SR * dur)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for _ in range(26):
        i = int(rng.uniform(0, n * 0.5))
        m = modes([rng.uniform(2800, 5200), rng.uniform(6000, 8000)], [0.03, 0.02], [1, 0.5], 0.08)
        x[i:i + len(m)] += m[: n - i] * rng.uniform(0.1, 0.3)
    swoosh = svf_bp(rng.standard_normal(n), 350, 2) * np.exp(-((t - 0.9) / 0.25) ** 2)
    return x + swoosh * 0.7 / (np.max(np.abs(swoosh)) + 1e-9)


def alarm():
    """uyarı: iki tonlu kısa düdük"""
    dur = 0.9
    t = np.arange(int(SR * dur)) / SR
    f = np.where((t * 4).astype(int) % 2 == 0, 880, 660)
    x = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * 0.3
    x = onepole_lp(x, 3000)
    return x * np.minimum(1, (dur - t) / 0.05) * np.minimum(1, t / 0.01)


def main():
    write_wav("rumble", rumble())
    write_wav("wind", wind())
    write_wav("chain_swing", chain_swing())
    write_wav("alarm", alarm())
    for i in range(3):
        write_wav(f"hit_plush_soft_{i}", plush(False))
        write_wav(f"hit_plush_hard_{i}", plush(True))
    write_wav("bell_ring", bell_ring())
    write_wav("spin_hum", spin_hum())
    for mat in MATERIALS:
        for i in range(3):
            write_wav(f"hit_{mat.lower()}_soft_{i}", impact(mat, False))
            write_wav(f"hit_{mat.lower()}_hard_{i}", impact(mat, True))
    for k in ["CEVIZ_MASA", "MERMER_TEZGAH", "CELIK_TEZGAH", "CUHA_ORTU", "DOGAL_TRAVERTEN"]:
        write_wav(f"table_{k.lower()}", table_thud(k))
    for i in range(2):
        write_wav(f"shatter_glass_{i}", shatter("GLASS"), stereo=True)
        write_wav(f"shatter_ceramic_{i}", shatter("CERAMIC", 1.2), stereo=True)
    write_wav("squeak", squeak())
    for m in ["RUBBER", "WOOD", "METAL", "GLASS", "PAPER"]:
        write_wav(f"slide_{m.lower()}", slide(m))
    write_wav("music_loop", music_loop(), stereo=True)
    print("sounds done:", len(os.listdir(OUT)))


# ------------------------------------------------------------------ gerçekçilik paketi (2. sürüm)
LID_F = [640, 1515, 2710, 3980, 5600]


def fit(x, n):
    """örnek sayısını tam n'ye getir (kayan nokta yuvarlama farklarına karşı)"""
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros(n - len(x))])


def _lid_hit(n_len, amp, bright=7000, damp=1.0):
    m = modes([f * rng.uniform(0.997, 1.003) for f in LID_F], [x * damp for x in [0.55, 0.38, 0.24, 0.15, 0.09]], [1, 0.75, 0.55, 0.35, 0.2], n_len / SR, beat=True)
    ex = exciter(n_len / SR, bright, 0.0008)
    return (fit(m, n_len) / (np.max(np.abs(m)) + 1e-9) + fit(ex, n_len) / (np.max(np.abs(ex)) + 1e-9) * 0.45) * amp


def lid_wobble(dur=2.6):
    """Euler diski: kenarı üstünde dönen kapak; vuruş hızı artar, şiddeti azalır, sonunda sesle oturur"""
    n = int(SR * dur)
    out = np.zeros(n)
    t = 0.0
    end = dur - 0.35
    while t < end:
        k = t / end
        rate = 7.0 + 70.0 * k ** 2.2
        amp = (1.0 - 0.75 * k) * rng.uniform(0.8, 1.0)
        pos = int(t * SR)
        # masaya değen kenar titreşimi söndürür: vuruşlar kısa, giderek sıklaşır
        h = _lid_hit(n - pos, amp, 5000 + 4000 * (1 - k), 0.12 + 0.1 * (1 - k))
        out[pos:] += h[: n - pos] * 0.6
        t += 1.0 / rate
    # son oturma: kısa sert tıkırtı dizisi
    pos = int(end * SR)
    for j in range(5):
        h = _lid_hit(n - pos, 0.35 * (1 - j / 5), 9000)
        out[pos:] += h[: n - pos]
        pos += int(SR * rng.uniform(0.008, 0.02))
    t_ = np.arange(n) / SR
    return attack(out * np.minimum(1, (dur - t_) / 0.25))


def lid_clang():
    n = int(SR * 1.6)
    x = _lid_hit(n, 1.0, 9000)
    # kapak sekip ikinci kez çarpar
    off = int(SR * rng.uniform(0.11, 0.18))
    x[off:] += _lid_hit(n - off, 0.45, 7000)
    return attack(x)


def lid_rattle():
    """tencere sarsılınca kapağın yerinde tıkırdaması"""
    n = int(SR * 0.7)
    out = np.zeros(n)
    pos = 0
    for j in range(rng.integers(3, 6)):
        h = _lid_hit(n - pos, 0.9 * (0.7 ** j), 8000)
        out[pos:] += h[: n - pos]
        pos += int(SR * rng.uniform(0.03, 0.07))
        if pos >= n:
            break
    return attack(out)


def floor_thud():
    """ahşap zemine düşüş: geniş, tok, hafif oda boşluğu"""
    f = [62 * rng.uniform(0.9, 1.1), 141, 268, 520]
    body = modes(f, [0.16, 0.09, 0.05, 0.03], [1, 0.55, 0.3, 0.15], 0.7)
    ex = exciter(0.7, 1400, 0.003)
    x = body / np.max(np.abs(body)) + fit(ex, len(body)) / np.max(np.abs(ex)) * 0.55
    return attack(x)


def clicks(n_hits, span, freqs, decays, bright, dur=0.5, decay_amp=0.75):
    n = int(SR * dur)
    out = np.zeros(n)
    for j in range(n_hits):
        pos = int(SR * rng.uniform(0, span))
        f = [x * rng.uniform(0.85, 1.2) for x in freqs]
        m = modes(f, decays, [1, 0.6, 0.35][: len(f)], (n - pos) / SR, beat=False)
        ex = exciter((n - pos) / SR, bright, 0.0005)
        out[pos:] += (fit(m, n - pos) / (np.max(np.abs(m)) + 1e-9) + fit(ex, n - pos) / (np.max(np.abs(ex)) + 1e-9) * 0.6) * rng.uniform(0.4, 1.0) * decay_amp ** j
    return attack(out)


def spray_rattle():
    """sprey kutusundaki karıştırma bilyesi: 'çıt-çıt'"""
    n = int(SR * 0.45)
    out = np.zeros(n)
    pos = 0
    for j in range(rng.integers(2, 4)):
        m = modes([3700 * rng.uniform(0.95, 1.05), 5900, 890], [0.03, 0.02, 0.06], [1, 0.5, 0.35], (n - pos) / SR, beat=False)
        ex = exciter((n - pos) / SR, 10000, 0.0004)
        out[pos:] += (fit(m, n - pos) / np.max(np.abs(m)) + fit(ex, n - pos) / np.max(np.abs(ex)) * 0.7) * (0.8 ** j)
        pos += int(SR * rng.uniform(0.05, 0.09))
        if pos >= n:
            break
    return attack(out)


def drill_whirr(dur=0.55):
    """şarjlı matkap tetiği: motor kalkar ve durur"""
    n = int(SR * dur)
    t = np.arange(n) / SR
    up = np.minimum(t / 0.12, 1.0)
    down = np.clip((dur - t) / 0.2, 0, 1)
    f = 90 + 330 * up * down
    ph = 2 * np.pi * np.cumsum(f) / SR
    saw = 2 * ((ph / (2 * np.pi)) % 1.0) - 1
    gear = svf_bp(rng.standard_normal(n), 2400, 2.0) * 0.25
    x = onepole_lp(saw, 2500) * 0.8 + np.sin(ph * 3) * 0.25 + gear * (0.5 + 0.5 * np.sin(ph * 7))
    return x * np.minimum(t / 0.01, 1) * np.minimum(1, (dur - t) / 0.05)


def ball_bounce():
    """basket topu: içi hava dolu kabuk -> tok 'bom' + perdesi düşen çınlama"""
    dur = 0.6
    n = int(SR * dur)
    t = np.arange(n) / SR
    f0 = 155 * rng.uniform(0.95, 1.05)
    f = f0 * (1 + 0.35 * np.exp(-t / 0.02))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) * np.exp(-t / 0.12)
    x += np.sin(ph * 2.73) * np.exp(-t / 0.06) * 0.35
    x += fit(exciter(dur, 1800, 0.003), n) * 3.0
    return attack(x)


def sand_hiss():
    n = int(SR * 0.6)
    t = np.arange(n) / SR
    x = svf_bp(rng.standard_normal(n), 5200, 0.8) * np.exp(-t / 0.18) * (0.6 + 0.4 * rng.random(n))
    return x * np.minimum(t / 0.01, 1)


def _seamless(x, fade=0.12):
    """döngü için uçları çapraz geçişle birleştir"""
    k = int(SR * fade)
    head = x[:k].copy()
    tail = x[-k:].copy()
    w = np.linspace(0, 1, k)
    y = x[:-k].copy()
    y[:k] = tail * (1 - w) + head * w
    return y


def roll_loop(kind, dur=2.0):
    """yuvarlanma: temas gürültüsü + yüzey pürüzlerinden gelen granüler tıkırtı"""
    n = int(SR * dur)
    fc, q, grain, low = {"glass": (2600, 1.5, 0.9, 0.3), "wood": (700, 1.0, 0.6, 0.8), "rubber": (260, 0.8, 0.2, 1.0)}[kind]
    base = svf_bp(rng.standard_normal(n), fc, q)
    rum = onepole_lp(rng.standard_normal(n), 180) * 6.0 * low
    g = np.zeros(n)
    idx = rng.integers(0, n, int(dur * 140))
    g[idx] = rng.uniform(-1, 1, len(idx))
    g = svf_bp(g, fc * 1.8, 3.0) * 4.0 * grain
    x = base + rum + g
    return _seamless(x / np.max(np.abs(x)))


def scrape_loop(dur=2.0):
    """kayma/sürtünme: bant geçiren gürültü, düzensiz yapış-kay (stick-slip) titreşimiyle"""
    n = int(SR * dur)
    t = np.arange(n) / SR
    x = svf_bp(rng.standard_normal(n), 1900, 1.1)
    sl = 0.65 + 0.35 * np.sin(2 * np.pi * 23 * t + 2 * np.sin(2 * np.pi * 3.1 * t))
    x = x * sl + svf_bp(rng.standard_normal(n), 420, 1.5) * 0.6
    return _seamless(x / np.max(np.abs(x)))


def bell_ding():
    """masa saatine çarpınca çanlar tek kez, hafifçe tınlar (alarm değil)"""
    n = int(SR * 1.2)
    out = np.zeros(n)
    for k, b in enumerate([[2350, 4910, 6780], [2620, 5480, 7400]]):
        m = modes([f * rng.uniform(0.997, 1.003) for f in b], [0.45, 0.22, 0.1], [1, 0.45, 0.25], 1.2)
        off = int(SR * (0.0 if k == 0 else rng.uniform(0.02, 0.05)))
        out[off:] += fit(m, n - off) * (1.0 if k == 0 else rng.uniform(0.3, 0.6))
    return attack(out)


def perfect_chime(step):
    """kusursuz yerleştirme: yükselen iki notalı yumuşak çan (seri arttıkça perde yükselir)"""
    base = 660 * 2 ** (step / 12)
    n = int(SR * 0.9)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for j, f in enumerate([base, base * 1.5]):
        off = int(SR * 0.07 * j)
        tt = t[: n - off]
        tone = (np.sin(2 * np.pi * f * tt) + 0.3 * np.sin(2 * np.pi * f * 2.01 * tt) + 0.12 * np.sin(2 * np.pi * f * 3.02 * tt))
        out[off:] += tone * np.exp(-tt / 0.28) * np.minimum(tt / 0.004, 1)
    return out


def extra():
    for i in range(2):
        write_wav(f"bell_ding_{i}", bell_ding())
    for k, st in enumerate([0, 2, 4, 5, 7, 9, 11, 12]):
        write_wav(f"perfect_{k}", perfect_chime(st))
    write_wav("lid_wobble", lid_wobble())
    for i in range(2):
        write_wav(f"lid_clang_{i}", lid_clang())
        write_wav(f"lid_rattle_{i}", lid_rattle())
    for i in range(3):
        write_wav(f"floor_thud_{i}", floor_thud())
    for i in range(2):
        write_wav(f"spray_rattle_{i}", spray_rattle())
        write_wav(f"pencil_rattle_{i}", clicks(9, 0.16, [1150, 2300], [0.025, 0.015], 7000, 0.45))
        write_wav(f"tool_rattle_{i}", clicks(8, 0.2, [1600, 3300, 5200], [0.12, 0.07, 0.04], 8000, 0.6))
        write_wav(f"sugar_rattle_{i}", clicks(7, 0.13, [2900, 6100], [0.02, 0.012], 9000, 0.35))
        write_wav(f"ball_bounce_{i}", ball_bounce())
        write_wav(f"glass_tink_{i}", clicks(1, 0.0, [3150, 6200, 9400], [0.35, 0.2, 0.1], 11000, 0.9))
    write_wav("staple_click", clicks(2, 0.02, [2800, 5100], [0.03, 0.02], 10000, 0.25))
    write_wav("drill_whirr", drill_whirr())
    write_wav("sand_hiss", sand_hiss())
    write_wav("roll_glass", roll_loop("glass"))
    write_wav("roll_wood", roll_loop("wood"))
    write_wav("roll_rubber", roll_loop("rubber"))
    write_wav("scrape_loop", scrape_loop())
    print("extra sounds done")


if __name__ == "__main__":
    import sys
    extra() if "extra" in sys.argv else main()
