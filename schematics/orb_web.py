"""Garden cross spider and its orb web, thread by thread in the order the spider lays them."""
import math
import random

from pen import LETTER, SIGNAL, Sheet, smooth

s = Sheet("orb_web")
chance = random.Random(7)
HX, HY = 665, 500                                       # the hub, above the middle of the web
A, B, C, D, E, F, G = (370, 196), (970, 188), (1105, 470), (985, 880), (650, 985), (330, 905), (215, 520)
FRAME = [A, B, C, D, E, F, G]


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


def clear(a, b, wide=11):
    """A gap in the threads a leader has to cross."""
    d = math.dist(a, b)
    n = (-(b[1] - a[1]) / d * wide / 2, (b[0] - a[0]) / d * wide / 2)
    e = (b[0] - (b[0] - a[0]) * 12 / d, b[1] - (b[1] - a[1]) * 12 / d)
    s.poly([(a[0] + n[0], a[1] + n[1]), (e[0] + n[0], e[1] + n[1]), (e[0] - n[0], e[1] - n[1]), (a[0] - n[0], a[1] - n[1])], w=0, hole=True)


def at(angle, r):
    return HX + r * math.cos(angle), HY + r * math.sin(angle)


def reach(angle):
    """From the hub to the frame in this direction."""
    c, d = math.cos(angle), math.sin(angle)
    best = 1e9
    for p, q in zip(FRAME, FRAME[1:] + FRAME[:1]):
        ex, ey = q[0] - p[0], q[1] - p[1]
        k = c * ey - d * ex
        if abs(k) > 1e-9:
            r = ((p[0] - HX) * ey - (p[1] - HY) * ex) / k
            t = ((p[0] - HX) * d - (p[1] - HY) * c) / k
            if r > 0 and -.001 <= t <= 1.001:
                best = min(best, r)
    return best


# 28 radii: one to every corner of the frame, the others between them, about 13 degrees apart
corner = [math.atan2(p[1] - HY, p[0] - HX) for p in FRAME]
SPOKES, first = [], []
for k, n in enumerate((7, 3, 4, 3, 3, 4, 4)):
    a, b = corner[k], corner[(k + 1) % 7]
    while b < a:
        b += 2 * math.pi
    if k in (0, 1, 2, 4, 6):
        first.append(len(SPOKES))
    SPOKES += [a + (b - a) * (i + (chance.uniform(-.09, .09) if i else 0)) / n for i in range(n)]
LONG = [reach(a) for a in SPOKES]
COUNT = len(SPOKES)

# ---------------------------------------------------------------- 1 bridge, 2 first spokes, 3 frame, 4 radii
bridge = [(70 + 1106 * t, 114 + 26 * (1 - (2 * t - 1) ** 2)) for t in (i / 30 for i in range(31))]
on_bridge = lambda x: 114 + 26 * (1 - (2 * (x - 66) / 1110 - 1) ** 2)
s.dot(70, 114, 9)
s.line(bridge, 5)
s.dot(1176, 114, 9)
s.label(470, 78, "1 BRIDGE LINE", anchor="m")
hub = (HX, HY)
s.line([(A[0] - 72, on_bridge(A[0] - 72)), A, hub], 4)
s.line([(B[0] + 78, on_bridge(B[0] + 78)), B, hub], 4)
s.line([hub, E, (E[0] - 2, 1016)], 4)
at_once(lambda: s.line([hub, G, (66, 552)], 4), lambda: s.line([hub, C, (1172, 462)], 4))
at_once(*[lambda p=p: s.dot(p[0], p[1], 8) for p in ((E[0] - 2, 1014), (68, 552), (1172, 462))])
clear((319, 262), (424, 250))
s.label(60, 262, "2 FIRST SPOKES", to=(425, 250), anchor="l")


def spoke(k):
    s.line([at(SPOKES[k], chance.uniform(13, 22)), at(SPOKES[k], LONG[k])], 2.5, ink=.85)


