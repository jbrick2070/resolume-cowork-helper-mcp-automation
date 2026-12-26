"""A robot that keeps a library of records and plays them, cut open from the back (left) to the front (right). The layout is the
owner's own proposal (GUSTO, a feasibility study); the drawing is ours. Order: the frame, the library, the arm, the camera gate,
the deck with its scratch hand. Two lights run: the way of a record, and the sound."""
import math

from pen import SIGNAL, Sheet, arc_points, smooth

s = Sheet("robot_jukebox")
BIG = 44
FLOOR = 985


def limb(a, b, wide=26, thin=20):
    """One link of the arm: a tapered capsule with a joint at its start."""
    t = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    s.poly(arc_points(*a, wide, wide, t + 90, t + 270) + arc_points(*b, thin, thin, t - 90, t + 90), fill=.16, w=5, hole=True)
    s.circle(*a, wide * .5, w=4, fill=.4)


def record(x, y, r=166):
    s.circle(x, y, r, w=5, fill=.18, hole=True)
    for k in range(9):
        s.arc(x, y, r - 12 - k * 10.5, -90, 270, w=2, ink=.4)
    s.circle(x, y, 55, w=4, fill=.45, hole=True)
    s.circle(x, y, 6, w=3, hole=True)


# ---------------------------------------------------------------- floor, frame, canopy
s.line([(30, FLOOR), (1890, FLOOR)], w=5)
s.rect(66, 905, 1094, 34, line=5, fill=.12)                                  # the frame of library and arm
s.rect(66, 150, 30, 755, line=5, fill=.12)
for x in (90, 1110):
    s.rect(x, 939, 26, FLOOR - 939, line=4, fill=.3)
s.rect(1800, 560, 28, FLOOR - 560, line=5, fill=.12)
outer = [(66, 150), (66, 96), (1130, 96)] + arc_points(1130, 560, 698, 464, -90, 0)
inner = arc_points(1130, 560, 676, 442, 0, -90) + [(1130, 118), (96, 118), (96, 150)]
s.poly(outer + inner, w=4, fill=.10)                                         # clear cover, cut

# ---------------------------------------------------------------- library: one record of many, in its comb
s.poly([(120, 905), (120, 735), (150, 735)] + arc_points(290, 560, 172, 172, 142, 38)[1:-1] + [(430, 735), (460, 735), (460, 905)], w=5, fill=.08)
s.hatch([(120, 905), (120, 745), (166, 745), (230, 790), (350, 790), (414, 745), (460, 745), (460, 905)], gap=20)
for d in (24, 12):                                                           # the next ones behind it
    s.arc(290 + d, 560 - d, 166, -150, 40, w=3, ink=.5)
record(290, 560)
s.rect(236, 838, 108, 44, r=6, line=4, fill=.5, hole=True)                   # tag reader under the slot

# ---------------------------------------------------------------- rail, seen from its end, and the arm on it
s.poly([(585, 905), (585, 890), (621, 880), (621, 868), (709, 868), (709, 880), (745, 890), (745, 905)], w=4, fill=.45)
s.rect(573, 822, 184, 46, r=8, line=5, fill=.2, hole=True)
s.poly([(613, 822), (627, 722), (703, 722), (717, 822)], w=5, fill=.16)
SHOULDER, ELBOW, WRIST, HAND = (665, 700), (665, 398), (810, 214), (960, 214)
limb(SHOULDER, ELBOW, 40, 32)
limb(ELBOW, WRIST, 34, 26)
limb(WRIST, HAND, 28, 22)
s.circle(*HAND, 13, w=4, fill=.4)
s.rect(936, 236, 48, 40, r=4, line=5, fill=.3, hole=True)                    # the gripper: rim rollers and suction cups
for side in (-1, 1):
    s.poly([(960 + side * 10, 276), (960 + side * 34, 276), (960 + side * 34, 330), (960 + side * 16, 350), (960 + side * 10, 340)], w=4, fill=.3)

