#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
exhibits.py - the real things in the scenes: 3D models and researched drawings, each in a place where no word covers it.

    python -m resolume_build.exhibits measure          # renders every pose once and writes models/sizes.json
    python -m resolume_build.exhibits measure library-hand

scene_fixes.apply runs it last, so graphics_pass and scene_fixes put the exhibits in by themselves.

An OBJECT scene shows a model from models/ with our own effect "3Dster FX" on the BED clip: solid, lit by the pattern behind it,
moved by the music. FIGURE shows the same model in the same place as lines, points or light, and the bass throws it outwards. BED is on
side A of the crossfader and FIGURE on side B, so the crossfader turns the thing into its drawing. BODY keeps its picture and
leaves room for the thing.

A DRAWING scene shows a schematic from schematics/ with "Path Picture" on FIGURE, over a dark sheet on BODY. Light runs through its
lines with the bass.

SHOW[pack]["deck:column"] is what one of the two functions returns. seat() finds the place: the largest size at which the
model or drawing touches neither the caption nor the sound line, near the place that balances the caption.
"""
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

from . import typeset
from .graphics_pass import ROOT, fx, low
from .preset_patch import BETA, IN_KIT, PACKS

SIZES = os.path.join(os.path.dirname(BETA) if IN_KIT else ROOT, "models", "sizes.json")
W, H = 1920.0, 1080.0
MOST, LEAST = 0.62, 0.17                        # Size of a model; 0.5 is 82 % of the picture's height
CAPTION = 0.72                                  # Size of a caption that shares the picture with a drawing: capitals 6 % of the height
MODEL, ONTO, PICTURE = "3Dster", "3Dster FX", "Path Picture"


def band(name, param, floor, ceiling, release=500):
    return {param: {"band": name, "gain": 8.0, "release": release, "floor": round(floor, 3), "ceiling": round(ceiling, 3)}}


VERBS = {                                       # what the music does to the model: verb -> (parameters, links), from its Turn t
    "sway": lambda t: ({}, band("mid", "Turn", t - 0.06, t + 0.06, 900)),
    "burst": lambda t: ({}, low("Explode", 0.0, 0.2)),
    "crack": lambda t: ({"Shards": 0.35}, low("Explode", 0.0, 0.16)),
    "slice": lambda t: ({}, band("mid", "Split", 0.0, 0.5, 700)),
    "wring": lambda t: ({}, band("mid", "Twist", 0.5, 0.62, 700)),
    "ripple": lambda t: ({}, low("Ripple", 0.0, 0.45)),
    "scan": lambda t: ({}, band("mid", "Scan", 0.12, 0.9, 900)),
    "shine": lambda t: ({}, low("Glow", 0.25, 0.75)),
    "flicker": lambda t: ({}, band("high", "Glow", 0.3, 0.7, 400)),
    "spin": lambda t: ({"Spin": 0.56}, {}),
    "still": lambda t: ({}, {}),
}


def thing(file, verbs="sway", ghost="Blueprint", x=None, name=None, count=1, turn=0.58, tilt=0.53, body="hole", size=MOST, why=None, leap="burst", **more):
    """A model. verbs: names from VERBS. ghost: its Look on FIGURE, or None to keep FIGURE as it is. x: where it would like to stand, in
    pixels from the middle; None balances the caption. body: "hole" keeps BODY and cuts a soft hole for the model, "keep" leaves
    BODY alone, "dark" empties it. leap: "burst" throws the ghost far apart on the bass, "close" keeps it beside a caption. more: any other control of 3Dster, with _ for a space."""
    p = {"File": file + ".glb", "Turn": turn, "Tilt": tilt, "Spin": 0.5, "Light": 0.35, "Music": 0.0}  # Music off: Drive is linked to the bass
    if count > 1:
        p["Copies"] = round(((count - 1) / 39.0) ** (1 / 1.6), 4)
    p.update({k.replace("_", " "): v for k, v in more.items()})
    links = low("Drive", 0.0, 1.0, release=350)
    for verb in verbs.split():
        fixed, moved = VERBS[verb](turn)
        p.update({k: v for k, v in fixed.items() if k.replace(" ", "_") not in more})
        links.update(moved)
    if "deaf" in p:
        links = {}
        p.pop("deaf")
    return {"kind": "thing", "params": p, "fft": links, "ghost": ghost, "leap": leap, "x": x, "name": name, "body": body, "size": size, "why": why}


def drawing(file, name=None, size=0.5, why=None, second=None, text=None):
    """A schematic, as large as the caption lets it be. second: (file, name, why) of a sheet for LIGHT that fits on the first one.
    text: a new caption, where the drawing itself now says what the old one said."""
    return {"kind": "drawing", "file": file + ".png", "name": name, "size": size, "why": why, "second": second, "text": text}


def node(file, name, text, inputs, outputs, then="They run on to the next node."):
    return drawing(file, name, 0.5, "The node as it stands in the workflow: its box, a picture of its job, its inputs on the left (%s) and its outputs on the right." % inputs,
                   (file + "_out.png", "Outputs", "The wires that leave the node on the right: %s. %s" % (outputs, then)), text)


WALL = dict(turn=0.6, tilt=0.66, Array="Grid", Spread=0.5, Echo=0.8)
FLAT = dict(turn=0.6, tilt=0.64)                 # a record seen from above
RPM33, RPM45, BACK33 = 0.8727, 0.933, 0.1273     # Spin for exactly 33 1/3 and 45 turns a minute, with Drive at 0
LAMPLIGHT = 0.11                                 # the hue of Studio One's desk lamp; red is kept for the pencil

SHOW = {
    "library-hand": {
        "1:1": thing("recordhand", "sway shine", name="Hand On Record"),
        "1:3": thing("record", "ripple", "Points", count=12, name="150 LPs", **WALL),
        "1:7": drawing("robot_hand", "Research Hand", text="PERFORMANCE != COMPLETE AUTONOMY"),
        "2:1": thing("mixer", "sway", name="Crank On Fader", tilt=0.6),
        "2:3": thing("record45", "spin", "Points", body="halo", name="7-Inch", **FLAT),
        "2:5": thing("robothand", "sway slice", name="Hand Swings", turn=0.55),
        "2:6": drawing("robot_jukebox", "Robot Jukebox", why="The proposed machine cut open from the side: the library at the back, two cameras in the middle, the deck in front. Light runs the way a record goes.",
                       text="LAYOUT B: A RAIL (PROPOSED)"),
        "2:7": thing("recordhand", "sway scan", "Hologram", name="Verified Grip", turn=0.42),
        "3:1": thing("record", "scan spin", body="halo", name="Copy And Side", **FLAT),
        "3:3": thing("magnifier", "sway", name="Label Under Lens"),
        "3:5": thing("padlock", "sway", "Wire", count=3, name="Three Locks", Array="Row", Echo=0.7),
        "3:6": thing("robothand", "wring", "Hologram", name="Hand Stays Up", turn=0.5),
        "4:3": thing("turntable", "sway", name="Thrift Turntable", tilt=0.62),
        "4:4": thing("hourglass", "sway", name="Fifteen Minutes"),
        "4:5": thing("record", "ripple", "Points", body="halo", count=6, name="Misfiled Disc", **WALL),
        "4:6": thing("turntable", "sway", body="halo", name="Two Decks", count=2, Array="Row", tilt=0.62, Echo=0.6),
        "4:7": thing("mixer", "sway burst", body="halo", name="Cut Bench", tilt=0.6),
        "5:1": thing("turntable", "sway shine", name="SL-1210 At 33", tilt=0.64, turn=0.56),
        "5:4": drawing("turntable", "Arm And Platter", text="TONEARM 230 mm - OVERHANG 15 mm"),
        "5:5": thing("record", "wring", "Points", name="Slip", Spin=BACK33, Hue=0.065, **FLAT),
        "5:6": thing("record45", "shine", "Points", name="45 RPM", Spin=RPM45, **FLAT),
        "5:7": thing("record", "shine", "Points", name="Reverse", Spin=BACK33, **FLAT),
    },
    "signal-lost": {
        "1:1": thing("radio", "sway shine", name="Table Radio"),
        "1:2": drawing("superhet", "Superhet Receiver", text="[TUNING] 540 - 1600 KC"),
        "1:3": drawing("transmitter", "Transmitter", text="SIGNAL LOST 1230 KC"),
        "1:4": thing("typewriter", "sway", name="Headline Machine", tilt=0.6),
        "1:5": thing("record", "spin shine", "Points", name="Theme Record", **FLAT),
        "1:6": thing("mic", "sway", name="Announcer"),
        "1:8": thing("mast", "sway shine", "Points", name="Station Mast"),
        "2:1": thing("writinghand", "sway", name="Writing Hand", turn=0.66),
        "2:2": thing("spies", "sway", "Points", name="Two Characters", Light=0.45),
        "2:4": drawing("projector", "Film Projector", text="A FILM LAB, AFTER HOURS"),
        "2:8": thing("padlock", "sway", "Wire", name="Ledger Lock", Look="Chrome"),
        "3:1": drawing("pin_lock", "Cast Lock", why="A pin tumbler lock with its key in it, cut open from the side. Light runs through its lines, brighter with the bass.",
                       text="ONE VOICE, THE WHOLE EPISODE"),
        "3:3": thing("satellite", "sway", body="halo", name="From Tomorrow", tilt=0.58),
        "3:4": thing("globe", "spin", "Wire", name="Eight Languages"),
        "3:7": thing("hourglass", "sway wring", name="How Long"),
        "4:1": node("node_writer", "ScriptWriter", "WRITES THE PLAY", "gate_in", "script_text, script_json, news_used"),
        "4:2": node("node_freeze", "FreezeCascade", "FREEZES THE LEDGER", "script_text, script_json, news_used", "script_json, v2_ledger_json"),
        "4:3": node("node_cast", "CastLock", "ONE VOICE PER NAME", "script_json", "ledger_json"),
        "4:4": node("node_voices", "Voices", "SPEAKS EVERY LINE", "script_json, ledger_json, gate_in", "character_audio, done"),
        "4:5": node("node_sequencer", "SceneSequencer", "PUTS THEM IN ORDER", "tts_audio_clips, announcer_audio_clips, script_json", "scene_audio"),
        "4:6": node("node_assembler", "Assembler", "ADDS THE MUSIC", "scene_audio, music_cue_audio, video_policy_json", "episode_audio, output_path, audio_done"),
        "4:7": node("node_render", "RenderBatch", "MAKES THE PICTURES", "patched_ledger_json, master_audio_path, image_done", "clip_manifest_json"),
        "4:8": node("node_mux", "MasterAudioMux", "THE SHOW IS READY", "silent_video_path, master_audio_path, audio_done", "EPISODE.MP4", "This is the finished show."),
        "5:1": thing("projector", "sway shine", name="Film Lab Projector"),
        "5:5": thing("filmreel", "sway", "Points", body="halo", count=3, name="Reel By Reel", Array="Row", Echo=0.8),
        "5:8": thing("radio", "sway", "Points", name="Good Night", Light=0.55),
    },
    "studio-one": {
        "1:1": thing("clock_800", "sway", name="Studio Clock", x=620, size=0.42, leap="close"),
        "1:2": thing("mic", "sway", name="Center Mic", body="dark"),
        "1:3": drawing("ribbon_microphone", "Ribbon Microphone", text="RCA 44-BX - FIGURE-8 - 8.5 LB"),
        "1:8": thing("mic", "still", None, name="Silent Mic", body="dark", Look="Clay", Glow=0.0, Bright=0.18, Light=0.62, deaf=1),
        "3:1": thing("spies", "sway", "Wire", name="Two Homburgs", Light=0.62, Hue=LAMPLIGHT),
        "3:4": thing("key", "sway", "Wire", name="Ring Of Keys", Hue=LAMPLIGHT),
        "3:7": thing("mic", "sway scan", name="Doyle's Mic", turn=0.42, body="dark", Hue=LAMPLIGHT),
        "3:8": thing("clock_841", "still", "Points", name="8:41 PM", turn=0.53, Hue=LAMPLIGHT),
        "4:2": thing("bomber", "sway", "Wire", size=0.36, leap="close", count=7, name="Bomber Formation", Array="Swarm", turn=0.62, tilt=0.58, Echo=0.7),
        "4:3": thing("bomber", "sway", "Blueprint", name="Diving", turn=0.66, tilt=0.6, Roll=0.56),
        "4:4": thing("skyscraper", "sway", "Wire", name="Broadcasting Bldg", tilt=0.52),
        "5:1": thing("clock_900", "sway", name="9:00 PM", leap="close"),
        "5:3": thing("mic", "sway", "Points", count=9, name="Battery Of Mics", Array="Ring", Echo=0.8),
        "5:5": drawing("radio_network", "Radio Network", text="C.E. HOOPER: ~2% OF THE AUDIENCE"),
        "5:7": thing("record", "sway", "Points", name="Disc A", Spin=RPM33, **FLAT),
        "5:8": thing("radio", "sway shine", name="Next Week"),
    },
    "the-mixers": {
        "1:1": thing("controller", "sway", name="APC40", tilt=0.64),
        "1:4": thing("knob", "sway", "Wire", count=8, name="Knob Row", Array="Row", Echo=0.9, tilt=0.6),
        "2:2": drawing("video_mixer", "Video Mixer", text="4 x COMPOSITE IN"),
        "3:7": thing("joystick", "sway", name="Joystick PIP", tilt=0.58),
        "4:4": thing("television", "sway", "Wire", count=4, name="All Four Live", Array="Row", Echo=0.6),
        "4:5": thing("projector", "sway flicker", name="Old Movie"),
        "4:8": thing("tvcamera", "sway", name="Dance Floor Camera"),
        "5:4": drawing("vhs_drum", "Helical Scan", text="DA-4 HEADS - 400 LINES"),
        "6:3": drawing("picture_tube", "Picture Tube", text="COMPOSITE: 1 PICTURE"),
    },
    "the-surface": {
        "3:1": thing("knob", "sway", "Wire", count=8, name="Eight Knobs", Array="Row", Echo=0.9, tilt=0.6),
        "4:1": drawing("midi_circuit", "Current Loop", text="DIN-5 - OPTO-ISOLATED IN",
                       why="Both ends of a MIDI cable, after the MIDI 1.0 specification. The light runs out through pin 4 and back through pin 5."),
        "4:2": drawing("midi_bytes", "Three Bytes", text="ONE KEY: UNDER 1 MILLISECOND",
                       why="A Note On as the cable carries it, bit by bit, and its first byte large. The light runs along the signal."),
        "4:6": thing("controller", "sway burst", name="The Controller", tilt=0.64),
        "5:2": thing("television", "sway", "Wire", count=4, name="Quad Preview", Array="Row", Echo=0.6),
        "5:7": thing("television", "sway", name="Colour Set"),
    },
    "the-manual": {
        "1:8": drawing("render_chain", "Render Chain", text="GROUPS SIT BETWEEN LAYER AND COMP",
                       why="Three clips on their way to the screen: effects, layer, blend, composition. The light runs with the pictures."),
        "3:4": drawing("hearing", "External FFT", text="EXTERNAL FFT - INPUT: CABLE OUTPUT",
                       why="How a parameter hears music: one band of the spectrum, made stronger, turns a knob between two ends."),
        "5:1": thing("mic", "sway", name="Audio In"),
        "5:2": thing("controller", "sway", name="In And Out", tilt=0.64),
        "5:5": thing("television", "sway", name="Output"),
    },
    "dead-air": {
        "1:7": drawing("satellite", "The Lost Carrier", size=0.39),
        "2:1": thing("rocket", "sway shine", name="Go For TLI", Light=0.5, body="dark"),
        "3:1": thing("candle", "flicker", "Points", name="Lamp Down", Light=0.6),
        "3:5": thing("crystal", "sway", "Hologram", name="Crystal", Light=0.35, Bright=0.38),
        "4:4": thing("key", "sway", "Wire", name="Do Not Open", Gel=0.5, Hue=0.02),
        "4:7": thing("candle", "flicker", "Points", name="Going Out", Light=0.65),
        "5:1": thing("radio", "sway", name="Long Wave", Light=0.55),
        "5:4": thing("ship", "sway", "Wire", name="Dogger, Fisher", Light=0.5),
        "5:5": thing("lighthouse", "sway shine", "Points", name="Lighthouse", Light=0.5),
        "5:7": drawing("lighthouse_lens", "Lighthouse Lens"),
    },
    "dew-line": {
        "1:2": thing("spider", "sway", "Wire", name="Spider At Y", turn=0.6, tilt=0.62, size=0.34),
        "1:4": thing("spider", "sway", "Points", name="Spider At Hub", turn=0.6, tilt=0.66, size=0.4),
        "1:6": thing("spider", "sway ripple", "Blueprint", name="Spider Home", turn=0.45, tilt=0.6, size=0.45),
        "1:7": drawing("orb_web", "Orb Web"),
        "2:7": thing("spider", "wring sway", "Wire", leap="close", name="Rotate And Wrap", turn=0.6, tilt=0.62),
        "4:4": thing("spider", "sway", "Hologram", name="Still Soft", Look="Pearl", turn=0.6, tilt=0.62),
        "5:1": drawing("radar_station", "Station Plan"),
        "5:2": thing("radome", "sway", "Wire", name="Station 7", tilt=0.56),
        "5:4": thing("spider", "sway", "Points", name="Maman", Look="Chrome", turn=0.56, tilt=0.53),
    },
}
SHOW["the-mixers-still"] = SHOW["the-mixers"]


# ---- places ------------------------------------------------------------------
def pose(params):
    """What decides a model's outline, as the text sizes.json is keyed by."""
    keep = ("File", "Tilt", "Roll", "Copies", "Array", "Spread", "Lens")
    return " ".join("%s=%s" % (k, params[k]) for k in keep if k in params)


