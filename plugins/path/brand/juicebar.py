"""python plugins/path/brand/juicebar.py: the two zips for Juicebar, from the release zips in brand/out and the Windows file of the last build.

Juicebar takes one plugin per listing and one folder per zip, and it reads name and id from the file: 3Dster goes alone, without 3Dster FX.
The Mac file is the signed one of the release, byte for byte."""
import os
import sys
import zipfile

from release import BUILT, HERE, PLUGIN, VERSION

sys.path.insert(0, os.path.join(PLUGIN, "tools"))
from card import cards

OUT = os.path.join(HERE, "out")


def pack(system, new):
    """The files of the release zip in one folder, without the effect. new: files that take the place of those in the release."""
    folder = "3Dster-%s-%s/" % (VERSION, system)
    path = os.path.join(OUT, "3Dster-%s-%s-juicebar.zip" % (VERSION, system))
    with zipfile.ZipFile(os.path.join(OUT, "3Dster-%s-%s.zip" % (VERSION, system))) as release, zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for f in release.infolist():
            if "3DsterFX" in f.filename:
                continue
            entry = zipfile.ZipInfo(f.filename if f.filename.startswith(folder) else folder + f.filename, f.date_time)
            entry.compress_type, entry.external_attr, entry.create_system = f.compress_type, f.external_attr, f.create_system
            z.writestr(entry, new.get(f.filename) or release.read(f))
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None and {n.split("/")[0] + "/" for n in z.namelist()} == {folder}
        print("%s: %.1f MB, %d entries" % (os.path.basename(path), os.path.getsize(path) / 1e6, len(z.namelist())))


if __name__ == "__main__":
    dll = os.path.join(BUILT, "3Dster.dll")
    assert [c[:2] for c in cards(dll)] == [("3DST", "3Dster")], "The Windows file has no id card, or a wrong one: tools/card.py"
    with open(dll, "rb") as f:
        pack("win64", {"3Dster.dll": f.read()})
    pack("mac", {})
