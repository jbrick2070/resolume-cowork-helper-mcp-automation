"""A right robot hand, upright, palm towards the viewer, relaxed and slightly open. Unit: 10 mm.
Finger segments 45, 25 and 32 mm (little finger shorter), about 17 mm wide, knuckles 22 mm apart, palm 84 mm wide, thumb 38, 32 and 35 mm.
Every finger is a chain of forks, tongues and pins with a brass pulley in each joint; two steel tendons a finger run over the palm
through the wrist to the drives in the forearm; four small pistons on the back hold the fingers open."""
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


def oval(cx, cz, w, h, y, n=2.0, count=128, flat=False):
    """A ring, upright at depth y (or flat at height y), from an ellipse (n = 2) to a rectangle with round corners (n = 16)."""
    out = []
    for i in range(count):
        a = 2 * math.pi * (i + .5) / count
        r = (abs(math.cos(a) / w) ** n + abs(math.sin(a) / h) ** n) ** (-1 / n)
        p = cx + r * math.cos(a), cz + r * math.sin(a)
        out.append((p[0], p[1], y) if flat else (p[0], y, p[1]))
    return out


def rounded(w, h, r, k=6, cx=0, cy=0):
    """Outline of a rectangle w x h with round corners."""
    return [(cx + sx * (w / 2 - r) + r * math.cos(a), cy + sy * (h / 2 - r) + r * math.sin(a))
            for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)) for a in [math.radians(a0 + 90 * i / k) for i in range(k + 1)]]


def turned(name, at, section, mat, axis="Z", sides=96, flutes=0, deep=0.0):
    """A hoop: its section (radius, height[, grip]) is a closed loop. flutes: grooves for the fingers where grip = 1."""
    cut_ = lambda s, i: s[0] - (deep * (.5 - .5 * math.cos(flutes * 2 * math.pi * i / sides)) * s[2] if len(s) > 2 else 0)
    rings = [[(cut_(s, i) * math.cos(2 * math.pi * i / sides), cut_(s, i) * math.sin(2 * math.pi * i / sides), s[1]) for i in range(sides)] for s in section]
    return turn(loft(name, rings, mat, True, at), *AXES[axis])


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



alu = material("satin aluminium", (.50, .51, .53), 1, .30)
gun = material("gunmetal", (.13, .14, .16), .95, .37)
dark = material("dark anodised", (.045, .050, .060), .8, .36)
pad = material("rubber pad", (.026, .026, .029), 0, .60)
gold = material("anodised gold", (.72, .40, .10), 1, .30)
eye = material("sensor light", (.02, .55, .85), 0, .3, glow=2.4)
Rx, Ry, Rz = (lambda a, k=k: Matrix.Rotation(math.radians(a), 4, k) for k in "XYZ")
Tr = lambda x, y, z: Matrix.Translation((x, y, z))


def place(o, m):
    bpy.context.view_layer.update()
    o.matrix_world = m @ o.matrix_world
    return o


def cheek(name, z0, r0, z1, r1, thick, x, mat, waist=0.0, holes=()):
    """An upright plate with round ends, seen from the side: ends at heights z0 and z1."""
    out = [(-z, y) for y, z in arc(0, z1, r1, 0, 180, 12)] + ([(-(z0 + z1) / 2, -waist)] if waist else []) + [(-z, y) for y, z in arc(0, z0, r0, 180, 360, 12)] + ([(-(z0 + z1) / 2, waist)] if waist else [])
    return plate(name, out, thick, mat, (x, 0, 0), "X", bevel=min(.05, thick * .2), holes=[[(-z, y) for y, z in arc(0, hz, hr, 0, 340, 17)] for hz, hr in holes])


def smooth(points, times=2):
    """Cuts the corners of an outline."""
    for _ in range(times):
        points = [(p[0] * a + q[0] * (1 - a), p[1] * a + q[1] * (1 - a)) for p, q in zip(points, points[1:] + points[:1]) for a in (.75, .25)]
    return points


