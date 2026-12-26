#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
type_walls.py - moving walls of words, and sentences that can be read, in the four text instruments.

    python -m resolume_build.type_walls "lexicon/v2/Res React Lexicon II.avc" [--out other.avc]

Lexicon, Lexicon II, Nisei and Test Card are built alike: layer 1 holds one line of text behind the others. This adds Avenue's
own effects at the end of those clips, so the same words become a wall, a tunnel, a ring round the sentence. The bass moves the
pattern, never the tempo. A line of the wall is made to fit the picture, or it would break and be printed over the next copy.

The sentence, on layers 2 to 5, has to be read from the back of a room. Its layers are blended with Alpha, and its letters get a
black edge and a dark halo under their glow. A phrase stands on one line, or on two even ones if it is long, never wider than
typeset.ROOM, inside the ring if the scene has one, and clear of the lines above and below. The Wave Warp starts almost flat, until
knob 6 bends the words. On the Test Card layers 2 to 4 are signs, not words: they keep their blend and get no edge.

The light round the letters is the Bloom: knob 3, in Lexicon II knob 5. The Text Block paints its own Glow Out in the colour of the
outline, and that is black on a sentence. So there knob 2 (GLOW) makes the dark halo wider, not the light.

Every text is written with no-break spaces, because Avenue swallows part of an ordinary one. Every pad, knob and link stays, and
running it again gives the same file. A file that Avenue has saved can be run through it too.
"""
import argparse
import html
import math
import re
import sys
from collections import Counter

from PIL import ImageFont

from . import avc as A
from . import calm_strobes, typeset

FIRST_ID = 8800000000000             # ids of what this script adds; that is how it finds its own work again
NO_BREAK = "\u00a0"
BLACK = 0xff000000                   # colours are stored as alpha, blue, green, red


def low(param, floor, ceiling, gain=8.0, release=500):
    return {param: ("low", gain, release, floor, ceiling)}


ROWS, COPY, SWELL = 9, 42.0, 1.3     # the grid: rows from the top edge to the bottom edge, size of a copy in percent, growth on the bass
GRID = ("Grid Cloner", {"Columns": 2, "Rows": ROWS, "Input Scale": COPY, "Width": 1.0, "Height": 1.0},
        low("Input Scale", COPY, COPY * SWELL))
DIM = ("Exposure", {"Exposure": 0.32}, {})        # these two fill the frame with one word: keep it behind the sentence

# One look per column, the same place on every deck, so the pads can be learnt.
WALLS = [
    ("wall", [GRID]),
    ("tunnel", [("Infinite Zoom", {"Zoom": 0.01, "Rotation Speed": 0.0, "Range": 3.0, "Num Slices": 6, "Alpha": 0.9}, {}), DIM]),
    ("star", [("PolarKaleido", {"Rings": 1, "Parts": 8}, {}), ("Transform", {"Scale": 110.0}, low("Scale", 110.0, 116.0))]),
    ("ball", [GRID, ("Fish Eye", {}, {})]),
    ("whirl", [GRID, ("Twisted", {"Twirl": 0.7, "Radius": 1.0}, low("Twirl", 0.6, 0.85))]),
    ("spin", [("Infinite Zoom", {"Zoom": 0.008, "Rotation Speed": 0.25, "Range": 3.0, "Num Slices": 3, "Alpha": 0.6}, {}), DIM]),
    ("flag", [GRID, ("Wave Warp", {"Mode": 0.0, "Height": 0.3, "Width": 0.5, "Speed": 0.55}, {})]),
    ("corridor", [GRID, ("Tunnel", {"Speed": 0.55, "Twist": 0.5, "Kaleidoscope": 0.0}, {}),
                  ("Transform", {"Scale": 150.0}, low("Scale", 150.0, 170.0))]),
]
# The star is one ring of words round the sentence, at rest about 894 to 973 px from the middle, further out on the bass.
# PolarKaleido draws the letters about three times as high as they are wide and the bottom of the picture outermost, so the clip's
# own Transform first makes the line half as high and moves it down. Knob 6 pushes the letters along the ring, so a sentence has to
# stay clear of all of it, not only of the places where letters stand at rest.
RING = {"Position Y": 416.0, "Scale H": 50.0}
RING_TALLEST = 1.7                   # a larger Size would make the ring start further in
RING_ROOM = 885.0                    # no corner of a sentence line is further from the middle than this

# Nisei's second deck is Executive Order 9066. Its words do not spin: they are posted notices, one after another.
QUIET = {"Res React Nisei": {2: "wall tunnel wall tunnel wall tunnel wall tunnel"}}

# "words": the layers that hold a sentence. The rest is for layer 1: "alpha" where nothing else dims the wall, "colour", how far the
# Wave Warp may bend it at rest ("bend"), and the Exposure of the two looks that are dimmed. Nisei's walls are dates and places, so
# they are lighter and almost straight.
COMPS = {
    "Res React Lexicon": {"words": (2, 3, 4, 5)},
    "Res React Lexicon II": {"words": (2, 3, 4, 5), "alpha": 0x80},
    "Res React Nisei": {"words": (2, 3, 4, 5), "colour": "#4a4ab8", "bend": 0.012, "Exposure": 0.45},
    "Res React Test Card": {"words": (5,), "bend": 0.1},
}
# Single clips, by deck:column:layer as on the pads. The full stop of Lexicon is large and still stands on the line of its row.
FIXES = {
    "Res React Lexicon": {"1:1:1": {"alpha": 0x60}, "1:1:5": {"Size": 6.0, "Position Y": 141.0}},
    "Res React Test Card": {"1:8:4": {"Text": "( · )"}, "2:1:1": {"bend": 0.0}},
}

CLIP = re.compile(r'<Clip name="[^"]*" uniqueId="\d+" layerIndex="(\d+)" columnIndex="(\d+)">.*?</Clip>', re.S)
LAYER = re.compile(r'<Layer name="[^"]*" uniqueId="\d+" layerIndex="(\d+)">.*?</Layer>', re.S)
TEXT = re.compile(r'(<Param(?:Text)? name="(?:Text|Lines)" [^>]*?value=")([^"]*)(")')

WALL_ROOM = 1780.0                   # one line of the wall, in pixels
READABLE = 0.605                     # Size at which capitals are 55 px high
TALLEST, TALLEST_PAIR = 1.7, 0.85    # Size of a sentence on one line, and on two
CALM, SIGN = 0.004, 0.012            # Wave Warp Height at rest: more than this and a D reads as an O
LINE, BASE = 1.149, 0.921            # Arial Bold, in ems: from line to line, and from the top of a line to the feet of its letters
CAPITAL = 0.37                       # and from the middle of a line to the top of its capitals

TEXT_BLOCK, WAVE_WARP = "<ParamText", '<RenderPass name="WaveWarp"'                               # where their numbers begin
# A number that hangs on no knob and stands at Avenue's default is left out when Avenue saves a file.
DEFAULT = {"Size": 1.0, "Position Y": 0.0, "Height": 0.2}


def part(clip, start):
    """The clip cut in three: before, within and after the source or effect that begins with `start`."""
    i = clip.index(start)
    j = clip.index("</RenderPass>", i)
    return clip[:i], clip[i:j], clip[j:]


def number(clip, param, start=TEXT_BLOCK):
    """The value of a parameter."""
    found = re.search(r'<ParamRange name="%s" [^>]*?value="([^"]*)"' % param, part(clip, start)[1])
    return float(found.group(1)) if found else DEFAULT[param]


def set_number(clip, param, value, start=TEXT_BLOCK):
    """Set a parameter that no knob holds. One that is not in the file is added, unless it is to keep its default."""
    before, own, after = part(clip, start)
    if value != DEFAULT[param] and '<ParamRange name="%s"' % param not in own:
        own = re.sub(r"\n(\t+)</Params>\s*$", lambda m: "\n" + A.prange(len(m.group(1)) + 1, param, DEFAULT[param], value) + m.group(0),
                     own, count=1)
    own = re.sub(r'(<ParamRange name="%s" [^>]*?value=")[^"]*' % param, lambda m: m.group(1) + repr(value), own, count=1)
    return before + own + after


def set_knob(clip, param, value, phase, start=TEXT_BLOCK):
    """Set a parameter that hangs on a dashboard knob: its value, its link and the knob. If it hangs on none, only its value."""
    before, own, after = part(clip, start)
    link = re.search(r'(<ParamRange name="%s" [^>]*value=")([^"]*)("[^>]*>\s*<DurationSource/>\s*<PhaseSourceDashboardLink '
                     r'name="PhaseSourceDashboardLink" phase=")([^"]*)(" linkId="/link(\d)")' % param, own)
    if not link:
        return set_number(clip, param, value, start)
    own = own[:link.start()] + link.group(1) + repr(value) + link.group(3) + repr(phase) + link.group(5) + own[link.end():]
    return re.sub(r'(<ParamRange name="Link %s" [^>]*default=")[^"]*(" value=")[^"]*(")' % link.group(6),
                  lambda m: m.group(1) + repr(phase) + m.group(2) + repr(phase) + m.group(3), before + own + after, count=1)


def set_size(clip, size):
    size = max(0.5, size)                                                                         # Size runs from 0.5 to 10
    return set_knob(clip, "Size", size, round((size - 0.5) / 9.5, 6))


def calm(clip, most):
    """Let the clip's own Wave Warp start no higher than `most`. A new one that was added by hand and never set is left alone."""
    if WAVE_WARP not in clip:
        return clip
    height = min(most, number(clip, "Height", WAVE_WARP))
    return set_knob(clip, "Height", height, height, WAVE_WARP)


