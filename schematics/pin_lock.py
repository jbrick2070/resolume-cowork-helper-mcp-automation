"""Pin tumbler lock in section, the right key in: every joint lies on the shear line.
One inch is 701 px in both views. Left the section along the plug, right the end view at one pin."""
import math

from pen import LETTER, Sheet, arc_points

s = Sheet("pin_lock")
INCH = 701
X0, X1 = 576, 1306                                      # plug face and rear end
TOP, SHEAR, LOW, END = 108, 464, 814, 886               # shell, plug (0.500 inch), shell
PINS = [X0 + .231 * INCH + .156 * INCH * k for k in range(5)]
KEYPIN = [round(v * INCH) for v in (.210, .240, .195, .255, .225)]
DRIVER = round(.200 * INCH)
HALF, SHAFT, SLOT = 40, 43, 572                         # half a pin, half a shaft, top of the keyway
SLOPE = 1 / math.tan(math.radians(50))                  # notches open at 100 degrees


def at_once(*jobs):
    start = end = s.clock
    for job in jobs:
        s.clock = start
        job()
        end = max(end, s.clock)
    s.clock = end


def quick(job, share):
    """The same strokes in a part of the time."""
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


def cut(shape, angle, fill, gap=15):
    """A cut face: a light tone and slanted lines."""
    s.poly(shape, fill=fill, w=0)
    quick(lambda: s.hatch(shape, gap=gap, angle=angle, w=2, ink=.42), .06)


def spring(x, y0, y1, turns=6, r=33):
    n = 16
    step = (y1 - y0) / turns
    for k in range(turns):
        at_once(lambda: s.line([(x + r * math.cos(math.pi * i / n), y0 + step * (k + .5 * i / n)) for i in range(n + 1)], 6),
                lambda: s.line([(x - r * math.cos(math.pi * i / n), y0 + step * (k + .5 + .5 * i / n)) for i in range(n + 1)], 2, ink=.55))


def driver(x):
    y = SHEAR - DRIVER
    s.poly([(x - HALF + 5, y), (x + HALF - 5, y), (x + HALF, y + 5), (x + HALF, SHEAR - 7), (x - HALF, SHEAR - 7), (x - HALF, y + 5)], fill=.3, w=4, hole=True)
    s.line([(x - 20, y + 14), (x - 20, SHEAR - 20)], 2, ink=.5)


def keypin(x, long):
    tip = SHEAR + long
    s.poly([(x - HALF, SHEAR + 7), (x + HALF, SHEAR + 7), (x + HALF, tip - 20 * SLOPE), (x + 20, tip), (x - 20, tip), (x - HALF, tip - 20 * SLOPE)], fill=.16, w=4, hole=True)
    s.line([(x - 20, SHEAR + 20), (x - 20, tip - 18)], 2, ink=.5)


# ---------------------------------------------------------------- shell and plug
shell = [(X0, TOP), (X1, TOP), (X1, SHEAR)]
for x in PINS[::-1]:
    shell += [(x + SHAFT, SHEAR), (x + SHAFT, 140), (x - SHAFT, 140), (x - SHAFT, SHEAR)]
shell.append((X0, SHEAR))
cut(shell, 45, .1)
wall = [(X0, LOW), (X1, LOW), (X1, END), (X0, END)]
cut(wall, 45, .1)
at_once(lambda: s.line([(X0, SHEAR), (X0, TOP), (X1, TOP), (X1, SHEAR)], 6), lambda: s.line(wall, 6, close=True))
clear((548, 136), (604, 136))
s.label(540, 136, "SHELL", to=(606, 136), anchor="r")

sides = [X0] + [x + d for x in PINS for d in (-SHAFT, SHAFT)] + [X1]
for a, b in zip(sides[::2], sides[1::2]):
    cut([(a, SHEAR), (b, SHEAR), (b, SLOT), (a, SLOT)], -45, .2)
at_once(lambda: s.line([(X0, SHEAR), (X0, LOW)], 6), lambda: s.line([(X1, SHEAR), (X1, LOW)], 6))
at_once(*[lambda a=a, b=b: s.line([(a, SLOT), (b, SLOT)], 4) for a, b in zip(sides[::2], sides[1::2])])
at_once(*[lambda x=x, d=d: s.line([(x + d, SLOT), (x + d, 140 if d < 0 else 140)], 4) for x in PINS for d in (-SHAFT, SHAFT)],
        *[lambda x=x: s.line([(x - SHAFT, 140), (x + SHAFT, 140)], 4) for x in PINS])

# ---------------------------------------------------------------- springs and drivers
at_once(*[lambda x=x: spring(x, 146, SHEAR - DRIVER - 4) for x in PINS])
clear((548, 232), (PINS[0] - 34, 232))
s.label(540, 232, "SPRINGS", to=(PINS[0] - 32, 232), anchor="r")
at_once(*[lambda x=x: driver(x) for x in PINS])
clear((548, 344), (PINS[0] - 28, 344))
s.label(540, 344, "DRIVER PINS", to=(PINS[0] - 26, 344), anchor="r")


# ---------------------------------------------------------------- the key
def edge(x):
    """Height of the cut edge at x."""
    y = 574.0
    for p, long in zip(PINS, KEYPIN):
        y = max(y, SHEAR + long - max(0.0, abs(x - p) - 20) * SLOPE)
    return y


