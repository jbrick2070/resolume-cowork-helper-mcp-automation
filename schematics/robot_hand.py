"""A tendon-driven five-finger robot hand, a right hand seen from the palm side at 2.1 pixels to the millimetre, with the
drive enlarged beside it. Order: the hand itself; then motor, spool, tension sensor, tendon, finger; then all tendons of
the hand pull; last, touch and joint angles go back to the motors."""
import contextlib
import math

from pen import SIGNAL, Sheet, arc_points, bezier, smooth, turned

s = Sheet("robot_hand")
BIG = 42
CX = 518


@contextlib.contextmanager
def quick(share):
    """Everything drawn inside takes only this share of its usual time."""
    n, t = len(s.strokes), s.clock
    yield
    for k in s.strokes[n:]:
        k["start"], k["end"] = t + (k["start"] - t) * share, t + (k["end"] - t) * share
    s.clock = t + (s.clock - t) * share


def ring(x, y, r, fill=0.0, w=4, kind=0, ink=1.0, hole=False):
    s.poly(arc_points(x, y, r, r, -90, 270, step=1.5)[:-1], fill, w, kind, ink, hole)


def steps(*points):
    """The same line in steps of a pixel: its dashes then come out even."""
    out = []
    for a, b in zip(points, points[1:]):
        n = max(1, int(math.dist(a, b)))
        out += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]
    return out + [points[-1]]


def along(p, a, d, o=0.0):
    """From p, d pixels in the direction a (degrees from straight up, clockwise) and o pixels to the right of it."""
    a = math.radians(a)
    return p[0] + math.sin(a) * d + math.cos(a) * o, p[1] - math.cos(a) * d + math.sin(a) * o


def bone(p, a, length, wide, waist, cut, w=4, fill=.10):
    """One finger segment between two joints: waisted, cut short by `cut` at both ends."""
    side = [(cut, wide), (cut + (length - 2 * cut) * .22, waist), (length - cut - (length - 2 * cut) * .22, waist), (length - cut, wide)]
    s.poly([along(p, a, d, -o) for d, o in side] + [along(p, a, d, o) for d, o in side[::-1]], fill, w, hole=True)


def tip(p, a, length, wide, cut, w=4, fill=.10):
    """The last segment with its rounded end."""
    top = length - wide
    end = [(top + wide * math.sin(math.radians(k)), -wide * math.cos(math.radians(k))) for k in range(0, 181, 6)]
    s.poly([along(p, a, cut, -wide * .86)] + [along(p, a, d, o) for d, o in end] + [along(p, a, cut, wide * .86)], fill, w, hole=True)


def axle(p, a, long, thick, w=4, fill=.24):
    """A hinge pin across the finger."""
    r = min(6, thick * .3)
    c = [(-thick / 2 + r, -long / 2), (thick / 2 - r, -long / 2), (thick / 2, -long / 2 + r), (thick / 2, long / 2 - r),
         (thick / 2 - r, long / 2), (-thick / 2 + r, long / 2), (-thick / 2, long / 2 - r), (-thick / 2, -long / 2 + r)]
    s.poly([along(p, a, d, o) for d, o in c], fill, w, hole=True)


def sensor(p, r, w=3):
    ring(*p, r, w=w, hole=True)
    ring(*p, max(2.2, r * .36), w=0, fill=1)


def pad(p, a, d, step, r):
    """17 touch points."""
    for i, n in enumerate((3, 4, 3, 4, 3)):
        for k in range(n):
            ring(*along(p, a, d + (i - 2) * step, (k - (n - 1) / 2) * step), r, w=0, fill=1)


# ---------------------------------------------------------------- the forearm, cut open to show motors
half = [(142, 1010), (142, 742)] + bezier((142, 742), (142, 690), (92, 690), (92, 636), 24)[1:] + [(92, 625)]
s.poly([(CX - x, y) for x, y in half] + [(CX + x, y) for x, y in half[::-1]], fill=.10, w=6)
s.line([(CX - 142, 984), (CX + 142, 984)], 3, ink=.8)
with quick(.35):
    for i in range(9):
        s.rect(CX - 114 + i * 28.5 - 6, 934, 12, 32, r=6, line=3)
