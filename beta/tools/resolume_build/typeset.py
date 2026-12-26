#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
typeset.py - break a caption into lines where a person would, using the real width of its letters.

Measured in Avenue 7.29: at Size 1.0 an em is 127 px of a 1920 px picture, and lines stand Size x (127 x the font's own
line height + 20) apart (with Spacing Y 12). The widths come from Windows' own font tables, so run this on the PC that
has the fonts; the result is stored as plain line breaks.

Avenue also swallows part of an ordinary space after a word whose letters are paired tightly (LAYERSIN, BEATSNAP). pack.py writes
every caption with no-break spaces, which keep their width; a line of those is never wrapped, so it has to fit. They are what
width() measures: in Baskerville Old Face a no-break space is twice as wide as an ordinary one.
"""
import ctypes
import functools
import math
import re

EM, LEAD = 127.0, 20.0
FRAME_W, FRAME_H = 1920.0, 1080.0
ROOM = 1740.0                        # widest line of a caption: 90 px of air on either side
SMALLEST = 0.8                       # capitals of about 70 px, which can still be read from the back of a room


class _Size(ctypes.Structure):
    _fields_ = [("cx", ctypes.c_long), ("cy", ctypes.c_long)]


@functools.lru_cache(maxsize=None)
def _dc(font, bold, italic):
    from ctypes import wintypes as w
    g = ctypes.windll.gdi32
    g.CreateFontW.restype, g.CreateCompatibleDC.restype = w.HFONT, w.HDC
    g.SelectObject.argtypes, g.SelectObject.restype = [w.HDC, w.HGDIOBJ], w.HGDIOBJ
    g.GetTextExtentPoint32W.argtypes = [w.HDC, w.LPCWSTR, ctypes.c_int, ctypes.POINTER(_Size)]
    dc = g.CreateCompatibleDC(None)
    g.SelectObject(dc, g.CreateFontW(-1000, 0, 0, 0, 700 if bold else 400, int(italic), 0, 0, 1, 0, 0, 4, 0, font))
    return g, dc


def em_size(text, font, style="Regular"):
    """(width, line height) of one line in ems."""
    g, dc = _dc(font, "Bold" in style, "Italic" in style)
    z = _Size()
    g.GetTextExtentPoint32W(dc, text or " ", len(text or " "), ctypes.byref(z))
    return (z.cx / 1000.0 if text else 0.0), z.cy / 1000.0


def width(text, p):
    """Width in pixels of one line in the font, style, size and letter spacing of a Text Block's parameters."""
    return (em_size(text.replace(" ", "\u00a0"), p.get("Font", "Arial"), p.get("Style", "Bold"))[0] * EM
            + float(p.get("Spacing X", 0.0)) * max(0, len(text) - 1)) * float(p.get("Size", 1.0))


def pitch(p):
    return (em_size("X", p.get("Font", "Arial"), p.get("Style", "Bold"))[1] * EM + LEAD) * float(p.get("Size", 1.0))


SIGNS = ("-", "/", "+", "=", ">", "->", "!=")


def split(line, p, room):
    """One written line as the fewest lines that fit, as even as possible. A dash at the break is dropped, another sign
    goes to the start of the next line."""
    if width(line, p) <= room or " " not in line:
        return [line]
    words, best = line.split(" "), None
    for i in range(1, len(words)):
        a, b = words[:i], words[i:]
        cost = 0.0
        if a[-1] in ("-",) and len(a) > 1:
            a = a[:-1]
        elif a[-1] in SIGNS and len(a) > 1:
            a, b = a[:-1], [a[-1]] + b
        elif b[0] in ("-",) and len(b) > 1:
            b = b[1:]
        elif not re.search(r"[.,:;!?)]$", a[-1]):
            cost = 0.12                                    # a break inside a phrase is worse than one at a sign
        rest = split(" ".join(b), p, room)
        w = [width(x, p) for x in [" ".join(a)] + rest]
        if w[0] > room:
            break
        score = (len(w), max(w) / room + cost)
        if best is None or score < best[0]:
            best = (score, [" ".join(a)] + rest)
    return best[1] if best else [line]


