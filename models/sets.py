"""sets.py : what the television sculptures are built from: small sets, hoses, loudspeakers, reels, a camera, a magnet.

A set's screen has the material "screens" and shows one of the twelve programmes of the plugin's picture "Channels":
0 Buddha, 1 satellites, 2 magnet, 3 lens, 4 colour bars, 5 president, 6 radar, 7 computer, 8 groove, 9 snow, 10 robot, 11 patch bay."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *

screens = material("screens", (.03, .05, .05), 0, .08, glow=.5)
walnut = material("walnut", (.095, .034, .012), 0, .30)
lacquer = material("red lacquer", (.50, .025, .018), 0, .22)
ivory = material("ivory", (.70, .62, .46), 0, .30)
teal = material("teal enamel", (.03, .23, .24), .05, .28)
mustard = material("mustard", (.62, .34, .03), 0, .32)
charcoal = material("charcoal", (.035, .036, .040), .1, .38)
COATS = (walnut, ivory, lacquer, charcoal, teal, mustard)


def one(name, parts):
    """These parts as one, with its middle at the origin and its front towards -Y."""
    o = join(name, parts)
    bpy.context.view_layer.update()
    o.data.transform(o.matrix_world)
    o.matrix_world = Matrix()
    return o


def put(o, at, size=1.0, x=0, y=0, z=0):
    o.location, o.scale = at, (size, size, size)
    return turn(o, x, y, z)


def face(o, at, out, size=1.0, up=(0, 0, 1)):
    """Puts a part so that its front looks along `out`."""
    back = -Vector(out).normalized()
    side = back.cross(Vector(up)).normalized()
    o.matrix_world = Matrix.LocRotScale(Vector(at), Matrix((side, back, side.cross(back))).transposed().to_quaternion(), Vector((size,) * 3))
    return o


def tv(name, programme, coat, w=1.0, h=.8, d=.62, panel=True, aerial=False, handle=False, feet=False):
    """One set as one part. Its middle is the middle of the front."""
    W, H, off = w / 2, h / 2, .085 if panel else 0
    SW, SH = W - .065 - off, H - .065
    body = loft(name, [oval(0, 0, W * .66, H * .66, d, 6, 56), oval(0, 0, W * .74, H * .74, d * .93, 7, 56), oval(0, 0, W * .95, H * .95, d * .45, 9, 56), oval(0, 0, W, H, d * .36, 10, 56),
                       oval(0, 0, W, H, .02, 10, 56), oval(0, 0, W - .015, H - .015, 0, 10, 56), oval(-off, 0, SW + .03, SH + .03, 0, 6, 56), oval(-off, 0, SW + .03, SH + .03, .07, 6, 56)], coat)
    mask = loft("mask", [oval(0, 0, W - .03, H - .03, .01, 9, 56), oval(0, 0, W - .035, H - .035, -.010, 9, 56), oval(-off, 0, SW + .02, SH + .02, -.010, 6, 56), oval(-off, 0, SW, SH, .008, 6, 56), oval(-off, 0, SW * .98, SH * .98, .06, 6, 56)], black)
    nx, nz, pts, faces, uv = 16, 12, [], [], []
    fit = SW / SH / (4 / 3)
    for j in range(nz + 1):
        for i in range(nx + 1):
            u, v = 2 * i / nx - 1, 2 * j / nz - 1
            most = max(abs(u), abs(v), 1e-6)
            k = most * (abs(u) ** 6 + abs(v) ** 6 + 1e-30) ** (-1 / 6)
            u, v = u * k, v * k
            pts.append((-off + SW * .985 * u, .035 - .045 * (1 - (u * u + v * v) / 2), SH * .985 * v))
            uv.append(((programme % 4 + .5 + .47 * u * min(1, fit)) / 4, (programme // 4 + .5 + .47 * v * min(1, 1 / fit)) / 3))
    faces = [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(nz) for i in range(nx)]
    m = bpy.data.meshes.new("tube")
    m.from_pydata(pts, [], faces)
    layer = m.uv_layers.new(name="UVMap")
    for loop in m.loops:
        layer.data[loop.index].uv = uv[loop.vertex_index]
    tube = bpy.data.objects.new("tube", m)
    bpy.context.collection.objects.link(tube)
    m.materials.append(screens)
    parts = [body, mask, tube]
    if panel:
        x = W - .085
        for z, r in ((H * .58, .040), (H * .24, .034)):
            parts.append(lathe("knob", (x, -.010, z), [(r, 0), (r, .03), (r * .8, .045), (0, .048)], brass, axis="-Y", sides=20))
        parts += [box("grille", (x, -.012, -H * .12 - .036 * i), (.085, .012, .014), brass) for i in range(max(2, int((H * .72) / .036)))]
    if aerial:
        parts.append(ball("foot", (0, d * .4, H), .07, black, (1, 1, .6), 16))
        for s, lean in ((-1, .42), (1, .30)):
            tip = (s * lean, d * .4 + .05, H + .52)
            parts += [pipe("rod", [(0, d * .4, H + .02), tip], .008, chrome, False, 6), ball("tip", tip, .018, chrome, sides=10)]
    if handle:
        parts.append(pipe("handle", [(-W * .5, d * .3, H - .01), (-W * .5, d * .3, H + .10), (W * .5, d * .3, H + .10), (W * .5, d * .3, H - .01)], .016, chrome, True, 8))
    if feet:
        parts += [cylinder("foot", (sx * W * .7, y, -H - .03), .025, .07, rubber, sides=12) for sx in (-1, 1) for y in (.06, d * .6)]
    return one(name, parts)


def hose(name, points, radius, mat, ribs=26, sides=14):
    """A flexible arm through these points, with ribs."""
    p = [Vector(q) for q in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    path = []
    n = ribs * 2
    for i in range(n + 1):
        t = i / n * (len(p) - 3)
        k = min(int(t), len(p) - 4)
        f = t - k
        a, b, c, d = p[k:k + 4]
        path.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    way = (path[1] - path[0]).normalized()
    u = way.orthogonal().normalized()
    rings = []
    for i, q in enumerate(path):
        way = (path[min(i + 1, n)] - path[max(i - 1, 0)]).normalized()
        u = (u - way * u.dot(way)).normalized()
        w, r = way.cross(u), radius * (1.0 if i % 2 else .80)
        rings.append([q + (u * math.cos(2 * math.pi * k / sides) + w * math.sin(2 * math.pi * k / sides)) * r for k in range(sides)])
    return loft(name, rings, mat)


def speaker(name, r, cone=paper):
    """A loudspeaker that looks towards -Y; its middle is the middle of the frame."""
    return one(name, [lathe(name, (0, 0, 0), [(r * .80, -r * .50), (r * .96, -.02), (r, -.02), (r, .03), (r * .90, .03), (r * .90, .01)], steel, axis="-Y", sides=40),
                       lathe("edge", (0, 0, 0), [(r * .92, .012), (r * .86, .045), (r * .78, .012)], rubber, axis="-Y", sides=40),
                       lathe("cone", (0, 0, 0), [(r * .79, .014), (r * .30, -r * .42)], cone, axis="-Y", sides=40),
                       lathe("cap", (0, 0, 0), [(r * .32, -r * .42), (r * .24, -r * .30), (r * .12, -r * .24), (0, -r * .22)], charcoal, axis="-Y", sides=40)])


def reel(name, r, tape):
    """A reel that looks towards -Y, with this much tape on it (0 to 1)."""
    dot = lambda x, y, q, n: [(x + q * math.cos(2 * math.pi * i / n), y + q * math.sin(2 * math.pi * i / n)) for i in range(n)]
    holes = [dot(r * .60 * math.cos(a), r * .60 * math.sin(a), r * .24, 24) for a in [math.pi / 2 + 2 * math.pi * k / 3 for k in range(3)]]
    return one(name, [slab(name, dot(0, 0, r, 56), .010, steel, (0, -.045, 0), holes=holes), cylinder("back", (0, .0, 0), r, .008, steel, "Y", sides=56),
                       cylinder("tape", (0, -.02, 0), r * (.35 + .55 * tape), .03, bakelite, "Y", sides=48), lathe("hub", (0, -.05, 0), [(r * .20, 0), (r * .18, .03), (0, .035)], brass, axis="-Y", sides=24)])


def camera(name):
    """A television camera; its lens looks towards -Y."""
    return one(name, [box(name, (0, .10, 0), (.24, .46, .28), teal, .025, 3), box("finder", (0, .22, .19), (.15, .24, .11), charcoal, .015),
                       lathe("lens", (0, -.13, 0), [(.115, 0), (.115, .05), (.09, .06), (.09, .16), (.11, .17), (.11, .25), (.095, .25), (.085, .19)], black, axis="-Y", sides=36),
                       ball("glass", (0, -.30, 0), .088, material("coated glass", (.05, .03, .14), .2, .05), (1, .25, 1), 24), ring("ring", (0, -.24, 0), .092, .007, brass, "Y", 36, 8),
                       lathe("lamp", (0, .10, .245), [(.028, 0), (.028, .02), (0, .04)], material("on air", (1, .06, .03), 0, .3, glow=2.0), sides=16)])


def magnet(name, r=.22, thick=.12):
    """A horseshoe magnet, open downwards."""
    out = [(r * math.cos(a), r * math.sin(a)) for a in [math.pi * i / 24 for i in range(25)]]
    inn = [(r * .48 * math.cos(a), r * .48 * math.sin(a)) for a in [math.pi - math.pi * i / 24 for i in range(25)]]
    u = slab(name, out + [(-r, -r * .9), (-r * .48, -r * .9)] + inn + [(r * .48, -r * .9), (r, -r * .9)], thick, lacquer, bevel=.008)
    return one(name, [u] + [box("pole", (s * r * .74, 0, -r * 1.12), (r * .52, thick, r * .44), steel, .008) for s in (-1, 1)])


def bring(path, name):
    """A finished model as one part."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    o = next(o for o in new if o.type == "MESH")
    world = o.matrix_world.copy()
    o.parent = None
    o.data.transform(world)
    o.matrix_world = Matrix()
    for n in new:
        if n is not o:
            bpy.data.objects.remove(n)
    o.name = o.data.name = name
    return o
