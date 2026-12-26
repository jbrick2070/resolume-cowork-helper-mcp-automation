"""A direct-drive DJ turntable from above and from the right-hand side, both at 2 pixels to the millimetre,
with the stylus in the groove under a lens. Order: motor, platter, strobe; the groove moves the stylus, the stylus
moves the magnet, the coils make the signal, and the signal runs along the arm to the pivot."""
import contextlib
import math

from pen import SIGNAL, Sheet, arc_points, bezier, smooth, turned

s = Sheet("turntable")
BIG = 42                                                    # lettering
SX, SY = 420.1, 521.6                                       # spindle, from above
PX, PY = 815.6, 353.2                                       # arm pivot, from above
TX, TY = 514.2, 698.8                                       # stylus, from above
T = 879.0                                                   # table line, level with the front edge of the deck
SIDE = lambda y: 1094.4 + (879.0 - y)                       # a depth in the view from above, seen from the side


@contextlib.contextmanager
def quick(share):
    """Everything drawn inside takes only this share of its usual time."""
    n, t = len(s.strokes), s.clock
    yield
    for k in s.strokes[n:]:
        k["start"], k["end"] = t + (k["start"] - t) * share, t + (k["end"] - t) * share
    s.clock = t + (s.clock - t) * share


def polar(x, y, r, a):
    return x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a))


def ring(x, y, r, fill=0.0, w=4, kind=0, ink=1.0, hole=False):
    """A circle that stays round when it is small."""
    s.poly(arc_points(x, y, r, r, -90, 270, step=1.5)[:-1], fill, w, kind, ink, hole)


def dots(x, y, r, n, size, ink=1.0):
    """n round dots on a circle: a dashed line whose dashes are as short as they are wide."""
    ring = arc_points(x, y, r, r, -90, 270, step=.8)
    long = 2 * math.pi * r / n
    s.line(ring, size, ink=ink, dash=(.85, long - .85))


def arrowhead(tip, angle, size=20):
    s.poly(turned([tip, (tip[0] - size, tip[1] - size * .5), (tip[0] - size, tip[1] + size * .5)], angle, tip), fill=1.0, w=0)


# ---------------------------------------------------------------- from above: deck, motor, platter, record
s.rect(63, 172.8, 906.2, 706.2, r=16, line=6)
s.circle(SX, SY, 332, w=6, fill=.10)
R = 302
s.circle(SX, SY, R, w=5, fill=.16, hole=True)
with quick(.13):
    r = 290.0
    while r > 121:
        gap = any(abs(r - g) < 5 for g in (247, 190))       # the quiet grooves between the tracks
        if not gap:
            s.arc(SX, SY, r, -90, 270, w=2, ink=.34)
        r -= 8.0
with quick(.12):                                            # light on the grooves: two opposite wedges
    r = 290.0
    while r > 121:
        for a in (-58, 122):
            wide = 9 + 5 * math.sin(r * .13)
            if not any(abs(r - g) < 5 for g in (247, 190)):
                s.arc(SX, SY, r, a - wide, a + wide, w=2.5, ink=.8)
        r -= 8.0
s.circle(SX, SY, 100, w=4, fill=.10, hole=True)
s.line(arc_points(SX, SY, 80, 80, -90, 270, step=1), 3, dash=(12, 2 * math.pi * 80 / 24 - 12))              # the motor, hidden under the platter
ring(SX, SY, 19, w=4, hole=True)
ring(SX, SY, 10, fill=1, w=0)
s.arc(SX, SY, 247, 196, 232, w=6)                           # it turns clockwise
arrowhead(polar(SX, SY, 247, 238), 238 + 87, 26)

# four strobe rows; the counts follow from the speeds +6.4, +3.3, 0 and -3.3 percent under one lamp
ROWS = ((306.5, 169, 4.4), (313, 174, 4.4), (320, 180, 7), (327, 186, 4.4))
with quick(.4):
    for r, n, size in ROWS:
        dots(SX, SY, r, n, size)
