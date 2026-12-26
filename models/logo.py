"""The name "3Dster" as solid letters: orange 3D, white ster. Unit: the height of a capital is about 1.
Typeface: Montserrat Bold (SIL Open Font License), made wider and heavier here. Every letter is a part of its own."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *

FONT = os.path.join(os.environ["LOCALAPPDATA"], "Microsoft", "Windows", "Fonts", "Montserrat-Bold.ttf")
if not os.path.exists(FONT):
    FONT = "C:/Windows/Fonts/Montserrat-Bold.ttf"
orange = material("orange", (1.0, .16, .008), 0, .26, glow=.10)
white2 = material("pearl white", (.86, .87, .90), 0, .22)
side = material("dark side", (.010, .010, .013), .0, .38)
WIDE, DEEP = 1.18, .17


def letter(name, text, x, mat, deep, fat):
    """One letter: a bright face in front of a dark block, both with a soft edge."""
    out = []
    for part, m, grow in (("face", mat, fat), ("block", side, fat + .026)):
        c = bpy.data.curves.new(name + part, "FONT")
        c.font = bpy.data.fonts.load(FONT, check_existing=True)
        c.body, c.size, c.offset, c.resolution_u = text, 1.4, grow, 8
        c.extrude, c.bevel_depth, c.bevel_resolution = deep * (.26 if part == "face" else .5), .022, 3
        o = bpy.data.objects.new(name + " " + part, c)
        bpy.context.collection.objects.link(o)
        o.rotation_euler = (math.radians(90), 0, 0)
        o.scale = (WIDE, 1, 1)
        o.location = (x, 0 if part == "block" else -deep * .62, 0)
        bpy.context.view_layer.update()
        d = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
        mesh = bpy.data.meshes.new_from_object(d)
        n = bpy.data.objects.new(name + " " + part, mesh)
        n.matrix_world = o.matrix_world.copy()
        mesh.materials.clear()
        mesh.materials.append(m)
        for p in mesh.polygons:
            p.material_index = 0
        bpy.context.collection.objects.link(n)
        wide = max(v.co.x for v in mesh.vertices) * WIDE
        bpy.data.objects.remove(o)
        out.append(n)
    return out, wide


x, all_ = 0.0, []
for i, ch in enumerate("3Dster"):
    big = i < 2
    parts, wide = letter("Letter %d" % (i + 1), ch, x, orange if big else white2, DEEP * (1.9 if big else 1.3), .020 if big else -.004)
    all_ += parts
    x += wide + (.10 if big else .085)
for o in all_:
    o.location.x -= x / 2
finish("logo", 30)
