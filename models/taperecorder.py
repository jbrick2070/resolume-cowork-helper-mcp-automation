"""A studio tape machine for quarter-inch tape, lying in its cradle with the deck sloped 38 degrees. Unit: 100 mm.
Deck 620 x 540; 10.5-inch reels (267 mm) with three windows; order of the heads: erase, record, play, then capstan and pinch roller.
Built flat, face up, and tipped at the end. The three motors are inside, because the show takes it apart."""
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


def painted(name, metal=0.0, rough=.5):
    """A material whose colour comes from the corners of the mesh."""
    m = material(name, (1, 1, 1), metal, rough)
    t = m.node_tree
    a = t.nodes.new("ShaderNodeVertexColor")
    a.layer_name = "Colour"
    t.links.new(a.outputs["Color"], next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


def paint(o, colour):
    """colour(point) gives linear red, green, blue."""
    c = o.data.color_attributes.new("Colour", "FLOAT_COLOR", "POINT")
    for v, d in zip(o.data.vertices, c.data):
        d.color = (*colour(v.co), 1)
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


def ribbon(name, points, wide, thick, mat, at=0.0):
    """A tape standing on edge: points (x, y), its middle at height `at`."""
    p, rings = [Vector(q) for q in points], []
    for i, q in enumerate(p):
        d = (p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]).normalized()
        n = Vector((-d.y, d.x)) * thick / 2
        rings.append([(q.x + s * n.x, q.y + s * n.y, at + h * wide / 2) for s, h in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    return loft(name, rings, mat)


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


def grain(across, along, dark=(.030, .009, .004), light=(.25, .085, .026)):
    """Walnut: long streaks. across / along = how fast the colour changes over x, y, z."""
    def f(p):
        q = Vector((p.x * along[0], p.y * along[1], p.z * along[2]))
        wave, s = noise.noise(q * .5 + Vector((3, 7, 1))) * .75, q.x + q.y + q.z
        t = p.x * across[0] + p.y * across[1] + p.z * across[2] + wave
        v = .52 + .16 * math.sin(t * 7.3 + 2 * noise.noise(Vector((t * 1.5, s, 9)))) + .45 * noise.noise(Vector((t * 8, s * .8, 2))) + .40 * noise.noise(Vector((t * 21, s * 1.5, 5)))
        v = min(max(v, 0), 1) ** 1.3
        return tuple(a + (b - a) * v for a, b in zip(dark, light))
    return f


def louvre(metal, dark, at, along, out, up, length, high, deep):
    """One pressed louvre: a sloping lip with a dark slit under it."""
    at, along, out, up = Vector(at), Vector(along) * length / 2, Vector(out), Vector(up)
    sec = [(0, .5), (-.02, .5), (-.02, -.5), (deep, -.5), (deep, -.38)]
    metal.add([at + s * along * (1 if k else .94 if k == 9 else 1) + out * o_ + up * h * high for s in (-1, 1) for k, (o_, h) in enumerate(sec)],
              [tuple(range(5)), tuple(range(5, 10))] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)])
    c = at - up * high * .72
    dark.add([c + s * along * .98 + out * o_ + up * h for s in (-1, 1) for o_, h in ((-.02, -high * .18), (.012, -high * .18), (.012, high * .18), (-.02, high * .18))],
             [(0, 1, 2, 3), (4, 5, 6, 7)] + [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)])



deckm = material("brushed deck", (.085, .105, .110), .35, .36)
panel = material("dark panel", (.028, .031, .036), .3, .38)
body = material("body enamel", (.055, .062, .068), .35, .36)
alu = material("reel aluminium", (.66, .67, .69), 1, .27)
tape = material("tape", (.105, .040, .020), .15, .22)
walnut = painted("walnut", rough=.25)
face = material("meter face", (.50, .40, .22), 0, .5, glow=.30)
needle = material("needle", (.02, .015, .012), 0, .4)
W, D, TY, TZ = 6.2, 5.4, -1.02, .24     # deck, the tape line, height of the tape's middle
S, T = (-1.50, 1.15), (1.50, 1.15)      # supply and take-up reel

