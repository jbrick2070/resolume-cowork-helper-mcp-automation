"""A three-axis communications satellite of about 1980: gold-foil body 2.0 x 1.8 x 2.4 m, two 1.9 m reflectors facing
the Earth (the front), two solar wings of three panels each on the north-south line, 12 m from tip to tip; 1 unit = 1 m.
With the wings left and right the dishes stand one above the other. Each has its feed at the end of a hooked waveguide."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise
import random
random.seed(4)

foil = material("crinkled foil", (.72, .40, .085), 1, .24)
foil2 = material("tape", (.50, .27, .06), 1, .38)
cells = [material("solar cell %d" % i, c, .35, .16) for i, c in enumerate([(.010, .020, .085), (.014, .030, .115), (.008, .014, .062)])]
silver = material("cell grid", (.42, .44, .47), .9, .35)
carbon = material("carbon", (.022, .023, .026), .2, .42)
kapton = material("kapton", (.21, .075, .012), .2, .45)
dish_white = material("dish white", (.27, .27, .26), 0, .42)
mirror = material("mirror tiles", (.72, .75, .80), 1, .07)
niobium = material("nozzle", (.13, .11, .12), .95, .30)
lens = material("lens", (.02, .03, .06), 0, .06)
rad = math.radians


def loft(name, rows, mat, bevel=0.0):
    n, pts, faces = len(rows[0]), [p for r in rows for p in r], []
    for a in range(len(rows) - 1):
        faces += [(a * n + i, a * n + (i + 1) % n, a * n + n + (i + 1) % n, a * n + n + i) for i in range(n)]
    faces += [tuple(range(n)), tuple(range(len(pts) - n, len(pts)))]
    return shape(name, pts, faces, mat, bevel=bevel)


def rod(name, a, b, r, mat, sides=12):
    a, b = Vector(a), Vector(b)
    o = cylinder(name, (0, 0, 0), r, (b - a).length, mat, sides=sides)
    o.matrix_world = Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


def aim(o, at, way):
    """Puts a part that was built along Z at a place, looking some way."""
    o.matrix_world = Matrix.Translation(at) @ Vector(way).to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


# ---- the body: six crinkled blankets, sewn along the edges, over a box
BX, BY, BZ = 1.0, .9, 1.2
def crinkle(name, size, n, seed, mat=foil, deep=.030, thick=.02, seams=((0,), (0,))):
    """A blanket in the XY plane, face up, creased as foil is."""
    w, h = size
    nx, ny = n
    pts = []
    for z in (1, 0):
        for j in range(ny + 1):
            for i in range(nx + 1):
                x, y = w * (i / nx - .5), h * (j / ny - .5)
                q = 0
                if z:
                    v = Vector((x * 2.3, y * 2.3, seed))
                    v += Vector((noise.noise(v * 1.3), noise.noise(v * 1.3 + Vector((7, 1, 3))), 0)) * .5
                    d1, d2 = noise.voronoi(v * 1.25)[0], noise.voronoi(v * 2.6 + Vector((3, 3, 3)))[0]
                    q = .15 + 1.25 * min(d1[1] - d1[0], .6) + .62 * min(d2[1] - d2[0], .6) + .35 * noise.noise(v * 1.4) + .10 * noise.noise(v * 9)
                    e = min(w / 2 - abs(x), h / 2 - abs(y), *[abs(x - s) for s in seams[0] if s is not None], *[abs(y - s) for s in seams[1] if s is not None])
                    q = max(0, q) * deep * min(1, e / .16)
                pts.append((x, y, q if z else -thick))
    k, m, faces = (nx + 1) * (ny + 1), nx + 1, []
    for j in range(ny):
        for i in range(nx):
            a = j * m + i
            faces += [(a, a + 1, a + m + 1, a + m), (k + a, k + a + m, k + a + m + 1, k + a + 1)]
    rim = list(range(nx)) + [nx + m * j for j in range(ny)] + [ny * m + i for i in range(nx, 0, -1)] + [j * m for j in range(ny, 0, -1)]
    faces += [(a, k + a, k + b, b) for a, b in zip(rim, rim[1:] + rim[:1])]
    return shape(name, pts, faces, mat)
box("Body frame", (0, 0, 0), (2 * BX - .05, 2 * BY - .05, 2 * BZ - .05), carbon, bevel=.02)
sides = [("Front blanket", (2 * BX, 2 * BZ), (44, 52), (90, 0, 0), (0, -BY, 0), ((0,), (-.4, .4))), ("Back blanket", (2 * BX, 2 * BZ), (44, 52), (90, 0, 180), (0, BY, 0), ((0,), (-.4, .4))),
         ("Left blanket", (2 * BY, 2 * BZ), (40, 52), (90, 0, 90), (BX, 0, 0), ((None,), (-.4, .4))), ("Right blanket", (2 * BY, 2 * BZ), (40, 52), (90, 0, -90), (-BX, 0, 0), ((None,), (-.4, .4))),
         ("Top blanket", (2 * BX, 2 * BY), (44, 40), (0, 0, 0), (0, 0, BZ), ((0,), (None,))), ("Bottom blanket", (2 * BX, 2 * BY), (44, 40), (180, 0, 0), (0, 0, -BZ), ((0,), (None,)))]
for i, (name, size, n, tilt, at, seams) in enumerate(sides):
    o = crinkle(name, size, n, i * 9.7, seams=seams)
    turn(o, *tilt)
    o.location = at
tapes = []
for x in (-1, 1):
    for y in (-1, 1):
        tapes.append(box("tp", (x * BX, y * BY, 0), (.07, .07, 2 * BZ + .05), foil2, bevel=.016))
    for z in (-1, 1):
        tapes.append(box("tp", (x * BX, 0, z * BZ), (.07, 2 * BY, .07), foil2, bevel=.016))
for y in (-1, 1):
    for z in (-1, 1):
        tapes.append(box("tp", (0, y * BY, z * BZ), (2 * BX, .07, .07), foil2, bevel=.016))
join("Edge tapes", tapes)
pins = []
for y in (-1, 1):
    for x in (-.9, -.45, 0, .45, .9):
        for z in (-1.08, -.4, .4, 1.08):
            pins.append(cylinder("pin", (x, y * (BY + .006), z), .020, .016, silver, axis="Y", sides=10))
join("Blanket buttons", pins)

# mirror radiators on the two wing sides, tiled
for s, word in ((1, "left"), (-1, "right")):
    tiles = [box("mt", (s * (BX + .035), -.52 + .149 * i, z0 + .149 * j), (.030, .138, .138), mirror) for z0 in (.52, -1.05) for i in range(8) for j in range(4)]
    tiles += [box("mf", (s * (BX + .022), 0, z), (.03, 1.24, .64), silver, bevel=.008) for z in (.745, -.825)]
    join("Mirror radiator " + word, tiles)

# ---- the Earth side: deck with horns, sensors, a helix
join("Earth deck", [box("ed", (0, -BY - .04, 0), (1.30, .05, .74), dish_white, bevel=.02)] + [cylinder("edb", (x, -BY - .07, z), .022, .02, steel, axis="Y", sides=8) for x in (-.6, -.2, .2, .6) for z in (-.32, .32)])
def horn(name, at, r, l, mat=silver):
    lathe(name, at, [(0, -.0), (r * .34, 0), (r * .34, l * .35), (r, l), (r * 1.08, l), (r * 1.08, l + .02), (r * .94, l + .02), (r * .28, l * .38), (0, l * .38)], mat, axis="-Y", sides=40)
horn("Horn large", (-.38, -BY - .06, .08), .19, .48)
horn("Horn small upper", (-.02, -BY - .06, .20), .10, .34, brass)
horn("Horn small lower", (-.02, -BY - .06, -.10), .10, .34, brass)
join("Helix aerial", [cylinder("hp", (.42, -BY - .08, .02), .20, .02, silver, axis="Y", sides=40, bevel=.004), cylinder("hm", (.42, -BY - .45, .02), .014, .74, dish_white, axis="Y", sides=10),
     pipe("hx", [(.42 + .10 * math.cos(rad(30 * i)), -BY - .11 - .66 * i / 96, .02 + .10 * math.sin(rad(30 * i))) for i in range(97)], .010, copper, smooth=False, around=6)])
join("Earth sensors", [box("es", (x, -BY - .12, -.27), (.17, .14, .13), black, bevel=.015) for x in (-.46, .20)] + [cylinder("el", (x, -BY - .20, -.27), .042, .03, lens, axis="-Y", sides=24, bevel=.008) for x in (-.46, .20)])

# ---- the dishes
def dish(word, s):
    R, F = .95, .78
    para = lambda r: r * r / (4 * F)
    parts = []
    bowl = lathe("Dish " + word, (0, 0, 0), [(R * i / 14, para(R * i / 14)) for i in range(15)] + [(R + .022, para(R) + .008), (R + .018, para(R) - .020)] + [(R * i / 14, para(R * i / 14) - .028) for i in range(13, -1, -1)], dish_white, sides=96)
    ribs = []
    for i in range(12):
        a = 2 * math.pi * i / 12
        r0, r1 = .20, .92
        n = 7
        line = [(r0 + (r1 - r0) * k / n) for k in range(n + 1)]
        outline = [(r, para(r) - .024) for r in line] + [(r, para(r) - .028 - .085 * (1 - .8 * (r - r0) / (r1 - r0))) for r in reversed(line)]
        rib = shape("rib", [(x, y, z) for y in (-.010, .010) for x, z in outline], [tuple(range(16)), tuple(range(16, 32))] + [(k, (k + 1) % 16, 16 + (k + 1) % 16, 16 + k) for k in range(16)], carbon)
        rib.rotation_euler = (0, 0, a)
        ribs.append(rib)
    ribs.append(ring("rr", (0, 0, para(.58) - .055), .58, .018, carbon, sides=64, around=8))
    ribs = join("Dish ribs " + word, ribs)
    hub = lathe("Dish hub " + word, (0, 0, 0), [(0, -.24), (.13, -.24), (.13, -.17), (.22, -.12), (.22, -.028), (0, -.028)], silver, sides=48)
    legs = join("Feed legs " + word, [rod("fl", (.70 * math.cos(a), .70 * math.sin(a), para(.70)), (.07 * math.cos(a), .07 * math.sin(a), F + .02), .012, carbon, 10) for a in (rad(90), rad(210), rad(330))])
    guide = pipe("Waveguide " + word, [(.16, 0, para(.16) - .02), (.16, 0, .45), (.16, 0, .80), (.15, 0, .93), (.08, 0, .99), (0, 0, .96), (0, 0, .88)], .022, brass, around=10)
    feed = lathe("Feed horn " + word, (0, 0, F - .06), [(0, .16), (.035, .16), (.035, .08), (.085, .0), (.095, .0), (.095, .02), (.05, .10), (.05, .18), (0, .18)], brass, sides=32)
    collar = ring("Feed collar " + word, (0, 0, F + .03), .075, .014, carbon, sides=32, around=8)
    M = Matrix.Translation((0, -.62, s * 1.98)) @ Vector((0, -1, -s * .16)).to_track_quat("Z", "Y").to_matrix().to_4x4()
    bpy.context.view_layer.update()
    for o in (bowl, ribs, hub, legs, guide, feed, collar):
        o.matrix_world = M @ o.matrix_world
    back = M @ Vector((0, 0, -.22))
    join("Dish arm " + word, [rod("a%d" % x, (x * .42, -.55, s * BZ), back + Vector((x * .06, .02, 0)), .032, silver, 16) for x in (-1, 1)] + [rod("a3", (0, .30, s * BZ), back + Vector((0, .02, 0)), .028, silver, 16), box("ab", (0, -.55, s * (BZ + .03)), (1.0, .12, .06), silver, bevel=.012), cylinder("ag", back, .075, .30, steel, axis="X", bevel=.012, sides=32), box("af", (0, .30, s * (BZ + .03)), (.16, .14, .06), silver, bevel=.012)])
dish("upper", 1)
dish("lower", -1)

# ---- the wings: drive, yoke, three panels each; cells of three blues in a silver grid
PW, PH, GAPX = 1.34, 2.05, .05
def panel(name, x0, s):
    nx, nz = 9, 14
    cw, ch, g, y0, y1 = (PW - .06) / nx, (PH - .06) / nz, .010, -.016, -.022
    pts, faces, kind = [], [], []
    def quad(a, b, c, d, k):
        n = len(pts)
        pts.extend((a, b, c, d))
        faces.append((n, n + 1, n + 2, n + 3))
        kind.append(k)
    for i in range(nx):
        for j in range(nz):
            X0, X1, Z0, Z1 = .03 + i * cw, .03 + (i + 1) * cw, -PH / 2 + .03 + j * ch, -PH / 2 + .03 + (j + 1) * ch
            bar = g * (2.6 if j in (3, 7, 11) else 1)
            a, b, c, d = X0 + g / 2, X1 - g / 2, Z0 + bar / 2, Z1 - g / 2
            blue = random.choice((0, 0, 1, 1, 2))
            quad((a, y1, c), (b, y1, c), (b, y1, d), (a, y1, d), blue)
            for p, q in (((a, c), (b, c)), ((b, c), (b, d)), ((b, d), (a, d)), ((a, d), (a, c))):
                quad((p[0], y0, p[1]), (q[0], y0, q[1]), (q[0], y1, q[1]), (p[0], y1, p[1]), 3)
            for lo, hi in (((X0, Z0), (X1, c)), ((X0, d), (X1, Z1)), ((X0, c), (a, d)), ((b, c), (X1, d))):
                quad((lo[0], y0, lo[1]), (hi[0], y0, lo[1]), (hi[0], y0, hi[1]), (lo[0], y0, hi[1]), 3)
    m = bpy.data.meshes.new(name)
    m.from_pydata(pts, [], faces)
    for k in cells + [silver]:
        m.materials.append(k)
    for p, k in zip(m.polygons, kind):
        p.material_index = k
    sheet = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(sheet)
    b = bmesh.new()
    b.from_mesh(m)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5)
    b.to_mesh(m)
    b.free()
    sheet.matrix_world = Matrix.Translation((x0 if s > 0 else x0 - PW, 0, 0))
    mid = x0 + s * PW / 2
    strings = [box("sb", (mid - PW / 2 + .03 + i * cw, -.030, 0), (.016, .026, PH - .05), silver, bevel=.003) for i in (3, 6)] + [box("sb", (mid, -.030, -PH / 2 + .03 + j * ch), (PW - .05, .024, .016), silver, bevel=.003) for j in (3, 7, 11)]
    board = box(name + " board", (mid, 0, 0), (PW, .030, PH), silver, bevel=.006)
    back = [box("bk", (mid, .020, 0), (PW - .07, .012, PH - .07), kapton)]
    back += [box("bs", (mid + s * (-PW / 2 + PW * k / 4), .034, 0), (.030, .030, PH - .03), carbon, bevel=.006) for k in (.08, 1, 2, 3, 3.92)] + [box("bh", (mid, .034, z), (PW - .03, .028, .030), carbon, bevel=.006) for z in (-.66, 0, .66)]
    back.append(pipe("bw", [(mid - s * PW * .47, .045, .20), (mid - s * .2, .05, .24), (mid + s * .2, .05, .20), (mid + s * PW * .47, .045, .22)], .012, copper, around=6))
    return [sheet, board, join(name + " strings", strings), join(name + " back", back)]
bpy.context.view_layer.update()
for s, word in ((1, "left"), (-1, "right")):
    lathe("Wing drive " + word, (s * (BX + .04), 0, 0), [(0, 0), (.24, 0), (.24, .05), (.20, .07), (.15, .07), (.15, .17), (.11, .19), (.11, .30), (0, .30)], silver, axis="X" if s > 0 else "-X", sides=48)
    x1, x2 = s * (BX + .30), s * (BX + 1.02)
    moving = [join("Wing yoke " + word, [rod("y1", (x1, 0, 0), (x2, 0, .88), .030, carbon, 14), rod("y2", (x1, 0, 0), (x2, 0, -.88), .030, carbon, 14), rod("y3", (x2, 0, -.98), (x2, 0, .98), .030, carbon, 14), rod("y4", (s * (BX + .66), 0, .44), (s * (BX + .66), 0, -.44), .020, carbon, 12), ball("yb", (x1, 0, 0), .06, silver, sides=20)])]
    x = x2 + s * .06
    hinges = []
    for k in range(3):
        moving += panel("Solar panel %s %d" % (word, k + 1), x, s)
        hinges += [cylinder("hg", (x - s * .025, .0, z), .026, .11, steel, sides=14, bevel=.005) for z in (-.86, -.30, .30, .86)]
        x += s * (PW + GAPX)
    moving.append(join("Wing hinges " + word, hinges))
    moving.append(lamp_ := cylinder("Tip marker " + word, (x - s * (GAPX - .02), 0, 0), .018, .5, brass, sides=12, bevel=.004))
    bpy.context.view_layer.update()
    lean = Matrix.Rotation(rad(-24), 4, "X")
    for o in moving:
        o.matrix_world = lean @ o.matrix_world

# ---- behind: the big engine in its shield, the ring that held it on the rocket
lathe("Launch ring", (0, BY + .02, 0), [(.62, 0), (.70, 0), (.70, .03), (.66, .05), (.66, .13), (.70, .15), (.70, .18), (.62, .18), (.62, 0)], silver, axis="Y", sides=96)
lathe("Heat shield", (0, BY + .02, 0), [(0, 0), (.50, 0), (.44, .06), (.30, .09), (.16, .09), (0, .09)], foil2, axis="Y", sides=64)
lathe("Main engine", (0, BY + .06, 0), [(0, 0), (.13, 0), (.13, .12), (.08, .17), (.055, .21), (.09, .30), (.16, .44), (.215, .60), (.235, .70), (.222, .70), (.20, .60), (.145, .44), (.075, .30), (.04, .22), (0, .22)], niobium, axis="Y", sides=56)
join("Engine rings", [ring("er%d" % i, (0, BY + .06 + y, 0), r, .008, steel, axis="Y", sides=56, around=8) for i, (y, r) in enumerate(((.36, .128), (.50, .187), (.69, .235)))])
def jet(at, way):
    return aim(lathe("jet", (0, 0, 0), [(0, 0), (.030, 0), (.030, .05), (.014, .07), (.045, .16), (.052, .16), (.052, .165), (.038, .16), (.010, .075), (0, .075)], niobium, sides=20), at, way)
for i, (x, z) in enumerate(((1, 1), (-1, 1), (1, -1), (-1, -1))):
    at = Vector((x * (BX - .12), BY + .10, z * (BZ - .12)))
    join("Thruster block %d" % (i + 1), [box("tb", at, (.17, .20, .17), silver, bevel=.02), jet(at + Vector((x * .08, 0, 0)), (x, .15, 0)), jet(at + Vector((0, 0, z * .08)), (0, .15, z)), jet(at + Vector((0, .09, 0)), (0, 1, 0)), pipe("fp", [at + Vector((-x * .08, -.02, 0)), at + Vector((-x * .25, -.03, -z * .08)), at + Vector((-x * .34, -.03, -z * .40)), (x * .52, BY + .06, z * .42)], .012, steel, around=8)])
for i, (x, z, w) in enumerate(((.55, .15, "A"), (-.58, -.10, "B"))):
    join("Equipment box " + w, [box("eb", (x, BY + .08, z), (.34, .16, .26), carbon if i else dish_white, bevel=.02)] + [cylinder("ec", (x - .10 + .10 * k, BY + .17, z), .028, .05, brass, axis="Y", sides=16, bevel=.005) for k in range(3)])
join("Star trackers", [aim(lathe("st", (0, 0, 0), [(0, 0), (.07, 0), (.07, .12), (.055, .14), (.10, .32), (.11, .32), (.11, .33), (.095, .33), (.045, .15), (0, .15)], carbon, sides=32), (x, .52, BZ + .02), (x * .5, .35, 1)) for x in (-.55, .55)])
join("Rod aerials", [rod("ra", (x, .72, -BZ), (x * 1.25, .95, -BZ - .85), .010, steel, 8) for x in (-.6, .6)] + [cylinder("rb", (x, .72, -BZ - .02), .035, .08, silver, sides=16, bevel=.006) for x in (-.6, .6)])
pipe("Harness", [(-.9, -BY - .045, .95), (-.55, -BY - .05, .92), (-.50, -BY - .05, .62), (-.46, -BY - .06, .40)], .016, black, around=8)
pipe("Waveguide run upper", [(.16, -BY - .04, 1.18), (.16, -BY - .05, .80), (.10, -BY - .05, .60), (.10, -BY - .05, .38)], .024, brass, around=8)
pipe("Waveguide run lower", [(.16, -BY - .04, -1.18), (.16, -BY - .05, -.80), (.10, -BY - .05, -.60), (.10, -BY - .05, -.38)], .024, brass, around=8)
finish("satellite")
