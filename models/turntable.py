"""A direct-drive DJ turntable, playing. Unit: 100 mm; the top of the deck is height 0.
Deck 453 x 353, platter 332 with four rows of strobe dots (169, 174, 180 and 186: still at +6.4, +3.3, 0 and -3.3 percent under 100 flashes a second),
arm pivot 215 from the spindle, 230 from the stylus, headshell turned in by 22 degrees, pitch travel 100. Motor and coils are inside."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise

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



satin = material("satin aluminium", (.46, .47, .49), .95, .34)
base = material("base", (.022, .023, .026), .1, .45)
vinyl = material("vinyl", (.006, .006, .007), 0, .17)
rim = material("platter rim", (.055, .057, .062), .7, .36)
dots = material("strobe dots", (.70, .71, .73), 1, .34)
label = material("label", (.34, .036, .008), 0, .42)
strobe = material("strobe light", (1, .10, .03), 0, .3, glow=2.4)
led = material("lit figures", (1, .20, .05), 0, .3, glow=1.3)
body = material("cartridge body", (.62, .60, .55), 0, .35)
P, V, N = (-.479, .021), Vector((1.498, .863)), Vector((-.009, -.865))    # spindle, arm pivot, needle

# ---------------------------------------------------------------- deck
plate("Deck", rounded(4.53, 3.53, .10, 5), .20, satin, (0, 0, -.10), "Z", bevel=.022, segments=3)
loft("Deck skirt", [[(x, y, z) for x, y in rounded(4.53 - 2 * a, 3.53 - 2 * a, .10, 5)] for a, z in ((.03, -.40), (.0, -.38), (.0, -.222), (.03, -.20))], base)
loft("Rubber base", [[(x, y, z) for x, y in rounded(4.53 - 2 * a, 3.53 - 2 * a, .14, 5)] for a, z in ((.22, -.72), (.10, -.70), (.05, -.62), (.04, -.41))], base)
for i, (x, y) in enumerate(((-1.85, -1.35), (1.85, -1.35), (-1.85, 1.35), (1.85, 1.35))):
    join("Foot %d" % (i + 1), [turned("ribs", (x, y, -.93), [(.05, .02), (.30, .02), (.33, .05, 1), (.33, .19, 1), (.29, .23), (.05, .23)], rubber, "Z", 160, 20, .025), lathe("pad", (x, y, -.96), [(0, 0), (.24, 0), (.26, .03), (.26, .05), (0, .05)], base, sides=48),
                               turned("collar", (x, y, -.72), [(.05, 0), (.27, 0), (.27, .05), (.05, .05)], chrome, "Z", 56)])

# ---------------------------------------------------------------- platter, strobe dots, record
turned("Platter", (*P, 0), [(.05, .02), (1.60, .02), (1.66, .04), (1.665, .07), (1.655, .085), (1.525, .205), (1.515, .213), (1.49, .213), (1.485, .195), (.05, .195)], rim, "Z", 192)
turned("Platter edge", (*P, 0), [(1.655, .035), (1.672, .04), (1.674, .065), (1.655, .072)], dots, "Z", 160)
D = Bits()
for r0, n, w in ((1.543, 169, .015), (1.573, 174, .015), (1.606, 180, .021), (1.638, 186, .015)):
    z = .085 + (1.655 - r0) / .13 * .12
    out, along = Vector((.678, 0, .735)), Vector((.735, 0, -.678))
    for i in range(n):
        a = 2 * math.pi * i / n
        m = Matrix.Rotation(a, 3, "Z")
        c, u, s, t = m @ Vector((r0, 0, z)) + Vector((*P, 0)), m @ out, m @ along, m @ Vector((0, 1, 0))
        o = [(1, .5), (.5, 1), (-.5, 1), (-1, .5), (-1, -.5), (-.5, -1), (.5, -1), (1, -.5)]
        D.add([c + s * p * w * .72 + t * q * w * 1.05 + u * h for h in (-.004, .0065) for p, q in o], [tuple(range(8)), tuple(range(8, 16))] + [(k, (k + 1) % 8, 8 + (k + 1) % 8, 8 + k) for k in range(8)])
D.part("Strobe dots", dots)
lathe("Slipmat", (*P, .196), [(0, 0), (1.47, 0), (1.47, .014), (0, .014)], cloth, sides=128)
sec, ridges = [(.036, 0), (.036, .018), (.505, .018), (.53, .012), (.60, .012)], 42
for i in range(ridges):
    a, w = .62 + .84 * i / ridges, .84 / ridges
    sec += [(a, .0125), (a + w * .30, .0075, 1), (a + w * .70, .0075, 1)] if i not in (9, 17, 28, 35) else [(a, .0135), (a + w * .9, .0135)]
sec += [(1.468, .013), (1.49, .017), (1.505, .015), (1.51, .007), (1.505, 0)]
rings = []
for j, s in enumerate(sec):
    row = []
    for i in range(176):
        t = 2 * math.pi * i / 176
        h = s[1] + (.0030 * noise.noise(Vector((math.cos(t) * 3 + j // 3 * .4, math.sin(t) * 3, s[0] * 9))) if len(s) > 2 else 0)
        row.append((s[0] * math.cos(t), s[0] * math.sin(t), h))
    rings.append(row)
loft("Record", rings, vinyl, True, (*P, .211))
turned("Record label", (*P, .2295), [(.045, 0), (.50, 0), (.497, .005), (.045, .005)], label, "Z", 96)
T = [turned("lr", (*P, .2295), [(.455, .003), (.468, .003), (.468, .008), (.455, .008)], cream, "Z", 72), words("l1", "33 1/3", (P[0], P[1] + .20, .2355), .21, cream, axis="Z", depth=.003), words("l2", "SIDE 1", (P[0], P[1] - .17, .2355), .11, cream, axis="Z", depth=.003)]
q = Bits()
for i in range(3):
    q.block((P[0], P[1] - .27 - i * .045, .2355), (.40 - .06 * i, .013, .005))
T.append(turn(join("Label print", T + [q.part("b", cream)]), 0, 0, 0))
o = T[-1]
o.matrix_world = Matrix.Translation((*P, 0)) @ Matrix.Rotation(math.radians(24), 4, "Z") @ Matrix.Translation((-P[0], -P[1], 0)) @ o.matrix_world
lathe("Spindle", (*P, .02), [(0, 0), (.036, 0), (.036, .36), (.028, .40), (.012, .42), (0, .422)], chrome, sides=32)
turned("Motor rotor", (*P, -.17), [(.05, 0), (.62, 0), (.62, .12), (.05, .12)], iron, "Z", 72)
co = []
for i in range(12):
    a = math.radians(30 * i)
    c = turned("co", (P[0] + .40 * math.cos(a), P[1] + .40 * math.sin(a), -.36), [(.035, 0), (.095, 0), (.095, .15), (.035, .15)], copper, "Z", 32)
    co.append(c)
join("Motor coils", co)
box("Circuit board", (.95, -.3, -.42), (1.1, 1.3, .03), material("circuit board", (.02, .12, .06), .1, .4))

# ---------------------------------------------------------------- arm: base, gimbal, S-shaped tube, headshell, counterweight
d = (N - V).normalized()
n = Vector((-d.y, d.x))
if (Vector(P) - V).dot(n) > 0:
    n = -n                                   # away from the spindle
Z = .60                                      # height of the bearing
at = lambda t, off, z=Z: (V.x + d.x * t + n.x * off, V.y + d.y * t + n.y * off, z)
turned("Arm base", (*V, 0), [(.05, .0), (.47, 0), (.47, .035), (.44, .06), (.37, .065), (.05, .065)], satin, "Z", 96)
turned("Height ring", (*V, .065), [(.05, 0), (.35, 0), (.36, .02, 1), (.36, .13, 1), (.34, .15), (.05, .15)], base, "Z", 240, 40, .014)
turned("Height scale", (*V, .215), [(.05, 0), (.335, 0), (.335, .06), (.31, .075), (.05, .075)], chrome, "Z", 96)
q = Bits()
for i in range(36):
    a = math.radians(10 * i)
    q.block((V.x + .337 * math.cos(a), V.y + .337 * math.sin(a), .245), (.012, .012, .05 if i % 3 == 0 else .03))
for i in range(4):
    a = math.radians(45 + 90 * i)
    q.rod((V.x + .42 * math.cos(a), V.y + .42 * math.sin(a), .05), (V.x + .42 * math.cos(a), V.y + .42 * math.sin(a), .068), .022, 16)
q.part("Height marks", black)
q = Bits()
q.rod((*V, .28), (*V, .40), .20, 48, soft=.02)
q.bar(at(0, -.26, .415), at(0, .26, .415), .22, .06)
for s in (-1, 1):
    q.bar(at(0, s * .235, .39), at(0, s * .235, .60), .19, .055, (n.x, n.y, 0))
    q.rod(at(0, s * .204), at(0, s * .268), .118, 48, soft=.012)
q.part("Gimbal yoke", satin)
q = Bits()
for s in (-1, 1):
    q.rod(at(0, s * .20), at(0, s * .285), .055, 32, soft=.012)
    q.rod(at(0, s * .28), at(0, s * .30), .022, 20)
q.part("Bearing screws", brass)
turned("Gimbal ring", (0, 0, 0), [(.115, -.065), (.165, -.065), (.175, -.055), (.175, .055), (.165, .065), (.115, .065)], chrome, "Z", 64)
o = bpy.data.objects["Gimbal ring"]
o.matrix_world = Matrix.Translation(at(0, 0)) @ Vector((d.x, d.y, 0)).to_track_quat("Z", "Y").to_matrix().to_4x4()


def along(name, section, t0, mat, sides=64, flutes=0, deep=0):
    """Something turned round the arm's axis, from t0 backwards."""
    o = turned(name, (0, 0, 0), section, mat, "Z", sides, flutes, deep)
    o.matrix_world = Matrix.Translation(at(t0, 0)) @ Vector((-d.x, -d.y, 0)).to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


