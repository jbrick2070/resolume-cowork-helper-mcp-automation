"""The pen all schematics are drawn with.

A sheet is 1920 x 1080 and is saved as orders for the Path Picture plugin (look "Schematic"), not as a finished picture:
red = how much ink, green = when it is drawn, blue = what it is (OUTLINE, SIGNAL or LETTER). The plugin gives it the
composition's colour, draws it stroke by stroke and lets light run along the SIGNAL lines, always in the order they were
drawn. So: draw things in the order they should appear, and every signal line from where it starts to where it ends.

    from pen import Sheet
    s = Sheet("turntable")
    s.rect(60, 170, 900, 700, r=20, fill=.12)
    s.wire([(960, 400), (1200, 400)])
    s.label(300, 100, "PLATTER", to=(400, 250))
    s.save()                      # out/turntable.png for the plugin, out/turntable.view.png to look at
"""
import math
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt

W, H, FINE = 1920, 1080, 2
OUTLINE, SIGNAL, LETTER = 0, 128, 255
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
FONT = r"C:\Windows\Fonts\bahnschrift.ttf"
LEAST = 40                        # the smallest lettering, in pixels of the sheet
_fonts = {}


def font(size, face="Bold SemiCondensed"):
    if (size, face) not in _fonts:
        f = ImageFont.truetype(FONT, round(size * FINE))
        f.set_variation_by_name(face)
        _fonts[size, face] = f
    return _fonts[size, face]


def arc_points(x, y, rx, ry, start, end, step=5.0):
    """Points on an ellipse. Degrees run clockwise from 3 o'clock, as on a screen."""
    n = max(4, int(abs(math.radians(end - start)) * max(rx, ry) / step))
    return [(x + rx * math.cos(math.radians(start + (end - start) * i / n)), y + ry * math.sin(math.radians(start + (end - start) * i / n)))
            for i in range(n + 1)]


def bezier(a, b, c, d, n=40):
    return [tuple((1 - t) ** 3 * a[k] + 3 * (1 - t) ** 2 * t * b[k] + 3 * (1 - t) * t * t * c[k] + t ** 3 * d[k] for k in (0, 1))
            for t in (i / n for i in range(n + 1))]


def smooth(points, n=14):
    """A soft curve through all points."""
    p = [points[0]] + list(points) + [points[-1]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for j in range(n):
            t = j / n
            out.append(tuple(.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3)
                             for k in (0, 1)))
    return out + [points[-1]]


def turned(points, angle, about):
    c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    return [(about[0] + (x - about[0]) * c - (y - about[1]) * s, about[1] + (x - about[0]) * s + (y - about[1]) * c) for x, y in points]


