"""Gives a figure a skeleton and dances, all made here with sines and poses: no motion capture, nobody else's moves on file.

    blender -b --factory-startup -P dance.py -- robot|astronaut|tentacle in.glb out.glb [sheet.png]

Every dance is eight beats in four seconds and ends where it began. The plugin plays them faster while the music is loud."""
import math
import sys

import bpy
from mathutils import Matrix, Vector

BEATS, SECONDS, FPS = 8, 4.0, 24
FRAMES = int(SECONDS * FPS)
V = Vector
# Where the joints lie, read off a front and a side view: x to the figure's left, y to its back, z up.
FIGURES = {
    "robot": {
        "pelvis": (-.058, .10, .80), "waist": (-.058, .10, .93), "chest": (-.058, .10, 1.13), "neck": (-.058, .10, 1.43), "top": (-.058, .06, 1.80),
        "R": {"shoulder": (-.300, .105, 1.333), "elbow": (-.41, .10, 1.107), "wrist": (-.514, -.01, .879), "tip": (-.566, -.08, .703),
              "hip": (-.172, .10, .795), "knee": (-.204, .085, .455), "ankle": (-.218, .116, .175), "toe": (-.25, -.16, .03)},
        "L": {"shoulder": (.238, .105, 1.333), "elbow": (.284, .147, 1.117), "wrist": (.50, -.07, 1.065), "tip": (.584, -.27, .993),
              "hip": (.076, .10, .795), "knee": (.108, .085, .455), "ankle": (.138, .116, .175), "toe": (.17, -.16, .03)}},
    "astronaut": {
        "pelvis": (.08, -.12, -.38), "waist": (.08, -.12, -.26), "chest": (.085, -.12, -.06), "neck": (.09, -.12, .215), "top": (.09, -.12, .90),
        "R": {"shoulder": (-.228, -.12, .101), "elbow": (-.480, -.12, .085), "wrist": (-.528, -.12, .287), "tip": (-.60, -.14, .557),
              "hip": (-.124, -.11, -.417), "knee": (-.146, -.12, -.613), "ankle": (-.166, -.10, -.811), "toe": (-.19, -.40, -.92)},
        "L": {"shoulder": (.434, -.10, .101), "elbow": (.568, -.20, -.107), "wrist": (.62, -.25, -.271), "tip": (.662, -.33, -.479),
              "hip": (.248, -.11, -.417), "knee": (.268, -.12, -.613), "ankle": (.30, -.10, -.811), "toe": (.33, -.40, -.92)}},
}
# The astronaut is one lumpy skin with loose shells in it. There the weights come from how deep a corner lies in these capsules:
# bone, from, to, radius. That is a smooth function of the place, so nothing can tear.
CAPSULES = [("head", (.09, -.09, .58), (.09, -.09, .59), .37), ("chest", (.09, -.12, -.10), (.09, -.12, .14), .27), ("chest", (.12, .24, -.33), (.12, .24, .24), .28),
            ("head", (-.36, -.09, .54), (.54, -.09, .54), .12), ("chest", (.44, .24, -.36), (.44, .24, .26), .15), ("chest", (-.18, .24, -.36), (-.18, .24, .26), .15),
            ("back", (.08, -.12, -.25), (.08, -.12, -.18), .26), ("hips", (.08, -.12, -.40), (.08, -.12, -.34), .25)] + [
    (part + s, FIGURES["astronaut"][s][a], FIGURES["astronaut"][s][b], r) for s in "RL" for part, a, b, r in (
        ("arm", "shoulder", "elbow", .125), ("fore", "elbow", "wrist", .125), ("hand", "wrist", "tip", .12), ("thigh", "hip", "knee", .15), ("shin", "knee", "ankle", .14), ("foot", "ankle", "toe", .15))]
TENTACLE = [(1630, 600), (1622, 520), (1600, 445), (1560, 370), (1520, 300), (1500, 225), (1525, 160), (1590, 122), (1655, 128), (1697, 175), (1685, 230), (1645, 248), (1620, 215)]
turn = math.radians


