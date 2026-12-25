#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
older_comps.py - new pictures for the comps that came before the packs, in their own files.

    python -m resolume_build.older_comps orbit "react-kit/beta/compositions/Res React Orbit Gen.avc"
    python -m resolume_build.older_comps live "react-kit/beta/compositions/Res React Live Gen.avc"
    python -m resolume_build.older_comps telemetry "react-kit/beta/telemetry/compositions/Res React Telemetry.avc"

orbit      every clip was a generator in its default colours. Each deck gets its own five colours, a strong background per
           column (the LOOKS of graphics_pass) and one body, one orbit and one light above it.
live       the signal sources stay. Layer 1 gets the background of its deck, the green signals take the deck's colour and
           go through the deck's own lens, and the sign-off line says the deck's name.
telemetry  the snow of column 8 no longer burns the frame out.

Layers, decks, columns, links and the composition's effects stay. Running it again gives the same file.
"""
import html
import os
import re
import sys

from . import avc as A
from . import graphics_pass as G
from .type_walls import strip

CLEAR = G.CLEAR
TITLES = {"orbit": "Res React Orbit Gen", "live": "Res React Live Gen", "telemetry": "Res React Telemetry"}
CLIP = re.compile(r'\t\t<Clip name="[^"]*" uniqueId="\d+" layerIndex="(\d+)" columnIndex="(\d+)">.*?</Clip>', re.S)

# dark, main, second, accent, light; then one look per column
ORBIT = [
    ("#050a1a #1f6feb #27c4c4 #ffd166 #f2f6ff", "waves grooves barrel strands ripple rays terrain mandala silk"),          # Physics
    ("#120c08 #c8632a #8d99a6 #ffe2b0 #fff4e0", "crazy blobs facets silk cracks dots well hills ripple"),                 # Mercury: a baked rock
    ("#14031a #e0218a #ff7a1a #ffe45e #ffffff", "splash flower starburst portal pinwheel hexes whirl ripple blobs"),      # Fusion
    ("#070418 #5b3df5 #1fb6ff #c9b6ff #eeeeff", "ribbons scrolls tunnel flower silk grooves pinwheel terrain well"),      # Galactic Year: spiral arms
    ("#120205 #d7263d #3a56ff #ff9f6b #ffe0d0", "ripple well zebra tunnel triangle rays whirl star strands"),             # Redshift: red leaves, blue comes
]
LIVE = [
    ("#04100a #1f9d5a #0f6f7a #5dffa0 #f0fff4", "terrain tunnel waves grooves ripple zebra well silk", "REACT"),
    ("#0b0716 #7a3cff #ff4fa0 #ffb0dd #fff0fa", "rays barrel strands crazy starburst hills whirl facets", "SIGNAL ON"),
    ("#06121c #1f8fd6 #5ad1c0 #a8ecff #f2fbff", "ripple blobs waves silk hills splash well flower", "FIRST BREATH"),
    ("#0f0d05 #c98a12 #7f8f1f #ffd95a #fffbe6", "pads hexes dots tunnel crazy zebra dartboard triangle ripple", "BOOT"),
    ("#17100c #d9602c #2f7f8f #ffd0a0 #fff6ec", "scrolls cracks mandala facets strands ribbons silk pinwheel", "SKETCHBOOK"),
    ("#0a0a0c #8c1f3a #54607a #ffd7c2 #f6f2ea", "dartboard ripple star portal rays grooves diamond whirl", "TRANSMISSION ENDED"),
]
# What each deck of Live Gen does to its signals. Four effects on a clip is the limit, and these are light ones.
LENS = [[], [("Mirror Quad", {})], [("Fish Eye", {})], [("PolarKaleido", {"Rings": 1, "Parts": 4})],
        [("Twisted", {"Twirl": 0.62, "Radius": 1.0})], [("PolarKaleido", {"Rings": 2, "Parts": 6})]]
SIGNALS = ("Green Oscillator", "Graticule Drift", "Phosphor Trails", "Beat Gate Strobe", "Flicker Leader")


def figures(main, second, accent, light, v):
    """Bodies, orbits and lights: (name, source, params, effects, fft, opacity)."""
    fx, low = G.fx, G.low
    left = -1 if v % 2 else 1
    body = [
        ("Planet", *G.gradient("Horizontal", accent, main), [G.mask("Circle", 44.0, swell=1.35), fx("Transform", Position_X=250.0 * left, Rotation_Z=35.0)], {}, .95),
        ("Moons", *G.gradient("Vertical", light, second), [G.mask("Circle", 15.0, swell=1.5), fx("Transform", Position_X=330.0), G.polar(1, 5 + v % 4)], {}, .9),
        ("Drops", "Metaballs", {"Grid": 3, "Blend": "Minimal", "Size": .55, "Distance": .6, "Radius": .4, "Fuzzyness": .06, "Speed": 1.2, "Color": accent, "BG Color": CLEAR}, [], low("Size", .45, .75), .85),
        ("Eclipse", *G.gradient("Radial", light, main), [G.mask("Circle", 52.0, swell=1.2)], {}, .75),
        ("Crystal", *G.gradient("Vertical", light, main), [G.mask("Hexagon", 48.0, 15.0 * v, 1.35)], {}, .9),
        ("Pair", *G.gradient("Horizontal", accent, second), [G.mask("Circle", 26.0, swell=1.5), fx("Transform", Position_X=300.0), G.polar(1, 2)], {}, .95),
        ("Star", *G.gradient("Radial", light, accent), [G.mask("Triangle", 60.0, swell=1.3), G.polar(1, 5), fx("Transform", Scale=60.0, Rotation_Z=10.0 * v)], {}, .9),
        ("Comets", "Metaballs", {"Grid": 2, "Blend": "Minimal", "Size": .3, "Distance": .8, "Radius": .5, "Fuzzyness": .05, "Speed": 2.0, "Color": light, "BG Color": CLEAR}, [fx("Trails", Feedback=.8, Mode="Lighten")], low("Size", .25, .5), .9),
        ("Horizon", "Line Scape", {"Tilt": 52.0, "Height": 18.0, "Line Width": 1.4, "Jagginess": .2, "Speed": .7, "Color": accent, "Position Y": 4.0, "Attenuation": 150.0}, [], low("Height", 12.0, 23.0), .9),
    ]

    def rings(n, size, spacing, width, gap, step):
        return "Rings", {"Num Rings": n, "Size": size, "Spacing": spacing, "Line Width": width, "Style": "Alternate", "Gap": gap, "Rotation Step": step, "Color 1": accent, "Color 2": light}

    orbit = [
        ("Orbits", *rings(5.0, .4, .30, .035, 90.0, 40.0), [G.breathe(114.0)], {}, .8),
        ("Ellipse", *rings(4.0, .5, .34, .05, 70.0, 55.0), [fx("Transform", low("Rotation Z", -25.0, -10.0), Scale=115.0, Scale_H=32.0, Rotation_Z=-20.0 * left)], {}, .9),
        ("Arms", *G.spiral(CLEAR, accent, 2, 1.1, 5.0, .4), [G.mask("Circle", 92.0)], {}, .55),
        ("Wave", *G.sine(CLEAR, light, 1, .10, .35, 1.8), [], low("Amplitude", .2, .6), .8),
        ("Atom", *rings(2.0, .75, .20, .05, 30.0, 90.0), [fx("Transform", Scale=100.0, Scale_H=30.0), G.polar(1, 3)], {}, .8),
        ("Field", *G.sine(CLEAR, accent, 5, .06, .5, 1.2), [G.polar(1, 2)], low("Amplitude", .3, .7), .75),
    ]
    lights = [
        ("Trace", *G.sine(CLEAR, light, 1, .05, .15, 3.0), [fx("Transform", Position_Y=400.0)], {"Amplitude": {"band": "mid", "gain": 8, "release": 260, "floor": .05, "ceiling": .5}}, .7),
        ("Sparks", *G.gradient("Horizontal", light, accent), [G.mask("Circle", 80.0), fx("Grid Cloner", {"Input Scale": {"band": "high", "gain": 9, "release": 300, "floor": 1.2, "ceiling": 5.0}}, Columns=8, Rows=4, Input_Scale=1.5, Width=1.0, Height=1.0)], {}, .8),
        ("Echo", *rings(3.0, .9, .25, .02, 0.0, 0.0), [fx("Transform", low("Scale", 60.0, 150.0, 9.0, 500), Scale=80.0)], {}, .6),
    ]
    return body, orbit, lights


def ffts(d):
    return {k: (b["band"], b["gain"], b["release"], b["floor"], b["ceiling"]) for k, b in (d or {}).items()}


class Splicer:
    def __init__(self, blends, base):
        self.comp = A.Composition("x", id_base=base)
        for i, b in enumerate(blends):
            self.comp.add_layer("L%d" % i, b)
        self.deck = self.comp.add_deck("x", ["c"] * 9)

    def clip(self, layer, column, name, source, params, effects, fft, opacity, nl):
        self.deck.clips.clear()
        fx = [self.comp.make_effect(e["effect"], e["params"], None, None, ffts(e.get("fft")) or None, False) for e in effects]
        return self.deck.add_clip(layer, column, name, source, params, ffts(fft), 1, opacity, fx).xml(self.comp.ids).strip("\n").replace("\n", nl)


def bed(colours, look, column):
    dark, main, second, accent, light = colours.split()
    deck = {"palette": [{"hex": c} for c in (dark, main, second)]}
    c = G.background(look, deck, column + 1, {}, light)
    return c["name"], c["source"], c["params"], c["effects"], c["fft"], c["opacity"]


def add_effects(clip, comp, effects):
    clip = strip(clip)
    end = re.search(r'\n(\t+)</RenderPass>\r?\n\t+<ChoosableMixer name="Blend">', clip) or re.search(r'(?=</RenderPass>\r?\n(\t+)<ChoosableMixer name="Blend">)', clip)
    depth = len(end.group(1)) + 1
    xml = "".join("\n" + comp.make_effect(n, dict(v), None, None, None, False).xml(depth, comp.ids) for n, v in effects)
    return clip[:end.start()] + xml.replace("\n", "\r\n" if "\r\n" in clip else "\n") + clip[end.start():]


def name_of(clip):
    return html.unescape(re.search(r'<Param name="Name"[^>]* value="([^"]*)"', clip).group(1))


def orbit(text, nl):
    s = Splicer(["Alpha", "Screen", "Screen", "Add"], 8810000000000)

    def one(m, deck):
        layer, col = int(m.group(1)), int(m.group(2))
        colours, looks = ORBIT[deck]
        dark, main, second, accent, light = (c + "ff" for c in colours.split())
        if layer == 0:
            part = bed(colours, looks.split()[col], col)
        else:
            row = figures(main, second, accent, light, col)[layer - 1]
            # a different body over each background, and no deck repeats another deck's pairings
            part = row[(col * (1, 2, 1)[layer - 1] + deck * (2, 1, 1)[layer - 1]) % len(row)]
            part = part[:5] + (part[5] * (1.0, .8, .7)[layer - 1],)
        return s.clip(layer, col, *part, nl)
    return one


def live(text, nl):
    s = Splicer(["Alpha", "Screen", "Screen", "Add"], 8810000000000)

    def one(m, deck):
        clip, layer, col = m.group(0), int(m.group(1)), int(m.group(2))
        colours, looks, line = LIVE[deck]
        dark, main, second, accent, light = colours.split()
        looks = looks.split()
        if layer == 0:
            return s.clip(0, col, *bed(colours, looks[col % len(looks)], col), nl)
        name = name_of(clip)
        clip = re.sub(r'(<Param(?:Text)? name="(?:Text|Lines)"[^>]*value=")TRANSMISSION ENDED(")', lambda k: k.group(1) + line + k.group(2), strip(clip))
        clip = re.sub(r'(<ParamRange name="Feedback"[^>]* value=")0\.9[45]\d*(")', r"\g<1>0.82\2", clip)       # the trails never cleared
        effects = []
        if name in SIGNALS + ("Test Card",) or layer == 3:
            effects.append(("Tint", {"Black To": "#000000ff", "White To": (main if name in ("Flicker Leader", "Test Card") else (accent, light, accent)[(layer + col) % 3]) + "ff"}))
        if layer == 1 and name in SIGNALS:
            effects += LENS[deck]
        return add_effects(clip, s.comp, effects) if effects else clip
    return one


def telemetry(text, nl):
    def one(m, deck):
        clip = m.group(0)
        if name_of(clip) != "SNOW":
            return clip
        # dashboard dial 4 holds this opacity, so the dial has to say the same
        clip = re.sub(r'(<ParamRange name="Link 4"[^>]* default=")[^"]*(" value=")[^"]*(")', r"\g<1>0.16\g<2>0.16\3", clip)
        return re.sub(r'(<ParamRange name="Opacity"[^>]* value=")[^"]*("(?:[^<]|<DurationSource/>)*<PhaseSourceDashboardLink [^>]*phase=")[^"]*(")', r"\g<1>0.16\g<2>0.16\3", clip)
    return one


def patch(kind, text):
    nl = "\r\n" if "\r\n" in text else "\n"
    one = {"orbit": orbit, "live": live, "telemetry": telemetry}[kind](text, nl)
    if kind == "live":                          # above 0.5 a Screen or Add layer fades out what lies under it
        end = text.index("<Deck ")
        text = re.sub(r'(<ParamRange name="Opacity" T="DOUBLE" default="0.5" value=")1(")', r"\g<1>0.5\2", text[:end]) + text[end:]
    return CLIP.sub(lambda m: one(m, text.count("<Deck ", 0, m.start()) - 1), text)


if __name__ == "__main__":
    kind, path = sys.argv[1:3]
    if TITLES.get(kind) != os.path.splitext(os.path.basename(path))[0]:
        sys.exit("%s is for %s.avc only" % (kind, TITLES.get(kind, "nothing: use orbit, live or telemetry;")))
    text = open(path, encoding="utf-8", newline="").read()
    new = patch(kind, text)
    if patch(kind, new) != new:
        sys.exit("a second run would change the file again")
    open(sys.argv[3] if len(sys.argv) > 3 else path, "w", encoding="utf-8", newline="").write(new)
    print("%s: %d clips" % (path, len(CLIP.findall(new))))
