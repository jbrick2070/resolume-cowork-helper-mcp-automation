"""Main station of a northern warning line, about 1957, seen from a little above.
Everything stands on one plan in feet and is put into perspective by eye(); u runs along the buildings, away from the dome,
t across them towards the viewer, h up. The dome is 55 ft wide and stands on a 50 ft tower, the buildings are 400 by 28 by 10 ft."""
import math
import random

from pen import SIGNAL, Sheet, arc_points, smooth

s = Sheet("radar_station")
chance = random.Random(3)
FOCAL, FAR, SIDE, EYE, HORIZON = 1500, 222, 40, 74, 262
TURN = math.radians(51)
U, T = (-math.cos(TURN), math.sin(TURN)), (-math.sin(TURN), -math.cos(TURN))


def see(x, z, h):
    """From feet (right, away, up, from the foot of the tower) to the sheet."""
    d = z + FAR
    return 960 + FOCAL * (x + SIDE) / d, HORIZON + FOCAL * (EYE - h) / d


def eye(u, t, h):
    return see(u * U[0] + t * T[0], u * U[1] + t * T[1], h)


def at_once(*jobs):
    start = end = s.clock
    for job in jobs:
        s.clock = start
        job()
        end = max(end, s.clock)
    s.clock = end


PARTS = {}


def part(name, job):
    """Things are drawn from the back to the front; tell() then puts them into the order of the story."""
    first, s.clock = len(s.strokes), 0.0
    job()
    PARTS[name] = s.strokes[first:], s.clock


def tell(*names):
    assert sorted(names) == sorted(PARTS), set(names) ^ set(PARTS)
    now = 0.0
    for name in names:
        for k in PARTS[name][0]:
            k["start"], k["end"] = k["start"] + now, k["end"] + now
        now += PARTS[name][1]
    s.clock = now


def quick(job, share):
    first, t = len(s.strokes), s.clock
    job()
    for k in s.strokes[first:]:
        k["start"], k["end"] = t + (k["start"] - t) * share, t + (k["end"] - t) * share
    s.clock = t + (s.clock - t) * share


def clear(a, b, wide=14):
    d = math.dist(a, b)
    n = (-(b[1] - a[1]) / d * wide / 2, (b[0] - a[0]) / d * wide / 2)
    e = (b[0] - (b[0] - a[0]) * 12 / d, b[1] - (b[1] - a[1]) * 12 / d)
    s.poly([(a[0] + n[0], a[1] + n[1]), (e[0] + n[0], e[1] + n[1]), (e[0] - n[0], e[1] - n[1]), (a[0] - n[0], a[1] - n[1])], w=0, hole=True)


# ---------------------------------------------------------------- far away: airstrip, fuel tanks
def strip():
    a, b = 1010, 1110
    left = lambda z: -(z + FAR) * 900 / FOCAL - SIDE      # where the sheet ends
    s.poly([see(left(a), a, 0), see(40, a, 0), see(40, b, 0), see(left(b), b, 0)], fill=.2, w=2)
    for k in range(-740, 40, 60):
        s.dot(*see(k, a - 14, 0), 2.5)


def aircraft(x, z=1040, k=1.28):
    """Two engines, tail wheel, from the side."""
    x, y = see(x, z, 0)
    p = lambda pts: [(x + a * k, y - b * k) for a, b in pts]
    s.poly(p(smooth([(-32, 11), (-28, 15), (-14, 17), (6, 13), (30, 8), (32, 6), (20, 5), (-10, 6), (-26, 7), (-32, 11)], 5)), fill=.3, w=3, hole=True)
    s.poly(p([(22, 9), (28, 20), (33, 20), (32, 7)]), fill=.3, w=3, hole=True)
    s.poly(p([(-22, 9), (-22, 6), (2, 7), (2, 9)]), fill=1, w=2)
    s.line(p([(-24, 13), (-24, 2)]), 2)
    s.line(p([(-14, 7), (-15, 1)]), 3)
    s.dot(*p([(-15, 1.5)])[0], 3.5)
    s.dot(*p([(27, 3)])[0], 2)