def segment(name, L, s, m, tip=False):
    """One bone: tongue with pulley below, fork above, body, rubber pad in front, dark cover behind. s = scale of its section."""
    f = [cheek("t%d" % k, 0, .52 * s, 1.0 * s, .46 * s, .22 * s, k * .30 * s, alu) for k in (-1, 1)]
    lo, hi = .70 * s, (L - .72 * s if not tip else 1.45 * s)
    prof = [(.60, .44, lo), (.72, .56, lo + .10 * s), (.76, .60, lo + .22 * s), (.70, .53, (lo + hi) / 2), (.74, .57, hi - .20 * s), (.70, .54, hi - .08 * s), (.58, .42, hi)]
    f.append(loft("body", [oval(0, .04 * s, w * s, d * s, z, 5, 48, flat=True) for w, d, z in prof], alu))
    if not tip:
        f += [cheek("c%d" % k, L - 1.15 * s, .40 * s, L, .54 * s, .24 * s, k * .62 * s, alu) for k in (-1, 1)]
    out = [place(join(name + " frame", f), m)]
    q = Bits()
    if tip:
        rings, k = [], 26
        for i in range(k + 1):
            t = i / k
            r = max(.05, (1 - t ** 3.2) ** .5) * (1 + (.022 * math.cos(i * math.pi) if 3 < i < 20 else 0))
            rings.append(oval(0, (.02 - .10 * t) * s, .77 * s * r, .64 * s * r, 1.36 * s + (L - 1.36 * s) * t, 2.7, 48, flat=True))
        out.append(place(loft(name + " rubber tip", rings, pad), m))
        nail = box(name + " nail", (0, .60 * s, 1.36 * s + (L - 1.36 * s) * .42), (.86 * s, .12 * s, (L - 1.36 * s) * .62), alu, bevel=.05 * s, segments=3)
        out.append(place(turn(nail, 7), m))
    else:
        z0, z1 = lo + .16 * s, hi - .16 * s
        p = [box("p", (0, -.60 * s, (z0 + z1) / 2), (.80 * s, .22 * s, z1 - z0), pad, bevel=.07 * s, segments=3)]
        n = max(2, int((z1 - z0) / (.21 * s)))
        for i in range(n):
            q.block((0, -.72 * s, z0 + (z1 - z0) * (i + .5) / n), (.62 * s, .10 * s, .09 * s), .02 * s)
        out.append(place(join(name + " pad", p + [q.part("r", pad)]), m))
        c = [box("k", (0, .66 * s, (z0 + z1) / 2), (1.02 * s, .16 * s, z1 - z0), dark, bevel=.05 * s, segments=2)]
        q = Bits()
        for z in ((z0 + z1) / 2,) if z1 - z0 < 1.2 * s else (z0 + .25 * s, z1 - .25 * s):
            q.screw((0, .745 * s, z), (0, 1, 0), .13 * s, z)
        out.append(place(join(name + " cover", c + [q.part("s", chrome)]), m))
    # the pin, its heads, the pulley and the angle sensor
    q = Bits()
    q.rod((-.80 * s, 0, 0), (.80 * s, 0, 0), .17 * s, 32)
    for k in (-1, 1):
        q.rod((k * .73 * s, 0, 0), (k * .87 * s, 0, 0), .30 * s, 32, soft=.03 * s)
        q.rod((k * .86 * s, 0, 0), (k * .92 * s, 0, 0), .16 * s, 6)
    place(q.part(name + " pin", chrome), m)
    place(turned(name + " pulley", (-.12 * s, 0, 0), [(.16 * s, 0), (.50 * s, 0), (.50 * s, .05 * s), (.40 * s, .09 * s), (.40 * s, .15 * s), (.50 * s, .19 * s), (.50 * s, .24 * s), (.16 * s, .24 * s)], gold, "X", 40), m)
    q = Bits()
    for k in (-1, 1):
        q.rod((k * .91 * s, 0, 0), (k * .935 * s, 0, 0), .075 * s, 16)
    place(q.part(name + " sensor", eye), m)
    return out


eyelets, tendons, joints = Bits(), [], {}


def gather(name, *ends):
    """All parts whose names end like this become one part; returns it."""
    p = [o for o in bpy.context.scene.objects if o.name.startswith(name[0]) and o.name.endswith(tuple(ends))]
    bpy.context.view_layer.update()
    return join(name[1], p)


