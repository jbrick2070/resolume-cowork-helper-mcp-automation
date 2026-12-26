#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
older_comps.py - new pictures for the comps that came before the packs, in their own files.

    python -m resolume_build.older_comps orbit "react-kit/beta/compositions/Res React Orbit Gen.avc"
    python -m resolume_build.older_comps live "react-kit/beta/compositions/Res React Live Gen.avc"
    python -m resolume_build.older_comps telemetry "react-kit/beta/telemetry/compositions/Res React Telemetry.avc"

With --out other.avc the result goes there, and the file itself stays as it is.

orbit      every clip was a generator in its default colours. Each deck gets its own five colours, a strong background per
           column (the LOOKS of graphics_pass) and one body, one orbit and one light above it. No two of the 45 scenes have
           the same body and orbit.
live       the signal sources stay. Layer 1 gets the background of its deck, and the green signals take the deck's colour and
           go through the deck's own lens. The sign-off line says the deck's name, as a big title below the picture. Lamps and
           snow that fill the picture follow the music in small, slow steps, so they never flash.
telemetry  the words get the black edge and the dark halo of the other text instruments (type_walls.py), and the music never
           dims them, or the VU bars, below 45 percent. Words that stood small between blocks are drawn bigger, with fewer
           blocks. The snow of column 8 no longer burns the frame out. react-kit/beta/telemetry/tools/build_telemetry.py
           knows nothing of this: after a new build there, run this again.

Orbit Gen and Live Gen also asked for a controller preset that was retired long ago; each now selects its own (PRESETS).

