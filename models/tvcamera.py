"""A studio television camera of the middle 1950s on a rolling pedestal. Unit: 100 mm.
Body 320 wide, 400 high, 660 deep; turret 300 mm with four lenses (50, 90, 135 and 216 mm); viewfinder with rubber hood on top;
friction pan head with one long handle; column with steering ring; three double wheels under skirts. Lens height 0.84 m (pedestal right down)."""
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

    def prism(self, outline, low, high, soft=0.0):
        """A flat outline (x, y), standing from low to high; soft slopes the upper edge (outlines round their own middle)."""
        k, cx, cy = len(outline), sum(p[0] for p in outline) / len(outline), sum(p[1] for p in outline) / len(outline)
        size = max(math.hypot(p[0] - cx, p[1] - cy) for p in outline)
        rows = [(low, 1), (high - soft, 1), (high, 1 - soft / size)] if soft else [(low, 1), (high, 1)]
        self.add([(cx + (x - cx) * q, cy + (y - cy) * q, z) for z, q in rows for x, y in outline],
                 [tuple(range(k)), tuple(range(len(rows) * k - k, len(rows) * k))] + [(m * k + i, m * k + (i + 1) % k, m * k + k + (i + 1) % k, m * k + k + i) for m in range(len(rows) - 1) for i in range(k)])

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



enamel = material("grey green enamel", (.062, .088, .084), .25, .30)
dark = material("dark enamel", (.040, .046, .050), .2, .40)
hood = material("hood rubber", (.030, .030, .033), 0, .62)
coated = material("coated lens", (.16, .07, .34), .85, .07)
coated2 = material("amber coated lens", (.36, .20, .07), .85, .07)
tally = material("tally lamp", (1, .05, .02), 0, .3, glow=2.6)
picture = material("finder picture", (.35, .60, .75), 0, .2, glow=.16)
Z = 8.4  # the optical axis

# ---------------------------------------------------------------- body: a rounded casting, doors on both sides
loft("Body", [oval(0, Z, 1.60 - a, 2.0 - a, y, 11, 112) for a, y in ((.16, -3.30), (.06, -3.27), (.0, -3.18), (.0, 3.12), (.05, 3.22), (.14, 3.27))], enamel)
join("Body bands", [loft("bd%d" % i, [oval(0, Z, 1.60 + a, 2.0 + a, y + d, 11, 112) for a, d in ((-.02, -.09), (.03, -.08), (.045, -.05), (.045, .05), (.03, .08), (-.02, .09))], enamel, True) for i, y in enumerate((-2.95, 2.90))])
slits, scr = Bits(), Bits()
for s, side_ in ((-1, "left"), (1, "right")):
    lips = Bits()
    x = s * 1.60
    door = plate("door " + side_, rounded(5.0, 2.9, .22), .09, enamel, (x + s * .02, 0, Z + .05), "X", bevel=.022)
    turn(door, 90, 0, 90 * s)
    for gy in (-1.35, 1.35):
        for i in range(6):
            louvre(lips, slits, (x + s * .065, gy, Z + 1.02 - i * .17), (0, 1, 0), (s, 0, 0), (0, 0, 1), 1.25, .12, .085)
    join("Side door " + side_, [door, lips.part("lips", enamel)])
    for y in (-2.32, 0, 2.32):
        for z in (-1.24, 1.34):
            scr.screw((x + s * .065, y, Z + z), (s, 0, 0), .075, y * 3 + z)
    grip = [(x + s * .05, -1.0, Z - .62), (x + s * .42, -1.0, Z - .62), (x + s * .42, 1.0, Z - .62), (x + s * .05, 1.0, Z - .62)]
    join("Carrying handle " + side_, [pipe("bow", [grip[0], (x + s * .30, -1.0, Z - .62), (x + s * .42, -.88, Z - .62), (x + s * .42, .88, Z - .62), (x + s * .30, 1.0, Z - .62), grip[3]], .07, chrome, smooth=False, around=14)]
         + [cylinder("flange%d" % k, (x + s * .08, k, Z - .62), .15, .06, steel, axis="X", bevel=.012, sides=32) for k in (-1, 1)])
    cylinder("Handle grip " + side_, (x + s * .42, 0, Z - .62), .105, 1.35, rubber, axis="Y", bevel=.02, sides=32)
