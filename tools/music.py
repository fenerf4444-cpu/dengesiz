"""Uyarlanabilir müzik: aynı tempoda, aynı uzunlukta 4 katman (kusursuz döngü).

base    : sıcak elektrik piyano, yumuşak yaylı zemin, yuvarlak bas   (hep çalar)
groove  : fırça davul, shaker, tahta marimba                          (kule yükseldikçe)
melody  : kalimba ezgisi                                              (seri / başarı anları)
tension : nabız gibi alçak tel, saat tıkırtısı, tiz titreşen yaylı    (sallanma, son saniyeler)

Kullanım: python3 tools/music.py     -> game/assets/sounds/music_{ad}.wav
"""
import os, wave
import numpy as np

SR = 32000
BPM = 96
BEAT = 60.0 / BPM
BARS = 8
N = int(round(SR * BEAT * 4 * BARS))
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "sounds")
rng = np.random.default_rng(1958)

# Fmaj7 - G6 - Em7 - Am9  (iki tur, ikincisinde sesler yükselir)
CHORDS = [[53, 57, 60, 64], [55, 59, 62, 64], [52, 55, 59, 62], [57, 60, 64, 71],
          [53, 60, 64, 69], [55, 62, 64, 71], [52, 59, 62, 67], [57, 64, 71, 72]]
ROOTS = [41, 43, 40, 45, 41, 43, 40, 45]


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def tline(dur):
    return np.arange(int(SR * dur)) / SR


def add(buf, sig, beat, pan=0.0, gain=1.0):
    """döngü başa sarar: kuyruk kaybolmaz, ek yeri duyulmaz"""
    s = int(round(beat * BEAT * SR))
    idx = (s + np.arange(len(sig))) % N
    np.add.at(buf[0], idx, sig * gain * np.sqrt((1 - pan) / 2))
    np.add.at(buf[1], idx, sig * gain * np.sqrt((1 + pan) / 2))


def env(t, a, d, r=0.03):
    e = np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-t / d)
    return e * np.clip((t[-1] - t) / r, 0, 1)


def epiano(m, dur):
    """FM elektrik piyano: hafif çan tınısı hızla söner, gövde uzun kalır; iki ses hafif akortsuz"""
    t = tline(dur)
    f = hz(m)
    out = 0
    for det in (-0.0018, 0.0018):
        fi = f * (1 + det)
        mod = np.sin(2 * np.pi * fi * t) * (1.6 * np.exp(-t / 0.35) + 0.25)
        out = out + np.sin(2 * np.pi * fi * t + mod) + 0.12 * np.sin(2 * np.pi * fi * 14 * t) * np.exp(-t / 0.04)
    trem = 1 + 0.12 * np.sin(2 * np.pi * 4.6 * t)
    return out * 0.5 * env(t, 0.006, 1.5, 0.25) * trem


def pad(m, dur, bright=4):
    t = tline(dur)
    out = 0
    for det in (-0.006, 0.0, 0.0065):
        f = hz(m) * (1 + det)
        ph = rng.uniform(0, 6.28)
        for h in range(1, bright + 1):
            out = out + np.sin(2 * np.pi * f * h * t + ph * h) / (h ** 1.9)
    a = np.clip(t / 0.7, 0, 1) * np.clip((t[-1] - t) / 0.7, 0, 1)
    return out / 3 * a


def bass(m, dur):
    t = tline(dur)
    f = hz(m)
    x = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t) * np.exp(-t / 0.3) + 0.12 * np.sin(6 * np.pi * f * t) * np.exp(-t / 0.1)
    return x * env(t, 0.012, 0.9, 0.08)


def mallet(m, dur=0.6):
    t = tline(dur)
    f = hz(m)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.22) + 0.35 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t / 0.05)
    return x * np.minimum(t / 0.003, 1) * np.clip((t[-1] - t) / 0.05, 0, 1)


def kalimba(m, dur=1.4):
    t = tline(dur)
    f = hz(m)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.55) + 0.22 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t / 0.09) \
        + 0.1 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t / 0.25)
    return x * np.minimum(t / 0.004, 1) * np.clip((t[-1] - t) / 0.1, 0, 1)


def noise(dur, lo, hi, decay, attack=0.002):
    n = int(SR * dur)
    X = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    X *= (1 / (1 + (lo / np.maximum(f, 1)) ** 4)) * (1 / (1 + (f / hi) ** 4))
    x = np.fft.irfft(X, n)
    x /= np.max(np.abs(x)) + 1e-9
    t = tline(dur)
    return x * env(t, attack, decay, 0.01)


def kick(low=48, dur=0.45):
    t = tline(dur)
    f = low + 70 * np.exp(-t / 0.035)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(t, 0.003, 0.14, 0.05)


def reverb(buf, secs, wet, lp):
    """FFT ile dairesel evrişim: yankı kuyruğu da döngüye sarılır"""
    n = int(SR * secs)
    t = np.arange(n) / SR
    out = []
    for ch in range(2):
        ir = rng.standard_normal(n) * np.exp(-t / (secs / 5)) * np.minimum(t / 0.02, 1)
        IR = np.fft.rfft(ir, N)
        f = np.fft.rfftfreq(N, 1 / SR)
        IR *= 1 / (1 + (f / lp) ** 2)
        y = np.fft.irfft(np.fft.rfft(buf[ch]) * IR, N)
        y *= np.sqrt(np.mean(buf[ch] ** 2)) / (np.sqrt(np.mean(y ** 2)) + 1e-9)
        out.append(buf[ch] * (1 - wet) + y * wet)
    return np.array(out)


