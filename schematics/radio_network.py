"""Live network drama, 1938: many microphones become one line, one line becomes many stations.

Counted, not decorated: ten actors, 27 players. The room, the props and where the microphones stand are the drawing's own.
"""
import math

from pen import SIGNAL, Sheet, arc_points

s = Sheet("radio_network")

MID = 560                                    # the one line
LINES = (200, 440, 680, 920)                 # the four microphones and their amplifiers
MIC, PRE = 384, 470
polar = lambda x, y, r, a: (x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a)))


# ---- symbols
def quad(points, ink=.7):
    s.poly(points, fill=ink, w=0)


def amplifier(x, y, long, half, w=5, fill=.2, way=1):
    s.poly([(x, y - half), (x + way * long, y), (x, y + half)], fill=fill, w=w)


def microphone(x, y, foot=54):
    s.rect(x - 16, y - 28, 32, 56, r=16, fill=.3, line=5)
    for d in (-12, 0, 12):
        quad([(x - 12, y + d - 1.2), (x + 12, y + d - 1.2), (x + 12, y + d + 1.2), (x - 12, y + d + 1.2)], .8)
    s.line([(x, y + 30), (x, y + foot + 28)], 4)
    s.line([(x - 16, y + foot + 28), (x + 16, y + foot + 28)], 5)


def heard(x, y, r=(42, 57)):
    """Sound arriving at a microphone."""
    for i in r[::-1]:
        s.arc(x + 14, y, i, 150, 210, w=4, kind=SIGNAL)


def person(x, foot, high=112):
    head = high * .1
    s.circle(x, foot - high + head, head, fill=.45, w=3, hole=True)
    top, hip = foot - high + 2 * head + 4, foot - high * .46
    s.poly([(x - 8, top), (x + 8, top), (x + 12, top + 7), (x + 10, hip), (x + 8, foot), (x + 2, foot), (x, hip + 10), (x - 2, foot), (x - 8, foot), (x - 10, hip), (x - 12, top + 7)], fill=.28, w=3, hole=True)


def mast(x, foot, high=158):
    top = foot - high
    s.line([(x - 15, foot), (x - 4, top), (x + 4, top), (x + 15, foot)], 4)
    n, way = 6, []
    for i in range(n + 1):
        half = 15 - 11 * i / n
        way.append((x + (half if i % 2 else -half), foot - high * i / n))
    s.line(way, 2.5)


def sends(x, foot, high=158):
    for r in (24, 40):
        for a, b in ((-38, 38), (218, 142)):
            s.arc(x, foot - high, r, a, b, w=4, kind=SIGNAL)


# ---- the studio
s.rect(60, 60, 362, 960, line=5)
s.rect(70, 70, 342, 940, line=2, ink=.6)
s.label(96, 104, "ACTORS", anchor="l")
for i in (0, 2, 4, 6, 8, 1, 3, 5, 7, 9):
    person(99 + 24.5 * i, 288 - (0 if i % 2 else 22), 120)
microphone(MIC, LINES[0])
s.label(462, 96, "4 MICROPHONES", to=(MIC + 14, LINES[0] - 24), anchor="l")

s.label(96, 342, "ORCHESTRA", anchor="l")
STAND = (318, MID)
for r, n in ((84, 7), (128, 9), (172, 11)):
    for i in range(n):
        x, y = polar(*STAND, r, 112 + 136 * i / (n - 1))
        s.circle(x, y, 9, fill=.5, w=3)
s.line([(STAND[0] + 6, MID - 22), (STAND[0] - 6, MID + 4)], 6)
s.line([(STAND[0], MID - 9), (STAND[0] + 8, MID + 30)], 4)
s.line([(STAND[0] - 6, MID + 32), (STAND[0] + 22, MID + 32)], 4)
microphone(MIC, LINES[1])
microphone(MIC, LINES[2])

s.label(84, 800, "SOUND EFFECTS", anchor="l")
s.line([(88, 936), (336, 936)], 6)
for x in (104, 320):
    s.line([(x, 939), (x, 996)], 5)
s.rect(112, 838, 56, 96, line=5)
s.poly([(118, 844), (152, 852), (152, 930), (118, 930)], fill=.25, w=3)
s.dot(145, 892, 4)
s.rect(206, 914, 112, 20, fill=.25, line=4)
s.circle(254, 902, 44, 11, fill=.35, w=4)
s.circle(254, 902, 22, 5, w=2)
s.line([(306, 912), (306, 884), (276, 898)], 4)
microphone(MIC, LINES[3], 48)

