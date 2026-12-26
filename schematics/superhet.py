"""Five-tube superhet AM receiver: loop antenna to loudspeaker, light in signal order.

The little curves share one time scale: 10 waves of the station, 17 of the oscillator, 7 of the difference (660, 1115 and
455 kHz are 10 : 16.9 : 6.9), and then the sound that rode on them.
"""
import math

from pen import SIGNAL, Sheet, arc_points

s = Sheet("superhet")

Y = 370                              # the height of the signal line, all along the set
TOP, BOTTOM, TITLE = 190, 684, 649   # the tube boxes and the line their names stand on
LEAD = 212                           # plate leads run here
AVC = 128                            # the control voltage goes back here
RAIL = 728                           # the common supply line
T1, T2, T3, T4 = (290, 232), (722, 210), (1132, 215), (1382, 230)      # left edge, width
IF1, IF2, CAN = 552, 962, 140
WINDOW = 166                         # width of every little curve
mid = lambda box: box[0] + box[1] / 2
polar = lambda x, y, r, a: (x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a)))


# ---- symbols
def coil(x, y0, y1, turns, side):
    """An upright winding from y0 to y1; side=1 bulges right, -1 left."""
    r, out = (y1 - y0) / turns / 2, []
    for i in range(turns):
        c = y0 + r * (2 * i + 1)
        out += [(x + side * abs(r) * 1.1 * math.sin(math.radians(a)), c - r * math.cos(math.radians(a))) for a in range(0, 181, 20)]
    return out


def capacitor(x, y0, y1, half=15, gap=11):
    y = (y0 + y1) / 2
    s.line([(x, y0), (x, y - gap / 2)], 3)
    s.line([(x - half, y - gap / 2), (x + half, y - gap / 2)], 5)
    s.line([(x - half, y + gap / 2), (x + half, y + gap / 2)], 5)
    s.line([(x, y + gap / 2), (x, y1)], 3)


def slanted_arrow(x, y, r=34):
    s.line([(x - r, y + r), (x + r - 8, y - r + 8)], 3)
    s.poly([(x + r, y - r), (x + r - 19, y - r + 7), (x + r - 7, y - r + 19)], fill=1, w=0)


def grid(x, y, half=38):
    for a in (-half, -10, half - 20):
        s.line([(x + a, y), (x + a + 20, y)], 5)


def tube(x, top, bottom, half, grids, cathode, plate=276, plate_w=8):
    """Glass, plate, grids (their heights, from the top), cathode and heater."""
    s.rect(x - half, top, 2 * half, bottom - top, r=half, fill=.3, line=7)
    s.arc(x, top + half, half - 12, 196, 244, w=3, ink=.6)
    s.line([(x - 34, plate), (x + 34, plate)], plate_w)
    for g in grids:
        grid(x, g)
    s.line([(x - 34, cathode + 14)] + arc_points(x - 24, cathode + 10, 10, 10, 180, 270) + arc_points(x + 24, cathode + 10, 10, 10, 270, 360) + [(x + 34, cathode + 14)], 5)
    s.line([(x - 13, bottom - 4), (x - 13, cathode + 32), (x, cathode + 16), (x + 13, cathode + 32), (x + 13, bottom - 4)], 3)


def box(x, w, top, bottom, name):
    """A stage: the picture above, its name on the strip below."""
    s.poly(arc_points(x + 14, top + 14, 14, 14, 180, 270) + arc_points(x + w - 14, top + 14, 14, 14, 270, 360) + [(x + w, bottom - 70), (x, bottom - 70)], fill=.1, w=0)
    s.rect(x, top, w, bottom - top, r=14, line=3)
    s.line([(x, bottom - 70), (x + w, bottom - 70)], 2, ink=.6)
    s.label(x + w / 2, bottom - 35, name)


def curve(x, f, y=566, w=3, n=260, wide=WINDOW):
    s.line([(x - wide / 2, y), (x + wide / 2, y)], 2, ink=.4)
    s.line([(x + wide * (i / n - .5), y - f(i / n)) for i in range(n + 1)], w)


sound = lambda t: .66 * math.sin(2 * math.pi * t) + .34 * math.sin(4 * math.pi * t + .9)       # what is being said
ride = lambda t, waves, size: size * (.58 + .42 * sound(t)) * math.sin(2 * math.pi * waves * t)