rest = [k for k in range(COUNT) if k not in first]
side = lambda lo, hi: [k for k in rest if lo <= k < hi]
s.line([A, B], 4)
quick(lambda: [spoke(k) for k in (3, 4, 2, 5, 1, 6)], .7)
at_once(lambda: s.line([A, G], 4), lambda: s.line([B, C], 4))
s.label(60, 690, "3 FRAME", to=(G[0] + (F[0] - G[0]) * .44, G[1] + (F[1] - G[1]) * .44), anchor="l")
right, left = side(7, 14), side(17, 28)[::-1]
quick(lambda: [at_once(*[lambda k=k: spoke(k) for k in pair]) for pair in zip(right[:4], left[:4])], .7)
at_once(lambda: s.line([G, F, (244, 1000)], 4), lambda: s.line([C, D, (1058, 962)], 4))
at_once(lambda: s.dot(244, 1000, 8), lambda: s.dot(1058, 962, 8))
at_once(lambda: s.line([F, E], 4), lambda: s.line([D, E], 4))
quick(lambda: [spoke(k) for k in right[4:] + left[4:] + side(14, 17)], .7)
k = 19
p = at(SPOKES[k], LONG[k] - 26)
s.label(430, 1003, "4 RADII", to=p, anchor="m")

# ---------------------------------------------------------------- 5 hub, 6 what is left of the auxiliary spiral
net = []
for i in range(COUNT * 3 + 1):
    net.append(at(SPOKES[i % COUNT], 9 + 27 * i / (COUNT * 3) + chance.uniform(-4, 4)))
s.line(net, 2.5)
NAME5 = s.clock                                         # time for its name, which is written over the threads that come later
s.clock += 260
quick(lambda: [s.line([at(SPOKES[i], chance.uniform(8, 20)), at(SPOKES[(i + 2) % COUNT], chance.uniform(20, 34))], 2) for i in range(0, COUNT, 4)], .5)
s.line([net[-1]] + [at(SPOKES[i % COUNT], 37 + 41 * i / (COUNT * 2)) for i in range(1, COUNT * 2 + 1)], 2.5)
NAME6 = s.clock
s.clock += 320

# ---------------------------------------------------------------- 7 capture spiral, from the edge inwards
INNER, STEP, TURNS = 106, 14.5, 15


def soft(values, n):
    for _ in range(n):
        values = [(values[i - 1] + 2 * values[i] + values[(i + 1) % len(values)]) / 4 for i in range(len(values))]
    return values


ROUND = [INNER + TURNS * STEP * (.80 + .26 * (1 + math.sin(a)) / 2) for a in SPOKES]
ROUND = soft([min(r, .92 * d) for r, d in zip(ROUND, LONG)], 1)
ROOM = []                                               # the free space outside the round turns counts only below, and less towards the sides
for a, d, r in zip(SPOKES, LONG, ROUND):
    u = max(0.0, min(1.0, (math.sin(a) + .2) / .95))
    ROOM.append(r + max(0.0, .93 * d - r) * u * u * (3 - 2 * u))
threads = []


def loops():
    """Back and forth below, where the frame leaves room outside the round turns."""
    rows = {}
    low = [k for k in range(COUNT) if math.sin(SPOKES[k]) > -.12]
    n = 1
    while True:
        runs, run = [], []
        for k in low + [None]:
            if k is not None and ROOM[k] > ROUND[k] + n * STEP * 1.12:
                run.append(k)
            else:
                if len(run) > 1:
                    runs.append(run)
                run = []
        if not runs:
            return rows
        rows[n] = runs
        n += 1


ROWS = loops()


def build(n, run):
    """First the rows further out within this run, then the row itself, starting from the nearer end."""
    for inner in ROWS.get(n + 1, []):
        if inner[0] in run:
            build(n + 1, inner)
    way = [at(SPOKES[k], ROUND[k] + n * STEP * 1.12 + chance.uniform(-1, 1)) for k in run]
    if threads and math.dist(threads[-1][-1], way[-1]) < math.dist(threads[-1][-1], way[0]):
        way.reverse()
    if threads and math.dist(threads[-1][-1], way[0]) < 90:
        threads[-1] += way
    else:
        threads.append(way)


for run in ROWS.get(1, []):
    build(1, run)