# ---------------------------------------------------------------- body and deck
loft("Body", [[(x, y - .05, z) for x, y in rounded(W - 2 * a, D - .1 - 2 * a, .16, 5)] for a, z in ((.10, -1.62), (.02, -1.58), (0, -1.50), (0, -.16))], body)
for s in (-1, 1):
    x0 = s * (W / 2 + .012)
    # a cheek of solid walnut: a slab with softened edges, laid out finely enough to carry its grain
    ny, nz, q, f = 64, 20, [], []
    for side in (0, 1):
        for i in range(ny + 1):
            for k in range(nz + 1):
                y, z = -2.86 + 5.70 * i / ny, -1.74 + 1.90 * k / nz
                soft = .05 if (i in (0, ny) or k in (0, nz)) else 0
                yy = y + (soft if i == 0 else -soft if i == ny else 0) * side
                zz = z + (soft if k == 0 else -soft if k == nz else 0) * side
                q.append((x0 + s * (.0 if not side else (.20 if soft else .24)), yy, zz))
    m_ = nz + 1
    base = (ny + 1) * m_
    for i in range(ny):
        for k in range(nz):
            a = i * m_ + k
            f += [(a, a + 1, a + m_ + 1, a + m_), (base + a, base + a + m_, base + a + m_ + 1, base + a + 1)]
    edge = [(i * m_) for i in range(ny + 1)] + [ny * m_ + k for k in range(1, m_)] + [i * m_ + nz for i in range(ny - 1, -1, -1)] + [k for k in range(nz - 1, 0, -1)]
    f += [(edge[i], edge[(i + 1) % len(edge)], base + edge[(i + 1) % len(edge)], base + edge[i]) for i in range(len(edge))]
    paint(shape("Walnut cheek " + ("left" if s < 0 else "right"), q, f, walnut), grain((0, 0, 1), (.5, .5, .2)))
plate("Deck plate", rounded(W, 4.02, .10, 4, 0, .61), .16, deckm, (0, 0, -.08), "Z", bevel=.025)
plate("Control panel", rounded(W, 1.32, .10, 4, 0, -2.10), .16, panel, (0, 0, -.06), "Z", bevel=.025)
scr = Bits()
for x in (-2.98, 0, 2.98):
    for y in (2.50, -1.30):
        scr.screw((x, y, .005), (0, 0, 1), .05, x * 3 + y)
for x in (-2.98, 2.98):
    for y in (-1.56, -2.64):
        scr.screw((x, y, .025), (0, 0, 1), .05, x + y)


# ---------------------------------------------------------------- reels
def reel(name, c, wound, spin):
    x, y = c
    join(name + " table", [lathe("t", (x, y, 0), [(0, 0), (.62, 0), (.62, .05), (.56, .08), (.56, .125), (0, .125)], panel, sides=72), turned("r", (x, y, .02), [(.60, 0), (.68, 0), (.68, .03), (.60, .04)], chrome, "Z", 72)])
    win = []
    for i in range(3):
        a = spin + 120 * i
        win.append(arc(0, 0, 1.13, a - 38, a + 38, 24) + arc(0, 0, .66, a + 30, a - 30, 12))
    small = [arc(0, 0, .035, 0, 330, 11)]
    holes = win + [[(px + .93 * math.cos(math.radians(spin + 60 + 120 * i)), py + .93 * math.sin(math.radians(spin + 60 + 120 * i))) for px, py in small[0]] for i in range(3)]
    fl = [plate("f%d" % k, arc(0, 0, 1.335, 0, 357, 119), .026, alu, (x, y, z), "Z", bevel=.007, holes=holes) for k, z in enumerate((TZ - .085, TZ + .085))]
    join(name + " flanges", fl)
    lathe(name + " hub", (x, y, TZ - .10), [(0, 0), (.56, 0), (.56, .215), (.53, .235), (.30, .235), (.28, .215), (0, .215)], alu, sides=72)
    r0 = Bits()
    for i in range(6):
        a = math.radians(spin + 60 * i)
        r0.rod((x + .44 * math.cos(a), y + .44 * math.sin(a), TZ + .12), (x + .44 * math.cos(a), y + .44 * math.sin(a), TZ + .15), .035, 20, soft=.006)
    r0.part(name + " rivets", brass)
    sec, n = [(.55, -.045), (.55, .042)], int((wound - .55) / .032)
    for i in range(n):
        r = .56 + (wound - .56) * i / n
        sec += [(r + .004, .042), (r + .012, .036), (r + .022, .042)]
    turned(name + " tape", (x, y, TZ), sec + [(wound, .044), (wound, -.045)], tape, "Z", 112)
    w = [turned("k", (x, y, TZ + .11), [(.03, 0), (.25, 0), (.25, .05), (.20, .08), (.18, .20), (.14, .23), (.03, .23)], chrome, "Z", 56)]
    for i in range(3):
        a = spin + 60 + 120 * i
        b = box("w%d" % i, (0, 0, 0), (.30, .10, .10), chrome, bevel=.03, segments=3)
        b.matrix_world = Matrix.Translation((x, y, TZ + .24)) @ Matrix.Rotation(math.radians(a), 4, "Z") @ Matrix.Translation((.20, 0, 0))
        w.append(b)
    join(name + " lock", w)