def finger(name, base, lengths, s, bends, fork=True):
    """base = matrix of the knuckle; bends = angles of the three joints, forwards."""
    ways, m = {-1: [], 1: []}, base
    if fork:
        parts = [cheek("fk%d" % k, -1.7 * s, .50 * s, 0, .56 * s, .26 * s, k * .63 * s, alu) for k in (-1, 1)] + [box("bk", (0, 0, -1.55 * s), (1.50 * s, 1.35 * s, 1.0 * s), dark, bevel=.10 * s)]
        place(join(name + " knuckle", parts), base)
    for i, (L, b) in enumerate(zip(lengths, bends)):
        m = m @ Rx(b)
        segment("%s %s" % (name, ("lower bone", "middle bone", "tip")[i]), L, s, m, i == 2)
        joints[name, i] = m
        for k in (-1, 1):
            hi = L - .80 * s if i < 2 else 1.30 * s
            pts = [(k * .56 * s, -.56 * s, .10 * s), (k * .58 * s, -.70 * s, .85 * s)] + ([(k * .58 * s, -.70 * s, hi)] if hi - .85 * s > .5 else [])
            ways[k] += [m @ Vector(p) for p in pts]
            for p in pts[1:]:
                a, b_ = m @ Vector((p[0], p[1] + .02, p[2] - .09 * s)), m @ Vector((p[0], p[1] + .02, p[2] + .09 * s))
                eyelets.rod(a, b_, .12 * s, 16)
        m = m @ Tr(0, 0, L)
    return ways


# ---------------------------------------------------------------- palm: two plates on a dark core, windows, rubber pads
out = smooth([(2.5, -.5), (3.1, 1.2), (3.3, 3.4), (4.15, 5.4), (4.35, 7.6), (3.9, 8.35), (2.0, 8.8), (0, 8.95), (-2.0, 8.4), (-3.9, 7.45), (-4.30, 6.6), (-4.1, 4.6), (-3.3, 1.6), (-2.5, -.5)])
win = [smooth(w) for w in ([(.35, 3.6), (1.70, 3.7), (2.55, 6.7), (.45, 6.8)], [(-.35, 3.6), (-1.60, 3.5), (-2.35, 6.4), (-.45, 6.8)], [(-1.3, .9), (1.3, .9), (1.5, 2.6), (-1.5, 2.6)])]
inner = lambda q, up=0: [(x * q, 4.2 + (z - 4.2) * q) for x, z in out]
plate("Palm plate", out, .30, gun, (0, -1.02, 0), "-Y", bevel=.07, holes=win)
plate("Palm core", inner(.93), 1.56, dark, (0, 0, 0), "-Y", bevel=.10)
pan = [plate("pn%d" % i, smooth(o), .16, alu, (0, -1.235, 0), "-Y", bevel=.05) for i, o in enumerate((
    [(-3.85, 6.7), (-3.7, 7.3), (-1.9, 8.2), (0, 8.65), (1.9, 8.55), (3.75, 8.1), (4.1, 7.5), (4.0, 6.95), (2.9, 7.05), (0, 7.2), (-2.5, 6.55)],
    [(-3.25, 1.7), (-1.95, 2.1), (-2.3, 4.3), (-2.75, 6.1), (-4.05, 6.35), (-4.05, 4.6)],
    [(3.05, .5), (1.65, .2), (1.5, 3.3), (3.2, 4.1)]))]
join("Palm panels", pan)
back = plate("Back plate", [(-x, z) for x, z in out], .30, gun, (0, 1.02, 0), "-Y", bevel=.07, holes=[smooth(w) for w in ([(-2.9, 4.2), (2.9, 4.2), (3.1, 5.0), (-3.1, 5.0)], [(-2.0, 1.0), (2.0, 1.0), (2.4, 3.3), (-2.4, 3.3)])])
back.matrix_world = Matrix.Translation((0, 1.02, 0)) @ Rz(180) @ Rx(90)
rub = [plate("rb0", smooth([(-3.45, 2.7), (-2.2, 2.9), (-2.75, 5.6), (-3.95, 6.0), (-3.9, 4.6)]), .26, pad, (0, -1.38, 0), "-Y", bevel=.08), plate("rb1", smooth([(3.0, 1.2), (2.0, .6), (1.95, 3.0), (2.95, 3.4)]), .26, pad, (0, -1.38, 0), "-Y", bevel=.08)]
r = Bits()
for i in range(8):
    r.bar((-3.62 + .02 * i, -1.515, 3.15 + .34 * i), (-2.52 - .06 * i, -1.515, 3.15 + .34 * i), .12, .10, (0, 1, 0))