def turns(show):
    """The turns the outline is measured at: three of a sway, eight of a full turn."""
    t, move = show["params"]["Turn"], show["fft"].get("Turn")
    if show["params"]["Spin"] != 0.5:
        return [round(i / 8.0, 3) for i in range(8)]
    return [move["floor"], t, move["ceiling"]] if move else [t]


def outline(show, sizes):
    """(left, top, right, bottom) of the model at Size 0.5, in pixels from the middle of the picture. A beat makes it a little larger."""
    boxes = [sizes["%s Turn=%s" % (pose(show["params"]), t)] for t in turns(show)]
    return [f(b[i] for b in boxes) * 1.1 for i, f in enumerate((min, min, max, max))]


def taken(clips, column):
    """(rectangles of the scene's words, depth of the sound line's strip at the top, and at the bottom)."""
    words, top, bottom = [], 0.0, 0.0
    for c in clips:
        p = c["params"]
        if c["layer"] == 5 and c["column"] == column and c["source"] == "Text Block" and p.get("Text"):
            words += typeset.boxes(p)
        if c["layer"] == 8 and c["source"] == "Sine Wave" and not c["effects"]:
            deep = 2 * min(1.0 - p["Position"], p["Position"]) * H
            top, bottom = (max(top, deep), bottom) if p["Position"] > 0.5 else (top, max(bottom, deep))
    return words, top, bottom