def rx(a): return Matrix.Rotation(turn(a), 3, "X")
def ry(a): return Matrix.Rotation(turn(a), 3, "Y")
def rz(a): return Matrix.Rotation(turn(a), 3, "Z")


def arc(a, b):
    """The shortest turn from one direction to another."""
    return V(a).normalized().rotation_difference(V(b).normalized()).to_matrix()


def dip(b, sharp=1.5):
    """1 on every beat, 0 between two."""
    return (0.5 + 0.5 * math.cos(2 * math.pi * b)) ** sharp


def ease(u):
    u = min(max(u, 0.0), 1.0)
    return u * u * (3 - 2 * u)


class Pose:
    """What a dance says: the hips, the back, the head, where the arms point (out, forward, up) and where the feet stand."""

    def __init__(self):
        self.hips, self.lean = V((0, 0, 0)), (0, 0, 0)                 # in leg lengths; pitch, side, yaw
        self.back, self.head = (0, 0, 0), (0, 0, 0)
        self.arm = {"R": ((.45, 0, -.9), (.3, .3, -.9)), "L": ((.45, 0, -.9), (.3, .3, -.9))}
        self.swing = None                                              # or how far each arm turns from where the model holds it
        self.foot = {"R": (V((0, 0, 0)), 0), "L": (V((0, 0, 0)), 0)}   # shift in leg lengths, heel up in degrees


def groove(b):
    p, s, slow = Pose(), math.sin(math.pi * b), math.sin(math.pi * b / 2)
    p.hips, p.lean = V((.16 * s, 0, -.07 - .10 * dip(b))), (0, 6 * s, 9 * slow)
    p.back, p.head = (4 + 7 * dip(b), -11 * s, -16 * slow), (12 * dip(b) - 4, 7 * s, 14 * slow)
    for side, way in (("R", 1), ("L", -1)):
        p.arm[side] = ((.45, .15 + .5 * s * way, -.8), (-.1, .8, .35 + .45 * s * way))
        p.foot[side] = (V((0, 0, 0)), 28 * max(0.0, s * way))
    return p


SCARE = {"up": ((1, 0, .05), (.05, .1, 1)), "down": ((1, 0, .05), (.05, .1, -1)), "front": ((1, .1, 0), (0, 1, 0)), "point": ((.25, 1, .1), (.1, 1, .1)),
         "wide": ((1, 0, 0), (1, 0, 0)), "low": ((.35, -.1, -.9), (0, 1, 0))}
# back (pitch, side, yaw), head yaw, right arm, left arm, how low, hips sideways
POPS = [((0, 0, 0), 30, "up", "down", .03, .0), ((0, 0, 0), -30, "down", "up", .03, .0), ((14, 0, 0), 0, "front", "front", .10, .0), ((-6, 0, 0), 0, "up", "up", .0, .0),
        ((2, 0, 32), -25, "point", "low", .06, .10), ((2, 0, -32), 25, "low", "point", .06, -.10), ((0, 8, 0), 0, "wide", "wide", .14, .0), ((8, -6, 0), 12, "low", "low", .05, .0)]


def robot(b):
    p, i = Pose(), int(b) % 8
    u = b - int(b)
    k = ease(u / .24) + (.07 * math.sin((u - .24) * 34) * math.exp(-(u - .24) * 11) if u > .24 else 0)
    a, c = POPS[i - 1], POPS[i]
    mix = lambda x, y: tuple(q + (r - q) * k for q, r in zip(x, y))
    p.back = mix(a[0], c[0])
    p.head = (0, 0, a[1] + (c[1] - a[1]) * k)
    for side, n in (("R", 2), ("L", 3)):
        p.arm[side] = tuple(mix(x, y) for x, y in zip(SCARE[a[n]], SCARE[c[n]]))
    p.hips = V((a[5] + (c[5] - a[5]) * k, 0, -.02 - (a[4] + (c[4] - a[4]) * k)))
    p.lean = (0, 0, .3 * p.back[2])
    return p