slits.part("Louvre slits", black)
join("Camera number", [cylinder("n%d" % s, (s * 1.68, 0, Z + .30), .52, .03, cream, axis="X" if s > 0 else "-X", sides=64, bevel=.008) for s in (-1, 1)]
     + [turn(words("two%d" % s, "2", (s * 1.70, 0, Z + .30), 1.05, black, depth=.01), 90, 0, 90 * s) for s in (-1, 1)])

# ---------------------------------------------------------------- front: turret with four lenses
box("Front plate", (0, -3.32, Z), (2.86, .10, 3.55), dark, bevel=.04, segments=3)
for x in (-1.25, 1.25):
    for z in (-1.60, 1.60):
        scr.screw((x, -3.37, Z + z), (0, -1, 0), .08, x + z)
lathe("Turret disc", (0, -3.36, Z), [(0, 0), (1.50, 0), (1.50, .10), (1.46, .15), (1.36, .16), (1.34, .14), (1.28, .14), (1.26, .16), (0, .16)], steel, axis="-Y", sides=144)
turned("Turret hub", (0, -3.51, Z), [(.03, 0), (.30, 0, 1), (.30, .26, 1), (.26, .31), (.12, .33), (.03, .30)], chrome, "-Y", 160, 20, .03)
tur = Bits()
for i in range(8):
    a = math.radians(22.5 + 45 * i)
    tur.screw((1.31 * math.cos(a), -3.51, Z + 1.31 * math.sin(a)), (0, -1, 0), .055, i)
tur.part("Turret screws", brass)


def lens(name, angle, r, tube, front, glass_):
    """r = radius at the mount; tube = its length; front = radius of the front ring."""
    a = math.radians(angle)
    at = (.80 * math.cos(a), -3.50, Z + .80 * math.sin(a))
    turned(name + " mount", at, [(r * .5, 0), (r + .10, 0), (r + .10, .10), (r + .06, .14), (r * .5, .14)], steel, "-Y", 64)
    turned(name + " barrel", at, [(r * .5, .1), (r, .12), (r, tube * .36), (r * .95, tube * .38), (r * .95, tube * .66), (front * .97, tube * .72), (front * .97, tube), (front * .80, tube), (front * .74, tube - .16), (r * .5, tube - .2)], black, "-Y", 72)
    turned(name + " focus ring", at, [(r * .9, tube * .40), (r + .055, tube * .40, 1), (r + .055, tube * .62, 1), (r * .9, tube * .62)], chrome if tube < 1.2 else dark, "-Y", 216, 36, .035)
    turned(name + " front ring", at, [(front * .78, tube - .05), (front * .985, tube - .06), (front + .035, tube - .02), (front + .035, tube + .07), (front * .93, tube + .10), (front * .84, tube + .06)], chrome, "-Y", 72)
    turned(name + " scale", at, [(r * .9, tube * .16), (r + .012, tube * .16), (r + .012, tube * .30), (r * .9, tube * .30)], steel, "-Y", 48)
    lathe(name + " glass", (at[0], at[1] - tube + .19, at[2]), [(0, 0), (front * .80, 0), (front * .78, .03), (front * .6, .10), (front * .35, .145), (0, .16)], glass_, axis="-Y", sides=56)


lens("Wide lens", 90, .40, .62, .40, coated2)
lens("Normal lens", 180, .42, 1.05, .42, coated)
lens("Portrait lens", 0, .45, 1.75, .50, coated2)
lens("Long lens", 270, .46, 2.75, .62, coated)