start = min(range(COUNT), key=lambda k: math.dist(threads[-1][-1], at(SPOKES[k], ROUND[k])))
spiral = []
for i in range(COUNT * TURNS + 1):
    k = (start + i) % COUNT
    f = 1 - i / (COUNT * TURNS)
    spiral.append(at(SPOKES[k], INNER + (ROUND[k] - INNER) * f + chance.uniform(-.8, .8)))
threads[-1] += spiral


def silk(way, w=3, bead=3.2, every=23):
    """A sticky thread: the line, and drops that appear with it."""
    t = s.clock
    s.wire(way, w=w, arrow=False)
    end, whole, done, due = s.clock, sum(math.dist(a, b) for a, b in zip(way, way[1:])), 0.0, every / 2
    for a, b in zip(way, way[1:]):
        d = math.dist(a, b)
        while due < done + d:
            u = (due - done) / d
            s.clock = t + (end - t) * due / whole
            x, y = a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u
            s.poly([(x + bead * math.cos(k * math.pi / 4), y + bead * math.sin(k * math.pi / 4)) for k in range(8)], fill=1.0, w=0, kind=SIGNAL)
            due += every
        done += d
    s.clock = end


for way in threads:
    silk(way)
s.label(860, 1003, "7 CAPTURE SPIRAL", to=(842, 838), anchor="m")
now = s.clock
s.clock = NAME6
clear((282, 350), at(math.pi * 1.13, 78))
s.label(60, 350, "6 AUX SPIRAL", to=at(math.pi * 1.13, 77), anchor="l")
s.clock = NAME5
clear((1042, 262), at(-.27, 44))
s.label(1050, 262, "5 HUB", to=at(-.27, 43), anchor="l")
s.clock = now


# ---------------------------------------------------------------- the spider: head down, seen from its back
def limb(points, wide, fill=.12, w=3, bands=True):
    """A jointed leg: every segment a tapered piece, darker towards its joints."""
    for (a, b), (u, v) in zip(zip(points, points[1:]), zip(wide, wide[1:])):
        d = math.dist(a, b) or 1
        n = (-(b[1] - a[1]) / d, (b[0] - a[0]) / d)
        piece = lambda p, q: [(a[0] + (b[0] - a[0]) * t + n[0] * o * (u + (v - u) * t), a[1] + (b[1] - a[1]) * t + n[1] * o * (u + (v - u) * t))
                              for t, o in ((p, 1), (q, 1), (q, -1), (p, -1))]
        s.poly(piece(0, 1), fill=fill, w=w, hole=True)
        if bands and d > 40:
            s.poly(piece(.7, 1), fill=.3, w=0)


def egg(x, y, rx, ry, lean, n=60):
    """An oval, wider (lean > 0) or narrower towards the bottom."""
    out = []
    for i in range(n):
        t = 2 * math.pi * i / n - math.pi / 2
        out.append((x + rx * math.cos(t) * (1 + lean * math.sin(t)), y + ry * math.sin(t)))
    return out


SX = 1530
LEGS = [[(56, 704), (78, 722), (87, 731), (150, 808), (164, 838), (166, 912), (138, 968), (121, 996)],
        [(66, 682), (92, 694), (103, 700), (204, 748), (229, 772), (262, 852), (270, 918), (264, 948)],
        [(68, 652), (92, 658), (102, 661), (165, 674), (187, 680), (232, 694), (268, 718), (282, 736)],
        [(58, 622), (82, 606), (91, 598), (178, 520), (196, 490), (226, 408), (234, 328), (226, 290)]]
WIDE = [14, 13, 12, 12, 11, 9, 6, 3]


def leg(points, d):
    way = [(SX + d * x, y) for x, y in points]
    limb(way, WIDE)
    for a, b, n in ((way[4], way[5], 5), (way[5], way[6], 5)):                              # bristles
        k = math.dist(a, b)
        u = ((b[0] - a[0]) / k, (b[1] - a[1]) / k)
        for i in range(1, n):
            p = (a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n)
            for o in (-1, 1):
                q = (p[0] - u[1] * o * 7, p[1] + u[0] * o * 7)
                s.line([q, (q[0] - u[1] * o * 8 + u[0] * 7, q[1] + u[0] * o * 8 + u[1] * 7)], 2, ink=.7)


