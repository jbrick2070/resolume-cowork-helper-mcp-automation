"""Reel-to-reel tape path from the front: down from the full reel, straight on under the heads, up to the other reel.

Every straight piece of tape is a true tangent between the round parts it touches. Both reels turn anticlockwise; the coated
side of the tape faces the reels and the heads. Heads and capstan stand as far apart as measured (1.2, 1.4 and 1.2 head widths)."""
import math
from contextlib import contextmanager

from pen import SIGNAL, Sheet, arc_points, turned

s = Sheet("tape_path")
TAPE = 860                                            # height of the straight run
R = 285                                               # a 10.5 inch reel
HEAD = 168                                            # width of the record head
CAP = 1262
PLAY, REC, ERASE = CAP - 1.2 * HEAD, CAP - 2.6 * HEAD, CAP - 3.8 * HEAD

# the round parts the tape touches, in the order it meets them: x, y, radius to the middle of the tape line
LIFT = 6                                              # so much smaller are the rollers drawn
SUPPLY, ARM, GUIDE = (530, 345, 250), (280, 722, 28), (420, TAPE - 31, 31)
CAPSTAN, ARM2, TAKE = (CAP, TAPE - 19, 19), (1640, 722, 28), (1390, 345, 172)


@contextmanager
def within(cost):
    """Everything drawn inside takes `cost` on the clock, so that fine detail does not hold up the story."""
    n, c = len(s.strokes), s.clock
    yield
    k = cost / max(1e-6, s.clock - c)
    for q in s.strokes[n:]:
        q["start"], q["end"] = c + (q["start"] - c) * k, c + (q["end"] - c) * k
    s.clock = c + cost


def ring(x, y, r, **how):
    """A circle that stays round when it is small."""
    s.poly(arc_points(x, y, r, r, -90, 270, step=2)[:-1], **how)


# ---- the tape
def tangent(a, b):
    """Where the tape leaves circle a and meets circle b, and the direction (degrees) from their middles to it."""
    vx, vy = b[0] - a[0], b[1] - a[1]
    d = math.hypot(vx, vy)
    p = (a[2] - b[2]) / d
    q = math.sqrt(1 - p * p)
    n = (p * vx / d - q * vy / d, p * vy / d + q * vx / d)
    return (a[0] + a[2] * n[0], a[1] + a[2] * n[1]), (b[0] + b[2] * n[0], b[1] + b[2] * n[1]), math.degrees(math.atan2(n[1], n[0]))


def wrap(c, start, end):
    """Round part c, anticlockwise from start to end."""
    while end > start:
        end -= 360
    return arc_points(c[0], c[1], c[2], c[2], start, end)


ROUND = [SUPPLY, ARM, GUIDE, CAPSTAN, ARM2, TAKE]
LEGS = [tangent(a, b) for a, b in zip(ROUND, ROUND[1:])]


def run(points, flow=None):
    """A piece of tape; flow = how far along its last straight part an arrowhead sits."""
    s.wire(points, w=7, arrow=False)
    if flow:
        a, b = points[-2], points[-1]
        x, y = a[0] + (b[0] - a[0]) * flow, a[1] + (b[1] - a[1]) * flow
        t = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        s.poly(turned([(x + 17, y), (x - 14, y - 15), (x - 14, y + 15)], t, (x, y)), fill=1.0, w=0, kind=SIGNAL)


# ---- the reels
def inside(p, poly):
    hit = False
    for a, b in zip(poly, poly[1:] + poly[:1]):
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < a[0] + (p[1] - a[1]) * (b[0] - a[0]) / (b[1] - a[1]):
            hit = not hit
    return hit


