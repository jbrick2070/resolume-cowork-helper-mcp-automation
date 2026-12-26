"""A table radio of about 1935, "cathedral" shape: 34 cm wide, 43 cm high, 24 cm deep; 1 unit = 10 cm.
Superhet, medium wave 540 to 1600 kHz, five valves on a steel chassis, 15 cm speaker behind the grille."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise

dial_paper = material("lit dial", (.62, .37, .15), 0, .9, glow=.26)
ink = material("ink", (.004, .003, .003), 0, .95)
gilt = material("gilt", (.86, .62, .26), 1, .30)
pointer = material("pointer red", (.30, .004, .002), 0, .8)
hot = material("heater", (1.0, .35, .08), 0, .4, glow=2.5)


# ---- helpers of this script
def painted(name, metal, rough):
    """A material that takes its colour from the corners of the mesh."""
    m = material(name, (1, 1, 1), metal, rough)
    n = m.node_tree.nodes.new("ShaderNodeVertexColor")
    n.layer_name = "Col"
    m.node_tree.links.new(n.outputs["Color"], next(b for b in m.node_tree.nodes if b.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


walnut = painted("walnut", 0, .34)


def solid_now(o):
    bpy.context.view_layer.update()
    m = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    o.modifiers.clear()
    o.data = m
    return o


def grain(o, light=(.185, .060, .018), dark=(.060, .017, .006), across=0, along=2, fine=.03, coarse=.3, figure=1.0):
    """Cuts the part into strips and paints wood into them."""
    solid_now(o)
    b = bmesh.new()
    b.from_mesh(o.data)
    b.transform(o.matrix_world)
    o.matrix_world = Matrix()
    for axis, step in ((across, fine), (along, coarse)):
        if step:
            v = [p.co[axis] for p in b.verts]
            lo, hi = min(v), max(v)
            no = [0, 0, 0]
            no[axis] = 1
            for i in range(1, int((hi - lo) / step) + 1):
                if lo + i * step < hi - 1e-3:
                    bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=[lo + i * step if k == axis else 0 for k in range(3)], plane_no=no, dist=1e-5)
    bmesh.ops.triangulate(b, faces=[f for f in b.faces if len(f.verts) > 4])
    b.to_mesh(o.data)
    b.free()
    return stain(o, light, dark, across, along, figure)


def stain(o, light, dark, across=0, along=2, figure=1.0, at=None):
    c = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    seed = sum(map(ord, o.name)) % 37
    for v in o.data.vertices:
        p = at(v) if at else (v.co[across], v.co[along])
        a = p[0] + .22 * figure * noise.noise((p[0] * .9, p[1] * .55, seed))
        t = .50 + .34 * math.sin(26 * a + 3 * noise.noise((a * 3, p[1] * .4, seed + 5))) + .40 * noise.noise((a * 19, p[1] * .7, seed + 9))
        t = min(1, max(0, t))
        c.data[v.index].color = (*[d + (l - d) * t for l, d in zip(light, dark)], 1)
    o.data.materials.clear()
    o.data.materials.append(walnut)
    return o


def loft(name, rows, mat):
    """Closed rings of points, one above the other, both ends closed."""
    n, pts, faces = len(rows[0]), [p for r in rows for p in r], []
    for a in range(len(rows) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append((a * n + i, a * n + j, a * n + n + j, a * n + n + i))
    faces += [tuple(range(n)), tuple(range(len(pts) - n, len(pts)))]
    return shape(name, pts, faces, mat)


def bold(name, text, at, size, mat):
    """Like words(), but heavier."""
    c = bpy.data.curves.new(name, "FONT")
    c.font = bpy.data.fonts.load("C:/Windows/Fonts/bahnschrift.ttf", check_existing=True)
    c.body, c.size, c.extrude, c.offset, c.align_x, c.align_y, c.resolution_u = text, size, .003, .004, "CENTER", "CENTER", 3
    o = bpy.data.objects.new(name, c)
    bpy.context.collection.objects.link(o)
    flat = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    o = bpy.data.objects.new(name, flat)
    o.location = at
    bpy.context.collection.objects.link(o)
    o.data.materials.clear()
    o.data.materials.append(mat)
    return turn(o, *AXES["-Y"])


def arch(half, spring, low, rise=None, steps=48):
    """From the bottom right over the top to the bottom left."""
    rise = half if rise is None else rise
    side = [(half, low + (spring - low) * i / 6) for i in range(6)]
    top = [(half * math.cos(math.pi * i / steps), spring + rise * math.sin(math.pi * i / steps)) for i in range(steps + 1)]
    return side + top + [(-x, z) for x, z in reversed(side)]


def moulding(name, path, profile, mat):
    """profile = (inwards, y) round the section; swept along the arch."""
    rows = []
    for i, (x, z) in enumerate(path):
        a, b = path[max(0, i - 1)], path[min(len(path) - 1, i + 1)]
        tx, tz = b[0] - a[0], b[1] - a[1]
        l = math.hypot(tx, tz)
        nx, nz = -tz / l, tx / l
        rows.append([(x + nx * d, y, z + nz * d) for d, y in profile])
    return loft(name, rows, mat)


def contour(f, x0, x1, z0, z1, step=.02):
    """The outlines round the places where f < 0."""
    nx, nz = int((x1 - x0) / step) + 1, int((z1 - z0) / step) + 1
    v = [[f(x0 + i * step, z0 + j * step) for j in range(nz + 1)] for i in range(nx + 1)]
    link = {}
    P = lambda i, j: (x0 + i * step, z0 + j * step)
    def cross(a, b):
        va, vb = v[a[0]][a[1]], v[b[0]][b[1]]
        t = va / (va - vb)
        p, q = P(*a), P(*b)
        return (round(p[0] + (q[0] - p[0]) * t, 6), round(p[1] + (q[1] - p[1]) * t, 6))
    for i in range(nx):
        for j in range(nz):
            c = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            ins = [v[a][b] < 0 for a, b in c]
            if all(ins) or not any(ins):
                continue
            enter = [frozenset((c[k], c[(k + 1) % 4])) for k in range(4) if not ins[k] and ins[(k + 1) % 4]]
            leave = [frozenset((c[k], c[(k + 1) % 4])) for k in range(4) if ins[k] and not ins[(k + 1) % 4]]
            for a, b in zip(leave, enter):
                link[a] = b
    loops = []
    while link:
        a, b = link.popitem()
        loop = [a]
        while b != a and b in link:
            loop.append(b)
            b = link.pop(b)
        loop = [cross(*sorted(e)) for e in loop]
        out = [loop[0]]
        for p in loop[1:]:
            if math.dist(p, out[-1]) > .028 and math.dist(p, loop[0]) > .02:
                out.append(p)
        if len(out) > 8:
            loops.append(out)
    return loops


# ---- the case
FRONT, BACK, LOW, SPRING = -1.02, 1.12, .40, 2.72
outer = arch(1.50, SPRING, LOW, 1.56)
path, rows = outer, []
depth = [FRONT + (BACK - FRONT) * i / 64 for i in range(65)]
pts, faces, n = [], [], len(path)
inner = arch(1.38, SPRING, LOW, 1.44)
for y in depth:
    pts += [(x, y, z) for x, z in path]
for k in range(64):
    faces += [(k * n + i, k * n + i + 1, k * n + n + i + 1, k * n + n + i) for i in range(n - 1)]
o0 = len(pts)
pts += [(x, y, z) for y in (FRONT, BACK) for x, z in inner]
for i in range(n - 1):
    faces += [(o0 + i, o0 + i + 1, o0 + n + i + 1, o0 + n + i), (i, i + 1, o0 + i + 1, o0 + i), (64 * n + i, 64 * n + i + 1, o0 + n + i + 1, o0 + n + i)]
for i in (0, n - 1):
    faces.append([k * n + i for k in range(65)] + [o0 + n + i, o0 + i])
case = shape("Case", pts, faces, walnut)
length = [0]
for a, b in zip(path, path[1:]):
    length.append(length[-1] + math.dist(a, b))
stain(case, (.150, .046, .014), (.045, .013, .005), at=lambda v: (v.co.y, length[v.index % n] if v.index < o0 else 0), figure=2.4)

bead = lambda c, r, y, k=5: [(c + r * math.cos(math.pi * i / k), y - r * math.sin(math.pi * i / k)) for i in range(k + 1)]
for name, a, b, prof in (
        ("Moulding outer", (.085, .026, .009), (.030, .009, .004), [(-.05, -.94)] + bead(.02, -.07, -1.05) + [(.09, -.94)]),
        ("Moulding middle", (.150, .046, .014), (.050, .014, .005), [(.085, -.94)] + bead(.14, -.05, -1.09) + [(.195, -.94)]),
        ("Moulding inner", (.085, .026, .009), (.030, .009, .004), [(.19, -.94)] + bead(.235, -.045, -1.04) + [(.285, -.94)])):
    m = moulding(name, arch(1.50, SPRING, LOW + .02, 1.56), prof, walnut)
    k = len(prof)
    stain(m, a, b, at=lambda v: ((v.index % k) * .07, length[v.index // k]))

# ---- the front with its fretwork
DIAL = (0, 1.66)
def arc(x, z, cx, half, spring):
    return math.hypot(x - cx, z - spring) - half if z > spring else abs(x - cx) - half
layers = [[(0, .33, 3.30)], [(.845, .235, 2.46), (-.845, .235, 2.46)], [(.56, .52, 2.62), (-.56, .52, 2.62)], [(0, 1.08, 2.72)]]
T = .042
def opening(k):
    def f(x, z):
        d = min(arc(x, z, *a) for a in layers[k]) + T
        for q in range(k):
            d = max(d, T - min(arc(x, z, *a) for a in layers[q]))
        return max(d, arc(x, z, 0, 1.08, 2.72) + T, 2.02 - z, .70 - math.hypot(x - DIAL[0], z - DIAL[1]), T - abs(x) if k == 3 else -9)
    return f
holes = [l for k in range(4) for l in contour(opening(k), -1.2, 1.2, 1.9, 3.95)]
front = arch(1.30, SPRING, LOW, 1.36)
panel = slab("Front", front, .12, walnut, at=(0, -.93, 0), bevel=.016, holes=holes)
grain(panel, fine=.028, coarse=.28)

# the cloth: a woven sheet, every thread crossing up or down
nx, nz = 64, 56
wx, wz = 2.24 / nx, 1.95 / nz
pts = [(-1.12 + i * wx, -.845 - (.016 if (i + j) % 2 else 0), 1.94 + j * wz) for j in range(nz + 1) for i in range(nx + 1)]
faces = []
for j in range(nz):
    for i in range(nx):
        a, b, c, d = j * (nx + 1) + i, j * (nx + 1) + i + 1, j * (nx + 1) + nx + 2 + i, j * (nx + 1) + nx + 1 + i
        faces += [(a, b, c), (a, c, d)] if (i + j) % 2 else [(a, b, d), (b, c, d)]
keep = [f for f in faces if all(arc(pts[i][0], pts[i][2], 0, 1.14, 2.72) < 0 for i in f)]
weave = painted("woven cloth", 0, .95)
net = shape("Speaker cloth", pts, keep, weave)
col = net.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
for v in net.data.vertices:
    i, j = round((v.co.x + 1.12) / wx), round((v.co.z - 1.94) / wz)
    c = (.36, .225, .09) if (i + j) % 2 else (.075, .040, .015)
    if i % 8 == 0:
        c = tuple(q * .62 for q in c)
    col.data[v.index].color = (*c, 1)

# ---- the plinth
def rect(w, y0, y1, z, r=.03):
    out = []
    for cx, cy, s in ((w - r, y1 - r, 0), (-w + r, y1 - r, 90), (-w + r, y0 + r, 180), (w - r, y0 + r, 270)):
        out += [(cx + r * math.cos(math.radians(s + a)), cy + r * math.sin(math.radians(s + a)), z) for a in (0, 30, 60, 90)]
    return out
step = [(.00, 1.52), (.02, 1.74), (.17, 1.74), (.20, 1.71), (.205, 1.66), (.24, 1.655), (.29, 1.63), (.33, 1.58), (.345, 1.575), (.41, 1.57), (.425, 1.555)]
step[0] = (.0, 1.71)
plinth = loft("Plinth", [rect(w, FRONT - (w - 1.5) - .02, BACK + (w - 1.5) * .3, z) for z, w in step], walnut)
grain(plinth, (.115, .035, .011), (.040, .011, .004), across=2, along=0, fine=.022, coarse=.25)
join("Feet", [cylinder("f%d%d" % (x, y), (1.45 * x, .05 + 1.05 * y, -.03), .13, .08, rubber, bevel=.015, sides=32) for x in (-1, 1) for y in (-1, 1)])

# ---- the dial
X, Z = DIAL
Y = -.99
lathe("Dial bezel", (X, Y, Z), [(.60, 0), (.60, .035), (.585, .055), (.555, .062), (.535, .075), (.515, .10), (.495, .105), (.480, .095), (.470, .05), (.470, .012), (.47, 0)], brass, axis="-Y")
cylinder("Dial face", (X, Y - .004, Z), .478, .02, dial_paper, axis="-Y", sides=96)
angle = lambda k: math.radians(215 - 250 * k)                # 550 kHz at the lower left, clockwise to 1600
marks = []
for i in range(51):
    a, big = angle(i / 50), i % 5 == 0
    r0, r1 = (.375 if big else .405), .445
    m = box("t%d" % i, (X + (r0 + r1) / 2 * math.cos(a), Y - .017, Z + (r0 + r1) / 2 * math.sin(a)), (r1 - r0, .006, .012 if big else .006), ink)
    m.rotation_euler = (0, -a, 0)
    marks.append(m)
marks.append(pipe("arc", [(X + .368 * math.cos(angle(i / 60)), Y - .016, Z + .368 * math.sin(angle(i / 60))) for i in range(61)], 0.005, ink, around=4))
join("Dial scale", marks)
nums = [("55", 0), ("60", .14), ("70", .28), ("80", .42), ("100", .56), ("120", .70), ("140", .84), ("160", 1)]
join("Dial numbers", [bold("n" + t, t, (X + .280 * math.cos(angle(k)), Y - .017, Z + .280 * math.sin(angle(k))), .125, ink) for t, k in nums] + [bold("kHz", "kHz x10", (X, Y - .017, Z - .345), .10, ink)])
a = angle(.60)
p = lambda r, s: (X + r * math.cos(a) - s * math.sin(a), Z + r * math.sin(a) + s * math.cos(a))
slab("Needle", [p(-.12, -.018), p(.42, -.005), p(.44, 0), p(.42, .005), p(-.12, .018)], .008, pointer, at=(0, Y - .036, 0))
lathe("Needle hub", (X, Y - .012, Z), [(.045, 0), (.045, .03), (.035, .04), (0, .042)], brass, axis="-Y", sides=32)
def screw(name, x, y, z, r=.028, mat=brass, axis="-Y", tilt=25):
    s = lathe(name, (x, y, z), [(r, 0), (r, r * .35), (r * .75, r * .6), (0, r * .7)], mat, axis=axis, sides=20)
    d = {"-Y": (0, -1), "Y": (0, 1)}[axis][1]
    c = box(name + "s", (x, y + d * r * .7, z), (r * 1.7, r * .3, r * .28), black)
    c.rotation_euler = (0, math.radians(tilt), 0)
    return [s, c]
join("Bezel screws", sum([screw("bs%d" % i, X + .568 * math.cos(math.radians(45 + 90 * i)), Y - .052, Z + .568 * math.sin(math.radians(45 + 90 * i)), .022, tilt=20 + 50 * i) for i in range(4)], []))

# ---- three knobs, fluted
for name, x, word, at in (("Volume knob", -.80, "VOLUME", 130), ("Tuning knob", 0, "TUNING", 70), ("Tone knob", .80, "TONE", 100)):
    z, big = .80, 1.12 if x == 0 else 1.0
    lathe(name + " collar", (x, -.99, z), [(.225 * big, 0), (.225 * big, .012), (.205 * big, .026), (.10, .03), (.1, 0)], gilt, axis="-Y")
    pts, sides, faces = [], 72, []
    prof = [(.185, .032, 0), (.190, .045, 0), (.190, .085, 0), (.172, .105, 0), (.158, .110, 0), (.150, .125, 1), (.146, .235, 1), (.136, .262, 1), (.118, .272, 0), (.106, .262, 0), (.02, .256, 0)]
    rows = []
    for r, h, f in prof:
        rows.append([(x + big * r * (1 - .045 * f * (i % 3 == 0)) * math.cos(2 * math.pi * i / sides), -.99 - h, z + big * r * (1 - .045 * f * (i % 3 == 0)) * math.sin(2 * math.pi * i / sides)) for i in range(sides)])
    loft(name, rows, bakelite)
    a = math.radians(at)
    q = box(name + " mark", (x + .066 * big * math.cos(a), -1.252, z + .066 * big * math.sin(a)), (.075, .012, .016), cream)
    q.rotation_euler = (0, -a, 0)
    words(word.title() + " label", word, (x, -.994, .492), .105, gilt, depth=.007)

# ---- the back: a board with slots and holes, open to the valves
def slot(cx, cz, w, h):
    return [(cx + s * (w - h) / 2 + h / 2 * math.cos(math.radians(t)), cz + h / 2 * math.sin(math.radians(t))) for s, ts in ((1, range(-90, 91, 30)), (-1, range(90, 271, 30))) for t in ts]
board = material("fibre board", (.055, .025, .011), 0, .85)
vents = [slot(x, 1.42 + .17 * j, .52, .075) for j in range(9) for x in (-.72, 0, .72)]
vents += [[(cx + .05 * math.cos(math.radians(t)), cz + .05 * math.sin(math.radians(t))) for t in range(0, 360, 24)] for r, k in ((.0, 1), (.17, 6), (.34, 12)) for q in range(k) for cx, cz in [(r * math.cos(2 * math.pi * q / k), 3.42 + r * math.sin(2 * math.pi * q / k))]]
slab("Back board", arch(1.36, SPRING, LOW + .02, 1.42), .05, board, at=(0, 1.05, 0), axis="-Y", bevel=.008, holes=vents)
join("Back screws", sum([screw("k%d" % i, x, 1.075, z, .04, steel, "Y", 15 + 40 * i) for i, (x, z) in enumerate([(-1.26, .55), (1.26, .55), (-1.27, 2.0), (1.27, 2.0), (-.92, 3.68), (.92, 3.68)])], []))
box("Terminal strip", (-.75, 1.09, .92), (.62, .04, .22), bakelite, bevel=.012)
join("Terminals", [lathe("tm%d" % i, (-.92 + .17 * i, 1.10, .92), [(.055, 0), (.055, .03), (.03, .035), (.03, .06), (.05, .065), (.05, .13), (.035, .14), (0, .14)], brass, axis="Y", sides=24) for i in range(3)])
lathe("Cord grommet", (.75, 1.07, .80), [(.10, 0), (.10, .03), (.06, .06), (.045, .06)], rubber, axis="Y", sides=32)
coil = [(.75, 1.06, .80), (.75, 1.16, .80), (.72, 1.20, .84)]
coil += [(.62 + .30 * math.cos(math.radians(t)), 1.17 + .035 * (t / 360), 1.02 + .25 * math.sin(math.radians(t))) for t in range(-40, 1010, 30)]
coil += [(.86, 1.24, .72), (.93, 1.22, .62)]
pipe("Mains cord", coil, .028, cloth, around=8)
ring("Cord tie", (.32, 1.20, 1.02), .075, .018, black, axis="Z", sides=24, around=8)
lathe("Mains plug", (.93, 1.22, .62), [(0, 0), (.04, .0), (.05, .06), (.095, .09), (.10, .17), (.09, .19), (0, .19)], bakelite, axis="-Z", sides=32)
join("Plug pins", [cylinder("pin%d" % s, (.93 + .045 * s, 1.22, .385), .016, .12, brass, bevel=.005, sides=16) for s in (-1, 1)])

# ---- inside: chassis, valves, speaker; seen through the vents and when it flies apart
box("Chassis", (0, .15, .66), (2.45, 1.25, .34), steel, bevel=.02)
for i, (x, y, s) in enumerate([(-.95, .62, 1), (-.45, .70, .9), (.05, .62, 1), (.98, .60, 1.25)]):
    b = .83
    lathe("Valve base %d" % (i + 1), (x, y, b), [(0, 0), (.12 * s, 0), (.125 * s, .20 * s), (.10 * s, .22 * s), (0, .22 * s)], bakelite, sides=32)
    lathe("Valve glass %d" % (i + 1), (x, y, b), [(.10 * s, .215 * s), (.13 * s, .30 * s), (.155 * s, .42 * s), (.15 * s, .54 * s), (.10 * s, .64 * s), (.085 * s, .74 * s), (.05 * s, .80 * s), (0, .81 * s)], glass, sides=32)
    lathe("Valve plate %d" % (i + 1), (x, y, b), [(0, .28 * s), (.065 * s, .28 * s), (.065 * s, .56 * s), (0, .56 * s)], iron, sides=16)
    cylinder("Valve heater %d" % (i + 1), (x, y, b + .60 * s), .022 * s, .10 * s, hot, sides=12)
box("Mains transformer", (.52, .45, 1.08), (.42, .40, .46), iron, bevel=.03)
join("Transformer windings", [cylinder("wd", (.52, .45, 1.08), .17, .60, copper, axis="Y", bevel=.03, sides=40)])
join("Tuning capacitor", [slab("p%d" % i, [(.27 * math.cos(math.radians(t)), .27 * math.sin(math.radians(t))) for t in range(0, 181, 12)], .012, steel, at=(-.05, -.28 + .05 * i, 1.10)) for i in range(9)] + [cylinder("cs", (-.05, -.08, 1.10), .03, .56, brass, axis="Y", sides=16)])
lathe("Speaker", (0, -.74, 3.0), [(.80, 0), (.80, .03), (.70, .05), (.30, .40), (.26, .42), (.26, .60), (.34, .62), (.34, .95), (.30, 1.0), (0, 1.0)], iron, axis="Y")
lathe("Speaker cone", (0, -.775, 3.0), [(.72, 0), (.68, .02), (.20, .30), (.10, .24), (0, .22)], paper, axis="Y")
finish("radio")