Layers, decks, columns, links and the composition's effects stay. Running it again gives the same file.
"""
import argparse
import html
import re
import sys
from collections import Counter

from . import avc as A
from . import calm_strobes, typeset
from . import graphics_pass as G
from .type_walls import BLACK, HALO, OWN, edge, lines_of, set_colour, set_number, set_size, strip, write

CLEAR = G.CLEAR
TITLES = {"orbit": "Res React Orbit Gen", "live": "Res React Live Gen", "telemetry": "Res React Telemetry"}
PRESETS = {"orbit": "APC 40 MK II - Orbit v1", "live": "APC 40 MK II - React v4.4"}     # in react-kit/beta/controllers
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
LENS = [[], [G.fx("Mirror Quad")], [G.fx("Fish Eye")], [G.polar(1, 4)], [G.fx("Twisted", Twirl=0.62, Radius=1.0)], [G.polar(2, 6)]]
SIGNALS = ("Green Oscillator", "Graticule Drift", "Phosphor Trails", "Beat Gate Strobe", "Flicker Leader")
SAME_COLOUR = {(2, 0), (4, 0)}        # First Breath and Sketchbook: the ground already has the colour of the snow over it
BLURRED = ("Halt Lines", "Sketch Lines")        # Avenue's default Lines are five wide, soft bars

# A title in Live Gen stands on a Screen layer, where black cannot be seen. So the other layers of its scene leave a black band
# for it: they fade out between y = 730 and y = 820. (The soft edge of a mask lies inside the shape and is half as many pixels
# wide as its Feather.) The title's capitals stand between 875 and 1012.
TITLE = "Sign Off Text"
BAND = G.fx("Shape Mask", Shape="Square", Scale=200.0, Rotation=0.0, Position_Y=1.4815, Feather=180.0)

# Sources of Live Gen's layer 4 that light the whole picture: lowest and highest opacity, and the milliseconds from one to the
# other. A third of a second takes less than a tenth away, so the picture never flashes, however fast the hits come.
WHOLE_PICTURE = {"StroboscopeGenerator": (0.35, 0.45, 800.0), "StaticGenerator": (0.12, 0.55, 1500.0)}

METER = re.compile(r"(BASS|MID|HIGH) (\d)")      # a VU bar and its label, and how many rows high it is
METER_Y = {"2": 95.0, "3": 55.0, "5": 118.0, "7": 80.0, "9": 80.0}     # its Position Y: no level line or row of dots on the paper touches the label
BLOCKS = "\u2500\u2588\u25b2"                      # what stands on either side of a word in columns 6 to 8: lines, bars, triangles
BAR = re.compile("[\u2500-\u259f]{2}")             # blocks that touch. An outline would cut the bar into its single blocks
LIT = 0.45                                       # as low as the music may dim a word or a VU bar; three of the five STAMP rows had this already


def figures(dark, main, second, accent, light, v):
    """Bodies, orbits and lights: (name, source, params, effects, fft, opacity)."""
    fx, low = G.fx, G.low
    left = -1 if v % 2 else 1
    body = [
        ("Planet", *G.gradient("Horizontal", accent, main), [G.mask("Circle", 44.0, swell=1.35), fx("Transform", Position_X=250.0 * left, Rotation_Z=35.0)], {}, .95),
        ("Moons", *G.gradient("Vertical", light, second), [G.mask("Circle", 15.0, swell=1.5), fx("Transform", Position_X=330.0), G.polar(1, 5 + v % 4)], {}, .9),
        ("Drops", "Metaballs", {"Grid": 3, "Blend": "Minimal", "Size": .55, "Distance": .6, "Radius": .4, "Fuzzyness": .06, "Speed": 1.2, "Color": accent, "BG Color": CLEAR}, [], low("Size", .45, .75), .85),
        # a dark disc with a bright rim and a glow round it. It hides the background, because its layer is fully open
        ("Eclipse", "Shaper", {"Scale": .585, "Noise Amount": 0.0, "Color": dark, "Outline": .08, "Outline Color": light},
         [fx("Drop Shadow", Distance=0.0, Angle=45.0, Color=accent, Spread=.005, Strength=32.0)], low("Scale", .585, .7), 1.0),
        ("Crystal", *G.gradient("Vertical", light, main), [G.mask("Hexagon", 48.0, 15.0 * v, 1.35)], {}, .9),
        ("Pair", *G.gradient("Horizontal", accent, second), [G.mask("Circle", 26.0, swell=1.5), fx("Transform", Position_X=300.0), G.polar(1, 2)], {}, .95),
        # PolarKaleido puts the top of the picture in the middle and the bottom outside, so the triangle has to end above the bottom edge
        ("Star", *G.gradient("Radial", light, accent), [fx("Shape Mask", low("Scale", 50.0, 65.0), Shape="Triangle", Scale=50.0, Rotation=0.0, Position_Y=.3, Feather=2.0),
                                                        G.polar(1, 5), fx("Transform", Scale=80.0, Rotation_Z=10.0 * v)], {}, .9),
        ("Comets", "Metaballs", {"Grid": 2, "Blend": "Minimal", "Size": .3, "Distance": .8, "Radius": .5, "Fuzzyness": .05, "Speed": 2.0, "Color": light, "BG Color": CLEAR}, [fx("Trails", Feedback=.8, Mode="Lighten")], low("Size", .25, .5), .9),
        ("Horizon", "Line Scape", {"Tilt": 52.0, "Height": 18.0, "Line Width": 1.4, "Jagginess": .2, "Speed": .7, "Color": accent, "Position Y": 4.0, "Attenuation": 150.0}, [], low("Height", 12.0, 23.0), .9),
    ]

    def rings(n, size, spacing, width, gap, step):
        return "Rings", {"Num Rings": n, "Size": size, "Spacing": spacing, "Line Width": width, "Style": "Alternate", "Gap": gap, "Rotation Step": step, "Color 1": accent, "Color 2": light}

    orbit = [
        ("Orbits", *rings(5.0, 1.4, .14, .045, 90.0, 40.0), [G.breathe(114.0)], {}, .8),          # the first ring is as wide as the Eclipse gets
        ("Ellipse", *rings(4.0, .5, .34, .05, 70.0, 55.0), [fx("Transform", low("Rotation Z", -25.0, -10.0), Scale=115.0, Scale_H=32.0, Rotation_Z=-20.0 * left)], {}, .9),
        ("Arms", *G.spiral(CLEAR, accent, 2, 1.1, 5.0, .4), [G.mask("Circle", 92.0)], {}, .55),
        ("Wave", *G.sine(CLEAR, accent, 1, .03, .35, 1.8), [], low("Amplitude", .2, .6), .8),
        ("Atom", *rings(2.0, .75, .20, .05, 30.0, 90.0), [fx("Transform", Scale=100.0, Scale_H=30.0), G.polar(1, 3)], {}, .8),
        ("Field", *G.sine(CLEAR, accent, 5, .06, .5, 1.2), [G.polar(1, 2)], low("Amplitude", .3, .7), .75),
    ]
    lights = [
        ("Trace", *G.sine(CLEAR, accent, 1, .015, .15, 3.0), [fx("Transform", Position_Y=400.0)], {"Amplitude": {"band": "mid", "gain": 8, "release": 260, "floor": .05, "ceiling": .5}}, .7),
        ("Sparks", *G.gradient("Horizontal", light, accent), [G.mask("Circle", 80.0), fx("Grid Cloner", {"Input Scale": {"band": "high", "gain": 9, "release": 300, "floor": 1.2, "ceiling": 5.0}}, Columns=8, Rows=4, Input_Scale=1.5, Width=1.0, Height=1.0)], {}, .8),
        ("Echo", *rings(3.0, .9, .25, .02, 0.0, 0.0), [fx("Transform", low("Scale", 60.0, 150.0, 9.0, 500), Scale=80.0)], {}, .6),
    ]
    return body, orbit, lights


def ffts(d):
    return {k: (b["band"], b["gain"], b["release"], b["floor"], b["ceiling"]) for k, b in (d or {}).items()}


class Splicer:
    """Writes clips and effects. Their ids start with 881, which is how strip() finds them again on the next run."""

    def __init__(self, blends):
        self.comp = A.Composition("x", id_base=8810000000000)
        for i, b in enumerate(blends):
            self.comp.add_layer("L%d" % i, b)
        self.deck = self.comp.add_deck("x", ["c"] * 9)

    def effect(self, e):
        return self.comp.make_effect(e["effect"], e["params"], None, None, ffts(e.get("fft")) or None, False)

    def clip(self, layer, column, name, source, params, effects, fft, opacity):
        self.deck.clips.clear()
        return self.deck.add_clip(layer, column, name, source, params, ffts(fft), 1, opacity, [self.effect(e) for e in effects]).xml(self.comp.ids).strip("\n")

    def add(self, clip, effects, first=False):
        """Put effects at the end of the clip's chain, or first, right behind its own Transform."""
        if first:
            own = OWN.search(clip)
            at, depth = own.end(), len(own.group(2))
        else:
            end = re.search(r'\n(\t+)</RenderPass>\n\t+<ChoosableMixer name="Blend">', clip) or re.search(r'(?=</RenderPass>\n(\t+)<ChoosableMixer name="Blend">)', clip)
            at, depth = end.start(), len(end.group(1)) + 1
        return clip[:at] + "".join("\n" + self.effect(e).xml(depth, self.comp.ids) for e in effects) + clip[at:]

    def cover(self, clip):
        """The clip hides what lies under it, also where it is black, whatever the blend of its layer."""
        return re.sub(r'\n(\t+)<ChoosableMixer name="Blend">.*?</ChoosableMixer>', lambda m: "\n" + A.mixer(len(m.group(1)), self.comp.ids, "Blend", "Alpha"),
                      clip, count=1, flags=re.S)


