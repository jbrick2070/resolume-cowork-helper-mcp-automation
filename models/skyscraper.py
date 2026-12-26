"""An art-deco broadcasting building of the 1930s: base 46 x 34 m, 33 storeys of 3.6 m in four setbacks, 124 m to the crown and
a lattice aerial of 40 m on top. Limestone piers, dark window columns with bronze spandrels. Units are metres."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
import random
random.seed(12)

stone = material("limestone", (.100, .074, .046), 0, .66)
pale = material("pale stone", (.150, .116, .076), 0, .58)
granite = material("granite", (.030, .026, .026), 0, .24)
bronze = material("bronze", (.105, .070, .034), .75, .36)
gold = material("gold leaf", (.78, .47, .12), 1, .24)
pane = material("dark window", (.018, .026, .038), .2, .10)
lit = [material("lit window %d" % i, c, 0, .5, glow=g) for i, (c, g) in enumerate((((1.0, .47, .12), .52), ((1.0, .58, .22), .70), ((1.0, .36, .06), .34)))]
for m in lit:                                                    # a lit window shines by itself and does not turn white in the lamp
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (.03, .018, .008, 1)
roofing = material("roof", (.040, .042, .045), 0, .8)
metal = material("aerial steel", (.42, .10, .03), .5, .42)
galv = material("galvanised steel", (.45, .47, .50), .9, .35)
warn = material("red lamp", (1.0, .02, .01), 0, .3, glow=4.0)
sign = material("neon", (1.0, .12, .03), 0, .4, glow=1.7)
glow = material("lantern light", (1.0, .62, .24), 0, .4, glow=1.5)
planks = material("tank wood", (.115, .058, .026), 0, .7)


def bars(name, lines, mat, wide=.14, tall=None):
    """Straight square steel from point to point; lines = (a, b) or (a, b, width)."""
    pts, faces = [], []
    for l in lines:
        a, b, w = Vector(l[0]), Vector(l[1]), (l[2] if len(l) > 2 else wide) / 2
        d = (b - a).normalized()
        s = d.cross(Vector((0, 0, 1)) if abs(d.z) < .95 else Vector((0, 1, 0))).normalized()
        u = s.cross(d)
        h = (tall / 2 if tall else w)
        k = len(pts)
        for p in (a, b):
            pts += [p + s * w + u * h, p - s * w + u * h, p - s * w - u * h, p + s * w - u * h]
        faces += [(k, k + 1, k + 2, k + 3), (k + 7, k + 6, k + 5, k + 4)] + [(k + i, k + 4 + i, k + 4 + (i + 1) % 4, k + (i + 1) % 4) for i in range(4)]
    return shape(name, pts, faces, mat)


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


def weld(o):
    """Cut sheets come with loose edges between face and side; joined up, their bevel works."""
    b = bmesh.new()
    b.from_mesh(o.data)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-3)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    b.to_mesh(o.data)
    b.free()
    return o


CUBE = [(-.5, -.5, -.5), (.5, -.5, -.5), (.5, .5, -.5), (-.5, .5, -.5), (-.5, -.5, .5), (.5, -.5, .5), (.5, .5, .5), (-.5, .5, .5)]
SIDES = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def boxes(name, groups, bevel=0.0):
    """groups = lists of (middle, size, material). Each group is one loose piece; all of them are one part."""
    pts, faces, mats, use = [], [], [], []
    for g in groups:
        first = None
        for at, size, mat in g:
            if mat not in mats:
                mats.append(mat)
            k = len(pts)
            pts += [tuple(a + c * s for a, c, s in zip(at, corner, size)) for corner in CUBE]
            for f in SIDES:
                faces.append([k + i for i in f])
                use.append(mats.index(mat))
            if first is None:
                first = pts[k]
            else:
                j = len(pts)
                pts += [first, pts[k], first]
                faces.append((j, j + 1, j + 2))
                use.append(mats.index(mat))
    m = bpy.data.meshes.new(name)
    m.from_pydata(pts, [], faces)
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    for t in mats:
        m.materials.append(t)
    m.polygons.foreach_set("material_index", use)
    if bevel:
        b = o.modifiers.new("bevel", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = bevel, 1, "ANGLE", math.radians(35)
    return o


def on_face(side, w, d, u, v, z, su, sv, sz, mat):
    """A block on one of the four faces: u along the face, v out of it. side 0 = front, 1 = right, 2 = back, 3 = left."""
    if side == 0:
        return ((u, -d / 2 - v, z), (su, sv, sz), mat)
    if side == 1:
        return ((w / 2 + v, u, z), (sv, su, sz), mat)
    if side == 2:
        return ((-u, d / 2 + v, z), (su, sv, sz), mat)
    return ((-w / 2 - v, -u, z), (sv, su, sz), mat)


FLOOR = 3.6


def tier(name, w, d, z0, floors, front, side_, corner=3.2, crest=2.6, lights=.24, caps=gold):
    z1 = z0 + floors * FLOOR
    boxes(name + " core", [[((0, 0, (z0 + z1) / 2 - .05), (w - 2.0, d - 2.0, z1 - z0 + .1), roofing), ((0, 0, z1 + .15), (w - 1.6, d - 1.6, .5), roofing)]])
    piers, strips, tops = [], [], []
    for s in range(4):
        L, n = (w, front) if s % 2 == 0 else (d, side_)
        bay = (L - 2 * corner) / n
        pw = bay * .40
        for i in range(n + 1):
            u = -L / 2 + corner + i * bay
            tall = z1 + crest * (1.0 if i % 2 == 0 else .62)
            if 0 < i < n:
                piers.append([on_face(s, w, d, u, -.55, (z0 + tall) / 2, pw, 1.3, tall - z0, stone), on_face(s, w, d, u, .02, (z0 + z1) / 2, pw * .42, .55, z1 - z0 + 1.0, pale)])
                tops.append([on_face(s, w, d, u, -.55, tall + .28, pw * .72, .95, .7, caps)])
        for i in range(n):
            u = -L / 2 + corner + (i + .5) * bay
            g = []
            column = random.random() < .12
            for f in range(floors):
                z = z0 + f * FLOOR
                mat = random.choice(lit) if random.random() < (.8 if column else lights) else pane
                g.append(on_face(s, w, d, u, -.88, z + 2.35, bay - pw + .1, .30, 2.15, mat))
                g.append(on_face(s, w, d, u, -.70, z + .62, bay - pw + .1, .42, 1.30, bronze))
                g.append(on_face(s, w, d, u, -.56, z + .62, (bay - pw) * .30, .30, .92, gold if f % 4 == 3 else bronze))
                g.append(on_face(s, w, d, u, -.76, z + 2.35, .14, .22, 2.1, bronze))
                g.append(on_face(s, w, d, u, -.74, z + 2.62, bay - pw, .20, .12, bronze))
            g.append(on_face(s, w, d, u, -.62, z1 + crest * .22, bay - pw + .1, .8, crest * .55, pale))
            g.append(on_face(s, w, d, u, -.36, z1 + crest * .22, (bay - pw) * .5, .5, crest * .34, stone))
            strips.append(g)
    corners = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (w / 2 - corner / 2 - .05), sy * (d / 2 - corner / 2 - .05)
            c = [((x, y, (z0 + z1 + crest * .8) / 2), (corner + .1, corner + .1, z1 - z0 + crest * .8), stone), ((x, y, z1 + crest * .8 + .5), (corner * .74, corner * .74, 1.1), pale), ((x, y, z1 + crest * .8 + 1.35), (corner * .46, corner * .46, .8), caps)]
            for q in (-1, 0, 1):                                                          # flutes on the corners
                c.append(((x + sx * (corner / 2 + .10), y + q * corner * .27, (z0 + z1) / 2), (.34, corner * .13, z1 - z0 - 1.6), pale))
                c.append(((x + q * corner * .27, y + sy * (corner / 2 + .10), (z0 + z1) / 2), (corner * .13, .34, z1 - z0 - 1.6), pale))
            corners.append(c)
    boxes(name + " window columns", strips)
    boxes(name + " piers", piers, bevel=.10)
    boxes(name + " corners", corners, bevel=.12)
    boxes(name + " finials", tops, bevel=.10)
    return z1


# --- pavement and entrance floor -----------------------------------------------------------------------------------------
W, D = 46, 34
boxes("Pavement", [[((0, -1.5, -.6), (W + 14, D + 15, 1.2), granite)] + [((0, -1.5, .12), (W + 10.5, D + 11.5, .30), pale)]], bevel=.15)
base = 11.0
boxes("Ground floor", [[((0, 0, base / 2), (W - 2.2, D - 2.2, base), roofing)]])
blocks, shops = [], []
for s in range(4):
    L = W if s % 2 == 0 else D
    n = 7 if s % 2 == 0 else 5
    bay = (L - 2 * 3.4) / n
    for i in range(n + 1):
        if s == 0 and i in (3, 4):
            continue
        u = -L / 2 + 3.4 + i * bay
        blocks.append([on_face(s, W, D, u, -.35, base / 2, 1.7, 1.7, base, stone), on_face(s, W, D, u, .15, 1.0, 2.0, 1.3, 2.0, granite), on_face(s, W, D, u, .42, 5.8, .7, .5, 6.6, pale)])
    for i in range(n):
        if s == 0 and i == 3:
            continue
        u = -L / 2 + 3.4 + (i + .5) * bay
        g = [on_face(s, W, D, u, -.95, 5.0, bay - 1.5, .4, 6.6, random.choice(lit)), on_face(s, W, D, u, -.8, .95, bay - 1.5, 1.2, 1.9, granite), on_face(s, W, D, u, -.7, 9.3, bay - 1.5, .9, 2.1, bronze)]
        g += [on_face(s, W, D, u + q * (bay - 1.5) / 4, -.72, 5.0, .16, .3, 6.6, bronze) for q in (-1, 0, 1)] + [on_face(s, W, D, u, -.70, z, bay - 1.5, .3, .16, bronze) for z in (3.4, 5.1, 6.8)]
        g += [on_face(s, W, D, u + q * .8, -.24, 9.3 + (.35 if q % 2 else -.1), .55, .3, 1.0, gold) for q in (-1, 0, 1)]
        shops.append(g)
for sx in (-1, 1):
    for sy in (-1, 1):
        blocks.append([((sx * (W / 2 - 1.75), sy * (D / 2 - 1.75), base / 2), (3.7, 3.7, base), stone), ((sx * (W / 2 - 1.75), sy * (D / 2 - 1.75), 1.0), (4.3, 4.3, 2.0), granite)])
boxes("Ground floor piers", blocks, bevel=.12)
boxes("Ground floor windows", shops)
band = [[((0, s * D / 2, base + .55), (W + .9, 1.5, 1.1), pale), ((0, s * (D / 2 + .3), base + 1.25), (W + 1.4, 1.6, .35), stone)] for s in (-1, 1)] + [[((s * W / 2, 0, base + .55), (1.5, D - 1.4, 1.1), pale), ((s * (W / 2 + .3), 0, base + 1.25), (1.6, D - 1.6, .35), stone)] for s in (-1, 1)]
boxes("Cornice", band, bevel=.10)

# a zigzag frieze in gold on the cornice
zig = []
for s in range(4):
    L = W if s % 2 == 0 else D
    n = int(L / 1.5)
    for i in range(n):
        u = (i + .5 - n / 2) * 1.5
        a, b, c = (u - .62, base + .16), (u + .62, base + .16), (u, base + .96)
        ps = []
        for v in (.62, .92):
            ps += [on_face(s, W, D, uu, v, zz, 0, 0, 0, gold)[0] for uu, zz in (a, b, c)]
        zig.append(shape("z", ps, [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], gold))
whole(join("Zigzag frieze", zig))

# the entrance: stepped jambs, a tall lit screen, doors, a canopy and a fan of rays
y = -D / 2
portal = [((0, y - .5, 9.2), (11.6, 3.2, 18.4), stone)]
for i, (w, h, out, mat) in enumerate(((9.8, 17.2, .45, pale), (8.2, 15.8, .75, stone), (6.8, 14.4, 1.0, pale))):
    portal += [((sx * (w / 2 - .25), y - 2.1 - out / 2, h / 2), (.9, out + .1, h), mat) for sx in (-1, 1)] + [((0, y - 2.1 - out / 2, h - .3), (w, out + .1, .9), mat)]
portal += [((0, y - .5, 18.9), (9.4, 2.7, 1.2), pale), ((0, y - .5, 19.9), (6.4, 2.3, 1.0), stone), ((0, y - .5, 20.8), (3.4, 2.0, 1.0), gold)]
boxes("Portal", [portal], bevel=.09)
screen = [((0, y - 2.25, 8.8), (5.3, .3, 9.0), lit[1])]
screen += [((x, y - 2.5, 8.8), (.18, .34, 9.0), bronze) for x in (-2.0, -1.0, 0, 1.0, 2.0)] + [((0, y - 2.5, z), (5.3, .30, .18), bronze) for z in (5.9, 7.6, 9.3, 11.0, 12.7)]
boxes("Entrance screen", [screen])
doors = [[((x, y - 2.45, 2.0), (1.18, .3, 3.4), lit[0])] + [((x + q * .55, y - 2.6, 2.0), (.14, .3, 3.5), gold) for q in (-1, 1)] + [((x, y - 2.6, z), (1.2, .3, .16), gold) for z in (.4, 1.6, 3.65)] for x in (-1.95, -.65, .65, 1.95)]
boxes("Doors", doors)
boxes("Canopy", [[((0, y - 4.5, 4.35), (9.0, 4.6, .55), bronze), ((0, y - 4.6, 4.72), (8.2, 4.2, .25), gold), ((0, y - 4.5, 4.02), (8.2, 4.0, .18), lit[1])] + [((-4.0 + k, y - 6.84, 4.35), (.42, .16, .34), glow) for k in range(9)]], bevel=.05)
boxes("Steps", [[((0, y - 4.4 - k * .3, .75 - k * .22), (10.6 + k * 1.2, 5.0 + k * .8, .24), pale) for k in range(3)]], bevel=.04)
fan = []
for k in range(9):
    a = math.radians(18 + 18 * k)
    p, q = Vector((1.0 * math.cos(a), y - 2.36, 14.6 + .8 * math.sin(a) - .2)), Vector(((3.9 + .7 * (k % 2)) * math.cos(a), y - 2.36, 14.6 + (3.0 + .5 * (k % 2)) * math.sin(a) - .2))
    fan.append((p, q, .30))
whole(join("Sunburst", [bars("f", fan, gold), cylinder("sun", (0, y - 2.45, 14.5), .85, .7, gold, axis="Y", sides=32, bevel=.06)]))
weld(words("Lettering", "RADIO", (0, y - 2.16, 18.86), 1.45, gold, depth=.16))

# --- the tower --------------------------------------------------------------------------------------------------------------
z = tier("Lower block", W - 1.0, D - 1.0, base + 1.3, 5, 11, 8, corner=3.4, crest=2.4, lights=.30)
z = tier("Shaft", 34, 25, z + .2, 13, 8, 6, corner=3.2, crest=3.4)
z = tier("Upper shaft", 25, 18.5, z + .2, 7, 6, 4, corner=2.8, crest=3.4, lights=.22)
z = tier("Studio floors", 17, 13, z + .2, 4, 4, 3, corner=2.3, crest=3.0, lights=.50)

# wings: buttresses that run up the middle of the faces, as the time liked it
butt = []
for s in range(4):
    for u in (-6.2, 6.2) if s % 2 == 0 else (-4.2, 4.2):
        top_ = base + 1.3 + 5 * FLOOR + 13 * FLOOR + 9
        w, d = 34, 25
        butt.append([on_face(s, w, d, u, .5, (30 + top_) / 2, 1.5, 1.6, top_ - 30, pale), on_face(s, w, d, u, .4, top_ + .8, 1.0, 1.1, 1.8, stone), on_face(s, w, d, u, .4, top_ + 2.1, .6, .7, 1.2, gold), on_face(s, w, d, u, 1.35, (34 + top_ - 6) / 2, .5, .3, top_ - 42, gold)])
boxes("Buttresses", butt, bevel=.10)

# crown: a drum with fins, a lit lantern, a stepped cap
lathe("Crown", (0, 0, z), [(0, 0), (5.6, 0), (5.6, 3.6), (5.1, 3.9), (5.1, 4.5), (4.2, 4.8), (4.2, 5.2), (0, 5.2)], stone, sides=48)
fins = []
for k in range(16):
    a = 2 * math.pi * k / 16
    d = Vector((math.cos(a), math.sin(a), 0))
    fins.append(whole(join("fin", [bars("f", [(d * 5.75 + Vector((0, 0, z)), d * 5.75 + Vector((0, 0, z + 5.0 + (k % 2) * .9)), .62)], pale), bars("f", [(d * 5.75 + Vector((0, 0, z + 5.0 + (k % 2) * .9)), d * 5.75 + Vector((0, 0, z + 5.9 + (k % 2) * .9)), .44)], gold)])))
join("Crown fins", fins)
lathe("Lantern", (0, 0, z + 5.2), [(0, 0), (3.3, 0), (3.3, 5.2), (0, 5.2)], glow, sides=40)
whole(join("Lantern frame", [bars("b", [((3.42 * math.cos(a), 3.42 * math.sin(a), z + 5.0), (3.42 * math.cos(a), 3.42 * math.sin(a), z + 10.6), .34) for a in [2 * math.pi * k / 12 for k in range(12)]], bronze)] + [ring("r", (0, 0, z + h), 3.44, .15, bronze, sides=48, around=8) for h in (6.9, 8.7)]))
lathe("Cap", (0, 0, z + 10.4), [(0, 0), (4.1, 0), (4.1, .7), (3.4, .9), (3.4, 1.7), (2.6, 1.9), (2.6, 2.8), (1.7, 3.0), (1.7, 3.9), (0, 3.9)], gold, sides=48)

# --- the aerial ---------------------------------------------------------------------------------------------------------------
z0, z1 = z + 14.0, z + 54.0
segs = []
levels = 15
for k in range(levels):
    a0, a1 = z0 + (z1 - z0) * k / levels, z0 + (z1 - z0) * (k + 1) / levels
    w0, w1 = 1.55 * (1 - .78 * k / levels), 1.55 * (1 - .78 * (k + 1) / levels)
    c0, c1 = [(-w0, -w0), (w0, -w0), (w0, w0), (-w0, w0)], [(-w1, -w1), (w1, -w1), (w1, w1), (-w1, w1)]
    lines = []
    for i in range(4):
        j = (i + 1) % 4
        lines += [((*c0[i], a0), (*c1[i], a1), .30), ((*c0[i], a0), (*c1[j], a1), .15), ((*c0[j], a0), (*c1[i], a1), .15), ((*c1[i], a1), (*c1[j], a1), .17)]
    segs.append(whole(bars("m", lines, metal if (k // 3) % 2 == 0 else galv)))
join("Aerial mast", segs)
arms = []
for h in (.52, .70, .86):
    zz = z0 + (z1 - z0) * h
    for a in (0, math.pi / 2):
        c, s = math.cos(a), math.sin(a)
        arms += [((-3.4 * c, -3.4 * s, zz), (3.4 * c, 3.4 * s, zz), .18)] + [((q * 3.4 * c, q * 3.4 * s, zz - 1.5), (q * 3.4 * c, q * 3.4 * s, zz + 1.5), .20) for q in (-1, 1)]
arms = [whole(bars("a", arms[i:i + 6], galv)) for i in range(0, len(arms), 6)]
join("Aerial arms", arms)
join("Aerial tip", [cylinder("rod", (0, 0, z1 + 2.4), .14, 5.2, galv, sides=12), cylinder("lamp", (0, 0, z1 + .5), .62, 1.3, warn, sides=20, bevel=.2)])
join("Warning lamps", [ball("l", (sx * 1.2, sy * 1.2, z0 + 13.4), .42, warn, sides=16) for sx in (-1, 1) for sy in (-1, 1)])

# --- roof furniture and the sign -------------------------------------------------------------------------------------------------
r1 = base + 1.3 + 5 * FLOOR + .4
tank = [cylinder("t", (-19.2, 13.2, r1 + 5.0), 2.1, 4.2, planks, sides=28), cylinder("c", (-19.2, 13.2, r1 + 7.9), 2.35, 1.6, roofing, sides=28, top=.15)] + [ring("h", (-19.2, 13.2, r1 + h), 2.13, .07, galv, sides=36, around=6) for h in (3.4, 4.3, 5.4, 6.6)]
tank.append(bars("legs", [((-19.2 + sx * 1.4, 13.2 + sy * 1.4, r1 - .3), (-19.2 + sx * 1.4, 13.2 + sy * 1.4, r1 + 3.0), .24) for sx in (-1, 1) for sy in (-1, 1)] + [((-20.6, 13.2 + s * 1.4, r1 + .2), (-17.8, 13.2 + s * 1.4, r1 + 2.8), .14) for s in (-1, 1)], galv))
whole(join("Water tank", tank))
boxes("Roof plant", [[((x, y, r1 + h / 2), (a, b, h), galv), ((x, y, r1 + h + .1), (a + .4, b + .4, .3), roofing)] + [((x - a / 2 + .4 + k * .6, y - b / 2 - .05, r1 + h / 2), (.28, .2, h * .7), roofing) for k in range(int(a / .6) - 1)] for x, y, a, b, h in ((19.3, 13.0, 3.6, 3.0, 2.6), (-8, 14.2, 4.2, 2.0, 2.0), (6, 14.4, 3.0, 1.8, 1.6))], bevel=.05)
sx, sy = W / 2 + 2.6, -D / 2 + 2.2                                                        # the upright sign on the corner
sg = [((sx, sy, 24.2), (3.5, 1.1, 19.8), bronze), ((sx, sy, 34.6), (2.6, 1.0, 1.4), gold), ((sx, sy, 13.9), (2.6, 1.0, 1.2), gold)] + [((sx - 2.0, sy, h), (1.5, .35, .35), bronze) for h in (17.0, 24.0, 31.0)] + [((sx + q * 1.78, sy, 24.2), (.16, 1.3, 19.4), sign) for q in (-1, 1)]
boxes("Sign", [sg], bevel=.06)
for s, name in ((-1, "front"), (1, "back")):
    letters = []
    for i, ch in enumerate("ON AIR"):
        if ch != " ":
            o = words("L", ch, (sx, sy + s * .62, 32.0 - 3.05 * i - (0 if i < 2 else -.6)), 3.1, sign, depth=.12)
            if s > 0:
                o.rotation_euler = (math.radians(90), 0, math.radians(180))
            letters.append(weld(o))
    join("Sign letters " + name, letters)
lamps = []
for x in (-24, -14, 14, 24):
    lamps.append(whole(join("lamp", [cylinder("p", (x, -D / 2 - 6.2, 2.9), .16, 5.4, granite, sides=12, top=.10), cylinder("f", (x, -D / 2 - 6.2, .55), .42, .8, granite, sides=16, bevel=.06), ball("g", (x, -D / 2 - 6.2, 6.0), .58, glow, sides=20), cylinder("h", (x, -D / 2 - 6.2, 6.65), .5, .22, granite, sides=16, top=.15)])))
join("Street lamps", lamps)
finish("skyscraper", sharp=30)