class Sheet:
    def __init__(self, name):
        self.name, self.strokes, self.clock, self.words = name, [], 0.0, []

    def _add(self, what, length, **more):
        start = self.clock
        self.clock += 60 + length ** .8 if not more.pop("still", False) else 0
        self.strokes.append(dict(what=what, start=start, end=self.clock, **more))

    # ---- lines
    def line(self, points, w=4, kind=OUTLINE, ink=1.0, dash=None, close=False):
        """A line through the points. dash=(on, off) in pixels."""
        points = [tuple(map(float, p)) for p in points]
        if close:
            points.append(points[0])
        self._add("line", sum(math.dist(a, b) for a, b in zip(points, points[1:])), points=points, w=w, kind=kind, ink=ink, dash=dash)

    def wire(self, points, w=6, arrow=True, dash=None, ink=1.0):
        """A line that carries something (sound, light, current, film): draw it in the direction it flows."""
        points = [tuple(p) for p in points]
        if not arrow:
            return self.line(points, w, SIGNAL, ink, dash)
        a, r = points[-1], 4 * w
        while len(points) > 2 and math.dist(points[-2], a) < r:      # a curve's last steps lie under the arrow
            points.pop(-2)
        b = points[-2]
        t = math.atan2(a[1] - b[1], a[0] - b[0])
        self.line(points[:-1] + [(a[0] - r * .8 * math.cos(t), a[1] - r * .8 * math.sin(t))], w, SIGNAL, ink, dash)
        t = math.degrees(t)
        self.poly(turned([(a[0], a[1]), (a[0] - r, a[1] - r * .5), (a[0] - r, a[1] + r * .5)], t, a), fill=1.0, w=0, kind=SIGNAL)

    def arc(self, x, y, r, start, end, ry=None, w=4, kind=OUTLINE, ink=1.0, dash=None):
        self.line(arc_points(x, y, r, r if ry is None else ry, start, end), w, kind, ink, dash)

    # ---- shapes; fill is how dense the inside is, 0 to 1
    def poly(self, points, fill=0.0, w=4, kind=OUTLINE, ink=1.0, hole=False):
        """hole=True first clears what is under the shape, so that it stands in front."""
        if fill or hole:
            self._add("area", 0, points=points, fill=fill, kind=kind, hole=hole, still=True)
        if w:
            self.line(points, w, kind, ink, close=True)

    def rect(self, x, y, w, h, r=0, fill=0.0, line=4, kind=OUTLINE, ink=1.0, hole=False):
        r = min(r, w / 2, h / 2)
        p = [(x, y), (x + w, y), (x + w, y + h), (x, y + h)] if r <= 0 else (
            arc_points(x + r, y + r, r, r, 180, 270) + arc_points(x + w - r, y + r, r, r, 270, 360) +
            arc_points(x + w - r, y + h - r, r, r, 0, 90) + arc_points(x + r, y + h - r, r, r, 90, 180))
        self.poly(p, fill, line, kind, ink, hole)

    def circle(self, x, y, r, ry=None, fill=0.0, w=4, kind=OUTLINE, ink=1.0, hole=False, start=-90):
        self.poly(arc_points(x, y, r, r if ry is None else ry, start, start + 360)[:-1], fill, w, kind, ink, hole)

    def dot(self, x, y, r, kind=OUTLINE):
        self.circle(x, y, r, fill=1.0, w=0, kind=kind)

    def hatch(self, points, gap=14, angle=45, w=2, ink=.7):
        """Slanted lines inside a polygon: the sign for something that has been cut through."""
        about = (W / 2, H / 2)
        flat = turned(points, -angle, about)
        ys = [p[1] for p in flat]
        y = min(ys) + gap / 2
        while y < max(ys):
            xs = sorted(a[0] + (y - a[1]) * (b[0] - a[0]) / (b[1] - a[1]) for a, b in zip(flat, flat[1:] + flat[:1]) if (a[1] <= y) != (b[1] <= y))
            for a, b in zip(xs[::2], xs[1::2]):
                self.line(turned([(a, y), (b, y)], angle, about), w, ink=ink)
            y += gap

    # ---- lettering
    def label(self, x, y, text, to=None, size=LEAST, anchor=None, w=3):
        """Capitals with their middle line at y. `to` draws a thin line from the lettering to the thing it names.
        anchor: "l" starts at x, "r" ends at x, "m" is centred; by itself it is chosen so that the lettering points away from `to`."""
        assert size >= LEAST, "lettering smaller than %d cannot be read" % LEAST
        anchor = anchor or ("m" if to is None or abs(to[0] - x) < 60 else "l" if to[0] < x else "r")
        wide = font(size).getlength(text) / FINE
        left = x - {"l": 0, "m": wide / 2, "r": wide}[anchor]
        box = (left, y - size * .42, left + wide, y + size * .42)
        if to is not None:
            a = (box[0] - 8, y) if to[0] < box[0] - 8 else (box[2] + 8, y) if to[0] > box[2] + 8 else (min(max(to[0], box[0]), box[2]), box[3] + 6 if to[1] > y else box[1] - 6)
            self.line([a, to], w, ink=.75)
            self.dot(to[0], to[1], 6)
        self.words.append((box, text))
        self._add("text", wide, at=(left, y), text=text, size=size, box=box, kind=LETTER)

    # ---- output
    def _draw(self):
        size = (W * FINE, H * FINE)
        ink, when, kind = (Image.new("L", size, 0) for _ in range(3))
        known = Image.new("L", size, 0)
        I, T, K, N = (ImageDraw.Draw(i) for i in (ink, when, kind, known))
        total = self.clock or 1.0
        z = lambda p: [(x * FINE, y * FINE) for x, y in p]

        def orders(shape, t, k):
            shape(T, round(255 * min(t, 1.0)))
            shape(K, k)
            shape(N, 255)
        for s in self.strokes:
            t0, t1 = s["start"] / total, s["end"] / total
            if s["what"] == "area":
                p = z(s["points"])
                if s["hole"]:
                    I.polygon(p, fill=0)
                if s["fill"]:
                    xs, ys = [q[0] for q in p], [q[1] for q in p]
                    x0, y0, x1, y1 = max(0, int(min(xs))), max(0, int(min(ys))), min(size[0], int(max(xs)) + 2), min(size[1], int(max(ys)) + 2)
                    layer = Image.new("L", (max(1, x1 - x0), max(1, y1 - y0)), 0)
                    ImageDraw.Draw(layer).polygon([(x - x0, y - y0) for x, y in p], fill=round(255 * s["fill"]))
                    ink.paste(ImageChops.lighter(layer, ink.crop((x0, y0, x0 + layer.width, y0 + layer.height))), (x0, y0))
                orders(lambda d, v: d.polygon(p, fill=v), t0, s["kind"])
            elif s["what"] == "text":
                f = font(s["size"])
                x, y = s["at"][0] * FINE, s["at"][1] * FINE
                b = s["box"]
                pad = [(b[0] - 5) * FINE, (b[1] - 3) * FINE, (b[2] + 5) * FINE, (b[3] + 3) * FINE]
                I.rectangle(pad, fill=0)
                I.text((x, y), s["text"], fill=255, font=f, anchor="lm")
                n = 24
                for i in range(n):
                    a, c = pad[0] + (pad[2] - pad[0]) * i / n, pad[0] + (pad[2] - pad[0]) * (i + 1) / n
                    orders(lambda d, v: d.rectangle([a, pad[1], c, pad[3]], fill=v), t0 + (t1 - t0) * i / n, LETTER)
            else:
                pts, w, level = z(s["points"]), max(1, round(s["w"] * FINE)), round(255 * s["ink"])
                length = sum(math.dist(a, b) for a, b in zip(pts, pts[1:])) or 1.0
                done, on = 0.0, s["dash"]
                for a, b in zip(pts, pts[1:]):
                    d = math.dist(a, b)
                    n = max(1, int(d // (8 * FINE)))
                    for i in range(n):
                        p, q = (tuple(a[k] + (b[k] - a[k]) * j / n for k in (0, 1)) for j in (i, i + 1))
                        at = done + d * (i + .5) / n
                        if on and at / FINE % sum(on) > on[0]:
                            continue
                        I.line([p, q], fill=level, width=w)
                        if w > 3 and i == 0:                  # round corners
                            I.ellipse([p[0] - w / 2 + 1, p[1] - w / 2 + 1, p[0] + w / 2 - 1, p[1] + w / 2 - 1], fill=level)
                        orders(lambda e, v: e.line([p, q], fill=v, width=w + 2 * FINE), t0 + (t1 - t0) * at / length, s["kind"])
                    done += d
        # Where nothing is drawn, the nearest stroke's orders go on, so that a soft edge never mixes two orders.
        near = distance_transform_edt(np.asarray(known)[::FINE, ::FINE] == 0, return_distances=False, return_indices=True)
        ink = np.asarray(ink.resize((W, H), Image.BOX))
        return ink, np.asarray(when)[::FINE, ::FINE][tuple(near)], np.asarray(kind)[::FINE, ::FINE][tuple(near)]

    def problems(self):
        """Lettering that leaves the sheet or runs into other lettering."""
        out = []
        for i, (a, text) in enumerate(self.words):
            if a[0] < 20 or a[1] < 16 or a[2] > W - 20 or a[3] > H - 16:
                out.append("%r leaves the sheet" % text)
            out += ["%r touches %r" % (text, other) for b, other in self.words[:i] if a[0] < b[2] + 8 and b[0] < a[2] + 8 and a[1] < b[3] + 4 and b[1] < a[3] + 4]
        return out

    def save(self, colour=(.45, .85, 1.0)):
        os.makedirs(OUT, exist_ok=True)
        ink, when, kind = self._draw()
        Image.fromarray(np.dstack([ink, when, kind])).save(os.path.join(OUT, self.name + ".png"))
        i, k = ink[..., None] / 255.0, kind[..., None] / 255.0
        c = np.where(k > .8, (1, .98, .94), np.where(k > .3, (1.0, .72, .35), colour))
        view = np.array((14, 24, 34)) * (1 - i) + 255 * c * i
        Image.fromarray(view.clip(0, 255).astype("uint8")).save(os.path.join(OUT, self.name + ".view.png"))
        bad = self.problems()
        print(self.name, "%d strokes, %d labels" % (len(self.strokes), len(self.words)), "; ".join(bad) or "lettering fits")
        return not bad
