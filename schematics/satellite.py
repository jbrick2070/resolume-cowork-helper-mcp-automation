"""Three-axis communications satellite, 1976 type.
Above: seen from Earth at true proportions (1.09 px = 1 cm). Below: one signal on its way from dish to dish, tube cut open."""
import math

from pen import Sheet, arc_points

s = Sheet("satellite")


def at_once(*jobs):
    """Small things that belong together appear together."""
    start = end = s.clock
    for job in jobs:
        s.clock = start
        job()
        end = max(end, s.clock)
    s.clock = end


def rounded(points, r):
    """The same way with round corners."""
    out = [points[0]]
    for a, b, c in zip(points, points[1:], points[2:]):
        p, q = math.dist(a, b), math.dist(b, c)
        k = min(r, p / 2, q / 2)
        u = (b[0] + (a[0] - b[0]) * k / p, b[1] + (a[1] - b[1]) * k / p)
        v = (b[0] + (c[0] - b[0]) * k / q, b[1] + (c[1] - b[1]) * k / q)
        out += [tuple((1 - t) ** 2 * u[i] + 2 * t * (1 - t) * b[i] + t * t * v[i] for i in (0, 1)) for t in (j / 8 for j in range(9))]
    return out + [points[-1]]


def pipe(way, wide, fill=.14, w=3):
    """A waveguide along a way: two walls, and whatever lies behind it is hidden."""
    left, right = [], []
    for i, p in enumerate(way):
        a, b = way[max(i - 1, 0)], way[min(i + 1, len(way) - 1)]
        d = math.dist(a, b) or 1
        n = (-(b[1] - a[1]) / d * wide / 2, (b[0] - a[0]) / d * wide / 2)
        left.append((p[0] + n[0], p[1] + n[1]))
        right.append((p[0] - n[0], p[1] - n[1]))
    s.poly(left + right[::-1], fill=fill, w=0, hole=True)
    at_once(lambda: s.line(left, w), lambda: s.line(right, w))


# ---------------------------------------------------------------- above: seen from Earth
X, Y, R, FLAT = 960, 268, 100, 91
a = math.degrees(math.acos(FLAT / R))
s.poly(arc_points(X, Y, R, R, -180 + a, -a) + arc_points(X, Y, R, R, a, 180 - a), fill=.12, w=6)


def reflector(y):
    s.circle(X, y, 38, fill=.16, w=4, hole=True)
    at_once(*[lambda t=t: s.line([(X + 9 * math.cos(t), y + 9 * math.sin(t)), (X + 36 * math.cos(t), y + 36 * math.sin(t))], 2, ink=.55)
              for t in (math.pi * k / 6 for k in range(12))])
    s.line([(X + 50, y), (X + 9, y)], 4)                                                   # the hooked feed
    s.circle(X, y, 9, w=4, hole=True)


reflector(Y - 57)
reflector(Y + 57)
s.label(1096, 452, "TWO REFLECTORS", to=(992, Y + 68), anchor="l")

wx, wy = 896, Y - 38                                                                      # momentum wheel
s.circle(wx, wy, 20, fill=.2, w=4, hole=True)
at_once(*[lambda t=t: s.line([(wx + 5 * math.cos(t), wy + 5 * math.sin(t)), (wx + 18 * math.cos(t), wy + 18 * math.sin(t))], 2)
          for t in (math.pi * k / 3 + .3 for k in range(6))])
s.dot(wx, wy, 5)
s.label(826, 86, "MOMENTUM WHEEL", to=(wx - 6, wy - 14), anchor="r")
s.rect(wx - 11, Y + 18, 22, 22, fill=.2, line=3, hole=True)                               # earth sensor
s.circle(wx, Y + 29, 5, fill=.9, w=0)
s.line([(wx, Y + 17), (wx, wy + 21)], 3)
s.label(800, 452, "EARTH SENSOR", to=(wx - 6, Y + 35), anchor="l")


def jets(side):
    for t in (-22, -11, 0, 11, 22):
        c, d = math.sin(math.radians(t)), side * math.cos(math.radians(t))
        p, q = (X + c * (R + 1), Y + d * (R + 1)), (X + c * (R + 17), Y + d * (R + 17))
        s.poly([(p[0] - 2, p[1]), (p[0] + 2, p[1]), (q[0] + 6, q[1]), (q[0] - 6, q[1])], fill=.3, w=2)
        for k in range(3):
            s.dot(X + c * (R + 25 + 8 * k), Y + d * (R + 25 + 8 * k), 2.4 - .4 * k)


at_once(lambda: jets(-1), lambda: jets(1))
s.label(X, 86, "THRUSTERS", anchor="m")

for side in (-1, 1):                                                                       # wing drive, then the wing
    x0, x1 = X + side * FLAT, X + side * (FLAT + 83)
    s.poly([(x0, Y - 5), (x1, Y - 5), (x1, Y + 5), (x0, Y + 5)], fill=.3, w=3)
    at_once(lambda: s.line([(x0, Y - 14), (x1, Y - 58)], 3), lambda: s.line([(x0, Y + 14), (x1, Y + 58)], 3))
