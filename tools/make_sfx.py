"""Makes the game's simple sound effects from maths (no recordings, nothing to license).

Usage (from the project folder):  python3 tools/make_sfx.py
Writes assets/audio/sfx/<name>.wav (44.1 kHz, mono). Change a recipe below and run again,
or just replace a .wav with a better recording of the same name.
"""
import math, os, random, struct, wave

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio", "sfx")
random.seed(7)  # same "random" noise every run, so the files don't change for no reason


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def tone(freq, seconds, decay=0.0, freq_end=None, shape="sine"):
    """A note. decay = how fast it dies away (bigger = shorter ring). freq_end = slide to this pitch."""
    out, phase = [], 0.0
    n = int(RATE * seconds)
    for i in range(n):
        t = i / RATE
        f = freq if freq_end is None else freq + (freq_end - freq) * i / n
        phase += 2 * math.pi * f / RATE
        s = math.sin(phase)
        if shape == "soft":  # a little brighter than a pure sine
            s = 0.7 * s + 0.3 * math.sin(2 * phase)
        out.append(s * math.exp(-decay * t))
    return out


def noise(seconds, cutoff=2000.0, cutoff_end=None, decay=0.0):
    """Hiss, dulled by a simple low-pass filter. cutoff_end = sweep the filter (a whoosh)."""
    out, y = [], 0.0
    n = int(RATE * seconds)
    for i in range(n):
        c = cutoff if cutoff_end is None else cutoff + (cutoff_end - cutoff) * i / n
        a = 1.0 - math.exp(-2 * math.pi * c / RATE)
        y += a * (random.uniform(-1, 1) - y)
        out.append(y * math.exp(-decay * i / RATE))
    return out


def mix(*parts):
    out = [0.0] * max(len(p) for p in parts)
    for p in parts:
        for i, s in enumerate(p):
            out[i] += s
    return out


def gain(samples, g):
    return [s * g for s in samples]


def swell(samples):
    """Fade in then out (a bell shape), for whooshes."""
    n = len(samples)
    return [s * math.sin(math.pi * i / n) ** 2 for i, s in enumerate(samples)]


def save(name, samples, peak=0.8):
    top = max(abs(s) for s in samples) or 1.0
    fade = int(RATE * 0.005)  # 5 ms fade at both ends: no clicks
    n = len(samples)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        frames = bytearray()
        for i, s in enumerate(samples):
            edge = min(1.0, i / fade, (n - 1 - i) / fade)
            frames += struct.pack("<h", int(max(-1.0, min(1.0, s / top * peak * edge)) * 32767))
        f.writeframes(bytes(frames))
    print("%s.wav  %.2f s" % (name, n / RATE))


# Metal rings at pitches that are NOT neat multiples of each other; that is what makes it "clang".
def clang(base, decay, seconds):
    return mix(*[gain(tone(base * m, seconds, decay * (1 + k * 0.4)), 1.0 / (k + 1))
                 for k, m in enumerate([1.0, 1.59, 2.41, 3.44, 4.9])])


save("block", mix(clang(620, 22, 0.3), gain(noise(0.04, 5000, decay=60), 0.8)))           # dull shield thud-clang
save("parry", mix(clang(1450, 8, 0.7), gain(noise(0.02, 9000, decay=120), 0.6)))          # bright ringing ting
save("roll", swell(noise(0.32, 500, 2600)), peak=0.5)                                     # cloth and armour whoosh
save("pickup", tone(880, 0.07, 10, shape="soft") + tone(1320, 0.16, 14, shape="soft"), peak=0.6)   # two rising notes
save("found", mix(*[silence(0.11 * k) + gain(tone(f, 1.2 - 0.11 * k, 3.5, shape="soft"), 0.8)     # a slow rising chord
                   for k, f in enumerate([293.66, 349.23, 440.0, 587.33])]), peak=0.7)
save("drink", (tone(330, 0.09, 8, 190) + silence(0.07)) * 3, peak=0.55)                   # glug glug glug
save("step", mix(gain(noise(0.07, 700, decay=45), 1.0), gain(tone(95, 0.07, 40), 0.8)), peak=0.35)  # soft boot thud
save("death", mix(tone(196, 1.3, 2.2, 49, shape="soft"), gain(noise(1.3, 300, 80, decay=2.5), 1.2)))  # falling drone
save("menu_move", tone(1250, 0.03, 60), peak=0.4)                                         # tick
save("menu_select", tone(700, 0.04, 20, shape="soft") + tone(1050, 0.09, 22, shape="soft"), peak=0.5)  # blip-bleep
