#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
graphics_pass.py - give a pack bold moving backgrounds in its own colours.

    python -m resolume_build.graphics_pass the-mixers      # rewrites packs/the-mixers/decks.json; then rebuild_all --write

About two hundred scenes stood on a flat dark colour. This puts a strong pattern there instead: one from LOOKS, drawn in the
deck's own palette, breathing with the low band. Every look was photographed in Avenue 7.29 before it was listed here.

PLAN says which look each scene gets, "-" keeps the scene's own background. The pattern is held to a middle brightness
(MID), so captions and figures stay the brightest thing in the picture; "!" at the end lets it go brighter (PEAK), "-" keeps it
low (DIM) behind a scene that is full already, and ":#rrggbb" gives it one colour of its own. RULES holds what a pack's colours mean: colours the pack keeps for one moment are
never used for a background. scene_fixes.py runs last; it also makes every caption bold with a dark edge (readable() below).
Everything moves with the FFT or with its own slow clock, never with the tempo. Running it again gives the same file.
"""
import colorsys
import json
import os
import sys

from .preset_patch import PACKS       # packs/, or beta/ in the public repository

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLEAR = "#00000000"
DIM, MID, PEAK = 0.045, 0.13, 0.26              # relative luminance of the pattern's light colour


def fx(name, fft=None, **params):
    e = {"effect": name, "params": {k.replace("_", " "): v for k, v in params.items()}}
    if fft:
        e["fft"] = fft
    return e


def low(param, floor, ceiling, gain=8.0, release=500):
    """The bass moves `param`. Half a second is as fast as something that fills the picture may fall back (see calm_strobes.py)."""
    return {param: {"band": "low", "gain": gain, "release": release, "floor": floor, "ceiling": ceiling}}


def breathe(ceiling=112.0, scale=100.0, **params):
    """The whole pattern swells a little with the bass. It is last in the chain, so no edge ever shows."""
    return fx("Transform", low("Scale", scale, scale * ceiling / 100.0), Scale=scale, **params)


def zoom(speed=0.008, turn=0.0, slices=3, reach=2.0):
    """Pulses about 100 x speed times a second, measured on 7.29. Keep it at 0.01 or less."""
    return fx("Infinite Zoom", Zoom=speed, Rotation_Speed=turn, Range=reach, Num_Slices=slices, Alpha=0.9)


def checks(x, y, d, m):
    return "Checkered", {"Num X": x, "Num Y": y, "Color 1": d, "Color 2": m}


def gradient(kind, a, b, mode="Smooth"):
    return "Gradient", {"Method": "2 Colors", "Color 1": a, "Color 2": b, "Type": kind, "Mode": mode}


def sine(d, m, waves, width, amp, freq, mode="Line", speed=3.0):
    return "Sine Wave", {"Waves": waves, "Mode": mode, "Line Width": width, "Fuzzyness": 0.05, "Mirror": False,
                         "Frequency": freq, "Main Speed": speed, "Modulator": 4.0, "Modulation Depth": 1.2,
                         "Modulator Speed": 2.0, "Amplitude": amp, "Color": m, "BG Color": d}


def spiral(d, m, leafs, zoom_, distortion, speed=0.6, turn="Clockwise", ram=0.0):
    return "Spiral", {"Direction": turn, "Leafs": leafs, "Zoom": zoom_, "Distortion": distortion, "Fuzzyness": 0.04,
                      "Speed": speed, "Ramification": ram, "Color": m, "BG Color": d}


def mask(shape, scale, rotation=0.0, swell=None):
    return fx("Shape Mask", low("Scale", scale, scale * swell) if swell else None, Shape=shape, Scale=scale, Rotation=rotation,
              Feather=2.0)


def cells(shape, across, margin, tight):
    """A close wall of one shape, drawn in the picture's own colours. The bass closes the gaps."""
    return fx("Meta Shape", low("Margin", margin, tight), Resolution=float(across), Shape_1=shape, Shape_2=shape, Mode="Fill",
              Color="Sampled", Margin=margin)