def window(x, y, middle, r0, r1, spoke=30, soft=26):
    """One opening of the reel: two arcs, two edges along the spokes, round corners."""
    a0, a1 = (60 - math.degrees(math.asin(spoke / r)) for r in (r0, r1))
    at = lambda r, a: (x + r * math.cos(math.radians(middle + a)), y + r * math.sin(math.radians(middle + a)))
    d0, d1 = math.degrees(soft / r0), math.degrees(soft / r1)
    between = lambda p, q: (lambda n: ((p[0] + (q[0] - p[0]) * soft / n), (p[1] + (q[1] - p[1]) * soft / n)))(math.dist(p, q))
    corner = lambda p, c, q: [tuple((1 - t) ** 2 * p[k] + 2 * t * (1 - t) * c[k] + t * t * q[k] for k in (0, 1)) for t in (i / 8 for i in range(9))]
    A, B, C, D = at(r1, -a1), at(r1, a1), at(r0, a0), at(r0, -a0)
    return (corner(between(A, D), A, at(r1, -a1 + d1)) + arc_points(x, y, r1, r1, middle - a1 + d1, middle + a1 - d1) + corner(at(r1, a1 - d1), B, between(B, C)) +
            corner(between(C, B), C, at(r0, a0 - d0)) + arc_points(x, y, r0, r0, middle + a0 - d0, middle - a0 + d0) + corner(at(r0, -a0 + d0), D, between(D, A)))


def reel(x, y, pack, first):
    ring(x, y, R, fill=.07, w=7)
    ring(x, y, R - 13, w=2, ink=.6)
    with within(700):
        for i in range(3):
            w = window(x, y, first + 120 * i, 136, 246)
            s.poly(w, w=0, hole=True)
            for r in range(142, min(int(pack), 247), 8):   # the wound tape, seen through the opening
                arc, part = arc_points(x, y, r, r, first + 120 * i - 60, first + 120 * i + 60, step=4), []
                for p in arc + [(-9, -9)]:
                    if inside(p, w):
                        part.append(p)
                    elif len(part) > 1:
                        s.line(part, w=4, ink=.42)
                        part = []
                    else:
                        part = []
            s.poly(w, w=5)
    ring(x, y, 114, fill=.12, w=5, hole=True)
    with within(200):
        ring(x, y, 30, fill=.2, w=5, hole=True)
        for i in range(3):
            a = first + 60 + 120 * i
            s.poly(turned([(x + 28, y - 7), (x + 44, y - 7), (x + 44, y + 7), (x + 28, y + 7)], a, (x, y)), fill=.3, w=4, hole=True)
            ring(x + 78 * math.cos(math.radians(a + 60)), y + 78 * math.sin(math.radians(a + 60)), 9, w=3)


def bar(a, b, half, **how):
    """A flat lever with round ends."""
    t = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    s.poly(arc_points(b[0], b[1], half, half, t - 90, t + 90) + arc_points(a[0], a[1], half, half, t + 90, t + 270), **how)


def spring(a, b, n=7, wide=10):
    t = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    d = math.dist(a, b)
    p = [(a[0], a[1]), (a[0] + 12, a[1])] + [(a[0] + 12 + (d - 24) * (i + .5) / n, a[1] + (wide if i % 2 else -wide)) for i in range(n)] + [(a[0] + d - 12, a[1]), (a[0] + d, a[1])]
    s.line(turned(p, t, a), w=4)


def arm(c, side):
    """Lever, spring and roller of a tension arm; side = 1 if the lever lies to the right of its roller."""
    x, y, r = c[0], c[1], c[2] - LIFT
    pivot, hook, post = (x + side * 136, y - 52), (x + side * 64, y - 22), (x + side * 104, y + 34)
    bar((x, y), pivot, 10, fill=.18, w=5, hole=True)
    ring(pivot[0], pivot[1], 16, fill=.2, w=5, hole=True)
    ring(pivot[0], pivot[1], 5, fill=1.0, w=0)
    with within(110):
        spring(hook, post)
        ring(post[0], post[1], 7, fill=.3, w=4, hole=True)
    ring(x, y, r, fill=.2, w=5, hole=True)
    ring(x, y, 6, fill=1.0, w=0)


def head(x, wide, gap):
    """A head: its face touches the tape at the gap; inside, the split core with its winding."""
    h, k = wide / 2, wide / HEAD
    face = [(x + h * i / 14, TAPE - 5 - 44 * (abs(i) / 14) ** 2.2) for i in range(14, -15, -1)]
    s.poly([(x - h, TAPE - 128), (x + h, TAPE - 128)] + face, fill=.1, w=6, hole=True)
    with within(260):
        for d in (-1, 1):
            p = lambda *q: [(x + d * (gap + a * k * (.88 if wide < HEAD else 1)), TAPE - b) for a, b in q]
            s.poly(p((0, 8), (24, 12), (56, 36), (56, 108), (0, 108), (0, 88), (34, 88), (34, 46), (16, 32), (0, 28)), fill=.28, w=3)
            for i in range(4):
                s.line(p((28, 56 + 8 * i), (62, 56 + 8 * i)), w=4)


