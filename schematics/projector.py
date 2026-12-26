"""Film path of a 16 mm sound projector: film from the upper reel through the gate to the lower one, light straight across.

Reels and the way of the film from the picture opening to the sound drum are at one scale: 26 pictures of 7.62 mm between them.
Gate, claw, teeth and film are enlarged. The film stops and goes only between the two loops."""
import math
from contextlib import contextmanager

from pen import SIGNAL, Sheet, arc_points, bezier, turned

s = Sheet("projector")
R = 178                                               # a 400 foot reel, 178 mm across
MM = 2 * R / 178.0
Y = 510                                               # the light
GATE = 770                                            # the film in the gate
TOP, END = 380, 620                                   # the gate plates

# the round parts: x, y, radius to the middle of the film
FEED, SPR1 = (1375, 240, 156), (960, 205, 46)
DRUM, SPR2, SNUB, TAKE = (934, 786, 56), (1110, 874, 46), (1262, 940, 28), (1490, 822, 104)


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


# ---- film and wheels. Sense -1 = the wheel turns anticlockwise, 1 = clockwise
def tangent(a, sa, b, sb):
    """The straight film from wheel a to wheel b: two points, and the angles at which it leaves a and meets b."""
    ra, rb = -sa * a[2], -sb * b[2]                   # an anticlockwise wheel lies left of the film's way
    vx, vy = b[0] - a[0], b[1] - a[1]
    d = math.hypot(vx, vy)
    p = (ra - rb) / d
    q = math.sqrt(1 - p * p)
    n = (p * vx / d - q * vy / d, p * vy / d + q * vx / d)
    P, Q = (a[0] + ra * n[0], a[1] + ra * n[1]), (b[0] + rb * n[0], b[1] + rb * n[1])
    ang = lambda c, z: math.degrees(math.atan2(z[1] - c[1], z[0] - c[0]))
    return P, Q, ang(a, P), ang(b, Q)


def wrap(c, start, end, sense):
    while (end - start) * sense < 0:
        end += 360 * sense
    while (end - start) * sense > 360:
        end -= 360 * sense
    return arc_points(c[0], c[1], c[2], c[2], start, end)


def length(points):
    return sum(math.dist(a, b) for a, b in zip(points, points[1:]))


def film(points, *flow):
    """Film; flow = arrowheads, as parts of the whole length."""
    s.wire(points, w=7, arrow=False)
    whole = length(points)
    for f in flow:
        left = f * whole
        for a, b in zip(points, points[1:]):
            d = math.dist(a, b)
            if left <= d and d:
                x, y = a[0] + (b[0] - a[0]) * left / d, a[1] + (b[1] - a[1]) * left / d
                t = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
                s.poly(turned([(x + 16, y), (x - 13, y - 14), (x - 13, y + 14)], t, (x, y)), fill=1.0, w=0, kind=SIGNAL)
                break
            left -= d


def inside(p, poly):
    hit = False
    for a, b in zip(poly, poly[1:] + poly[:1]):
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < a[0] + (p[1] - a[1]) * (b[0] - a[0]) / (b[1] - a[1]):
            hit = not hit
    return hit


def window(x, y, middle, r0, r1, spoke=17, soft=17):
    """One of four openings of a reel: two arcs, two edges along the spokes, round corners."""
    a0, a1 = (45 - math.degrees(math.asin(spoke / r)) for r in (r0, r1))
    at = lambda r, a: (x + r * math.cos(math.radians(middle + a)), y + r * math.sin(math.radians(middle + a)))
    d0, d1 = math.degrees(soft / r0), math.degrees(soft / r1)
    toward = lambda p, q: tuple(p[k] + (q[k] - p[k]) * soft / math.dist(p, q) for k in (0, 1))
    corner = lambda p, c, q: [tuple((1 - t) ** 2 * p[k] + 2 * t * (1 - t) * c[k] + t * t * q[k] for k in (0, 1)) for t in (i / 8 for i in range(9))]
    A, B, C, D = at(r1, -a1), at(r1, a1), at(r0, a0), at(r0, -a0)
    return (corner(toward(A, D), A, at(r1, -a1 + d1)) + arc_points(x, y, r1, r1, middle - a1 + d1, middle + a1 - d1) + corner(at(r1, a1 - d1), B, toward(B, C)) +
            corner(toward(C, B), C, at(r0, a0 - d0)) + arc_points(x, y, r0, r0, middle + a0 - d0, middle - a0 + d0) + corner(at(r0, -a0 + d0), D, toward(D, A)))