def bed(colours, look, column):
    dark, main, second, accent, light = colours.split()
    deck = {"palette": [{"hex": c} for c in (dark, main, second)]}
    c = G.background(look, deck, column + 1, {}, light)
    # The shapes of "dots" and "hexes" swell by a range that runs down. No file that Avenue saved has such a range, and audit.py
    # refuses it. Here these shapes keep their size, and the whole wall swells instead.
    down = [e for e in c["effects"] if any(b["floor"] > b["ceiling"] for b in e.get("fft", {}).values())]
    for e in down:
        del e["fft"]
    return c["name"], c["source"], c["params"], c["effects"] + [G.breathe()] * bool(down), c["fft"], c["opacity"]


def name_of(clip):
    return html.unescape(re.search(r'<Param name="Name"[^>]* value="([^"]*)"', clip).group(1))


def deck_of(text, m):
    return text.count("<Deck ", 0, m.start()) - 1


def numbers(clip, values):
    """Set numbers of the clip's source, {name: (value, Avenue's default)}. A number at its default is not in the file, so it may have to be added."""
    at = clip.index("<PrimarySource>")
    head, source = clip[:at], clip[at:]
    for name, (value, default) in values.items():
        source, found = re.subn(r'(<ParamRange name="%s" [^>]*? value=")[^"]*' % name, r"\g<1>%s" % value, source, count=1)
        if not found:
            source = re.sub(r"\n(\t+)</Params>(?=\n\t+</RenderPass>\n\t+</VideoSource>)", lambda m: "\n" + A.prange(len(m.group(1)) + 1, name, default, value) + m.group(0), source, count=1)
    return head + source


