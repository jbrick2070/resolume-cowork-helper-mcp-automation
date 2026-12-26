"""Ribbon microphone: the front opened, the ribbon from the side, a cut seen from above, and what it hears.

The ribbon keeps its true outline (2 by 0.27 inches). Cut and pattern share one middle line and one direction: front is
down, so the line of the null runs through both pole pieces.
"""
import math

from pen import SIGNAL, Sheet, arc_points

s = Sheet("ribbon_microphone")

polar = lambda x, y, r, a: (x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a)))


# ---- symbols
def strokes(points, gap=16, w=2.2, ink=.55, angle=45):
    """Cut metal: slanted hairlines, clipped to the shape, drawn at one go."""
    c, n = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    flat = [(x * c + y * n, -x * n + y * c) for x, y in points]
    v = min(p[1] for p in flat) + gap / 2
    while v < max(p[1] for p in flat):
        xs = sorted(a[0] + (v - a[1]) * (b[0] - a[0]) / (b[1] - a[1]) for a, b in zip(flat, flat[1:] + flat[:1]) if (a[1] <= v) != (b[1] <= v))
        for a, b in zip(xs[::2], xs[1::2]):
            s.poly([(u * c - t * n, u * n + t * c) for u, t in ((a, v - w / 2), (b, v - w / 2), (b, v + w / 2), (a, v + w / 2))], fill=ink, w=0)
        v += gap


def rounded(x0, y0, x1, y1, r):
    return arc_points(x0 + r, y0 + r, r, r, 180, 270) + arc_points(x1 - r, y0 + r, r, r, 270, 360) + arc_points(x1 - r, y1 - r, r, r, 0, 90) + arc_points(x0 + r, y1 - r, r, r, 90, 180)


def coil(x0, x1, y, turns, side):
    """A lying winding from x0 to x1; side=1 hangs down, -1 stands up."""
    r = (x1 - x0) / turns / 2
    return [(x0 + r * (2 * i + 1) - r * math.cos(math.radians(a)), y + side * min(1.2 * abs(r), 16) * math.sin(math.radians(a))) for i in range(turns) for a in range(0, 181, 20)]


# ---- front view: magnet, pole pieces, ribbon
X, UP, DOWN = 325, 150, 650
HALF = (DOWN - UP) * .27 / 2 / 2                         # half the ribbon's width, true to its length
P = HALF + 9                                             # where the pole pieces begin
A, B = P + 62, P + 132                                   # the arms of the magnet
s.poly([(X - B, 300), (X - A, 300), (X - A, 736), (X + A, 736), (X + A, 300), (X + B, 300)] + arc_points(X + B - 34, 772, 34, 34, 0, 90) + arc_points(X - B + 34, 772, 34, 34, 90, 180), fill=.14, w=5)
for side in (-1, 1):
    s.rect(min(X + side * P, X + side * A), 168, A - P, 464, fill=.28, line=5)
s.rect(X - HALF, UP, 2 * HALF, DOWN - UP, fill=.3, line=4)
FOLDS = 25
for i in range(1, FOLDS):
    y = UP + (DOWN - UP) * i / FOLDS
    s.poly([(X - HALF, y - 1.2), (X + HALF, y - 1.2), (X + HALF, y + 1.2), (X - HALF, y + 1.2)], fill=.9, w=0)
for y in (UP - 32, DOWN):
    s.rect(X - 62, y, 124, 32, r=5, fill=.5, line=4, hole=True)
    for side in (-1, 1):
        s.circle(X + side * 44, y + 16, 8, w=3, hole=True)
        s.line([(X + side * 44 - 5, y + 21), (X + side * 44 + 5, y + 11)], 3)

# ---- transformer in its shield, in the case
s.rect(118, 862, 414, 158, r=16, line=4)
s.rect(X - 100, 878, 200, 126, r=6, line=9)
for y in (932, 942):
    s.line([(X - 60, y), (X + 76, y)], 4)
s.line([(X - 60, 986), (X - 60, 968)] + coil(X - 60, X + 76, 968, 10, -1) + [(X + 76, 986)], 5)
s.dot(X - 60, 986, 6)
s.dot(X + 76, 986, 6)
s.label(590, 941, "TRANSFORMER", to=(X + 104, 941), anchor="l")

