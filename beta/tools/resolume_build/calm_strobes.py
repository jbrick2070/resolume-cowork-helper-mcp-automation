"""Hold everything that flashes in a composition under three flashes a second, in place.

    python -m resolume_build.calm_strobes "some.avc" [--out copy.avc]

The builder runs this over every file it writes, and the audit fails a file it would still change. Run it by hand on a
comp that no builder rebuilds, or one you saved in Avenue. Safe to repeat. Measured on 7.29:

  Stroboscope, Strobe    0.35 gives 0.75 flashes a second, and that is the cap. A Stroboscope clip saved without a Frequency
                         runs at Avenue's 0.5. Fade is on, so it swells instead of blinking; a saturated red becomes amber;
                         the clip stays at or below 45 %, also where the music drives it.
  Infinite Zoom          pulses about 100 x Zoom times a second, so Avenue's own 0.05 is five. Held to one.
  Tunnelines             2 x Frequency pulses a second, and 8 x where a Kaleidoscope folds the lines.
  the music              Eighth notes at 128 BPM are 4.3 hits a second. A background and an effect on a whole layer or on the
                         composition fall back in half a second or more, a picture that fades with the music in 0.8
                         seconds, so fast hits hold it up instead of flashing it. Words and small lamps may blink.
"""
import argparse
import re
import xml.etree.ElementTree as ET

from .kinetic import MAX_STROBE_OPACITY, PARAM_CAPS, SLOW_LAMP_FREQUENCY, is_saturated_red, soften_red

FREQUENCY = PARAM_CAPS["Strobe", "Frequency"]
ZOOM = PARAM_CAPS["Infinite Zoom", "Zoom"]
LINES, FOLDED = 1.4, 0.35
RELEASE, FADE = 500.0, 800.0                    # milliseconds
CLIP = re.compile(r"<Clip [^>]*>.*?</Clip>", re.S)
DECK = re.compile(r"(<Deck .*?</Deck>)", re.S)
SOURCE = re.compile(r'<RenderPass name="StroboscopeGenerator".*?</RenderPass>', re.S)
TUNNEL = re.compile(r'<RenderPass name="Tunnelines" type="WireGenerator".*?</RenderPass>', re.S)
FADER = re.compile(r'<VideoTrack name="VideoTrack">\s*<Params name="Params">\s*(?=<ParamRange name="Opacity")')
STROBE = re.compile(r'<RenderPass name="Strobe" type="Strobe"[^>]*?(?:/>|>.*?</RenderPass>)', re.S)
TRAVEL = re.compile(r'<RenderPass name="InfiniteZoom" type="InfiniteZoom"[^>]*?(?:/>|>.*?</RenderPass>)', re.S)
FALLBACK = re.compile(r'(<ParamRange name="Fallback"[^>]*? value=")([^"]*)(")')
SIZE = re.compile(r'<RenderPass name="Transform".*?<ParamRange name="Scale"[^>]*? value="([^"]*)"', re.S)
COLOUR = re.compile(r'(<ParamColor name="Color[^>]*? value=")(\d+)("[^>]*? color=")(\d+)(")')


def _amber(m):
    abgr = int(m.group(2))
    red = "#%02x%02x%02x" % (abgr & 255, abgr >> 8 & 255, abgr >> 16 & 255)
    if not is_saturated_red(red):
        return m.group(0)
    r, g, b = (int(soften_red(red)[i:i + 2], 16) for i in (1, 3, 5))
    new = str(abgr >> 24 << 24 | b << 16 | g << 8 | r)
    return m.group(1) + new + m.group(3) + new + m.group(5)


def _end(text, start):
    """Where the <ParamRange> that begins at `start` ends; they nest."""
    depth = 0
    for m in re.compile(r"<ParamRange\b[^>]*?(/?)>|</ParamRange>").finditer(text, start):
        depth += 0 if m.group(1) else -1 if m.group(0)[1] == "/" else 1
        if depth == 0:
            return m.end()
    raise ValueError("a ParamRange that never closes")


def _parts(text, start):
    """(head, body, value, the range the music or a knob sweeps or None) of the <ParamRange> at `start`."""
    head, body = re.match(r"(<ParamRange[^>]*?)\s*/?>(.*)", text[start:_end(text, start)], re.S).groups()
    body = body[:-len("</ParamRange>")] if body else '<PhaseSourceStatic name="PhaseSourceStatic"/>'
    return (head, body, float(re.search(r'\bvalue="([^"]*)"', head).group(1)),
            re.search(r'<ValueRange name="startStop" min="([^"]*)" max="([^"]*)"\s*/>\s*$', body))