def seat(box, rooms, x=None, most=MOST, share=0.15, line=0.3):
    """(Size, x, y) of the best place: large, near the place that balances the caption, and with no more than `share` of the box
    behind words. The words lie on top with a dark edge, so they stay readable; what matters is that the thing can be seen. line:
    how much the strip of the sound line counts, compared with words."""
    words, top, bottom = rooms
    rects = [(l, t, r, b, 1.0) for l, t, r, b in words] + [(0, 0, W, top, line), (0, H - bottom, W, H, line)]
    want = (0.0, 0.0)
    if words:
        side = W / 2 - (min(r[0] for r in words) + max(r[2] for r in words)) / 2
        high = H / 2 - (min(r[1] for r in words) + max(r[3] for r in words)) / 2
        want = (max(-470.0, min(470.0, side * 1.6)), max(-160.0, min(160.0, high * 0.6)))
    if x is not None:
        want = (float(x), want[1])
    best = None
    for size in [most - 0.02 * i for i in range(int((most - LEAST) / 0.02) + 1)]:
        l, t, r, b = (v * size / 0.5 for v in box)
        for cx in range(-900, 901, 30):
            if W / 2 + cx + l < 36 or W / 2 + cx + r > W - 36:
                continue
            for cy in range(-500, 501, 20):
                x0, y0, x1, y1 = W / 2 + cx + l, H / 2 + cy + t, W / 2 + cx + r, H / 2 + cy + b
                if y0 < 26 or y1 > H - 26:
                    continue
                hidden = sum(k * max(0.0, min(x1, c) - max(x0, a)) * max(0.0, min(y1, d) - max(y0, e)) for a, e, c, d, k in rects) / ((x1 - x0) * (y1 - y0))
                if hidden > share:
                    continue
                score = size * (1.0 - 1.5 * hidden) - ((cx - want[0]) ** 2 + (cy - want[1]) ** 2) ** 0.5 / 9000.0
                if best is None or score > best[0]:
                    best = (score, round(size, 3), cx, cy)
    return best and best[1:]


