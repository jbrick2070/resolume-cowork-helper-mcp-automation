#!/usr/bin/env python3
# -*- coding: utf-8 -*-
raise SystemExit("Kept here as a record of how this pack was made. It is not meant to be run from this repository.")
"""
design.py - PATH DEPENDENCE: five ways to make a picture from a rule, one a deck.

    python packs/path-dependence/design.py      -> bible.json + decks.json

BED is the forty looks of plugins/path/looks.txt, one a scene, so the composition and Path Player
show the same pictures. BODY is drawn with the NEXT deck's rule, in lines on black. Every colour in
a scene comes from the ink its BED uses.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, ROOT)
from resolume_build.library import Library        # noqa: E402
from resolume_build.spectral_pass import ring_aura   # noqa: E402

LIB = Library()
LOOKS = os.path.join(ROOT, "plugins", "path", "looks.txt")
PAPER = "#f4f2ecff"
CLEAR = "#00000000"
CODE = "Cascadia Mono"
PLAIN = "Bahnschrift"

# The inks of plugins/path/src/PathPlugin.cpp, dark to light, in the order of the Palette knob.
INKS = (("0b0a0d", "3a1410", "a3381a", "e8893a", "f6e3c2"),      # iron
        ("0c0709", "4a0f26", "b3304a", "eb8f86", "f7e6dc"),      # madder
        ("05060f", "10205c", "2e57c8", "8db7e8", "f3efe2"),      # ultramarine
        ("060b0a", "0f3a38", "2c8a78", "9ccfae", "f2ead0"),      # verdigris
        ("0a0b08", "2f3a1d", "8a9a2b", "e0d34a", "f8f4d4"),      # sulphur
        ("050505", "26282a", "6d7174", "b9bcbb", "f4f2ec"))      # silver


def ink(palette, step, alpha=255):
    """Colour `step` (0 dark .. 4 light) of the ink at a Palette value, as #rrggbbaa."""
    x = palette * (len(INKS) - 1)
    i = min(int(x), len(INKS) - 2)
    a, b = ([int(INKS[k][step][c:c + 2], 16) for c in (0, 2, 4)] for k in (i, i + 1))
    return "#" + "".join("%02x" % round(p + (q - p) * (x - i)) for p, q in zip(a, b)) + "%02x" % alpha


def fft(band, floor, ceiling, gain=9.0, release=350):
    return {"band": band, "gain": gain, "release": release, "floor": floor, "ceiling": ceiling}


def clip(layer, col, name, source, params, why, opacity=1.0, react=None, effects=()):
    return {"layer": layer, "column": col, "name": name, "source": source, "params": params,
            "fft": react or {}, "effects": list(effects), "opacity": opacity, "why": why}


# ---------------------------------------------------------------- BED: looks.txt
BAND = {"bass": ("low", 350), "mid": ("mid", 260), "high": ("high", 200), "level": ("mid", 700)}


def read_looks():
    """[(name, palette, [(plugin, params, fft)])] in file order."""
    out = []
    with open(LOOKS, encoding="utf-8") as f:
        lines = [l.strip() for l in f if l.strip() and not l.startswith("#")]
    for line in lines:
        name, chain = line.split(":", 1)
        parts = []
        for part in chain.split("|"):
            words = part.split()
            params, react = {}, {}
            for w in words[2:]:
                key, value = w.split("=")
                m = re.match(r"([\d.]+)(?:~(\w+):([\d.]+))?$", value)
                base = float(m.group(1))
                params[key] = base
                if m.group(2):
                    band, release = BAND[m.group(2)]
                    react[key] = fft(band, base, min(1.0, base + float(m.group(3))), release=release)
            parts.append((" ".join(words[:2]), params, react))
        source, params, _ = parts[0]
        palette = params.get("Palette", LIB.source(source).params["Palette"].default)
        out.append((name.strip(), palette, parts))
    return out


def bed(col, look, why):
    name, _, parts = look
    source, params, react = parts[0]
    fx = [{"effect": n, "params": p, "fft": r} for n, p, r in parts[1:]]
    return clip(1, col, name, source, params, why, react=react, effects=fx)