def reel(x, y, pack, first):
    """Four openings; the wound film shows as rings behind them."""
    ring(x, y, R, fill=.07, w=7)
    ring(x, y, R - 10, w=2, ink=.6)
    with within(480):
        for i in range(4):
            w = window(x, y, first + 90 * i, 76, 152)
            s.poly(w, w=0, hole=True)
            for r in range(82, min(int(pack), 152), 8):
                part = []
                for p in arc_points(x, y, r, r, first + 90 * i - 45, first + 90 * i + 45, step=3) + [(-9, -9)]:
                    if inside(p, w):
                        part.append(p)
                    else:
                        if len(part) > 1:
                            s.line(part, w=4, ink=.42)
                        part = []
            s.poly(w, w=5)
        ring(x, y, R / 2.8, fill=.12, w=5, hole=True)
        ring(x, y, 13, fill=.25, w=5, hole=True)
        s.rect(x - 5, y - 25, 10, 12, line=4)


def sprocket(c, turn=0):
    """Twelve teeth; they reach through the film."""
    x, y, r = c
    r -= 7
    p = []
    for i in range(12):
        a = turn + 30 * i
        p += arc_points(x, y, r, r, a - 23, a - 7, step=4)
        p += [(x + (r + 13) * math.cos(math.radians(a + q)), y + (r + 13) * math.sin(math.radians(a + q))) for q in (-2.4, 2.4)]
        p += [(x + r * math.cos(math.radians(a + 7)), y + r * math.sin(math.radians(a + 7)))]
    s.poly(p, fill=.2, w=4, hole=True)
    ring(x, y, r * .55, w=3)
    ring(x, y, 8, fill=.3, w=4)


def roller(x, y, r):
    ring(x, y, r, fill=.2, w=5, hole=True)
    ring(x, y, 4, fill=1.0, w=0)


def bar(a, b, half, **how):
    t = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    s.poly(arc_points(b[0], b[1], half, half, t - 90, t + 90) + arc_points(a[0], a[1], half, half, t + 90, t + 270), **how)


def spring(a, b, n=7, wide=9):
    t = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    d = math.dist(a, b)
    s.line(turned([a, (a[0] + 9, a[1])] + [(a[0] + 9 + (d - 18) * (i + .5) / n, a[1] + (wide if i % 2 else -wide)) for i in range(n)] +
                  [(a[0] + d - 9, a[1]), (a[0] + d, a[1])], t, a), w=4)


def lens(x, h, left, right, edge=8, **how):
    """A lens in section; left and right = how far its faces bulge (negative = hollow)."""
    n = 16
    l = [(x - edge / 2 - left * (1 - (i / n * 2 - 1) ** 2), Y - h + 2 * h * i / n) for i in range(n + 1)]
    r = [(x + edge / 2 + right * (1 - (i / n * 2 - 1) ** 2), Y + h - 2 * h * i / n) for i in range(n + 1)]
    s.poly(l + r, fill=.14, w=5, hole=True)
    with within(70):
        s.hatch(l + r, gap=11, angle=-45, w=2, ink=.5)


# ---- film from the upper reel to the gate
out1 = tangent(FEED, 1, SPR1, 1)
reel(FEED[0], FEED[1], FEED[2], 20)
s.label(1860, 90, "FEED REEL", to=(1510, 125), anchor="r")
film(wrap(FEED, -60, out1[2], 1) + [out1[1]], .72)
sprocket(SPR1, 7)
s.label(970, 92, "FEED SPROCKET", to=(970, 176), anchor="l")
px, py = SPR1[0] + 66 * math.cos(math.radians(118)), SPR1[1] + 66 * math.sin(math.radians(118))
half = (SPR1[0] - SPR1[2] - GATE) / 2                 # the loop: half an ellipse between sprocket and gate
loop1 = arc_points(GATE + half, SPR1[1], half, 128, 0, -180) + [(GATE, TOP)]
film(wrap(SPR1, out1[3], 180, 1) + loop1[1:], .8)
roller(px, py, 13)
s.label(690, 110, "UPPER LOOP", to=(778, 148), anchor="r")

