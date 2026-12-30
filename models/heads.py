"""python models/heads.py buddha.npy president.npy [sheet.png]: writes plugins/path/src/heads.h, the three faces of the picture "Talking Head",
and a picture of them to look at if a name for it is given.

A face is how far each place stands out, 120 x 160 places, from the bottom up; 0 is nothing. 65535 = the whole height of the picture / 2.
The first two are measured from our own sculptures (depth along the view, 9 = nothing there); the president gets other proportions,
spectacles and a moustache, so that he is nobody. The robot is made here."""
import os, sys
import numpy as np
from PIL import Image
W, H = 120, 160
Y, X = np.mgrid[0:H, 0:W]
x, y = ((X + .5) / W - .5) * 1.5, ((Y + .5) / H - .5) * 2          # -.75 .. .75 and -1 .. 1


# Everything is looked at before anything is written.
here = os.path.dirname(os.path.abspath(__file__))
if len(sys.argv) not in (3, 4):
    sys.exit("give the two depth pictures: python models/heads.py buddha.npy president.npy [sheet.png]")
for path in sys.argv[1:3]:
    if not os.path.isfile(path):
        sys.exit("missing: %s" % path)
if not os.path.isdir(os.path.join(here, "../plugins/path/src")):
    sys.exit("missing: the folder plugins/path/src, where heads.h goes")
sheet_path = sys.argv[3] if len(sys.argv) > 3 else None
if sheet_path and (os.path.splitext(sheet_path)[1].lower() not in Image.registered_extensions()
                   or not os.path.isdir(os.path.dirname(os.path.abspath(sheet_path)))):
    sys.exit("cannot write a picture at %s: missing folder or unknown file type" % sheet_path)


def measured(path, tall, back):
    a = np.load(path)
    there = a < 5
    h = np.where(there, (a[there].min() - a) / (tall / 2) + back, 0)
    return np.where(h > 0, h, 0)


def bent(a, xs, ys):
    """The value of a at other places."""
    u, v = np.clip((xs / 1.5 + .5) * W - .5, 0, W - 1.001), np.clip((ys / 2 + .5) * H - .5, 0, H - 1.001)
    i, j = u.astype(int), v.astype(int)
    f, g = u - i, v - j
    return (a[j, i] * (1 - f) + a[j, i + 1] * f) * (1 - g) + (a[j + 1, i] * (1 - f) + a[j + 1, i + 1] * f) * g


def smooth(d, w):
    t = np.clip(.5 - d / w, 0, 1)
    return t * t * (3 - 2 * t)


buddha = measured(sys.argv[1], .80, .62)
p = measured(sys.argv[2], 1.16, .80)
top = smooth(.36 - y, .5)                                             # a high narrow forehead, a broad chin
p = bent(p, x * (1.0 + .22 * top - .10 * smooth(y + .25, .4)), np.where(y > .1, .1 + (y - .1) * .86, y))
eyes, mouth = .245, -.235
for s in (-1, 1):                                                    # round spectacles
    d = np.hypot(x - s * .165 + .015, y - eyes)
    p = np.where(abs(d - .125) < .022, np.maximum(p, bent(p, x * 0 + s * .165, y * 0 + eyes + .10) + .055), p)
    p = np.where((abs(y - eyes - .03) < .018) & (s * x > .28) & (s * x < .46), p + .03, p)
p = np.where((abs(y - eyes - .03) < .018) & (abs(x + .015) < .05), p + .05, p)
drop = mouth + .105 - 1.9 * (x + .02) ** 2                               # a wide walrus moustache, hanging down at its ends
brush = smooth(abs(x + .02) - .27, .05) * smooth(abs(y - drop) - .062 + .10 * abs(x + .02), .05)
p += .085 * brush * (1 + .12 * np.sin(x * 150 + 14 * y * np.sign(x)))


def block(cx, cy, a, b, r, high, soft=.05):
    q = np.maximum(np.abs(x - cx) - a + r, 0), np.maximum(np.abs(y - cy) - b + r, 0)
    return high * smooth(np.hypot(*q) - r, soft)


robot = np.maximum.reduce([block(0, .10, .46, .52, .12, .50), block(0, -.62, .20, .30, .05, .26), block(0, -.90, .62, .14, .10, .36),
                           block(-.52, .12, .07, .15, .06, .34), block(.52, .12, .07, .15, .06, .34), block(0, .74, .025, .16, .02, .22, .03), block(0, .92, .055, .055, .055, .34, .05)])
for s in (-1, 1):                                                    # lenses for eyes
    d = np.hypot(x - s * .20, y - .26)
    robot += .16 * smooth(abs(d - .125) - .028, .03) - .10 * smooth(d - .09, .03) + .20 * np.sqrt(np.clip(1 - (d / .075) ** 2, 0, 1))
robot += .07 * smooth(abs(x) + abs(y + .02) * 1.2 - .06, .04)
grille = smooth(abs(x) - .27, .02) * smooth(abs(y + .20) - .10, .02)
robot -= .10 * grille * (.5 + .5 * np.cos(x * 2 * np.pi / .068))
robot += .03 * smooth(abs(y - .48) - .02, .02) * smooth(abs(x) - .40, .03)

faces = [np.clip(np.rint(a * 65535 / 1.25), 0, 65535).astype(int) for a in (buddha, p, robot)]
with open(os.path.join(here, "../plugins/path/src/heads.h"), "w", newline="\n") as f:
    f.write("#pragma once\n// Three faces: how far each place stands out. Written by models/heads.py.\n#include <cstdint>\nconst int kHeadWide = %d, kHeadHigh = %d, kHeadCount = 3;\nconst uint16_t kHeads[] = {\n" % (W, H))
    flat = np.concatenate([a.ravel() for a in faces])
    for i in range(0, len(flat), 40):
        f.write(",".join("%d" % v for v in flat[i:i + 40]) + ",\n")
    f.write("};\n")
if not sheet_path:
    sys.exit()
sheet = np.concatenate([a[::-1] for a in faces], 1)
gy, gx = np.gradient(sheet / 65535 * 1.25 * H / 2)
light = np.clip((.5 - .5 * gx - .6 * gy) / np.sqrt(1 + gx ** 2 + gy ** 2), 0, 1) * (sheet > 0)
Image.fromarray((light * 255).astype("u1")).resize((W * 9, H * 3 * 1), Image.LANCZOS).save(sheet_path)
