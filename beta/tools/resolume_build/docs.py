#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
docs.py - README and run sheet for a standard-instrument pack, written from
the bible and the build manifest so they cannot drift from the files.
"""
import json
import os

from . import instrument as INST
from .pack import safe_name


def crossfader_text(full_centre, sides):
    """What the crossfader does. sides: {layer name: "A" (left), "B" (right) or "" (no side)}, from the build manifest."""
    if full_centre == "free":
        return ("**The crossfader** does nothing in this pack, on purpose: no layer is on a side, so the crossfader "
                "cannot fade the picture away.")

    def on(side):
        return " and ".join(", ".join(k for k, v in sides.items() if v == side).rsplit(", ", 1)) or "nothing"
    return "**The crossfader:** hard left takes out %s, hard right takes out %s. %s are on no side and stay up. %s" % (
        on("B"), on("A"), on(""), "The centre shows everything at full brightness." if full_centre else
        "The centre shows both sides, each at about half brightness.")


def plugin_step(out_dir, bible):
    """How to install the plugins of a pack that needs some, else "". If the bible does not say it, the finished composition
    does: each of our own plugins in it has an FFGLPlugin element."""
    text = bible.get("needs", "")
    avc = os.path.join(out_dir, safe_name(bible["comp_name"]) + ".avc")
    if not text and os.path.exists(avc):
        found = open(avc, "rb").read()
        if any(b'"%s"' % name in found for name in (b"3Dster", b"3Dster FX", b"Path Picture")):
            text = ("copy the `.dll` files and the folders `models` and `pictures` from `plugins/path/bin` at the top of this repository "
                    "(from the pack folder: `../../plugins/path/bin`) into `Documents/Resolume Avenue/Extra Effects`, and restart Avenue. "
                    "Without them the 3D models and the schematics are missing; everything else plays.")
        elif b"<FFGLPlugin " in found:
            text = "copy the DLL files from `plugins/` into `Documents/Resolume Avenue/Extra Effects` and restart Avenue."
    if text and "Windows" not in text:
        text += " They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it."
    return text


def write_docs(out_dir, bible, manifest, extra_notes=None):
    pack = bible["pack_name"]
    comp = safe_name(bible["comp_name"])                  # the name of the file, as pack.py writes it
    preset = "APC 40 MK II - %s" % pack
    needs = plugin_step(out_dir, bible)
    made_from = bible.get("made_from", "stock Resolume generators, 3D models and schematics drawn by our own plugins" if "schematics" in needs else
                          "stock Resolume generators and this pack's own plugins, no media files" if needs else
                          "all stock Resolume generators, no media files and no third-party plugins")
    free = bible.get("full_centre") == "free"
    decks = bible["decks"]
    counts = manifest["counts"]
    nd = len(decks)
    nword = {1: "one", 2: "two", 3: "three", 4: "four", 5: "five", 6: "six", 7: "seven", 8: "eight"}.get(nd, str(nd))
    readme = []
    A = readme.append
    A("# %s" % pack)
    A("")
    A("*%s*" % bible.get("tagline", ""))
    A("")
    A("A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: "
      "%d clips, %s. %d parameters follow the music through Resolume's external FFT."
      % (counts["clips"], made_from, counts["fft_nodes"]))
    A("")
    A("| | |")
    A("|---|---|")
    A("| `%s.avc` | the composition: %d decks x 8 layers x 8 scenes |" % (comp, nd))
    A("| `%s.xml` | the APC40 mkII preset - every control has a job%s |" % (
        preset, " except the crossfader" if free else ""))
    A("| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |")
    A("| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |")
    A("| `docs/DECKS.md` | the %s worlds, scene by scene |" % nword)
    A("| `BUILD_REPORT.txt` | what the builder repaired, if anything |")
    A("")
    if needs:
        A("**Install first:** %s" % needs)
        A("")
    A("## The %s worlds" % nword)
    A("")
    for i, d in enumerate(decks, start=1):
        A("**%d. %s**%s - %s" % (i, d["name"], " (%s)" % d["theme"] if d.get("theme") else "",
                                 d.get("world", "")))
        A("")
        A("Scenes: " + " -> ".join(d["columns"]))
        A("")
    A("## How it plays")
    A("")
    A("* **Decks are worlds.** LEFT / RIGHT walk the %s deck tabs." % nword)
    # A row the pack keeps out of the column trigger (bible "ignore_column") is not fired by a scene; the SCOPE never is.
    left = [INST.LAYER_ROLES[n - 1] for n in sorted(set(bible.get("ignore_column") or []) - {INST.SCOPE_LAYER})]
    fired = "seven layers at once" if not left else "%s layers at once (%s and SCOPE are left alone)" % (
        {6: "six", 5: "five", 4: "four", 3: "three"}.get(7 - len(left), str(7 - len(left))), ", ".join(left))
    A("* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / "
      "DOWN walk all eight. A scene fires %s, "
      "composed as one picture; the SCOPE starts with PLAY or SHIFT and "
      "then keeps running." % fired)
    A("* **Pads are the five playable layers.** Bottom row = BED, then BODY, "
      "FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN "
      "only change with a scene.")
    A("* " + crossfader_text(bible.get("full_centre"), manifest["crossfader"]))
    rack = manifest["rack"]
    A("* **The rack** is %d effects in four banks on the button rows "
      "(RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/"
      "NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus "
      "four always-armed macros on knobs 5-8: %s. BANK LOCK is CLEAN - every "
      "link to zero." % (sum(len(b["effects"]) for b in rack["banks"]),
                         ", ".join(m["label"] for m in rack["macros"])))
    A("* **FFT** lives on the Track knobs: depth and release of ECHO (lows, "
      "knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of "
      "the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).")
    A("")
    if bible.get("notes"):                                # the pack's own chapter, in Markdown
        for line in bible["notes"]:
            A(line)
        A("")
    A("## FFT philosophy")
    A("")
    A(bible.get("fft_philosophy", ""))
    A("")
    A("## Where the names come from")
    A("")
    A("The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; "
      "the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.")
    if bible.get("rig_check"):
        A("")
        A(bible["rig_check"])
    if extra_notes:
        A("")
        A("## Notes")
        A("")
        for n in extra_notes:
            A("* " + n)
    A("")
    with open(os.path.join(out_dir, "README.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(readme))

    rs = []
    B = rs.append
    B("# %s - run sheet" % pack)
    B("")
    B("## Before the first frame")
    B("")
    steps = ["**Install.** Copy `%s.xml` into `Documents\\Resolume Avenue\\Shortcuts\\MIDI\\` and `%s.avc` into "
             "`Documents\\Resolume Avenue\\Compositions\\`. If Windows keeps your Documents in OneDrive, use that folder."
             % (preset, comp)]
    if needs:
        steps.append("**Plugins.** " + needs[0].upper() + needs[1:])
    steps += ["**Audio in.** Preferences > Audio: choose the input your music comes in on: line-in, microphone or a "
              "virtual cable such as VB-Audio. The composition listens to it through the external FFT; without an input "
              "nothing follows the music.",
              "**Controller.** Preferences > MIDI: `APC40 mkII` as input AND output (the output lights the pads).",
              "Open the composition. It selects its own MIDI preset." if bible.get("selects_preset", True) else
              "Open the composition. With an APC40, choose the preset once: Shortcuts > Edit MIDI, then `%s`. The show leaves the control "
              "file you use alone, so nobody loses their own." % preset,
              "All eight faders up. The CROSSFADER does nothing in this pack." if free else
              "All eight faders up, the CROSSFADER in the centre."]
    for i, step in enumerate(steps, start=1):
        B("%d. %s" % (i, step))
    B("")
    B("## Opening")
    B("")
    B("* **PLAY** fires scene 1 of the current deck and starts the SCOPE, "
      "the line on layer 8 (fader 8).")
    B("* **Sound check:** Track knob 7 up until the SCOPE breathes with the "
      "music. If it does not follow the music, the audio input is not set.")
    B("* Track knobs 1-6 shape ECHO (1 depth, 2 release), GLOW (3, 4) and "
      "FRINGE (5, 6) once Device knobs 5-7 are up.")
    B("* **FFT GAIN is the TEMPO knob:** Avenue's global audio gain. Turn it "
      "up when the picture is too calm for the room, down when it slams. "
      "METRONOME puts it back to the middle.")
    B("* **TIME is Track knob 8**: composition speed, 0 to 2x with 1x at "
      "the centre. TAP TEMPO puts it back to exactly 1x.")
    B("")
    B("## Playing")
    B("")
    B("* Scenes with Scene Launch 1-5 and UP/DOWN (UP is the next scene); "
      "worlds with LEFT/RIGHT.")
    B("* Pads mix the five playable layers across all eight scenes.")
    B("* Effects: lit button = active. Device knobs 1-4 are the four banks' "
      "wetness, 5-8 the macros. CUE LEVEL nudges all four banks together "
      "(anticlockwise toward the clean picture).")
    B("* **STOP ALL CLIPS** ejects everything. **RECORD** is blackout "
      "(press again to return). The footswitch is a momentary blackout.")
    B("* **STOP** clears the five pad layers, BED included; AURA, GRAIN and "
      "SCOPE stay. Your APC40 mkII may not have this button: CLIP STOP 1-5 "
      "clear the same layers one by one.")
    B("* **BANK LOCK = CLEAN.** Every effect dry, every macro off, picture "
      "untouched. Avenue has no soft-takeover: after CLEAN the physical "
      "knobs are where you left them, so the next knob you touch jumps. "
      "Sweep CUE LEVEL to come back smoothly.")
    B("")
    B("## Signature moments, deck by deck")
    B("")
    for d in decks:
        B("**%s**" % d["name"])
        for m in d.get("moments", []):
            B("- " + m)
        B("")
    with open(os.path.join(out_dir, "docs", "RUN_SHEET.md"), "w",
              encoding="utf-8") as f:
        f.write("\n".join(rs))


if __name__ == "__main__":
    import sys
    out = sys.argv[1]
    bible = json.load(open(os.path.join(out, "bible.json"), encoding="utf-8"))
    manifest = json.load(open(os.path.join(out, "manifest.json"),
                              encoding="utf-8"))
    write_docs(out, bible, manifest)
