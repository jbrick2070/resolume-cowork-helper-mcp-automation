"""How a VHS deck writes: the tape is pulled out of the cassette, half round a leaning drum, and the heads cross it at 6 degrees.

Left, the deck from above, about to scale (a cassette 187 mm wide, a drum of 62 mm). The tape goes: full reel, erase head, loading post,
drum, loading post, audio and control head, capstan, other reel. Right, one pair of heads, and the tracks they leave. The lean of the
two gaps is drawn three times as large as it is, or nobody would see it."""
import math

from pen import SIGNAL, Sheet, arc_points, turned

s = Sheet("vhs_drum")

# round parts the tape touches: x, y, radius to the middle of the tape line, sense (1 = clockwise as drawn)
SUPPLY, IN, POST1, DRUM, POST2, OUT, TAKE = ((322, 812, 178, 1), (146, 640, 15, 1), (392, 150, 17, 1), (540, 372, 142, -1),
                                             (688, 150, 17, 1), (934, 640, 15, 1), (758, 812, 104, 1))
ROUND = [SUPPLY, IN, POST1, DRUM, POST2, OUT, TAKE]


def tangent(a, b):
    """Where the tape leaves part a and meets part b, with the angle of both points."""
    vx, vy = b[0] - a[0], b[1] - a[1]
    ra, rb = a[2] * a[3], b[2] * b[3]
    f = math.atan2(vy, vx) + math.asin((ra - rb) / math.hypot(vx, vy))
    m = (math.sin(f), -math.cos(f))
    p, q = (a[0] + ra * m[0], a[1] + ra * m[1]), (b[0] + rb * m[0], b[1] + rb * m[1])
    return p, q, math.degrees(math.atan2(p[1] - a[1], p[0] - a[0])), math.degrees(math.atan2(q[1] - b[1], q[0] - b[0]))


LEGS = [tangent(a, b) for a, b in zip(ROUND, ROUND[1:])]


def wrap(c, start, end):
    while (end - start) * c[3] < 0:
        end += 360 * c[3]
    while (end - start) * c[3] > 360:
        end -= 360 * c[3]
    return arc_points(c[0], c[1], c[2], c[2], start, end)


def on(leg, t, off=0.0):
    """A point along a straight run of tape, `off` pixels to its left (the coated side), and the run's direction."""
    (ax, ay), (bx, by) = LEGS[leg][:2]
    d = math.dist((ax, ay), (bx, by))
    ux, uy = (bx - ax) / d, (by - ay) / d
    return (ax + (bx - ax) * t + uy * off, ay + (by - ay) * t - ux * off), math.degrees(math.atan2(uy, ux))


def ring(x, y, r, **how):
    s.poly(arc_points(x, y, r, r, -90, 270, step=2)[:-1], **how)


def pointer(p, angle, size=17):
    s.poly(turned([(p[0] + size, p[1]), (p[0] - size, p[1] - size), (p[0] - size, p[1] + size)], angle, p), fill=1.0, w=0, kind=SIGNAL)


# ---- the cassette and its reels
s.rect(110, 606, 860, 440, r=16, fill=.05, line=6)
for c, first in ((SUPPLY, 20), (TAKE, 50)):
    for r in range(70, int(c[2]) - 4, 11):
        ring(c[0], c[1], r, w=2, ink=.4)
    ring(c[0], c[1], 54, fill=.2, w=5, hole=True)
    for i in range(6):
        a = math.radians(first + 60 * i)
        s.line([(c[0] + 26 * math.cos(a), c[1] + 26 * math.sin(a)), (c[0] + 40 * math.cos(a), c[1] + 40 * math.sin(a))], w=6)
s.label(758, 984, "CASSETTE")

# ---- the drum: an upper half with two pairs of heads
ring(DRUM[0], DRUM[1], DRUM[2] - 8, fill=.12, w=6)
ring(DRUM[0], DRUM[1], 40, fill=.16, w=5, hole=True)
ring(DRUM[0], DRUM[1], 12, fill=.5, w=0)

# ---- the tape, in the direction it runs
s.wire(arc_points(SUPPLY[0], SUPPLY[1], SUPPLY[2], SUPPLY[2], LEGS[0][2] - 250, LEGS[0][2]) + [LEGS[0][1]] + wrap(IN, LEGS[0][3], LEGS[1][2]) + [LEGS[1][1]], w=7, arrow=False)
s.wire(wrap(POST1, LEGS[1][3], LEGS[2][2]) + [LEGS[2][1]] + wrap(DRUM, LEGS[2][3], LEGS[3][2]) + [LEGS[3][1]] + wrap(POST2, LEGS[3][3], LEGS[4][2]), w=7, arrow=False)
s.wire([LEGS[4][0], LEGS[4][1]] + wrap(OUT, LEGS[4][3], LEGS[5][2]) + [LEGS[5][1]] + arc_points(TAKE[0], TAKE[1], TAKE[2], TAKE[2], LEGS[5][3], LEGS[5][3] + 250), w=7, arrow=False)
for leg, t in ((1, .22), (4, .3)):
    p, a = on(leg, t)
    pointer(p, a)

for c in (IN, OUT):
    ring(c[0], c[1], c[2] - 5, fill=.3, w=3, hole=True)