def jump(b):
    p, u, i = Pose(), b - int(b), int(b)
    air = max(0.0, 1 - ((u - .5) / .32) ** 2)
    wide = ease((u - .2) / .6) if i % 2 == 0 else 1 - ease((u - .2) / .6)
    crouch = dip(b, 3)
    p.hips, p.back, p.head = V((0, 0, .30 * air - .20 * crouch - .02)), (10 * crouch, 0, 0), (6 * crouch - 8 * air, 0, 10 * math.sin(math.pi * b / 2))
    for side, way in (("R", -1), ("L", 1)):
        p.arm[side] = ((.62, .1, -.8 + 1.6 * wide), (.35 - .25 * wide, .25, -.8 + 1.8 * wide))
        p.foot[side] = (V((way * .20 * wide, 0, .30 * air)), 26 * air)
    return p


def moonwalk(b):
    p, u = Pose(), b % 2
    p.hips, p.back = V((.03 * math.sin(math.pi * b), 0, -.09 - .03 * dip(b))), (9, 0, 9 * math.sin(math.pi * b))
    p.head, p.lean = (6 + 5 * dip(b), 0, -6 * math.sin(math.pi * b)), (0, 0, -7 * math.sin(math.pi * b))
    for side, late in (("R", 0.0), ("L", 1.0)):
        t = (u + late) % 2                                              # one beat flat and sliding back, one beat up on the toe
        flat = t < 1
        y = -.30 + .60 * ease(t) if flat else .30 - .60 * ease(t - 1)
        heel = 0 if .12 < t < .9 else 38 * (1 - ease(t / .12)) if t <= .12 else 38 * ease((t - .9) / .2)
        p.foot[side] = (V((0, y, 0)), heel)
        way = math.cos(math.pi * (t - .5)) if flat else -math.cos(math.pi * (t - 1.5))
        p.arm[side] = ((.4, .45 * way, -.85), (.0, .7 + .3 * way, -.15 + .3 * way))
    return p


def wave(b):
    p, half = Pose(), b % 4
    first, second = ("R", "L") if b < 4 else ("L", "R")
    bump = lambda late: math.sin(math.pi * min(max((half - late) / 1.5, 0), 1)) ** 2
    hand, elbow, shoulder, chest, shoulder2, elbow2, hand2 = (bump(k * .40) for k in range(7))
    p.arm[first] = ((1, .1, -.10 + .75 * shoulder - .35 * elbow), (1, .15, -.10 + .95 * elbow - .7 * shoulder - .3 * hand))
    p.arm[second] = ((1, .1, -.10 + .75 * shoulder2 - .35 * elbow2), (1, .15, -.10 + .95 * elbow2 - .7 * shoulder2 + .5 * hand2))
    way = 1 if first == "R" else -1
    p.hips = V((.12 * math.sin(math.pi * b / 2 + math.pi / 4) * way, 0, -.06 - .08 * chest - .03 * dip(b)))
    p.back, p.head = (-9 * chest + 3, 9 * (shoulder - shoulder2) * way, 0), (-5 * chest, -8 * (shoulder - shoulder2) * way, 24 * (shoulder2 + elbow2 - shoulder - elbow) * way)
    p.lean = (0, 3 * (shoulder2 - shoulder) * way, 0)
    return p


def float_(b):
    p, s, c = Pose(), math.sin(math.pi * b / 4), math.cos(math.pi * b / 4)
    p.hips, p.lean = V((.10 * s, 0, .30 + .14 * c)), (7 * s, 9 * c, 10 * s)
    p.back, p.head = (5 * c, 4 * s, 6 * s), (6 * c, 6 * s, 14 * c)
    p.swing = {"R": ((9 * s, 10 * c, 0), (0, 12 * s, 0)), "L": ((-9 * c, 9 * s - 4, 0), (-10 * s, 0, 0))}
    p.foot = {"R": (V((-.05, .10 * s, .34 + .12 * s)), 22 + 10 * c), "L": (V((.05, -.10 * s, .34 - .12 * c)), 22 - 10 * s)}
    return p