# ---- the light as far as the film
LAMP, MID = 252, 925                                  # the light crosses over inside the lens
mirror = arc_points(LAMP, Y, 174, 174, 118, 242) + arc_points(LAMP, Y, 190, 190, 242, 118)
s.poly(mirror, fill=.16, w=5)
with within(150):
    s.hatch(mirror, gap=13, angle=45, w=2, ink=.6)
s.poly(arc_points(LAMP, Y - 52, 50, 50, 180, 360) + [(LAMP + 50, Y + 70), (LAMP + 30, Y + 104), (LAMP - 30, Y + 104), (LAMP - 50, Y + 70)], fill=.1, w=5)
s.rect(LAMP - 36, Y + 104, 72, 42, r=6, fill=.3, line=5)
s.line([(LAMP - 16, Y + 104), (LAMP - 26, Y + 18), (LAMP - 26, Y)] + [(LAMP - 26 + 52 * (i + .5) / 7, Y + (15 if i % 2 else -15)) for i in range(7)] +
       [(LAMP + 26, Y), (LAMP + 26, Y + 18), (LAMP + 16, Y + 104)], w=4)
s.label(LAMP, 704, "LAMP")
C1, C2, WIDE = 408, 472, 84
at = lambda x: WIDE * (MID - x) / (MID - C2)          # half the width of the light between condenser and lens
SHUT, S0, BEFORE = (620, 372), 200, 562
s.poly([(LAMP + 34, Y - 8), (C1, Y - WIDE), (C2, Y - WIDE), (MID, Y), (C2, Y + WIDE), (C1, Y + WIDE), (LAMP + 34, Y + 8)], fill=.1, w=0, kind=SIGNAL)
lens(C1, 104, 0, 24)
lens(C2, 104, 24, 0)
for d in (0, -1, 1):
    s.wire([(LAMP + 34, Y + 8 * d), (C1, Y + WIDE * d), (C2, Y + WIDE * d), (BEFORE, Y + d * at(BEFORE))], w=6 if d == 0 else 4, arrow=False)
disc = lambda r, a: (SHUT[0] + 48 * r * math.cos(math.radians(a)), SHUT[1] + S0 * r * math.sin(math.radians(a)))
s.line([(SHUT[0] - 66, SHUT[1]), (SHUT[0] + 66, SHUT[1])], w=8)
s.line([disc(1, a) for a in range(0, 361, 5)], w=2, ink=.7)
for m in (0, 180):
    s.poly([disc(.13, m - 60), disc(.13, m + 60)] + [disc(1, m + 42 - 6 * i) for i in range(15)], fill=.28, w=5)
s.circle(SHUT[0], SHUT[1], 9, 26, fill=.3, w=4, hole=True)
s.label(500, 262, "SHUTTER", to=(584, 316), anchor="r")
for d in (0, -1, 1):
    s.wire([(BEFORE, Y + d * at(BEFORE)), (GATE, Y + d * at(GATE))], w=6 if d == 0 else 4, arrow=False)

# ---- the gate, the claw
HOLE = 35
for x0, x1, spans in ((GATE - 27, GATE - 8, ((TOP, Y - HOLE), (Y + HOLE, 556), (608, END))), (GATE + 8, GATE + 27, ((TOP, Y - HOLE), (Y + HOLE, END)))):
    for y0, y1 in spans:
        plate = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        s.poly(plate, fill=.16, w=4, hole=True)
        with within(60):
            s.hatch(plate, gap=12, angle=45, w=2, ink=.6)
s.label(850, 392, "GATE", to=(GATE + 27, 392), anchor="l")
film([(GATE, TOP), (GATE, END)])
bar((722, 582), (640, 604), 9, fill=.18, w=5, hole=True)
ring(640, 604, 17, fill=.2, w=5, hole=True)
ring(640, 604, 5, fill=1.0, w=0)
s.poly([(712, 562), (GATE + 5, 565), (GATE + 5, 572), (730, 576), (730, 588), (GATE + 5, 591), (GATE + 5, 598), (712, 602)], fill=.3, w=5, hole=True)
s.label(540, 650, "CLAW", to=(668, 597), anchor="r")

# ---- the light from the film to the screen
s.rect(850, Y - 64, 150, 128, r=6, fill=.08, line=6)
s.rect(888, Y - 75, 74, 11, fill=.3, line=4)
s.rect(888, Y + 64, 74, 11, fill=.3, line=4)
lens(890, 52, 13, 13)
lens(960, 52, 13, 3)
s.label(925, 622, "LENS")
FAR = 88
s.poly([(MID, Y), (1860, Y - FAR), (1860, Y + FAR)], fill=.12, w=0, kind=SIGNAL)
s.wire([(GATE, Y), (1860, Y)], w=6)
for d in (-1, 1):
    s.wire([(GATE, Y + d * at(GATE)), (MID, Y), (1860, Y - d * FAR)], w=4)

