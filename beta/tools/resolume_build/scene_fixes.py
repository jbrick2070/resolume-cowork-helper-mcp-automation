#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
scene_fixes.py - corrections to single scenes, each one made after looking at a photograph of the scene in Avenue 7.29.

    python -m resolume_build.scene_fixes ecdysis       # rewrites packs/ecdysis/decks.json; then rebuild_all --write

graphics_pass runs it last for the packs it knows, so there is nothing extra to start for them. After the entries below it makes
every caption bold and readable and gives it its place (graphics_pass.readable, typeset.set_caption). Every entry sets a fixed
value, so running it again gives the same file.

FIXES[pack]["deck:column:layer"] is either a picture made by one of the functions below, or a dict:
    "Param": value                a parameter of the source
    "Effect.Param": value         a parameter of the first effect of that name (the effect is added if it is missing)
    "~Param", "~Effect.Param": (floor, ceiling)   how far the music may move it; then the release in ms, then the band; None: not at all
    "-Effect": True               take the effect away
    "round": True                 cut the drawing round before its Transform makes it small
    "opacity", "text", "name"     the clip itself; "text" is written with one line of the caption per line

The functions draw what the designs asked for with Avenue's own sources and effects: rows of buttons, faders that ride with the
bass, shapes inside shapes, a clock. They replace two things that did not work: Metaballs, whose Grid is a number of drifting
drops and never a row, and "Geometry Pattern Maker", a JuiceBar patch that other people do not have.
"""
import json
import os
import sys

from .preset_patch import PACKS
from .graphics_pass import ROOT, RULES, TEXTS, bold, fx, low, mask, readable
from . import typeset
from .spectral_pass import ring_aura

GLOW = ("#3ee6b4ff", "#43baffff", "#ffce38ff", "#ff427eff", "#b4e533ff")       # The Night Shift, deck by deck
GREEN, AMBER, PAPER, STEEL, IVORY = "#3ddc84ff", "#ffae1aff", "#e8e4d8ff", "#5b7a99ff", "#e9e1cfff"
LEAF, BLUE = "#6fcf6fff", "#4a8fe7ff"              # The Manual: a clip that plays, a clip that is selected


def solid(colour):
    return {"source": "Solid Color", "params": {"Color": colour}, "fft": {}}


def cloner(columns, rows, size, gap, vgap):
    """Copies in rows. The first and the last copy stand Width x 1080 pixels apart."""
    return fx("Grid Cloner", Columns=float(columns), Rows=float(rows), Input_Scale=float(size),
              Width=round((columns - 1) * gap / 1080.0, 3), Height=round((rows - 1) * vgap / 1080.0, 3))


def buttons(n, colour, y=-180, x=0, shape="Square", size=13, gap=220, rows=1, vgap=150, ring=False, feather=2.0):
    """A row (or a block) of n buttons that swell with the bass. ring=True draws only their edge."""
    first = mask(shape, 86.0, swell=1.16)
    first["params"]["Feather"] = feather
    effects = [first] + ([fx("Shape Mask", Shape=shape, Scale=66.0, Rotation=0.0, Feather=2.0, Invert=True)] if ring else [])
    return dict(solid(colour), opacity=1.0,
                effects=effects + [cloner(n, rows, size, gap, vgap), fx("Transform", Position_X=float(x), Position_Y=float(y))])


def pads(colour, y=-255, size=9, vgap=106):
    """The APC40's forty clip pads as frames, clear of a caption of three lines."""
    return buttons(8, colour, y=y, size=size, rows=5, vgap=vgap, ring=True)