# ---------------------------------------------------------------- BODY: the next rule, as lines on black
def cells(col, pal):
    v = [(0.30, 1.0, 0.0), (0.60, 0.5, 0.0), (0.20, 1.0, 0.5), (0.40, 0.0, 0.0),
         (0.45, 1.0, 0.0), (0.15, 0.3, 0.8), (0.70, 1.0, 0.0), (0.25, 0.7, 0.3)][col - 1]
    return "Path Cells", {"Fill": 0.0, "Edge": 0.04, "Scale": v[0], "Jitter": v[1], "Rings": v[2], "Palette": pal}, 0.7


def escape(col, pal):
    v = [(0.48, 0.55, 0.15), (0.60, 0.60, 0.25), (0.30, 0.70, 0.10), (0.20, 0.60, 0.20),
         (0.55, 0.70, 0.20), (0.35, 0.60, 0.15), (0.45, 0.65, 0.30), (0.65, 0.70, 0.20)][col - 1]
    return "Path Escape", {"Orbit": v[0], "Offset": v[1], "Zoom": v[2], "Bands": 0.05, "Trap": 0.2, "Palette": pal}, 0.6


def reaction(col, pal):
    v = [(0.0, 0.5, 0.0), (1.0, 0.7, 0.0), (0.1, 0.3, 0.8), (0.0, 1.0, 0.2),
         (1.0, 1.0, 0.0), (0.15, 0.6, 0.5), (0.0, 0.2, 0.0), (0.9, 0.5, 0.3)][col - 1]
    return "Path Reaction", {"Form": v[0], "Grain": v[1], "Light": v[2], "Contrast": 1.0, "Palette": pal}, 1.0


def swarm(col, pal):
    v = [(0.15, 0.35, 0.7, 0.4), (0.5, 0.6, 0.7, 0.7), (0.4, 0.35, 0.0, 0.8), (0.8, 0.8, 1.0, 0.5),
         (0.3, 0.5, 0.35, 0.6), (0.6, 0.3, 0.9, 0.5), (0.2, 0.7, 0.5, 0.7), (0.9, 0.5, 0.6, 0.4)][col - 1]
    return "Path Swarm", {"Amount": 0.5, "Size": 0.0, "Sense": v[0], "Spread": v[1], "Follow": v[2], "Memory": v[3],
                          "Palette": pal}, 0.6


def contour(col, pal):
    v = [(0.30, 0.2, 0.0), (0.20, 0.1, 0.0), (0.35, 0.1, 0.3), (0.25, 0.2, 0.5),
         (0.15, 0.2, 0.0), (0.30, 0.1, 0.6), (0.20, 0.2, 0.3), (0.40, 0.1, 0.0)][col - 1]
    return "Path Field", {"Scale": v[0], "Detail": v[1], "Form": v[2], "Warp": 0.8, "Light": 0.0, "Contrast": 1.0,
                          "Palette": pal}, 0.6


def body(col, pal, rule, why):
    source, params, drive = rule(col, pal)
    fx = []
    if rule is contour:
        fx = [{"effect": "Path Relief", "params": {"Edge": 1.0, "Radius": 0.06, "Relief": 0.0, "Palette": pal}}]
    return clip(2, col, "%s Line %d" % (source.split()[1], col), source, dict(params, Drive=0.0), why, opacity=0.25,
                react={"Drive": fft("mid", 0.0, drive, release=260)}, effects=fx)


# ---------------------------------------------------------------- FIGURE: a lens, a ring, a rule
LENSES = {1: ("Circle", 62.0, 0.0), 3: ("Square", 48.0, 0.42), 4: ("Hexagon", 60.0, 0.36), 6: ("Circle", 40.0, 0.5),
          7: ("Octagon", 66.0, 0.3)}       # shape, size, how far right of the middle
CLOSER = {"Path Field": {"Scale": 0.1}, "Path Cells": {"Scale": 0.12}, "Path Escape": {"Zoom": 0.6},
          "Path Reaction": {"Grain": 1.0}, "Path Swarm": {"Size": 0.7}}
RINGS = {2: (3, 1.2), 5: (1, 0.9), 8: (9, 1.8)}