# ---- every microphone its own amplifier
for y in LINES:
    heard(MIC, y)
    amplifier(PRE, y, 56, 34)
    s.wire([(MIC + 18, y), (PRE - 3, y)], 5)
s.label(446, 1000, "PREAMPLIFIERS", anchor="l")

# ---- the desk: four faders, one master, a meter
D, E = 596, 806
s.poly([(D + 18, MID - 76), (E - 18, MID - 76), (E, MID + 62), (D, MID + 62)], fill=.14, w=5)
s.poly([(D, MID + 62), (E, MID + 62), (E, MID + 84), (D, MID + 84)], fill=.3, w=5)
s.line([(D + 50, MID - 77), (D + 50, MID - 92)], 4)
s.line([(E - 50, MID - 77), (E - 50, MID - 92)], 4)
s.rect(D + 40, MID - 188, 130, 96, r=8, fill=.12, line=5)
s.arc(D + 105, MID - 108, 56, 218, 322, w=3)
for i in range(6):
    s.line([polar(D + 105, MID - 108, 56, 218 + 104 * i / 5), polar(D + 105, MID - 108, 65, 218 + 104 * i / 5)], 3)
s.line([(D + 105, MID - 108), polar(D + 105, MID - 108, 50, 292)], 4)
for i in range(4):
    x = D + 36 + 31 * i
    s.circle(x, MID - 18, 12, fill=.45, w=3)
    s.line([(x, MID - 18), polar(x, MID - 18, 11, (-120, -60, -100, -40)[i])], 3)
s.circle(D + 172, MID, 24, fill=.45, w=4)
s.line([(D + 172, MID), polar(D + 172, MID, 22, -70)], 4)
s.label(D, 686, "MIXER", anchor="l")
for y, x, into in zip(LINES, (566, 546, 546, 566), (-38, -8, 22, 50)):
    s.wire([(PRE + 58, y), (x, y), (x, MID + into), (D + (12 if into < 0 else 4), MID + into)], 5)

# ---- program amplifier, and the branch the engineer listens to
amplifier(858, MID, 84, 50, 6)
s.label(992, 686, "PROGRAM AMP", anchor="r")
s.wire([(E - 6, MID), (855, MID)], 6)
RACK = (1004, 88, 400, 720)
s.rect(RACK[0], RACK[2], RACK[1], RACK[3] - RACK[2], r=6, fill=.14, line=5)
for i in range(11):
    for j in range(4):
        s.dot(RACK[0] + 17 + 18 * j, RACK[2] + 30 + 26 * i, 4)
s.label(1108, 766, "MASTER CONTROL", anchor="r")
s.wire([(944, MID), (RACK[0] - 3, MID)], 6)
s.poly([(842, 214), (864, 214), (864, 262), (842, 262)], fill=.3, w=5)
s.poly([(842, 214), (796, 170), (796, 306), (842, 262)], fill=.16, w=5)
amplifier(932, 238, 34, 22, 4, way=-1)
s.label(866, 130, "MONITOR")
s.dot(968, MID, 7, SIGNAL)
s.wire([(968, MID), (968, 238), (935, 238)], 5)
s.wire([(896, 238), (867, 238)], 5)
for r in (68, 86):
    s.arc(846, 238, r, 152, 208, w=4, kind=SIGNAL)

# ---- under the streets to the long-distance building
T, STREET = (1158, 1270, 326, 820), 820
s.poly([(T[0], T[3]), (T[0], T[2]), (T[0] + 20, T[2]), (T[0] + 20, T[2] - 20), (T[1] - 20, T[2] - 20), (T[1] - 20, T[2]), (T[1], T[2]), (T[1], T[3])], fill=.12, w=5)
for i in range(9):
    for j in range(4):
        y = T[2] + 28 + 46 * i
        s.poly([(T[0] + 13 + 24 * j, y), (T[0] + 27 + 24 * j, y), (T[0] + 27 + 24 * j, y + 26), (T[0] + 13 + 24 * j, y + 26)], fill=.45, w=0)
s.rect(1198, 772, 32, 48, fill=.4, line=3)
s.line([(760, STREET), (T[1] + 26, STREET)], 5)
for x in range(766, T[1] + 14, 24):
    quad([(x + 14, STREET + 5), (x + 17, STREET + 5), (x + 3, STREET + 19), (x, STREET + 19)], .5)
s.label(1214, 262, "TELEPHONE OFFICE")
for y in (440, 500, 560, 620):
    amplifier(1096, y, 24, 14, 3)
    s.line([(1120, y), (1136, y)], 3)
    s.dot(1138, y, 5)
