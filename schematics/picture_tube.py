"""Cathode ray tube in section: gun at left, screen at right, the beam fanning to the screen, and the screen from the front.

True to one 15-inch, 90-degree monitor tube at 3.5 pixels per mm; only the neck and the gun in it are a little enlarged.
In this vertical section the beam swings about 31 degrees up and down (90 degrees is the diagonal)."""
import math
from contextlib import contextmanager

from pen import SIGNAL, Sheet, arc_points, bezier, smooth, turned

s = Sheet("picture_tube")
AXIS = 540


@contextmanager
def within(cost):
    """Everything drawn inside takes `cost` on the clock, so that fine detail does not hold up the story."""
    n, c = len(s.strokes), s.clock
    yield
    k = cost / max(1e-6, s.clock - c)
    for q in s.strokes[n:]:
        q["start"], q["end"] = c + (q["start"] - c) * k, c + (q["end"] - c) * k
    s.clock = c + cost


def up(points):
    """(x, distance from the axis) to a point above the axis."""
    return [(x, AXIS - h) for x, h in points]


def down(points):
    return [(x, AXIS + h) for x, h in points]


def at(points, x):
    """Distance from the axis of a contour at x."""
    for (a, p), (b, q) in zip(points, points[1:]):
        if a <= x <= b and b > a:
            return p + (q - p) * (x - a) / (b - a)
    raise ValueError(x)


def part(points, a, b):
    return [(a, at(points, a))] + [p for p in points if a < p[0] < b] + [(b, at(points, b))]


def offset(points, d):
    """The contour moved outwards by d."""
    out = []
    for i, p in enumerate(points):
        a, b = points[max(0, i - 1)], points[min(len(points) - 1, i + 1)]
        n = math.hypot(b[0] - a[0], b[1] - a[1])
        out.append((p[0] - (b[1] - a[1]) / n * d, p[1] + (b[0] - a[0]) / n * d))
    return out


def bow(x_mid, x_edge, h, n=30):
    """A slightly curved face from the axis up to height h."""
    return [(x_mid - (x_mid - x_edge) * (i / n) ** 2, h * i / n) for i in range(n + 1)]


# ---- the glass, cut through: neck and cone in one piece, the thick front panel joined to them
SEAM = 1165
cone = smooth([(500, 66), (545, 67), (585, 74), (625, 93), (685, 135), (765, 193), (860, 259), (960, 323), (1040, 372), (1110, 411),
               (1165, 439), (1210, 456), (1248, 461), (1280, 456), (1299, 440), (1306, 418)])
outer = [(122, 66)] + cone + bow(1336, 1306, 418)[::-1][1:]
thin = [(x, h) for x, h in cone if x <= SEAM]
inner_cone = [offset(thin, -(13 + 8 * min(1.0, max(0.0, (x - 540) / 200))))[i] for i, (x, _) in enumerate(thin)]
inner_cone += smooth([inner_cone[-1], (1204, 427), (1228, 420), (1243, 402)])[1:]
inner = [(122, 53)] + inner_cone + bow(1294, 1243, 402)[::-1][1:]
seam_in = inner_cone[len(thin) - 1]
s.line(up(outer) + down(outer)[::-1], w=6)
s.line(up(inner) + down(inner)[::-1], w=3)
with within(300):
    panel = [p for p in outer if p[0] >= SEAM and p in cone] + bow(1336, 1306, 418)[::-1][1:]
    panel_in = [seam_in] + inner_cone[len(thin):] + bow(1294, 1243, 402)[::-1][1:]
    for side in (up, down):
        glass = side([(122, 66)] + thin) + side([(122, 53)] + inner_cone[:len(thin)])[::-1]
        s.poly(glass, fill=.14, w=0)
        s.hatch(glass, gap=14, angle=58 if side is up else -58, w=2, ink=.55)
        s.line(side([thin[-1], seam_in]), w=4)
    glass = up(panel) + down(panel)[::-1][1:] + down(panel_in) + up(panel_in)[::-1][1:]
    s.poly(glass, fill=.14, w=0)
    s.hatch(glass, gap=16, angle=-45, w=2, ink=.55)
