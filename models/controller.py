"""A clip-launch controller, 420 x 335 mm, 45 high, lying flat. Unit: 100 mm; the top is height 0.
Eight columns by five rows of lit pads, a scene column, stop and track buttons, nine faders of 84 mm travel (eight tracks and the master),
eight knobs with rings of 15 lights on the right, a transport and a crossfader."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *

# ---------------------------------------------------------------- helpers
def loft(name, rings, mat, loop=False, at=(0, 0, 0)):
    """A skin over rings of points, all with the same number of corners. loop: the last ring joins the first."""
    n, pts, faces = len(rings[0]), [p for r in rings for p in r], []
    for a in range(len(rings) - (0 if loop else 1)):
        b = (a + 1) % len(rings)
        faces += [(a * n + i, a * n + (i + 1) % n, b * n + (i + 1) % n, b * n + i) for i in range(n)]
    if not loop:
        faces += [tuple(range(n)), tuple(range(len(pts) - n, len(pts)))]
    return shape(name, pts, faces, mat, at)


def rounded(w, h, r, k=6, cx=0, cy=0):
    """Outline of a rectangle w x h with round corners."""
    return [(cx + sx * (w / 2 - r) + r * math.cos(a), cy + sy * (h / 2 - r) + r * math.sin(a))
            for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)) for a in [math.radians(a0 + 90 * i / k) for i in range(k + 1)]]


def turned(name, at, section, mat, axis="Z", sides=96, flutes=0, deep=0.0):
    """A hoop: its section (radius, height[, grip]) is a closed loop. flutes: grooves for the fingers where grip = 1."""
    cut_ = lambda s, i: s[0] - (deep * (.5 - .5 * math.cos(flutes * 2 * math.pi * i / sides)) * s[2] if len(s) > 2 else 0)
    rings = [[(cut_(s, i) * math.cos(2 * math.pi * i / sides), cut_(s, i) * math.sin(2 * math.pi * i / sides), s[1]) for i in range(sides)] for s in section]
    return turn(loft(name, rings, mat, True, at), *AXES[axis])


def behind(o):
    """Lettering that faces the back."""
    return turn(o, 90, 0, 180)


def plate(name, outline, depth, mat, at=(0, 0, 0), axis="-Y", bevel=0.0, holes=(), segments=2):
    """slab(), welded first, so that its edges really get their bevel."""
    o = slab(name, outline, depth, mat, at, axis, 0, holes)
    m = bmesh.new()
    m.from_mesh(o.data)
    bmesh.ops.remove_doubles(m, verts=m.verts, dist=1e-5)
    bmesh.ops.dissolve_limit(m, angle_limit=math.radians(1), verts=m.verts, edges=m.edges)
    bmesh.ops.recalc_face_normals(m, faces=m.faces)
    m.to_mesh(o.data)
    m.free()
    if bevel:
        b = o.modifiers.new("bevel", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = bevel, segments, "ANGLE", math.radians(35)
    return o


class Bits:
    """Many small solids as one part, without a thousand slow calls."""
    def __init__(self):
        self.p, self.f = [], []

    def add(self, pts, faces):
        n = len(self.p)
        self.p += [tuple(p) for p in pts]
        self.f += [tuple(i + n for i in f) for f in faces]

    def block(self, at, size, chamfer=0.0):
        """chamfer: sloping edges at the top."""
        x, y, z = at
        a, b, c = (s / 2 for s in size)
        rows = [(a, b, -c), (a, b, c - chamfer), (a - chamfer, b - chamfer, c)] if chamfer else [(a, b, -c), (a, b, c)]
        pts = [(x + i * p, y + j * q, z + h) for p, q, h in rows for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        self.add(pts, [(3, 2, 1, 0), tuple(range(len(pts) - 4, len(pts)))] + [(m * 4 + i, m * 4 + (i + 1) % 4, m * 4 + 4 + (i + 1) % 4, m * 4 + 4 + i) for m in range(len(rows) - 1) for i in range(4)])

    def bar(self, a, b, wide, thick, up=(0, 0, 1)):
        """A flat bar from a to b."""
        a, b = Vector(a), Vector(b)
        s = (b - a).cross(Vector(up)).normalized() * wide / 2
        t = s.cross(b - a).normalized() * thick / 2
        self.add([p + i * s + j * t for p in (a, b) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [(0, 1, 2, 3), (4, 5, 6, 7)] + [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)])

    def rod(self, a, b, r, sides=12, r2=None, soft=0.0, half=None):
        """From a to b; soft rounds the end at b; half = angle: only half a disc, for a slotted screw."""
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        u = d.orthogonal().normalized() if abs(d.x) > .9 else d.cross(Vector((1, 0, 0))).normalized()
        w, r2 = d.cross(u), r if r2 is None else r2
        span, turn0 = (math.pi, half) if half is not None else (2 * math.pi, 0)
        k = sides + 1 if half is not None else sides
        ring_ = lambda c, q: [c + (u * math.cos(turn0 + span * i / sides) + w * math.sin(turn0 + span * i / sides)) * q for i in range(k)]
        rows = [ring_(a, r)] + ([ring_(b - d * soft, r2), ring_(b, r2 - soft)] if soft else [ring_(b, r2)])
        pts = [p for q in rows for p in q]
        faces = [tuple(range(k)), tuple(range(len(pts) - k, len(pts)))]
        for m in range(len(rows) - 1):
            faces += [(m * k + i, m * k + (i + 1) % k, m * k + k + (i + 1) % k, m * k + k + i) for i in range(k)]
        self.add(pts, faces)

    def screw(self, at, out, r, angle=.5):
        """A slotted head: a disc and two half discs on it."""
        at, out = Vector(at), Vector(out)
        u = out.orthogonal().normalized() if abs(out.x) > .9 else out.cross(Vector((1, 0, 0))).normalized()
        side = u * -math.sin(angle) + out.cross(u) * math.cos(angle)
        self.rod(at - out * r * .3, at + out * r * .25, r, 20)
        for s, h in ((1, angle), (-1, angle + math.pi)):
            self.rod(at + side * s * r * .12 + out * r * .2, at + side * s * r * .12 + out * r * .5, r * .86, 12, half=h, soft=r * .12)

    def prism(self, outline, low, high, soft=0.0):
        """A flat outline (x, y), standing from low to high; soft slopes the upper edge (outlines round their own middle)."""
        k, cx, cy = len(outline), sum(p[0] for p in outline) / len(outline), sum(p[1] for p in outline) / len(outline)
        size = max(math.hypot(p[0] - cx, p[1] - cy) for p in outline)
        rows = [(low, 1), (high - soft, 1), (high, 1 - soft / size)] if soft else [(low, 1), (high, 1)]
        self.add([(cx + (x - cx) * q, cy + (y - cy) * q, z) for z, q in rows for x, y in outline],
                 [tuple(range(k)), tuple(range(len(rows) * k - k, len(rows) * k))] + [(m * k + i, m * k + (i + 1) % k, m * k + k + (i + 1) % k, m * k + k + i) for m in range(len(rows) - 1) for i in range(k)])

    def part(self, name, mat):
        return shape(name, self.p, self.f, mat)


def crisp(sharp=35):
    """Before finish(): large flat faces keep their own direction, so that only the bevels look round."""
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(sharp))
        m = o.modifiers.new("weights", "WEIGHTED_NORMAL")
        m.keep_sharp, m.weight = True, 60
        bpy.ops.object.modifier_apply(modifier=m.name)


def arc(cx, cy, r, a0, a1, n=10):
    """Points along part of a circle, in degrees."""
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def knob(name, at, r, high, mat, cap, line, angle=0.0, flutes=18, axis="Z"):
    """A fluted knob with a metal cap and a pointer line; angle 0 points up, clockwise is positive."""
    k = turned(name, (0, 0, 0), [(r * .2, 0), (r * 1.14, 0), (r * 1.14, r * .10), (r * 1.02, r * .18), (r, r * .2, 1), (r * .94, high - r * .12, 1), (r * .84, high), (r * .2, high)], mat, "Z", flutes * 6, flutes, r * .13)
    c = lathe("cap", (0, 0, 0), [(0, high - r * .1), (r * .70, high - r * .1), (r * .70, high + r * .02), (r * .64, high + r * .07), (0, high + r * .07)], cap, sides=48)
    b = Bits()
    b.block((0, r * .62, high + r * .06), (r * .15, r * .72, r * .10), r * .02)
    b.block((0, r * 1.03, r * .16), (r * .15, r * .2, r * .10))
    o = join(name, [k, c, b.part("line", line)])
    o.matrix_world = Matrix.Translation(at) @ turn_of(axis) @ Matrix.Rotation(-math.radians(angle), 4, "Z")
    return o


def turn_of(axis):
    return Matrix.Rotation(math.radians(AXES[axis][0]), 4, "X") @ Matrix.Rotation(math.radians(AXES[axis][1]), 4, "Y")



body = material("graphite plastic", (.020, .022, .026), .15, .42)
deck = material("deck", (.040, .044, .052), .5, .38)
frame = material("aluminium frame", (.55, .56, .58), 1, .30)
lines = material("white print", (.66, .66, .64), 0, .5)
grip = material("fader cap", (.030, .032, .036), .1, .30)
LIT = {"cyan": (.002, .24, .32), "blue": (.004, .045, .50), "magenta": (.40, .004, .19), "green": (.004, .27, .025), "amber": (.44, .125, .003), "red": (.42, .006, .004), "violet": (.115, .014, .46)}
lit = {k: material(k + " pad", v, 0, .30, glow=1.05) for k, v in LIT.items()}
off = material("pad off", (.055, .060, .070), 0, .34)
led1, led0 = material("ring light", (.05, .55, .75), 0, .3, glow=2.2), material("ring dark", (.035, .04, .045), 0, .4)
amber1 = material("ring amber", (.75, .27, .015), 0, .3, glow=2.0)
W, D = 4.20, 3.35

# ---------------------------------------------------------------- body
loft("Body", [[(x, y, z) for x, y in rounded(W - 2 * a, D - 2 * a, .13, 6)] for a, z in ((.16, -.46), (.06, -.44), (.0, -.30), (.0, -.075), (.012, -.06))], body)
plate("Frame", rounded(W, D, .13, 8), .055, frame, (0, 0, -.032), "Z", bevel=.016, holes=[rounded(W - .10, D - .10, .09, 8)])
plate("Deck", rounded(W - .108, D - .108, .086, 8), .06, deck, (0, 0, -.030), "Z", bevel=.008)
S = Bits()
for x in (-1.96, 1.96):
    for y in (-1.54, 1.54):
        S.screw((x, y, .002), (0, 0, 1), .032, x + y)
feet = Bits()
for x in (-1.75, 1.75):
    for y in (-1.3, 1.3):
        feet.rod((x, y, -.45), (x, y, -.53), .14, 40, .125, soft=.02)
        S.screw((x * .82, y, -.462), (0, 0, -1), .04, x)
feet.part("Feet", rubber)

# ---------------------------------------------------------------- pads
PX, PY = [-1.80 + .335 * i for i in range(8)], [1.36 - .265 * i for i in range(5)]
rows = ["cyan blue cyan . blue cyan blue cyan", "magenta violet magenta violet . magenta violet violet", "green . green cyan green green . green",
        "amber amber red amber amber red amber .", "blue violet . magenta blue green blue magenta"]
pads, wells = {}, Bits()
for y, r in zip(PY, rows):
    for x, c in zip(PX, r.split()):
        pads.setdefault(c, Bits()).prism(rounded(.285, .215, .030, 4, x, y), -.01, .062, .020)
        wells.prism(rounded(.309, .239, .036, 4, x, y), -.02, .006)
for c, q in pads.items():
    q.part("Pads " + ("off" if c == "." else c), off if c == "." else lit[c])
SX = .925
q = Bits()
for y in PY:
    wells.prism(rounded(.224, .224, .036, 4, SX, y), -.02, .006)
    q.prism(rounded(.20, .20, .030, 4, SX, y), -.01, .055, .018)
q.part("Scene buttons", off)
q = Bits()
for i, y in enumerate(PY):
    q.prism([(SX - .035, y - .05), (SX + .05, y), (SX - .035, y + .05)], .050, .060)
q.part("Scene signs", lit["green"])
# a row of stop buttons, then three rows of small track buttons
b1, b2, sg = Bits(), {k: Bits() for k in ("amber", "blue", "red", "off")}, Bits()
for i, x in enumerate(PX + [SX]):
    b1.prism(rounded(.20 if i < 8 else .20, .085, .02, 3, x, .075), -.01, .040, .012)
    sg.block((x, .075, .041), (.036, .036, .006))
    if i < 8:
        for k, (y, c) in enumerate(((-.055, "amber" if i not in (3, 6) else "off"), (-.165, "blue" if i == 2 else "off"), (-.275, "red" if i in (0, 5) else "off"))):
            b2[c].prism(rounded(.20, .075, .02, 3, x, y), -.01, .038, .012)
b1.part("Stop buttons", off)
sg.part("Stop signs", lines)
for c, q in b2.items():
    q.part("Track buttons " + c, off if c == "off" else lit[c])
L = [words("n%d" % i, str(i + 1), (x, -.055, .0385), .060, black if i not in (3, 6) else lines, axis="Z", depth=.002) for i, x in enumerate(PX)]
for i, x in enumerate(PX):
    L += [words("s%d" % i, "S", (x, -.165, .0385), .050, lines, axis="Z", depth=.002)]
L += [words("ma", "MASTER", (SX, -.165, .002), .055, lines, axis="Z", depth=.003), words("st", "SCENE", (SX, 1.545, .002), .055, lines, axis="Z", depth=.003), words("cl", "CLIP LAUNCH", (-.63, 1.555, .002), .065, lines, axis="Z", depth=.003)]

# ---------------------------------------------------------------- nine faders
FY, FL = -.95, .98
slots, marks, stems, caps = Bits(), Bits(), Bits(), []
for i, (x, v) in enumerate(zip(PX + [SX], (.82, .55, .70, .20, .62, .90, .35, .74, .80))):
    slots.block((x, FY, .000), (.040, FL, .012))
    for k in range(11):
        l = .060 if k % 5 == 0 else .034
        for s in (-1, 1):
            marks.block((x + s * (.045 + l / 2), FY - .42 + .084 * k, .003), (l, .007, .006))
    y = FY - .42 + .84 * v
    stems.block((x, y, .05), (.018, .05, .11))
    w = .105 if i < 8 else .115
    sec = [(-.080, .085), (-.080, .135), (-.058, .165), (-.016, .140), (.016, .140), (.058, .165), (.080, .135), (.080, .085)]
    c = loft("c%d" % i, [[(x + xx * w, y + b * q_, z) for b, z in sec] for xx, q_ in ((-1, .93), (-.9, 1), (.9, 1), (1, .93))], grip if i < 8 else frame)
    caps.append(join("Fader cap %d" % (i + 1), [c, box("m%d" % i, (x, y, .143), (w * 1.8, .010, .008), lines if i < 8 else red)]))
slots.part("Fader slots", black)
marks.part("Fader scales", lines)
stems.part("Fader stems", steel)

# ---------------------------------------------------------------- eight knobs with light rings
on, am, dk = Bits(), Bits(), Bits()
for i, v in enumerate((11, 6, 14, 3, 8, 12, 5, 9)):
    x, y = 1.385 + .43 * (i % 2), 1.30 - .385 * (i // 2)
    knob("Knob %d" % (i + 1), (x, y, .0), .098, .165, black, frame if i < 4 else grip, lines, -135 + 270 * v / 14, 18)
    turned("Ring bed %d" % (i + 1), (x, y, -.01), [(.120, 0), (.176, 0), (.176, .016), (.120, .016)], body, "Z", 72)
    for k in range(15):
        a = 225 - 270 * k / 14
        p, q_ = arc(x, y, .137, a - 6.5, a + 6.5, 2), arc(x, y, .162, a + 6.5, a - 6.5, 2)
        (dk if k > v else am if i in (2, 5) else on).prism(p + q_, .002, .013)
on.part("Ring lights", led1)
am.part("Ring lights amber", amber1)
dk.part("Ring lights off", led0)
L += [words("dv", "DEVICE CONTROL", (1.60, 1.555, .002), .060, lines, axis="Z", depth=.003)]

# ---------------------------------------------------------------- transport, arrows, crossfader
tr, sig = {"green": Bits(), "off": Bits(), "red": Bits()}, Bits()
for x, c in ((1.33, "green"), (1.60, "off"), (1.87, "red")):
    wells.prism(rounded(.244, .184, .03, 4, x, -.235), -.02, .006)
    tr[c].prism(rounded(.22, .16, .025, 4, x, -.235), -.01, .052, .016)
sig.prism([(1.33 - .03, -.235 - .042), (1.33 + .045, -.235), (1.33 - .03, -.235 + .042)], .048, .058)
sig.block((1.60, -.235, .053), (.07, .07, .010))
sig.prism(arc(1.87, -.235, .038, 0, 345, 23), .048, .058)
for c, q in tr.items():
    q.part({"green": "Play button", "off": "Stop button", "red": "Record button"}[c], off if c == "off" else lit[c])
q = Bits()
for dx, dy, a in ((0, .125, 90), (0, -.125, 270), (-.155, 0, 180), (.155, 0, 0)):
    x, y = 1.60 + dx, -.64 + dy
    q.prism(rounded(.135, .105, .02, 3, x, y), -.01, .042, .012)
    sig.prism([(x + .030 * math.cos(math.radians(a + t)), y + .030 * math.sin(math.radians(a + t))) for t in (0, 120, 240)], .040, .048)
q.part("Arrow buttons", off)
sig.part("Button signs", lines)
wells.part("Pad wells", black)
CY = -1.24
plate("Crossfader plate", rounded(.86, .36, .04, 4, 1.60, CY), .014, frame, (0, 0, .004), "Z", bevel=.005, holes=[rounded(.62, .04, .015, 4, 1.60, CY)])
q = Bits()
q.block((1.60, CY, .000), (.64, .044, .010))
for i in range(9):
    q.block((1.60 - .26 + .065 * i, CY + .085, .012), (.007, .055 if i % 4 == 0 else .030, .006))
q.part("Crossfader slot", black)
join("Crossfader letters", [words("xa", "A", (1.225, CY, .0115), .10, black, axis="Z", depth=.003), words("xb", "B", (1.975, CY, .0115), .10, black, axis="Z", depth=.003)])
fx = 1.66
q = Bits()
q.block((fx, CY, .05), (.05, .018, .11))
q.part("Crossfader stem", steel)
sec = [(-.075, .085), (-.075, .145), (-.052, .175), (-.016, .148), (.016, .148), (.052, .175), (.075, .145), (.075, .085)]
join("Crossfader", [loft("c", [[(fx + b * q_, CY + yy, z) for b, z in sec] for yy, q_ in ((-.110, .93), (-.100, 1), (.100, 1), (.110, .93))], grip), box("cm", (fx, CY, .150), (.010, .20, .008), lines)])
L += [words("xf", "CROSSFADER", (1.60, -1.50, .002), .055, lines, axis="Z", depth=.003), words("bk", "BANK", (1.60, -.64, .002), .050, lines, axis="Z", depth=.003)]
join("Lettering", L)

# ---------------------------------------------------------------- back and inside
box("Socket plate", (0, 1.668, -.20), (2.6, .03, .22), black, bevel=.006)
box("USB socket", (-.95, 1.685, -.20), (.15, .03, .13), frame, bevel=.012)
box("USB tongue", (-.95, 1.698, -.20), (.07, .012, .05), white)
q, h = Bits(), Bits()
for x in (-.35, .15):
    q.rod((x, 1.67, -.20), (x, 1.73, -.20), .085, 6, soft=.01)
    q.rod((x, 1.72, -.20), (x, 1.755, -.20), .062, 32, soft=.008)
    h.rod((x, 1.75, -.20), (x, 1.759, -.20), .034, 24)
q.part("Pedal sockets", frame)
h.part("Pedal holes", black)
turned("Power socket", (.62, 1.675, -.20), [(.025, 0), (.055, 0), (.055, .035), (.025, .035)], rubber, "Y", 40)
box("Power switch", (1.02, 1.69, -.20), (.18, .04, .11), red, bevel=.012)
join("Back lettering", [behind(words("b%d" % i, t, (x, 1.682, -.335), .060, lines)) for i, (t, x) in enumerate((("USB", -.95), ("PEDALS", -.10), ("9 V", .62), ("POWER", 1.02)))])
box("Circuit board", (-.1, 0, -.24), (3.6, 2.9, .03), material("circuit board", (.015, .10, .05), .1, .4))
q = Bits()
for i in range(5):
    q.block((-1.3 + .6 * i, .2 * (i % 2), -.205), (.32, .32, .04))
q.part("Chips", black)
box("Bottom plate", (0, 0, -.452), (3.5, 2.7, .02), iron, bevel=.006)
S.part("Screws", steel)
crisp()
finish("controller")
