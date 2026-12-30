#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
live_audit.py - walk every deck and column of a composition on the running Avenue and measure what the
performer would actually see.

    python -u -m resolume_build.live_audit "packs/signal-lost/Signal Lost - Transmission From Tomorrow.avc" \
        --still 2:6,4:8 --out research/audit/signal-lost

Opens a TEMPORARY copy (never the original: Avenue may re-save an open file when it quits), lifts solo,
bypass and crossfader sides in the live state only, then for every deck and column: connects the column,
lets the clip crossfades settle, records the Composition Monitor for a couple of seconds and measures

  brightness   mean luminance, share of near-black and near-white pixels
  motion       frame-to-frame change (a column that moves in silence is a kinetic column)
  flashing     luminance swing and reversals per second (the three-flashes-a-second guideline)
  captions     layer 5 soloed: the bounding box of the text, inside the safe margins or not
  gpu          Avenue's 3D-engine utilisation during the capture (Windows GPU Engine counters)

After the walk it presses every effect button of the composition, one at a time and as wet as its knob goes, over the
brightest scene (or the scenes named with --rack) and counts the flashes again.

It writes <out>.json and <out>.md, also when the run stops early: both then say so and hold what was measured until then.
Columns named with --still are allowed to be nearly motionless.
It takes the screen for a few minutes (Avenue is brought to the front), so run it only when the rig
has been handed over. The audio-driven parts only move if music is playing into Avenue.
"""
import argparse
import json
import os
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from resolume_build import gallery, rig, screen            # noqa: E402
from resolume_build.before_after import temp_copy          # noqa: E402
from resolume_build.library import slug                    # noqa: E402

SIZE = (320, 180)
FPS = 8
SECONDS = 2.5
FLASH_SECONDS = 1.5               # a second capture, at the screen's own rate, only for flashes
SETTLE = 1.3
SAFE = 0.03                      # captions must stay this far (fraction of the frame) from every edge
CAPTION_LAYER = 5


def ask(call, *args):
    """A request to Avenue, three times if need be: it drops a connection now and then."""
    for pause in (0.5, 1.5, 0):
        try:
            return call(*args)
        except OSError:
            if not pause:
                raise
            time.sleep(pause)


def avenue_pid():
    import psutil
    for p in psutil.process_iter(["name", "pid"]):
        if (p.info["name"] or "").lower() == "avenue.exe":
            return p.info["pid"]
    return None


def start_gpu(pid, samples=2):
    """A PowerShell Get-Counter running while the frames are captured; collect() returns the readings."""
    cmd = ("$s = Get-Counter '\\GPU Engine(*pid_%d*engtype_3D)\\Utilization Percentage' -SampleInterval 1 "
           "-MaxSamples %d -ErrorAction SilentlyContinue; ($s | ForEach-Object { "
           "($_.CounterSamples | Measure-Object CookedValue -Sum).Sum }) -join ','" % (pid, samples))
    return subprocess.Popen(["powershell", "-NoProfile", "-Command", cmd], stdout=subprocess.PIPE,
                            stderr=subprocess.DEVNULL, text=True)


def collect_gpu(proc):
    try:
        out, _ = proc.communicate(timeout=20)
        vals = [float(x) for x in out.strip().split(",") if x.strip()]
        return (max(vals) if vals else None)
    except Exception:
        return None


def lum(img):
    return np.asarray(img.convert("L").resize(SIZE), dtype=np.float32) / 255.0


def grab(hwnd, n, fps):
    frames, t_next = [], time.time()
    for _ in range(n):
        frames.append(lum(screen.grab_monitor(hwnd, front=False)))
        t_next += 1.0 / fps
        time.sleep(max(0.0, t_next - time.time()))
    return frames


def stats(frames, fps):
    means = np.array([f.mean() for f in frames])
    diffs = [float(np.abs(frames[i + 1] - frames[i]).mean()) for i in range(len(frames) - 1)]
    moving = [float((np.abs(frames[i + 1] - frames[i]) > 0.03).mean()) for i in range(len(frames) - 1)]
    lag = max(1, int(fps))                                  # one second apart: slow drift shows up here
    drift = [float((np.abs(frames[i + lag] - frames[i]) > 0.03).mean()) for i in range(len(frames) - lag)]
    return dict(mean=float(means.mean()), black=float(np.mean([(f < 0.03).mean() for f in frames])),
                white=float(np.mean([(f > 0.95).mean() for f in frames])),
                motion=float(np.mean(diffs)) if diffs else 0.0, swing=float(means.max() - means.min()),
                moving_px=float(np.mean(moving)) if moving else 0.0,
                drift_px=float(np.mean(drift)) if drift else 0.0)


def flash_rate(times, frames, step=0.10, area=0.25):
    """Flashes in the worst second of the capture, the way the guidelines count them: a flash is a pair of opposite luminance changes of a tenth or
    more. This is the number that at least a quarter of the frame reaches within one second, counted pixel by pixel, so
    stripes that travel or turn count like a picture that blinks. Every one-second window is counted, by the times of the
    pictures: a burst is not thinned out by the quiet around it. The rate over the whole capture counts too, where that is
    higher: one second is too short to tell 3.4 flashes from three. Also returns the fastest rate this capture could have seen."""
    if len(frames) < 3 or times[-1] <= times[0]:
        return 0.0, 0.0
    stack = np.asarray(frames, dtype=np.float32)
    turn = stack[0].copy()                       # each pixel's last extreme
    way = np.zeros_like(turn)                    # the direction it has moved since
    flips = [np.zeros(turn.shape, dtype=np.uint16)]      # and how often it has turned round, up to each picture
    for frame in stack[1:]:
        up, down = frame - turn > step, turn - frame > step
        flips.append(flips[-1] + ((up & (way <= 0)) | (down & (way >= 0))))
        way = np.where(up, 1, np.where(down, -1, way))
        turn = np.where(way > 0, np.maximum(turn, frame), np.where(way < 0, np.minimum(turn, frame), turn))
        turn = np.where(up | down, frame, turn)
    seconds = times[-1] - times[0]
    ends = np.searchsorted(times, np.asarray(times) + 1.0)          # the first picture outside each one's second
    most = max(np.quantile(flips[end - 1] - flips[max(start - 1, 0)], 1.0 - area, method="higher")
               for start, end in enumerate(ends))
    # A flash is a whole pair: at three a second a window can also catch a seventh change, which is not a fourth flash.
    whole = np.quantile(flips[-1], 1.0 - area, method="higher")
    return max(float(most // 2), round(float(whole // 2 / seconds), 1)), round(float((len(frames) - 1) / seconds / 2.0), 1)


def caption_box(hwnd, layer, settle=1.2, dark=False):
    """Bounding box of the TEXT layer's visible text as fractions of the frame, or None.
    Light text is found by soloing the layer on black. Dark text on a light bed is found by comparing the bed
    alone (layer 1) with bed + text."""
    ref = None
    if dark:
        ask(rig.put, "/composition/layers/1", {"solo": {"value": True}})
        time.sleep(0.9)
        ref = grab(hwnd, 2, 4)[-1]
    ask(rig.put, "/composition/layers/%d" % layer, {"solo": {"value": True}})
    time.sleep(settle)
    f = grab(hwnd, 3, 6)
    mask = (lambda x: np.abs(x - ref) > 0.08) if dark else (lambda x: x > 0.12)
    if max(float(mask(x).sum()) for x in f) < 12:          # an animated caption may be between loops: look for 6 s
        f += grab(hwnd, 12, 2)
    ask(rig.put, "/composition/layers/%d" % layer, {"solo": {"value": False}})
    if dark:
        ask(rig.put, "/composition/layers/1", {"solo": {"value": False}})
    best = max(f, key=lambda x: float(mask(x).sum()))
    ys, xs = np.where(mask(best))
    if len(xs) < 12:
        return None
    h, w = best.shape
    return dict(x0=round(xs.min() / w, 3), x1=round((xs.max() + 1) / w, 3),
                y0=round(ys.min() / h, 3), y1=round((ys.max() + 1) / h, 3))


def caption_ok(b):
    if b is None:
        return True
    return b["x0"] >= SAFE and b["y0"] >= SAFE and b["x1"] <= 1 - SAFE and b["y1"] <= 1 - SAFE


def caption_info(col, layer=CAPTION_LAYER):
    """(has text, text luminance 0..1) of the TEXT layer's clip in this column."""
    try:
        c = rig.get("/composition/layers/%d/clips/%d" % (layer, col))
        sp = c["video"]["sourceparams"]
        text = str(sp.get("Text", {}).get("value", "")).strip()
        colr = str(sp.get("Color", {}).get("value", "#ffffffff")).lstrip("#")
        r, g, b = (int(colr[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
        return bool(text), 0.299 * r + 0.587 * g + 0.114 * b
    except Exception:
        return False, 1.0


def parse_cells(text):
    return {tuple(int(x) for x in p.split(":")) for p in text.split(",")} if text else set()


def rack_wets(avc):
    """{effect: 0..1}: how wet the knob can make each effect that lies on the whole composition."""
    out = {}
    for fx in ET.parse(avc).getroot().findall("VideoTrack/RenderPass/RenderPass"):
        knob = fx.find("Params/ParamRange[@name='Opacity']/ValueRange")
        out[slug(fx.get("name"))] = float(knob.get("max")) if knob is not None else 1.0
    return out


def press_rack(hwnd, wets, rack, deck, col):
    """Add to `rack` the flashes of each of those effects over the scene that is playing. Button and knob go back to where they
    were. An effect that could not be measured keeps its error; one that cannot be switched off again ends the pass."""
    for fx in ask(rig.composition)["video"]["effects"]:
        if slug(fx["name"]) == "transform":
            continue
        wet = wets.get(slug(fx["name"]), 1.0)
        knob = fx["params"].get("Opacity") or fx.get("mixer", {}).get("Opacity")
        moves = [(fx["bypassed"], False)] + ([(knob, wet)] if knob else [])
        row = dict(effect=fx["name"], wet=wet, deck=deck, col=col)
        rack.append(row)
        try:
            for param, value in moves:
                ask(rig.put, "/parameter/by-id/%d" % param["id"], {"value": value})
            time.sleep(0.7)
            row["flash_hz"], row["flash_limit_hz"] = flash_rate(*screen.sample_luma(hwnd, FLASH_SECONDS))
        except OSError as e:
            row["error"] = repr(e)
        finally:
            for param, _ in moves:
                ask(rig.put, "/parameter/by-id/%d" % param["id"], {"value": param["value"]})
        time.sleep(0.3)
        print("  %-18s wet %.2f %s" % (fx["name"], wet, row.get("error") or "flash %.1f Hz" % row["flash_hz"]), flush=True)


def run(avc, still, out, cells, rack, decks=None, captions=True, press=True, over=()):
    """Add to `cells` what each column showed, and to `rack` what each effect button did over the scenes in `over`, or over the
    brightest one. The caller owns both lists, so an error on the way loses nothing."""
    path = temp_copy(avc, "audit")
    print("opening %s" % os.path.basename(path), flush=True)
    t0 = time.time()
    c = gallery.open_and_wait(path, timeout=900)
    if not c:
        raise SystemExit("did not open: nothing was changed")
    print("opened after %.0f s" % (time.time() - t0), flush=True)
    gallery.reveal(c)
    ask(rig.post, "/composition/disconnect-all")
    time.sleep(2.5)
    hwnd = screen.avenue_hwnd()
    screen.bring_to_front(hwnd)
    with screen.pinned(hwnd):
        pid = avenue_pid()
        ndecks = len(c["decks"])
        ncols = len(c["columns"])
        for deck in range(1, ndecks + 1):
            if decks and deck not in decks:
                continue
            ask(rig.post, "/composition/decks/%d/select" % deck)
            time.sleep(1.2)
            cd = ask(rig.composition)
            dname = cd["decks"][deck - 1]["name"]["value"]
            for col in range(1, ncols + 1):
                ask(rig.post, "/composition/columns/%d/connect" % col)
                time.sleep(SETTLE)
                gpu = start_gpu(pid) if pid else None
                frames = grab(hwnd, int(FPS * SECONDS), FPS)
                s = stats(frames, FPS)
                s["flash_hz"], s["flash_limit_hz"] = flash_rate(*screen.sample_luma(hwnd, FLASH_SECONDS))
                try:
                    from PIL import Image
                    d_ = os.path.join(os.path.dirname(out) or ".", "frames", os.path.basename(out))
                    os.makedirs(d_, exist_ok=True)
                    Image.fromarray((frames[-1] * 255).astype("uint8")).save(os.path.join(d_, "d%dc%d.png" % (deck, col)))
                except Exception:
                    pass
                s["gpu_max"] = collect_gpu(gpu) if gpu else None
                cn = cd["columns"][col - 1]["name"]["value"]
                exp, lumi = caption_info(col) if captions else (False, 1.0)
                cb = caption_box(hwnd, CAPTION_LAYER, dark=(lumi < 0.25)) if captions else None
                s.update(deck=deck, deck_name=dname, col=col, col_name=cn, caption=cb, caption_expected=exp,
                         still=((deck, col) in still))
                cells.append(s)
                print("deck %d col %d %-18s mean %.2f motion %.4f swing %.2f flash %.1f Hz gpu %s caption %s" % (
                    deck, col, cn[:18], s["mean"], s["motion"], s["swing"], s["flash_hz"],
                    "-" if s["gpu_max"] is None else "%.0f%%" % s["gpu_max"],
                    "-" if cb is None else "%.2f..%.2f x %.2f..%.2f" % (cb["x0"], cb["x1"], cb["y0"], cb["y1"])), flush=True)
        if press and cells:
            best = max(cells, key=lambda s: s["mean"])
            for deck, col in sorted(over) or [(best["deck"], best["col"])]:
                print("effect buttons over deck %d col %d" % (deck, col), flush=True)
                ask(rig.post, "/composition/decks/%d/select" % deck)
                time.sleep(1.2)
                ask(rig.post, "/composition/columns/%d/connect" % col)
                time.sleep(SETTLE)
                press_rack(hwnd, rack_wets(avc), rack, deck, col)
        ask(rig.post, "/composition/disconnect-all")


def findings(cells, rack=()):
    f = {"black": [], "blown": [], "frozen": [], "flashy": [], "caption_missing": [], "caption_edge": [], "gpu_heavy": [],
         "not_measured": []}
    for s in cells:
        tag = "deck %d col %d %s" % (s["deck"], s["col"], s["col_name"])
        if s["mean"] < 0.025:
            f["black"].append(tag)
        if s["mean"] > 0.85 or s["white"] > 0.30:
            f["blown"].append("%s (mean %.2f, %.0f%% white)" % (tag, s["mean"], 100 * s["white"]))
        if (s["motion"] < 0.0015 and s["swing"] < 0.01 and s.get("moving_px", 0.0) < 0.003
                and s.get("drift_px", 0.0) < 0.01 and s["mean"] >= 0.025 and not s["still"]):
            f["frozen"].append("%s (%.2f%% of pixels change per frame, %.2f%% over a second)" % (
                tag, 100 * s.get("moving_px", 0.0), 100 * s.get("drift_px", 0.0)))
        if s["flash_hz"] > 3.0:
            f["flashy"].append("%s (%.1f flashes a second)" % (tag, s["flash_hz"]))
        if s.get("caption_expected") and s["caption"] is None:
            f["caption_missing"].append("%s (a caption is set but nothing is visible)" % tag)
        if not caption_ok(s["caption"]):
            b = s["caption"]
            f["caption_edge"].append("%s (box %.2f..%.2f x %.2f..%.2f)" % (tag, b["x0"], b["x1"], b["y0"], b["y1"]))
        if s["gpu_max"] is not None and s["gpu_max"] > 85:
            f["gpu_heavy"].append("%s (%.0f%%)" % (tag, s["gpu_max"]))
    for r in rack:
        tag = "%s on, wet %.2f, over deck %d col %d" % (r["effect"], r["wet"], r["deck"], r["col"])
        if "flash_hz" not in r:
            f["not_measured"].append("%s (%s)" % (tag, r.get("error", "the run stopped here")))
        elif r["flash_hz"] > 3.0:
            f["flashy"].append("%s (%.1f flashes a second)" % (tag, r["flash_hz"]))
    return f


def write(out, name, cells, rack=(), stopped=""):
    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    f = findings(cells, rack)
    with open(out + ".json", "w", encoding="utf-8") as fh:
        json.dump(dict(composition=name, stopped=stopped, cells=cells, rack=list(rack), findings=f), fh, indent=1)
    gp = [s["gpu_max"] for s in cells if s["gpu_max"] is not None]
    seen = [s["flash_limit_hz"] for s in cells + list(rack) if "flash_limit_hz" in s]
    lines = ["# Live audit - %s" % name, ""]
    if stopped:
        lines += ["**The run stopped early (%s), so this report is not complete.**" % stopped, ""]
    lines += ["%d columns walked, effect buttons pressed %d times. Motion in silence unless music was playing; flashes up to "
              "%.0f Hz could be seen." % (len(cells), len(rack), min(seen or [0])), ""]
    lines.append("| finding | count |")
    lines.append("|---|---|")
    for k, v in f.items():
        lines.append("| %s | %d |" % (k.replace("_", " "), len(v)))
    if gp:
        lines.append("| gpu max / mean of maxima | %.0f%% / %.0f%% |" % (max(gp), sum(gp) / len(gp)))
    lines.append("")
    for k, v in f.items():
        if v:
            lines += ["## %s" % k.replace("_", " "), ""] + ["- " + x for x in v] + [""]
    with open(out + ".md", "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))
    return f


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("avc")
    ap.add_argument("--out", required=True, help="path stem for the .json and .md reports")
    ap.add_argument("--still", default="", help="deck:column pairs designed to be nearly motionless, e.g. 2:6,4:8")
    ap.add_argument("--decks", default="", help="only these decks, e.g. 1,3")
    ap.add_argument("--no-captions", action="store_true")
    ap.add_argument("--rack", default="", help="press the effect buttons over these deck:column pairs, not over the brightest")
    ap.add_argument("--no-rack", action="store_true", help="leave the effect buttons alone")
    a = ap.parse_args()
    decks = {int(x) for x in a.decks.split(",")} if a.decks else None
    cells, rack, stopped = [], [], ""
    try:
        run(a.avc, parse_cells(a.still), a.out, cells, rack, decks, not a.no_captions, not a.no_rack, parse_cells(a.rack))
    except BaseException as e:            # Ctrl+C as well: the walk takes minutes, so what it has measured is written
        stopped = repr(e)
        raise
    finally:
        if cells:
            f = write(a.out, os.path.basename(a.avc), cells, rack, stopped)
            print("wrote %s.json / .md  |  %s" % (a.out, "  ".join("%s %d" % (k, len(v)) for k, v in f.items())), flush=True)


if __name__ == "__main__":
    main()
