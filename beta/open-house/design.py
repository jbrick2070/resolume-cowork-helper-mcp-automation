raise SystemExit("Kept here as a record of how this pack was made. It is not meant to be run from this repository.")
"""The forty scenes of Open House. Writes bible.json and decks.json.

BED is always the shader Block, so the last minute runs by itself from every scene. BODY, FIGURE and LIGHT are shaders too:
they leave the picture at 60 seconds and come back when the party has settled.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PLACES = ["Shops", "Duplex", "Terrace", "Courtyard", "Towers", "Hotel", "Station", "Skyline"]
BED_WHY = ["Shop windows under striped awnings, flats above.", "Two tall flats, close enough to see who is dancing.",
           "A row of gabled houses against the stars.", "Lying on your back in the courtyard, looking up.",
           "Towers from the pavement, leaning away.", "A whole wall of hotel rooms, each on its own clock.",
           "Three great arches of the night station.", "The city three rows deep, sliding past."]


def fft(band, gain, floor, release, top=0.9):
    return {"Drive": {"band": band, "gain": gain, "release": release, "floor": floor, "ceiling": top}}


BAND = {"Block": ("low", 6, 0.05, 520), "Traffic": ("low", 7, 0.05, 650), "Stairs": ("mid", 7, 0.05, 480),
        "Shutters": ("mid", 6, 0.05, 420), "Aerials": ("high", 9, 0.04, 380), "Guests": ("low", 8, 0.10, 330),
        "Party": ("high", 7, 0.10, 600), "Count": ("low", 5, 0.05, 700)}
WHY = {"Traffic": "Headlights come, tail lights go. The bass stretches their reflections in the wet road.",
       "Stairs": "Guests climb between the parties. The mids lengthen the landings.",
       "Shutters": "The party behind louvres. The mids tilt the slats.",
       "Aerials": "Chimneys and television aerials in front of it all. The highs flex the tips.",
       "Guests": "The people in the room, the bass in their knees. Their arms go up with the last ten seconds.",
       "Party": "Rockets and paper. The highs open the rockets wider.",
       "Count": "The time left until midnight, large and still. It hands over to the building at 60 seconds."}


def clip(layer, column, name, shader, params, opacity=1.0, why=None):
    return {"layer": layer, "column": column, "name": name, "source": shader, "params": params, "fft": fft(*BAND[shader]),
            "effects": [], "opacity": opacity, "why": why or WHY[shader]}


def T(horizon, lanes, wet, bend, speed=0.4):
    return "Traffic", {"Horizon": horizon, "Lanes": lanes, "Wet": wet, "Bend": bend, "Speed": speed}


def S(steps, flights, climb, guests, tilt, speed=0.3):
    return "Stairs", {"Steps": steps, "Flights": flights, "Climb": climb, "Guests": guests, "Tilt": tilt, "Speed": speed}


def V(slats, panels, open_, slant, sweep, speed=0.3):
    return "Shutters", {"Slats": slats, "Panels": panels, "Open": open_, "Slant": slant, "Sweep": sweep, "Speed": speed}


def A(height, density, bend, birds, roofs):
    return "Aerials", {"Height": height, "Density": density, "Bend": bend, "Birds": birds, "Roofs": roofs, "Speed": 0.3}


def G(crowd, height, arms, glasses, bounce):
    return "Guests", {"Crowd": crowd, "Height": height, "Arms": arms, "Glasses": glasses, "Bounce": bounce, "Speed": 0.5}


def P(rockets, paper, fall, speed=0.5):
    return "Party", {"Rockets": rockets, "Paper": paper, "Fall": fall, "Speed": speed}


def C(scale, weight, glow):
    return "Count", {"Scale": scale, "Weight": weight, "Glow": glow, "Ring": 0.7, "Hand Over": 1.0}


# name, theme, world, Tone of the shaders, Life of the windows, palette (dark, wall, light, paper, second), BODY, FIGURE, LIGHT, texts
DECKS = [
    ("Street Level", "Doors to 23:00. The street fills up.", "Cobalt shop fronts and passing headlights. Few windows are lit; more people arrive.",
     0, 0.40, "#050b21 #0d1c4d #ffc76b #f4f1e6 #66bfff",
     [T(.45, .5, .7, .5), V(.35, .15, .30, .5, .7), T(.30, .8, .9, .75), S(.3, .15, .4, .3, .5), T(.70, .3, .5, .5, .55), T(.20, 1., .8, .25), S(.8, .3, .6, .5, .5), T(.55, .7, 1., .4, .25)],
     [G(.35, .30, .0, .2, .4), G(.10, .42, .1, .5, .4), A(.30, .3, .4, .6, .7), A(.20, .6, .4, 1., .2), C(.55, .5, .5), G(.6, .25, .1, .3, .5), G(.25, .35, .0, .0, .4), A(.35, .7, .6, .5, .5)],
     [P(0., .10, .2, .3), P(0., .16, .1, .3), P(.2, 0., .2, .4), P(0., .22, .4, .3), P(0., .08, .3, .3), P(.2, .06, .2, .4), P(0., .14, .2, .3), P(.35, 0., .2, .4)],
     ["WELCOME", "COME ON IN", "UP ALL NIGHT", "LOOK UP", "ONE LAST NIGHT", "UNDER ONE ROOF", "JUST ARRIVED", "UP ALL NIGHT"]),
    ("Upstairs", "23:00 to 23:55. The parties find each other.", "Coral staircases zigzag between the flats. This deck moves the most.",
     1, 0.62, "#1f0612 #55161f #ff9e61 #fff0de #ffdb9e",
     [S(.5, .4, .5, .6, .5), S(.3, .2, .8, .8, .62), V(.6, .5, .5, .35, .5), S(.9, .7, .6, .5, .5), S(.4, .5, .9, .9, .38), V(.2, .3, .7, .5, .8), S(.6, .1, .5, .7, .5), V(.9, .8, .4, .62, .4)],
     [G(.55, .45, .35, .4, .7), G(.05, .55, .3, .6, .8), G(.8, .35, .4, .2, .9), A(.30, .5, .8, .3, .4), G(.4, .5, .6, .5, .8), G(.65, .40, .2, .7, .7), C(.6, .6, .6), G(.9, .30, .5, .3, 1.)],
     [P(0., .25, .5), P(0., .35, .3), P(.3, .12, .4), P(0., .45, .7), P(.2, .20, .5), P(0., .30, .2), P(.35, .10, .4), P(.5, .10, .4)],
     ["UPSTAIRS", "FEEL THE ROOM", "FIND YOUR PEOPLE", "ALL TOGETHER", "HIGHER NOW", "EVERY ROOM IS OURS", "UP ALL NIGHT", "ALL TOGETHER"]),
    ("Lights Out", "23:55 through midnight. Hands off.", "Honey-coloured windows in midnight blue. The clock stands in the middle; at sixty seconds the building takes over.",
     2, 0.55, "#050817 #0c122e #ffb342 #fff5db #ffcc73",
     [T(.35, .4, .8, .5, .25), V(.4, .2, .25, .5, .4, .2), S(.5, .3, .3, .3, .5, .2), T(.40, .5, .8, .5, .3), T(.40, .5, .8, .5, .3), S(.7, .5, .4, .4, .5, .2), V(.7, .6, .3, .5, .5, .2), T(.60, .6, .7, .5, .25)],
     [C(.50, .50, .5), C(.65, .40, .4), C(.45, .70, .6), G(.6, .30, .4, .7, .5), G(.5, .30, .4, .8, .5), G(.6, .35, .3, .6, .4), C(.60, .55, .7), C(.55, .45, .5)],
     [P(0., .06, .1, .2), P(0., .10, .1, .2), P(0., .06, .2, .2), P(.5, .3, .4), P(.6, .4, .4), P(0., .10, .2, .2), P(0., .12, .1, .2), P(.2, .0, .1, .3)],
     ["UNDER ONE ROOF", "FIND YOUR PEOPLE", "STAY CLOSE", "LOOK UP", "26 > 27", "ALL TOGETHER", "GLASSES UP", "HERE WE ARE"]),     # each is true before and after midnight
    ("Open House", "After midnight, for as long as it lasts.", "Every shutter open, gold paper in the air, everybody's arms up.",
     3, 0.92, "#1c1205 #4d300f #ffe08c #fffaeb #ffb84d",
     [T(.45, .6, .9, .5, .6), S(.4, .3, .9, 1., .5, .45), T(.30, .9, 1., .7, .6), V(.3, .4, .9, .5, 1., .5), T(.65, .7, .8, .5, .7), S(.7, .6, 1., 1., .45, .45), V(.5, .2, .8, .42, .9, .5), T(.25, 1., 1., .3, .6)],
     [G(.6, .45, .95, .7, 1.), G(.1, .5, .8, 1., .9), G(.8, .40, .9, .5, 1.), G(.45, .5, 1., .8, .9), G(1., .35, .85, .4, 1.), G(.3, .55, .9, .9, .9), G(.7, .45, 1., .6, 1.), G(.55, .40, .95, .7, 1.)],
     [P(.7, .8, .6, .6), P(.3, 1., .4, .6), P(1., .4, .5, .6), P(.5, .9, .8, .6), P(1., .5, .6, .7), P(.4, 1., .5, .6), P(.8, .6, .4, .6), P(1., .7, .5, .6)],
     ["HAPPY NEW YEAR", "ALL TOGETHER", "WE MADE IT", "OPEN HOUSE", "GLASSES UP", "HUG SOMEBODY", "UNDER ONE ROOF", "HELLO 27"]),
    ("Rooftops", "Later, until the lights come on.", "Mint aerials stand on violet rooflines. The last guests are up on the roof.",
     4, 0.45, "#081a1f #261754 #8cffd6 #ecfff8 #cc9eff",
     [V(.25, .1, .4, .5, .6, .2), S(.6, .5, .3, .5, .55, .25), T(.35, .5, .7, .6, .3), V(.5, .7, .5, .65, .5, .25), S(.35, .2, .5, .4, .45, .25), T(.25, .7, .9, .4, .3), S(.8, .7, .4, .6, .5, .25), T(.50, .4, .8, .5, .25)],
     [A(.45, .5, .5, .5, .5), G(.2, .45, .3, .3, .5), A(.30, .2, .7, 1., .9), A(.25, .8, .6, .8, .1), A(.55, .4, .8, .3, .6), G(.5, .35, .4, .3, .6), A(.35, .9, .5, .6, .4), A(.50, .6, 1., 1., .5)],
     [P(.4, .10, .2, .4), P(0., .25, .2, .3), P(.6, 0., .2, .4), P(.2, .15, .1, .3), P(.5, .10, .2, .4), P(0., .30, .3, .3), P(.3, .20, .2, .4), P(.7, .05, .2, .4)],
     ["UP ON THE ROOF", "ONE MORE", "FIRST LIGHT", "LOOK UP", "WHO IS STILL UP", "ALL NIGHT", "UNDER ONE ROOF", "FIRST LIGHT"]),
]
CUE = {(3, 4): 10 / 60, (3, 5): 1.0}            # these two count from the moment you press them: Scene Launch reaches 1 to 5
HOUSE = [0, 1, 2, 6, 7, 5, 3, 4]                # and so deck 3 has its houses in another order


def main():
    bible = dict(
        pack_name="Open House", comp_name="Open House - New Year Countdown",
        tagline="Sixty windows go dark one by one. Then the whole block throws its shutters open.",
        fft_philosophy="Bass moves the guests, the traffic and the awnings. Mids tilt shutters and stretch landings. Highs flex aerials and open rockets. "
                       "Nothing you hear changes the brightness or the count.",
        wildcard_rationale="Launch single clips from two different houses. The count is the same on every BED, so nothing you mix can miss midnight.",
        made_from="drawn by eight shaders written for this evening, with stock Resolume generators around them and no media files. The idea of the block is "
                  "Astra's (GPT 6.3), the slow ripple of every second and the warm breath out Neon's (Gemini 4), the clock and the shaders are Claude's",
        needs="copy the eight DLL files from `plugins/` into `Documents/Resolume Avenue/Extra Effects` and restart Avenue. Without them the picture is missing.",
        notes=["## The count", "",
               "From sixty seconds before midnight every BED clip, in every deck, becomes the same building: exactly as many lit windows as seconds, one shutter per "
               "second, a large number between them. At zero the last light goes out, a second later all sixty swing open, and HAPPY NEW YEAR and the year stand in "
               "the sky. In the fourth minute of the year the scene you had comes back. Nothing has to be pressed.", "",
               "Street, stairs, shutters, aerials, rockets and paper leave by themselves at sixty. Rockets and paper are back two seconds into the year, the others in "
               "the fourth minute. The guests only step down to the lower edge. The clock hands over at sixty seconds and stays away until noon. Captions, tint, grain "
               "and the wire at the top stay.", "",
               "* It follows **this computer's clock**. Before the show, set that clock by the DJ's or the television's: then every scene is right and no cue is needed.",
               "* If they still differ, use deck 3: press **Scene Launch 5 (Count 60 now)** sixty seconds before their midnight, or **Scene Launch 4 (Count 10 now)** on "
               "their ten. Then stay on that scene until this computer has passed midnight too: every other scene still follows the computer.",
               "* In deck 3 use the Scene Launch buttons, not UP and DOWN: passing scene 4 or 5 starts its count. Scene Launch 1 goes back to the computer's clock.",
               "* To rehearse, press Scene Launch 5 of deck 3 at any time. Scene Launch 1 ends it, and 5 then starts at sixty again.",
               "* In the last minute keep BED up and VOID, ECHO and the rack effects down. The crossfader is out of action here, so it cannot take the count away.",
               "* The year is read from the clock. Only two TEXT clips name it: deck 3 column 5 (26 > 27) and deck 4 column 8 (HELLO 27)."],
        full_centre="free", layer_blends=dict(zip("12345678", "Alpha Add Alpha Add Alpha Overlay Add Add".split())),
        layer_transition_ms=dict(zip("12345678", [900, 500, 400, 600, 250, 900, 600, 300])), decks=[])
    decks = []
    for d, (name, theme, world, tone, life, palette, body, figure, light, texts) in enumerate(DECKS, 1):
        dark, wall, lamp, paper, second = palette.split()
        bible["decks"].append(dict(
            name=name, slug=name.lower().replace(" ", "-"), theme=theme, world=world, columns=PLACES if d != 3 else ["Count %d now" % round(60 * CUE[3, c]) if (3, c) in CUE else PLACES[HOUSE[c - 1]] for c in range(1, 9)],
            palette=[dict(role=r, hex=h, why=w) for r, h, w in zip(("night", "wall", "lamp", "paper", "second lamp"), (dark, wall, lamp, paper, second),
                     ("The sky behind everything.", "Brick and closed shutters.", "Somebody is home.", "Type, digits and paper.", "The other rooms."))],
            text_corpus=texts, moments=[
                ["Start with BED 1 alone, then raise BODY, the traffic, when the room fills up.", "Park on column 5: the clock shows how long is left."],
                ["Alternate columns 2 and 5 for two staircases that lean apart.", "Drop BED and leave the stairs on black."],
                ["Launch scene 1 at 23:55 and take your hands off. Sixty seconds before midnight the building counts by itself.",
                 "If the DJ's clock is off, press Scene Launch 5 exactly sixty seconds before their midnight, or Scene Launch 4 on ten. Then stay on that scene until this computer has passed midnight too, and use Scene Launch, not UP or DOWN."],
                ["For the first three and a half minutes all eight scenes show the midnight building, each with its own guests, rockets and words.",
                 "Then the eight golden houses open up. Change on phrases.", "Solo FIGURE and LIGHT for a crowd under rockets on black."],
                ["Let column 8 run. The aerials flex with the hats.", "Take LIGHT down first, then the guests, then the building."]][d - 1]))
        clips, warm = [], tone in (0, 2, 3)
        for c in range(1, 9):
            cue = CUE.get((d, c), 0.0)
            place = HOUSE[c - 1] if d == 3 else c - 1
            house = PLACES[place]
            clips.append(clip(1, c, "%s %d" % (house, d), "Block", {"Place": round(place / 7, 4), "Tone": tone / 4, "Life": life, "Sway": 0.3 + 0.1 * d,
                              "Speed": 0.3, "Cue": cue}, why=BED_WHY[place] + (" Midnight comes %d seconds after you press it." % round(cue * 60) if cue else "")))
            for layer, table, opacity in ((2, body, 0.85), (3, figure, 1.0), (4, light, 0.8)):
                shader, params = table[c - 1]
                its = {"Traffic": 0.0 if tone < 4 else 1.0, "Stairs": 0.0 if tone < 4 else 1.0, "Shutters": {0: 0.5, 1: 0.0, 2: 0.5, 3: 0.5, 4: 1.0}[tone],
                       "Aerials": 1.0 if warm else 0.0, "Guests": 0.0 if tone < 4 else 1.0, "Party": 0.0 if tone < 4 else 1.0, "Count": 0.0 if tone < 4 else 1.0}[shader]
                if shader == "Shutters":
                    opacity = 0.42                                                     # a full surface: let the building through
                clips.append(clip(layer, c, "%s %s" % ({"Count": "Clock", "Party": "Rockets" if params.get("Rockets", 0) > 0.25 else "Paper"}.get(shader, shader), house),
                                  shader, dict(params, Tone=its, Cue=cue), opacity))
            clips.append({"layer": 5, "column": c, "name": "Say " + texts[c - 1].title(), "source": "Text Animator", "params": {
                "Text": texts[c - 1], "Size": 0.8, "Font": "Arial", "Style": "Bold", "Alignment": "Center", "AlignmentVertically": "Center",
                "Position X": 0, "Position Y": 470, "Color": paper + "ff", "Outline Color": dark + "ff", "Outline Width": 0.14, "Animated": False},
                "fft": {}, "effects": [], "opacity": 1.0, "why": "A still line at the foot of the picture, clear of the number."})
            clips.append({"layer": 6, "column": c, "name": "Air " + house, "source": "Gradient", "params": {
                "Type": ("Vertical", "Radial")[c % 2], "Color 1": lamp + "ff", "Color 2": wall + "ff", "Dither": 1.0}, "fft": {}, "effects": [],
                "opacity": 0.05, "why": "One warm tint over everything, so the layers share a light."})
            clips.append({"layer": 7, "column": c, "name": "Grain " + house, "source": "Static", "params": {"Mode": "Grayscale"}, "fft": {}, "effects": [],
                          "opacity": 0.03, "why": "A little film grain keeps the dark walls from banding."})
            clips.append({"layer": 8, "column": c, "name": "Wire " + house, "source": "Sine Wave", "params": {
                "Waves": 1, "Line Width": 0.10, "Fuzzyness": 0.15, "Mirror": False, "Frequency": 1.5 + 0.25 * (c % 4), "Main Speed": 1.0, "Modulator": 1.0,
                "Modulation Depth": 0.15, "Amplitude": 0.05, "Color": second + "ff", "BG Color": "#00000000"},
                "fft": {"Amplitude": {"band": "mid", "gain": 8, "release": 400, "floor": 0.05, "ceiling": 0.40}},
                "effects": [{"effect": "Transform", "params": {"Position X": 0, "Position Y": -505, "Scale": 30, "Rotation Z": 0}, "fft": {}}],
                "opacity": 0.6, "why": "A wire along the top edge swings with the mids: proof that the music arrives."})
        decks.append({"name": name, "clips": clips})
    (ROOT / "bible.json").write_text(json.dumps(bible, indent=1, ensure_ascii=False), encoding="utf-8", newline="\n")
    (ROOT / "decks.json").write_text(json.dumps({"decks": decks}, indent=1, ensure_ascii=False), encoding="utf-8", newline="\n")
    print(sum(len(d["clips"]) for d in decks), "clips")


if __name__ == "__main__":
    main()
