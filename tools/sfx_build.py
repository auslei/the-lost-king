"""Builds the game's sound effects from public-domain (CC0) recordings.

Usage (from the project folder):  python3 tools/sfx_build.py [name ...]
Reads tools/sfx_sources/<pack>/<file>, writes assets/audio/sfx/<name>.wav (44.1 kHz, mono).
No names = build them all. Needs ffmpeg (it reads the .ogg and .wav sources).

Each sound is a RECIPE: one or more layers mixed together.
  layer = (pack, source file, speed, gain in dB, delay in seconds)
    pack = the folder under tools/sfx_sources (the short names A, SW, H ... below).
    speed < 1 plays it slower and deeper, > 1 faster and higher.
  "level" = how loud the finished sound is (dB below full; quiet things like steps are low).
  "max"   = cut it to this many seconds, with a short fade out.
To change a sound: edit its recipe (or swap the source file) and run this again.
Where the packs came from, and who made them: docs/ops/credits.md.
"""
import array, math, os, subprocess, sys, wave

RATE = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "sfx_sources")
OUT = os.path.join(ROOT, "assets", "audio", "sfx")

# Short names for the packs (folders under tools/sfx_sources).
A, SW, H, R, C, ST, CR = "rpg_sound_pack", "swishes", "100_cc0_sfx", "80_cc0_rpg_sfx", "80_cc0_creature_sfx", "steps", "crow"

RECIPES = {
    # --- the knight ---
    "attack":       {"level": -4, "max": 0.30, "layers": [(SW, "swish-9.wav", 1.15, 0, 0), (SW, "swish-1.wav", 0.9, -6, 0.02)]},   # thrust (lance)
    "attack_swing": {"level": -3, "max": 0.45, "layers": [(SW, "swish-3.wav", 0.6, 0, 0), (SW, "swish-7.wav", 0.5, -3, 0.03)]},    # big swing (greatsword)
    "attack_quick": {"level": -6, "max": 0.20, "layers": [(SW, "swish-13.wav", 1.3, 0, 0), (R, "blade_01.ogg", 1.2, -12, 0)]},     # daggers
    "hurt":         {"level": -3, "max": 0.45, "layers": [(H, "hit_03.ogg", 1.0, 0, 0), (H, "hit_04.ogg", 0.8, -3, 0)]},           # a hit landing on a body
    "jump":         {"level": -12, "max": 0.25, "layers": [(A, "cloth.wav", 1.3, 0, 0)]},
    "roll":         {"level": -8, "max": 0.45, "layers": [(A, "cloth-heavy.wav", 0.9, 0, 0), (SW, "swish-7.wav", 0.45, -6, 0)]},
    "step":         {"level": -14, "max": 0.22, "layers": [(ST, "mud02.ogg", 1.0, 0, 0), (ST, "wood02.ogg", 0.8, -4, 0)]},
    "block":        {"level": -3, "max": 0.60, "layers": [(H, "metal_09.ogg", 0.9, 0, 0), (H, "hit_03.ogg", 1.0, -6, 0)]},
    "parry":        {"level": -2, "max": 0.80, "layers": [(A, "metal-ringing.wav", 1.1, 0, 0), (R, "blade_02.ogg", 1.0, -3, 0), (R, "metal_02.ogg", 1.0, -6, 0)]},
    "death":        {"level": -3, "max": 2.00, "layers": [(H, "gong_02.ogg", 0.55, 0, 0), (H, "slam_03.ogg", 0.7, -4, 0), (A, "cloth-heavy.wav", 0.8, -6, 0.1)]},
    "drink":        {"level": -8, "max": 1.00, "layers": [(A, "bottle.wav", 1.0, 0, 0), (A, "bubble3.wav", 1.0, -3, 0.25)]},
    # --- things you find ---
    "pickup":       {"level": -10, "max": 0.25, "layers": [(R, "item_gem_01.ogg", 1.1, 0, 0)]},
    "found":        {"level": -5, "max": 1.40, "layers": [(R, "spell_01.ogg", 1.0, 0, 0), (A, "sword-unsheathe2.wav", 1.0, -6, 0), (H, "bell_01.ogg", 0.8, -8, 0.1)]},
    "chest":        {"level": -6, "max": 0.70, "layers": [(H, "wooded_box_open.ogg", 1.0, 0, 0), (R, "lock_01.ogg", 1.0, -3, 0), (H, "wooden_01.ogg", 0.8, -8, 0.12)]},
    "portal":       {"level": -5, "max": 2.50, "layers": [(A, "spell.wav", 0.9, 0, 0)]},
    "crumble":      {"level": -4, "max": 1.30, "layers": [(R, "stones_02.ogg", 1.0, 0, 0), (R, "stones_03.ogg", 1.0, -3, 0.1), (H, "slam_02.ogg", 0.7, -6, 0)]},
    # --- menus ---
    "menu_move":    {"level": -14, "max": 0.12, "layers": [(R, "lock_02.ogg", 1.0, 0, 0)]},
    "menu_select":  {"level": -10, "max": 0.30, "layers": [(R, "item_gem_03.ogg", 1.0, 0, 0)]},
    # --- monsters ---
    "kill":         {"level": -3, "max": 0.90, "layers": [(R, "creature_die_01.ogg", 1.0, 0, 0), (H, "hit_03.ogg", 1.0, -6, 0)]},
    "rise":         {"level": -5, "max": 1.20, "layers": [(R, "stones_03.ogg", 1.0, 0, 0), (R, "creature_monster_03.ogg", 0.8, 8, 0.1)]},
    "shriek":       {"level": -5, "max": 0.90, "layers": [(C, "scream_01.ogg", 1.0, 0, 0)]},
    "caw":          {"level": -6, "max": 0.60, "layers": [(CR, "crow_caw.wav", 1.0, 0, 0)]},
    "growl":        {"level": -5, "max": 0.45, "layers": [(C, "barking_01.ogg", 0.85, 0, 0)]},
    "spit":         {"level": -6, "max": 0.60, "layers": [(R, "spell_fire_07.ogg", 1.0, 0, 0), (C, "spit_03.ogg", 1.0, -6, 0)]},
    "swoop":        {"level": -6, "max": 0.70, "layers": [(A, "shade4.wav", 1.0, 0, 0), (SW, "swish-7.wav", 0.5, -6, 0)]},
    "throw":        {"level": -6, "max": 0.50, "layers": [(SW, "swish-4.wav", 0.55, 0, 0), (C, "grunt_03.ogg", 1.0, -8, 0)]},
    "snort":        {"level": -5, "max": 0.60, "layers": [(C, "grunt_02.ogg", 1.1, 0, 0)]},
    "impact":       {"level": -3, "max": 0.60, "layers": [(H, "slam_03.ogg", 1.0, 0, 0), (R, "stones_04.ogg", 1.0, -4, 0.02)]},
    "roar":         {"level": -3, "max": 1.30, "layers": [(R, "creature_roar_03.ogg", 0.85, 0, 0), (C, "roar_02.ogg", 1.0, -4, 0)]},
    "bell":         {"level": -2, "max": 2.20, "layers": [(H, "gong_01.ogg", 0.5, 0, 0), (H, "bell_03.ogg", 0.35, -6, 0)]},
}