line = [(-.12, 0), (.15, 0), (.45, .0), (.72, .02), (.95, .085), (1.12, .175), (1.27, .265), (1.40, .315), (1.52, .305), (1.62, .270), (1.70, .240)]
zs = lambda t: Z - .125 * max(0, t) / 1.7
pipe("Arm tube", [at(t, o_, zs(t)) for t, o_ in line], .050, chrome, around=20)
along("Arm collar", [(.02, 0), (.085, 0), (.095, .02), (.095, .16), (.085, .18), (.02, .18)], .32, satin)
q = Bits()
q.rod(at(-.05, 0), at(-.86, 0), .045, 32, soft=.01)
q.part("Rear shaft", steel)
along("Counterweight", [(.05, 0), (.15, 0), (.165, .015), (.165, .30), (.15, .315), (.05, .315)], -.36, satin, 96)
along("Weight dial", [(.05, 0), (.15, 0, 1), (.155, .07, 1), (.05, .07)], -.275, base, 160, 32, .012)
q = Bits()
for i in range(16):
    a = math.radians(22.5 * i)
    c = Vector(at(-.362, 0)) + Vector((n.x, n.y, 0)) * .1665 * math.cos(a) + Vector((0, 0, .1665 * math.sin(a)))
    q.bar(c, c - Vector((d.x, d.y, 0)) * (.07 if i % 2 == 0 else .045), .012, .006, tuple(Vector((n.x, n.y, 0)) * math.cos(a) + Vector((0, 0, math.sin(a)))))
