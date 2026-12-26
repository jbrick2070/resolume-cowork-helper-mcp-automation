"""A cold-war radar station in the Arctic, about 1957. Documented: dome 55 ft (16.8 m) across, 50 ft at its base, 43 ft
(13.1 m) high, on a steel tower; building modules 28 x 16 x 10 ft (8.5 x 4.9 x 3.05 m) end to end on stilts; upright white fuel
tanks. Shortened for the picture: 6 modules instead of 25 and a lower tower. Units are metres."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise
import random
random.seed(3)

shells = [material("fibreglass %d" % i, (w, w * 1.01, w * 1.0), 0, .42) for i, w in enumerate((.330, .285, .245))]
seam = material("seams", (.10, .115, .125), .5, .5)
siding = material("module siding", (.115, .165, .160), .15, .46)
trim = material("dark trim", (.055, .07, .075), .3, .5)
galv = material("galvanised steel", (.40, .43, .46), .9, .42)
snow = material("snow", (.215, .255, .32), 0, .9)
ice = material("frozen ground", (.10, .12, .14), 0, .8)
orange = material("signal orange", (.52, .085, .012), 0, .42)
tank = material("tank white", (.30, .30, .28), 0, .4)
window = material("lit window", (1.0, .55, .18), 0, .4, glow=1.1)
warn = material("red lamp", (1.0, .02, .01), 0, .3, glow=4.0)


def bars(name, lines, mat, wide=.14, tall=None):
    """Straight square steel from point to point; lines = (a, b) or (a, b, width)."""
    pts, faces = [], []
    for l in lines:
        a, b, w = Vector(l[0]), Vector(l[1]), (l[2] if len(l) > 2 else wide) / 2
        d = (b - a).normalized()
        s = d.cross(Vector((0, 0, 1)) if abs(d.z) < .95 else Vector((0, 1, 0))).normalized()
        u = s.cross(d)
        h = (tall / 2 if tall else w)
        k = len(pts)
        for p in (a, b):
            pts += [p + s * w + u * h, p - s * w + u * h, p - s * w - u * h, p + s * w - u * h]
        faces += [(k, k + 1, k + 2, k + 3), (k + 7, k + 6, k + 5, k + 4)] + [(k + i, k + 4 + i, k + 4 + (i + 1) % 4, k + (i + 1) % 4) for i in range(4)]
    return shape(name, pts, faces, mat)


def whole(o):
    """Binds the loose pieces of a part with triangles of no area, so that the plugin moves the part as one."""
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    for m in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    o.select_set(False)
    b = bmesh.new()
    b.from_mesh(o.data)
    b.verts.ensure_lookup_table()
    seen, firsts = set(), []
    for v in b.verts:
        if v.index in seen:
            continue
        firsts.append(v)
        todo = [v]
        seen.add(v.index)
        while todo:
            for e in todo.pop().link_edges:
                for w in e.verts:
                    if w.index not in seen:
                        seen.add(w.index)
                        todo.append(w)
    spots = [v.co.copy() for v in firsts]
    for p in spots[1:]:
        b.faces.new([b.verts.new(q) for q in (spots[0], p, spots[0])])
    b.to_mesh(o.data)
    b.free()
    return o


# --- the ground: an island of snow with drifts --------------------------------------------------------------------
def ground(x, y):
    d = math.hypot(x / 20.5, y / 13.2)
    drift = 1.1 * noise.noise(Vector((x * .11 + 4, y * .20, 1))) + .35 * noise.noise(Vector((x * .32, y * .5, 5)))
    mound = 2.6 * math.exp(-(((x + 14.5) / 4.6) ** 2 + ((y + 6.6) / 3.1) ** 2)) + 1.5 * math.exp(-(((x - 5) / 7) ** 2 + ((y - 9.4) / 2.4) ** 2))
    return (drift * .55 + mound + .25) * max(0, 1 - d ** 5) + .10


rings_, sides_ = 44, 120
pts, faces = [(0, 0, ground(0, 0))], []
for i in range(1, rings_ + 1):
    t = (i / rings_) ** .8
    for k in range(sides_):
        a = 2 * math.pi * k / sides_
        rim = 1 + .06 * noise.noise(Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, 3))) + .025 * noise.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, 7)))
        x, y = 20.5 * rim * t * math.cos(a), 13.2 * rim * t * math.sin(a)
        pts.append((x, y, ground(x / rim, y / rim) - .5 * max(0, (t - .93) / .07) ** 2))
for k in range(sides_):
    faces.append((0, 1 + k, 1 + (k + 1) % sides_))
for i in range(rings_ - 1):
    for k in range(sides_):
        a, b = 1 + i * sides_ + k, 1 + i * sides_ + (k + 1) % sides_
        faces.append((a, a + sides_, b + sides_, b))
last = 1 + (rings_ - 1) * sides_
base = len(pts)
for k in range(sides_):
    x, y, z = pts[last + k]
    pts.append((x * .985, y * .985, -1.15 + .25 * noise.noise(Vector((x * .5, y * .5, 2)))))
    faces.append((last + k, base + k, base + (k + 1) % sides_, last + (k + 1) % sides_))
faces.append([base + k for k in range(sides_)][::-1])
shape("Snow field", pts, faces, snow)
# the rock under it
pts2 = []
for r, z in ((.955, -1.05), (.90, -1.9), (.70, -2.7)):
    for k in range(sides_):
        a = 2 * math.pi * k / sides_
        n = 1 + .05 * noise.noise(Vector((math.cos(a) * 6, math.sin(a) * 6, z)))
        pts2.append((20.5 * r * n * math.cos(a), 13.2 * r * n * math.sin(a), z + .3 * noise.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, z * 3)))))
f2 = [[k for k in range(sides_)], [2 * sides_ + k for k in range(sides_)][::-1]]
for i in range(2):
    f2 += [(i * sides_ + k, (i + 1) * sides_ + k, (i + 1) * sides_ + (k + 1) % sides_, i * sides_ + (k + 1) % sides_) for k in range(sides_)]
shape("Rock", pts2, f2, ice)

# --- the building train --------------------------------------------------------------------------------------------
FLOOR, HIGH, DEEP, LONG, Y0 = 3.0, 3.05, 7.2, 4.88, 1.2
xs = [-12.6 + LONG * i for i in range(6)]
for i, x in enumerate(xs):
    m = [box("m", (x, Y0, FLOOR + HIGH / 2), (LONG - .14, DEEP, HIGH), siding, bevel=.09)]
    for s in (-1, 1):
        for k in range(9):                                                                # ribs of the metal siding
            m.append(box("rib", (x - 2.05 + k * .5125, Y0 + s * DEEP / 2, FLOOR + HIGH / 2), (.07, .10, HIGH - .5), siding, bevel=.02))
        m.append(box("sill", (x, Y0 + s * (DEEP / 2 + .02), FLOOR + .10), (LONG - .10, .16, .22), trim, bevel=.03))
        m.append(box("eave", (x, Y0 + s * (DEEP / 2 + .06), FLOOR + HIGH - .06), (LONG - .10, .28, .18), trim, bevel=.03))
    for k in range(5):                                                                    # standing seams of the roof
        m.append(box("roof seam", (x - 1.95 + k * .975, Y0, FLOOR + HIGH + .05), (.09, DEEP - .2, .13), trim, bevel=.02))
    whole(join("Module %d" % (i + 1), m))
gaskets = [box("g", (x + LONG / 2, Y0, FLOOR + HIGH / 2), (.20, DEEP - .24, HIGH - .22), trim) for x in xs[:-1]]
join("Module gaskets", gaskets)
panes = []
for i, x in enumerate(xs):
    for s in (-1, 1):
        for k in (-1, 1):
            if s < 0 and i == 5 and k > 0:
                continue                                                                  # here is the door
            at = (x + k * 1.18, Y0 + s * (DEEP / 2 + .05), FLOOR + 1.75)
            frames = [box("pane", at, (.98, .10, .72), window if (i * 5 + k + s) % 4 else trim, bevel=.02)]
            frames += [box("f", (at[0], at[1] + s * .06, at[2] + dz), (1.24, .16, .12), galv, bevel=.02) for dz in (-.42, .42)]
            frames += [box("f", (at[0] + dx, at[1] + s * .06, at[2]), (.12, .15, .78), galv, bevel=.02) for dx in (-.55, 0, .55)]
            panes.append(whole(join("w", frames)))
join("Windows", panes)
doorx = xs[5] + 1.2
whole(join("Door", [box("d", (doorx, Y0 - DEEP / 2 - .07, FLOOR + 1.12), (1.05, .14, 2.1), orange, bevel=.03), box("h", (doorx + .36, Y0 - DEEP / 2 - .20, FLOOR + 1.1), (.08, .12, .3), galv, bevel=.02),
              box("p", (doorx, Y0 - DEEP / 2 - .15, FLOOR + 1.65), (.5, .05, .45), window)]))
steps, rails = [], []
land = Y0 - DEEP / 2 - .85
steps.append(box("landing", (doorx, land, FLOOR - .06), (1.7, 1.6, .12), galv, bevel=.02))
for k in range(9):
    steps.append(box("s", (doorx, land - 1.0 - k * .34, FLOOR - .32 - k * .28), (1.3, .34, .07), galv, bevel=.012))
bottom = (land - 1.0 - 9 * .34, FLOOR - .32 - 9 * .28)
for s in (-1, 1):
    x = doorx + s * .72
    rails += [((x, land - .8, FLOOR - .10), (x, bottom[0], bottom[1]), .12), ((x, land - .8, FLOOR + .95), (x, bottom[0], bottom[1] + 1.05), .07), ((x, land + .7, FLOOR + .95), (x, land - .8, FLOOR + .95), .07)]
    rails += [((x, y, FLOOR - .1), (x, y, FLOOR + .95), .07) for y in (land + .7, land - .8)]
    rails += [((x, land - .8 - q * 2.2, FLOOR - .1 - q * 1.85), (x, land - .8 - q * 2.2, FLOOR + .95 - q * 1.85), .07) for q in (.5, 1.0, 1.45)]
whole(join("Steps", steps + [bars("rail", rails, galv)]))

piles, brace, pads = [], [], []
for i in range(7):
    x = xs[0] - LONG / 2 + i * LONG + (.35 if i == 0 else -.35 if i == 6 else 0)
    for y in (-2.7, 0, 2.7):
        g = ground(x, Y0 + y)
        piles.append(cylinder("pile", (x, Y0 + y, (g - .4 + FLOOR) / 2), .17, FLOOR - g + .4, galv, sides=14))
        pads.append(cylinder("pad", (x, Y0 + y, g + .08), .42, .30, trim, sides=14, bevel=.05))
    brace.append(((x, Y0 - 3.4, FLOOR - .16), (x, Y0 + 3.4, FLOOR - .16), .28))
    brace += [((x, Y0 - 2.7, .8), (x, Y0, FLOOR - .3), .10), ((x, Y0, .8), (x, Y0 + 2.7, FLOOR - .3), .10)]
for y in (-2.7, 2.7):
    brace.append(((xs[0] - 2.3, Y0 + y, FLOOR - .17), (xs[5] + 2.3, Y0 + y, FLOOR - .17), .26))
    brace += [((xs[0] - LONG / 2 + i * LONG + .3, Y0 + y, .9), (xs[0] + LONG / 2 + i * LONG - .3, Y0 + y, FLOOR - .35), .10) for i in (0, 2, 5)]
join("Piles", piles)
join("Pile shoes", pads)
whole(bars("Floor beams", brace, galv))

roof = FLOOR + HIGH + .1
stacks = []
for x, y, h, r in ((8.6, 3.2, 1.9, .20), (9.5, 3.2, 1.5, .20), (3.6, -.9, 1.1, .16), (-13.6, 2.6, 1.4, .18)):
    stacks += [cylinder("stack", (x, y, roof + h / 2 - .1), r, h, galv, sides=20), cylinder("hat", (x, y, roof + h + .05), r * 1.9, .28, trim, sides=20, top=r * .5), cylinder("flash", (x, y, roof + .10), r * 1.7, .2, trim, sides=20, bevel=.04)]
join("Stove pipes", stacks)
join("Roof vents", [p for x, y in ((6.3, 0.2), (-14.0, -.6)) for p in (box("v", (x, y, roof + .45), (1.5, 1.2, .9), galv, bevel=.06), *[box("l", (x, y - .62, roof + .2 + k * .16), (1.2, .08, .07), trim) for k in range(5)], box("c", (x, y, roof + .95), (1.7, 1.4, .10), trim, bevel=.03))])

# --- the tower and the dome ----------------------------------------------------------------------------------------
CX, CY, DECK, R = -5.2, 1.2, 8.0, 8.4
CZ = DECK + .75 + R * .565                  # the sphere is cut so that it stands 13.1 m high
deck = [cylinder("deck", (CX, CY, DECK), 9.3, .30, galv, sides=16, bevel=.04), cylinder("edge", (CX, CY, DECK - .28), 9.05, .30, trim, sides=16)]
join("Deck", deck)
legs, web = [], []
for x in (-6.0, 0, 6.0):
    for s in (-1, 1):
        foot, top_ = Vector((CX + x, CY + s * 5.4, ground(CX + x, CY + s * 5.4) - .4)), Vector((CX + x, CY + s * 5.4, DECK - .4))
        legs.append((foot, top_, .42))
        if x < 6:
            web += [((CX + x, CY + s * 5.4, 1.4), (CX + x + 6, CY + s * 5.4, DECK - .7), .16), ((CX + x + 6, CY + s * 5.4, 1.4), (CX + x, CY + s * 5.4, DECK - .7), .16), ((CX + x, CY + s * 5.4, 1.4), (CX + x + 6, CY + s * 5.4, 1.4), .18)]
        web.append(((CX + x, CY + s * 5.4, DECK - 2.0), (CX + x, CY + s * 6.5, DECK - .45), .18))
    web.append(((CX + x, CY - 8.6 * math.cos(math.asin(x / 9.0)), DECK - .55), (CX + x, CY + 8.6 * math.cos(math.asin(x / 9.0)), DECK - .55), .34))
for s in (-1, 1):
    web.append(((CX - 7.0, CY + s * 5.4, DECK - .60), (CX + 7.0, CY + s * 5.4, DECK - .60), .36))
bars("Tower legs", legs, galv)
bars("Tower bracing", web, galv)
join("Leg shoes", [box("shoe", (l[0].x, l[0].y, l[0].z + .5), (1.05, 1.05, .35), trim, bevel=.06) for l in legs])
rail = []
P = [Vector((CX + 9.1 * math.cos(2 * math.pi * k / 32), CY + 9.1 * math.sin(2 * math.pi * k / 32), DECK + .1)) for k in range(32)]
for k in range(32):
    a, b = P[k], P[(k + 1) % 32]
    rail += [(a, a + Vector((0, 0, 1.15)), .075), (a + Vector((0, 0, 1.12)), b + Vector((0, 0, 1.12)), .075), (a + Vector((0, 0, .6)), b + Vector((0, 0, .6)), .05)]
whole(bars("Deck railing", rail, galv))
foot_r = math.sqrt(R * R - (CZ - DECK - .75) ** 2)
lathe("Dome base", (CX, CY, DECK + .1), [(0, 0), (foot_r + .28, 0), (foot_r + .28, .12), (foot_r + .06, .16), (foot_r + .06, .62), (foot_r + .24, .66), (foot_r + .24, .80), (foot_r - .2, .84), (0, .84)], trim, sides=80)
join("Base bolts", [cylinder("b", (CX + (foot_r + .13) * math.cos(a), CY + (foot_r + .13) * math.sin(a), DECK + .93), .07, .12, galv, sides=6) for a in [2 * math.pi * k / 50 for k in range(50)]])

phi = (1 + 5 ** .5) / 2
ico = [Vector(p).normalized() for p in ((-1, phi, 0), (1, phi, 0), (-1, -phi, 0), (1, -phi, 0), (0, -1, phi), (0, 1, phi), (0, -1, -phi), (0, 1, -phi), (phi, 0, -1), (phi, 0, 1), (-phi, 0, -1), (-phi, 0, 1))]
tri = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
swing = Matrix.Rotation(math.radians(31.7), 3, "X") @ Matrix.Rotation(math.radians(8), 3, "Z")
F, cells, hubs = 5, [], {}
for a, b, c in tri:
    A, B, C = (swing @ ico[i] for i in (a, b, c))
    grid = {(i, j): ((A * (F - i - j) + B * i + C * j) / F).normalized() * R for i in range(F + 1) for j in range(F + 1 - i)}
    for i in range(F):
        for j in range(F - i):
            cells.append((grid[i, j], grid[i + 1, j], grid[i, j + 1]))
            if i + j < F - 1:
                cells.append((grid[i + 1, j], grid[i + 1, j + 1], grid[i, j + 1]))
low = DECK + .95 - CZ
panels, ribs, seen = [], [], set()
centre = Vector((CX, CY, CZ))
for n, cell in enumerate(cells):
    if min(p.z for p in cell) < low:
        if max(p.z for p in cell) < low + .5:
            continue
        cell = tuple(Vector((p.x, p.y, max(p.z, low))) if p.z > low else p + (max(cell, key=lambda q: q.z) - p) * ((low - p.z) / (max(cell, key=lambda q: q.z).z - p.z)) for p in cell)
    m = sum(cell, Vector()) / 3
    out = (cell[1] - cell[0]).cross(cell[2] - cell[0]).normalized()
    out = out if out.dot(m) > 0 else -out
    inner = [m + (p - m) * .985 - out * .10 for p in cell]
    edge = [m + (p - m) * .955 + out * .055 for p in cell]
    top_ = [m + (p - m) * .915 + out * .095 for p in cell]
    panels.append(shape("Panel", [centre + p for p in inner + edge + top_], [(2, 1, 0), (6, 7, 8)] + [(i + r, (i + 1) % 3 + r, (i + 1) % 3 + r + 3, i + r + 3) for r in (0, 3) for i in range(3)], random.choice(shells)))
    for i in range(3):
        p, q = cell[i], cell[(i + 1) % 3]
        key = tuple(sorted((tuple(round(v, 2) for v in p), tuple(round(v, 2) for v in q))))
        if key not in seen:
            seen.add(key)
            ribs.append((centre + p, centre + q, .13))
        hubs[tuple(round(v, 2) for v in p)] = p
frame = [bars("seams", ribs, seam)] + [cylinder("hub", centre + p * 1.008, .19, .14, seam, sides=10, bevel=.03) for p in hubs.values() if p.z > low + .3]
whole(join("Dome frame", frame))
join("Dome panels", panels)
join("Dome lamp", [cylinder("foot", centre + Vector((0, 0, R + .15)), .55, .45, galv, sides=24, bevel=.05), cylinder("glass", centre + Vector((0, 0, R + .62)), .30, .55, warn, sides=20, bevel=.10)])
# the door of the dome with its porch, to the front
for ang in (-62,):
    a = math.radians(ang)
    d = Vector((math.cos(a), math.sin(a), 0))
    o = [box("porch", (0, 0, 0), (1.5, 1.7, 2.5), tank, bevel=.05), box("leaf", (0, -.88, -.1), (.95, .10, 2.05), orange, bevel=.02), box("hood", (0, -.35, 1.32), (1.75, 1.35, .14), trim, bevel=.03), box("knob", (.33, -.97, -.1), (.08, .1, .25), galv)]
    j = whole(join("Dome door", o))
    j.location = Vector((CX, CY, DECK + 1.4)) + d * (foot_r + .05)
    j.rotation_euler = (0, 0, a + math.pi / 2)


# --- aerials ---------------------------------------------------------------------------------------------------------
def dish(name, at, size, depth, yaw, pitch, mat=tank):
    """A round reflector with ribs behind, a feed on three legs, a yoke."""
    prof = [(size * t, depth * t * t) for t in [k / 14 for k in range(15)]]
    bowl = lathe("bowl", (0, 0, 0), prof + [(size + .06, depth + .02), (size + .06, depth - .10)] + [(r * 1.0, h - .10) for r, h in reversed(prof)], mat, sides=48)
    parts = [bowl]
    for k in range(12):
        a = 2 * math.pi * k / 12
        c, s = math.cos(a), math.sin(a)
        parts.append(bars("rib", [((c * size * t0, s * size * t0, depth * t0 * t0 - .20), (c * size * t1, s * size * t1, depth * t1 * t1 - .20), .10) for t0, t1 in ((.12, .55), (.55, .97))], galv))
    parts.append(ring("hoop", (0, 0, depth * .3 - .26), size * .55, .06, galv, sides=40, around=6))
    focus = depth * 1.9
    parts.append(bars("legs", [((size * .8 * math.cos(a), size * .8 * math.sin(a), depth * .64), (0, 0, focus), .08) for a in (math.pi / 2, math.pi * 7 / 6, math.pi * 11 / 6)], galv))
    parts += [cylinder("feed", (0, 0, focus - .05), .20, .55, orange, sides=20, bevel=.03, top=.14), cylinder("hub", (0, 0, -.42), size * .24, .5, trim, sides=24, bevel=.04)]
    o = whole(join(name, parts))
    o.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Rotation(math.radians(90 - pitch), 4, "X")
    return o


tx, ty = 9.2, .8
dish("Tracking aerial", (tx, ty, roof + 2.75), 1.95, .62, -28, -32)
join("Tracking pedestal", [cylinder("cone", (tx, ty + .1, roof + .95), .62, 1.9, galv, sides=28, top=.34, bevel=.03), cylinder("plate", (tx, ty + .1, roof + .06), 1.0, .16, trim, sides=28, bevel=.03), box("head", (tx, ty + .42, roof + 2.2), (.85, .75, .95), trim, bevel=.07)])

# the scatter aerial: a tall curved reflector on a lattice frame, standing on the ground behind the train
sx, sy, W, H = 14.6, 7.0, 3.5, 7.4
rows, cols = 14, 12
front, back_ = [], []
for i in range(rows + 1):
    for k in range(cols + 1):
        u, v = (k / cols - .5) * 2, i / rows
        y = -.95 * u * u - 1.5 * (v - .45) ** 2 * 1.6
        front.append((u * W, y, 1.3 + v * H))
        back_.append((u * W, y + .12, 1.3 + v * H))
n = len(front)
f = []
q = cols + 1
for i in range(rows):
    for k in range(cols):
        a = i * q + k
        f += [(a, a + 1, a + q + 1, a + q), (n + a, n + a + q, n + a + q + 1, n + a + 1)]
border = [k for k in range(cols + 1)] + [i * q + cols for i in range(1, rows + 1)] + [rows * q + k for k in range(cols - 1, -1, -1)] + [i * q for i in range(rows - 1, 0, -1)]
f += [(a, b, n + b, n + a) for a, b in zip(border, border[1:] + border[:1])]
sheet = shape("sheet", front + back_, f, tank)
line = []
for i in range(0, rows + 1, 2):
    line += [(Vector(front[i * q + k]) + Vector((0, .26, 0)), Vector(front[i * q + k + 2]) + Vector((0, .26, 0)), .13) for k in range(0, cols, 2)]
for k in range(0, cols + 1, 3):
    line += [(Vector(front[i * q + k]) + Vector((0, .40, 0)), Vector(front[(i + 2) * q + k]) + Vector((0, .40, 0)), .13) for i in range(0, rows, 2)]
for s in (-1, 1):
    a, b = Vector((s * 2.2, 0, 1.6)), Vector((s * 2.2, .1, 7.6))
    foot = Vector((s * 2.2, 3.6, 0))
    line += [((s * 2.2, .1, -.1), (s * 2.2, .1, 7.9), .24), (foot, b, .22), (foot + (b - foot) * .5, (s * 2.2, .1, 2.0), .13), (foot + (b - foot) * .5, (s * 2.2, .1, 4.2), .13), (foot, (s * 2.2, .1, 1.7), .13)]
line += [((-2.2, .3, 2.0), (2.2, .3, 7.0), .12), ((2.2, .3, 2.0), (-2.2, .3, 7.0), .12), ((-2.2, 1.9, 3.95), (2.2, 1.9, 3.95), .13)]
grid_ = []
for i in range(0, rows, 2):
    grid_ += [(Vector(front[i * q + k]) + Vector((0, -.01, 0)), Vector(front[i * q + k + 1]) + Vector((0, -.01, 0)), .055) for k in range(cols)]
for k in range(0, cols + 1, 2):
    grid_ += [(Vector(front[i * q + k]) + Vector((0, -.01, 0)), Vector(front[(i + 1) * q + k]) + Vector((0, -.01, 0)), .055) for i in range(rows)]
scatter = whole(join("Scatter aerial", [sheet, bars("frame", line, galv), bars("seams", grid_, seam)]))
scatter.matrix_world = Matrix.Translation((sx, sy, ground(sx, sy) - .1)) @ Matrix.Rotation(math.radians(24), 4, "Z")
bpy.context.view_layer.update()
horn = scatter.matrix_world
g0 = horn @ Vector((0, -5.0, 0))
join("Scatter feed", [bars("post", [(horn @ Vector((0, -5.0, -.4)), horn @ Vector((0, -5.0, 3.5)), .24), (horn @ Vector((0, -5.0, 1.2)), horn @ Vector((0, -3.9, .1)), .12), (horn @ Vector((0, -5.0, 1.2)), horn @ Vector((.9, -5.4, .1)), .12), (horn @ Vector((0, -5.0, 1.2)), horn @ Vector((-.9, -5.4, .1)), .12)], galv),
                      (lambda o: (setattr(o, "matrix_world", Matrix.Translation(horn @ Vector((0, -4.75, 3.9))) @ Matrix.Rotation(math.radians(24), 4, "Z") @ Matrix.Rotation(math.radians(-78), 4, "X")), o)[1])(cylinder("horn", (0, 0, 0), .24, 1.0, orange, sides=4, top=.55, bevel=.02))])

# lattice mast with the red lamp
mx, my, top_z = 16.9, -2.4, 15.2
mast, half = [], .42
g = ground(mx, my)
levels = 14
for k in range(levels):
    z0, z1 = g - (.3 if k == 0 else 0) + (top_z - g) * k / levels, g + (top_z - g) * (k + 1) / levels
    w0, w1 = half * (1 - .55 * k / levels), half * (1 - .55 * (k + 1) / levels)
    c0, c1 = [(-w0, -w0), (w0, -w0), (w0, w0), (-w0, w0)], [(-w1, -w1), (w1, -w1), (w1, w1), (-w1, w1)]
    lines = []
    for i in range(4):
        j = (i + 1) % 4
        lines += [((mx + c0[i][0], my + c0[i][1], z0), (mx + c1[i][0], my + c1[i][1], z1), .11), ((mx + c0[i][0], my + c0[i][1], z0), (mx + c1[j][0], my + c1[j][1], z1), .055), ((mx + c1[i][0], my + c1[i][1], z1), (mx + c1[j][0], my + c1[j][1], z1), .055)]
    mast.append(bars("m", lines, orange if (k // 2) % 2 == 0 else tank))
whole(join("Mast", mast))
join("Mast lamp", [cylinder("foot", (mx, my, top_z + .05), .34, .22, galv, sides=20, bevel=.03), cylinder("glass", (mx, my, top_z + .42), .24, .55, warn, sides=20, bevel=.09)])
guys = []
for a in (15, 135, 255):
    e = Vector((mx + 3.0 * math.cos(math.radians(a)), my + 3.0 * math.sin(math.radians(a)), 0))
    e.z = ground(e.x, e.y) + .05
    guys += [(e, (mx, my, top_z - 3.2), .045)]
bars("Guy wires", guys, galv)
whole(join("Mast dipoles", [bars("d", [((mx - 1.0, my, z), (mx + 1.0, my, z), .07) for z in (11.2, 12.4, 13.6)] + [((mx - 1.0, my, z - .45), (mx - 1.0, my, z + .45), .06) for z in (11.2, 12.4, 13.6)] + [((mx + 1.0, my, z - .45), (mx + 1.0, my, z + .45), .06) for z in (11.2, 12.4, 13.6)], galv)]))

# --- fuel ------------------------------------------------------------------------------------------------------------
for i, x in enumerate((-1.6, 2.7, 7.0)):
    y = -8.2 + .35 * i
    g = ground(x, y) - .25
    t = [lathe("shell", (x, y, g), [(0, 0), (1.78, 0), (1.78, .16), (1.68, .2), (1.68, 1.25), (1.72, 1.28), (1.72, 1.36), (1.68, 1.39), (1.68, 2.55), (1.72, 2.58), (1.72, 2.66), (1.68, 2.69), (1.68, 3.6), (1.78, 3.64), (1.78, 3.76), (.35, 4.12), (0, 4.12)], tank, sides=56),
         cylinder("hatch", (x, y, g + 4.2), .32, .30, trim, sides=20, bevel=.04)]
    lad = [((x + s * .22, y - 1.86, g + .1), (x + s * .22, y - 1.86, g + 4.1), .06) for s in (-1, 1)] + [((x - .22, y - 1.86, g + .4 + k * .33), (x + .22, y - 1.86, g + .4 + k * .33), .045) for k in range(11)]
    t.append(bars("ladder", lad, trim))
    t.append(cylinder("band", (x, y, g + 1.95), 1.70, .42, orange, sides=56))
    whole(join("Fuel tank %d" % (i + 1), t))
zp = .95
pipe("Fuel line", [(-1.6, -6.7, zp), (-1.6, -5.4, zp), (2.7, -5.1, zp), (7.0, -4.6, zp), (7.0, -2.9, zp), (7.0, -2.2, 1.2), (7.0, -2.0, 3.1)], .11, orange, smooth=False, around=10)
drums = []
for i, (x, y, lay) in enumerate(((11.0, -6.6, 0), (11.75, -6.9, 0), (11.3, -7.35, 0), (12.1, -7.6, 0), (10.6, -7.9, 1))):
    prof = [(0, 0), (.29, 0), (.31, .03), (.29, .06), (.29, .28), (.31, .30), (.29, .32), (.29, .56), (.31, .58), (.29, .60), (.29, .82), (.31, .85), (.29, .88), (0, .86)]
    o = lathe("drum", (x, y, ground(x, y) + (-.05 if not lay else .24)), [(r * 1.25, h * 1.25) for r, h in prof], orange if i % 2 else trim, axis="X" if lay else "Z", sides=24)
    drums.append(o)
join("Oil drums", drums)
finish("radome", sharp=25)