for i in range(6):
    r.bar((2.16, -1.515, 1.25 + .33 * i), (2.82, -1.515, 1.25 + .33 * i), .12, .10, (0, 1, 0))
join("Palm pads", rub + [r.part("rr", pad)])
S = Bits()
for x, z in ((2.35, .0), (-2.35, .1), (3.75, 5.7), (0, 3.05), (-1.62, 3.05), (0, 6.75)):
    S.screw((x, -1.18, z), (0, -1, 0), .19, x + z)
for x, z in ((3.85, 7.55), (0, 8.33), (-3.5, 7.15), (2.05, 7.75), (-2.05, 7.35), (-3.0, 2.2), (-3.6, 6.1), (2.4, .62), (2.9, 3.62)):
    S.screw((x, -1.32, z), (0, -1, 0), .15, x + z)
for x, z in ((2.3, .2), (-2.3, .2), (3.6, 5.6), (-3.6, 5.6), (3.7, 7.6), (-3.6, 7.2), (0, 3.8), (0, .4)):
    S.screw((x, 1.18, z), (0, 1, 0), .20, x - z)
core = Bits()
for i in range(5):     # ribs in the windows of the back
    core.bar((-2.0, .80, 1.35 + .42 * i), (2.0, .80, 1.35 + .42 * i), .14, .12, (0, 1, 0))
core.part("Cooling ribs", gold)

# ---------------------------------------------------------------- fingers and thumb
K = {"Index finger": (3.30, 9.35, 5, 1.0, (4.4, 2.6, 3.0), (10, 20, 14)), "Middle finger": (1.10, 9.95, 1, 1.03, (4.9, 2.9, 3.15), (13, 21, 15)),
     "Ring finger": (-1.10, 9.50, -4, 1.0, (4.5, 2.7, 3.0), (17, 25, 17)), "Little finger": (-3.25, 8.45, -11, .88, (3.6, 2.2, 2.6), (20, 27, 18))}
runs = {}
for name, (x, z, spread, s, lengths, bends) in K.items():
    runs[name] = finger(name, Tr(x, -.05, z) @ Ry(spread), lengths, s, bends)
thumb = Tr(3.25, -.75, 2.55) @ Ry(47) @ Rx(12) @ Rz(-48)
runs["Thumb"] = finger("Thumb", thumb @ Tr(0, 0, .9), (3.9, 3.2, 3.3), 1.12, (6, 16, 14), False)
ball("Thumb ball", (3.25, -.75, 2.55), 1.08, chrome, sides=56)
place(turned("Thumb socket", (0, 0, -.55), [(.70, -.10), (1.22, -.10), (1.30, 0), (1.30, .30), (1.20, .42), (1.02, .42), (.98, .10), (.70, .0)], dark, "Z", 72), thumb)
o = [cheek("tf%d" % k, .1, .52, 1.0, .62, .28, k * .72, alu) for k in (-1, 1)]
place(join("Thumb fork", o), thumb @ Tr(0, 0, -.10))
box("Thumb bracket", (2.75, -.35, 2.3), (1.1, 1.3, 2.2), dark, bevel=.15, segments=3)