gap = smooth([(400, 800), (396, 850), (404, 906), (470, 912), (530, 904), (590, 911), (640, 905), (633, 850), (641, 800), (640, 750), (617, 706),
              (602, 676), (598, 648), (555, 651), (518, 645), (476, 651), (438, 647), (433, 676), (419, 707), (396, 750), (400, 800)], 8)
s.poly(gap[:-1], w=3, hole=True)
MOT = [CX - 87, CX - 29, CX + 29, CX + 87]
with quick(.6):
    for x in MOT:
        s.rect(x - 21, 810, 42, 86, r=4, line=4, fill=.14)
        s.line([(x - 21, 832), (x + 21, 832)], 2.5)
        s.rect(x - 14, 790, 28, 14, r=3, line=3, fill=.3)
        s.rect(x - 14, 774, 28, 14, r=3, line=3, fill=.3)
s.label(352, 850, "FOREARM", to=(376, 850), size=BIG, anchor="r")

# ---------------------------------------------------------------- the wrist
s.poly([(CX - 46, 625), (CX - 46, 563)] + arc_points(CX, 563, 46, 30, 180, 360) + [(CX + 46, 625)], fill=.10, w=5)
fork = [(74, 474), (74, 526)] + bezier((74, 526), (74, 574), (40, 600), (0, 600), 20)[1:]
inner = [(52, 474), (52, 510)] + bezier((52, 510), (52, 526), (40, 530), (24, 530), 10)[1:]
s.poly([(CX + x, y) for x, y in fork] + [(CX - x, y) for x, y in fork[::-1]] + [(CX - x, y) for x, y in inner] + [(CX + x, y) for x, y in inner[::-1]],
       fill=.16, w=5, hole=True)
s.rect(CX - 30, 460, 60, 34, line=4, fill=.10, hole=True)
axle((CX, 491), 0, 104, 22)
sensor((CX, 563), 19, 4)
sensor((CX, 491), 8)
s.label(352, 540, "2-AXIS WRIST", to=(442, 540), size=BIG, anchor="r")

# ---------------------------------------------------------------- the palm
KNUCKLE = [(449.3, 308.9), (495.4, 291.6), (541.4, 283.0), (587.5, 291.6)]
s.poly([(429, 322), (472, 322), (472, 305), (518, 305), (518, 296), (565, 296), (565, 305), (608, 305), (606, 350), (594, 452), (582, 465), (454, 465), (441, 452), (431, 350)],
       fill=.10, w=5, hole=True)
with quick(.25):
    for y, xs in ((350, (495, 518, 541, 585)), (376, (453, 495, 518, 541, 577)), (440, (507, 518, 529))):
        for x in xs:
            ring(x, y, 3.2, w=2.5)
s.label(352, 380, "PALM", to=(432, 380), size=BIG, anchor="r")
s.line([(472, 326), (468, 424)], 2.5, ink=.8)
a, L, D = 35, 52, 20                                        # 55 degrees from level
c = (449, 447)
s.poly([along(c, a, d, o) for d, o in ((-L / 2, -D / 2), (L / 2, -D / 2), (L / 2, D / 2), (-L / 2, D / 2))], fill=.3, w=4, hole=True)
s.line([along(c, a, L / 2 - 8, -D / 2), along(c, a, L / 2 - 8, D / 2)], 2.5)
s.line([along(c, a, 8 - L / 2, -D / 2), along(c, a, 8 - L / 2, D / 2)], 2.5)
s.label(352, 460, "PALM CURL JOINT", to=along(c, a, -8, -D / 2), size=BIG, anchor="r")

