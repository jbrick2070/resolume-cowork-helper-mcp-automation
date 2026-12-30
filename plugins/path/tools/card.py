"""python plugins/path/tools/card.py FILE...: the id card that a program finds which only reads a plugin's file.

It looks for FFGL's PluginInfoStruct: version 1 or 2, a small second number, four letters, a name. The first one has to be the plugin's own.
Juicebar's upload page read "insi" and "de:" from 3Dster 1.3.1, because "inside:" lay behind two such numbers by chance."""
import re
import sys

CARD = re.compile(rb"(?=([\x01\x02])\0\0\0([\0-\x0f])\0\0\0([ -~]{4})([ -~]{1,16})(\0|[\0-\x02]\0\0\0))", re.S)


def cards(path):
    with open(path, "rb") as f:
        return [(m[3].decode(), m[4].decode(), m[1][0], m[2][0], m.start()) for m in CARD.finditer(f.read())]


if __name__ == "__main__":
    bad = 0
    for path in sys.argv[1:]:
        got = cards(path)
        good = bool(got) and got[0][0] in ("3DST", "3DSF") and all(c[:2] == got[0][:2] for c in got)
        bad += not good
        print("ok  " if good else "BAD ", path, got[:6])
    raise SystemExit(bad)
