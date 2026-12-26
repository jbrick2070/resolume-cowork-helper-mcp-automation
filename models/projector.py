"""A 16 mm sound film projector of the 1950s, seen from its threading side, lens to the left. Unit: 100 mm.
Base 360 x 200; 400-foot reels, 178 mm across with 64 mm hubs; film 16 mm wide with one hole a picture on one edge.
Film path as in the real machine: feed reel, feed sprocket, upper loop, gate, lower loop, sound drum, take-up sprocket, tension roller, take-up reel."""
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

    def part(self, name, mat):
        return shape(name, self.p, self.f, mat)


def louvre(metal, dark, at, along, out, up, length, high, deep):
    """One pressed louvre: a sloping lip with a dark slit under it."""
    at, along, out, up = Vector(at), Vector(along) * length / 2, Vector(out), Vector(up)
    sec = [(0, .5), (-.02, .5), (-.02, -.5), (deep, -.5), (deep, -.38)]
    metal.add([at + s * along * (1 if k else .94 if k == 9 else 1) + out * o_ + up * h * high for s in (-1, 1) for k, (o_, h) in enumerate(sec)],
              [tuple(range(5)), tuple(range(5, 10))] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)])
    c = at - up * high * .72
    dark.add([c + s * along * .98 + out * o_ + up * h for s in (-1, 1) for o_, h in ((-.02, -high * .18), (.012, -high * .18), (.012, high * .18), (-.02, high * .18))],
             [(0, 1, 2, 3), (4, 5, 6, 7)] + [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)])



enamel = material("hammered enamel", (.075, .055, .040), .45, .33)
dark = material("dark enamel", (.030, .034, .038), .25, .40)
celluloid = material("film", (.050, .026, .018), .1, .16)
edge = material("film edge", (.085, .048, .030), .1, .30)
coated = material("coated lens", (.30, .20, .55), .85, .07)
reel_metal = material("reel metal", (.27, .28, .30), .9, .36)
F = -1.10   # the plane of the film (its middle), in front of the machine's front plate
P = -.62    # the front plate


def arc(cx, cz, r, a0, a1, n=10):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cz + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


# ---------------------------------------------------------------- base and housing
loft("Base", [oval(0, .05, 1.92 - a, 1.12 - a, z, 7, 112, flat=True) for a, z in ((.10, -2.35), (.02, -2.32), (0, -2.24), (0, -1.86), (.04, -1.78), (.14, -1.72), (.24, -1.70))], enamel)
feet = Bits()
for x in (-1.50, 1.50):
    for y in (-.75, .85):
        feet.rod((x, y, -2.30), (x, y, -2.58), .19, 32, .17, soft=.03)
feet.part("Feet", rubber)
loft("Base trim", [oval(0, .05, 1.92 + a, 1.12 + a, z, 7, 112, flat=True) for a, z in ((-.04, -2.325), (.022, -2.315), (.022, -2.275), (-.02, -2.265))], chrome, True)
# the main plate carries all that turns
front = [(-1.22, -1.72), (.62, -1.72), (.62, .95), (.42, 1.15), (-.95, 1.15), (-1.22, .85)]
plate("Main plate", front, .16, enamel, (0, P + .08, 0), bevel=.03)
box("Gear housing", (-.30, .10, -.42), (1.70, 1.28, 2.56), enamel, bevel=.12, segments=4)
# lamp house, with louvres in its sides and a cowl on top
loft("Lamp house", [oval(1.05, .10, .74 - a, .78 - a, z, 6.5, 96, flat=True) for a, z in ((.04, -1.72), (0, -1.68), (0, .52), (.03, .62), (.10, .70), (.20, .74))], enamel)
lips, slit = Bits(), Bits()
for s in (-1, 1):
    for i in range(8):
        louvre(lips, slit, (1.05, .10 + s * .775, .30 - i * .145), (1, 0, 0), (0, s, 0), (0, 0, 1), .88, .105, .085)
