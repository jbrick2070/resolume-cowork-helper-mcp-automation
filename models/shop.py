"""shop.py : the workshop for the 3D models. A model is a script that imports this, builds parts and calls finish().

    blender -b --factory-startup -P models/<name>.py        (Blender 5.2; writes models/out/<name>.glb)

    from shop import *
    body = box("Body", (0, 0, .2), (1.2, .8, .4), bakelite, bevel=.04)
    knob = lathe("Knob", (.3, -.42, .2), [(0, .06), (.05, .06), (.06, .05), (.06, 0)], brass, axis="-Y")
    finish("radio")

Blender's axes: X right, Y away from the viewer, Z up; the front of the thing looks towards -Y. Any unit: the plugin
fits the model into the picture itself. Every part is an object of its own with a plain name, because the plugin
takes the model apart along its parts.
"""
import bpy, bmesh, math, os, sys
from mathutils import Vector, Matrix
HERE = os.path.dirname(os.path.abspath(__file__))
if not bpy.app.background:   # the next line empties the open scene. RuntimeError, not exit: that would close Blender
    raise RuntimeError("shop.py empties the Blender scene, so it only runs in the background: blender -b --factory-startup -P models/<name>.py")
bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, colour, metal=0.0, rough=0.5, glow=0.0, clear=1.0):
    """colour in linear 0..1; glow = light of its own; clear < 1 = glass."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*colour, 1)
    b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value = metal, rough
    if glow:
        b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = (*colour, 1), glow
    if clear < 1:
        b.inputs["Alpha"].default_value = clear
        m.surface_render_method = "BLENDED"
    return m


steel = material("steel", (.62, .64, .67), 1, .28)
chrome = material("chrome", (.80, .81, .83), 1, .10)
iron = material("iron", (.16, .17, .18), .9, .48)
brass = material("brass", (.80, .52, .17), 1, .26)
copper = material("copper", (.78, .32, .16), 1, .28)
bakelite = material("bakelite", (.055, .018, .010), 0, .20)
black = material("black", (.012, .012, .014), 0, .35)
rubber = material("rubber", (.02, .02, .022), 0, .75)
grey = material("grey enamel", (.22, .24, .25), .1, .42)
cream = material("cream enamel", (.72, .62, .42), 0, .38)
paper = material("paper", (.82, .76, .62), 0, .85)
wood = material("wood", (.20, .085, .035), 0, .42)
cloth = material("cloth", (.30, .21, .12), 0, .92)
gold_foil = material("gold foil", (.85, .55, .16), 1, .33)
glass = material("glass", (.75, .86, .90), 0, .06, clear=.28)
lamp = material("lamp", (1.0, .62, .22), 0, .4, glow=2.0)
white = material("white", (.78, .78, .76), 0, .5)
red = material("red", (.62, .035, .02), 0, .4)


def _done(o, name, mat, bevel=0.0, segments=2):
    o.name = o.data.name = name
    o.data.materials.clear()
    o.data.materials.append(mat)
    if bevel:
        b = o.modifiers.new("bevel", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = bevel, segments, "ANGLE", math.radians(35)
    return o


def turn(o, x=0, y=0, z=0):
    """Degrees, about the part's own middle."""
    o.rotation_euler = (math.radians(x), math.radians(y), math.radians(z))
    return o


AXES = {"Z": (0, 0, 0), "-Z": (180, 0, 0), "X": (0, 90, 0), "-X": (0, -90, 0), "Y": (-90, 0, 0), "-Y": (90, 0, 0)}


def box(name, at, size, mat, bevel=0.0, segments=2):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _done(o, name, mat, bevel, segments)


def cylinder(name, at, radius, depth, mat, axis="Z", bevel=0.0, sides=64, top=None):
    """top = radius of the other end, for a cone."""
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius, radius2=radius if top is None else top, depth=depth, location=at)
    return turn(_done(bpy.context.object, name, mat, bevel), *AXES[axis])


def ball(name, at, radius, mat, scale=(1, 1, 1), sides=48):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=sides, ring_count=sides // 2, radius=radius, location=at)
    o = bpy.context.object
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _done(o, name, mat)


def ring(name, at, radius, thick, mat, axis="Z", sides=96, around=12):
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=thick, major_segments=sides, minor_segments=around, location=at)
    return turn(_done(bpy.context.object, name, mat), *AXES[axis])


def shape(name, points, faces, mat, at=(0, 0, 0), bevel=0.0):
    """Any mesh from corners and faces."""
    m = bpy.data.meshes.new(name)
    m.from_pydata([tuple(p) for p in points], [], faces)
    m.validate()
    o = bpy.data.objects.new(name, m)
    o.location = at
    bpy.context.collection.objects.link(o)
    b = bmesh.new()
    b.from_mesh(m)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    b.to_mesh(m)
    b.free()
    return _done(o, name, mat, bevel)


