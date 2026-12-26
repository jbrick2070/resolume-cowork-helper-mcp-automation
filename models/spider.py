"""A garden orb-weaver, a full-grown female: body 17 mm, abdomen 11 x 9.5 mm, front legs about 24 mm, legs in the order
of length 1-2-4-3. Units are millimetres. Each leg: coxa, trochanter, femur, patella, tibia, metatarsus, tarsus."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise
import random
random.seed(8)


def painted(name, rough):
    """A material that takes its colour from the corners of the mesh."""
    m = material(name, (1, 1, 1), 0, rough)
    n = m.node_tree.nodes.new("ShaderNodeVertexColor")
    n.layer_name = "Col"
    m.node_tree.links.new(n.outputs["Color"], next(b for b in m.node_tree.nodes if b.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


hide, shell = painted("hide", .60), painted("abdomen skin", .50)
hair, spine = material("pale hair", (.42, .29, .15), 0, .6), material("spines", (.05, .02, .01), 0, .4)
eye = material("eyes", (.006, .005, .006), 0, .06)
fang = material("fangs", (.035, .006, .003), 0, .15)
PALE, DARK, RUST, CREAM, WHITE = Vector((.29, .150, .048)), Vector((.022, .008, .004)), Vector((.125, .036, .010)), Vector((.36, .200, .070)), Vector((.66, .60, .44))


def step(a, b, x):
    t = min(1, max(0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def grain(p, size, octaves=3):
    return noise.fractal(Vector(p) * size, 1.0, 2.0, octaves)


def skin(name, rows, colours, mat):
    """Closed skin over rows of points; the first and the last row are single points."""
    pts, cols, faces, idx = [], [], [], []
    for r, c in zip(rows, colours):
        idx.append(list(range(len(pts), len(pts) + len(r))))
        pts += r
        cols += c
    n = max(len(r) for r in rows)
    for a, b in zip(idx, idx[1:]):
        for i in range(n):
            f = list(dict.fromkeys((a[i % len(a)], a[(i + 1) % len(a)], b[(i + 1) % len(b)], b[i % len(b)])))
            if len(f) > 2:
                faces.append(f)
    o = shape(name, pts, faces, mat)
    layer = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for d, c in zip(layer.data, cols):
        d.color = (max(0, c[0]), max(0, c[1]), max(0, c[2]), 1)
    return o


def hairs(name, roots, mat):
    """roots = (point on the skin, direction, length, thickness). The root is a corner of the skin, so hair and skin stay one piece."""
    pts, faces = [], []
    for p, d, length, thick in roots:
        d = d.normalized()
        a = d.orthogonal().normalized()
        b = d.cross(a)
        k = len(pts)
        droop = Vector((0, 0, -.12 * length))
        pts += [p, p + a * thick, p + (a * .5 + b * .87) * thick, p + d * length + droop]
        faces += [(k, k + 2, k + 1), (k, k + 1, k + 3), (k + 1, k + 2, k + 3), (k + 2, k, k + 3)]
    m = bpy.data.meshes.new(name)
    m.from_pydata([tuple(p) for p in pts], [], faces)
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(mat)
    return o


def segment(name, a, b, radii, tone, bow=0.0, sides=18, rings=22, fuzz=30, spines=0):
    """One joint of a leg from a to b. radii = near end, middle, far end; tone(t) = colour along it."""
    a, b = Vector(a), Vector(b)
    d = b - a
    length, d = d.length, d.normalized()
    side = d.cross(Vector((0, 0, 1))).normalized()
    up = side.cross(d).normalized()
    rows, cols, skinpoints = [], [], []
    seed = random.random() * 50
    for i in range(rings + 1):
        t = i / rings
        s = .5 - .5 * math.cos(math.pi * t)      # closer together at the ends
        near, mid, far = radii
        r = (near * (1 - s) ** 2 + 2 * (2 * mid - (near + far) / 2) * s * (1 - s) + far * s * s)
        cap = min(1, math.sqrt(max(0, 1 - (1 - min(1, s * length / (near * .8))) ** 2))) * min(1, math.sqrt(max(0, 1 - (1 - min(1, (1 - s) * length / (far * .8))) ** 2)))
        r *= cap
        c = a + d * length * s + up * bow * 4 * s * (1 - s)
        if i in (0, rings):
            rows.append([c])
            cols.append([tone(s, 0)])
            continue
        row, col = [], []
        for k in range(sides):
            w = 2 * math.pi * k / sides
            n = side * math.cos(w) + up * math.sin(w)
            p = c + n * r
            row.append(p)
            col.append(tone(s, .13 * grain(p + Vector((seed, 0, 0)), 1.6)) * (1 + .35 * grain(p, 3.1)))
            skinpoints.append((p, n, s))
        rows.append(row)
        cols.append(col)
    parts = [skin(name, rows, cols, hide)]
    size = radii[1]
    if fuzz:
        parts.append(hairs(name + " hair", [(p, n * .75 + d * random.uniform(.5, 1.1) + side * random.uniform(-.3, .3), random.uniform(.45, .95), .030) for p, n, s in random.sample(skinpoints, fuzz)], hair))
    if spines:
        good = [q for q in skinpoints if q[1].z > -.5 and .12 < q[2] < .92]
        parts.append(hairs(name + " spines", [(p, n + d * .75, random.uniform(1.0, 1.7), .055) for p, n, s in random.sample(good, spines)], spine))
    return parts


def bands(*dark):
    """Pale with dark rings: (middle, half width) along the segment."""
    def tone(t, wobble):
        k = max([1 - step(w * .7, w * 1.25, abs(t + wobble * .5 - m)) for m, w in dark] or [0])
        edge = max([1 - step(w * 1.1, w * 2.0, abs(t + wobble - m)) for m, w in dark] or [0])
        return PALE.lerp(RUST, .75 * edge).lerp(DARK, k)
    return tone


# (azimuth from the front, scale of length, where the hip sits, how the azimuth drifts outwards)
LEGS = [(30, 1.00, (1.50, -5.05), (0, 0, 6, 8, 3, -3, -8)), (62, .93, (2.10, -4.0), (0, 0, 2, 2, -3, -6, -8)),
        (104, .66, (2.15, -2.85), (0, 0, -4, -4, 2, 6, 8)), (143, .90, (1.55, -1.85), (0, 0, -8, -8, -2, 4, 8))]
LENGTH = (1.7, .8, 6.6, 2.9, 5.4, 5.6, 2.5)
LIFT = [(4, 18, 47, 14, -30, -55, -42), (4, 18, 49, 12, -34, -58, -44), (4, 20, 46, 6, -40, -62, -48), (4, 20, 50, 14, -30, -57, -40)]
THICK = [(.62, .80, .66), (.60, .66, .56), (.60, .92, .56), (.56, .70, .54), (.52, .62, .44), (.40, .38, .30), (.29, .26, .12)]
TONES = [bands((.95, .2)), bands((.2, .3)), bands((.42, .10), (.92, .13)), bands((.9, .25)), bands((.36, .10), (.92, .13)), bands((.40, .09), (.93, .13)), bands((.85, .28))]
for number, (azimuth, scale, hip, drift) in enumerate(LEGS):
    for hand, which in ((1, "left"), (-1, "right")):
        p = Vector((hand * hip[0], hip[1], -.55))
        parts = []
        wild = random.uniform(-4, 4)
        for i in range(7):
            az, el = math.radians(azimuth + drift[i] + wild), math.radians(LIFT[number][i] + (wild * .8 if i == 2 else 0))
            if number in (0, 1):
                pass
            d = Vector((hand * math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
            length = LENGTH[i] * (scale if i > 1 else 1)
            q = p + d * length
            fat = .80 + .2 * scale
            parts += segment("s%d" % i, p - d * .16, q + d * .16, [r * fat for r in THICK[i]], TONES[i], bow=(0, 0, .38, .10, .18, .16, .10)[i] * scale,
                             fuzz=(12, 8, 84, 40, 74, 64, 34)[i], spines=(0, 0, 4, 2, 7, 6, 2)[i], rings=(10, 8, 26, 16, 26, 26, 16)[i], sides=16)
            p = q
        # two combed claws at the tip
        for s in (-1, 1):
            side = d.cross(Vector((0, 0, 1))).normalized()
            parts.append(pipe("claw", [p, p + d * .35 + side * s * .10, p + d * .55 + side * s * .13 + Vector((0, 0, -.22))], .045, fang, around=6))
        join("Leg %d %s" % (number + 1, which), parts)


# --- the front body part -----------------------------------------------------------------------------------------
def front(v):
    """half width, height above, depth below, at v = -1 (face) .. 1 (waist)"""
    e = max(0, 1 - abs(v) ** 2.6) ** .5
    head = step(-.05, -.5, v)
    return (2.55 - .85 * head) * e, (1.75 + .15 * head - .35 * step(.2, 1, v)) * e, 1.15 * e


rows, cols, roots = [], [], []
N, M = 46, 56
for i in range(N + 1):
    v = -math.cos(math.pi * i / N)
    y = -3.45 + 3.05 * v
    w, h, low = front(v)
    if i in (0, N):
        rows.append([Vector((0, y, .1))])
        cols.append([RUST])
        continue
    row, col = [], []
    for k in range(M):
        a = 2 * math.pi * k / M
        x, z = w * math.cos(a), (h if math.sin(a) > 0 else low) * math.sin(a)
        # the groove between head and chest, and the dimple in the middle of the back
        groove = math.exp(-((v + .12 + .55 * abs(x) / 2.5) / .10) ** 2) * (math.sin(a) > 0) * .16
        dimple = math.exp(-(x / .22) ** 2 - ((v - .30) / .16) ** 2) * .30 * (math.sin(a) > 0)
        p = Vector((x, y, z + .10 - groove * math.sin(a) - dimple))
        g = grain(p, 1.1)
        stripe = max(1 - step(.12, .55, abs(x) + .3 * g + .25 * v), 1 - step(.0, .35, abs(abs(x) - w * .80) + .25 * g) if math.sin(a) > 0 else 0)
        c = PALE.lerp(RUST, .35 + .5 * g).lerp(DARK, .78 * stripe) if math.sin(a) > -.1 else DARK.lerp(RUST, .5)
        row.append(p)
        col.append(c * (1 + .4 * grain(p, 3)))
        if math.sin(a) > -.2:
            roots.append((p, Vector((x / w, 0, math.sin(a))) + Vector((0, -.9, 0))))
    rows.append(row)
    cols.append(col)
join("Front body", [skin("carapace", rows, cols, hide), hairs("carapace hair", [(p, d, random.uniform(.4, .8), .030) for p, d in random.sample(roots, 620)], hair)])

# the plate between the legs, below
o = ball("Breast plate", (0, -3.35, -.98), 1.0, spine, (1.35, 1.9, .35), sides=32)

EYES = [(.30, -6.15, 1.10, .20), (.36, -5.88, 1.42, .22), (1.02, -5.80, .98, .17), (1.10, -5.52, 1.12, .17)]
for i, (x, y, z, r) in enumerate(EYES):
    for s in (1, -1):
        ball("Eye %d %s" % (i + 1, "left" if s > 0 else "right"), (s * x, y, z), r, eye, sides=24)
join("Eye mound", [ball("mound", (0, -5.75, 1.0), .62, spine, (1.0, .72, .85), sides=28)] + [ball("m%d" % s, (s * 1.03, -5.52, .93), .34, spine, (1, 1, .9), sides=20) for s in (-1, 1)])

for s, which in ((1, "left"), (-1, "right")):
    jaw = segment("jaw", (s * .50, -5.95, .55), (s * .56, -6.75, -1.75), (.52, .80, .42), lambda t, w: RUST.lerp(DARK, .25 + .7 * t + w), bow=.22, sides=22, rings=22, fuzz=26)
    join("Jaw " + which, jaw)
    pipe("Fang " + which, [(s * .60, -6.78, -1.60), (s * .56, -6.95, -2.05), (s * .36, -6.75, -2.42), (s * .14, -6.45, -2.50)], .13, fang, around=10)
    p, parts = Vector((s * 1.05, -5.65, -.55)), []
    for i, (az, el, length, r) in enumerate([(18, 5, .8, .36), (14, 34, 1.9, .40), (6, 5, 1.0, .36), (-8, -48, 1.5, .37), (-14, -66, 1.9, .34)]):
        a, e = math.radians(az), math.radians(el)
        d = Vector((s * math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
        q = p + d * length
        parts += segment("p%d" % i, p - d * .1, q + d * .1, (r * .85, r * 1.08, r * (.8 if i < 4 else .45)), bands((.85, .22)), bow=.06, sides=14, rings=16, fuzz=22, spines=2 if i > 1 else 0)
        p = q
    join("Palp " + which, parts)

cylinder("Waist", (0, -.45, .15), .42, 1.6, spine, axis="Y", sides=20, bevel=.1)

# --- the abdomen with the cross ------------------------------------------------------------------------------------
SPOTS = [(0, -.80, .050, .085), (0, -.62, .075, .095), (0, -.45, .062, .075), (0, -.29, .080, .080), (.0, -.12, .070, .075), (0, .05, .062, .080), (0, .22, .050, .065), (0, .37, .040, .050), (0, .50, .032, .042), (0, .61, .026, .034),
         (.17, -.33, .058, .050), (.31, -.37, .066, .055), (.44, -.41, .045, .042), (-.17, -.33, .058, .050), (-.31, -.37, .066, .055), (-.44, -.41, .045, .042),
         (.14, .02, .030, .032), (-.14, .02, .030, .032), (.13, .20, .026, .026), (-.13, .20, .026, .026), (.11, .37, .022, .022), (-.11, .37, .022, .022),
         (.30, -.10, .030, .026), (-.30, -.10, .030, .026), (.24, -.58, .03, .03), (-.24, -.58, .03, .03)]
back = Matrix.Translation((0, 5.0, 1.95)) @ Matrix.Rotation(math.radians(5), 4, "X")
rows, cols, roots = [], [], []
N, M = 138, 156
for i in range(N + 1):
    v = -math.cos(math.pi * i / N)
    y = 5.7 * v
    e = math.sqrt(max(0, 1 - v * v))
    if i in (0, N):
        rows.append([back @ Vector((0, y, 0))])
        cols.append([DARK])
        continue
    row, col = [], []
    w = 4.95 * e * (1 - .20 * v - .10 * v * v)
    for k in range(M):
        a = math.pi * k / 108 if k < 108 else math.pi * (1 + (k - 108) / 48)     # finer on the back, where the cross is
        ca, sa = math.cos(a), math.sin(a)
        hump = .38 * math.exp(-((v + .38) / .22) ** 2) * math.exp(-((abs(ca) - .72) / .20) ** 2) * (sa > 0)
        x, z = w * ca, w * sa * (.95 if sa > 0 else .84)
        q = Vector((x, y, z))
        n = Vector((ca, v * .8, sa)).normalized()
        g, fine = grain(q + Vector((3, 0, 9)), .55, 4), grain(q, 2.6, 3)
        crease = -.05 * abs(math.sin(9 * math.pi * v)) ** 8 * (sa < .55) * e
        u = x / 4.95
        X, V = u, v + .02 * fine
        # the leaf on the back: a wavy outline that narrows towards the tail
        leaf = (.60 - .33 * step(-.45, .95, v)) * (1 + .20 * math.cos(v * 17)) * (1 if v > -.55 else max(.05, 1 - (-.55 - v) * 2.0))
        inside = step(.02, -.02, abs(u) - leaf + .12 * g) if sa > 0 else 0
        rim = math.exp(-((abs(u) - leaf + .12 * g) / .060) ** 4) if sa > 0 else 0
        c = RUST.lerp(CREAM, .75 * step(.0, .22, g + .15 * fine)).lerp(DARK, .7 * step(-.10, -.26, g + .15 * fine))                            # flanks
        c = c.lerp(RUST * .85 + DARK * .15, inside * (.80 + .3 * fine)).lerp(DARK, inside * step(-.02, .16, g + .10 * fine) * .85)
        c = c.lerp(DARK, .92 * rim)
        outer = math.exp(-((abs(u) - leaf - .105 + .12 * g) / .038) ** 4) if sa > 0 else 0
        c = c.lerp(CREAM, .9 * outer * step(-.25, .0, fine + .05))
        if sa < -.15:                                                                     # belly: dark with two pale brackets
            c = c.lerp(DARK * 1.4, step(-.15, -.5, sa)).lerp(CREAM, .8 * math.exp(-((abs(x) - 1.5) / .35) ** 2) * step(-.35, -.2, v) * step(.45, .3, v) * step(-.5, -.7, sa))
        spot = 0
        if sa > 0:
            for sx, sy, rx, ry in SPOTS:
                dist = math.hypot((X - sx) / rx, (V - sy) / ry)
                spot = max(spot, step(1.28, .78, dist + .30 * fine))
        c = (c * (1 + .45 * fine)).lerp(WHITE, spot)
        q += n * (hump + crease + .055 * spot + .035 * fine)
        row.append(back @ q)
        col.append(c)
        roots.append((back @ q, back.to_3x3() @ (n * .8 + Vector((0, .9, 0)))))
    rows.append(row)
    cols.append(col)
join("Abdomen", [skin("abdomen", rows, cols, shell), hairs("abdomen hair", [(p, d, random.uniform(.35, .75), .026) for p, d in random.sample(roots, 1900)], hair)])
join("Spinnerets", [segment("sp%d" % i, back @ Vector((x * .8, 4.1, -1.35)), back @ Vector((x * 1.1, 5.15 + dy * .7, -2.15)), (.36, .36, .13), lambda t, w: RUST.lerp(DARK, .3 + .6 * t), sides=14, rings=12, fuzz=0)[0] for i, (x, dy) in enumerate([(-.42, 0), (.42, 0), (-.25, .45), (.25, .45)])])
finish("spider", sharp=60)