# ---------------------------------------------------------------- viewfinder on top, with hood, tally lamps
FZ, FY = Z + 2.0 + .86, 1.0
loft("Viewfinder", [oval(0, FZ, 1.18 - a, .82 - a, y, 9, 96) for a, y in ((.14, FY - 1.90), (.05, FY - 1.87), (0, FY - 1.78), (0, FY + 1.75), (.06, FY + 1.82))], enamel)
box("Viewfinder saddle", (0, FY, Z + 2.03), (1.9, 3.2, .18), dark, bevel=.03)
lips, sl2 = Bits(), Bits()
for s in (-1, 1):
    for i in range(7):
        louvre(lips, sl2, (s * 1.18, FY - 1.15 + i * .26, FZ), (0, 0, 1), (s, 0, 0), (0, 1, 0), .95, .16, .08)
lips.part("Viewfinder louvres", enamel)
sl2.part("Viewfinder slits", black)
hd = [(1.02, .70, 1.72, 0), (1.10, .78, 1.80, 0), (1.12, .80, 2.10, 0), (1.30, .98, 3.05, .06), (1.48, 1.16, 3.95, .12), (1.50, 1.18, 4.02, .12), (1.44, 1.12, 4.04, .12), (1.24, .92, 3.05, .06), (1.04, .72, 2.10, 0), (.95, .64, 1.90, 0)]
loft("Viewing hood", [oval(0, FZ + dz, w, h, FY + y - .05, 7, 96) for w, h, y, dz in hd], hood, True)
join("Hood ribs", [loft("hr%d" % i, [oval(0, FZ + dz, w + e, h + e, FY + y + d, 7, 96) for e, d in ((-.03, -.05), (.03, -.04), (.03, .04), (-.03, .05))], hood, True) for i, (w, h, y, dz) in enumerate(((1.17, .85, 2.36, .02), (1.24, .92, 2.72, .04), (1.32, 1.0, 3.10, .06)))])
loft("Finder tube", [oval(0, FZ, .80 * q, .60 * q, FY + 1.95 - .12 * q ** 2, 3.4, 72) for q in (.05, .3, .5, .7, .85, .95, 1)] + [oval(0, FZ, .78, .58, FY + 1.6, 3.4, 72)], picture)
join("Tally lamps", [lathe("tl%d" % s, (s * .52, FY - 1.86, FZ + .30), [(0, 0), (.21, 0), (.21, .08), (.17, .19), (.09, .25), (0, .27)], tally, axis="-Y", sides=40) for s in (-1, 1)])
join("Tally rings", [turned("tr%d" % s, (s * .52, FY - 1.86, FZ + .30), [(.20, -.02), (.28, 0), (.28, .07), (.24, .11), (.20, .09)], chrome, "-Y", 48) for s in (-1, 1)])
box("On air plate", (0, FY - 1.90, FZ - .32), (1.55, .06, .52), black, bevel=.015)
words("On air sign", "ON AIR", (0, FY - 1.935, FZ - .32), .42, material("sign", (1, .78, .55), 0, .4, glow=.9), depth=.012)

# ---------------------------------------------------------------- operator's side: turret crank, sockets, knobs, cable
box("Rear panel", (0, 3.29, Z - .15), (2.55, .10, 2.95), dark, bevel=.035, segments=3)
kn, pt = [], Bits()
for i, (x, z) in enumerate([(-.85, .85), (-.28, .85), (.28, .85), (.85, .85)]):
    kn.append(turned("k%d" % i, (x, 3.33, Z + z), [(.03, 0), (.20, 0), (.20, .04), (.165, .06, 1), (.15, .26, 1), (.13, .29), (.03, .29)], black, "Y", 96, 12, .02))
    a = .6 + i
    pt.bar((x + .04 * math.cos(a), 3.625, Z + z + .04 * math.sin(a)), (x + .13 * math.cos(a), 3.625, Z + z + .13 * math.sin(a)), .025, .02, (0, 1, 0))
