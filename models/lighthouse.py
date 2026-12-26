"""A rock lighthouse of about 1890: stone tower 16 m to the gallery, 24 m to the vane, 8 m thick at the foot; lantern of
twelve sides, 4 m wide, with a first-order lens (glass 0.92 m from the flame, about 2.6 m tall: rings round four
bullseyes, prisms above and below); keeper's cottage 6 x 4 m. 1 unit = 1 m. Every second bay of the lantern is glazed and
the others stand open, so that the lens can be seen in every way of drawing."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise
import random
random.seed(11)

iron_black = material("lantern iron", (.020, .024, .026), .5, .42)
roof_copper = material("roof copper", (.030, .050, .046), .55, .45)
lens_glass = material("lens glass", (.50, .78, .68), 0, .05, clear=.50)
pane = material("lantern pane", (.70, .85, .88), 0, .05, clear=.10)
flame = material("flame", (1.0, .74, .34), 0, .4, glow=5.0)
window_light = material("window light", (1.0, .62, .25), 0, .5, glow=.30)
dark_pane = material("dark pane", (.018, .026, .034), 0, .10)
door_red = material("door red", (.22, .018, .010), 0, .42)
slate = material("slate", (.045, .052, .064), 0, .55)
trim_stone = material("dressed stone", (.125, .112, .090), 0, .8)
lime = material("lime wash", (.21, .205, .185), 0, .8)
rad, cos, sin, pi = math.radians, math.cos, math.sin, math.pi


def painted(name, metal, rough):
    """A material that takes its colour from the corners of the mesh."""
    m = material(name, (1, 1, 1), metal, rough)
    n = m.node_tree.nodes.new("ShaderNodeVertexColor")
    n.layer_name = "Col"
    m.node_tree.links.new(n.outputs["Color"], next(b for b in m.node_tree.nodes if b.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


def paint(o, mat, colour):
    c = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for v in o.data.vertices:
        c.data[v.index].color = (*[min(1, max(0, q)) for q in colour(v.co, v.normal)], 1)
    o.data.materials.clear()
    o.data.materials.append(mat)
    return o


mix = lambda a, b, t: tuple(p + (q - p) * min(1, max(0, t)) for p, q in zip(a, b))
stone = painted("whitewashed stone", 0, .78)
rock = painted("rock", 0, .82)
TX, TY = -3.4, .6                                              # the tower stands here on the rock


def put(o, a, r, z, tilt=0):
    """Turns a part built at the front of the tower (looking to -Y at the origin) round to the angle a."""
    bpy.context.view_layer.update()
    o.matrix_world = Matrix.Translation((TX, TY, z)) @ Matrix.Rotation(rad(a + 90), 4, "Z") @ Matrix.Translation((0, -r, 0)) @ Matrix.Rotation(rad(tilt), 4, "X") @ o.matrix_world
    return o


# ---- the rock: a hill, and boulders with flat faces set into it
N = 120
RX, RY = 10.6, 7.6
prof = [(q, .05) for q in (.10, .20, .30, .40, .48, .55, .61, .66)] + [(.70, 0), (.74, -.15), (.78, -.38), (.82, -.66), (.86, -1.0), (.89, -1.3), (.92, -1.65), (.945, -2.0), (.965, -2.35), (.98, -2.7), (.99, -3.05), (.985, -3.4), (.965, -3.75), (.92, -4.1), (.84, -4.4), (.70, -4.62), (.50, -4.72), (.25, -4.75)]
fine = [prof[0]]
for a, b in zip(prof, prof[1:]):
    n = 2 if a[0] > .5 and a[1] > -4.4 else 1
    fine += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(1, n + 1)]
pts = [(0, .2, .05)]
for q, z in fine:
    for i in range(N):
        a = 2 * pi * i / N
        w = q * (1 + .11 * noise.noise((2.2 * cos(a), 2.2 * sin(a), 4)))
        p = Vector((RX * w * cos(a), .2 + RY * w * sin(a), z))
        much = min(1, max(0, (q - .60) / .14)) if z > -3.9 else .55
        side = min(1, max(0, -z / 1.2))
        push = (.7 * noise.noise(p * .45) + .25 * noise.noise(p * 1.4)) * much
        p += Vector((cos(a) * side, sin(a) * side, 1 - .75 * side)) * push
        pts.append(p)
faces = [(0, 1 + i, 1 + (i + 1) % N) for i in range(N)]
for k in range(len(fine) - 1):
    a, b = 1 + N * k, 1 + N * (k + 1)
    faces += [(a + i, b + i, b + (i + 1) % N, a + (i + 1) % N) for i in range(N)]
faces.append(tuple(1 + N * (len(fine) - 1) + i for i in range(N)))
def ground(x, y):
    return .05 if math.hypot(x / RX, (y - .2) / RY) < .64 else -.15
def rock_colour(p, n):
    t = .5 + .55 * noise.noise(p * .8) + .5 * noise.noise(p * 3.1)
    c = mix((.016, .0155, .015), (.066, .060, .051), t)
    if n.z > .80 and p.z > -.8:
        c = mix(c, (.018, .032, .007), .55 + 1.6 * noise.noise(p * .55 + Vector((3, 1, 0))))
    if p.z < -2.3 + .5 * noise.noise(p * .9):
        c = mix((.005, .007, .006), (.017, .022, .013), t)     # wet and weedy below the tide mark
    return c
hill = shape("Rock", pts, faces, rock)
stones = []                                                    # (centre, how dark or light)
def boulder(at, size, k):
    b = bmesh.new()
    for i in range(15):
        d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized() * random.uniform(.82, 1.12)
        b.verts.new((d.x * size[0], d.y * size[1], d.z * size[2]))
    hull = bmesh.ops.convex_hull(b, input=b.verts)
    bmesh.ops.delete(b, geom=list({g for g in hull["geom_interior"] + hull["geom_unused"] if isinstance(g, bmesh.types.BMVert)}), context="VERTS")
    bmesh.ops.dissolve_limit(b, angle_limit=rad(16), verts=b.verts, edges=b.edges)
    bmesh.ops.subdivide_edges(b, edges=b.edges, cuts=1, use_grid_fill=False)
    m = bpy.data.meshes.new("boulder")
    b.to_mesh(m)
    b.free()
    o = bpy.data.objects.new("boulder", m)
    bpy.context.collection.objects.link(o)
    m.transform(Matrix.Translation(at) @ Matrix.Rotation(random.uniform(0, 6.28), 4, "Z") @ Matrix.Rotation(random.uniform(-.4, .4), 4, "X"))
    stones.append((Vector(at), random.uniform(-.35, .35)))
    o.data.materials.append(rock)
    return o
group = []
for part in range(6):
    for level, (q, z, big, count) in enumerate(((.74, -.45, .85, 5), (.84, -1.35, 1.25, 4), (.90, -2.5, 1.45, 4), (.90, -3.6, 1.35, 4))):
        for i in range(count):
            a = 2 * pi * (part + (i + .5 * (level % 2) + random.uniform(-.25, .25)) / count) / 6
            w = q * (1 + .11 * noise.noise((2.2 * cos(a), 2.2 * sin(a), 4)))
            k = big * random.uniform(.8, 1.3)
            group.append(boulder((RX * w * cos(a), .2 + RY * w * sin(a), z + random.uniform(-.25, .2)), (k * random.uniform(.9, 1.4), k, k * random.uniform(.6, .85)), part))
# hill and boulders become one solid: nothing hidden inside that would burn out in the hologram
def tidy(o):
    """Welds, closes and turns all faces outwards; gives back the volume and the number of bad edges."""
    b = bmesh.new()
    b.from_mesh(o.data)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-4)
    bmesh.ops.triangulate(b, faces=b.faces)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    if b.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(b, faces=b.faces)
    out = b.calc_volume(signed=True), sum(not e.is_manifold for e in b.edges)
    b.to_mesh(o.data)
    b.free()
    return out
bpy.context.view_layer.update()
size, bad = tidy(hill)
print("SHOP hill: volume", round(size), "bad edges", bad)
bpy.context.view_layer.objects.active = hill
lost = 0
for o in group:
    tidy(o)
    before = hill.data.copy()
    m = hill.modifiers.new("u", "BOOLEAN")
    m.operation, m.solver, m.object = "UNION", "MANIFOLD", o
    bpy.ops.object.modifier_apply(modifier="u")
    now, bad = tidy(hill)
    if now < size - .05 or bad:                                # this one did not work: leave the boulder out
        hill.data = before
        lost += 1
    else:
        size = now
    bpy.data.objects.remove(o)
print("SHOP rock: volume", round(size), "boulders left out", lost, "of", len(group), "faces", len(hill.data.polygons))
def stone_colour(p, n):
    c, tone = min(stones, key=lambda q: (q[0] - p).length)
    if (c - p).length > 1.9:
        tone = 0
    return mix(rock_colour(p, n), (.004, .004, .004) if tone < 0 else (.12, .108, .09), abs(tone))
paint(hill, rock, stone_colour)

# ---- the tower: courses of blocks, each a little out of true, in five drums
TOP = 15.6
def girth(z):
    return 2.72 + 1.13 * max(0, 1 - z / TOP) ** 1.7
CH, BL, SEG = .52, 20, 4
def drum(name, k0, k1):
    pts, faces, seen = [], [], {}
    def P(r, t, z):
        key = (round(r, 5), t % (BL * SEG), round(z, 5))
        if key not in seen:
            seen[key] = len(pts)
            a = 2 * pi * (t % (BL * SEG)) / (BL * SEG)
            pts.append((TX + r * cos(a), TY + r * sin(a), z))
        return seen[key]
    g = .10                                                    # in steps of the circle
    for k in range(k0, k1):
        z0, z1 = k * CH, (k + 1) * CH
        for b in range(BL):
            t0 = b * SEG + (SEG // 2) * (k % 2)
            out = .055 + random.uniform(-.018, .022)
            ts = [t0 + i for i in range(SEG + 1)]
            inner_t = [t0 + g] + ts[1:-1] + [t0 + SEG - g]
            zz0, zz1 = z0 + .022, z1 - .022
            loopA = [P(girth(z0), t, z0) for t in ts] + [P(girth(z1), t, z1) for t in reversed(ts)]
            loopB = [P(girth(zz0), t, zz0) for t in inner_t] + [P(girth(zz1), t, zz1) for t in reversed(inner_t)]
            top_t = [t0 + g * 1.5] + ts[1:-1] + [t0 + SEG - g * 1.5]
            wob = [random.uniform(-.010, .014) for _ in range(SEG + 1)]
            loopC = [P(girth(zz0) + out + w, t, zz0 + .025) for t, w in zip(top_t, wob)] + [P(girth(zz1) + out - w, t, zz1 - .025) for t, w in reversed(list(zip(top_t, wob)))]
            m = len(loopA)
            for A, B in ((loopA, loopB), (loopB, loopC)):
                faces.extend((A[i], A[(i + 1) % m], B[(i + 1) % m], B[i]) for i in range(m))
            faces.extend((loopC[i], loopC[i + 1], loopC[m - 2 - i], loopC[m - 1 - i]) for i in range(SEG))
    for k in (k0, k1):                                         # closed above and below
        ring_ = [P(girth(k * CH), t, k * CH) for t in range(BL * SEG)]
        faces.append(tuple(ring_))
    o = shape(name, pts, faces, stone)
    def colour(p, n):
        q = math.hypot(p.x - TX, p.y - TY) - girth(p.z)
        a = math.atan2(p.y - TY, p.x - TX)
        t = .5 + .7 * noise.noise((a * 5, p.z * .35, 2)) + .4 * noise.noise((a * 14, p.z * 2.5, 6))
        c = mix((.285, .275, .25), (.175, .165, .14), t - .2)
        drip = noise.noise((a * 11, 3, 0))
        if drip > .12 and p.z > TOP - 5.5 * (drip + .35):
            c = mix(c, (.13, .065, .028), .7 * (p.z - TOP + 5.5 * (drip + .35)) / 5)
        if p.z < 2.5:
            c = mix(c, (.055, .068, .038), (2.5 - p.z) / 2.6 * (.5 + noise.noise((a * 6, p.z, 1))))
        return mix(c, (.055, .050, .042), .9) if q < .02 else c
    return paint(o, stone, colour)
cuts = [0, 6, 12, 18, 24, 30]
for i, (a, b) in enumerate(zip(cuts, cuts[1:])):
    drum("Tower drum %d" % (i + 1), a, b)
lathe("Tower foot", (TX, TY, -.35), [(0, 0), (4.55, 0), (4.55, .75), (4.45, .87), (4.25, .95), (4.12, 1.15), (3.9, 1.25), (0, 1.25)], trim_stone, sides=80)

# ---- door and windows
def opening(name, a, z, w, h, door=False, lit=False):
    r, lean = girth(z) + .06, math.degrees(math.atan((girth(z - .8) - girth(z + .8)) / 1.6))
    d = .46
    sur = [box("s", (-(w / 2 + .15), 0, 0), (.30, d, h), trim_stone, bevel=.03), box("s", (w / 2 + .15, 0, 0), (.30, d, h), trim_stone, bevel=.03),
           box("s", (0, -.03, h / 2 + .17), (w + .95, d + .10, .34), trim_stone, bevel=.04)]
    if not door:
        sur.append(box("s", (0, -.06, -h / 2 - .11), (w + .85, d + .18, .22), trim_stone, bevel=.04))
    put(join(name + " surround", sur), a, r, z, -lean)
    if door:
        leaf = [box("dl", (-w / 2 + w / 5 * (i + .5), -.04, 0), (w / 5 - .02, .12, h), door_red, bevel=.015) for i in range(5)]
        leaf += [box("dh", (0, -.115, zz), (w * .92, .03, .09), iron_black, bevel=.01) for zz in (-h * .3, h * .3)] + [ball("dk", (w * .34, -.16, 0), .06, brass, sides=16)]
        put(join(name, leaf), a, r, z, -lean)
        steps = [box("st", (0, -.55 - .34 * i, -h / 2 - .10 - .20 * i), (w + 1.1 + .5 * i, 1.1, .22), trim_stone, bevel=.03) for i in range(4)]
        put(join("Door steps", steps), a, r, z)
    else:
        put(box(name + " pane", (0, -.02, 0), (w + .04, .06, h + .04), window_light if lit else dark_pane), a, r, z, -lean)
        put(join(name + " bars", [box("wb", (0, -.07, 0), (.05, .05, h), lime, bevel=.01)] + [box("wb", (0, -.07, h * k), (w, .05, .05), lime, bevel=.01) for k in (-.17, .17)] + [box("wb", (s * w / 2, -.07, 0), (.07, .06, h), lime, bevel=.01) for s in (-1, 1)] + [box("wb", (0, -.07, s * h / 2), (w + .06, .06, .07), lime, bevel=.01) for s in (-1, 1)]), a, r, z, -lean)
opening("Tower door", 262, 2.02, 1.15, 2.2, door=True)
for i, (a, z, lit) in enumerate(((284, 6.2, True), (330, 9.2, False), (256, 11.7, True), (75, 5.2, False), (110, 9.8, True), (180, 7.6, False))):
    opening("Window %d" % (i + 1), a, z, .72, 1.25, lit=lit)

# ---- the gallery
G = TOP
lathe("Cornice", (TX, TY, G - .75), [(0, 0), (2.80, 0), (2.92, .10), (2.92, .22), (3.02, .32), (3.30, .55), (3.38, .72), (3.38, .75), (0, .75)], trim_stone, sides=96)
corb = slab("cb", [(0, -.95), (.18, -.90), (.30, -.62), (.62, -.42), (.95, -.22), (1.02, 0), (0, 0)], .30, trim_stone, axis="-Y", bevel=.03)
bpy.context.view_layer.update()
corb.matrix_world = Matrix.Translation((TX + 2.72, TY, G)) @ corb.matrix_world
join("Corbels", around(corb, 18, (TX, TY, 0)))
D = 3.95
lathe("Gallery deck", (TX, TY, G), [(0, 0), (D - .12, 0), (D, .06), (D, .26), (D - .06, .32), (D - .20, .36), (0, .36)], trim_stone, sides=96)
rails = []
for z, r in ((.95, .030), (1.42, .045), (.52, .026)):
    rails.append(ring("gr", (TX, TY, G + z), D - .22, r, iron_black, sides=108, around=8))
join("Gallery rails", rails)
post = lathe("po", (TX + D - .22, TY, G + .34), [(0, 0), (.10, 0), (.10, .04), (.045, .07), (.038, 1.08), (.065, 1.12), (.065, 1.16), (.03, 1.19), (.075, 1.24), (.075, 1.29), (.03, 1.34), (0, 1.35)], iron_black, sides=14)
join("Gallery posts", around(post, 18, (TX, TY, 0)))
bal = cylinder("bl", (TX + D - .22, TY, G + .92), .016, .98, iron_black, sides=6)
allb = around(bal, 90, (TX, TY, 0))
join("Balusters", [b for i, b in enumerate(allb) if i % 5] + [allb[0]])

# ---- the lantern
L, LR, S12 = G + .36, 2.02, 12
poly = lambda r, i, z: (TX + r * cos(2 * pi * i / S12), TY + r * sin(2 * pi * i / S12), z)
lathe("Lantern wall", (TX, TY, L), [(0, 0), (LR + .10, 0), (LR + .10, .14), (LR + .02, .18), (LR + .02, .92), (LR + .12, .98), (LR + .12, 1.10), (0, 1.10)], lime, sides=12)
vent = cylinder("lv", (TX + LR * cos(rad(15)) + .03, TY + LR * sin(rad(15)), L + .55), .15, .07, brass, axis="X", bevel=.02, sides=24)
vent.location = (TX + (LR * cos(rad(15)) + .02), TY, L + .55)
bpy.context.view_layer.update()
vent.matrix_world = Matrix.Translation((TX, TY, 0)) @ Matrix.Rotation(rad(15), 4, "Z") @ Matrix.Translation((-TX, -TY, 0)) @ vent.matrix_world
join("Lantern vents", around(vent, 12, (TX, TY, 0)))
W0, W1 = L + 1.10, L + 4.10
bars = []
def beam(a, b, r, mat=iron_black, sides=8):
    a, b = Vector(a), Vector(b)
    o = cylinder("bm", (0, 0, 0), r, (b - a).length, mat, sides=sides)
    o.matrix_world = Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o
for i in range(S12):
    bars.append(beam(poly(LR, i, W0 - .02), poly(LR, i, W1 + .05), .055))
    for z, r in ((W0 + .03, .06), (W0 + 1.0, .030), (W0 + 2.0, .030), (W1, .06)):
        bars.append(beam(poly(LR, i, z), poly(LR, i + 1, z), r))
join("Lantern frame", bars)
panes = []
for i in range(0, S12, 2):
    p = [Vector(poly(LR * .985, i + f, z)) for f, z in ((.02, W0 + .06), (.98, W0 + .06), (.98, W1 - .04), (.02, W1 - .04))]
    a0, a1 = Vector(poly(LR * .985, i, 0)), Vector(poly(LR * .985, i + 1, 0))
    q = lambda f, z, d: (a0 + (a1 - a0) * f) * d + Vector((TX, TY, 0)) * (1 - d) + Vector((0, 0, z))
    c = [q(f, z, d) for d in (1.0, .985) for f, z in ((.02, W0 + .06), (.98, W0 + .06), (.98, W1 - .04), (.02, W1 - .04))]
    panes.append(shape("pn", c, [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], pane))
join("Lantern panes", panes)
dome = [(0, 0), (LR + .30, 0), (LR + .36, .06), (LR + .36, .14), (LR + .24, .22), (LR + .10, .26)] + [((LR + .06) * cos(rad(8 * i)) ** .85, .26 + 1.55 * sin(rad(8 * i))) for i in range(1, 11)] + [(.34, 1.82), (0, 1.84)]
lathe("Lantern roof", (TX, TY, W1), dome, roof_copper, sides=48)
join("Roof ribs", [pipe("rr", [(TX + (r + .012) * cos(2 * pi * i / S12), TY + (r + .012) * sin(2 * pi * i / S12), W1 + z) for r, z in dome[4:-2]], .040, roof_copper, smooth=False, around=8) for i in range(S12)] + [ball("rb", (TX + (LR + .36) * cos(2 * pi * i / S12), TY + (LR + .36) * sin(2 * pi * i / S12), W1 + .16), .075, roof_copper, sides=14) for i in range(S12)])
lathe("Roof vent", (TX, TY, W1 + 1.78), [(0, 0), (.36, 0), (.36, .06), (.27, .10), (.27, .48), (.44, .54), (.44, .60), (.30, .72), (.12, .86), (0, .88)], roof_copper, sides=40)
join("Vent louvres", [ring("vr", (TX, TY, W1 + 2.06 + .11 * k), .275, .018, black, sides=40, around=6) for k in range(3)])
join("Weather vane", [cylinder("wv", (TX, TY, W1 + 3.35), .028, 1.5, iron_black, sides=12), ball("wb", (TX, TY, W1 + 2.75), .13, brass, sides=20), slab("wa", [(-.62, -.05), (.30, -.05), (.30, -.15), (.66, 0), (.30, .15), (.30, .05), (-.40, .05), (-.62, .22)], .03, brass, at=(TX, TY, W1 + 3.72)), ball("wt", (TX, TY, W1 + 4.12), .055, brass, sides=14)]
     + [beam((TX - dx * .34, TY - dy * .34, W1 + 3.2), (TX + dx * .34, TY + dy * .34, W1 + 3.2), .016, brass) for dx, dy in ((1, 0), (0, 1))])

# ---- the lens on its pedestal
F = W0 + 1.32                                                  # height of the flame
def prism_rows(levels, up):
    """A stack of prisms with gaps between them: a saw-tooth outside, a smooth inside."""
    out = []
    for r0, z0, r1, z1 in levels:
        zz0, zz1 = (F + z0, F + z1)
        out.append(lathe("pr", (TX, TY, 0), [(r0 - .15, zz0), (r0, zz0), (r1 + .055, zz1 - .035 * up), (r1 - .10, zz1), (r0 - .15, zz0)] if up > 0 else [(r1 - .15, zz1), (r1, zz1), (r0 + .055, zz0 + .035), (r0 - .10, zz0), (r1 - .15, zz1)], lens_glass, sides=64))
    return out
RL = .92
upper = [(RL * cos(rad(4.6 * i)) ** .8, .56 + .128 * i, RL * cos(rad(4.6 * (i + 1))) ** .8, .56 + .128 * i + .112) for i in range(11)]
lower = [(RL * cos(rad(6.5 * (i + 1))) ** .8, -.56 - .128 * i - .112, RL * cos(rad(6.5 * i)) ** .8, -.56 - .128 * i) for i in range(5)]
join("Upper prisms", prism_rows(upper, 1))
join("Lower prisms", [lathe("pr", (TX, TY, 0), [(r0 - .13, F + z0), (r0 + .01, F + z0), (r1 + .05, F + z1), (r1 - .13, F + z1), (r0 - .13, F + z0)], lens_glass, sides=64) for r0, z0, r1, z1 in lower])
for k in range(4):
    a = 45 + 90 * k + 45
    disc = [lathe("be", (0, 0, 0), [(0, .0), (.15, 0), (.15, .03), (.11, .07), (.06, .092), (0, .10)], lens_glass, sides=48)]
    for i in range(5):
        r = .165 + .078 * i
        disc.append(lathe("rg", (0, 0, 0), [(r, 0), (r + .068, 0), (r + .068, .015), (r + .008, .062), (r, .058), (r, 0)], lens_glass, sides=64))
    disc = join("Bullseye %d" % (k + 1), disc)
    for v in disc.data.vertices:                               # bent round the lamp
        x, y, z = v.co
        t = x / RL
        v.co = ((RL * .97 + z) * cos(t), (RL * .97 + z) * sin(t), y)
    disc.matrix_world = Matrix.Translation((TX, TY, F)) @ Matrix.Rotation(rad(a), 4, "Z")
frame = [ring("lf", (TX, TY, F + z), r, .028, brass, sides=64, around=8) for z, r in ((.555, RL + .03), (-.555, RL + .03), (1.98, .50), (-1.21, .80))]
for i in range(4):
    a = rad(90 * i + 45)
    prof = [(.80, -1.21)] + [(q[0] + .05, q[1]) for q in reversed(lower)] + [(RL + .05, -.5), (RL + .05, .5)] + [(q[0] + .05, q[1]) for q in upper] + [(.50, 1.98)]
    frame.append(pipe("lu", [(TX + r * cos(a), TY + r * sin(a), F + z) for r, z in prof], .026, brass, smooth=False, around=8))
frame.append(lathe("lc", (TX, TY, F + 1.96), [(0, 0), (.52, 0), (.52, .05), (.30, .10), (.12, .16), (0, .17)], brass, sides=40))
join("Lens frame", frame)
lathe("Lamp burner", (TX, TY, 0), [(0, F - 1.2), (.10, F - 1.2), (.10, F - .40), (.20, F - .34), (.20, F - .20), (.13, F - .15), (0, F - .15)], brass, sides=32)
lathe("Flame", (TX, TY, F - .15), [(0, 0), (.10, .02), (.16, .14), (.14, .30), (.07, .46), (0, .58)], flame, sides=32)
lathe("Lens pedestal", (TX, TY, W0 - .02), [(0, 0), (.75, 0), (.75, .05), (.42, .09), (0, .09)], iron_black, sides=48)
lathe("Lens float", (TX, TY, F - 1.36), [(0, 0), (.92, 0), (.96, .03), (.96, .10), (.88, .13), (0, .13)], iron_black, sides=64)

# ---- the keeper's cottage
HX, HY, HW, HD, HH = 5.0, .5, 5.6, 3.9, 2.55
box("Cottage plinth", (HX, HY, -.10), (HW + .3, HD + .3, .75), trim_stone, bevel=.05)
gable = slab("Cottage walls", [(-HD / 2, 0), (HD / 2, 0), (HD / 2, HH), (0, HH + 1.95), (-HD / 2, HH)], HW, lime, axis="Z", bevel=.03)
gable.matrix_world = Matrix.Translation((HX, HY, .25)) @ Matrix(((0, 0, 1), (1, 0, 0), (0, 1, 0))).to_4x4()
slope = math.atan2(1.95, HD / 2)
for s, word in ((-1, "front"), (1, "back")):
    L2 = math.hypot(HD / 2, 1.95) + .35
    tiles = []
    for r in range(9):
        f0 = r / 9
        for c in range(14):
            w = (HW + .5) / 14
            u = -L2 / 2 + L2 * (f0 + .5 / 9)
            tiles.append(box("ti", (-(HW + .5) / 2 + w * (c + .5) + (w / 2 if r % 2 else 0) * (0 if c in (0, 13) else 1) * .5, u, .035 + .012 * random.random()), (w * .96, L2 / 9 * 1.10, .05), slate))
    for t in tiles:
        t.rotation_euler = (rad(3.2), 0, 0)
    under = box("un", (0, 0, -.03), (HW + .5, L2, .08), slate, bevel=.01)
    o = join("Cottage roof " + word, [under] + tiles)
    bpy.context.view_layer.update()
    mid = Vector((HX, HY + s * (HD / 4 + .09), .25 + HH + 1.95 / 2 + .02))
    m = Matrix.Rotation(slope, 4, "X")
    if s > 0:
        m = Matrix.Rotation(pi, 4, "Z") @ m
    o.matrix_world = Matrix.Translation(mid) @ m @ o.matrix_world
join("Ridge tiles", [cylinder("rt", (HX - (HW + .5) / 2 + (HW + .5) / 9 * (i + .5), HY, .25 + HH + 1.99), .13, (HW + .5) / 9 - .02, slate, axis="X", sides=16, bevel=.02) for i in range(9)])
for i, x in enumerate((HX - 1.9, HX + 1.9)):
    join("Chimney %d" % (i + 1), [box("ch", (x, HY, .25 + HH + 2.15), (.75, .75, 1.5), lime, bevel=.03), box("cc", (x, HY, .25 + HH + 2.95), (.95, .95, .16), trim_stone, bevel=.03)] + [cylinder("cp", (x + dx, HY, .25 + HH + 3.22), .13, .42, trim_stone, top=.10, sides=20, bevel=.015) for dx in (-.18, .18)])
def cottage_window(name, x, y, z, w, h, s, lit):
    parts = [box("cw", (x, y + s * .02, z), (w, .06, h), window_light if lit else dark_pane)]
    parts += [box("cf", (x + dx, y + s * .06, z + dz), sz, white, bevel=.012) for dx, dz, sz in ((-w / 2, 0, (.09, .12, h + .1)), (w / 2, 0, (.09, .12, h + .1)), (0, h / 2, (w + .1, .12, .09)), (0, 0, (w, .09, .05)), (0, 0, (.05, .09, h)))] + [box("cs", (x, y + s * .10, z - h / 2 - .05), (w + .35, .26, .12), trim_stone, bevel=.02)]
    return join(name, parts)
for n, (dx, s, lit) in enumerate(((-1.75, -1, True), (1.75, -1, True), (-1.5, 1, False), (1.5, 1, True))):
    cottage_window("Cottage window %d" % (n + 1), HX + dx, HY + s * HD / 2, 1.70, .95, 1.10, s, lit)
join("Cottage door", [box("cd", (HX, HY - HD / 2 - .03, 1.32), (.98, .12, 2.05), door_red, bevel=.02), box("ct", (HX, HY - HD / 2 - .05, 2.42), (1.30, .20, .16), trim_stone, bevel=.02), ball("ck", (HX + .34, HY - HD / 2 - .13, 1.28), .05, brass, sides=14)] + [box("cj", (HX + dx, HY - HD / 2 - .05, 1.32), (.14, .20, 2.05), trim_stone, bevel=.02) for dx in (-.58, .58)] + [box("cst", (HX, HY - HD / 2 - .45, .10), (1.5, .75, .28), trim_stone, bevel=.03)])
join("Water butt", [lathe("wb", (HX + 2.35, HY - HD / 2 - .55, .02), [(0, 0), (.33, 0), (.40, .30), (.41, .55), (.34, .95), (.30, .95), (.30, .85), (0, .85)], wood, sides=28)] + [ring("wh", (HX + 2.35, HY - HD / 2 - .55, z), r, .022, iron, sides=32, around=6) for z, r in ((.22, .385), (.77, .385))])
wall = []                                                      # a low wall at the seaward edge
for i in range(46):
    t = i / 45
    x = -1.6 + 9.6 * t
    y = -4.15 + .75 * (2 * t - 1) ** 2 + .15 * noise.noise((x, 0, 0))
    wall.append(box("dw", (x, y, ground(x, y) + .22 + .04 * random.random()), (.215, .42 + .08 * random.random(), .75 + .14 * random.random()), trim_stone, bevel=.04))
join("Garden wall", wall)
finish("lighthouse")