for i in range(7):
    louvre(lips, slit, (1.785, .10, .30 - i * .145), (0, 1, 0), (1, 0, 0), (0, 0, 1), .92, .105, .085)
lips.part("Louvres", enamel)
slit.part("Louvre slits", material("lamp light", (1, .50, .16), 0, .5, glow=.55))
loft("Chimney", [oval(1.05, .10, .50 - a, .54 - a, z, 6, 72, flat=True) for a, z in ((0, .70), (0, .92), (.04, .96))], dark)
fins = Bits()
for i in range(7):
    fins.block((.69 + i * .12, .10, .97), (.05, .86, .10), .015)
fins.part("Chimney fins", steel)
box("Lamp house band", (1.05, .10, -1.30), (1.52, 1.60, .10), chrome, bevel=.02)
lathe("Lamp house lock", (1.05, -.68, -.98 - .12), [(0, 0), (.13, 0), (.13, .06), (.09, .09), (.09, .16), (0, .17)], black, axis="-Y", sides=40)

# ---------------------------------------------------------------- lens and gate
LZ = -.32
box("Lens block", (-1.02, F + .10, LZ), (.36, .62, .74), steel, bevel=.05, segments=3)
turned("Lens barrel", (-1.10, F, LZ), [(.17, 0), (.27, 0), (.27, .62), (.32, .66), (.32, .72), (.17, .72)], chrome, "-X", 72)
turned("Lens focus ring", (-1.68, F, LZ), [(.20, 0), (.38, 0), (.40, .02, 1), (.40, .40, 1), (.38, .42), (.20, .42)], steel, "-X", 288, 48, .022)
turned("Lens front", (-2.08, F, LZ), [(.24, 0), (.37, 0), (.41, .05), (.41, .20), (.38, .22), (.335, .20), (.29, .06), (.24, .04)], black, "-X", 72)
lathe("Lens glass", (-2.09, F, LZ), [(0, 0), (.30, 0), (.29, .03), (.18, .085), (0, .11)], coated, axis="-X", sides=56)
box("Gate plate", (-.72, F + .02, LZ), (.07, .46, 1.10), chrome, bevel=.015)
box("Pressure plate", (-.86, F + .02, LZ), (.06, .34, .96), steel, bevel=.015)
join("Gate rails", [box("gr%d" % s, (-.79, F + .02 + s * .15, LZ), (.12, .05, 1.10), steel, bevel=.012) for s in (-1, 1)])
gl = Bits()
gl.block((-.825, F, LZ), (.012, .16, .13))
gl.part("Lit picture", material("gate light", (1, .80, .50), 0, .4, glow=2.2))
box("Condenser", (-.42, F + .10, LZ), (.52, .56, .50), dark, bevel=.06, segments=3)
box("Gate lever", (-.72, F - .22, LZ + .42), (.10, .10, .34), chrome, bevel=.03)

# ---------------------------------------------------------------- sprockets, rollers, sound drum (x, z, radius of the film round them)
SP, SD = [(-.42, .74, .20), (-.05, -1.34, .20)], (-.62, -1.30, .19)


def sprocket(name, x, z, r):
    parts = [turned("a", (x, F + .10, z), [(.03, 0), (r - .012, 0), (r - .012, .05), (r - .05, .06), (r - .05, .14), (r - .012, .15), (r - .012, .20), (.03, .20)], steel, "-Y", 64)]
    t = Bits()
    for i in range(12):
        a = math.radians(30 * i)
        t.rod((x + (r - .02) * math.cos(a), F + .068, z + (r - .02) * math.sin(a)), (x + (r + .045) * math.cos(a), F + .068, z + (r + .030) * math.sin(a)), .020, 8, .010)
    parts.append(t.part("t", steel))
    parts.append(cylinder("shaft", (x, (F + P) / 2 + .05, z), .06, abs(F - P) + .1, steel, axis="Y", sides=32))
    parts.append(lathe("cap", (x, F - .10, z), [(0, 0), (.09, 0), (.085, .03), (0, .045)], brass, axis="-Y", sides=32))
    return join(name, parts)


