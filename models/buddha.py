"""A Buddha in dark bronze on a seat of loudspeakers, with a halo of nine television sets.
The figure is our own order from Meshy (models/parts/buddha.glb, made small with slim.py)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
part = os.path.join(os.path.dirname(os.path.abspath(__file__)), "parts", "buddha.glb")
if not os.path.isfile(part):
    raise RuntimeError("missing: %s (our own order from Meshy; it is not in the repository). Nothing was written." % part)
from sets import *

figure = bring(os.path.join(HERE, "parts", "buddha.glb"), "Buddha")
MZ, R = .42, .80
for i, (programme, coat) in enumerate(((4, walnut), (2, ivory), (1, lacquer), (8, charcoal), (0, walnut), (6, ivory), (3, teal), (7, charcoal), (11, walnut))):
    a = math.radians(-116 + 29 * i)
    put(tv("Set %d" % (i + 1), programme, coat, .40, .32, .26, panel=i % 2 == 0), (R * math.sin(a), .30, MZ + R * math.cos(a)))
ring("Hoop", (0, .50, MZ), R, .022, brass, "Y")
pipe("Mast", [(0, .50, MZ + R), (0, .50, -1.0)], .022, brass, False, 8)
lathe("Seat", (0, 0, -1.30), [(0, 0), (1.06, 0), (1.06, .05), (.94, .07), (.94, .29), (1.05, .31), (1.05, .345), (0, .345)], bakelite, sides=128)
cone = speaker("Loudspeaker", .115)
for i in range(18):
    a = 2 * math.pi * i / 18
    face(cone if i == 0 else copy(cone, "Loudspeaker %d" % (i + 1)), (1.0 * math.sin(a), -1.0 * math.cos(a), -1.12), (math.sin(a), -math.cos(a), 0))
finish("buddha")