# ---------------------------------------------------------------- four fingers and the thumb
S1, S2, S3 = 94.5, 52.5, 67.2
for i, k in enumerate(KNUCKLE):
    with quick(.5):
        ring(k[0], k[1] + 27, 9, w=3, fill=.2)              # sideways
        ring(k[0], k[1] + 27, 2.6, w=0, fill=1)
        m, t = along(k, 0, S1), along(k, 0, S1 + S2)
        bone(k, 0, S1, 18, 15, 11)
        bone(m, 0, S2, 17, 15, 11)
        tip(t, 0, S3, 17, 11)
        for p in (k, m, t):
            axle(p, 0, 40, 18)
            sensor(p, 6, 2.5)
        if i == 3:
            pad(t, 0, 42, 6.4, 1.7)
    if i == 0:
        s.label(372, 180, "4 JOINTS A FINGER", to=(428, along(k, 0, S1)[1]), size=BIG, anchor="r")
TH = [(589.4, 429.8), (647, 373.7), (693, 326), (745, 274)]
bone(TH[0], 45, 80, 22, 19, 12)
bone(TH[1], 45, 66, 21, 18, 12)
tip(TH[2], 44, 73.5, 21, 12)
for p, r in ((TH[0], 9), (TH[1], 9), (TH[2], 7)):
    axle(p, 45, 50, 22)
    sensor(p, r - 1.5, 2.5)
for p in TH[:2]:                                            # the second joint of each of these two crosses the first
    q = along(p, 45, 22)
    ring(*q, 8, w=3, fill=.2, hole=True)
    ring(*q, 2.4, w=0, fill=1)
pad(TH[2], 44, 46, 7.4, 1.9)
s.label(778, 388, "5-JOINT THUMB", to=along(TH[1], 45, 30, 19), size=BIG, anchor="l")

# ---------------------------------------------------------------- the drive, enlarged: twenty motors from above
RX, RY = 1664, 790
ring(RX, RY, 176, w=6, fill=.06)
with quick(.45):
    for dx in (-1, 1):
        for dy in (-1, 1):
            x, y = RX + dx * 45, RY + dy * 45
            s.rect(x - 40, y - 40, 80, 80, r=8, line=4, fill=.14)
            ring(x, y, 27, w=3)
            ring(x, y, 7, w=0, fill=1)
    for i in range(4):
        o = (i - 1.5) * 44
        for x, y in ((RX - 112, RY + o), (RX + o, RY - 112), (RX + 112, RY + o), (RX + o, RY + 112)):
            mine = x < RX - 100 and i == 1
            s.rect(x - 17, y - 17, 34, 34, r=5, line=3.5, fill=.55 if mine else .14, hole=True)
            ring(x, y, 9, w=2.5, hole=True)
            ring(x, y, 2.6, w=0, fill=1)
s.label(RX, 1001, "20 MOTORS", size=BIG, anchor="m")


def can(x, y, rx, ry, high, fill=.14, w=4):
    """A standing cylinder in isometric view; x, y is the middle of its top."""
    s.poly(arc_points(x, y + high, rx, ry, 0, 180, 3) + arc_points(x, y, rx, ry, 180, 360, 3), fill, w, hole=True)
    s.poly(arc_points(x, y, rx, ry, -180, 180, 3)[:-1], fill + .12, w, hole=True)


# one of them, with its spool; isometric: 30 degrees, 2 directions
DX, DY = 1250, 765                                          # the middle of the spool
BX, BY = DX - 130, DY - 75                                  # the middle of the bar: 150 along one axis
for a, b in (((RX - 130, RY - 40), (DX + 54, 812)), ((RX - 130, RY - 6), (DX + 54, 978))):
    s.line(steps(a, b), 2.5, ink=.75, dash=(12, 8))
P1, P2, B1, B2 = (DX - 40, DY + 37), (DX - 8, DY - 60), (BX - 36, BY + 21), (BX + 36, BY - 21)
with quick(.7):
    can(DX, 818, 54, 31, 162)
    s.arc(DX, 862, 54, 180, 0, ry=31, w=3)
    can(DX, 770, 50, 28, 22)
    can(DX, 732, 50, 28, 22)
    ring(DX, 732, 4, w=0, fill=1)
turn = [(DX + 33 * math.cos(math.radians(k)), 732 + 18 * math.sin(math.radians(k))) for k in range(200, 412, 6)]
s.line(turn, 4)
e, f = turn[-1], turn[-3]
s.poly(turned([(e[0] + 9, e[1]), (e[0] - 9, e[1] - 8), (e[0] - 9, e[1] + 8)], math.degrees(math.atan2(e[1] - f[1], e[0] - f[0])), e), fill=1, w=0)
s.label(1326, 716, "SPOOL", to=(DX + 50, 742), size=BIG, anchor="l")