def _cap(text, start, most, always=False, least=0.0):
    """Hold the <ParamRange> at `start` between `least` and `most`: its value, and the range the music or a knob sweeps."""
    def held(v):
        return min(most, max(least, float(v)))
    head, body, value, sweep = _parts(text, start)
    wild = not sweep and (always or not body.lstrip().startswith("<PhaseSourceStatic"))         # without a range it sweeps 0 to 1
    if held(value) == value and not wild and not (sweep and any(held(v) != float(v) for v in sweep.groups())):
        return text
    if held(value) != value:
        head = re.sub(r'\bvalue="[^"]*"', 'value="%s"' % held(value), head)
    if sweep:
        body = body[:sweep.start()] + '<ValueRange name="startStop" min="%s" max="%s"/>' % tuple(map(held, sweep.groups()))
    elif wild:
        body += '<ValueRange name="startStop" min="0" max="%s"/>' % most
    return text[:start] + head + ">" + body + "</ParamRange>" + text[_end(text, start):]


def reach(el, top=1.0):
    """The value furthest from zero that a <ParamRange> element reaches: as set, or where the music or a knob takes it.
    `top` is how far it sweeps without a ValueRange. audit.py judges with this too."""
    def num(v):
        try:
            return float(v)
        except (TypeError, ValueError):
            return 0.0
    values = [num(el.get("value"))]
    if any(k.tag.startswith("PhaseSource") and k.tag != "PhaseSourceStatic" for k in el):
        sweep = el.find("ValueRange")
        values += [num(sweep.get(end)) for end in ("min", "max")] if sweep is not None else [top]
    return max(map(abs, values))


def _peak(fx, name, default):
    """The highest value a parameter reaches, by itself or with the music."""
    i = fx.find('<ParamRange name="%s"' % name)
    return default if i < 0 else reach(ET.fromstring(fx[i:_end(fx, i)]))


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


def _strobe(m):
    """The Strobe effect: capped, never red, and with its Frequency written out, because the default is too fast."""
    return _written(COLOUR.sub(_amber, m.group(0)), "Frequency", "0.5", FREQUENCY)


def _source(m):
    lamp = _strobe(m)
    if 'name="Fade"' not in lamp:
        lamp = lamp.replace('<Params name="Params">', '<Params name="Params"><Param name="Fade" T="BOOL" default="0" value="1"/>', 1)
    return re.sub(r'(<Param name="Fade"[^>]*? value=")0(")', r"\g<1>1\2", lamp)


def _travel(m):
    return _written(m.group(0), "Zoom", "0.05", ZOOM, least=-ZOOM)          # it runs both ways


def _dim(clip):
    if not FADER.search(clip):                                   # saved at its default, fully open
        fader = '<ParamRange name="Opacity" T="DOUBLE" default="1" value="1"><PhaseSourceStatic name="PhaseSourceStatic"/></ParamRange>'
        clip = re.sub(r'<VideoTrack name="VideoTrack">\s*<Params name="Params">\s*', lambda m: m.group(0) + fader, clip, count=1)
    return _cap(clip, FADER.search(clip).end(), MAX_STROBE_OPACITY, always=True)


def _slow(text, least):
    return FALLBACK.sub(lambda m: m.group(0) if float(m.group(2)) >= least else m.group(1) + str(least) + m.group(3), text)


def _clip(m):
    clip = m.group(0)
    if 'name="StroboscopeGenerator"' in clip:
        clip, n = SOURCE.subn(_source, clip)
        assert n == 1, "a Stroboscope clip in an unknown shape"
        if _peak(SOURCE.search(clip).group(0), "Frequency", 0.5) > SLOW_LAMP_FREQUENCY:        # a slower one is a lamp that breathes
            clip = _dim(clip)
    elif STROBE.search(clip):
        clip = _dim(clip)
    most = FOLDED if '<RenderPass name="Kaleidoscope"' in clip else LINES
    clip = TUNNEL.sub(lambda t: t.group(0) if _peak(t.group(0), "Frequency", 0.08) <= most
                      else _written(t.group(0), "Frequency", "0.08", most), clip)
    fader, size = FADER.search(clip), SIZE.search(clip)
    if fader and "TextGenerator" not in clip and not (size and float(size.group(1)) < 50.0):
        i, j = fader.end(), _end(clip, fader.end())
        sweep = _parts(clip, i)[3]
        if "<PhaseSourceFFT" in clip[i:j] and (not sweep or abs(float(sweep.group(2)) - float(sweep.group(1))) > 0.1):
            clip = clip[:i] + _slow(clip[i:j], FADE) + clip[j:]
    bed = re.match(r'<Clip [^>]*?layerIndex="0"', clip)
    return _slow(clip, RELEASE) if bed else clip


def patch(text):
    text = TRAVEL.sub(_travel, STROBE.sub(_strobe, CLIP.sub(_clip, text)))
    return "".join(part if i % 2 else _slow(part, RELEASE) for i, part in enumerate(DECK.split(text)))


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("avc")
    a.add_argument("--out")
    a = a.parse_args()
    text = open(a.avc, encoding="utf-8", newline="").read()
    done = patch(text)
    assert patch(done) == done, "not safe to repeat"
    with open(a.out or a.avc, "w", encoding="utf-8", newline="") as f:
        f.write(done)
    print("%s: %s" % (a.out or a.avc, "calm already" if done == text else "calmed"))


if __name__ == "__main__":
    main()