# ---- clips -------------------------------------------------------------------
def hue(colour):
    r, g, b = (int(colour[i:i + 2], 16) / 255.0 for i in (1, 3, 5))
    top, low_ = max(r, g, b), min(r, g, b)
    if top - low_ < 0.08:
        return None
    d = top - low_
    h = {r: (g - b) / d, g: 2 + (b - r) / d, b: 4 + (r - g) / d}[top]
    return round(h / 6.0 % 1.0, 3)


def deck_hue(deck_bible):
    """The hue of the deck's figure colour, or of the first colour that has one."""
    colours = sorted(deck_bible.get("palette") or [], key=lambda c: ("figure", "text", "light", "aura", "body").index(c["role"]) if c.get("role") in ("figure", "text", "light", "aura", "body") else 9)
    return next((h for h in (hue(c["hex"]) for c in colours if c.get("hex", "").startswith("#")) if h is not None), 0.55)


def hole(clip, x, y, wide):
    """BODY leaves a soft round hole where the model stands. Shape Mask: Scale 100 is 1080 pixels, Position 1 is 540, up is positive."""
    clip["effects"] = [e for e in clip.get("effects") or [] if not (e["effect"] == "Shape Mask" and e["params"].get("Feather") == 140.0)]
    clip["effects"].append(fx("Shape Mask", Shape="Circle", Scale=round(min(200.0, wide / H * 100.0), 1), Rotation=0.0, Feather=140.0, Invert=True,
                              Position_X=round(x / 540.0, 3), Position_Y=round(-y / 540.0, 3)))