def set_colour(clip, name, change):
    """Pass a colour of the Text Block through `change`."""
    def new(m):
        value = str(change(int(m.group(2))))
        return m.group(1) + value + m.group(3) + value + m.group(4)
    i = clip.index("<ParamText")
    return clip[:i] + re.sub(r'(<ParamColor name="%s" [^>]*?value=")(\d+)("[^>]*? color=")\d+(")' % name, new, clip[i:], count=1)


def lines_of(clip):
    """What is written. A space at the end of a line would push it off the middle."""
    return [x.rstrip() for x in html.unescape(TEXT.search(clip).group(2)).replace(NO_BREAK, " ").split("\n")]


def write(clip, lines):
    text = A.esc("\n".join(lines).replace(" ", NO_BREAK)).replace("\n", "&#10;")
    return TEXT.sub(lambda m: m.group(1) + text + m.group(3), clip)


def largest(lines, room):
    """The Size at which the widest line fills `room`, never a hair more."""
    return math.floor(1e4 * room / max(typeset.width(x, {"Size": 1.0}) for x in lines)) / 1e4


def wall(clip, look, comp, fix):
    """One line of the pattern: no wider than the picture, and not reaching into the next copy when the bass makes them grow."""
    lines, size = lines_of(clip), number(clip, "Size")
    size = min(size, largest(lines, WALL_ROOM), RING_TALLEST if look == "star" else size)
    if len(lines) > 1 and GRID in dict(WALLS)[look]:
        row = typeset.FRAME_H / (ROWS - 1) / (COPY / 100.0 * SWELL)
        size = min(size, round(row / (typeset.EM * (LINE * (len(lines) - 1) + BASE)), 4))
    clip = calm(set_size(write(clip, lines), size), fix.get("bend", comp.get("bend", 1.0)))
    alpha = fix.get("alpha", comp.get("alpha") if DIM not in dict(WALLS)[look] else None)
    if "colour" in comp:
        r, g, b = (int(comp["colour"][i:i + 2], 16) for i in (1, 3, 5))
        clip = set_colour(clip, "Color", lambda c: c & BLACK | b << 16 | g << 8 | r)
    return clip if alpha is None else set_colour(clip, "Color", lambda c: alpha << 24 | c & ~BLACK)