join("Shading knobs", kn)
pt.part("Knob pointers", cream)
behind(words("Panel text", "BEAM   TARGET   FOCUS   GAIN", (0, 3.345, Z + 1.20), .135, cream))
join("Turret crank", [cylinder("cs", (0, 3.45, Z), .13, .30, steel, axis="Y", sides=32, bevel=.02), box("ca", (.38, 3.55, Z + .16), (.98, .09, .16), chrome, bevel=.03), cylinder("cg", (.80, 3.76, Z + .33), .11, .36, black, axis="Y", sides=32, bevel=.03)])
turn(bpy.data.objects["Turret crank"], 0, 0, 0)
so = Bits()
for x, z in ((-.85, -.75), (-.35, -.75), (-.85, -1.2), (-.35, -1.2)):
    so.rod((x, 3.3, Z + z), (x, 3.42, Z + z), .15, 32, soft=.02)
    so.rod((x, 3.40, Z + z), (x, 3.50, Z + z), .09, 32, soft=.015)
so.part("Headset sockets", brass)
turned("Cable collar", (.62, 3.33, Z - .95), [(.10, 0), (.42, 0), (.42, .10), (.34, .14, 1), (.34, .42, 1), (.28, .46), (.10, .46)], chrome, "Y", 120, 20, .03)
pipe("Camera cable", [(.62, 3.5, Z - .95), (.62, 4.2, Z - .98), (.68, 4.65, Z - 1.6), (.85, 4.35, Z - 3.2), (1.0, 3.6, Z - 4.8), (1.05, 2.9, 2.9), (.95, 2.45, 2.1), (.85, 2.3, 1.3)], .19, rubber, around=16)
box("Focus gearbox", (1.78, 2.35, Z - 1.35), (.30, .80, .80), dark, bevel=.05, segments=3)
turned("Focus handwheel", (1.92, 2.35, Z - 1.35), [(.06, 0), (.46, 0), (.50, .03, 1), (.50, .15, 1), (.46, .18), (.36, .18), (.34, .10), (.14, .10), (.14, .24), (.06, .24)], black, "X", 120, 20, .035)

# ---------------------------------------------------------------- pan head: cradle, friction discs, handle
box("Camera wedge", (0, 0, Z - 2.12), (2.3, 3.6, .24), steel, bevel=.05)
cr = []
for s in (-1, 1):
    out = [(1.45 * math.cos(a), 1.10 * math.sin(a)) for a in [math.pi + math.pi * i / 28 for i in range(29)]]
    c = plate("cheek%d" % s, [(-1.45, .32)] + out + [(1.45, .32)], .20, enamel, (s * .82, 0, Z - 2.52), "X", bevel=.03, holes=([(.42 * math.cos(t), -.42 + .22 * math.sin(t)) for t in [2 * math.pi * i / 24 for i in range(24)]],))
    cr.append(turn(c, 90, 0, 90))
join("Cradle", cr)
join("Tilt axle", [cylinder("ax", (0, 0, Z - 2.62), .22, 2.5, steel, axis="X", bevel=.02)] + [turned("fr%d" % s, (s * .95, 0, Z - 2.62), [(.05, 0), (.48, 0), (.48, .10), (.40, .16, 1), (.40, .30, 1), (.34, .34), (.05, .34)], chrome, "X" if s > 0 else "-X", 120, 15, .05) for s in (-1, 1)])
box("Head block", (0, 0, Z - 3.10), (1.36, 1.5, 1.1), dark, bevel=.10, segments=3)
lathe("Pan bearing", (0, 0, Z - 4.05), [(0, 0), (1.02, 0), (1.05, .04), (1.05, .20), (1.0, .24), (.86, .26), (.86, .36), (.80, .42), (0, .42)], steel, sides=96)
h0, h1 = Vector((1.35, .45, Z - 2.75)), Vector((2.35, 5.5, Z - 3.75))
d = (h1 - h0).normalized()
hb = Bits()
hb.rod(h0, h0 + d * 3.9, .085, 32)
hb.part("Pan handle", chrome)
hg = Bits()
hg.rod(h0 + d * 3.75, h0 + d * 5.2, .145, 32, .165, soft=.05)
for k in range(9):
    hg.rod(h0 + d * (3.95 + k * .125), h0 + d * (4.01 + k * .125), .172, 32)
