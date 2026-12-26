"""A globe of thirty-two television sets, with three satellites on their way round it."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sets import *

G = (1 + 5 ** .5) / 2
corners = [Vector(p).normalized() for s in (-1, 1) for t in (-1, 1) for p in ((0, s, t * G), (s, t * G, 0), (t * G, 0, s))]
near = min((a - b).length for a in corners for b in corners if a is not b) * 1.01
places = corners + [(a + b + c).normalized() for i, a in enumerate(corners) for j, b in enumerate(corners) for k, c in enumerate(corners)
                    if i < j < k and (a - b).length < near and (b - c).length < near and (a - c).length < near]
tip = Matrix.Rotation(math.radians(20.9), 3, "X")  # one set looks straight at us
order = [4, 1, 10, 2, 7, 5, 3, 8, 0, 6, 11, 9]
for i, p in enumerate(sorted((tip @ q for q in places), key=lambda q: (round(q.z, 2), math.atan2(q.x, -q.y)))):
    face(tv("Set %d" % (i + 1), order[i * 5 % 12], COATS[i * 7 % 6], .60, .47, .36, panel=i % 3 != 0), p * 1.12, p)
ball("Core", (0, 0, 0), .80, iron, sides=32)
RING, lean = 1.72, Matrix.Rotation(math.radians(24), 3, "Y") @ Matrix.Rotation(math.radians(-14), 3, "X")
turn(ring("Orbit", (0, 0, 0), RING, .010, brass, sides=160, around=8), -14, 24, 0).rotation_mode = "XYZ"
blue = material("solar cells", (.02, .05, .20), .4, .22)
for i, a in enumerate((20, 140, 260)):
    a = math.radians(a)
    body = join("Satellite %d" % (i + 1), [box("Satellite", (0, 0, 0), (.13, .13, .17), gold_foil, .01), lathe("dish", (0, 0, .09), [(.02, 0), (.07, .02), (.10, .06), (.095, .06), (.02, .015)], white, sides=28)]
                + [box("wing", (s * .24, 0, 0), (.30, .012, .13), blue) for s in (-1, 1)] + [box("rib", (s * (.09 + .075 * k), 0, 0), (.006, .018, .134), steel) for s in (-1, 1) for k in range(5)])
    face(body, lean @ Vector((RING * math.sin(a), -RING * math.cos(a), 0)), (-.2 * (i - 1), -1, .15 * i))
finish("tvglobe")
