"""Lighthouse lamp with a first-order lens of two panels, 1901 type, cut down the middle.
235 px are one metre. The prisms are constructed, not sketched: every one bends the light that comes from the flame under its own
angle, reflects it once at its back, bends it again and sends it out level. They stand on the parabola that lets no prism shade
the next."""
import math

from pen import LETTER, Sheet, arc_points, bezier

s = Sheet("lighthouse_lens")
X, Y, F, N = 960, 450, 216, 1.51                        # the flame, the focal distance (920 mm), the glass
rad = math.radians
HALF = 28.5                                             # half the angle of the refracting middle
K = F / math.cos(rad(HALF)) * math.cos(rad(HALF / 2)) ** 2


def at_once(*jobs):
    start = end = s.clock
    for job in jobs:
        s.clock = start
        job()
        end = max(end, s.clock)
    s.clock = end


def quick(job, share):
    first, t = len(s.strokes), s.clock
    job()
    for k in s.strokes[first:]:
        k["start"], k["end"] = t + (k["start"] - t) * share, t + (k["end"] - t) * share
    s.clock = t + (s.clock - t) * share


def clear(a, b, wide=16):
    """A gap in whatever a leader has to cross."""
    d = math.dist(a, b)
    n = (-(b[1] - a[1]) / d * wide / 2, (b[0] - a[0]) / d * wide / 2)
    e = (b[0] - (b[0] - a[0]) * 12 / d, b[1] - (b[1] - a[1]) * 12 / d)
    s.poly([(a[0] + n[0], a[1] + n[1]), (e[0] + n[0], e[1] + n[1]), (e[0] - n[0], e[1] - n[1]), (a[0] - n[0], a[1] - n[1])], w=0, hole=True)


def on(points, side):
    """From lens measures (outwards, upwards, from the flame) to the sheet, for the left or the right panel."""
    return [(X + side * a, Y - b) for a, b in points]


def curve(angle):
    r = K / math.cos(rad(angle / 2)) ** 2
    return r * math.cos(rad(angle)), r * math.sin(rad(angle))


# ---------------------------------------------------------------- the glass, worked out once
def slope(h):
    """How far the outer face leans at height h so that the light leaves level."""
    q = math.sin(math.atan2(h, F))
    return q / (math.sqrt(N * N - q * q) - 1)


ZONE = F * math.tan(rad(HALF))
EYE, THIN = 44, 9
bull = []
x = F + THIN
for h in range(EYE, -1, -2):
    bull.append((x, h))
    x += slope(h - 1) * 2
bull = bull[::-1]                                       # axis to edge
bull = [(F, -EYE)] + [(a, -b) for a, b in bull[::-1]] + bull[1:] + [(F, EYE)]
rings = []
for k in range(5):
    a, b = EYE + (ZONE - EYE) * k / 5 + 1, EYE + (ZONE - EYE) * (k + 1) / 5 - 1
    rings.append([(F, a), (F + THIN + (b - a) * slope((a + b) / 2), a), (F + THIN, b), (F, b)])


def meet(p, a, q, b):
    """Where the line through p in direction a crosses the line through q in direction b."""
    ax, ay, bx, by = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
    k = ((q[0] - p[0]) * by - (q[1] - p[1]) * bx) / (ax * by - ay * bx)
    return p[0] + ax * k, p[1] + ay * k


def prisms(count, wide):
    """Each as its three corners and the way of the light in it: in, back, out."""
    out = []
    for k in range(count):
        t = rad(HALF + wide * (k + .5) / count)
        v = curve(HALF + wide * k / count)
        tilt = .11 * t                                  # how far the two faces are turned from square to the light
        bend = tilt - math.asin(math.sin(tilt) / N)
        long = math.hypot(*v) * rad(wide / count) * .98 / math.cos(tilt)
        inner, outer = t + math.pi / 2 - tilt, math.pi / 2 + tilt
        a = (v[0] + long * math.cos(inner), v[1] + long * math.sin(inner))
        b = (v[0] + long * math.cos(outer), v[1] + long * math.sin(outer))
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        out.append(([v, a, b], [meet(m, t - bend, v, inner), m, meet(m, bend, v, outer)]))
    return out