s.line([(88.1, 155), (88.1, 78)], 2.5, ink=.75)
s.line([(752.1, 155), (752.1, 78)], 2.5, ink=.75)
s.line([(752.1 - 14, 100), (88.1 + 14, 100)], 3, ink=.75)
arrowhead((88.1, 100), 180, 18)
arrowhead((752.1, 100), 0, 18)
s.label(SX, 100, "PLATTER 332 MM", size=BIG)

# the strobe lamp and its light
LX, LY = 107.2, 734.4
ring(LX, LY, 28, w=5, fill=.2)
ring(LX, LY, 13, w=3, fill=.7, kind=SIGNAL)
aim = math.degrees(math.atan2(SY - LY, SX - LX))
near = [polar(LX, LY, 33, aim + a) for a in (-26, 26)]
far = arc_points(SX, SY, 329, 329, aim + 180 + 8, aim + 180 - 8)
s.poly([near[0]] + far + [near[1]], fill=.30, w=0, kind=SIGNAL)
with quick(.5):
    for a, b in ((near[0], far[0]), (near[1], far[-1])):
        s.wire([a, b], w=3, arrow=False)
for r, n, size in ROWS:                                     # the dots in the light
    for k in range(n):
        a = -90 + 360 * k / n
        if abs((a - aim - 180 + 180) % 360 - 180) < 7.6:
            ring(*polar(SX, SY, r, a), size / 2 + .6, fill=1, w=0, kind=SIGNAL)
s.label(62, 962, "STROBE LAMP", to=(LX, 772), size=BIG, anchor="l")
s.label(460, 962, "4 STROBE ROWS", to=(460, 843), size=BIG, anchor="m")

# pitch slider: minus at the back, plus at the front
with quick(.6):
    s.rect(857, 545, 96, 248, r=12, line=3)
    s.rect(899, 569, 13, 200, r=6, line=3)
with quick(.12):
    for i in range(-8, 9):
        y = 668.5 + i * 12
        s.line([(894, y), (867 if i == 0 else 875 if i % 4 == 0 else 881, y)], 4 if i == 0 else 2.5)
    s.line([(927, 575), (945, 575)], 4)
    s.line([(927, 763), (945, 763)], 4)
    s.line([(936, 754), (936, 772)], 4)
s.rect(894, 654, 50, 29, r=5, line=4, fill=.3, hole=True)
s.line([(894, 668.5), (944, 668.5)], 3)
s.label(905, 962, "PITCH +/- 8%", to=(905, 797), size=BIG, anchor="m")

# ---------------------------------------------------------------- from the side: table, deck, motor, platter
CX, PIV, STY = SIDE(SY), SIDE(PY), SIDE(TY)
s.line([(1040, T), (1860, T)], 5)
s.rect(1094.4, T - 186, 706.6, 76, r=8, line=6)
with quick(.4):
    for x in (1094.4 + 84, 1801 - 84):
        s.rect(x - 30, T - 110, 60, 18, line=3)
        s.rect(x - 50, T - 92, 100, 89, r=12, line=5, fill=.12)
        for y in (T - 72, T - 58, T - 44, T - 30):
            s.line([(x - 50, y), (x + 50, y)], 2, ink=.7)

# the deck cut open round the motor
def tear(x, flip):
    return smooth([(x, T - 183), (x + 7 * flip, T - 168), (x - 5 * flip, T - 148), (x + 6 * flip, T - 130), (x, T - 113)], 8)


with quick(.3):
    for side in (-1, 1):
        a, b = tear(CX + side * 136, side), [(CX + side * 100, T - 113), (CX + side * 100, T - 183)]
        s.hatch(a + b, gap=11, angle=45 * side, w=2)
        s.line(a, 3)
        s.line(b, 4)
s.rect(CX - 8, T - 188, 16, 15, line=3, fill=.3, hole=True)
s.rect(CX - 80, T - 174, 160, 15, r=3, line=4, fill=.3, hole=True)
with quick(.35):
    for i in range(6):
        x = CX - 80 + i * 27.6
        s.rect(x, T - 151, 22, 25, r=3, line=3, hole=True)
        for y in (T - 145, T - 138.5, T - 132):
            s.line([(x, y), (x + 22, y)], 2)
    s.line([(CX - 94, T - 120), (CX + 94, T - 120)], 4)