def fits(lines, y, look):
    """The largest Size for a line of the sentence at Position Y `y`: inside the picture, and in a star inside the ring."""
    size = largest(lines, typeset.ROOM)
    if look != "star":
        return size
    # At Size s the far corner stands s * half to the side and |y| + s * tall up or down; solved for the s that puts it on RING_ROOM.
    half = max(typeset.width(x, {"Size": 1.0}) for x in lines) / 2.0
    tall = typeset.EM * (LINE * (len(lines) - 1) / 2.0 + CAPITAL)
    a, b, c = half ** 2 + tall ** 2, abs(y) * tall, y ** 2 - RING_ROOM ** 2
    return min(size, math.floor(1e4 * (math.sqrt(b ** 2 - a * c) - b) / a) / 1e4)


def phrase(lines, y, look):
    """A sentence on one line if its capitals can be 55 px high, else on two even ones."""
    whole = " ".join(lines)
    return [whole] if fits([whole], y, look) >= READABLE else typeset.lay([whole], {"Size": READABLE}).split("\n")


def words(clip, sentence, row, look, fix):
    """One line of the sentence, or one row of signs."""
    old, size, y = lines_of(clip), number(clip, "Size"), fix.get("Position Y", row)
    new = [fix["Text"]] if "Text" in fix else phrase(old, y, look) if sentence else old
    most = min(fits(new, y, look), TALLEST if len(new) == 1 else TALLEST_PAIR)
    clip = set_size(write(clip, new), fix.get("Size", most if sentence and new != old else min(size, most)))
    return calm(set_number(clip, "Position Y", y), CALM if sentence else SIGN)


