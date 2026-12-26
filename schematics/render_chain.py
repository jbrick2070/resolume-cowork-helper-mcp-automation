"""How Resolume makes a picture out of three clips: every clip goes through its own effects, then its layer; the layers are laid on
top of each other from the lowest up; the composition's effects come last. Order: from the lowest layer to the screen."""
import math

from pen import Sheet, arc_points, turned

s = Sheet("render_chain")
W, H = 270, 152
ROWS = {1: 822, 2: 552, 3: 282}
COLS = (60, 420, 780)
BUS = 1210


def stripes(x, y, w, h, turn=0):
    """Bars, cut off at the frame."""
    for k in range(-4, 5):
        a, b = (x + w / 2 + k * w / 7, y - h), (x + w / 2 + k * w / 7, y + 2 * h)
        a, b = turned([a, b], turn, (x + w / 2, y + h / 2))
        inside = [t / 200 for t in range(201) if x + 6 < a[0] + (b[0] - a[0]) * t / 200 < x + w - 6 and y + 6 < a[1] + (b[1] - a[1]) * t / 200 < y + h - 6]
        if len(inside) > 4:
            s.line([(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for t in (inside[0], inside[-1])], w=w / 26, ink=.55)


def discs(x, y, w, h, n=1, hole=False):
    if n == 1:
        s.circle(x + w / 2, y + h / 2, h * .32, w=5, fill=.45, hole=hole)
    for i in range(n if n > 1 else 0):
        a = math.radians(360 / n * i)
        s.circle(x + w / 2 + h * .30 * math.cos(a), y + h / 2 + h * .30 * math.sin(a), h * .13, w=4, fill=.45, hole=hole)


def star(x, y, w, h, glow=False, hole=False):
    c = (x + w / 2, y + h / 2)
    p = [(c[0] + h * r * math.cos(math.radians(a)), c[1] + h * r * math.sin(math.radians(a))) for i in range(5) for a, r in ((-90 + 72 * i, .36), (-54 + 72 * i, .15))]
    s.poly(p, fill=.8, w=4, hole=hole)
    if glow:
        for k in range(10):
            a = math.radians(-90 + 36 * k)
            s.line([(c[0] + h * .40 * math.cos(a), c[1] + h * .40 * math.sin(a)), (c[0] + h * .47 * math.cos(a), c[1] + h * .47 * math.sin(a))], w=5)


def frame(x, y, w=W, h=H, line=5):
    s.rect(x, y, w, h, r=6, line=line, fill=.07)


PICTURES = {1: (lambda *b: stripes(*b), lambda *b: stripes(*b, turn=35)), 2: (lambda *b: discs(*b), lambda *b: discs(*b, n=6)), 3: (lambda *b: star(*b), lambda *b: star(*b, glow=True))}
for row, y in ROWS.items():
    top = y - H / 2
    for x, draw in zip(COLS, (*PICTURES[row], PICTURES[row][1])):
        frame(x, top)
        draw(x, top, W, H)
    x = COLS[2]                                                               # the layer's fader
    s.rect(x + W + 24, top, 26, H, r=8, line=4, fill=.10)
    s.rect(x + W + 14, top + (52, 74, 14)[row - 1], 46, 26, r=4, line=4, fill=.7, hole=True)
for y in (ROWS[2], ROWS[3]):                                                  # where one picture is laid on the other
    s.circle(BUS, y, 34, w=5, fill=.12, hole=True)
    s.line([(BUS - 17, y), (BUS + 17, y)], w=6)
    s.line([(BUS, y - 17), (BUS, y + 17)], w=6)
fx, sx, sy, sw, sh = 1330, 1330, 470, 530, 298
s.rect(fx, ROWS[3] - 62, 330, 124, r=10, line=5, fill=.2)
for k in range(4):                                                            # knobs of the composition's effects
    s.circle(fx + 54 + k * 74, ROWS[3], 24, w=4, fill=.3)
    a = math.radians(-150 + 50 * k)
    s.line([(fx + 54 + k * 74, ROWS[3]), (fx + 54 + k * 74 + 22 * math.cos(a), ROWS[3] + 22 * math.sin(a))], w=4)
frame(sx, sy, sw, sh, 8)
stripes(sx, sy, sw, sh, 35)
discs(sx, sy, sw, sh, 6, hole=True)
star(sx, sy, sw, sh, True, hole=True)
s.line([(sx + sw / 2 - 90, sy + sh + 60), (sx + sw / 2 + 90, sy + sh + 60)], w=8)
s.line([(sx + sw / 2, sy + sh), (sx + sw / 2, sy + sh + 60)], w=8)
# ---------------------------------------------------------------- the way of the pictures
for row, y in ROWS.items():
    s.wire([(COLS[0] + W, y), (COLS[1] - 4, y)], w=8)
    s.wire([(COLS[1] + W, y), (COLS[2] - 4, y)], w=8)
    if row > 1:
        s.wire([(COLS[2] + W + 64, y), (BUS - 36, y)], w=8)
s.wire([(COLS[2] + W + 64, ROWS[1]), (BUS, ROWS[1]), (BUS, ROWS[2] + 36)], w=8)
s.wire([(BUS, ROWS[2] - 36), (BUS, ROWS[3] + 36)], w=8)
s.wire([(BUS + 36, ROWS[3]), (fx - 4, ROWS[3])], w=8)
s.wire([(fx + 330, ROWS[3]), (1790, ROWS[3]), (1790, sy - 6)], w=8)
# ---------------------------------------------------------------- lettering
for x, text in zip(COLS, ("SOURCE", "CLIP EFFECTS", "LAYER")):
    s.label(x + W / 2, 130, text, size=54)
s.label(BUS, 130, "BLEND", size=54)
s.label(fx + 165, 130, "COMP EFFECTS", size=54)
s.label(sx + sw / 2, sy + sh + 104, "OUTPUT", size=54)
for row, y in ROWS.items():
    s.label(COLS[2] + W / 2, y + H / 2 + 40, "LAYER %d" % row, size=42)
s.label(60, 1000, "LAYER 1 LIES UNDER THE OTHERS", size=48, anchor="l")
s.save()
