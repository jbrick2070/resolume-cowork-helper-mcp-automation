"""A reading glass: lens 90 mm across, brass ring 12 mm deep, turned walnut handle of 12 cm, 24 cm long in all.
Units are centimetres. The lens is real glass: a biconvex body, clear in the middle."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise

old_brass = material("old brass", (.64, .385, .115), 1, .20)
dull = material("dull brass", (.34, .20, .07), 1, .40)
lens = material("lens", (.16, .50, .80), 0, .05, glow=.10, clear=.45)
steelm = material("screw steel", (.55, .56, .58), 1, .24)
dark = material("engraving", (.040, .022, .009), .3, .5)


def painted(name, rough):
    """A material that takes its colour from the corners of the mesh."""
    m = material(name, (1, 1, 1), 0, rough)
    n = m.node_tree.nodes.new("ShaderNodeVertexColor")
    n.layer_name = "Col"
    m.node_tree.links.new(n.outputs["Color"], next(b for b in m.node_tree.nodes if b.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


# the light in the glass is its own: a dark body with a cool shine, or the lamps turn it grey
next(n for n in lens.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (.03, .05, .06, 1)
grain_m = painted("walnut", .20)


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


LZ, LR = 6.4, 4.5                                                                # middle of the lens, its radius
# --- lens ---------------------------------------------------------------------------------------------------------------
curve = [(LR * math.sin(math.pi / 2 * k / 24), .10 + .52 * math.cos(math.pi / 2 * k / 24) ** 1.4) for k in range(25)]
lathe("Lens", (0, 0, LZ), [(r, -h) for r, h in curve] + [(r, h) for r, h in reversed(curve)], lens, axis="-Y", sides=128)

# --- ring: two halves screwed together, a knurled middle ------------------------------------------------------------------
lathe("Ring", (0, 0, LZ), [(4.46, -.46), (4.62, -.62), (4.86, -.66), (5.02, -.60), (5.08, -.48), (5.04, -.40), (5.16, -.34), (5.24, -.22), (5.24, .22), (5.16, .34), (5.04, .40), (5.08, .48), (5.02, .60), (4.86, .66), (4.62, .62), (4.46, .46), (4.40, .30), (4.52, .20), (4.52, -.20), (4.40, -.30), (4.46, -.46)], old_brass, axis="-Y", sides=160)
kn = []
for k in range(150):
    a = 2 * math.pi * k / 150
    if abs((a - 1.5 * math.pi + math.pi) % (2 * math.pi) - math.pi) < .16:
        continue
    o = box("k", (0, 0, 0), (.09, .34, .13), old_brass, bevel=.02)
    o.matrix_basis = Matrix.Translation((5.24 * math.cos(a), 0, LZ + 5.24 * math.sin(a))) @ Matrix.Rotation(math.pi / 2 - a, 4, "Y")
    kn.append(o)
whole(join("Knurling", kn))
for s, name in ((-1, "front"), (1, "back")):
    join("Ring screws " + name, [whole(join("s", [cylinder("s", (4.86 * math.cos(a), s * .67, LZ + 4.86 * math.sin(a)), .125, .10, steelm, axis="Y", sides=24, bevel=.025), turn(box("x", (4.86 * math.cos(a), s * .722, LZ + 4.86 * math.sin(a)), (.19, .012, .035), dark), 0, 40 * k, 0)])) for k, a in enumerate([math.radians(30 + 60 * k) for k in range(6)])])
marks = []
for k in range(72):                                                              # a ring of fine lines round the front edge
    a = 2 * math.pi * k / 72
    o = box("m", (0, 0, 0), (.022, .012, .16 if k % 6 else .24), dark)
    if k % 12 == 6 or min(abs(math.degrees(a) - (30 + 60 * q)) for q in range(6)) < 3:
        bpy.data.objects.remove(o)
        continue
    o.matrix_basis = Matrix.Translation((4.84 * math.cos(a), -.662, LZ + 4.84 * math.sin(a))) @ Matrix.Rotation(math.pi / 2 - a, 4, "Y")
    marks.append(o)
whole(join("Ring marks", marks))

# --- neck ---------------------------------------------------------------------------------------------------------------------
saddle = lathe("Saddle", (0, 0, 0), [(0, .72), (.52, .72), (.62, .80), (.66, .95), (.70, 1.18), (.86, 1.42), (0, 1.55)], old_brass, sides=56)
for v in saddle.data.vertices:                                                   # its top follows the round of the ring
    if v.co.z > 1.0:
        v.co.z = LZ - math.sqrt(max(0, 5.20 ** 2 - v.co.x ** 2)) + (v.co.z - 1.55) * .55 + .06
neck = [(0, -2.9), (.62, -2.9), (.66, -2.75), (.60, -2.6), (.48, -2.5), (.42, -2.2), (.40, -1.6), (.37, -.9), (.36, -.4), (.44, -.28), (.60, -.20), (.68, -.05), (.60, .10), (.44, .18), (.40, .30), (.46, .40), (.58, .46), (.60, .60), (.52, .72), (0, .74)]
lathe("Neck", (0, 0, 0), neck, old_brass, sides=72)
join("Neck rings", [ring("r%d" % i, (0, 0, z), r, .045, old_brass, sides=48, around=10) for i, (z, r) in enumerate(((-1.0, .385), (-1.18, .39), (-2.05, .425), (-2.23, .43)))])
join("Neck pin", [cylinder("p", (0, 0, -1.6), .13, .96, steelm, axis="Y", sides=24, bevel=.03)])

# --- handle: turned walnut with grain ---------------------------------------------------------------------------------------------
lathe("Ferrule", (0, 0, 0), [(0, -4.35), (.80, -4.35), (.86, -4.28), (.86, -4.12), (.80, -4.05), (.78, -3.95), (.80, -3.45), (.76, -3.3), (.80, -3.2), (.80, -3.05), (.70, -2.92), (.45, -2.86), (0, -2.86)], old_brass, sides=72)
key_ = [(.70, -4.3), (.74, -4.5), (.66, -4.72), (.62, -4.85), (.78, -5.02), (.82, -5.2), (.76, -5.38), (.70, -5.5), (.74, -6.0), (.90, -7.0), (1.04, -8.2), (1.10, -9.4), (1.08, -10.6), (.98, -11.8), (.84, -12.9), (.74, -13.6), (.72, -13.95), (.84, -14.15), (.95, -14.4), (.95, -14.65), (.84, -14.9), (.70, -15.05)]
fine = []
for i in range(len(key_) - 1):                                                    # a smooth curve through the turner's marks
    p0, p1, p2, p3 = key_[max(0, i - 1)], key_[i], key_[i + 1], key_[min(len(key_) - 1, i + 2)]
    n = max(3, int(abs(p2[1] - p1[1]) / .07))
    for k in range(n):
        t = k / n
        fine.append(tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(p0, p1, p2, p3)))
fine = [(0, -4.3)] + fine + [key_[-1], (0, -15.05)]
h = lathe("Handle", (0, 0, 0), fine[::-1], grain_m, sides=96)
layer = h.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
light_, mid, deep = Vector((.190, .075, .026)), Vector((.115, .041, .014)), Vector((.048, .016, .006))
for v, c in zip(h.data.vertices, layer.data):                                       # year rings cut lengthways
    p = v.co
    q = Vector((p.x * 1.15 + .35, p.y * 1.15 - 2.0, p.z * .055))
    r = q.xy.length * 4.2 + 1.5 * noise.noise(q * .9) + .35 * noise.noise(Vector((p.x * 2, p.y * 2, p.z * .3)))
    wave = .5 + .5 * math.sin(2 * math.pi * r)
    pore = max(0, noise.noise(Vector((p.x * 14, p.y * 14, p.z * .9))) - .12) * 1.6
    k = deep.lerp(mid, min(1, wave * 1.5)).lerp(light_, max(0, wave - .45) * 1.35) * (1 - min(.75, pore))
    c.color = (*k, 1)
join("Handle rings", [ring("r%d" % i, (0, 0, z), r, .035, old_brass, sides=64, around=8) for i, (z, r) in enumerate(((-5.44, .725), (-13.78, .725)))])
lathe("End cap", (0, 0, 0), [(0, -16.1), (.16, -16.06), (.30, -15.95), (.34, -15.8), (.28, -15.66), (.40, -15.58), (.66, -15.46), (.80, -15.26), (.82, -15.1), (.78, -14.98), (0, -14.98)], old_brass, sides=72)
# leaning a little, as in a hand
for o in bpy.context.scene.objects:
    o.matrix_basis = Matrix.Rotation(math.radians(24), 4, "Y") @ o.matrix_basis
finish("magnifier", sharp=35)
