"""A robot jukebox: a two-deck booth that fetches, checks, turns over and plays its own records. Unit: 100 mm.
After the owner's own design study. From back to front: upright slots for bare 12-inch records with a straight rail in
front of them; a six-joint arm on a carriage, holding a record by its rim in the free corridor; a ring light with a
camera, and a brush, where every record is looked at; then deck, two-channel mixer, deck, with a small scratch arm on a
pillar beside each platter. A round-topped front of light tubes makes it a jukebox. 12-inch record: radius 1.52."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *

src = open(os.path.join(HERE, "turntable.py"), encoding="utf-8").read()
exec(src[src.index("def loft("):src.index("def crisp(")])          # loft, oval, rounded, turned, plate, Bits


def arch(half, foot, spring, n=28):
    """Outline of a jukebox front: straight sides from foot to spring, then half a circle of radius half."""
    return [(half, foot)] + [(half * math.cos(math.pi * i / n), spring + half * math.sin(math.pi * i / n)) for i in range(n + 1)] + [(-half, foot)]


satin = material("satin aluminium", (.46, .47, .49), .95, .34)
base = material("base", (.022, .023, .026), .1, .45)
vinyl = material("vinyl", (.006, .006, .007), 0, .17)
delrin = material("white plastic", (.70, .70, .68), 0, .45)
arm = material("arm enamel", (.80, .80, .78), .0, .30)
orange = material("orange enamel", (.90, .22, .02), 0, .32)
rosewood = material("rosewood", (.050, .0105, .0045), 0, .22)
tube1 = material("light tube amber", (1.0, .30, .02), 0, .3, glow=.85)
tube2 = material("light tube rose", (1.0, .03, .10), 0, .3, glow=.85)
tube3 = material("light tube cyan", (.01, .42, 1.0), 0, .3, glow=.85)
eye = material("ring light", (.80, .92, 1.0), 0, .3, glow=1.0)
led = material("lit figures", (1, .20, .05), 0, .3, glow=1.3)
labels = [material("label %s" % n, c, 0, .42) for n, c in (("red", (.55, .03, .015)), ("yellow", (.85, .50, .05)), ("blue", (.03, .16, .50)), ("green", (.05, .32, .12)), ("cream", (.75, .66, .45)))]
W, DZ = 6.6, 9.0                                                     # half the width of the front; height of the desk

# ---------------------------------------------------------------- cabinet and front of light
plate("Cabinet", rounded(13.6, 7.6, .5, 6), 4.1, rosewood, (0, .2, 6.45), "Z", bevel=.12, segments=3)
plate("Plinth", rounded(14.0, 8.0, .5, 6), .55, base, (0, .2, 4.15), "Z", bevel=.08)
plate("Desk", rounded(14.0, 8.0, .5, 6), .28, base, (0, .2, 8.62), "Z", bevel=.06)
turned_trim = [plate("t%d" % i, rounded(14.1 + .0, 8.1, .5, 6), .10, chrome, (0, .2, z), "Z", bevel=.03) for i, z in enumerate((4.47, 8.38))]
join("Chrome trim", turned_trim)
LOW = 4.62
hoop = lambda half, high, k=40: [(half * math.copysign(abs(math.cos(a)) ** .42, math.cos(a)), LOW + high * abs(math.sin(a)) ** .50) for a in [math.pi * i / k for i in range(k + 1)]]
for i, (m, r) in enumerate(((tube1, 5.95), (tube2, 5.45), (tube3, 4.95))):
    pipe("Front tube %d" % (i + 1), [(x, -3.70, z) for x, z in hoop(r, 3.42 - i * .42)], .15, m, around=12)
g = Bits()
for i in range(17):
    x = (i - 8) * .52
    g.block((x, -3.66, LOW + (2.02 - .008 * i % .01 - 1.25 * abs(x / 4.6) ** 3) / 2), (.20, .16, 2.02 - 1.25 * abs(x / 4.6) ** 3), .03)
g.part("Loudspeaker grille", brass)
plate("Loudspeaker cloth", hoop(4.55, 2.22), .06, black, (0, -3.61, 0), "-Y")

# ---------------------------------------------------------------- arch at the back: the library stands in it
A = 9.6                                                              # where the round top begins
back = [(x, z) for x, z in arch(W, 8.7, A + .9)]
plate("Back wall", back, .22, rosewood, (0, 3.75, 0), "-Y", bevel=.05)
for i, (r, m, t) in enumerate(((W - .05, chrome, .13), (W - .42, tube1, .15), (W - .80, tube2, .13), (W - 1.14, tube3, .11))):
    pipe("Arch tube %d" % (i + 1) if i else "Arch rim", [(x, 3.42 - .02 * i, z) for x, z in arch(r, 8.78, A + .9, 40)], t, m, around=12)
bub = [ball("b%d" % i, ((W - .42) * math.cos(a), 3.28, A + .9 + (W - .42) * math.sin(a)), .055, eye, sides=12) for i, a in enumerate([math.pi * k / 22 for k in range(23)])]
join("Bubbles", bub)

# ---------------------------------------------------------------- library: upright bare records in comb slots
N, X0, STEP, RZ = 46, -4.55, .198, 10.75                             # records, first slot, pitch 20 mm, height of their middle
GONE = 37                                                            # this one is in the hand
LEAN = math.radians(24)                                              # the slots stand at an angle, so that the labels show
ax = Vector((math.cos(LEAN), math.sin(LEAN), 0))
rec, tops = Bits(), [Bits() for _ in labels]
for i in range(N):
    x = X0 + STEP * i
    if i == GONE or i in (9, 24):
        continue
    m = Vector((x, 2.05, RZ))
    rec.rod(m - ax * .012, m + ax * .012, 1.52, 40)
    k = (i * 7 + i // 5) % 5
    tops[k].rod(m - ax * .017, m + ax * .017, .50, 24)
rec.part("Records", vinyl)
for k, t in enumerate(tops):
    t.part("Labels %d" % (k + 1), labels[k])
c = Bits()
for i in range(N + 1):
    x = X0 + STEP * (i - .5)
    for y in (1.05, 3.05):
        c.block((x, y, 9.42), (.055, .34, .62), .02)
c.block((X0 + STEP * (N - 1) / 2, 1.05, 9.02), (STEP * N + .5, .42, .22))
c.block((X0 + STEP * (N - 1) / 2, 3.05, 9.02), (STEP * N + .5, .42, .22))
c.part("Record slots", delrin)
n = Bits()
for i in range(0, N, 5):
    n.block((X0 + STEP * i, .80, 9.10), (.10, .05, .16), .01)
n.part("Slot tags", brass)

# ---------------------------------------------------------------- rail, carriage, arm
box("Rail bed", (0, .28, 8.92), (11.6, .62, .24), satin, bevel=.03)
join("Rails", [box("r%d" % s, (0, .28 + s * .20, 9.09), (11.4, .12, .12), steel, bevel=.02) for s in (-1, 1)])
join("Rail screw", [cylinder("rs", (0, .28, 9.06), .055, 11.3, chrome, axis="X", sides=20)])
join("Rail ends", [box("re%d" % s, (s * 5.85, .28, 9.05), (.24, .74, .50), base, bevel=.04) for s in (-1, 1)] + [cylinder("motor", (6.18, .28, 9.06), .24, .5, base, axis="X", sides=32, bevel=.03)])
ch = Bits()
for i in range(26):
    ch.block((-5.4 + i * .19, .74, 8.86), (.15, .22, .14), .02)
ch.part("Cable chain", rubber)
CX = X0 + STEP * GONE - .35                                          # the carriage stands beside the open slot
box("Carriage", (CX, .28, 9.24), (1.25, .92, .16), orange, bevel=.04)


def link(name, a, b, r, mat, r2=None):
    return cylinder(name, tuple((Vector(a) + Vector(b)) / 2), r, (Vector(b) - Vector(a)).length, mat, sides=40, bevel=.05, top=r2)


def aim(o, a, b):
    o.rotation_euler = (Vector(b) - Vector(a)).to_track_quat("Z", "Y").to_euler()
    return o


S0 = Vector((CX, .28, 9.32))
J1 = S0 + Vector((0, 0, .95))                                        # shoulder
J2 = Vector((CX + .55, -.25, 13.35))                                 # elbow
J3 = Vector((CX - 1.75, -.80, 14.55))                               # wrist
H = Vector((-.85, -1.45, 13.25))                                     # middle of the record in the hand
lathe("Arm foot", tuple(S0), [(0, 0), (.52, 0), (.52, .10), (.44, .16), (.42, .62), (.36, .70), (0, .70)], arm, sides=64)
turned("Arm foot ring", tuple(S0 + Vector((0, 0, .30))), [(.41, 0), (.455, 0), (.455, .10), (.41, .10)], orange, "Z", 64)
side = Vector((0, -1, 0))
for nme, j, r in (("Shoulder", J1, .43), ("Elbow", J2, .36), ("Wrist", J3, .27)):
    a, b = j - side * r * .95, j + side * r * .95
    aim(link(nme, a, b, r, arm), a, b)
    c1 = [aim(link("cap%d" % s, j + side * s * r * .93, j + side * s * r * 1.08, r * .78, base), a, b) for s in (-1, 1)]
    join(nme + " caps", c1)
off = Vector((0, -.30, 0))
aim(link("Upper arm", J1 + off, J2 + off, .29, arm, .25), J1, J2)
aim(link("Forearm", J2 - off * .6, J3 - off * .6, .24, arm, .19), J2, J3)
join("Arm rings", [aim(link("ar%d" % i, p + o + (q - p).normalized() * (t - .05), p + o + (q - p).normalized() * (t + .05), r, orange), p, q) for i, (p, q, o, t, r) in enumerate(((J1, J2, off, 1.0, .305), (J2, J3, off * -.6, .75, .25)))])
join("Arm cables", [pipe("ac0", [tuple(J1 + Vector((.35, -.75, .1))), tuple(J1 + Vector((.42, -.80, 1.2))), tuple(J2 + Vector((.42, -.62, .1))), tuple(J2 + Vector((.10, -.52, .52))), tuple(J3 + Vector((.45, .02, .42))), tuple(J3 + Vector((.05, .02, .30)))], .055, rubber, around=10)])
# the hand: a hub, three spokes with rollers that touch only the rim, and a small round cup over the label
F = (Vector((0, -1, .10))).normalized()                              # the record looks at us, a little upwards
K = H - F * .42
aim(link("Hand shaft", J3, K, .13, satin), J3, K)
q0 = F.to_track_quat("Z", "Y").to_matrix().to_4x4()
face = lambda p, o: setattr(o, "matrix_world", Matrix.Translation(p) @ q0) or o
face(K, lathe("Hand hub", (0, 0, 0), [(0, -.16), (.26, -.16), (.34, -.08), (.34, .05), (.28, .12), (0, .12)], base, sides=48))
sp, ro = Bits(), Bits()
for i in range(3):
    a = math.radians(90 + 120 * i)
    o = Vector((math.cos(a), math.sin(a), 0))
    sp.bar(o * .30, o * 1.66, .20, .08)
    sp.rod(o * 1.62 + Vector((0, 0, -.02)), o * 1.62 + Vector((0, 0, .36)), .055, 16)
    ro.rod(o * 1.62 + Vector((0, 0, .32)), o * 1.62 + Vector((0, 0, .40)), .095, 24)
    ro.rod(o * 1.62 + Vector((0, 0, .44)), o * 1.62 + Vector((0, 0, .52)), .095, 24)
face(K, sp.part("Hand spokes", orange))
face(K, ro.part("Rim rollers", rubber))
rows = [(.036, 0), (.036, .02), (.50, .02)] + [(.56 + i * .023, .012 + (.006 if i % 2 else 0)) for i in range(41)] + [(1.50, .018), (1.52, .008), (1.50, 0)]
face(H, turned("Record in the hand", (0, 0, 0), rows, vinyl, "Z", 120))
face(H + F * .021, turned("Label in the hand", (0, 0, 0), [(.04, 0), (.50, 0), (.497, .006), (.04, .006)], labels[1], "Z", 72))
w = join("Label print", [words("lp0", "33 1/3", (0, .20, .008), .20, black, axis="Z", depth=.004), words("lp1", "SIDE A", (0, -.22, .008), .13, black, axis="Z", depth=.004)])
w.matrix_world = Matrix.Translation(H + F * .021) @ q0 @ Matrix.Rotation(math.radians(8), 4, "Z")

# ---------------------------------------------------------------- where a record is looked at: ring light, camera, brush
EX = -4.35
join("Camera post", [cylinder("cp0", (EX, -.62, 9.65), .075, 1.9, satin, sides=24, bevel=.01), cylinder("cp1", (EX, -.62, 8.80), .24, .08, base, sides=40, bevel=.015)])
turn(ring("Ring light", (EX, -.72, 11.05), .52, .085, eye, sides=72, around=14), 90, 0, 0)
turn(ring("Ring light housing", (EX, -.60, 11.05), .52, .125, base, sides=72, around=14), 90, 0, 0)
join("Camera", [box("cm0", (EX, -.52, 11.05), (.34, .26, .34), base, bevel=.04), cylinder("cm1", (EX, -.74, 11.05), .115, .24, base, axis="-Y", sides=32, bevel=.02)])
cylinder("Camera lens", (EX, -.87, 11.05), .085, .03, material("lens", (.02, .05, .12), .3, .05), axis="-Y", sides=32)
join("Brush", [box("br0", (EX + 1.30, -.62, 9.75), (.10, .10, 1.9), satin, bevel=.02)])
br = Bits()
for i in range(26):
    br.block((EX + 1.22, -.62, 9.45 + i * .048), (.16, .16, .022))
br.part("Brush hair", rubber)

# ---------------------------------------------------------------- front: deck, mixer, deck
def deck(tag, x, flip):
    y = -2.15
    P = Vector((x - .42 * flip, y + .02, 0))
    box("Deck " + tag, (x, y, 8.96), (4.40, 3.10, .40), satin, bevel=.05)
    turned("Platter " + tag, (P.x, P.y, 9.16), [(.05, .0), (1.38, 0), (1.44, .03), (1.44, .09), (1.33, .18), (.05, .18)], chrome, "Z", 112)
    o = turned("Record " + tag, (P.x, P.y, 9.345), [(a * .9, h) for a, h in rows], vinyl, "Z", 104)
    turned("Label " + tag, (P.x, P.y, 9.362), [(.035, 0), (.45, 0), (.45, .008), (.035, .008)], labels[0 if flip > 0 else 2], "Z", 56)
    cylinder("Spindle " + tag, (P.x, P.y, 9.42), .035, .20, chrome, sides=20, bevel=.01)
    # tonearm at the back right, as on every deck
    v, e = Vector((x + 1.62, y + 1.02, 9.62)), Vector((P.x + .72, P.y - .52, 9.46))
    join("Arm base " + tag, [lathe("ab", (v.x, v.y, 9.16), [(0, 0), (.36, 0), (.36, .06), (.26, .10), (.24, .36), (0, .36)], base, sides=48)])
    m = v.lerp(e, .55) + Vector((.20, -.10, .03))
    pipe("Tonearm " + tag, [tuple(v + (v - e).normalized() * .45), tuple(v), tuple(v.lerp(e, .3)), tuple(m), tuple(e + Vector((.10, .20, .02))), tuple(e)], .045, chrome, around=12)
    aim(link("Counterweight " + tag, v + (v - e).normalized() * .22, v + (v - e).normalized() * .52, .15, chrome), e, v)
    o = box("Headshell " + tag, tuple(e), (.17, .34, .07), black, bevel=.02)
    o.rotation_euler = (0, 0, math.radians(-32))
    # pitch fader, start button
    box("Pitch slot " + tag, (x + 1.82, y - .62, 9.165), (.12, 1.35, .02), black, bevel=.005)
    box("Pitch cap " + tag, (x + 1.82, y - .45, 9.21), (.26, .14, .09), base, bevel=.02)
    box("Start " + tag, (x - 1.90, y - 1.25, 9.19), (.34, .28, .08), chrome, bevel=.02)
    # the scratch arm: a pillar, a swinging arm, a motor with a soft foot over the label
    s = Vector((P.x - 1.02 * flip - .72 * flip, y + 1.22, 0))
    lathe("Scratch pillar " + tag, (s.x, s.y, 9.16), [(0, 0), (.26, 0), (.26, .08), (.13, .14), (.13, 1.36), (.19, 1.42), (.19, 1.60), (0, 1.60)], satin, sides=40)
    q = Bits()
    q.bar((s.x, s.y, 10.62), (P.x, P.y, 10.62), .26, .16)
    q.part("Scratch arm " + tag, orange)
    lathe("Scratch motor " + tag, (P.x, P.y, 9.86), [(0, 0), (.20, 0), (.20, .16), (.33, .22), (.33, .72), (.27, .80), (.27, .94), (0, .94)], base, sides=48)
    turned("Motor windings " + tag, (P.x, P.y, 10.20), [(.30, 0), (.345, 0), (.345, .22), (.30, .22)], copper, "Z", 48)
    lathe("Scratch foot " + tag, (P.x, P.y, 9.60), [(.06, 0), (.40, 0), (.38, .08), (.10, .27), (0, .27)], rubber, sides=48)


deck("A", -4.55, 1)
deck("B", 4.55, 1)
box("Mixer", (0, -2.15, 9.05), (3.30, 3.10, .58), base, bevel=.06)
box("Mixer panel", (0, -2.15, 9.345), (3.05, 2.86, .03), iron, bevel=.01)
kn, tips = Bits(), Bits()
for ch_ in (-1, 1):
    for r in range(4):
        x, y = ch_ * .95, -1.05 - r * .42
        kn.rod((x, y, 9.35), (x, y, 9.56), .125, 24, .105, soft=.02)
        tips.bar((x, y, 9.565), (x + .07 * ch_ * (r - 1), y + .10, 9.565), .03, .012)
kn.part("Mixer knobs", black)
tips.part("Knob lines", white)
meters = [Bits(), Bits(), Bits()]
for c_ in (-1, 1):
    for i in range(12):
        if i < 10 - (c_ > 0) * 2:
            meters[0 if i < 7 else 1 if i < 10 else 2].block((c_ * .20, -2.02 + i * .085, 9.375), (.16, .055, .03), .005)
for m, (nm, col) in zip(meters, (("green", (.08, 1, .2)), ("amber", (1, .5, .05)), ("red", (1, .06, .03)))):
    if m.p:
        m.part("Meter " + nm, material("meter " + nm, col, 0, .3, glow=.9))
fd = Bits()
for c_ in (-1, 1):
    fd.block((c_ * .95, -3.02, 9.365), (.05, .90, .012))
fd.block((0, -3.42, 9.365), (1.05, .05, .012))
fd.part("Fader slots", black)
join("Channel faders", [box("cf%d" % i, (x, y, 9.42), (.30, .16, .13), delrin, bevel=.03) for i, (x, y) in enumerate(((-.95, -2.82), (.95, -3.12)))])
box("Crossfader", (.18, -3.42, 9.42), (.15, .26, .13), delrin, bevel=.03)
join("Crossfader drive", [cylinder("xd0", (1.36, -3.42, 9.52), .16, .22, base, sides=32, bevel=.02), box("xd1", (.78, -3.42, 9.60), (1.20, .07, .04), orange, bevel=.01)])

# ---------------------------------------------------------------- a stop button that everybody sees
join("Stop button", [cylinder("sb0", (6.35, -3.25, 8.84), .30, .16, material("stop yellow", (.95, .62, .02), 0, .4), sides=40, bevel=.03), cylinder("sb1", (6.35, -3.25, 9.02), .11, .22, base, sides=24), lathe("sb2", (6.35, -3.25, 9.10), [(0, 0), (.24, 0), (.26, .05), (.20, .13), (0, .15)], red, sides=48)])
finish("jukebox", 32)