UP, DOWN = prisms(13, 48), prisms(6, 21)
flip = lambda p: [(a, -b) for a, b in p]


# ---------------------------------------------------------------- lamp
s.rect(X - 11, 540, 22, 296, fill=.16, line=4)
s.poly([(X - 20, 488), (X + 20, 488), (X + 20, 524), (X + 34, 532), (X + 34, 544), (X - 34, 544), (X - 34, 532), (X - 20, 524)], fill=.25, w=4, hole=True)
at_once(*[lambda d=d: s.line([(X + d, 484), (X + d, 522)], 2) for d in (-15, -9, -3, 3, 9, 15)])
flame = bezier((X, 404), (X + 8, 432), (X + 24, 446), (X + 17, 470), 14) + bezier((X + 17, 470), (X + 12, 486), (X - 12, 486), (X - 17, 470), 14)[1:]
flame += bezier((X - 17, 470), (X - 24, 446), (X - 8, 432), (X, 404), 14)[1:-1]
s.poly(flame, fill=1.0, w=3, kind=LETTER)
s.label(1000, 646, "LAMP", to=(X + 26, 546), anchor="l")


# ---------------------------------------------------------------- the two panels
def frame(side):
    def edge(off):
        out = []
        for k in range(-52, 80, 3):
            (a, b), (c, d) = curve(abs(k)), curve(abs(k) + .1)
            n = math.hypot(c - a, d - b)
            out.append((a + off * (d - b) / n, math.copysign(b - off * (c - a) / n, k or 1)))
        return out
    s.poly(on(edge(27) + edge(-24)[::-1], side), fill=.08, w=4)
    for u in (1, -1):                                                                      # bronze rings between the zones
        a, b = curve(HALF)
        s.poly(on([(a - 14, u * (b - 3)), (a + 34, u * (b + 1)), (a + 34, u * (b + 8)), (a - 14, u * (b + 4))], side), fill=.3, w=2)


def glass(p, side, fill=.3, w=3):
    s.poly(on(p, side), fill=fill, w=w)


at_once(lambda: frame(-1), lambda: frame(1))
s.label(552, 178, "METAL FRAME", to=(792, 178), anchor="r")
at_once(lambda: glass(bull, 1), lambda: glass(bull, -1))
s.label(1424, Y, "BULLSEYE", to=(X + F + 16, Y), anchor="l")
for r in rings:
    at_once(*[lambda p=p, d=d: glass(p, d, w=2) for p in (r, flip(r)) for d in (-1, 1)])
ry = (rings[1][0][1] + rings[2][0][1]) / 2
s.label(1424, Y - 69, "REFRACTING RINGS", to=(X + F + 12, Y - 69), anchor="l")
quick(lambda: [at_once(lambda: glass(p, -1), lambda: glass(p, 1)) for p, m in UP], .5)
s.label(1424, Y - 199, "UPPER PRISMS", to=(X + 186, Y - 199), anchor="l")
quick(lambda: [at_once(lambda: glass(flip(p), -1), lambda: glass(flip(p), 1)) for p, m in DOWN], .5)
s.label(1424, Y + 180, "LOWER PRISMS", to=(X + 194, Y + 180), anchor="l")


# ---------------------------------------------------------------- light
def ray(way, side):
    a = math.atan2(way[0][1], way[0][0])
    s.wire(on([(46 * math.cos(a), 46 * math.sin(a))] + way + [(900, way[-1][1])], side), w=4)


