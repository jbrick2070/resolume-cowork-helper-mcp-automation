"""A two-channel DJ mixer, 254 mm (10 inches) wide, 300 deep, 90 high at the back, lying flat, face up. Unit: 100 mm.
Each channel from the back to the front: input switch, trim, high, mid, low, cue button, 60 mm fader. Between them two meters of 10 blocks
(7 green, 2 yellow, 1 red); master and headphone knobs; crossfader of 45 mm travel in front; sockets behind."""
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



chassis = material("graphite enamel", (.026, .029, .034), .35, .38)
top = material("top panel", (.058, .064, .074), .55, .36)
strip = material("channel strip", (.028, .031, .037), .4, .42)
cap = material("silver cap", (.60, .61, .63), 1, .28)
lines = material("white print", (.70, .70, .68), 0, .5)
blue = material("blue cap", (.010, .055, .20), .1, .32)
orange = material("orange cap", (.36, .060, .008), .1, .32)
green1, green0 = material("green light", (.008, .40, .05), 0, .3, glow=1.5), material("green dark", (.010, .075, .018), 0, .3)
yellow1 = material("yellow light", (.55, .28, .010), 0, .3, glow=1.3)
red0 = material("red dark", (.11, .008, .006), 0, .3)
cue1 = material("cue light", (.60, .13, .010), 0, .3, glow=1.4)
W, D, T = 2.54, 3.00, 0.0

# ---------------------------------------------------------------- chassis: a folded box under a thick top plate
loft("Chassis", [[(x, y, z) for x, y in rounded(W - .002 - 2 * a, D - .05 - 2 * a, .05, 4)] for a, z in ((.03, -.72), (0, -.69), (0, -.075))], chassis)
plate("Top panel", rounded(W, D, .07, 5), .08, top, (0, 0, -.04), "Z", bevel=.022, segments=3)
for s in (-1, 1):
    b = plate("Side rail " + ("left" if s < 0 else "right"), [(-1.53, -.60), (1.53, -.60), (1.53, .055), (1.47, .115), (-1.42, .115), (-1.53, .03)], .075, cap, (s * (W / 2 + .040), 0, 0), "X", bevel=.016)
    b.matrix_world = Matrix.Translation((s * (W / 2 + .040), 0, 0)) @ Matrix.Rotation(math.radians(90), 4, "Z") @ Matrix.Rotation(math.radians(90), 4, "X")
S = Bits()
for s in (-1, 1):
    for y, z in ((-1.25, -.25), (1.25, -.25), (0, -.25)):
        S.screw((s * (W / 2 + .079), y, z), (s, 0, 0), .05, y + s)
    for y in (-1.42, 1.42):
        S.screw((s * 1.19, y, .003), (0, 0, 1), .032, y * 2 + s)
feet = Bits()
for x in (-1.0, 1.0):
    for y in (-1.22, 1.22):
        feet.rod((x, y, -.71), (x, y, -.86), .15, 40, .135, soft=.02)
feet.part("Feet", rubber)

# ---------------------------------------------------------------- channels
CH, Z = .80, .012
for s in (-1, 1):
    plate("Channel strip " + ("1" if s < 0 else "2"), rounded(.66, 2.28, .05, 4, s * CH, .30), .014, strip, (0, 0, .004), "Z", bevel=.005, holes=[rounded(.05, .74, .02, 4, s * CH, -.41)])
print_, dark = Bits(), Bits()
L = [words("logo", "2-CHANNEL MIXER", (0, 1.30, .002), .072, lines, axis="Z", depth=.003)]
row = [("TRIM", 1.00, 20), ("HIGH", .69, 0), ("MID", .38, 35), ("LOW", .07, -60)]


def dial(x, y, r, lo=-135, hi=135, count=11, big=5):
    """The scale round a knob."""
    for i in range(count):
        a = math.radians(90 - (lo + (hi - lo) * i / (count - 1)))
        l = .030 if i % big == 0 else .018
        print_.bar((x + r * math.cos(a), y + r * math.sin(a), Z + .002), (x + (r + l) * math.cos(a), y + (r + l) * math.sin(a), Z + .002), .008, .005)


