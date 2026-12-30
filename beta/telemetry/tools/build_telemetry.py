# build_telemetry.py - generate "Res React Telemetry.avc" (The Measuring Room).
# NEW FILE ONLY. Reads telemetry_content.py read-only; never touches any
# existing composition or preset. Byte-level latin-1 round trip; non-ASCII text
# is UTF-8 encoded then carried as latin-1, exactly as the Lexicon builds do.
#
# Five decks = five instruments that measure the room's audio. Five layers =
# PAPER / TRACE / NEEDLE / STAMP / READOUT. 200 clips: 185 Text Block cells
# (block-element raster typography), plus per deck one StaticGenerator (SNOW),
# one StroboscopeGenerator (PILOT) and one ShaperGenerator (CAL DIAL) - all
# native sources, no media, no FFGL, no Wire.
#
# Serializer provenance: every emitted block clones a rig-saved donor shape -
# clip wrapper / Text Block / dashboard / FFT / Bloom / WaveWarp from the
# Lexicon II build (itself cloned from rig files), Shaper / Static /
# Stroboscope generator blocks from "Res React Orbit Gen.avc" and "Res React
# Live Gen.avc", Transform-with-params from "APC40_Visual_QA_148.avc".
import os, re, shutil, sys, io
import xml.etree.ElementTree as ET
from telemetry_content import DECKS, COLUMNS, GRID

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'compositions', 'Res React Telemetry.avc')
MANIFEST = os.path.join(HERE, '..', 'docs', '_grid_manifest.tsv')
COMP_NAME = 'Res React Telemetry'
MIDI_PRESET = 'APC 40 MK II - Telemetry v1'

# The font for the drawn cells. Avenue's default (Arial) lacks 9 of the 24
# non-ASCII glyphs this pack draws with and showed them as empty boxes on the
# rig; Cascadia Mono holds all 24 and drew EKG TRACE c1 correctly in a live
# trial. It is also monospaced, which is what a character-cell raster wants:
# the graph paper lines up. Only cells drawn with block elements or box drawing
# (paper, traces, meters, test cards) get it; word cells keep Avenue's default
# Arial Bold, the type seen on the rig. Every word line is fitted for both
# fonts. The Font shape is cloned from rig-saved Text Blocks ("The Library And
# The Hand - GUSTO.avc"). Set FONT = None to go back to Avenue's default font.
FONT = 'Cascadia Mono'
FONT_STYLE = None       # None = Avenue's default (Bold), as in the live trial;
                        # 'Regular' writes the donor's Font + Style pair.

# Last resort for a machine that does not have FONT installed and still shows
# boxes: flip to True and rebuild, every glyph has a plain-ASCII stand-in.
ASCII_FALLBACK = False
FALLBACK = {
    '█': '#', '▓': '%', '▒': ':', '░': '.',
    '▁': '_', '▂': '_', '▃': '-', '▄': '-', '▅': '=', '▆': '=', '▇': '#',
    '▀': '-', '▌': '|', '▐': '|', '▛': '+', '▜': '+', '▙': '+', '▟': '+',
    '─': '-', '│': '|', '┼': '+', '╱': '/', '▲': '^', '·': '.', '˙': "'",
    '—': '-', '▸': '>',
}

# ---------------------------------------------------------------- id factory
_id = [1786500000000]
def nid():
    _id[0] += 1
    return str(_id[0])

# ---------------------------------------------------------------- helpers
def u(s):
    """Carry a python str into the latin-1 byte stream as UTF-8 bytes."""
    return s.encode('utf-8').decode('latin-1')

def esc(s):
    return (s.replace('&', '&amp;').replace('<', '&lt;')
             .replace('>', '&gt;').replace('"', '&quot;'))

def abgr(r, g, b, a=255):
    return (a << 24) | (b << 16) | (g << 8) | r

def deglyph(s):
    if not ASCII_FALLBACK:
        return s
    return ''.join(FALLBACK.get(ch, ch) for ch in s)

# ---------------------------------------------------------------- geometry
# (row, blendName, blendType, posY, sizeCap, wrapChars, bandPx, glow, alpha)
ROWS = ['PAPER', 'TRACE', 'NEEDLE', 'STAMP', 'READOUT']   # layer 1..5
# posY is the row centre and bandPx the height the row may occupy around it
# (ink plus glow). The four rows above the paper own stacked, separate bands,
# so no cell can reach into its neighbour: READOUT -505..-355, TRACE -330..-30,
# NEEDLE 5..195, STAMP 205..495 (px from the frame centre, +Y down, frame
# +-540). PAPER is the bed and lies under all of them on purpose. Two kinds of
# cell carry their own band in telemetry_content.py (the VU meter columns and
# the three-line TEST CARD); the layout proof at the end checks those against
# their actual neighbours, column by column.
LAYERS = {
    'PAPER':   ('Alpha',  'A006',    0.0, 2.20, 44, 960, 0.15, 0xC4),
    'TRACE':   ('Screen', 'A012', -180.0, 2.00, 34, 300, 0.35, 0xFF),
    'NEEDLE':  ('Screen', 'A012',  100.0, 1.30, 26, 190, 0.35, 0xFF),
    'STAMP':   ('Add',    'A005',  350.0, 2.00, 30, 290, 0.60, 0xFF),
    'READOUT': ('Screen', 'A012', -430.0, 1.20, 26, 150, 0.35, 0xFF),
}
STACKED = ('TRACE', 'NEEDLE', 'STAMP', 'READOUT')   # rows that must not touch

# The two non-text cells that live in a row get the row's place through the
# clip Transform (the Text Block's own Position Y only exists on text):
# PILOT is a lamp in the STAMP band, CAL DIAL a dial in the NEEDLE band.
LAMP_SCALE = 12.0       # % of the 1920x1080 strobe field -> about 230 x 130 px
DIAL_SCALE = 17.0       # % of the Shaper's own size
DIAL_PX_AT_100 = 970.0  # rig frame d1c8_L3: the ring's ink is 960 x 969 px

# Text colour per (deck, row) - the five instruments each get a face.
PALETTE = {
 'THE EKG':       {'PAPER': (0x1E, 0x5A, 0x22), 'TRACE': (0x39, 0xFF, 0x14),
                   'NEEDLE': (0xB4, 0xFF, 0x9E), 'STAMP': (0xF0, 0xFF, 0x50),
                   'READOUT': (0xD8, 0xFF, 0xC8)},
 'THE RICHTER':   {'PAPER': (0x6A, 0x5A, 0x40), 'TRACE': (0xF5, 0xE9, 0xD0),
                   'NEEDLE': (0xE0, 0xC8, 0x90), 'STAMP': (0xFF, 0x3C, 0x28),
                   'READOUT': (0xF5, 0xE9, 0xD0)},
 'THE VU':        {'PAPER': (0x5A, 0x46, 0x14), 'TRACE': (0xFF, 0xB0, 0x20),
                   'NEEDLE': (0xFF, 0xD0, 0x60), 'STAMP': (0xFF, 0x2A, 0x2A),
                   'READOUT': (0xFF, 0xE6, 0xA0)},
 'THE POLYGRAPH': {'PAPER': (0x3C, 0x50, 0x6E), 'TRACE': (0x46, 0xA0, 0xFF),
                   'NEEDLE': (0x9E, 0xC8, 0xFF), 'STAMP': (0xFF, 0x30, 0x30),
                   'READOUT': (0xD2, 0xE6, 0xFF)},
 'THE GEIGER':    {'PAPER': (0x50, 0x46, 0x0A), 'TRACE': (0xFF, 0xE0, 0x20),
                   'NEEDLE': (0xFF, 0xF0, 0x8C), 'STAMP': (0xFF, 0x8C, 0x00),
                   'READOUT': (0xFF, 0xF4, 0xC8)},
}