def goo(size, speed, amount):
    """Bends the picture slowly by its own clock, so a wall of shapes never stands still."""
    return fx("Goo", Resolution=float(size), Speed=speed, MaxDistortionX=amount, MaxDistortionY=amount)


def polar(rings, parts):
    return fx("PolarKaleido", Rings=rings, Parts=parts)


def tint(d, m):
    return fx("Tint", Black_To=d, White_To=m)


# name: f(dark, middle, second middle, variant 0-7) -> ((source, params), [effects], {fft on the source}, what it shows)
LOOKS = {
    "ribbons": lambda d, m, h, v: (spiral(d, m, 2 + v % 4, 0.6 + 0.2 * (v % 3), 3.0, 0.6, ("Clockwise", "Anti-clockwise")[v % 2]),
                                   [breathe()], {}, "wide spiral ribbons turning"),
    "flower": lambda d, m, h, v: (spiral(d, m, 2, 0.4, 40.0, 0.4), [polar(3, 4 + 2 * (v % 3)), breathe()], {},
                                  "a spiral folded into a flower"),
    "scrolls": lambda d, m, h, v: (spiral(d, m, 5, 0.8, 20.0, 0.4, ram=1.2), [fx("Mirror Quad"), breathe()], {},
                                   "four mirrored scrolls"),
    "grooves": lambda d, m, h, v: (("Rings", {"Num Rings": 24.0, "Size": 0.5, "Spacing": 0.24 + 0.02 * (v % 4), "Line Width": 0.2,
                                              "Style": "Alternate", "Gap": 14.0, "Rotation Step": 11.0, "Color 1": m, "Color 2": h}),
                                   [goo(4 + v % 3, 0.15, 0.4), breathe(118.0)], {}, "grooves of a warped record, every ring open at one point"),
    "tunnel": lambda d, m, h, v: (checks(24, 14, d, m), [fx("Tunnel", Speed=0.55, Twist=0.4 + 0.05 * v, Kaleidoscope=0.3),
                                                         breathe(112.0, 150.0)], {}, "a flight down a chequered tunnel"),
    "rays": lambda d, m, h, v: (checks(16 + 4 * (v % 4), 1, d, m), [fx("Tunnel", Speed=0.55, Twist=0.6), breathe(112.0, 150.0)], {},
                                "rays twisting towards the middle"),
    "dartboard": lambda d, m, h, v: (checks(8 + 2 * (v % 3), 6 + v % 3, d, m), [polar(2, 2), zoom(0.008, 0.1), breathe()], {},
                                     "a dartboard that keeps coming"),
    "barrel": lambda d, m, h, v: (checks(16 + 4 * (v % 3), 9 + v % 4, d, m), [zoom(0.008, 0.05), fx("Fish Eye"), breathe()], {},
                                  "chequers over a ball"),
    "whirl": lambda d, m, h, v: (checks(18, 10, d, m), [zoom(0.008, 0.12), fx("Twisted", low("Twirl", 0.6, 0.85), Twirl=0.7, Radius=1.0)], {},
                                 "chequers wrung by the bass"),
    "starburst": lambda d, m, h, v: (checks(24, 14, d, m), [zoom(0.008), fx("Suckr", low("Suck", 0.6, 0.9), Suck=0.75)], {},
                                     "chequers pulled into a star"),
    "zebra": lambda d, m, h, v: (checks(20, 12, d, m), [fx("Wave Warp", Mode=0.0, Height=0.6, Width=0.4 + 0.05 * v, Speed=0.55),
                                                        breathe()], {}, "bands bent like a zebra's coat"),
    "op": lambda d, m, h, v: (checks(20 - 4 * (v % 3), 12, d, m), [fx("Bendoscope", Divisions=0.1 + 0.1 * (v % 4)),
                                                                    fx("Wave Warp", Mode=0.0, Height=0.12 + 0.04 * (v % 3), Width=0.6, Speed=0.3)], {},
                              "op art: chequers fanned out from the middle, waving"),
    "crazy": lambda d, m, h, v: (checks(16, 9, d, m), [fx("Goo", Resolution=10 + v, Speed=0.12, MaxDistortionX=0.5, MaxDistortionY=0.5),
                                                       breathe()], {}, "tiles sliding out of square"),
    "hills": lambda d, m, h, v: (sine(d, m, 4 + v % 3, 0.2, 0.5, 2.5, "Fill"), [breathe()], {}, "rows of hills passing"),
    "waves": lambda d, m, h, v: (sine(d, m, 5 + v % 4, 0.35, 0.3, 2.2), [breathe()], low("Amplitude", 0.22, 0.5),
                                 "thick waves that rise with the bass"),
    "ink": lambda d, m, h, v: (sine(d, m, 4 + v % 4, 0.35 if v % 4 else 0.45, 0.3, 2.2), [fx("Bendoscope", Divisions=0.2 + 0.1 * (v % 3)), breathe()],
                               low("Amplitude", 0.22, 0.5), "waves folded into an ink blot"),
    "agate": lambda d, m, h, v: (sine(d, m, 5 + v % 2, 0.2, 0.13, 1.0 + 0.5 * (v % 3), "Fill"), [polar(1, 1), breathe()], low("Amplitude", 0.09, 0.3),
                                 "the bands of an agate, bent by the bass"),
    "strands": lambda d, m, h, v: (sine(d, m, 6 + v % 3, 0.35, 0.3, 2.2), [breathe(112.0, 178.0, Rotation_Z=90.0)],
                                   low("Amplitude", 0.22, 0.5), "thick strands hanging and swaying"),
    "mandala": lambda d, m, h, v: (sine(d, m, 5, 0.2, 0.5, 3.0, "Fill"), [polar(2, 4 + v % 4), breathe()], {},
                                   "waves folded into a rosette"),
    "cracks": lambda d, m, h, v: (sine(d, m, 8, 0.2, 0.8, 6.0), [polar(1, 5 + v % 3), fx("Trails", Feedback=0.7, Mode="Lighten"),
                                                                 breathe()], {}, "lines running out from the middle"),
    "pinwheel": lambda d, m, h, v: (gradient("Angular", m, d), [polar(1, 6 + v % 4), fx("Twisted", low("Twirl", 0.6, 0.85), Twirl=0.72, Radius=1.0),
                                                                fx("Goo", Resolution=4.0, Speed=0.1, MaxDistortionX=0.3, MaxDistortionY=0.3),
                                                                breathe()], {}, "a shaded pinwheel, wrung by the bass"),
    "ripple": lambda d, m, h, v: (checks(1, 7 + v % 3, d, m), [polar(1, 1), zoom(0.008, 0.0, 4), breathe()], {}, "rings going out from the middle"),
    "blobs": lambda d, m, h, v: (("Metaballs", {"Grid": 2 + v % 3, "Blend": "Minimal", "Size": 0.8, "Distance": 0.5, "Radius": 0.55,
                                                "Fuzzyness": 0.05, "Speed": 1.5, "Color": m, "BG Color": d}),
                                 [breathe()], low("Size", 0.72, 0.88), "drops joining and parting"),
    "splash": lambda d, m, h, v: (("Metaballs", {"Grid": 3, "Blend": "Minimal", "Size": 0.8, "Distance": 0.5, "Radius": 0.5,
                                                 "Fuzzyness": 0.05, "Speed": 1.5, "Color": m, "BG Color": d}),
                                  [polar(1, 5 + v % 4), breathe()], low("Size", 0.72, 0.88), "drops thrown out from the middle"),
    "dots": lambda d, m, h, v: (gradient("Horizontal", m, h), [cells("Circle", 8 + 2 * (v % 3), 0.32, 0.1), goo(5, 0.2, 0.6)], {},
                                "a wall of lamps that swell with the bass"),
    "hexes": lambda d, m, h, v: (gradient(("Radial", "Vertical")[v % 2], m, h), [cells("Hexagon", 8 + 2 * (v % 3), 0.28, 0.08), goo(4 + v % 2, 0.2, 0.55)], {},
                                 "a comb of hexagons that swell with the bass"),
    "pads": lambda d, m, h, v: (gradient("Horizontal", m, h), [mask("Square", 100.0), fx("Grid Cloner", low("Input Scale", 16.0, 23.0),
                                Columns=6, Rows=4, Input_Scale=17.0, Width=1.5, Height=0.9), goo(4, 0.2, 0.7)], {}, "a wall of pads that swell with the bass"),
    "star": lambda d, m, h, v: (gradient("Vertical", m, h), [mask("Triangle", 70.0, swell=1.3), polar(1, 5), zoom(0.008, 0.1, 4)], {},
                                "a five-pointed star wipe, over and over"),
    "diamond": lambda d, m, h, v: (checks(2, 1, m, h), [mask("Square", 52.0, 45.0, 1.4), zoom(0.008, 0.0, 4)], {}, "a diamond wipe, over and over"),
    "triangle": lambda d, m, h, v: (gradient("Vertical", m, h), [mask("Triangle", 70.0, swell=1.4), zoom(0.008, 0.12, 4)], {}, "a triangle wipe, over and over"),
    "portal": lambda d, m, h, v: (("Tunnelines", {"Color 1": m, "Color 2": h, "Line Width": 0.06, "Zoom": 2.2, "Vertical": 0.1,
                                                  "Frequency": 0.25, "Horizontal": 0.12}),          # 8 pulses a second at Frequency 1
                                  [fx("Trails", Feedback=0.8, Mode="Lighten"), fx("Kaleidoscope", Angles=0.25)], low("Zoom", 1.8, 2.8),
                                  "a glowing tunnel, folded"),
    "well": lambda d, m, h, v: (("Tunnelines", {"Color 1": m, "Color 2": h, "Line Width": 0.1, "Zoom": 1.2, "Vertical": 0.15,
                                                "Frequency": 0.9, "Horizontal": 0.18}), [breathe()], low("Zoom", 1.0, 1.6), "a deep well"),
    "terrain": lambda d, m, h, v: (("Line Scape", {"Tilt": 45.0, "Height": 18.0, "Line Width": 1.6, "Jagginess": 0.1 + 0.05 * v,
                                                   "Speed": 0.8, "Color": m, "Position Y": 6.0, "Attenuation": 160.0}), [],
                                   low("Height", 12.0, 22.0), "a landscape of lines that rises with the bass"),
    "silk": lambda d, m, h, v: (("Abstract Field", {"Octaves": 4.0, "Amplitude": 0.8, "Density": 0.6}),
                                [tint(d, m), fx("Kuwahara", Radius=9.0), breathe(125.0)], {}, "a painted cloud"),
    "facets": lambda d, m, h, v: (("Abstract Field", {"Octaves": 2.0, "Amplitude": 1.0, "Density": 0.9}),
                                  [tint(d, m), fx("Triangulate", Scale=0.3, Levels=6.0), breathe()], {}, "a cloud cut into facets"),
}