def tank(x, z, r=15, high=24):
    base, top = see(x, z, 0), see(x, z, high)
    k = FOCAL / (z + FAR)
    ry = r * k * .16
    s.poly(arc_points(base[0], base[1], r * k, ry, 0, 180) + arc_points(top[0], top[1], r * k, ry, 180, 360), fill=.16, w=4, hole=True)
    s.circle(top[0], top[1], r * k, ry, fill=.26, w=3)


# ---------------------------------------------------------------- the two trains and the bridge
def train(t0, n=25, first=-16, deck=5, high=10, wide=28, module=16):
    a, b, top = t0 + wide / 2, t0 - wide / 2, deck + high
    last = first + n * module
    s.poly([eye(first, a, 0), eye(last, a, 0), eye(last, a, deck), eye(first, a, deck)], w=0, hole=True)
    s.poly([eye(first, a, 0), eye(first, b, 0), eye(first, b, deck), eye(first, a, deck)], w=0, hole=True)
    at_once(*[lambda k=k: s.line([eye(first + k * module, a, 0), eye(first + k * module, a, deck)], max(2, 5 - k * .2)) for k in range(n + 1)],
            *[lambda q=q: s.line([eye(first, q, 0), eye(first, q, deck)], 4) for q in (t0, b)])
    s.poly([eye(first, a, deck), eye(last, a, deck), eye(last, a, top), eye(first, a, top)], fill=.14, w=4, hole=True)
    s.poly([eye(first, a, top), eye(last, a, top), eye(last, b, top), eye(first, b, top)], fill=.24, w=4, hole=True)
    s.poly([eye(first, a, deck), eye(first, b, deck), eye(first, b, top), eye(first, a, top)], fill=.08, w=4, hole=True)
    at_once(*[lambda k=k: s.line([eye(first + k * module, a, deck), eye(first + k * module, a, top), eye(first + k * module, b, top)], 2, ink=.8) for k in range(1, n)])

    def window(k):
        u = first + (k + .5) * module
        s.poly([eye(u - 2.5, a, deck + 4), eye(u + 2.5, a, deck + 4), eye(u + 2.5, a, deck + 7), eye(u - 2.5, a, deck + 7)], fill=.3, w=2 if k < 14 else 0)
    at_once(*[lambda k=k: window(k) for k in range(n)])


def bridge(t0, t1, u=184, wide=12, low=17, top=26):
    a, b = u - wide / 2, u + wide / 2
    at_once(*[lambda q=q, v=v: s.line([eye(v, q, 0), eye(v, q, low)], 4) for q in (t0 + 26, t1 - 26) for v in (b, a)])
    s.poly([eye(a, t0, low), eye(a, t1, low), eye(a, t1, top), eye(a, t0, top)], fill=.12, w=4, hole=True)
    s.poly([eye(a, t0, top), eye(a, t1, top), eye(b, t1, top), eye(b, t0, top)], fill=.28, w=4, hole=True)
    s.poly([eye(a, t1, low), eye(b, t1, low), eye(b, t1, top), eye(a, t1, top)], fill=.18, w=4, hole=True)
    n = 6
    at_once(*[lambda k=k: s.line([eye(a, t0 + (t1 - t0) * k / n, low), eye(a, t0 + (t1 - t0) * k / n, top)], 2, ink=.8) for k in range(1, n)])


# ---------------------------------------------------------------- tower, radar, dome
LEG, DECK = 17, 50


def side(a, b, w=5):
    """One face of the tower between two legs: two storeys, crossed."""
    p = lambda q, h: eye(q[0], q[1], h)
    for lo, hi in ((0, 25), (25, DECK - 2)):
        at_once(lambda: s.line([p(a, lo), p(b, hi)], w - 2, ink=.85), lambda: s.line([p(b, lo), p(a, hi)], w - 2, ink=.85))
        s.line([p(a, hi), p(b, hi)], w - 1)


