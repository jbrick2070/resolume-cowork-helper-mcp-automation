"""One large control knob, machined from aluminium: 51 mm across the diamond knurling, 25 mm high, on an 88 mm scale plate from 0 to 10
(270 degrees of travel, five divisions a number). Its face looks at the viewer. Unit: 10 mm. Set to 7.
Under it: hexagon nut, washer, spindle; behind the plate: threaded bush, control body with three lugs."""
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



alu = material("machined aluminium", (.46, .47, .49), 1, .27)
satin = material("satin face", (.27, .28, .30), 1, .36)
bright = material("polished edge", (.70, .71, .73), 1, .16)
plate_ = material("black anodised plate", (.020, .022, .027), .55, .40)
fill = material("engraving paint", (.72, .71, .66), 0, .5)
mark = material("pointer orange", (.66, .115, .006), 0, .38, glow=.55)
ring_light = material("ring light", (.80, .24, .015), 0, .3, glow=1.2)
VALUE = 7.0
angle = lambda v: math.radians(225 - 27 * v)
at = lambda r, a, z=0.0: (r * math.cos(a), r * math.sin(a), z)

# ---------------------------------------------------------------- knurling: diamonds with small flat tops between crossing grooves
N, ROWS, R, DEEP, Z0, Z1 = 84, 18, 2.475, .075, .80, 2.12
h, st = (Z1 - Z0) / ROWS, math.pi / N
pts, faces, index = [], [], {}


def low(i, j):
    k = i % (2 * N), j
    if k not in index:
        index[k] = len(pts)
        pts.append(at(R, k[0] * st, Z0 + h * j))
    return index[k]


for j in range(ROWS + 1):
    for i in range(2 * N):
        if (i + j) % 2 == 0:
            continue
        ends = [(i - 1, j), (i, j - 1), (i + 1, j), (i, j + 1)]
        if j in (0, ROWS):
            faces.append([low(*e) for e in ends if 0 <= e[1] <= ROWS])
            continue
        c, top = [low(*e) for e in ends], len(pts)
        for di, dj in ((-.36, 0), (0, -.36), (.36, 0), (0, .36)):
            pts.append(at(R + DEEP, (i + di) * st, Z0 + h * (j + dj)))
        faces.append(list(range(top, top + 4)))
        faces += [[c[k], c[(k + 1) % 4], top + (k + 1) % 4, top + k] for k in range(4)]
faces += [[low(i, 0) for i in range(0, 2 * N, 2)], [low(i, ROWS) for i in range(ROWS % 2, 2 * N, 2)]]
shape("Knurled grip", pts, faces, alu)

# ---------------------------------------------------------------- skirt, waist, shoulder, face
turned("Skirt", (0, 0, 0), [(2.28, .06), (2.96, .06), (3.02, .10), (3.02, .20), (2.97, .25), (2.62, .40), (2.55, .47), (2.28, .47)], satin, sides=160)
turned("Waist", (0, 0, 0), [(1.2, .43), (2.50, .43), (2.50, .70), (2.44, .74), (2.44, .84), (1.2, .84)], alu, sides=160)
turned("Shoulder", (0, 0, 0), [(1.9, 2.08), (2.50, 2.08), (2.565, 2.14), (2.565, 2.24), (2.36, 2.46), (2.28, 2.485), (2.22, 2.46), (2.20, 2.40), (1.9, 2.40)], bright, sides=160)
# the face: a shallow dish with six turned grooves
deep = lambda r: 2.43 - .05 * (1 - (r / 2.19) ** 2)
dish = [(0, 2.12), (2.19, 2.12), (2.19, deep(2.19))]
for r in (2.02, 1.82, 1.62, 1.42, 1.22, 1.02):
    dish += [(r + .026, deep(r)), (r + .006, deep(r) - .03), (r - .006, deep(r) - .03), (r - .026, deep(r))]
dish += [(.5, deep(.5)), (0, deep(0))]
lathe("Turned face", (0, 0, 0), dish, satin, sides=160)
turned("Centre ring", (0, 0, 0), [(.44, 2.34), (.62, 2.34), (.62, 2.40), (.59, 2.42), (.47, 2.42), (.44, 2.40)], bright, sides=96)
lathe("Centre cap", (0, 0, 0), [(0, 2.3), (.43, 2.3), (.43, 2.40), (.36, 2.435), (.18, 2.452), (0, 2.456)], alu, sides=96)