# ---------------------------------------------------------------- typography
# Calibrated on the rig frames (Avenue 7.29, 1920x1080): a Text Block draws at
# 127.6 px per em at Size 1.0, centres its block of lines on Position Y, and
# wraps at word spaces once a line is wider than the frame. A line with no
# space cannot wrap; it runs off both edges instead.
FRAME_W, FRAME_H = 1920.0, 1080.0
MARGIN = 0.03
MAX_W = FRAME_W * (1 - 2 * MARGIN)          # 1804.8 px: widest a line may be
MAX_X = FRAME_W / 2 - FRAME_W * MARGIN      # 902.4 px: furthest from centre
MAX_Y = FRAME_H / 2 - FRAME_H * MARGIN      # 507.6 px
PX_PER_EM = 127.6
GLOW_PAD = 10.0                             # px the glow adds round the ink
SIZE_MIN, SIZE_MAX = 0.5, 10.0      # the source param's own range (rig-read)

def _arial_bold():
    """Advance widths in em of Arial Bold, the face Avenue falls back to.
    ASCII is the Helvetica Bold set Arial Bold was cut to match; the block and
    box-drawing cells are 1479/2048. Checked against the rig frames."""
    w = {}
    def put(chars, units):
        for ch in chars:
            w[ch] = units / 1000.0
    put(' ,./\\Iijl', 278);       put('|', 280)
    put('!()-:;[]`ft', 333);      put("'", 238)
    put('*r{}', 389);             put('"', 474)
    put('z', 500);                put('#$_0123456789Jacekvsxy', 556)
    put('+<=>^~', 584);           put('?FLTZbdghnopqu', 611)
    put('EPSVXY', 667);           put('&ABCDHKNRU', 722)
    put('GOQw', 778);             put('M', 833)
    put('%m', 889);               put('W', 944)
    put('@', 975)
    put('·', 278); put('˙', 333); put('—', 1000)
    put('▲', 990)
    for ch in '█▓▒░▀▄▌▐─│┼':
        w[ch] = 1479 / 2048.0
    return w

# gap / asc / desc / cap are em fractions of one line, top to bottom.
ARIAL_BOLD = {'name': 'Arial Bold', 'adv': _arial_bold(), 'notdef': 0.75,
              'gap': 0.033, 'asc': 0.905, 'desc': 0.212, 'cap': 0.716}
CASCADIA_MONO = {'name': 'Cascadia Mono', 'adv': 1200 / 2048.0,
                 'gap': 0.0, 'asc': 1977 / 2048.0, 'desc': 480 / 2048.0,
                 'cap': 1420 / 2048.0}
KNOWN_FONTS = {'Cascadia Mono': CASCADIA_MONO}
assert FONT is None or FONT in KNOWN_FONTS, 'no metrics for font %r' % FONT
PRIMARY = KNOWN_FONTS[FONT] if FONT else ARIAL_BOLD
# What Avenue draws with if FONT is not installed. Every line that could wrap
# or carries words is fitted for both, so a missing font costs the nine fine
# glyphs (boxes again) but not the layout.
FALLBACK_FONT = ARIAL_BOLD
BOTH_FONTS = [PRIMARY] if PRIMARY is FALLBACK_FONT else [PRIMARY, FALLBACK_FONT]

# The 24 non-ASCII glyphs the rig test checked. Anything outside this set has
# never been seen on the rig, so the build refuses it.
RIG_GLYPHS = set('█▓▒░▀▄▌▐─│'
                 '┼▲·—˙'
                 '╱▁▂▆▇▙▛▜▟')

def is_cell_glyph(ch):
    """Block elements and box drawing fill the whole character cell."""
    return 0x2500 <= ord(ch) <= 0x259F

def advance(ch, font):
    adv = font['adv']
    if not isinstance(adv, dict):
        return adv
    return adv.get(ch, font['notdef'])

def line_em(line, font):
    return sum(advance(ch, font) for ch in line)

def line_px(line, font, size):
    return line_em(line, font) * PX_PER_EM * size

def fonts_for(line, strict=False):
    """Fonts a line has to fit in. Words, and anything with a space in it (the
    renderer can wrap it), must also hold in the fallback font. A pure raster
    with no space is sized for the chosen font alone: in the fallback it can
    only run off the frame edges, never break."""
    if strict or any(ch == ' ' or ch.isalnum() for ch in line):
        return BOTH_FONTS
    return [PRIMARY]

def line_ink(line, font, i, n, size):
    """(top, bottom) of line i of n in px from the block centre."""
    px = PX_PER_EM * size
    pitch = (font['gap'] + font['asc'] + font['desc']) * px
    y = -n * pitch / 2 + i * pitch
    adv = font['adv']
    boxed = any(is_cell_glyph(ch) or (isinstance(adv, dict) and ch not in adv)
                for ch in line)
    if boxed:
        return y, y + pitch
    base = y + (font['gap'] + font['asc']) * px
    low = font['desc'] * px if any(ch in 'gjpqy_' for ch in line) else 0.0
    return base - font['cap'] * px, base + low

def text_box(lines, size, posx, posy, strict=False):
    """Ink box (x0, y0, x1, y1) in px from the frame centre, no glow, taking
    the larger of the chosen font and the fallback wherever both apply."""
    n = len(lines)
    half_w, top, bottom = 0.0, 0.0, 0.0
    for i, l in enumerate(lines):
        if not l.strip():
            continue
        for f in fonts_for(l, strict):
            half_w = max(half_w, line_px(l, f, size) / 2)
        for f in BOTH_FONTS:
            t, b = line_ink(l, f, i, n, size)
            top, bottom = min(top, t), max(bottom, b)
    return (posx - half_w, posy + top, posx + half_w, posy + bottom)

def wrap(text, width):
    out, line = [], ''
    for w in text.split(' '):
        if line and len(line) + 1 + len(w) > width:
            out.append(line)
            line = w
        else:
            line = (line + ' ' + w) if line else w
    if line:
        out.append(line)
    return out or ['']

def fit(lines, cap, band, maxw=MAX_W, strict=False):
    """Largest Size, up to cap, at which every line is no wider than maxw and
    the block (ink plus glow) stays inside the row band."""
    by_width = min(maxw / (line_em(l, f) * PX_PER_EM)
                   for l in lines if l.strip() for f in fonts_for(l, strict))
    x0, y0, x1, y1 = text_box(lines, 1.0, 0.0, 0.0, strict)
    by_height = (band / 2.0 - GLOW_PAD) / max(-y0, y1)
    size = min(cap, by_width, by_height)
    assert size >= SIZE_MIN, 'cell needs Size %.3f, under the %.1f minimum: %r' % (
        size, SIZE_MIN, lines)
    return int(size * 10000) / 10000.0          # round down, never up

