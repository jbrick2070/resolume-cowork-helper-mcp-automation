"""A rusty tramp steamer of about 1935, 3000 tons: 100 m long, 14 m wide, 6 m deep in the water; 1 unit = 1 m. Three
islands (forecastle, bridge, poop) with four hatches in the wells between, two masts with eight derricks. She lies broadside to
the viewer with her bow to the left, because bow-on nobody would know her at once. No name, no house flag."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise
import random
random.seed(7)

mast_buff = material("mast buff", (.30, .165, .055), 0, .55)
deck_iron = material("deck iron", (.042, .021, .013), .2, .75)
gear_grey = material("gear", (.075, .078, .080), .5, .5)
tarp = material("tarpaulin", (.026, .031, .020), 0, .9)
rope = material("rigging", (.16, .15, .14), .3, .6)
bronze = material("bronze", (.50, .27, .09), 1, .30)
port_glass = material("port glass", (.012, .018, .022), 0, .08)
port_lit = material("lit glass", (1.0, .64, .28), 0, .4, glow=.22)
boat_white = material("boat white", (.24, .235, .215), 0, .55)
funnel_red = material("funnel red", (.27, .022, .010), 0, .5)
planks = material("planks", (.062, .036, .017), 0, .8)
rad, cos, sin, pi = math.radians, math.cos, math.sin, math.pi


# ---- helpers of this script
def painted(name, metal, rough):
    """A material that takes its colour from the corners of the mesh."""
    m = material(name, (1, 1, 1), metal, rough)
    n = m.node_tree.nodes.new("ShaderNodeVertexColor")
    n.layer_name = "Col"
    m.node_tree.links.new(n.outputs["Color"], next(b for b in m.node_tree.nodes if b.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


def paint(o, mat, colour):
    c = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for v in o.data.vertices:
        c.data[v.index].color = (*[min(1, max(0, q)) for q in colour(v.co)], 1)
    o.data.materials.clear()
    o.data.materials.append(mat)
    return o


clamp = lambda t: min(1.0, max(0.0, t))
mix = lambda a, b, t: tuple(p + (q - p) * clamp(t) for p, q in zip(a, b))
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(clamp((x - a) / (b - a)))
plating = painted("rusty plating", .12, .58)
RUST, RUST2 = (.088, .027, .008), (.034, .012, .006)


def rust(p, top, reach):
    """How rusty a place is: tongues that run down from an edge at height top, and patches."""
    side = 1 if p.y > 0 else 2
    a = noise.noise((p.x * .8, side * 9.1, p.y * .4)) + .75 * noise.noise((p.x * 2.6, side * 3.3, p.y))
    run = clamp((a - .02) * 2.6) * clamp(1 - (top - p.z) / (reach * (.35 + 1.5 * clamp(a + .3))))
    spots = clamp((.7 * noise.noise((p.x * .3, p.y * .3, p.z * .5 + side)) + .8 * noise.noise((p.x * 1.7, p.y, p.z * 1.1)) - .34) * 3.0)
    return clamp(run + spots * .8)


def weathered(o, base, reach=2.2, much=1.0):
    """White or buff paint with rust running from the top."""
    top = max(v.co.z for v in o.data.vertices)
    def colour(p):
        t = rust(p + Vector((0, 0, 0)), top, reach) * much
        return mix(mix(base, tuple(q * .62 for q in base), .5 + noise.noise(p * .7)), mix(RUST, RUST2, .5 + noise.noise(p * 1.7)), t * .85)
    return paint(o, plating, colour)


def grid_box(name, at, size, cell=.55, bevel=.05):
    """A box cut into small squares, so that rust can be painted on it."""
    o = box(name, (0, 0, 0), size, white, bevel=bevel, segments=1)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier="bevel")
    b = bmesh.new()
    b.from_mesh(o.data)
    for k in range(3):
        n = int(size[k] / cell)
        for i in range(1, n):
            co, no = [0, 0, 0], [0, 0, 0]
            co[k], no[k] = -size[k] / 2 + size[k] * i / n, 1
            bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=co, plane_no=no, dist=1e-5)
    b.transform(Matrix.Translation(at))
    b.to_mesh(o.data)
    b.free()
    return o


class Bars:
    """Many bars in one mesh. Their ends run to a point in the joint, so bars that share a joint are one piece."""
    def __init__(self):
        self.p, self.f = [], []

    def bar(self, a, b, r, sides=6, r2=None):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        u = d.orthogonal().normalized()
        w = d.cross(u)
        n = len(self.p)
        self.p.append(a)
        for q, s in ((a, r), (b, r if r2 is None else r2)):
            self.p += [q + s * (cos(2 * pi * i / sides) * u + sin(2 * pi * i / sides) * w) for i in range(sides)]
        self.p.append(b)
        for i in range(sides):
            j = (i + 1) % sides
            self.f += [(n, n + 1 + j, n + 1 + i), (n + 1 + i, n + 1 + j, n + 1 + sides + j, n + 1 + sides + i), (n + 1 + 2 * sides, n + 1 + sides + i, n + 1 + sides + j)]

    def build(self, name, mat):
        return shape(name, self.p, self.f, mat)


# ---- the lines of the hull
def ends(z):
    u = clamp((z + 6) / 9)
    return -50.4 + 2.6 * (1 - u) ** 1.6 + 2.2 * clamp(-(z + 4.6) / 1.4) ** 2, 42.4 + 7.4 * step(-1.0, 2.6, z)
def half(x, z):
    """Half the width at a place along the ship and a height above the water."""
    u = clamp((z + 6) / 9)
    x0, x1 = ends(z)
    f = sin(pi / 2 * clamp((x - x0) / (27 - 10 * u))) ** (.98 - .30 * u)
    s = sin(pi / 2 * clamp((x1 - x) / (31 - 19 * u))) ** (1.15 - .58 * u)
    t = clamp((z + 6) / 2.3)
    return 7.1 * f * s * (.70 + .30 * (1 - (1 - t) ** 2.4) ** (1 / 2.4))
deck = lambda x: 3.0 + 2.3 * max(0, -x / 50) ** 2.2 + 1.3 * max(0, x / 50) ** 2
ISLES = [(-60, -36.5), (-10.0, 13.0), (38.0, 60)]
UP = 2.35
def topline(x):
    k = max(step(a - .35, a + .35, x) * (1 - step(b - .35, b + .35, x)) for a, b in ISLES)
    return deck(x) + 1.05 + (UP - .92) * k
strakes = [-6, -5.1, -4.0, -2.9, -1.8, -.75, 0, .32, 1.2, 2.1]
rows = []
for i, (z0, z1) in enumerate(zip(strakes, strakes[1:])):
    out = .055 if i % 2 else 0                                 # plates laid in and out, as they were riveted
    m = 3 if z1 - z0 > .7 else 1
    rows += [(z0 + .012 + (z1 - z0 - .024) * k / m, out, 0) for k in range(m + 1)]
rows += [(2.1 + .012, .055, .0), (2.1, .055, .33), (2.1, .055, .66), (2.1, .055, .665), (2.1, 0, .67), (2.1, 0, .84), (2.1, 0, .97), (2.1, .09, .972), (2.1, .09, 1.0)]
S = 300
ss = [(i / S) for i in range(S + 1)]
ss = [.5 - .5 * cos(pi * s) * .55 - .5 * (1 - 2 * s) * .45 for s in ss]
def hull_point(s, row, side):
    z, out, f = row
    x0, x1 = ends(z if f == 0 else 3.2)
    x = x0 + s * (x1 - x0)
    if f:
        z = z + (topline(x) - z) * f
        x0, x1 = ends(min(z, 3.2))
        x = x0 + s * (x1 - x0)
    b = half(x, min(z, 3.4))
    if z > 3.4 and x < -30:
        b *= 1 + .05 * (z - 3.4) * step(-30, -46, x)            # the bow flares
    return Vector((x, side * (b + out * clamp(b * 2)), z))
pts, faces = [], []
W = S + 1
for side in (-1, 1):
    for r in rows:
        pts += [hull_point(s, r, side) for s in ss]
n = len(rows)
for k in range(2):
    o = k * n * W
    for j in range(n - 1):
        faces += [(o + j * W + i, o + j * W + i + 1, o + (j + 1) * W + i + 1, o + (j + 1) * W + i) for i in range(S)]
faces += [(i, i + 1, n * W + i + 1, n * W + i) for i in range(S)]  # the flat bottom
# inside: over the top of the bulwark and down to the deck
top_row = (n - 1) * W
def deck_at(x):
    k = any(a <= x <= b for a, b in ISLES)
    return deck(x) + (UP if k else 0)
inn = len(pts)
for side in (-1, 1):
    for f in (0, 1):
        for s, q in zip(ss, range(W)):
            p = pts[top_row + q] if side < 0 else pts[n * W + top_row + q]
            pts.append(Vector((p.x, side * max(0, abs(p.y) - .22), p.z if f == 0 else min(p.z - .05, deck_at(p.x) - .25))))
for k in range(2):
    o, t = inn + k * 2 * W, top_row + k * n * W
    faces += [(t + i, t + i + 1, o + i + 1, o + i) for i in range(S)] + [(o + i, o + i + 1, o + W + i + 1, o + W + i) for i in range(S)]
hull = shape("Hull", pts, faces, plating)
b = bmesh.new()
b.from_mesh(hull.data)
bmesh.ops.remove_doubles(b, verts=b.verts, dist=.004)
bmesh.ops.recalc_face_normals(b, faces=b.faces)
b.to_mesh(hull.data)
b.free()
def hull_colour(p):
    wear = .5 + .5 * noise.noise((p.x * .5, p.y * .3, p.z * 1.1))
    if p.z < -.01:
        c = mix((.120, .022, .012), (.070, .018, .012), wear)
        c = mix(c, (.045, .050, .026), clamp((p.z + 1.7) / 1.7) * clamp(.35 + 1.3 * noise.noise((p.x * .35, p.y, 3))))      # weed at the waterline
        return mix(c, RUST, clamp((.6 * noise.noise((p.x * .4, p.y * .4, p.z * .5)) + .8 * noise.noise((p.x * 2.1, p.y, p.z * .7)) - .16) * 1.9))
    if p.z < .33:
        return mix((.21, .20, .18), RUST2, clamp(noise.noise((p.x * .5, p.y, 1)) * 2.4))
    c = mix((.016, .017, .020), (.034, .035, .037), wear)
    top = topline(p.x)
    if any(a <= p.x <= b_ for a, b_ in ISLES[1:2]) and p.z > deck(p.x) + .6:
        c = mix((.235, .225, .20), (.16, .15, .13), wear)      # the bridge island is white
    return mix(c, mix(RUST, RUST2, .5 + noise.noise((p.x * .9, p.y, p.z * 1.6))), rust(p, top, 3.4))
paint(hull, plating, hull_colour)

# ---- decks and the walls at the ends of the islands
def deck_plate(name, x0, x1, up, mat, thick=.25):
    m = max(4, int((x1 - x0) / 1.2))
    xs = [x0 + (x1 - x0) * i / m for i in range(m + 1)]
    pts = []
    for d in (0, -thick):
        for x in xs:
            z = deck(x) + up
            b = max(.02, half(x, min(z, 3.4)) - .12)
            pts += [(x, -b, z + d), (x, 0, z + d + .10), (x, b, z + d)]
    k, faces = 3 * (m + 1), []
    for i in range(m):
        for j in (0, 1):
            a = 3 * i + j
            faces += [(a, a + 3, a + 4, a + 1), (k + a, k + a + 1, k + a + 4, k + a + 3)]
        faces += [(3 * i, k + 3 * i, k + 3 * i + 3, 3 * i + 3), (3 * i + 2, 3 * i + 5, k + 3 * i + 5, k + 3 * i + 2)]
    e = 3 * m
    faces += [(0, 1, k + 1, k), (1, 2, k + 2, k + 1), (e, k + e, k + e + 1, e + 1), (e + 1, k + e + 1, k + e + 2, e + 2)]
    return shape(name, pts, faces, mat)
deck_plate("Forecastle deck", -49.6, -36.6, UP, planks)
deck_plate("Fore well deck", -36.7, -9.8, 0, deck_iron)
deck_plate("Bridge deck", -9.9, 12.9, UP, planks)
deck_plate("Aft well deck", 12.8, 38.1, 0, deck_iron)
deck_plate("Poop deck", 38.1, 49.2, UP, planks)
for name, x in (("Forecastle wall", -36.6), ("Bridge front wall", -9.9), ("Bridge back wall", 12.9), ("Poop wall", 38.1)):
    b = half(x, 3.2) - .10
    weathered(grid_box(name, (x, 0, deck(x) + UP / 2 - .02), (.22, 2 * b, UP + .06), .6, .02), (.23, .22, .195))
    s = 1 if name in ("Forecastle wall", "Bridge back wall") else -1
    join(name + " doors", [box("d", (x + s * .13, y, deck(x) + 1.05), (.10, .85, 1.75), deck_iron, bevel=.03) for y in (-3.4, 3.4)] + [cylinder("dp", (x + s * .13, y, deck(x) + 1.45), .19, .10, port_glass, axis="X", sides=20, bevel=.02) for y in (-1.2, 1.2, -4.8, 4.8)])

# ---- hatches
for i, (x, l, w) in enumerate(((-30.2, 7.6, 6.0), (-15.6, 7.4, 6.4), (18.6, 7.4, 6.4), (32.2, 7.0, 6.0))):
    z = deck(x)
    weathered(grid_box("Hatch coaming %d" % (i + 1), (x, 0, z + .50), (l, w, 1.0), .6, .04), (.075, .078, .072), 1.2)
    cover = [box("hc", (x, 0, z + 1.07), (l - .12, w - .12, .16), tarp, bevel=.05)] + [box("hb", (x - l / 2 + l / 6 * (k + .5), 0, z + 1.17), (.14, w - .1, .08), tarp, bevel=.03) for k in range(6)]
    cover += [box("hw", (x, s * (w / 2 + .05), z + .80), (l, .07, .12), deck_iron, bevel=.02) for s in (-1, 1)] + [box("hx", (x + s * (l / 2 + .05), 0, z + .80), (.07, w, .12), deck_iron, bevel=.02) for s in (-1, 1)]
    join("Hatch cover %d" % (i + 1), cover)

# ---- masts, derricks, winches and rigging
rigging = Bars()
def winch(x, y, z):
    return [box("wb", (x, y, z + .16), (1.5, 1.3, .30), gear_grey, bevel=.04), cylinder("wd", (x, y, z + .75), .36, 1.0, gear_grey, axis="Y", sides=24, bevel=.03), cylinder("wf", (x, y - .52, z + .75), .58, .09, deck_iron, axis="Y", sides=28, bevel=.02), cylinder("wf", (x, y + .52, z + .75), .58, .09, deck_iron, axis="Y", sides=28, bevel=.02),
            cylinder("we", (x, y + .85, z + .75), .22, .40, gear_grey, axis="Y", sides=20, bevel=.05), cylinder("we", (x, y - .85, z + .75), .22, .40, gear_grey, axis="Y", sides=20, bevel=.05), cylinder("wc", (x + .75, y, z + .62), .17, .65, deck_iron, axis="X", sides=18, bevel=.03)]
for name, mx in (("Fore", -23.0), ("Main", 25.4)):
    z = deck(mx)
    weathered(grid_box(name + " mast house", (mx, 0, z + 1.15), (3.4, 5.4, 2.3), .55), (.22, .21, .185))
    zt = z + 2.3
    lathe(name + " mast", (mx, 0, z), [(0, 0), (.44, 0), (.42, 8), (.36, 15.2), (.46, 15.3), (.46, 15.7), (.24, 15.8), (.20, 21), (.13, 22.6), (.20, 22.65), (.20, 22.85), (0, 22.95)], mast_buff, sides=28)
    join(name + " crosstrees", [box("ct", (mx, 0, z + 14.6), (.40, 5.4, .24), mast_buff, bevel=.04), box("cp", (mx, 0, z + 15.0), (1.5, 1.7, .10), mast_buff, bevel=.03), ring("cr", (mx, 0, z + 15.55), .75, .035, mast_buff, sides=28, around=6)]
         + [box("table", (mx, 0, zt + .10), (1.6, 5.2, .20), deck_iron, bevel=.04)])
    lathe(name + " mast lamp", (mx - .42, 0, z + 17.4), [(0, 0), (.16, 0), (.18, .10), (.18, .34), (.10, .46), (0, .48)], port_lit, sides=20)
    booms, gear = [], []
    for sx in (-1, 1):
        for sy in (-1, 1):
            foot = Vector((mx + sx * .75, sy * 2.0, zt + .45))
            tip = Vector((mx + sx * 11.3, sy * (2.4 + .5 * (sx > 0)), zt + 4.4 + 1.1 * (sy > 0)))
            d = tip - foot
            booms.append(lathe("bo", (0, 0, 0), [(0, 0), (.13, 0), (.15, .5), (.24, d.length * .45), (.15, d.length - .3), (.20, d.length - .28), (.20, d.length - .1), (0, d.length)], mast_buff, sides=16))
            booms[-1].matrix_world = Matrix.Translation(foot) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
            head = Vector((mx, sy * 2.5, z + 14.6))
            rigging.bar(tip, head, .055)
            rigging.bar(tip, Vector((mx + sx * 9.0, sy * (half(mx + sx * 9.0, 3.2) - .2), deck(mx + sx * 9) + 1.0)), .040)
            hook = tip + Vector((-sx * .2, 0, -2.4))
            rigging.bar(tip, hook, .045)
            gear += [cylinder("bk", hook, .16, .30, deck_iron, sides=16, bevel=.04), ring("bh", hook + Vector((0, 0, -.32)), .15, .045, steel, axis="Y", sides=18, around=8)]
            gear += winch(mx + sx * 3.4, sy * 1.75, deck(mx + sx * 3.4) + (0))
    join(name + " derricks", booms)
    join(name + " winches", gear)
    for sy in (-1, 1):
        for dx in (-2.6, -1.2, .6, 2.2):
            rigging.bar((mx + dx, sy * (half(mx + dx, 3.2) - .05), deck(mx + dx) + 1.0), (mx, sy * .35, z + 15.4), .045)
        for k in range(1, 12):
            t = k / 13
            q = lambda dx: Vector((mx + dx, sy * (half(mx + dx, 3.2) - .05), deck(mx + dx) + 1.0)).lerp(Vector((mx, sy * .35, z + 15.4)), t)
            rigging.bar(q(-2.6), q(-1.2), .028, 4)
rigging.bar((-23, 0, deck(-23) + 15.5), (-49.6, 0, deck(-49.6) + UP + 1.1), .055)
rigging.bar((-23, 0, deck(-23) + 22.5), (-49.9, 0, deck(-49.6) + UP + 1.3), .040)
rigging.bar((25.4, 0, deck(25.4) + 15.5), (47.5, 0, deck(47.5) + UP + 1.0), .055)
z0, z1 = deck(-23) + 22.4, deck(25.4) + 22.4                   # the wireless aerial between the masts
for y in (-.8, .8):
    line = [Vector((-22.8 + 48 * k / 12, y, z0 + (z1 - z0) * k / 12 - 1.3 * 4 * k / 12 * (1 - k / 12))) for k in range(13)]
    for p, q in zip(line, line[1:]):
        rigging.bar(p, q, .035, 5)
rigging.bar((2.0, .8, z0 + (z1 - z0) * .516 - 1.3), (3.4, .4, 12.9), .035, 5)
rigging.build("Rigging", rope)

# ---- the bridge
BZ = deck(0) + UP
def windows(name, x, ys, z, w, h, s, lit=lambda i: False, axis="X"):
    out = []
    for i, y in enumerate(ys):
        at, sz, fr = ((x + s * .02, y, z), (.10, w, h), (.08, w + .16, h + .16)) if axis == "X" else ((y, x + s * .02, z), (w, .10, h), (w + .16, .08, h + .16))
        out += [box("wf", at, fr, deck_iron, bevel=.015), box("wg", [a + (s * .035 if k == (0 if axis == "X" else 1) else 0) for k, a in enumerate(at)], sz, port_lit if lit(i) else port_glass)]
    return join(name, out)
def ports(name, places, lit, r=.23):
    """places = (x, y, z, which way it looks)"""
    out = []
    for i, (x, y, z, w) in enumerate(places):
        out += [cylinder("pg", (x, y, z), r * .8, .14, port_lit if i in lit else port_glass, axis=w, sides=18), ring("pr", (x, y, z), r, .055, bronze, axis=w[-1], sides=20, around=6)]
    return join(name, out)
C = (.25, .24, .215)
weathered(grid_box("Lower house", (1.0, 0, BZ + 1.2), (19.0, 9.6, 2.4), .6), C)
grid = box("Boat deck", (1.4, 0, BZ + 2.47), (21.0, 13.0, .16), planks, bevel=.03)
weathered(grid_box("Middle house", (-2.6, 0, BZ + 3.75), (9.6, 8.4, 2.4), .6), C)
box("Bridge floor", (-3.8, 0, BZ + 5.02), (8.6, 13.6, .16), planks, bevel=.03)
weathered(grid_box("Wheelhouse", (-4.6, 0, BZ + 6.25), (4.8, 7.6, 2.3), .5), C)
box("Wheelhouse roof", (-4.7, 0, BZ + 7.48), (5.6, 8.5, .16), boat_white, bevel=.04)
windows("Wheelhouse windows", -7.0, [-3.1 + 1.03 * i for i in range(7)], BZ + 6.55, .74, .90, -1, lambda i: i in (2, 3))
windows("Wheelhouse side windows left", -3.8, [-6.2, -5.1, -4.0, -2.9], BZ + 6.55, .74, .90, -1, lambda i: i == 1, "Y")
windows("Wheelhouse side windows right", 3.8, [-6.2, -5.1, -4.0, -2.9], BZ + 6.55, .74, .90, 1, lambda i: False, "Y")
ports("House ports", [(-8.55, y, BZ + 1.5, "-X") for y in (-3.6, -2.2, -.8, .8, 2.2, 3.6)] + [(x, s * 4.82, BZ + 1.5, "-Y" if s < 0 else "Y") for s in (-1, 1) for x in (-7, -5.2, -3.4, -.2, 1.6, 3.4, 5.2, 8.4)] + [(-7.42, y, BZ + 4.0, "-X") for y in (-3.0, -1.5, 0, 1.5, 3.0)] + [(x, s * 4.22, BZ + 4.0, "-Y" if s < 0 else "Y") for s in (-1, 1) for x in (-6.4, -4.8, -3.2, -.2)], (1, 4, 7, 8, 11, 24, 25))
join("House doors", [box("hd", (x, s * y, z), (.90, .12, 1.8), wood, bevel=.03) for s in (-1, 1) for x, y, z in ((-1.8, 4.82, BZ + 1.0), (7.0, 4.82, BZ + 1.0), (-1.7, 4.22, BZ + 3.55))])
join("Bridge wings", [box("bw", (-4.8, s * 6.55, BZ + 5.60), (4.2, .12, 1.05), boat_white, bevel=.03) for s in (-1, 1)] + [box("bf", (-6.9, s * 5.2, BZ + 5.60), (.12, 2.8, 1.05), boat_white, bevel=.03) for s in (-1, 1)] + [cylinder("bp", (-6.6, s * 6.3, BZ + 3.72), .10, 2.5, boat_white, sides=14) for s in (-1, 1)])
join("Side lamps", [box("sl1", (-5.8, -6.72, BZ + 5.8), (.9, .30, .55), black, bevel=.03), box("sl2", (-5.8, 6.72, BZ + 5.8), (.9, .30, .55), black, bevel=.03)])
join("Bridge gear", [lathe("bn", (-4.8, 0, BZ + 7.55), [(0, 0), (.24, 0), (.20, .7), (.30, .8), (.30, .95), (.18, 1.18), (0, 1.22)], bronze, sides=28), cylinder("ss", (-6.4, 2.6, BZ + 8.0), .26, .55, bronze, axis="-X", sides=24, bevel=.04), cylinder("sp", (-6.4, 2.6, BZ + 7.75), .06, .5, gear_grey, sides=12)])
weathered(grid_box("Engine casing", (6.4, 0, BZ + 3.35), (7.0, 5.2, 1.65), .6), C)
sky = [box("sk", (9.0, 0, BZ + 4.3), (1.9, 3.2, .3), deck_iron, bevel=.04)] + [turn(box("sf%d%d" % (s, i), (8.45 + 1.1 * i, s * .78, BZ + 4.72), (.85, 1.5, .10), port_lit if i else port_glass, bevel=.02), x=-24 * s) for s in (-1, 1) for i in (0, 1)]
join("Engine skylight", sky)

# funnel, leaning a little aft
F = Matrix.Translation((4.9, 0, BZ + 4.1)) @ Matrix.Rotation(rad(5), 4, "Y")
FS = Matrix.Diagonal((1.22, .88, 1, 1))
fun = lathe("Funnel", (0, 0, 0), [(0, 0), (1.62, 0), (1.62, .18), (1.45, .24)] + [(1.45, .24 + 5.0 * i / 12) for i in range(1, 13)], funnel_red, sides=56)
cap = lathe("Funnel top", (0, 0, 0), [(1.47, 5.24), (1.47, 7.55), (1.56, 7.60), (1.56, 7.75), (1.36, 7.75), (1.34, 5.4), (0, 5.4)], black, sides=56)
bnd = join("Funnel bands", [ring("fb", (0, 0, z), 1.47, .045, gear_grey, sides=56, around=8) for z in (1.6, 3.4, 5.24, 6.5)])
pip = join("Steam pipes", [cylinder("sp1", (-1.62, .0, 4.0), .11, 8.0, copper, sides=16), cylinder("sp2", (1.60, .30, 3.7), .13, 7.4, gear_grey, sides=16), lathe("whistle", (-1.62, 0, 8.0), [(0, 0), (.10, 0), (.10, .10), (.17, .12), (.17, .60), (.10, .66), (0, .68)], bronze, sides=20)] + [box("sc", (-1.52, 0, z), (.26, .20, .08), gear_grey) for z in (1.6, 3.4, 6.5)])
for o in (fun, cap, bnd, pip):
    bpy.ops.object.select_all(action="DESELECT")
    o.data.transform(F @ FS @ o.matrix_basis)
    o.matrix_basis = Matrix()
weathered(fun, (.27, .022, .010), 2.4)
stays = Bars()
for sx, sy in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
    stays.bar(F @ Vector((sx * .9, sy * 1.15, 6.5)), (4.9 + sx * 5.6, sy * 5.6, BZ + 2.6), .035)
stays.build("Funnel stays", rope)

# cowl ventilators
def cowl(x, y, z, h, r, look):
    p = [lathe("vs", (x, y, z), [(0, 0), (r * 1.25, 0), (r * 1.25, .12), (r, .16), (r, h), (0, h)], boat_white, sides=24)]
    rows_ = []
    for i in range(9):
        a = rad(90 * i / 8)
        q = r * (1 + .75 * (i / 8) ** 1.5)
        cx, cz = r * 1.15 * (1 - cos(a)), h + r * 1.15 * sin(a)
        rows_.append([(cx + q * cos(t) * cos(a), q * sin(t), cz - q * cos(t) * sin(a)) for t in [2 * pi * k / 24 for k in range(24)]])
    n_, pts_, fs = 24, [v for r_ in rows_ for v in r_], []
    for a in range(8):
        fs += [(a * n_ + i, a * n_ + (i + 1) % n_, a * n_ + n_ + (i + 1) % n_, a * n_ + n_ + i) for i in range(n_)]
    e = len(pts_)
    c = Vector((r * 1.15, 0, h + r * 1.15))
    pts_ += [tuple(Vector(v).lerp(c, .12)) for v in rows_[-1]] + [tuple(Vector(v).lerp(c, .25) + Vector((-r * .9, 0, 0))) for v in rows_[-1]]
    fs += [(e - n_ + i, e - n_ + (i + 1) % n_, e + (i + 1) % n_, e + i) for i in range(n_)] + [(e + i, e + (i + 1) % n_, e + n_ + (i + 1) % n_, e + n_ + i) for i in range(n_)] + [tuple(e + n_ + i for i in range(n_)), tuple(range(n_))]
    m_ = shape("vh", pts_, fs, boat_white)
    m_.data.materials.append(funnel_red)
    for f in m_.data.polygons:
        if min(f.vertices) >= e:
            f.material_index = 1
    m_.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(look, 4, "Z")
    return p + [m_]
vents = []
for x, y, h, r, a in ((2.2, -2.3, 2.1, .52, pi), (2.2, 2.3, 2.1, .52, pi), (8.0, -3.3, 1.7, .45, pi * .9), (8.0, 3.3, 1.7, .45, -pi * .9)):
    vents += cowl(x, y, BZ + 2.55, h, r, a)
join("Bridge ventilators", vents)
vents = []
for x in (-34.9, -20.3, -10.9, 14.2, 28.2, 36.9):
    for s in (-1, 1):
        vents += cowl(x, s * 4.0, deck(x), 1.9, .38, pi if x < 0 else 0)
join("Well ventilators", vents)

# lifeboats under their davits
def lifeboat(x, y, z):
    L, B, H, rows_ = 7.0, 1.05, 1.0, []
    for i in range(17):
        t = -1 + 2 * i / 16
        w = B * max(.02, (1 - abs(t) ** 2.6))
        sh = .28 * t * t
        prof = [(w * sin(rad(a)), -H * cos(rad(a)) * (1 - .25 * abs(t) ** 3)) for a in range(-90, 91, 15)]
        rows_.append([(x + t * L / 2, y + u, z + H + v + sh) for u, v in prof] + [(x + t * L / 2, y + w * .5, z + H + sh + .16), (x + t * L / 2, y, z + H + sh + .24), (x + t * L / 2, y - w * .5, z + H + sh + .16)])
    n_, pts_, fs = len(rows_[0]), [v for r in rows_ for v in r], []
    for a in range(16):
        fs += [(a * n_ + i, a * n_ + (i + 1) % n_, a * n_ + n_ + (i + 1) % n_, a * n_ + n_ + i) for i in range(n_)]
    fs += [tuple(range(n_)), tuple(range(len(pts_) - n_, len(pts_)))]
    o = shape("lb", pts_, fs, boat_white)
    o.data.materials.append(tarp)
    for f in o.data.polygons:
        if min(pts_[v][2] for v in f.vertices) >= z + H - .002:
            f.material_index = 1
    parts = [o]
    s = 1 if y > 0 else -1
    for dx in (-2.5, 2.5):
        parts.append(pipe("dv", [(x + dx, y - s * 1.45, z - .55), (x + dx, y - s * 1.45, z + 1.6), (x + dx, y - s * 1.25, z + 2.35), (x + dx, y - s * .6, z + 2.7), (x + dx, y, z + 2.62)], .085, boat_white, around=10))
        parts.append(cylinder("df", (x + dx, y, z + 1.95), .045, 1.3, rope, sides=8))
        parts.append(box("ch", (x + dx * .7, y, z - .22), (.25, 1.5, .55), gear_grey, bevel=.04))
    return parts
for i, (x, s) in enumerate(((3.6, -1), (3.6, 1))):
    join("Lifeboat %s" % ("left" if s < 0 else "right"), lifeboat(x, s * 5.35, BZ + 3.05))

# ---- forecastle and poop
fz = lambda x: deck(x) + UP + .08
join("Windlass", [box("w1", (-42.6, 0, fz(-42.6) + .15), (1.7, 3.4, .3), gear_grey, bevel=.04), cylinder("w2", (-42.6, 0, fz(-42.6) + .85), .30, 3.6, gear_grey, axis="Y", sides=24, bevel=.03)] + [cylinder("w3", (-42.6, y, fz(-42.6) + .85), .62, .34, deck_iron, axis="Y", sides=28, bevel=.06) for y in (-.95, .95)] + [cylinder("w4", (-42.6, y, fz(-42.6) + .85), .34, .55, gear_grey, axis="Y", sides=24, bevel=.08) for y in (-1.95, 1.95)])
boll = []
for x, y in ((-45.2, 1.7), (-39.0, 3.9), (40.2, 4.2), (45.6, 2.4)):
    for s in (-1, 1):
        boll += [box("bb", (x, s * y, fz(x) + .06), (1.1, .42, .12), gear_grey, bevel=.03)] + [lathe("bo", (x + d, s * y, fz(x) + .1), [(0, 0), (.15, 0), (.13, .45), (.19, .50), (.19, .60), (0, .64)], gear_grey, sides=18) for d in (-.32, .32)]
join("Bollards", boll)
for s, w in ((-1, "left"), (1, "right")):
    x = -45.6
    y = lambda z, x=x: s * (half(x, min(z, 3.4)) * (1 + .05 * max(0, z - 3.4) * step(-30, -46, x)) + .12)
    a = [ring("hp", (x, y(5.2), 5.2), .42, .13, gear_grey, axis="Y", sides=28, around=10), cylinder("as", (x + .05, y(4.4) + s * .22, 4.35), .13, 1.8, deck_iron, sides=16, bevel=.03)]
    a += [slab("af", [(-.95, .55), (-.78, .10), (-.30, -.25), (.30, -.25), (.78, .10), (.95, .55), (.55, .32), (.25, .12), (-.25, .12), (-.55, .32)], .34, deck_iron, at=(x + .05, y(3.5) + s * .28, 3.45), axis="-Y", bevel=.05)]
    a += [ring("al", (x + .05, y(5.2) + s * .1, 5.15), .16, .05, deck_iron, axis="X", sides=16, around=6)]
    join("Anchor " + w, a)
chain = []
for s in (-1, 1):
    for i in range(12):
        c = ring("cl", (-42.9 - .24 * i, s * (.95 + .03 * i), fz(-43) + .30 + .05 * max(0, 4 - i)), .13, .035, deck_iron, sides=12, around=5)
        c.scale = (1.35, .9, 1)
        c.rotation_euler = (rad(90 * (i % 2)), 0, 0)
        chain.append(c)
join("Anchor chains", chain)
weathered(grid_box("Poop house", (43.0, 0, deck(43) + UP + 1.1), (5.0, 5.0, 2.2), .55), C)
box("Poop house roof", (43.0, 0, deck(43) + UP + 2.27), (5.8, 6.0, .14), planks, bevel=.03)
join("Poop gear", [cylinder("pg1", (46.6, 0, deck(46.6) + UP + .55), .34, .7, gear_grey, axis="X", sides=24, bevel=.04), ring("pg2", (46.05, 0, deck(46.6) + UP + 1.15), .62, .05, wood, axis="X", sides=32, around=8), box("pg3", (46.4, 0, deck(46.6) + UP + .75), (.35, .35, 1.4), gear_grey, bevel=.04)] + [cylinder("ps", (46.05, 0, deck(46.6) + UP + 1.15), .04, 1.2, wood, axis=a, sides=8) for a in ("Y", "Z")])
join("Staffs", [cylinder("js", (-49.4, 0, fz(-49.4) + 1.6), .06, 3.2, mast_buff, sides=12, top=.03), cylinder("es", (48.7, 0, fz(48.7) + 1.8), .06, 3.8, mast_buff, sides=12, top=.03)])
ports("Poop ports", [(x, s * 2.52, deck(43) + UP + 1.4, "-Y" if s < 0 else "Y") for s in (-1, 1) for x in (41.4, 43.0, 44.6)] + [(40.48, y, deck(43) + UP + 1.4, "-X") for y in (-1.4, 1.4)], (1, 4))
hp = []
for s in (-1, 1):
    for x in [-46 + 2.0 * i for i in range(5)] + [-8.4 + 2.3 * i for i in range(9)] + [39.6 + 1.9 * i for i in range(4)]:
        z = deck(x) + 1.25
        b0 = half(x, min(z, 3.4)) * (1 + (.05 * (z - 3.4) * step(-30, -46, x) if z > 3.4 and x < -30 else 0))
        b1 = half(x + .2, min(z, 3.4)) * (1 + (.05 * (z - 3.4) * step(-30, -46, x) if z > 3.4 and x < -30 else 0))
        c = cylinder("hp", (0, 0, 0), .25, .12, port_lit if (int(x * 3) % 4 == 0) else port_glass, axis="Z", sides=18)
        q = ring("hr", (0, 0, .02), .29, .065, bronze if z > 4 else gear_grey, sides=20, around=6)
        d = Vector((-(b1 - b0) / .2, s, 0)).to_track_quat("Z", "Y").to_matrix().to_4x4()
        for o in (c, q):
            o.matrix_world = Matrix.Translation((x, s * (b0 + .03), z)) @ d @ o.matrix_world
            hp.append(o)
join("Hull ports", hp)

# ---- rails round the islands and the houses, ladders
rail = Bars()
def fence(line, closed=False, h=1.05):
    line = [Vector(p) for p in line]
    for p, q in zip(line, line[1:]):
        for k in (.36, .70, 1.0):
            rail.bar(p + Vector((0, 0, h * k)), q + Vector((0, 0, h * k)), .030 if k < 1 else .042, 5)
    for p in line:
        for k0, k1 in ((0, .36), (.36, .70), (.70, 1.0)):
            rail.bar(p + Vector((0, 0, h * k0)), p + Vector((0, 0, h * k1)), .036, 5)
def along(x0, x1, s, up=UP, inset=.35, gap=1.5):
    m = max(1, round((x1 - x0) / gap))
    out = []
    for i in range(m + 1):
        x = x0 + (x1 - x0) * i / m
        z = topline(x) if up is None else deck(x) + up
        out.append((x, s * max(.05, half(x, 3.4) * (1 + (.09 * step(-30, -46, x) if x < -30 else 0)) - inset), z))
    return out
for s in (-1, 1):
    fence(along(-48.6, -37.2, s, None, .11))
    fence(along(-9.2, 12.2, s, None, .11))
    fence(along(38.7, 48.3, s, None, .11))
    fence([(x, s * 6.4, BZ + 2.55) for x in [-8.9, -7.4, -5.9, -4.4, -2.9, -1.4]])
    fence([(x, s * 6.4, BZ + 2.55) for x in [8.0, 9.6, 11.2, 11.8]])
    fence([(x, s * 4.1, BZ + 7.56) for x in [-7.4, -6.0, -4.6, -3.2, -2.1]], h=.9)
fence([(11.8, -6.4 + 1.6 * i, BZ + 2.55) for i in range(9)])
fence([(-7.4, -4.1 + 1.64 * i, BZ + 7.56) for i in range(6)], h=.9)
fence([(-36.8, -5.4 + 1.8 * i, deck(-36.8) + UP) for i in range(7)])
fence([(38.4, -5.4 + 1.8 * i, deck(38.4) + UP) for i in range(7)])
rail.build("Railings", boat_white)
lad = Bars()
def ladder(a, b, w=.75, steps=8):
    a, b = Vector(a), Vector(b)
    side = Vector((0, w / 2, 0))
    for s in (-1, 1):
        lad.bar(a + side * s, b + side * s, .06, 6)
    for i in range(steps):
        t = (i + .6) / steps
        lad.bar(a.lerp(b, t) - side, a.lerp(b, t) + side, .045, 5)
for s in (-1, 1):
    ladder((-34.6, s * 5.1, deck(-35)), (-36.4, s * 5.1, deck(-36) + UP), .8)
    ladder((-11.8, s * 5.4, deck(-11)), (-10.1, s * 5.4, deck(-10) + UP), .8)
    ladder((15.0, s * 5.4, deck(14)), (13.2, s * 5.4, deck(13) + UP), .8)
    ladder((36.2, s * 4.6, deck(37)), (37.9, s * 4.6, deck(38) + UP), .8)
    ladder((1.8, s * 5.6, BZ + 2.55), (.3, s * 5.6, BZ + 5.0), .8)
lad.build("Ladders", gear_grey)

# ---- under water: screw, rudder, bilge keels
px, pz = 43.7, -3.3
join("Screw", [lathe("sh", (px + .55, 0, pz), [(0, 0), (.22, .10), (.42, .45), (.45, .8), (.42, 1.25), (0, 1.25)], bronze, axis="-X", sides=32)] + [m for i in range(4) for m in [shape("sb", [Vector((px + (.30 * u * (1 if v else 1)) * (1 - .3 * r / 2.3) + d, .0, pz)) + Matrix.Rotation(rad(90 * i + 45), 3, "X") @ Vector((0, u * w, r)) for d in (-.04, .04) for r, w in ((.30, .22), (.8, .52), (1.3, .72), (1.75, .74), (2.1, .55), (2.32, .18)) for u, v in ((-1, 0), (-.5, 0), (0, 0), (.5, 0), (1, 0))],
     [(o + a * 5 + k, o + a * 5 + k + 1, o + a * 5 + k + 6, o + a * 5 + k + 5) for o in (0, 30) for a in range(5) for k in range(4)] + [(e[k], e[(k + 1) % len(e)], e[(k + 1) % len(e)] + 30, e[k] + 30) for e in [[0, 1, 2, 3, 4, 9, 14, 19, 24, 29, 28, 27, 26, 25, 20, 15, 10, 5]] for k in range(18)], bronze)]])
def antifoul(p):
    return mix(mix((.120, .022, .012), (.070, .018, .012), .5 + noise.noise(p * .8)), RUST, clamp((noise.noise(p * .9 + Vector((4, 4, 4))) - .05) * 2.4))
rud = grid_box("Rudder", (46.2, 0, -2.75), (2.3, .34, 5.0), .5, .10)
paint(rud, plating, antifoul)
paint(join("Stern frame", [grid_box("sf1", (44.6, 0, -5.72), (5.4, .55, .42), .5, .08), grid_box("sf2", (44.95, 0, -.4), (.34, .34, 1.6), .5, .05), grid_box("sf3", (42.3, 0, -3.3), (1.3, .8, 1.0), .4, .12)]), plating, antifoul)
join("Rudder irons", [box("ri", (45.7, 0, z), (1.5, .44, .16), deck_iron, bevel=.03) for z in (-4.6, -3.2, -1.8)])
bk = Bars()
for s in (-1, 1):
    q = [(-18 + 3.0 * i, s * (half(-18 + 3.0 * i, -4.9) + .25), -5.15) for i in range(13)]
    for a, b_ in zip(q, q[1:]):
        bk.bar(a, b_, .20, 6)
bk.build("Bilge keels", deck_iron)
# a rubbing strake and a bilge line of half-round bar: they also draw the sheer of the hull in the blueprint
belt = Bars()
for s in (-1, 1):
    for level, size in ((2.12, .17), (.34, .11)):
        q = []
        for i in range(97):
            x0, x1 = ends(level)
            x = x0 + .25 + (x1 - x0 - .5) * i / 96
            q.append((x, s * (half(x, level) + .06), level))
        for a, b_ in zip(q, q[1:]):
            belt.bar(a, b_, size, 6)
belt.build("Rubbing strakes", gear_grey)
finish("ship")