def legs(which, w):
    at_once(*[lambda q=q: s.line([eye(*q, 0), eye(*q, DECK - 2)], w) for q in which])


NEAR, RIGHT, LEFT, BACK = (-LEG, LEG), (-LEG, -LEG), (LEG, LEG), (LEG, -LEG)


def platform(r=27):
    ring = lambda h: [see(r * math.cos(math.radians(k)), r * math.sin(math.radians(k)), h) for k in range(0, 360, 6)]
    low, up = ring(DECK - 2.5), ring(DECK)
    a, b = min(range(60), key=lambda i: up[i][0]), max(range(60), key=lambda i: up[i][0])
    front = [(a + i) % 60 for i in range((b - a) % 60 + 1)]
    s.poly([up[i] for i in front] + [low[i] for i in front[::-1]], fill=.3, w=4, hole=True)
    s.poly(up, fill=.12, w=4, hole=True)


R, MID = 27.5, DECK + 14.5


def radar(face=math.radians(33)):
    """Two wide hollow reflectors back to back on one post, 36 by 9 ft each; tipped a little so that their curve shows."""
    n, along = (-math.cos(face), -math.sin(face)), (math.sin(face), -math.cos(face))
    s.poly([see(-3.4, 0, DECK), see(3.4, 0, DECK), see(1.6, 0, DECK + 5), see(1.6, 0, MID - 1), see(-1.6, 0, MID - 1), see(-1.6, 0, DECK + 5)], fill=.3, w=3, hole=True)

    def at(d, w, v, off=0.0):
        q = d * (2.6 + 6.5 * (w / 18) ** 2 + 1.2 * (v / 4.5) ** 2 - off)
        x, z = n[0] * q + along[0] * w, n[1] * q + along[1] * w
        return see(x, z, MID + 1 + v + .3 * z)
    fine = [k / 2 for k in range(-36, 37)]
    tall = lambda w: 4.5 * (1 - .3 * abs(w / 18) ** 3)

    def bowl(d):
        s.poly([at(d, w, tall(w)) for w in fine] + [at(d, w, -tall(w)) for w in fine[::-1]], fill=.26 if d > 0 else .1, w=4, hole=True)
        at_once(*[lambda w=w: s.line([at(d, w, tall(w) * v / 4) for v in range(-4, 5)], 2, ink=.9) for w in range(-15, 16, 3)],
                *[lambda v=v: s.line([at(d, w, tall(w) * v) for w in fine], 2, ink=.9) for v in (-.34, .34)])
    bowl(-1)
    at_once(*[lambda w=w, v=v: s.line([at(-1, w, v), at(1, w * .8, -v)], 3) for w in (-9, 0, 9) for v in (-3, 3)])      # what holds them together
    bowl(1)


def beam(a, b, c, name=None):
    """A thin fan from a between b and c, with the pulses that run out in it."""
    s.poly([a, b, c], fill=.1, w=0, kind=SIGNAL)
    end = ((b[0] + c[0]) / 2, (b[1] + c[1]) / 2)
    now = s.clock
    s.wire([a, end], w=5)
    stop, long = s.clock, math.dist(a, end)
    n = int(long / 92)
    for k in range(1, n + 1):
        f = k * 92 / long
        s.clock = now + (stop - now) * f
        p, q = (tuple(a[i] + (e[i] - a[i]) * f for i in (0, 1)) for e in (b, c))
        m = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)
        bulge = math.dist(p, q) * .16
        out = (m[0] + (end[0] - a[0]) / long * bulge * 2, m[1] + (end[1] - a[1]) / long * bulge * 2)
        s.line([tuple((1 - u) ** 2 * p[i] + 2 * u * (1 - u) * out[i] + u * u * q[i] for i in (0, 1)) for u in (j / 10 for j in range(11))], 3, SIGNAL)
    s.clock = max(stop, s.clock)