# ---------------------------------------------------------------- audio
# Every deck measures the room differently. (lo, hi, gain dB, fallback ms,
# sweep floor) per (deck, row); None = opacity stays with the hand.
# Per the FFT recipe card: bass PUMPS, mids TRAVEL, highs SPARKLE; floors keep
# the picture alive with no audio; strobes floor 0.
#
# Gains carry a tilt, because music does: on the rig (global FFT gain 24, one
# bass-heavy track) every bass cell at +6/+9 sat pinned or within 0.07 of
# full, the mids at +6 moved well, and the treble stamps at +6 never left
# their floor. So bass beds run at 0 dB, bass traces at +3, mids stay at +6,
# highs go to +9; the one snap cell on the bass (the EKG heartbeat) gets +6.
# Bands, fallbacks and floors are unchanged. The Tempo knob (global FFT gain)
# is still the live trim for the whole room.
BED, BASS, MIDS, HIGHS, SNAP = 0.0, 3.0, 6.0, 9.0, 3.0   # SNAP is added on top
FFT_TABLE = {
 'THE EKG':       {'PAPER': (0.00, 0.33, BED, 1500.0, 0.55),
                   'TRACE': (0.00, 0.25, BASS + SNAP, 150.0, 0.12),  # the heartbeat
                   'NEEDLE': None,
                   'STAMP': (0.66, 1.00, HIGHS, 200.0, 0.45),
                   'READOUT': None},
 'THE RICHTER':   {'PAPER': (0.00, 0.33, BED, 1800.0, 0.55),
                   'TRACE': (0.00, 0.33, BASS, 1200.0, 0.30),     # ground swell
                   'NEEDLE': (0.33, 0.66, MIDS, 600.0, 0.25),
                   'STAMP': (0.66, 1.00, HIGHS, 200.0, 0.45),
                   'READOUT': None},
 'THE VU':        {'PAPER': (0.00, 0.33, BED, 1500.0, 0.60),
                   'TRACE': (0.00, 0.33, BASS, 400.0, 0.15),      # BASS column
                   'NEEDLE': (0.33, 0.66, MIDS, 400.0, 0.15),     # MID column
                   'STAMP': (0.66, 1.00, HIGHS, 400.0, 0.15),     # HIGH column
                   'READOUT': None},
 'THE POLYGRAPH': {'PAPER': (0.00, 0.33, BED, 1500.0, 0.55),
                   'TRACE': (0.33, 0.66, MIDS, 800.0, 0.25),      # voice = lies
                   'NEEDLE': (0.33, 0.66, MIDS, 600.0, 0.20),
                   'STAMP': (0.66, 1.00, HIGHS, 200.0, 0.45),
                   'READOUT': None},
 'THE GEIGER':    {'PAPER': (0.00, 0.33, BED, 1500.0, 0.55),
                   'TRACE': (0.33, 0.66, MIDS, 500.0, 0.20),
                   'NEEDLE': None,
                   'STAMP': (0.66, 1.00, HIGHS, 100.0, 0.12),     # the clicks
                   'READOUT': None},
}
STROBE_FFT = (0.00, 0.25, 3.0, 100.0, 0.0)   # one per deck, recipe-card law

def ps(indent, link=None):
    t = '\t' * indent
    if link is None:
        return '%s<PhaseSourceStatic name="PhaseSourceStatic"/>' % t
    n, name, phase = link
    return ('%s<DurationSource/>\n'
            '%s<PhaseSourceDashboardLink name="PhaseSourceDashboardLink" phase="%r" '
            'linkId="/link%d" linkName="%s"/>' % (t, t, phase, n, name))

def dashboard_block(dials):
    rows = []
    for i, (name, ph) in enumerate(dials, start=1):
        rows.append(
'\t\t\t\t<ParamRange name="Link %d" altName="%s" T="DOUBLE" default="%r" value="%r">\n'
'\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t</ParamRange>' % (i, name, ph, ph))
    return '\t\t\t<Params name="Dashboard">\n' + '\n'.join(rows) + '\n\t\t\t</Params>'

def fft_opacity(lo, hi, gain, fallback, floor):
    mid = (lo + hi) / 2
    return (
'\t\t\t\t\t<ParamRange name="Opacity" T="DOUBLE" default="1" value="1">\n'
'\t\t\t\t\t\t<DurationSource/>\n'
'\t\t\t\t\t\t<PhaseSourceFFT name="PhaseSourceFFT" phase="0" linkId="/audioengine/externalfft">\n'
'\t\t\t\t\t\t\t<Params name="Params">\n'
'\t\t\t\t\t\t\t\t<ParamRange name="FrequencyRange" T="DOUBLE" default="0.5" value="%r">\n'
'\t\t\t\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t\t\t\t\t<ValueRange name="startStop" min="%r" max="%r"/>\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Gain" T="DOUBLE" default="0" value="%r">\n'
'\t\t\t\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Fallback" T="DOUBLE" default="1000" value="%r">\n'
'\t\t\t\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t</Params>\n'
'\t\t\t\t\t\t</PhaseSourceFFT>\n'
'\t\t\t\t\t\t<ValueRange name="startStop" min="%r" max="1"/>\n'
'\t\t\t\t\t</ParamRange>\n' % (mid, lo, hi, gain, fallback, floor))

def opacity_link(link):
    return (
'\t\t\t\t\t<ParamRange name="Opacity" T="DOUBLE" default="1" value="%g">\n'
'%s\n'
'\t\t\t\t\t</ParamRange>\n' % (link[2], ps(6, link)))

# ---------------------------------------------------------------- fx passes
def transform_pass(posx=None, posy=None, scale=None, rotz=None):
    """Bare clip Transform, optionally with serialized Position X (the VU
    column shift), Position Y + Scale (the PILOT lamp and the CAL dial, which
    have no Position Y of their own) or Rotation Z (written on the CAL dial;
    no control is bound to it). Param shapes and their order cloned from
    APC40_Visual_QA_148.avc."""
    params = []
    for name, default, v in (('Position X', '0', posx), ('Position Y', '0', posy),
                             ('Scale', '100', scale), ('Rotation Z', '0', rotz)):
        if v is not None:
            params.append(
'\t\t\t\t\t\t\t<ParamRange name="%s" T="DOUBLE" default="%s" value="%r">\n'
'\t\t\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t\t\t</ParamRange>' % (name, default, v))
    if params:
        body = ('\t\t\t\t\t\t<Params name="Params">\n%s\n\t\t\t\t\t\t</Params>\n'
                % '\n'.join(params))
    else:
        body = ''
    return ('<RenderPass storage="0" name="Transform" type="TransformEffect" '
            'uniqueTypeId="17122039101699797593" uniqueId="%s" baseType="Effect">\n'
            '%s\t\t\t\t\t\t<View name="View" bCanBeDisabled="0" bCanBeRemoved="0"/>\n'
            '\t\t\t\t\t</RenderPass>' % (nid(), body))

def bloom_pass(amount, threshold, size, links=(None, None, None)):
    return (
'<RenderPass storage="0" name="Bloom" type="DryWetEffect" uniqueTypeId="6980402605" uniqueId="%s" baseType="DryWetEffect">\n'
'\t\t\t\t\t\t<RenderPass name="Bloom" type="Bloom" uniqueTypeId="6980402605" uniqueId="%s" baseType="Effect" dwType="Effect">\n'
'\t\t\t\t\t\t\t<Params name="Params">\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Amount" T="DOUBLE" default="1" value="%r">\n'
'%s\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Threshold" T="DOUBLE" default="0.9000000000000000222" value="%r">\n'
'%s\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Size" T="DOUBLE" default="0.25" value="%r">\n'
'%s\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t</Params>\n'
'\t\t\t\t\t\t</RenderPass>\n'
'\t\t\t\t\t\t<ChoosableMixer name="Mixer">\n'
'\t\t\t\t\t\t\t<VideoMixerStateID uniqueId="%s"/>\n'
'\t\t\t\t\t\t\t<RenderPass name="Alpha" type="Alpha" uniqueTypeId="A006" uniqueId="%s" baseType="Mixer"/>\n'
'\t\t\t\t\t\t</ChoosableMixer>\n'
'\t\t\t\t\t</RenderPass>' % (nid(), nid(), amount, ps(9, links[0]), threshold, ps(9, links[1]), size, ps(9, links[2]), nid(), nid()))

