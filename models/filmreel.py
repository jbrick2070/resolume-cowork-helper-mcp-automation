"""A 35 mm film reel, 25 cm across, with five round openings. Real film measures: 35 mm wide, frames 19 mm apart, four
perforations a frame on both sides, 2.8 x 2 mm, 4.75 mm apart. The loose end shows a countdown. Units are centimetres."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *

plate = material("reel metal", (.235, .25, .27), .80, .34)
rolled = material("rolled edge", (.52, .54, .56), 1, .18)
hubm = material("hub enamel", (.20, .016, .009), 0, .28)
film = material("film", (.060, .030, .014), .15, .16)
edgem = material("film edge", (.115, .070, .040), .3, .34)
picture = material("lit frame", (.36, .29, .175), 0, .35, glow=.06)
ink = material("frame ink", (.022, .017, .014), 0, .4)
darks = material("stamped letters", (.05, .053, .058), .3, .5)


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
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    b.to_mesh(o.data)
    b.free()
    return o


def baked(o):
    """Its place becomes part of its shape."""
    o.data.transform(o.matrix_basis)
    o.matrix_basis = Matrix()
    return o


WIDE, PITCH, THICK = 3.5, .475, .032
CX, PACK, REEL = -3.6, 10.2, 12.7


def ribbon(name, spine, mat, closed=False):
    """Film along spine = list of (point, across, out), one entry for every quarter of a perforation step, with real holes."""
    across = [-1.75, -1.555, -1.275, -1.10, -.4, .4, 1.10, 1.275, 1.555, 1.75]
    n, m = len(spine), len(across)
    pts, faces = [], []
    for side in (.5, -.5):
        for p, w, o in spine:
            pts += [p + w * a + o * THICK * side for a in across]
    def at(i, k, s):
        return (i % n if closed else i) * m + k + s * n * m
    def solid(i, k):
        if not 0 <= k < m - 1 or (not closed and not 0 <= i < n - 1):
            return False
        return not (k in (1, 7) and i % 4 in (1, 2))
    for i in range(n if closed else n - 1):
        for k in range(m - 1):
            if solid(i, k):
                faces += [(at(i, k, 0), at(i, k + 1, 0), at(i + 1, k + 1, 0), at(i + 1, k, 0)), (at(i, k, 1), at(i + 1, k, 1), at(i + 1, k + 1, 1), at(i, k + 1, 1))]
                if not solid(i, k - 1):
                    faces.append((at(i, k, 0), at(i + 1, k, 0), at(i + 1, k, 1), at(i, k, 1)))
                if not solid(i, k + 1):
                    faces.append((at(i, k + 1, 0), at(i, k + 1, 1), at(i + 1, k + 1, 1), at(i + 1, k + 1, 0)))
                if not solid(i - 1, k):
                    faces.append((at(i, k, 0), at(i, k, 1), at(i, k + 1, 1), at(i, k + 1, 0)))
                if not solid(i + 1, k):
                    faces.append((at(i + 1, k, 0), at(i + 1, k + 1, 0), at(i + 1, k + 1, 1), at(i + 1, k, 1)))
    o = shape(name, pts, faces, mat)
    b = bmesh.new()
    b.from_mesh(o.data)
    bmesh.ops.delete(b, geom=[v for v in b.verts if not v.link_faces], context="VERTS")
    b.to_mesh(o.data)
    b.free()
    return o


# --- the reel ---------------------------------------------------------------------------------------------------------
def circle(cx, cz, r, n=72, a0=0):
    return [(cx + r * math.cos(a0 + 2 * math.pi * k / n), cz + r * math.sin(a0 + 2 * math.pi * k / n)) for k in range(n)]


def heavy(name, text, size, mat, depth):
    """Fat lettering, lying flat, face up."""
    c = bpy.data.curves.new(name, "FONT")
    if os.path.exists("C:/Windows/Fonts/ariblk.ttf"):
        c.font = bpy.data.fonts.load("C:/Windows/Fonts/ariblk.ttf", check_existing=True)
    c.body, c.size, c.extrude, c.align_x, c.align_y, c.resolution_u = text, size, depth, "CENTER", "CENTER", 3
    o = bpy.data.objects.new(name, c)
    bpy.context.collection.objects.link(o)
    m = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    m.materials.clear()
    m.materials.append(mat)
    return weld(o)


FIVE = [math.radians(90 + 72 * k) for k in range(5)]
spindle = []                                                                    # a round hole with three key slots
for k in range(3):
    a = 2 * math.pi * k / 3 + math.pi / 2
    for da, r in ((-.60, .42), (-.35, .42), (-.17, .43), (-.10, .72), (.10, .72), (.17, .43), (.35, .42), (.60, .42), (.85, .42)):
        spindle.append((r * math.cos(a + da), r * math.sin(a + da)))
for s, side in ((-1, "front"), (1, "back")):
    y = s * 1.92
    holes = [circle(7.15 * math.cos(a), 7.15 * math.sin(a), 2.95)[::-1] for a in FIVE] + [spindle[::-1]]
    weld(slab("Flange " + side, circle(0, 0, REEL, 160), .13, plate, at=(CX, y, 0), bevel=.025, holes=holes)).modifiers["bevel"].segments = 1
    whole(join("Rolled rims " + side, [ring("rim", (CX, y, 0), REEL, .16, rolled, axis="Y", sides=160, around=12)] + [ring("h", (CX + 7.15 * math.cos(a), y, 7.15 * math.sin(a)), 2.95, .115, rolled, axis="Y", sides=72, around=10) for a in FIVE]))
    # pressed ridges between the openings and round the hub, for stiffness
    ridge = [ring("r", (CX, y + s * .05, 0), r, t, plate, axis="Y", sides=120, around=10) for r, t in ((11.65, .10), (11.25, .06), (3.45, .10))]
    for a in FIVE:
        b = a + math.radians(36)
        for off in (-.66, .66):
            p, q = [Vector((CX + r * math.cos(b) - off * (r / 9) * math.sin(b), y + s * .06, r * math.sin(b) + off * (r / 9) * math.cos(b))) for r in (4.3, 10.7)]
            ridge.append(pipe("k", [p, p.lerp(q, .5), q], .085, plate, smooth=False, around=10))
    whole(join("Pressed ridges " + side, ridge))
    lathe("Hub cap " + side, (CX, y, 0), [(.74, -.02), (2.75, -.02), (2.85, .10), (2.72, .22), (2.35, .27), (2.15, .24), (2.05, .17), (1.35, .17), (1.25, .24), (1.15, .30), (.80, .30), (.74, .24), (.74, -.02)], hubm, axis="-Y" if s < 0 else "Y", sides=96)
    join("Hub screws " + side, [whole(join("scr", [cylinder("sc", (CX + 1.72 * math.cos(a), y + s * .22, 1.72 * math.sin(a)), .20, .14, rolled, axis="Y", bevel=.03, sides=24),
                                                 turn(box("slot", (CX + 1.72 * math.cos(a), y + s * .286, 1.72 * math.sin(a)), (.30, .02, .05), darks), 0, math.degrees(a) * 1.7, 0)])) for a in FIVE])
    for k, (text, ang) in enumerate((("REEL 2", 54), ("35 mm", -18), ("300 m", 198))):
        a = math.radians(ang)
        w = heavy("Stamp %s %d" % (side, k + 1), text, .80, darks, .03)
        w.matrix_basis = Matrix.Translation((CX + 7.7 * math.cos(a), y + s * .085, 7.7 * math.sin(a))) @ Matrix.Rotation(-math.radians(ang if ang < 90 else ang - 180), 4, "Y") @ Matrix.Rotation(math.radians(180) if s > 0 else 0, 4, "Z") @ Matrix.Rotation(math.radians(90), 4, "X")
lathe("Hub", (CX, 0, 0), [(.50, -1.84), (2.55, -1.84), (2.55, -1.75), (2.48, -1.72), (2.48, 1.72), (2.55, 1.75), (2.55, 1.84), (.50, 1.84), (.50, -1.84)], hubm, axis="Y", sides=96)

# the wound film: every turn is an edge you can see through the openings
prof, r = [(2.52, -1.70)], 2.60
layers = []
while r < PACK - .10:
    layers += [(r, 1.68 + .05 * math.sin(r * 5.1)), (r + .10, 1.75 + .05 * math.sin(r * 5.1) + .015 * math.sin(r * 23))]
    r += .19
prof = [(2.52, -1.70)] + [(a, -h) for a, h in layers] + [(PACK, -1.70), (PACK, 1.70)] + [(a, h) for a, h in reversed(layers)] + [(2.52, 1.70), (2.52, -1.70)]
lathe("Wound film", (CX, 0, 0), prof, edgem, axis="Y", sides=108)
turns = 4 * 136
r = turns * PITCH / 4 / (2 * math.pi)
Y = Vector((0, 1, 0))
ribbon("Outer turn", [(Vector((CX + r * math.sin(a), 0, r * math.cos(a))), Y, Vector((math.sin(a), 0, math.cos(a)))) for a in [2 * math.pi * k / turns for k in range(turns)]], film, closed=True)
print("outer turn radius %.2f" % r)

# --- the loose length ---------------------------------------------------------------------------------------------------
a = math.radians(66)
out = Vector((math.cos(a), 0, math.sin(a)))
run = Vector((math.sin(a), 0, -math.cos(a)))
start = Vector((CX, 0, 0)) + out * (r + .05)
way = [start, start + run * 3.6, start + run * 7.2, Vector((8.9, -.2, 6.0)), Vector((12.0, -.9, 3.4)), Vector((13.2, -2.0, -.6)), Vector((12.9, -3.0, -5.0)), Vector((12.2, -3.9, -9.0)), Vector((11.6, -5.6, -11.9)), Vector((11.2, -8.6, -12.9)),
       Vector((10.9, -11.4, -11.6)), Vector((10.7, -12.4, -8.9)), Vector((10.6, -11.2, -6.9)), Vector((10.5, -9.2, -6.9)), Vector((10.4, -8.3, -8.3)), Vector((10.3, -9.0, -9.6))]
fine = []
for i in range(len(way) - 1):                                                    # a smooth line through all the points
    p0, p1, p2, p3 = way[max(0, i - 1)], way[i], way[i + 1], way[min(len(way) - 1, i + 2)]
    for k in range(60):
        t = k / 60
        fine.append(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
for _ in range(60):                                                              # and an even bend, as film has
    fine = [fine[0]] + [(fine[i - 1] + fine[i] * 2 + fine[i + 1]) / 4 for i in range(1, len(fine) - 1)] + [fine[-1]]
far = [0]
for p, q in zip(fine, fine[1:]):
    far.append(far[-1] + (q - p).length)


def on_line(s):
    s = min(max(s, 0), far[-1] - 1e-4)
    lo, hi = 0, len(far) - 1
    while hi - lo > 1:
        mid = (lo + hi) // 2
        lo, hi = (mid, hi) if far[mid] <= s else (lo, mid)
    t = (s - far[lo]) / (far[hi] - far[lo])
    return fine[lo].lerp(fine[hi], t)


def frame(s):
    p, d = on_line(s), (on_line(s + .25) - on_line(s - .25)).normalized()
    t = min(1, max(0, (s - 7.6) / 9.5))
    t = t * t * (3 - 2 * t)
    w = Vector((0, 1, 0)).lerp(Vector((1, 0, 0)), t)
    w = (w - d * w.dot(d)).normalized()
    return p, w, w.cross(-d).normalized()


steps = int(far[-1] / (PITCH / 4)) // 16 * 16
ribbon("Loose film", [frame(k * PITCH / 4) for k in range(steps + 1)], film)


def lay(o):
    """A flat drawing (x across the film, y against its run, z out) goes onto the bent film at the place s in o['s']."""
    s0 = o["s"]
    for m in list(o.modifiers):
        o.modifiers.remove(m)
    o.data.transform(o.matrix_basis)
    o.matrix_basis = Matrix()
    b = bmesh.new()
    b.from_mesh(o.data)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-4)
    bmesh.ops.triangulate(b, faces=b.faces)
    for _ in range(3):
        long = [e for e in b.edges if abs(e.verts[0].co.y - e.verts[1].co.y) > .24]
        if not long:
            break
        bmesh.ops.subdivide_edges(b, edges=long, cuts=1)
        bmesh.ops.triangulate(b, faces=b.faces)
    for v in b.verts:
        p, w, n = frame(s0 - v.co.y)
        v.co = p + w * v.co.x + n * v.co.z
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    b.to_mesh(o.data)
    b.free()
    return o


frames = []
count = int(steps * PITCH / 4 / 1.9)
for i in range(count):
    s = 1.9 * i + .95
    number = str(8 - (i - 1) % 7)
    bits = [box("p", (0, 0, 0), (2.10, 1.56, THICK + .022), picture)]
    for side in (1, -1):
        z = side * (THICK / 2 + .017)
        n = 40
        for r0, r1 in ((.62, .672), (.49, .525)):
            bits.append(slab("c", circle(0, 0, r1, n), .012, ink, at=(0, 0, z), axis="Z", holes=[circle(0, 0, r0, n)[::-1]]))
        bits += [box("l", (sx * .855, 0, z), (.36, .034, .012), ink) for sx in (-1, 1)] + [box("l", (0, sy * .715, z), (.022, .10, .012), ink) for sy in (-1, 1)]
        w = heavy("n", number, .88, ink, .007)
        w.location = (0, -.01, z + side * .002)
        if side < 0:
            w.rotation_euler = (0, math.pi, 0)
        bits.append(w)
    for o in bits:
        o["s"] = s
        lay(o)
    frames.append(whole(join("frame", bits)))
join("Frames", frames)
finish("filmreel", sharp=30)
