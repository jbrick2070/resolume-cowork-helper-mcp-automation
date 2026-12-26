"""Two-bus analogue video mixer: inputs from above, two rows of buttons across them, mixing stage, keyer, programme picture.

One button is lit in each row. The lever stands at LEVER of its way from A to B, and so does the edge in every picture."""
from contextlib import contextmanager

from pen import LETTER, SIGNAL, Sheet

s = Sheet("video_mixer")
LEVER = .4                                            # part of the picture that B has taken over
COLS = [195 + 130 * i for i in range(6)]
A, B, OUT_Y = 350, 530, 440
LIT_A, LIT_B = 1, 3


@contextmanager
def within(cost):
    """Everything drawn inside takes `cost` on the clock, so that fine detail does not hold up the story."""
    n, c = len(s.strokes), s.clock
    yield
    k = cost / max(1e-6, s.clock - c)
    for q in s.strokes[n:]:
        q["start"], q["end"] = c + (q["start"] - c) * k, c + (q["end"] - c) * k
    s.clock = c + cost


def camera(x, y, k=1.0):
    """A small studio camera looking left; (x, y) is the middle of its body."""
    p = lambda *q: [(x + a * k, y + b * k) for a, b in q]
    s.poly(p((-24, -22), (34, -22), (34, 22), (-24, 22)), fill=.16, w=5, hole=True)
    s.poly(p((-24, -10), (-46, -18), (-46, 18), (-24, 10)), fill=.25, w=4, hole=True)
    s.poly(p((2, -22), (2, -33), (26, -33), (26, -22)), fill=.16, w=4, hole=True)


def title(x, y, h, wide, gap, **how):
    """The word TITLE in block letters, drawn as shapes; x, y is its upper left corner."""
    t = h * .25
    shapes = {
        "T": lambda x: [(x, y), (x + wide, y), (x + wide, y + t), (x + wide / 2 + t / 2, y + t), (x + wide / 2 + t / 2, y + h),
                        (x + wide / 2 - t / 2, y + h), (x + wide / 2 - t / 2, y + t), (x, y + t)],
        "I": lambda x: [(x, y), (x + t, y), (x + t, y + h), (x, y + h)],
        "L": lambda x: [(x, y), (x + t, y), (x + t, y + h - t), (x + wide * .9, y + h - t), (x + wide * .9, y + h), (x, y + h)],
        "E": lambda x: [(x, y), (x + wide * .9, y), (x + wide * .9, y + t), (x + t, y + t), (x + t, y + h / 2 - t / 2), (x + wide * .8, y + h / 2 - t / 2),
                        (x + wide * .8, y + h / 2 + t / 2), (x + t, y + h / 2 + t / 2), (x + t, y + h - t), (x + wide * .9, y + h - t),
                        (x + wide * .9, y + h), (x, y + h)]}
    for c in "TITLE":
        s.poly(shapes[c](x), **how)
        x += {"T": wide, "I": t, "L": wide * .9, "E": wide * .9}[c] + gap


def title_width(h, wide, gap):
    return 2 * wide + h * .25 + 1.8 * wide + 4 * gap


def split(x, y, w, h, gap=14, line=4):
    """A picture that is A at the left and B, the striped one, at the right."""
    m = x + w * (1 - LEVER)
    s.rect(x, y, w, h, fill=.1, line=0)
    b = [(m, y), (x + w, y), (x + w, y + h), (m, y + h)]
    s.poly(b, fill=.1, w=0)
    s.hatch(b, gap=gap, angle=45, w=line - 1, ink=.6)
    s.rect(x, y, w, h, line=line)
    s.line([(m, y), (m, y + h)], w=line + 1)


# ---- one clock for everything
s.rect(60, 760, 190, 140, r=8, fill=.1, line=6)
s.line([(82, 860), (106, 860), (106, 800), (142, 800), (142, 860), (168, 860), (168, 800), (204, 800), (204, 860), (228, 860)], w=5)
s.label(60, 945, "SYNC GENERATOR", anchor="l")
s.wire([(90, 760), (90, 122), (COLS[3] + 14, 122)], w=4, arrow=False)
with within(260):
    for x in COLS[:4]:
        s.wire([(x + 14, 122), (x + 14, 142)], w=4, arrow=False)
        s.dot(x + 14, 122, 6, kind=SIGNAL)

# ---- the sources
TOP = 178
for x in COLS[:4]:
    with within(150):
        camera(x, TOP)
s.label((COLS[0] + COLS[3]) / 2, 80, "4 VIDEO INPUTS")
x = COLS[4]
s.rect(x - 40, TOP - 30, 80, 56, fill=.05, line=5)
with within(120):
    for i in range(8):                                # eight bars, from bright to dark
        s.poly([(x - 40 + 10 * i, TOP - 30), (x - 30 + 10 * i, TOP - 30), (x - 30 + 10 * i, TOP + 26), (x - 40 + 10 * i, TOP + 26)], fill=.62 - .08 * i, w=1.5)
x = COLS[5]
s.rect(x - 40, TOP - 30, 80, 56, line=5)
s.label((COLS[4] + COLS[5]) / 2, 80, "BARS + BLACK")

# ---- every source goes to both rows
K = 30                                                # half a button
for i, x in enumerate(COLS):
    with within(170):
        a, b = i == LIT_A or i == LIT_B, i == LIT_B
        s.wire([(x, TOP + 26), (x, A - K)], w=7 if a else 4, arrow=False, ink=1 if a else .5)
        s.wire([(x, A + K), (x, B - K)], w=7 if b else 4, arrow=False, ink=1 if b else .5)