def loose(a, b, sway, n=1.5):
    """A slack line: it leaves the straight way a little."""
    d = math.dist(a, b)
    u = ((b[1] - a[1]) / d, -(b[0] - a[0]) / d)
    return [(a[0] + (b[0] - a[0]) * k / 40 + u[0] * sway * math.sin(math.pi * n * 2 * k / 40) * math.sin(math.pi * k / 40),
             a[1] + (b[1] - a[1]) * k / 40 + u[1] * sway * math.sin(math.pi * n * 2 * k / 40) * math.sin(math.pi * k / 40)) for k in range(41)]


# one finger from the side, standing over the spool; 5.6 pixels to the millimetre
K, A1, A2, A3 = (BX - 2, 556), 6, 40, 66                    # the middle joint is bent more than the tip joint
M = along(K, A1, 252)
E = along(M, A2, 140)
F = 36                                                      # pulleys


def link(p, a, long, r0, r1, w=5):
    """A finger segment from the side, round at both joints."""
    pts = [along(p, a, long + r1 * math.sin(math.radians(k)), r1 * -math.cos(math.radians(k))) for k in range(0, 181, 5)]
    pts += [along(p, a, -r0 * math.sin(math.radians(k)), r0 * math.cos(math.radians(k))) for k in range(0, 181, 5)]
    s.poly(pts, fill=.10, w=w, hole=True)


# the bar the two tendons turn over, with a block at each end
def block(x, y, d=19):
    u, v = (d * .866, d * .5), (-d * .866, d * .5)
    c = [(x - u[0] - v[0], y - u[1] - v[1] - d), (x + u[0] - v[0], y + u[1] - v[1] - d), (x + u[0] + v[0], y + u[1] + v[1] - d), (x - u[0] + v[0], y - u[1] + v[1] - d)]
    low = [(q[0], q[1] + 2 * d) for q in c]
    s.poly([c[0], c[1], low[1], low[2], low[3], c[3]], fill=.14, w=4, hole=True)
    s.poly(c, fill=.3, w=3.5, hole=True)
    s.line([c[2], low[2]], 3.5)


END = lambda k: (BX - .866 * k, BY + .5 * k)
block(*END(-88))
s.poly([(END(-76)[0] - 4, END(-76)[1] - 7), (END(-76)[0] + 4, END(-76)[1] + 7), (END(76)[0] + 4, END(76)[1] + 7), (END(76)[0] - 4, END(76)[1] - 7)], fill=.3, w=4, hole=True)
block(*END(88))
s.label(982, 772, "TENSION SENSOR", to=(END(88)[0] - 18, END(88)[1] + 6), size=BIG, anchor="r")

link(E, A3, 179 - 40, 42, 40)
link(M, A2, 140, 46, 42)
link(K, A1, 252, 50, 48)
for q, r in ((K, F), (M, F), (E, 30)):
    ring(*q, r, w=3.5, fill=.12, hole=True)
    sensor(q, 14, 4)
s.line(steps(along(M, A2, F + 6), along(E, A2, -35)), 4, dash=(9, 9))

# spool, bar, tendon, finger: one of the pair pulls, the other gives way
s.wire([P2, (B2[0] + 5, B2[1] + 8)], w=6, arrow=False)
s.wire([(B2[0], B2[1] - 10), (B2[0], K[1]), along(K, A1, 0, F), along(M, A2, 0, F)], w=6, arrow=False)
s.wire([P1, (B1[0] + 5, B1[1] + 7)], w=4, arrow=False)
s.wire(loose((B1[0], B1[1] - 10), along(K, 0, 0, -F), 7) + loose(along(K, A1, 0, -F), along(M, A1, 0, -F), 5) +
       [along(M, k, 0, -F) for k in range(A1, A2 + 26, 4)], w=4, arrow=False)
for q in (along(M, A2, 0, F), along(M, A2 + 25, 0, -F)):
    ring(*q, 7, w=0, fill=1, kind=SIGNAL)