def figure(col, look):
    name, pal, parts = look
    if col in LENSES:
        source, params, react = parts[0]
        shape, size, right = LENSES[col]
        return clip(3, col, "Lens %s" % shape, source, dict(params, **CLOSER[source]),
                    "%s again, closer, through a lens that opens on the bass." % name, react=react,
                    effects=[{"effect": "Shape Mask", "params": {"Shape": shape, "Feather": 2.0, "Scale": size, "Position X": right},
                              "fft": {"Scale": fft("low", size, size * 1.25, release=300)}}])
    n, size = RINGS[col]
    return clip(3, col, "Rings %d" % n, "Rings",
                {"Num Rings": n, "Size": size, "Spacing": 0.3, "Line Width": 0.02, "Style": "Stroke", "Gap": 0.0,
                 "Color 1": ink(pal, 4), "Color 2": ink(pal, 3)},
                "Drawn circles over a picture nobody drew.", opacity=0.6,
                react={"Size": fft("low", size, size + 0.3)})


# ---------------------------------------------------------------- LIGHT, TEXT, AURA, GRAIN, SCOPE
def light(col, pal):
    kind = ("Radial", "Vertical", "Beam", "Horizontal")[(col - 1) % 4]
    why = "Light in the scene's own ink."
    if kind == "Beam":
        return clip(4, col, "Beam", "Lines", {"Fuzzyness": 1.0, "Amount": 1, "Width": 0.25, "Rotation": 35.0 * (1 if col < 5 else -1) % 360,
                                              "Position": 0.5, "Color": ink(pal, 3)}, why, opacity=0.35,
                    react={"Width": fft("low", 0.25, 0.7, release=450)})
    outer, inner = (ink(pal, 3, 190), CLEAR)
    return clip(4, col, {"Radial": "Centre Glow", "Vertical": "Floor Wash", "Horizontal": "Side Wash"}[kind], "Gradient",
                {"Method": "2 Colors", "Color 1": outer, "Color 2": inner, "Mode": "Smooth", "Dither": 0.0, "Type": kind},
                why, opacity=0.25)


def text(col, words):
    code = words != words.upper()
    return clip(5, col, words.split("\n")[0][:18], "Text Block",
                {"Text": words, "Font": CODE if code else PLAIN, "Style": "Regular", "Color": PAPER,
                 "Size": 0.8 if code else 1.0, "Alignment": "Left", "AlignmentVertically": "Bottom", "Line Width": 1760.0,
                 "Position X": 10.0, "Position Y": -80.0, "Spacing Y": 10.0, "Outline Color": "#050505ff",
                 "Outline Width": 0.3, "Glow In": 0.0, "Glow Out": 0.0},
                "The rule on screen, in as few words as it takes.")


def aura(col, pal):
    low, mid, high = ink(pal, 2), ink(pal, 3), ink(pal, 4)
    if col % 2:
        return clip(6, col, "Drops", "Spectral Drops",
                    {"Speed": 0.5, "Stillness": 0.75, "Detail": 0.25, "Size": 0.5, "Force": 0.4 + 0.05 * (col % 3),
                     "Low": low, "Mid": mid, "High": high, "Range": 0.4, "Balance": 0.4},
                    "Avenue's own spectrum, in the scene's ink.", opacity=0.35)
    ring = ring_aura(mid, high)                      # not "Spectral Shape": Avenue 7.29.0 never gives its memory back
    return clip(6, col, "Ring Aura", "Rings", ring["params"],
                "thin rings in the scene's colours; the bass widens them, the mids close them.", opacity=0.35, react=ring["fft"])


def grain(col):
    if col % 2:
        return clip(7, col, "Grain", "Static", {"Mode": "Grayscale"}, "Film grain, barely there.", opacity=0.06)
    return clip(7, col, "Laid Paper", "Path Field",
                {"Scale": 0.9, "Speed": 0.05, "Warp": 0.1, "Detail": 1.0, "Contrast": 0.4, "Light": 0.6, "Palette": 1.0},
                "Grey noise as a paper tooth.", opacity=0.1)


