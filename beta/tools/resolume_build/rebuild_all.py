#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
rebuild_all.py - rebuild the shipped packs from their own bible.json + decks.json on the
current library (7.29), with each pack's original settings recovered from its files.

    python -m resolume_build.rebuild_all --check [--only slug,slug]   # build to a scratch dir, diff only
    python -m resolume_build.rebuild_all --write [--only slug,slug]   # overwrite the pack in place, guides included

--check proves the recovery: a pack rebuilt with no design change must differ from the shipped
file by nothing but what you changed on purpose. Recovered per pack: id base and preset id (from
the .avc / preset), layer blend overrides (read off the shipped layers' mixers), theme (SPEC).
"""
import argparse
import glob
import json
import os
import re
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from resolume_build import pack as PACK            # noqa: E402
from resolume_build import racks as RACKS          # noqa: E402
from resolume_build import build_cli as CLI        # noqa: E402
from resolume_build import docs as DOCS            # noqa: E402
from resolume_build import spectral_pass as SP     # noqa: E402
from resolume_build.preset_patch import PACKS      # noqa: E402  (packs/, or beta/ in the public repository)

# slug -> (folder, avc glob, theme). Theme is the rack theme the pack was built with.
# A pack that renames its layers has a build script of its own in its folder and is not listed here.
SPEC = {
    "studio-one": ("studio-one", "Studio One - War Of The Worlds 1938.avc", "studio"),
    "dead-air": ("dead-air", "Dead Air Listening Posts.avc", "dead-air"),
    "dew-line": ("dew-line", "Dew Line - The Spinningwork.avc", "arachne"),
    "library-hand": ("library-hand", "The Library And The Hand - GUSTO.avc", "library-hand"),
    "path-dependence": ("path-dependence", "Path Dependence.avc", "path-dependence"),
    "signal-lost": ("signal-lost", "Signal Lost - Transmission From Tomorrow.avc", "signal-lost"),
    "the-manual": ("the-manual", "The Manual - Avenue 7.28.1.avc", "the-manual"),
    "the-surface": ("the-surface", "The Surface - APC40 mkII + MIDI.avc", "the-surface"),
    "the-mixers": ("the-mixers", "The Mixers - V-4, MXPro, MX-1 + JVC.avc", "the-mixers"),
    "ecdysis": ("ecdysis", "Ecdysis - Complete Metamorphosis.avc", "ecdysis"),
    "night-shift": ("night-shift", "The Night Shift.avc", "night-shift"),
    "open-house": ("open-house", "Open House - New Year Countdown.avc", "open-house"),
    "3dster-plus-pack": ("3dster-plus-pack", "3Dster Plus Pack.avc", "3dster-plus-pack"),
    "the-mixers-still": ("the-mixers-still", "The Mixers - V-4, MXPro, MX-1 + JVC.avc", "the-mixers"),
}


# What a build writes beside the composition. A chapter of a pack's own goes into its bible.json under "notes".
GUIDES = ("README.md", "BUILD_REPORT.txt", "manifest.json", "docs/DECKS.md", "docs/CONTROL_MAP.md", "docs/RUN_SHEET.md")


def recover(folder, avc_name):
    avc = os.path.join(PACKS, folder, avc_name)
    head = open(avc, encoding="utf-8").read(4000)
    uid = int(re.search(r'<Composition [^>]*uniqueId="(\d+)"', head).group(1))
    root = ET.parse(avc).getroot()
    ndecks = int(root.get("numDecks"))
    preset = glob.glob(os.path.join(PACKS, folder, "APC 40 MK II - *.xml"))
    pid = None
    for p in sorted(preset, key=len):
        m = re.search(r'presetId="?(\d+)', open(p, encoding="utf-8").read(3000))
        if m:
            pid = m.group(1)
            break
    blends = {}
    for i, layer in enumerate(root.findall("Layer"), start=1):
        own = layer.find("VideoTrack/ChoosableMixer[@name='Blend']/RenderPass")      # the layer's effects carry mixers of their own
        if own is not None:
            blends[i] = own.get("name")
    return {"id_base": uid - (ndecks + 1), "preset_id": pid, "blends": blends}


def build(slug, out_dir, decks_path=None, spectral=False):
    folder, avc_name, theme = SPEC[slug]
    rec = recover(folder, avc_name)
    pdir = os.path.join(PACKS, folder)
    bible = json.load(open(os.path.join(pdir, "bible.json"), encoding="utf-8"))
    decks = json.load(open(decks_path or os.path.join(pdir, "decks.json"), encoding="utf-8"))
    if isinstance(decks, dict) and "decks" in decks:
        decks = decks["decks"]
    if spectral:
        SP.apply(decks, bible)
    pal = CLI.pick_palette(bible)
    rack = RACKS.rack_for(pal, theme=theme)
    if os.path.isdir(out_dir):
        shutil.rmtree(out_dir)
    os.makedirs(out_dir)
    # a pack that names its blends in bible.json means those; older packs only have them in the built file
    blends = {} if bible.get("layer_blends") else {k: v for k, v in rec["blends"].items()
                                                   if PACK.LAYER_BLENDS.get(k, "Add") != v}
    avc, preset, rep, counts = PACK.build_pack(
        bible, decks, rack, out_dir, theme, rec["preset_id"], rec["id_base"],
        row_colors=CLI.row_colors_for(bible), layer_blends=blends)
    DOCS.write_docs(out_dir, bible, json.load(open(os.path.join(out_dir, "manifest.json"), encoding="utf-8")))
    return avc, preset, rep, counts, rec, blends, decks


def diff(a, b):
    """Lines that only one of the two files has. Counted, not aligned: aligning 60,000 changed lines takes minutes."""
    x = open(a, encoding="utf-8").read().splitlines()
    y = open(b, encoding="utf-8").read().splitlines()
    if x == y:
        return []
    gone, new = Counter(x) - Counter(y), Counter(y) - Counter(x)
    return ["-" + l for l in gone.elements()] + ["+" + l for l in new.elements()] or ["(the same lines in another order)"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--only", default=None)
    ap.add_argument("--spectral", action="store_true", help="apply the Spectral pass to empty AURA slots")
    ap.add_argument("--scratch", default=os.path.join(ROOT, ".rebuild_scratch"))
    a = ap.parse_args()
    slugs = a.only.split(",") if a.only else list(SPEC)
    unknown = [s for s in slugs if s not in SPEC]
    if unknown:
        ap.error("cannot rebuild %s; known packs: %s" % (", ".join(unknown), ", ".join(SPEC)))
    os.makedirs(a.scratch, exist_ok=True)
    scratch = tempfile.mkdtemp(prefix="rebuild_", dir=a.scratch)     # new each run: a pack's folder in --scratch is never deleted
    print("building in", scratch)
    for slug in slugs:
        out = os.path.join(scratch, slug)
        avc, preset, rep, counts, rec, blends, decks = build(slug, out, spectral=a.spectral)
        folder, avc_name, _ = SPEC[slug]
        old_avc = os.path.join(PACKS, folder, avc_name)
        old_xml = os.path.join(PACKS, folder, os.path.basename(preset))
        print("%s: %s repairs=%s recovered=%s overrides=%s" % (slug, counts, rep.repairs, rec["id_base"], blends))
        da = diff(old_avc, avc)
        dx = diff(old_xml, preset) if os.path.exists(old_xml) else ["(no shipped preset)"]
        print("  avc diff lines: %d   preset diff lines: %d" % (len(da), len(dx)))
        for l in (da + dx)[:12]:
            print("    " + l[:200])
        if a.write:
            shutil.copy2(avc, old_avc)          # not the preset: the shipped one carries later patches
            for f in GUIDES:
                shutil.copy2(os.path.join(out, f), os.path.join(PACKS, folder, f))
            print("  WROTE", old_avc, "and its guides")
            if a.spectral:
                dj = os.path.join(PACKS, folder, "decks.json")
                json.dump({"decks": decks}, open(dj, "w", encoding="utf-8"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
