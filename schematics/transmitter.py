"""Medium-wave transmitter: from the crystal to the wave along the ground.

To scale with each other: mast (0.625 of a wavelength) and radials (a quarter). Drawn too large on purpose: building, hut,
insulator, spark gap and the depth of the radials.
"""
import math

from pen import SIGNAL, Sheet, arc_points

s = Sheet("transmitter")

GROUND = 820
MAST, TOP, FOOT = 1380, 72, 762
QUARTER = (FOOT - TOP) / .625 / 4            # a quarter of the wavelength this mast is made for
FEED = 752


# ---- symbols
def strokes(points, gap=16, w=2.2, ink=.55, angle=45):
    """Cut material: slanted hairlines, clipped to the shape, drawn at one go."""
    c, n = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    flat = [(x * c + y * n, -x * n + y * c) for x, y in points]
    v = min(p[1] for p in flat) + gap / 2
    while v < max(p[1] for p in flat):
        xs = sorted(a[0] + (v - a[1]) * (b[0] - a[0]) / (b[1] - a[1]) for a, b in zip(flat, flat[1:] + flat[:1]) if (a[1] <= v) != (b[1] <= v))
        for a, b in zip(xs[::2], xs[1::2]):
            s.poly([(u * c - t * n, u * n + t * c) for u, t in ((a, v - w / 2), (b, v - w / 2), (b, v + w / 2), (a, v + w / 2))], fill=ink, w=0)
        v += gap


def triangle(x, y, long, half, waves, size):
    """An amplifier, with the wave as large as this stage makes it."""
    s.poly([(x, y - half), (x + long, y), (x, y + half)], fill=.18, w=5)
    s.line([(x + 10 + long * .5 * i / 60, y - size * math.sin(2 * math.pi * waves * i / 60)) for i in range(61)], 3)


def tube(x, y, r):
    s.circle(x, y, r, fill=.26, w=5)
    s.line([(x - r * .5, y - r * .5), (x + r * .5, y - r * .5)], 6)
    for a in (-.6, -.15, .3):
        s.line([(x + a * r, y), (x + (a + .3) * r, y)], 4)
    s.line([(x - r * .45, y + r * .6)] + arc_points(x - r * .25, y + r * .6, r * .2, r * .2, 180, 270) + arc_points(x + r * .25, y + r * .6, r * .2, r * .2, 270, 360), 4)


def coil(x0, x1, y, turns):
    r = (x1 - x0) / turns / 2
    return [(x0 + r * (2 * i + 1) - r * math.cos(math.radians(a)), y - 1.25 * r * math.sin(math.radians(a))) for i in range(turns) for a in range(0, 181, 20)]


# ---- the ground, and the building cut open
s.line([(60, GROUND), (1860, GROUND)], 6)
for x in range(66, 1850, 24):
    s.poly([(x + 14, GROUND + 5), (x + 17, GROUND + 5), (x + 3, GROUND + 19), (x, GROUND + 19)], fill=.5, w=0)
L, R, ROOF = 60, 690, 304
shell = [(L, GROUND), (L, ROOF), (L + 24, ROOF), (L + 24, ROOF + 18), (R - 24, ROOF + 18), (R - 24, ROOF), (R, ROOF), (R, GROUND), (R - 18, GROUND), (R - 18, ROOF + 36),
         (L + 18, ROOF + 36), (L + 18, GROUND)]
strokes(shell, 13)
s.line(shell, 4)

# ---- carrier: crystal, then stage after stage
ROW, LOW = 488, 692
s.rect(100, ROW - 56, 112, 112, r=8, fill=.12, line=5)
s.line([(118, ROW - 26), (142, ROW - 26)], 3)
s.line([(142, ROW - 42), (142, ROW - 10)], 5)
s.rect(149, ROW - 40, 14, 28, fill=.4, line=3)
s.line([(170, ROW - 42), (170, ROW - 10)], 5)
s.line([(170, ROW - 26), (194, ROW - 26)], 3)
s.line([(116 + 80 * i / 80, ROW + 26 - 14 * math.sin(2 * math.pi * 3 * i / 80)) for i in range(81)], 3)
s.label(100, 376, "CRYSTAL OSC", anchor="l")
stages = ((254, 64, 40, 9), (356, 86, 58, 15), (480, 114, 82, 26))
at = 214
for i, (x, long, half, size) in enumerate(stages):
    triangle(x, ROW, long, half, 2, size)
    if i == 1:
        s.label(466, 376, "RF AMPLIFIERS")
    s.wire([(at, ROW), (x - 3, ROW)], 5 + i / 2)
    at = x + long + 2

