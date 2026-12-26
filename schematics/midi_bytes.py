"""One key pressed, as it runs down a MIDI cable: Note On, channel 1, middle C, velocity 100. Three bytes, ten bits each, 32
millionths of a second a bit. A 0 is current, a 1 is none; the smallest bit of a byte goes first (MIDI 1.0). Below, the first byte
large. Order: the scale, the three bytes, then the light runs along the signal."""
from pen import Sheet

s = Sheet("midi_bytes")
BYTES = ((0x90, "NOTE ON", "CHANNEL 1"), (0x3C, "KEY 60", "MIDDLE C"), (0x64, "VELOCITY", "100 OF 127"))


def bits(b):
    """What the line does: a start bit, eight bits from the smallest up, a stop bit."""
    return [0] + [b >> i & 1 for i in range(8)] + [1]


def trace(row, x, wide, top, low):
    p, last = [(x, top)], 1
    for i, v in enumerate(row):
        if v != last:
            p += [(x + i * wide, top if last else low), (x + i * wide, top if v else low)]
        last = v
    return p + [(x + len(row) * wide, top if last else low)]


# ---------------------------------------------------------------- the whole message
X, WIDE, TOP, LOW = 120, 54.0, 250, 360
for k, (b, name, what) in enumerate(BYTES):
    x = X + 30 + k * 10 * WIDE
    s.rect(x + 6, 214, 10 * WIDE - 12, 182, r=10, line=3, fill=.10 if k else .28)
    s.label(x + 5 * WIDE, 92, "%s = %02X" % (name, b), size=52)
    s.label(x + 5 * WIDE, 152, what, size=44)
line = [(40, TOP)]
for k, (b, _, _) in enumerate(BYTES):
    line += trace(bits(b), X + 30 + k * 10 * WIDE, WIDE, TOP, LOW)
line.append((1880, TOP))
# ---------------------------------------------------------------- the first byte, large
x, wide, top, low = 210, 150.0, 640, 830
s.line([(X + 36, 396), (x, 560)], w=3, ink=.6)
s.line([(X + 30 + 10 * WIDE - 6, 396), (x + 10 * wide, 560)], w=3, ink=.6)
s.rect(x, 560, 10 * wide, 350, r=10, line=4, fill=.07)
for i in range(1, 10):
    s.line([(x + i * wide, 570), (x + i * wide, 900)], w=2, dash=(8, 10), ink=.6)
row = bits(BYTES[0][0])
s.poly([(x, low), (x + wide, low), (x + wide, 906), (x, 906)], fill=.35, w=0)
s.poly([(x + 9 * wide, top), (x + 10 * wide, top), (x + 10 * wide, 906), (x + 9 * wide, 906)], fill=.35, w=0)
s.wire(line, w=7)
s.wire([(60, top)] + trace(row, x, wide, top, low) + [(1880, top)], w=10)
for i, v in enumerate(row):
    s.label(x + (i + .5) * wide, 868, "START" if i == 0 else "STOP" if i == 9 else str(v), size=46 if i in (0, 9) else 64)
s.label(120, 700, "NO", size=40)
s.label(120, 742, "CURRENT", size=40)
s.label(120, 806, "5 mA", size=40)
# ---------------------------------------------------------------- the scale
for a, b, y, text in ((x + wide, x + 2 * wide, 958, "32 us"), (x, x + 10 * wide, 1022, "ONE BYTE: 320 us")):
    s.line([(a, y - 16), (a, y + 16)], w=4)
    s.line([(b, y - 16), (b, y + 16)], w=4)
    s.line([(a, y), (b, y)], w=4)
    s.label((a + b) / 2 if b - a > 300 else b + 24, y, text, size=48, anchor="m" if b - a > 300 else "l")
s.label(1730, 958, "31,250 BITS A SECOND", size=48, anchor="r")
s.label(460, 500, "SMALLEST BIT FIRST", size=48)
s.save()