def wavewarp_pass(height, width, speed, links=(None, None, None)):
    return (
'<RenderPass storage="0" name="WaveWarp" type="DryWetEffect" uniqueTypeId="MWWP" uniqueId="%s" baseType="DryWetEffect">\n'
'\t\t\t\t\t\t<RenderPass name="WaveWarp" type="WaveWarp" uniqueTypeId="MWWP" uniqueId="%s" baseType="Effect" dwType="Effect">\n'
'\t\t\t\t\t\t\t<Params name="Params">\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Height" T="DOUBLE" default="0.20000000298023223877" value="%r">\n'
'%s\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Width" T="DOUBLE" default="0.20000000298023223877" value="%r">\n'
'%s\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Speed" T="DOUBLE" default="0.5" value="%r">\n'
'%s\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t</Params>\n'
'\t\t\t\t\t\t</RenderPass>\n'
'\t\t\t\t\t\t<ChoosableMixer name="Mixer">\n'
'\t\t\t\t\t\t\t<VideoMixerStateID uniqueId="%s"/>\n'
'\t\t\t\t\t\t\t<RenderPass name="Alpha" type="Alpha" uniqueTypeId="A006" uniqueId="%s" baseType="Mixer"/>\n'
'\t\t\t\t\t\t</ChoosableMixer>\n'
'\t\t\t\t\t</RenderPass>' % (nid(), nid(), height, ps(9, links[0]), width, ps(9, links[1]), speed, ps(9, links[2]), nid(), nid()))

def layer_bloom():
    """Bloom on a layer - silent at Amount 0, brightness mappable to a knob."""
    return (
'<RenderPass storage="0" name="Bloom" type="DryWetEffect" uniqueTypeId="6980402605" uniqueId="%s" baseType="DryWetEffect">\n'
'\t\t\t\t\t<RenderPass name="Bloom" type="Bloom" uniqueTypeId="6980402605" uniqueId="%s" baseType="Effect" dwType="Effect">\n'
'\t\t\t\t\t\t<Params name="Params">\n'
'\t\t\t\t\t\t\t<ParamRange name="Amount" T="DOUBLE" default="1" value="0">\n'
'\t\t\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t<ParamRange name="Threshold" T="DOUBLE" default="0.9000000000000000222" value="0.4000000000000000222">\n'
'\t\t\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t<ParamRange name="Size" T="DOUBLE" default="0.25" value="0.25">\n'
'\t\t\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t</Params>\n'
'\t\t\t\t\t</RenderPass>\n'
'\t\t\t\t\t<ChoosableMixer name="Mixer">\n'
'\t\t\t\t\t\t<VideoMixerStateID uniqueId="%s"/>\n'
'\t\t\t\t\t\t<RenderPass name="Alpha" type="Alpha" uniqueTypeId="A006" uniqueId="%s" baseType="Mixer"/>\n'
'\t\t\t\t\t</ChoosableMixer>\n'
'\t\t\t\t</RenderPass>' % (nid(), nid(), nid(), nid()))

def simple_pass(name, type_id, indent, bypassed=1, inner=None):
    """A comp effect in its dry/wet wrapper. inner = serialized params of the
    effect itself, as (kind, name, default, value) rows; None = all defaults."""
    t = '\t' * indent
    if inner:
        rows = []
        for kind, pname, default, value in inner:
            if kind == 'choice':
                rows.append('%s\t\t\t<ParamChoice name="%s" T="INT32" default="%s" value="%s" storeChoices="0"/>'
                            % (t, pname, default, value))
            else:
                rows.append('%s\t\t\t<ParamRange name="%s" T="DOUBLE" default="%s" value="%s">\n'
                            '%s\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
                            '%s\t\t\t</ParamRange>' % (t, pname, default, value, t, t))
        effect = ('%s\t<RenderPass name="%s" type="%s" uniqueTypeId="%s" uniqueId="%s" baseType="Effect" dwType="Effect">\n'
                  '%s\t\t<Params name="Params">\n%s\n%s\t\t</Params>\n'
                  '%s\t</RenderPass>\n' % (t, name, name, type_id, nid(), t, '\n'.join(rows), t, t))
    else:
        effect = ('%s\t<RenderPass name="%s" type="%s" uniqueTypeId="%s" uniqueId="%s" baseType="Effect" dwType="Effect"/>\n'
                  % (t, name, name, type_id, nid()))
    return (
'<RenderPass storage="0" name="%s" type="DryWetEffect" uniqueTypeId="%s" uniqueId="%s" baseType="DryWetEffect">\n'
'%s\t<Params name="Params">\n'
'%s\t\t<Param name="Bypassed" altName="Bypass" T="BOOL" default="0" value="%d"/>\n'
'%s\t</Params>\n'
'%s'
'%s\t<ChoosableMixer name="Mixer">\n'
'%s\t\t<VideoMixerStateID uniqueId="%s"/>\n'
'%s\t\t<RenderPass name="Alpha" type="Alpha" uniqueTypeId="A006" uniqueId="%s" baseType="Mixer"/>\n'
'%s\t</ChoosableMixer>\n'
'%s</RenderPass>' % (name, type_id, nid(), t, t, bypassed, t, effect,
                     t, t, nid(), t, nid(), t, t))

# The instrument rack. 8 toggles live on the Clip Stop row, Bloom / WaveWarp /
# Tunnel on the Device buttons. ShiftRGB ships ACTIVE so device knob 2 splits
# the RGB with nothing armed; everything else loads bypassed.
# No Trails and no Freeze anywhere - the infinite-freeze pair stays banned.
#
# ShiftRGB moves each channel by its own R / G / B amount times Distance. Left
# unwritten it loads with R = G = B = 0 and Distance 1 (rig-read), so nothing
# shifts and the knob on Distance has nothing to scale. Written here: red one
# way, blue the other, Distance 0 - invisible on load, and the knob opens the
# split from zero. Block shape (Mode / R / B / Distance) cloned from the
# ShiftRGB in "Dead Air Listening Posts.avc".
SHIFTRGB = [('choice', 'Mode', '0', '0'), ('range', 'R', '0', '0.3'),
            ('range', 'B', '0', '-0.3'), ('range', 'Distance', '1', '0')]
COMP_RACK = [
    ('HueRotate',    'A128', 1, None), ('ShiftRGB',   'A153', 0, SHIFTRGB),
    ('LoRezEffect',  'A142', 1, None), ('InvertRGB',  'A105', 1, None),
    ('MirrorQuad',   'A180', 1, None), ('TwitchEffect', 'A183', 1, None),
    ('ShiftGlitch',  'MBSH', 1, None), ('Vignette',   'sy77', 1, None),
    ('Bloom',        '6980402605', 1, None), ('WaveWarp', 'MWWP', 1, None),
    ('Tunnel',       'sy04', 1, None),
]

# ---------------------------------------------------------------- sources
def color_param(name, rgb, alpha, link):
    """A ParamColor with channel sub-params; Brightness rides dashboard dial 3.
    Channel serialization cloned from the rig-saved TextGenerator donors."""
    r, g, b = rgb
    ci = abgr(r, g, b, alpha)
    ch = []
    for nm, v in (('Red', r / 255.0), ('Green', g / 255.0), ('Blue', b / 255.0)):
        ch.append(
'\t\t\t\t\t\t\t\t\t\t<ParamRange name="%s" T="DOUBLE" default="1" value="%r">\n'
'\t\t\t\t\t\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t\t\t\t\t\t</ParamRange>' % (nm, v))
    ch.append(
'\t\t\t\t\t\t\t\t\t\t<ParamRange name="Brightness" T="DOUBLE" default="1" value="1">\n'
'%s\n'
'\t\t\t\t\t\t\t\t\t\t</ParamRange>' % ps(11, link))
    return (
'<ParamColor name="%s" T="COLOR" default="4294967295" value="%d" channelmode="2" paletteEnabled="0" color="%d" interpolated="0">\n'
'\t\t\t\t\t\t\t\t\t<Params name="Channels">\n'
'%s\n'
'\t\t\t\t\t\t\t\t\t</Params>\n'
'\t\t\t\t\t\t\t\t</ParamColor>' % (name, ci, ci, '\n'.join(ch)))

