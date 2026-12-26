"""An hourglass on a turned frame: 32 cm high, 17 cm across; 1 unit = 10 cm. Two bulbs 11 cm wide joined by a neck
with a 3 mm hole. Loose dry sand rests at about 33 degrees: a cone below, a dip of the same angle above."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shop import *
from mathutils import noise


def painted(name, metal, rough):
    """A material that takes its colour from the corners of the mesh."""
    m = material(name, (1, 1, 1), metal, rough)
    n = m.node_tree.nodes.new("ShaderNodeVertexColor")
    n.layer_name = "Col"
    m.node_tree.links.new(n.outputs["Color"], next(b for b in m.node_tree.nodes if b.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


def paint(o, mat, colour):
    bpy.context.view_layer.update()
    c = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for v in o.data.vertices:
        c.data[v.index].color = (*colour(o.matrix_world @ v.co), 1)
    o.data.materials.clear()
    o.data.materials.append(mat)
    return o


mix = lambda a, b, t: tuple(p + (q - p) * min(1, max(0, t)) for p, q in zip(a, b))
timber = painted("mahogany", 0, .30)
grit = painted("sand", 0, .95)
bulb = material("bulb glass", (.80, .90, .92), 0, .05, clear=.05)
LIGHT, DARK = (.150, .042, .013), (.040, .011, .004)


def grain_flat(p):
    a = p.x + .25 * noise.noise((p.x * .8, p.y * .5, 3))
    return mix(DARK, LIGHT, .5 + .36 * math.sin(24 * a) + .4 * noise.noise((a * 16, p.y * .6, 7)))


def grain_up(p):
    a = math.atan2(p.y, p.x)
    return mix(DARK, LIGHT, .5 + .35 * math.sin(5 * a + 4 * noise.noise((p.x * 2, p.y * 2, p.z * .5))) + .4 * noise.noise((p.x * 14, p.y * 14, p.z * .7)))


def fine(profile, step):
    """More rows in a profile, so that there are corners to paint."""
    out = [profile[0]]
    for a, b in zip(profile, profile[1:]):
        n = max(1, int(math.dist(a, b) / step))
        out += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(1, n + 1)]
    return out


# ---- the two boards, turned, with a brass band let in
plate = [(0, 0), (.70, 0), (.74, .02), (.80, .02), (.84, .0), (.86, .0), (.88, .03), (.90, .06), (.875, .10), (.86, .115), (.86, .135), (.835, .165), (.80, .185), (.755, .20), (.73, .20), (.73, .185), (.60, .185), (.58, .20), (0, .20)]
low = lathe("Lower board", (0, 0, -1.60), fine(plate, .05), wood, sides=128)
top = lathe("Upper board", (0, 0, 1.60), fine(plate, .05), wood, axis="-Z", sides=128)
for o in (low, top):
    paint(o, timber, grain_flat)
for name, z, ax in (("Lower band", -1.60, "Z"), ("Upper band", 1.60, "-Z")):
    lathe(name, (0, 0, z), [(.862, .112), (.880, .114), (.880, .137), (.858, .139)] + [(.850, .125), (.862, .112)], brass, axis=ax, sides=128)
join("Feet", [o for i in range(3) for o in [lathe("ft%d" % i, (.64 * math.cos(math.radians(30 + 120 * i)), .64 * math.sin(math.radians(30 + 120 * i)), -1.70), [(0, 0), (.07, 0), (.105, .03), (.115, .06), (.09, .095), (.06, .105), (0, .105)], brass, sides=40)]])
lathe("Top knob", (0, 0, 1.59), [(0, 0), (.30, 0), (.30, .03), (.24, .045), (.10, .055), (.07, .08), (.06, .11), (.09, .13), (.115, .165), (.115, .19), (.09, .225), (.05, .24), (0, .243)], brass, sides=64)
lathe("Medallion", (0, 0, -1.59), [(0, 0), (.30, 0), (.30, .02), (.26, .03), (.24, .02), (.20, .02), (.10, .035), (0, .04)], brass, axis="-Z", sides=64)

# ---- three turned columns with brass collars and nuts
H = 1.41
half = [(.050, .0), (.050, .06), (.060, .10), (.085, .15), (.096, .21), (.090, .27), (.066, .33), (.050, .37), (.050, .385), (.074, .395), (.082, .415), (.074, .435), (.052, .445), (.047, .47), (.056, .60), (.070, .80), (.078, .97), (.072, 1.06), (.054, 1.10), (.054, 1.115), (.078, 1.125), (.086, 1.15), (.078, 1.175), (.055, 1.185), (.055, 1.20), (.070, 1.23), (.074, 1.28), (.070, 1.33), (.070, H)]
half[0] = (.062, 0)
half[1] = (.055, .03)
spindle = [(r, -z) for r, z in reversed(half)] + half[1:]
spots = [(.70 * math.cos(math.radians(90 + 120 * i)), .70 * math.sin(math.radians(90 + 120 * i))) for i in range(3)]
for i, (x, y) in enumerate(spots):
    paint(lathe("Column %d" % (i + 1), (x, y, 0), [(0, -H)] + fine(spindle, .06) + [(0, H)], wood, sides=40), timber, lambda p, x=x, y=y: grain_up(p - Vector((x, y, 0))))
    ring("Column ring %d" % (i + 1), (x, y, 0), .066, .014, brass, sides=40, around=10)
    for s, z, ax in (("lower", -1.42, "Z"), ("upper", 1.42, "-Z")):
        lathe("Column %s collar %d" % (s, i + 1), (x, y, z), [(.05, .0), (.112, .0), (.116, .02), (.100, .045), (.082, .055), (.05, .055), (.05, 0)], brass, axis=ax, sides=40)
    for s, z, ax in (("lower", -1.60, "-Z"), ("upper", 1.60, "Z")):
        nut = lathe("Column %s nut %d" % (s, i + 1), (x, y, z), [(0, -.02), (.055, -.02), (.055, .012), (.040, .034), (0, .040)], brass, axis=ax, sides=6 * 4)

# ---- the glass: one wall, with an inside and an outside
R, NECK, END = .555, .040, 1.30
def shape_of(z):
    """Radius of the glass at a height above the neck."""
    t = z / END
    if t < .62:
        s = t / .62
        return NECK + (R - NECK) * (3 * s ** 1.75 - 2 * s ** 2.65) if s < 1 else R
    s = (t - .62) / .38
    return R * math.sqrt(max(0, 1 - (s * .86) ** 2.6))
rows = [END * i / 44 for i in range(45)]
outside = [(shape_of(z), z) for z in rows]
prof = [(r, -z) for r, z in reversed(outside)] + outside[1:]
lathe("Glass", (0, 0, 0), prof, bulb, sides=96)
lathe("Neck band", (0, 0, 0), [(.052, -.075), (.080, -.075), (.092, -.055), (.080, -.036), (.092, -.018), (.100, 0), (.092, .018), (.080, .036), (.092, .055), (.080, .075), (.052, .075), (.052, -.075)], brass, sides=64)
end_r = shape_of(END)
for name, z, ax in (("Lower cup", -1.42, "Z"), ("Upper cup", 1.42, "-Z")):
    lathe(name, (0, 0, z), [(0, 0), (.50, 0), (.52, .015), (.52, .035), (.47, .05), (.45, .075), (.455, .105), (.44, .125), (.415, .13), (.40, .12), (.40, .06), (0, .06)], brass, sides=96, axis=ax)

# ---- the sand
def speckle(p):
    t = .5 + .9 * noise.noise((p.x * 60, p.y * 60, p.z * 60)) + .35 * noise.noise((p.x * 6, p.y * 6, p.z * 6))
    return mix((.40, .215, .075), (.60, .355, .135), t)
def heap(name, line, seed, rough=.006):
    """A turned heap whose upper side is grainy."""
    o = lathe(name, (0, 0, 0), line, grit, sides=120)
    for v in o.data.vertices:
        r = math.hypot(v.co.x, v.co.y)
        if r > .02:
            k = noise.noise((v.co.x * 30, v.co.y * 30, v.co.z * 30 + seed)) * rough + noise.noise((v.co.x * 5, v.co.y * 5, seed)) * rough * 1.8
            v.co.z += k
            if (o.matrix_world @ v.co).z:
                v.co.x *= 1 - abs(k) * .8
                v.co.y *= 1 - abs(k) * .8
    return paint(o, grit, speckle)
GAP, SLOPE = .016, math.tan(math.radians(33))
inner = lambda z: shape_of(abs(z)) - GAP
rim = .82                                                      # below the neck: where the heap meets the glass
line = [(0, -END + .02)] + [(inner(-END + .02) * k / 6, -END + .02) for k in range(1, 7)]
line += [(inner(z), z) for z in [-END + .02 + (END - .02 - rim) * i / 14 for i in range(1, 15)]]
edge = inner(-rim)
line += [(edge * (1 - i / 26), -rim + (edge * i / 26) * SLOPE - .035 * math.exp(-((1 - i / 26) * edge / .07) ** 2)) for i in range(1, 27)]
line[-1] = (0, line[-1][1])
heap("Sand below", line, 1)
PEAK = line[-1][1]
fill = .70                                                     # above the neck: the sand stands this high at the glass
edge = inner(fill)
line = [(0, .0)] + [(max(.012, inner(z)), z) for z in [.004 + (fill - .004) * i / 24 for i in range(25)]]
line += [(edge * (1 - i / 26), fill - (edge * i / 26) * SLOPE - .04 * math.exp(-((1 - i / 26) * edge / .06) ** 2)) for i in range(1, 27)]
line[-1] = (0, line[-1][1])
heap("Sand above", line, 5)
stream = [(.013 + .004 * noise.noise((0, 0, z * 22)) + .010 * max(0, (.2 - (z - PEAK)) / .2) ** 2, z) for z in [PEAK - .01 + (.01 - PEAK) * i / 40 for i in range(41)]]
paint(lathe("Sand stream", (0, 0, 0), [(0, PEAK - .012)] + stream + [(0, .002)], grit, sides=16), grit, speckle)
grains = []
for i in range(46):
    a, k = i * 2.39996, i / 46
    r = .03 + .13 * k
    grains.append(ball("g%d" % i, (r * math.cos(a), r * math.sin(a), PEAK - r * SLOPE + .055 + .05 * noise.noise((i * 3.7, 0, 0))), .0065, grit, sides=8))
paint(join("Flying grains", grains), grit, speckle)
finish("hourglass")