def lathe(name, at, profile, mat, axis="Z", sides=96, bevel=0.0):
    """profile = (radius, height) from the bottom to the top; turned round the axis. Radius 0 closes an end."""
    pts, faces, rows = [], [], []
    for r, h in profile:
        if r <= 1e-6:
            rows.append([len(pts)] * sides)
            pts.append((0, 0, h))
        else:
            rows.append(list(range(len(pts), len(pts) + sides)))
            pts += [(r * math.cos(2 * math.pi * i / sides), r * math.sin(2 * math.pi * i / sides), h) for i in range(sides)]
    for a, b in zip(rows, rows[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            f = list(dict.fromkeys((a[i], a[j], b[j], b[i])))
            if len(f) > 2:
                faces.append(f)
    return turn(shape(name, pts, faces, mat, at, bevel), *AXES[axis])


def loft(name, rings, mat, loop=False, at=(0, 0, 0)):
    """A skin over rings of points, all with the same number of corners. loop: the last ring joins the first."""
    n, pts, faces = len(rings[0]), [p for r in rings for p in r], []
    for a in range(len(rings) - (0 if loop else 1)):
        b = (a + 1) % len(rings)
        faces += [(a * n + i, a * n + (i + 1) % n, b * n + (i + 1) % n, b * n + i) for i in range(n)]
    if not loop:
        faces += [tuple(range(n)), tuple(range(len(pts) - n, len(pts)))]
    return shape(name, pts, faces, mat, at)


def oval(cx, cz, w, h, y, n=2.0, count=128):
    """A ring standing upright, from an ellipse (n = 2) to a rectangle with round corners (n = 16)."""
    out = []
    for i in range(count):
        a = 2 * math.pi * (i + .5) / count
        r = (abs(math.cos(a) / w) ** n + abs(math.sin(a) / h) ** n) ** (-1 / n)
        out.append((cx + r * math.cos(a), y, cz + r * math.sin(a)))
    return out


def slab(name, outline, depth, mat, at=(0, 0, 0), axis="-Y", bevel=0.0, holes=()):
    """A flat outline (x, y), possibly with holes, cut out of a sheet of this depth. axis = where its face looks."""
    c = bpy.data.curves.new(name, "CURVE")
    c.dimensions, c.fill_mode, c.extrude = "2D", "BOTH", depth / 2
    for line in (outline, *holes):
        s = c.splines.new("POLY")
        s.points.add(len(line) - 1)
        for p, q in zip(s.points, line):
            p.co = (q[0], q[1], 0, 1)
        s.use_cyclic_u = True
    return _solid(c, name, mat, at, axis, bevel)


def _solid(curve, name, mat, at, axis, bevel):
    o = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(o)
    m = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    o = bpy.data.objects.new(name, m)
    o.location = at
    bpy.context.collection.objects.link(o)
    return turn(_done(o, name, mat, bevel), *AXES[axis])


def pipe(name, points, radius, mat, smooth=True, around=6, closed=False):
    """A tube, wire or cable along points in space."""
    c = bpy.data.curves.new(name, "CURVE")
    c.dimensions, c.bevel_depth, c.bevel_resolution, c.use_fill_caps = "3D", radius, max(1, around // 2 - 1), True
    s = c.splines.new("NURBS" if smooth else "POLY")
    s.points.add(len(points) - 1)
    for p, q in zip(s.points, points):
        p.co = (*q, 1)
    s.use_cyclic_u = closed
    if smooth:
        s.order_u, s.use_endpoint_u, s.resolution_u = min(4, len(points)), True, 6
    return _solid(c, name, mat, (0, 0, 0), "Z", 0)


def words(name, text, at, size, mat, axis="-Y", depth=.004, bold=True):
    """Raised lettering, middle at `at`. Plain words and numbers only: no brand names."""
    c = bpy.data.curves.new(name, "FONT")
    if bold and os.path.exists("C:/Windows/Fonts/bahnschrift.ttf"):
        c.font = bpy.data.fonts.load("C:/Windows/Fonts/bahnschrift.ttf", check_existing=True)
    c.body, c.size, c.extrude, c.align_x, c.align_y, c.resolution_u = text, size, depth, "CENTER", "CENTER", 3
    return _solid(c, name, mat, at, axis, 0)


def copy(o, name, at=None, move=(0, 0, 0)):
    n = o.copy()
    n.data = o.data.copy()
    n.name = n.data.name = name
    n.location = at if at is not None else o.location + Vector(move)
    bpy.context.collection.objects.link(n)
    return n


def around(o, count, centre=(0, 0, 0), axis="Z", start=0, sweep=360):
    """count copies of a part in a circle; the part itself is the first. Returns them all."""
    out, step = [o], sweep / count if sweep == 360 else sweep / max(1, count - 1)
    bpy.context.view_layer.update()
    first = o.matrix_world.copy()
    c = Matrix.Translation(centre)
    for i in range(count):
        n = o if i == 0 else copy(o, "%s %d" % (o.name, i + 1))
        n.matrix_world = c @ Matrix.Rotation(math.radians(start + i * step), 4, axis) @ c.inverted() @ first
        if i:
            out.append(n)
    return out


def join(name, parts):
    """Small things that belong together (screws, teeth, bars) become one part."""
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        bpy.context.view_layer.objects.active = p
        p.select_set(True)
        for m in list(p.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
        p.select_set(False)
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    parts[0].name = parts[0].data.name = name
    return parts[0]


def cut(o, tool):
    """Takes the tool's shape out of the part."""
    m = o.modifiers.new("cut", "BOOLEAN")
    m.object, m.solver = tool, "EXACT"
    o.modifiers.move(len(o.modifiers) - 1, 0)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.data.objects.remove(tool)
    return o


def finish(name, sharp=35):
    """Smooths what is round, keeps edges sharp, writes models/out/<name>.glb and says how big it is."""
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(sharp))
        o.select_set(False)
    path = os.path.join(HERE, "out", name + ".glb")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True)
    count = sum(len(p.vertices) - 2 for o in parts for p in o.data.polygons)
    print("SHOP %s: %d parts, %d triangles, %.1f MB%s" % (name, len(parts), count, os.path.getsize(path) / 1e6, "" if count <= 200000 else "  TOO MANY TRIANGLES (200000)"))