for s in (-1, 1):
    n = "1" if s < 0 else "2"
    x = s * CH
    L.append(words("ch" + n, "CH " + n, (x - .20, 1.335, Z), .085, lines, axis="Z", depth=.003))
    # phono / line switch
    q = Bits()
    q.rod((x + .16, 1.27, 0), (x + .16, 1.27, .045), .055, 6, soft=.008)
    q.rod((x + .16, 1.27, .04), (x + .16 + .055 * s, 1.27, .17), .020, 24, .030, soft=.012)
    q.part("Input switch " + n, chrome)
    L += [words("ph" + n, "PHONO", (x + .17, 1.385, Z), .045, lines, axis="Z", depth=.003)]
    for t, y, a in row:
        knob(t.title() + " knob " + n, (x, y, Z), .098, .17, black, orange if t == "TRIM" else blue if s < 0 else blue, lines, a if s < 0 else -a * .6 + 10, 16)
        dial(x, y, .135)
        L.append(words(t + n, t, (x + .245, y, Z), .055, lines, axis="Z", depth=.003))
    # cue button
    box("Cue button " + n, (x - .215, -.155 + .06, .05), (.15, .10, .08), cue1 if s < 0 else material("cue dark", (.16, .05, .012), 0, .35), bevel=.016, segments=3)
    L.append(words("cue" + n, "CUE", (x - .215, -.185, Z), .050, lines, axis="Z", depth=.003))
    # fader: slot, scale, stem and cap
    y = -.41
    dark.block((x, y, .001), (.055, .76, .010))
    for i in range(11):
        yy = y - .32 + .064 * i
        for k in (-1, 1):
            l = .085 if i % 5 == 0 else .05
            print_.block((x + k * (.075 + l / 2), yy, Z + .001), (l, .007, .005))
    for i, t in ((0, "0"), (5, "5"), (10, "10")):
        L.append(words("fn%s%d" % (n, i), t, (x + .205, y - .32 + .064 * i, Z), .050, lines, axis="Z", depth=.003))
    fy = y + (.20 if s < 0 else -.06)
    q = Bits()
    q.block((x, fy, .06), (.02, .06, .14))
    q.part("Fader stem " + n, steel)
    sec = [(-.095, .10), (-.095, .16), (-.070, .195), (-.020, .165), (.020, .165), (.070, .195), (.095, .16), (.095, .10)]
    c = loft("c" + n, [[(x + xx, fy + b * q_, z * 1.0) for b, z in sec] for xx, q_ in ((-.105, .94), (-.095, 1), (.095, 1), (.105, .94))], black)
    m = box("cm" + n, (x, fy, .168), (.19, .012, .010), lines)
    g = Bits()
    for k in (-1, 1):
        for i in range(3):
            g.block((x, fy + k * (.048 + i * .013), .176 + i * .006), (.18, .005, .010))
    join("Channel fader " + n, [c, m, g.part("g", strip)])

# ---------------------------------------------------------------- middle: meters, master, headphones
plate("Meter window", rounded(.44, 1.16, .04, 4, 0, .66), .016, black, (0, 0, .004), "Z", bevel=.005)
lit = {0: 6, 1: 8}
b = {"Green blocks lit": (Bits(), green1), "Green blocks dark": (Bits(), green0), "Yellow blocks lit": (Bits(), yellow1), "Red blocks": (Bits(), red0)}
for k in (0, 1):
    for i in range(10):
        n_ = "Red blocks" if i == 9 else "Yellow blocks lit" if i >= 7 and i < lit[k] else "Green blocks dark" if i >= lit[k] or i >= 7 else "Green blocks lit"
        b[n_][0].block((-.085 + .17 * k, .175 + i * .104, .020), (.115, .070, .026), .008)
for n_, (q, m) in b.items():
    q.part(n_, m)
L += [words("db%d" % i, t, (0, .175 + i * .104, .013), .038, lines, axis="Z", depth=.003) for i, t in ((0, "-20"), (3, "-10"), (6, "0"), (9, "10"))]
L += [words("ml", "L", (-.085, .108, .013), .042, lines, axis="Z", depth=.003), words("mr", "R", (.085, .108, .013), .042, lines, axis="Z", depth=.003)]
knob("Master knob", (0, -.12, .001), .135, .20, black, cap, lines, 40, 20)
dial(0, -.12, .182)
knob("Headphone knob", (-.0, -.55, .001), .098, .17, black, cap, lines, -25, 16)
dial(0, -.55, .135)
L += [words("ma", "MASTER", (0, .055, .002), .0, lines, axis="Z", depth=.003)] if 0 else []
L += [words("ma", "MASTER", (0, -.335, .002), .055, lines, axis="Z", depth=.003), words("hp", "PHONES", (0, -.735, .002), .055, lines, axis="Z", depth=.003)]
lathe("Power light", (.28, 1.30 - .0, 0), [(0, 0), (.028, 0), (.028, .012), (.018, .024), (0, .028)], material("power light", (.10, .45, 1), 0, .3, glow=2.0), sides=24)
L[0].location.x = -.06

# ---------------------------------------------------------------- crossfader
CY = -1.17
plate("Crossfader plate", rounded(1.30, .42, .05, 4, 0, CY), .016, cap, (0, 0, .006), "Z", bevel=.006, holes=[rounded(.80, .05, .02, 4, 0, CY)])
dark.block((0, CY, .001), (.82, .055, .010))
for i in range(11):
    l = .06 if i % 5 == 0 else .035
    dark.block((-.35 + .07 * i, CY + .10, .0155), (.008, l, .006))
for x in (-.58, .58):
    S.screw((x, CY - .13, .013), (0, 0, 1), .028, x)
    S.screw((x, CY + .13, .013), (0, 0, 1), .028, x + 1)