with within(160):                                     # the closed end of the neck with its pins
    s.poly([(122, 474), (109, 483), (102, 498), (102, 582), (109, 597), (122, 606)], fill=.14, w=5, hole=True)
    for y in (505, 528, 552, 575):
        s.line([(102, y), (68, y)], w=5)


# ---- the gun
def tube(x0, x1, h, wall=6):
    """A short metal tube, cut through: two walls, and behind them the edges of its far half."""
    s.rect(x0, AXIS - h, x1 - x0, 2 * h, fill=.1, line=0)
    for y in (AXIS - h, AXIS + h):
        s.line([(x0, y), (x1, y)], w=wall)
    for x in (x0, x1):
        s.line([(x, AXIS - h), (x, AXIS + h)], w=2, ink=.6)


def cup(x0, x1, h, hole, wall=6):
    """A cup, closed at the right but for one small hole on the axis."""
    s.rect(x0, AXIS - h, x1 - x0, 2 * h, fill=.08, line=0)
    for d in (-1, 1):
        s.line([(x0, AXIS + d * h), (x1, AXIS + d * h), (x1, AXIS + d * hole)], w=wall)


s.line([(104, 528), (150, 531), (172, 531), (178, 540), (172, 549), (150, 549), (104, 552)], w=3)        # hairpin heater
s.line([(148, 520), (188, 520), (188, 560), (148, 560)], w=6)                                        # cathode cap
s.label(76, 790, "HOT CATHODE", to=(160, 560), anchor="l")
cup(136, 206, 36, 8)
s.label(76, 385, "CONTROL GRID", to=(196, 504), anchor="l")
cup(228, 250, 36, 8)
s.label(196, 700, "FIRST ANODE", to=(240, 576), anchor="l")
s.wire([(190, AXIS), (250, AXIS)], w=6, arrow=False)
tube(270, 320, 30)
tube(332, 366, 42)
tube(378, 436, 30)
s.label(349, 300, "FOCUS RING", to=(349, 498))
s.wire([(250, AXIS), (440, AXIS)], w=6, arrow=False)

# ---- the high voltage: springs, inner coating, button
for side in (up, down):
    s.line(side(smooth([(426, 31), (444, 33), (462, 43), (482, 47), (500, 44), (516, 40)])), w=4)
coat = offset(inner_cone, -10)
for side in (up, down):
    s.line(side(part(coat, 506, 1180)), w=5)
s.label(960, 88, "INNER COATING", to=(1022, AXIS - at(coat, 1022)))
bx, by = 748, AXIS - at(cone, 748)
lean = -math.degrees(math.atan2(at(cone, 768) - at(cone, 728), 40))
on = lambda p: turned([(bx + x, by + y) for x, y in p], lean, (bx, by))
s.poly(on([(-15, 24), (-15, -2), (15, -2), (15, 24), (24, 24), (24, 33), (-24, 33), (-24, 24)]), fill=.3, w=4, hole=True)
s.poly(on([(-44, -4)] + arc_points(0, -4, 42, 30, 180, 360) + [(44, -4)]), fill=.22, w=5, hole=True)
(c0, c1) = on([(0, -34), (0, -120)])
cable = bezier(c0, c1, (662, 190), (662, 60))
with within(200):
    s.line(offset(cable, 9), w=4)
    s.line(offset(cable, -9), w=4)
s.label(560, 118, "FINAL ANODE 16 KV", to=(652, 118), anchor="r")

# ---- the grounded coating outside
for side, spans in ((up, ((650, 690), (812, 1060))), (down, ((650, 1060),))):
    for a, b in spans:
        c = part(cone, a, b)
        band = side(c) + side(offset(c, 16))[::-1]
        with within(170):
            s.poly(band, fill=.2, w=3)
            s.hatch(band, gap=11, angle=-45 if side is up else 45, w=2, ink=.8)
gx = 840
gy = AXIS + at(cone, gx) + 14
s.line([(gx, gy), (gx, 890)], w=4)
with within(90):
    for i, r in enumerate((34, 21, 8)):
        s.line([(gx - r, 890 + 14 * i), (gx + r, 890 + 14 * i)], w=5)
s.label(740, 900, "GROUNDED COATING", to=(722, AXIS + at(cone, 722) + 10), anchor="r")