def pad(note, colour, y=-255, size=9, vgap=106):
    """One of those pads, lit. Note 0 is at the bottom left, note 39 at the top right."""
    return buttons(1, colour, x=(note % 8 - 3.5) * 220, y=y + (2 - note // 8) * vgap, size=size)


def thumbs(n, colour, x=0, y=-250, size=12.0, gap=270, rows=1, vgap=175, opacity=1.0):
    """Pictures the way Avenue and the mixers show them: small, 16:9, in rows. They swell with the bass."""
    grid = cloner(n, rows, size, gap, vgap)
    grid["fft"] = low("Input Scale", float(size), size * 1.08)
    return dict(solid(colour), opacity=opacity, effects=[grid, fx("Transform", Position_X=float(x), Position_Y=float(y))])


def handles(n, colour, x=0, y=-250, size=12.0, gap=270):
    """The name bars under a row of thumbs."""
    return dict(solid(colour), opacity=1.0, effects=[fx("Transform", Scale_W=100.0, Scale_H=14.0), cloner(n, 1, size, gap, 0),
                                                     fx("Transform", Position_X=float(x), Position_Y=round(y + size * 6.6 + 8, 1))])


def palette(rows=9, opacity=0.9):
    """A wall of pads in every colour of the rainbow. It grows a little with the bass."""
    return {"source": "Gradient", "params": {"Method": "Palette", "Type": "Horizontal", "Mode": "Smooth", "Dither": 0.0}, "fft": {}, "opacity": opacity,
            "effects": [fx("Meta Shape", Resolution=float(rows), Shape_1="Rectangle", Shape_2="Rectangle", Mode="Fill", Color="Sampled", Margin=0.3),
                        fx("Transform", low("Scale", 100.0, 104.0), Scale=100.0)]}


def play(colour, x, y, size=22):
    """The triangle on every PLAY button."""
    return dict(solid(colour), opacity=1.0, effects=[mask("Triangle", 90.0, rotation=-90.0, swell=1.1), cloner(1, 1, size, 0, 0),
                                                     fx("Transform", Position_X=float(x), Position_Y=float(y))])


def window(source, params, x=440, y=-230, scale=40.0, **more):
    """Any source as a small picture beside the words."""
    return dict({"source": source, "params": params, "fft": {}, "opacity": 1.0,
                 "effects": [fx("Transform", low("Scale", scale, scale * 1.06), Scale=float(scale), Position_X=float(x), Position_Y=float(y))]}, **more)


def dial(size=1.0, x=480, y=-210, width=0.22):
    """Make the small ring of a dial big enough to be one, and put it beside the words. Its opening follows the mids."""
    return {"Size": size, "Line Width": width, "Style": "Fill", "opacity": 1.0, "Transform.Position X": float(x), "Transform.Position Y": float(y)}


def slots(n, colour, y=-190, gap=200, length=46):
    """The slots n faders run in."""
    return dict(solid(colour), opacity=1.0, effects=[mask("Square", 100.0), fx("Transform", Scale_W=2.0, Scale_H=100.0),
                                                     cloner(n, 1, length, gap, 0), fx("Transform", Position_Y=float(y))])


def caps(n, colour, y=-190, gap=200, travel=190, size=9):
    """The caps of n faders. They rise with the bass."""
    return dict(solid(colour), opacity=1.0,
                effects=[mask("Square", 100.0), fx("Transform", Scale_W=100.0, Scale_H=42.0), cloner(n, 1, size, gap, 0),
                         fx("Transform", low("Position Y", y + travel, y - travel), Position_Y=float(y + travel / 2))])


def around(n, colour, radius=0.3, size=6, fan=100.0, turn=0.0, y=0):
    """n round pins on a circle, or on a part of it. The cloner's end values are shares of its start values: 1.0 and 100 keep every pin alike."""
    return dict(solid(colour), opacity=1.0,
                effects=[mask("Circle", 100.0), fx("Radial Cloner", Clones=float(n), Start_Radius=radius, End_Radius=1.0, Start_Scale=float(size),
                                                   End_Scale=100.0, Fan=fan, Master_Rotation=turn), fx("Transform", Position_Y=float(y))])


def screens(colour, scale=45.0, x=0, y=0, n=12, width=0.04, opacity=1.0):
    """A picture in a picture in a picture: upright lines folded into frames. The bass thickens the lines."""
    return {"opacity": opacity, "source": "Lines", "params": {"Fuzzyness": 0.0, "Amount": float(n), "Width": width, "Rotation": 90.0, "Position": 0.5, "Color": colour},
            "fft": low("Width", width, width * 2.2),
            "effects": [fx("Kaleidoscope", Angles=0.4, Zoom=0.5),
                        fx("Transform", low("Scale", scale, scale * 1.06), Scale=float(scale), Position_X=float(x), Position_Y=float(y))]}


def nested(shape, colour, turn=0.04, scale=100.0, size=60.0, edge=0.9, x=0, y=0):
    """One shape inside the next, slowly growing towards the viewer (0.6 of a step a second)."""
    return dict(solid(colour), effects=[mask(shape, size), fx("Shape Mask", Shape=shape, Scale=round(size * edge, 1), Rotation=0.0, Feather=2.0, Invert=True),
                                        fx("Infinite Zoom", Zoom=0.006, Rotation_Speed=turn, Range=2.0, Num_Slices=8, Alpha=1.0),
                                        fx("Transform", low("Scale", scale, scale * 1.08), Scale=float(scale), Position_X=float(x), Position_Y=float(y))])


def polygon(colour, sides=6, n=16, width=0.035):
    """Shapes inside shapes over the whole picture."""
    return {"source": "Lines", "params": {"Fuzzyness": 0.0, "Amount": float(n), "Width": width, "Rotation": 90.0, "Position": 0.5, "Color": colour},
            "fft": low("Width", width, width * 2.2),
            "effects": [fx("Kaleidoscope", Angles={3: 0.3, 4: 0.4, 5: 0.45, 6: 0.5, 8: 0.7}[sides], Zoom=0.5), fx("Transform", low("Scale", 100.0, 106.0), Scale=100.0)]}


def weave(colour, n=14, width=0.03):
    """A lattice of diamonds."""
    return {"source": "Lines", "params": {"Fuzzyness": 0.0, "Amount": float(n), "Width": width, "Rotation": 45.0, "Position": 0.5, "Color": colour},
            "fft": low("Width", width, width * 2.2), "effects": [fx("Mirror Quad"), fx("Transform", low("Scale", 100.0, 106.0), Scale=100.0)]}


def rings(colour, second=None, n=10, size=0.6, spacing=0.3, width=0.1, gap=0.0, step=0.0, turn=0.0, style="Stroke", extra=()):
    return {"source": "Rings", "params": {"Num Rings": float(n), "Size": size, "Spacing": spacing, "Line Width": width, "Style": style, "Gap": gap,
                                          "Rotation": turn, "Rotation Step": step, "Rotation Alternate": False, "Color 1": colour, "Color 2": second or colour},
            "fft": low("Line Width", width, min(1.0, width * 2.5)) if style == "Stroke" else {}, "effects": list(extra) + [fx("Transform", low("Scale", 100.0, 106.0), Scale=100.0)]}


def vesica(colour, second):
    """Two families of rings meeting in the middle, every crossing a vesica."""
    return rings(colour, second, 12, 0.8, 0.4, 0.15, extra=[fx("Transform", Position_X=400.0), fx("Kaleidoscope", Angles=0.2, Zoom=0.5)])


def mic(colour, scale=100.0, x=0):
    """The grille of an RCA 44: bars inside a tall octagon."""
    return {"source": "Lines", "params": {"Fuzzyness": 0.0, "Amount": 22.0, "Width": 0.045, "Rotation": 0.0, "Position": 0.5, "Color": colour},
            "fft": low("Width", 0.045, 0.075),
            "effects": [mask("Octagon", 46.0), fx("Transform", low("Scale", scale, scale * 1.06), Scale=float(scale), Scale_W=62.0, Scale_H=100.0, Position_X=float(x))]}


def mics(colour, n, y=-215, size=34, gap=330):
    """A row of them."""
    picture = mic(colour)
    picture["effects"] = [mask("Octagon", 90.0), fx("Transform", Scale_W=62.0, Scale_H=100.0), cloner(n, 1, size, gap, 0),
                          fx("Transform", low("Scale", 100.0, 104.0), Scale=100.0, Position_Y=float(y))]
    return dict(picture, opacity=1.0)


def still(picture):
    """The same picture, deaf to the music."""
    return dict(picture, fft={}, effects=[{k: v for k, v in e.items() if k != "fft"} for e in picture["effects"]])


def card(colour, w, h):
    """A sheet of paper, w x h per cent of the picture, slit across the middle: a line on the layer below shows through the slit."""
    return {"opacity": 1.0, "source": "Lines", "params": {"Fuzzyness": 0.0, "Amount": 2.0, "Width": 0.97, "Rotation": 0.0, "Position": 0.5, "Color": colour},
            "fft": {}, "effects": [fx("Transform", Scale_W=float(w), Scale_H=float(h))]}


def glow(colour, x=0, y=0, size=14.0):
    """A soft round light that swells with the bass: brightest in the middle, black at the edge, which adds nothing on
    LIGHT. (A clear colour there is no use: Add takes the colour and leaves the clearness out.) A Shape Mask with a wide Feather is
    not that: it stays full almost to its edge and hides what it should light."""
    wide = round(size * 2.2, 1)
    return {"opacity": 1.0, "source": "Gradient", "params": {"Method": "2 Colors", "Color 1": colour, "Color 2": "#000000ff", "Type": "Radial", "Mode": "Smooth"}, "fft": {},
            "effects": [fx("Shape Mask", Shape="Circle", Scale=70.0, Rotation=0.0, Feather=300.0),
                        fx("Transform", low("Scale", wide, round(wide * 1.4, 1)), Scale=wide, Position_X=float(x), Position_Y=float(y))]}


def din5(ring):
    """The round MIDI socket: the ring on one layer, five pins over half of it on the next."""
    return ({"Size": 0.9, "Line Width": 0.06, "~Line Width": (0.06, 0.1), "Transform.Position Y": -230.0, "opacity": 1.0} if ring else
            around(5, PAPER, 0.135, 4.5, 62.5, -90.0, -230))


def cube(colour):
    return dict(solid(colour), effects=[mask("Square", 60.0), fx("Shape Mask", Shape="Square", Scale=54.0, Rotation=0.0, Feather=2.0, Invert=True),
                                        fx("Iterate", Iterations=0.3, Scale=0.4, RotateZ=0.55, OpacityChange=0.5),
                                        fx("Transform", low("Scale", 130.0, 142.0), Scale=130.0)])


def sockets(colour, second):
    """A comb of hexagons."""
    return {"source": "Gradient", "params": {"Method": "2 Colors", "Color 1": colour, "Color 2": second, "Type": "Radial", "Mode": "Smooth"}, "fft": {},
            "effects": [fx("Meta Shape", low("Margin", 0.3, 0.12), Resolution=9.0, Shape_1="Hexagon", Shape_2="Hexagon", Mode="Fill", Color="Sampled", Margin=0.3),
                        fx("Goo", Resolution=4.0, Speed=0.2, MaxDistortionX=0.4, MaxDistortionY=0.4)]}


def beam(colour, width=30.0, turn=0.1, opacity=0.7, tail=0.0):
    """A beam that turns round the middle of the picture, as a lighthouse or a radar does. A wedge looks the same at every size, so
    Infinite Zoom without a zoom only turns it. tail leaves an afterglow behind it."""
    return dict(rings(colour, n=1, size=3.0, width=1.5, gap=360.0 - width, style="Fill"), opacity=opacity,
                effects=[fx("Infinite Zoom", Zoom=0.0, Rotation_Speed=turn, Range=2.0, Num_Slices=2, Alpha=1.0)] + (
                    [fx("Trails", Feedback=tail, Mode="Lighten")] if tail else []))


def sweep(colour, turn=0.4, opacity=0.5, tail=0.35):
    """The hand of a radar with its afterglow. Infinite Zoom turns in a square world, so the picture is stretched before it and
    pressed together after it, and enlarged until the turning square fills the frame. turn 1.0 is a quarter turn a second."""
    return dict(solid(colour), opacity=opacity, effects=[
        fx("Radar", Show_Grid=False, Angle=0.0, Trail_Length=tail, Fade=0.1), fx("Transform", Scale_W=177.78, Scale_H=100.0),
        fx("Infinite Zoom", Zoom=0.0, Rotation_Speed=turn, Range=0.0, Num_Slices=2, Alpha=1.0), fx("Transform", Scale_W=118.2, Scale_H=210.0)])


def frame(colour, w=100.0, h=100.0, edge=4.0, y=0, swell=1.03):
    """A rectangle drawn as a line. w and h are per cent of the picture."""
    return dict(solid(colour), opacity=1.0,
                effects=[mask("Square", 100.0), fx("Shape Mask", Shape="Square", Scale=100.0 - edge, Rotation=0.0, Feather=2.0, Invert=True),
                         fx("Transform", Scale_W=round(w * 16.0 / 9.0, 1), Scale_H=float(h)),
                         fx("Transform", low("Scale", 100.0, 100.0 * swell), Scale=100.0, Position_Y=float(y))])


def curve(waves=1.0):
    """A curve that bends with the bass and stays above the caption."""
    return {"Waves": 1, "Frequency": waves, "Main Speed": 1.0, "Position": 0.75, "Amplitude": 0.08, "~Amplitude": (0.08, 0.2)}


def at(picture, x=0, y=0):
    """The same picture in another place: its last Transform moves it."""
    picture["effects"][-1]["params"].update({"Position X": float(x), "Position Y": float(y)})
    return picture


def hands(colour, hour, minute, scale=200.0):
    """The hands of a clock as the wedge between them, always the smaller one. Degrees run clockwise from twelve, as Rings counts."""
    h, m = (hour % 12 + minute / 60.0) * 30.0, minute * 6.0
    between = (h - m + 180.0) % 360.0 - 180.0
    return dict(rings(colour, n=1, size=0.8, width=1.5, gap=round(360.0 - abs(between), 1), turn=round((m + between / 2.0 + 180.0) % 360.0 - 180.0, 1), style="Fill"),
                effects=[fx("Transform", low("Scale", scale, scale * 1.06), Scale=float(scale))])


def hours(colour):
    """The twelve hours of a clock face, for hands()."""
    return around(12, colour, 0.43, 5)


def swing(param, floor, ceiling, release=900):
    """The mids move `param` to and fro."""
    return {param: dict(low(param, floor, ceiling, release=release)[param], band="mid")}


def bars(n, colour, x=0, y=-200, gap=200, w=60, h=400, swell=1.25):
    """n upright bars of w x h pixels. The bass makes them wider."""
    wide = 100.0 * w / h
    return dict(solid(colour), opacity=1.0, effects=[mask("Square", 100.0), fx("Transform", low("Scale W", wide, wide * swell), Scale_W=round(wide, 2), Scale_H=100.0),
                                                     cloner(n, 1, h / 10.8, gap, 0), fx("Transform", Position_X=float(x), Position_Y=float(y))])


def bar(colour, x, y, w, h):
    """One bar of w x h pixels with its middle at x, y."""
    return dict(solid(colour), opacity=1.0, effects=[fx("Transform", Scale_W=round(w / 19.2, 2), Scale_H=round(h / 10.8, 2), Position_X=float(x), Position_Y=float(y))])


def copies(picture, n, size=45, gap=900, y=-230):
    """The same picture n times side by side."""
    return dict(picture, opacity=1.0, effects=[cloner(n, 1, size, gap, 0), fx("Transform", low("Scale", 100.0, 105.0), Scale=100.0, Position_Y=float(y))])


def shade(picture):
    """A dark shape in front of the picture. BODY only adds light, so the white shape is taken away from what lies under it."""
    return dict(picture, blend="50 Subtract")


def crowd(n, y=175, size=50, gap=240, x=0):
    """Heads and shoulders in the dark, seen from behind."""
    return shade(buttons(n, "#ffffffff", y=y, x=x, shape="Circle", size=size, gap=gap, feather=8.0))


def spot(k, n, y=-180, gap=220):
    """Move the dot that marks button k of n onto that button, and make it cover it."""
    return {"Scale": 0.16, "~Scale": (0.16, 0.2), "Transform.Position X": (k - (n + 1) / 2.0) * gap, "Transform.Position Y": float(y)}


def sockets_at(n, colour, x, y=-260, vgap=110):
    return buttons(1, colour, y=y, x=x, shape="Circle", size=5, rows=n, vgap=vgap)


NODE = dict(scale=40.0, x=380, y=-260)              # Signal Lost's node box: 768 x 432 pixels, above the caption
IN, OUT = NODE["x"] - 384, NODE["x"] + 384
CARD = dict(scale=40.0, x=420, y=-210)
EDGE = {"Drop Shadow.Distance": 0.0, "Drop Shadow.Color": "#000000ff", "Drop Shadow.Spread": 0.005, "Drop Shadow.Strength": 32.0}
TITLES = {k: {"Position Y": -140} for k in "1:8:3 2:1:3 3:1:3 3:3:3 4:1:3 4:3:3 5:1:3 5:6:3 6:8:3".split()}   # The Mixers' big words, clear of the caption
SLOW = (0.2, 0.8, 2000)                             # half the picture on the move: up with the beat, two seconds back
BEIGE = "#d8cfb8ff"
KEYPAD = buttons(3, "#e8e4d8cc", x=600, y=-230, size=9, gap=150, rows=4, vgap=122)
MIXERS = {                                          # the moving edition and the still one show the same machines
    **TITLES,
    **{k: {"Color": "#8a8f98ff", "Width": 0.014, "why": "Silkscreen rules across the panel, in grey."} for k in ("1:8:2", "6:8:2")},
    "1:1:2": dict(pads("#e8e4d8cc"), name="Pad Grid (Dim)", why="The forty unlit pads."), "1:1:3": buttons(8, GREEN, y=-255, size=9),
    "1:2:2": dict(pads(PAPER), name="Forty Pads", why="Five rows of eight."), "1:2:3": pad(0, GREEN),
    "1:3:2": dict(slots(9, PAPER, gap=190), why="The nine fader slots."), "1:3:3": caps(9, AMBER, gap=190),
    "1:4:2": buttons(8, PAPER, shape="Circle", y=-300, size=15, ring=True), "1:4:3": buttons(8, GREEN, shape="Circle", y=-90, size=15, ring=True),
    "1:6:2": screens(PAPER, 40.0, 400, -230),
    "1:7:2": buttons(3, PAPER, y=-210, size=20, gap=340, ring=True), "1:7:3": dict(buttons(1, GREEN, y=-210, size=20), name="Mode 1", why="41: Ableton Live mode."),
    "2:1:2": buttons(4, STEEL, shape="Circle", y=-330, size=12, gap=260),
    "2:2:2": buttons(4, PAPER, shape="Circle", y=-300, size=16, gap=300, ring=True), "2:2:3": buttons(2, STEEL, shape="Circle", y=-80, size=16, gap=300),
    "2:3:2": buttons(4, "#e8e4d8cc", y=-300, gap=300), "2:3:3": buttons(4, GREEN, y=-90, gap=300),
    "2:5:2": dict(thumbs(4, STEEL, y=-240, size=14, gap=330, rows=2, vgap=190), name="Multi", why="MULTI: the picture again and again."),
    "2:6:2": buttons(4, "#e8e4d8cc", y=-200, size=18, gap=330),
    "2:7:2": din5(True), "2:7:3": din5(False),
    "2:8:2": {"opacity": 0.35}, "2:8:3": dial(0.9),
    "3:2:2": buttons(5, "#e8e4d8cc", y=-300, gap=280), "3:2:3": buttons(5, GREEN, y=-90, gap=280),
    "3:3:2": buttons(5, "#e8e4d8cc", y=-380, size=8, gap=220),
    "3:4:3": dict(buttons(2, GREEN, y=-190, shape="Circle", size=28, gap=250), name="Binocular", why="Two circles, one wipe."),
    "3:5:2": KEYPAD, "3:5:3": play(GREEN, 120, -210), "4:3:2": KEYPAD,
    "3:6:2": window("Checkered", {"Num X": 16, "Num Y": 9, "Color 1": "#4b473fff", "Color 2": BEIGE}, name="Mosaic", why="MOSAIC: the picture in blocks."),
    "3:7:2": thumbs(4, "#e8e4d8aa", x=400, y=-240, size=10, gap=215, rows=4, vgap=122),
    "3:7:3": thumbs(1, GREEN, x=-420, y=-240, size=20),
    "3:8:2": buttons(8, "#e8e4d8cc", y=-200),
    "4:1:2": dict(buttons(4, BEIGE, y=-400, shape="Circle", size=12, gap=260), name="Four Inputs", why="Four inputs on a beige case."),
    "4:4:2": thumbs(2, "#e8e4d8aa", x=400, y=-240, size=20, gap=410, rows=2, vgap=236), "4:4:3": thumbs(1, GREEN, x=195, y=-358, size=20),
    "4:5:2": dict(buttons(10, BEIGE, y=-230, size=5, gap=200, rows=2, vgap=430), name="Perforations", why="The two edges of a film."),
    "4:6:3": {"Transform.Position Y": -190.0},
    "4:7:3": buttons(1, GREEN, x=480, y=-220, size=24),
    "4:8:2": {"source": "Checkered", "params": {"Num X": 10, "Num Y": 10, "Color 1": "#0f1012ff", "Color 2": "#711d18ff"}, "fft": {},
              "effects": [fx("Transform", low("Scale", 48.0, 51.0), Scale=48.0, Position_X=-480.0, Position_Y=-230.0)]},
    "4:8:3": {"source": "Metaballs", "params": {"Grid": 4, "Blend": "Minimal", "Size": 0.5, "Distance": 0.5, "Radius": 0.55, "Fuzzyness": 0.05, "Speed": 1.5,
                                                "Color": GREEN, "BG Color": "#12301fff"}, "fft": low("Size", 0.4, 0.75),
              "effects": [fx("Transform", low("Scale", 48.0, 51.0), Scale=48.0, Position_X=480.0, Position_Y=-230.0)]},
    "5:1:2": dict(buttons(2, PAPER, y=-140, shape="Circle", size=30, gap=1240, ring=True), name="Two Reels", why="A cassette, seen from above."),
    "5:2:2": dial(), "5:3:2": dial(0.8),
    "5:4:2": {"Transform.Position Y": -235.0}, "5:4:3": around(6, GREEN, 0.2, 6, y=-235),
    "5:7:2": dial(0.8, -420), "5:7:3": dial(0.8, 420),
    "5:8:2": {"opacity": 0.25, "why": "Colour-coded edit keys: ASSEM orange, VIDEO blue."}, "5:8:3": {"Scale": 0.2, "~Scale": (0.2, 0.26)},
    "6:1:2": buttons(4, PAPER, y=-310, gap=300), "6:1:3": buttons(8, GREEN, y=-100),
    "6:3:3": screens(PAPER, 40.0, 400, -230),
    "6:4:2": dict(thumbs(1, PAPER, x=240, y=-260, size=34, opacity=0.6), why="Input A, the white box."), "6:4:3": thumbs(1, GREEN, x=520, y=-190, size=34, opacity=0.6),
    "6:5:3": {"~Position": SLOW},
    "6:6:2": {"opacity": 0.3},
    "6:6:3": {"source": "Checkered", "params": {"Num X": 16, "Num Y": 9, "Color 1": "#0f1012ff", "Color 2": "#e8e4d8ff"}, "fft": {},
              "effects": [mask("Circle", 46.0, swell=1.2), fx("Transform", Position_X=480.0, Position_Y=-190.0)]},
    "6:7:2": window("Lines", {"Fuzzyness": 0.0, "Amount": 30, "Width": 0.016, "Rotation": 0.0, "Position": 0.5, "Color": PAPER},
                    name="One Field", why="One field held: every second line of the picture."),
    "6:7:5": {"text": "FREEZE - STROBE\nONE FIELD HELD\nONE FIELD AT A TIME"},
}

FIXES = {
    "the-surface": {
        "4:8:2": {"Color": "#8a8f98ff", "Width": 0.014, "why": "Silkscreen rules across the panel, in grey."},
        "1:2:2": buttons(8, GREEN),
        "1:1:2": dict(pads(PAPER), name="Forty Pads", why="Five rows of eight; the lit one is note 0."),
        "1:1:3": dict(pad(0, GREEN), name="Pad n0", why="Note 0: bottom left, seen from the chair."),
        "1:3:2": dict(buttons(8, GREEN, y=-255, size=9, rows=5, vgap=106), name="Five Rows", why="The whole grid: five rows of eight."), "1:3:3": buttons(8, AMBER, y=-467, size=9),
        "1:4:1": {"opacity": 0.2}, "1:4:2": dict(palette(), name="128 Velocities", why="Every velocity is a colour: the pads as a palette."),
        "1:4:3": {"source": "Blank", "params": {"Black BG": False}, "fft": {}, "effects": [], "name": "Blank", "why": "The palette needs nothing in front of it."},
        "1:5:2": buttons(1, GREEN, x=-330), "1:5:3": buttons(8, "#3ddc8499"),                                    # one lit, the others dim
        "1:6:2": buttons(1, AMBER, x=-330), "1:6:3": buttons(8, "#ffae1a99"),
        "1:7:2": buttons(1, GREEN, x=780, y=-150, size=11, rows=5),
        "1:7:3": {"Scale": 0.13, "~Scale": (0.13, 0.16), "Transform.Position X": 780.0, "Transform.Position Y": 300.0},
        "2:1:2": buttons(8, PAPER, shape="Circle"), "2:1:3": spot(1, 8),
        "2:2:2": buttons(8, PAPER), "2:2:3": spot(3, 8),
        "2:3:2": buttons(8, PAPER), "2:3:3": spot(4, 8),
        "2:4:2": dict(buttons(5, GREEN, x=-330), name="Ch 1-5 Lit", why="Five layers are on."),                      # the gap is the dark button
        "2:4:3": dict(buttons(2, GREEN, x=660), name="Ch 7-8 Lit", why="Channel 6 is dark: layer 6 is muted."),
        "2:5:2": buttons(8, AMBER, shape="Circle", ring=True), "2:5:3": spot(1, 8),
        "2:6:2": buttons(8, AMBER), "2:6:3": spot(6, 8),
        "2:7:2": slots(8, PAPER, -230), "2:7:3": dict(caps(8, GREEN, -230), name="Eight Fader Caps", why="CC7 on channels 1 to 8: the layers' masters."),
        "3:1:2": dict(buttons(4, PAPER, shape="Circle", size=16, gap=280, rows=2, vgap=200, y=-215, ring=True), why="Eight Device knobs in two rows of four."),
        "3:1:3": {"Size": 0.36, "Transform.Position X": -420.0, "Transform.Position Y": -315.0},
        "3:3:3": buttons(8, PAPER, shape="Circle", y=-250, ring=True),
        "3:4:3": {"why": "The amber line sweeps with the bass."}, "5:3:2": {"why": "The slot of the T-bar."}, "5:6:2": {"why": "The line between the two halves."},
        "4:1:2": din5(True), "4:1:3": din5(False), "5:8:2": dict(din5(True), name="DIN-5 Socket"), "5:8:3": din5(False),
        "4:6:2": screens(PAPER, 40.0, 400, -230),
        "5:1:2": buttons(4, PAPER, shape="Circle", size=18, gap=320, ring=True), "5:1:3": spot(1, 4, gap=320),
        "5:2:2": buttons(4, "#e8e4d866", y=-190, gap=300, rows=2, vgap=200), "5:2:3": buttons(1, GREEN, x=-450, y=-290),      # one source is on the output
        "4:4:2": buttons(1, GREEN, x=-480, y=-230, size=22), "4:4:3": buttons(1, PAPER, x=480, y=-230, size=22, ring=True),
        "4:4:5": {"text": "NOTE ON 0x90 nn vv\nNOTE OFF 0x80 nn 00\nVELOCITY 0 = OFF"}, "4:7:3": {"Transform.Position Y": -60.0},
        "2:8:5": {"text": "CROSSFADER CC15\nA: BED BODY AURA\nB: FIGURE LIGHT"},
        "3:6:2": play(GREEN, -640, -220),
        "3:6:3": dict(buttons(1, "#e03a2fff", x=640, y=-220, shape="Circle", size=20), name="RECORD n93", why="RECORD: BLACKOUT, and again to come back."),
        "3:6:5": {"text": "PLAY n91 - RECORD n93\nRECORD = BLACKOUT\nSESSION n102"},                            # the mkII has no STOP button
        "5:4:3": {"~Position": SLOW},
        "5:5:2": {"opacity": 0.15},
        "5:5:3": {"source": "Checkered", "params": {"Num X": 8, "Num Y": 5, "Color 1": "#12301fff", "Color 2": GREEN}, "fft": {}, "opacity": 1.0,
                  "effects": [fx("Transform", low("Scale", 38.0, 44.0), Scale=38.0, Position_X=480.0, Position_Y=-230.0)]},
    },
    "the-mixers": MIXERS, "the-mixers-still": MIXERS,
    "the-manual": {
        "1:1:2": dict(frame(BLUE, 92.0, 92.0), why="The whole output, framed: the Composition."),
        "1:3:3": {"Position": 0.4, "why": "One layer row lit."},
        "1:4:2": dict(frame(BLUE, 80.0, 36.0, 5.0, -250), name="Group Frame", why="One frame round several layers: a Group (Arena only), with its own blend, opacity and effects."),
        "1:7:2": dial(0.8, -480, -290), "1:7:3": dial(0.8, 480, -290), "3:5:2": dial(0.8, -480, -290), "3:5:3": dial(0.8, 480, -290),
        "3:7:2": dial(0.8, -600, -290), "3:7:3": dial(0.8, 0, -290),
        "2:5:2": {"~Position": (0.42, 0.08), "why": "The layer's V fader: the line rises with the bass."},
        "2:6:2": {"why": "One column lit from top to bottom."},
        "2:8:2": curve(0.5), "3:6:2": curve(),
        "1:2:2": dict(thumbs(6, BLUE, y=-290, rows=2, opacity=0.35), name="Clips", why="A collection of clips."), "1:2:3": thumbs(1, LEAF, x=-405, y=-377.5),
        "1:5:2": thumbs(1, LEAF, x=480, y=-290, size=28), "1:5:3": dict(handles(1, BLUE, x=480, y=-290, size=28), name="Name Handle", why="Click here to select it."),
        "2:1:2": thumbs(3, LEAF, y=-190, size=20, gap=460), "2:1:3": dict(handles(3, BLUE, y=-190, size=20, gap=460), name="Three Styles", why="NORMAL, TOGGLE, PIANO."),
        "2:6:3": thumbs(1, LEAF, x=300, size=26), "2:7:2": thumbs(6, LEAF),
        "5:2:2": pad(10, BLUE), "5:2:3": dict(pads("#cfd0d6ff"), name="Forty Pads", why="The controller, as Avenue sees it."),
        "5:7:2": buttons(1, BLUE, x=-255, y=-70, size=8), "5:7:3": dict(buttons(10, LEAF, y=-135, size=8, gap=170, rows=4, vgap=130, ring=True), name="The Shelves", why="Every source and effect in its place."),
        "3:8:3": curve(),
        "4:1:2": {"Transform.Position Y": -200.0}, "4:1:3": {"Transform.Position Y": -200.0},
        "4:2:2": {"Transform.Position Y": -200.0}, "4:2:3": {"Transform.Position Y": -200.0},
        "4:3:2": {"Transform.Position Y": -200.0}, "4:3:3": {"Transform.Position Y": -200.0},
        "4:4:2": {"Transform.Position Y": -200.0}, "4:4:3": {"Transform.Position Y": -200.0},
        "4:5:2": {"Transform.Position Y": -200.0}, "4:5:3": {"Transform.Position Y": -200.0},
        "4:6:2": {"Transform.Position Y": -200.0}, "4:6:3": {"Transform.Position Y": -200.0},
        "4:7:2": {"Transform.Position Y": -200.0, "Color 2": "#5d5f68ff"}, "4:7:3": {"Transform.Position Y": -200.0},
        "4:8:3": {"Color": "#254874ff", "~Position": (1.0, 0.0, 2000)},
        "5:4:2": {"Position": 0.24}, "5:4:3": {"Position": 0.36},                                        # above the words
        "5:8:2": dict(buttons(8, "#2c5695ff", y=55, size=12, gap=225, rows=4, vgap=195), name="Mapped Controls", why="Everything that can be mapped turns blue."),
        "5:8:3": dict(buttons(1, "#a9ceffff", x=337.5, y=-237.5, size=12), name="Chosen Control", why="The one you clicked, waiting for its key."),
        "5:6:3": {"Position": 0.8}, "5:6:5": {"text": "PREFERENCES > DEFAULTS\nBLEND: ADD\nTRANSPORT: TIMELINE\nPLAY MODE: LOOP"},
    },
    "library-hand": {
        "1:1:3": {"~Transform.Position Y": (-430.0, -230.0, 900), "Transform.Position Y": -300.0, "Scale": 0.1, "~Scale": (0.1, 0.13)},      # minus is up
        "1:2:3": dict(buttons(6, "#f2792bff", y=-230, size=14, gap=250, ring=True), why="Six requirement tags in a row, outlined: specified, not built."),
        "1:3:2": {"Color": "#1c5d62ff"}, "3:5:2": {"Color 1": "#24242bff", "Color 2": "#5a5a68ff", "why": "A grid of switches as a grey chequer. It breathes with the bass."},
        "1:3:3": dict(copies(rings("#3cc6d0ff", n=5, size=0.35, spacing=0.35, width=0.12), 2), why="Two stone turntables, documented, so the discs are cyan."),
        "1:4:2": rings("#f2efe8b0", n=10, size=0.55, width=0.08),
        "1:4:3": dict(bars(10, "#3cc6d0ff", x=440, y=-215, gap=76, w=26, h=400), why="Ten LPs on edge in the magazine."),
        "1:5:3": buttons(2, "#3cc6d0ff", x=440, y=-130, shape="Circle", size=20, gap=420, ring=True),
        "1:8:2": buttons(3, "#3cc6d0ff", y=-230, size=20, gap=330, ring=True),
        "2:1:3": {"why": "A hobby servo with a 3D-printed crank moving the crossfader stem, top right."},
        "1:6:2": {"Line Width": 0.04, "~Line Width": (0.04, 0.09)}, "1:6:3": {"Transform.Position Y": -200.0},
        "1:7:2": {"opacity": 0.35}, "1:7:3": {"opacity": 0.35},
        "2:4:2": dict(bar("#f2792bff", -40, -275, 1650, 74), name="180 g LP", why="The inertia of a twelve-inch record..."),
        "2:4:3": dict(bar("#f2efe8ff", -802, -175, 125, 74), name="40 g Single", why="...and of a seven-inch single: 13.2 to 1."),
        "2:4:5": {"text": "I ~ 1/2 m r^2\n180 g LP ~\n13.2 x 40 g SINGLE\n8-15 REVERSALS/s"},
        "2:2:2": {"opacity": 0.35}, "2:2:3": screens("#3cc6d0ff", 36.0, 480, -250), "3:5:3": screens("#f2792bff", 36.0, 480, -250),
        "2:6:3": {"Position": 0.3},
        "3:2:3": {"Size": 0.5, "~Size": (0.45, 0.8), "Spacing": 0.5, "Line Width": 0.12, "Transform.Position X": 480.0, "Transform.Position Y": -200.0},
        "3:3:3": {"Amount": 8, "opacity": 0.4},
        "3:6:3": {"~Transform.Scale": None, "Transform.Position X": 800.0, "Transform.Position Y": -300.0},             # the arm stays parked
        "3:6:5": {"Size": 1.7},
        # planning estimates as a bar chart: 3,373 to 15,178 to 39,777 dollars, on one baseline
        "4:2:2": dict(bar("#f2792bff", 700, -125, 120, 430), name="Exhibition", why="About $39,777, an inherited planning estimate."),
        "4:2:3": dict(bar("#f2792bff", 520, 8, 120, 164), name="Home Prototype", why="About $15,178."),
        "4:2:4": dict(bar("#f2efe8ff", 340, 72, 120, 36), name="Proof of Concept", why="About $3,373."),
        "4:5:3": {"Transform.Position X": 560.0, "Transform.Position Y": -260.0},
        "4:6:2": {"Line Width": 0.04, "~Line Width": (0.04, 0.08), "Transform.Position Y": -220.0},
        "4:6:3": {"Line Width": 0.04, "~Line Width": (0.04, 0.08), "Transform.Position Y": -220.0},
        "4:7:3": {"~Transform.Position Y": (-330.0, -120.0, 900), "Transform.Position Y": -120.0, "Scale": 0.1, "~Scale": (0.1, 0.12),
                  "why": "The hand comes down towards the label with the bass, and stops before contact."},
        "5:1:3": {"Color": "#1c5d62ff"}, "5:6:3": {"Color": "#1c5d62ff"},
        "4:1:5": {"text": "1 PLAYBACK - 2 BEATMATCH\n3 BABY SCRATCH - 4 CHIRP\n5 FLARE / ORBIT - 6 JUGGLE"},
    },
    "signal-lost": {
        **{k: {"~Gap": (120.0, 10.0)} for k in ("1:5:2", "1:6:3")},                                                # the magic eye closes on a strong signal
        "3:5:3": dict(buttons(2, "#7fd37fff", x=480, y=-200, shape="Circle", size=16, gap=320, feather=30.0), why="Two voices of the pool, chosen."),
        "5:7:3": dict(glow("#f4e9c8ff", 520, -220, 18.0), why="One lamp still on."),
        "1:4:3": screens("#ffb347ff", 40.0, 420, 210), "1:7:3": screens("#f4e9c8ff", 88.0, n=6, opacity=0.6), "2:1:2": screens("#ffb347ff", **CARD),
        "2:4:3": screens("#f4e9c8ff", **CARD), "2:7:3": nested("Hexagon", "#7fd37fff", 0.03, 60.0, x=430, y=-160), "2:8:2": screens("#7fd37fff", **CARD),
        "3:1:2": screens("#ffb347ff", **CARD),
        "3:3:2": {"Size": 0.9, "Line Width": 0.06, "~Line Width": (0.06, 0.12)}, "3:3:3": {"Transform.Position Y": -250.0, "~Gap": (120.0, 10.0)},
        "3:8:5": {"text": "WRITTEN - CAST\nPERFORMED - SCORED\nDRAWN - CUT\nON ONE MACHINE"},
        "4:1:2": screens("#ffb347ff", **NODE), "4:1:3": sockets_at(1, "#7fd37fff", IN), "4:1:4": sockets_at(3, "#ffb347ff", OUT),
        "4:2:2": screens("#ffb347ff", **NODE), "4:2:3": sockets_at(3, "#7fd37fff", IN), "4:2:4": sockets_at(2, "#ffb347ff", OUT),
        "4:3:2": screens("#ffb347ff", **NODE), "4:3:3": sockets_at(1, "#7fd37fff", IN), "4:3:4": sockets_at(1, "#ffb347ff", OUT),
        "4:4:2": screens("#ffb347ff", **NODE), "4:4:3": sockets_at(3, "#7fd37fff", IN), "4:4:4": sockets_at(2, "#ffb347ff", OUT),
        "4:5:2": screens("#ffb347ff", **NODE), "4:5:3": sockets_at(3, "#7fd37fff", IN), "4:5:4": sockets_at(1, "#ffb347ff", OUT),
        "4:6:2": screens("#ffb347ff", **NODE), "4:6:3": sockets_at(3, "#7fd37fff", IN), "4:6:4": sockets_at(3, "#ffb347ff", OUT),
        "4:7:2": screens("#ffb347ff", **NODE), "4:7:3": sockets_at(3, "#7fd37fff", IN), "4:7:4": sockets_at(1, "#ffb347ff", OUT),
        "4:8:2": screens("#7fd37fff", **NODE), "4:8:3": sockets_at(3, "#7fd37fff", IN), "4:8:4": sockets_at(1, "#ffb347ff", OUT),
    },
    "studio-one": {
        "1:1:2": dict(hours("#e9e1cfff"), name="Twelve Hours", why="The face of the studio clock."), "1:1:3": hands("#8a857aff", 8, 0),
        "1:2:3": dict(rings("#e9e1cfff", n=9, size=0.5, spacing=0.28, width=0.07), opacity=0.55),
        "1:4:2": at(rings("#8a857aff", n=2, size=1.15, spacing=0.22, width=0.17), 520, -215),
        "1:4:3": dict(at(rings("#e9e1cfff", n=2, size=0.5, spacing=0.22, width=0.15, gap=50.0, step=180.0), 520, -215), fft=swing("Rotation", -80.0, 80.0),
                      why="The glass jam jar turning in the pot, to and fro with the voices: the cylinder unscrewing."),
        "1:7:2": dict(frame("#8a857aff", 84.0, 62.0, 3.0, -165), why="The double-paned soundproof window."),
        "1:7:3": dict(buttons(4, "#d9a441ff", y=-215, shape="Circle", size=20, gap=330, ring=True), why="The board's round VU meters glowing behind the glass."),
        "1:1:5": {"Size": 0.8, "Style": "Bold"},
        "1:2:2": mic("#e9e1cfff", x=740), "1:3:2": mic("#e9e1cfff", 80.0), "1:3:3": {"Width": 0.02}, "1:3:5": {"Color": "#e9e1cfff"},
        "1:5:2": cube("#8a857aff"), "1:8:2": still(mic("#e9e1cfff", 90.0)),                    # nothing in front of it, so it does not react
        "2:2:2": dict(crowd(8), name="Crowd", why="A crowd in the dark, seen from behind."),
        "2:2:3": dict(buttons(6, "#e9e1cfff", y=-250, shape="Circle", size=11, gap=300, feather=140.0), name="Headlights", why="A row of car headlights over the heads of the crowd."),
        "2:4:3": rings("#e9e1cfff", n=3, size=0.8, spacing=0.3, width=0.13, gap=24.0, step=120.0),
        "2:6:2": {"Size": 0.3, "~Size": (0.25, 0.5), "Radius": 0.5},
        "3:1:2": dict(shade(buttons(2, "#ffffffff", y=-130, shape="Circle", size=36, gap=560, feather=6.0)), name="Two Homburgs", why="Two dark discs, one behind each man."),
        "3:1:3": dict(frame("#8a857aff", 80.0, 56.0, 3.0, -140), name="Black Sedan", why="The window of a black sedan at the curb, its edge catching the street light."),
        "3:4:3": at(rings("#8a857aff", n=2, size=0.4, spacing=0.3, width=0.12, gap=30.0, step=90.0), 560, -230),
        "3:3:2": {"Position": 0.5, "opacity": 1.0}, "3:3:3": card(IVORY, 38, 40),              # a red line on white only shows where the card is slit
        "3:6:2": {"Position": 0.5, "opacity": 1.0}, "3:6:3": card(IVORY, 72, 62),
        "3:7:2": mic("#e9e1cfff", 80.0),
        "3:8:2": hands("#8a857aff", 8, 41), "3:8:3": dict(hours("#e9e1cfff"), name="Twelve Hours", why="The face of the studio clock."),
        "4:1:2": dict(nested("Triangle", "#8a857aff", 0.0, 90.0, y=-120), opacity=0.9), "4:1:3": {"opacity": 0.5},
        "4:2:3": dict(buttons(5, "#b9b1a0ff", y=-270, shape="Triangle", size=13, gap=260, rows=2, vgap=190), why="Bombers close together, ready to attack."),
        "4:7:4": {"Color": "#c9c2b2ff", "Size": 0.05, "name": "Birds", "why": "Birds wheeling above."},
        "4:3:2": nested("Triangle", "#8a857aff", 0.0, 120.0), "4:7:3": nested("Triangle", "#8a857aff", 0.0, 110.0),
        "4:6:2": buttons(8, "#d9a441cc", y=-300, shape="Circle", size=6, gap=230, feather=60.0),
        "5:1:1": dict(solid("#cfc6b2ff"), effects=[fx("Transform", low("Scale W", 26.0, 40.0, release=900), Scale_W=30.0, Scale_H=100.0, Position_X=520.0)],
                      name="Doorway", why="The doors open and light falls in, wider with the bass."),
        "5:1:2": dict(shade(bars(4, "#ffffffff", 520, 190, 135, 92, 800, 1.1)), name="Uniforms", why="A wall of dark uniforms in the light of the door."),
        "5:1:3": at(hands("#e9e1cfff", 9, 0, 110.0), -520, -160),
        "5:3:2": dict(crowd(8), name="Press Corps", why="Reporters crowding the table."),
        "5:3:3": dict(mics("#e9e1cfff", 5), name="Battery Of Mics", why="Welles before a battery of microphones, unshaven."),
        "5:4:3": bar(IVORY, 0, 0, 1766, 518),
        "5:7:3": {"Size": 0.55, "Line Width": 0.08, "~Line Width": (0.08, 0.16), "Transform.Position X": 560.0, "Transform.Position Y": -230.0},
        # the page is slit like the others: red on white shows only through the slit
        "5:8:2": {"source": "Lines", "params": {"Fuzzyness": 0.0, "Amount": 1.0, "Width": 0.03, "Rotation": 0.0, "Position": 0.5, "Color": "#c41e1eff"}, "fft": {},
                  "effects": [], "opacity": 1.0, "name": "Already Red", "why": "Next week's script, already red-pencilled."},
        "5:8:3": dict(card(IVORY, 46, 46), name="Next Week's Script", why="A typed script page, ivory on charcoal."),
    },
    "dead-air": {
        "1:5:4": {"name": "Chart Paper", "why": "A still wash of chart paper, bright in the middle."}, "1:5:5": {"name": "Wow Stamp", "why": "The astronomer's note from the margin of the printout, across the middle."},
        "1:7:1": {"opacity": 0.45}, "2:7:4": dict(glow("#f4efe6ff", x=500, size=34.0), opacity=0.6, why="The sun behind the limb. It swells with the bass."),
        "4:3:3": {"Edge Detection.Multiplier": 1.0, "Edge Detection.Color": "#9fe3bfff", "opacity": 1.0},
        "5:1:4": dict(sweep("#ffe8a3ff", 0.4, 0.5, 0.1), why="The lamp of the lighthouse, turning."), "5:3:4": dict(sweep("#ffe8a3ff", 0.4, 0.45, 0.1), why="The lamp of the lighthouse, turning."),
        "5:5:4": dict(sweep("#ffe8a3ff", 0.4, 0.5, 0.16), why="The lamp of the lighthouse, turning, with a wider beam."),
        "5:7:4": dict(sweep("#ffe8a3ff", 0.25, 0.2, 0.3), why="The lamp seen through fog: wide, slow and faint."),
        "1:4:2": {}, "1:6:3": {"opacity": 0.4}, "1:6:4": {"Scale": 0.03}, "1:8:2": nested("Hexagon", "#e8e6dfff", 0.02),
        "2:3:1": {"Color 2": "#0f452aff"}, "2:3:2": {"opacity": 0.4}, "2:6:1": {"Color 2": "#185e3aff"}, "2:6:5": {"Color": "#e3a21aff"},
        "2:7:2": {"Amount": 4, "opacity": 0.6}, "3:2:3": {"opacity": 0.6}, "3:2:4": dict(glow("#f2b65aff"), opacity=0.6),
        "3:5:3": {"Grid": 20, "Size": 0.02, "~Size": (0.018, 0.026), "Distance": 0.5, "Radius": 0.8, "Fuzzyness": 0.3}, "3:5:4": dict(glow("#f2b65aff", y=60, size=22.0), opacity=0.4),
        "3:1:2": vesica("#6b4a2eff", "#2e1d10ff"), "3:2:2": rings("#6b4a2eff", "#2e1d10ff", 12, 0.6), "3:3:2": screens("#6b4a2eff", 100.0, opacity=0.45),
        # words that were lost on a bright ground, or stood off the middle
        "3:3:1": {"Color": "#7d5224ff"}, "3:3:3": {"Color 1": "#8fa79aff", "Color 2": "#8fa79a66", "opacity": 0.4}, "3:6:6": {"Type": "Radial"},
        "4:4:5": {"Position X": -31.0}, "5:1:5": {"Position X": -39.0},
        "3:5:2": polygon("#6b4a2eff", 6), "3:6:2": weave("#6b4a2eff"), "3:6:3": nested("Triangle", "#cfd6ccff", 0.0),
        "4:1:2": rings("#d8c9a8ff", n=10, size=0.7), "4:2:2": nested("Hexagon", "#d8c9a8ff", 0.04), "4:3:2": screens("#d8c9a8ff", 100.0, opacity=0.3),
        "4:4:2": nested("Hexagon", "#d8c9a8ff", 0.06), "4:5:2": nested("Pentagon", "#d8c9a8ff", -0.05),
    },
    "dew-line": {
        "1:3:2": {"Radial Cloner.Clones": 15.0}, "1:5:3": {"Transform.Position X": 740.0, "Transform.Position Y": 60.0},
        "1:7:4": {"opacity": 0.8, "Size": 0.014, "~Size": (0.014, 0.02), "Bloom.Amount": 0.2}, "2:1:3": {"Position Y": 0.5},
        **{k: {"Radial Cloner.End Radius": 1.0, "Radial Cloner.End Scale": 100.0} for k in ("2:7:3", "3:5:3", "3:7:3", "3:8:3")},
        "3:5:2": {"Rotation": 90.0}, "3:5:5": {"Size": 0.9, "AlignmentVertically": "Bottom", "Position Y": -80.0},
        "3:8:4": dict(beam("#c9a227ff", 60.0, 0.05, 0.4), why="The storyteller's beam, going round the web."),
        "4:1:3": dict(buttons(4, "#efe6d3ff", y=-120, shape="Circle", size=10, gap=104, rows=4, vgap=98, feather=20.0), why="Sixteen still eggs, held tight."),
        "5:1:4": dict(sweep("#ffcf5aff", 0.25, 0.3), why="The antenna goes round; dim, because the station is only idling."),
        "5:2:4": dict(sweep("#ffcf5aff", 0.4, 0.55), why="The antenna goes round at full strength."),
        "1:1:1": {"Waves": 2}, "1:1:2": {"Line Width": 0.04}, "1:1:3": {"Outline Color": "#d8d2c0ff"},
        "1:2:2": nested("Triangle", "#d8d2c0ff", 0.0, 80.0, edge=0.95, y=-130),
        "3:2:2": vesica("#c9a227ff", "#5e1c45ff"), "3:3:2": polygon("#c9a227ff", 6, 20, 0.02),
        "3:4:2": dict(nested("Hexagon", "#c9a227ff", 0.03, 120.0)),
        "3:6:2": rings("#c9a227ff", "#5e1c45ff", 8, 0.7, width=0.2), "3:7:2": rings("#c9a227ff", "#5e1c45ff", 12, 0.8, 0.4, 0.15, 60.0, 30.0),
        "4:2:1": {"opacity": 0.4}, "4:3:1": {"opacity": 0.35}, "4:3:2": {"opacity": 0.6}, "3:8:6": {"Type": "Radial"},              # grounds that leave the words alone
        "4:8:2": {"Amount": 60.0, "Width": 0.02, "Fuzzyness": 0.25, "~Fuzzyness": (0.15, 0.45), "opacity": 0.5},
        "4:6:4": {"Size": 0.8, "Spacing": 0.35, "Gap": 230.0, "Rotation Step": 47.0},
        "5:6:2": rings("#35e08aff", "#f2f6ffff", 24, 0.5, 0.3, 0.08),
    },
    "ecdysis": {
        "3:5:2": vesica("#4cf2f5ff", "#12b5baff"), "4:2:2": sockets("#8a3dffff", "#3c1fa3ff"),
        "2:3:3": {"Color": "#e85414ff", "opacity": 0.4},
        "4:3:5": {"Alignment": "Left", "Line Width": 1880.0, "Position X": 80.0},
        # the wing lies folded and opens: BODY draws its veins on the very same wing, the mids unfold it, the bass beats it
        "5:1:2": {"Layout": 0.12, "Unfurl": 0.16, "Branches": 0.45, "Scale": 0.42}, "5:2:2": {"Layout": 0.2, "Unfurl": 0.52, "Branches": 0.6, "Scale": 0.46},
        "5:3:1": {"~Unfurl": (0.45, 1.0, 900, "mid")}, "5:5:2": {"Layout": 0.52, "Unfurl": 0.95, "Branches": 0.75, "Scale": 0.45},
        "5:8:1": {"~Unfurl": (0.72, 1.0, 500)},
        **{k: {"~Dither": None, "Dither": 0.0, "Transform.Scale": 100.0, "~Transform.Scale": (100.0, 170.0, 500, "high")} for k in ("1:2:4", "2:8:4", "3:2:4", "4:5:4")},
        "5:1:3": {"Amount": 1.0, "Width": 0.02, "~Width": (0.02, 0.2, 500), "Fuzzyness": 0.6, "opacity": 0.5},         # one crack, not fourteen bars
        "2:6:4": {"Amount": 9.0, "Width": 0.05, "~Width": (0.03, 0.12), "opacity": 0.4},                           # pale hatching over a whole scene is only grey
        "3:5:3": {"opacity": 0.7}, "3:6:4": {"Color": "#12b5baff", "Width": 0.04, "~Width": (0.02, 0.12)},
        "3:7:3": {"Amount": 12.0, "Width": 0.04, "~Width": (0.02, 0.1)}, "4:2:4": {"Color": "#eb3ca2ff", "Width": 0.02, "~Width": (0.01, 0.05)},
        **{k + ":6": {"Type": "Radial"} for k in ("1:4", "1:7", "2:3", "2:6", "3:2", "3:8", "4:1", "4:6", "5:4", "5:6")},   # Angular has a hard edge at three o'clock
    },
    "path-dependence": {
        "1:8:1": {"opacity": 1.0, "Light": 0.5, "Path Relief.Edge": 0.45}, "2:3:1": {"Depth": 0.5},              # Edge 1.0 leaves only thin lines on black
        "1:8:5": {"text": "LINES OF\nEQUAL HEIGHT"}, "2:1:5": {"text": "THE NEAREST\nPOINT WINS"}, "4:8:5": {"text": "IT CANNOT\nBE REWOUND"},   # clear of the small scope
        **{"%d:3:3" % d: EDGE for d in range(1, 6)},                                                   # the square lens reads as a pane of glass
        "3:3:3": dict(EDGE, Zoom=0.34),       # at 0.6 the lens looked at one grey spot
    },
    # The crossfader keeps the brighter of its two sides, colour by colour, so a pale line at a third of its strength came out
    # grey. Every light has its deck's own bright colour now, a thinner line and no square edge.
    "night-shift": dict({k + ":4": dict(look, Color=GLOW[int(k[0]) - 1], opacity=0.6) for cells, look in (
        ("1:2 2:6 2:7 3:2 4:4 5:2 5:4", {"Width": 0.04, "round": True}), ("1:1 1:4 2:2 2:8 3:4 4:3 4:5 5:1 5:7", {"Line Width": 0.03}),
        ("1:3 2:4 3:3", {"round": True}), ("1:8 2:3 3:1 3:7", {"Line Width": 0.3})) for k in cells.split()},
        **{"5:6:4": {"Color 1": "#b4e533ff", "Line Width": 0.03}}),
    "open-house": {"5:1:2": {"opacity": 0.15}},                                                        # louvres wider than the windows
}


def _params(clip, key, value, fft):
    """Where "Effect.Param" lives: that effect, added at the end if the clip does not have it."""
    if "." not in key:
        return clip["params"], clip.setdefault("fft", {}), key
    name, param = key.split(".", 1)
    same = [e for e in clip["effects"] if e["effect"] == name]
    hit = next((e for e in same if param in e["params"]), same[0] if same else None)
    if hit is None:
        hit = fx(name)
        clip["effects"].append(hit)
    return hit["params"], hit.setdefault("fft", {}), param


def change(clip, fix):
    if "source" in fix:                                    # a whole new picture; the clip keeps its place, name and strength
        clip.update({"source": fix["source"], "params": dict(fix["params"]), "fft": dict(fix["fft"]), "effects": [dict(e) for e in fix["effects"]]})
        clip["opacity"] = fix.get("opacity", 1.0 if clip.get("opacity") is None else clip["opacity"])
        clip.update({k: fix[k] for k in ("name", "why", "blend") if k in fix})
        return
    for key, value in fix.items():
        if key in ("opacity", "name", "why"):
            clip[key] = value
        elif key == "text":
            clip["params"]["Text"] = value
        elif key == "round":
            chain = [e for e in clip["effects"] if e["effect"] != "Shape Mask"]
            chain.insert(next(i for i, e in enumerate(chain) if e["effect"] == "Transform"),
                         fx("Shape Mask", Shape="Circle", Scale=90.0, Rotation=0.0, Feather=60.0))
            clip["effects"] = chain
        elif key.startswith("-"):
            clip["effects"] = [e for e in clip["effects"] if e["effect"] != key[1:]]
        elif key.startswith("~"):
            _, fft, param = _params(clip, key[1:], value, True)
            if value is None:
                fft.pop(param, None)
                continue
            fft[param] = dict(fft.get(param) or low(param, *value[:2])[param], floor=value[0], ceiling=value[1])
            fft[param].update(zip(("release", "band"), value[2:]))
        else:
            params, _, param = _params(clip, key, value, False)
            params[param] = value


def one_upright(clip):
    """Lines repeats its picture every 1080 pixels, so a single upright line shows up twice. Enlarged to 178 % the second one is
    outside the picture."""
    p = clip["params"]
    if clip["source"] != "Lines" or p.get("Amount") != 1 or abs(p.get("Rotation", 0.0)) != 90.0:
        return
    t = next((e for e in clip["effects"] if e["effect"] == "Transform" and "Scale" in e["params"]), None)
    if t is None:
        t = fx("Transform", low("Scale", 100.0, 104.0), Scale=100.0)
        clip["effects"].append(t)
    if t["params"]["Scale"] < 178.0:
        p["Width"] = round(p["Width"] / 1.78, 4)
        t["params"]["Scale"], t["fft"] = 178.0, low("Scale", 178.0, 185.0)
        if "Width" in clip.get("fft", {}):
            clip["fft"]["Width"].update(floor=round(clip["fft"]["Width"]["floor"] / 1.78, 4), ceiling=round(clip["fft"]["Width"]["ceiling"] / 1.78, 4))


FINE = ("ecdysis", "night-shift", "path-dependence", "open-house")      # packs that chose their fine lines on purpose


def visible_rings(clip):
    """Rings of one or two pixels do not show on a wall. They are drawn a third of their distance thick, a single one 14 pixels."""
    p = clip["params"]
    if clip["source"] != "Rings" or clip["layer"] not in (2, 3, 4) or p.get("Style", "Stroke") != "Stroke":
        return
    width = 0.06 if p.get("Num Rings", 1) < 2 else round(min(0.35 * p.get("Spacing", 0.12), 0.12), 3)
    if p.get("Line Width", 0.1) < width:
        p["Line Width"] = width
        if "Line Width" in clip.get("fft", {}):
            clip["fft"]["Line Width"].update(floor=width, ceiling=round(width * 2.2, 3))


STRIP, NARROW = 190.0, 130.0                       # pixels at the edge that belong to the sound line; NARROW where captions stand at both edges


def clear_line(clips):
    """One sound line for the whole deck, in a strip along the top or the bottom that no caption of the deck enters: SCOPE does not
    follow the scenes, so the line of scene 1 runs through all eight. Sine Wave swings 750 pixels and is 1080 pixels thick per 1.0."""
    lines = [c for c in clips if c["layer"] == 8 and c["source"] == "Sine Wave" and not c["effects"]]
    words = [c["params"] for c in clips if c["layer"] == 5 and c["source"] == "Text Block" and c["params"].get("Text")]
    if not lines or not words:
        return
    top, bottom = min(typeset.span(p)[0] for p in words), 1080.0 - max(typeset.span(p)[1] for p in words)
    for p in words if max(top, bottom) < NARROW else []:              # make room: the captions at that edge move inwards
        a, b = typeset.span(p)
        p["Position Y"] = round(p.get("Position Y", 0.0) + (max(0.0, NARROW - a) if top >= bottom else -max(0.0, NARROW - 1080.0 + b)), 1)
    half = min(max(top, bottom, NARROW) - 10.0, STRIP) / 2.0
    side = ("bottom", "top") if top >= bottom else ("top", "bottom")
    thin, thick = round(half * 0.2 / 1080.0, 4), round(half * 0.4 / 1080.0, 4)
    swing = (half * 0.8 - 3.0) / 750.0
    for clip in lines:
        p, fft = clip["params"], clip["fft"]
        p.update({"Waves": 1, "Direction": "Horizontal", "Position": round(1.0 - half / 1080.0 if top >= bottom else half / 1080.0, 4), "Line Width": thin, "Amplitude": round(swing / 5.0, 4)})
        clip["why"] = clip.get("why", "").replace("along the " + side[0], "along the " + side[1])
        fft["Amplitude"] = dict(fft.get("Amplitude") or low("Amplitude", 0, 1)["Amplitude"], floor=round(swing / 5.0, 4), ceiling=round(swing, 4))
        fft["Line Width"] = dict(fft.get("Line Width") or low("Line Width", 0, 1)["Line Width"], floor=thin, ceiling=thick)


FAINT = ("the-manual", "the-surface", "the-mixers", "the-mixers-still", "library-hand", "signal-lost", "studio-one")     # packs whose LIGHT clips were too faint to see
LAMPS = {"LED Glow": "A soft light on the part in play. It swells with the bass.",
         "Searchlight": "A round light that wanders over the picture, wider with the bass.",
         "Sweep Light": "A slow hand of light turning round the middle, with a tail behind it."}


PLAIN = (*LAMPS, "Highlight", "Blank", "Dial Glow")        # names that say nothing about the scene


LAMP_TONE = {"signal-lost": "#ffb347", "studio-one": "#d9a441", "library-hand": "#f2792b"}
DARK = {"signal-lost": ("2:6",), "studio-one": ("1:8", "2:7")}       # a held breath, dead air, the lost field: no lamp


def lamps(deck, still=(), tone="#4a8fe7"):
    """LIGHT that can be seen, but none in the scenes `still`. `tone` is its colour where the clip has none. Where FIGURE shows one thing in one place, that thing glows. Full pictures get a turning hand of
    light in every other scene. The rest, and words, get a wandering lamp, dimmer over a drawing."""
    for clip in deck["clips"]:
        if clip["layer"] != 4:
            continue
        if clip["column"] in still:
            clip.update({"source": "Blank", "params": {"Black BG": False}, "fft": {}, "effects": [], "opacity": 1.0, "name": "No Lamp", "why": "No light, on purpose: nothing moves here."})
            continue
        weak = clip.get("opacity") is not None and clip["opacity"] < 0.25
        click = clip["name"].startswith("Locked Groove")       # one and the same tick on 34 of the 40 scenes
        if clip["source"] == "Stroboscope" and weak and not click:
            clip["opacity"] = 0.3
        if not (click or clip["source"] == "Blank" or clip["source"] == "Gradient" and weak or clip["why"] in LAMPS.values()):
            continue
        figure = next(c for c in deck["clips"] if c["layer"] == 3 and c["column"] == clip["column"])
        colour = (clip["params"].get("Color 1") or clip["params"].get("Color") or tone)[:7] + "ff"
        if colour == "#4a8fe7ff":                              # the plain blue of an empty clip
            colour = tone[:7] + "ff"
        last = next((e["params"] for e in reversed(figure.get("effects") or []) if e["effect"] == "Transform"), {})
        x, y = last.get("Position X") or 0.0, last.get("Position Y") or 0.0
        if figure["source"] == "3Dster":
            x, y = 1920.0 * (figure["params"].get("Move X", 0.5) - 0.5), 1080.0 * (0.5 - figure["params"].get("Move Y", 0.5))
        if (x or y) and figure["source"] != "Path Picture":
            new, name = dict(glow(colour, round(x, 1), round(y, 1), 44.0), opacity=0.5), "LED Glow"
        elif clip["column"] % 2 and figure["source"] in ("Lines", "Shaper", "Checkered", "Rings", "Sine Wave"):
            new, name = sweep(colour, 0.25 if clip["column"] % 4 == 1 else -0.25, 0.45), "Sweep Light"
        else:
            new, name = dict(solid(colour), opacity=0.45 if figure["source"] == "Path Picture" else 0.7, effects=[fx("SearchLight", low("Size", 0.4, 0.6), Size=0.4, Blur=0.6, Frequency=0.2, Invert=False)]), "Searchlight"
        clip.update({k: new[k] for k in ("source", "params", "fft", "effects", "opacity")}, why=LAMPS[name])
        if click or clip["name"] in PLAIN:
            clip["name"] = name
        clip.pop("blend", None)


RINGS = {"Shape Aura": "Ring Aura", "Spectrum Ring": "Ring Aura"}


def no_leak(clip):
    """Avenue 7.29.0 never gives back the graphics memory of a "Spectral Shape" clip (about 31 MB each time one is started)."""
    if clip["source"] == "Rings" and clip["params"].get("Num Rings") == 6.0 and clip["params"].get("Size") == 1.05:
        clip["params"].update(Style="Fill", **{"Line Width": 0.025 if clip["layer"] == 6 else 0.06})
    if clip["source"] == "Spectral Shape":
        p = clip["params"]
        clip.update(ring_aura(p["Color 1"], p["Color 2"]), name=RINGS.get(clip["name"], clip["name"]))
        no_leak(clip)
        if clip["layer"] == 6:
            clip["why"] = ("Spectral pass: " if clip["why"].startswith("Spectral pass") else "") + "thin rings in the scene's colours; the bass widens them, the mids close them."


def apply(slug, decks):
    level = RULES.get(slug, {}).get("caption level", 0.5)
    for key, fix in FIXES.get(slug, {}).items():
        deck, column, layer = map(int, key.split(":"))
        clips = [c for c in decks[deck - 1]["clips"] if c["layer"] == layer and c["column"] == column]
        assert len(clips) == 1, (slug, key)
        change(clips[0], fix)
    for deck in decks:
        for clip in deck["clips"]:
            no_leak(clip)
            one_upright(clip)
            if slug not in FINE:
                visible_rings(clip)
            if clip["layer"] == 5:
                readable(clip, level)
                if clip["source"] == "Text Block" and clip["params"].get("Text"):
                    typeset.set_caption(clip["params"])
            elif clip["source"] in TEXTS:
                bold(clip["params"])
            if clip["layer"] == 6 and str(clip["source"]).startswith("Spectral"):
                clip["blend"] = "Screen"                   # these four paint on black; Overlay would darken the whole scene with it
        clear_line(deck["clips"])
    from . import exhibits
    exhibits.apply(slug, decks)
    if slug in FAINT:
        for n, deck in enumerate(decks, 1):
            lamps(deck, [int(k[2:]) for k in DARK.get(slug, ()) if k.startswith("%d:" % n)], LAMP_TONE.get(slug, "#4a8fe7"))


def run(slug):
    path = os.path.join(PACKS, slug, "decks.json")
    raw = open(path, encoding="utf-8", newline="").read()
    data = json.loads(raw)
    apply(slug, data["decks"] if isinstance(data, dict) else data)
    text = json.dumps(data, indent=1, ensure_ascii=False) + ("\n" if raw.endswith("\n") else "")
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text.replace("\n", "\r\n") if "\r\n" in raw else text)
    print("%s: %d scenes corrected" % (slug, len({k.rsplit(":", 1)[0] for k in FIXES.get(slug, {})})))


if __name__ == "__main__":
    for s in sys.argv[1:] or sys.exit(__doc__):
        run(s)
