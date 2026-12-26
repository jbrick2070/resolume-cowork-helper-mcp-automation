"""A two-channel DJ mixer as a signal path: cartridge, preamp, source switch, trim, EQ, channel fader for each deck,
the crossfader where they meet, the mix, the master out and the meter; then the headphone path, which leaves before the faders."""
import contextlib
import math

from pen import SIGNAL, Sheet, arc_points

s = Sheet("dj_mixer")
BIG = 42
ONE, TWO = 262, 742                                         # the two rows
ABOVE, BELOW = 84, 442                                      # lettering over and under the first row
CART, PRE, SEL, TRIM, EQ, TAP, FADE = 121, 312, 478, 604, 764, 900, 1020
XF, XY, XW, XH = 1290, 502, 340, 320
MIX, KNOB, OUT = 1535, 1668, 1815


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


def steps(*points):
    """The same line in steps of a pixel: its dashes then come out even."""
    out = []
    for a, b in zip(points, points[1:]):
        n = max(1, int(math.dist(a, b)))
        out += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]
    return out + [points[-1]]


def ring(x, y, r, fill=0.0, w=4, kind=0, ink=1.0, hole=False):
    s.poly(arc_points(x, y, r, r, -90, 270, step=1.5)[:-1], fill, w, kind, ink, hole)


def knob(x, y, r, at, ticks=11, w=5, reach=10):
    """A round knob: scale from 7 to 5 o'clock, pointer at `at` degrees from straight up."""
    with quick(.12):
        for i in range(ticks):
            a = -225 + 270 * i / (ticks - 1)
            if abs(math.sin(math.radians(a))) < .35 and r > 30:
                continue                                    # room for the wire
            s.line([polar(x, y, r + 7, a), polar(x, y, r + 7 + reach, a)], 3)
    ring(x, y, r, w=w, fill=.18, hole=True)
    if r > 30:
        ring(x, y, r * .66, w=2.5, ink=.8)
    s.line([polar(x, y, r * .3, at - 90), polar(x, y, r * .92, at - 90)], w + 1)


def cartridge(y):
    x = CART
    s.rect(x - 58, y - 66, 124, 16, r=4, line=4, fill=.25)  # headshell
    s.poly([(x - 38, y - 50), (x + 60, y - 50), (x + 60, y + 36), (x + 6, y + 36), (x - 38, y + 4)], fill=.12, w=5)
    for cy in (y - 24, y + 14):                             # two coils
        turns = []
        for i in range(4):
            turns += arc_points(x + 6 + i * 12, cy, 6, 11, 180, 360, 2)
        s.line([(x - 12, cy)] + turns + [(x + 58, cy)], 4)
    s.line([(x + 16, y + 36), (x - 28, y + 58)], 6)
    s.poly([(x - 38, y + 52), (x - 22, y + 58), (x - 33, y + 78)], fill=.8, w=3)


def preamp(y):
    """The playback curve inside is computed: down to 500 Hz, flatter until 2 kHz, then down again."""
    x = PRE
    s.poly([(x - 80, y - 98), (x + 90, y), (x - 80, y + 98)], fill=.10, w=6)

    def gain(f):
        w = 2 * math.pi * f
        return 10 * math.log10((1 + (w * 318e-6) ** 2) / ((1 + (w * 3180e-6) ** 2) * (1 + (w * 75e-6) ** 2)))
    curve = [(x - 65 + 84 * i / 60, y - (gain(20 * 1000 ** (i / 60)) - gain(1000)) * 1.75) for i in range(61)]
    s.line([(x - 68, y), (x + 30, y)], 2, ink=.7)
    s.line(curve, 6)


def selector(y):
    a, b, pole = (SEL - 34, y), (SEL - 34, y + 48), (SEL + 34, y)
    s.line([(b[0], y + 96), (b[0], b[1] + 9)], 4)
    ring(b[0], y + 107, 11, w=4)
    s.line(steps((pole[0] - 8, y + 6), (b[0] + 9, b[1] - 6)), 3, dash=(9, 7))
    ring(*b, 9, w=4, hole=True)
    s.line([pole, a], 9)
    ring(*a, 9, w=4, fill=1)
    ring(*pole, 9, w=4, hole=True)


