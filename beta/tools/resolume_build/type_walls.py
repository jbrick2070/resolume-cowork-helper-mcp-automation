#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
type_walls.py - turn the backdrop words of the text instruments into moving type.

    python -m resolume_build.type_walls "lexicon/v2/Res React Lexicon II.avc" [--out other.avc]

Lexicon, Lexicon II, Nisei and Test Card are built alike: layer 1 holds one line of text behind the others. This adds Avenue's
own effects at the end of those clips, so the same words become a wall, a tunnel, a star. The bass moves the pattern, never
the tempo. On layers 2 to 5, the sentence, a phrase that would wrap into the line below is made to fit, and the Wave Warp
starts almost flat, so the words can be read until knob 6 bends them. Every pad, knob, link and word stays. Running it again
gives the same file.
"""
import argparse
import html
import re
import sys

from PIL import ImageFont

from . import avc as A

FIRST_ID = 8800000000000             # ids of what this script adds; that is how it finds its own work again


def low(param, floor, ceiling, gain=8.0, release=240):
    return {param: ("low", gain, release, floor, ceiling)}


def grid(columns, rows, scale, width, height, swell=1.3):
    return ("Grid Cloner", {"Columns": columns, "Rows": rows, "Input Scale": scale, "Width": width, "Height": height},
            low("Input Scale", scale, scale * swell))


DIM = ("Exposure", {"Exposure": 0.32}, {})        # these two fill the frame with one word: keep it behind the sentence

# One look per column, the same place on every deck, so the pads can be learnt.
WALLS = [
    ("wall", [grid(2, 9, 42.0, 1.0, 1.0)]),
    ("tunnel", [("Infinite Zoom", {"Zoom": 0.01, "Rotation Speed": 0.0, "Range": 3.0, "Num Slices": 6, "Alpha": 0.9}, {}), DIM]),
    ("star", [("PolarKaleido", {"Rings": 2, "Parts": 8}, {}), ("Transform", {"Scale": 100.0}, low("Scale", 100.0, 125.0))]),
    ("ball", [grid(2, 9, 42.0, 1.0, 1.0), ("Fish Eye", {}, {})]),
    ("whirl", [grid(2, 9, 42.0, 1.0, 1.0), ("Twisted", {"Twirl": 0.7, "Radius": 1.0}, low("Twirl", 0.6, 0.85))]),
    ("spin", [("Infinite Zoom", {"Zoom": 0.008, "Rotation Speed": 0.25, "Range": 3.0, "Num Slices": 6, "Alpha": 0.9}, {}), DIM]),
    ("flag", [grid(2, 9, 42.0, 1.0, 1.0), ("Wave Warp", {"Mode": 0.0, "Height": 0.3, "Width": 0.5, "Speed": 0.55}, {})]),
    ("corridor", [grid(2, 9, 42.0, 1.0, 1.0), ("Tunnel", {"Speed": 0.55, "Twist": 0.5, "Kaleidoscope": 0.0}, {}),
                  ("Transform", {"Scale": 150.0}, low("Scale", 150.0, 170.0))]),
]

# Nisei's second deck is Executive Order 9066. Its words do not spin: they are posted notices, one after another.
QUIET = {"Res React Nisei": {1: "wall tunnel wall tunnel wall tunnel wall tunnel"}}

CLIP = re.compile(r'<Clip name="[^"]*" uniqueId="\d+" layerIndex="0" columnIndex="(\d+)">.*?</Clip>', re.S)
SENTENCE = re.compile(r'<Clip name="[^"]*" uniqueId="\d+" layerIndex="[1-4]" columnIndex="\d+">.*?</Clip>', re.S)

EM = 126.0                           # pixels per em at Size 1, measured in Avenue 7.29 at 1920 x 1080
WIDEST, TALLEST = 1780.0, 1.7        # one line of the sentence, in pixels and in Size
CALM = 0.012                         # Wave Warp Height at rest


def set_knob(clip, param, value, phase, after="<Clip"):
    """Lower the first dashboard-linked `param` that follows `after`: its value, its link and the knob it hangs on."""
    link = re.compile(r'(<ParamRange name="%s" [^>]*value=")([^"]*)("[^>]*>\s*<DurationSource/>\s*<PhaseSourceDashboardLink '
                     r'name="PhaseSourceDashboardLink" phase=")([^"]*)(" linkId="/link(\d)")' % param).search(clip, clip.index(after))
    if not link or float(link.group(2)) <= value:
        return clip
    clip = clip[:link.start()] + link.group(1) + repr(value) + link.group(3) + repr(phase) + link.group(5) + clip[link.end():]
    return re.sub(r'(<ParamRange name="Link %s" [^>]*default=")[^"]*(" value=")[^"]*(")' % link.group(6),
                  lambda m: m.group(1) + repr(phase) + m.group(2) + repr(phase) + m.group(3), clip, count=1)


def words(clip, font=ImageFont.truetype("arialbd.ttf", 1000)):
    text = re.search(r'<ParamText name="Text"[^>]*value="([^"]*)"', clip)
    if not text:
        return clip
    lines = html.unescape(text.group(1)).split("\n")
    wide = max(font.getlength(x) for x in lines) / 1000.0 * EM
    tall = 0.72 / (0.72 + 1.15 * (len(lines) - 1))                # capitals are 0.72 em high, lines 1.15 em apart
    size = max(0.5, min(WIDEST / max(wide, 1.0), TALLEST * tall))
    clip = set_knob(clip, "Size", round(size, 4), round((size - 0.5) / 9.5, 6), "<ParamText")     # Size runs from 0.5 to 10
    return set_knob(clip, "Height", CALM, CALM)


def strip(clip):
    """Take out what an earlier run added."""
    return re.sub(r'\n(\t+)<RenderPass storage="0" name="[^"]*" type="[^"]*" uniqueTypeId="[^"]*" uniqueId="88\d{11}".*?\n\1</RenderPass>',
                  "", clip, flags=re.S)


def patch(text):
    looks = dict(WALLS)
    title = re.search(r'<CompositionInfo name="([^"]*)"', text).group(1)
    quiet = {d: row.split() for d, row in QUIET.get(title, {}).items()}
    comp = A.Composition("x", id_base=FIRST_ID)
    count = 0

    def one(m):
        nonlocal count
        clip = strip(m.group(0))
        nl = "\r\n" if "\r\n" in clip else "\n"
        end = re.search(r'\n(\t+)</RenderPass>\r?\n\t+<ChoosableMixer name="Blend">', clip)
        if not end or "GeneratorVideoSource" not in clip:
            return m.group(0)
        depth = len(end.group(1)) + 1
        column, deck = int(m.group(1)), text.count("<Deck ", 0, m.start()) - 1
        name = quiet[deck][column] if deck in quiet else WALLS[column % len(WALLS)][0]
        xml = "".join("\n" + comp.make_effect(n, dict(v), None, None, dict(f) or None, False).xml(depth, comp.ids)
                      for n, v, f in looks[name])
        count += 1
        return clip[:end.start()] + xml.replace("\n", nl) + clip[end.start():]

    text = CLIP.sub(one, text)
    return SENTENCE.sub(lambda m: words(m.group(0)), text), count


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("avc")
    ap.add_argument("--out")
    a = ap.parse_args()
    text = open(a.avc, encoding="utf-8", newline="").read()
    new, n = patch(text)
    if patch(new)[0] != new:
        sys.exit("a second run would change the file again")
    with open(a.out or a.avc, "w", encoding="utf-8", newline="") as f:
        f.write(new)
    print("%s: %d backdrop clips" % (a.out or a.avc, n))


if __name__ == "__main__":
    main()
