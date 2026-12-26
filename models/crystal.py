"""A cluster of rock crystal on its rock, about 16 cm across and 15 cm high. Quartz: six-sided columns with fine cross
lines, ended by six slanting faces at about 52 degrees, three large and three small. Inside each stands a paler, faintly
glowing younger crystal. Some cubes of pyrite. Units are centimetres."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise
import random
random.seed(21)



def shining(name, colour, rough, glow, clear=1.0, own=.12):
    """Light of its own in a full colour; the lit surface under it stays dark, or the lamps wash the colour out."""
    m = material(name, colour, 0, rough, glow=glow, clear=clear)
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*(c * own for c in colour), 1)
    return m


TINTS = [(.10, .42, 1.0), (.22, .24, 1.0), (.52, .16, 1.0)]
# every crystal has faces of three strengths, so that its edges show from all sides
clear_ = [[shining("quartz %d %s" % (i, w), c, .06, g, clear=a) for w, g, a in (("dim", .09, .46), ("middle", .20, .56), ("bright", .38, .68))] for i, c in enumerate(TINTS)]
heart = [shining("inner crystal %d" % i, c, .35, .55) for i, c in enumerate(TINTS)]
druse = shining("small quartz", (.36, .55, .85), .10, .06, own=.28)
pyrite = material("pyrite", (.66, .50, .20), 1, .22)


def painted(name, rough):
    """A material that takes its colour from the corners of the mesh."""
    m = material(name, (1, 1, 1), 0, rough)
    n = m.node_tree.nodes.new("ShaderNodeVertexColor")
    n.layer_name = "Col"
    m.node_tree.links.new(n.outputs["Color"], next(b for b in m.node_tree.nodes if b.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


rock_m = painted("rock", .80)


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


SIZE = Vector((7.6, 5.6, 3.3))


def surface(d):
    """Where the skin of the rock lies in the direction d."""
    d = Vector(d).normalized()
    p = Vector((d.x * SIZE.x, d.y * SIZE.y, d.z * SIZE.z))
    out = Vector((d.x / SIZE.x, d.y / SIZE.y, d.z / SIZE.z)).normalized()                      # measured in the rock itself, so the lumps are round
    p += out * (1.3 * noise.noise(p * .24 + Vector((4, 1, 2))) + .75 * noise.noise(p * .62) - .55 * abs(noise.noise(p * 1.1)) + .22 * noise.noise(p * 2.3) - .14 * abs(noise.noise(p * 4.5)))
    if p.z < -2.2:                                                                       # it lies on something flat
        p.z = -2.2 + (p.z + 2.2) * .18
    return p


sides, rows = 170, 96
pts, cols, faces = [], [], []
for i in range(rows + 1):
    b = math.pi * (i / rows - .5)
    for k in range(sides if 0 < i < rows else 1):
        a = 2 * math.pi * k / sides
        d = Vector((math.cos(b) * math.cos(a), math.cos(b) * math.sin(a), math.sin(b)))
        p = surface(d)
        pts.append(p)
        g = noise.fractal(p * .55, 1, 2, 4)
        c = Vector((.014, .013, .017)).lerp(Vector((.044, .027, .017)), min(1, max(0, .45 + 1.3 * g))) * (1 + .6 * noise.noise(p * 3.5))
        vein = math.exp(-((noise.noise(p * .42 + Vector((8, 3, 1)))) / .035) ** 2)
        cols.append(c.lerp(Vector((.17, .17, .19)), .7 * vein))
def at(i, k):
    return 0 if i == 0 else len(pts) - 1 if i == rows else 1 + (i - 1) * sides + k % sides
for i in range(rows):
    for k in range(sides):
        f = list(dict.fromkeys((at(i, k), at(i, k + 1), at(i + 1, k + 1), at(i + 1, k))))
        if len(f) > 2:
            faces.append(f)
o = shape("Rock", pts, faces, rock_m)
layer = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
for d, c in zip(layer.data, cols):
    d.color = (max(0, c.x), max(0, c.y), max(0, c.z), 1)
tri = o.modifiers.new("tri", "TRIANGULATE")                                          # fewer, uneven triangles: broken stone instead of a net
dec = o.modifiers.new("fewer", "DECIMATE")
dec.ratio = .34


def quartz(name, r, tall, mat, dice, striped=True, squash=1.0):
    """One crystal standing on the origin. dice = its own random numbers, so that shell and inner crystal match."""
    rnd = random.Random(dice)
    b = bmesh.new()
    wide = [r * rnd.uniform(.86, 1.12) for _ in range(6)]
    levels = max(2, int(tall / (r * .20))) if striped else 1
    loops = []
    for i in range(levels + 1):
        t = i / levels
        s = (1 - .10 * t) * (1 + (.012 * rnd.uniform(-1, 1) if striped and 0 < i < levels else 0)) * (.80 + .20 * min(1, t * 4))
        loops.append([b.verts.new((wide[k] * s * math.cos(math.pi / 3 * k), wide[k] * s * math.sin(math.pi / 3 * k) * squash, tall * 1.25 * t)) for k in range(6)])
    for p, q in zip(loops, loops[1:]):
        for k in range(6):
            b.faces.new((p[k], p[(k + 1) % 6], q[(k + 1) % 6], q[k]))
    b.faces.new(loops[0][::-1])
    b.faces.new(loops[-1])
    slope = math.radians(51.8)
    for k in range(6):                                                                 # the six faces of the point
        a = math.pi / 3 * (k + .5) + rnd.uniform(-.05, .05)
        n = Vector((math.cos(a) * math.sin(slope), math.sin(a) * math.sin(slope), math.cos(slope)))
        lift = (rnd.uniform(-.10, .10) if k % 2 else rnd.uniform(.16, .46)) * r
        bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], dist=1e-5, plane_co=Vector((0, 0, tall + lift)), plane_no=n, clear_outer=True)
        rim = [e for e in b.edges if len(e.link_faces) == 1]
        if rim:
            bmesh.ops.edgeloop_fill(b, edges=rim)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=r * .004)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    m = bpy.data.meshes.new(name)
    b.to_mesh(m)
    b.free()
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    for k in mat if isinstance(mat, list) else [mat]:
        m.materials.append(k)
    if isinstance(mat, list):
        for f in m.polygons:
            a = int(((math.atan2(f.normal.y, f.normal.x) / math.pi * 3 + 6.5) % 6))
            f.material_index = 2 if f.normal.z > .3 and a % 2 else (0, 1, 0, 2, 0, 1)[(a + dice) % 6] if f.normal.z < .3 else 1
    return o


def stand(o, foot, way, spin):
    o.matrix_basis = Matrix.Translation(foot) @ Vector(way).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4() @ Matrix.Rotation(spin, 4, "Z")
    return o


def grown(name, foot, way, r, tall, tint, dice):
    """A clear crystal with a younger one inside, and sometimes a veil across it."""
    parts = [quartz("shell", r, tall, clear_[tint], dice, squash=random.uniform(.80, 1.0))]
    inner = quartz("inner", r * .56, tall * random.uniform(.56, .74), heart[tint], dice, striped=False)
    inner.location.z = r * .1
    parts.append(inner)
    o = whole(join(name, parts))
    return stand(o, foot, way, random.uniform(0, 1))


# the large ones, set by hand: foot (x, y), direction, radius, length, tint
BIG = [((.1, .5), (.05, .02, 1), 1.55, 11.2, 0), ((-2.0, .2), (-.36, -.06, 1), 1.22, 8.6, 1), ((2.2, .4), (.40, .05, 1), 1.28, 8.9, 0), ((.8, -1.5), (.16, -.40, 1), 1.10, 7.2, 1), ((-1.2, -1.7), (-.30, -.52, 1), .98, 5.9, 2),
       ((-.9, 2.0), (-.18, .46, 1), 1.12, 7.4, 2), ((1.9, 2.1), (.42, .50, 1), .95, 6.2, 1), ((-3.7, .9), (-.85, .20, 1), .92, 5.8, 0), ((4.1, -.5), (.92, -.22, 1), .95, 5.6, 2)]
for i, ((x, y), way, r, tall, tint) in enumerate(BIG):
    grown("Crystal %d" % (i + 1), Vector((x, y, 1.6 - .06 * (x * x + y * y))), way, r, tall, tint, 100 + i)


def scatter(count, spread, low):
    """Places on the upper side of the rock, more of them near the middle."""
    out = []
    while len(out) < count:
        a, b = random.uniform(0, 2 * math.pi), math.radians(90 - abs(random.gauss(0, spread)))
        if b > math.radians(low):
            out.append(Vector((math.cos(b) * math.cos(a), math.cos(b) * math.sin(a), math.sin(b))))
    return out


for i, d in enumerate(scatter(16, 48, 18)):
    p = surface(d)
    way = Vector((p.x / 5.2, p.y / 4.2, 1.0)) + Vector((random.uniform(-.25, .25), random.uniform(-.25, .25), 0))
    r = random.uniform(.38, .66)
    grown("Medium crystal %d" % (i + 1), p * .90, way, r, r * random.uniform(4.6, 6.8), random.choice((0, 0, 1, 1, 2)), 300 + i)
small = []
for i, d in enumerate(scatter(230, 50, 6)):
    p = surface(d)
    way = Vector((p.x / 3.6, p.y / 3.0, .75)) + Vector((random.uniform(-.5, .5), random.uniform(-.5, .5), 0))
    r = random.uniform(.13, .30)
    small.append(stand(quartz("s", r, r * random.uniform(2.2, 4.2), druse, 900 + i, striped=False), p * .97, way, random.uniform(0, 1)))
join("Small crystals", small)
cubes = []
for cx, cy, cz, n in ((-.62, -.72, .22, 7), (.80, -.52, .10, 6), (.45, .85, .15, 4)):
    base = surface((cx, cy, cz)) * .96
    for k in range(n):
        s = random.uniform(.45, .95) * (1.15 if k == 0 else .75)
        q = base + Vector((random.uniform(-.7, .7), random.uniform(-.2, .3) * (1 if cy < 0 else -1), random.uniform(-.45, .45))) * (0 if k == 0 else 1)
        c = box("c", (0, 0, 0), (s, s, s), pyrite, bevel=s * .03)
        c.matrix_basis = Matrix.Translation(q) @ Matrix.Rotation(random.uniform(0, 3), 4, Vector((random.random(), random.random(), random.random())).normalized())
        cubes.append(c)
join("Pyrite cubes", cubes)
finish("crystal", sharp=20)
