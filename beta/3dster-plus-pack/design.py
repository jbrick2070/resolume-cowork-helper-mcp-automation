#!/usr/bin/env python3
# -*- coding: utf-8 -*-
raise SystemExit("Kept here as a record of how this pack was made. It is not meant to be run from this repository.")
"""
design.py - 3DSTER PLUS PACK: every shader and every 3D object of the 3Dster plugin, one scene each.

    python packs/3dster-plus-pack/design.py      -> bible.json + decks.json

The twelve packs of the Shader menu, each on decks of its own. A scene is one shader with an object in it. Where a pack does not fill its
last deck, the objects have the stage to themselves. The names come from plugins/path/plugins.json, so the scenes follow the menus.
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
with open(os.path.join(ROOT, "plugins", "path", "plugins.json"), encoding="utf-8") as f:
    MENU = next(p for p in json.load(f) if p["name"] == "3Dster")["params"]
SHADERS = [s.split(": ") for s in MENU["Shader"]]
MODEL = {m.split(": ")[-1]: m for m in MENU["Model"]}
DANCERS = ("Fox", "Robot")
FLAT = {"Turntable": 0.60, "Record": 0.62, "Mixer": 0.58, "Controller": 0.58, "Tape Machine": 0.55}       # Tilt of what lies on a table
WIDE = ("Voyager", "Satellite", "Trumpet", "Spider", "Turntable", "Record", "Mixer", "Controller", "Tape Machine", "Gold Telescope")

# pack, colours (dark, main, light, paper), Hue of its light, what it is about, a tip for the show for each of its decks, its objects
PACKS = [
    ("TV", "#07080d #2b4a7a #6fd3ff #f2f5ff", 0.55, "The television set taken apart: magnets, scan lines, tubes and tape.",
     ("Open on Magnet. When the hats come in, go to Video Wall and add a ring of sets with a pad of row 2.", "Talking Head for a voice sample, Wipe exactly on the change of the phrase.", "Degauss is the clean cut between two records. X-Ray Hand wants a dark room.", "Feedback under a long break, then the wall of fifteen sets on the first beat back."),
     "Television Buddha|Gold Radio President|Chrome Projector Screen%Globe Film%Reel Camera%Robot Satellite Robot Television|Gold Buddha Microphone|Chrome President Robot%Hand Screen%Globe|Chrome Jukebox Television|Chrome"),
    ("Sound", "#0b0808 #7a2f1c #ffb25c #fff3e2", 0.08, "Grooves, tape, strings and needles. Things that make a sound, drawn while they make it.",
     ("Strobe Platter alone for the first record: faders 3 and 4 down. Bring the turntable in with Timecode.", "Record Cutter while you mix, then the ring of ten records on the drop."),
     "Microphone|Chrome Turntable Record Tape%Machine Trumpet Radio Mixer Jukebox Record%Hand Controller Robot Microphone Trumpet|Gold Fox"),
    ("Circuit", "#04100b #0f5a3a #5dffb0 #eafff4", 0.42, "Electrons, switches and filters from the inside.",
     ("Colorizer and Wavefolder like short, dry drums. Take fader 3 down for the pure drawing.", "Schematic for a quiet passage, eight radios for the loud one. The robot dances by itself."),
     "Robot%Hand|Chrome Radio Mixer Robot Neon%Tower Controller Television|Chrome Crystal Typewriter Camera%Robot"),
    ("Machine", "#0b0c0e #3d4650 #ffae3b #f6f3ec", 0.10, "Levers, wheels, looms and robot arms. All of it moves for a reason.",
     ("Iron Interlace is the calm one, Reed Wheel the fast one. Flip Sign for a change of mood.", "Robot Arms for the drop, then the row of seven robots. They dance one after another."),
     "Robot%Hand Typewriter Tape%Machine Projector Robot Film%Reel Jukebox Hourglass|Chrome Camera%Robot Record%Hand"),
    ("Stage", "#12050a #7a1530 #ffc46b #fff0e0", 0.95, "Curtains, rooms and water, seen from the best seat.",
     ("Behind The Curtain before the first record. House Party when the room is full.", "Dance Steps, then the row of five foxes, for a smile."),
     "Fox Microphone Trumpet|Gold Robot Candle President Fox Jukebox Alien Camera%Robot"),
    ("Paper", "#14110d #6e5a3c #ffdf9a #fffaf0", 0.12, "Ink, brush, rollers and scissors. Printed by hand, thirty times a second.",
     ("Marbled Ink over a long breakdown. Letterpress when the drums are back.", "The swarm of moths around a quiet voice, the ring of candles for the last slow record."),
     "Typewriter Moth Candle Fox Globe|Pearl Hourglass Buddha Spider|Clay Record Trumpet"),
    ("World", "#060b16 #1d4a73 #ffcf7a #f3f7ff", 0.58, "Weather, bridges, night flights and one eclipse.",
     ("Night Side is good for landing. Solar Eclipse once a night, no more.", "Aqueduct and Shoals need long chords. The neon towers want bass."),
     "Globe Neon%Tower Buddha Radio%Dish Rocket Moth Screen%Globe Satellite Hourglass Fox Candle"),
    ("Space", "#04050c #283061 #ff9d5c #f1f2ff", 0.62, "Drawn from the findings of real probes: ringed planets, tape repairs and faint calls home.",
     ("Regolith to begin, Three Scars for the build, Seven Roots when it is busy enough.", "Tiger Stripes for the drop. The Far Shore ends a set by itself."),
     "Astronaut Voyager Lunar%Module Gold%Telescope Satellite Radio%Dish Mars%Rover Rocket Alien Globe Astronaut|Chrome Voyager|Gold Crystal"),
    ("Time", "#100b06 #6b4218 #ffc46b #fff4e0", 0.10, "From the first shadow on a stone to the last frame of the film.",
     ("In this order it is a journey from the first shadow to the last frame. UP walks forward.", "Radar Echo for the deep records, the tunnel of rockets for the fast ones."),
     "Hourglass Candle Typewriter Rocket Record Film%Reel Neon%Tower Television Radio%Dish Robot Hourglass|Gold"),
    ("Life", "#050d0b #0e5a4c #7dffcf #effff8", 0.44, "Nerves, wings, hearts and spores. Everything here grows or swims.",
     ("Comb Jelly and Squid Skin glow best in a dark room. Blood Hunt is the restless one.", "Heart follows the bass by itself: leave everything else alone. Manta Rays to breathe out.", "Koi Tanks for the warm-up, Labyrinth when nobody wants to go home.", "The swarm of spiders is not for every crowd. The row of aliens is."),
     "Tentacle Moth Spider Fox Alien Crystal Moth|Pearl Tentacle|Chrome Robot%Hand Spider|Gold Buddha Astronaut Candle Fox Hourglass Alien|Gold Moth|Hologram"),
    ("Matter", "#08080a #4a2a18 #ff9a4d #fff2e6", 0.06, "Lava, lead, silver, slate and sand. Heavy things that flow.",
     ("Magma for the heaviest bass of the night. Incense for the moment after it.", "Quicksilver under a chrome object: metal on metal. Honeycomb goes with everything.", "Deep Zoom only when they are ready for it."),
     "Crystal Buddha|Chrome Trumpet|Gold Globe|Pearl Robot Rocket|Chrome Tentacle|Gold Neon%Tower Record%Hand|Chrome Astronaut|Gold Fox|Pearl Hourglass"),
    ("Countdown", "#07060f #3b2a6b #ffd36b #fffaf0", 0.75, "Six ways to count to the next year. They read this computer's clock.",
     ("Any of the six on its own at five to midnight, then hands off.",),
     "Rocket Moth Neon%Tower Buddha|Gold Hourglass Candle"),
]
# Where the objects have the stage to themselves: every object of the menu once, then crowds. An entry with a number is a crowd: how many, in which order.
SOLO = {
    "TV": ("Television", "President", "Camera Robot", "Television:15:Grid"),
    "Sound": ("Jukebox", "Turntable", "Record:10:Ring"),
    "Circuit": ("Controller", "Mixer", "Radio", "Robot", "Radio:8:Ring", "Mixer:4:Row"),
    "Machine": ("Projector", "Film Reel", "Typewriter", "Tape Machine", "Robot Hand", "Robot Hand:6:Row", "Robot:7:Row"),
    "Stage": ("Microphone", "Trumpet", "Fox", "Robot:5:Row", "Fox:5:Row", "Trumpet:10:Ring", "Microphone:9:Ring"),
    "Paper": ("Buddha", "Moth", "Record", "Candle", "Moth:14:Swarm", "Candle:12:Ring", "Buddha:15:Grid"),
    "World": ("Globe", "Screen Globe", "Neon Tower", "Satellite:14:Swarm", "Neon Tower:5:Row"),
    "Space": ("Astronaut", "Mars Rover", "Gold Telescope"),
    "Time": ("Hourglass", "Rocket", "Radio Dish", "Hourglass:8:Ring", "Rocket:12:Tunnel"),
    "Life": ("Tentacle", "Spider", "Alien", "Crystal", "Spider:10:Swarm", "Tentacle:8:Ring", "Alien:7:Row"),
    "Matter": ("Lunar Module", "Voyager", "Satellite", "Crystal:9:Ring", "Astronaut:14:Swarm"),
    "Countdown": ("Record Hand", "Fox"),
}
ORDERS = ("Ring", "Row", "Grid", "Tunnel", "Swarm")
SIDE = (0.74, 0.27, 0.73, 0.75, 0.26, 0.74, 0.72, 0.28)       # where the object stands, scene by scene
MOVES = ("sways with the mids", "turns", "comes apart on the bass", "sways with the mids", "twists on the bass", "turns", "breaks into pieces on the bass", "ripples on the bass")


EDGE = [{"effect": "Drop Shadow", "params": {"Distance": d, "Angle": 45.0, "Color": "#000000ff", "Spread": s, "Strength": 32.0}, "fft": {}} for d, s in ((0.0, 0.0035), (3.0, 0.005))]


def fft(band, floor, ceiling, gain=8.0, release=500):
    return {"band": band, "gain": gain, "release": release, "floor": floor, "ceiling": ceiling}


def clip(layer, column, name, source, params, why, opacity=1.0, react=None, effects=()):
    return {"layer": layer, "column": column, "name": name, "source": source, "params": params, "fft": react or {}, "effects": list(effects),
            "opacity": opacity, "why": why}


def copies(n):
    return round(((n - 1) / 39.0) ** (1 / 1.6), 4)


def shader(column, number, hue):
    name = SHADERS[number][-1]
    return clip(1, column, name, "3Dster", {"Model": MODEL["No Model"], "Shader": MENU["Shader"][number], "Music": 0.6, "Sound From": "External", "Hue": hue},
                "The shader %s. It hears your sound input; the bass also drives it through the FFT gain knob." % name, react={"Drive": fft("low", 0.0, 0.85, release=380)})


def thing(model, look, hue, column, x, y, size, solo=False):
    """The knobs of an object and what the music does to it."""
    p = {"Model": MODEL[model], "Shader": "Nothing", "Look": look, "Size": size, "Spin": 0.5, "Tilt": FLAT.get(model, 0.52), "Move X": x, "Move Y": y,
         "Music": 0.0, "Sound From": "External", "Hue": hue, "Light": 0.42, "Bright": 0.55, "Glow": 0.25, "Lamps": 0.55 if solo else 0.3}
    links = {"Drive": fft("low", 0.0, 1.0, release=350)}
    turn = 0.44 if x > 0.5 else 0.56 if x < 0.5 else 0.5         # it looks into the picture
    if model in DANCERS:
        p.update({"Turn": turn, "Dance": str(1 + column % 6), "Music": 0.6})
        return p, links, "dances on the beat"
    move = MOVES[column - 1]
    if move == "turns":
        p.update({"Spin": 0.56, "Turn": turn})
        links["Size"] = fft("low", size, size * 1.06, release=350)
    else:
        links["Turn"] = fft("mid", round(turn - 0.05, 3), round(turn + 0.05, 3), release=900)
        extra = {"comes apart on the bass": ("Explode", 0.0, 0.24), "twists on the bass": ("Twist", 0.5, 0.62),
                 "breaks into pieces on the bass": ("Shards", 0.0, 0.22), "ripples on the bass": ("Ripple", 0.0, 0.4)}.get(move)
        if extra:
            links[extra[0]] = fft("low", *extra[1:])
    return p, links, move


def ghost(p, links, dots):
    """The same object as light: outlines, or a cloud of points. Dim, or it hides the thing."""
    q = {k: v for k, v in p.items() if k not in ("Lamps", "Bright", "Glow", "Light")}
    q.update({"Look": "Points", "Glow": 0.12, "Line": 0.12, "Bright": 0.26, "Shards": 1.0} if dots else {"Look": "Blueprint", "Glow": 0.35, "Line": 0.4, "Bright": 0.45})
    links = {k: v for k, v in links.items() if k in ("Drive", "Turn", "Twist", "Ripple", "Size")}
    if q["Model"].split(": ")[-1] not in DANCERS:
        links["Explode"] = fft("low", 0.0, 0.18 if dots else 0.26)
    return q, links


def crowd(p, links, column, n, order):
    """The same object many times, behind it. For fader 2 and the second row of pads."""
    q = {k: v for k, v in p.items() if k not in ("Lamps",)}
    wide = q["Model"].split(": ")[-1] in WIDE
    spread, size, y = {"Row": (0.4, 0.60, 0.54), "Grid": (0.4, 0.42 if wide else 0.50, 0.57)}.get(order, (0.6, 0.66, 0.52))       # tried out: this fits the picture
    q.update({"Copies": copies(n), "Array": order, "Spread": spread, "Echo": 0.5, "Size": size, "Move X": 0.5, "Move Y": y})
    links = {k: v for k, v in links.items() if k in ("Drive", "Turn")}
    return q, links


def held(scenes):
    n = sum(s[0] == "shader" for s in scenes)
    return ", ".join("%d %s%s" % (k, what, "s" * (k > 1)) for k, what in ((n, "shader"), (8 - n, "object scene")) if k)


def deck(pack, number, scenes):
    name, colours, hue, world, tips, _ = pack
    dark, main, light, paper = colours.split()
    clips = []
    for c, (kind, number_, model, look, n, order) in enumerate(scenes, 1):
        solo = kind == "object"
        said = model if solo else SHADERS[number_][-1]
        x = 0.5 if solo else {"Puppet": 0.27}.get(said, SIDE[c - 1])   # the puppet itself hangs on the right
        size, y = (0.62 if model in WIDE else 0.56) if solo else (0.44 if model in WIDE else 0.42), 0.55 if solo else 0.53
        if name == "Countdown" and not solo:
            size, x, y = 0.17, 0.92 if c % 2 else 0.08, 0.13        # the number has the picture, the object a corner
        p, links, move = thing(model, look, hue, c, x, y, size, solo)
        article = "The %s" % model
        if solo:
            clips.append(clip(1, c, "Floor", "Gradient", {"Method": "2 Colors", "Type": "Radial", "Color 1": main + "ff", "Color 2": dark + "ff", "Dither": 1.0},
                              "A spot of the pack's colour on a dark stage: here the object is the picture.", opacity=0.55))
            p["Floor"] = 0.7
        else:
            clips.append(shader(c, number_, hue))
        others = ORDERS[(c + number_) % 5] if n == 1 else order
        q, ql = crowd(p, links, c, n if n > 1 else {"Row": 7, "Grid": 15}.get(others, 12), others)
        if n > 1:                                                   # the crowd is the scene
            q.update({"Lamps": 0.6, "Floor": 0.7 if order == "Row" else 0.0})
            clips.append(clip(3, c, ("%s x%d" % (model, n))[:18], "3Dster", q, "%d of them in a %s. The beat runs through them one after another." % (n, order.lower()), react=ql))
            clips.append(clip(2, c, "Big " + model, "3Dster", dict(p, **{"Look": "Hologram", "Glow": 0.12, "Bright": 0.28, "Size": 0.8}),
                              "The same thing once, very large, as light. Raise it with a pad of row 2.", opacity=0.6, react=links))
            p, links = q, ql
        else:
            clips.append(clip(2, c, "%s x%d" % (model, {"Row": 7, "Grid": 15}.get(others, 12)), "3Dster", q,
                              "The %s many times, in a %s. Scene buttons leave this row alone: press the pad to add them, CLIP STOP 2 to send them away." % (model, others.lower()), react=ql))
            clips.append(clip(3, c, model, "3Dster", p, "%s %s." % (article, move), react=links))
        g, gl = ghost(p, links, dots=c % 2 == 0 or n > 1)
        clips.append(clip(4, c, "%s Light" % model[:12], "3Dster", g, "The same thing in the same place, as light; the bass throws it outwards.", opacity=0.7, react=gl))
        clips.append(clip(5, c, said[:18], "Text Animator", {
            "Text": said.upper(), "Size": 0.95, "Font": "Arial", "Style": "Black", "Alignment": "Center", "AlignmentVertically": "Center", "Position X": 0, "Position Y": 465,
            "Color": paper + "ff", "Outline Color": "#000000ff", "Outline Width": 0.16, "Animated": False}, "Which one it is. Fader 5 takes the names away for the show.", effects=EDGE))
        clips.append(clip(6, c, "Air", "Gradient", {"Method": "2 Colors", "Type": ("Vertical", "Radial")[c % 2], "Color 1": light + "ff", "Color 2": main + "ff", "Dither": 1.0},
                          "A thin tint that gives shader and object one light.", opacity=0.05))
        clips.append(clip(7, c, "Grain", "Static", {"Mode": "Grayscale"}, "A little film grain keeps dark areas from banding.", opacity=0.025))
        clips.append(clip(8, c, "Wire", "Sine Wave", {
            "Waves": 1, "Line Width": 0.10, "Fuzzyness": 0.15, "Mirror": False, "Frequency": 1.5 + 0.25 * (c % 4), "Main Speed": 1.0, "Modulator": 1.0, "Modulation Depth": 0.15,
            "Amplitude": 0.05, "Color": light + "ff", "BG Color": "#00000000"}, "A wire along the top edge swings with the mids: proof that the music arrives.", opacity=0.6,
            react={"Amplitude": fft("mid", 0.05, 0.40, release=400)},
            effects=[{"effect": "Transform", "params": {"Position X": 0, "Position Y": -505, "Scale": 30, "Rotation Z": 0}, "fft": {}}]))
    title = name if number is None else "%s %d" % (name, number)
    columns = [(m if n == 1 else "%d x %s" % (n, m)) if kind == "object" else SHADERS[s][-1] for kind, s, m, _, n, _ in scenes]
    about = dict(name=title, slug=title.lower().replace(" ", "-"), theme=held(scenes), world=world, columns=columns,
                 palette=[dict(role=r, hex=h, why=w) for r, h, w in zip(("bed", "figure", "light", "text"), (dark, main, light, paper),
                          ("The dark of the stage.", "The pack's colour.", "Its light.", "The names."))],
                 text_corpus=[c.upper() for c in columns], moments=[tips[(number or 1) - 1]])
    return about, {"name": title, "clips": clips}


def build():
    bible = dict(
        pack_name="3Dster Plus Pack", comp_name="3Dster Plus Pack",
        tagline="Every shader and every 3D object of 3Dster, one scene each: 163 shaders, 38 objects, 224 scenes.",
        made_from="drawn by one plugin of this repository, 3Dster, with a few stock Resolume generators around it and no media files",
        needs="copy `3Dster.dll` and `3DsterFX.dll` from `plugins/path/bin` into `Documents/Resolume Avenue/Extra Effects` and restart Avenue. Without them the picture is missing.",
        fft_philosophy="Bass drives the shader and throws the object apart, mids turn it. The fox and the robots find the beat by themselves and dance on it. "
                       "Set Preferences > Audio > External Audio FFT Input to the input your music comes in on.",
        wildcard_rationale="Launch one scene, then press a pad of row 1 from another column: any object goes with any shader. That makes 6,194 pairs.",
        notes=["## How it is laid out", "",
               "The decks follow the packs of the Shader menu: TV, Sound, Circuit, Machine, Stage, Paper, World, Space, Time, Life, Matter, Countdown. LEFT and RIGHT walk through them. "
               "The last scenes of a pack are for the objects alone.", "",
               "* **Row 1** is the shader, **row 3** the object, **row 4** the same object as light, **row 5** the name. In a crowd scene (TV 4, column 8, for example) row 3 holds the crowd and row 2 the object, large.",
               "* **Every clip shows its own picture** in the grid: the shader, the object, the crowd, the outline, the words.",
               "* **Row 2** is, in the other object scenes, a crowd of the same object. The scene buttons leave it alone: press a pad to add it, CLIP STOP 2 to send it away.",
               "* **Only the shader?** Take faders 3 and 4 down, and press CLIP STOP 2 if the row 2 clip is on (or press SOLO 1). **Only the object?** Push the crossfader to the right: the shader goes, the object stays.",
               "* **No names on screen?** Fader 5 down.",
               "* The countdown shaders and Countdown Clock read this computer's clock."],
        full_centre=True, layer_blends=dict(zip("12345678", "Add Alpha Alpha Add Alpha Overlay Add Add".split())), ignore_column=[2], clip_pictures="3dster-plus-pack/clip_pictures",
        layer_transition_ms=dict(zip("12345678", [500, 300, 250, 250, 150, 500, 500, 200])), decks=[])
    decks, used = [], set()
    for pack in PACKS:
        name = pack[0]
        mine = [i for i, s in enumerate(SHADERS) if s[0] == name]
        objects = [(o.replace("%", " ").split("|") + ["Real"])[:2] for o in pack[5].split()]
        scenes = [("shader", s, *objects[k % len(objects)], 1, "") for k, s in enumerate(mine)]
        for k, entry in enumerate(SOLO[name]):
            model, n, order = (entry.split(":") + ["1", ""])[:3]
            scenes.append(("object", k, model, "Real", int(n), order))
        assert len(scenes) % 8 == 0, (name, len(mine), len(SOLO[name]))
        pages = [scenes[i:i + 8] for i in range(0, len(scenes), 8)]
        for k, page in enumerate(pages, 1):
            about, d = deck(pack, k if len(pages) > 1 else None, page)
            bible["decks"].append(about)
            decks.append(d)
        used |= {s[2] for s in scenes}
    missing = set(MODEL) - used - {"My File", "No Model"}
    assert not missing, missing
    assert sum(len(b["columns"]) for b in bible["decks"]) == 224
    return bible, {"decks": decks}


if __name__ == "__main__":
    for path, data in zip(("bible.json", "decks.json"), build()):
        with open(os.path.join(HERE, path), "w", encoding="utf-8", newline="\n") as f:
            json.dump(data, f, indent=1, ensure_ascii=False)
            f.write("\n")
    print("%d decks" % len(data["decks"]))