def edge(clip):
    """A thin black edge round the letters of a Text Block."""
    def new(m):
        t = "\n" + m.group(2)
        return (m.group(1) + t + '<ParamRange name="Outline Width" T="DOUBLE" default="0" value="0.15">' + t + '\t<PhaseSourceStatic '
                'name="PhaseSourceStatic"/>' + t + "</ParamRange>")
    return re.sub(r'(\n(\t+)<ParamColor name="Outline Color" [^>]*/>)(\s*<ParamRange name="Outline Width".*?</ParamRange>)?', new,
                  set_colour(clip, "Outline Color", lambda c: BLACK), count=1, flags=re.S)


# The halo comes first in the chain, before the Bloom, so that the letters cast it and not the Bloom's faint light.
HALO = ("Drop Shadow", {"Distance": 3.0, "Angle": 45.0, "Color": "#000000ff", "Spread": 0.004, "Strength": 32.0}, {})
OWN = re.compile(r'(\n(\t+)<RenderPass storage="0" name="Transform" type="TransformEffect"[^>]*>)'       # the clip's own Transform
                 r'(\s*<Params name="Params">.*?</Params>)?(.*?\n\2</RenderPass>)', re.S)


def place(clip, values):
    """Give the clip's own Transform these values."""
    def new(m):
        t = "\n" + m.group(2) + "\t"
        return (m.group(1) + t + '<Params name="Params">' + "".join(
            t + '\t<ParamRange name="%s" T="DOUBLE" default="%d" value="%s">' % (k, 100 if k.startswith("Scale") else 0, v)
            + t + '\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>' + t + "\t</ParamRange>" for k, v in values.items())
            + t + "</Params>" + m.group(4))
    return OWN.sub(new, clip, count=1)


def alpha_blend(layer):
    """The layer covers what lies under it, also with black."""
    choice = 'T="UINT64" default="%s" value="%s" storeChoices="0"' % (A.BLEND_CHOICE_DEFAULT, A.BLEND_CHOICE["Alpha"])
    return re.sub(r'(<ChoosableMixer name="Blend">)(\s*)(?:<Params name="Params">.*?</Params>\s*)?(<VideoMixerStateID [^>]*>)(\s*)'
                  r'<RenderPass name="\w+" type="\w+" uniqueTypeId="\w+"',
                  r'\1\2<Params name="Params">\2\t<ParamChoice name="Blend Mode" ' + choice + r'/>\2</Params>\2\3\4'
                  + '<RenderPass name="%s" type="%s" uniqueTypeId="%s"' % A.BLEND_TYPES["Alpha"], layer, count=1, flags=re.S)


def strip(clip):
    """Take out what an earlier run added."""
    return re.sub(r'\n(\t+)<RenderPass storage="0" name="[^"]*" type="[^"]*" uniqueTypeId="[^"]*" uniqueId="88\d{11}".*?\n\1</RenderPass>',
                  "", clip, flags=re.S)


