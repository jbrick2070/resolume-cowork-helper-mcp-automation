"""Slow down everything that flashes too fast in a composition, in place.

    python -m resolume_build.calm_strobes "some.avc" [--out copy.avc]

For the older comps that no builder rebuilds (Live Gen, Orbit Gen, Telemetry). A Stroboscope clip saved without a
Frequency runs at Avenue's default 0.5, far above three flashes a second. This sets the frequency the packs use, turns
Fade on, so it swells instead of blinking, and caps the clip's opacity, also where the music drives it. A clip with the
Strobe effect gets the same caps, and a saturated red becomes amber.

Infinite Zoom pulses about 100 x Zoom times a second (measured on 7.29), so its default 0.05 is five flashes a second. It is
held to one. Safe to repeat.
"""
import argparse
import re

from .kinetic import PARAM_CAPS, is_saturated_red, soften_red

FREQUENCY = 0.08
EFFECT = 0.35            # the Strobe effect's own Frequency, the cap the packs use
OPACITY = 0.45
ZOOM = PARAM_CAPS["Infinite Zoom", "Zoom"]
CLIP = re.compile(r"<Clip .*?</Clip>", re.S)
SOURCE = re.compile(r'(<RenderPass name="StroboscopeGenerator"[^>]*>\s*<Params name="Params">)(.*?)(</Params>\s*</RenderPass>)', re.S)
FADER = re.compile(r'<VideoTrack name="VideoTrack">\s*<Params name="Params">\s*(?=<ParamRange name="Opacity")')
STROBE = re.compile(r'<RenderPass name="Strobe" type="Strobe"[^>]*?(?:/>|>.*?</RenderPass>)', re.S)
TRAVEL = re.compile(r'<RenderPass name="InfiniteZoom" type="InfiniteZoom"[^>]*?(?:/>|>.*?</RenderPass>)', re.S)
COLOUR = re.compile(r'(<ParamColor name="Color[^>]*? value=")(\d+)("[^>]*? color=")(\d+)(")')


def _amber(m):
    abgr = int(m.group(2))
    red = "#%02x%02x%02x" % (abgr & 255, abgr >> 8 & 255, abgr >> 16 & 255)
    if not is_saturated_red(red):
        return m.group(0)
    r, g, b = (int(soften_red(red)[i:i + 2], 16) for i in (1, 3, 5))
    new = str(abgr >> 24 << 24 | b << 16 | g << 8 | r)
    return m.group(1) + new + m.group(3) + new + m.group(5)


def _source(m):
    head, body, tail = m.groups()
    body = COLOUR.sub(_amber, body)
    body = re.sub(r'\s*<ParamRange name="Frequency"[^>]*?(?:/>|>.*?</ParamRange>)', "", body, count=1, flags=re.S)
    body = re.sub(r'\s*<Param name="Fade"[^>]*/>', "", body, count=1)
    return (head + '<ParamRange name="Frequency" T="DOUBLE" default="0.5" value="%s">'
            '<PhaseSourceStatic name="PhaseSourceStatic"/></ParamRange>'
            '<Param name="Fade" T="BOOL" default="0" value="1"/>' % FREQUENCY + body + tail)


def _end(text, start):
    """Where the <ParamRange> that begins at `start` ends; they nest."""
    depth = 0
    for m in re.compile(r"<ParamRange\b[^>]*?(/?)>|</ParamRange>").finditer(text, start):
        depth += 0 if m.group(1) else -1 if m.group(0)[1] == "/" else 1
        if depth == 0:
            return m.end()
    raise ValueError("a ParamRange that never closes")


def _cap(text, start, most, always=False, least=0.0):
    """Hold the <ParamRange> at `start` between `least` and `most`: its value, and the range the music or a knob sweeps."""
    def held(v):
        return min(most, max(least, float(v)))
    end = _end(text, start)
    head, body = re.match(r"(<ParamRange[^>]*?)/?>(.*)", text[start:end], re.S).groups()
    body = body[:-len("</ParamRange>")] if body else '<PhaseSourceStatic name="PhaseSourceStatic"/>'
    value = float(re.search(r'\bvalue="([^"]*)"', head).group(1))
    if held(value) != value:
        head = re.sub(r'\bvalue="[^"]*"', 'value="%s"' % held(value), head)
    sweep = re.search(r'<ValueRange name="startStop" min="([^"]*)" max="([^"]*)"\s*/>\s*$', body)
    if sweep and any(held(v) != float(v) for v in sweep.groups()):
        low, high = map(held, sweep.groups())
        body = body[:sweep.start()] + '<ValueRange name="startStop" min="%s" max="%s"/>' % (low, high)
    elif not sweep and (always or not body.lstrip().startswith("<PhaseSourceStatic")):       # without one it sweeps 0 to 1
        body += '<ValueRange name="startStop" min="0" max="%s"/>' % most
    return text[:start] + head + ">" + body + "</ParamRange>" + text[end:]


def _dim(clip):
    if not FADER.search(clip):                                   # saved at its default, fully open
        fader = '<ParamRange name="Opacity" T="DOUBLE" default="1" value="1"><PhaseSourceStatic name="PhaseSourceStatic"/></ParamRange>'
        clip = re.sub(r'<VideoTrack name="VideoTrack">\s*<Params name="Params">\s*', lambda m: m.group(0) + fader, clip, count=1)
    return _cap(clip, FADER.search(clip).end(), OPACITY, always=True)


def _written(fx, name, default, value, least=0.0):
    """The effect with this parameter in it: Avenue leaves out one that is at its default."""
    if fx.endswith("/>") and fx.count("<") == 1:
        fx = fx[:-2].rstrip() + "></RenderPass>"
    if "<Params " not in fx:
        fx = fx.replace(">", '><Params name="Params"></Params>', 1)
    if '<ParamRange name="%s"' % name not in fx:
        fx = fx.replace('<Params name="Params">', '<Params name="Params"><ParamRange name="%s" T="DOUBLE" default="%s" '
                        'value="%s"><PhaseSourceStatic name="PhaseSourceStatic"/></ParamRange>' % (name, default, value), 1)
    return _cap(fx, fx.index('<ParamRange name="%s"' % name), value, least=least)


def _effect(m):
    """The Strobe effect: capped, never red, and with its Frequency written out, because the default is too fast."""
    return _written(COLOUR.sub(_amber, m.group(0)), "Frequency", "0.5", EFFECT)


def _travel(m):
    return _written(m.group(0), "Zoom", "0.05", ZOOM, least=-ZOOM)          # it runs both ways


def patch(text):
    n = 0

    def clip(m):
        nonlocal n
        body = m.group(0)
        if 'name="StroboscopeGenerator"' in body:
            body, sources = SOURCE.subn(_source, body)
            assert sources == 1, "a Stroboscope clip in an unknown shape"
        elif not STROBE.search(body):
            return body
        n += 1
        return _dim(body)
    text = CLIP.sub(clip, text)
    return TRAVEL.sub(_travel, STROBE.sub(_effect, text)), n


def main():
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument("avc")
    a.add_argument("--out")
    a = a.parse_args()
    text = open(a.avc, encoding="utf-8", newline="").read()
    done, n = patch(text)
    assert patch(done)[0] == done, "not safe to repeat"
    with open(a.out or a.avc, "w", encoding="utf-8", newline="") as f:
        f.write(done)
    print("%s: %d strobe clips" % (a.out or a.avc, n))


if __name__ == "__main__":
    main()