def hello(b):
    p, s, slow = Pose(), math.sin(math.pi * b), math.sin(math.pi * b / 2)
    p.hips, p.lean = V((.10 * slow, 0, -.05 - .07 * dip(b))), (0, 5 * slow, 5 * slow)
    p.back, p.head = (2 + 4 * dip(b), -6 * slow, -6 * slow), (5 * dip(b) - 2, 9 * slow, 9 * slow)
    p.swing = {"R": ((0, -4 + 4 * dip(b), 0), (0, 21 * s, 0)), "L": ((10 * slow, -6, 0), (-12 * dip(b), 0, 0))}
    p.foot = {"R": (V((0, 0, 0)), 16 * max(0.0, slow)), "L": (V((0, 0, 0)), 16 * max(0.0, -slow))}
    return p


def moon_hop(b):
    p, u, way = Pose(), (b % 4) / 4, 1 if b < 4 else -1                  # one long, slow leap a bar
    air = max(0.0, 1 - ((u - .5) / .40) ** 2)
    low = dip(b / 4, 5)
    p.hips, p.back, p.head = V((0, 0, .55 * air - .22 * low - .02)), (9 * low - 4 * air, 0, 8 * way * air), (6 * low - 8 * air, 0, -6 * way * air)
    p.swing = {"R": ((16 * way * air, 5 * air, 0), (0, 0, 0)), "L": ((-16 * way * air, -8 * air, 0), (-8 * air, 0, 0))}
    p.foot = {"R": (V((0, -.30 * way * air, .55 * air)), 20 * air), "L": (V((0, .30 * way * air, .55 * air)), 20 * air)}
    return p


DANCES = [("Groove", groove), ("Robot", robot), ("Jump", jump), ("Moonwalk", moonwalk), ("Arm Wave", wave)]
SUITED = [("Hello", hello), ("Float", float_), ("Moon Hop", moon_hop)]     # in a thick suit nobody lifts an arm far


def body(f):
    """The bones: name, parent, from, to."""
    bones = [("hips", None, f["pelvis"], f["waist"]), ("back", "hips", f["waist"], f["chest"]), ("chest", "back", f["chest"], f["neck"]), ("head", "chest", f["neck"], f["top"])]
    for s in "RL":
        j = f[s]
        bones += [("arm" + s, "chest", j["shoulder"], j["elbow"]), ("fore" + s, "arm" + s, j["elbow"], j["wrist"]), ("hand" + s, "fore" + s, j["wrist"], j["tip"]),
                  ("thigh" + s, "hips", j["hip"], j["knee"]), ("shin" + s, "thigh" + s, j["knee"], j["ankle"]), ("foot" + s, "shin" + s, j["ankle"], j["toe"])]
    return bones