s.label(1336, 292, "COUPLED TIP", to=along(M, A2, 74, 5), size=BIG, anchor="l")
pad(E, A3, 118, 13, 3.4)

# ---------------------------------------------------------------- the same in the hand: one pair a finger, two for the thumb, two for the wrist


def pull(points, tight, clear=()):
    """One tendon; it passes behind the circles in `clear`."""
    run = []
    fine = [tuple(a[k] + (b[k] - a[k]) * i / 6 for k in (0, 1)) for a, b in zip(points, points[1:]) for i in range(6)] + [points[-1]]
    for q in fine + [None]:
        if q is not None and all(math.dist(q, c[:2]) > c[2] for c in clear):
            run.append(q)
            continue
        if len(run) > 1:
            s.wire(run, w=3.6 if tight else 2.4, arrow=False, ink=1 if tight else .75)
        run = []


def up(x0, y0, x1):
    """From a motor through the neck of the forearm to the wrist."""
    return [(x0, y0)] + bezier((x0, 762), (x0, 690), (x1, 720), (x1, 640), 16) + [(x1, 476)]


with quick(.9):
    for i in (0, 1):                                        # the wrist: to the lower axle, then to the upper
        for j in (0, 1):
            o = (2 * j - 1)
            if i == 0:
                pull([(CX + 9 * o, 806), (CX + 9 * o, 660)] + bezier((CX + 9 * o, 650), (CX + 9 * o, 610), (CX + 21 * o, 620), (CX + 21 * o, 580), 10) + [(CX + 21 * o, 563)], j == 1)
            else:
                pull([(CX + 3 * o, 806), (CX + 3 * o, 548)] + bezier((CX + 3 * o, 538), (CX + 3 * o, 520), (CX + 13 * o, 520), (CX + 13 * o, 498), 8) + [(CX + 13 * o, 491)],
                     j == 1, clear=((CX, 563, 22),))
    for i, k in enumerate(KNUCKLE):
        for j in (0, 1):
            wx = CX + ((-46, -34, 26, 38)[i] + 6 * j)
            kx, x0 = k[0] + 24 * j - 12, MOT[i] - 6 + 12 * j
            palm = bezier((wx, 440), (wx, 385), (kx, 395), (kx, 335), 16) if i == 3 else bezier((wx, 470), (wx, 430), (kx, k[1] + 110), (kx, k[1] + 48), 16)
            neck = bezier((x0, 766), (x0, 716), (wx, 740), (wx, 676), 16)
            pull([(x0, 780 + 16 * j)] + neck + palm + [(kx, k[1] - S1)], j == 1)
    for i, (o, reach) in enumerate(((-14, 1), (-8, 0), (8, 0), (14, 1))):       # the thumb: base joint and middle joint
        wx = CX + 50 + 6 * i
        base = along(TH[0], 45, -8, o)
        pull(bezier((637, 790 - 15 * i), (622, 742 - 10 * i), (wx, 730 - 8 * i), (wx, 668 - 6 * i), 16) + [(wx, 500)] +
             bezier((wx, 490), (wx, 466), along(TH[0], 45, -30, o), base, 10) + [along(TH[reach], 45, 0, o)], i > 1)
s.label(706, 596, "20 TENDON PAIRS", to=(CX + 71, 610), size=BIG, anchor="l")

# ---------------------------------------------------------------- what the finger feels goes back to the motors
s.label(1484, 104, "TOUCH FINGERTIP", to=along(E, A3, 172, -22), size=BIG, anchor="l")
s.label(1262, 474, "ANGLE SENSORS", to=(K[0] + 14, K[1] - 8), size=BIG, anchor="l")
touch = along(E, A3, 122, 42)
s.wire(steps(touch, (touch[0], 216), (RX, 216), (RX, RY - 180)), w=5, dash=(13, 12))
s.wire(steps((K[0] + 18, K[1]), (RX - 10, K[1])), w=5, dash=(13, 12), arrow=False)
ring(RX, K[1], 9, w=0, fill=1, kind=SIGNAL)
s.save()