def load(pack, name):
    """The file as a list of numbers (-1..1), mono, with the silence before it cut off."""
    path = os.path.join(SRC, pack, name)
    if not os.path.exists(path):
        sys.exit("missing source: " + path)
    try:
        done = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE), "-f", "s16le", "-"], capture_output=True)
    except FileNotFoundError:
        sys.exit("ffmpeg is needed to read the source sounds (on a Mac: brew install ffmpeg)")
    if done.returncode != 0:
        sys.exit("ffmpeg could not read %s: %s" % (path, done.stderr.decode(errors="replace").strip()))
    raw = done.stdout
    ints = array.array("h")
    ints.frombytes(raw[: len(raw) // 2 * 2])
    samples = [s / 32768.0 for s in ints]
    peak = max((abs(s) for s in samples), default=0.0) or 1.0
    start = next((i for i, s in enumerate(samples) if abs(s) > peak * 0.03), 0)
    samples = samples[max(start - int(RATE * 0.003), 0):]
    return [s / peak for s in samples]  # every source at the same loudness before mixing


def at_speed(samples, speed):
    """Faster and higher (speed > 1) or slower and deeper (< 1), like a tape."""
    if speed == 1.0:
        return samples
    n = int(len(samples) / speed)
    out = []
    for i in range(n):
        pos = i * speed
        j = int(pos)
        nxt = samples[j + 1] if j + 1 < len(samples) else 0.0
        out.append(samples[j] + (nxt - samples[j]) * (pos - j))
    return out


def build(name):
    recipe = RECIPES[name]
    mixed = []
    for pack, src, speed, gain_db, delay in recipe["layers"]:
        layer = at_speed(load(pack, src), speed)
        g = 10 ** (gain_db / 20.0)
        offset = int(delay * RATE)
        if len(mixed) < offset + len(layer):
            mixed.extend([0.0] * (offset + len(layer) - len(mixed)))
        for i, s in enumerate(layer):
            mixed[offset + i] += s * g
    mixed = mixed[: int(recipe["max"] * RATE)]
    # Cut the silent tail, then fade the last moment out so it never clicks.
    peak = max((abs(s) for s in mixed), default=0.0) or 1.0
    end = len(mixed)
    while end > 1 and abs(mixed[end - 1]) < peak * 0.01:
        end -= 1
    mixed = mixed[: min(end + int(RATE * 0.01), len(mixed))]
    fade = min(int(RATE * 0.03), len(mixed))
    for i in range(fade):
        mixed[len(mixed) - 1 - i] *= i / fade
    for i in range(min(int(RATE * 0.002), len(mixed))):  # and a tiny fade in
        mixed[i] *= i / (RATE * 0.002)
    target = 10 ** (recipe["level"] / 20.0)
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(array.array("h", [int(max(-1.0, min(1.0, s / peak * target)) * 32767) for s in mixed]).tobytes())
    print("%-13s %.2fs" % (name, len(mixed) / RATE))


if __name__ == "__main__":
    names = sys.argv[1:] or list(RECIPES)
    for n in names:
        if n not in RECIPES:
            sys.exit("no recipe called '%s'" % n)
        build(n)
