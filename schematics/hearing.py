"""How a parameter hears music in Resolume: the sound is split into its frequencies, a band of them is picked (L, M or H), Gain makes
it stronger, Fall says how slowly it sinks again, and the result turns a knob between two ends. The curve in the third box is computed:
up at once, down in a straight line. Order: along the way of the sound."""
import math

from pen import Sheet, arc_points

s = Sheet("hearing")
BIG = 54


def panel(x, y, w, h, text):
    s.rect(x, y, w, h, r=10, line=5, fill=.07)
    s.label(x + w / 2, y - 48, text, size=BIG)


def beat(t):
    """How loud the bass is at t beats: a kick on every beat, some rumble in between."""
    f = t % 1.0
    return max(math.exp(-9.0 * f), .16 + .06 * math.sin(17.0 * t))


# ---------------------------------------------------------------- the sound
panel(60, 150, 560, 300, "SOUND")
s.line([(80, 300), (600, 300)], w=2, ink=.6)
wave = [(84 + 512 * i / 700, 300 - 118 * beat(3.0 * i / 700 + .001) * math.sin(i * .62) - 14 * math.sin(i * 1.9)) for i in range(701)]
# ---------------------------------------------------------------- its frequencies
X, WIDE = 740, 680
panel(X, 150, WIDE, 300, "SPECTRUM")
for k, (a, b, name) in enumerate(((0.0, .18, "L"), (.2, .55, "M"), (.55, .9, "H"))):
    s.rect(X + 14 + a * (WIDE - 28), 164, (b - a) * (WIDE - 28) - 6, 272, line=3, fill=.35 if k == 0 else .10, ink=1.0 if k == 0 else .5)
    s.label(X + 14 + (a + b) / 2 * (WIDE - 28), 500, name, size=60)
bars = 34
for i in range(bars):
    f = (i + .5) / bars
    h = 226 * (.95 * math.exp(-((f - .09) / .10) ** 2) + .42 * math.exp(-((f - .36) / .20) ** 2) + .16 * (1 - f)) * (.86 + .14 * math.sin(i * 2.3))
    s.rect(X + 18 + i * (WIDE - 36) / bars, 432 - h, (WIDE - 36) / bars - 6, h, line=0, fill=.95 if f < .18 else .45)
# ---------------------------------------------------------------- gain
s.poly([(1530, 210), (1530, 390), (1700, 300)], w=6, fill=.2)
s.label(1610, 160, "GAIN", size=BIG)
s.label(1572, 300, "+", size=64)
# ---------------------------------------------------------------- up at once, down slowly
panel(1090, 640, 740, 300, "FALL")
level, curve, raw = 0.0, [], []
for i in range(701):
    loud = beat(4.0 * i / 700 + .001)
    level = max(loud, level - 1.35 * 4.0 / 700)
    raw.append((1108 + 704 * i / 700, 920 - 246 * loud))
    curve.append((1108 + 704 * i / 700, 920 - 246 * level))
s.line(raw, w=4, dash=(12, 9), ink=.8)
s.label(1460, 992, "UP AT ONCE, DOWN SLOWLY", size=BIG)
# ---------------------------------------------------------------- the knob
KX, KY = 820, 790
s.arc(KX, KY, 138, 135, 405, w=16, ink=.45)
s.circle(KX, KY, 100, w=6, fill=.2)
s.line([(KX, KY), (KX + 88 * math.cos(math.radians(330)), KY + 88 * math.sin(math.radians(330)))], w=12)
s.label(KX, 594, "ANY KNOB", size=BIG)
s.label(KX - 116, 936, "IN", size=48)
s.label(KX + 122, 936, "OUT", size=48)
# ---------------------------------------------------------------- the picture
panel(60, 640, 500, 300, "THE PICTURE")
for r, ink in ((52, 1.0), (84, .7), (118, .45)):
    s.circle(310, 790, r, w=5, fill=.4 if r == 52 else 0, ink=ink)
# ---------------------------------------------------------------- the way of the sound
s.wire(wave, w=6, arrow=False)
s.wire([(624, 300), (734, 300)], w=9)
s.wire([(1424, 300), (1524, 300)], w=9)
s.wire([(1704, 300), (1880, 300), (1880, 790), (1838, 790)], w=9)
s.wire(curve, w=8, arrow=False)
s.wire([(1086, 790), (982, 790)], w=9)
s.wire(arc_points(KX, KY, 138, 138, 135, 330), w=16, arrow=False)
s.wire([(660, 790), (566, 790)], w=9)
s.save()