# ---- the lower loop, as long as it must be: 26 pictures from the opening to where the sound is read
meet, READ = 168, 152
mx, my = DRUM[0] + DRUM[2] * math.cos(math.radians(meet)), DRUM[1] + DRUM[2] * math.sin(math.radians(meet))
ux, uy = math.cos(math.radians(meet - 90)), math.sin(math.radians(meet - 90))
lead = lambda b: (bezier((GATE, END), (GATE, END + 30), (GATE - b, END + 32), (GATE - b, END + 62), 16) +
                  bezier((GATE - b, END + 62), (GATE - b, END + 100), (GATE + 4, END + 116), (GATE + 38, END + 118), 20)[1:] +
                  bezier((GATE + 38, END + 118), (GATE + 74, END + 120), (mx - 34 * ux, my - 34 * uy), (mx, my), 16)[1:])
want = 26 * 7.62 * MM - (END - Y)
lo, hi = 0.0, 120.0
for _ in range(40):
    b = (lo + hi) / 2
    whole = length(lead(b)) + math.radians(meet - READ) * DRUM[2]
    lo, hi = (b, hi) if whole < want else (lo, b)
print("gate to sound: %.1f pictures, loop %.0f wide" % ((whole + END - Y) / MM / 7.62, b))
film(lead(b))
s.label(655, 722, "LOWER LOOP", to=(GATE - b, END + 64), anchor="r")

# ---- the sound
ring(DRUM[0], DRUM[1], DRUM[2] - 7, fill=.12, w=6, hole=True)
s.label(1010, 700, "SOUND DRUM", to=(956, 752), anchor="l")
ry = DRUM[1] + DRUM[2] * math.sin(math.radians(READ))
sx = 640
ring(sx, ry, 30, fill=.12, w=5)
s.rect(sx - 64, ry - 16, 36, 32, r=4, fill=.3, line=5)
s.line([(sx - 28, ry - 8), (sx - 4, ry - 14)] + [(sx - 4 + (9 if i % 2 else -5), ry - 11 + 5.5 * i) for i in range(5)] + [(sx - 4, ry + 14), (sx - 28, ry + 8)], w=3)
s.label(sx - 14, ry + 74, "SOUND LAMP")
s.wire([(sx + 14, ry), (DRUM[0] - 8, ry)], w=4)
s.rect(DRUM[0] - 8, ry - 17, 24, 34, r=4, fill=.3, line=4)

# ---- and down to the lower reel
o2, o3, o4 = tangent(DRUM, -1, SPR2, 1), tangent(SPR2, 1, SNUB, -1), tangent(SNUB, -1, TAKE, -1)
film(wrap(DRUM, meet, o2[2], -1) + [o2[1]], .75)
roller(DRUM[0] + 78 * math.cos(math.radians(104)), DRUM[1] + 78 * math.sin(math.radians(104)), 16)
sprocket(SPR2, 0)
s.label(1110, 1000, "TAKE-UP SPROCKET", to=(1110, 918))
film(wrap(SPR2, o2[3], o3[2], 1) + [o3[1]])
roller(SPR2[0] + 66 * math.cos(math.radians(-66)), SPR2[1] + 66 * math.sin(math.radians(-66)), 13)
bar((SNUB[0], SNUB[1]), (1214, 870), 8, fill=.18, w=4, hole=True)
ring(1214, 870, 12, fill=.2, w=4, hole=True)
with within(100):
    spring((1244, 834), (1244, 902))
    s.line([(1228, 832), (1260, 832)], w=5)
roller(SNUB[0], SNUB[1], SNUB[2] - 6)
s.label(1302, 760, "TENSION ROLLER", to=(1274, 924), anchor="r")
reel(TAKE[0], TAKE[1], TAKE[2], 50)
s.label(1860, 990, "TAKE-UP REEL", to=(1610, 954), anchor="r")
film(wrap(SNUB, o3[3], o4[2], -1) + [o4[1]], .6)
film(wrap(TAKE, o4[3], -60, -1))
s.save()