# ---------------------------------------------------------------- pointer: one line over the face, the shoulder and the skirt
a = angle(VALUE)
q = Bits()
q.bar(at(.82, a, 2.405), at(2.16, a, 2.43), .105, .075)
q.bar(at(2.235, a, 2.475), at(2.355, a, 2.462), .105, .05)
q.bar(at(2.36, a, 2.455), at(2.56, a, 2.238), .105, .05)
q.part("Pointer on the face", mark)
q = Bits()
q.bar(at(2.60, a, .405), at(2.975, a, .245), .105, .05)
q.bar(at(3.015, a, .235), at(3.015, a, .09), .105, .05, (math.cos(a), math.sin(a), 0))
q.part("Pointer on the skirt", mark)
S, H = Bits(), Bits()
for v in (1.4, 8.6):    # grub screws in the waist
    b = angle(v)
    S.rod(at(2.3, b, .585), at(2.515, b, .585), .085, 32, soft=.012)
    H.rod(at(2.45, b, .585), at(2.519, b, .585), .045, 6)
S.part("Grub screws", steel)
H.part("Hexagon sockets", black)

# ---------------------------------------------------------------- scale plate with cut lines, filled with paint
disc = lathe("Scale plate", (0, 0, 0), [(0, -.20), (4.34, -.20), (4.40, -.15), (4.40, -.05), (4.35, 0), (0, 0)], plate_, sides=160)
tool, ink = Bits(), Bits()
for i in range(51):
    v = i / 5
    r1, w = (3.62, .062) if i % 5 == 0 else (3.44, .034)
    tool.bar(at(3.20, angle(v), 0), at(r1, angle(v), 0), w, .07)
    ink.bar(at(3.19, angle(v), -.026), at(r1 + .01, angle(v), -.026), w + .02, .03)
cut(disc, tool.part("tool", plate_))
ink.part("Scale lines", fill)
join("Numbers", [words("n%d" % v, str(v), at(3.92, angle(v), .001), .47, mark if v == VALUE else fill, axis="Z", depth=.008) for v in range(11)])
words("Lettering", "LEVEL", (0, -3.62, .001), .30, fill, axis="Z", depth=.008)
turned("Rim", (0, 0, 0), [(4.385, -.24), (4.52, -.24), (4.56, -.20), (4.56, .02), (4.52, .06), (4.42, .06), (4.385, .02)], bright, sides=160)
turned("Light ring", (0, 0, 0), [(3.05, -.04), (3.12, -.04), (3.12, .014), (3.05, .014)], ring_light, sides=160)
S = Bits()
for d in (236 + 13, 304 - 13):
    S.screw(at(4.08, math.radians(d), .012), (0, 0, 1), .15, d)
S.part("Plate screws", steel)

# ---------------------------------------------------------------- what holds it
q = Bits()
q.prism([at(.78, math.radians(60 * i))[:2] for i in range(6)], .045, .31, .05)
q.part("Hexagon nut", brass)
turned("Washer", (0, 0, 0), [(.42, -.02), (.98, -.02), (1.0, 0), (1.0, .04), (.42, .04)], steel, sides=80)
thread = [(.30, -.95)] + [(.42 if i % 2 else .465, -.95 + .042 * i) for i in range(33)] + [(.30, .40)]
turned("Threaded bush", (0, 0, 0), thread, brass, sides=64)
lathe("Spindle", (0, 0, 0), [(0, -1.0), (.29, -1.0), (.29, 1.72), (.25, 1.76), (0, 1.76)], steel, sides=56)
turned("Back nut", (0, 0, 0), [(.44, -.42), (.80, -.42), (.84, -.38), (.84, -.25), (.80, -.21), (.44, -.21)], steel, sides=6)
lathe("Control body", (0, 0, 0), [(0, -1.02), (1.10, -1.02), (1.18, -1.10), (1.18, -1.72), (0, -1.72)], bakelite, sides=112)
lathe("Metal cover", (0, 0, 0), [(0, -2.02), (.30, -2.02), (.36, -1.96), (1.06, -1.96), (1.22, -1.88), (1.22, -1.42), (0, -1.42)], steel, sides=112)
q = Bits()
for d in (45, 135, 225, 315):
    b = math.radians(d)
    q.bar(at(1.20, b, -.99), at(1.20, b, -1.50), .26, .05, (math.cos(b), math.sin(b), 0))
    q.bar(at(1.22, b, -.995), at(.92, b, -.995), .26, .05)
q.part("Cover claws", steel)
q, r = Bits(), Bits()
for x in (-.42, 0, .42):
    q.block((x, -1.42, -1.24), (.17, .66, .045))
    q.block((x, -1.78, -1.36), (.17, .045, .28))
    r.rod((x, -1.30, -1.28), (x, -1.30, -1.18), .075, 24, soft=.02)
q.part("Lugs", brass)
r.part("Rivets", copper)
box("Locating pin", (-.86, 0, -.62), (.12, .24, .86), steel, bevel=.02)

crisp()
# built lying, face up; now it looks at the viewer
bpy.context.view_layer.update()
for o in bpy.context.scene.objects:
    if o.type == "MESH":
        o.matrix_world = Matrix.Rotation(math.radians(90), 4, "X") @ o.matrix_world
finish("knob")