def swing(clip, floor, ceiling, release=None):
    """The music moves the clip's opacity between floor and ceiling. `release`: milliseconds to fall all the way."""
    i = clip.index('<ParamRange name="Opacity"')
    j = clip.index('<ParamRange name="Width"', i)
    fader = re.sub(r' value="[^"]*', ' value="%s' % floor, clip[i:j], count=1)
    fader = re.sub(r'(.*<ValueRange name="startStop" min=")[^"]*(" max=")[^"]*', r"\g<1>%s\g<2>%s" % (floor, ceiling), fader, count=1, flags=re.S)
    if release:
        if 'name="Fallback"' not in fader:              # saved with Avenue's own settings, which are not in the file
            fader = re.sub(r"(<PhaseSourceFFT [^>]*?)/>", r'\1><Params name="Params"><ParamRange name="Fallback" T="DOUBLE" default="1000" value="1000">'
                           r'<PhaseSourceStatic name="PhaseSourceStatic"/></ParamRange></Params></PhaseSourceFFT>', fader, count=1)
        fader = re.sub(r'(<ParamRange name="Fallback"[^>]*? value=")[^"]*', r"\g<1>%s" % release, fader, count=1)
    return clip[:i] + fader + clip[j:]


def still(clip, opacity):
    """The clip's opacity stays at one value."""
    width = '<ParamRange name="Width"'
    clip = re.sub(r'<ParamRange name="Opacity".*?(?=%s)' % width, "", clip, count=1, flags=re.S)
    return clip.replace(width, A.prange(5, "Opacity", 1, opacity).strip() + "\n\t\t\t\t\t" + width, 1)


def orbit(text):
    s = Splicer(["Alpha", "Screen", "Screen", "Add"])

    def one(m, deck):
        layer, col = int(m.group(1)), int(m.group(2))
        colours, looks = ORBIT[deck]
        if layer == 0:
            part = bed(colours, looks.split()[col], col)
        else:
            row = figures(*(c + "ff" for c in colours.split()), col)[layer - 1]
            part = row[(col * (1, 2, 1)[layer - 1] + deck) % len(row)]            # repeated() checks that no pair comes twice
            part = part[:5] + (part[5] * (1.0, .8, .7)[layer - 1],)
        return s.clip(layer, col, *part)
    return one


def repeated(text):
    """Scenes of Orbit Gen that have the same body and orbit (layers 2 and 3) as another scene."""
    pairs = {}
    for m in CLIP.finditer(text):
        if m.group(1) in "12":
            pairs.setdefault((deck_of(text, m) + 1, int(m.group(2)) + 1), []).append(name_of(m.group(0)))
    count = Counter(map(tuple, pairs.values()))
    return ["%d:%d" % scene for scene, pair in pairs.items() if count[tuple(pair)] > 1]