# ---- wind screen
outer, inner = rounded(96, 66, 554, 852, 76), rounded(118, 88, 532, 830, 56)
for angle in (45, -45):
    strokes(outer + outer[:1] + inner + inner[:1], 13, 2, .4, angle)
s.line(outer, 4, close=True)
s.line(inner, 3, close=True, dash=(16, 8))
s.label(600, 92, "WIND SCREEN", to=(546, 118), anchor="l")

# ---- the ribbon from the side
S = 640
for y in (UP, DOWN):
    s.line([(562, y), (S - 26, y)], 2, dash=(16, 8), ink=.8)
s.line([(S + (0 if i in (0, 2 * FOLDS) else 13 if i % 2 else -13), UP + (DOWN - UP) * i / (2 * FOLDS)) for i in range(2 * FOLDS + 1)], 4)
for y in (UP - 32, DOWN):
    s.rect(S - 22, y, 18, 32, fill=.5, line=4)
    s.rect(S + 4, y, 18, 32, fill=.5, line=4)
s.label(700, 168, "END CLAMPS", to=(S + 24, UP - 14), anchor="l")
s.label(700, 262, "RIBBON", to=(S + 16, 262), anchor="l")
s.label(712, 788, "CORRUGATIONS", to=(S + 15, 588), anchor="l")

# ---- cut, seen from above
C, M = 988, 540
for side in (-1, 1):
    arm = [(C + side * a, M + b) for a, b in ((178, -100), (232, -100), (232, 100), (178, 100))]
    pole = [(C + side * a, M + b) for a, b in ((178, -126), (92, -62), (92, 62), (178, 126))]
    s.poly(arm, fill=.1, w=4)
    strokes(arm, 14, angle=45 * side)
    s.poly(pole, fill=.22, w=5)
    strokes(pole, 14, angle=-45 * side)
s.label(C - 134, 372, "POLE PIECE N")
s.label(C + 134, 372, "POLE PIECE S")
s.label(C - 160, 712, "MAGNET", to=(C - 205, M + 84), anchor="m")
for y in (-46, -19, 19, 46):
    s.line([(C - 90, M + y), (C + 74, M + y)], 3)
    s.poly([(C + 90, M + y), (C + 70, M + y - 8), (C + 70, M + y + 8)], fill=1, w=0)
s.label(C + 26, 712, "MAGNETIC FIELD", to=(C + 52, M + 47), anchor="l")
s.line([(C - 80, M), (C + 80, M)], 8)

# ---- sound comes from the front and from behind
for side in (1, -1):
    for r in (190, 145, 100):
        s.arc(C, M + side * 470, 290 - r, -90 * side - 22, -90 * side + 22, w=5, kind=SIGNAL)
    s.wire([(C, M + side * 250), (C, M + side * 9)], 7)

# ---- the ribbon's own current: out at one end, through the transformer, back in at the other
s.wire([(X + 62, UP - 16), (516, UP - 16), (516, 908), (X + 60, 908)] + coil(X + 60, X - 44, 908, 4, 1) + [(X - 44, DOWN + 34)], 5)

# ---- what it hears: two circles
O, R = 1555, 295
s.circle(O, M, R, w=3, ink=.8)
for a in range(0, 360, 15):
    s.line([polar(O, M, R, a), polar(O, M, R - (24 if a % 45 == 0 else 13), a)], 3, ink=.8)
for a in (45, 135, 225, 315):
    s.line([(O, M), polar(O, M, R - 30, a)], 2, ink=.5)
s.line([(O, M - R + 26), (O, M + R - 26)], 2, ink=.6)
s.circle(O, M + R / 2, R / 2, fill=.2, w=6, start=-90)
s.label(O, M + R + 42, "FRONT 0°")
s.circle(O, M - R / 2, R / 2, fill=.2, w=6, start=90)
s.label(O, M - R - 42, "BACK 180°")
s.line([(O - R + 26, M), (O + R - 26, M)], 4, dash=(16, 8))
s.label(O + 192, M - 34, "NULL 90°")
s.save()
