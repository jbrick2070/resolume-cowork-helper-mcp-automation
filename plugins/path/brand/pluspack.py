"""python pluspack.py OUT.zip: the plugin, the 3Dster Plus Pack and its APC40 preset, in the folders Resolume keeps them in.

The two plugin files come out of the tested package, so both downloads hold the same bytes."""
import os
import re
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
VERSION = re.search(r"set\(DSTER_VERSION ([\d.]+)\)", open(os.path.join(ROOT, "plugins", "path", "CMakeLists.txt"), encoding="utf-8").read())[1]
PACKAGE = os.path.join(ROOT, "plugins", "path", "brand", "out", "3Dster-%s-win64.zip" % VERSION)
PACK = os.path.join(ROOT, "packs", "3dster-plus-pack")
if not os.path.isdir(PACK):
    PACK = os.path.join(ROOT, "beta", "3dster-plus-pack")                 # in the public repository
PRESET = "APC 40 MK II - 3Dster Plus Pack.xml"
START = """3Dster Plus Pack, for Resolume Avenue 7.29 on Windows and an Akai APC40 mkII

1. Close Resolume.
2. Press Windows + R, type  shell:Personal\\Resolume Avenue  and press Enter. Your Resolume folder opens.
3. Copy the three folders "Compositions", "Extra Effects" and "Shortcuts" from this package into it.
   They join the folders you have. Nothing of yours is removed.
4. Start Resolume and open the composition "3Dster Plus Pack".

APC40:  Preferences > MIDI: switch on the APC40 mkII as MIDI INPUT and as MIDI OUTPUT.
        Shortcuts > Edit MIDI: choose the preset "APC 40 MK II - 3Dster Plus Pack". Press Escape.
Sound:  Preferences > Audio > External Audio FFT Input: choose your sound input.

What every button does:
https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/tree/main/beta/3dster-plus-pack

Free and open source (MIT). The files are not signed, so Windows may warn about them.
Not an official Resolume product.
"""

with open(os.path.join(PACK, "3Dster Plus Pack.avc"), "rb") as f:
    if re.search(rb'ShortcutPreset"[^>]* value="[^"]', f.read()):
        sys.exit("The show names a control file: opening it would switch the one a person uses.")
with zipfile.ZipFile(PACKAGE) as p, zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    z.writestr("START HERE.txt", START.replace("\n", "\r\n"))
    for name in ("3Dster.dll", "3DsterFX.dll"):
        z.writestr("Extra Effects/" + name, p.read(name))
    z.write(os.path.join(PACK, "3Dster Plus Pack.avc"), "Compositions/3Dster Plus Pack.avc")
    z.write(os.path.join(PACK, PRESET), "Shortcuts/MIDI/" + PRESET)
    for name in ("GUIDE.html", "LICENSE.txt", "CREDITS.txt"):
        z.writestr("3Dster guide and licences/" + name, p.read(name))