def lay(lines, p, room=ROOM):
    """The caption's text, every written line broken only if it has to be."""
    return "\n".join(x for line in lines for x in split(re.sub(r" +", " ", line).strip(), p, room))


def height(p):
    return pitch(p) * len(str(p.get("Text", "")).split("\n"))


def box(p):
    """Set Line Width so no line wraps again, and keep the edge the caption is aligned to where it was."""
    old, new = float(p.get("Line Width", 1400.0)), FRAME_W - 40.0
    x, a = float(p.get("Position X", 0.0)), p.get("Alignment", "Center")
    p["Line Width"], p["Position X"] = new, x + {"Left": 0.5, "Right": -0.5}.get(a, 0.0) * (new - old)


def fit(p, room=ROOM):
    """The largest Size, up to the caption's own, at which every written line fits without being broken."""
    widest = max(width(x, dict(p, Size=1.0)) for x in str(p.get("Text", "")).split("\n"))
    p["Size"] = min(float(p.get("Size", 1.0)), round(room / widest - 0.005, 2)) if widest else p.get("Size", 1.0)


def boxes(p):
    """(left, top, right, bottom) of every line of a Text Block, in frame pixels."""
    top, step, out = span(p)[0], pitch(p), []
    middle, half = FRAME_W / 2 + float(p.get("Position X", 0.0)), float(p.get("Line Width", 1400.0)) / 2
    for i, line in enumerate(str(p.get("Text", "")).split("\n")):
        w = width(line, p)
        left = {"Left": middle - half, "Right": middle + half - w}.get(p.get("Alignment", "Center"), middle - w / 2)
        out.append((left, top + i * step, left + w, top + (i + 1) * step))
    return out


def span(p):
    """(top, bottom) of a Text Block in frame pixels."""
    h, y = height(p), float(p.get("Position Y", 0.0))
    return {"Top": (y, y + h), "Bottom": (FRAME_H + y - h, FRAME_H + y)}.get(
        p.get("AlignmentVertically", "Center"), (FRAME_H / 2 + y - h / 2, FRAME_H / 2 + y + h / 2))


def inside(p, margin=56.0):
    """Move the block until the whole of it stands in the picture. The box must already be wide enough (box())."""
    if p.get("Alignment", "Center") == "Center":
        free = max(0.0, (FRAME_W - max(width(x, p) for x in str(p.get("Text", "")).split("\n"))) / 2 - margin)
        p["Position X"] = round(max(-free, min(free, float(p.get("Position X", 0.0)))), 1)
    top, bottom = span(p)
    p["Position Y"] = round(float(p.get("Position Y", 0.0)) + max(0.0, margin - top) - max(0.0, bottom - (FRAME_H - margin)), 1)


def resize(p, room):
    """Not smaller than SMALLEST, as long as the written lines fit. A line that is a little too long makes the caption a little
    smaller; only a line that is much too long is broken later."""
    widest = max(width(x, dict(p, Size=1.0)) for x in p["Text"].split("\n"))
    size, fits = float(p.get("Size", 1.0)), math.floor(100.0 * room / widest) / 100.0
    if size < SMALLEST:
        p["Size"] = max(size, min(SMALLEST, fits))
    elif max(SMALLEST, 0.85 * size) <= fits < size:
        p["Size"] = fits


def set_caption(p):
    """Size, break, box and place one caption. Its first edge stays where the design put it."""
    left = FRAME_W / 2 + float(p.get("Position X", 0.0)) - float(p.get("Line Width", 1400.0)) / 2
    room = min(ROOM, FRAME_W - 50.0 - left) if p.get("Alignment", "Center") == "Left" else ROOM
    for _ in range(2):                                     # broken lines are shorter, so the letters may grow again
        resize(p, room)
        p["Text"] = lay(p["Text"].split("\n"), p, room)
    box(p)
    inside(p)