def halo(clip, x, y, wide):
    """Rings that the hole would swallow go round the model instead: few, quiet, the first one just outside it.
    Rings: the first has a radius of 240 pixels per 1.0 of Size, and each next one is larger by Spacing times that."""
    count = min(int(clip["params"].get("Num Rings", 6)), 6)
    clip["params"].update({"Num Rings": float(count), "Size": 1.0, "Spacing": 0.16, "Line Width": 0.06})
    clip["fft"] = band("low", "Line Width", 0.06, 0.12)
    scale = round(max(100.0, 0.56 * wide / 240.0 * 100.0), 1)
    clip["effects"] = [{"effect": "Transform", "params": {"Position X": round(x, 1), "Position Y": round(y, 1), "Scale": scale}, "fft": band("low", "Scale", scale, round(scale * 1.05, 1))}]
    clip["opacity"] = 0.45


def place(clips, column, layer):
    return next(c for c in clips if c["layer"] == layer and c["column"] == column)


NAMES = {"recordhand": "a hand on a record", "writinghand": "a writing hand", "robothand": "a robot's hand", "record45": "a 7-inch single", "spies": "two spies", "mast": "a radio mast",
         "taperecorder": "a tape machine", "clock_800": "a clock at eight", "clock_841": "a clock at 8:41", "clock_900": "a clock at nine", "tvcamera": "a television camera",
         "filmreel": "a film reel", "mic": "a microphone", "hourglass": "an hourglass", "padlock": "a padlock", "knob": "a knob", "typewriter": "a typewriter"}