s.label(CX, 962, "DIRECT MOTOR", to=(CX, T - 126), size=BIG, anchor="m")
s.poly([(CX - 332, T - 192), (CX - 326, T - 214), (CX + 326, T - 214), (CX + 332, T - 192)], fill=.16, w=5, hole=True)
with quick(.4):
    n = [(CX - 324 + k * .8, T - 202) for k in range(811)]
    s.line(n, 6, dash=(.85, 10.15))
s.rect(CX - 302, T - 219, 604, 5, line=2.5, fill=.5)
s.poly([(CX - 8, T - 219), (CX - 8, T - 236)] + arc_points(CX, T - 236, 8, 8, 180, 360) + [(CX + 8, T - 219)], fill=.5, w=3)

# ---------------------------------------------------------------- the arm from the side
s.rect(PIV - 120, T - 206, 240, 20, r=4, line=4, fill=.12, hole=True)
s.rect(PIV - 52, T - 236, 104, 30, r=4, line=4, fill=.12, hole=True)
AY = T - 266
collar = SIDE(TY + -.452 * 104)
s.rect(collar - 2, AY - 8, PIV - collar, 16, line=4, hole=True, fill=.1)
s.rect(PIV, AY - 5, 100, 10, line=3, hole=True)
s.poly([(PIV - 24, T - 236), (PIV - 24, AY - 16)] + arc_points(PIV, AY - 16, 24, 24, 180, 360) + [(PIV + 24, T - 236)], fill=.16, w=5, hole=True)
ring(PIV, AY, 11, w=4, hole=True)
ring(PIV, AY, 4, fill=1, w=0)
s.label(1704, 528, "ARM PIVOT", to=(PIV + 4, AY - 44), size=BIG, anchor="m")
w0 = SIDE(PY - 63.4)
s.rect(w0 - 24, AY - 30, 48, 60, r=5, line=5, fill=.24, hole=True)
s.line([(w0 - 11, AY - 30), (w0 - 11, AY + 30)], 3)
with quick(.15):
    for y in (-20, -10, 0, 10, 20):
        s.line([(w0 - 24, AY + y), (w0 - 15, AY + y)], 2)
s.rect(collar - 13, AY - 11, 14, 22, r=2, line=3, fill=.3, hole=True)
s.poly([(collar - 13, AY - 6), (STY - 14, AY + 4), (STY - 14, AY + 11), (collar - 13, AY + 6)], fill=.25, w=3, hole=True)
s.poly([(STY - 11, AY + 11), (STY + 30, AY + 9), (STY + 30, AY + 25), (STY + 4, AY + 34), (STY - 11, AY + 34)], fill=.3, w=3, hole=True)
s.line([(STY + 16, AY + 34), (STY + 1, AY + 41), (STY, AY + 48)], 3)

# ---------------------------------------------------------------- the stylus under a lens
QX, QY, Q = 1500, 290, 200
qx, qy, q = STY + 8, T - 239, 38
ring(qx, qy, q, w=3)
base = math.degrees(math.atan2(QY - qy, QX - qx))
s.line([polar(qx, qy, q, base), polar(QX, QY, Q, base + 180)], 3)
s.circle(QX, QY, Q, w=6, hole=True)


def inside(points, r=Q - 1):
    """The part of a line that lies in the lens."""
    fine = [tuple(a[k] + (b[k] - a[k]) * i / 300 for k in (0, 1)) for a, b in zip(points, points[1:]) for i in range(301)]
    return [p for p in fine if math.dist(p, (QX, QY)) < r]


wave = lambda x: QY + 112 + 11 * math.sin((x - QX) / 13.5) + 5 * math.sin((x - QX) / 5.7 + 1)
groove = [(x, wave(x)) for x in range(QX - 200, QX + 201) if math.dist((x, wave(x)), (QX, QY)) < Q - 1]
a0 = math.degrees(math.atan2(groove[-1][1] - QY, groove[-1][0] - QX))
a1 = math.degrees(math.atan2(groove[0][1] - QY, groove[0][0] - QX))
with quick(.3):
    s.hatch(groove + arc_points(QX, QY, Q - 3, Q - 3, a0, a1), gap=15, angle=-45, w=2, ink=.55)
