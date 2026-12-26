"""A dancing robot of studio machines: a television as head, a tape machine as body, loudspeakers as legs, cassettes as
feet. In one hand it has a camera and films its own face, in the other a magnet."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sets import *


def group(name, parts, at, x=0, y=0, z=0):
    """Many parts moved together: built round the origin, then put in place."""
    bpy.context.view_layer.update()
    m = Matrix.LocRotScale(Vector(at), Matrix.Rotation(math.radians(z), 3, "Z") @ Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X"), None)
    for p in parts:
        p.matrix_world = m @ p.matrix_world
    return parts


# The body: a tape machine, leaning into the dance
body = [box("Tape machine", (0, .02, 0), (1.16, .44, 1.34), walnut, .03, 3), box("Deck", (0, -.21, .0), (1.06, .04, 1.24), steel, .012)]
for s, much in ((-1, .85), (1, .45)):
    body.append(put(reel("Reel %d" % (s + 2), .25, much), (s * .265, -.26, .33)))
body += [box("Heads", (0, -.27, -.02), (.34, .08, .12), charcoal, .015), pipe("Tape", [(-.46, -.27, .20), (-.40, -.275, -.05), (-.17, -.315, -.05), (.17, -.315, -.05), (.40, -.275, -.05), (.44, -.27, .24)], .006, bakelite, False, 6)]
body.append(put(tv("Belly scope", 6, charcoal, .46, .36, .20, panel=False), (-.24, -.245, -.36)))
for i in range(2):
    body.append(join("Meter %d" % (i + 1), [box("Meter", (.17 + .23 * i, -.24, -.26), (.20, .03, .15), black, .008), box("dial", (.17 + .23 * i, -.257, -.255), (.17, .006, .11), material("dial light", (1.0, .74, .36), 0, .5, glow=.7)),
                                            turn(box("needle", (.17 + .23 * i, -.262, -.26), (.005, .004, .085), black), 0, -25 + 45 * i, 0)]))
body.append(join("Keys", [box("Key", (.09 + .085 * i, -.245, -.44), (.065, .05, .07), (lacquer, ivory, ivory, ivory, ivory)[i], .008) for i in range(5)]))
group("body", body, (0, 0, 2.06), y=5)
hips = join("Hips", [box("Hips", (0, 0, 1.24), (.80, .36, .20), charcoal, .03, 3), cylinder("Waist", (.02, 0, 1.38), .17, .16, chrome, sides=36)])
# The head
hose("Neck", [(.06, .02, 2.70), (.07, .02, 2.80), (.05, .02, 2.95)], .12, chrome, 6, 20)
put(tv("Head", 10, lacquer, .96, .76, .60, panel=True, aerial=True), (.02, -.28, 3.28), y=-9, z=6)
# Arms
for s, z in ((-1, 2.46), (1, 2.58)):
    ball("Shoulder %d" % (s + 2), (s * .66 + .05, 0, z), .14, chrome, sides=28)
hose("Camera arm", [(.76, 0, 2.58), (1.22, -.05, 2.55), (1.52, -.40, 2.90), (1.32, -.95, 3.30)], .075, chrome, 30)
eye = Vector((1.16, -1.12, 3.42))
face(camera("Camera"), eye, Vector((.0, -.30, 3.28)) - eye, 1.05)
hose("Magnet arm", [(-.66, 0, 2.46), (-1.12, .02, 2.52), (-1.42, -.15, 2.15), (-1.30, -.42, 1.86)], .075, chrome, 30)
put(magnet("Magnet", .24, .13), (-1.30, -.44, 1.66), y=8, z=-20)


def leg(name, at, y=0, x=0, first=0):
    parts = [box(name, (0, 0, 0), (.38, .34, .68), first, .02, 3)]
    for i, r in enumerate((.135, .135)):
        parts.append(put(speaker("%s speaker %d" % (name, i + 1), r, cream if first is teal else paper), (0, -.225, .16 - .32 * i)))
    foot = [box("Foot", (0, -.14, -.42), (.46, .70, .12), ivory if first is teal else charcoal, .02, 2), box("label", (0, -.14, -.357), (.38, .46, .006), mustard)]
    foot += [cylinder("hub", (sx * .10, -.14, -.352), .05, .012, white, sides=20) for sx in (-1, 1)] + [box("window", (0, -.14, -.354), (.10, .09, .008), black)]
    parts.append(join(name + " foot", foot))
    return group(name, parts, at, x, y)


leg("Standing leg", (.30, .0, .49), first=teal)
ball("Knee 1", (.30, 0, .90), .12, chrome, sides=24)
hose("Thigh 1", [(.30, 0, .90), (.32, 0, 1.03), (.27, 0, 1.18)], .10, chrome, 6, 18)
leg("Dancing leg", (-.93, -.20, .74), y=27, x=-8, first=mustard)
ball("Knee 2", (-.74, -.14, 1.12), .12, chrome, sides=24)
hose("Thigh 2", [(-.74, -.14, 1.12), (-.52, -.06, 1.24), (-.32, 0, 1.22)], .10, chrome, 8, 18)
finish("tvrobot")