def flat_color(name, rgba):
    ci = abgr(*rgba)
    return ('<ParamColor name="%s" T="COLOR" default="4294967295" value="%d" '
            'channelmode="2" paletteEnabled="0" color="%d" interpolated="0"/>'
            % (name, ci, ci))

def uses_cell_font(lines):
    """A drawn cell (block elements / box drawing) gets FONT; a word cell keeps
    Avenue's default Arial Bold."""
    return any(is_cell_glyph(ch) for l in lines for ch in l)

def source_text(lines, size, posy, glow, rgb, alpha, links):
    """BlockTextGenerator - the Lexicon II donor shape, plus the Font choice
    (and optionally Style) exactly where rig-saved Text Blocks carry them:
    after the text, before the colour."""
    t = '&#10;'.join(esc(u(deglyph(l))) for l in lines)
    font = ''
    if FONT and uses_cell_font(lines):
        font = ('<ParamChoice name="Font" T="STRING" default="Arial" value="%s" storeChoices="0"/>\n'
                '\t\t\t\t\t\t\t\t' % esc(FONT))
        if FONT_STYLE:
            font += ('<ParamChoice name="Style" T="STRING" default="Bold" value="%s" storeChoices="0"/>\n'
                     '\t\t\t\t\t\t\t\t' % esc(FONT_STYLE))
    return (
'<RenderPass name="BlockTextGenerator" type="BlockTextGenerator" uniqueTypeId="3600113141201236715" uniqueId="%s" baseType="Generator">\n'
'\t\t\t\t\t\t\t<Params name="Params">\n'
'\t\t\t\t\t\t\t\t<ParamText name="Text" T="STRING" default="Resolume" value="%s">\n'
'\t\t\t\t\t\t\t\t\t<Params name="Params">\n'
'\t\t\t\t\t\t\t\t\t\t<Param name="Lines" T="STRING" default="Resolume" value="%s"/>\n'
'\t\t\t\t\t\t\t\t\t</Params>\n'
'\t\t\t\t\t\t\t\t</ParamText>\n'
'\t\t\t\t\t\t\t\t%s%s\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Size" T="DOUBLE" default="1" value="%r">\n'
'%s\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Position Y" T="DOUBLE" default="0" value="%r">\n'
'\t\t\t\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t\t<ParamColor name="Outline Color" T="COLOR" default="4278190335" value="0" channelmode="2" paletteEnabled="0" color="0" interpolated="0"/>\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Glow Out" T="DOUBLE" default="0" value="%r">\n'
'%s\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t</Params>\n'
'\t\t\t\t\t\t</RenderPass>' % (nid(), t, t, font,
        color_param('Color', rgb, alpha, links['bright']), size,
        ps(9, links['size']), posy, glow, ps(9, links['glow'])))

def source_static():
    """StaticGenerator - Live Gen donor, all defaults (pure snow)."""
    return ('<RenderPass name="StaticGenerator" type="StaticGenerator" '
            'uniqueTypeId="MSTS" uniqueId="%s" baseType="Generator"/>' % nid())

def source_strobe(c1, c2, link):
    """StroboscopeGenerator - Live Gen donor; Color 1 gets brightness channels."""
    return (
'<RenderPass name="StroboscopeGenerator" type="StroboscopeGenerator" uniqueTypeId="MSTR" uniqueId="%s" baseType="Generator">\n'
'\t\t\t\t\t\t\t<Params name="Params">\n'
'\t\t\t\t\t\t\t\t%s\n'
'\t\t\t\t\t\t\t\t%s\n'
'\t\t\t\t\t\t\t</Params>\n'
'\t\t\t\t\t\t</RenderPass>' % (nid(),
        color_param('Color 1', c1[:3], c1[3], link), flat_color('Color 2', c2)))

def source_shaper(color, outline, link):
    """ShaperGenerator - Orbit Gen donor; Color gets brightness channels."""
    return (
'<RenderPass name="ShaperGenerator" type="ShaperGenerator" uniqueTypeId="7946640550597690042" uniqueId="%s" baseType="Generator">\n'
'\t\t\t\t\t\t\t<Params name="Params">\n'
'\t\t\t\t\t\t\t\t%s\n'
'\t\t\t\t\t\t\t\t%s\n'
'\t\t\t\t\t\t\t</Params>\n'
'\t\t\t\t\t\t</RenderPass>' % (nid(),
        color_param('Color', color[:3], color[3], link), flat_color('Outline Color', outline)))

# ---------------------------------------------------------------- clips
LAYOUT = []     # one record per cell, for the layout proof below
CLIP_NAME_DEFAULT = {'text': 'Text Block', 'static': 'Static',
                     'strobe': 'Stroboscope', 'shaper': 'Shaper'}