def stand(f, p):
    """Where every bone is in a pose: name -> (turn, place of its first end)."""
    out, legs = {}, (V(f["R"]["hip"]) - V(f["R"]["knee"])).length + (V(f["R"]["knee"]) - V(f["R"]["ankle"])).length
    spin = lambda a: rz(a[2]) @ ry(a[1]) @ rx(a[0])
    hips = spin(p.lean)
    at = V(f["pelvis"]) + p.hips * legs
    out["hips"] = (hips, at)
    half = spin([x / 2 for x in p.back])
    back = hips @ half
    waist = at + hips @ (V(f["waist"]) - V(f["pelvis"]))
    out["back"] = (back, waist)
    chest = back @ half
    middle = waist + back @ (V(f["chest"]) - V(f["waist"]))
    out["chest"] = (chest, middle)
    out["head"] = (chest @ spin(p.head), middle + chest @ (V(f["neck"]) - V(f["chest"])))
    for s, way in (("R", -1), ("L", 1)):
        j = {k: V(v) for k, v in f[s].items()}
        wish = [chest @ V((way * d[0], -d[1], d[2])).normalized() for d in p.arm[s]]
        side = V((way, 0, 0))                                            # by way of straight out: up and down lie opposite each other
        upper = arc(chest @ side, wish[0]) @ chest @ arc(j["elbow"] - j["shoulder"], side)
        if p.swing:
            upper = chest @ spin(p.swing[s][0])
        shoulder = middle + chest @ (j["shoulder"] - V(f["chest"]))
        elbow = shoulder + upper @ (j["elbow"] - j["shoulder"])
        fore = upper @ spin(p.swing[s][1]) if p.swing else arc(upper @ (j["wrist"] - j["elbow"]), wish[1]) @ upper
        wrist = elbow + fore @ (j["wrist"] - j["elbow"])
        out["arm" + s], out["fore" + s], out["hand" + s] = (upper, shoulder), (fore, elbow), (fore, wrist)
        shift, heel = p.foot[s]
        foot = rx(heel)
        toe = V((j["toe"].x, j["toe"].y, 0)) + V((0, 0, j["ankle"].z))   # the ball of the foot, straight ahead of the ankle
        low = V((0, 0, j["toe"].z - j["ankle"].z))
        ankle = j["ankle"] + shift * legs + (toe + low - j["ankle"]) - foot @ (toe + low - j["ankle"])
        hip = at + hips @ (j["hip"] - V(f["pelvis"]))
        a, c = (j["knee"] - j["hip"]).length, (j["ankle"] - j["knee"]).length
        line = ankle - hip
        d = min(line.length, (a + c) * .9995)
        line.normalize()
        ankle = hip + line * d
        along = (a * a - c * c + d * d) / (2 * d)
        front = hips @ V((way * .12, -1, 0))
        front = (front - line * front.dot(line)).normalized()
        knee = hip + line * along + front * math.sqrt(max(a * a - along * along, 0))
        thigh = arc(hips @ (j["knee"] - j["hip"]), knee - hip) @ hips
        shin = arc(thigh @ (j["ankle"] - j["knee"]), ankle - knee) @ thigh
        out["thigh" + s], out["shin" + s], out["foot" + s] = (thigh, hip), (shin, knee), (foot, ankle)
    return out


def arm_moves(name, b, n):
    """The tentacle: how far each bone bends within the plane of its curl, and out of it."""
    out = []
    for i in range(n):
        k, late = i / (n - 1), i / (n - 1) * 1.7
        if name == "Sway":
            out.append((7 * k * math.sin(math.pi * b / 2 - late) + 4 * math.sin(math.pi * b / 2) * (i > 0), 8 * k * math.sin(math.pi * b / 4 - late)))
        elif name == "Curl":
            open_ = .5 - .5 * math.cos(math.pi * b / 2)
            out.append((-26 * open_ * k + 5 * math.sin(math.pi * b - late) * k, 4 * math.sin(math.pi * b / 2 - late)))
        else:
            out.append((9 * math.sin(math.pi * b - 2.2 * late) * (.3 + k), 10 * math.cos(math.pi * b / 2 - 2.2 * late) * (.2 + k)))
    return [(0, 0) if i == 0 else x for i, x in enumerate(out)]


