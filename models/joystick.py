"""A one-button joystick of the early 1980s: base 10 x 10 x 4 cm, stick 11 cm over the base with a six-sided grip, a rubber
boot with folds, a red button in the corner, a cable with a nine-hole plug. Units are centimetres."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise

shell = material("black plastic", (.026, .026, .029), 0, .42)
smooth_ = material("gloss plastic", (.030, .030, .034), 0, .16)
boot = material("rubber boot", (.018, .018, .020), 0, .72)
ringm = material("orange ring", (.62, .115, .010), 0, .34)
button = material("red button", (.46, .010, .006), 0, .16)
light = material("cream print", (.52, .46, .33), 0, .55)
screwm = material("screw", (.52, .52, .53), 1, .28)
pin = material("contact", (.75, .50, .17), 1, .25)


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


def rounded(w, d, r, n=8):
    """A rectangle with round corners."""
    out = []
    for cx, cy, a0 in ((w / 2 - r, d / 2 - r, 0), (-w / 2 + r, d / 2 - r, 90), (-w / 2 + r, -d / 2 + r, 180), (w / 2 - r, -d / 2 + r, 270)):
        out += [(cx + r * math.cos(math.radians(a0 + 90 * k / n)), cy + r * math.sin(math.radians(a0 + 90 * k / n))) for k in range(n + 1)]
    return out


def shellof(name, rows, mat):
    """Closed skin over a stack of outlines: (width, depth, corner, height)."""
    pts, faces = [], []
    for w, d, r, z in rows:
        pts += [(x, y, z) for x, y in rounded(w, d, r)]
    n = len(rounded(1, 1, .1))
    for i in range(len(rows) - 1):
        faces += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    faces += [list(range(n))[::-1], [(len(rows) - 1) * n + k for k in range(n)]]
    return shape(name, pts, faces, mat)


# --- base ----------------------------------------------------------------------------------------------------------------
low = shellof("Lower shell", [(9.5, 9.5, .9, .30), (9.9, 9.9, 1.0, .42), (10.0, 10.0, 1.05, .60), (10.0, 10.0, 1.05, 1.62), (9.86, 9.86, 1.0, 1.70)], shell)
up = shellof("Upper shell", [(9.86, 9.86, 1.0, 1.78), (10.0, 10.0, 1.05, 1.86), (9.96, 9.96, 1.05, 2.4), (9.72, 9.72, 1.10, 3.55), (9.60, 9.60, 1.12, 3.78), (9.36, 9.36, 1.1, 3.95), (9.0, 9.0, 1.0, 4.02)], shell)
shellof("Seam", [(9.6, 9.6, .95, 1.6), (9.6, 9.6, .95, 1.85)], boot)
shellof("Top plate", [(8.5, 8.5, .8, 3.9), (8.5, 8.5, .8, 4.07), (8.42, 8.42, .78, 4.12)], smooth_)
grooves = []
for s in range(4):                                                                       # grip ribs on the four sides
    a = math.radians(90 * s)
    for k in range(15):
        if s == 2 and abs(k - 7) < 2:
            continue                                                                     # the cable leaves here
        o = box("g", (-3.36 + .48 * k, -4.99, 1.12), (.20, .14, .82), shell, bevel=.045)
        o.matrix_basis = Matrix.Rotation(a, 4, "Z") @ o.matrix_basis
        grooves.append(baked(o))
whole(join("Grip ribs", grooves))
join("Feet", [cylinder("f", (sx * 3.7, sy * 3.7, .17), .72, .34, boot, sides=32, bevel=.07) for sx in (-1, 1) for sy in (-1, 1)])
under = []
for sx in (-1, 1):
    for sy in (-1, 1):
        under.append(whole(join("s", [cylinder("s", (sx * 2.4, sy * 3.7, .28), .30, .10, screwm, sides=28, bevel=.03), box("x", (sx * 2.4, sy * 3.7, .225), (.36, .06, .03), boot), box("x", (sx * 2.4, sy * 3.7, .226), (.06, .36, .03), boot)])))
join("Screws", under)
box("Bottom label", (0, 0, .30), (4.6, 2.8, .06), light, bevel=.02)

# printed frame, arrows and the word at the front edge
cx, cy = .55, -.55
frame = [weld(slab("fr", rounded(7.9, 7.9, .62), .03, light, at=(0, 0, 4.125), axis="Z", holes=[rounded(7.7, 7.7, .54)[::-1]]))]
for k in range(4):
    a = Matrix.Translation((cx, cy, 0)) @ Matrix.Rotation(math.radians(90 * k), 4, "Z")
    o = weld(slab("ar", [(-.30, 2.72), (.30, 2.72), (0, 3.16)], .03, light, axis="Z"))
    o.matrix_basis = a @ Matrix.Translation((0, 0, 4.125))
    frame.append(o)
whole(join("Print", [baked(o) for o in frame]))
weld(words("Word up", "UP", (cx, 3.36, 4.125), .62, light, axis="Z", depth=.016))
weld(words("Word fire", "FIRE", (-2.95, 1.62, 4.125), .56, light, axis="Z", depth=.016))

# --- the button -------------------------------------------------------------------------------------------------------------
bx, by = -2.95, 2.95
lathe("Button well", (bx, by, 4.05), [(.78, 0), (1.12, 0), (1.12, .12), (1.04, .22), (.90, .24), (.84, .16), (.78, .16), (.78, 0)], smooth_, sides=72)
lathe("Fire button", (bx, by, 4.02), [(0, 0), (.74, 0), (.74, .42), (.70, .52), (.60, .575), (.42, .55), (.22, .525), (0, .52)], button, sides=72)

# --- boot and stick: the stick leans a little, as if somebody had just let go ---------------------------------------------------
lean = Matrix.Translation((cx, cy, 4.0)) @ Matrix.Rotation(math.radians(9), 4, "Y") @ Matrix.Rotation(math.radians(5), 4, "X") @ Matrix.Translation((-cx, -cy, -4.0))
lathe("Boot collar", (cx, cy, 4.05), [(1.9, 0), (2.62, 0), (2.62, .13), (2.52, .24), (2.30, .26), (2.18, .20), (1.9, .18), (1.9, 0)], ringm, sides=96)
prof = [(0, 0), (2.26, 0), (2.26, .16)]
folds = 6
for i in range(folds * 8 + 1):                                                                 # folds get narrower on the way up
    t = i / (folds * 8)
    r = 2.12 - 1.02 * t ** .82
    wave = .5 - .5 * math.cos(2 * math.pi * folds * t)
    prof.append((r + (.21 - .07 * t) * wave - .08, .20 + 2.55 * t))
prof += [(1.04, 2.86), (1.0, 2.98), (.86, 3.05), (0, 3.05)]
b = lathe("Rubber boot", (cx, cy, 4.08), prof, boot, sides=80)
for v in b.data.vertices:                                                                      # the foot stays put, the top goes with the stick
    k = min(1, max(0, (v.co.z - .15) / 2.6))
    p = v.co + Vector((cx, cy, 4.08))
    v.co = p.lerp(lean @ p, k * k * (3 - 2 * k)) - Vector((cx, cy, 4.08))

SIX = 72
def grip(rows):
    """Six-sided with round edges; rows = (radius, roundness 0..1, height)."""
    pts, faces = [], []
    for r, rnd, z in rows:
        for k in range(SIX):
            a = 2 * math.pi * k / SIX
            q = (a + math.pi / 6) % (math.pi / 3) - math.pi / 6
            flat_ = math.cos(math.pi / 6) / math.cos(q)
            pts.append((r * (flat_ + (1 - flat_) * rnd) * math.cos(a), r * (flat_ + (1 - flat_) * rnd) * math.sin(a), z))
    for i in range(len(rows) - 1):
        faces += [(i * SIX + k, i * SIX + (k + 1) % SIX, (i + 1) * SIX + (k + 1) % SIX, (i + 1) * SIX + k) for k in range(SIX)]
    faces += [list(range(SIX))[::-1], [(len(rows) - 1) * SIX + k for k in range(SIX)]]
    return pts, faces
rows = [(.80, .6, 6.7), (.90, .5, 6.9), (.96, .35, 7.3), (.94, .30, 8.2), (.90, .28, 9.4), (.92, .28, 10.8), (1.0, .28, 12.2), (1.10, .28, 13.4), (1.17, .30, 14.2), (1.17, .34, 14.55), (1.10, .42, 14.80), (.95, .55, 14.95), (.80, .7, 15.0)]
fine = []
for (r0, q0, z0), (r1, q1, z1) in zip(rows, rows[1:]):
    n = max(1, int((z1 - z0) / .3))
    fine += [(r0 + (r1 - r0) * i / n, q0 + (q1 - q0) * i / n, z0 + (z1 - z0) * i / n) for i in range(n)]
pts, faces = grip(fine + [rows[-1]])
st = [shape("Stick", pts, faces, smooth_, at=(cx, cy, 0))]
ribs = []
for z in [9.0 + .34 * k for k in range(9)]:
    r = .90 + (.02 if z > 10 else 0) + max(0, z - 10.8) * .055
    p, f = grip([(r - .02, .28, z - .09), (r + .055, .30, z - .05), (r + .055, .30, z + .05), (r - .02, .28, z + .09)])
    ribs.append(shape("rib", p, f, smooth_, at=(cx, cy, 0)))
st.append(join("Finger ribs", ribs))
st.append(lathe("Stick ring", (cx, cy, 0), [(.80, 6.92), (1.13, 6.95), (1.18, 7.05), (1.13, 7.17), (.80, 7.20), (.80, 6.92)], ringm, sides=64))
st.append(lathe("Stick cap", (cx, cy, 0), [(0, 14.95), (.72, 14.95), (.72, 15.05), (.64, 15.10), (.3, 15.08), (0, 15.07)], ringm, sides=48))
for o in st:
    o.matrix_world = lean @ o.matrix_basis

# --- cable: strain relief, a loop on the table, the plug -------------------------------------------------------------------------
join("Strain relief", [cylinder("s", (0, 5.0 + .30 + .32 * k, 1.12), .52 - .035 * k, .20, boot, axis="Y", sides=32, bevel=.05) for k in range(6)] + [cylinder("c", (0, 5.9, 1.12), .30, 2.0, boot, axis="Y", sides=24, top=.24)])
way = [(0, 6.3, 1.12), (0, 7.4, 1.05), (.5, 8.6, .62), (2.4, 9.6, .30), (5.2, 9.2, .28), (7.6, 7.2, .28), (8.6, 4.2, .28), (8.0, 1.2, .28), (6.9, -1.8, .28), (7.1, -4.8, .28), (8.6, -6.6, .30), (10.0, -5.6, .55), (10.1, -3.9, .75), (9.7, -2.5, .80)]
pipe("Cable", way, .24, boot, around=14)
end, before = Vector(way[-1]), Vector(way[-2])
d = (end - before).normalized()
plug = Matrix.Translation(end + d * .1) @ Matrix((d.cross(Vector((0, 0, 1))).normalized(), d, Vector((0, 0, 1)))).transposed().to_4x4()
hood = shellof("Plug hood", [(1.0, .8, .25, 0), (1.5, 1.05, .28, .25), (2.7, 1.25, .30, .9), (3.05, 1.30, .30, 1.4), (3.05, 1.30, .30, 2.6), (2.95, 1.22, .28, 2.7)], shell)
lip = weld(slab("Plug shell", [(-1.02, .42), (1.02, .42), (.86, -.42), (-.86, -.42)], .7, screwm, axis="Z", bevel=.10, at=(0, 0, 3.0)))
face = weld(slab("Plug face", [(-.90, .33), (.90, .33), (.76, -.33), (-.76, -.33)], .74, boot, axis="Z", bevel=.05, at=(0, 0, 3.02)))
holes = join("Plug contacts", [cylinder("h", (x, y, 3.37), .075, .10, pin, sides=14) for x, y in [(-.62 + .31 * k, .15) for k in range(5)] + [(-.465 + .31 * k, -.15) for k in range(4)]])
ribs = whole(join("Plug ribs", [box("r", (x, s * .655, 1.95), (.12, .08, 1.0), shell, bevel=.03) for x in (-1.0, -.7, -.4, -.1, .2, .5, .8, 1.1) for s in (-1, 1)]))
strain = join("Plug relief", [cylinder("s", (0, 0, -.05 - .22 * k), .42 - .03 * k, .14, boot, sides=28, bevel=.04) for k in range(4)] + [cylinder("c", (0, 0, -.4), .30, 1.0, boot, sides=20)])
stand = Matrix.Rotation(math.radians(-90), 4, "X")
for o in (hood, lip, face, holes, ribs, strain):
    o.matrix_world = plug @ stand @ o.matrix_basis
finish("joystick", sharp=32)