reel("Supply reel", S, 1.20, 78)
reel("Take-up reel", T, .86, 20)

# ---------------------------------------------------------------- tape path
G = .09


def roller(name, x, y, r=G):
    return join(name, [turned("r", (x, y, .02), [(.02, 0), (r + .035, 0), (r + .035, .14), (r, .15), (r, .29), (r + .035, .30), (r + .035, .34), (r * .8, .37), (.02, .37)], chrome, "Z", 48), lathe("c", (x, y, .37), [(0, 0), (.035, 0), (.03, .03), (0, .035)], brass, sides=24)])


for s, side in ((-1, "left"), (1, "right")):
    roller("Tension roller " + side, s * 2.60, -.60)
    roller("Guide roller " + side, s * 2.05, TY + G)
    q = Bits()
    q.bar((s * 2.60, -.60, .035), (s * 2.86, -.16, .035), .11, .05)
    q.rod((s * 2.86, -.16, 0), (s * 2.86, -.16, .10), .10, 32, soft=.015)
    q.part("Tension arm " + side, steel)
wrap = arc(*S, 1.205, 150, 180, 4) + arc(-2.60, -.60, G + .008, 180, 225, 5) + arc(-2.05, TY + G, G + .008, 245, 270, 4)
wrap += [(x, TY - .008) for x in (-1.4, -.9, -.78, -.6, -.35, -.15, .05, .32, .52, .72, 1.0, 1.25, 1.6)]
wrap += arc(2.05, TY + G, G + .008, 270, 295, 4) + arc(2.60, -.60, G + .008, 315, 358, 5) + arc(*T, .865, 0, 30, 4)
ribbon("Tape", wrap, .10, .012, tape, TZ)

box("Head plate", (-.10, -.62, .03), (2.62, .84, .08), steel, bevel=.02)


def head(name, x, half, mat, gap):
    """A metal block with a curved face towards the tape."""
    out = [(x - half, -.62), (x - half, -.88)] + [(x - half + 2 * half * i / 14, -.90 - (.105) * math.sqrt(max(0, 1 - (2 * i / 14 - 1) ** 2))) for i in range(15)] + [(x + half, -.88), (x + half, -.62)]
    b = plate("b", out, .30, mat, (0, 0, TZ), "Z", bevel=.014)
    g = Bits()
    for k in range(gap):
        g.block((x, -1.0055, TZ - .02 + (k - (gap - 1) / 2) * .055), (.022, .012, .030))
    shield = [box("s%d" % s, (x + s * (half + .035), -.80, TZ - .02), (.022, .30, .34), steel) for s in (-1, 1)]
    return join(name, [b, g.part("g", black)] + shield)