hg.part("Handle grip", rubber)
box("Handle socket", (1.32, .30, Z - 2.72), (.30, .62, .40), steel, bevel=.06, segments=3)

# ---------------------------------------------------------------- pedestal: column, steering ring, base with wheels
lathe("Inner column", (0, 0, 3.2), [(0, 0), (.62, 0), (.62, 1.25), (0, 1.25)], chrome, sides=72)
lathe("Column", (0, 0, 1.45), [(0, 0), (1.14, 0), (1.14, .22), (.94, .40), (.88, .50), (.88, 1.85), (.96, 1.90), (.96, 2.12), (.90, 2.18), (0, 2.18)], enamel, sides=96)
join("Column bands", [turned("cb%d" % i, (0, 0, z), [(.80, 0), (.91, 0), (.93, .03), (.93, .11), (.91, .14), (.80, .14)], steel, "Z", 96) for i, z in enumerate((2.02, 3.02))])
ring("Steering ring", (0, 0, 3.22), 2.15, .12, chrome, sides=128, around=20)
sp = Bits()
for i in range(3):
    a = math.radians(30 + 120 * i)
    sp.rod((.85 * math.cos(a), .85 * math.sin(a), 3.12), (2.10 * math.cos(a), 2.10 * math.sin(a), 3.21), .08, 32)
sp.part("Steering spokes", chrome)
turned("Lift lock", (0, -.86, 2.55), [(.04, 0), (.12, 0), (.12, .2), (.30, .22, 1), (.30, .42, 1), (.25, .46), (.04, .46)], black, "-Y", 108, 9, .06)


def skirt(r, z, k=120):
    """Three-cornered outline with round corners."""
    out = []
    for i in range(k):
        a = 2 * math.pi * i / k
        q = r * (.70 + .30 * (.5 + .5 * math.cos(3 * (a - math.radians(90)))) ** 1.15)
        out.append((q * math.cos(a), q * math.sin(a), z))
    return out


loft("Base", [skirt(r, z) for r, z in ((3.30, .70), (3.40, .74), (3.42, .84), (3.36, 1.12), (3.20, 1.26), (2.6, 1.36), (1.9, 1.44), (1.5, 1.50))], enamel)
loft("Bumper", [skirt(r, z) for r, z in ((3.36, .80), (3.50, .80), (3.55, .85), (3.55, .97), (3.50, 1.02), (3.34, 1.02))], rubber, True)
wh, wd, fk = [], [], []
for i in range(3):
    a = math.radians(90 + 120 * i)
    c = Vector((2.62 * math.cos(a), 2.62 * math.sin(a), 0))
    for s in (-1, 1):
        p = c + Vector((s * .19, 0, .46))
        wh.append(turned("w%d%d" % (i, s), p - Vector((.09, 0, 0)), [(.28, 0), (.39, .0), (.46, .04), (.46, .14), (.39, .18), (.28, .18)], rubber, "X", 56))
        wd.append(cylinder("h%d%d" % (i, s), p, .285, .13, steel, axis="X", sides=48, bevel=.02))
    fk.append(cylinder("f%d" % i, c + Vector((0, 0, .46)), .07, .62, steel, axis="X", sides=24))
    fk.append(cylinder("k%d" % i, c + Vector((0, 0, .75)), .26, .50, steel, sides=32))
join("Tyres", wh)
join("Wheels", wd)
join("Wheel axles", fk)
for i in range(3):
    a = math.radians(90 + 120 * i)
    scr.screw((2.62 * math.cos(a), 2.62 * math.sin(a), 1.35), (0, 0, 1), .13, i)
scr.part("Screws", steel)
crisp()
finish("tvcamera")