def clip(deck, row, layer_i, col_i, cell, manifest):
    kind = cell.get('kind', 'text')
    blend, btype, row_posy, row_cap, wrapw, band, glow, alpha = (
        LAYERS[row][0], LAYERS[row][1], LAYERS[row][2], LAYERS[row][3],
        LAYERS[row][4], LAYERS[row][5], LAYERS[row][6], LAYERS[row][7])
    if 'lines' in cell:
        lines = list(cell['lines'])
    elif 'text' in cell:
        lines = wrap(cell['text'], wrapw)
    else:
        lines = ['']
    label = cell.get('label') or lines[0]
    if len(label) > 34:
        label = label[:33] + '…'
    lines = [deglyph(l) for l in lines]         # fit what will be drawn
    posx = cell.get('posX')
    posy = cell.get('posY', row_posy)
    cap = cell.get('cap', row_cap)
    band = cell.get('band', band)
    maxw = cell.get('maxw', MAX_W)
    strict = 'maxw' in cell         # a column with neighbours: hold in any font
    scale = None
    if kind == 'text':
        size = fit(lines, cap, band, maxw, strict)
        box = text_box(lines, size, posx or 0.0, posy, strict)
    elif kind == 'strobe':          # a lamp in its row, not a full-frame flash
        size, scale = 1.0, LAMP_SCALE
        hw, hh = FRAME_W * scale / 200.0, FRAME_H * scale / 200.0
        box = (-hw, posy - hh, hw, posy + hh)
    elif kind == 'shaper':          # the dial, in its row
        size, scale = 1.0, DIAL_SCALE
        hw = DIAL_PX_AT_100 * scale / 200.0
        box = (-hw, posy - hw, hw, posy + hw)
    else:                           # SNOW: the full-frame bed
        size, posy, box = 1.0, 0.0, None
    LAYOUT.append({'deck': deck, 'row': row, 'col': col_i + 1, 'kind': kind,
                   'lines': lines if kind == 'text' else [], 'size': size,
                   'box': box, 'band': band, 'posy': posy, 'maxw': maxw,
                   'strict': strict})

    # FFT: 'row' follows the deck/layer table, 'none' hands opacity to dial 4,
    # 'strobe' is the one narrowed-bass snap cell per deck.
    fmode = cell.get('fft', 'row')
    recipe = FFT_TABLE[deck][row] if fmode == 'row' else (
        STROBE_FFT if fmode == 'strobe' else None)
    is_fft = recipe is not None

    size_phase = round((size - SIZE_MIN) / (SIZE_MAX - SIZE_MIN), 6)
    # SNOW is a bed: at full brightness it is a grey wall in front of the instrument
    dial4 = ('Threshold', 0.45) if is_fft else ('Opacity', 0.16 if kind == 'static' else 1.0)
    dials = [('Size', size_phase), ('Glow Out', glow), ('Brightness', 1.0), dial4,
             ('Amount', 0.18), ('Height', 0.0), ('Width', 0.0), ('Speed', 0.15)]
    Lx = [(i + 1, nm, ph) for i, (nm, ph) in enumerate(dials)]
    links = {'size': Lx[0] if kind == 'text' else None,
             'glow': Lx[1] if kind == 'text' else None,
             'bright': Lx[2] if kind != 'static' else None}

    fx = '\n\t\t\t\t\t'.join([
        transform_pass(posx=posx,
                       posy=posy if scale is not None else None,
                       scale=scale,
                       rotz=0.0 if kind == 'shaper' else None),
        bloom_pass(0.18, 0.45, 0.18,
                   links=(Lx[4], Lx[3] if is_fft else None, None)),
        wavewarp_pass(0.0, 0.0, 0.15, links=(Lx[5], Lx[6], Lx[7]))])
    dash = dashboard_block(dials)
    if is_fft:
        presence = fft_opacity(*recipe)
    else:
        presence = opacity_link(Lx[3])

    rgb = PALETTE[deck][row]
    if kind == 'text':
        src = source_text(lines, size, posy, glow, rgb, alpha, links)
    elif kind == 'static':
        src = source_static()
    elif kind == 'strobe':
        src = source_strobe(cell['color1'], cell['color2'], links['bright'])
    else:
        src = source_shaper(cell['color'], cell['outline'], links['bright'])

    manifest.append((deck, layer_i + 1, row, col_i + 1, kind, label, size, posy,
                     len(lines), 'fft(%s)' % fmode if is_fft else 'hand', box))
    return (
'<Clip name="Clip" uniqueId="%s" layerIndex="%d" columnIndex="%d">\n'
'\t\t\t<Params name="Params">\n'
'\t\t\t\t<Param name="Name" T="STRING" default="%s" value="%s"/>\n'
'\t\t\t\t<ParamChoice name="TransportType" default="0" value="0" storeChoices="0"/>\n'
'\t\t\t</Params>\n'
'%s\n'
'\t\t\t<Transport name="Transport">\n'
'\t\t\t\t<Params name="Params">\n'
'\t\t\t\t\t<ParamRange name="Position" T="DOUBLE" default="0" value="0">\n'
'\t\t\t\t\t\t<DurationSource/>\n'
'\t\t\t\t\t\t<PhaseSourceTransportTimeline name="PhaseSourceTransportTimeline" phase="0" defaultBeatsDuration="8">\n'
'\t\t\t\t\t\t\t<Params name="Params">\n'
'\t\t\t\t\t\t\t\t<ParamRange name="Max Distance" altName="Distance" T="DOUBLE" default="2" value="2">\n'
'\t\t\t\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t\t\t\t\t<ValueRange name="minMax" min="0" max="5"/>\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t\t<ParamRange name="BPM" T="DOUBLE" default="120" value="120">\n'
'\t\t\t\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t\t\t</Params>\n'
'\t\t\t\t\t\t\t<Beats_double name="Beats_double" numManualBeats="8" detectedTempo="-1"/>\n'
'\t\t\t\t\t\t</PhaseSourceTransportTimeline>\n'
'\t\t\t\t\t\t<ValueRange name="minMax" min="0" max="5000"/>\n'
'\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t</Params>\n'
'\t\t\t</Transport>\n'
'\t\t\t<ChoosableMixer name="Transition">\n'
'\t\t\t\t<VideoMixerStateID uniqueId="%s"/>\n'
'\t\t\t</ChoosableMixer>\n'
'\t\t\t<ClipView name="ClipView">\n'
'\t\t\t\t<FoldParams name="FoldParams"/>\n'
'\t\t\t</ClipView>\n'
'\t\t\t<VideoTrack name="VideoTrack">\n'
'\t\t\t\t<Params name="Params">\n'
'%s'
'\t\t\t\t\t<ParamRange name="Width" T="DOUBLE" default="1920" value="1920">\n'
'\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t<ParamRange name="Height" T="DOUBLE" default="1080" value="1080">\n'
'\t\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t\t</ParamRange>\n'
'\t\t\t\t\t<Param name="RScale" T="BOOL" default="1" value="1"/>\n'
'\t\t\t\t\t<Param name="GScale" T="BOOL" default="1" value="1"/>\n'
'\t\t\t\t\t<Param name="BScale" T="BOOL" default="1" value="1"/>\n'
'\t\t\t\t\t<Param name="AScale" T="BOOL" default="1" value="1"/>\n'
'\t\t\t\t</Params>\n'
'\t\t\t\t<RenderPass name="RenderPassChain">\n'
'\t\t\t\t\t%s\n'
'\t\t\t\t</RenderPass>\n'
'\t\t\t\t<ChoosableMixer name="Blend">\n'
'\t\t\t\t\t<VideoMixerStateID uniqueId="%s"/>\n'
'\t\t\t\t</ChoosableMixer>\n'
'\t\t\t\t<PrimarySource>\n'
'\t\t\t\t\t<VideoSource storage="0" name="VideoSource" width="1920" height="1080" type="GeneratorVideoSource">\n'
'\t\t\t\t\t\t%s\n'
'\t\t\t\t\t</VideoSource>\n'
'\t\t\t\t</PrimarySource>\n'
'\t\t\t</VideoTrack>\n'
'\t\t</Clip>' % (nid(), layer_i, col_i, CLIP_NAME_DEFAULT[kind],
                 esc(u(deglyph(label))), dash, nid(), presence, fx, nid(), src))

def layer(idx, name, blend_name, blend_type, chain):
    return (
'\t<Layer name="Layer" uniqueId="%s" layerIndex="%d">\n'
'\t\t<Params name="Params">\n'
'\t\t\t<Param name="Name" T="STRING" default="Layer #" value="%s"/>\n'
'\t\t</Params>\n'
'\t\t<ClipTransition name="ClipTransition"/>\n'
'\t\t<LayerView name="LayerView" foldedControl="0">\n'
'\t\t\t<FoldParams name="FoldParams"/>\n'
'\t\t</LayerView>\n'
'\t\t<AudioTrack name="AudioTrack">\n'
'\t\t\t<AudioEffectChain name="AudioEffectChain"/>\n'
'\t\t</AudioTrack>\n'
'\t\t<VideoTrack name="VideoTrack">\n'
'\t\t\t<Params name="Params">\n'
'\t\t\t\t<ParamRange name="Opacity" T="DOUBLE" default="0.5" value="1">\n'
'\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t</ParamRange>\n'
'\t\t\t\t<ParamRange name="Width" T="DOUBLE" default="1920" value="1920">\n'
'\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t</ParamRange>\n'
'\t\t\t\t<ParamRange name="Height" T="DOUBLE" default="1080" value="1080">\n'
'\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
'\t\t\t\t</ParamRange>\n'
'\t\t\t</Params>\n'
'\t\t\t<RenderPass name="RenderPassChain">\n'
'\t\t\t\t%s\n'
'\t\t\t</RenderPass>\n'
'\t\t\t<ChoosableMixer name="Blend">\n'
'\t\t\t\t<VideoMixerStateID uniqueId="%s"/>\n'
'\t\t\t\t<RenderPass name="%s" type="%s" uniqueTypeId="%s" uniqueId="%s" baseType="Mixer"/>\n'
'\t\t\t</ChoosableMixer>\n'
'\t\t\t<ChoosableMixer name="Transition">\n'
'\t\t\t\t<VideoMixerStateID uniqueId="%s"/>\n'
'\t\t\t\t<RenderPass name="Alpha" type="Alpha" uniqueTypeId="A006" uniqueId="%s" baseType="Mixer"/>\n'
'\t\t\t</ChoosableMixer>\n'
'\t\t</VideoTrack>\n'
'\t</Layer>' % (nid(), idx, esc(name), chain,
               nid(), blend_name, blend_name, blend_type, nid(), nid(), nid()))