# ---- the coils
wall = [(440, 66), (470, 66)] + part(cone, 505, 640)
for side in (up, down):
    turns = []
    for k in range(6):
        a, b, lift = 450 + 10 * k, 628 - 10 * k, 11 + 9 * k
        foot = part(offset(wall, lift), a + 12, b - 12)
        turns.append(smooth([(a, 166), (a, foot[0][1] + 14)] + foot[::4] + [(b + 4, foot[-1][1] + 18), (b + 30, 184)], 8))
    s.poly(side(turns[0] + turns[-1][::-1]), fill=.2, w=0, hole=True)
    with within(330):
        for t in turns:
            s.line(side(t), w=5 if t in (turns[0], turns[-1]) else 3)
        s.line(side([turns[0][0], turns[-1][0]]), w=5)
        s.line(side([turns[0][-1], turns[-1][-1]]), w=5)
s.label(430, 215, "DEFLECTION COILS", to=(545, 424))
s.wire([(440, AXIS), (540, AXIS)], w=6, arrow=False)

# ---- the screen
alu = bow(1280, 1231, 401)
phos = bow(1292, 1243, 401)
s.line(up(alu)[::-1] + down(alu)[1:], w=3)
s.line(up(phos)[::-1] + down(phos)[1:], w=7)
s.label(1450, 1000, "ALUMINIUM LAYER", to=(1280 - 49 * (330 / 401) ** 2, AXIS + 330), anchor="l")
s.label(1450, 920, "PHOSPHOR", to=(1292 - 49 * (260 / 401) ** 2, AXIS + 260), anchor="l")
s.label(1450, 90, "GLASS SCREEN", to=(1322, AXIS - 330), anchor="l")

# ---- the beam: bent inside the coils, then straight on
BEND, REACH = 574, 31.0


def ray(angle):
    t = math.tan(math.radians(angle))
    x = 1290
    for _ in range(20):                               # where it meets the phosphor
        x = 1290 - 49 * ((x - BEND) * t / 401) ** 2
    r = 36
    a, b = (BEND - r, 0.0), (BEND + r * math.cos(math.radians(angle)), r * math.sin(math.radians(angle)))
    curve = [((1 - k) ** 2 * a[0] + 2 * k * (1 - k) * BEND + k * k * b[0], k * k * b[1]) for k in (i / 10 for i in range(11))]
    return up(curve + [(x, (x - BEND) * t)])


for i in (3, 1, 0, -1, -2, -3):
    s.wire(ray(REACH * i / 3), w=3, arrow=False, ink=.5)
hot = ray(REACH * 2 / 3)
s.wire(hot, w=7, arrow=False)
sx, sy = hot[-1]
s.circle(sx, sy, 24, fill=.3, w=0, kind=SIGNAL)
s.dot(sx, sy, 13, kind=SIGNAL)
s.label(945, 575, "ELECTRON BEAM", anchor="l")
for a in (-24, 0, 24):
    c, d = math.cos(math.radians(a)), math.sin(math.radians(a))
    s.wire([(sx + 34 * c, sy + 34 * d), (sx + 160 * c, sy + 160 * d)], w=4)

# ---- the same screen from the front
x0, y0, w, h = 1440, 382, 420, 315
s.rect(x0, y0, w, h, r=34, fill=.08, line=6)
n, left, right, top, step = 12, x0 + 34, x0 + w - 34, y0 + 36, (h - 72) / 11.3
now = 2                                               # as high in the picture as the spot is in the section
for i in range(n):
    y = top + step * i
    a, b = (left, y), (right, y + step * .3)
    if i == now:
        m = (left + .62 * (right - left), y + step * .186)
        s.wire([a, m], w=6, arrow=False)
        s.circle(m[0], m[1], 19, fill=.3, w=0, kind=SIGNAL)
        s.dot(m[0], m[1], 10, kind=SIGNAL)
        s.label(x0 + w / 2, y0 + h + 48, "SCAN LINES")
        continue
    s.wire([a, b], w=5 if i < now else 3, arrow=False, ink=1 if i < now else .45)
    if i < now:
        s.line([b, (left, y + step)], w=2, ink=.8, dash=(8, 9))
s.save()