FRONT = " In front of it: "


def spoken(show):
    """The thing in words, for the guides: "a turntable", "a record, many times over"."""
    file = show["params"]["File"][:-4]
    name = NAMES.get(file, "a" + ("n " if file[0] in "aeiou" else " ") + file.replace("_", " "))
    return name + (", many times over" if show["params"].get("Copies") else "")


def put_thing(show, clips, column, tone, sizes):
    bed, body, figure = (place(clips, column, n) for n in (1, 2, 3))
    box = outline(show, sizes)
    found = seat(box, taken(clips, column), show["x"], show["size"])
    assert found, ("no room", show["params"]["File"], column)
    size, x, y = found
    bed["why"] = bed["why"].split(FRONT)[0] + FRONT + spoken(show) + (", in 3D, moved by the bass." if show["fft"] else ", in 3D, standing still.")
    p = {"Hue": tone, **show["params"], "Size": size, "Move X": round(0.5 + x / W, 4), "Move Y": round(0.5 - y / H, 4)}
    bed["effects"] = [e for e in bed.get("effects") or [] if e["effect"] != ONTO] + [{"effect": ONTO, "params": p, "fft": show["fft"]}]
    if show["body"] == "dark":
        body.update({"source": "Blank", "params": {"Black BG": False}, "fft": {}, "effects": []})
    elif show["body"] in ("hole", "halo"):
        l, t, r, b = (v * size / 0.5 for v in box)
        middle = x + (l + r) / 2, y + (t + b) / 2, 1.12 * max(r - l, b - t)
        (halo if show["body"] == "halo" else hole)(body, *middle)
    if show["ghost"]:
        q = {k: v for k, v in p.items() if k not in ("Look", "Gel", "Scan", "Mirror", "Shards")}
        dots = show["ghost"] == "Points"                          # a cloud of 80,000 lights: small and dim, or it hides the thing
        soft = dots or show["ghost"] == "Hologram"                # every surface of it adds up: any brighter and the thing behind it is a white blur
        q.update({"Look": show["ghost"], "Glow": 0.12 if soft else 0.45, "Line": 0.12 if dots else 0.5, "Bright": 0.28 if soft else 0.6, "Shards": 1.0 if dots else 0.0})
        links = {k: v for k, v in show["fft"].items() if k in ("Turn", "Twist", "Ripple", "Split")}
        links.update(low("Drive", 0.0, 1.0, release=350))
        links.update(low("Explode", 0.0, 0.1 if show["leap"] == "close" else 0.2 if dots else 0.3))
        looks = {"Blueprint": "in outline", "Points": "as a cloud of points", "Wire": "as a wire model", "Hologram": "as light"}
        name = show["name"] or figure["name"]
        figure.update({"name": name, "source": MODEL, "params": q, "fft": links, "effects": [], "opacity": 1.0,
                       "why": "The same thing in the same place, %s; the bass throws it outwards. The crossfader fades from the thing to this." % looks[show["ghost"]]})
        figure.pop("blend", None)


