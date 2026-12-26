"""Two keys from one script.
key.glb: an old iron door key, 15 cm long: trefoil bow with scrolls, turned collars, a hollow stem, a warded bit 32 x 26 mm.
cylinderkey.glb: a modern flat key, 57 mm long, 2.2 mm thick, blade 8.4 mm high with cuts in 0.6 mm steps, grooves and a ring.
Units are centimetres."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise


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


def arc(cx, cy, r, a0, a1, n=24):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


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


def finer(profile, most=.14):
    out = [profile[0]]
    for (r0, h0), (r1, h1) in zip(profile, profile[1:]):
        n = max(1, int(math.hypot(r1 - r0, h1 - h0) / most)) if r0 and r1 else 1
        out += [(r0 + (r1 - r0) * i / n, h0 + (h1 - h0) * i / n) for i in range(1, n + 1)]
    return out


def painted(name, metal, rough):
    """A material that takes its colour from the corners of the mesh."""
    m = material(name, (1, 1, 1), metal, rough)
    n = m.node_tree.nodes.new("ShaderNodeVertexColor")
    n.layer_name = "Col"
    m.node_tree.links.new(n.outputs["Color"], next(b for b in m.node_tree.nodes if b.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


def weather(o, mat, much=1.0):
    """Hammered iron is never quite even, and brown where no hand has rubbed it."""
    for m in list(o.modifiers):
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=m.name)
    weld(baked(o))
    o.data.materials.clear()
    o.data.materials.append(mat)
    layer = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    normals = [v.normal.copy() for v in o.data.vertices]
    for v, n, c in zip(o.data.vertices, normals, layer.data):
        p = v.co.copy()
        dent = noise.noise(p * 2.4) * .024 + noise.noise(p * 7) * .012 + noise.noise(p * 15) * .005
        k = min(1, max(0, .5 + 2.2 * (noise.fractal(p * 1.3 + Vector((5, 2, 8)), 1, 2, 4) + .25 * noise.noise(p * 9)) - .12))
        k = k * k * (3 - 2 * k)
        col = Vector((.200, .182, .165)).lerp(Vector((.088, .031, .012)), .92 * k) * (1 + .3 * noise.noise(p * 11))
        c.color = (*col, 1)
        v.co = p + n * dent * much
    return o


def old_key():
    old = material("old iron", (.27, .245, .225), .92, .36)
    worn = material("worn iron", (.36, .33, .29), 1, .24)
    dark = material("black iron", (.115, .105, .10), .85, .50)
    rust = material("rust", (.24, .085, .030), .25, .78)
    # the key stands upright: bow above, bit below, bit towards the right
    def tube(name, pts, r, mat, closed=False, rnd=16):
        return pipe(name, [(x, 0, z) for x, z in pts], r, mat, smooth=False, around=rnd, closed=closed)
    # bow: three open leaves round a middle ring, scrolls between them, all of forged round iron
    top_ = 5.35
    leaves = []
    for i, (deg, big) in enumerate(((90, 1.0), (205, .94), (335, .94))):
        a = math.radians(deg)
        cx, cz = 1.42 * math.cos(a), top_ + 1.42 * math.sin(a)
        pts = []
        for k in range(48):
            t = 2 * math.pi * k / 48
            r = 1.06 * big * (1 + .10 * math.cos(2 * t))
            pts.append((cx + r * math.cos(t + a), cz + r * math.sin(t + a)))
        leaves.append(tube("Bow leaf %d" % (i + 1), pts, .235, old, True))
        inner = [(cx + .52 * big * math.cos(t), cz + .52 * big * math.sin(t)) for t in [2 * math.pi * k / 36 for k in range(36)]]
        tube("Bow inlay %d" % (i + 1), inner, .095, worn, True, 10)
        beads = [ball("b", (cx + (1.28 * big) * math.cos(a + t), 0, cz + (1.28 * big) * math.sin(a + t)), .20 if t == 0 else .13, worn, sides=20) for t in (-.75, 0, .75)]
        join("Bow beads %d" % (i + 1), beads)
        spokes = [tube("s", [(cx + .60 * big * math.cos(t), cz + .60 * big * math.sin(t)), (cx + .92 * big * math.cos(t), cz + .92 * big * math.sin(t))], .075, worn, False, 8) for t in (a, a + 2.1, a - 2.1)]
        whole(join("Bow spokes %d" % (i + 1), spokes))
    lathe("Bow boss", (0, 0, top_), [(0, -.36), (.30, -.34), (.44, -.24), (.50, -.10), (.50, .10), (.44, .24), (.30, .34), (0, .36)], worn, axis="-Y", sides=48)
    whole(join("Boss rosette", [ball("p", (.30 * math.cos(t), s * .30, top_ + .30 * math.sin(t)), .10, dark, (1, .7, 1), sides=16) for s in (-1, 1) for t in [math.pi * k / 4 for k in range(8)]] + [ball("p", (0, s * .37, top_), .13, dark, (1, .6, 1), sides=16) for s in (-1, 1)]))
    for s, name in ((1, "right"), (-1, "left")):
        pts = []
        for k in range(46):                                                                # a scroll that rolls up beside the neck
            t = k / 45
            r = .62 * (1 - t) ** .8 + .09
            w = math.radians(-100 + 520 * t)
            pts.append((s * (.80 + r * math.cos(w) * .9), 3.72 + r * math.sin(w)))
        tube("Scroll " + name, [(s * .20, 3.02), (s * .42, 2.98)] + pts, .115, old, False, 12)
    # stem: collars, a ribbed neck, the hollow end
    lathe("Neck", (0, 0, 0), finer([(0, 4.55), (.30, 4.5), (.36, 4.35), (.30, 4.18), (.34, 4.05), (.46, 3.95), (.50, 3.82), (.46, 3.68), (.33, 3.58), (.29, 3.40), (.31, 3.10), (.42, 2.98), (.52, 2.92), (.55, 2.78), (.52, 2.64), (.42, 2.58), (.36, 2.48), (.36, 2.36), (.50, 2.28), (.54, 2.16), (.50, 2.04), (.38, 1.98), (0, 1.98)][::-1], .06), old, sides=64)
    lathe("Stem", (0, 0, 0), finer([(0, -6.6), (.17, -6.6), (.17, -7.62), (.27, -7.66), (.335, -7.58), (.345, -7.4), (.345, -3.2), (.33, 0), (.345, 1.6), (.36, 2.05), (0, 2.05)]), old, sides=56)
    ribs = [ring("r%d" % i, (0, 0, z), r, .055, worn, sides=48, around=10) for i, (z, r) in enumerate(((1.62, .35), (1.44, .35), (-3.42, .345), (-3.60, .345), (-7.36, .34)))]
    whole(join("Stem rings", ribs))
    twist = []
    for q in range(4):                                                                     # a twisted length in the middle of the stem
        pts = [(.315 * math.cos(q * math.pi / 2 + k * .16), .315 * math.sin(q * math.pi / 2 + k * .16), -2.9 + k * .085) for k in range(46)]
        twist.append(pipe("t", pts, .085, old, smooth=False, around=8))
    whole(join("Twist", twist))
    # bit: a thick plate with wards cut out of it, thicker at the outer edge
    x0, x1, z0, z1 = .20, 2.95, -7.05, -4.35
    outline = [(x0, z0), (1.02, z0), (1.02, z0 + .42), (1.30, z0 + .42), (1.30, z0), (2.28, z0), (2.28, z0 + .62), (2.02, z0 + .62), (2.02, z0 + .86), (2.55, z0 + .86), (2.55, z0), (x1, z0),
               (x1, -6.18), (2.52, -6.18), (2.52, -5.96), (x1, -5.96), (x1, -5.42), (2.30, -5.42), (2.30, -5.22), (x1, -5.22), (x1, z1), (2.50, z1), (2.50, z1 - .55), (2.20, z1 - .55), (2.20, z1),
               (1.36, z1), (1.36, z1 - .40), (1.08, z1 - .40), (1.08, z1), (x0, z1)]
    cx, cz, k = 1.62, -5.70, .15
    cross = [(cx - k, cz - .62), (cx + k, cz - .62), (cx + k, cz - k), (cx + .52, cz - k), (cx + .52, cz + k), (cx + k, cz + k), (cx + k, cz + .62), (cx - k, cz + .62), (cx - k, cz + k), (cx - .52, cz + k), (cx - .52, cz - k), (cx - k, cz - k)]
    bit = weld(slab("Bit", outline, .46, old, bevel=.05, holes=[cross]))
    m = bit.modifiers.new("remesh", "REMESH")                                              # worn round, as if filed by hand
    m.mode, m.voxel_size = "VOXEL", .036
    m = bit.modifiers.new("smooth", "SMOOTH")
    m.factor, m.iterations = .5, 5
    lips = []
    for a, b in ((z0 + .02, -6.20), (-5.94, -5.44), (-5.20, z1 - .02)):                    # the steps on the outer edge
        lips.append(box("l", (x1 + .03, 0, (a + b) / 2), (.20, .62, b - a), worn, bevel=.045))
    join("Bit edge", lips)
    whole(join("Bit grooves", [box("g", (.78, s * .232, (z0 + z1) / 2), (.10, .05, 2.3), dark, bevel=.015) for s in (-1, 1)]))
    patina = painted("patina", .90, .34)
    for o in list(bpy.context.scene.objects):
        if o.name.startswith(("Stem", "Bow leaf", "Scroll", "Neck", "Bit", "Twist")) and o.name not in ("Stem rings", "Bit edge", "Bit grooves"):
            weather(o, patina, .5 if o.name == "Twist" else 1)
    finish("key", sharp=50)


def new_key():
    nickel = material("nickel silver", (.50, .45, .34), .62, .30)
    cutm = material("fresh cut", (.74, .60, .33), 1, .16)
    groove = material("groove", (.17, .16, .14), .9, .45)
    ringm = material("split ring", (.66, .67, .70), 1, .13)
    tag, tagpaper = material("red tag", (.42, .020, .015), 0, .28), material("tag paper", (.40, .37, .29), 0, .8)
    # upright: bow above, blade below, cuts towards the right
    bow = arc(0, 0, 1.28, -48, 228, 72)
    outline = [(-.42, -1.62), (-.42, -4.98), (-.28, -5.22), (-.02, -5.30)]                     # back edge and tip
    cuts, z, deep = [], -5.02, (.18, .42, .12, .36, .24, .06)
    edge = [(.42, -4.96)]
    x = .42
    edge = [(.20, -5.16)]
    pos = [-4.72, -4.18, -3.64, -3.10, -2.56, -2.06]
    for i, (p, d) in enumerate(zip(pos, deep)):                                             # a flat for the pin, 45 degrees up on both sides
        if i == 0:
            edge.append((.43, p - .085 - d))
        edge += [(.43 - d, p - .085), (.43 - d, p + .085)]
        gap = (pos[i + 1] - p if i < 5 else 9) - .17
        after = deep[i + 1] if i < 5 else 0
        if d + after < gap - .01:
            edge.append((.43, p + .085 + d))
            if i < 5:
                edge.append((.43, pos[i + 1] - .085 - after))
        else:
            t = (d - after + gap) / 2
            edge.append((.43 - d + t, p + .085 + t))
    outline = [(-.62, -1.12), (-.62, -1.50), (-.42, -1.62)] + outline[1:] + edge + [(.43, -1.62), (.62, -1.50), (.62, -1.12)]
    hole = arc(0, .62, .30, 0, 345, 23)
    weld(slab("Key", bow + outline, .22, nickel, bevel=.022, holes=[hole[::-1]]))
    # the stamped field on the bow, on both sides, with its number
    for s, axis, name in ((-1, "-Y", "front"), (1, "Y", "back")):
        rim = [ring("rim", (0, s * .112, 0), 1.10, .030, nickel, axis="Y", sides=96, around=8)]
        whole(join("Bow rim " + name, rim))
        w = words("Number " + name, "0451", (0, s * .112, -.36), .46, groove, axis=axis, depth=.012)
        weld(w)
        if s > 0:
            w.rotation_euler = (math.radians(90), 0, math.radians(180))
        join("Knurls " + name, [whole(join("k", [box("k", (sx * (.62 + .085 * i), s * .112, .10), (.035, .024, .62 - .07 * i), groove, bevel=.008) for sx in (-1, 1) for i in range(4)]))])
    # milled grooves run the whole length of the blade: shown as dark channels with bright lips
    channels = []
    for s, xs in ((-1, ((-.22, .085), (.02, .06))), (1, ((-.10, .085), (-.30, .05)))):
        for x, w in xs:
            channels.append(box("c", (x, s * .1095, -3.16), (w, .012, 3.6), groove, bevel=.004))
            channels += [box("c", (x + q * (w / 2 + .012), s * .112, -3.16), (.018, .020, 3.6), cutm, bevel=.005) for q in (-1, 1)]
    whole(join("Blade grooves", channels))
    # bright faces where the cutter went through
    faces_ = []
    chain = edge + [(.43, -1.62)]
    for (xa, za), (xb, zb) in zip(chain, chain[1:]):
        d = Vector((xb - xa, 0, zb - za))
        if d.length < .02:
            continue
        o = box("f", (0, 0, 0), (d.length * .96, .185, .012), cutm, bevel=.003)
        o.matrix_world = Matrix.Translation(((xa + xb) / 2 + .003, 0, (za + zb) / 2)) @ Matrix.Rotation(math.atan2(-(zb - za), xb - xa), 4, "Y")
        faces_.append(o)
    whole(join("Cut faces", faces_))
    # split ring: two turns of flat wire, through the hole
    turns = []
    n = 150
    for k in range(n):
        t = 2 * math.pi * 2.06 * k / (n - 1)
        turns.append((1.42 * math.sin(t), -.10 + .20 * k / (n - 1), .62 + 1.30 - 1.42 * math.cos(t)))
    r = pipe("Split ring", turns, .088, ringm, smooth=False, around=12)
    r.matrix_world = Matrix.Translation((0, 0, .62)) @ Matrix.Rotation(math.radians(64), 4, "Z") @ Matrix.Translation((0, 0, -.62)) @ r.matrix_world
    # a plain tag on the ring
    W, H = 1.02, 1.9
    body = arc(W - .22, H - .22, .22, 0, 90, 8) + arc(-W + .22, H - .22, .22, 90, 180, 8) + arc(-W + .22, -H + .22, .22, 180, 270, 8) + arc(W - .22, -H + .22, .22, 270, 360, 8)
    t = [baked(weld(slab("body", body, .24, tag, bevel=.05, holes=[arc(0, 1.48, .20, 0, 345, 23)[::-1]])))]
    t[0].modifiers["bevel"].segments = 1                                              # one flat bevel, so the back stays evenly lit
    t.append(box("paper", (0, -.125, -.30), (1.50, .02, 2.2), tagpaper, bevel=.008))
    t += [box("fr", (sx * .80, -.13, -.30), (.09, .05, 2.36), tag, bevel=.015) for sx in (-1, 1)] + [box("fr", (0, -.13, z), (1.69, .05, .09), tag, bevel=.015) for z in (.86, -1.46)]
    t += [box("line", (0, -.137, z), (1.2, .008, .035), groove) for z in (.55, .22, -.11)]
    tagged = whole(join("Tag", t))
    label = words("Tag number", "ROOM 7", (0, -.138, -.86), .46, groove, depth=.008)
    weld(baked(label))
    u, t = Vector((math.cos(math.radians(64)), math.sin(math.radians(64)), 0)), math.radians(38)   # a point on the ring, behind the key
    at = Vector((0, 0, 1.92)) + u * 1.42 * math.sin(t) - Vector((0, 0, 1.42 * math.cos(t)))
    place = Matrix.Translation(at) @ Matrix.Rotation(math.radians(6), 4, "Z") @ Matrix.Rotation(math.radians(-40), 4, "Y") @ Matrix.Translation((0, 0, -1.48))
    tagged.matrix_world = place
    label.matrix_world = place
    finish("cylinderkey", sharp=25)


old_key()
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
new_key()