def skeleton(bones):
    data = bpy.data.armatures.new("bones")
    rig = bpy.data.objects.new("rig", data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, a, b in bones:
        e = data.edit_bones.new(name)
        e.head, e.tail = a, b
        e.parent = data.edit_bones[parent] if parent else None
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def bind(mesh, rig):
    """Automatic weights need one connected skin, and a file from a game has its corners split: weigh a welded copy and carry it over."""
    copy = mesh.copy()
    copy.data = mesh.data.copy()
    bpy.context.scene.collection.objects.link(copy)
    bpy.ops.object.select_all(action="DESELECT")
    copy.select_set(True)
    bpy.context.view_layer.objects.active = copy
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=1e-4)
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    names = [g.name for g in copy.vertex_groups]
    known = {}
    lines = [(b.name, b.head_local.copy(), b.tail_local.copy()) for b in rig.data.bones]
    lonely = 0
    for v in copy.data.vertices:
        w = sorted(((g.weight, names[g.group]) for g in v.groups if g.weight > .01), reverse=True)[:4]
        if not w:                                                        # a part the heat did not reach hangs on the nearest bone
            lonely += 1
            near = []
            for n, a, b in lines:
                t = min(max((v.co - a).dot(b - a) / (b - a).length_squared, 0), 1)
                near.append(((v.co - a - (b - a) * t).length, n))
            w = [(1.0, min(near)[1])]
        known[tuple(round(c, 3) for c in v.co)] = (v.co.copy(), w)
    from mathutils.kdtree import KDTree
    tree = KDTree(len(known))
    every = list(known.values())
    for i, (co, _) in enumerate(every):
        tree.insert(co, i)
    tree.balance()
    groups = {n: mesh.vertex_groups.new(name=n) for n, _, _ in lines}
    for v in mesh.data.vertices:
        w = every[tree.find(v.co)[1]][1]
        total = sum(x for x, _ in w)
        for x, n in w:
            groups[n].add([v.index], x / total, "REPLACE")
    bpy.data.objects.remove(copy)
    mesh.parent = rig
    mesh.modifiers.new("rig", "ARMATURE").object = rig
    print("bound: %d corners, %d of the skin had no weight of their own" % (len(mesh.data.vertices), lonely))


def shells(mesh):
    """The loose pieces of a mesh, as lists of its corners. Corners at the same place belong together."""
    from collections import defaultdict
    up = list(range(len(mesh.vertices)))

    def find(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i
    first = {}
    for v in mesh.vertices:
        up[find(v.index)] = find(first.setdefault(tuple(round(c, 4) for c in v.co), v.index))
    for e in mesh.edges:
        up[find(e.vertices[0])] = find(e.vertices[1])
    out = defaultdict(list)
    for v in mesh.vertices:
        out[find(v.index)].append(v.index)
    return out.values()


def bind_soft(mesh, rig, soft=.022):
    groups = {n: mesh.vertex_groups.new(name=n) for n in dict.fromkeys(c[0] for c in CAPSULES)}
    lines = [(n, V(a), V(b) - V(a), r) for n, a, b, r in CAPSULES]

    def weigh(co):
        far = {}
        for n, a, d, r in lines:
            t = min(max((co - a).dot(d) / max(d.length_squared, 1e-9), 0), 1)
            far[n] = min(far.get(n, 9), (co - a - d * t).length - r)
        near = min(far.values())
        w = {n: math.exp(-(x - near) / soft) for n, x in far.items()}
        total = sum(w.values())
        return {n: x / total for n, x in w.items()}

    def put(i, w):
        w = sorted(((x, n) for n, x in w.items()), reverse=True)[:4]
        total = sum(x for x, _ in w)
        for x, n in w:
            if x / total > .01:
                groups[n].add([i], x / total, "REPLACE")

    for shell in shells(mesh.data):                                      # a large piece only listens to the bones that own a fair part of it
        own = {i: weigh(mesh.data.vertices[i].co) for i in shell}
        mean = {n: sum(w[n] for w in own.values()) / len(own) for n in groups}
        fair = [n for n in groups if mean[n] > .2 * max(mean.values())]
        for i, w in own.items():
            put(i, w if len(own) < 300 else {n: w[n] + 1e-6 for n in fair})
    mesh.parent = rig
    mesh.modifiers.new("rig", "ARMATURE").object = rig


def film(rig, name, places):
    """Writes the key frames of one dance. `places(frame)` gives the turn and the place of every bone in the figure's space."""
    act = bpy.data.actions.new(name)
    rig.animation_data_create().action = act
    rest = {b.name: b.matrix_local.copy() for b in rig.data.bones}
    before = {}
    for f in range(FRAMES + 1):
        now = places(f % FRAMES)
        world = {n: Matrix.Translation(p) @ (t @ rest[n].to_3x3()).to_4x4() for n, (t, p) in now.items()}
        for bone in rig.data.bones:
            n, up = bone.name, bone.parent.name if bone.parent else None
            own = (world[up] @ (rest[up].inverted() @ rest[n])).inverted() @ world[n] if up else rest[n].inverted() @ world[n]
            pb = rig.pose.bones[n]
            pb.rotation_mode = "QUATERNION"
            q = own.to_quaternion()
            if n in before and q.dot(before[n]) < 0:
                q.negate()
            before[n] = q.copy()
            pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if up is None:
                pb.location = own.to_translation()
                pb.keyframe_insert("location", frame=f)
    rig.animation_data.action = None
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 0, act).name = name
    track.mute = True


