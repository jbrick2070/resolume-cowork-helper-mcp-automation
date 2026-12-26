"""A pin tumbler padlock, about 50 mm wide, with its key half turned."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *

body = box("Body", (0, 0, 0), (1.0, .42, .80), brass, bevel=.07, segments=4)
join("Shackle", [pipe("bow", [(-.33, 0, .40), (-.33, 0, .78)] + [(-.33 * math.cos(a), 0, .80 + .33 * math.sin(a)) for a in [math.pi * i / 16 for i in range(17)]] + [(.33, 0, .78), (.33, 0, .40)], .075, chrome, smooth=False, around=16)])
join("Collars", [ring("c1", (-.33, 0, .40), .085, .02, steel), ring("c2", (.33, 0, .40), .085, .02, steel)])
cylinder("Plug", (0, -.215, -.10), .16, .03, steel, axis="-Y", bevel=.008)
ring("Escutcheon", (0, -.212, -.10), .175, .016, chrome, axis="-Y")
box("Keyway", (0, -.234, -.10), (.03, .01, .20), black)
join("Rivets", [cylinder("r%d" % i, (x, -.212, z), .035, .02, steel, axis="-Y", bevel=.006) for i, (x, z) in enumerate([(-.40, .30), (.40, .30), (-.40, -.30), (.40, -.30)])])
join("Ribs", [box("rib%d" % i, (0, -.212, z), (.62, .012, .018), brass, bevel=.004) for i, z in enumerate((.20, .24, .28))])
finish("padlock")
