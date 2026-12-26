#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
music_levels.py - let mids and highs move as far as the bass does, in compositions the builder does not rebuild.

    python -m resolume_build.music_levels "<file.avc>" [--out "<other file>"] [--words 0.8]

Music gets quieter towards the top, so a high band with the gain of a bass band hardly moves (avc.music_gain has the numbers).
Every FFT link above the bass gets the gain it lacks. Where such a link drives an opacity it also gets a release of at least a
second: hi-hats would otherwise make the layer flicker. Links that already have the gain stay as they are, so a second run
changes nothing.

--words is for compositions made of sentences: above the first layer (the wall of small type) no clip fades below that share of
its opacity, so that the words can be read in the quiet parts too.
"""
import argparse
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from resolume_build.avc import music_gain       # noqa: E402

LINK = re.compile(r"<PhaseSourceFFT .*?</PhaseSourceFFT>", re.S)
BAND = re.compile(r'name="startStop" min="([^"]+)" max="([^"]+)"')
GAIN = re.compile(r'(<ParamRange name="Gain"[^>]*?value=")([^"]+)(")')
RELEASE = re.compile(r'(<ParamRange name="Fallback"[^>]*?value=")([^"]+)(")')
OWNER = re.compile(r'<ParamRange name="([^"]+)"')
CLIP = re.compile(r'<Clip [^>]*?layerIndex="(\d+)"')
REACH = re.compile(r'(\s*<ValueRange [^>]*?min=")([^"]+)(" max=")([^"]+)(")')
ABOVE_BASS = 6                                  # decibels: below this the band is still bass
SLOWEST = 1000.0                                # milliseconds


def levels(xml):
    """(new text, links louder, links slower)"""
    louder = slower = 0
    out, at = [], 0
    for m in LINK.finditer(xml):
        link = m.group(0)
        band, gain = BAND.search(link), GAIN.search(link)
        if not band or not gain:
            continue
        need = music_gain(float(band.group(1)), float(band.group(2)))
        if need < ABOVE_BASS or float(gain.group(2)) >= need:
            continue
        link = GAIN.sub(lambda g: g.group(1) + repr(float(g.group(2)) + need) + g.group(3), link, count=1)
        louder += 1
        owner = OWNER.findall(xml, max(0, m.start() - 1500), m.start())
        if owner and owner[-1] == "Opacity":
            release = RELEASE.search(link)
            if release and float(release.group(2)) < SLOWEST:
                link = RELEASE.sub(lambda g: g.group(1) + repr(SLOWEST) + g.group(3), link, count=1)
                slower += 1
        out += [xml[at:m.start()], link]
        at = m.end()
    return "".join(out) + xml[at:], louder, slower


def words(xml, floor):
    """(new text, clips that stay brighter)"""
    count = 0
    out, at = [], 0
    for m in LINK.finditer(xml):
        clip = CLIP.findall(xml, 0, m.start())[-1:] if OWNER.findall(xml, max(0, m.start() - 1500), m.start())[-1:] == ["Opacity"] else []
        reach = REACH.match(xml, m.end())
        if not clip or clip[0] == "0" or not reach or not float(reach.group(2)) < floor <= float(reach.group(4)):
            continue
        out += [xml[at:reach.start(2)], repr(floor)]
        at = reach.end(2)
        count += 1
    return "".join(out) + xml[at:], count


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("avc")
    ap.add_argument("--out")
    ap.add_argument("--words", type=float, help="the least opacity of sentences, 0 to 1")
    a = ap.parse_args()
    xml = open(a.avc, encoding="utf-8", newline="").read()
    new, louder, slower = levels(xml)
    if a.words:
        new, clips = words(new, a.words)
        print("%d clips stay above %g" % (clips, a.words))
    if new != xml or a.out:
        with open(a.out or a.avc, "w", encoding="utf-8", newline="") as f:
            f.write(new)
    print("%s: %d links louder, %d of them slower" % (os.path.basename(a.avc), louder, slower))


if __name__ == "__main__":
    main()