def equaliser(y):
    s.rect(EQ - 82, y - 145, 164, 290, r=12, line=6, fill=.08)
    with quick(.5):
        for k, at in ((-1, 40), (0, -20), (1, 75)):
            cy = y + k * 94
            if k < 1:
                s.line([(EQ - 82, cy + 47), (EQ + 82, cy + 47)], 2, ink=.6)
            knob(EQ - 38, cy, 25, at, ticks=7, w=4, reach=6)
            bump = {-1: lambda u: 1 / (1 + math.exp(-(u - .5) * 14)), 0: lambda u: math.exp(-((u - .5) / .17) ** 2),
                    1: lambda u: 1 / (1 + math.exp((u - .5) * 14))}[k]
            for high, w in ((-20, 4), (28, 2.5)):           # up a little, down to nothing
                s.line([(EQ + 10 + 60 * i / 40, cy - 2 + high * bump(i / 40)) for i in range(41)], w)


def fader(y, at):
    """at: 0 at the bottom, 1 at the top."""
    x = FADE
    s.rect(x - 50, y - 145, 100, 290, r=12, line=6, fill=.08)
    with quick(.12):
        for i in range(11):
            ty = y - 112 + i * 22.4
            for d in (-1, 1):
                s.line([(x + d * 18, ty), (x + d * (34 if i % 5 == 0 else 28), ty)], 3)
    s.rect(x - 5, y - 118, 10, 236, r=5, line=3, hole=True)
    cy = y + 112 - 224 * at
    s.rect(x - 32, cy - 24, 64, 48, r=6, line=5, fill=.3, hole=True)
    s.line([(x - 32, cy), (x + 32, cy)], 5)


def row(y, at, names):
    def name(x, line, text):
        if names:
            s.label(x, line, text, size=BIG, anchor="m")
    cartridge(y)
    name(CART + 32, BELOW, "CARTRIDGE")
    s.wire([(CART + 62, y), (PRE - 82, y)], w=3)
    preamp(y)
    name(PRE, ABOVE, "RIAA PREAMP")
    s.wire([(PRE + 92, y), (SEL - 45, y)], arrow=False)
    selector(y)
    name(SEL, BELOW, "PHONO / LINE")
    s.wire([(SEL + 44, y), (TRIM - 41, y)], arrow=False)
    knob(TRIM, y, 36, 20, reach=9)
    name(TRIM, ABOVE, "TRIM")
    s.wire([(TRIM + 41, y), (EQ - 85, y)])
    equaliser(y)
    name(EQ, ABOVE, "3-BAND EQ")
    s.wire([(EQ + 85, y), (FADE - 53, y)])
    ring(TAP if names else TAP + 32, y, 10, w=0, fill=1, kind=SIGNAL)
    fader(y, at)
    name(FADE, ABOVE, "CHANNEL FADER")


# ---------------------------------------------------------------- two channels, each into its side of the crossfader
LEFT, RIGHT, TOP, FOOT = XF - XW / 2, XF + XW / 2, XY - XH / 2, XY + XH / 2
row(ONE, .82, True)
s.wire([(FADE + 53, ONE), (LEFT + 62, ONE), (LEFT + 62, TOP - 3)])
row(TWO, .64, False)
s.wire([(FADE + 53, TWO), (RIGHT - 62, TWO), (RIGHT - 62, FOOT + 3)])

s.rect(LEFT, TOP, XW, XH, r=16, line=7, fill=.08)
gx, gw, gy, gh = LEFT + 34, XW - 68, TOP + 30, 100          # what each side lets through
down = [(gx + gw * i / 40, gy + gh * (1 - math.cos(math.pi / 2 * i / 40))) for i in range(41)]
up = [(gx + gw * i / 40, gy + gh * (1 - math.sin(math.pi / 2 * i / 40))) for i in range(41)]
both = [max(a, b, key=lambda p: p[1]) for a, b in zip(down, up)]
s.poly([(gx, gy + gh)] + both + [(gx + gw, gy + gh)], fill=.22, w=0)
s.line([(gx, gy - 8), (gx, gy + gh), (gx + gw, gy + gh), (gx + gw, gy - 8)], 3, ink=.8)
s.line(down, 6)
s.line(up[::-1], 6)
sy = FOOT - 88
with quick(.15):
    for i in range(11):
        x = gx + 10 + (gw - 20) * i / 10
        s.line([(x, sy - 34), (x, sy - (22 if i % 5 else 14))], 3)
s.rect(gx, sy - 6, gw, 12, r=6, line=4, hole=True)
s.rect(XF - 32, sy - 48, 64, 96, r=8, line=6, fill=.3, hole=True)
s.line([(XF, sy - 48), (XF, sy + 48)], 6)
ay = FOOT - 26                                              # A and B, engraved
s.line([(gx, ay), (gx + 13, ay - 34), (gx + 26, ay)], 5)
s.line([(gx + 5, ay - 11), (gx + 21, ay - 11)], 5)
bx = gx + gw - 24
s.line([(bx, ay)] + [(bx, ay - 34), (bx + 11, ay - 34)] + arc_points(bx + 11, ay - 26, 9, 8, -90, 90, 2) + [(bx, ay - 18), (bx + 13, ay - 18)] +
       arc_points(bx + 13, ay - 9, 10, 9, -90, 90, 2) + [(bx, ay)], 5)
