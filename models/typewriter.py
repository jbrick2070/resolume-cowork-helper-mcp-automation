"""A portable typewriter of the 1930s: 29 cm wide, 29 cm deep, 14 cm high without the paper. Round keys with chrome rings
19 mm apart in four rows, forty type bars lying in a half circle, two spools with a black and red ribbon. Units: centimetres."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
import random
random.seed(2)

enamel = material("green enamel", (.006, .036, .026), .05, .12)
crackle = material("dark crackle", (.030, .034, .034), .2, .55)
nickel = material("nickel", (.62, .61, .58), 1, .17)
dull = material("dull steel", (.33, .33, .33), 1, .36)
keyglass = material("key glass", (.012, .011, .011), 0, .06)
legend = material("key letters", (.60, .53, .38), 0, .4)
redkey = material("red key", (.22, .008, .005), 0, .07)
roller = material("platen rubber", (.030, .030, .032), 0, .48)
sheetm = material("sheet", (.36, .325, .255), 0, .85)
typed = material("typed ink", (.020, .018, .030), 0, .7)
inkblack, inkred = material("ribbon black", (.016, .015, .018), 0, .85), material("ribbon red", (.30, .012, .012), 0, .8)
line = material("gold line", (.70, .43, .12), 1, .28)
felt = material("felt", (.20, .022, .022), 0, .95)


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


def soften(points, times=3, closed=True):
    """Cuts the corners off an outline until it is round."""
    for _ in range(times):
        out = [] if closed else [points[0]]
        n = len(points)
        for i in range(n if closed else n - 1):
            a, b = points[i], points[(i + 1) % n]
            out += [tuple(p * .75 + q * .25 for p, q in zip(a, b)), tuple(p * .25 + q * .75 for p, q in zip(a, b))]
        points = out if closed else out + [points[-1]]
    return points


def flat(o):
    o.modifiers["bevel"].segments = 1
    return o


def sideplate(name, x, outline, thick, mat, bevel=.12):
    """outline in (y, z), standing across x"""
    o = weld(slab(name, outline, thick, mat, bevel=bevel))
    o.matrix_basis = Matrix.Translation((x, 0, 0)) @ Matrix.Rotation(math.radians(90), 4, "Z") @ Matrix.Rotation(math.radians(90), 4, "X")
    return o


# --- the body ----------------------------------------------------------------------------------------------------------
side = soften([(-14.6, 1.0), (-14.6, 3.0), (-13.4, 3.7), (-5.6, 6.3), (-4.4, 9.6), (-3.0, 10.3), (3.2, 10.3), (4.0, 9.6), (9.6, 9.6), (11.0, 8.6), (11.4, 1.0)], 3)
for s, name in ((-1, "left"), (1, "right")):
    sideplate("Side " + name, s * 13.2, side, .95, enamel, bevel=.20)
    sideplate("Gold line " + name, s * 13.72, soften([(-13.6, 1.7), (-13.6, 2.9), (-12.9, 3.2), (-5.0, 5.8), (-3.8, 9.0), (-2.8, 9.5), (2.8, 9.5), (3.4, 8.9), (9.2, 8.9), (10.2, 8.2), (10.5, 1.7)], 3), .03, line, bevel=0)
    sideplate("Side panel " + name, s * 13.73, soften([(-13.45, 1.85), (-13.45, 2.8), (-12.8, 3.05), (-4.85, 5.65), (-3.7, 8.85), (-2.75, 9.35), (2.75, 9.35), (3.3, 8.75), (9.15, 8.75), (10.05, 8.1), (10.35, 1.85)], 3), .05, enamel, bevel=0)
flat(box("Base plate", (0, -1.6, 1.25), (25.6, 25.4, .7), crackle, bevel=.1))
join("Front rail", [cylinder("r", (0, -14.0, 2.2), .85, 25.6, enamel, axis="X", sides=40), box("r2", (0, -13.5, 1.55), (25.6, 1.4, .9), enamel, bevel=.1)])
box("Back wall", (0, 10.4, 5.3), (25.6, .8, 7.6), enamel, bevel=.15)
slope = Matrix.Translation((0, -9.4, 2.7)) @ Matrix.Rotation(math.radians(17.5), 4, "X")
well = box("Key well", (0, 0, 0), (25.4, 9.6, .3), crackle)
well.matrix_basis = slope
join("Rubber feet", [cylinder("f", (sx * 11.6, y, .55), .95, 1.1, rubber, sides=32, bevel=.15, top=.8) for sx in (-1, 1) for y in (-12.0, 9.0)])

# the cover over the works, with the opening for the type bars
arch = [(6.7 * math.cos(math.radians(a)), -1.6 + 3.5 * math.sin(math.radians(a))) for a in range(0, 181, 6)]
cover = [(12.75, -4.4), (12.75, 3.0), (-12.75, 3.0), (-12.75, -4.4), (-6.7, -4.4)] + arch[::-1] + [(6.7, -4.4)]
weld(slab("Top cover", cover, .55, enamel, at=(0, 0, 9.75), axis="Z", bevel=.14))
for s, name in ((-1, "left"), (1, "right")):
    o = box("Apron " + name, (s * 9.75, -4.55, 7.8), (6.0, .5, 3.9), enamel, bevel=.14)
    turn(o, x=-12)
lip = [(6.72 * math.cos(math.radians(a)), -1.6 + 3.52 * math.sin(math.radians(a)), 10.05) for a in range(0, 181, 6)]
pipe("Cover edge", [(6.72, -4.55, 6.6), (6.72, -4.62, 9.6), (6.72, -4.3, 10.05)] + lip + [(-6.72, -4.3, 10.05), (-6.72, -4.62, 9.6), (-6.72, -4.55, 6.6)], .11, nickel, smooth=False, around=10)
bay = [((0, 1.9, 6.4), (13.8, .4, 6.6))] + [((s * 6.95, -1.2, 6.4), (.3, 6.2, 6.4)) for s in (-1, 1)] + [((0, -1.2, 3.6), (13.8, 6.2, .3))]
join("Inner walls", [box("w", a, b, crackle) for a, b in bay])

# --- type bars --------------------------------------------------------------------------------------------------------------
bars_ = []
N = 40
for i in range(N):
    a = math.radians(198 + 144 * i / (N - 1))
    c, s = math.cos(a), math.sin(a)
    back, head = Vector((3.7 * c, 1.0, 11.0 + 3.7 * s)), Vector((5.35 * c, -4.1, 11.6 + 4.55 * s))
    d = (head - back).normalized()
    up = Vector((-c, 0, -s))
    m = Matrix((d.cross(up).normalized(), d, d.cross(up).normalized().cross(d))).transposed().to_4x4()
    arm = box("a", (0, 0, 0), (.10, (head - back).length, .34), nickel)
    arm.matrix_basis = Matrix.Translation((head + back) / 2) @ m
    slug = box("s", (0, 0, 0), (.24, .62, .46), dull, bevel=.03)
    slug.matrix_basis = Matrix.Translation(head + up * .10) @ m
    face = box("t", (0, 0, 0), (.13, .40, .07), nickel, bevel=.02)
    face.matrix_basis = Matrix.Translation(head + up * .36) @ m
    bars_.append(whole(join("bar", [arm, slug, face])))
join("Type bars", bars_)
seg = [(r * math.cos(math.radians(a)), r * math.sin(math.radians(a))) for r, way in ((4.6, range(192, 349, 4)), (3.2, range(348, 191, -4))) for a in way]
weld(slab("Segment", seg, 1.1, dull, at=(0, 1.05, 11.0), bevel=.08))
pipe("Type rest", [(5.35 * math.cos(math.radians(a)), -3.75, 11.6 + 5.0 * math.sin(math.radians(a))) for a in range(196, 345, 4)], .24, felt, smooth=False, around=12)

# --- keys -------------------------------------------------------------------------------------------------------------------
ROWS = [("234567890-", 5.55, -5.7, -8.95), ("QWERTYUIOP", 4.75, -7.65, -8.45), ("ASDFGHJKL;", 3.95, -9.6, -8.0), ("ZXCVBNM,.?", 3.25, -11.5, -7.0)]
keys, levers = [], []


def key(x, y, z, text, cap=keyglass, size=.98):
    tilt = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(9), 4, "X")
    o = [lathe("cap", (0, 0, 0), [(0, -.02), (.70, -.02), (.72, .10), (.60, .17), (.35, .215), (0, .235)], cap, sides=32),
         lathe("rim", (0, 0, 0), [(.62, -.16), (.80, -.12), (.84, .02), (.81, .13), (.74, .175), (.68, .15), (.69, .04), (.62, -.16)], nickel, sides=36), cylinder("plate", (0, 0, -.10), .66, .10, dull, sides=24)]
    if text:
        w = words("w", text, (0, -.01, .222), size, legend, axis="Z", depth=.022)
        o.append(weld(w))
    o.append(box("stem", (0, .30, -.75), (.12, .42, 1.3), dull))
    o = whole(join("key", o))
    o.matrix_basis = tilt
    keys.append(o)


for chars, z, y, x0 in ROWS:
    for i, ch in enumerate(chars):
        x = x0 + 1.9 * i
        key(x, y, z + 1.0, ch)
        levers.append(((x, y + .35, z - .25), (x * .93, -4.2, 5.25), .11))
for x, y, z, text in ((-10.85, -5.7, 6.55, ""), (10.05, -5.7, 6.55, ""), (10.6, -7.65, 5.75, "½"), (-10.0, -9.6, 4.95, ""), (11.0, -9.6, 4.95, "")):
    key(x, y, z, text, redkey if not text else keyglass, .62)
    levers.append(((x, y + .35, z - 1.2), (x * .93, -4.2, 5.25), .11))
for x in (-9.3, 12.0 - .2):
    key(x, -11.5, 4.25, "")
    levers.append(((x, -11.15, 3.0), (x * .95, -4.2, 5.25), .13))
join("Keys", keys)
bars("Key levers", levers, dull)
bar = soften([(-6.4, -.55), (6.4, -.55), (6.4, .55), (-6.4, .55)], 3)
sp = weld(slab("Space bar", bar, .55, keyglass, axis="Z", bevel=.16))
sp.matrix_basis = Matrix.Translation((0, -13.05, 3.95)) @ Matrix.Rotation(math.radians(8), 4, "X")
join("Space bar arms", [box("a", (s * 5.2, -12.4, 3.3), (.25, 1.3, .9), dull, bevel=.03) for s in (-1, 1)])

# --- ribbon -----------------------------------------------------------------------------------------------------------------
for s, name in ((-1, "left"), (1, "right")):
    x, y, z = s * 9.75, -.6, 10.05
    lathe("Spool " + name, (x, y, z), [(0, 0), (2.35, 0), (2.40, .06), (2.35, .12), (1.0, .12), (1.0, 1.22), (2.35, 1.22), (2.42, 1.29), (2.35, 1.36), (1.55, 1.36), (1.45, 1.26), (.75, 1.26), (.62, 1.42), (.45, 1.75), (.28, 1.82), (0, 1.82)], nickel, sides=64)
    r = 2.0 if s < 0 else 1.6
    lathe("Wound ribbon " + name, (x, y, z), [(1.0, .16), (r, .16), (r, .67), (r, .68), (r, 1.18), (1.0, 1.18), (1.0, .16)], inkblack, sides=64)
    cylinder("Red half " + name, (x, y, z + .41), r + .02, .46, inkred, sides=64)
    a = Vector((x - s * .35, y + r - .02, z))
    way = [a, Vector((s * 6.4, 2.35, 10.35)), Vector((s * 2.1, 2.95, 10.75)), Vector((s * .72, 3.18, 10.95))]
    for part, dz, mat in (("Ribbon black " + name, .93, inkblack), ("Ribbon red " + name, .42, inkred)):
        o = [bars("b", [(p + Vector((0, 0, dz)), q + Vector((0, 0, dz)), .045)], mat, tall=.50) for p, q in zip(way, way[1:])]
        whole(join(part, o))
    join("Ribbon post " + name, [cylinder("p", (s * 6.4, 2.5, 10.7), .16, 1.9, nickel, sides=20, bevel=.03), cylinder("q", (s * 6.4, 2.5, 10.1), .34, .25, nickel, sides=20, bevel=.04)])
bars("Ribbon guide", [((s * .85, 3.15, 9.6), (s * .85, 3.15, 12.7), .14) for s in (-1, 1)] + [((-.85, 3.15, 12.7), (-.3, 3.2, 12.2), .12), ((.85, 3.15, 12.7), (.3, 3.2, 12.2), .12), ((-.9, 3.15, 10.9), (.9, 3.15, 10.9), .10)], nickel)

# --- carriage ------------------------------------------------------------------------------------------------------------------
PY, PZ, PR = 5.45, 12.15, 1.62
SHIFT = -1.2                                                                     # the carriage has run a little to the left
cylinder("Platen", (SHIFT, PY, PZ), PR, 24.4, roller, axis="X", sides=72, bevel=.08)
box("Carriage rail", (SHIFT, 7.2, 10.15), (28.6, 3.2, .75), enamel, bevel=.14)
join("Rail tracks", [cylinder("t", (0, y, 9.72), .22, 25.0, nickel, axis="X", sides=20) for y in (6.3, 8.4)])
for s, name in ((-1, "left"), (1, "right")):
    x = SHIFT + s * 12.75
    sideplate("Carriage end " + name, x, soften([(3.6, 10.2), (3.5, 12.4), (4.6, 14.2), (6.3, 14.3), (8.4, 13.0), (9.0, 10.2)], 3), .62, enamel, bevel=.14)
    ridges = [turn(box("k", (x + s * 1.55, PY + 1.42 * math.cos(q), PZ + 1.42 * math.sin(q)), (1.25, .12, .12), keyglass, bevel=.03), math.degrees(q)) for q in [2 * math.pi * k / 30 for k in range(30)]]
    whole(join("Platen knob " + name, [lathe("n", (x + s * .8, PY, PZ), [(0, 0), (1.25, 0), (1.42, .12), (1.42, 1.38), (1.28, 1.55), (.5, 1.62), (0, 1.62)], keyglass, axis="X" if s > 0 else "-X", sides=60), cylinder("c", (x + s * 2.42, PY, PZ), .52, .14, nickel, axis="X", sides=32, bevel=.03), cylinder("ax", (x + s * .5, PY, PZ), .35, .8, nickel, axis="X", sides=24)] + ridges))
tableang = math.radians(33)
rest = box("Paper table", (0, 0, 0), (22.6, .22, 4.2), enamel, bevel=.09)
rest.matrix_basis = Matrix.Translation((SHIFT, 8.55, 14.0)) @ Matrix.Rotation(-tableang, 4, "X")
join("Table lines", [(lambda o: (setattr(o, "matrix_basis", Matrix.Translation((SHIFT, 8.55, 14.0)) @ Matrix.Rotation(-tableang, 4, "X") @ Matrix.Translation((0, .125, z))), o)[1])(box("l", (0, 0, 0), (21.4, .03, .07), line)) for z in (-1.7, 1.7)])
# scale and paper bail
box("Scale", (SHIFT, 3.52, 10.75), (22.4, .12, .75), nickel, bevel=.03)
ticks = [box("t", (SHIFT - 10.8 + k * .27, 3.45, 10.98 - (.05 if k % 5 == 0 else 0)), (.045, .03, .32 if k % 10 == 0 else .24 if k % 5 == 0 else .15), typed) for k in range(81)]
nums = [weld(words("n", str(k * 10), (SHIFT - 10.8 + k * 2.7, 3.45, 10.60), .38, typed, depth=.012)) for k in range(9)]
whole(join("Scale marks", ticks + nums))
join("Paper bail", [cylinder("rod", (SHIFT, 3.55, 13.75), .13, 24.6, nickel, axis="X", sides=20)] + [bars("arm", [((SHIFT + s * 12.25, 3.55, 13.75), (SHIFT + s * 12.25, 5.6, 13.4), .24)], nickel) for s in (-1, 1)])
join("Bail rollers", [cylinder("r", (SHIFT + x, 3.55, 13.75), .40, 1.3, roller, axis="X", sides=28, bevel=.06) for x in (-6.5, 6.5)])
# the lever that brings the carriage back
lever = [(SHIFT - 12.9, 5.0, 14.2), (SHIFT - 13.6, 4.2, 14.7), (SHIFT - 14.3, 2.4, 14.8), (SHIFT - 14.9, .4, 14.6), (SHIFT - 15.2, -1.4, 14.2)]
o = pipe("lever", lever, .20, nickel, around=14)
o.scale = (1, 1, 1)
whole(join("Return lever", [o, ball("tip", (SHIFT - 15.25, -1.7, 14.1), .42, nickel, (.75, 1.6, .75), sides=28), cylinder("pivot", (SHIFT - 12.9, 5.1, 14.15), .55, .5, nickel, sides=32, bevel=.06), cylinder("scr", (SHIFT - 12.9, 5.1, 14.45), .25, .18, dull, sides=6)]))
bars("Card fingers", [((SHIFT + s * 2.1, 3.62, 10.9), (SHIFT + s * 2.1, 3.62, 12.9), .22) for s in (-1, 1)] + [((SHIFT + s * 2.1, 3.62, 12.9), (SHIFT + s * 2.6, 3.75, 13.2), .22) for s in (-1, 1)], nickel)

# --- the sheet of paper --------------------------------------------------------------------------------------------------------
def paperline(s):
    """Round the platen, up over it and back against the table; returns place and direction in (y, z)."""
    r, a0, a1 = PR + .05, -75, 27
    turnlen = math.radians(a1 - a0) * r
    if s < turnlen:
        a = math.radians(a0) + s / r
        return (PY - r * math.cos(a), PZ + r * math.sin(a)), (math.sin(a), math.cos(a))
    a = math.radians(a1)
    y, z = PY - r * math.cos(a), PZ + r * math.sin(a)
    n = 40
    for k in range(n):                                                          # leaning further back towards the top
        ds = (s - turnlen) / n
        now = a + max(0, (k + .5) * ds - 6.5) * .040 + .06 * math.sin((k + .5) * ds * .35)
        y, z = y + math.sin(now) * ds, z + math.cos(now) * ds
    now = a + max(0, s - turnlen - 6.5) * .040 + .06 * math.sin((s - turnlen) * .35)
    return (y, z), (math.sin(now), math.cos(now))


rows, cols, LEN = 70, 24, 19.5
pts, faces = [], []
for layer in (0, .035):
    for i in range(rows + 1):
        (y, z), (dy, dz) = paperline(LEN * i / rows)
        for k in range(cols + 1):
            u = k / cols * 2 - 1
            lift = .16 * max(0, i / rows - .55) ** 2 * u * u * 6                                       # the corners come forward
            pts.append((SHIFT + u * 9.9, y + dz * layer - dz * lift, z - dy * layer + dy * lift))
q, half = cols + 1, (rows + 1) * (cols + 1)
for i in range(rows):
    for k in range(cols):
        a = i * q + k
        faces += [(a, a + 1, a + q + 1, a + q), (half + a, half + a + q, half + a + q + 1, half + a + 1)]
border = [k for k in range(cols + 1)] + [i * q + cols for i in range(1, rows + 1)] + [rows * q + k for k in range(cols - 1, -1, -1)] + [i * q for i in range(rows - 1, 0, -1)]
faces += [(a, b, half + b, half + a) for a, b in zip(border, border[1:] + border[:1])]
shape("Paper", pts, faces, sheetm)
TEXT = ["Good evening.", "This is the late", "show. The lamps", "are low and the", "reels are turning"]
lines = []
for i, t in enumerate(TEXT):
    c = bpy.data.curves.new("t", "FONT")
    if os.path.exists("C:/Windows/Fonts/courbd.ttf"):
        c.font = bpy.data.fonts.load("C:/Windows/Fonts/courbd.ttf", check_existing=True)
    c.body, c.size, c.extrude, c.align_x, c.align_y, c.resolution_u = t, 2.75, .008, "LEFT", "CENTER", 2
    c.offset = .024
    o = bpy.data.objects.new("t", c)
    bpy.context.collection.objects.link(o)
    m = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    o = bpy.data.objects.new("t", m)
    bpy.context.collection.objects.link(o)
    m.materials.clear()
    m.materials.append(typed)
    s = 16.9 - 2.55 * i
    (y, z), (dy, dz) = paperline(s)
    lift = 0
    o.matrix_basis = Matrix.Translation((SHIFT - 8.9, y - dz * (.012 + lift), z + dy * (.012 + lift))) @ Matrix.Rotation(math.pi / 2 - math.atan2(dy, dz), 4, "X")
    weld(o)
    place = o.matrix_basis.copy()
    for v in o.data.vertices:                                                        # the letters follow the bend of the sheet
        (vy, vz), (ey, ez) = paperline(s + v.co.y)
        u = (place @ v.co).x / 9.9 - SHIFT / 9.9
        out = .014 + v.co.z + .16 * max(0, (s + v.co.y) / LEN - .55) ** 2 * u * u * 6
        v.co = Vector(((place @ v.co).x, vy - ez * out, vz + ey * out))
    o.matrix_basis = Matrix()
    lines.append(whole(o))
join("Typed lines", lines)
finish("typewriter", sharp=35)