def main():
    a = sys.argv[sys.argv.index("--") + 1:]
    who, source, target = a[:3]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=source)
    mesh = next(o for o in bpy.context.scene.objects if o.type == "MESH")
    bpy.context.view_layer.objects.active = mesh
    mesh.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if who == "tentacle":
        line = [V(((x - 1601) / 539, 0, (635 - y) / 535)) for x, y in TENTACLE]
        bones = [("t%d" % i, "t%d" % (i - 1) if i else None, line[i], line[i + 1]) for i in range(len(line) - 1)]
        rig = skeleton(bones)
        bind(mesh, rig)
        for name in ("Sway", "Curl", "Snake"):
            def places(f, name=name):
                out, at, t = {}, line[0].copy(), Matrix.Identity(3)
                for i, (bend, out_) in enumerate(arm_moves(name, f * BEATS / FRAMES, len(bones))):
                    t = t @ ry(bend) @ rx(out_)
                    out["t%d" % i] = (t, at)
                    at = at + t @ (line[i + 1] - line[i])
                return out
            film(rig, name, places)
    else:
        figure = FIGURES[who]
        rig = skeleton(body(figure))
        (bind_soft if who == "astronaut" else bind)(mesh, rig)
        for name, moves in SUITED if who == "astronaut" else DANCES:
            film(rig, name, lambda f, moves=moves: stand(figure, moves(f * BEATS / FRAMES)))
    if len(a) > 3:
        sheet(rig, a[3])
    bpy.ops.export_scene.gltf(filepath=target, export_format="GLB", export_yup=True, export_animations=True, export_animation_mode="NLA_TRACKS",
                              export_force_sampling=False, export_image_format="AUTO", export_skins=True, export_def_bones=False, export_optimize_animation_size=True)


def sheet(rig, path):
    """Eight moments of every dance, to look at."""
    s = bpy.context.scene
    s.render.engine, s.display.shading.color_type, s.display.shading.light = "BLENDER_WORKBENCH", "TEXTURE", "FLAT"
    s.render.resolution_x = s.render.resolution_y = 300
    mesh = next(o for o in s.objects if o.type == "MESH")
    box = [mesh.matrix_world @ V(c) for c in mesh.bound_box]
    low, high = min(p.z for p in box), max(p.z for p in box)
    cam = bpy.data.cameras.new("c")
    cam.type, cam.ortho_scale = "ORTHO", (high - low) * 1.45
    eye = bpy.data.objects.new("c", cam)
    s.collection.objects.link(eye)
    s.camera, eye.rotation_euler = eye, (turn(82), 0, turn(28))
    eye.location = V((sum(p.x for p in box) / 8, sum(p.y for p in box) / 8, (low + high) / 2 + .06 * (high - low))) + eye.rotation_euler.to_matrix() @ V((0, 0, 6))
    n = 0
    for k, track in enumerate(rig.animation_data.nla_tracks):
        for t in rig.animation_data.nla_tracks:
            t.mute = t != track
        for i in range(8):
            s.frame_set(int(i * FRAMES / 8 + (FRAMES / 16 if i % 2 else 0)))
            s.render.filepath = "%s.%d%d.png" % (path, k, i)
            bpy.ops.render.render(write_still=True)
            n += 1
    for t in rig.animation_data.nla_tracks:
        t.mute = True
    s.frame_set(0)
    bpy.data.objects.remove(eye)


main()