def scope(col, pal):
    waves = (3, 5, 8, 4, 6, 10, 7, 12)[col - 1]
    return clip(8, col, "Scope %d" % waves, "Sine Wave",
                {"Waves": waves, "Mode": "Line", "Line Width": 0.03, "Fuzzyness": 0.05, "Direction": "Horizontal",
                 "Mirror": bool(col % 2), "Frequency": 4.0, "Main Speed": 3.0, "Modulator": 2.0, "Modulation Depth": 0.6,
                 "Modulator Speed": 2.0, "Amplitude": 0.02, "Position": 0.5, "Color": ink(pal, 4), "BG Color": CLEAR},
                "A small scope in the bottom right corner, reading the mids.", opacity=0.9,
                react={"Amplitude": fft("mid", 0.02, 0.5, gain=10.0, release=260)},
                effects=[{"effect": "Transform", "params": {"Scale": 16.0, "Position X": 720.0, "Position Y": 395.0}}])


# ---------------------------------------------------------------- the five decks
DECKS = [
    ("Field", "Path Field", cells, "Cell", 0.0,
     "Smooth random numbers, looked up at places other smooth random numbers chose.",
     ["f(p + f(p + f(p)))", "NOISE THAT ASKS NOISE\nWHERE TO LOOK", "OCTAVE ON OCTAVE\nEACH ONE QUIETER",
      "a smooth random number\nat every point", "height -> slope\n-> light", "sort each row\nby brightness",
      "last frame, moved\nby this one", "LINES OF EQUAL HEIGHT"]),
    ("Cell", "Path Cells", escape, "Escape", 0.6,
     "One tile, repeated, then disturbed. Every pixel asks which point is nearest.",
     ["THE NEAREST POINT WINS", "d2 - d1 = 0\nis a wall", "fract(p)\none tile, repeated",
      "jitter 0 is a grid\njitter 1 is a crowd", "ONLY THE BORDERS", "EVERY STONE IS\nTHE SAME STONE",
      "distance, again\nand again", "sort each column\nby brightness"]),
    ("Escape", "Path Escape", reaction, "Memory", 0.4,
     "Square it, add c, do it again. The picture is how many times that took.",
     ["z = z*z + c", "COUNT THE STEPS\nUNTIL IT LEAVES", "A COASTLINE\nWITHOUT A LENGTH",
      "c walks a circle\nthe set follows", "SOME NEVER LEAVE", "steps, read as height",
      "zoom in\nand it is still there", "abs(z) > 2\nand it is gone"]),
    ("Memory", "Path Reaction", swarm, "Swarm", 0.2,
     "Two chemicals, one rule for every pixel. No frame exists without the one before it.",
     ["A + 2B -> 3B", "FEED AND KILL", "TWO CHEMICALS\nONE SPREADS FASTER", "NO FRAME WITHOUT\nTHE FRAME BEFORE",
      "each pixel asks\nits neighbours", "feedback = 1\nand it never ends", "ONE RULE\nEVERY PIXEL",
      "IT CANNOT BE REWOUND"]),
    ("Swarm", "Path Swarm", contour, "Field", 0.8,
     "Up to a quarter of a million walkers. Each follows the trail, and the trail is where they walked.",
     ["left, ahead, right\nturn. step.", "follow = 0\nand they drift", "THE TRAIL IS THE MAP", "LOOK FURTHER\nAND CELLS APPEAR",
      "250,000 WALKERS\nNO LEADER", "trail = trail * 0.98\neach frame", "THE CROWD, IN METAL",
      "EACH ONE READS WHAT\nTHE LAST ONE WROTE"]),
]
THEORY = {"Field": "noise", "Cell": "Voronoi and tiling", "Escape": "fractals", "Memory": "reaction-diffusion",
          "Swarm": "particles"}
ROLES = {"bed": 0, "figure": 2, "light": 3, "text": 4}