def roller(name, x, z, r, mat=chrome):
    return join(name, [turned("r", (x, F + .11, z), [(.02, 0), (r + .03, 0), (r + .03, .02), (r, .03), (r, .19), (r + .03, .20), (r + .03, .22), (.02, .22)], mat, "-Y", 48),
                       cylinder("s", (x, (F + P) / 2, z), .035, abs(F - P) + .22, steel, axis="Y", sides=24)])


sprocket("Feed sprocket", *SP[0])
sprocket("Take-up sprocket", *SP[1])
turned("Sound drum", (SD[0], F + .12, SD[1]), [(.03, 0), (SD[2] + .03, 0), (SD[2] + .03, .02), (SD[2] - .008, .03), (SD[2] - .008, .21), (SD[2] - .05, .24), (.10, .24), (.08, .21), (.03, .21)], chrome, "-Y", 72)
cylinder("Drum shaft", (SD[0], (F + P) / 2 + .05, SD[1]), .06, .5, steel, axis="Y", sides=32)
box("Sound head", (-.98, F + .14, -1.26), (.30, .46, .30), dark, bevel=.05, segments=3)
lathe("Exciter lamp", (-.98, F - .06, -1.26), [(0, 0), (.09, 0), (.09, .06), (.06, .10), (0, .11)], lamp, axis="-Y", sides=32)
roller("Guide roller", -.16, 1.00, .07)
roller("Pad roller upper", -.72, .92, .06, brass)
roller("Pad roller lower", .10, -1.05, .06, brass)
roller("Snubber roller", .62, -1.44, .10)
roller("Outlet roller", 1.66, -1.30, .10)
for n_, a_, b_ in (("Pad arm upper", (-.72, .92), (-.95, .62)), ("Pad arm lower", (.10, -1.05), (.34, -.82)), ("Snubber arm", (.62, -1.44), (.40, -1.12))):
    q = Bits()
    q.bar((a_[0], P - .06, a_[1]), (b_[0], P - .06, b_[1]), .10, .05, (0, 1, 0))
    q.rod((b_[0], P, b_[1]), (b_[0], P - .12, b_[1]), .08, 32, soft=.015)
    q.rod((a_[0], P - .02, a_[1]), (a_[0], P - .10, a_[1]), .07, 32, soft=.01)
    q.part(n_, steel)
box("Outlet bracket", (1.66, P - .10, -1.42), (.16, .62, .34), enamel, bevel=.03)

# ---------------------------------------------------------------- reels on arms: feed reel at the lens end, take-up reel behind
R1, R2, RR = (-1.18, 2.35), (1.75, 2.10), .89