# ---------------------------------------------------------------- assemble
deck_ids = [nid() for _ in DECKS]
parts = []
parts.append('<?xml version="1.0" encoding="utf-8"?>\n')
parts.append('<Composition name="Composition" uniqueId="%s" numDecks="%d" currentDeckIndex="0" '
             'numLayers="5" numColumns="8" compositionIsRelative="0">\n' % (nid(), len(DECKS)))
parts.append('\t<versionInfo name="Resolume Avenue" majorVersion="7" minorVersion="27" microVersion="1" revision="15990"/>\n')
parts.append('\t<CompositionInfo name="%s" description="The Measuring Room: five instruments that measure the party" width="1920" height="1080">\n%s\t</CompositionInfo>\n'
             % (COMP_NAME, ''.join('\t\t<DeckInfo name="%s" id="%s" closed="0"/>\n'
                                   % (esc(u(n)), i) for n, i in zip(DECKS, deck_ids))))
parts.append('\t<Params name="Params">\n'
             '\t\t<Param name="Name" T="STRING" default="" value="%s"/>\n'
             '\t\t<ParamRange name="Speed" T="DOUBLE" default="1" value="1">\n'
             '\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
             '\t\t</ParamRange>\n'
             '\t\t<Param name="KeyboardShortcutPreset" T="STRING" default="" value="Default"/>\n'
             '\t\t<Param name="MidiShortcutPreset" T="STRING" default="" value="%s"/>\n'
             '\t\t<Param name="OscShortcutPreset" T="STRING" default="" value="OutputAllMessages"/>\n'
             '\t</Params>\n' % (COMP_NAME, MIDI_PRESET))
parts.append('\t<CompositionView name="CompositionView">\n'
             '\t\t<FoldParams name="FoldParams">\n'
             '\t\t\t<FoldState component="/compositionpropertiesdashboard" folded="0"/>\n'
             '\t\t</FoldParams>\n'
             '\t</CompositionView>\n')
parts.append('\t<AudioTrack name="AudioTrack">\n\t\t<AudioEffectChain name="AudioEffectChain"/>\n\t</AudioTrack>\n')
parts.append('\t<VideoTrack name="VideoTrack">\n'
             '\t\t<Params name="Params">\n'
             '\t\t\t<ParamRange name="Width" T="DOUBLE" default="1920" value="1920">\n'
             '\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
             '\t\t\t</ParamRange>\n'
             '\t\t\t<ParamRange name="Height" T="DOUBLE" default="1080" value="1080">\n'
             '\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
             '\t\t\t</ParamRange>\n'
             '\t\t</Params>\n'
             '\t\t<RenderPass name="RenderPassChain">\n'
             '\t\t\t<RenderPass storage="0" name="Transform" type="TransformEffect" '
             'uniqueTypeId="17122039101699797593" uniqueId="%s" baseType="Effect">\n'
             '\t\t\t\t<View name="View" bCanBeDisabled="0" bCanBeRemoved="0"/>\n'
             '\t\t\t</RenderPass>\n'
             '\t\t\t%s\n'
             '\t\t</RenderPass>\n'
             '\t</VideoTrack>\n' % (nid(), '\n\t\t\t'.join(
                 simple_pass(n, t, 3, bypassed=b, inner=inner)
                 for n, t, b, inner in COMP_RACK)))

for i, row in enumerate(ROWS):
    blend_name, blend_type = LAYERS[row][0], LAYERS[row][1]
    passes = ['<RenderPass storage="0" name="Transform" type="TransformEffect" '
              'uniqueTypeId="17122039101699797593" uniqueId="%s" baseType="Effect">\n'
              '\t\t\t\t\t<View name="View" bCanBeDisabled="0" bCanBeRemoved="0"/>\n'
              '\t\t\t\t</RenderPass>' % nid()]
    if i > 0:   # TRACE / NEEDLE / STAMP / READOUT get a mappable Bloom
        passes.append(layer_bloom())
    parts.append(layer(i, row, blend_name, blend_type, '\n\t\t\t\t'.join(passes)) + '\n')

parts.append('\t<CrossFader name="CrossFader">\n'
             '\t\t<Params name="Params">\n'
             '\t\t\t<ParamRange name="Phase" T="DOUBLE" default="0" value="0">\n'
             '\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
             '\t\t\t</ParamRange>\n'
             '\t\t</Params>\n'
             '\t\t<AudioTrack name="AudioTrack">\n\t\t\t<AudioEffectChain name="AudioEffectChain"/>\n\t\t</AudioTrack>\n'
             '\t\t<VideoTrack name="VideoTrack">\n'
             '\t\t\t<Params name="Params">\n'
             '\t\t\t\t<ParamRange name="Width" T="DOUBLE" default="1920" value="1920">\n'
             '\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
             '\t\t\t\t</ParamRange>\n'
             '\t\t\t\t<ParamRange name="Height" T="DOUBLE" default="1080" value="1080">\n'
             '\t\t\t\t\t<PhaseSourceStatic name="PhaseSourceStatic"/>\n'
             '\t\t\t\t</ParamRange>\n'
             '\t\t\t</Params>\n'
             '\t\t\t<RenderPass name="RenderPassChain"/>\n'
             '\t\t\t<ChoosableMixer name="Blend mode">\n'
             '\t\t\t\t<VideoMixerStateID uniqueId="%s"/>\n'
             '\t\t\t\t<RenderPass name="Alpha" type="Alpha" uniqueTypeId="A006" uniqueId="%s" baseType="Mixer"/>\n'
             '\t\t\t</ChoosableMixer>\n'
             '\t\t</VideoTrack>\n'
             '\t</CrossFader>\n'
             '\t<TempoController name="TempoController"/>\n' % (nid(), nid()))

manifest = []
for di, deck in enumerate(DECKS):
    parts.append('\t<Deck name="Deck" uniqueId="%s" closed="0" numLayersWithContent="5" '
                 'numColumnsWithContent="8" numLayers="5" numColumns="8" deckIndex="%d">\n'
                 '\t\t<Params name="Params">\n'
                 '\t\t\t<Param name="Name" T="STRING" default="empty" value="%s"/>\n'
                 '\t\t</Params>\n' % (deck_ids[di], di, esc(u(deck))))
    for c, cname in enumerate(COLUMNS[deck]):
        parts.append('\t\t<Column uniqueId="%s" columnIndex="%d">\n'
                     '\t\t\t<Params name="Params">\n'
                     '\t\t\t\t<Param name="Name" T="STRING" default="Column #" value="%s"/>\n'
                     '\t\t\t</Params>\n'
                     '\t\t</Column>\n' % (nid(), c, esc(u(cname))))
    for c in range(8):
        for li, row in enumerate(ROWS):
            cells = GRID[deck][row]
            assert len(cells) == 8, '%s/%s has %d cells' % (deck, row, len(cells))
            parts.append('\t\t' + clip(deck, row, li, c, cells[c], manifest) + '\n')
    parts.append('\t</Deck>\n')

parts.append('\t<Notes name="Notes">\n\t\t<Note text_size_multiplier="2" text_color_index="4" text=""/>\n\t</Notes>\n')
parts.append('</Composition>\n')

data = ''.join(parts)

