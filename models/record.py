"""Two records, each lying flat with its first side up: record.glb, a 12-inch LP (302 mm, grooves from radius 146 to 62 mm, label 100 mm,
hole 7.2 mm) and record45.glb, a 7-inch single (175 mm, label 90 mm, hole 38 mm). Unit: 100 mm; the thickness is drawn half as much again.
The grooves are ridges of the mesh, wavy like recorded sound, so the light runs over them as the record turns.
The disc is one piece with more than nine tenths of the triangles: the plugin then breaks it into shards instead of parts."""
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



vinyl = material("vinyl", (.006, .006, .007), 0, .17)


def disc(name, radius, hole, label, first, last, songs, ridges, sides):
    """The pressed disc. songs: how long each track is, from the outside; between them lies a smooth band."""
    top = [(hole, .0), (hole + .004, .016), (label - .02, .016), (label + .012, .016), (label + .03, .011), (last - .055, .011), (last - .050, .008), (last - .044, .008), (last - .040, .011)]
    total, r, rows = sum(songs) + .17 * (len(songs) - 1), last, []
    for k, s in enumerate(reversed(songs)):
        wide = (first - last) * s / total
        n = max(3, round(ridges * s / total))
        for i in range(n):
            a = r + wide * i / n
            rows += [(a, .0105, 0), (a + wide / n * .30, .0065, 1), (a + wide / n * .70, .0065, 1)]
        r += wide
        rows.append((r, .0105, 0))
        gap = (first - last) * .17 / total
        if k < len(songs) - 1:
            rows += [(r + gap * .15, .0115, 0), (r + gap * .85, .0115, 0)]
            r += gap
    rows += [(first + .008, .012, 0), (radius - .022, .015, 0), (radius - .008, .014, 0), (radius, .006, 0)]
    up = [(a, h, 0) for a, h in top] + rows
    whole = up + [(a, -h, w) for a, h, w in reversed(up[1:])]
    rings, step = [], (first - last) / ridges
    for j, (a, h, w) in enumerate(whole):
        ring_ = []
        for i in range(sides):
            t = 2 * math.pi * i / sides
            loud = noise.noise(Vector((math.cos(t) * 3.1 + j // 3 * .37, math.sin(t) * 3.1, a * 9))) if w else 0
            q = a + step * .16 * noise.noise(Vector((math.cos(t) * 9, math.sin(t) * 9, a * 40))) * w
            z = h + math.copysign(.0028 * loud, h) * w
            ring_.append((q * math.cos(t), q * math.sin(t), z))
        rings.append(ring_)
    return loft(name, rings, vinyl, True)


def curved(name, text, radius, middle, size, mat, z, inward=False):
    """Lettering round the label; middle = angle in degrees of its middle, 90 = top."""
    parts, wide = [], size * .66
    for i, c in enumerate(text):
        if c == " ":
            continue
        a = middle + (1 if inward else -1) * math.degrees((i - (len(text) - 1) / 2) * wide / radius)
        w = words(name + str(i), c, (radius * math.cos(math.radians(a)), radius * math.sin(math.radians(a)), z), size, mat, axis="Z", depth=.0025)
        parts.append(turn(w, 0, 0, a - 90 + (180 if inward else 0)))
    return parts


def label(name, side, radius, hole, colour, ring_, z):
    """side: 1 above, -1 below."""
    sec = [(hole + .012, 0), (radius, 0), (radius, .003), (radius - .004, .0045), (hole + .016, .0045), (hole + .012, .003)]
    parts = [turned(name, (0, 0, z * side), sec, colour, "Z" if side > 0 else "-Z", 96)]
    for i, (r, w) in enumerate(((radius * .93, .008), (radius * .875, .003))):
        parts.append(turned("%s ring %d" % (name, i), (0, 0, z * side), [(r - w, .002), (r + w, .002), (r + w, .0065), (r - w, .0065)], ring_, "Z" if side > 0 else "-Z", 64))
    return parts


def back(parts):
    """Lettering for the other side."""
    m = Matrix.Rotation(math.pi, 4, "X")
    bpy.context.view_layer.update()
    for p in parts:
        p.matrix_world = m @ p.matrix_world
    return parts


# ---------------------------------------------------------------- the LP
orange = material("orange label", (.34, .036, .008), 0, .42)
disc("LP", 1.51, .036, .50, 1.46, .64, (3.1, 2.4, 3.6, 2.2, 3.3), 56, 192)
for s, n in ((1, "1"), (-1, "2")):
    a = label("Label " + n, s, .50, .036, orange, cream, .0165)
    join("Label rings " + n, a[1:])
    t = [words("speed" + n, "33 1/3", (0, .205, .0235), .235, cream, axis="Z", depth=.0025), words("rpm" + n, "RPM", (0, .075, .0235), .070, cream, axis="Z", depth=.0025),
         words("side" + n, "SIDE " + n, (0, -.115, .0235), .095, cream, axis="Z", depth=.0025)]
    t += curved("lp" + n, "LONG PLAYING RECORD", .375, 270, .062, cream, .0235, True)
    bars = Bits()
    for i, w in enumerate((.36, .28, .33)):
        bars.block((0, -.195 - i * .038, .0225), (w, .010, .004))
    t.append(bars.part("lines" + n, cream))
    join("Label print " + n, t if s > 0 else back(t))
ring("Hole edge", (0, 0, .0205), .042, .0045, brass, sides=48, around=8)
crisp(25)
finish("record", 25)

# ---------------------------------------------------------------- the single
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
teal = material("teal label", (.004, .060, .085), 0, .40)
silver = material("silver print", (.72, .74, .76), .8, .34)
disc("Single", .875, .191, .45, .835, .535, (1,), 27, 300)
for s, n in ((1, "A"), (-1, "B")):
    a = label("Label " + n, s, .45, .191, teal, silver, .0165)
    join("Label rings " + n, a[1:])
    t = [words("speed" + n, "45", (-.310, .0, .0235), .165, silver, axis="Z", depth=.0025), words("side" + n, n, (.310, .0, .0235), .165, silver, axis="Z", depth=.0025)]
    t += curved("rpm" + n, "45 RPM", .305, 90, .105, silver, .0235) + curved("sp" + n, "SINGLE", .305, 270, .090, silver, .0235, True)
    join("Label print " + n, t if s > 0 else back(t))
    grip = Bits()
    for i in range(90):
        c, q = math.cos(math.radians(4 * i)), math.sin(math.radians(4 * i))
        grip.bar((.464 * c, .464 * q, .0165 * s), (.478 * c, .478 * q, .0165 * s), .014, .010)
    grip.part("Grip ring " + n, vinyl)
crisp(25)
finish("record45", 25)