# ---- programme: speech amplifier, push-pull modulator, up into the last stage
s.poly([(196, LOW - 48), (196 + 84, LOW), (196, LOW + 48)], fill=.18, w=5)
say = lambda t: math.sin(math.pi * t) * (13 * math.sin(20 * t) + 9 * math.sin(37 * t + 1) + 5 * math.sin(61 * t))
s.wire([(62 + 104 * i / 60, LOW - say(i / 60)) for i in range(61)] + [(193, LOW)], 5)
s.label(228, 786, "SPEECH AMP")
s.rect(392, LOW - 64, 204, 128, r=8, fill=.12, line=5)
tube(443, LOW, 42)
tube(545, LOW, 42)
s.label(494, 786, "MODULATOR")
s.wire([(282, LOW), (389, LOW)], 6)
s.wire([(512, LOW - 66), (512, ROW + 63)], 7)

# ---- feed line and tuning hut
HUT = (1165, 145, 722)
s.poly([(HUT[0], GROUND), (HUT[0], HUT[2]), (HUT[0] + HUT[1], HUT[2]), (HUT[0] + HUT[1], GROUND)], fill=.12, w=4)
s.poly([(HUT[0] - 12, HUT[2]), (HUT[0] + HUT[1] / 2, HUT[2] - 32), (HUT[0] + HUT[1] + 12, HUT[2])], fill=.24, w=4)
s.line([(R, FEED + 16), (HUT[0] + 22, FEED + 16), (HUT[0] + 22, GROUND)], 4)
s.wire([(597, ROW), (636, ROW), (636, FEED), (HUT[0] + 24, FEED)] + coil(HUT[0] + 24, HUT[0] + 88, FEED, 4) + [(MAST - 14, FEED)], 6, arrow=False)
s.label(785, 706, "FEED LINE")
c = HUT[0] + 112
s.dot(c, FEED, 6, SIGNAL)
s.line([(c, FEED), (c, 780)], 4)
s.line([(c - 17, 780), (c + 17, 780)], 5)
s.line([(c - 17, 791), (c + 17, 791)], 5)
s.line([(c, 791), (c, GROUND)], 4)
s.label(1062, 890, "TUNING HUT", to=(HUT[0] + 1, 800), anchor="r")

# ---- the insulator the mast stands on
s.poly([(MAST - 24, GROUND), (MAST - 24, 806), (MAST + 24, 806), (MAST + 24, GROUND)], fill=.3, w=3)
s.poly([(MAST - 6, FOOT + 4), (MAST + 6, FOOT + 4), (MAST + 13, 785), (MAST + 6, 805), (MAST - 6, 805), (MAST - 13, 785)], fill=.5, w=3)
# ---- the foot of the mast, seen close
X, Z, BIG = 885, 262, 184
s.circle(MAST + 4, 786, 52, w=3, ink=.8)
s.line([(MAST + 4 - 52 * math.cos(math.radians(70)), 786 - 52 * math.sin(math.radians(70))), (X + BIG * math.cos(math.radians(34)), Z + BIG * math.sin(math.radians(34)))], 3, ink=.6)
s.circle(X, Z, BIG, fill=.07, w=5)
low, plate, mx = Z + 118, Z - 50, X - 22                        # ground, foot plate, middle of the mast
h = math.sqrt(BIG ** 2 - (low - Z) ** 2)
s.line([(X - h, low), (X + h, low)], 5)
s.rect(mx - 74, low - 34, 148, 34, fill=.1, line=4)
strokes([(mx - 74, low), (mx - 74, low - 34), (mx + 74, low - 34), (mx + 74, low)], 11)
profile = [(17, plate + 8), (24, plate + 20), (47, plate + 48), (50, plate + 60), (47, plate + 72), (27, low - 48), (20, low - 34)]
s.poly([(mx + a, y) for a, y in profile] + [(mx - a, y) for a, y in profile[::-1]], fill=.3, w=5)
for a, y in ((33, plate + 34), (49, plate + 60), (37, plate + 86)):
    s.arc(mx, y - 5, a, 160, 20, ry=12, w=3)