# ---- from left to right
reel(SUPPLY[0], SUPPLY[1], SUPPLY[2], 30)
s.label(60, 90, "SUPPLY REEL", to=(338, 134), anchor="l")
run(wrap(SUPPLY, -70, LEGS[0][2]) + [LEGS[0][1]], .7)
s.label(60, 672, "TAPE", to=(257, 672), anchor="l")
arm(ARM, 1)
s.label(60, 822, "TENSION ARM", to=(280, 722), anchor="l")
run([LEGS[0][1]] + wrap(ARM, LEGS[0][2], LEGS[1][2]) + [LEGS[1][1]])
ring(GUIDE[0], GUIDE[1], GUIDE[2] - LIFT, fill=.2, w=5, hole=True)
ring(GUIDE[0], GUIDE[1], 9, w=4)
s.label(GUIDE[0], 936, "TAPE GUIDE")
run([LEGS[1][1]] + wrap(GUIDE, LEGS[1][2], 90) + [(ERASE - 40, TAPE)], .5)

head(ERASE, HEAD / 2, 5)
s.label(ERASE, 936, "ERASE")
run([(ERASE - 40, TAPE), (REC - 76, TAPE)])
ox, oy = (ERASE + REC) / 2, 652
s.rect(ox - 72, oy - 40, 144, 80, r=8, fill=.1, line=6)
s.line([(ox - 54 + i, oy - 22 * math.sin(i / 108 * 9 * 2 * math.pi)) for i in range(109)], w=3)
s.label(REC + 26, oy, "BIAS OSCILLATOR", anchor="l")
s.wire([(ox - 72, oy), (ERASE, oy), (ERASE, TAPE - 128)], w=5)
s.wire([(ox + 72, oy), (REC, oy), (REC, TAPE - 128)], w=5)

with within(260):                                     # no order on the tape before the record head
    lean = (62, -35, 90, 18, -70, 40, -12, 75, -48, 25)
    for i, a in enumerate(lean):
        x = ERASE + 14 + (REC - ERASE - 28) * i / (len(lean) - 1)
        s.line(turned([(x, TAPE + 16), (x, TAPE + 36)], a, (x, TAPE + 26)), w=5)
head(REC, HEAD, 2.5)
s.label(REC, 936, "RECORD")
run([(REC - 76, TAPE), (PLAY - 76, TAPE)])
with within(320):                                     # and order after it
    n = 23
    for i in range(n):
        x = REC + 14 + (CAP - 78 - REC - 14) * i / (n - 1)
        s.line([(x, TAPE + 16), (x, TAPE + 36)], w=5)
head(PLAY, HEAD, 2.5)
s.label(PLAY, 936, "PLAYBACK")
run([(PLAY - 76, TAPE), (CAP, TAPE)])

ring(CAP, TAPE - 19, 16, fill=1.0, w=0, hole=True)
s.label(1300, 742, "CAPSTAN", to=(CAP + 6, TAPE - 28), anchor="l")
px, py, pr = CAP, TAPE + 6 + 68, 68
bar((px, py), (px + 158, py + 50), 15, fill=.14, w=5, hole=True)
ring(px + 158, py + 50, 7, w=4)
ring(px, py, pr, fill=.26, w=6, hole=True)
ring(px, py, 40, fill=.08, w=4, hole=True)
ring(px, py, 12, fill=.3, w=4)
s.label(1450, 905, "PINCH ROLLER", to=(px + 60, 905), anchor="l")

run([(CAP - 2, TAPE)] + wrap(CAPSTAN, 90, LEGS[3][2]) + [LEGS[3][1]], .55)
arm(ARM2, -1)
s.label(1860, 822, "SECOND ARM", to=(1640, 722), anchor="r")
reel(TAKE[0], TAKE[1], TAKE[2], 78)
s.label(1860, 90, "TAKE-UP REEL", to=(1582, 134), anchor="r")
run([LEGS[3][1]] + wrap(ARM2, LEGS[3][2], LEGS[4][2]) + [LEGS[4][1]], .3)
run(wrap(TAKE, LEGS[4][2], -150))
s.save()
