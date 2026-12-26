"""A three-stage launch vehicle of no make on its launch table: 5 m thick, 40 m high from the ground, about 250 t;
1 unit = 1 m. Five engines below, one in the open lattice between stages one and two, a small one inside the corrugated
adapter under stage three, a payload fairing in two halves on top."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *

white_paint = material("white paint", (.25, .25, .245), .05, .36)
black_paint = material("black paint", (.012, .012, .014), .05, .38)
orange = material("signal orange", (.42, .070, .008), .05, .40)
alu = material("aluminium", (.33, .34, .36), .95, .30)
alu2 = material("dull aluminium", (.24, .25, .26), .9, .44)
niobium = material("engine bell", (.17, .13, .12), .95, .30)
bell_in = material("bell inside", (.045, .035, .032), .6, .6)
table_paint = material("table paint", (.30, .165, .012), .1, .5)
table_steel = material("table steel", (.095, .10, .105), .6, .5)
concrete = material("concrete", (.13, .125, .11), 0, .9)
blanket = material("blanket", (.60, .34, .08), 1, .32)
rad, cos, sin, pi = math.radians, math.cos, math.sin, math.pi


# ---- helpers of this script
def loft(name, rows, mat, bevel=0.0, closed=False):
    n, pts, faces = len(rows[0]), [p for r in rows for p in r], []
    pairs = list(range(len(rows) - 1)) + ([-1] if closed else [])
    for a in pairs:
        b, a = (a + 1, a) if a >= 0 else (0, len(rows) - 1)
        faces += [(a * n + i, a * n + (i + 1) % n, b * n + (i + 1) % n, b * n + i) for i in range(n)]
    if not closed:
        faces += [tuple(range(n)), tuple(range(len(pts) - n, len(pts)))]
    return shape(name, pts, faces, mat, bevel=bevel)


class Bars:
    """Many bars in one mesh. Their ends run to a point in the joint, so bars that share a joint are one piece."""
    def __init__(self):
        self.p, self.f = [], []

    def bar(self, a, b, r, sides=8):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        u = d.orthogonal().normalized()
        w = d.cross(u)
        n = len(self.p)
        self.p.append(a)
        for q in (a, b):
            self.p += [q + r * (cos(2 * pi * i / sides) * u + sin(2 * pi * i / sides) * w) for i in range(sides)]
        self.p.append(b)
        for i in range(sides):
            j = (i + 1) % sides
            self.f += [(n, n + 1 + j, n + 1 + i), (n + 1 + i, n + 1 + j, n + 1 + sides + j, n + 1 + sides + i), (n + 1 + 2 * sides, n + 1 + sides + i, n + 1 + sides + j)]

    def build(self, name, mat):
        return shape(name, self.p, self.f, mat)


def ribbed(name, r0, r1, z0, z1, count, deep, mat, wall=.10):
    """A skirt of corrugated sheet: count ridges round it; open above and below."""
    def row(r, z, d):
        out = []
        for i in range(count):
            for a, q in ((-.40, 0), (-.18, 1), (.18, 1), (.40, 0)):
                t = 2 * pi * (i + a) / count
                out.append(((r + d * q) * cos(t), (r + d * q) * sin(t), z))
        return out
    return loft(name, [row(r0, z0, deep), row(r1, z1, deep), row(r1 - wall, z1, 0), row(r0 - wall, z0, 0)], mat, closed=True)


def patch(name, r, a0, a1, z0, z1, mat, thick=.035, n=16, r2=None):
    """A curved plate lying on the hull, from angle a0 to a1 (degrees, 0 = the right, 270 = the front)."""
    r2 = r if r2 is None else r2
    row = lambda q, z: [((q + d) * cos(rad(a0 + (a1 - a0) * i / n)), (q + d) * sin(rad(a0 + (a1 - a0) * i / n)), z) for d, ks in ((thick, range(n + 1)), (-.02, range(n, -1, -1))) for i in ks]
    return loft(name, [row(r, z0), row(r2, z1)], mat)


def lettering(name, text, r, a, z, size, mat):
    """A number bent round the hull."""
    c = bpy.data.curves.new(name, "FONT")
    c.font = bpy.data.fonts.load("C:/Windows/Fonts/ariblk.ttf", check_existing=True)
    c.body, c.size, c.extrude, c.align_x, c.align_y, c.resolution_u = text, size, .02, "CENTER", "CENTER", 4
    o = bpy.data.objects.new(name, c)
    bpy.context.collection.objects.link(o)
    m = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    b = bmesh.new()
    b.from_mesh(m)
    lo, hi = min(v.co.x for v in b.verts), max(v.co.x for v in b.verts)
    for k in range(1, int((hi - lo) / .12) + 1):
        bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=(lo + k * .12, 0, 0), plane_no=(1, 0, 0), dist=1e-5)
    for v in b.verts:
        t, q = rad(a) + v.co.x / r, r + .022 + v.co.z
        v.co = (q * cos(t), q * sin(t), z + v.co.y)
    b.to_mesh(m)
    b.free()
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(mat)
    return o


def bell(name, x, y, z, r, length, mat=niobium):
    """An engine: bell with hoops, chamber, pump, pipes, two steering jacks. z = its mouth."""
    prof = [(r * (.30 + .70 * (1 - t) ** .62 if t < 1 else .30), z + length * .72 * t) for t in [i / 12 for i in range(13)]]
    prof = [(r * (.27 + .73 * math.sqrt(max(0, 1 - (t * .97) ** 1.35))), z + length * .70 * t) for t in [i / 14 for i in range(15)]]
    th = prof[-1][0]
    outer = [(r + .03, z), (r + .045, z + .05)] + prof[1:] + [(th * 1.0, z + length * .73), (th * 1.55, z + length * .80), (th * 1.6, z + length * .93), (th * 1.2, z + length * .97), (0, z + length)]
    parts = [lathe(name, (x, y, 0), outer, mat, sides=48)]
    parts.append(lathe("in", (x, y, 0), [(r + .03, z)] + [(q - .035, h) for q, h in prof] + [(0, prof[-1][1])], bell_in, sides=48))
    hoops = []
    for t in (2, 5, 8, 11):
        hoops.append(ring("hp", (x, y, prof[t][1]), prof[t][0] + .012, .028, steel, sides=48, around=6))
    hoops.append(ring("hp", (x, y, z + length * .80), th * 1.75, .07, steel, sides=40, around=10))
    gear = [cylinder("pump", (x + th * 2.5, y, z + length * .72), th * .62, length * .34, alu2, bevel=.03, sides=28), cylinder("pump2", (x + th * 2.5, y, z + length * .93), th * .42, length * .14, steel, bevel=.02, sides=24),
            pipe("p1", [(x + th * 2.5, y, z + length * .56), (x + th * 2.3, y, z + length * .45), (x + th * 1.7, y, z + length * .52), (x + th * 1.3, y, z + length * .62)], .07, steel, around=10),
            pipe("p2", [(x - th * 1.5, y, z + length * .86), (x - th * 2.6, y, z + length * .84), (x - th * 2.7, y, z + length * 1.10)], .08, alu, around=10),
            cylinder("j1", (x, y + th * 2.2, z + length * .80), .06, length * .55, chrome, sides=14), cylinder("j2", (x, y - th * 2.2, z + length * .80), .06, length * .55, chrome, sides=14)]
    bpy.context.view_layer.update()
    return join(name, parts), join(name + " hoops", hoops), join(name + " pump", gear)


R = 2.5
# ---- first stage
for k, (x, y) in enumerate([(0, 0)] + [(1.42 * cos(rad(45 + 90 * i)), 1.42 * sin(rad(45 + 90 * i))) for i in range(4)]):
    bell("Engine %d" % (k + 1), x, y, 3.55, .74, 2.3)
lathe("Thrust plate", (0, 0, 0), [(0, 5.55), (2.40, 5.55), (2.40, 5.70), (0, 5.70)], alu2, sides=64)
ribbed("Tail skirt", R + .12, R, 5.15, 7.2, 60, .07, white_paint, .14)
join("Skirt rings", [lathe("sr", (0, 0, z), [(R - .1, 0), (r, 0), (r + .05, .05), (r + .05, .15), (r, .20), (R - .1, .20)] + [(R - .1, 0)], alu, sides=96) for z, r in ((5.05, R + .15), (7.15, R + .04))])
dome = [(R * cos(t), sin(t)) for t in [pi / 2 * i / 8 for i in range(9)]]
lathe("Stage one tank", (0, 0, 0), [(0, 6.4)] + [(r - .02 if r else 0, 7.4 - 1.0 * h) for r, h in reversed(dome[:-1])] + [(R, 7.4), (R, 16.6)] + [(r, 16.6 + 1.25 * h) for r, h in dome[1:-1]] + [(0, 17.85)], white_paint, sides=96)
join("Weld rings one", [ring("wr", (0, 0, z), R, .030, alu, sides=96, around=8) for z in (9.6, 11.8, 14.0)])
ribbed("Tank bay one", R + .01, R + .01, 11.0, 11.6, 72, .05, alu, .08)
for i in range(4):
    a = 45 + 90 * i
    patch("Roll mark one %d" % (i + 1), R, a, a + 45, 7.5, 9.5, black_paint)
    patch("Roll mark two %d" % (i + 1), R, a + 45, a + 90, 14.15, 16.35, black_paint)
join("Raceways one", [loft("rw", [[(x, s * y, z) for x, y in ((-.22, R - .05), (-.22, R + .10), (-.12, R + .20), (.12, R + .20), (.22, R + .10), (.22, R - .05))] for z in (7.35, 7.5, 16.3, 16.5)], white_paint) for s in (-1, 1)] + [box("rwc", (0, s * (R + .10), z), (.52, .24, .10), alu, bevel=.02) for s in (-1, 1) for z in (8.6, 10.2, 12.4, 14.6)])
pipe("Feed line", [(R - .1, 0, 15.9), (R + .24, 0, 15.6), (R + .26, 0, 14.5), (R + .26, 0, 9.0), (R + .26, 0, 7.9), (R - .05, 0, 7.4)], .15, alu, around=16)
join("Feed line clips", [box("fc", (R + .16, 0, z), (.50, .44, .10), alu2, bevel=.02) for z in (8.8, 10.4, 12.3, 13.6, 14.9)])
lettering("Number one", "1", R, 270 + 25, 12.95, 1.9, black_paint)
lettering("Number one back", "1", R, 90 + 25, 12.95, 1.9, black_paint)

fins = []
for i in range(4):
    line = [(R - .02, 5.2), (R + 2.15, 4.55), (R + 2.30, 4.60), (R + 2.30, 6.0), (R + .10, 9.0), (R - .02, 9.05)]
    f = slab("Fin %d" % (i + 1), line, .22, white_paint, at=(0, 0, 0), axis="-Y", bevel=.07)
    tip = slab("ft", [(R + 1.45, 4.74), (R + 2.17, 4.52), (R + 2.34, 4.57), (R + 2.34, 6.02), (R + 1.45, 7.24)], .27, orange, axis="-Y", bevel=.06)
    vane = box("vane", (R + 1.2, 0, 4.80), (1.7, .10, .30), alu, bevel=.03)
    vane.rotation_euler = (0, rad(17), 0)
    fairing = loft("ff", [[(R - .05 + x * w, y * w2, z) for x, y in ((0, -.40), (.18, -.30), (.32, -.10), (.32, .10), (.18, .30), (0, .40))] for z, w, w2 in ((5.2, 1.3, 1), (7.6, 1.2, .9), (8.8, .9, .7), (9.8, .15, .15))], white_paint)
    f = join("Fin %d" % (i + 1), [f, tip, vane, fairing])
    f.data.transform(f.matrix_world)
    f.matrix_world = Matrix.Rotation(rad(45 + 90 * i), 4, "Z")

# ---- the open lattice, with the engine of stage two in it
b, n = Bars(), 12
node = lambda i, z: (R * cos(2 * pi * i / n) * .985, R * sin(2 * pi * i / n) * .985, z)
for i in range(n):
    b.bar(node(i, 16.95), node(i + .5, 19.65), .075, 10)
    b.bar(node(i + 1, 16.95), node(i + .5, 19.65), .075, 10)
b.build("Stage lattice", steel)
join("Lattice rings", [lathe("lr", (0, 0, z), [(R - .16, 0), (R + .03, 0), (R + .05, .04), (R + .05, .20), (R + .03, .24), (R - .16, .24), (R - .16, 0)], alu, sides=96) for z in (16.72, 19.62)])
bolts = cylinder("sb", (R + .07, 0, 16.84), .045, .06, steel, axis="X", sides=8)
join("Separation bolts", around(bolts, 24))
bell("Stage two engine", 0, 0, 17.95, .98, 1.75)

# ---- second stage
lathe("Stage two tank", (0, 0, 0), [(0, 19.70), (2.0, 19.70), (R, 19.86), (R, 24.6), (R - .02, 24.62), (2.1, 25.1), (1.2, 25.5), (0, 25.65)], white_paint, sides=96)
ribbed("Stage two skirt", R + .01, R + .01, 19.95, 20.95, 72, .06, alu, .1)
join("Weld rings two", [ring("wr", (0, 0, z), R, .030, alu, sides=96, around=8) for z in (21.05, 22.9, 24.5)])
for i in range(4):
    patch("Roll mark three %d" % (i + 1), R, 45 + 90 * i, 90 + 90 * i, 23.0, 24.4, black_paint)
lettering("Number two", "2", R, 270 + 5, 22.0, 1.45, black_paint)
lettering("Number two back", "2", R, 90 + 5, 22.0, 1.45, black_paint)
join("Raceways two", [loft("rw", [[(s * y, x, z) for x, y in ((-.16, R - .05), (-.16, R + .08), (-.08, R + .15), (.08, R + .15), (.16, R + .08), (.16, R - .05))] for z in (20.9, 21.0, 24.4, 24.55)], alu2) for s in (-1, 1)])
join("Ullage motors", [lathe("um", (R * 1.045 * cos(rad(20 + 90 * i)), R * 1.045 * sin(rad(20 + 90 * i)), 20.0), [(0, 0), (.13, 0), (.09, .16), (.16, .24), (.16, 1.05), (.10, 1.35), (0, 1.5)], orange, sides=24) for i in range(4)])

# ---- the adapter and stage three
R3 = 1.72
ribbed("Adapter", R - .02, R3, 24.66, 27.1, 48, .06, white_paint, .1)
join("Adapter rings", [lathe("ar", (0, 0, z), [(r - .15, 0), (r + .04, 0), (r + .07, .04), (r + .07, .16), (r + .04, .20), (r - .15, .20), (r - .15, 0)], alu, sides=96) for z, r in ((24.52, R), (27.05, R3 + .03))])
bell("Stage three engine", 0, 0, 25.85, .55, 1.3)
lathe("Stage three tank", (0, 0, 0), [(0, 27.12), (R3 - .2, 27.12), (R3, 27.3), (R3, 30.3), (R3 - .2, 30.5), (0, 30.5)], blanket, sides=96)
quilt = [box("q", (R3 * cos(rad(15 * i)), R3 * sin(rad(15 * i)), 28.85), (.05, .05, 2.75), alu, bevel=.012) for i in range(24)]
for i, q in enumerate(quilt):
    q.rotation_euler = (0, 0, rad(15 * i))
join("Blanket seams", quilt + [ring("qs", (0, 0, z), R3 + .01, .028, alu, sides=96, around=8) for z in (27.5, 28.4, 29.3, 30.2)])
balls = []
for i in range(4):
    a = rad(45 + 90 * i)
    balls += [ball("he", ((R3 + .18) * cos(a), (R3 + .18) * sin(a), 27.95), .30, alu, sides=24), box("hb", ((R3 + .05) * cos(a), (R3 + .05) * sin(a), 27.95), (.16, .16, .72), alu2, bevel=.02)]
    for u, w in ((.0, .16), (0, -.16)):
        balls.append(cylinder("rc", ((R3 + .20) * cos(a), (R3 + .20) * sin(a), 29.75 + w), .035, .20, niobium, top=.085, sides=16, axis="Z" if w > 0 else "-Z"))
    balls.append(box("rb", ((R3 + .10) * cos(a), (R3 + .10) * sin(a), 29.75), (.26, .26, .20), alu2, bevel=.03))
join("Helium balls and jets", balls)
patch("Number plate three", R3, 270 - 22, 270 + 22, 28.45, 29.9, white_paint, thick=.05)
lettering("Number three", "3", R3 + .05, 270, 29.15, 1.05, black_paint)

# ---- the fairing, two halves, with a seam
RF = 2.12
line = [(R3 - .05, 30.55), (R3 + .04, 30.60), (RF, 31.6), (RF, 35.2)]
for i in range(1, 15):
    t = i / 14
    line.append((RF * (1 - t ** 1.9) ** .74 if i < 14 else .16, 35.2 + 4.3 * t * (.985 if i < 14 else .985)))
inner = [(max(.05, r - .09), z - (.07 if z > 36 else 0)) for r, z in line]
for name, a0 in (("Fairing left", -90), ("Fairing right", 90)):
    N, pts, faces = 40, [], []
    prof = line + inner[::-1]
    for i in range(N + 1):
        a = rad(a0 + .4 + 179.2 * i / N)
        pts += [(r * cos(a), r * sin(a), z) for r, z in prof]
    k = len(prof)
    for i in range(N):
        faces += [(i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j) for j in range(k)]
    half = len(line)
    for i in (0, N):
        faces += [(i * k + j, i * k + j + 1, i * k + k - 2 - j, i * k + k - 1 - j) for j in range(half - 1)]
    shape(name, pts, faces, white_paint)
lathe("Nose cap", (0, 0, 39.36), [(0, 0), (.24, 0), (.27, .06), (.22, .22), (.12, .36), (0, .42)], orange, sides=40)
bandf = [patch("fb", RF, a, a + 89, 33.6, 34.5, orange, n=24) for a in (0.5, 90.5, 180.5, 270.5)]
join("Fairing band", bandf)
seam = [Vector((0, s * (r + .02), z)) for s in (-1,) for r, z in line[1:]]
join("Fairing seam", [pipe("fs", [(0, s * (r + .02), z) for r, z in line[1:]], .045, alu, smooth=False, around=8) for s in (-1, 1)] + [ring("fr", (0, 0, z), r, .035, alu, sides=96, around=8) for z, r in ((31.62, RF), (35.2, RF), (30.6, R3 + .05))])
for i, (a, z) in enumerate(((300, 32.6), (120, 32.6))):
    patch("Fairing hatch %d" % (i + 1), RF, a - 9, a + 9, z - .35, z + .35, alu2, thick=.04, n=6)
join("Payload", [cylinder("pl", (0, 0, 33.0), 1.2, 2.6, blanket, sides=8, bevel=.05), cylinder("pa", (0, 0, 31.2), 1.0, 1.0, alu, top=.8, sides=40), lathe("pd", (0, 0, 34.4), [(0, 0), (.3, .02), (1.0, .45), (1.02, .47), (.98, .47), (.3, .06), (0, .05)], white_paint, sides=48)])

# ---- the launch table
hole = [(2.95 * cos(2 * pi * i / 64), 2.95 * sin(2 * pi * i / 64)) for i in range(64)]
C, S = 5.0, 3.6
octo = [(C, -S), (C, S), (S, C), (-S, C), (-C, S), (-C, -S), (-S, -C), (S, -C)]
slab("Table deck", octo, .22, table_steel, at=(0, 0, 2.99), axis="Z", bevel=.03, holes=[hole])
slab("Table girder", [(x * .985, y * .985) for x, y in octo], .72, table_paint, at=(0, 0, 2.50), axis="Z", bevel=.04, holes=[[(x * 1.10, y * 1.10) for x, y in hole]])
rib = []
for (x0, y0), (x1, y1) in zip(octo, octo[1:] + octo[:1]):
    L = math.dist((x0, y0), (x1, y1))
    m = max(2, round(L / .9))
    for i in range(m):
        t = (i + .5) / m
        o = box("gr", ((x0 + (x1 - x0) * t) * .995, (y0 + (y1 - y0) * t) * .995, 2.50), (.10, .16, .66), table_paint, bevel=.015)
        o.rotation_euler = (0, 0, math.atan2(y1 - y0, x1 - x0))
        rib.append(o)
join("Girder ribs", rib)
lathe("Blast ring", (0, 0, 0), [(2.75, 2.2), (2.95, 2.2), (2.95, 3.12), (3.05, 3.16), (3.05, 3.26), (2.80, 3.26), (2.75, 3.2), (2.75, 2.2)], steel, sides=72)
legs = Bars()
feet = []
for x in (-1, 1):
    for y in (-1, 1):
        c = Vector((x * 4.05, y * 4.05, 0))
        q = [c + Vector((dx * .42, dy * .42, 0)) for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for i in range(4):
            legs.bar(q[i] + Vector((0, 0, .3)), q[i] + Vector((0, 0, 1.25)), .10)
            legs.bar(q[i] + Vector((0, 0, 1.25)), q[i] + Vector((0, 0, 2.2)), .10)
            for z in (.3, 1.25):
                legs.bar(q[i] + Vector((0, 0, z)), q[(i + 1) % 4] + Vector((0, 0, z + .95)), .05)
                legs.bar(q[(i + 1) % 4] + Vector((0, 0, z)), q[i] + Vector((0, 0, z + .95)), .05)
        feet.append(box("ft", c + Vector((0, 0, .17)), (1.35, 1.35, .30), table_steel, bevel=.05))
legs.build("Table legs", table_paint)
join("Table feet", feet)
box("Pad", (0, 0, -.17), (11.2, 11.2, .38), concrete, bevel=.06)
loft("Flame splitter", [[(x, -2.6, z) for x, z in ((-2.7, .03), (2.7, .03), (1.5, .35), (.55, 1.05), (.0, 1.95), (-.55, 1.05), (-1.5, .35))], [(x, 2.6, z) for x, z in ((-2.7, .03), (2.7, .03), (1.5, .35), (.55, 1.05), (.0, 1.95), (-.55, 1.05), (-1.5, .35))]], table_steel)
clamps = []
for i in range(4):
    parts = [slab("cl", [(2.72, 5.32), (2.62, 5.02), (3.0, 4.75), (3.1, 3.1), (4.1, 3.1), (3.95, 3.5), (3.5, 3.9), (3.35, 5.1), (3.05, 5.35)], .42, table_paint, bevel=.04), cylinder("cp", (3.28, 0, 4.55), .13, .60, chrome, axis="Y", sides=24, bevel=.02), cylinder("cj", (3.65, 0, 3.72), .11, .55, steel, axis="Y", sides=20, bevel=.02)]
    o = join("Hold-down arm %d" % (i + 1), parts)
    bpy.context.view_layer.update()
    o.matrix_world = Matrix.Rotation(rad(90 * i), 4, "Z") @ o.matrix_world
rail, k = Bars(), 0
for (x0, y0), (x1, y1) in zip(octo, octo[1:] + octo[:1]):
    m = max(2, round(math.dist((x0, y0), (x1, y1)) / 1.2))
    for i in range(m):
        p, q = [Vector(((x0 + (x1 - x0) * t / m) * .97, (y0 + (y1 - y0) * t / m) * .97, 3.1)) for t in (i, i + 1)]
        for h in (.5, 1.0):
            rail.bar(p + Vector((0, 0, h)), q + Vector((0, 0, h)), .028, 6)
        rail.bar(p, p + Vector((0, 0, .5)), .032, 6)
        rail.bar(p + Vector((0, 0, .5)), p + Vector((0, 0, 1.0)), .032, 6)
rail.build("Table railing", table_paint)
lad = Bars()
for y in (-.28, .28):
    lad.bar((C + .75, y, .05), (C + .04, y, 3.1), .05, 8)
for i in range(9):
    t = (i + .5) / 9
    lad.bar((C + .75 - .71 * t, -.28, .05 + 3.05 * t), (C + .75 - .71 * t, .28, .05 + 3.05 * t), .035, 6)
lad.build("Table ladder", alu)
tower = Bars()                                                 # the service mast behind, with its hoses
tx, ty = 0, 4.35
qs = [(tx - .4, ty - .3), (tx + .4, ty - .3), (tx + .4, ty + .4), (tx - .4, ty + .4)]
for lev in range(9):
    z0, z1 = 3.1 + 1.0 * lev, 4.1 + 1.0 * lev
    for i in range(4):
        p, q = qs[i], qs[(i + 1) % 4]
        tower.bar((*p, z0), (*p, z1), .075)
        tower.bar((*p, z1), (*q, z1), .045, 6)
        tower.bar((*(p if lev % 2 else q), z0), (*(q if lev % 2 else p), z1), .040, 6)
tower.build("Service mast", table_paint)
join("Mast heads", [box("mh", (tx, ty - .1, z), (1.0, .85, .30), table_steel, bevel=.04) for z in (8.6, 12.25)] + [box("ma", (tx, 3.35, z), (.40, 1.2, .24), table_steel, bevel=.04) for z in (8.6, 12.25)] + [cylinder("mc", (tx, 2.72, z), .24, .34, orange, axis="Y", sides=24, bevel=.03) for z in (8.6, 12.25)])
join("Hoses", [pipe("ho", [(x, 3.95, z + .12), (x, 3.5, z - .1), (x, 3.1, z - .75), (x, 2.75, z - .3), (x * .5, 2.62, z - .05)], .065, rubber, around=10) for z in (8.6, 12.25) for x in (-.32, .32)] + [pipe("hd", [(x, ty + .05, 3.1), (x, ty + .05, 7.0), (x, ty + .05, 12.1)], .07, rubber, around=10) for x in (-.18, .02, .2)])
finish("rocket")
