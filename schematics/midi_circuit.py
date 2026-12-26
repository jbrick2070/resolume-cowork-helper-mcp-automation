"""The two ends of a MIDI cable, after the MIDI 1.0 electrical specification: a current loop of 5 mA that lights a lamp inside the
receiver. No wire joins the two machines, so no hum can. Order: sender, plug, cable, socket, receiver; then the current runs out
through pin 4 and back through pin 5."""
import math

from pen import Sheet

s = Sheet("midi_circuit")
BIG = 46
TOP, LOW = 400, 660                                          # the two wires of the loop


def resistor(x, y, text, long=130):
    s.rect(x - long / 2, y - 24, long, 48, line=5, fill=.3, hole=True)
    s.label(x, y - 58, text, size=BIG)


def socket(x, y, side, r=120):
    """DIN 41524 with its five pins over 180 degrees, 1 4 2 5 3, laid on its side. side=1: the pins look to the right."""
    s.circle(x, y, r, w=6, fill=.12, hole=True)
    s.rect(x - side * (r - 10) - 12, y - 20, 24, 40, line=4, fill=.5)
    out = {}
    for pin, a in zip((1, 4, 2, 5, 3), (-90, -45, 0, 45, 90)):
        p = (x + side * r * .62 * math.cos(math.radians(a)), y + r * .62 * math.sin(math.radians(a)))
        s.circle(*p, 13, w=4, fill=.9 if pin in (4, 5) else .25)
        out[pin] = p
    return out


def ground(x, y):
    for k, w in enumerate((36, 23, 10)):
        s.line([(x - w, y + k * 14), (x + w, y + k * 14)], w=5)


# ---------------------------------------------------------------- sender
s.rect(60, 210, 640, 640, r=14, line=5, fill=.05)
s.line([(150, 290), (150, TOP), (560, TOP)], w=5)
s.poly([(150, 262), (134, 290), (166, 290)], fill=.6, w=4)
resistor(350, TOP, "220 OHM")
s.poly([(150, 600), (150, 720), (256, 660)], w=5, fill=.2)                      # the gate that switches the current
s.circle(270, 660, 13, w=5, hole=True)
s.line([(283, LOW), (560, LOW)], w=5)
s.line([(80, 660), (150, 660)], w=5)
resistor(420, LOW, "220 OHM")
# ---------------------------------------------------------------- cable
a, b = socket(610, 530, 1), socket(1090, 530, -1)
UP, DOWN = a[4][1], a[5][1]                                  # the heights of pins 4 and 5
for y in (UP, DOWN):
    s.line([(a[4][0] + 13, y), (b[4][0] - 13, y)], w=5)
s.line([(730, 430), (970, 430)], w=4, ink=.8)
s.line([(730, 630), (970, 630)], w=4, ink=.8)
for x in (764, 936):
    s.circle(x, 530, 16, ry=100, w=4, ink=.8)
s.line([(a[2][0] + 13, 530), (764, 530)], w=4, dash=(14, 9))
s.line([(a[2][0] - 13, 530), (560, 530), (560, 900)], w=5)
s.line([(560, TOP), (a[4][0], TOP), (a[4][0], UP - 13)], w=5)
s.line([(560, LOW), (a[5][0], LOW), (a[5][0], DOWN + 13)], w=5)
ground(560, 900)
# ---------------------------------------------------------------- receiver
s.rect(1010, 210, 850, 640, r=14, line=5, fill=.05)
s.line([(b[4][0], UP - 13), (b[4][0], TOP), (1440, TOP), (1440, 480)], w=5)
s.line([(b[5][0], DOWN + 13), (b[5][0], LOW), (1440, LOW), (1440, 580)], w=5)
resistor(1250, TOP, "220 OHM")
s.line([(1350, TOP), (1350, 500)], w=4)                                        # the diode that catches a plug turned round
s.poly([(1350, 500), (1326, 545), (1374, 545)], w=4, fill=.35)
s.line([(1326, 500), (1374, 500)], w=5)
s.line([(1350, 545), (1350, LOW)], w=4)
s.rect(1404, 440, 270, 180, r=6, line=5, fill=.10)                             # opto-isolator
s.poly([(1416, 500), (1464, 500), (1440, 548)], w=5, fill=.5)
s.line([(1416, 550), (1464, 550)], w=6)
s.line([(1440, 480), (1440, 500)], w=5)
s.line([(1440, 550), (1440, 580)], w=5)
s.line([(1592, 480), (1592, 580)], w=8)
s.line([(1592, 512), (1636, 470), (1636, 300)], w=5)
s.line([(1592, 548), (1636, 590), (1636, 760)], w=5)
s.poly([(1636, 590), (1606, 580), (1624, 560)], fill=1.0, w=0)
s.poly([(1636, 262), (1620, 290), (1652, 290)], fill=.6, w=4)
s.rect(1612, 316, 48, 80, line=5, fill=.3, hole=True)
ground(1636, 760)
s.line([(1636, 424), (1740, 424)], w=5)
s.rect(1740, 370, 100, 108, r=6, line=5, fill=.2)
# ---------------------------------------------------------------- the current, and the light it makes
s.wire([(150, 330), (150, TOP), (a[4][0], TOP), (a[4][0], UP), (b[4][0], UP), (b[4][0], TOP), (1440, TOP), (1440, 498)], w=9)
s.wire([(1440, 552), (1440, LOW), (b[5][0], LOW), (b[5][0], DOWN), (a[5][0], DOWN), (a[5][0], LOW), (290, LOW)], w=9)
for y in (506, 540):
    s.wire([(1480, y), (1566, y)], w=5)
s.wire([(1650, 424), (1734, 424)], w=6)
# ---------------------------------------------------------------- lettering
s.label(380, 160, "MIDI OUT", size=60)
s.label(1435, 160, "MIDI IN", size=60)
s.label(850, 90, "A LOOP OF 5 mA", size=60)
s.label(850, 392, "PIN 4", size=BIG)
s.label(850, 530, "PIN 2", size=BIG)
s.label(850, 670, "PIN 5", size=BIG)
s.label(236, 268, "+5 V", size=BIG)
s.label(190, 770, "DATA", size=BIG)
s.label(1424, 752, "ONLY LIGHT CROSSES", to=(1524, 560), size=BIG)
s.label(1716, 268, "+5 V", size=BIG)
s.label(1790, 424, "CHIP", size=40)
s.label(676, 930, "SHIELD: GROUNDED AT THE SENDER ONLY", to=(610, 914), size=BIG, anchor="l")
s.save()