# Looks that come out darker than the colour they are given (layers of zoom, thin lines, small shapes): how much to add back.
BOOST = {"barrel": 1.9, "whirl": 1.9, "starburst": 1.9, "dartboard": 1.4, "dots": 1.8, "hexes": 1.5, "pads": 1.6, "grooves": 2.0, "facets": 3.5, "ripple": 1.4,
         "silk": 1.6, "cracks": 1.8, "terrain": 2.2, "portal": 1.8, "pinwheel": 1.5, "triangle": 1.4}


def _rgb(h):
    return [int(h.lstrip("#")[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]


def _lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _lum(rgb):
    return sum(w * _lin(c) for w, c in zip((0.2126, 0.7152, 0.0722), rgb))


def at_level(colour, level):
    """The same hue, as bright as `level`. A near-white becomes a grey, a strong colour stays strong."""
    rgb = _rgb(colour)
    h, s, v = colorsys.rgb_to_hsv(*rgb)
    lo, hi = 0.0, 1.0
    for _ in range(24):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if _lum(colorsys.hsv_to_rgb(h, s, mid)) < level else (lo, mid)
    return "#%02x%02x%02xff" % tuple(round(255 * c) for c in colorsys.hsv_to_rgb(h, s, hi))


def palette(deck, avoid=()):
    """(dark, strong colours, most colourful first) from a bible deck."""
    cols = [p["hex"] for p in deck["palette"]]
    dark = min(cols, key=lambda c: _lum(_rgb(c)))
    strong = sorted((c for c in cols if _lum(_rgb(c)) > 0.05 and c not in avoid), key=lambda c: -colorsys.rgb_to_hsv(*_rgb(c))[1])
    vivid = [c for c in strong if colorsys.rgb_to_hsv(*_rgb(c))[1] > 0.3]
    return dark[:7] + "ff", vivid if len(vivid) > 1 else (strong or cols)[:3]


def akin(colour, palette_colours):
    """The colour of the palette with the same hue as a caption; a caption without a hue keeps its own colour."""
    hue, sat, _ = colorsys.rgb_to_hsv(*_rgb(colour))
    if sat < 0.1:
        return colour[:7]
    return min(palette_colours, key=lambda c: abs((colorsys.rgb_to_hsv(*_rgb(c))[0] - hue + 0.5) % 1.0 - 0.5))


def background(entry, deck, column, rules, caption):
    level = {"!": PEAK, "-": DIM}.get(entry[-1], rules.get("level", MID))
    name, _, own = entry.rstrip("!-").partition(":")
    dark, strong = palette(deck, rules.get("avoid", ()))
    if own:
        strong = [own]
    elif rules.get("caption colour"):
        strong = [akin(caption, strong)]
    m, h = strong[(column - 1) % len(strong)], strong[column % len(strong)]
    level = min(0.3, level * BOOST.get(name, 1.0))
    m, h = (at_level(c, level * k * (1.0 if colorsys.rgb_to_hsv(*_rgb(c))[1] > 0.3 else 0.7)) for c, k in ((m, 1.0), (h, 0.7)))
    (source, params), effects, fft, shows = LOOKS[name](dark, m, h, column - 1)
    return {"layer": 1, "column": column, "name": name.title(), "source": source, "params": params, "fft": fft,
            "effects": effects, "opacity": 1.0, "why": "%s%s, in the deck's own colours." % (shows[0].upper(), shows[1:])}


ONE_WEIGHT = ("OCR A Extended", "Baskerville Old Face", "Engravers MT", "Lucida Console")     # Windows has no Bold of these
FINE = ("Bodoni MT", "Perpetua Titling MT", "Courier New", "Consolas", "Cascadia Mono")     # bold, but a black edge would eat their thin strokes
HEAVY = ("Franklin Gothic Heavy", "Elephant")               # heavy as they are
OWN = {**{face: 0.35 for face in ONE_WEIGHT}, **{face: 0.2 for face in FINE}, **{face: 0.06 for face in HEAVY}, "Courier New": 0.25,
       "Bahnschrift": 0.15}                                    # outline in the letters' own colour; every other face 0.12
TEXTS = ("Text Block", "Text Animator")


def bold(p):
    if p.get("Font", "Arial") not in ONE_WEIGHT + HEAVY:
        p["Style"] = "Bold Italic" if "Italic" in p.get("Style", "Bold") else "Bold"


def lifted(colour, level):
    """The same hue as bright as it gets, then towards white, until it is as bright as `level`."""
    rgb = _rgb(colour)
    if _lum(rgb) > level - 0.01:
        return colour if len(colour) == 9 else colour + "ff"
    rgb = [c / max(max(rgb), 0.01) for c in rgb]
    while _lum(rgb) < level:
        rgb = [c + (1 - c) * 0.05 for c in rgb]
    return "#%02x%02x%02xff" % tuple(round(255 * c) for c in rgb)


def readable(clip, level=0.5):
    """A caption means something, so it is bold, at least `level` bright (white and grey words: 0.85) and has a dark edge. Compared in
    photographs of twenty faces, on dark and on bright pictures. A black outline takes its width from the letters and makes every face
    look thinner. So the outline has the letters' own colour, which makes them heavier, and a tight black rim and a soft shadow
    follow behind it. Both can darken the picture because the caption layer is Alpha and on no side of the crossfader."""
    p = clip["params"]
    if clip["source"] not in TEXTS or not p.get("Text"):
        return
    bold(p)
    p["Outline Width"] = 0.0
    if _lum(_rgb(p.get("Color", "#ffffff"))) < 0.02:       # black words on a white card
        return
    hue, sat, _ = colorsys.rgb_to_hsv(*_rgb(p.get("Color", "#ffffff")))
    red = sat > 0.3 and (hue < 0.05 or hue > 0.93)         # red words stay red
    p["Color"] = lifted(p.get("Color", "#ffffffff"), 0.23 if red else max(level, 0.85) if sat < 0.2 else level)
    p["Outline Color"], p["Outline Width"] = p["Color"], OWN.get(p.get("Font"), 0.12)
    clip["effects"] = [e for e in clip["effects"] if e["effect"] != "Drop Shadow"] + [
        fx("Drop Shadow", Distance=0.0, Angle=45.0, Color="#000000ff", Spread=0.0025, Strength=32.0),
        fx("Drop Shadow", Distance=3.0, Angle=45.0, Color="#000000ff", Spread=0.004, Strength=32.0)]


# What a pack's colours mean: "avoid" are kept for one moment each; "caption colour" follows the scene's caption.
RULES = {
    "library-hand": {"caption colour": True, "level": 0.045, "caption level": 0.6},   # cyan = documented, orange = proposed
    "signal-lost": {"avoid": ["#e0432a"]},                                       # red = the ON AIR lamp and the gauge needle
    "studio-one": {"avoid": ["#c41e1e", "#d9a441", "#262420"]},                   # no colour enters the studio
    "dead-air": {"caption level": 0.6, "avoid": ["#b3162b", "#5b3c8a", "#e3a21a", "#2b6cff", "#4f8a6b", "#a8323a", "#ffe8a3", "#d9a441"]},
    "dew-line": {"caption level": 0.7, "avoid": ["#a4d6e8", "#1b2733", "#ff2a1a", "#a21c2a", "#9ec4d8", "#ff3b30"],
                 "dim": {"Sixty Threads Up": 0.4, "Threads In Wind": 0.4}},       # a hundred white lines over their own caption
}

# Which background each scene gets, deck by deck, columns 1 to 8.
PLAN = {
    "the-surface": [
        "pads barrel tunnel- crazy ribbons:#3ddc84 whirl:#ffae1a ink zebra",               # the grid: forty pads
        "strands pads ribbons ripple blobs diamond op waves",           # the strips: buttons and faders
        "grooves agate dartboard pinwheel whirl triangle mandala tunnel",   # knobs and transport
        "splash waves rays hexes hills tunnel dartboard! flower",                 # the wire: bytes going past
        "pinwheel! portal hills diamond star! barrel crazy op",             # SE-500: wipes and pictures in pictures
    ],
    "the-manual": [
        "tunnel hexes hills barrel ribbons strands flower well-",            # vocabulary
        "triangle- pads starburst diamond ripple ink dartboard whirl",    # the clip
        "grooves zebra waves hills agate mandala pinwheel rays",            # parameters: curves, dials
        "blobs waves ribbons crazy splash pads silk op",                  # blend modes: something to blend with
        "scrolls dots portal tunnel facets triangle- hexes -",                  # this rig; the last scene stays Shortcut-mode blue
    ],
    "library-hand": [
        "grooves rays strands mandala tunnel ripple hexes whirl",            # the plinths: machines that play records
        "waves crazy ribbons op diamond grooves pads hills",              # the hand: scratching
        "dots agate zebra facets barrel diamond portal splash",             # the catalog: tags and cameras
        "hills starburst dartboard ink flower pinwheel grooves -",         # the ledger; the sources stay quiet
        "grooves dots strands well zebra rays scrolls ripple",               # the turntable
    ],
    "signal-lost": [
        "silk zebra rays! crazy waves ripple:#e0432a strands whirl",         # sign-on; red is the ON AIR lamp
        "pads splash mandala facets dartboard - portal tunnel",              # writers' room; [BEAT] holds still
        "hexes grooves strands:#e0432a barrel blobs ink rays scrolls",      # the cast
        "pads- hexes strands mandala waves diamond tunnel flower:#ffb347",    # the graph: boxes and wires
        "op hills cracks silk grooves pinwheel ripple rays:#e0432a-",      # the shivering gauge
    ],
    "studio-one": [
        "- strands hills dots tunnel waves facets -",                        # the studio; dead air stays dead
        "ripple silk ribbons whirl splash rays - terrain",                   # Grovers Mill; the cut line stays dark
        "ink zebra starburst strands blobs pinwheel barrel -",           # the visitors
        "hills silk diamond facets cracks op triangle waves",           # New York
        "- dots crazy zebra pads tunnel grooves agate-",                     # the morning after
    ],
    "dead-air": [
        "silk ripple waves - - - - -",                                       # 1:7 is NO CARRIER: dark on purpose
        "barrel dartboard rays - - whirl - grooves",                         # 2:4 is 45 minutes of dead air
        "- - - - - - - scrolls",
        "agate:#c1121f scrolls starburst:#c1121f - mandala:#1f4fbf - pinwheel:#c1121f -",
        "hills - zebra ink - strands - silk",
    ],
    "dew-line": [
        "strands flower starburst ripple mandala ribbons - silk",            # the web as geometry
        "well agate waves rays tunnel:#b03a22 - - -",                       # the funnel
        "- - - - strands - - -",
        "blobs - - silk splash - - ink",
        "- - dartboard - - - - -",
    ],
    "the-mixers": [
        "dots barrel hexes grooves diamond tunnel waves flower!",            # the controller: pads, faders, knobs, crossfader
        "ribbons op ripple diamond whirl! starburst waves pinwheel-",     # Edirol V-4: wipes and beat cuts
        "mandala star triangle diamond! crazy rays hexes flower",            # Videonics MXPro: 501 transitions
        "pinwheel diamond star! barrel tunnel agate facets! triangle",       # Videonics MX-1: 239 effects
        "zebra grooves whirl ink strands hills! grooves tunnel",           # JVC S-VHS: tape, tracking, heads
        "strands portal ribbons hills blobs splash facets starburst!",       # the patch bay: cables
    ],
}


def run(slug):
    folder = os.path.join(PACKS, slug)
    bible = json.load(open(os.path.join(folder, "bible.json"), encoding="utf-8"))
    path = os.path.join(folder, "decks.json")
    raw = open(path, encoding="utf-8", newline="").read()
    data = json.loads(raw)
    decks = data["decks"] if isinstance(data, dict) else data
    rules, n = RULES.get(slug, {}), 0
    for deck, clips, row in zip(bible["decks"], decks, PLAN[slug]):
        row = row.split()
        assert len(row) == 8, (deck["name"], len(row))
        captions = {c["column"]: c["params"].get("Color", "#ffffffff") for c in clips["clips"] if c["layer"] == 5}
        for i, clip in enumerate(clips["clips"]):
            if clip["layer"] == 1 and row[clip["column"] - 1] != "-":
                clips["clips"][i] = background(row[clip["column"] - 1], deck, clip["column"], rules,
                                                  captions[clip["column"]])
                n += 1
            if clip["name"] in rules.get("dim", {}):
                clip["opacity"] = rules["dim"][clip["name"]]
        # the kinetic pass's grey moving textures were there because nothing else moved; over a pattern they only cloud it
        for clip in clips["clips"]:
            if clip["layer"] == 7 and "Kinetic pass" in clip.get("why", "") and row[clip["column"] - 1] != "-":
                clip["opacity"] = min(clip.get("opacity", 1.0), 0.1)
    from . import scene_fixes
    scene_fixes.apply(slug, decks)
    text = json.dumps(data, indent=1, ensure_ascii=False) + ("\n" if raw.endswith("\n") else "")
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text.replace("\n", "\r\n") if "\r\n" in raw else text)
    print("%s: %d backgrounds" % (slug, n))


if __name__ == "__main__":
    for s in sys.argv[1:] or sys.exit(__doc__):
        run(s)