head("Erase head", -.78, .13, brass, 1)
head("Record head", -.15, .21, chrome, 2)
head("Play head", .52, .21, chrome, 2)
cover = plate("c", rounded(2.42, .52, .12, 6), .10, alu, (-.10, -.50, .50), "Z", bevel=.03)
wall = [box("w1", (-.10, -.29, .27), (2.30, .08, .42), alu, bevel=.02), box("w2", (-1.22, -.50, .27), (.08, .46, .42), alu, bevel=.02), box("w3", (1.02, -.50, .27), (.08, .46, .42), alu, bevel=.02)]
join("Head cover", [cover] + wall)
join("Head labels", [words("h%d" % i, t, (x, -.52, .552), .105, black, axis="Z") for i, (t, x) in enumerate((("ERASE", -.78), ("RECORD", -.15), ("PLAY", .52)))])
CXX = 1.38
lathe("Capstan", (CXX, TY + .045, 0), [(0, 0), (.17, 0), (.17, .06), (.10, .10), (.045, .11), (.045, .46), (.035, .48), (0, .48)], chrome, sides=48)
turned("Pinch roller", (CXX, TY - .02 - .175, TZ - .09), [(.05, 0), (.165, 0), (.175, .01), (.175, .17), (.165, .18), (.05, .18)], rubber, "Z", 64)
lathe("Pinch roller cap", (CXX, TY - .195, .02), [(0, 0), (.06, 0), (.06, .32), (.10, .33), (.10, .36), (.05, .385), (0, .39)], steel, sides=40)
q = Bits()
q.bar((CXX, TY - .195, .065), (CXX + .42, TY - .02 - .02, .065), .13, .06)
q.rod((CXX + .42, TY - .04 + .0, 0), (CXX + .42, TY - .04, .14), .10, 32, soft=.015)
q.part("Pinch arm", steel)

# ---------------------------------------------------------------- controls
sym = Bits()
Y0 = -2.32
tri = lambda x, y, s, d: [(x - d * s * .5, y - s * .55), (x + d * s * .5, y), (x - d * s * .5, y + s * .55)][::d]
for i, (n_, c, g, col) in enumerate((("Rewind button", "<<", .55, (.42, .27, .11)), ("Forward button", ">>", .55, (.42, .27, .11)), ("Play button", ">", 1.7, (.03, .42, .09)), ("Stop button", "#", .45, (.40, .33, .22)), ("Record button", "o", .80, (.50, .018, .010)))):
    x = -2.62 + i * .50
    box(n_, (x, Y0, .10), (.42, .46, .20), material(n_, col, 0, .28, glow=g), bevel=.045, segments=3)
    z = .195, .212
    if c == "<<":
        sym.prism(tri(x - .07, Y0, .14, -1), *z)
        sym.prism(tri(x + .07, Y0, .14, -1), *z)
    elif c == ">>":
        sym.prism(tri(x - .07, Y0, .14, 1), *z)
        sym.prism(tri(x + .07, Y0, .14, 1), *z)
    elif c == ">":
        sym.prism(tri(x, Y0, .19, 1), *z)
    elif c == "#":
        sym.prism([(x - .08, Y0 - .08), (x + .08, Y0 - .08), (x + .08, Y0 + .08), (x - .08, Y0 + .08)], *z)
    else:
        sym.prism(arc(x, Y0, .09, 0, 345, 23), *z)