q.part("Weight marks", black)
# headshell, turned in by 22 degrees
b_ = math.radians(22)
sd = (d * math.cos(b_) - n * math.sin(b_)).normalized()
sn = Vector((-sd.y, sd.x))
sh = lambda t, off, z: (N.x + sd.x * t + sn.x * off, N.y + sd.y * t + sn.y * off, z)
SZ = .462
q = Bits()
q.rod(sh(-.66, 0, SZ + .012), sh(-.50, 0, SZ + .008), .072, 48, .068, soft=.012)
q.part("Locking nut", chrome)
q = Bits()
for i in range(20):
    a = math.radians(18 * i)
    c = Vector((sn.x, sn.y, 0)) * .072 * math.cos(a) + Vector((0, 0, .072 * math.sin(a)))
    q.rod(Vector(sh(-.645, 0, SZ + .012)) + c, Vector(sh(-.53, 0, SZ + .009)) + c, .0065, 6)
q.part("Nut ribs", steel)
out = [(-.51, -.055), (-.40, -.095), (.08, -.095), (.11, -.075), (.11, .075), (.08, .095), (-.40, .095), (-.51, .055)]
slots = [[(-.34, s * .062 - .016), (-.02, s * .062 - .016), (-.02, s * .062 + .016), (-.34, s * .062 + .016)] for s in (-1, 1)]
o = plate("Headshell", out, .034, black, (0, 0, 0), "Z", bevel=.008, holes=slots + [arc(-.43, 0, .025, 0, 330, 11)])
turnm = Matrix.Rotation(math.atan2(sd.y, sd.x), 4, "Z")
o.matrix_world = Matrix.Translation((N.x, N.y, SZ)) @ turnm
q = Bits()
for s in (-1, 1):
    q.rod(sh(-.17, s * .0635, SZ - .02), sh(-.17, s * .0635, SZ + .036), .026, 24, soft=.006)