def if_coil(x, name, plate_x):
    """The plate lead of one tube into the first of two tuned windings."""
    p, q, a, b, y1 = x + 53, x + CAN - 53, x + 23, x + CAN - 23, 530
    s.rect(x, 252, CAN, 324, r=8, fill=.1, line=4)
    s.label(x + CAN / 2, TITLE, name)
    s.label(x + CAN / 2, 171, "455 KHZ")
    for c, e in ((a, p), (b, q)):
        s.line([(e, Y), (c, Y)], 3)
        capacitor(c, Y, y1)
        s.line([(c, y1), (e, y1)], 3)
    s.wire([(plate_x, 272), (plate_x, LEAD), (p, LEAD), (p, Y)] + coil(p, Y, y1, 8, 1), 5, arrow=False)
    return coil(q, y1, Y, 8, -1)


# ---- loop antenna with its tuning capacitor
cx, cy, CY = 150, 290, 446
way = [(cx - 34, cy + 34)]
for r in range(34, 91, 14):                          # from the inside out
    way += [(cx - r, cy - r), (cx + r, cy - r), (cx + r, cy + r), (cx - r - 14, cy + r)]
way[-2:] = [(cx + 90, Y)]
s.wire(way, 5, arrow=False)
s.label(60, 158, "LOOP ANTENNA", anchor="l")
s.line([(cx + 90, Y), (cx + 90, CY), (185, CY)], 4)
s.line([(185, CY - 24), (185, CY + 24)], 6)
s.line([(171, CY - 24), (171, CY + 24)], 6)
s.line([(171, CY), (cx - 34, CY), (cx - 34, cy + 34)], 4)
slanted_arrow(178, CY)

# ---- tube 1
x1 = mid(T1)
box(*T1, TOP, BOTTOM, "1 CONVERTER")
tube(x1, 236, 516, 62, (318, 344, Y, 396, 422), 460)
s.wire([(cx + 90, Y), (x1 - 40, Y)], 6)
s.dot(cx + 90, Y, 8, SIGNAL)
curve(x1, lambda t: ride(t, 10, 27))

# ---- its oscillator, tuned on the same shaft
dial, ox, oy, ow, oh, sy, NAME = 178, 340, 772, 330, 176, 860, 994
s.line([(178, CY + 40), (178, sy - 74)], 3, dash=(18, 12))
s.circle(dial, sy, 74, fill=.14, w=5)
for a in range(-210, 31, 20):
    s.line([polar(dial, sy, 55, a), polar(dial, sy, 65, a)], 3)
s.circle(dial, sy, 30, fill=.3, w=4)
s.line([(dial, sy), polar(dial, sy, 52, -58)], 5)
s.label(60, NAME, "GANGED TUNING", anchor="l")
s.line([(dial + 76, sy), (370, sy)], 3, dash=(18, 12))
edge = [(ox, oy), (ox + ow, oy), (ox + ow, oy + oh), (ox, oy + oh)]
s.poly(edge, fill=.1, w=0)
s.line(edge + edge[:1], 4, dash=(18, 12))
a, b, y0, y1 = 396, 452, sy - 58, sy + 58
s.line([(b, y0), (a, y0)], 3)
capacitor(a, y0, y1, half=22, gap=13)
s.line([(a, y1), (b, y1)], 3)
slanted_arrow(a, sy, 32)
s.label(ox + ow / 2, NAME, "OSCILLATOR +455")
s.wire(coil(b, y1, y0, 6, 1) + [(b, 728), (265, 728), (265, 422), (x1 - 40, 422)], 5)
curve(570, lambda t: 34 * math.sin(2 * math.pi * 17 * t), y=sy, w=2.5, n=500)

# ---- the fixed frequency
x2, x3, x4 = mid(T2), mid(T3), mid(T4)
second = if_coil(IF1, "IF COIL 1", x1)
box(*T2, TOP, BOTTOM, "2 IF AMP")
tube(x2, 236, 516, 62, (312, 341, Y), 436)
s.wire(second + [(x2 - 40, Y)], 5)
curve(x2, lambda t: ride(t, 7, 34))
second = if_coil(IF2, "IF COIL 2", x2)