def caption(clip, line):
    """The deck's line as a title on the black band, as large as it fits. Its red glow goes: on Screen it only blurred the letters."""
    p = {"Text": line, "Size": 1.5, "Spacing X": 1.0}
    typeset.fit(p)
    clip = set_colour(write(clip, [line]), "Outline Color", lambda c: BLACK)
    return numbers(clip, {"Size": (p["Size"], 1), "Position Y": (410.0, 0), "Scale": (1.0, 1), "Spacing X": (1.0, 0), "Glow Out": (0.0, 0)})


def live(text):
    s = Splicer(["Alpha", "Screen", "Screen", "Add"])
    titled = {(deck_of(text, m), int(m.group(2))) for m in CLIP.finditer(text) if name_of(m.group(0)) == TITLE}

    def one(m, deck):
        clip, layer, col = strip(m.group(0)), int(m.group(1)), int(m.group(2))
        colours, looks, line = LIVE[deck]
        dark, main, second, accent, light = colours.split()
        looks = looks.split()
        band = [BAND] if (deck, col) in titled else []
        if layer == 0:
            name, source, params, effects, fft, opacity = bed(colours, looks[col % len(looks)], col)
            return s.clip(0, col, name, source, params, effects + band, fft, opacity)
        name = name_of(clip)
        if name == TITLE:
            return caption(clip, line)
        clip = re.sub(r'(<ParamRange name="Feedback"[^>]* value=")0\.9[45]\d*(")', r"\g<1>0.82\2", clip)       # the trails never cleared
        if name in BLURRED:
            clip = numbers(clip, {"Width": (0.04, 0.3), "Fuzzyness": (0.1, 0.5)})
        for source, steps in WHOLE_PICTURE.items():
            if layer == 3 and 'name="%s"' % source in clip:
                clip = swing(clip, *steps)
        snow = name in ("Flicker Leader", "Test Card")
        if snow and (deck, col) in SAME_COLOUR:
            clip, snow = still(clip, 0.3), False
        effects = []
        if name in SIGNALS + ("Test Card",) or layer == 3:
            white = main if snow else (accent, light, accent)[(layer + col) % 3]
            effects.append(G.tint("#000000ff", white + "ff"))
        if layer == 1 and name in SIGNALS:
            effects += LENS[deck]
        if "GeometryPatternMaker" not in clip:
            effects += band
        return s.add(clip, effects) if effects else clip
    return one