q.part("Cartridge screws", steel)
side = 1 if Vector(sn).dot(n) > 0 else -1
pipe("Finger lift", [sh(.02, side * .085, SZ), sh(.02, side * .16, SZ), sh(.03, side * .24, SZ + .005), sh(.05, side * .30, SZ + .035), sh(.09, side * .34, SZ + .085)], .014, chrome, around=12)
c = [box("c1", (-.10, 0, SZ - .075), (.30, .165, .11), body, bevel=.014), box("c2", (-.02, 0, SZ - .150), (.20, .125, .06), body, bevel=.010)]
cart = join("Cartridge", c)
st = Bits()
st.block((.0, 0, SZ - .172), (.15, .075, .035))
st.bar((.02, 0, SZ - .180), (.105, 0, SZ - .208), .026, .010, (0, 0, 1))
stylus = st.part("Stylus", red)
for o in (cart, stylus):
    o.matrix_world = Matrix.Translation((N.x - sd.x * .10, N.y - sd.y * .10, 0)) @ turnm @ o.matrix_world
q = Bits()
q.rod((N.x, N.y, SZ - .205), (N.x, N.y, .2245), .010, 12, .002)
q.part("Needle", chrome)
w = [pipe("w%d" % i, [sh(-.50, (i - 1.5) * .022, SZ - .015), sh(-.42, (i - 1.5) * .035, SZ - .055), sh(-.33, (i - 1.5) * .035, SZ - .075), sh(-.24, (i - 1.5) * .03, SZ - .075)], .006, m, around=6) for i, m in enumerate((red, white, lamp, chrome))]
join("Cartridge wires", w[:2] + w[3:])
bpy.data.objects.remove(w[2])
# rest, lift lever, anti-skating dial
q = Bits()
R = (1.385, .13)
q.rod((*R, 0), (*R, .40), .05, 32)
q.part("Arm rest post", chrome)
box("Arm rest clip", (*R, .43), (.17, .10, .07), black, bevel=.02)
join("Arm rest hook", [box("h%d" % s, (R[0] + s * .075, R[1], .50), (.022, .07, .12), black, bevel=.006) for s in (-1, 1)])
q = Bits()
for t in (.42,):
    q.rod((*at(t, .0)[:2], .20), (*at(t, .0)[:2], .485), .030, 24)
    q.bar(at(t, -.24, .495), at(t, .20, .495), .055, .03)
q.part("Arm lift", steel)
q = Bits()
q.rod((1.86, .42, .0), (1.86, .42, .20), .055, 32, soft=.01)
q.bar((1.86, .42, .18), (1.86, .12, .30), .05, .035)
q.part("Lift lever", chrome)
join("Lever tip", [cylinder("lt", (1.86, .08, .315), .045, .14, black, axis="Y", sides=32, bevel=.012)])
knob("Anti-skating dial", (1.99, .83, .065), .125, .13, base, satin, cream, 25, 20)
turned("Anti-skating base", (1.99, .83, 0), [(.02, 0), (.18, 0), (.18, .05), (.165, .065), (.02, .065)], satin, "Z", 56)

# ---------------------------------------------------------------- controls
X, Y0, Y1 = 1.949, -1.215, -.215
plate("Pitch panel", rounded(.46, 1.26, .05, 4, X, (Y0 + Y1) / 2), .016, base, (0, 0, .008), "Z", bevel=.005, holes=[rounded(.055, 1.04, .027, 5, X, (Y0 + Y1) / 2)])
box("Pitch slot", (X, (Y0 + Y1) / 2, .001), (.06, 1.05, .008), black)
q = Bits()
for i in range(17):
    y = (Y0 + Y1) / 2 + (i - 8) * .0585
    l = .09 if i % 4 == 0 else .055
    for s in (-1, 1):
        q.block((X + s * (.055 + l / 2), y, .018), (l, .010, .005))