s.line(groove[::-1], 5)
tip = (QX - 92, wave(QX - 92) - 2)
body = inside([(QX + 168, QY - 190), (QX + 168, QY + 58), (QX - 46, QY + 58), (QX - 80, QY + 26), (QX - 80, QY - 200)])
s.poly(body + [p for p in arc_points(QX, QY, Q - 4, Q - 4, 180, 360) if QX - 80 < p[0] < QX + 168], fill=.10, w=0)
s.line(body, 5)
mag = (QX + 10, QY - 40)
s.line([(tip[0] + 3, tip[1] - 28), mag], 9)
s.poly([tip, (tip[0] - 11, tip[1] - 18), (tip[0] - 9, tip[1] - 38), (tip[0] + 11, tip[1] - 38), (tip[0] + 11, tip[1] - 18)], fill=.7, w=3, hole=True)
s.label(1270, 412, "STYLUS", to=(tip[0] - 14, tip[1] - 28), size=BIG)
s.rect(mag[0] - 15, mag[1] - 25, 30, 25, line=4, fill=.75, hole=True)
s.rect(mag[0] - 15, mag[1], 30, 25, line=4, hole=True)
s.label(1270, 205, "MAGNET", to=(mag[0] - 17, mag[1] - 12), size=BIG)
for y, flip in ((QY - 100, 1), (QY + 20, -1)):
    s.poly([(mag[0] - 15, y - 8 * flip), (QX + 122, y - 8 * flip), (QX + 122, y + 8 * flip), (mag[0] + 15, y + 8 * flip),
            (mag[0] + 15, y + 29 * flip), (mag[0] - 15, y + 29 * flip)], fill=.2, w=3, hole=True)
    s.rect(QX + 40, y - 22, 70, 44, r=5, line=4, fill=.2, hole=True)
    with quick(.4):
        for i in range(1, 8):
            s.line([(QX + 40 + i * 8.75 + 3, y - 22), (QX + 40 + i * 8.75 - 3, y + 22)], 2.5)
s.label(1738, 130, "COILS", to=(QX + 88, QY - 124), size=BIG)
with quick(.5):
    for i in range(4):
        s.rect(QX + 160, QY - 40 + (i - 1.5) * 15 - 5, 24, 10, line=2.5, fill=.4, hole=True)
for y, x, i in ((QY - 117, 146, 0), (QY - 83, 131, 1), (QY + 3, 131, 2), (QY + 37, 146, 3)):
    out = QY - 40 + (i - 1.5) * 15
    s.wire([(QX + 110, y), (QX + x, y), (QX + x, out), (QX + 184, out)], w=4, arrow=False)

# the same signal, seen from the side: through the arm to the pivot
s.wire([(STY + 32, AY + 17), (collar - 14, AY + 8), (collar + 4, AY), (PIV - 26, AY)], w=5)

# ---------------------------------------------------------------- the arm from above, playing
far = math.dist((PX, PY), (TX, TY))
U = ((TX - PX) / far, (TY - PY) / far)                      # from the pivot to the stylus
V = (-U[1], U[0]) if -U[1] * (SX - TX) + U[0] * (SY - TY) < 0 else (U[1], -U[0])      # away from the spindle


def arm(a, o=0.0):
    """a pixels along the straight line from pivot to stylus, o pixels to its outer side."""
    return PX + U[0] * a + V[0] * o, PY + U[1] * a + V[1] * o


def beside(points, d):
    out = []
    for i, p in enumerate(points):
        a, b = points[max(0, i - 1)], points[min(len(points) - 1, i + 1)]
        n = math.dist(a, b) or 1
        out.append((p[0] - (b[1] - a[1]) / n * d, p[1] + (b[0] - a[0]) / n * d))
    return out


LEAN = math.tan(math.radians(22))
neck = far - 104 * math.cos(math.radians(22))
mid = bezier(arm(0), arm(40), arm(70), arm(108), 8)[:-1] + bezier(arm(108), arm(178), arm(202, 60), arm(266, 60), 30)[:-1] + \
    bezier(arm(266, 60), arm(299, 60), arm(331, 54), arm(neck, (far - neck) * LEAN), 14)

