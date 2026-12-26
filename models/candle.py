"""A lit candle in a brass chamberstick: pan 15 cm across, candle 23 mm thick, flame about 4 cm high. Finger ring with a
thumb rest, a snuffer on its peg, two matches. Units are centimetres."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise
import random
random.seed(5)

old_brass = material("old brass", (.62, .37, .11), 1, .24)
dull = material("dull brass", (.36, .215, .075), 1, .42)
wax = [material("wax %d" % i, (.34, .27, .155), 0, .36) for i in range(10)]
for i, m in enumerate(wax):                                       # the light of the flame shines through the top of the wax
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = (1.0, .42, .10, 1), .34 * (1 - i / 9) ** 1.8
melted = material("melted wax", (.80, .52, .22), 0, .08, glow=.30)
soot = material("wick", (.012, .010, .009), 0, .9)
ember = material("ember", (1.0, .16, .02), 0, .5, glow=2.6)
FIRE = [(0, (.04, .12, .9), .13), (.07, (.10, .13, .55), .13), (.17, (.62, .26, .09), .22), (.34, (1.0, .52, .14), .85), (.52, (1.0, .66, .26), 1.45), (.72, (1.0, .58, .17), 1.15), (.88, (1.0, .42, .07), .75), (1, (1.0, .26, .03), .5)]
fire = []
for i in range(32):                                              # blue foot, bright middle, orange tip
    t = (i + .5) / 32
    (a, ca, ga), (b, cb, gb) = next((p, q) for p, q in zip(FIRE, FIRE[1:]) if p[0] <= t <= q[0])
    k = (t - a) / (b - a)
    m = material("flame %d" % i, tuple(x + (y - x) * k for x, y in zip(ca, cb)), 0, 1.0, glow=ga + (gb - ga) * k)
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (.02, .012, .006, 1)
    fire.append(m)
heart = material("flame heart", (1.0, .74, .30), 0, .9, glow=1.5)
stick, tip = material("match wood", (.36, .235, .11), 0, .7), material("match head", (.34, .02, .012), 0, .6)


def whole(o):
    """Binds the loose pieces of a part with triangles of no area, so that the plugin moves the part as one."""
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    for m in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    o.select_set(False)
    b = bmesh.new()
    b.from_mesh(o.data)
    b.verts.ensure_lookup_table()
    seen, firsts = set(), []
    for v in b.verts:
        if v.index in seen:
            continue
        firsts.append(v)
        todo = [v]
        seen.add(v.index)
        while todo:
            for e in todo.pop().link_edges:
                for w in e.verts:
                    if w.index not in seen:
                        seen.add(w.index)
                        todo.append(w)
    spots = [v.co.copy() for v in firsts]
    for p in spots[1:]:
        b.faces.new([b.verts.new(q) for q in (spots[0], p, spots[0])])
    b.to_mesh(o.data)
    b.free()
    return o


# --- the stick ------------------------------------------------------------------------------------------------------
lathe("Pan", (0, 0, 0), [(0, .10), (2.2, .10), (2.35, 0), (5.0, 0), (5.25, .06), (5.35, .30), (6.0, .42), (6.75, .85), (7.15, 1.45), (7.35, 1.62), (7.55, 1.60), (7.60, 1.74), (7.42, 1.86), (7.12, 1.80),
                         (6.92, 1.52), (6.52, 1.05), (5.9, .72), (5.1, .60), (4.95, .66), (4.75, .66), (4.60, .58), (3.4, .56), (3.28, .64), (3.05, .64), (2.95, .56), (0, .56)], old_brass, sides=140)
join("Beaded rim", [ball("bead", (7.50 * math.cos(a), 7.50 * math.sin(a), 1.80), .165, old_brass, sides=12) for a in [2 * math.pi * k / 96 for k in range(96)]])
whole(bpy.data.objects["Beaded rim"])
lathe("Stem", (0, 0, 0), [(0, .50), (1.95, .50), (2.0, .62), (1.9, .74), (1.5, .84), (1.05, 1.05), (.80, 1.35), (.74, 1.62), (.86, 1.80), (1.18, 1.92), (1.24, 2.05), (1.18, 2.18), (.86, 2.28), (.80, 2.42), (1.0, 2.60),
                          (1.36, 2.80), (1.50, 3.05), (1.52, 3.4), (0, 3.4)], old_brass, sides=96)
lathe("Socket", (0, 0, 0), [(0, 3.2), (1.44, 3.2), (1.50, 3.4), (1.50, 4.5), (1.58, 4.62), (2.25, 4.74), (2.62, 4.95), (2.72, 5.02), (2.70, 5.12), (2.56, 5.12), (2.2, 4.95), (1.62, 4.84), (1.40, 4.80), (1.28, 4.6), (1.28, 3.5), (0, 3.5)], old_brass, sides=96)
join("Socket rings", [ring("r%d" % i, (0, 0, z), 1.50, .055, old_brass, sides=72, around=8) for i, z in enumerate((3.55, 3.72, 4.28, 4.42))])

turn_to = Matrix.Rotation(math.radians(-22), 4, "Z")
R_, X_, Z_ = 1.62, 9.0, 1.62
loop = [(X_ + R_ * math.cos(a), 0, Z_ + R_ * 1.02 * math.sin(a)) for a in [2 * math.pi * k / 40 for k in range(40)]]
handle = pipe("Finger ring", loop, .27, old_brass, smooth=False, around=14, closed=True)
root = [ball("collar", (7.42, 0, 1.62), .40, old_brass, (.75, 1.25, 1.05), sides=24), ball("curl", (10.62, 0, 1.6), .33, old_brass, (.9, 1.15, 1), sides=20)]
# the thumb rest: a leaf with a raised vein
pts, faces = [], []
n, m = 22, 10
for side in (1, 0):
    for i in range(n + 1):
        t = i / n
        w = .92 * math.sin(math.pi * min(1, t * .94 + .06)) ** .7 * (1 - .25 * t)
        for k in range(m + 1):
            u = k / m * 2 - 1
            x = 7.7 + 3.0 * t
            z = 3.38 + .42 * math.sin(t * 2.6) + .16 * u * u + (.07 * math.exp(-(u / .16) ** 2) + .035 * math.cos((t * 9 + abs(u) * 1.6) * math.pi) * (abs(u) < .85)) * side - (0 if side else .15)
            pts.append((x, u * w, z))
q = m + 1
for i in range(n):
    for k in range(m):
        a = i * q + k
        b = a + (n + 1) * q
        faces += [(a, a + 1, a + q + 1, a + q), (b, b + q, b + q + 1, b + 1)]
border = [k for k in range(m + 1)] + [i * q + m for i in range(1, n + 1)] + [n * q + k for k in range(m - 1, -1, -1)] + [i * q for i in range(n - 1, 0, -1)]
half = (n + 1) * q
faces += [(a, b, half + b, half + a) for a, b in zip(border, border[1:] + border[:1])]
leaf = shape("Thumb rest", pts, faces, old_brass)
handle = whole(join("Finger ring", [handle] + root))
for o in (handle, leaf):
    o.matrix_world = turn_to @ o.matrix_world

peg = join("Snuffer peg", [cylinder("peg", (0, 0, 1.3), .20, 1.6, dull, sides=20, top=.13), ring("foot", (0, 0, .62), .30, .10, dull, sides=24, around=8)])
cone = lathe("cone", (0, 0, 1.25), [(1.12, 0), (1.26, .02), (1.28, .14), (1.17, .20), (.92, 1.05), (.62, 2.0), (.40, 2.62), (.44, 2.70), (.40, 2.80), (.20, 2.86), (0, 2.86), (0, 2.5), (.30, 2.45), (.55, 1.95), (.85, 1.0), (1.09, .2), (1.12, 0)], old_brass, sides=64)
knob = [ball("knob", (0, 0, 4.30), .25, old_brass, sides=24), cylinder("neck", (0, 0, 4.06), .12, .2, old_brass, sides=16)]
snuffer = whole(join("Snuffer", [cone] + knob + [ring("band", (0, 0, 2.0), 1.03, .05, old_brass, sides=56, around=8)]))
for o in (peg, snuffer):
    o.location = o.location + Vector((-4.35, -2.55, 0))

def match(name, a, b, head):
    a, b = Vector(a), Vector(b)
    d = b - a
    o = [box("s", (0, 0, 0), (.21, .21, d.length), stick, bevel=.02), ball("h", (0, 0, d.length / 2 + .05), .19, head, (1, 1, 1.7), sides=18)]
    if head is soot:
        o.append(box("burnt", (.02, 0, d.length / 2 - .42), (.235, .235, .8), soot, bevel=.03))
    o = whole(join(name, o))
    o.matrix_world = Matrix.Translation((a + b) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
match("Match", (1.6, -4.9, .72), (5.3, -2.7, .80), tip)
match("Burnt match", (2.2, -3.1, .72), (5.0, -5.0, 1.02), soot)

# --- the candle: runs of wax are part of its skin -------------------------------------------------------------------
RAD, LOW, TOP = 1.15, 3.55, 14.2
DRIPS = [(-1.75, 9.1, .20, .17), (-1.30, 12.0, .15, .12), (-.70, 6.0, .24, .20), (.15, 10.6, .17, .14), (1.0, 7.6, .20, .16), (1.75, 11.2, .16, .12), (2.35, 8.4, .22, .17), (3.05, 6.9, .18, .16), (-2.45, 5.6, .23, .19), (-2.85, 11.6, .14, .11), (-1.02, 9.9, .13, .10)]


def wrap(a):
    return (a + math.pi) % (2 * math.pi) - math.pi


def rim(a):                                                                     # the edge is lower where the wax ran over
    return TOP + .16 * math.sin(a * 2 + 1) + .09 * math.sin(a * 5) - .42 * math.exp(-(wrap(a + .75) / .55) ** 2) - .22 * math.exp(-(wrap(a - 2.4) / .4) ** 2)


def radius(a, z):
    r = RAD * (1 + .012 * noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, z * .5)))) + .02 * noise.noise(Vector((math.cos(a) * 4, math.sin(a) * 4, z * 1.4)))
    more = 0
    for at, end, wide, high in DRIPS:
        way = wrap(a - at - .06 * math.sin(z * 1.3 + at * 7))
        body = 1 / (1 + math.exp(-(z - end) / .07))
        w = wide * (.62 + .38 * math.exp(-((z - end - .35) / .5) ** 2) + .25 * max(0, (z - 13.2)))
        bulb = 1 + .9 * math.exp(-((z - end - .30) / .34) ** 2)
        more = max(more, high * body * bulb * math.exp(-(way / w) ** 2))
    return r + more + .13 * math.exp(-((z - rim(a)) / .22) ** 2)


N, M = 170, 132
pts, faces, mats = [(0, 0, LOW)], [], []
def row(f):
    pts.extend(f(2 * math.pi * k / M) for k in range(M))
for i in range(N + 1):
    t = i / N
    row(lambda a: (lambda z, r: (r * math.cos(a), r * math.sin(a), z))(LOW + (rim(a) - LOW) * t, radius(a, LOW + (rim(a) - LOW) * t)))
for r, dz in ((1.17, .07), (1.06, .05), (.96, -.08), (.88, -.22), (.70, -.30), (.35, -.33)):    # over the edge and down into the pool
    row(lambda a: (r * math.cos(a), r * math.sin(a), (rim(a) if r > .9 else TOP - .15) + dz))
pts.append((0, 0, TOP - .50))
rows_ = N + 7
for k in range(M):
    j = (k + 1) % M
    faces.append((0, 1 + j, 1 + k))
    mats.append(9)
    for i in range(rows_ - 1):
        a, b = 1 + i * M, 1 + (i + 1) * M
        faces.append((a + k, a + j, b + j, b + k))
        z = pts[a + k][2]
        mats.append(max(0, min(9, int((TOP - z) / .52))))
    a = 1 + (rows_ - 1) * M
    faces.append((a + k, a + j, len(pts) - 1))
    mats.append(0)
candle = shape("Candle", pts, faces, wax[9])
candle.data.materials.clear()
for w in wax:
    candle.data.materials.append(w)
middle = {}
for p in candle.data.polygons:
    z = p.center.z
    p.material_index = max(0, min(9, int((TOP - z) / .52)))
lathe("Pool of wax", (0, 0, 0), [(0, TOP - .62), (.80, TOP - .62), (.90, TOP - .40), (.84, TOP - .335), (.60, TOP - .36), (.20, TOP - .35), (.12, TOP - .28), (0, TOP - .28)], melted, sides=64)

# wax that ran into the socket and onto the pan
def puddle(name, at, size, high, seed):
    rows, sides = 14, 72
    p, f = [(0, 0, high)], []
    for i in range(1, rows + 1):
        t = i / rows
        for k in range(sides):
            a = 2 * math.pi * k / sides
            e = size * (1 + .30 * noise.noise(Vector((math.cos(a) * 1.3 + seed, math.sin(a) * 1.3, 0))) + .12 * noise.noise(Vector((math.cos(a) * 3.5, math.sin(a) * 3.5, seed))))
            p.append((e * t * math.cos(a), e * t * math.sin(a), high * (1 - t ** 3.2) ** .6))
    f += [(0, 1 + k, 1 + (k + 1) % sides) for k in range(sides)]
    f += [(1 + i * sides + k, 1 + (i + 1) * sides + k, 1 + (i + 1) * sides + (k + 1) % sides, 1 + i * sides + (k + 1) % sides) for i in range(rows - 1) for k in range(sides)]
    last = 1 + (rows - 1) * sides
    f.append([last + k for k in range(sides)][::-1])
    return shape(name, p, f, wax[9], at)
puddle("Wax in the socket", (0, 0, 4.90), 1.95, .30, 1)
join("Spilt wax", [puddle("w1", (-1.1, -3.9, .57), .62, .17, 4), puddle("w2", (-.25, -4.35, .57), .30, .11, 8), puddle("w3", (2.9, 2.7, .57), .55, .15, 6)])

# --- wick and flame ---------------------------------------------------------------------------------------------------
BASE = TOP - .5
pipe("Wick", [(0, 0, BASE - .2), (.01, 0, BASE + .35), (.02, 0, BASE + .75), (.10, 0, BASE + 1.05), (.23, 0, BASE + 1.24)], .085, soot, around=10)
ball("Ember", (.25, 0, BASE + 1.27), .10, ember, (1.2, 1, .8), sides=16)


def tongue(name, z0, tall, wide, mat, sway, sides=48, rows=44, sharp=1.0):
    """A flame: round below, drawn out to a point above, leaning a little."""
    p, f = [(0, 0, z0)], []
    for i in range(1, rows):
        t = i / rows
        r = wide * (math.sin(math.pi * t ** .62) ** .85) * (1 - .30 * t ** 2 * sharp)
        for k in range(sides):
            a = 2 * math.pi * k / sides
            p.append((r * math.cos(a) + sway * t ** 2.2, r * math.sin(a) * .94, z0 + tall * t))
    p.append((sway, 0, z0 + tall))
    f += [(0, 1 + (k + 1) % sides, 1 + k) for k in range(sides)]
    f += [(1 + i * sides + k, 1 + i * sides + (k + 1) % sides, 1 + (i + 1) * sides + (k + 1) % sides, 1 + (i + 1) * sides + k) for i in range(rows - 2) for k in range(sides)]
    f += [(1 + (rows - 2) * sides + k, 1 + (rows - 2) * sides + (k + 1) % sides, len(p) - 1) for k in range(sides)]
    return shape(name, p, f, mat)
flame = tongue("Flame", BASE + .50, 4.7, .76, fire[0], .22, rows=54)
flame.data.materials.clear()
for m in fire:
    flame.data.materials.append(m)
for p in flame.data.polygons:
    p.material_index = max(0, min(31, int(32 * (p.center.z - BASE - .50) / 4.7)))
tongue("Flame heart", BASE + 1.4, 2.6, .40, heart, .14)
finish("candle", sharp=50)