s.label(1096, 86, "WING DRIVE", to=(X + FLAT + 40, Y - 7), anchor="l")


def wing(x, y=Y - 71, wide=714, high=142, n=14):
    step = wide / n
    for i in range(0, n, 2):
        s.poly([(x + i * step, y), (x + (i + 1) * step, y), (x + (i + 1) * step, y + high), (x + i * step, y + high)], fill=.17, w=0)
    s.rect(x, y, wide, high, fill=.09, line=5)
    at_once(*[lambda i=i: s.line([(x + i * step, y), (x + i * step, y + high)], 3) for i in range(1, n)])
    at_once(*[lambda i=i: s.line([(x + (i + .5) * step, y), (x + (i + .5) * step, y + high)], 2, ink=.4) for i in range(n)],
            *[lambda j=j: s.line([(x, y + high * j / 5), (x + wide, y + high * j / 5)], 2, ink=.4) for j in range(1, 5)])


at_once(lambda: wing(X - FLAT - 83 - 714), lambda: wing(X + FLAT + 83))
s.label(1491, 146, "SOLAR WINGS", anchor="m")

# ---------------------------------------------------------------- below: the signal
C = 770


def dish(v, side, half=160, f=105):
    """A bowl in profile, open towards `side`, its deepest point at v; with the ribs that carry it."""
    bowl = [(v + side * y * y / (4 * f), C + y) for y in range(-half, half + 1, 8)]
    back = [(v - side * (9 - 3 * abs(y) / half) + side * y * y / (4 * f), C + y) for y in range(-half, half + 1, 8)]
    s.poly(bowl + back[::-1], fill=.3, w=4)
    at_once(*[lambda y=y, d=d: s.line([(v - side * 9 + side * y * y / (4 * f), C + d * y), (v - side * 34, C + d * (y * .24 + 4))], 2, ink=.8)
              for y in (50, 82, 114, 146) for d in (-1, 1)])
    s.rect(min(v - side * 9, v - side * 38), C - 42, 29, 84, fill=.3, line=3, hole=True)


def horn(x, side):
    """Feed horn at x, its mouth towards `side`."""
    s.poly([(x, C - 7), (x + side * 24, C - 17), (x + side * 24, C + 17), (x, C + 7)], fill=.3, w=3, hole=True)


def head(x, y, r=22):
    s.poly([(x, y), (x - r, y - r * .5), (x - r, y + r * .5)], fill=1.0, w=0, kind=128)


RAYS = (-132, -76, 76, 132)
LV, RV, F = 255, 1650, 105
dish(LV, -1)


def coming(y):
    x = LV - y * y / (4 * F)
    if y > 0:                                                                             # a gap where the leader of FEED HORN passes
        s.wire([(60, C + y), (130, C + y)], w=3, arrow=False)
    s.wire([(60 if y < 0 else 148, C + y), (x, C + y), (LV - F + 6, C + y * .06)], w=3, arrow=False)
    head(x - 26, C + y, 18)


at_once(*[lambda y=y: coming(y) for y in RAYS])                                            # from Earth to the bowl, to the focus
way = rounded([(128, C), (104, C), (104, 578), (312, 578), (312, C), (346, C)], 24)
pipe(way, 16)
horn(128, 1)
s.label(60, 990, "FEED HORN", to=(139, C + 10), anchor="l")
s.wire([(150, C)] + way, w=4, arrow=False)

s.rect(346, C - 72, 160, 144, r=8, fill=.12, line=6, hole=True)                           # receiver: short waves in, longer waves out
wave = [(346, C)] + [(362 + i, C - 30 * math.sin(i / 48 * 6 * math.pi)) for i in range(0, 49, 1)]
wave += [(410 + i, C - 30 * math.sin(i / 80 * 4 * math.pi)) for i in range(1, 81)] + [(506, C), (548, C)]
s.wire(wave, w=4)
s.label(426, 890, "RECEIVER 14 GHZ", anchor="m")

s.poly([(556, C - 24), (632, C - 24), (632, C - 56), (694, C - 56), (694, C + 56), (632, C + 56), (632, C + 24), (556, C + 24)], fill=.12, w=5, hole=True)
at_once(*[lambda k=k: s.line([(646 + 9 * k, C - 46), (652 + 9 * k, C - 12)], 3) for k in range(4)],
        *[lambda k=k: s.line([(646 + 9 * k, C + 46), (652 + 9 * k, C + 12)], 3) for k in range(4)])
s.label(598, 668, "DRIVER TUBE 20 W", anchor="m")