def clips(text):
    """(match, deck, column, layer) of every clip with a text, counted from 1 as on the pads."""
    for m in CLIP.finditer(text):
        if "<ParamText" in m.group(0):
            yield m, text.count("<Deck ", 0, m.start()), int(m.group(2)) + 1, int(m.group(1)) + 1


def touching(text):
    """The scenes in which two lines would touch."""
    font, seen = ImageFont.truetype("arialbd.ttf", 1000), {}
    for m, deck, column, layer in clips(text):
        if layer > 1:
            lines, em = lines_of(m.group(0)), number(m.group(0), "Size") * typeset.EM
            ink = [font.getbbox(x, anchor="ls") for x in lines]                    # above and below the feet of its letters
            feet = typeset.FRAME_H / 2 + number(m.group(0), "Position Y") + em * (BASE - LINE * len(lines) / 2.0)
            seen.setdefault((deck, column), []).append(
                (feet + em * ink[0][1] / 1000.0, feet + em * (LINE * (len(lines) - 1) + ink[-1][3] / 1000.0)))
    return ["%d:%d" % scene for scene, spans in seen.items() if any(a[1] > b[0] for a, b in zip(sorted(spans), sorted(spans)[1:]))]


def patch(text):
    title = html.unescape(re.search(r'<CompositionInfo name="([^"]*)"', text).group(1))
    if title not in COMPS:
        sys.exit("%s is not one of these: %s" % (title, ", ".join(COMPS)))
    comp, fixes, quiet = COMPS[title], FIXES.get(title, {}), QUIET.get(title, {})
    crlf = "\r\n" in text
    text = text.replace("\r\n", "\n")
    made = A.Composition("x", id_base=FIRST_ID)
    rows, out, at, count = {}, [], 0, 0
    for m, _, _, layer in clips(text):
        rows.setdefault(layer, Counter())[number(m.group(0), "Position Y")] += 1                  # a row stands where most of its clips do

    def effects(what, depth):
        return "".join("\n" + made.make_effect(n, dict(v), None, None, dict(f) or None, False).xml(depth, made.ids)
                       for n, v, f in what)

    for m, deck, column, layer in clips(text):
        clip, fix = strip(m.group(0)), fixes.get("%d:%d:%d" % (deck, column, layer), {})
        look = quiet[deck].split()[column - 1] if deck in quiet else WALLS[(column - 1) % len(WALLS)][0]
        if layer == 1:
            clip = wall(clip, look, comp, fix)
            if look == "star":
                clip = place(clip, RING)
            end = re.search(r'\n(\t+)</RenderPass>\n\t+<ChoosableMixer name="Blend">', clip)
            xml = effects([(n, {k: comp.get(k, x) for k, x in v.items()}, f) for n, v, f in dict(WALLS)[look]], len(end.group(1)) + 1)
            clip = clip[:end.start()] + xml + clip[end.start():]
            count += 1
        else:
            clip = words(clip, layer in comp["words"], rows[layer].most_common(1)[0][0], look, fix)
            if layer in comp["words"]:
                end = OWN.search(clip)
                clip = edge(clip[:end.end()] + effects([HALO], len(end.group(2))) + clip[end.end():])
        out += [text[at:m.start()], clip]
        at = m.end()
    text = LAYER.sub(lambda m: alpha_blend(m.group(0)) if int(m.group(1)) + 1 in comp["words"] else m.group(0), "".join(out) + text[at:])
    return calm_strobes.patch(text.replace("\n", "\r\n") if crlf else text), count


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("avc")
    ap.add_argument("--out")
    a = ap.parse_args()
    text = open(a.avc, encoding="utf-8", newline="").read()
    new, n = patch(text)
    if patch(new)[0] != new:
        sys.exit("a second run would change the file again")
    if touching(new):
        sys.exit("lines would touch in " + ", ".join(touching(new)))
    with open(a.out or a.avc, "w", encoding="utf-8", newline="") as f:
        f.write(new)
    print("%s: %d backdrop clips" % (a.out or a.avc, n))


if __name__ == "__main__":
    main()