# ---------------------------------------------------------------- validate
ET.fromstring(data.encode('latin-1'))
ids = re.findall(r'uniqueId="(\d+)"', data)
assert len(ids) == len(set(ids)), 'duplicate uniqueIds'
assert data.count('<Clip ') == 200, 'clip count %d' % data.count('<Clip ')
assert data.count('<Layer ') == 5
assert data.count('<Deck ') == 5
assert data.count('<DeckInfo ') == 5
assert data.count('<Column ') == 40
assert data.count('BlockTextGenerator') == 185 * 2
assert data.count('StaticGenerator') == 5 * 2
assert data.count('StroboscopeGenerator') == 5 * 2
assert data.count('ShaperGenerator') == 5 * 2
assert data.count('<PhaseSourceFFT ') == sum(
    1 for m in manifest if m[9].startswith('fft'))
assert u('�') not in data
strobes = [m for m in manifest if m[9] == 'fft(strobe)']
assert len(strobes) == 5, 'exactly one strobe cell per deck, got %d' % len(strobes)

# Font: one Font choice per drawn Text Block, and no glyph the rig has not drawn.
drawn_cells = sum(1 for c in LAYOUT if c['kind'] == 'text' and uses_cell_font(c['lines']))
assert data.count('<ParamChoice name="Font" ') == (drawn_cells if FONT else 0)
if not ASCII_FALLBACK:
    drawn = set(ch for c in LAYOUT for l in c['lines'] for ch in l if ord(ch) > 126)
    assert drawn <= RIG_GLYPHS, 'glyphs never seen on the rig: %s' % ' '.join(
        'U+%04X' % ord(ch) for ch in sorted(drawn - RIG_GLYPHS))

# The comp ShiftRGB loads invisible and its knob has something to scale.
assert data.count('<ParamRange name="Distance" T="DOUBLE" default="1" value="0">') == 1
assert data.count('<ParamRange name="R" T="DOUBLE" default="0" value="0.3">') == 1
assert data.count('<ParamRange name="B" T="DOUBLE" default="0" value="-0.3">') == 1

# ---------------------------------------------------------------- layout proof
# Offline, from font metrics alone (see the typography block): no drawing, no
# Avenue. The build stops here if any cell would wrap, leave the frame margin
# or reach a neighbouring row.
EPS = 0.01
def inflate(b, d):
    return (b[0] - d, b[1] - d, b[2] + d, b[3] + d)
def overlap(a, b):
    return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]

widest = (0.0, None)
for c in LAYOUT:
    where = '%s %s c%d' % (c['deck'], c['row'], c['col'])
    if c['box'] is None:
        continue
    x0, y0, x1, y1 = c['box']
    # 1. inside the 3% margin, both ways (ink; the glow may lean into it)
    assert -MAX_X - EPS <= x0 and x1 <= MAX_X + EPS, '%s leaves the side margin' % where
    assert -MAX_Y - EPS <= y0 and y1 <= MAX_Y + EPS, '%s leaves the top/bottom margin' % where
    # 2. inside its own band, glow included
    assert (y1 - c['posy']) + GLOW_PAD <= c['band'] / 2.0 + EPS and \
           (c['posy'] - y0) + GLOW_PAD <= c['band'] / 2.0 + EPS, '%s overflows its band' % where
    for l in c['lines']:
        for f in fonts_for(l, c['strict']):
            w = line_px(l, f, c['size'])
            # 3. no line wider than its limit, so nothing wraps or is cut off
            assert w <= c['maxw'] + EPS, '%s: %r is %.0f px in %s' % (where, l, w, f['name'])
            if any(ch.isalnum() for ch in l) and w > widest[0]:
                widest = (w, '%s %r in %s' % (where, l, f['name']))

# 4. the row bands themselves are stacked and inside the frame margin
bands = sorted((LAYERS[r][2] - LAYERS[r][5] / 2.0, LAYERS[r][2] + LAYERS[r][5] / 2.0, r)
               for r in STACKED)
assert bands[0][0] >= -MAX_Y and bands[-1][1] <= MAX_Y, 'a row band leaves the frame margin'
for (a0, a1, ar), (b0, b1, br) in zip(bands, bands[1:]):
    assert a1 < b0, 'row bands %s and %s overlap' % (ar, br)

# 5. in every column of every deck, no two of TRACE / NEEDLE / STAMP / READOUT
#    touch, glow included (this is the check that covers the VU deck, whose
#    three meter columns share one tall band side by side)
closest = (1e9, None)
for deck in DECKS:
    for col in range(1, 9):
        cells = [c for c in LAYOUT if c['deck'] == deck and c['col'] == col
                 and c['row'] in STACKED and c['box'] is not None]
        for i, a in enumerate(cells):
            for b in cells[i + 1:]:
                assert not overlap(inflate(a['box'], GLOW_PAD), inflate(b['box'], GLOW_PAD)), \
                    '%s c%d: %s runs into %s' % (deck, col, a['row'], b['row'])
                gap = max(b['box'][0] - a['box'][2], a['box'][0] - b['box'][2],
                          b['box'][1] - a['box'][3], a['box'][1] - b['box'][3])
                if gap < closest[0]:
                    closest = (gap, '%s c%d %s / %s' % (deck, col, a['row'], b['row']))

# 6. THE VU: BASS / MID / HIGH are drawn at one size in every meter column
for col in range(1, 6):
    trio = [c for c in LAYOUT if c['deck'] == 'THE VU' and c['col'] == col
            and c['row'] in ('TRACE', 'NEEDLE', 'STAMP')]
    assert len(set(c['size'] for c in trio)) == 1, 'VU c%d columns differ in size' % col
    widths = [c['box'][2] - c['box'][0] for c in trio]
    assert max(widths) - min(widths) < EPS, 'VU c%d columns differ in width' % col
    assert len(set(c['box'][1] for c in trio)) == 1, 'VU c%d columns differ in height' % col

def keep_previous(path, new):
    """Somebody may have edited the file: if it differs from what is about to be written, a copy stays beside it."""
    if not os.path.isfile(path):
        return
    with open(path, 'rb') as f:
        if f.read() == new:
            return
    kept, n = path + '.previous', 1
    while os.path.exists(kept):
        n += 1
        kept = '%s.previous%d' % (path, n)
    shutil.copy2(path, kept)
    print('%s was different: kept as %s' % (path, kept))


keep_previous(OUT, data.encode('latin-1'))
open(OUT, 'w', encoding='latin-1', newline='').write(data)

with io.open(MANIFEST, 'w', encoding='utf-8', newline='\n') as fh:
    # left/top/right/bottom: the cell's ink box in px from the frame centre
    # (+Y down; frame is +-960 x +-540), as the layout proof computed it.
    fh.write('deck\tlayer\trow\tcolumn\tkind\tlabel\tsize\tposY\tlines\tpresence'
             '\tleft\ttop\tright\tbottom\n')
    for deck, li, row, c, kind, label, size, posy, nl, pres, box in manifest:
        fh.write('%s\t%d\t%s\t%d\t%s\t%s\t%.4f\t%.1f\t%d\t%s\t%s\n'
                 % (deck, li, row, c, kind, label, size, posy, nl, pres,
                    '\t'.join('%.0f' % v for v in box) if box else '\t\t\t'))

ffts = sum(1 for m in manifest if m[9].startswith('fft'))
print('WROTE %s  %d bytes | clips=%d decks=%d columns=%d uniqueIds=%d'
      % (os.path.normpath(OUT), len(data.encode('latin-1')), data.count('<Clip '),
         data.count('<Deck '), data.count('<Column '), len(ids)))
print('cells: %d text, 5 static, 5 strobe, 5 shaper | %d FFT-driven, %d hand-driven'
      % (185, ffts, 200 - ffts))
print('WROTE %s' % os.path.normpath(MANIFEST))
print('layout: font %s (fallback %s) | widest word line %.0f of %.0f px: %s'
      % (PRIMARY['name'], FALLBACK_FONT['name'], widest[0], MAX_W, widest[1]))
print('layout: closest two rows come is %.0f px of clear space: %s' % closest)