def put_drawing(show, clips, column, tone):
    body, figure = (place(clips, column, n) for n in (2, 3))
    low_line = taken(clips, column)[2] > 0                         # the caption goes to the edge the sound line leaves free
    for c in clips:
        q = c["params"]
        if c["layer"] == 5 and c["column"] == column and c["source"] == "Text Block" and q.get("Text"):
            q.update({"Text": show["text"] or q["Text"], "Size": CAPTION, "AlignmentVertically": "Top" if low_line else "Bottom", "Position Y": 48.0 if low_line else -48.0})
            typeset.fit(q)
            if show["file"].startswith("node_"):
                c.update({"name": "Its Job", "why": "What this node does for the show, in a few plain words."})
            elif show["text"]:
                c.update({"name": "Caption", "why": "The words under the drawing."})
    half = (0.95 * W / 2, 0.95 * H / 2)
    found = seat((-half[0], -half[1], half[0], half[1]), taken(clips, column), 0, show["size"], 0.035, 0.35)
    assert found, ("no room", show["file"], column)
    size, x, y = found
    figure.update({"name": show["name"] or figure["name"], "source": PICTURE, "effects": [], "opacity": 1.0,
                   "params": {"Look": "Schematic", "Size": size, "Move X": round(0.5 + x / W, 4), "Move Y": round(0.5 - y / H, 4), "Draw": 1.0, "Flow": 0.75, "Speed": 0.45,
                              "Hue": tone, "File": show["file"]},
                   "fft": {**low("Drive", 0.0, 1.0, release=350), **low("Glow", 0.15, 0.6)},
                   "why": show["why"] or "A researched drawing of the real machine. Light runs through its lines, brighter with the bass."})
    figure.pop("blend", None)
    if show["second"]:
        light = place(clips, column, 4)
        light.update({**json.loads(json.dumps(figure)), "layer": 4, "name": show["second"][1], "why": show["second"][2]})
        light["params"]["File"] = show["second"][0]
    body.update({"name": "Dark Sheet", "source": "Solid Color", "params": {"Color": "#e4e0d8ff"}, "fft": {}, "opacity": 1.0, "blend": "50 Subtract",
                 "effects": [fx("Shape Mask", Shape="Square", Scale=100.0, Rotation=0.0, Feather=60.0),
                             fx("Transform", Scale_W=round(200.0 * size * 16 / 9 * 1.02, 1), Scale_H=round(200.0 * size * 1.02, 1), Position_X=float(x), Position_Y=float(y))],
                 "why": "A dark sheet under the drawing, so that its lines and labels can be read over any pattern."})