bx, by, br = 250, 692, 160                              # the bow
t0, t1 = math.degrees(math.asin((548 - by) / br)), math.degrees(math.asin((LOW - by) / br))
key = [(X0, 574), (X0, 548)] + arc_points(bx, by, br, br, t0, t1 - 360)
key += [(1206, LOW), (1229, LOW - 30), (1229, 648), (1212, edge(1212))] + [(x, edge(x)) for x in range(1210, X0 + 1, -3)]
s.poly(key, fill=.22, w=6, hole=True)
s.circle(bx - 82, by, 30, w=5, hole=True)
s.line(arc_points(bx, by, br - 20, br - 20, t0 - 14, t1 - 346), 2, ink=.55)
at_once(lambda: s.line([(470, 716), (1229, 716)], 3), lambda: s.line([(470, 748), (1229, 748)], 3), lambda: s.line(arc_points(470, 732, 16, 16, 90, 270), 3))
s.label(bx, 900, "KEY", anchor="m")
clear((PINS[2], 936), (PINS[2], 640))
s.label(PINS[2], 960, "KEY CUTS", to=(PINS[2], SHEAR + KEYPIN[2] + 14), anchor="m")

at_once(*[lambda x=x, v=v: keypin(x, v) for x, v in zip(PINS, KEYPIN)])
clear((548, 512), (PINS[0] - 28, 512))
s.label(540, 512, "KEY PINS", to=(PINS[0] - 26, 512), anchor="r")
clear((1267, 936), (1267, 770))
s.label(1212, 960, "KEYWAY", to=(1267, 768), anchor="m")

# ---------------------------------------------------------------- the line they all must reach
s.line([(X0 - 8, SHEAR), (X1 + 8, SHEAR)], 9, kind=LETTER)
s.label(540, 428, "SHEAR LINE", to=(X0 - 6, SHEAR - 4), anchor="r")
for x in PINS[:2]:
    s.line([(x, 100), (x, 62)], 2, ink=.8)
s.line([(PINS[0] + 14, 76), (PINS[1] - 14, 76)], 3)
for x, d in ((PINS[0], 1), (PINS[1], -1)):
    s.poly([(x, 76), (x + 18 * d, 69), (x + 18 * d, 83)], fill=1.0, w=0)
s.label(PINS[1] + 22, 76, "PIN SPACING", anchor="l")

# ---------------------------------------------------------------- cam
s.rect(X1 + 3, 598, 22, 82, fill=.3, line=4)
s.rect(X1 + 25, 560, 22, 372, r=8, fill=.2, line=5)
s.label(X1 + 68, 912, "CAM", anchor="l")

# ---------------------------------------------------------------- end view
CX, CY, PR, SR = 1636, 639, 175, 218
s.label(CX, 74, "END VIEW", anchor="m")
nb = 95
t = math.degrees(math.asin(nb / SR))
outer = [(CX - nb, TOP), (CX + nb, TOP)] + arc_points(CX, CY, SR, SR, -90 + t, 270 - t)
plugtop = math.degrees(math.asin(SHAFT / PR))
ring = [(CX - SHAFT, 140), (CX + SHAFT, 140)] + arc_points(CX, CY, PR, PR, -90 + plugtop, 270 - plugtop)
cut(outer + [outer[0]] + ring[:1] + ring[::-1], 45, .1)
s.poly(outer, w=6)
s.line([ring[-1], ring[0], ring[1], ring[2]], 4)
way = [(-28, SLOT), (-28, 700), (-8, 716), (-8, 748), (-28, 764), (-28, 812), (28, 812), (28, 700), (12, 690), (12, 664), (28, 654), (28, SLOT)]
way = [(CX + a, b) for a, b in way]
face = arc_points(CX, CY, PR, PR, -90 + plugtop, 90 - 9.2) + [q for q in way[6:]] + [(CX + SHAFT, SLOT)]
cut(face, -45, .2)
face = [(CX - SHAFT, SLOT)] + way[:6] + arc_points(CX, CY, PR, PR, 90 + 9.2, 270 - plugtop)
cut(face, -45, .2)
s.line([(CX - SHAFT, SHEAR + 6), (CX - SHAFT, SLOT)] + way[:6], 4)
s.line([(CX + SHAFT, SHEAR + 6), (CX + SHAFT, SLOT)] + way[:5:-1], 4)
spring(CX, 146, SHEAR - DRIVER - 4)
driver(CX)
y = SHEAR + KEYPIN[2]
blade = [(-22, y), (-22, 703), (-2, 719), (-2, 745), (-22, 761), (-22, 806), (22, 806), (22, 704), (6, 693), (6, 661), (22, 651), (22, y)]
s.poly([(CX + a, b) for a, b in blade], fill=.3, w=4, hole=True)
keypin(CX, KEYPIN[2])
s.circle(CX, CY, PR, w=7, kind=LETTER)
s.line([(X1 + 22, SHEAR), (X1 + 22 + 168, SHEAR)], 2, ink=.7, dash=(16, 8))
turn = arc_points(CX, CY, 118, 118, -42, 36)
for a, b in zip(turn, turn[4:]):
    clear(a, b, 30)
s.line(turn[:-3], 6)
a, b = turn[-1], turn[-5]
d = math.dist(a, b)
u = ((a[0] - b[0]) / d, (a[1] - b[1]) / d)
s.poly([(a[0] + 8 * u[0], a[1] + 8 * u[1]), (a[0] - 22 * u[0] - 15 * u[1], a[1] - 22 * u[1] + 15 * u[0]), (a[0] - 22 * u[0] + 15 * u[1], a[1] - 22 * u[1] - 15 * u[0])], fill=1.0, w=0)
clear((1560, 936), (1560, 740))
s.label(1560, 960, "PLUG", to=(1560, 738), anchor="m")
s.save()
