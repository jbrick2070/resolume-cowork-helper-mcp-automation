"""A twin-engined bomber of about 1938, of no nation and no make: span 21 m, length 16 m, two nine-cylinder radials with
three-bladed 3.5 m propellers; 1 unit = 1 m. Bare aluminium skin in separate sheets over a dark frame, fabric rudders.
Posed as in a gentle climbing turn, so that the belly shows from the front."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *

skins = [material("aluminium %d" % i, c, .92, r) for i, (c, r) in enumerate([((.27, .28, .30), .32), ((.20, .21, .23), .38), ((.33, .335, .345), .28), ((.235, .24, .25), .42)])]
frame = material("frame", (.035, .038, .036), .4, .6)
fabric = material("doped fabric", (.115, .12, .125), .2, .6)
cabin_glass = material("cabin glass", (.30, .42, .46), 0, .06, clear=.30)
sooty = material("exhaust", (.10, .060, .040), .8, .55)
matt_black = material("matt black", (.010, .010, .011), 0, .8)
tyre = material("tyre", (.018, .018, .019), 0, .8)
leather = material("leather", (.075, .030, .013), 0, .6)
headlight = material("headlight", (1.0, .80, .50), 0, .2, glow=.22)
green_lamp = material("green lamp", (.05, 1.0, .25), 0, .3, glow=2.0)
red_lamp = material("red lamp", (1.0, .05, .03), 0, .3, glow=2.0)


# ---- helpers of this script
def loft(name, rows, mat, bevel=0.0):
    n, pts, faces = len(rows[0]), [p for r in rows for p in r], []
    for a in range(len(rows) - 1):
        faces += [(a * n + i, a * n + (i + 1) % n, a * n + n + (i + 1) % n, a * n + n + i) for i in range(n)]
    faces += [tuple(range(n)), tuple(range(len(pts) - n, len(pts)))]
    return shape(name, pts, faces, mat, bevel=bevel)


def sheet(name, P, u0, u1, v0, v1, nu, nv, mat, thick=.03, out=1, lift=0.0):
    """A plate of skin lying on the surface P(u, v): outer side, inner side and the rim between them."""
    e, pts = 1e-3, []
    for side in (lift, lift - thick):
        for i in range(nu + 1):
            for j in range(nv + 1):
                u, v = u0 + (u1 - u0) * i / nu, v0 + (v1 - v0) * j / nv
                n = (P(u + e, v) - P(u - e, v)).cross(P(u, v + e) - P(u, v - e))
                pts.append(P(u, v) + n.normalized() * side * out)
    m, k, faces = nv + 1, (nu + 1) * (nv + 1), []
    for i in range(nu):
        for j in range(nv):
            a = i * m + j
            faces += [(a, a + 1, a + m + 1, a + m), (k + a, k + a + m, k + a + m + 1, k + a + 1)]
    rim = [j for j in range(nv)] + [i * m + nv for i in range(nu)] + [nu * m + j for j in range(nv, 0, -1)] + [i * m for i in range(nu, 0, -1)]
    faces += [(a, k + a, k + b, b) for a, b in zip(rim, rim[1:] + rim[:1])]
    return shape(name, pts, faces, mat)


def curve(table):
    """A smooth line through (x, a, b, c ...) without overshoot (monotone cubic)."""
    xs, cols = [r[0] for r in table], list(zip(*[r[1:] for r in table]))
    def slopes(y):
        d = [(y[i + 1] - y[i]) / (xs[i + 1] - xs[i]) for i in range(len(y) - 1)]
        return [d[0]] + [0 if a * b <= 0 else 2 * a * b / (a + b) for a, b in zip(d, d[1:])] + [d[-1]]
    ms = [slopes(y) for y in cols]
    def f(x):
        x = min(max(x, xs[0]), xs[-1])
        i = max(k for k in range(len(xs) - 1) if xs[k] <= x)
        h = xs[i + 1] - xs[i]
        t = (x - xs[i]) / h
        return [y[i] * (1 + 2 * t) * (1 - t) ** 2 + m[i] * h * t * (1 - t) ** 2 + y[i + 1] * t * t * (3 - 2 * t) + m[i + 1] * h * t * t * (t - 1) for y, m in zip(cols, ms)]
    return f


def lamp_ball(name, at, r, mat):
    return ball(name, at, r, mat, scale=(1, 1.7, .8), sides=16)


pick = lambda *k: skins[(sum(k) * 7 + k[0] * 3) % 4]
rad = math.radians

# ---- fuselage: y, half width, top, bottom
body = curve([(-7.75, .02, -.13, -.19), (-7.6, .30, .16, -.50), (-7.3, .52, .38, -.74), (-6.8, .72, .60, -.93), (-5.9, .90, .85, -1.06), (-4.6, 1.0, 1.05, -1.12), (-3, 1.04, 1.12, -1.13), (-1, 1.03, 1.13, -1.12),
              (1, .97, 1.09, -1.00), (3, .80, .98, -.70), (5, .56, .84, -.32), (6.6, .34, .74, .02), (7.8, .17, .64, .30), (8.25, .03, .50, .44)])
def hull(y, a, grow=1.0):
    w, t, b = body(y)
    c, s = math.cos(a), math.sin(a)
    k = 2 / 2.35
    return Vector((grow * w * math.copysign(abs(c) ** k, c), y, (t + b) / 2 + grow * (t - b) / 2 * math.copysign(abs(s) ** k, s)))
ys = [-5.86 + 13.9 * i / 40 for i in range(41)]
loft("Fuselage frame", [[hull(y, 2 * math.pi * i / 40, .965) for i in range(40)] for y in ys], frame)
bands = [-5.86, -4.75, -3.6, -2.45, -1.25, -.05, 1.15, 2.35, 3.5, 4.6, 5.7, 6.7]
GAP = .010
for n, (y0, y1) in enumerate(zip(bands, bands[1:])):
    parts = [(22.5 + 45 * k, 67.5 + 45 * k) for k in range(8)]
    for k, (a0, a1) in enumerate(parts):
        if k == 1 and -4.8 < y0 < -1.2:
            continue                                           # the cockpit is open here
        if k == 5 and -2.5 < y0 < 1.1:
            continue                                           # the bomb doors are here
        sheet("Skin %d-%d" % (n + 1, k + 1), hull, y0 + GAP, y1 - GAP, rad(a0) + GAP, rad(a1) - GAP, 4, 5, matt_black if k == 1 and n == 0 else pick(n, k), out=-1)
for s, (a0, a1) in (("left", (247.5, 270)), ("right", (270, 292.5))):
    sheet("Bomb door " + s, hull, -2.45 + GAP, 1.15 - GAP, rad(a0) + GAP, rad(a1) - GAP, 12, 3, skins[1], out=-1, lift=.02, thick=.05)
sheet_ribs = []
for i in range(7):
    y = -2.2 + .52 * i
    for a0, a1 in ((250, 268.5), (271.5, 290)):
        sheet_ribs.append(sheet("r", hull, y, y + .05, rad(a0), rad(a1), 1, 3, skins[3], out=-1, lift=.045, thick=.04))
join("Bomb door ribs", sheet_ribs)
loft("Tail cone", [[hull(y, 2 * math.pi * i / 32, 1.0) for i in range(32)] for y in (6.72, 7.1, 7.5, 7.8, 8.0, 8.15, 8.24)], skins[2])

# ---- glazed nose with its frames, and what the bomb aimer has in it
def glass_shell(name, P, rows, around_, mat):
    pts = [P(y, 2 * math.pi * i / around_) for y in rows for i in range(around_)]
    n = len(pts)
    faces = [(k * around_ + i, k * around_ + (i + 1) % around_, (k + 1) * around_ + (i + 1) % around_, (k + 1) * around_ + i) for k in range(len(rows) - 1) for i in range(around_)]
    return shape(name, pts, faces + [tuple(range(around_))], mat)
rows = [-7.74, -7.7, -7.6, -7.45, -7.25, -7.0, -6.7, -6.35, -5.88]
glass_shell("Nose glass", lambda y, a: hull(y, a, .985), rows, 40, cabin_glass)
bars = []
for y in (-7.5, -7.05, -6.5, -5.9):
    bars.append(pipe("nr", [hull(y, 2 * math.pi * i / 48) for i in range(48)], .030 if y > -5.95 else .024, skins[2], smooth=False, around=8, closed=True))
for k in range(10):
    a = 2 * math.pi * (k + .5) / 10
    bars.append(pipe("nl", [hull(-7.62 + 1.74 * i / 14, a) for i in range(15)], .022, skins[2], smooth=False, around=8))
bars.append(ball("nose cap", hull(-7.66, 0) * 0 + Vector((0, -7.64, -.17)), .25, skins[2], scale=(1, .42, 1), sides=24))
join("Nose frames", bars)
box("Nose floor", (0, -6.35, -.62), (1.10, .95, .06), frame, bevel=.01)
join("Aimer's seat", [box("s1", (.18, -6.15, -.42), (.46, .46, .10), leather, bevel=.03), box("s2", (.18, -5.95, -.10), (.46, .10, .60), leather, bevel=.03)])
join("Bomb sight", [box("b1", (-.25, -6.75, -.32), (.24, .30, .34), black, bevel=.03), cylinder("b2", (-.25, -6.95, -.30), .07, .30, brass, axis="-Y", sides=20, bevel=.01), cylinder("b3", (-.25, -6.72, -.08), .06, .18, steel, sides=20, bevel=.01)])
join("Nose gun", [cylinder("g1", (.10, -7.72, -.16), .085, .22, black, axis="-Y", sides=20, bevel=.02), cylinder("g2", (.10, -8.10, -.16), .026, .80, iron, axis="-Y", sides=12), cylinder("g3", (.10, -7.95, -.16), .045, .35, black, axis="-Y", sides=12, bevel=.008)])

# ---- canopy
hood = curve([(-4.85, .30, .02), (-4.45, .50, .34), (-4.0, .60, .60), (-3.4, .65, .70), (-2.4, .64, .68), (-1.7, .55, .50), (-1.1, .38, .18), (-.85, .28, .02)])
def canopy(y, a):
    w, h = hood(y)
    top = body(y)[1] - .16
    return Vector((w * math.copysign(abs(math.cos(a)) ** .75, math.cos(a)), y, top + (h + .16) * abs(math.sin(a)) ** .75))
ys2 = [-4.84, -4.6, -4.4, -4.1, -3.7, -3.2, -2.7, -2.2, -1.75, -1.4, -1.1, -.86]
pts = [canopy(y, math.pi * i / 20) for y in ys2 for i in range(21)]
shape("Canopy glass", pts, [(k * 21 + i, k * 21 + i + 1, k * 21 + 22 + i, k * 21 + 21 + i) for k in range(len(ys2) - 1) for i in range(20)] + [tuple(range(21)), tuple(range(len(pts) - 21, len(pts)))], cabin_glass)
bars = [pipe("cr", [canopy(y, math.pi * i / 24) * 1.0 + Vector((0, 0, .004)) for i in range(25)], .024, skins[2], smooth=False, around=8) for y in (-4.4, -3.7, -3.0, -2.35, -1.7, -1.2)]
bars += [pipe("cl", [canopy(-4.82 + 3.95 * i / 22, a) for i in range(23)], .022, skins[2], smooth=False, around=8) for a in (0.02, rad(38), rad(66), rad(114), rad(142), math.pi - .02)]
join("Canopy frames", bars)
for n, y in (("Pilot", -3.75), ("Gunner", -2.1)):
    join(n + "'s seat", [box("s1", (0, y, 1.02), (.50, .46, .10), leather, bevel=.03), box("s2", (0, y + (.24 if n == "Pilot" else -.24), 1.28), (.50, .10, .56), leather, bevel=.04)])
join("Instrument panel", [box("i1", (0, -4.28, 1.12), (.80, .06, .30), black, bevel=.02)] + [cylinder("i%d" % i, (-.30 + .15 * i, -4.245, 1.14), .05, .02, cream, axis="Y", sides=20) for i in range(5)])
join("Control wheel", [ring("w1", (0, -4.08, 1.17), .15, .018, black, axis="Y", sides=28, around=8), cylinder("w2", (0, -4.10, 1.03), .02, .34, steel, sides=10)])
join("Rear gun", [cylinder("g2", (0, -1.25, 1.66), .024, 1.15, iron, axis="Y", sides=12), box("g3", (0, -1.72, 1.64), (.09, .40, .12), black, bevel=.02)])

# ---- wings, tail and fin: P(s, t); t runs from -1 under the trailing edge round the nose (0) to +1 above it
def aerofoil(c, thick, camber):
    t = 5 * thick * (.2969 * math.sqrt(max(c, 0)) - .1260 * c - .3516 * c * c + .2843 * c ** 3 - .1036 * c ** 4)
    m = camber * 4 * c * (1 - c)
    return t, m
def wing_at(side):
    half = 10.5
    def P(x, t):
        q = min(1, max(0, (x - .8) / (half - .8)))
        chord = 4.15 - 2.55 * q
        nose = -3.05 + 1.02 * q
        if x > 9.0:                                            # the rounded tip
            k = math.sqrt(max(0.0, 1 - ((x - 9.0) / 1.52) ** 2.3))
            nose += chord * .42 * (1 - k)
            chord *= k
        c = t * t
        th, m = aerofoil(c, .175 - .07 * q, .022)
        z = -.36 + math.tan(rad(2.5)) * min(x, 3.1) + math.tan(rad(6)) * max(0, x - 3.1) + chord * (m + math.copysign(th, t)) - .02 * chord * (c - .3)
        return Vector((side * x, nose + chord * c, z))
    return P
def core(name, P, stations, t1, mat, shrink=.0, t0=None):
    """A solid wing between the chord places t1 (rear) and t0 (front, or the nose)."""
    ts = [-t1 + 2 * t1 * i / 24 for i in range(25)] if t0 is None else [-t1 + (t1 - t0) * i / 5 for i in range(6)] + [t0 + (t1 - t0) * i / 5 for i in range(6)]
    rows = []
    for s in stations:
        row = [P(s, t) for t in ts]
        if shrink:
            up = [P(s, abs(t)) for t in ts]
            dn = [P(s, -abs(t)) for t in ts]
            row = [r + ((u + d) / 2 - r) * shrink for r, u, d in zip(row, up, dn)]
        rows.append(row)
    return loft(name, rows, mat)
NX, NZ = 3.1, -.20                                             # the engines
for side, word in ((-1, "right"), (1, "left")):
    P = wing_at(side)
    core("Wing frame " + word, P, [.7 + 8.6 * i / 14 for i in range(15)], .855, frame, .10)
    spans = [.92, 2.25, 3.95, 5.6, 7.45, 9.28]
    for i, (x0, x1) in enumerate(zip(spans, spans[1:])):
        for j, (t0, t1, n) in enumerate(((-.40, .40, 14), (.40, .64, 3), (.64, .862, 3), (-.64, -.40, 3), (-.862, -.64, 3))):
            g = .003
            sheet("Wing sheet %s %d-%d" % (word, i + 1, j + 1), P, x0 + GAP, x1 - GAP, t0 + g, t1 - g, 5, n, pick(i, j, side), out=side, thick=.028)
    core("Wing tip " + word, P, [9.30, 9.5, 9.75, 10.0, 10.2, 10.35, 10.45, 10.50], .999, skins[0])
    for n, x0, x1, mat in (("Flap", .95, 5.58, skins[3]), ("Aileron", 5.62, 9.27, fabric)):
        part = core("%s %s" % (n, word), P, [x0 + (x1 - x0) * i / 8 for i in range(9)], .999, mat, t0=.872)
        if n == "Aileron":
            ribs = [pipe("rib", [P(x, t) for t in (.875, .91, .95, .995)], .012, fabric, smooth=False) for x in [x0 + .15 + .46 * i for i in range(8)]]
            ribs += [pipe("rib", [P(x, -t) for t in (.875, .91, .95, .995)], .012, fabric, smooth=False) for x in [x0 + .15 + .46 * i for i in range(8)]]
            join("Aileron ribs " + word, ribs)
    lamp_ball("Wing lamp " + word, P(10.35, .15) + Vector((side * .02, -.05, 0)), .075, green_lamp if side < 0 else red_lamp)
    cylinder("Landing light " + word, P(6.2, 0) + Vector((0, .035, 0)), .16, .10, headlight, axis="-Y", sides=24, bevel=.03)

    # the engine: cowling, nine finned cylinders, exhausts, nacelle
    X = side * NX
    lathe("Cowling " + word, (X, -4.35, NZ), [(.66, .92), (.70, 1.02), (.76, 1.05), (.82, 1.01), (.87, .88), (.895, .65), (.895, .20), (.87, .02), (.84, 0), (.84, .55), (.72, .84), (.66, .92)], skins[2], axis="-Y", sides=72)
    ring("Cowling band " + word, (X, -4.62, NZ), .896, .014, skins[1], axis="Y", sides=72, around=6)
    flaps = []
    for i in range(16):
        a0, a1 = 2 * math.pi * (i + .06) / 16, 2 * math.pi * (i + .94) / 16
        q = lambda r, y, a: (X + r * math.cos(a), y, NZ + r * math.sin(a))
        am = (a0 + a1) / 2
        flaps.append(loft("cf", [[q(.865, -4.33, a0), q(.865, -4.33, am), q(.865, -4.33, a1), q(.845, -4.33, a1), q(.845, -4.33, am), q(.845, -4.33, a0)], [q(.915, -3.98, a0), q(.915, -3.98, am), q(.915, -3.98, a1), q(.900, -3.98, a1), q(.900, -3.98, am), q(.900, -3.98, a0)]], skins[i % 2]))
    join("Cooling flaps " + word, flaps)
    lathe("Crankcase " + word, (X, -4.3, NZ), [(0, 0), (.27, 0), (.27, .50), (.23, .62), (.15, .82), (.11, 1.02), (0, 1.02)], iron, axis="-Y", sides=40)
    first = lathe("cyl", (X, -4.72, NZ + .27), [(0, 0), (.115, 0)] + [p for i in range(9) for p in ((.115, .03 + .04 * i), (.155, .035 + .04 * i), (.155, .052 + .04 * i), (.115, .057 + .04 * i))] + [(.12, .40), (.09, .46), (0, .47)], iron, sides=20)
    rod = pipe("rod", [(X + .05, -4.96, NZ + .20), (X + .05, -4.90, NZ + .72)], .015, chrome, around=6)
    head = box("head", (X, -4.80, NZ + .70), (.20, .12, .07), grey, bevel=.02)
    one = join("Cylinder " + word, [first, rod, head])
    bpy.context.scene.cursor.location = (0, 0, 0)
    join("Cylinders " + word, around(one, 9, (X, 0, NZ), "Y"))
    disc = cylinder("Firewall " + word, (X, -4.24, NZ), .83, .04, matt_black, axis="Y", sides=48)
    nac = curve([(-4.22, .80, .80, -.80), (-3.4, .83, .80, -.86), (-2.4, .80, .70, -.90), (-1.0, .72, .52, -.84), (.3, .52, .30, -.60), (1.3, .26, .16, -.28), (1.95, .03, .02, -.04)])
    def pod(y, a, w=nac, X=X):
        h, t, b = w(y)
        return Vector((X + h * math.cos(a), y, NZ + (t + b) / 2 + (t - b) / 2 * math.sin(a)))
    loft("Nacelle frame " + word, [[pod(y, 2 * math.pi * i / 32) * 1.0 + (Vector((X, y, NZ)) - pod(y, 2 * math.pi * i / 32)) * .05 for i in range(32)] for y in [-4.2 + 6.1 * i / 20 for i in range(21)]], frame)
    cuts = [-4.2, -3.05, -1.9, -.7, .5, 1.88]
    for i, (y0, y1) in enumerate(zip(cuts, cuts[1:])):
        for j in range(6):
            if j == 4 and i in (1, 2, 3):
                continue                                       # the wheel well
            sheet("Nacelle sheet %s %d-%d" % (word, i + 1, j + 1), pod, y0 + GAP, y1 - GAP, rad(60 * j) + .016, rad(60 * j + 60) - .016, 5, 6, pick(i, j, 1), out=-1, thick=.025)
    for s2, (a0, a1) in enumerate(((240, 262), (278, 300))):
        sheet("Wheel door %s %d" % (word, s2 + 1), pod, -3.0, .46, rad(a0) + .016, rad(a1), 12, 3, skins[0], out=-1, lift=.03, thick=.05)
    lathe("Wheel " + word, (X - .13, -.85, NZ - .72), [(0, .02), (.20, .02), (.22, .05), (.30, .03), (.42, .0), (.52, .04), (.56, .13), (.52, .22), (.42, .26), (.30, .23), (.22, .21), (.20, .24), (0, .24)], tyre, axis="X", sides=48)
    lathe("Wheel hub " + word, (X - .15, -.85, NZ - .72), [(0, 0), (.10, 0), (.21, .05), (.21, .25), (.10, .30), (0, .30)], skins[2], axis="X", sides=32)
    join("Undercarriage leg " + word, [cylinder("l1", (X, -1.75, NZ - .70), .085, 1.8, steel, axis="Y", sides=16, bevel=.01), cylinder("l2", (X, -.85, NZ - .72), .05, .46, steel, axis="X", sides=16)])
    join("Exhaust " + word, [pipe("e%d" % s2, [(X + s2 * .60, -4.15, NZ - .52), (X + s2 * .86, -3.95, NZ - .56), (X + s2 * .93, -3.5, NZ - .55), (X + s2 * .93, -2.75, NZ - .50)], .075, sooty, around=12) for s2 in (-1, 1)])
    scoop = slab("Air scoop " + word, [(-.17, 0), (.17, 0), (.17, .10), (.11, .19), (-.11, .19), (-.17, .10)], 1.15, skins[1], at=(X, -4.35, NZ + .85), axis="-Y", bevel=.02)
    box("Scoop mouth " + word, (X, -4.93, NZ + .94), (.22, .02, .10), matt_black)
    join("Oil cooler " + word, [box("oc", (X, -3.6, NZ - .92), (.44, .80, .22), skins[3], bevel=.05), box("om", (X, -4.0, NZ - .92), (.34, .03, .14), matt_black)])

    # the propeller
    lathe("Spinner " + word, (X, -5.38, NZ), [(0, -.05), (.15, -.05), (.215, 0), (.22, .10), (.19, .26), (.12, .40), (.05, .47), (0, .48)], skins[2], axis="-Y", sides=40)
    rows = []
    for i in range(15):
        r = .14 + 1.62 * i / 14
        q = (r - .14) / 1.62
        w = .055 + .11 * min(1, q / .35) ** 1.3 if q < .35 else .165 * (1 - .28 * ((q - .35) / .65) ** 2)
        w *= math.sqrt(max(.02, 1 - max(0, (q - .86) / .145) ** 2))
        th = .055 * (1 - q) ** 1.5 + .009
        tw = rad(58 - 40 * q ** .7)
        ring_ = []
        for k in range(14):
            a = 2 * math.pi * k / 14
            u, v = w * math.cos(a), th * math.sin(a)
            ring_.append((X + side * 0 + u * math.cos(tw) - v * math.sin(tw), -5.50 + u * math.sin(tw) + v * math.cos(tw), NZ + r))
        rows.append(ring_)
    blade = loft("Blade " + word, rows, matt_black)
    tip = loft("Blade tip", [[(X + (p[0] - X) * 1.04, -5.50 + (p[1] + 5.50) * 1.04 + 0, p[2]) for p in row] for row in rows[12:14]], sign := bpy.data.materials.get("tip yellow") or material("tip yellow", (.62, .36, .02), 0, .5))
    collar = cylinder("bc", (X, -5.50, NZ + .22), .065, .14, steel, sides=20, bevel=.01)
    all_ = around(join("Propeller blade " + word, [blade, tip, collar]), 3, (X, 0, NZ), "Y", start=18 if side < 0 else 47)

def flat_at(root_nose, root_chord, tip_chord, span, sweep, place, thick=.10):
    def P(s, t):
        q = s / span
        chord, nose = root_chord + (tip_chord - root_chord) * q, root_nose + sweep * q
        if q > .68:
            k = math.sqrt(max(0.0, 1 - ((q - .68) / .3225) ** 2.2))
            nose += chord * .45 * (1 - k)
            chord *= k
        c = t * t
        th, _ = aerofoil(c, thick, 0)
        return place(s, nose + chord * c, math.copysign(th, t) * chord)
    return P
for side, word in ((-1, "right"), (1, "left")):
    P = flat_at(5.75, 2.05, 1.15, 3.55, .55, lambda s, y, n, side=side: Vector((side * (s + .12), y, .60 + n + s * .03)))
    st = [0, .5, 1.0, 1.5, 2.0, 2.4, 2.75, 3.05, 3.25, 3.4, 3.5, 3.55]
    core("Tailplane " + word, P, st, .775, skins[0])
    core("Elevator " + word, P, [s for s in st if .4 < s < 3.45], .999, fabric, t0=.795)
    join("Elevator ribs " + word, [pipe("rib", [P(s, k * t) for t in (.80, .86, .93, .99)], .010, fabric, smooth=False) for s in (.7, 1.1, 1.5, 1.9, 2.3, 2.7) for k in (-1, 1)])
P = flat_at(5.0, 2.75, 1.45, 2.75, 1.15, lambda s, y, n: Vector((n, y, .62 + s)))
st = [0, .4, .8, 1.2, 1.6, 1.87, 2.1, 2.3, 2.48, 2.6, 2.7, 2.75]
core("Fin", P, st, .755, skins[2])
core("Rudder", P, [.12] + st[1:-1], .999, fabric, t0=.775)
join("Rudder ribs", [pipe("rib", [P(s, k * t) for t in (.78, .85, .92, .99)], .010, fabric, smooth=False) for s in (.45, .8, 1.15, 1.5, 1.85, 2.15) for k in (-1, 1)])
join("Tail wheel", [lathe("tw", (-.07, 6.55, -.20), [(0, 0), (.10, 0), (.17, .02), (.19, .07), (.17, .12), (.10, .14), (0, .14)], tyre, axis="X", sides=28), box("tf", (0, 6.42, -.02), (.18, .20, .34), steel, bevel=.02)])
lamp_ball("Tail lamp", (0, 8.26, .47), .05, lamp)
aerial = lathe("Aerial mast", (0, -.35, 1.08), [(0, 0), (.05, 0), (.035, .5), (.018, 1.0), (0, 1.02)], skins[1], sides=16)
pipe("Aerial wire", [(0, -.35, 2.06), (0, 2.8, 2.55), (0, 6.75, 3.30)], .010, steel, around=6)
join("Pitot tube", [pipe("p1", [(-8.3, -2.0, .35), (-8.3, -2.1, -.05)], .035, steel), cylinder("p2", (-8.3, -2.45, -.05), .025, .85, steel, axis="-Y", sides=12, bevel=.006)])
join("Side windows", [sheet("w%d%d" % (i, s), hull, .35 + 1.2 * i, .80 + 1.2 * i, rad(a - 9), rad(a + 9), 3, 3, matt_black, out=-1, lift=.012, thick=.02) for i in range(2) for s, a in ((0, 25), (1, 155))])

def gather(name, start, test=lambda n: True):
    found = [o for o in list(bpy.context.scene.objects) if o.name.startswith(start) and test(o.name)]
    if found:
        join(name, found)
band = lambda n: int(n.split()[1].split("-")[0])
gather("Front fuselage skin", "Skin", lambda n: band(n) < 5)
gather("Middle fuselage skin", "Skin", lambda n: band(n) < 9)
gather("Rear fuselage skin", "Skin")
for word in ("left", "right"):
    gather("Wing skin " + word, "Wing sheet " + word)
    gather("Nacelle skin " + word, "Nacelle sheet " + word)
    gather("Wheel doors " + word, "Wheel door " + word)

pose = Matrix.Rotation(rad(-9), 4, "X") @ Matrix.Rotation(rad(9), 4, "Y")
bpy.context.view_layer.update()
for o in bpy.context.scene.objects:
    o.matrix_world = pose @ o.matrix_world
finish("bomber")