shield = egg(SX, 655, 80, 88, -.22)
quick(lambda: [at_once(lambda: leg(p, -1), lambda: leg(p, 1)) for p in LEGS], .35)
for d in (-1, 1):                                                                          # palps and jaws
    limb([(SX + d * x, y) for x, y in ((38, 724), (52, 744), (58, 756), (66, 790), (64, 806), (54, 838), (44, 856))], [8, 8, 7, 7, 6, 6, 5], bands=False)
    s.poly([(SX + d * x, y) for x, y in smooth([(5, 736), (36, 734), (38, 768), (24, 792), (8, 788), (5, 736)], 8)], fill=.25, w=4, hole=True)
    s.line([(SX + d * x, y) for x, y in smooth([(28, 786), (20, 800), (6, 798)], 6)], 4)
s.poly(shield, fill=.18, w=5, hole=True)
s.line([(SX, 628), (SX, 664)], 4)
at_once(*[lambda d=d, x=x, y=y: s.line([(SX + d * 12, 650 + (y - 650) * .15), (SX + d * x, y)], 2, ink=.6) for d in (-1, 1) for x, y in ((56, 628), (60, 660), (50, 692))],
        *[lambda d=d: s.line(smooth([(SX + d * 14, 676), (SX + d * 30, 702), (SX + d * 32, 728)], 6), 2, ink=.6) for d in (-1, 1)])
s.label(1110, 598, "CEPHALOTHORAX", to=(SX - 58, 632), anchor="l")
s.label(SX, 930, "JAWS + PALPS", to=(SX, 806), anchor="m")
s.label(1860, 1000, "EIGHT LEGS", to=(SX + 266, 890), anchor="r")
for d in (-1, 1):
    s.poly([(SX + d * 3, 236), (SX + d * 4, 200), (SX + d * 13, 194), (SX + d * 26, 238)], fill=.3, w=4)
s.poly(egg(SX, 402, 121, 182, .17), fill=.14, w=6, hole=True)
at_once(*[lambda d=d, r=r: s.line(smooth([(SX + d * 121 * r * w, y) for w, y in ((.62, 280), (.86, 340), (1.0, 410), (.98, 470), (.78, 525))], 6), 2, ink=.35)
          for d in (-1, 1) for r in (.86,)])
s.label(1196, 250, "ABDOMEN", to=(SX - 88, 340), anchor="l")
for x, y, rx, ry in ((0, 350, 7, 15), (0, 388, 9, 17), (0, 430, 11, 18), (0, 472, 9, 18), (0, 510, 7, 14),      # the cross
                     (-26, 432, 10, 8), (-50, 428, 10, 7), (26, 432, 10, 8), (50, 428, 10, 7)):
    s.circle(SX + x, y, rx, ry, fill=1.0, w=0, kind=LETTER)
s.label(1860, 220, "WHITE CROSS", to=(SX + 16, 384), anchor="r")
s.label(1592, 120, "SPINNERETS", to=(SX + 17, 208), anchor="l")
silk(smooth([(SX, 196), (SX - 4, 150), (SX - 20, 100), (SX - 26, 62)], 10), w=4, bead=4)

# ---------------------------------------------------------------- and waiting on the hub
small = lambda x, y, d: (HX + d * x * .23, HY + (y - 640) * .17)
for points in LEGS:
    for d in (-1, 1):
        way = [small(x, y, d) for x, y in points[2:]]
        for p, q in zip(way, way[1:]):
            clear(p, (q[0] + (q[0] - p[0]) * .9, q[1] + (q[1] - p[1]) * .9), 9)
for points in LEGS:
    at_once(*[lambda d=d: s.line([(HX + d * 5, HY + 2)] + [small(x, y, d) for x, y in points[2:]], 3.5, kind=LETTER) for d in (-1, 1)])
for shape in (egg(HX, HY + 7, 9, 11, -.2, 20), egg(HX, HY - 16, 15, 20, .17, 24)):
    s.poly(shape, w=6, ink=0)
    s.poly(shape, fill=1, w=0, kind=LETTER)
s.save()
