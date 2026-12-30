"""A president of nowhere: suit and tie, a television for a head, a lectern full of microphones. Every speech looks alike.
The suit is our own order from Meshy (models/parts/president.glb, made small with slim.py); its head is taken off here."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
part = os.path.join(os.path.dirname(os.path.abspath(__file__)), "parts", "president.glb")
if not os.path.isfile(part):
    raise RuntimeError("missing: %s (our own order from Meshy; it is not in the repository). Nothing was written." % part)
from sets import *
import numpy as np

suit = bring(os.path.join(HERE, "parts", "president.glb"), "Suit")
picture = next(n.image for n in suit.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.image.colorspace_settings.name == "sRGB")
wide, high = picture.size
colour = np.empty(wide * high * 4, "f4")
picture.pixels.foreach_get(colour)
colour = colour.reshape(high, wide, 4)
b = bmesh.new()
b.from_mesh(suit.data)
uv = b.loops.layers.uv.active
off = []
for f in b.faces:
    c = f.calc_center_median()
    u = sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
    r, g, bl, _ = colour[int(u.y % 1 * high) % high, int(u.x % 1 * wide) % wide]
    skin = r > g * 1.18 and g > bl * 1.10 and g > .10  # not the tie: that has no green
    if c.z > .06 or (skin and c.z > -.36):
        off.append(f)
bmesh.ops.delete(b, geom=off, context="FACES")
b.to_mesh(suit.data)
b.free()
cylinder("Neck", (0, .06, -.16), .27, .36, charcoal, sides=40)
for i in range(4):
    ring("Neck ring %d" % (i + 1), (0, .06, -.20 + .075 * i), .275, .022, chrome, sides=48, around=10)
head = put(tv("Head", 5, walnut, 1.30, 1.02, .86, panel=True, aerial=True), (0, -.44, .56))
for slot in head.material_slots:
    if slot.material is screens:
        slot.material = material("screen", (.03, .05, .05), 0, .08, glow=.5)  # one big picture, not one of twelve
# The lectern
box("Lectern", (0, -.86, -1.02), (1.50, .30, .74), walnut, .02, 3)
turn(box("Desk", (0, -.90, -.62), (1.72, .56, .06), walnut, .02, 3), -14, 0, 0)
join("Trim", [box("Trim", (0, -1.015, z), (1.50, .02, .025), brass) for z in (-.72, -1.32)] + [box("side", (s * .735, -1.015, -1.02), (.025, .02, .60), brass) for s in (-1, 1)])
# The emblem: an eye in a ring of rays, ours
join("Emblem", [ring("Emblem", (0, -1.02, -1.02), .215, .016, brass, "Y", 64, 10), slab("eye", [(.16 * math.cos(a), .085 * math.sin(a) * abs(math.sin(a)) ** .3) for a in [2 * math.pi * i / 48 for i in range(48)]], .02, ivory, (0, -1.02, -1.02)),
                cylinder("iris", (0, -1.032, -1.02), .055, .012, teal, "Y", sides=32), cylinder("pupil", (0, -1.040, -1.02), .024, .010, black, "Y", sides=24)]
     + [turn(box("ray", (.265 * math.sin(a), -1.02, -1.02 + .265 * math.cos(a)), (.016, .014, .07), brass), 0, math.degrees(a), 0) for a in [2 * math.pi * i / 16 for i in range(16)]])
foam = [material("foam %d" % i, c, 0, .95) for i, c in enumerate(((.03, .03, .035), (.42, .03, .02), (.03, .10, .34), (.55, .30, .02), (.03, .24, .12), (.40, .40, .38), (.30, .05, .22)))]
for i in range(9):
    s = (i - 4) / 4
    base = Vector((.62 * s, -.92, -.60))
    tip = Vector((.50 * s, -.80 + .05 * (i % 3), -.25 + .13 * (i % 2) - .07 * s * s))
    neck = pipe("neck", [base, base + Vector((.03 * s, -.10, .16)), tip - Vector((0, .05, .10)), tip], .011, black, True, 8)
    way = Vector((-.25 * s, .70, .55)).normalized()
    side = way.cross(Vector((1, 0, 0))).normalized()
    head_ = lathe("foam", (0, 0, 0), [(.028, -.10), (.030, -.03), (.055, -.01), (.066, .04), (.060, .09), (.038, .125), (0, .14)], foam[i * 3 % 7], sides=24)
    head_.matrix_world = Matrix.LocRotScale(tip, way.to_track_quat("Z", "Y"), Vector((1, 1, 1)))
    join("Microphone %d" % (i + 1), [neck, head_])
finish("president")