def reel(name, c, wound, spin):
    """Two pressed flanges with five windows, a hub, and film wound up to the radius `wound`."""
    x, z = c
    win = []
    for i in range(5):
        a0 = spin + 72 * i
        hw = lambda r: math.degrees(.085 / r)
        win.append(arc(0, 0, .77, a0 + hw(.77), a0 + 72 - hw(.77), 12) + arc(0, 0, .40, a0 + 72 - hw(.40), a0 + hw(.40), 8))
    fl = []
    for y in (F - .115, F + .115):
        fl.append(plate("f", arc(0, 0, RR, 0, 357, 119), .022, reel_metal, (x, y, z), bevel=.005, holes=win))
        fl.append(ring("rim", (x, y, z), RR - .005, .022, chrome, axis="Y", sides=112, around=8))
    join(name + " flanges", fl)
    join(name + " hub", [turned("h", (x, F + .15, z), [(.05, 0), (.30, 0), (.30, .30), (.05, .30)], dark, "-Y", 64),
                         turned("c", (x, F - .13, z), [(.04, 0), (.17, 0), (.17, .04), (.12, .07), (.12, .13), (.09, .15), (.04, .15)], chrome, "-Y", 56)]
         + [cylinder("rv%d" % i, (x + .24 * math.cos(math.radians(spin + 72 * i)), F - .15, z + .24 * math.sin(math.radians(spin + 72 * i))), .028, .03, brass, axis="-Y", sides=16) for i in range(5)])
    # the wound film: fine ridges, one for every few turns
    sec, n = [(.31, .078)], int((wound - .31) / .018)
    for i in range(n):
        r = .31 + (wound - .31) * i / n
        sec += [(r + .003, .078), (r + .009, .066), (r + .015, .078)]
    sec += [(wound, .078), (wound, -.078)] + [(r, -h) for r, h in reversed(sec)]
    turned(name + " film roll", (x, F, z), sec, edge, "-Y", 96)
    cylinder(name + " spindle", (x, (F - .30 + .05) / 2 + .02, z), .045, abs(F - .30 - .05), steel, axis="Y", sides=24, bevel=.01)
    box(name + " spindle latch", (x, F - .33, z + .02), (.045, .05, .15), steel, bevel=.012)


reel("Feed reel", R1, .70, 10)
reel("Take-up reel", R2, .48, 40)


def arm(name, a, b, y, w0, w1):
    """A cast arm, wider at the foot."""
    a, b = Vector((a[0], 0, a[1])), Vector((b[0], 0, b[1]))
    d = (b - a).normalized()
    n = Vector((-d.z, 0, d.x))
    t = math.degrees(math.atan2(d.z, d.x))
    out = arc(b.x, b.z, w1, t - 90, t + 90, 14) + arc(a.x, a.z, w0, t + 90, t + 270, 14)
    mid = [a + d * (b - a).length * .25 + n * w0 * .32, a + d * (b - a).length * .25 - n * w0 * .32, a + d * (b - a).length * .72 - n * w1 * .30, a + d * (b - a).length * .72 + n * w1 * .30]
    plate(name, out, .13, enamel, (0, y, 0), bevel=.025, holes=([(p.x, p.z) for p in mid],))


arm("Feed arm", (-.72, .62), R1, P + .22, .27, .15)
arm("Take-up arm", (.62, .30), R2, P + .22, .27, .15)
join("Arm bosses", [turned("ab%d" % i, (x, P + .16, z), [(.03, 0), (r, 0), (r, .10), (r - .04, .14), (.03, .14)], steel, "-Y", 48) for i, (x, z, r) in enumerate([(*R1, .14), (*R2, .14), (-.72, .62, .16)])])
pipe("Drive belt", [(R2[0] + .10 * math.cos(t), P + .40, R2[1] + .10 * math.sin(t)) for t in [math.radians(a) for a in range(-40, 141, 20)]]
     + [(.62 + .10 * math.cos(t), P + .40, .30 + .10 * math.sin(t)) for t in [math.radians(a) for a in range(140, 321, 20)]], .028, brass, smooth=False, around=8, closed=True)

# ---------------------------------------------------------------- the film: one strip from reel to reel, 16 mm wide, holes along one edge
fr = .70 * 1.0
path = [(R1[0] + .70 * math.cos(math.radians(a)), R1[1] + .70 * math.sin(math.radians(a))) for a in (60, 45, 30, 15, 0)]
x, z, r = SP[0]
path += [(-.36, 1.75), (-.25, 1.25)] + arc(-.16, 1.00, .075, 180, 215, 3) + [(-.215, .88)] + arc(x, z, r, 25, 160, 12)       # over the guide, round the feed sprocket
path += [(-.70, .72), (-.83, .66), (-.93, .50), (-.93, .33), (-.84, .22)] + [(-.79, q) for q in (.12, 0, -.16, -.32, -.48, -.64, -.76)]  # upper loop, gate
path += [(-.80, -.84), (-.90, -.93), (-.98, -1.00), (-.90, -1.075), (-.78, -1.09)]                               # lower loop
x, z, r = SD
path += arc(x, z, r, 130, 0, 10) + arc(x, z, r, 0, -40, 4) + [(-.38, -1.50)]                                      # round the sound drum
x, z, r = SP[1]
path += arc(x, z, r, 225, 320, 9) + [(.30, -1.52)] + arc(.62, -1.44, .105, 250, 290, 4) + [(1.1, -1.48)] + arc(1.66, -1.30, .105, 275, 360, 7)
end = math.radians(8)
path += [(1.88, -.2), (2.05, .9), (R2[0] + .48 * math.cos(math.radians(-6)), R2[1] - .10)] + arc(R2[0], R2[1], .48, 6, 60, 5)