# the big tube: 45.7 cm long, 10.2 cm at the gun end, 25 cm across the drum
L, T = 755, 78
s.poly([(L, C - T), (1140, C - T), (1140, C - 191), (1455, C - 191), (1455, C + 191), (1140, C + 191), (1140, C + T), (L, C + T)], fill=.08, w=6)
cup = arc_points(842, C, 44, 44, 132, 228)
s.poly(cup + [(792, C - 33), (792, C + 33)], fill=.3, w=4)                                 # cathode
for side in (-1, 1):
    s.rect(833, C + side * 30 - 17, 12, 34, fill=.3, line=3)                               # anode, cut through
s.label(800, 632, "ELECTRON GUN", to=(806, C - 30), anchor="l")
s.wire([(774, Y + 74), (774, C - 26)], w=4, arrow=False, dash=(16, 10))
s.wire(rounded([(774, C - 22), (774, C), (796, C)], 10), w=4, arrow=False)                            # current from the wing

N, X0, P = 7, 864, 36.5
for side in (-1, 1):
    at_once(*[lambda k=k: s.rect(X0 + P * k + 4, C + side * 62 - 10, P - 8, 20, fill=.24, line=2) for k in range(N)])
    s.line([(X0 - 8, C + side * 47), (X0 + P * N + 8, C + side * 47)], 3)
for k in range(N + 1):
    slot = 0 if k in (0, N) else 1 if k % 2 else -1                                       # the slots lie by turns above and below
    top, low = (C - 24 if slot == 1 else C - 47), (C + 24 if slot == -1 else C + 47)
    at_once(lambda: s.rect(X0 + P * k - 4, top, 8, C - 9 - top, fill=.3, line=2), lambda: s.rect(X0 + P * k - 4, C + 9, 8, low - C - 9, fill=.3, line=2))
s.label(984, 916, "SLOW-WAVE LINE", to=(X0 + P * 3.5, C + 62), anchor="m")

plates = [(1186 + 24 * k, 50 + 7 * k) for k in range(9)]                                   # collector: ten electrodes
for x, hole in plates:
    at_once(*[lambda d=d: s.poly([(x - 20, C + d * 172), (x - 14, C + d * 172), (x + 5, C + d * hole), (x, C + d * hole)], fill=.3, w=2) for d in (-1, 1)])
s.poly([(1402, C - 172), (1420, C - 100), (1420, C - 16), (1384, C), (1420, C + 16), (1420, C + 100), (1402, C + 172), (1412, C + 172), (1430, C + 100), (1430, C - 100), (1412, C - 172)], fill=.3, w=2)
at_once(lambda: s.line([(816, C - 22), (850, C - 4)], 2), lambda: s.line([(816, C + 22), (850, C + 4)], 2))
s.wire([(800, C), (1152, C)], w=3, arrow=False, dash=(7, 7))                               # the beam
at_once(*[lambda x=x, h=h * d: s.wire([(1152, C), (x + 2, C + h)], w=3, arrow=False)
          for x, h in plates[::2] for d in (-1, 1)], lambda: s.wire([(1152, C), (1382, C)], w=3, arrow=False))
s.label(1486, 948, "COLLECTOR", to=(1417, 890), anchor="l")

# the wave: into the gun end, winding through the cavities, stronger in every one, out before the collector
mid = [X0 + P * (k + .5) for k in range(N)]
coil = [(556 + i, C - 13 * math.sin(i / 60 * 10 * math.pi)) for i in range(61)]                # along the driver's helix, out before its collector
s.wire([(548, C)] + coil + rounded([(616, C), (622, C), (622, C + 104), (mid[0], C + 104), (mid[0], C + 47)], 16), w=4, arrow=False)
for k in range(N):
    up = k % 2 == 0
    a, b = (C + 35, C - 35) if up else (C - 35, C + 35)
    way = [(mid[k], C + 47) if k == 0 else (mid[k] - P / 2, a), (mid[k], a), (mid[k], b), (mid[k] + P / 2, b)] if k < N - 1 else [(mid[k] - P / 2, a), (mid[k], a), (mid[k], C - 60)]
    s.wire(rounded(way, 10), w=4 + k, arrow=False)
way = rounded([(mid[-1], C - 60), (mid[-1], 540), (1802, 540), (1802, C), (1777, C)], 28)
pipe(way, 24)
dish(RV, 1)
horn(1777, -1)
s.wire(way + [(1757, C)], w=10, arrow=False)


def going(y):
    x = RV + y * y / (4 * F)
    if y < 0:                                                                             # these two pass behind the waveguide
        s.wire([(RV + F - 6, C + y * .06), (x, C + y), (1788, C + y)], w=6, arrow=False)
        s.wire([(1816, C + y), (1860, C + y)], w=6)
    else:
        s.wire([(RV + F - 6, C + y * .06), (x, C + y), (1860, C + y)], w=6)


at_once(*[lambda y=y: going(y) for y in RAYS])
s.line([(L, 984), (L, 996), (1455, 996), (1455, 984)], 3, ink=.75)
s.label((L + 1455) / 2, 996, "WAVE TUBE 200 W", anchor="m")
s.save()