s.label(678, 262, "BASE INSULATOR", to=(mx - 38, plate + 64), anchor="r")
top = Z - math.sqrt(BIG ** 2 - (mx - 36 - X) ** 2)
s.line([(mx - 36, plate - 6), (mx - 36, top + 2)], 5)
s.line([(mx + 36, plate - 6), (mx + 36, Z - math.sqrt(BIG ** 2 - (mx + 36 - X) ** 2) + 2)], 5)
s.rect(mx - 58, plate - 8, 116, 16, fill=.6, line=4)
gx = mx + 118
s.line([(mx + 58, plate), (gx, plate), (gx, plate + 40)], 5)
s.circle(gx, plate + 54, 15, fill=.8, w=3)
s.circle(gx, plate + 94, 15, fill=.8, w=3)
s.line([(gx, plate + 109), (gx, low)], 5)
s.label(1092, 190, "SPARK GAP", to=(gx + 18, plate + 74), anchor="l")
left = X - math.sqrt(BIG ** 2 - (plate - Z) ** 2)
s.wire([(left + 3, plate), (mx - 60, plate)], 6)
u = next(u / 100 for u in range(100, 0, -1) if math.dist((mx - 33 + 66 * u / 100, plate - 108 - 32 * u / 100), (X, Z)) < BIG - 4)
s.wire([(mx - 33, plate - 12), (mx + 33, plate - 44), (mx - 33, plate - 76), (mx + 33, plate - 108), (mx + 33 - 66 * u, plate - 108 - 32 * u)], 5, arrow=False)
for x in range(-120, 121, 24):
    s.poly([(X + x + 14, low + 5), (X + x + 17, low + 5), (X + x + 3, low + 19), (X + x, low + 19)], fill=.5, w=0)

# ---- the current climbs the steel
s.line([(MAST - 13, FOOT), (MAST - 13, TOP), (MAST + 13, TOP), (MAST + 13, FOOT)], 4, close=True)
n = 26
s.wire([(MAST - 14, FEED)] + [(MAST + (11 if i % 2 else -11), FEED - (FEED - TOP - 4) * i / n) for i in range(1, n + 1)], 4, arrow=False)
s.label(1440, 92, "MAST RADIATOR", to=(MAST + 14, 92), anchor="l")

# ---- the wave
for r in (400, 440, 480):
    for a, b in ((-14, -44), (194, 224)):
        s.arc(MAST, GROUND, r, a, b, w=6, kind=SIGNAL)
s.label(1745, 420, "GROUND WAVE")

# ---- under the ground: the way back, and every fifth of the 120 wires
HUB, FLAT = 908, .21
s.line(arc_points(MAST, HUB, QUARTER, QUARTER * FLAT, 0, 360), 2, ink=.45)
for i in range(24):
    a = math.radians(15 * i - 90)
    s.line([(MAST, HUB), (MAST + QUARTER * math.cos(a), HUB + QUARTER * FLAT * math.sin(a))], 3)
s.circle(MAST, HUB, 11, 5, fill=1, w=2)
s.label(MAST, 1000, "120 RADIALS")
s.wire([(c, GROUND), (c, HUB - 48), (MAST, HUB - 48), (MAST, HUB - 5)], 5)
x = 1790
s.line([(MAST + QUARTER + 10, HUB), (x + 22, HUB)], 2, dash=(16, 8), ink=.8)
s.line([(x, GROUND + 14), (x, HUB - 14)], 3)
s.poly([(x, GROUND + 4), (x - 9, GROUND + 24), (x + 9, GROUND + 24)], fill=1, w=0)
s.poly([(x, HUB - 2), (x - 9, HUB - 22), (x + 9, HUB - 22)], fill=1, w=0)
s.label(1860, 974, "BURIED 10-25 CM", anchor="r")

# ---- guys: one of each three runs towards the eye, the others left and right
for level in (140, 315, 490):
    for side in (-1, 1):
        a, b = (MAST + side * 13, level), (MAST + side * 365, GROUND - 6)
        s.line([a, b], 3, ink=.8)
        long = math.dist(a, b)
        k = int(long // (QUARTER / 2)) + 1                 # no piece longer than an eighth of a wavelength
        for i in range(1, k):
            s.circle(a[0] + (b[0] - a[0]) * i / k, a[1] + (b[1] - a[1]) * i / k, 7, fill=.6, w=2, hole=True)
for side in (-1, 1):
    s.poly([(MAST + side * 365 - 16, GROUND - 2), (MAST + side * 365 - 10, GROUND - 16), (MAST + side * 365 + 10, GROUND - 16), (MAST + side * 365 + 16, GROUND - 2)], fill=.4, w=3)
s.label(1560, 236, "GUY WIRES", to=(1433, 218))

# ---- fence: behind hut and mast foot
for x0, x1 in ((1098, 1160), (1316, 1334), (1444, 1516)):
    for y in (GROUND - 30, GROUND - 14):
        s.poly([(x0, y - 1.5), (x1, y - 1.5), (x1, y + 1.5), (x0, y + 1.5)], fill=.7, w=0)
    for i in range(int((x1 - x0) / 11) + 1):
        s.poly([(x0 + 11 * i - 1.5, GROUND - 38), (x0 + 11 * i + 1.5, GROUND - 38), (x0 + 11 * i + 1.5, GROUND - 3), (x0 + 11 * i - 1.5, GROUND - 3)], fill=.7, w=0)

s.save()