def bigger(name, lines, column, font):
    """What a Telemetry cell says between its blocks, and its Size. With fewer blocks the words have room to be read from the back."""
    meter = METER.fullmatch(name)
    if meter:
        # One row of blocks now stands for two, and an odd number starts with half a row. The type is five thirds as big, so a bar
        # is five sixths as high and as wide as it was, and the three tallest cover a quarter of the picture instead of a third.
        rows = int(meter.group(2))
        return ["\u2584" * 4] * (rows % 2) + ["\u2588" * 4] * (rows // 2) + [meter.group(1)], 0.9
    if name == "TEST CARD":                                    # one line, without the frame above and below
        return [x for x in lines if "TEST" in x], 1.0
    block = lines[0][0]
    if column < 5 or block not in BLOCKS:
        return lines, None
    word = "  %s  " % lines[0].strip(block + " ")
    for n in range(12, 0, -1):
        line = block * n + word + block * n
        if typeset.width(line, {"Font": font, "Size": 1.05}) <= typeset.ROOM:
            return [line], 1.05


def paper(clip, name):
    """The print on the paper is a pattern and stays dim. But a line of words must not lie half under something."""
    if name == "TONE":                                         # it ran into the words below it
        return set_number(clip, "Position Y", -50.0)
    if name in ("LOUD ZONE", "THE RED"):                       # the middle bar stands on these words: the hatching goes on without them
        return write(clip, [x[0] * len(x) for x in lines_of(clip)])
    return clip


def telemetry(text):
    s = Splicer(["Alpha", "Screen", "Screen", "Add", "Screen"])

    def one(m, deck):
        clip, layer, col = strip(m.group(0)), int(m.group(1)), int(m.group(2))
        name = name_of(clip)
        if name == "SNOW":
            # dashboard dial 4 holds this opacity, so the dial has to say the same
            clip = re.sub(r'(<ParamRange name="Link 4"[^>]* default=")[^"]*(" value=")[^"]*(")', r"\g<1>0.16\g<2>0.16\3", clip)
            return re.sub(r'(<ParamRange name="Opacity"[^>]* value=")[^"]*("(?:[^<]|<DurationSource/>)*<PhaseSourceDashboardLink [^>]*phase=")[^"]*(")', r"\g<1>0.16\g<2>0.16\3", clip)
        if layer == 0 or "<ParamText" not in clip:
            return paper(clip, name)
        lines = lines_of(clip)
        if layer == 1 and not re.search("[A-Z]{3}", " ".join(lines)):
            return clip                                        # a curve drawn in type
        font = re.search(r'<ParamChoice name="Font" [^>]*? value="([^"]*)"', clip)
        lines, size = bigger(name, lines, col, font.group(1) if font else "Arial")
        clip = write(clip, lines)
        if size:
            clip = set_size(clip, size)
        if name == "TEST CARD":
            clip = set_number(clip, "Position Y", -430.0)      # the row of the other captions
        if not BAR.search(lines[0]):
            clip = edge(clip)
        sweep = re.search(r'min="([^"]*)" max="([^"]*)"/>\s*</ParamRange>\s*<ParamRange name="Width"', clip)
        meter = METER.fullmatch(name)
        if meter:                                              # large and bright, so the bars also fall as slowly as a lamp
            clip = set_number(swing(clip, LIT, 1.0, calm_strobes.FADE), "Position Y", METER_Y[meter.group(2)])
        elif sweep and float(sweep.group(1)) < LIT:
            clip = swing(clip, LIT, float(sweep.group(2)))
        return s.cover(s.add(clip, [{"effect": HALO[0], "params": HALO[1]}], first=True))
    return one


def patch(kind, text):
    crlf = "\r\n" in text
    text = text.replace("\r\n", "\n")
    if kind in PRESETS:
        text, found = re.subn(r'(<Param name="MidiShortcutPreset"[^>]*? value=")[^"]*(")', r"\g<1>%s\2" % PRESETS[kind], text, count=1)
        assert found, "no MIDI preset is named in this composition"
    if kind == "live":                          # above 0.5 a Screen or Add layer fades out what lies under it
        end = text.index("<Deck ")
        text = re.sub(r'(<ParamRange name="Opacity" T="DOUBLE" default="0.5" value=")1(")', r"\g<1>0.5\2", text[:end]) + text[end:]
        # layer 4 listened to the clips' own sound, and they have none
        text = text.replace('linkId="/audioengine/compositionfft"', 'linkId="/audioengine/externalfft"')
    one = {"orbit": orbit, "live": live, "telemetry": telemetry}[kind](text)
    text = CLIP.sub(lambda m: one(m, deck_of(text, m)), text)
    if kind == "orbit" and repeated(text):
        sys.exit("the same body and orbit twice: " + ", ".join(repeated(text)))
    return calm_strobes.patch(text.replace("\n", "\r\n") if crlf else text)


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("kind", choices=sorted(TITLES))
    a.add_argument("avc")
    a.add_argument("--out", help="write the result here and leave the file as it is")
    a = a.parse_args()
    text = open(a.avc, encoding="utf-8", newline="").read()
    title = html.unescape(re.search(r'<CompositionInfo name="([^"]*)"', text).group(1))
    if title != TITLES[a.kind]:
        sys.exit("%s is for %s, and this file is %s" % (a.kind, TITLES[a.kind], title))
    new = patch(a.kind, text)
    if patch(a.kind, new) != new:
        sys.exit("a second run would change the file again")
    with open(a.out or a.avc, "w", encoding="utf-8", newline="") as f:
        f.write(new)
    print("%s: %d clips" % (a.out or a.avc, len(CLIP.findall(new))))


if __name__ == "__main__":
    main()