sym.part("Button signs", black)
plate("Button frame", rounded(2.62, .60, .08, 4, -1.62, Y0), .05, chrome, (0, 0, .035), "Z", bevel=.012, holes=[rounded(2.50, .50, .05, 4, -1.62, Y0)])
# tape counter: five drums with numbers
box("Counter", (-1.98, -1.74, .05), (1.02, .34, .10), black, bevel=.02)
dr = [cylinder("d%d" % i, (-2.34 + i * .18, -1.74, .045), .115, .155, cream, axis="X", sides=40) for i in range(5)]
join("Counter drums", dr)
join("Counter numbers", [words("cn%d" % i, t, (-2.34 + i * .18, -1.74, .158), .17, black, axis="Z", depth=.006) for i, t in enumerate("04217")])
sp = knob("Speed switch", (-.82, -1.76, .02), .15, .20, black, alu, cream, 38)
join("Panel lettering", [words("p%d" % i, t, (x, y, .022), s, cream, axis="Z") for i, (t, x, y, s) in enumerate((("7.5", -1.10, -1.60, .105), ("15", -.54, -1.60, .105), ("INPUT", .22, -1.505, .10), ("OUTPUT", .22, -2.60, .10)))])
knob("Input knob", (.22, -1.78, .02), .19, .24, black, alu, cream, 30, 20)
knob("Output knob", (.22, -2.33, .02), .19, .24, black, alu, cream, -40, 20)


def meter(name, x, swing):
    y, w, h = -2.05, 1.08, .86
    box(name + " case", (x, y, .04), (w, h, .12), black, bevel=.03, segments=3)
    plate(name + " bezel", rounded(w, h, .09, 5), .06, chrome, (x, y, .125), "Z", bevel=.018, holes=[rounded(w - .12, h - .12, .06, 5)])
    f = Bits()
    f.prism(rounded(w - .12, h - .12, .06, 4, x, y), .09, .108)
    f.part(name + " dial", face)
    o, r = (x, y - .36), .56
    m, hot = Bits(), Bits()
    at = lambda v, rr: (o[0] + rr * math.sin(math.radians(v)), o[1] + rr * math.cos(math.radians(v)))
    for i, v in enumerate((-44, -30, -21, -13, -4, 5, 14, 24, 34, 44)):
        a, b = at(v, r), at(v, r + (.075 if i % 2 == 0 or i == 7 else .05))
        (hot if v > 14 else m).bar((*a, .112), (*b, .112), .014, .010)
    for lo, hi, k, th in ((-45, 14, m, .010), (14, 45, hot, .035)):
        pts = [at(lo + (hi - lo) * i / 12, r) for i in range(13)] + [at(hi - (hi - lo) * i / 12, r + th) for i in range(13)]
        for i in range(12):
            k.prism([pts[i], pts[25 - i], pts[24 - i], pts[i + 1]][::-1], .106, .115)
    parts = [m.part("m", needle)] + [words(name + t, t, (*at(v, r + .135), .110), .082, needle, axis="Z", depth=.004) for t, v in (("20", -42), ("10", -26), ("5", -8), ("0", 13))] + [words(name + "vu", "VU", (x, y - .14, .110), .15, needle, axis="Z", depth=.004)]
    join(name + " scale", parts)
    hot.part(name + " red range", red)
    n = Bits()
    n.bar((*at(swing, .02), .135), (*at(swing, .62), .135), .013, .010)
    n.rod((*o, .10), (*o, .15), .06, 24)
    n.part(name + " needle", needle)



meter("Left meter", 1.13, 6)
meter("Right meter", 2.37, -10)

# ---------------------------------------------------------------- front apron: handles, headphone sockets
FY = -2.70
for s in (-1, 1):
    x = s * 2.05
    join("Front handle " + ("left" if s < 0 else "right"), [pipe("bow", [(x - .55, FY + .02, -.88), (x - .55, FY - .22, -.88), (x - .47, FY - .31, -.88), (x + .47, FY - .31, -.88), (x + .55, FY - .22, -.88), (x + .55, FY + .02, -.88)], .06, chrome, smooth=False, around=14)]
         + [cylinder("fl%d" % k, (x + k * .55, FY - .02, -.88), .14, .05, steel, axis="-Y", sides=32, bevel=.012) for k in (-1, 1)])
plate("Socket strip", rounded(1.75, .72, .08, 4), .05, panel, (0, FY - .015, -.86), "-Y", bevel=.014)
jk, jh = Bits(), Bits()
for x in (-.50, 0, .50):
    jk.rod((x, FY - .03, -.78), (x, FY - .10, -.78), .13, 6, soft=.012)
    jk.rod((x, FY - .09, -.78), (x, FY - .15, -.78), .085, 32, soft=.012)
    jh.rod((x, FY - .14, -.78), (x, FY - .154, -.78), .045, 24)
