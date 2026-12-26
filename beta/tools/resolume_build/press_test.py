#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
press_test.py - does every control of an APC40 mkII preset do its job in the composition that is open in Avenue?

    python -m resolume_build.press_test "packs/x/APC 40 MK II - X.xml"

A shortcut of the preset holds two things: the MIDI message of a control and the address of what it moves. The same address works over
OSC. So this sends every address of the preset to the running Avenue, one after another, and asks Avenue afterwards what has become of it:
a pad has to start its clip, a scene button its scene, a knob has to reach both ends. What it cannot see is the hand on the device: that a
key sends the message its preset expects is checked against Akai's chart by `preset_patch --check`.

Avenue: Preferences > OSC, input on port 7000, output to 127.0.0.1 port 7001. Open a copy: the test moves everything, and puts the knobs
back afterwards. Nothing is saved.
"""
import re
import socket
import struct
import sys
import time
from collections import OrderedDict

from . import apc

AVENUE, HERE = ("127.0.0.1", 7000), ("127.0.0.1", 7001)
ON = 3                                             # "connected" of a clip: 1 is loaded, 3 and 4 are playing


def pad(b):
    return b + b"\0" * (4 - len(b) % 4)


def message(path, value):
    if isinstance(value, str):
        return pad(path.encode()) + pad(b",s") + pad(value.encode())
    if isinstance(value, int):
        return pad(path.encode()) + pad(b",i") + struct.pack(">i", value)
    return pad(path.encode()) + pad(b",f") + struct.pack(">f", value)


def values(b):
    """[(address, first value)] of a packet."""
    if b[:8] == b"#bundle\0":
        out, i = [], 16
        while i < len(b):
            n = struct.unpack(">i", b[i:i + 4])[0]
            out += values(b[i + 4:i + 4 + n])
            i += 4 + n
        return out

    def text(i):
        j = b.index(b"\0", i)
        return b[i:j].decode("utf-8", "replace"), (j // 4 + 1) * 4
    path, i = text(0)
    tags, i = text(i)
    kind = tags[1:2]
    value = (struct.unpack(">" + kind, b[i:i + 4])[0] if kind in ("i", "f") else text(i)[0] if kind == "s" else kind == "T")
    return [(path, value)]


class Line(object):
    def __init__(self):
        self.ear = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.ear.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 1 << 22)
        self.ear.bind(HERE)
        self.mouth = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)

    def send(self, path, value=1):
        self.mouth.sendto(message(path, value), AVENUE)

    def press(self, path):
        """down and up again, like a finger; up first, because Avenue only notices a button that was up before"""
        self.send(path, 0)
        time.sleep(0.03)
        self.send(path, 1)
        time.sleep(0.03)
        self.send(path, 0)

    def drain(self):
        self.ear.setblocking(False)
        try:
            while True:
                self.ear.recv(65536)
        except OSError:
            pass
        self.ear.setblocking(True)

    def ask(self, path, wait=1.0):
        for _ in range(3):                                       # a packet can get lost under a busy picture
            self.drain()
            self.send(path, "?")
            until = time.time() + wait
            while time.time() < until:
                self.ear.settimeout(max(0.01, until - time.time()))
                try:
                    for p, v in values(self.ear.recv(65536)):
                        if p == path:
                            return v
                except OSError:
                    break
        return None

    def until(self, path, good, wait=2.0):
        """The value of `path`, as soon as good(value), or its last value after `wait` seconds."""
        end = time.time() + wait
        while True:
            v = self.ask(path, 0.4)
            if (v is not None and good(v)) or time.time() > end:
                return v
            time.sleep(0.03)


def shortcuts(preset):
    """[(control, address, kind)] of a preset file; kind is "press", "toggle", "set" or "turn"."""
    with open(preset, encoding="utf-8") as f:
        text = f.read()
    out = []
    for s in re.findall(r'<Shortcut name="Shortcut".*?</Shortcut>', text, re.S):
        path = re.search(r'name="InputPath" path="([^"]*)"', s).group(1)
        key = int(re.search(r'RawInputMessage key="(\d+)"', s).group(1))
        behaviour = int(re.search(r'behaviour="(\d+)"', s).group(1))
        status, number = key & 0xFF, key >> 8 & 0xFF
        seat = ("note" if status & 0xF0 == 0x90 else "cc", (status & 0x0F) + 1, number)
        kind = "press" if behaviour == 1028 else "toggle" if behaviour == 4 else "turn"
        out.append((seat, path, kind))
    return out


def deck(line, decks, wait=8.0):
    """The number of the open deck, or 0. While Avenue changes decks it may name none for a moment."""
    end = time.time() + wait
    while time.time() < end:
        for n in range(1, decks + 1):
            if line.ask("/composition/decks/%d/selected" % n):
                return n
    return 0


class Press(object):
    def __init__(self, line, layers=8, columns=8):
        self.line, self.layers, self.columns = line, layers, columns

    def playing(self, layer, column):
        return (self.line.ask("/composition/layers/%d/clips/%d/connected" % (layer, column)) or 0) >= ON

    def row(self, layer):
        return next((c for c in range(1, self.columns + 1) if self.playing(layer, c)), 0)

    def scene(self, column):
        self.line.press("/composition/columns/%d/connect" % column)
        self.line.until("/composition/layers/1/clips/%d/connected" % column, lambda v: v >= ON)

    def test(self, path, kind):
        """(ok, what happened)"""
        line = self.line
        if kind == "turn":
            was = line.ask(path)
            if was is None:
                return False, "Avenue does not know this address"
            got = []
            for want in (0.0, 1.0, was):
                line.send(path, float(want))
                got.append(line.until(path, lambda v: abs(v - want) < 0.01))
            return all(g is not None and abs(g - w) < 0.01 for g, w in zip(got, (0, 1, was))), "0 to 1 and back to %.2f" % was
        if kind == "toggle":
            was = line.ask(path)
            if was is None:
                return False, "Avenue does not know this address"
            line.send(path, int(not was))
            now = line.until(path, lambda v: bool(v) != bool(was))
            line.send(path, int(bool(was)))
            back = line.until(path, lambda v: bool(v) == bool(was))
            return now is not None and bool(now) != bool(was) and bool(back) == bool(was), "%s, then %s" % (("on", "off") if not was else ("off", "on"))
        m = re.match(r"/composition/layers/(\d+)/clips/(\d+)/connect$", path)
        if m:
            layer, column = map(int, m.groups())
            line.press("/composition/layers/%d/clear" % layer)
            line.until(path + "ed", lambda v: v < ON)
            line.press(path)
            return (line.until(path + "ed", lambda v: v >= ON) or 0) >= ON, "starts clip %d of layer %d" % (column, layer)
        m = re.match(r"/composition/columns/(\d+)/connect$", path)
        if m:
            column = int(m.group(1))
            self.scene(self.columns if column != self.columns else 1)
            line.press(path)
            line.until("/composition/layers/1/clips/%d/connected" % column, lambda v: v >= ON)
            rows = [n for n in range(1, self.layers + 1) if self.playing(n, column)]
            return 1 in rows and len(rows) > 3, "scene %d on layers %s" % (column, " ".join(map(str, rows)))
        if path in ("/composition/connectnextcolumn", "/composition/connectprevcolumn"):
            self.scene(4)
            line.press(path)
            want = 5 if "next" in path else 3
            line.until("/composition/layers/1/clips/%d/connected" % want, lambda v: v >= ON)
            now = self.row(1)
            return now == want, "scene 4 to scene %d" % now
        m = re.match(r"/composition/layers/(\d+)/clear$", path)
        if m:
            layer = int(m.group(1))
            line.press("/composition/layers/%d/clips/2/connect" % layer)
            up = line.until("/composition/layers/%d/clips/2/connected" % layer, lambda v: v >= ON) or 0
            line.press(path)
            down = line.until("/composition/layers/%d/clips/2/connected" % layer, lambda v: v < ON)
            return up >= ON and down is not None and down < ON, "layer %d goes empty" % layer
        if path == "/composition/disconnectall":
            self.scene(2)
            line.press(path)
            end = time.time() + 4                                   # the layers fade out, each in its own time
            left = [1]
            while left and time.time() < end:
                left = [n for n in range(1, self.layers + 1) if self.row(n)]
            return not left, "all layers go empty" if not left else "still playing: %s" % left
        m = re.match(r"(/composition(?:/layers/\d+)?)/select$", path)
        if m:
            line.send("/composition/select" if "layers" in path else "/composition/layers/1/select")
            time.sleep(0.15)
            line.press(path)
            state = line.until(m.group(1) + "/selected", lambda v: bool(v), 1.0)
            return bool(state), "selected"
        return False, "this test does not know what it should do"


def main():
    preset = sys.argv[1]
    line = Line()
    press = Press(line)
    inventory = apc.physical_inventory()
    jobs, result = shortcuts(preset), OrderedDict()
    decks = 0
    while line.ask("/composition/decks/%d/selected" % (decks + 1), 0.4) is not None:
        decks += 1
    start = deck(line, decks)
    done = {}
    for seat, path, kind in jobs:
        if (path, kind) not in done:
            if path in ("/composition/selectnextdeck", "/composition/selectprevdeck"):
                step = 1 if "next" in path else -1
                line.press("/composition/decks/%d/select" % (1 if step > 0 else decks))
                line.until("/composition/decks/%d/selected" % (1 if step > 0 else decks), bool, 8.0)
                seen, slowest, lost = [deck(line, decks)], 0.0, 0
                for _ in range(decks - 1):
                    time.sleep(0.5)                                 # a finger's pace: Avenue is busy for a moment after a change of deck
                    for again in (False, True):                     # Avenue now and then misses a press while it loads a deck
                        pressed = time.time()
                        line.press(path)
                        if line.until("/composition/decks/%d/selected" % (seen[-1] + step), bool, 3.0):
                            break
                        lost += 1
                    slowest = max(slowest, time.time() - pressed)
                    seen.append(deck(line, decks))
                done[path, kind] = lost < 2 and seen == list(range(1, decks + 1))[::step], "walks through all %d decks, one by one: %s, the slowest in %.1f s%s" % (
                    decks, " ".join(map(str, seen)), slowest, "; presses that Avenue missed: %d" % lost if lost else "")
                line.press("/composition/decks/%d/select" % start)
                line.until("/composition/decks/%d/selected" % start, bool, 8.0)
            else:
                done[path, kind] = press.test(path, kind)
        result.setdefault(seat, []).append((path, done[path, kind]))
    bad = [(s, p, r) for s, rows in result.items() for p, r in rows if not r[0]]
    for seat, rows in result.items():
        for path, (ok, said) in rows:
            print("%-4s %-24s %-62s %s" % ("ok" if ok else "BAD", apc.PHYSICAL_NAMES.get(seat, "%s ch%d %d" % seat), path.replace("/composition", ""), said))
    idle = [apc.PHYSICAL_NAMES.get(s, s) for s in inventory if s not in result]
    print("\n%d of %d controls have a job, %d shortcuts, %d addresses; not working: %d%s" % (
        len(result), len(inventory), len(jobs), len(done), len(bad), "; without a job: %s" % idle if idle else ""))
    return 1 if bad or idle else 0


if __name__ == "__main__":
    sys.exit(main())