def even(points, step):
    """The same line with a point every `step`."""
    out, left = [Vector(points[0])], step
    for a, b in zip(points, points[1:]):
        a, b = Vector(a), Vector(b)
        l = (b - a).length
        while l > 1e-9 and left <= l:
            a = a + (b - a) * (left / l)
            out.append(a.copy())
            l, left = (b - a).length, step
        left -= l
    return out


for _ in range(3):  # soften the corners between straight pieces
    q = even(path, .05)
    path = [q[0]] + [(q[i - 1] + 2 * q[i] + q[i + 1]) / 4 for i in range(1, len(q) - 1)] + [q[-1]]
line = even(path, .0381)  # half a picture (7.62 mm): hole, bridge, hole ...
w = [-.08, .047, .066, .080]  # picture and sound track, hole, thin edge
pts, faces, H = [], [], .0045
for i, p in enumerate(line):
    d = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
    n = Vector((-d.y, d.x)) * H
    for s in (1, -1):
        pts += [(p.x + s * n.x, F + a, p.y + s * n.y) for a in w]
for i in range(len(line) - 1):
    a, b = 8 * i, 8 * i + 8
    solid = lambda c: c != 1 or i % 2 == 0
    for c in range(3):
        if solid(c):
            faces += [(a + c, a + c + 1, b + c + 1, b + c), (a + 4 + c, b + 4 + c, b + 5 + c, a + 5 + c)]
            if c == 1 and i % 2 == 0:
                faces += [(a + 1, a + 2, a + 6, a + 5)] * (i > 0) + [(b + 1, b + 5, b + 6, b + 2)] * (i < len(line) - 2)
        else:
            faces += [(a + 1, b + 1, b + 5, a + 5), (a + 2, a + 6, b + 6, b + 2)]
    faces += [(a, b, b + 4, a + 4), (a + 3, a + 7, b + 7, b + 3)]
e = 8 * (len(line) - 1)
faces += [(c, c + 4, c + 5, c + 1) for c in range(3)] + [(e + c, e + c + 1, e + c + 5, e + c + 4) for c in range(3) if c != 1 or (len(line) - 2) % 2 == 0]
shape("Film", pts, faces, celluloid)

# ---------------------------------------------------------------- controls, plug, handle, back
kn = Bits()
turned("Volume knob", (-.62, -1.07, -1.98), [(.04, 0), (.19, 0), (.19, .03), (.165, .05, 1), (.155, .22, 1), (.13, .25), (.04, .25)], black, "-Y", 120, 12, .025)
turned("Tone knob", (-.12, -1.07, -1.98), [(.04, 0), (.19, 0), (.19, .03), (.165, .05, 1), (.155, .22, 1), (.13, .25), (.04, .25)], black, "-Y", 120, 12, .025)
for x, a in ((-.62, 2.2), (-.12, .9)):
    kn.bar((x + .03 * math.cos(a), -1.325, -1.98 + .03 * math.sin(a)), (x + .12 * math.cos(a), -1.325, -1.98 + .12 * math.sin(a)), .022, .016, (0, 1, 0))
    for i in range(11):
        t = math.radians(225 - 27 * i)
        kn.rod((x + .215 * math.cos(t), -1.072, -1.98 + .215 * math.sin(t)), (x + .245 * math.cos(t), -1.072, -1.98 + .245 * math.sin(t)), .008, 6)
