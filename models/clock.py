"""A round studio wall clock of the 1930s: 40 cm across, 9 cm deep; 1 unit = 10 cm. White dial, black numerals, red
second hand. Writes clock_800, clock_841 (8:41:20) and clock_900. The hour hand moves 30 degrees an hour and half a degree a minute.
Behind the open back: a synchronous motor and its wheels."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *

dial_white = material("dial white", (.46, .44, .39), 0, .92)
ink = material("ink", (.004, .004, .005), 0, .95)
hand_red = material("hand red", (.42, .008, .004), 0, .75)
crackle = material("black crackle", (.018, .018, .020), 0, .46)


def fixed(o):
    """Bakes modifiers, place and turn into the corners, so that the part turns about the middle of the clock."""
    bpy.context.view_layer.update()
    m = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    m.transform(o.matrix_world)
    o.modifiers.clear()
    o.data = m
    o.matrix_world = Matrix()
    return o


def heavy(name, text, at, size, mat, fat=.0, depth=.012, font="C:/Windows/Fonts/ariblk.ttf"):
    c = bpy.data.curves.new(name, "FONT")
    c.font = bpy.data.fonts.load(font, check_existing=True)
    c.body, c.size, c.extrude, c.offset, c.align_x, c.resolution_u = text, size, depth, fat, "CENTER", 5
    o = bpy.data.objects.new(name, c)
    bpy.context.collection.objects.link(o)
    m = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    lo = [min(v.co[k] for v in m.vertices) for k in (0, 1)]
    hi = [max(v.co[k] for v in m.vertices) for k in (0, 1)]
    m.transform(Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, 0)))    # the middle of the ink, not of the line
    o = bpy.data.objects.new(name, m)
    o.location = at
    bpy.context.collection.objects.link(o)
    o.data.materials.append(mat)
    return turn(o, *AXES["-Y"])


def disc(r, n=64, x=0, y=0):
    return [(x + r * math.cos(2 * math.pi * i / n), y + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def wheel(name, at, teeth, r, depth, mat, spokes=5, hub=.3, rim=.80):
    """A clock wheel with real teeth and spokes."""
    line = []
    for i in range(teeth):
        for a, q in ((-.28, .90), (-.16, 1.0), (.16, 1.0), (.28, .90)):
            t = 2 * math.pi * (i + a) / teeth
            line.append((r * q * math.cos(t), r * q * math.sin(t)))
    holes, gap = [], .16
    if spokes:
        for i in range(spokes):
            a0, a1 = 2 * math.pi * i / spokes + gap, 2 * math.pi * (i + 1) / spokes - gap
            holes.append([(r * rim * math.cos(a0 + (a1 - a0) * k / 10), r * rim * math.sin(a0 + (a1 - a0) * k / 10)) for k in range(11)]
                         + [(r * hub * math.cos(a1 + (a0 - a1) * k / 5), r * hub * math.sin(a1 + (a0 - a1) * k / 5)) for k in range(6)])
    return slab(name, line, depth, mat, at=at, axis="-Y", holes=holes)


# ---- case and bezel
lathe("Case", (0, 0, 0), [(1.72, -.50), (1.86, -.50), (1.93, -.46), (1.955, -.38), (1.955, .12), (1.98, .15), (2.06, .16), (2.06, .24), (1.90, .24), (1.90, -.40), (1.72, -.40)] + [(1.72, -.50)], crackle, axis="-Y", sides=128)
lathe("Bezel", (0, 0, 0), [(2.10, .20), (2.12, .22), (2.12, .28), (2.085, .31), (2.06, .315), (2.05, .345), (2.00, .385), (1.95, .395), (1.90, .385), (1.87, .355), (1.865, .33), (1.835, .32), (1.82, .30), (1.82, .20), (2.10, .20)], chrome, axis="-Y", sides=144)
lathe("Reflector ring", (0, 0, 0), [(1.90, .10), (1.90, .19), (1.815, .19), (1.795, .12), (1.795, .10), (1.90, .10)], cream, axis="-Y", sides=128)
lathe("Dial plate", (0, 0, 0), [(1.89, .02), (1.89, .09), (1.70, .105), (0, .105), (0, .02), (1.89, .02)][::-1], dial_white, axis="-Y", sides=128)
F = -.105                                                      # where the dial's face lies
join("Bezel hinge", [cylinder("h%d" % i, (2.12, -.20, .17 * i), .045, .15, chrome, bevel=.008, sides=24) for i in (-1, 0, 1)] + [box("hp", (2.03, -.14, 0), (.16, .10, .42), chrome, bevel=.012)])
join("Bezel catch", [box("c1", (-2.12, -.20, 0), (.10, .12, .20), chrome, bevel=.02), cylinder("c2", (-2.19, -.20, 0), .06, .10, chrome, axis="-X", bevel=.012, sides=24)])

# ---- the scale
marks = []
for i in range(60):
    a, five = math.radians(90 - 6 * i), i % 5 == 0
    r0, r1, w = (1.50, 1.71, .055) if five else (1.60, 1.71, .018)
    m = box("m%d" % i, ((r0 + r1) / 2 * math.cos(a), F - .018, (r0 + r1) / 2 * math.sin(a)), (r1 - r0, .040, w), ink)
    m.rotation_euler = (0, -a, 0)
    marks.append(m)
join("Minute marks", marks)
join("Minute circles", [lathe("ci%d" % i, (0, F, 0), [(r, -.002), (r, .026), (r - .016, .026), (r - .016, -.002)], ink, axis="-Y", sides=128) for i, r in enumerate((1.735, 1.605))])
for h in range(1, 13):
    a = math.radians(90 - 30 * h)
    r = 1.19 if h not in (10, 11, 12) else 1.15
    heavy("Numeral %d" % h, str(h), (r * math.cos(a), F - .024, r * math.sin(a)), .53, ink, depth=.026)
heavy("Lettering", "STUDIO", (0, F - .012, .56), .175, ink, depth=.014)
ring("Dial eyelet", (0, F, 0), .105, .016, brass, axis="-Y", sides=48, around=10)

# ---- the hands, drawn pointing at 12
def taper(tail, tip, w0, w1, w2, wide_at):
    side = [(w0, -tail), (w1, wide_at), (w2, tip - w2 * 1.2)]
    return [(x, z) for x, z in side] + [(0, tip)] + [(-x, z) for x, z in reversed(side)]
def hub_hole(outline):
    return outline
hour = fixed(join("Hour hand", [slab("a", taper(.30, .90, .060, .120, .075, .52), .030, ink, at=(0, F - .085, 0), bevel=.008), cylinder("b", (0, F - .085, 0), .135, .032, ink, axis="-Y", bevel=.006, sides=48)]))
minute = fixed(join("Minute hand", [slab("a", taper(.36, 1.56, .040, .062, .030, .85), .026, ink, at=(0, F - .135, 0), bevel=.007), cylinder("b", (0, F - .135, 0), .110, .028, ink, axis="-Y", bevel=.006, sides=48)]))
second = fixed(join("Second hand", [slab("a", [(.024, -.50), (.011, 1.66), (-.011, 1.66), (-.024, -.50)], .014, hand_red, at=(0, F - .180, 0)), slab("c", disc(.098, 40, 0, -.50), .018, hand_red, at=(0, F - .180, 0), holes=[disc(.050, 32, 0, -.50)], bevel=.004), cylinder("b", (0, F - .180, 0), .070, .020, hand_red, axis="-Y", bevel=.005, sides=40)]))
fixed(lathe("Hand nut", (0, F - .185, 0), [(.040, -.01), (.040, .02), (.030, .032), (0, .034)], brass, axis="-Y", sides=32))
cylinder("Hand shaft", (0, F - .04, 0), .030, .30, steel, axis="Y", sides=24)

# ---- behind: movement plates, wheels, motor; the back ring leaves them open to view
lathe("Back ring", (0, 0, 0), [(1.74, .0), (1.90, .0), (1.90, .02), (1.74, .02), (1.74, 0)], iron, axis="Y", sides=96)
lathe("Dial backing", (0, 0, 0), [(1.72, .0), (1.72, .02), (0, .02), (0, 0), (1.72, 0)], black, axis="Y", sides=96)
slab("Front plate", [(-.95, -.95), (.95, -.95), (.95, .75), (.6, 1.05), (-.6, 1.05), (-.95, .75)], .05, iron, at=(0, .06, 0), axis="Y", bevel=.012)
slab("Movement plate", [(-.80, -.10), (-.42, -.62), (.80, -.66), (.80, -.44), (-.24, -.36), (-.14, -.10), (.12, .10), (.62, .34), (.58, .56), (.30, .84), (.10, .82), (.10, .62), (-.12, .22), (-.40, .60), (-.62, .54), (-.60, .30), (-.40, .10), (-.80, .10)], .045, steel, at=(0, .47, 0), axis="Y", bevel=.012)
join("Pillars", [lathe("p%d" % i, (x, .08, z), [(.06, 0), (.06, .05), (.035, .08), (.035, .30), (.06, .33), (.06, .37), (.035, .37), (.035, .44), (.06, .44), (.06, .47), (.03, .50), (0, .50)], brass, axis="Y", sides=24) for i, (x, z) in enumerate([(.70, -.55), (-.32, -.52), (.22, .72), (-.70, 0)])])
wheel("Great wheel", (0, .18, 0), 60, .52, .035, brass, 5)
wheel("Third wheel", (-.46, .25, .46), 40, .34, .035, brass, 4)
wheel("Fourth wheel", (.44, .32, .42), 48, .42, .030, brass, 5)
wheel("Motor pinion", (.52, .38, -.18), 14, .12, .10, steel, 0)
wheel("Seconds wheel", (.05, .39, -.42), 36, .30, .030, brass, 4)
join("Arbors", [cylinder("ar%d" % i, (x, .30, z), .022, .46, steel, axis="Y", bevel=.006, sides=16) for i, (x, z) in enumerate([(0, 0), (-.46, .46), (.44, .42), (.52, -.18), (.05, -.42)])])
cylinder("Motor coil", (-.95, .34, -.72), .30, .42, copper, axis="X", bevel=.03, sides=48)
join("Motor core", [box("mc%d" % i, (-.95 + .06 * i, .34, -.72), (.035, .46, .46), iron, bevel=.006) for i in range(-6, 7)] + [cylinder("mb", (-.95, .34, -.72), .12, .86, iron, axis="X", sides=24)])
box("Terminal block", (1.05, .28, -1.02), (.56, .24, .30), bakelite, bevel=.025)
join("Terminals", [lathe("t%d" % i, (.90 + .30 * i, .40, -1.02), [(.07, 0), (.07, .05), (.03, .055), (0, .055)], brass, axis="Y", sides=24) for i in range(2)])
pipe("Lead red", [(-.62, .34, -.80), (-.3, .36, -1.05), (.3, .40, -1.25), (.75, .44, -1.15), (.90, .46, -1.02)], .022, red, around=8)
pipe("Lead black", [(-.62, .34, -.64), (-.25, .40, -.92), (.4, .42, -1.12), (.95, .50, -1.22), (1.20, .46, -1.02)], .022, rubber, around=8)
wood_back = lathe("Case screws", (0, .50, 1.80), [(.05, 0), (.05, .015), (.035, .03), (0, .032)], steel, axis="Y", sides=20)
join("Case screws", around(wood_back, 6, axis="Y", start=30))
join("Hanging lug", [slab("hl", [(-.20, -.12), (.20, -.12), (.14, .20), (-.14, .20)], .05, steel, at=(0, .46, 2.02), axis="Y", bevel=.012, holes=[disc(.065, 24, 0, .07)])])

for name, h, m, s in (("clock_800", 8, 0, 0), ("clock_841", 8, 41, 20), ("clock_900", 9, 0, 0)):
    second.rotation_euler = (0, math.radians(6 * s), 0)
    minute.rotation_euler = (0, math.radians(6 * (m + s / 60)), 0)
    hour.rotation_euler = (0, math.radians(30 * (h + (m + s / 60) / 60)), 0)
    print("SHOP hands %02d:%02d:%02d: hour %.2f, minute %.2f, second %.2f degrees" % (h, m, s, *[math.degrees(o.rotation_euler[1]) for o in (hour, minute, second)]))
    finish(name)