def build():
    looks = read_looks()
    assert len(looks) == 40, len(looks)
    decks, bible = [], []
    for d, (name, plugin, rule, nxt, pal, world, words) in enumerate(DECKS):
        row = looks[d * 8:d * 8 + 8]
        assert all(l[2][0][0] == plugin for l in row), name
        clips = []
        for col, look in enumerate(row, start=1):
            p = look[1]
            clips += [bed(col, look, world), body(col, p, rule, "The next deck's rule (%s), in lines." % nxt),
                      figure(col, look), light(col, p), text(col, words[col - 1]), aura(col, p), grain(col), scope(col, p)]
        decks.append({"name": name, "clips": clips})
        bible.append({"name": name, "slug": name.lower(), "theme": THEORY[name], "world": world,
                      "palette": [{"role": r, "hex": ink(pal, s)[:7], "why": "Ink step %d." % s} for r, s in ROLES.items()],
                      "columns": [l[0] for l in row], "text_corpus": [w.replace("\n", " ") for w in words],
                      "moments": MOMENTS[d]})
    return {
        "pack_name": "Path Dependence", "comp_name": "Path Dependence",
        "tagline": "Five ways to make a picture from a rule. Two of them remember.",
        "made_from": "drawn by this repository's own Path plugins (five generators, three effects) with stock Resolume "
                     "generators around them, and no media files",
        "needs": "copy the `Path*.dll` files into `Documents/Resolume Avenue/Extra Effects` and restart Avenue. "
                 "They are in `plugins/path/bin` at the top of this repository (from the pack folder: "
                 "`../../plugins/path/bin`). Without them most of the picture and the ECHO, RELIEF and SORT "
                 "effects are missing.",
        "fft_philosophy": "Bass drives the BED in almost every scene: the noise twists, the cells light up, the fractals brighten, "
                          "new spots are sown, the walkers run faster. It also opens the lens and the rings and widens the beam of "
                          "light. Mids move the thin BODY lines and the small wave at lower right; in Marbled Paper, Loosening Grid "
                          "and Wire they move the BED too. Nothing is tied to the highs except FRINGE (Device knob 7); AURA listens "
                          "to the music by itself.",
        "wildcard_rationale": "MEMORY and SWARM never play the same way twice: they start from nothing when a scene has "
                              "been off for ten seconds, and grow from there.",
        "full_centre": True,
        "layer_transition_ms": {"1": 400, "2": 400, "3": 100, "4": 200, "6": 200, "7": 200, "8": 100},
        "decks": bible}, decks


MOMENTS = [
    ["Open on Magma (scene 1) with only fader 1 up. At the first chorus raise fader 2: thin cell walls appear, the rule of the next deck.",
     "Breakdown: scene 6, Wind Sort, then UP to Undertow. The noise is first sorted into crimson rows, then turns blue and smears."],
    ["Build: Scene Launch 3, then 4. Courtyard is a square grid. In Loosening Grid the squares slide out of line and turn into crooked cells as the mids get louder.",
     "On Leaded Glass (scene 1) take fader 5 down and press PAN (SORT). On the drop turn Device knob 4 up: the blue glass runs out into long threads, longer with the bass. BANK LOCK brings the clean picture back."],
    ["Drop: BED 7, Deep Zoom. The fractal fills the whole picture in lilac and white, the brightest BED of the deck. BED 1, Seahorse, takes you back outside.",
     "Crossfader slowly to the right in scene 1, 3, 4, 6 or 7: the fractal fades out and the lens stays, a small window into it. Fader 5 takes the caption away too."],
    ["Fire Spores (scene 1) early. It begins with a few patches and needs ten to fifteen seconds to fill the frame. After more than ten seconds in other scenes of this deck it starts again from nothing.",
     "Let Labyrinth (scene 3) fill first, about seven seconds. Then each strong bass hit punches small dark holes into the maze, and they close again. No holes? Turn the TEMPO knob up."],
    ["End on Mycelium (scene 1) with faders 2 to 8 down. It starts as a fine net; after about ten seconds a few thick cords stand out.",
     "BED 3, Contours, then BED 8, Weather: the red parallel lines give way to a loose green drift."],
]

if __name__ == "__main__":
    b, d = build()
    for name, data in (("bible.json", b), ("decks.json", d)):
        with open(os.path.join(HERE, name), "w", encoding="utf-8", newline="\n") as f:
            json.dump(data, f, indent=1, ensure_ascii=False)
    print("wrote %d decks, %d clips" % (len(d), sum(len(x["clips"]) for x in d)))
