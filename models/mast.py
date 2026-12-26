"""A medium-wave mast radiator: a quarter wave for 1600 kHz (wavelength 187 m) is 47 m, here 46 m, with a three-sided
lattice of 2.6 m; 1 unit = 1 m. It stands on one ceramic insulator. Guys in threes, 120 degrees apart, cut up by egg
insulators; the wires and eggs are drawn thicker than life so that they can be seen. The earth mat, 24 of the usual 120 copper radials,
is shown bare, without the field it lies under."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise

red_paint = material("red paint", (.30, .022, .007), .1, .45)
white_paint = material("white paint", (.36, .36, .34), .1, .45)
galvanised = material("galvanised", (.42, .44, .46), .85, .42)
porcelain = material("brown porcelain", (.105, .030, .012), 0, .16)
egg_glaze = material("white porcelain", (.66, .66, .62), 0, .2)
concrete = material("concrete", (.13, .125, .11), 0, .9)
brick = material("rendered wall", (.22, .18, .125), 0, .85)
slate = material("slate", (.055, .062, .075), 0, .6)
door_green = material("door green", (.030, .075, .045), 0, .45)
beacon = material("beacon", (1.0, .05, .02), 0, .3, glow=3.0)
window_light = material("window light", (1.0, .66, .28), 0, .5, glow=.9)
sign_yellow = material("sign yellow", (.66, .40, .02), 0, .5)


def painted(name, metal, rough):
    """A material that takes its colour from the corners of the mesh."""
    m = material(name, (1, 1, 1), metal, rough)
    n = m.node_tree.nodes.new("ShaderNodeVertexColor")
    n.layer_name = "Col"
    m.node_tree.links.new(n.outputs["Color"], next(b for b in m.node_tree.nodes if b.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


class Bars:
    """Many bars in one mesh. Their ends run to a point in the joint, so bars that share a joint are one piece."""
    def __init__(self):
        self.p, self.f = [], []

    def bar(self, a, b, r, sides=6, blunt=True):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        u = d.orthogonal().normalized()
        w = d.cross(u)
        n = len(self.p)
        self.p.append(a)
        for q in (a, b):
            self.p += [q + r * (math.cos(2 * math.pi * i / sides) * u + math.sin(2 * math.pi * i / sides) * w) for i in range(sides)]
        self.p.append(b)
        for i in range(sides):
            j = (i + 1) % sides
            self.f += [(n, n + 1 + j, n + 1 + i), (n + 1 + i, n + 1 + j, n + 1 + sides + j, n + 1 + sides + i), (n + 1 + 2 * sides, n + 1 + sides + i, n + 1 + sides + j)]
        return self

    def build(self, name, mat):
        return shape(name, self.p, self.f, mat)


# ---- a lump of ground under the mast and the hut; the copper radials go on without it
G, CX, RIM = 0.0, -1.9, 6.4
grass = painted("ground", 0, .95)
N = 72
edge = lambda a: RIM + .55 * noise.noise((2 * math.cos(a), 2 * math.sin(a), 1)) + .3 * noise.noise((7 * math.cos(a), 7 * math.sin(a), 5))
pts = [(CX, 0, G)]
lines = [(k / 9, 0) for k in range(1, 10)] + [(1.02, -.25), (.96, -.6), (.80, -1.05), (.70, -1.5), (.46, -1.9), (.30, -2.3), (.10, -2.6)]
for k, (q, z) in enumerate(lines):
    for i in range(N):
        a = 2 * math.pi * i / N
        w = q * edge(a) * (1 if z == 0 else 1 + .16 * noise.noise((5 * math.cos(a), 5 * math.sin(a), k * .8)))
        pts.append((CX + w * math.cos(a), w * math.sin(a), z + (.05 * noise.noise((w * math.cos(a), w * math.sin(a), 3)) if z == 0 else .35 * noise.noise((4 * math.cos(a), 4 * math.sin(a), k * .9)) if k < len(lines) - 1 else 0)))
faces = [(0, 1 + i, 1 + (i + 1) % N) for i in range(N)]
for k in range(len(lines) - 1):
    a, b = 1 + N * k, 1 + N * (k + 1)
    faces += [(a + i, b + i, b + (i + 1) % N, a + (i + 1) % N) for i in range(N)]
faces.append(tuple(1 + N * (len(lines) - 1) + i for i in range(N)))


def earth(name, points, faces, at=(0, 0, 0)):
    o = shape(name, points, faces, grass, at)
    c = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for v in o.data.vertices:
        x, y, z = v.co
        t = min(1, max(0, .5 + .8 * noise.noise((x * .9, y * .9, 1)) + .5 * noise.noise((x * 3.1, y * 3.1, z * 2))))
        bare = math.hypot(x, y) < 3.0 + .8 * noise.noise((x * .7, y * .7, 9)) or abs(y + .9) < .75 and x < 0
        a, b = ((.036, .020, .010), (.080, .046, .025)) if z < -.15 else ((.10, .088, .07), (.17, .15, .12)) if bare else ((.010, .019, .004), (.030, .046, .011))
        c.data[v.index].color = (*[p + (q - p) * t for p, q in zip(a, b)], 1)
    return o


earth("Ground", pts, faces)
FAR = 14.6
rad = Bars()
for i in range(24):
    a = math.radians(15 * i + 7.5)
    rad.bar((1.7 * math.cos(a), 1.7 * math.sin(a), .10), (15.6 * math.cos(a), 15.6 * math.sin(a), .10), .05, 6)
    rad.bar((15.6 * math.cos(a), 15.6 * math.sin(a), .22), (15.6 * math.cos(a), 15.6 * math.sin(a), -1.1), .085, 6)
rad.build("Copper radials", copper)
join("Earth rings", [ring("er%d" % i, (0, 0, .10), r, .06, copper, sides=96, around=8) for i, r in enumerate((1.75, 15.6))])

# ---- pier and base insulator
loftpier = lathe("Concrete pier", (0, 0, -.3), [(0, 0), (1.35, 0), (1.35, .55), (1.25, .65), (.95, .72), (.80, 1.25), (.72, 1.32), (0, 1.32)], concrete, sides=8, bevel=.03)
lathe("Lower shoe", (0, 0, 1.0), [(0, 0), (.62, 0), (.62, .08), (.45, .12), (.40, .22), (0, .22)], galvanised, sides=40)
ribs = [(0, 0), (.36, 0)]
for i in range(7):
    w = .33 + .16 * math.sin(math.pi * (i + .5) / 7)
    ribs += [(w, .06 + .19 * i), (w + .14, .12 + .19 * i), (w + .10, .16 + .19 * i), (w - .02, .19 + .19 * i)]
lathe("Base insulator", (0, 0, 1.2), ribs + [(.34, 1.42), (0, 1.42)], porcelain, sides=48)
lathe("Upper shoe", (0, 0, 2.6), [(0, 0), (.42, 0), (.46, .10), (.62, .16), (.62, .26), (.30, .30), (.24, .46), (0, .50)], galvanised, sides=40)
join("Spark gap", [pipe("sg1", [(.55, 0, 1.12), (1.0, 0, 1.15), (1.05, 0, 1.55)], .045, copper), ball("sg2", (1.05, 0, 1.68), .16, copper, sides=20), ball("sg3", (1.05, 0, 2.08), .16, copper, sides=20), pipe("sg4", [(1.05, 0, 2.2), (1.05, 0, 2.6), (.55, 0, 2.8)], .045, copper)])

# ---- the lattice: a tapered foot and six sections, painted in turn
FOOT, TOP = 3.05, 46.0
W = 2.6 / math.sqrt(3)                                         # from the middle to a leg
leg = lambda k, r=W: (r * math.cos(math.radians(-90 + 120 * k)), r * math.sin(math.radians(-90 + 120 * k)))
def section(name, z0, z1, panels, mat, w0=W, w1=W):
    b = Bars()
    at = lambda k, i: (*leg(k, w0 + (w1 - w0) * i / panels), z0 + (z1 - z0) * i / panels)
    for i in range(panels):
        for k in range(3):
            b.bar(at(k, i), at(k, i + 1), .15, 10)
            a, c = (k, (k + 1) % 3) if i % 2 else ((k + 1) % 3, k)
            b.bar(at(a, i), at(c, i + 1), .070, 6)
    for i in range(panels + 1):
        for k in range(3):
            if w0 + (w1 - w0) * i / panels > .3:
                b.bar(at(k, i), at((k + 1) % 3, i), .070, 6)
    return b.build(name, mat)
section("Mast foot", FOOT, 7.6, 3, galvanised, .20, W)
zs = [7.6 + (TOP - 7.6) * i / 5 for i in range(6)]
for i in range(5):
    section("Mast section %d" % (i + 1), zs[i] + .07, zs[i + 1] - .07, 3, red_paint if i % 2 == 0 else white_paint)
flanges = []
for z in zs:
    for k in range(3):
        x, y = leg(k)
        flanges.append(cylinder("fl", (x, y, z), .32, .13, galvanised, sides=16, bevel=.02))
join("Flanges", flanges)
lad = Bars()                                                   # the ladder runs up inside
for z0, z1 in zip(zs, zs[1:]):
    for s in (-.2, .2):
        lad.bar((s, .30, z0 + .1), (s, .30, z1 - .1), .03, 5)
    for i in range(int((z1 - z0) / .5)):
        lad.bar((-.2, .30, z0 + .3 + .5 * i), (.2, .30, z0 + .3 + .5 * i), .022, 4)
lad.build("Ladder", galvanised)

# ---- guys: two levels to the outer anchors, one to the inner anchors
wire = material("guy wire", (.55, .58, .62), .7, .40)
levels = [(.36, FAR, .5), (.67, FAR, .7), (.96, FAR, .9)]
for g in range(3):
    a = math.radians(-90 + 120 * g)
    u = Vector((math.cos(a), math.sin(a), 0))
    for n, (share, far, sag) in enumerate(levels):
        z = TOP * share
        p0, p1 = u * (W + .28) + Vector((0, 0, z)), u * (far - .25 + .25 * n) + Vector((0, 0, 1.0 + .45 * n))
        at = lambda t: p0.lerp(p1, t) - Vector((0, 0, sag * 4 * t * (1 - t)))
        cuts = [0] + [(i + .9) / (3 + n + .6) for i in range(3 + n)] + [1]
        name = "Guy %d-%d" % (g + 1, n + 1)
        w, beads = Bars(), []
        for i, (t0, t1) in enumerate(zip(cuts, cuts[1:])):
            e0, e1 = (.0 if i == 0 else .008), (.0 if i == len(cuts) - 2 else .008)
            line = [at(t0 + e0 + (t1 - t0 - e0 - e1) * k / 5) for k in range(6)]
            for p, q in zip(line, line[1:]):
                w.bar(p, q, .055, 6)
            if i:
                d = (at(t0 + .01) - at(t0 - .01)).normalized()
                egg = lathe("egg", (0, 0, 0), [(0, -.46), (.13, -.44), (.25, -.34), (.31, -.17), (.22, -.05), (.22, .05), (.31, .17), (.25, .34), (.13, .44), (0, .46)], egg_glaze, sides=16)
                egg.matrix_world = Matrix.Translation(at(t0)) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
                beads.append(egg)
        w.build(name, wire)
        join(name + " eggs", beads)
        d = (p1 - at(.985)).normalized()
        tb = cylinder("tb", p1 - d * .1, .13, 1.1, galvanised, sides=12, bevel=.02)
        tb.matrix_world = Matrix.Translation(p1 - d * .1) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        tb.name = name + " turnbuckle"
        lug = box("lug", u * (W + .16) + Vector((0, 0, z)), (.34, .12, .34), galvanised, bevel=.03)
        lug.rotation_euler = (0, 0, a)
        lug.name = name + " lug"
    for what in ("lug", "turnbuckle"):
        join("%ss %d" % (what.capitalize(), g + 1), [o for o in list(bpy.context.scene.objects) if o.name.startswith("Guy %d-" % (g + 1)) and o.name.endswith(what)])
    p = u * FAR
    lump = [(0, 0, 0)] + [(q * (1.9 + .35 * noise.noise((3 * math.cos(t), 3 * math.sin(t), g + k * .4))) * math.cos(t), q * (1.9 + .35 * noise.noise((3 * math.cos(t), 3 * math.sin(t), g + k * .4))) * math.sin(t), z + (.12 * noise.noise((5 * math.cos(t), 5 * math.sin(t), k)) if z else 0)) for k, (q, z) in enumerate(((.5, 0), (1, 0), (1.02, -.25), (.80, -.8), (.40, -1.4), (.1, -1.7))) for t in [2 * math.pi * i / 28 for i in range(28)]]
    earth("Anchor ground %d" % (g + 1), lump, [(0, 1 + i, 1 + (i + 1) % 28) for i in range(28)] + [(1 + 28 * k + i, 29 + 28 * k + i, 29 + 28 * k + (i + 1) % 28, 1 + 28 * k + (i + 1) % 28) for k in range(5) for i in range(28)] + [tuple(141 + i for i in range(28))], (p.x, p.y, 0))
    block = lathe("Anchor block %d" % (g + 1), (p.x, p.y, -.2), [(0, 0), (1.05, 0), (.85, .75), (.75, .85), (0, .85)], concrete, sides=4, bevel=.05)
    block.rotation_euler = (0, 0, a + math.pi / 4)
    eye = slab("Anchor plate %d" % (g + 1), [(-.55, 0), (.45, 0), (.45, 1.45), (.10, 1.45), (-.55, .55)], .16, galvanised, at=(p.x, p.y, .6), bevel=.02, axis="-Y")
    eye.rotation_euler = (math.radians(90), 0, a)

# ---- lamps, platforms, lightning rod
lathe("Lamp foot", (0, 0, TOP + .06), [(0, 0), (1.62, 0), (1.62, .10), (.45, .12), (.34, .40), (0, .40)], galvanised, sides=24)
lathe("Top lamp", (0, 0, TOP + .45), [(0, 0), (.46, 0), (.54, .15), (.54, .75), (.40, 1.0), (0, 1.12)], beacon, sides=32)
join("Lamp cage", [ring("lc%d" % i, (0, 0, TOP + .55 + .38 * i), .60, .035, black, sides=32, around=6) for i in range(3)] + [pipe("lb%d" % i, [(0.60 * math.cos(i * math.pi / 3), 0.60 * math.sin(i * math.pi / 3), TOP + .42), (0.60 * math.cos(i * math.pi / 3), 0.60 * math.sin(i * math.pi / 3), TOP + 1.4), (0, 0, TOP + 1.75)], .03, black, around=4) for i in range(6)])
cylinder("Lightning rod", (1.2, 0, TOP + 1.4), .05, 2.7, copper, sides=8, top=.012)
for n in range(1):
    lamps = []
    for k in range(3):
        x, y = leg(k, W + .36)
        lamps.append(lathe("sl", (x, y, zs[3] + .30), [(0, 0), (.15, 0), (.19, .12), (.17, .32), (0, .42)], beacon, sides=20))
    join("Side lamps", lamps)
rail = Bars()
z = zs[4] + .15
for k in range(3):
    p, q = (*leg(k, 2.9), z), (*leg((k + 1) % 3, 2.9), z)
    for h in (.0, .55, 1.1):
        rail.bar((p[0], p[1], z + h), (q[0], q[1], z + h), .04, 5)
    for i in range(4):
        x, y = p[0] + (q[0] - p[0]) * i / 4, p[1] + (q[1] - p[1]) * i / 4
        rail.bar((x, y, z), (x, y, z + 1.1), .04, 5)
rail.build("Platform rail", galvanised)
slab("Platform", [leg(k, 2.9) for k in range(3)], .08, galvanised, at=(0, 0, z), axis="Z", holes=[[leg(k, 1.7) for k in range(3)]], bevel=.015)

# ---- the tuning hut, its feed to the mast, and the fence
HX, HY = -4.3, .6
box("Hut plinth", (HX, HY, .10), (3.9, 3.3, .36), concrete, bevel=.04)
walls = slab("Hut walls", [(-1.5, 0), (1.5, 0), (1.5, 2.3), (0, 3.25), (-1.5, 2.3)], 3.2, brick, axis="Z", bevel=.03)
walls.matrix_world = Matrix.Translation((HX, HY, .26)) @ Matrix(((0, 0, 1), (1, 0, 0), (0, 1, 0))).to_4x4()
for s in (-1, 1):
    r = box("Hut roof %s" % ("back" if s > 0 else "front"), (HX, HY + s * .88, 3.08), (3.75, 2.10, .12), slate, bevel=.02)
    r.rotation_euler = (math.radians(-32.3 * s), 0, 0)
join("Roof battens", [turn(box("b%d%d" % (s, i), (HX, HY + s * (.18 + .32 * i), 3.155 + .42 - .632 * (.05 + .32 * i)), (3.76, .05, .05), slate, bevel=.01), x=-32.3 * s) for s in (-1, 1) for i in range(5)])
box("Hut ridge", (HX, HY, 3.66), (3.8, .24, .12), slate, bevel=.03)
box("Hut door", (HX - .75, HY - 1.53, 1.26), (.95, .10, 1.95), door_green, bevel=.02)
join("Door planks", [box("dp%d" % i, (HX - .75 - .36 + .18 * i, HY - 1.585, 1.26), (.15, .03, 1.85), door_green, bevel=.01) for i in range(5)])
join("Door frame", [box("df%d" % i, (HX - .75 + x, HY - 1.55, z), s, white_paint, bevel=.01) for i, (x, z, s) in enumerate([(-.53, 1.27, (.11, .16, 2.1)), (.53, 1.27, (.11, .16, 2.1)), (0, 2.29, (1.17, .16, .11))])])
box("Hut window", (HX + .8, HY - 1.50, 1.55), (.85, .06, .80), window_light)
join("Window bars", [box("wb%d" % i, (HX + .8 + x, HY - 1.55, 1.55 + z), s, white_paint, bevel=.01) for i, (x, z, s) in enumerate([(-.45, 0, (.09, .12, .98)), (.45, 0, (.09, .12, .98)), (0, .45, (.98, .12, .09)), (0, -.45, (.98, .12, .09)), (0, 0, (.05, .09, .85)), (0, 0, (.85, .09, .05))])])
join("Danger sign", [box("ds", (HX + .02, HY - 1.54, 1.75), (.50, .04, .42), sign_yellow, bevel=.01), words("dw", "HIGH\nVOLTS", (HX + .02, HY - 1.565, 1.75), .17, black, depth=.012)])
bowl = lathe("Wall insulator", (HX + 1.62, HY, 1.95), [(0, 0), (.42, 0), (.45, .07), (.34, .16), (.24, .20), (.28, .26), (.18, .32), (.21, .38), (.10, .44), (0, .45)], porcelain, axis="X", sides=32)
pipe("Feed pipe", [(HX + 2.05, HY, 1.95), (-1.9, HY, 1.95), (-1.35, .35, 2.0), (-1.1, .1, 2.5), (-.9, 0, 2.75), (-.55, 0, 2.80)], .07, copper, around=10)
fence, posts = Bars(), []
X0, X1, Y0, Y1 = -7.3, 2.9, -2.7, 3.0
corners = [(X0, Y0), (X1, Y0), (X1, Y1), (X0, Y1)]
for (x0, y0), (x1, y1) in zip(corners, corners[1:] + corners[:1]):
    n = round(math.dist((x0, y0), (x1, y1)) / 1.45)
    for i in range(n):
        x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
        posts.append(box("fp", (x, y, .72), (.14, .14, 1.55), white_paint, bevel=.02))
        x2, y2 = x0 + (x1 - x0) * (i + 1) / n, y0 + (y1 - y0) * (i + 1) / n
        for h in (.35, .72, 1.09, 1.38):
            fence.bar((x, y, h), (x2, y2, h), .032, 5)
join("Fence posts", posts)
fence.build("Fence rails", white_paint)
finish("mast")
