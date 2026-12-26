"""A television set of the middle 1950s, 21-inch table model on slim legs. Unit: 100 mm.
Cabinet 640 wide, 500 high, 430 deep; visible tube 420 x 340 mm with a 70-degree cone; legs 230 mm; rod aerial on top.
The inside is there too (cone, neck, coils, valves, transformer), because the show takes the set apart."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise


# ---------------------------------------------------------------- helpers
def turned(name, at, section, mat, axis="Z", sides=96, flutes=0, deep=0.0):
    """A hoop: its section (radius, height[, grip]) is a closed loop. flutes: grooves for the fingers where grip = 1."""
    rings = [[((s[0] - (deep * (.5 - .5 * math.cos(flutes * 2 * math.pi * i / sides)) if len(s) > 2 else 0)) * math.cos(2 * math.pi * i / sides),
               (s[0] - (deep * (.5 - .5 * math.cos(flutes * 2 * math.pi * i / sides)) if len(s) > 2 else 0)) * math.sin(2 * math.pi * i / sides), s[1])
              for i in range(sides)] for s in section]
    return turn(loft(name, rings, mat, True, at), *AXES[axis])


class Bits:
    """Many small solids as one part, without a thousand slow calls."""
    def __init__(self):
        self.p, self.f = [], []

    def add(self, pts, faces):
        n = len(self.p)
        self.p += [tuple(p) for p in pts]
        self.f += [tuple(i + n for i in f) for f in faces]

    def block(self, at, size):
        x, y, z = at
        a, b, c = (s / 2 for s in size)
        self.add([(x + i * a, y + j * b, z + k * c) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)],
                 [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])

    def rod(self, a, b, r, sides=12, r2=None, soft=0.0, half=None):
        """From a to b; soft rounds the end at b; half = angle: only half a disc, for a slotted screw."""
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        u = d.orthogonal().normalized() if abs(d.x) > .9 else d.cross(Vector((1, 0, 0))).normalized()
        w, r2 = d.cross(u), r if r2 is None else r2
        span, turn0 = (math.pi, half) if half is not None else (2 * math.pi, 0)
        k = sides + 1 if half is not None else sides
        ring = lambda c, q: [c + (u * math.cos(turn0 + span * i / sides) + w * math.sin(turn0 + span * i / sides)) * q for i in range(k)]
        rows = [ring(a, r)] + ([ring(b - d * soft, r2), ring(b, r2 - soft)] if soft else [ring(b, r2)])
        pts = [p for q in rows for p in q]
        faces = [tuple(range(k)), tuple(range(len(pts) - k, len(pts)))]
        for m in range(len(rows) - 1):
            faces += [(m * k + i, m * k + (i + 1) % k, m * k + k + (i + 1) % k, m * k + k + i) for i in range(k)]
        self.add(pts, faces)

    def screw(self, at, out, r, angle=.5):
        """A slotted head: a disc and two half discs on it."""
        at, out = Vector(at), Vector(out)
        u = out.orthogonal().normalized() if abs(out.x) > .9 else out.cross(Vector((1, 0, 0))).normalized()
        side = u * -math.sin(angle) + out.cross(u) * math.cos(angle)
        self.rod(at - out * r * .3, at + out * r * .25, r, 20)
        for s, h in ((1, angle), (-1, angle + math.pi)):
            self.rod(at + side * s * r * .12 + out * r * .2, at + side * s * r * .12 + out * r * .5, r * .86, 12, half=h, soft=r * .12)

    def part(self, name, mat):
        return shape(name, self.p, self.f, mat)


def painted(name, metal=0.0, rough=.5):
    """A material whose colour comes from the corners of the mesh."""
    m = material(name, (1, 1, 1), metal, rough)
    t = m.node_tree
    a = t.nodes.new("ShaderNodeVertexColor")
    a.layer_name = "Colour"
    t.links.new(a.outputs["Color"], next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


def paint(o, colour):
    """colour(point) gives linear red, green, blue."""
    c = o.data.color_attributes.new("Colour", "FLOAT_COLOR", "POINT")
    for v, d in zip(o.data.vertices, c.data):
        d.color = (*colour(v.co), 1)
    return o


def grain(across, along, dark=(.030, .009, .004), light=(.25, .085, .026)):
    """Walnut: long streaks. across / along = how fast the colour changes over x, y, z."""
    def f(p):
        q = Vector((p.x * along[0], p.y * along[1], p.z * along[2]))
        wave, s = noise.noise(q * .5 + Vector((3, 7, 1))) * .75, q.x + q.y + q.z
        t = p.x * across[0] + p.y * across[1] + p.z * across[2] + wave
        v = .52 + .16 * math.sin(t * 7.3 + 2 * noise.noise(Vector((t * 1.5, s, 9)))) + .45 * noise.noise(Vector((t * 8, s * .8, 2))) + .40 * noise.noise(Vector((t * 21, s * 1.5, 5)))
        v = min(max(v, 0), 1) ** 1.3
        return tuple(a + (b - a) * v for a, b in zip(dark, light))
    return f


def crisp(sharp=35):
    """Before finish(): large flat faces keep their own direction, so that only the bevels look round."""
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(sharp))
        m = o.modifiers.new("weights", "WEIGHTED_NORMAL")
        m.keep_sharp, m.weight = True, 60
        bpy.ops.object.modifier_apply(modifier=m.name)


# ---------------------------------------------------------------- materials
walnut = painted("walnut", rough=.24)
champagne = material("champagne metal", (.80, .60, .34), 1, .30)
mask = material("mask", (.045, .032, .024), 0, .45)
board = material("hardboard", (.060, .030, .015), 0, .60)
threads = material("speaker cloth", (.46, .33, .17), .15, .6)
tube_glass = material("tube glass", (.10, .13, .13), 0, .10)
screen = material("screen", (.045, .080, .082), 0, .07, glow=.60)  # the plugin shows the live clip on this one

# ---------------------------------------------------------------- cabinet: one closed shell, the grain runs round it
W, H, R = 3.2, 2.5, 9.0
rows = [(.05, 2.15), (.0, 2.10)] + [(.0, 2.10 - 4.04 * i / 84) for i in range(1, 85)]
rows += [(.02, -2.03), (.06, -2.10), (.12, -2.14), (.19, -2.14), (.25, -2.10), (.29, -2.02), (.30, -1.92), (.30, -1.60), (.20, -1.50), (.20, 2.15)]
paint(loft("Cabinet", [oval(0, 0, W - a, H - a, y, R, 144) for a, y in rows], walnut, True), grain((0, 1, 0), (.55, .2, .55)))

# ---------------------------------------------------------------- front: plate, tube, controls
TX, TZ, TW, TH = -.72, 0, 2.02, 1.72
plate = [(p[0], p[2]) for p in oval(0, 0, W - .31, H - .31, 0, R, 96)]
hole = [(p[0], p[2]) for p in oval(TX, TZ, TW - .03, TH - .03, 0, 4.2, 96)]
slab("Front plate", plate, .12, mask, (0, -1.72, 0), holes=(hole,))
fr = [(.21, -1.78), (.21, -1.86)] + [(.075 + .135 * math.cos(t), -1.87 - .135 * math.sin(t)) for t in [math.pi * i / 12 for i in range(13)]] + [(-.07, -1.80), (-.07, -1.70), (.02, -1.66)]
loft("Tube surround", [oval(TX, TZ, TW + a, TH + a, y, 4.6, 176) for a, y in fr], champagne, True)

lines, wide, pts, faces = 128, 28, [], []
for i in range(lines + 1):  # the face is laid out in lines, as the beam draws them
    v = max(-.9995, min(.9995, -math.cos(math.pi * i / lines) * .35 + (2 * i / lines - 1) * .65))
    half = (1 - abs(v) ** 4.2) ** (1 / 4.2)
    for k in range(wide + 1):
        u = half * math.sin(math.pi / 2 * (2 * k / wide - 1))
        d = min((u * u + v * v) / 1.5, 1)
        edge = max(abs(u) ** 4.2 + abs(v) ** 4.2, 0)
        pts.append((TX + TW * u, -2.13 + .26 * d + .06 * edge ** 3, TZ + TH * v))
m = wide + 1
faces = [(i * m + k, i * m + k + 1, i * m + m + k + 1, i * m + m + k) for i in range(lines) for k in range(wide)]
border = [k for k in range(m)] + [i * m + wide for i in range(1, lines + 1)] + [lines * m + k for k in range(wide - 1, -1, -1)] + [i * m for i in range(lines - 1, 0, -1)]
n0 = len(pts)
pts += [(TX + (pts[k][0] - TX) * .97, -1.60, TZ + (pts[k][2] - TZ) * .97) for k in border]
faces += [(border[k], border[(k + 1) % len(border)], n0 + (k + 1) % len(border), n0 + k) for k in range(len(border))] + [tuple(range(n0, len(pts)))]
tube = shape("Picture tube", pts, faces, screen)
tube.data.materials.append(tube_glass)  # only the front skin is the screen: a closed solid would face nowhere
for q in tube.data.polygons:
    q.material_index = 1 if max(q.vertices) >= n0 else 0
cone = [(1.0, -1.51, 4.0), (.96, -1.35, 3.8), (.80, -.95, 3.2), (.62, -.45, 2.6), (.42, .05, 2.2), (.24, .45, 2.0), (.13, .66, 2.0)]
loft("Tube cone", [oval(TX, TZ, max((TW - .11) * q, .155), max((TH - .11) * q, .155), y, e, 96) for q, y, e in cone], material("graphite", (.05, .052, .058), .3, .5))
lathe("Tube neck", (TX, .60, TZ), [(0, 0), (.145, 0), (.145, 1.55), (.10, 1.62), (.10, 1.70), (0, 1.70)], glass, axis="Y", sides=40)
turned("Tube socket", (TX, 2.17, TZ), [(.05, 0), (.19, 0), (.19, .22), (.15, .26), (.05, .26)], bakelite, "Y", 40)
turned("Deflection coils", (TX, .42, TZ), [(.20, .02), (.44, 0), (.50, .06), (.42, .20), (.34, .40), (.38, .50), (.34, .56), (.18, .56)], copper, "Y", 72, 24, .02)
ring("Coil clamp", (TX, .86, TZ), .35, .035, steel, axis="Y", sides=48)

CX = 2.22
box("Control panel", (CX, -1.83, 0), (1.06, .10, 3.90), champagne, bevel=.045, segments=3)
box("Control inlay", (CX, -1.885, .93), (.90, .03, 1.86), mask, bevel=.012)


def knob(name, z, r):
    turned(name + " skirt", (CX, -1.90, z), [(.05, 0), (r, 0), (r, .05), (r * .93, .09), (.05, .09)], bakelite, "-Y", 72)
    turned(name, (CX, -1.98, z), [(.04, 0), (r * .80, 0, 1), (r * .80, .03, 1), (r * .76, .30, 1), (r * .70, .35), (r * .62, .36), (r * .56, .32), (.04, .32)], champagne, "-Y", 192, 32, .028)
    lathe(name + " cap", (CX, -2.28, z), [(0, 0), (r * .54, 0), (r * .52, .035), (r * .30, .05), (0, .055)], brass, axis="-Y", sides=48)


knob("Channel knob", 1.32, .40)
knob("Volume knob", .40, .34)
marks = Bits()
for i in range(12):
    a = math.radians(90 - 30 * i)
    marks.block((CX + .435 * math.cos(a), -1.904, 1.32 + .435 * math.sin(a)), (.022, .02, .022))
for i in range(11):
    a = math.radians(225 - 27 * i)
    marks.rod((CX + .375 * math.cos(a), -1.904, .40 + .375 * math.sin(a)), (CX + (.41 + .02 * (i % 5 == 0)) * math.cos(a), -1.904, .40 + (.41 + .02 * (i % 5 == 0)) * math.sin(a)), .010, 6)
join("Scale marks", [marks.part("dots", cream), words("w1", "CHANNEL", (CX, -1.905, 1.795), .125, cream), words("w2", "VOLUME", (CX, -1.905, -.055), .115, cream)]
     + [box("point1", (CX, -2.0, 1.32 + .355), (.03, .03, .055), cream), box("point2", (CX, -2.0, .40 + .30), (.03, .03, .05), cream)])
lathe("Pilot lamp", (CX, -1.88, -.27), [(0, 0), (.075, 0), (.075, .02), (.05, .055), (0, .065)], material("pilot", (1, .16, .05), 0, .25, glow=1.6), axis="-Y", sides=32)
ring("Pilot ring", (CX, -1.885, -.27), .082, .016, chrome, axis="-Y", sides=40)

# the loudspeaker cloth is woven: threads over and under each other
SZ, SW, SH, cl = -1.16, .84, 1.36, Bits()
box("Speaker board", (CX, -1.885, SZ), (SW + .02, .03, SH + .02), mask)


def thread(points, r):
    ring_ = lambda p, along: [(p[0] + r * a * (0 if along else 1), p[1] + r * .7 * b_, p[2] + r * a * (1 if along else 0)) for a, b_ in ((-1, 0), (0, -1), (1, 0), (0, 1))]
    rows_ = [ring_(p, points[0][2] == points[-1][2]) for p in points]
    cl.add([q for r_ in rows_ for q in r_], [(0, 1, 2, 3), tuple(range(4 * len(rows_) - 4, 4 * len(rows_)))]
           + [(4 * m + i, 4 * m + (i + 1) % 4, 4 * m + 4 + (i + 1) % 4, 4 * m + 4 + i) for m in range(len(rows_) - 1) for i in range(4)])


nx, nz = 20, 32
for i in range(nx):
    x = CX - SW / 2 + SW * (i + .5) / nx
    thread([(x, -1.918 + .010 * math.cos(math.pi * (k + i)), SZ - SH / 2 + SH * (k + .5) / nz) for k in range(nz)], .015)
for k in range(nz):
    z = SZ - SH / 2 + SH * (k + .5) / nz
    thread([(CX - SW / 2 + SW * (i + .5) / nx, -1.918 - .010 * math.cos(math.pi * (k + i)), z) for i in range(nx)], .015)
cl.part("Speaker cloth", threads)
loft("Speaker frame", [oval(CX, SZ, SW / 2 + a, SH / 2 + a, y, 14, 96) for a, y in ((-.01, -1.87), (-.01, -1.93), (.015, -1.955), (.045, -1.95), (.055, -1.92), (.055, -1.87))], brass, True)

# ---------------------------------------------------------------- back: hardboard with vents, cup over the neck
slots = []
for sx, sz, m, wide in [(-1.95, 1.55, 6, .62), (1.95, 1.55, 6, .62), (.55, 1.62, 5, .50), (-1.95, -1.40, 6, .80), (1.95, -1.40, 6, .80)]:
    for i in range(m):
        z = sz + (i - (m - 1) / 2) * .17
        slots.append([(sx + s * (wide / 2 - .04) + .04 * math.cos(a) * 1, z + .04 * math.sin(a)) for s, a0 in ((1, -90), (-1, 90)) for a in [math.radians(a0 + 30 * k) for k in range(7)]])
neckhole = [(-TX + .52 * math.cos(2 * math.pi * i / 64), .52 * math.sin(2 * math.pi * i / 64)) for i in range(64)]
back = slab("Back cover", [(p[0], p[2]) for p in oval(0, 0, W - .21, H - .21, 0, R, 96)], .06, board, (0, 2.06, 0), holes=[neckhole] + slots)
turn(back, 90, 0, 180)
turned("Neck cup", (TX, 2.02, TZ), [(.50, 0), (.64, 0), (.64, .10), (.55, .12), (.42, .55), (.36, .60), (.04, .62), (.04, .58), (.34, .56), (.38, .53), (.50, .08)], board, "Y", 72)
rim = Bits()
for x, z in [(-2.75, 2.05), (0, 2.2), (2.75, 2.05), (-2.9, 0), (2.9, 0), (-2.75, -2.05), (0, -2.2), (2.75, -2.05)]:
    rim.screw((x, 2.10, z), (0, 1, 0), .075, x + z)
rim.part("Back screws", steel)
box("Aerial board", (.95, 2.115, .55), (.62, .05, .30), bakelite, bevel=.015)
ae = Bits()
for x in (.78, 1.12):
    ae.screw((x, 2.15, .55), (0, 1, 0), .07, .3)
ae.part("Aerial terminals", brass)
tag = Bits()
tag.block((1.75, 2.10, -.25), (.95, .03, .62))
tag.part("Rating plate", steel)
lab = join("Rating text", [turn(words("t%d" % i, t, (1.75, 2.12, z), s, black), 90, 0, 180) for i, (t, z, s) in enumerate([("CAUTION", -.09, .15), ("HIGH VOLTAGE", -.25, .105), ("117 V  60 CYCLES", -.40, .085)])])
hank = [((.42 + .03 * math.sin(a * .7)) * math.cos(a), 2.24 + .03 * a / 6.283, -1.38 + (.52 + .04 * math.cos(a * .6)) * math.sin(a)) for a in [2 * math.pi * i / 16 for i in range(4, 56)]]
pipe("Mains lead", [(.62, 2.0, -.62), (.62, 2.2, -.62), (.45, 2.24, -.72)] + hank + [(.62, 2.36, -1.25), (.80, 2.33, -1.62)], .042, rubber, around=10)
lathe("Lead grommet", (.62, 2.08, -.62), [(0, 0), (.12, 0), (.12, .05), (.07, .10), (0, .10)], rubber, axis="Y", sides=32)
pins = Bits()
pins.block((.76, 2.34, -2.02), (.02, .06, .20))
pins.block((.88, 2.34, -2.02), (.02, .06, .20))
join("Mains plug", [box("grip", (.82, 2.34, -1.78), (.26, .15, .30), bakelite, bevel=.05, segments=3), pins.part("pins", brass)])
ring("Lead tie", (0, 2.30, -.86), .11, .025, rubber, axis="X", sides=32)

# ---------------------------------------------------------------- inside: chassis with valves and transformer
box("Chassis", (1.0, .55, -1.78), (3.6, 2.0, .36), steel, bevel=.03)
bulbs, bases, hot = [], [], Bits()
for i, (x, y, s) in enumerate([(-.45, .95, 1), (.05, 1.25, 1), (.55, .95, .9), (1.05, 1.25, 1.1), (1.05, .60, .9), (.30, .35, .8)]):
    bulbs.append(lathe("v%d" % i, (x, y, -1.52), [(0, 0), (.13 * s, 0), (.145 * s, .06), (.145 * s, .55 * s), (.10 * s, .66 * s), (.03 * s, .70 * s), (0, .76 * s)], glass, sides=32))
    bases.append(lathe("s%d" % i, (x, y, -1.60), [(0, 0), (.19, 0), (.19, .06), (.15, .10), (0, .10)], bakelite, sides=32))
    hot.rod((x, y, -1.48), (x, y, -1.48 + .42 * s), .05, 10)
join("Valves", bulbs)
join("Valve sockets", bases)
hot.part("Glowing heaters", lamp)
join("Transformer", [box("core", (2.15, .75, -1.25), (.80, .62, .70), iron, bevel=.03), box("coil", (2.15, .75, -1.25), (.52, .92, .46), copper, bevel=.10, segments=3)])
lathe("Loudspeaker", (CX, -1.72, SZ), [(0, 0), (.42, 0), (.42, .04), (.18, .42), (.26, .42), (.26, .68), (0, .68)], iron, axis="Y", sides=48)
pipe("High voltage lead", [(1.3, .4, -1.5), (1.35, .3, -.6), (.9, .0, .3), (.35, -.25, .62), (.05, -.38, .80)], .035, red, around=8)

# ---------------------------------------------------------------- aerial and legs
lathe("Aerial base", (0, .25, H - .01), [(0, 0), (.50, 0), (.50, .05), (.46, .13), (.36, .24), (.20, .31), (0, .33)], bakelite, sides=64)
rods, sock = Bits(), Bits()
for s in (-1, 1):
    d = Vector((s * .66, 0, .75)).normalized()
    o = Vector((s * .16, .25, H + .22))
    sock.rod(o, o + d * .28, .085, 32, .065, soft=.015)
    for a, e, r in ((.2, 1.15, .045), (1.10, 1.95, .033), (1.90, 2.65, .022)):
        rods.rod(o + d * a, o + d * e, r, 32, soft=.008)
    ball("tip%d" % s, o + d * 2.70, .065, chrome, sides=32)
join("Aerial tips", [bpy.data.objects["tip-1"], bpy.data.objects["tip1"]])
rods.part("Aerial rods", chrome)
sock.part("Aerial joints", brass)
for i, (x, y) in enumerate([(-2.45, -1.45), (2.45, -1.45), (-2.45, 1.45), (2.45, 1.45)]):
    lean = Vector((math.copysign(.50, x), math.copysign(.36, y), -2.30))
    top = Vector((x, y, -H - .02))
    side_ = lambda q, r: [tuple(top + lean * q + Vector((r * math.cos(2 * math.pi * k / 40), r * math.sin(2 * math.pi * k / 40), 0))) for k in range(40)]
    paint(loft("Leg %d" % (i + 1), [side_(q / 14 * .86, .19 - .085 * q / 14) for q in range(15)], walnut), grain((1.2, .5, 0), (.2, .2, .5)))
    loft("Ferrule %d" % (i + 1), [side_(q, r) for q, r in ((.85, .118), (.862, .122), (.985, .095), (1.0, .085))], brass)
    box("Leg plate %d" % (i + 1), (x, y, -H - .015), (.62, .62, .07), steel, bevel=.02)
crisp()
finish("television")
