"""python plugins/path/brand/juicebar.py: the two zips for Juicebar, out of the release zips in brand/out.

Juicebar wants one folder at the top of a zip, and it reads name and id from the file. Both plugins, 3Dster and 3Dster FX, are those of
the release, byte for byte: 3Dster FX takes its models from the 3Dster file beside it. The folder "Plus Pack" holds the ready-made show and
the profile for the APC40 mkII, as in the installers."""
import os
import re
import sys
import zipfile

from release import BUILT, HERE, PLUGIN, VERSION

sys.path.insert(0, os.path.join(PLUGIN, "tools"))
from card import cards

OUT = os.path.join(HERE, "out")
ROOT = os.path.dirname(os.path.dirname(PLUGIN))
PACK = os.path.join(ROOT, "packs", "3dster-plus-pack")
if not os.path.isdir(PACK):
    PACK = os.path.join(ROOT, "beta", "3dster-plus-pack")  # in the public repository
SHOW, PRESET = "3Dster Plus Pack.avc", "APC 40 MK II - 3Dster Plus Pack.xml"
START = """3Dster Plus Pack: a ready-made show with 224 scenes in 28 tabs. You need no controller.

Open it
1. Install 3Dster and start Resolume.
2. Choose Composition > Open and pick "3Dster Plus Pack.avc" from the folder Compositions beside this text.
3. Press a scene at the top of a column. Every tab has eight of them.

To keep it with your own shows, copy the file into Documents/Resolume Avenue/Compositions.
With Arena the folder is "Resolume Arena".

Sound: Preferences > Audio > External Audio FFT Input, and choose your sound input.

Akai APC40 mkII, only if you have one
1. Close Resolume and copy the file from the folder Shortcuts/MIDI beside this text into Documents/Resolume Avenue/Shortcuts/MIDI.
2. Preferences > MIDI: switch on the APC40 mkII as MIDI INPUT and as MIDI OUTPUT.
3. Shortcuts > Edit MIDI: choose "APC 40 MK II - 3Dster Plus Pack" and press Escape.
Your own shortcuts stay as they are until you choose this profile.

What every button does:
https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/tree/main/beta/3dster-plus-pack

Free and open source (MIT). Not an official Resolume product.
"""
CARDS = {"3Dster.dll": ("3DST", "3Dster"), "3DsterFX.dll": ("3DSF", "3Dster FX")}


def pack(system):
    folder = "3Dster-%s-%s/" % (VERSION, system)
    path = os.path.join(OUT, "3Dster-%s-%s-juicebar.zip" % (VERSION, system))
    with zipfile.ZipFile(os.path.join(OUT, "3Dster-%s-%s.zip" % (VERSION, system))) as release, zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for f in release.infolist():
            data = release.read(f)
            if f.filename in CARDS:
                with open(os.path.join(BUILT, f.filename), "rb") as built:
                    assert built.read() == data, "%s in the release zip is not the one of this build" % f.filename
            entry = zipfile.ZipInfo(f.filename if f.filename.startswith(folder) else folder + f.filename, f.date_time)
            entry.compress_type, entry.external_attr, entry.create_system = f.compress_type, f.external_attr, f.create_system
            z.writestr(entry, data)
        with open(os.path.join(PACK, SHOW), "rb") as show:
            assert not re.search(rb'ShortcutPreset"[^>]* value="[^"]', show.read()), "The show names a control file: opening it would switch the one a person uses"
        z.writestr(folder + "Plus Pack/START HERE.txt", START.replace("\n", "\r\n") if system == "win64" else START)
        z.write(os.path.join(PACK, SHOW), folder + "Plus Pack/Compositions/" + SHOW)
        z.write(os.path.join(PACK, PRESET), folder + "Plus Pack/Shortcuts/MIDI/" + PRESET)
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None and {n.split("/")[0] + "/" for n in z.namelist()} == {folder}
        print("%s: %.1f MB, %d entries" % (os.path.basename(path), os.path.getsize(path) / 1e6, len(z.namelist())))


if __name__ == "__main__":
    for name, card in CARDS.items():
        assert [c[:2] for c in cards(os.path.join(BUILT, name))] == [card], "%s has no id card, or a wrong one: tools/card.py" % name
    pack("win64")
    pack("mac")