# ---------------------------------------------------------------- tendons over the palm, through the wrist, to the drives
order = ["Little finger", "Ring finger", "Middle finger", "Index finger", "Thumb"]
ends = []
for i, name in enumerate(order):
    for k in (-1, 1):
        p = runs[name][k]
        a, lane = p[0], (i - 2) * .56 + k * .15
        if name != "Thumb":
            path = [(lane * .92, -1.75, -3.9), (lane, -1.75, -2.9), (lane, -1.62, -1.2), (lane, -1.42, .3), (lane * 1.08, -1.42, 1.6), (lane * 1.3 + a.x * .12, -1.42, 3.4), (a.x * .78 + lane * .1, -1.42, 6.0), (a.x * .97, -1.43, 7.9), (a.x, -1.02, 8.75)]
        else:
            path = [(lane * .92, -1.75, -3.9), (lane, -1.75, -2.9), (lane, -1.62, -1.2), (lane, -1.42, .1), (lane + .25, -1.50, 1.0), (2.0 + k * .1, -1.85, 2.0 + k * .12), (2.9 + k * .16, -2.05, 3.1 + k * .1)]
        ends.append(path[0])
        tendons.append(pipe("%s tendon %d" % (name, k), [tuple(q) for q in path] + [tuple(q) for q in p], .062, steel, around=8))

eyelets.part("Tendon guides", gold)
for i, (z, w) in enumerate(((.55, 3.0), (-1.2, 3.0))):
    box("Tendon clamp %d" % (i + 1), (0, -1.50 - (.15 if i else 0), z), (w, .34, .42), alu, bevel=.07, segments=3)
    for k in (-1, 1):
        S.screw((k * (w / 2 - .17), -1.67 - (.15 if i else 0), z), (0, -1, 0), .11, k)
for x, z in ((3.02, 7.35), (1.02, 7.75), (-1.02, 7.35), (-3.0, 6.75)):
    box("kp %d" % int(x * 10), (x, -1.42, z), (.66, .26, .9), pad, bevel=.09, segments=3)

# ---------------------------------------------------------------- pistons on the back
for name in order[:4]:
    m = joints[name, 0]
    x, z, spread, s = K[name][:4]
    a, b_ = Vector((x * .80, 1.60, z - 4.6)), m @ Vector((0, 1.02 * s, 1.55 * s))
    d = (b_ - a).normalized()
    l = (b_ - a).length
    q = Bits()
    q.rod(a + d * l * .5, b_, .115, 24)
    q.rod(b_ - Vector((.30, 0, 0)), b_ + Vector((.30, 0, 0)), .17, 24, soft=.02)
    q.part(name + " piston rod", chrome)
    q = Bits()
    q.rod(a, a + d * l * .60, .27, 32, soft=.04)
    q.rod(a + d * l * .60, a + d * l * .66, .20, 32, soft=.02)
    q.rod(a - Vector((.36, 0, 0)), a + Vector((.36, 0, 0)), .22, 24, soft=.02)
    q.part(name + " piston", dark)
    q = Bits()
    q.rod(a + d * l * .12, a + d * l * .17, .30, 32)
    q.rod(a + d * l * .52, a + d * l * .57, .30, 32)
    q.part(name + " piston rings", gold)
    box(name + " piston foot", (a.x, 1.28, a.z), (.34, .50, .62), alu, bevel=.05)
    box(name + " piston lug", (0, 0, 0), (.26, .55 * s, .5), alu, bevel=.05).matrix_world = m @ Tr(0, .82 * s, 1.55 * s)

# ---------------------------------------------------------------- wrist with two axes, drives, flange
parts = [cheek("wy%d" % k, .55, .95, -1.35, .82, .42, k * 1.95, alu, holes=((-.35, .30),)) for k in (-1, 1)]
join("Wrist fork", parts)
cylinder("Wrist axle", (0, 0, -1.35), .58, 3.45, dark, axis="X", bevel=.06)
q = Bits()
for k in (-1, 1):
    q.rod((k * 2.12, 0, -1.35), (k * 2.32, 0, -1.35), .50, 40, soft=.05)
    q.rod((k * 2.30, 0, -1.35), (k * 2.40, 0, -1.35), .24, 6)
    q.rod((0, k * 1.42, -2.70), (0, k * 1.60, -2.70), .46, 40, soft=.05)
    q.rod((0, k * 1.58, -2.70), (0, k * 1.67, -2.70), .22, 6)