jk.part("Headphone sockets", brass)
jh.part("Headphone holes", black)
words("Socket lettering", "PHONES    LINE    CUE", (0, FY - .043, -1.08), .125, cream)

# ---------------------------------------------------------------- inside and behind
for n_, x, y, r, h in (("Supply motor", *S, .62, 1.05), ("Take-up motor", *T, .62, 1.05), ("Capstan motor", CXX - .1, -1.0, .46, .95)):
    join(n_, [turned("m", (x, y, -.18 - h), [(.05, 0), (r * .92, 0), (r, .05), (r, h - .05), (r * .92, h), (.05, h)], iron, "Z", 72), turned("c", (x, y, -.18 - h * .72), [(r * .9, 0), (r * 1.03, 0), (r * 1.03, h * .42), (r * .9, h * .42)], copper, "Z", 72), cylinder("a", (x, y, -.10), .08, .2, steel, sides=24)])
lips, slit = Bits(), Bits()
for i in range(9):
    for x in (-1.7, 1.7):
        louvre(lips, slit, (x, 2.60, -.42 - i * .115), (1, 0, 0), (0, 1, 0), (0, 0, 1), 1.5, .085, .06)
lips.part("Back louvres", body)
slit.part("Back slits", black)
box("Socket plate", (0, 2.62, -.86), (1.30, .06, 1.02), deckm, bevel=.015)
so, ho = Bits(), Bits()
for i, x in enumerate((-.42, 0, .42)):
    for z in (-.62, -1.10):
        so.rod((x, 2.63, z), (x, 2.70, z), .155, 40, soft=.015)
        for a in (90, 210, 330):
            ho.rod((x + .06 * math.cos(math.radians(a)), 2.69, z + .06 * math.sin(math.radians(a))), (x + .06 * math.cos(math.radians(a)), 2.706, z + .06 * math.sin(math.radians(a))), .024, 12)
so.part("Line sockets", chrome)
ho.part("Socket holes", black)
box("Bottom plate", (0, -.05, -1.64), (5.4, 4.6, .06), steel, bevel=.02)

# ---------------------------------------------------------------- tip it, then the cradle it lies in
A = math.radians(38)
tip = Matrix.Rotation(A, 4, "X") @ Matrix.Translation((0, 0, .4))
scr.part("Screws", steel)
bpy.context.view_layer.update()
for o in list(bpy.context.scene.objects):
    o.matrix_world = tip @ o.matrix_world
u = lambda x, y, z: tuple(tip @ Vector((x, y, z)))
floor = u(0, -2.4, -1.75)[2] - .55
feet = Bits()
for s in (-1, 1):
    a, b = Vector(u(s * 2.45, -2.25, -1.74)), Vector(u(s * 2.45, 2.15, -1.74))
    foot1, foot2 = Vector((a.x, a.y - .15, floor)), Vector((b.x, b.y + .35, floor))
    pipe("Cradle " + ("left" if s < 0 else "right"), [tuple(a + (b - a) * .02), tuple(b), tuple(foot2 + Vector((0, 0, .16))), tuple(foot2 + Vector((0, -.14, .02))), tuple(foot1 + Vector((0, .14, .02))), tuple(foot1 + Vector((0, 0, .16))), tuple(a + Vector((0, -.05, -.05)))], .10, chrome, smooth=False, around=14, closed=False)
    for f in (foot1 + Vector((0, .35, 0)), foot2 + Vector((0, -.35, 0))):
        feet.rod(f + Vector((0, 0, .02)), f + Vector((0, 0, -.16)), .17, 32, .15, soft=.03)
q = Bits()
for y in (-1.6, 1.5):
    q.rod(u(-2.45, y, -1.76), u(2.45, y, -1.76), .08, 32)
q.part("Cross tubes", chrome)
feet.part("Feet", rubber)
crisp()
finish("taperecorder")