# ---- detector: a diode plate beside a triode
box(*T3, TOP, BOTTOM, "3 DETECTOR")
tube(x3, 236, 516, 62, (322,), 436)
s.line([(x3 - 38, Y), (x3 - 14, Y)], 8)
s.line([(x3 + 14, Y), (x3 + 38, Y)], 8)
s.wire(second + [(x3 - 40, Y)], 5)
curve(x3, lambda t: 18 * sound(t), w=4)

# ---- control voltage back to tubes 2 and 1
BACK = 30
s.dot(T3[0] + 18, Y, 7, SIGNAL)
s.wire([(T3[0] + 18, Y), (T3[0] + 18, AVC), (T2[0] + 18, AVC), (T2[0] + 18, Y - 4)], 4, dash=(16, 8))
s.dot(T2[0] + 18, AVC, 6, SIGNAL)
s.wire([(T2[0] + 18, AVC), (T1[0] + BACK, AVC), (T1[0] + BACK, Y - 4)], 4, dash=(16, 8))
s.label(945, 84, "AUTO VOLUME")

# ---- output tube, transformer, loudspeaker
box(*T4, 176, BOTTOM, "4 OUTPUT")
tube(x4, 230, 520, 72, (312, 341, Y), 436, plate_w=11)
s.wire([(x3, 272), (x3, LEAD), (1364, LEAD), (1364, Y), (x4 - 40, Y)], 5)
curve(x4, lambda t: 40 * sound(t), w=4)

p, q = 1656, 1698
s.line([(p + 17, 300), (p + 17, 460)], 4)
s.line([(q - 17, 300), (q - 17, 460)], 4)
s.poly([(1734, 352), (1756, 352), (1756, 408), (1734, 408)], fill=.3, w=5)
s.poly([(1756, 352), (1812, 246), (1812, 514), (1756, 408)], fill=.16, w=6)
s.label(1745, TITLE, "LOUDSPEAKER")
s.wire([(x4, 270), (x4, LEAD - 10), (p, LEAD - 10), (p, 310)] + coil(p, 310, 450, 7, 1), 5, arrow=False)
s.line([(q, 450), (q, 464), (1745, 464), (1745, 410)], 4)
s.wire(coil(q, 450, 310, 7, -1) + [(q, 296), (1745, 296), (1745, 350)], 5)
for r, a in ((150, 24), (172, 28)):
    s.arc(1686, 380, r, -a, a, w=5, kind=SIGNAL)

# ---- the supply: mains in, direct current out to all four
R = (1150, 500)
x5, top, bottom, my = R[0] + R[1] / 2, 768, 1020, 850
s.line([(918, my - 20), (962, my - 20)], 7)
s.line([(918, my + 20), (962, my + 20)], 7)
s.poly([(962, my - 40), (996, my - 40), (1026, my - 14), (1026, my + 14), (996, my + 40), (962, my + 40)], fill=.22, w=5)
box(*R, top, bottom, "5 RECTIFIER")
s.rect(x5 - 52, top + 14, 104, 156, r=52, fill=.3, line=7)
s.line([(x5 - 30, 814), (x5 + 30, 814)], 8)
s.line([(x5 - 28, 890)] + arc_points(x5 - 18, 886, 10, 10, 180, 270) + arc_points(x5 + 18, 886, 10, 10, 270, 360) + [(x5 + 28, 890)], 5)
s.line([(x5 - 11, 932), (x5 - 11, 906), (x5, 892), (x5 + 11, 906), (x5 + 11, 932)], 3)
s.wire([(1026, my), (1090, my), (1090, 814), (x5 - 34, 814)], 5)
curve(x5 - 146, lambda t: 30 * math.sin(4 * math.pi * t), y=884, wide=130)
curve(x5 + 146, lambda t: 40 * max(0, math.sin(4 * math.pi * t)), y=850, wide=130)
s.wire([(x5 + 30, 890), (1700, 890), (1700, RAIL), (480, RAIL), (480, BOTTOM + 2)], 5)
for x in (x4, x3, x2):
    s.dot(x, RAIL, 7, SIGNAL)
    s.wire([(x, RAIL), (x, RAIL - 1), (x, BOTTOM + 2)], 5)
s.save()