q.part("Wrist pins", chrome)
box("Wrist cross", (0, 0, -2.0), (1.5, 1.5, 2.0), alu, bevel=.18, segments=3)
cylinder("Lower axle", (0, 0, -2.70), .50, 2.7, dark, axis="Y", bevel=.05)
lathe("Carrier", (0, 0, -4.15), [(0, 0), (2.70, 0), (2.80, .08), (2.80, .42), (2.70, .50), (1.7, .50), (1.55, .62), (1.55, .80), (0, .80)], alu, sides=112)
for k in (-1, 1):
    f = cheek("Lower fork %d" % (1 if k < 0 else 2), 0, .72, -.95, .72, .32, 0, alu)
    f.matrix_world = Tr(0, k * 1.24, -2.70) @ Rz(90) @ f.matrix_world
FZ = -7.2
b1, b2, b3, b4 = Bits(), Bits(), Bits(), Bits()
for i in range(8):
    a = math.radians(22.5 + 45 * i)
    x, y = 2.02 * math.cos(a), 2.02 * math.sin(a)
    b1.rod((x, y, FZ + .75), (x, y, FZ + 2.05), .52, 40, soft=.06)
    b2.rod((x, y, FZ + 2.0), (x, y, -4.1), .18, 32)
    b3.rod((x, y, FZ + 2.04), (x, y, FZ + 2.26), .36, 40, soft=.04)
    b3.rod((x, y, FZ + 1.02), (x, y, FZ + 1.16), .545, 40)
    b4.rod((x, y, FZ + .45), (x, y, FZ + .77), .56, 40, soft=.04)
b1.part("Drives", alu)
b2.part("Drive rods", chrome)
b3.part("Drive collars", gold)
b4.part("Drive feet", dark)
cylinder("Core tube", (0, 0, (FZ - 4.1) / 2 + .2), .95, -4.1 - FZ, dark, bevel=.05)
for i in range(4):
    a = math.radians(45 * 2 * i)
    b = box("Strut %d" % (i + 1), (0, 0, 0), (.30, .85, -4.0 - FZ - .4), alu, bevel=.06)
    b.matrix_world = Rz(90 * i) @ Tr(2.62, 0, (FZ + .4 - 4.05) / 2)
turned("Wrist flange", (0, 0, FZ), [(.8, 0), (3.30, 0), (3.45, .08), (3.45, .42), (3.36, .52), (2.95, .52), (2.90, .58), (.8, .58)], alu, "Z", 128)
q = Bits()
for i in range(12):
    a = math.radians(30 * i + 15)
    q.rod((3.17 * math.cos(a), 3.17 * math.sin(a), FZ + .50), (3.17 * math.cos(a), 3.17 * math.sin(a), FZ + .66), .155, 6, soft=.02)
q.part("Flange bolts", dark)
lathe("Flange cover", (0, 0, FZ - .10), [(0, 0), (2.6, 0), (2.7, .05), (2.7, .14), (0, .14)], dark, sides=96)
join("Connector", [cylinder("cn1", (0, 3.0, FZ + 1.25), .42, .7, dark, axis="Y", bevel=.05, sides=40), turned("cn2", (0, 3.2, FZ + 1.25), [(.2, 0), (.50, 0, 1), (.50, .30, 1), (.2, .30)], chrome, "Y", 96, 16, .05), box("cn3", (0, 2.55, FZ + 1.25), (1.2, .4, 1.2), alu, bevel=.06)])
S.part("Screws", chrome)
q = Bits()
for x in (-.6, .6):
    q.rod((x, 1.16, .30), (x, 1.24, .30), .10, 24, soft=.02)
q.part("Status sensor", eye)

# ---------------------------------------------------------------- small things that belong together become one part each
for name in order:
    gather((name, name + " joints"), "pin", "pulley")
    gather((name, name + " rubber"), "pad", "rubber tip")
    gather((name, name + " back covers"), "cover", "nail")
    if name != "Thumb":
        gather((name, name + " opening piston"), "piston", "piston rod", "piston rings", "piston foot", "piston lug")
join("Tendons", tendons)
gather(("", "Joint sensors"), "sensor")
gather(("kp", "Knuckle pads"), "0", "2", "3")
join("Struts", [bpy.data.objects["Strut %d" % i] for i in range(1, 5)])
crisp()
finish("robothand")