def dome():
    """A ball of 180 triangles, cut off at the platform; only the half towards the viewer."""
    g = (1 + 5 ** .5) / 2
    v = [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]
    faces = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
             (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    edges, N = set(), 3
    for f in faces:
        a, b, c = (v[i] for i in f)
        p = {}
        for i in range(N + 1):
            for j in range(N + 1 - i):
                q = [(a[m] * (N - i - j) + b[m] * i + c[m] * j) / N for m in range(3)]
                d = math.hypot(*q)
                p[i, j] = tuple(round(m / d, 5) for m in q)
        for i, j in p:
            for e in ((i + 1, j), (i, j + 1), (i + 1, j - 1)):
                if e in p:
                    edges.add(tuple(sorted((p[i, j], p[e]))))
    c1, s1, c2, s2 = math.cos(.35), math.sin(.35), math.cos(.6), math.sin(.6)

    def turn(q):
        x, y, z = q
        x, y = x * c1 - y * s1, x * s1 + y * c1
        return x * c2 - z * s2, y, x * s2 + z * c2
    lines = []
    for a, b in edges:
        a, b = turn(a), turn(b)
        if (a[2] + b[2]) / 2 > -.12:                      # z points away from the viewer
            continue
        lo = (DECK - MID) / R
        if a[1] < lo and b[1] < lo:
            continue
        if a[1] < lo or b[1] < lo:
            if a[1] < lo:
                a, b = b, a
            k = (a[1] - lo) / (a[1] - b[1])
            b = tuple(a[m] + (b[m] - a[m]) * k for m in range(3))
        lines.append((a, b))
    lines.sort(key=lambda e: e[0][1] + e[1][1])
    c, k = see(0, 0, MID), FOCAL / FAR
    put = lambda q: (c[0] + q[0] * R * k, c[1] - q[1] * R * k)
    for i in range(0, len(lines), 12):
        at_once(*[lambda e=e: s.line([put(e[0]), put(e[1])], 2, ink=.62) for e in lines[i:i + 12]])
    cut = math.degrees(math.asin((MID - DECK) / R))
    s.line(arc_points(c[0], c[1], R * k, R * k, 180 - cut, 360 + cut), 6)


# ---------------------------------------------------------------- scatter reflectors
AIM = math.radians(48)
A, W = (math.cos(AIM), -math.sin(AIM)), (math.sin(AIM), math.cos(AIM))


def wall(x, z, half=30, f=28, low=4):
    """60 by 60 ft, slightly hollow towards A, on a lattice frame."""
    def at(w, v, off=0):
        q = (w * w + v * v) / (4 * f) - off
        return see(x + A[0] * q + W[0] * w, z + A[1] * q + W[1] * w, low + half + v)
    grid = range(-half, half + 1, 10)
    fine = range(-half, half + 1, 3)
    for w in (-half, 0, half):                            # the frame behind
        s.line([at(w, half * .9), see(x - A[0] * 16 + W[0] * w, z - A[1] * 16 + W[1] * w, 0)], 3, ink=.8)
        s.line([at(w, 0), see(x - A[0] * 16 + W[0] * w, z - A[1] * 16 + W[1] * w, 0)], 2, ink=.7)
    rim = [at(w, -half) for w in fine] + [at(half, v) for v in fine] + [at(w, half) for w in fine][::-1] + [at(-half, v) for v in fine][::-1]
    s.poly(rim, fill=.16, w=5, hole=True)
    at_once(*[lambda w=w: s.line([at(w, v) for v in fine], 2, ink=.7) for w in list(grid)[1:-1]],
            *[lambda v=v: s.line([at(w, v) for w in fine], 2, ink=.7) for v in list(grid)[1:-1]])
    return at


def feed(x, z, end, f=28, h=34):
    """The horn on its own slim tower, looking back at the wall."""
    cx, cz = x + A[0] * f, z + A[1] * f
    p = lambda a, w, v: see(cx + A[0] * a + W[0] * w, cz + A[1] * a + W[1] * w, v)
    for w in (-2, 2):
        s.line([p(2, w * 1.6, 0), p(2, w * .6, h - 2)], 3)
    n = 6
    s.line([p(2, (-1 if k % 2 else 1) * (3.2 - 2 * k / n), (h - 2) * k / n) for k in range(n + 1)], 2)
    s.poly([p(-3, 0, h - 3.5), p(-3, 0, h + 3.5), p(4, 0, h + 1.4), p(4, 0, h - 1.4)], fill=.3, w=3, hole=True)
    s.wire([p(2, 0, 0), p(2, 0, h - 2)], w=4, arrow=False)

    def ray(v):
        """From the horn to the wall, and level out to where x is `end` on the sheet."""
        at = lambda a: see(x + A[0] * a, z + A[1] * a, h + v)
        far = next(a / 4 for a in range(80, 900) if at(a / 4)[0] >= end)
        s.wire([p(-5, 0, h), at(v * v / (4 * f)), at(far)], w=3)
    at_once(*[lambda v=v: ray(v) for v in (-20, 20)])


def mast(x, z, h=76):
    p = lambda a, b, v: see(x + a, z + b, v)
    at_once(*[lambda a=a, b=b, c=c: s.line([p(0, 0, c), p(a, b, 0)], 2, ink=.7) for a, b, c in ((-30, 0, 72), (-30, 0, 42), (-14, -24, 72), (-14, -24, 42), (6, 26, 72))])
    at_once(lambda: s.line([p(-1.3, 0, 0), p(-1.3, 0, h)], 3), lambda: s.line([p(1.3, 0, 0), p(1.3, 0, h)], 3))
    s.line([p(1.3 * (1 if k % 2 else -1), 0, h * k / 22) for k in range(23)], 2)


def path():
    """The scatter path from the side: over the bulge of the Earth, by way of a cloud of air."""
    x0, x1, y0 = 1420, 1856, 970
    top = 40
    ground = lambda x: y0 - top * (1 - ((x - (x0 + x1) / 2) / ((x1 - x0) / 2)) ** 2)
    s.line([(x, ground(x)) for x in range(x0, x1 + 1, 10)], 4)
    a, b, c = (x0 + 26, ground(x0 + 26) - 20), (x1 - 26, ground(x1 - 26) - 20), ((x0 + x1) / 2, 866)
    for q, d in ((a, 1), (b, -1)):
        s.line([(q[0] - 2 * d, q[1] + 22), (q[0] - 2 * d, q[1] + 6)], 3)
        s.line(smooth([(q[0] + 6 * d, q[1] - 18), (q[0] - 5 * d, q[1]), (q[0] + 6 * d, q[1] + 18)], 6), 5)
    for q in (a, b):                                      # two narrow beams, both through the same piece of air
        k = math.dist(q, c)
        n = (-(c[1] - q[1]) / k * 24, (c[0] - q[0]) / k * 24)
        s.poly([q, (c[0] + n[0], c[1] + n[1]), (c[0] - n[0], c[1] - n[1])], fill=.12, w=0, kind=SIGNAL)
    along = lambda q, f: (q[0] + (c[0] - q[0]) * f, q[1] + (c[1] - q[1]) * f)
    s.wire([along(a, .03), along(a, .78)], w=5)
    for k in range(60):
        t, q = chance.uniform(0, 2 * math.pi), chance.random() ** .6
        x, y, big = c[0] + 40 * q * math.cos(t), c[1] + 24 * q * math.sin(t), chance.uniform(1.8, 3.2)
        s.poly([(x + big * math.cos(i * math.pi / 4), y + big * math.sin(i * math.pi / 4)) for i in range(8)], fill=1.0, w=0, kind=SIGNAL)
    s.wire([along(b, .78), along(b, .03)], w=2.5)
    s.label(c[0], 1003, "SCATTER PATH", anchor="m")


# ================================================================ drawn from the back to the front
WALLS = ((146, 170), (82, 122))
part("strip", strip)
part("strip name", lambda: s.label(716, 309, "AIRSTRIP", anchor="m"))
part("aircraft", lambda: aircraft(-385))
part("tanks", lambda: at_once(*[lambda x=x, z=z: tank(x, z) for x, z in ((-402, 416), (-368, 398), (-334, 380))]))
part("tanks name", lambda: s.label(60, 290, "FUEL TANKS", to=(167, 392), anchor="l"))
part("mast", lambda: mast(212, 205))
part("walls", lambda: at_once(*[lambda x=x, z=z: wall(x, z) for x, z in WALLS]))
part("back of tower", lambda: (legs([BACK, RIGHT], 4), quick(lambda: (side(BACK, RIGHT, 4), side(BACK, LEFT, 4)), .5)))
part("train A", lambda: train(0))
part("front of tower", lambda: (legs([LEFT, NEAR], 6), quick(lambda: (side(LEFT, NEAR), side(RIGHT, NEAR)), .5), platform()))
part("radar", radar)
part("dome", dome)
part("dome name", lambda: s.label(1476, 96, "RADOME", to=(1342, 176), anchor="l"))
part("radar name", lambda: s.label(1010, 96, "SEARCH RADAR", to=(1136, 296), anchor="r"))
part("beams", lambda: at_once(lambda: beam((1186, 326), (60, 142), (60, 196)), lambda: beam((1372, 318), (1860, 150), (1860, 200))))
part("beams name", lambda: s.label(300, 96, "TWO SEARCH BEAMS", to=(520, 218), anchor="l"))
part("echo", lambda: s.wire([see(0, 0, DECK + 4), see(0, 0, 16)], w=5))
part("tower name", lambda: s.label(1262, 892, "STEEL TOWER", to=(eye(*NEAR, 0)[0], 800), anchor="m"))
part("train A name", lambda: s.label(748, 440, "MODULE TRAIN A", to=(900, 578), anchor="l"))
part("train B", lambda: train(62))
part("bridge", lambda: bridge(-4, 66))
part("bridge name", lambda: s.label(528, 408, "BRIDGE", to=(528, 484), anchor="m"))
part("train B name", lambda: s.label(60, 720, "MODULE TRAIN B", to=(448, 626), anchor="l"))
part("deck name", lambda: s.label(250, 850, "RAISED DECK", to=(611, 772), anchor="l"))
g1, g2 = (see(x + A[0] * 30, z + A[1] * 30, 0) for x, z in WALLS[::-1])
part("walls name", lambda: s.label(1464, 744, "60 FT REFLECTORS", to=(1548, 574), anchor="l"))
part("line to the horns", lambda: s.wire([eye(-16, 0, 7), eye(-16, 0, 0), g1, g2], w=4, arrow=False))
part("horns", lambda: at_once(*[lambda q=q, e=e: feed(*q, e) for q, e in zip(WALLS, (1826, 1654))]))
part("path", path)
part("mast name", lambda: s.label(1860, 652, "DOPPLER TOWER", to=(see(212, 205, 0)[0], 530), anchor="r"))
tell("back of tower", "front of tower", "tower name", "radar", "radar name", "dome", "dome name", "beams", "beams name", "echo", "train A", "train A name",
     "bridge", "bridge name", "train B", "train B name", "deck name", "walls", "walls name", "line to the horns", "horns", "path",
     "mast", "mast name", "tanks", "tanks name", "strip", "strip name", "aircraft")
s.save()