def middle(angle):
    """Through lens or ring: bent at the flat face, bent again at the outer one."""
    t = math.tan(rad(angle))
    inside = math.tan(math.asin(math.sin(rad(angle)) / N))
    h = F * t
    for p in [bull] + rings + [flip(r) for r in rings]:
        ys = [q[1] for q in p]
        for a, b in zip(p, p[1:]):                       # where it meets an outer face
            if a[0] > F and b[0] > F and abs(b[1] - a[1]) > .5:
                for k in range(21):
                    x, y = a[0] + (b[0] - a[0]) * k / 20, a[1] + (b[1] - a[1]) * k / 20
                    if abs(h + (x - F) * inside - y) < .8:
                        return [(F, h), (x, y)]
    return [(F, h), (F + 14, h + 14 * inside)]


for t in (9, 24):
    at_once(*[lambda t=t * u, d=d: ray(middle(t), d) for u in (-1, 1) for d in (-1, 1)])
at_once(*[lambda k=k, d=d: ray(UP[k][1], d) for k in (2, 6, 10) for d in (-1, 1)])
at_once(*[lambda k=k, d=d: ray(flip(DOWN[k][1]), d) for k in (1, 5) for d in (-1, 1)])
s.label(60, Y + 69, "BEAMS", anchor="l")
s.line([(X - 34, Y), (X - F + 4, Y)], 3)
for a, d in ((X - 30, -1), (X - F, 1)):
    s.poly([(a, Y), (a + 18 * d, Y - 7), (a + 18 * d, Y + 7)], fill=1.0, w=0)
s.label(552, Y, "FOCUS 920 MM", to=(X - F, Y), anchor="r")

# ---------------------------------------------------------------- ring gear, float, bath
R = 206
s.rect(X - R, 688, 2 * R, 18, fill=.2, line=4, hole=True)
at_once(*[lambda k=k: s.line([(X + R * math.sin(rad(k * 6)), 690), (X + R * math.sin(rad(k * 6)), 704)], 2, ink=.7) for k in range(-14, 15)])
for d in (-1, 1):
    a, b = X + d * 107, X + d * 161
    s.poly([(X + d * 126, 706), (X + d * 142, 706), (X + d * 142, 732), (X + d * 126, 732)], fill=.3, w=3)
    for w, f, l in ((0, .3, 4), (8, 0, 2)):
        s.rect(min(a, b) + w, 732 + w, 54 - 2 * w, 78 - 2 * w, fill=f, line=l, hole=True)
for d in (-1, 1):
    trough = [(81, 720), (93, 720), (93, 824), (175, 824), (175, 720), (187, 720), (187, 836), (81, 836)]
    trough = [(X + d * a, b) for a, b in trough]
    s.poly(trough, fill=.14, w=0)
    quick(lambda: s.hatch(trough, gap=11, angle=45, w=2, ink=.6), .1)
    s.poly(trough, w=4)
clear((708, 756), (X - 134, 756))
s.label(700, 756, "FLOAT RING", to=(X - 134, 756), anchor="r")
at_once(*[lambda d=d: s.line([(X + d * a, b) for a, b in ((168, 742), (168, 817), (100, 817), (100, 742))], 6, kind=LETTER) for d in (-1, 1)])
clear((708, 836), (X - 158, 818))
s.label(700, 836, "MERCURY BATH", to=(X - 158, 818), anchor="r")
at_once(lambda: s.rect(X - 170, 850, 18, 168, fill=.14, line=3), lambda: s.rect(X + 152, 850, 18, 168, fill=.14, line=3))
s.rect(X - 200, 836, 400, 14, fill=.2, line=4, hole=True)


# ---------------------------------------------------------------- weight and clockwork
def gear(x, y, r, teeth, hub):
    p = []
    for k in range(teeth):
        for a, q in ((0, r - 4), (.25, r - 4), (.35, r + 4), (.65, r + 4), (.75, r - 4)):
            t = 2 * math.pi * (k + a) / teeth
            p.append((x + q * math.cos(t), y + q * math.sin(t)))
    s.poly(p, fill=.2, w=3, hole=True)
    s.circle(x, y, hub, fill=.3, w=3)


