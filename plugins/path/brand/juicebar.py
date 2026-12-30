"""python plugins/path/brand/juicebar.py: the two zips for Juicebar, out of the release zips in brand/out.

Juicebar wants one folder at the top of a zip, and it reads name and id from the file. Both plugins, 3Dster and 3Dster FX, are those of
the release, byte for byte: 3Dster FX takes its models from the 3Dster file beside it."""
import os
import sys
import zipfile

from release import BUILT, HERE, PLUGIN, VERSION

sys.path.insert(0, os.path.join(PLUGIN, "tools"))
from card import cards

OUT = os.path.join(HERE, "out")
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
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None and {n.split("/")[0] + "/" for n in z.namelist()} == {folder}
        print("%s: %.1f MB, %d entries" % (os.path.basename(path), os.path.getsize(path) / 1e6, len(z.namelist())))


if __name__ == "__main__":
    for name, card in CARDS.items():
        assert [c[:2] for c in cards(os.path.join(BUILT, name))] == [card], "%s has no id card, or a wrong one: tools/card.py" % name
    pack("win64")
    pack("mac")