join("Crossfader letters", [words("xa", "A", (-.52, CY, .0145), .125, black, axis="Z", depth=.003), words("xb", "B", (.52, CY, .0145), .125, black, axis="Z", depth=.003)])
fx = -.09
q = Bits()
q.block((fx, CY, .06), (.06, .02, .14))
q.part("Crossfader stem", steel)
sec = [(-.085, .10), (-.085, .17), (-.060, .205), (-.018, .172), (.018, .172), (.060, .205), (.085, .17), (.085, .10)]
c = loft("c", [[(fx + b_ * q_, CY + yy, z) for b_, z in sec] for yy, q_ in ((-.125, .94), (-.115, 1), (.115, 1), (.125, .94))], black)
join("Crossfader", [c, box("cm", (fx, CY, .175), (.012, .23, .010), orange)])
print_.part("Scales", lines)
dark.part("Fader slots", black)
join("Lettering", L)

# ---------------------------------------------------------------- front edge: headphone socket, cue mix
q = Bits()
q.rod((-.95, -1.47, -.36), (-.95, -1.525, -.36), .11, 6, soft=.012)
q.rod((-.95, -1.52, -.36), (-.95, -1.56, -.36), .075, 32, soft=.012)
q.part("Headphone socket", brass)
cylinder("Headphone hole", (-.95, -1.556, -.36), .042, .012, black, axis="Y", sides=24)
for i, x in enumerate((-.50, .95)):
    knob("Front knob %d" % (i + 1), (x, -1.475, -.36), .10, .13, black, cap, lines, -30 + 50 * i, 16, "-Y")
box("Curve switch", (.35, -1.49, -.36), (.34, .035, .13), black, bevel=.012)
box("Curve switch cap", (.27, -1.52, -.36), (.10, .05, .10), cap, bevel=.012)
join("Front lettering", [words("f%d" % i, t, (x, -1.477, -.185), .065, lines) for i, (t, x) in enumerate((("PHONES", -.95), ("CUE MIX", -.50), ("CURVE", .35), ("LEVEL", .95)))])

# ---------------------------------------------------------------- back: sockets, power
R = [Bits(), Bits(), Bits()]    # shells white, red, metal
box("Back plate", (0, 1.482, -.36), (2.36, .03, .56), strip, bevel=.008)
for i, x in enumerate((1.02, .84, .62, .44, .22, .04)):
    for k, z in enumerate((-.22, -.44)):
        R[2].rod((x, 1.49, z), (x, 1.515, z), .068, 32, soft=.006)
        R[k].rod((x, 1.51, z), (x, 1.555, z), .052, 32, soft=.006)
        R[2].rod((x, 1.55, z), (x, 1.63, z), .036, 32, soft=.006)
R[0].part("White sockets", white)
R[1].part("Red sockets", red)
R[2].part("Socket metal", brass)
m = [turned("x%d" % i, (x, 1.495, -.33), [(.02, 0), (.125, 0), (.125, .03), (.105, .04), (.095, .015), (.02, .015)], cap, "Y", 48) for i, x in enumerate((-.24, -.56))]
join("Master sockets", m)
q = Bits()
for x in (-.24, -.56):
    for a in (90, 210, 330):
        q.rod((x + .045 * math.cos(math.radians(a)), 1.50, -.33 + .045 * math.sin(math.radians(a))), (x + .045 * math.cos(math.radians(a)), 1.535, -.33 + .045 * math.sin(math.radians(a))), .011, 12)
q.part("Master pins", brass)
box("Mains socket", (-.90, 1.50, -.36), (.26, .04, .20), black, bevel=.02)
q = Bits()
for x in (-.96, -.90, -.84):
    q.block((x, 1.525, -.36), (.018, .02, .06))
q.part("Mains pins", brass)
box("Mains switch", (-1.10, 1.505, -.36), (.09, .05, .17), red, bevel=.015)
join("Back lettering", [behind(words("bk%d" % i, t, (x, 1.499, z), .055, lines)) for i, (t, x, z) in enumerate((("CH 2", .93, -.585), ("CH 1", .53, -.585), ("REC", .13, -.585), ("MASTER", -.40, -.53), ("MAINS", -.92, -.53)))])
turned("Earth post", (1.13, 1.495, -.60), [(.01, 0), (.025, 0), (.025, .05), (.045, .05, 1), (.045, .09, 1), (.01, .09)], brass, "Y", 72, 12, .008)
S.part("Screws", steel)
box("Circuit board", (0, 0, -.30), (2.2, 2.6, .03), material("circuit board", (.015, .10, .05), .1, .4))
q = Bits()
for i in range(9):
    q.rod((-.9 + .22 * i, 1.05 - .3 * (i % 3), -.285), (-.9 + .22 * i, 1.05 - .3 * (i % 3), -.12), .05, 24, soft=.008)
q.part("Capacitors", blue)
crisp()
finish("mixer")