ring(PX, PY, 120, w=5, fill=.10, hole=True)
ring(PX, PY, 104, w=2.5, ink=.7)
with quick(.4):
    s.line([arm(-122), arm(-30)], 12)
s.poly(beside([arm(-108), arm(-60)], 30) + beside([arm(-108), arm(-60)], -30)[::-1], fill=.26, w=5, hole=True)
s.poly(beside([arm(-60), arm(-46)], 30) + beside([arm(-60), arm(-46)], -30)[::-1], fill=.1, w=4, hole=True)
with quick(.15):
    for o in range(-24, 25, 8):
        s.line([arm(-58, o), arm(-51 if o % 16 else -47, o)], 2)
s.label(797, 100, "COUNTERWEIGHT", to=(873, 262), size=BIG, anchor="l")
s.poly(beside(mid, 9) + beside(mid, -9)[::-1], fill=.14, w=4, hole=True)
s.poly([arm(*q) for q in arc_points(0, -40, 28, 28, 180, 360, 3) + arc_points(0, 40, 28, 28, 0, 180, 3)], fill=.22, w=4, hole=True)
ring(PX, PY, 36, w=3, fill=.06, hole=True)
s.poly(beside([arm(-40), arm(40)], 9) + beside([arm(-40), arm(40)], -9)[::-1], fill=.14, w=0, hole=True)
for d in (9, -9):
    s.line(beside([arm(-46), arm(52)], d), 4)
for o in (-52, 52):
    ring(*arm(0, o), 7, w=3, hole=True)
ring(PX, PY, 15, w=4, hole=True)
s.line([arm(-7), arm(7)], 3)
s.line([arm(0, -7), arm(0, 7)], 3)

# headshell, turned 22 degrees towards the spindle
H = math.degrees(math.atan2(U[1], U[0]))
H = min((H + 22, H - 22), key=lambda h: math.dist(polar(TX, TY, 60, h), (SX, SY)))
shell = lambda x, y: turned([(TX + x, TY + y)], H, (TX, TY))[0]
s.poly([shell(x, y) for x, y in ((-92, -10), (-78, -10), (-62, -20), (16, -20), (24, -12), (24, 12), (16, 20), (-62, 20), (-78, 10), (-92, 10))], fill=.24, w=5, hole=True)
s.poly([shell(x, y) for x, y in ((-106, -13), (-90, -13), (-90, 13), (-106, 13))], fill=.4, w=3, hole=True)
out = -1 if math.dist(shell(0, -60), (SX, SY)) > math.dist(shell(0, 60), (SX, SY)) else 1
s.line(smooth([shell(2, 21 * out), shell(5, 33 * out), shell(18, 40 * out), shell(28, 38 * out)], 8), 5)
for y in (-12.7, 12.7):
    s.line([shell(-34, y), shell(4, y)], 4)
s.label(738, 842, "HEADSHELL", to=shell(-40, 20 * out), size=BIG, anchor="m")
s.label(994, 506, "S ARM 230 MM", to=max(beside(mid, d)[25] for d in (9, -9)), size=BIG, anchor="l")

# anti-skate: the dial, and the way it pushes the arm
KX, KY = 905.9, 360.7
ring(KX, KY, 23, w=4, fill=.2, hole=True)
with quick(.15):
    for a in range(-210, 31, 40):
        s.line([polar(KX, KY, 14, a), polar(KX, KY, 21, a)], 2)
s.line([(KX, KY), polar(KX, KY, 13, -60)], 3)
s.arc(PX, PY, 86, 104, 56, w=5)
arrowhead(polar(PX, PY, 86, 42), 42 - 82, 22)
s.label(994, 330, "ANTI-SKATE", to=(KX + 24, KY - 4), size=BIG, anchor="l")

# the signal: from the stylus through headshell and tube to the pivot
s.wire([(TX, TY), shell(-60, 0)] + [p for p in mid[::-1] if math.dist(p, (PX, PY)) > 20] + [arm(17)], w=5)
s.save()