# ---------------------------------------------------------------- the gate: a record on edge between two cameras
s.rect(954, 318, 12, 332, line=3, fill=.6, hole=True)
s.rect(947, 429, 26, 110, line=3, fill=.45, hole=True)
for side in (-1, 1):
    x = lambda d: 960 + side * d
    s.line([(x(118), 484), (x(16), 432)], w=3, dash=(12, 9), ink=.8)
    s.line([(x(118), 484), (x(16), 536)], w=3, dash=(12, 9), ink=.8)
    s.poly([(x(88), 398), (x(104), 398), (x(104), 448), (x(88), 448)], w=4, fill=.7)     # ring light, cut
    s.poly([(x(88), 520), (x(104), 520), (x(104), 570), (x(88), 570)], w=4, fill=.7)
    s.poly([(x(118), 462), (x(140), 452), (x(140), 516), (x(118), 506)], w=4, fill=.3)
    s.poly([(x(140), 442), (x(212), 442), (x(212), 526), (x(140), 526)], w=5, fill=.16)
    s.line([(x(176), 526), (x(176), 905)], w=4, ink=.7)
    s.poly([(x(44), 690), (x(120), 690), (x(120), 730), (x(44), 730)], w=4, fill=.2)     # brush
    for k in range(6):
        s.line([(x(44), 694 + k * 6.4), (x(10), 692 + k * 7.2)], w=2)
    s.line([(x(120), 710), (x(176), 710)], w=4, ink=.7)

# ---------------------------------------------------------------- deck on its own feet
s.rect(1200, 905, 556, 34, line=5, fill=.12)
for x in (1230, 1690):
    s.rect(x, 939, 26, FLOOR - 939, line=4, fill=.3)
for x in (1262, 1570):
    s.rect(x, 866, 70, 39, r=14, line=4, fill=.55)
s.rect(1240, 770, 420, 96, r=8, line=6, fill=.08)
s.hatch([(1244, 822), (1656, 822), (1656, 862), (1244, 862)], gap=18)
s.rect(1385, 784, 120, 50, r=4, line=4, fill=.35, hole=True)                 # motor
s.rect(1437, 716, 16, 68, line=3, fill=.6)
s.rect(1282, 742, 326, 24, r=4, line=5, fill=.3, hole=True)                  # platter
s.line([(1279, 734), (1611, 734)], w=8)                                      # record
s.rect(1668, 470, 22, 435, line=4, fill=.2)                                  # pillar of the scratch hand
s.poly([(1690, 470), (1690, 512), (1482, 540), (1482, 498)], w=5, fill=.16)
s.rect(1398, 470, 94, 96, r=8, line=5, fill=.35, hole=True)
s.poly([(1424, 566), (1466, 566), (1466, 630), (1524, 676), (1524, 704), (1366, 704), (1366, 676), (1424, 630)], w=5, fill=.16, hole=True)
s.rect(1372, 704, 146, 16, line=3, fill=.7)
s.rect(1618, 672, 32, 98, r=4, line=4, fill=.3, hole=True)                   # tonearm: its post, the tube, the cartridge
s.poly([(1548, 698), (1618, 684), (1618, 700), (1548, 712)], w=4, fill=.16)
s.poly([(1540, 696), (1566, 696), (1566, 716), (1556, 716), (1553, 729), (1550, 716), (1540, 716)], w=3, fill=.6, hole=True)
s.rect(1822, 640, 26, 40, line=4, fill=.3)                                   # emergency stop
s.poly([(1848, 622), (1864, 622)] + arc_points(1864, 660, 20, 38, -80, 80) + [(1864, 698), (1848, 698)], w=5, fill=.7)

# ---------------------------------------------------------------- what moves
s.wire(smooth([(430, 440), (478, 300), (600, 196), (760, 152), (905, 152)]), w=7, dash=(26, 16))
s.wire(smooth([(990, 366), (1110, 318), (1250, 360), (1322, 510), (1330, 718)]), w=7, dash=(26, 16))
s.wire([(1553, 722), (1553, 705), (1634, 691), (1634, 812), (1886, 812)], w=6)

# ---------------------------------------------------------------- lettering
s.label(120, 300, "BARE RECORDS", size=BIG, anchor="l")
s.label(484, 800, "TAG", to=(344, 856), size=BIG, anchor="l")
s.label(552, 516, "6-AXIS", size=BIG)
s.label(552, 562, "ARM", size=BIG)
s.label(620, 963, "RAIL", to=(640, 893), size=40)
s.label(1050, 252, "RIM GRIPPER", to=(994, 306), size=BIG, anchor="l")
s.label(1154, 402, "CAMERA", size=BIG)
s.label(1160, 640, "BRUSH", to=(1080, 700), size=BIG, anchor="l")
s.label(1500, 420, "SCRATCH HAND", size=BIG)
s.label(1744, 580, "STOP", to=(1856, 640), size=40, anchor="m")
s.label(1738, 774, "SOUND", size=40)
s.label(1452, 964, "SOFT FEET", to=(1590, 888), size=40, anchor="m")
s.label(290, 1036, "BACK: LIBRARY", size=50)
s.label(850, 1036, "MIDDLE: CHECK", size=50)
s.label(1480, 1036, "FRONT: PLAY", size=50)
s.save()