amplifier(1096, 680, 28, 17, 4, .4)
s.wire([(1126, 680), (1136, 680), (1136, 900), (1214, 900), (1214, STREET + 4)], 6)

# ---- the long line: an amplifier every fifty miles
REP = [1300 + 66 * i for i in range(4)]
SPLIT = 1590
for x in REP:
    amplifier(x, MID, 30, 19, 4, .4)
for a, b in zip(REP, REP[1:]):
    x = (a + 30 + b) / 2
    s.line([(x, MID + 6), (x, 622)], 4)
    s.line([(x - 14, MID + 14), (x + 14, MID + 14)], 4)
s.label(1429, 480, "REPEATER / 50 MI")
for x in REP[1:3]:
    s.line([(x, 508), (x, 532)], 3)
s.line([(REP[1] + 10, 520), (REP[2] - 10, 520)], 3)
s.poly([(REP[1] + 2, 520), (REP[1] + 16, 514), (REP[1] + 16, 526)], fill=1, w=0)
s.poly([(REP[2] - 2, 520), (REP[2] - 16, 514), (REP[2] - 16, 526)], fill=1, w=0)
for a, b in zip([T[1] + 2] + [x + 32 for x in REP], REP + [SPLIT]):
    s.wire([(a, MID), (b - (0 if b == SPLIT else 1), MID)], 5, arrow=False)
s.wire([(T[1] + 2, 650), (1552, 650), (1552, MID + 5)], 4, dash=(16, 8))
s.label(1420, 694, "SPARE LINE")

# ---- a tree of stations
for x in (1590, 1430, 1750):
    mast(x, 338)
s.label(1590, 92, "92 STATIONS")
s.dot(SPLIT, MID, 8, SIGNAL)
s.wire([(SPLIT, MID), (SPLIT, 341)], 5)
sends(SPLIT, 338)
s.dot(SPLIT, 368, 6, SIGNAL)
s.wire([(SPLIT, 368), (1430, 368), (1430, 341)], 5)
sends(1430, 338)
LOW = 978
for x in (1480, 1360, 1700, 1820):
    mast(x, LOW)
s.wire([(SPLIT, MID), (SPLIT, 1008), (1480, 1008), (1480, LOW + 3)], 5)
sends(1480, LOW)
s.dot(1480, 1008, 6, SIGNAL)
s.wire([(1480, 1008), (1360, 1008), (1360, LOW + 3)], 5)
sends(1360, LOW)
s.dot(SPLIT, 1008, 6, SIGNAL)
s.wire([(SPLIT, 1008), (1700, 1008), (1700, LOW + 3)], 5)
sends(1700, LOW)
s.dot(1700, 1008, 6, SIGNAL)
s.wire([(1700, 1008), (1820, 1008), (1820, LOW + 3)], 5)
sends(1820, LOW)

# ---- the listener
H = 1756
s.poly([(H - 104, 524), (H, 448), (H + 104, 524)], fill=.2, w=6)
s.poly([(H - 88, 526), (H - 88, 692), (H + 88, 692), (H + 88, 526)], fill=.08, w=5)
s.line([(1682, 644), (1756, 644)], 5)
for x in (1690, 1748):
    s.line([(x, 646), (x, 690)], 4)
s.rect(1686, 588, 66, 54, r=20, fill=.3, line=4, hole=True)
s.circle(1737, 617, 8, w=3)
for x in range(1700, 1724, 7):
    s.line([(x, 602), (x, 632)], 2)
s.line([(1826, 598), (1826, 690)], 4)
s.line([(1786, 664), (1826, 664), (1826, 664)], 4)
s.line([(1788, 666), (1788, 690)], 4)
s.circle(1805, 586, 14, fill=.45, w=3, hole=True)
s.poly([(1797, 604), (1813, 604), (1820, 612), (1818, 660), (1786, 660), (1784, 690), (1772, 690), (1774, 648), (1798, 646), (1793, 612)], fill=.45, w=3, hole=True)
s.label(H, 738, "LISTENER")
s.wire([(SPLIT, 368), (1750, 368), (1750, 341)], 5)
sends(1750, 338)
for r in (214, 231, 248):
    s.arc(1750, 180, r, 90 + 19, 90 - 19, w=4, kind=SIGNAL)
for r in (24, 36):
    s.arc(1740, 614, r, -36, 36, w=3, kind=SIGNAL)
s.save()