def apply(slug, decks):
    if slug not in SHOW:
        return
    with open(SIZES, encoding="utf-8") as f:
        sizes = json.load(f)
    with open(os.path.join(PACKS, slug, "bible.json"), encoding="utf-8") as f:
        bible = json.load(f)
    for key, show in SHOW[slug].items():
        deck, column = map(int, key.split(":"))
        clips, tone = decks[deck - 1]["clips"], deck_hue(bible["decks"][deck - 1])
        if show["kind"] == "thing":
            put_thing(show, clips, column, show["params"].get("Hue", tone), sizes)
        else:
            put_drawing(show, clips, column, tone)


# ---- measuring ---------------------------------------------------------------
def measure(slugs):
    import shutil
    import tempfile

    from PIL import Image
    import numpy as np
    if IN_KIT:
        sys.exit("This needs the model files of the workshop. models/sizes.json has what it measured.")
    tool = os.path.join(ROOT, "plugins", "path", "build", "bin", "Release", "PathPlayer.exe")
    folder = tempfile.mkdtemp(prefix="sizes")
    models = {f: os.path.join(ROOT, "models", d, f) for d in ("out", "meshy") for f in os.listdir(os.path.join(ROOT, "models", d)) if f.endswith(".glb")}
    sizes = json.load(open(SIZES, encoding="utf-8")) if os.path.exists(SIZES) else {}
    jobs = {}
    for slug in slugs:
        for show in SHOW[slug].values():
            if show["kind"] == "thing":
                for t in turns(show):
                    key = "%s Turn=%s" % (pose(show["params"]), t)
                    if key not in sizes:
                        jobs[key] = (show["params"], t)

    for f in {p["File"] for p, _ in jobs.values()}:                # the player reads no path with a space in it
        shutil.copy(models[f], os.path.join(folder, f))

    def one(item):
        i, (key, (p, t)) = item
        arrays = ["Ring", "Row", "Grid", "Tunnel", "Swarm"]
        look = " ".join("%s=%s" % (k.replace(" ", "_"), arrays.index(v) if k == "Array" else v) for k, v in p.items() if k in ("Tilt", "Roll", "Copies", "Array", "Spread", "Lens"))
        out = os.path.join(folder, "%d.png" % i)
        for frames in ("75", "200"):                               # a busy computer needs longer to read the file
            subprocess.run([tool, "--shot", "3Dster File=%s Spin=0.5 Music=0 Turn=%s Glow=0 Light=0.6 Bright=1 %s" % (os.path.join(folder, p["File"]).replace("\\", "/"), t, look), "--out", out,
                            "--frames", frames, "--size", "480x270"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=90, cwd=os.path.dirname(tool))
            ys, xs = np.where(np.asarray(Image.open(out).convert("RGB")).max(2) > 8)
            if len(xs):
                sizes[key] = [int(4 * (xs.min() - 240)), int(4 * (ys.min() - 135)), int(4 * (xs.max() + 1 - 240)), int(4 * (ys.max() + 1 - 135))]
                return
        print("nothing to see:", key)

    with ThreadPoolExecutor(6) as pool:
        list(pool.map(one, enumerate(jobs.items())))
    with open(SIZES, "w", encoding="utf-8", newline="\n") as f:
        json.dump(dict(sorted(sizes.items())), f, indent=0)
    print("%d poses measured, %d known" % (len(jobs), len(sizes)))


if __name__ == "__main__":
    if sys.argv[1:2] != ["measure"]:
        sys.exit(__doc__)
    measure(sys.argv[2:] or [s for s in SHOW if s != "the-mixers-still"])