s.label(XF + 40, TOP - 34, "CROSSFADER", size=BIG, anchor="m")

# ---------------------------------------------------------------- the mix, the way out, the meter
for d in (-24, 24):
    s.wire([(RIGHT + 4, XY + d), (MIX - 30, XY + d)])
ring(MIX, XY, 36, w=6, fill=.10)
s.line([(MIX - 18, XY), (MIX + 18, XY)], 7)
s.line([(MIX, XY - 18), (MIX, XY + 18)], 7)
s.wire([(MIX + 39, XY), (KNOB - 49, XY)], arrow=False)
knob(KNOB, XY, 44, 35, w=6)
s.label(KNOB + 6, 402, "MASTER LEVEL", size=BIG, anchor="m")
for d in (-1, 1):
    s.wire([(KNOB + 48, XY + 11 * d), (1748, XY + 11 * d), (1748, XY + 38 * d), (OUT - 28, XY + 38 * d)], w=5)
for d in (-1, 1):
    ring(OUT, XY + 38 * d, 27, w=5, fill=.15)
    ring(OUT, XY + 38 * d, 14, w=3)
    ring(OUT, XY + 38 * d, 5, w=0, fill=1)
s.label(1858, 606, "MASTER OUT", size=BIG, anchor="r")

s.wire([(MIX, XY - 39), (MIX, 216), (1761, 216)])
s.rect(1765, 72, 92, 288, r=10, line=5, fill=.06)
with quick(.3):
    for i in range(10):
        for side, lit in ((0, 8), (1, 7)):
            s.rect(1776 + side * 37, 330 - i * 27.4, 32, 19, line=2.5, fill=(.75 if i < 7 else .5) if i < lit else .06)
s.label(1750, 110, "LEVEL METER", size=BIG, anchor="r")

# ---------------------------------------------------------------- the headphones: taken before the channel faders
Q1, Q2, CUE, MAS, POLE, HK, HX = 950, 968, (1206, 950), (1206, 893), (1296, 921), 1420, 1725
s.label(TAP + 22, XY, "CUE TAP", size=BIG, anchor="l")
s.wire([(TAP, ONE + 11), (TAP, TWO - 13)] + arc_points(TAP, TWO, 13, 13, -90, -270, 2) + [(TAP, Q2), (1160, Q2), (1160, Q1)], w=4, arrow=False)
s.wire([(TAP + 32, TWO + 11), (TAP + 32, Q1), (CUE[0] - 12, Q1)], w=4)
ring(1160, Q1, 7, w=0, fill=1, kind=SIGNAL)
s.wire([(MIX, XY + 39), (MIX, 836), (1160, 836), (1160, MAS[1]), (MAS[0] - 12, MAS[1])], w=4)
s.line(steps((POLE[0] - 10, POLE[1] - 3), (MAS[0] + 11, MAS[1] + 4)), 3, dash=(9, 7))
s.line([POLE, CUE], 9)
ring(*CUE, 9, w=4, fill=1)
ring(*MAS, 9, w=4, hole=True)
ring(*POLE, 9, w=4, hole=True)
s.label(1290, 1003, "CUE / MASTER", size=BIG, anchor="m")
s.wire([(POLE[0] + 12, POLE[1]), (HK - 41, POLE[1])], arrow=False)
knob(HK, POLE[1], 36, -30, reach=9)
s.wire([(HK + 41, POLE[1]), (HX - 128, POLE[1])])
band = arc_points(HX, 812, 116, 116, 180, 360) + arc_points(HX, 812, 98, 98, 360, 180)
s.poly(band, fill=.12, w=5)
for d in (-1, 1):
    x = HX + d * 107
    s.line([(x, 812), (x, 850)], 10)
    s.poly([(x + d * a, b) for a, b in ((-17, 846), (8, 846), (22, 862), (22, 938), (8, 954), (-17, 954))], fill=.2, w=5, hole=True)
    s.poly([(x + d * a, b) for a, b in ((-17, 852), (-34, 860), (-34, 940), (-17, 948))], fill=.35, w=4, hole=True)
s.label(HX, 1003, "HEADPHONES", size=BIG, anchor="m")
s.save()