marks = [q.part("m", cream)] + [words("pm%d" % i, t, (X - .188, (Y0 + Y1) / 2 + y, .018), .085, cream, axis="Z", depth=.003) for i, (t, y) in enumerate((("8", .468), ("4", .234), ("0", 0), ("4", -.234), ("8", -.468)))]
join("Pitch scale", marks)
PY = (Y0 + Y1) / 2 + .09
f = Bits()
f.block((X, PY, .055), (.28, .17, .09), .03)
f.block((X, PY, .015), (.035, .08, .06))
fader = f.part("f", satin)
q = Bits()
for i in (-2, -1, 1, 2):
    q.block((X, PY + i * .025, .101), (.20, .008, .010))
q.block((X, PY, .102), (.22, .012, .012))
join("Pitch fader", [fader, q.part("g", black)])
box("Zero lamp", (X + .195, (Y0 + Y1) / 2, .018), (.03, .03, .012), material("zero lamp", (.05, 1, .2), 0, .3, glow=1.4), bevel=.004)
box("Start button", (-1.96, -1.50, .035), (.38, .28, .09), chrome, bevel=.018, segments=3)
plate("Start button frame", rounded(.46, .36, .03, 3, -1.96, -1.50), .02, base, (0, 0, .008), "Z", bevel=.005, holes=[rounded(.395, .295, .02, 3, -1.96, -1.50)])
join("Start lettering", [words("s%d" % i, t, (-1.96, y, .0805), .098, black, axis="Z", depth=.004) for i, (t, y) in enumerate((("START", -1.445), ("STOP", -1.555)))])
for t, x in (("33", -1.56), ("45", -1.30)):
    box("Speed button " + t, (x, -1.60, .022), (.17, .11, .055), chrome, bevel=.012)
    words("Speed figure " + t, t, (x, -1.60, .0515), .100, led if t == "33" else black, axis="Z", depth=.004)
lathe("Strobe housing", (-2.045, -1.043, 0), [(0, 0), (.155, 0), (.155, .03), (.135, .045), (.135, .20), (.12, .225), (0, .225)], satin, sides=72)
turned("Strobe grip", (-2.045, -1.043, .10), [(.12, 0), (.142, 0, 1), (.142, .09, 1), (.12, .09)], base, "Z", 180, 30, .008)
a = Vector((P[0] + 2.045, P[1] + 1.043)).normalized()
box("Strobe window", (-2.045 + a.x * .125, -1.043 + a.y * .125, .075), (.05, .13, .05), strobe, bevel=.008)
turn(bpy.data.objects["Strobe window"], 0, 0, math.degrees(math.atan2(a.y, a.x)))
ball("Power lamp", (-2.045, -1.043, .222), .022, strobe, (1, 1, .6), 24)
join("Needle light", [lathe("nl", (.98, -1.50, 0), [(0, 0), (.085, 0), (.085, .015), (.055, .02), (.055, .28), (.045, .30), (0, .30)], chrome, sides=40)])
box("Needle light window", (.945, -1.46, .24), (.04, .04, .06), material("white light", (1, .85, .65), 0, .3, glow=1.5), bevel=.008)
turned("Adaptor well", (-1.97, 1.47, 0), [(.05, 0), (.235, 0), (.235, .012), (.05, .012)], base, "Z", 56)
turned("45 adaptor", (-1.97, 1.47, .012), [(.036, 0), (.191, 0), (.191, .03), (.17, .05), (.09, .055), (.075, .045), (.036, .045)], chrome, "Z", 64)
join("Lid hinges", [box("hg%d" % s, (s * 1.45, 1.79, -.20), (.42, .07, .26), base, bevel=.02) for s in (-1, 1)])
lead = []
for i, (m, x) in enumerate(((red, .22), (white, .40))):
    lead.append(pipe("ld%d" % i, [(x * .5 + .2, 1.74, -.55), (x * .5 + .2, 1.95, -.56), (x + .1, 2.10, -.85), (x + .45, 2.12, -.92), (x + .75, 2.02 + i * .1, -.92)], .028, rubber, around=10))
    join("Plug " + ("red" if i == 0 else "white"), [cylinder("p1", (x + .87, 2.02 + i * .1, -.92), .055, .26, m, axis="X", sides=32, bevel=.012), cylinder("p2", (x + 1.04, 2.02 + i * .1, -.92), .045, .10, brass, axis="X", sides=32, bevel=.008), cylinder("p3", (x + 1.11, 2.02 + i * .1, -.92), .016, .10, brass, axis="X", sides=16)])
join("Signal leads", lead)
crisp(30)
finish("turntable", 30)