def master(buf, lp, rms_db):
    f = np.fft.rfftfreq(N, 1 / SR)
    H = (1 / np.sqrt(1 + (f / lp) ** 4)) * (1 / np.sqrt(1 + (45 / np.maximum(f, 1)) ** 4))
    y = np.array([np.fft.irfft(np.fft.rfft(c) * H, N) for c in buf])
    y *= 10 ** (rms_db / 20) / (np.sqrt(np.mean(y ** 2)) + 1e-9)
    return np.tanh(y * 1.1) / 1.1


def empty():
    return np.zeros((2, N))


def base():
    b = empty()
    for i, ch in enumerate(CHORDS):
        at = i * 4
        for k, m in enumerate(ch):
            add(b, epiano(m, BEAT * 4.6), at + k * 0.035, (k - 1.5) * 0.25, 0.2)
            add(b, epiano(m, BEAT * 2.2), at + 2.5 + k * 0.02, (k - 1.5) * -0.2, 0.09)
        for k, m in enumerate(ch[:3]):
            add(b, pad(m + 12, BEAT * 4.8), at - 0.4, (k - 1) * 0.55, 0.045)
        add(b, bass(ROOTS[i], BEAT * 2.0), at, 0, 0.42)
        add(b, bass(ROOTS[i] + 7, BEAT * 0.8), at + 2.5, 0, 0.2)
        add(b, bass(ROOTS[i] + 12, BEAT * 0.8), at + 3.25, 0, 0.14)
    return master(reverb(b, 2.2, 0.28, 3500), 6500, -20)


def groove():
    b = empty()
    for i, ch in enumerate(CHORDS):
        at = i * 4
        add(b, kick(), at, 0, 0.55)
        add(b, kick(), at + 2.5, 0, 0.35)
        for bt in (1, 3):
            add(b, noise(0.22, 1200, 6000, 0.05, 0.008), at + bt, 0.1, 0.22)
        for e in range(8):
            swing = 0.08 if e % 2 else 0.0
            add(b, noise(0.09, 5500, 11000, 0.022, 0.012), at + e * 0.5 + swing, 0.45, 0.09 if e % 2 else 0.055)
        arp = [ch[0] + 12, ch[2] + 12, ch[1] + 12, ch[3] + 12]
        for j, pos in enumerate((0.5, 1.5, 2.0, 3.0, 3.5)):
            add(b, mallet(arp[j % 4]), at + pos, -0.35 + 0.14 * j, 0.16)
    return master(reverb(b, 1.0, 0.14, 5000), 9000, -23)


def melody():
    b = empty()
    lines = [[(0, 76), (1.5, 72), (2, 69), (3.5, 72)], [(0.5, 74), (2, 71), (3, 76)],
             [(0, 79), (1, 76), (2.5, 74)], [(0, 72), (1.5, 76), (2, 81)],
             [(0, 81), (0.5, 79), (1.5, 76), (3, 72)], [(0.5, 74), (1.5, 79), (3, 83)],
             [(0, 79), (1.5, 76), (2.5, 71)], [(0, 72), (1, 76), (2, 69)]]
    for i, ln in enumerate(lines):
        for pos, m in ln:
            add(b, kalimba(m), i * 4 + pos, rng.uniform(-0.3, 0.3), 0.3)
            add(b, kalimba(m), i * 4 + pos + 0.75, rng.uniform(-0.7, 0.7), 0.07)
    return master(reverb(b, 2.6, 0.35, 4500), 8000, -24)


def tension():
    b = empty()
    for i, ch in enumerate(CHORDS):
        at = i * 4
        r = ROOTS[i] + 12
        for e in range(8):
            t = tline(BEAT * 0.45)
            f = hz(r)
            saw = sum(np.sin(2 * np.pi * f * h * t) / h for h in range(1, 9))
            add(b, saw * env(t, 0.006, 0.09, 0.03), at + e * 0.5, 0, 0.26 if e % 2 == 0 else 0.15)
        add(b, kick(40, 0.6), at, 0, 0.5)
        add(b, kick(40, 0.6), at + 0.55, 0, 0.3)
        add(b, kick(40, 0.6), at + 2, 0, 0.45)
        add(b, kick(40, 0.6), at + 2.55, 0, 0.28)
        for q in range(16):
            add(b, noise(0.03, 3000, 8000, 0.006), at + q * 0.25, 0.6 if q % 2 else -0.6, 0.07 if q % 4 == 0 else 0.035)
        # tiz, titreşen yaylı: giderek yükselir
        for m, pan in ((ch[1] + 24, -0.6), (ch[2] + 24, 0.6)):
            x = pad(m, BEAT * 4.2, 5)
            t = tline(BEAT * 4.2)[:len(x)]
            add(b, x * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * t)) * (0.4 + 0.6 * t / t[-1]), at, pan, 0.05)
    return master(reverb(b, 1.4, 0.2, 4000), 7000, -20)


def write(name, buf):
    pcm = (np.clip(buf.T.reshape(-1), -1, 1) * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(name, round(N / SR, 2), "s  tepe %.2f  rms %.1f dB  ek yeri farkı %.4f" % (
        np.abs(buf).max(), 20 * np.log10(np.sqrt(np.mean(buf ** 2))), np.abs(buf[:, 0] - buf[:, -1]).max()))


if __name__ == "__main__":
    for name, fn in (("base", base), ("groove", groove), ("melody", melody), ("tension", tension)):
        write("music_" + name, fn())