s.rect(X - 36, 950, 72, 68, r=5, fill=.25, line=5)
s.line([(X - 36, 964), (X + 36, 964)], 2)
clear((X - 192, 984), (X - 140, 984))
s.label(X - 200, 984, "DRIVE WEIGHT", to=(X - 30, 984), anchor="r")
s.line([(X, 950), (X, 916)] + arc_points(X + 16, 916, 16, 16, 180, 270) + [(1300, 900)], 4)
s.circle(X + 16, 916, 11, fill=.2, w=3)
s.rect(1152, 862, 214, 156, r=6, fill=.08, line=5)
gear(1300, 932, 52, 28, 32)
s.circle(1300, 932, 6, fill=1, w=0)
gear(1234, 974, 26, 14, 8)
gear(1187, 952, 24, 13, 7)
s.label(1392, 984, "CLOCKWORK", anchor="l")
px = X + R + 21
s.rect(px - 4, 704, 8, 226, fill=.3, line=3, hole=True)
s.rect(px - 18, 686, 36, 22, fill=.25, line=3, hole=True)
at_once(*[lambda k=k: s.line([(px + 18 * math.sin(rad(k)), 688), (px + 18 * math.sin(rad(k)), 706)], 2, ink=.8) for k in (-55, -30, -10, 10, 30, 55)])

# ---------------------------------------------------------------- from above
PX, PY, Q = 252, 906, 98.3 / K
for d in (-1, 1):
    bow = [(curve(abs(t))[0] * Q, math.copysign(curve(abs(t))[1] * Q, t)) for t in range(-54, 55, 6)]
    s.poly([(PX + d * a, PY + b) for a, b in bow] + [(PX + d * (a + 13), PY + b) for a, b in bow[::-1]], fill=.3, w=4)
s.circle(PX, PY, 9, fill=1.0, w=0, kind=LETTER)
at_once(*[lambda t=t, d=d: s.wire([(PX + d * 16 * math.cos(rad(t)), PY + 16 * math.sin(rad(t))), (PX + d * curve(t)[0] * Q, PY + curve(abs(t))[1] * Q * (1 if t > 0 else -1)),
                                   (PX + d * 190, PY + curve(abs(t))[1] * Q * (1 if t > 0 else -1))], w=4) for t in (-28, 0.01, 28) for d in (-1, 1)])
s.label(PX, 768, "TWO PANELS", to=(PX + 80, PY - 104), anchor="m")
for a in (100, 280):                                                                       # it turns
    way = arc_points(PX, PY, 92, 92, a, a - 40 + 14)
    s.line(way, 4)
    e, q = way[-1], rad(a - 26)
    u = (math.sin(q), -math.cos(q))
    s.poly([(e[0] + 18 * u[0], e[1] + 18 * u[1]), (e[0] + 9 * u[1], e[1] - 9 * u[0]), (e[0] - 9 * u[1], e[1] + 9 * u[0])], fill=1.0, w=0)

# ---------------------------------------------------------------- one prism, large
LX, LY, LR, Z = 1722, 886, 130, 6.6
p, way = UP[9]
mx, my = (min(q[0] for q in p) + p[0][0]) / 2 + 1, (p[0][1] + max(q[1] for q in p)) / 2 + 1
big = lambda q: (LX + (q[0] - mx) * Z, LY - (q[1] - my) * Z)
s.circle(LX, LY, LR, fill=.06, w=4)
s.label(LX, 714, "ONE PRISM", anchor="m")
shape = [big(q) for q in p]
s.poly(shape, fill=.2, w=0)
quick(lambda: s.hatch(shape, gap=13, angle=60, w=2, ink=.4), .2)
s.poly(shape, w=5)
e, m, q = map(big, way)
t = math.atan2(way[0][1], way[0][0])
k = next(k for k in range(400) if math.dist((e[0] - k * math.cos(t), e[1] + k * math.sin(t)), (LX, LY)) > LR - 8)
s.wire([(e[0] - k * math.cos(t), e[1] + k * math.sin(t)), e, m, q, (LX + math.sqrt((LR - 8) ** 2 - (q[1] - LY) ** 2), q[1])], w=6)
s.save()