for c in (POST1, POST2):
    ring(c[0], c[1], c[2] - 6, fill=.6, w=4, hole=True)
s.label(540, 60, "LOADING POSTS")
s.line([(424, 84), (398, 132)], w=3, ink=.75)
s.line([(656, 84), (682, 132)], w=3, ink=.75)


def block(leg, t, long, deep, side=1):
    """A fixed head: its face lies on the tape."""
    p, a = on(leg, t, side * (deep / 2 + 6))
    s.poly(turned([(p[0] - long / 2, p[1] - deep / 2), (p[0] + long / 2, p[1] - deep / 2), (p[0] + long / 2, p[1] + deep / 2), (p[0] - long / 2, p[1] + deep / 2)], a, p),
           fill=.3, w=5, hole=True)
    return p


e = block(1, .52, 62, 40)
s.label(40, 320, "ERASE", to=(e[0] - 8, e[1] - 12), anchor="l")
k = block(4, .46, 74, 46)
s.label(1010, 330, "AUDIO +", anchor="m")
s.label(1010, 376, "CONTROL", to=None, anchor="m")
s.line([(910, 362), (k[0] + 14, k[1] - 6)], w=3, ink=.75)
s.dot(k[0] + 14, k[1] - 6, 6)
q, a = on(4, .82, 13)
ring(q[0], q[1], 9, fill=1.0, w=0, hole=True)
s.label(1010, 478, "CAPSTAN")
s.line([(960, 502), (q[0] + 8, q[1] - 8)], w=3, ink=.75)
q, a = on(4, .82, -40)
ring(q[0], q[1], 34, fill=.24, w=5, hole=True)
ring(q[0], q[1], 9, w=4)

# ---- the heads on the drum, drawn after the tape they write on
for i in (0, 180):
    for d in (-9, 9):
        s.poly(turned([(DRUM[0] + 104, DRUM[1] - 6), (DRUM[0] + 136, DRUM[1] - 6), (DRUM[0] + 136, DRUM[1] + 6), (DRUM[0] + 104, DRUM[1] + 6)], 62 + i + d, DRUM[:2]), fill=.8, w=3, kind=SIGNAL)
s.wire(arc_points(DRUM[0], DRUM[1], 76, 76, 205, 335 - 360 + 205 - 205 + 40, step=4)[::1], w=6)
s.label(540, 556, "DRUM 1800 RPM")

# ---- one pair of heads, large
s.label(1500, 60, "ONE PAIR OF HEADS")
for x, lean, words in ((1300, 18, "+6°"), (1620, -18, "-6°")):
    s.rect(x - 105, 122, 210, 176, r=10, fill=.12, line=6)
    g = turned([(x - 5, 108), (x + 5, 108), (x + 5, 312), (x - 5, 312)], lean, (x, 210))
    g = [(px, min(max(py, 125), 295)) for px, py in g]
    s.poly(g, fill=1.0, w=0, kind=SIGNAL)
    for i in range(4):
        for side in (-1, 1):
            s.line([(x + side * 104, 156 + 34 * i), (x + side * 124, 156 + 34 * i)], w=5)
    s.label(x, 346, words)

# ---- and what they leave on the tape
L, R, T, B = 1130, 1860, 470, 890
s.label(1130, 424, "ONE FIELD PER TRACK", anchor="l")
s.rect(L, T, R - L, B - T, fill=.05, line=5)
s.rect(L, T + 10, R - L, 40, fill=.3, line=3)
s.label(1130, 960, "CONTROL TRACK", to=(1210, B - 22), anchor="l")
top, low, wide = T + 66, B - 56, 46
slope = math.tan(math.radians(6))


def cut(y0):
    """The part of the line y = y0 - slope * (x - L) between the two edge tracks."""
    x0, x1 = L, R
    x0 = max(x0, L + (y0 - low) / slope)
    x1 = min(x1, L + (y0 - top) / slope)
    return [(x, y0 - slope * (x - L)) for x in (x0, x1)] if x1 - x0 > 20 else None


n = 0
y = low + (R - L) * slope
while y > top:
    a, b = cut(y - 3), cut(y - wide + 3)
    if a or b:
        for line in (a, b):
            if line:
                s.line(line, w=3, ink=.8)
        middle = cut(y - wide / 2)
        if middle:
            (x0, y0), (x1, y1) = middle
            lean = 18 if n % 2 else -18
            x = x0 + 24
            strokes, clock = len(s.strokes), s.clock
            while x < x1 - 16:
                c = (x, y0 - slope * (x - x0))
                p = turned([(c[0], c[1] - 14), (c[0], c[1] + 14)], lean - 6, c)
                if all(top < py < low for _, py in p):
                    s.line(p, w=4, kind=SIGNAL)
                x += 22
            k = 420 / max(1.0, s.clock - clock)
            for z in s.strokes[strokes:]:
                z["start"], z["end"] = clock + (z["start"] - clock) * k, clock + (z["end"] - clock) * k
            s.clock = clock + 420
    y -= wide
    n += 1
for x in range(L + 20, R - 30, 72):
    s.rect(x, B - 36, 30, 26, fill=.9, line=0, kind=SIGNAL)
s.label(1860, 960, "HALF-INCH TAPE", anchor="r")
s.label(1500, T + 30, "SOUND")
s.save()