kn.part("Knob marks", cream)
join("Lettering", [words("l1", "VOLUME", (-.62, -1.073, -2.205), .088, cream), words("l2", "TONE", (-.12, -1.073, -2.205), .088, cream), words("l3", "LAMP", (.52, -1.073, -2.205), .088, cream), words("l4", "MOTOR", (.98, -1.073, -2.205), .088, cream)])
for n_, x, up in (("Lamp switch", .52, 1), ("Motor switch", .98, 1)):
    q = Bits()
    q.rod((x, -1.05, -2.02), (x, -1.10, -2.02), .10, 32, soft=.012)
    q.rod((x, -1.09, -2.02), (x, -1.13, -2.02), .06, 24)
    q.rod((x, -1.12, -2.02), (x, -1.24, -2.02 + .10 * up), .022, 24, .034, soft=.012)
    q.part(n_, chrome)
lathe("Pilot lamp", (1.38, -1.05, -2.02), [(0, 0), (.065, 0), (.065, .03), (.045, .06), (0, .07)], material("pilot", (1, .15, .05), 0, .3, glow=1.8), axis="-Y", sides=32)
ring("Pilot ring", (1.38, -1.07, -2.02), .075, .015, chrome, axis="-Y", sides=40)
turned("Hand wheel", (.16, P - .02, -.36), [(.04, 0), (.10, 0), (.10, .10), (.23, .10, 1), (.25, .14, 1), (.25, .24, 1), (.22, .28), (.04, .28)], black, "-Y", 128, 16, .025)
scr = Bits()
for x, z in ((-1.08, -1.55), (.48, -1.55), (.48, .88), (-1.02, .72), (-1.10, -.80), (.48, -.80)):
    scr.screw((x, P - .005, z), (0, -1, 0), .055, x * 5 + z)
for x in (-1, 1):
    for z in (-1.45, .55):
        scr.screw((-.30 + x * .62, .745, z), (0, 1, 0), .06, x + z)
join("Carrying handle", [pipe("bow", [(-.62, .32, .84), (-.62, .32, 1.14), (-.52, .32, 1.24), (.02, .32, 1.24), (.12, .32, 1.14), (.12, .32, .84)], .045, chrome, smooth=False, around=12), cylinder("grip", (-.25, .32, 1.24), .075, .50, black, axis="X", bevel=.015, sides=32)])
box("Back cover", (-.30, .75, -.42), (1.42, .06, 2.20), dark, bevel=.02)
lips2, slit2 = Bits(), Bits()
for i in range(9):
    louvre(lips2, slit2, (-.30, .78, .28 - i * .11), (1, 0, 0), (0, 1, 0), (0, 0, 1), .80, .08, .06)
lips2.part("Back louvres", dark)
slit2.part("Back slits", black)
so = Bits()
for x in (-.55, -.05):
    so.rod((x, .77, -1.15), (x, .86, -1.15), .11, 32, soft=.015)
    so.rod((x, .85, -1.15), (x, .92, -1.15), .06, 24, soft=.01)
so.part("Loudspeaker sockets", brass)
pipe("Mains lead", [(1.2, 1.05, -2.05), (1.2, 1.45, -2.05), (1.25, 1.62, -2.3), (1.0, 1.66, -2.52), (.4, 1.62, -2.53), (-.1, 1.75, -2.53), (.05, 2.05, -2.53), (.55, 2.05, -2.53), (.75, 1.85, -2.53), (.45, 1.62, -2.45), (-.4, 1.60, -2.53), (-.7, 1.65, -2.52)], .045, rubber, around=10)
box("Mains plug", (-.82, 1.65, -2.49), (.28, .20, .16), black, bevel=.04, segments=3)
scr.part("Screws", steel)
crisp()
finish("projector")
