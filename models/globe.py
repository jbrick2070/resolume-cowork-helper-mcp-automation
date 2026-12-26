"""A table globe: ball 30 cm across, axis tilted 23.4 degrees, half meridian and horizon ring of brass on a turned stand,
41 cm high. The coasts are rough outlines written here by hand in degrees; land stands a little above the sea.
Units are centimetres."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise

sea = material("sea", (.008, .042, .092), 0, .30)
grid_m = material("grid lines", (.16, .30, .36), 0, .5)
coast = material("coast line", (.060, .034, .012), 0, .55)
special = material("equator line", (.62, .38, .10), .8, .30)
ice = material("ice", (.40, .44, .46), 0, .55)
old_brass = material("old brass", (.62, .37, .11), 1, .22)
dark = material("engraving", (.045, .026, .010), .4, .5)
walnut = material("walnut", (.085, .034, .013), 0, .26)


def painted(name, rough):
    """A material that takes its colour from the corners of the mesh."""
    m = material(name, (1, 1, 1), 0, rough)
    n = m.node_tree.nodes.new("ShaderNodeVertexColor")
    n.layer_name = "Col"
    m.node_tree.links.new(n.outputs["Color"], next(b for b in m.node_tree.nodes if b.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


land_m = painted("land", .62)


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


def weld(o):
    """Cut sheets come with loose edges between face and side; joined up, their bevel works."""
    b = bmesh.new()
    b.from_mesh(o.data)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    b.to_mesh(o.data)
    b.free()
    return o


def baked(o):
    """Its place becomes part of its shape."""
    o.data.transform(o.matrix_basis)
    o.matrix_basis = Matrix()
    return o


# (longitude east, latitude north), round each coast
COASTS = {
    "North America": [(-168, 66), (-162, 70), (-156, 71), (-141, 70), (-128, 70), (-115, 68), (-108, 68), (-96, 68), (-94, 72), (-88, 69), (-82, 69), (-86, 66), (-94, 61), (-94, 58), (-88, 56.5), (-82, 55), (-82, 52), (-79, 51.5), (-79, 55), (-77, 58), (-78, 62), (-72, 62), (-69, 59),
                      (-65, 60), (-62, 56), (-56, 52.5), (-60, 50), (-66, 50), (-65, 47), (-60, 46), (-66, 43.5), (-70, 43.5), (-70, 41.5), (-74, 40.5), (-76, 37), (-76, 35), (-81, 31.5), (-80, 27), (-80.5, 25), (-82, 27), (-83.5, 30), (-89, 30), (-94, 29.5), (-97.3, 27.5), (-97.8, 22.5), (-95.5, 18.7), (-91, 18.6),
                      (-90, 21), (-87, 21.4), (-88, 17), (-84, 15.8), (-83.3, 11), (-80, 9.2), (-77.3, 8.6), (-78, 7.4), (-81, 7.5), (-85.5, 10), (-88, 13), (-94, 16), (-99, 16.6), (-105, 20), (-106, 23), (-112, 29), (-114.5, 31.5), (-111, 25), (-110, 23), (-112.5, 26), (-115, 30), (-117.3, 33), (-120.6, 34.6), (-124, 40), (-124, 47), (-128, 51),
                      (-133, 56), (-140, 60), (-148, 60.5), (-152, 59), (-158, 56.5), (-163, 55), (-157, 59), (-162, 60), (-165, 62), (-161, 64.5)],
    "South America": [(-77.3, 8.4), (-72, 12), (-68, 11), (-62, 10.6), (-57, 6), (-51, 4), (-50, 0), (-44, -2.6), (-39, -3.5), (-35, -6), (-35, -9), (-39, -13), (-39, -18), (-41, -22), (-48, -25.5), (-49, -29), (-53.5, -34), (-58, -34.5), (-57, -38), (-62, -39), (-65, -42), (-67.5, -46), (-66, -48), (-69, -51), (-68.5, -53), (-66, -55), (-71, -54.5),
                      (-75, -50), (-74, -43), (-73.5, -38), (-71.5, -32), (-70.3, -22), (-71, -17.8), (-76, -14), (-79, -8), (-81, -5), (-80, -2.5), (-80, 1), (-77.3, 4), (-78, 7.2)],
    "Africa": [(-6, 35.6), (0, 36), (10, 37.2), (11, 34), (15, 32.3), (20, 31), (22, 32.8), (29, 31), (32.5, 31.2), (34, 27), (37, 21.5), (39.5, 15.5), (43, 11.8), (51, 11.9), (48, 5), (42, -1.5), (39, -6), (40.6, -12), (39.5, -17), (35, -20.5), (35.3, -24), (32.7, -26.5), (31, -30), (26, -34), (19, -34.7), (17.5, -31), (15, -26), (12, -17.5), (13.5, -11),
               (12, -5), (9, -1), (9.5, 4), (5, 5.5), (2, 6.3), (-4, 5.2), (-8, 4.5), (-13, 8.5), (-17, 13), (-17, 21), (-13, 27.7), (-9.7, 31)],
    "Europe and Asia": [(-9, 43), (-9.3, 38.7), (-8.8, 37), (-5.6, 36), (-2, 36.8), (0, 39), (3, 42), (6, 43.2), (9, 44.3), (12, 42), (16, 38), (17, 40.4), (13, 45.3), (19, 42), (21, 37), (23, 37), (23.5, 40.3), (26.5, 40.5), (27, 37), (31, 36.4), (36, 36.5), (35, 32), (34.3, 31.2), (32.7, 29.8), (35, 28), (39, 21.5), (43, 13), (45, 12.8), (52, 16),
                        (57, 19), (59.5, 22.5), (56, 26), (51.5, 25.5), (48, 30), (51, 28), (57, 27), (62, 25), (67, 24.8), (70, 21), (73, 18), (74.5, 13.5), (77.5, 8.2), (80, 12), (80.3, 15.5), (86, 20), (90, 22), (92.5, 21), (94.5, 16), (97.5, 16.5), (98.5, 9), (101, 4), (104, 1.4), (103.5, 5), (100.3, 9.5), (100.5, 13.2), (105, 8.8), (109, 12), (107, 17.5), (108, 21.5), (114, 22.3),
                        (119, 25.5), (122, 30), (119.5, 35), (122, 37), (118.5, 38.8), (121.5, 40.7), (125, 39.5), (126.5, 34.8), (129.3, 35.8), (128, 39.5), (131, 43), (135.5, 44.5), (140.5, 49), (140, 53.5), (136, 54.5), (143, 59.3), (152, 59), (157, 61.5), (163, 62.2), (156, 57), (156.7, 51.2), (161, 55), (163, 59), (170, 60), (177, 62.3), (180, 65), (190, 66), (180, 69), (170, 69.7),
                        (160, 69.7), (150, 71.5), (140, 72.5), (129, 71.5), (113, 74), (104, 77.6), (90, 75.5), (80, 73), (72, 72.8), (68, 68.5), (55, 68.6), (44, 68.3), (44, 66), (38, 64.3), (34, 66.6), (41, 67), (33, 69.4), (26, 71), (18, 69.5), (13, 65.5), (6, 62), (5.5, 59), (8, 58), (11, 59), (13, 55.5), (16, 56.5), (18, 60), (17.5, 62), (22, 65.7), (25, 65), (21.5, 61), (28, 60), (23, 59),
                        (21, 55.5), (14, 54), (10.5, 54.5), (10, 57.5), (8.2, 56.5), (8.5, 53.8), (4, 52), (1.5, 50), (-4.7, 48.4), (-1.5, 46.5), (-1.7, 43.4)],
    "Australia": [(114, -22), (117, -20.7), (122, -18), (126, -14.2), (130, -12), (136.5, -12), (135.5, -15), (140.5, -17.5), (142.3, -10.9), (145.3, -15), (147, -19.3), (152.8, -25), (153.3, -30), (150, -37.5), (146, -39), (140, -38), (138, -34.5), (135.5, -34.8), (131, -31.5), (124, -33.5), (117.5, -35), (115, -34), (115.5, -30)],
    "Greenland": [(-73, 78), (-60, 82), (-33, 83.5), (-20, 81), (-20, 75), (-23, 71), (-32, 68), (-40, 65), (-43.5, 60), (-49, 62), (-53.5, 67), (-54, 71), (-60, 76)],
}
ISLES = [[(-5.5, 50.1), (1, 51), (1.5, 52.8), (-1.5, 55), (-2, 57.6), (-5, 58.5), (-6, 56.5), (-3, 54.5), (-4.8, 52.8), (-3, 51.4)], [(-10, 52), (-6.2, 52.3), (-6, 54.5), (-8, 55.2), (-10, 54)], [(-24, 65.5), (-16, 66.4), (-13.8, 65), (-18.5, 63.4), (-22.7, 64)],
         [(130, 31.3), (135.5, 33.6), (140.5, 35.5), (142, 39.5), (141, 41.4), (139.8, 39), (136.8, 37), (132.5, 35.3), (130, 33.5)], [(140, 42), (145.5, 43.4), (142, 45.4), (140.4, 43.3)], [(43.4, -22), (44.3, -17), (49.3, -12), (50.4, -15.7), (47.2, -25), (44, -25)],
         [(95.3, 5.5), (98, 4.2), (103.5, -1), (106, -5.7), (102, -4), (98.5, 1)], [(109, 1.5), (113, 3), (117, 7), (119, 5), (117.5, 1), (116, -4), (110.3, -2.8)], [(105.3, -6.6), (110.8, -6.4), (114.5, -7.8), (108, -7.8)], [(119, -3), (120, .8), (125, 1.4), (121.5, -.6), (123, -4.7), (120.4, -5.5)],
         [(131, -.8), (135, -3.2), (141, -2.6), (147.5, -6), (150.5, -10.4), (144, -7.7), (138, -8.3), (133, -4)], [(120, 16), (121, 18.5), (122.3, 18.4), (121.6, 14), (124, 12.6), (122, 13.4)], [(122, 7), (125.5, 9.6), (126.4, 7), (125.3, 5.7)], [(172.7, -34.5), (178.4, -37.8), (175.3, -41.5), (174, -39.2)],
         [(172.7, -40.6), (174.2, -41.7), (170.5, -46), (166.6, -46), (171, -42.5)], [(-85, 22), (-80, 23.1), (-74.3, 20.2), (-77.5, 19.9)], [(-74, 18.4), (-72.5, 19.9), (-68.5, 18.5), (-71, 17.8)], [(80, 9.5), (81.8, 7), (80.4, 6), (79.8, 8)], [(-59.3, 47.7), (-55.6, 51.5), (-53, 47)],
         [(-80, 73.5), (-72, 71), (-62, 66.5), (-66, 62.5), (-74, 64.6), (-78, 70)], [(-117, 73), (-105, 73), (-102, 69.5), (-114, 69.5)], [(-125, 72), (-120, 74.4), (-116, 72.6), (-122, 71.2)], [(-90, 77), (-86, 81), (-65, 82.8), (-78, 77)], [(12, 79.5), (25, 80.2), (17, 76.7)], [(52, 71), (57, 75.5), (68, 77), (57, 71)], [(144.8, -40.8), (148.2, -40.9), (147, -43.6)], [(142, 46.5), (143, 53.5), (144.6, 49)]]
SEAS = [[(28, 41.2), (31, 46.3), (35, 45.3), (39.5, 47), (37.5, 44.7), (41.6, 41.8), (36, 41.5), (31.5, 41.3)], [(47, 45), (51.5, 46.8), (53, 45), (50.7, 44.4), (54, 41), (53.8, 37), (49.5, 37.5), (49, 41)], [(58.5, 45.5), (61.5, 46.3), (60, 43.8)], [(-92, 46.7), (-88, 48.8), (-84.6, 46.6), (-87.8, 46.5)],
        [(-87.8, 42), (-87.8, 45), (-85, 45.8), (-86.4, 42)], [(-84.5, 45.8), (-80.3, 44.6), (-82.5, 43.2), (-83.6, 44)], [(31.8, -.6), (32.5, .3), (34, 0), (33.5, -2.4), (32, -2.5)]]
R = 15.0


def inside(p, poly):
    x, y = p
    hit = False
    for (x0, y0), (x1, y1) in zip(poly, poly[1:] + poly[:1]):
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
            hit = not hit
    return hit


def on_ball(lon, lat, r):
    a, b = math.radians(lon), math.radians(lat)
    return Vector((r * math.cos(b) * math.sin(a), -r * math.cos(b) * math.cos(a), r * math.sin(b)))


def colour(lon, lat, high):
    """Old school map: green lowland, ochre desert, brown mountains, white north."""
    p = on_ball(lon, lat, 1)
    n = noise.fractal(p * 3.2, 1, 2, 4)
    dry = math.exp(-((abs(lat) - 23) / 9.5) ** 2)
    if -100 < lon < -30 and lat < 12:
        dry *= .15 if lon > -68 else .8
    if 90 < lon < 150 and lat > 0:
        dry *= .15
    if 35 < lon < 110 and 35 < lat < 48:
        dry = max(dry, .75)
    green, sand, rock, snow = Vector((.060, .125, .035)), Vector((.36, .235, .085)), Vector((.17, .085, .032)), Vector((.42, .43, .42))
    c = green.lerp(sand, min(1, max(0, dry * 1.15 + .5 * n))).lerp(rock, min(1, high * 1.7))
    c = c.lerp(snow, min(1, max(0, (abs(lat) - 66 + 9 * n) / 9)))
    return c * (1 + .35 * noise.noise(p * 14))


RANGES = [([(-150, 62), (-128, 56), (-117, 48), (-108, 39), (-104, 28), (-98, 19), (-90, 15)], 5.0, 1.0), ([(-73, 9), (-77, 0), (-76, -10), (-68, -18), (-70, -32), (-72, -46)], 3.6, 1.25), ([(-83, 34), (-74, 43)], 3, .4), ([(-7, 32), (6, 35)], 2.6, .55), ([(6, 45), (14, 47)], 2.4, .8), ([(38, 9), (36, 0), (33, -9)], 4, .65),
          ([(44, 40), (52, 35), (62, 34), (72, 36), (80, 30.5), (90, 28.5), (98, 28)], 4.2, 1.4), ([(75, 41), (90, 47), (105, 52), (125, 57), (142, 66)], 4.5, .6), ([(59, 52), (61, 66)], 2.2, .5), ([(148, -36), (146, -20)], 2.6, .35), ([(9, 61), (17, 68)], 2.4, .55), ([(-45, 72), (-38, 76)], 9, .7), ([(135, -4), (146, -6)], 2.2, .8), ([(138, 36), (141, 40)], 1.4, .6)]


def height(lon, lat):
    h = 0
    for line, wide, tall in RANGES:
        for (x0, y0), (x1, y1) in zip(line, line[1:]):
            k = math.cos(math.radians(lat))
            ax, ay, bx, by = (lon - x0) * k, lat - y0, (x1 - x0) * k, y1 - y0
            t = min(1, max(0, (ax * bx + ay * by) / (bx * bx + by * by)))
            h = max(h, tall * math.exp(-((ax - bx * t) ** 2 + (ay - by * t) ** 2) / wide ** 2))
    p = on_ball(lon, lat, 1)
    return h * (.72 + .55 * noise.noise(p * 16)) + .10 * abs(noise.noise(p * 9))


def cap_cut(poly):
    """The outline with extra corners and a little ragged, so that long straight coasts look like coasts."""
    out = []
    for i, (p, q) in enumerate(zip(poly, poly[1:] + poly[:1])):
        n = max(1, int(math.hypot((q[0] - p[0]) * math.cos(math.radians(p[1])), q[1] - p[1]) / 1.6))
        for k in range(n):
            x, y = p[0] + (q[0] - p[0]) * k / n, p[1] + (q[1] - p[1]) * k / n
            w = .55 if 0 < k < n else 0
            out.append((x + w * noise.noise(Vector((x * .7, y * .7, 3))) / max(.3, math.cos(math.radians(y))), y + w * noise.noise(Vector((x * .7, y * .7, 9)))))
    return out


def plate(name, poly, cuts=()):
    """A piece of land: a flat map cut along a two-degree net, bent onto the ball, with an edge going down into the sea."""
    poly = cap_cut(poly)
    lakes = [cap_cut(c) for c in cuts]
    b = bmesh.new()
    loops = []
    for line in [poly] + lakes:
        vs = [b.verts.new((x, y, 0)) for x, y in line]
        loops += [b.edges.new((p, q)) for p, q in zip(vs, vs[1:] + vs[:1])]
    bmesh.ops.triangle_fill(b, use_beauty=True, use_dissolve=False, edges=loops)
    for f in list(b.faces):                                                                 # triangle_fill also fills the lakes on some shapes
        c = f.calc_center_median()
        if not inside((c.x, c.y), poly) or any(inside((c.x, c.y), l) for l in lakes):
            b.faces.remove(f)
    xs, ys = [p[0] for p in poly], [p[1] for p in poly]
    step = 1.7 if len(poly) > 60 else 1.2
    for axis, lo, hi in ((0, min(xs), max(xs)), (1, min(ys), max(ys))):
        k = math.floor(lo / step) * step
        while k < hi:
            co = Vector((k, 0, 0)) if axis == 0 else Vector((0, k, 0))
            no = Vector((1, 0, 0)) if axis == 0 else Vector((0, 1, 0))
            bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], dist=1e-5, plane_co=co, plane_no=no)
            k += step
    bmesh.ops.triangulate(b, faces=b.faces)
    bmesh.ops.delete(b, geom=[v for v in b.verts if not v.link_faces], context="VERTS")
    b.verts.index_update()
    rim = {v.index for e in b.edges if len(e.link_faces) == 1 for v in e.verts}
    flat = [(v.co.x, v.co.y) for v in b.verts]
    n = len(flat)
    pts, cols = [], []
    for i, (x, y) in enumerate(flat):
        h = 0 if i in rim else height(x, y)
        pts.append(on_ball(x, y, R + .33 + .32 * h))
        cols.append(colour(x, y, h) * (.55 if i in rim else 1))
    for x, y in flat:
        pts.append(on_ball(x, y, R - .12))
        cols.append(Vector((.05, .035, .015)))
    faces = []
    for f in b.faces:
        a = [v.index for v in f.verts]
        faces += [a, [n + i for i in reversed(a)]]
    for e in b.edges:
        if len(e.link_faces) == 1:
            p, q = (v.index for v in e.verts)
            faces.append((p, q, n + q, n + p))
    b.free()
    o = shape(name, pts, faces, land_m)
    layer = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for d, c in zip(layer.data, cols):
        d.color = (max(0, c.x), max(0, c.y), max(0, c.z), 1)
    lines = [pipe("coast", [on_ball(x, y, R + .30) for x, y in line], .085, coast, smooth=False, around=6, closed=True) for line in [poly] + lakes]
    return whole(join(name, [o] + lines))


ball("Sea", (0, 0, 0), R, sea, sides=128)
pieces = [plate(n, c, [s for s in SEAS if all(inside(p, c) for p in s)]) for n, c in COASTS.items()]
pieces.append(join("Islands", [plate("isle", c) for c in ISLES]))
south = []                                                                                    # the ice round the south pole
pts, faces, N, M = [on_ball(0, -90, R + .44)], [], 14, 120
def shore(lon):
    return -70 + 3.5 * math.sin(math.radians(lon * 2 + 40)) - 7.5 * math.exp(-((((lon + 45 + 180) % 360) - 180) / 16) ** 2) - 8 * math.exp(-((((lon - 180 + 180) % 360) - 180) / 18) ** 2) + 5.5 * math.exp(-((((lon + 61 + 180) % 360) - 180) / 5) ** 2) + 1.6 * noise.noise(Vector((math.cos(math.radians(lon)) * 5, math.sin(math.radians(lon)) * 5, 2)))
for i in range(1, N + 1):
    for k in range(M):
        lon = 360 * k / M - 180
        lat = -90 + (shore(lon) + 90) * i / N
        pts.append(on_ball(lon, lat, R + (.30 if i == N else .42 + .06 * noise.noise(on_ball(lon, lat, 6)))))
for k in range(M):
    lon = 360 * k / M - 180
    pts.append(on_ball(lon, shore(lon) + .1, R - .12))
pts.append(on_ball(0, -90, R - .12))
faces += [(0, 1 + k, 1 + (k + 1) % M) for k in range(M)] + [(1 + i * M + k, 1 + (i + 1) * M + k, 1 + (i + 1) * M + (k + 1) % M, 1 + i * M + (k + 1) % M) for i in range(N) for k in range(M)] + [(1 + N * M + k, len(pts) - 1, 1 + N * M + (k + 1) % M) for k in range(M)]
pieces.append(shape("Southern ice", pts, faces, ice))


def gridline(points, thick, mat):
    return pipe("g", points, thick, mat, smooth=False, around=6, closed=True)


net = [ring("p", (0, 0, R * math.sin(math.radians(lat))), R * math.cos(math.radians(lat)) + .012, .035, grid_m, sides=140, around=6) for lat in (-60, -40, -20, 20, 40, 60)]
for k in range(9):
    o = ring("m", (0, 0, 0), R + .012, .035, grid_m, axis="Y", sides=140, around=6)
    o.matrix_basis = Matrix.Rotation(math.radians(20 * k), 4, "Z") @ o.matrix_basis
    net.append(o)
net = whole(join("Grid", net))
belt = [ring("e", (0, 0, 0), R + .02, .075, special, sides=160, around=8)]
for lat in (23.4, -23.4, 66.6, -66.6):
    n = 90
    for k in range(n):
        if k % 2 == 0:
            belt.append(pipe("d", [on_ball(360 * (k + t) / n, lat, R + .015) for t in (0, .33, .67, 1)], .05, special, smooth=False, around=6))
belt = whole(join("Equator and tropics", belt))

# --- the brass: everything on the tilted axis ------------------------------------------------------------------------------------
face = [(r * math.cos(math.radians(a)), r * math.sin(math.radians(a))) for r, way in ((17.35, range(-94, 95, 2)), (16.1, range(94, -95, -2))) for a in way]
mer = weld(slab("Meridian", face, .62, old_brass, bevel=.09))
marks = []
for a in range(-90, 91, 5):
    long = .75 if a % 10 == 0 else .42
    for s in (-1, 1):
        m = box("t", (0, 0, 0), (long, .03, .05 if a % 10 else .07), dark)
        m.matrix_basis = Matrix.Rotation(math.radians(-a), 4, "Y") @ Matrix.Translation((16.13 + long / 2 + .05, s * .315, 0))
        marks.append(m)
    if a % 30 == 0 and abs(a) < 90:
        for s in (-1, 1):
            w = weld(words("n", str(abs(a)), (0, 0, 0), .62, dark, depth=.015))
            w.matrix_basis = Matrix.Rotation(math.radians(-a - 2.0), 4, "Y") @ Matrix.Translation((17.0, s * .315, 0)) @ Matrix.Rotation(math.radians(90), 4, "Y") @ (Matrix.Rotation(math.pi, 4, "Z") if s > 0 else Matrix()) @ Matrix.Rotation(math.radians(90), 4, "X")
            marks.append(w)
marks = whole(join("Degree marks", marks))
pivots = []
for s, name in ((1, "north"), (-1, "south")):
    o = lathe("Pivot " + name, (0, 0, 0), [(0, 14.9), (.55, 14.95), (.55, 15.2), (.34, 15.3), (.34, 15.7), (.62, 15.75), (.70, 16.3), (.62, 16.95), (.85, 17.05), (.92, 17.4), (.70, 17.8), (.42, 17.95), (.46, 18.25), (.30, 18.6), (0, 18.7)], old_brass, sides=48)
    if s < 0:
        turn(o, x=180)
    pivots.append(o)
hour = lathe("Hour ring", (0, 0, 0), [(.75, 15.36), (2.3, 15.16), (2.45, 15.22), (2.42, 15.34), (2.3, 15.38), (.75, 15.52), (.75, 15.36)], old_brass, sides=72)
tilt = Matrix.Rotation(math.radians(23.4), 4, "Y")
for o in [mer, marks, hour] + pivots:
    o.matrix_basis = tilt @ o.matrix_basis
spin = tilt @ Matrix.Rotation(math.radians(18), 4, "Z")                                          # the Atlantic looks at you
for o in [bpy.data.objects["Sea"], net, belt] + pieces:
    o.matrix_basis = spin @ o.matrix_basis

# --- the stand -----------------------------------------------------------------------------------------------------------------------
arm = join("Fork", [box("clamp", (0, 0, -17.35), (2.3, 1.7, 1.9), old_brass, bevel=.22)] + [cylinder("screw", (0, s * 1.05, -17.3), .55, .5, old_brass, axis="Y", sides=32, bevel=.08) for s in (-1, 1)])
lathe("Column", (0, 0, 0), [(0, -28.4), (3.3, -28.4), (3.4, -28.0), (2.7, -27.5), (1.7, -27.0), (1.15, -26.3), (1.05, -25.7), (1.45, -25.3), (1.6, -24.9), (1.45, -24.5), (1.0, -24.2), (.92, -23.6), (1.25, -22.7), (1.75, -21.8), (1.95, -21.0), (1.75, -20.3), (1.2, -19.8), (1.0, -19.5), (1.45, -19.25), (1.55, -18.95), (1.45, -18.65), (.9, -18.45), (.9, -18.1), (0, -18.1)], old_brass, sides=80)
lathe("Foot", (0, 0, 0), [(0, -31.6), (9.4, -31.6), (9.6, -31.4), (9.6, -30.7), (9.35, -30.45), (8.7, -30.35), (8.5, -30.1), (8.3, -29.7), (7.2, -29.25), (5.6, -28.95), (4.9, -28.6), (4.6, -28.3), (3.6, -28.15), (0, -28.15)], walnut, sides=120)
lathe("Foot band", (0, 0, 0), [(8.4, -30.42), (9.05, -30.42), (9.12, -30.25), (8.95, -30.08), (8.4, -30.05), (8.4, -30.42)], old_brass, sides=120)
join("Foot buttons", [cylinder("b", (8.0 * math.cos(a), 8.0 * math.sin(a), -31.75), .9, .5, dark, sides=28, bevel=.1) for a in [2 * math.pi * k / 3 + .5 for k in range(3)]])
finish("globe", sharp=40)