for y, lit, name in ((A, LIT_A, "A BUS"), (B, LIT_B, "B BUS")):
    s.line([(COLS[0] - 58, y), (COLS[lit], y)], w=8, ink=.6)
    with within(300):
        for i, x in enumerate(COLS):
            s.rect(x - K, y - K, 2 * K, 2 * K, r=8, fill=.08, line=5, hole=True)
            if i != lit:
                s.rect(x - K + 11, y - K + 11, 2 * K - 22, 2 * K - 22, r=4, line=2, ink=.7)
    s.rect(COLS[lit] - K + 9, y - K + 9, 2 * K - 18, 2 * K - 18, r=4, fill=1.0, line=0, kind=SIGNAL)
    stops = COLS[lit:]
    for p, q in zip(stops, stops[1:]):
        s.wire([(p + K, y), (q - K, y)], w=8, arrow=False)
    s.label(940, y - 38, name)
    s.wire([(COLS[5] + K, y), (1000, y)], w=8)

# ---- the mixing stage: a cross-fade above, a wipe below
s.poly([(1000, 295), (1150, 295), (1228, OUT_Y), (1150, 585), (1000, 585)], fill=.1, w=6)
gx, gy, gw, gh = 1024, 322, 116, 87
b = [(gx + gw, gy), (gx + gw, gy + gh), (gx, gy + gh)]
s.poly([(gx, gy), (gx + gw, gy + gh), (gx, gy + gh)], fill=.2, w=0)
s.hatch(b, gap=12, angle=45, w=3, ink=.6)
s.line([(gx, gy), (gx, gy + gh), (gx + gw, gy + gh), (gx + gw, gy)], w=3)
s.line([(gx, gy), (gx + gw, gy + gh)], w=5)
s.line([(gx, gy + gh), (gx + gw, gy)], w=5)
split(gx, 471, gw, gh, gap=12, line=4)
s.label(1075, 250, "MIX / WIPE")

# ---- the wipe: ramps against the lever
s.wire([(250, 830), (400, 830)], w=4)
s.rect(400, 760, 240, 140, r=8, fill=.1, line=6)
saw = []
for i in range(6):
    saw += [(420 + 200 * i / 6, 818), (420 + 200 * (i + 1) / 6, 780)]
s.line(saw + [(620, 818)], w=4)
s.line([(420, 880), (620, 842), (620, 880)], w=5)
s.label(520, 716, "WIPE GENERATOR")
with within(420):
    for i in range(4):
        x, y, w, h = 372 + 78 * i, 930, 62, 47
        s.rect(x, y, w, h, line=3)
        s.poly([[(x + 31, y), (x + w, y), (x + w, y + h), (x + 31, y + h)], [(x, y + 24), (x + w, y + 24), (x + w, y + h), (x, y + h)],
                [(x + 31, y), (x + w, y), (x + w, y + 24), (x + 31, y + 24)], [(x + 17, y + 12), (x + 45, y + 12), (x + 45, y + 35), (x + 17, y + 35)]][i],
               fill=.3, w=3)
s.wire([(640, 800), (800, 800)], w=4)
s.poly([(800, 760), (800, 900), (918, 830)], fill=.14, w=6)
s.label(855, 716, "COMPARATOR")

s.rect(1112, 690, 76, 270, r=12, fill=.08, line=5)
s.rect(1143, 712, 14, 226, r=7, line=3)
with within(90):
    for i in range(11):
        y = 720 + 21 * i
        s.line([(1122, y), (1122 + (14 if i % 5 == 0 else 9), y)], w=2)
ty = 720 + 210 * LEVER
s.poly([(1144, ty + 36), (1141, ty - 6), (1159, ty - 6), (1156, ty + 36)], fill=.3, w=4, hole=True)      # the lever comes out of the slot here
s.rect(1096, ty - 28, 108, 32, r=14, fill=.3, line=5, hole=True)
s.label(1212, 712, "A", anchor="l")
s.label(1212, 938, "B", anchor="l")
s.label(1158, 645, "T-BAR", anchor="l")
s.wire([(1150, 960), (1150, 1006), (745, 1006), (745, 862), (800, 862)], w=4)
s.wire([(918, 830), (1045, 830), (1045, 585)], w=4)
s.wire([(1132, 690), (1132, 585)], w=4)
s.wire([(1228, OUT_Y), (1480, OUT_Y)], w=8)

# ---- the key: letters cut out of the picture
s.rect(1296, 78, 222, 130, fill=.06, line=5)
h, wide, gap = 48, 32, 10
title(1407 - title_width(h, wide, gap) / 2, 143 - h / 2, h, wide, gap, fill=1.0, w=0, kind=LETTER)
with within(220):
    camera(1618, 143, 1.5)
s.label(1636, 250, "TITLE CAMERA", anchor="l")
s.wire([(1600, 176), (1600, 340)], w=8)
s.rect(1480, 340, 240, 200, r=8, fill=.08, line=6)
s.rect(1497, 358, 206, 110, fill=.28, line=3)
title(1600 - title_width(h, wide, gap) / 2, 412 - h / 2, h, wide, gap, w=3, hole=True)
s.circle(1600, 502, 22, fill=.2, w=4)
s.line([(1600, 502), (1613, 486)], w=5)
s.label(1745, OUT_Y, "KEYER", anchor="l")

# ---- the finished picture
s.wire([(1600, 540), (1600, 628)], w=8)
s.label(1633, 586, "PROGRAM OUT", anchor="l")
s.rect(1340, 628, 520, 392, r=26, fill=.05, line=7)
split(1362, 650, 476, 348, gap=22, line=5)
h, wide, gap = 92, 62, 18
title(1600 - title_width(h, wide, gap) / 2, 824 - h / 2, h, wide, gap, fill=1.0, w=0, kind=LETTER, hole=True)
s.save()
