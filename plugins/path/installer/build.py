"""python plugins/path/installer/build.py: makes brand/out/3Dster-1.0.0-setup.exe from the two tested downloads. Needs Visual Studio and Pillow.

The files are taken out of the downloads themselves, so the setup installs the same bytes. Work files go to plugins/path/build/installer."""
import ctypes
import glob
import hashlib
import os
import subprocess
import sys
import zipfile

from PIL import Image, ImageDraw, ImageFont

VERSION = "1.0.0"
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "brand", "out")
WORK = os.path.join(os.path.dirname(HERE), "build", "installer")
PRESET = "APC 40 MK II - 3Dster Plus Pack.xml"
# name in the Plus Pack download, folder under Resolume Avenue, name, part of the Plus Pack, ending of a copy that is kept
FILES = (("Extra Effects/3Dster.dll", "Extra Effects", "3Dster.dll", 0, None), ("Extra Effects/3DsterFX.dll", "Extra Effects", "3DsterFX.dll", 0, None),
         ("Compositions/3Dster Plus Pack.avc", "Compositions", "3Dster Plus Pack.avc", 1, None), ("Shortcuts/MIDI/" + PRESET, "Shortcuts\\\\MIDI", PRESET, 1, ".xml.old"))


def lzms(data):
    cab, h, n = ctypes.WinDLL("cabinet", use_last_error=True), ctypes.c_void_p(), ctypes.c_size_t()
    if not cab.CreateCompressor(5, None, ctypes.byref(h)):
        raise ctypes.WinError(ctypes.get_last_error())
    out = ctypes.create_string_buffer(len(data) + (1 << 20))
    if not cab.Compress(h, data, ctypes.c_size_t(len(data)), out, ctypes.c_size_t(len(out)), ctypes.byref(n)):
        raise ctypes.WinError(ctypes.get_last_error())
    cab.CloseCompressor(h)
    return out.raw[:n.value]


def icon(path):
    im = Image.new("RGBA", (1024, 1024))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((16, 16, 1008, 1008), 210, fill=(255, 152, 38, 255))
    f = glob.glob(os.environ["LOCALAPPDATA"] + "/Microsoft/Windows/Fonts/Montserrat-Bold.*") + glob.glob("C:/Windows/Fonts/Montserrat-Bold.*") + ["C:/Windows/Fonts/seguibl.ttf"]
    d.text((505, 520), "3D", font=ImageFont.truetype(f[0], 590), fill="black", anchor="mm", stroke_width=10, stroke_fill="black")
    im.save(path, sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])


def main():
    os.makedirs(WORK, exist_ok=True)
    rows, rc = [], ['#include <winver.h>', '1 ICON "setup.ico"', '1 24 "%s"' % os.path.join(HERE, "setup.manifest").replace("\\", "/")]
    with zipfile.ZipFile(os.path.join(OUT, "3Dster-Plus-Pack-%s-win64.zip" % VERSION)) as z:
        for i, (inside, folder, name, plus, keep) in enumerate(FILES):
            data = z.read(inside)
            packed = os.path.join(WORK, "%d.lzms" % (101 + i))
            with open(packed, "wb") as f:
                f.write(lzms(data))
            print("%-45s %9d -> %9d" % (name, len(data), os.path.getsize(packed)))
            rows.append('\t{ %d, L"%s", L"%s", %d, %s, %s, { %s } },' % (101 + i, folder, name, len(data), "true" if plus else "false", 'L"%s"' % keep if keep else "nullptr",
                                                                    ", ".join("0x%02x" % b for b in hashlib.sha256(data).digest())))
            rc.append('%d RCDATA "%d.lzms"' % (101 + i, 101 + i))
    with open(os.path.join(WORK, "payload.h"), "w") as f:
        f.write('#define VERSION L"%s"\nstruct File { int resource; const wchar_t *folder, *name; size_t size; bool plus; const wchar_t* keepAs; unsigned char sha256[32]; };\n'
                'static const File kFiles[] = {\n%s\n};\n' % (VERSION, "\n".join(rows)))
    v = VERSION.replace(".", ",") + ",0"
    rc.append('1 VERSIONINFO FILEVERSION %s PRODUCTVERSION %s FILEOS 0x40004 FILETYPE 1\nBEGIN BLOCK "StringFileInfo" BEGIN BLOCK "040904B0" BEGIN\n'
              'VALUE "ProductName", "3Dster"\nVALUE "FileDescription", "3Dster setup, for Resolume"\nVALUE "CompanyName", "3Dster, free and open source"\n'
              'VALUE "LegalCopyright", "MIT licence"\nVALUE "OriginalFilename", "3Dster-%s-setup.exe"\nVALUE "FileVersion", "%s"\nVALUE "ProductVersion", "%s"\n'
              'END END BLOCK "VarFileInfo" BEGIN VALUE "Translation", 0x409, 1200 END END' % (v, v, VERSION, VERSION, VERSION))
    with open(os.path.join(WORK, "setup.rc"), "w") as f:
        f.write("\n".join(rc) + "\n")
    icon(os.path.join(WORK, "setup.ico"))
    where = subprocess.run([os.environ["ProgramFiles(x86)"] + "/Microsoft Visual Studio/Installer/vswhere.exe", "-latest", "-prerelease", "-products", "*", "-property", "installationPath"],
                           capture_output=True, text=True).stdout.strip()
    exe = os.path.join(OUT, "3Dster-%s-setup.exe" % VERSION)
    with open(os.path.join(WORK, "make.cmd"), "w") as f:
        f.write('@call "%s\\VC\\Auxiliary\\Build\\vcvars64.bat" >nul || exit /b 1\nrc /nologo setup.rc || exit /b 1\n'
                'cl /nologo /std:c++17 /O2 /MT /W4 /EHsc /utf-8 /I. "%s" setup.res /Fe:"%s" /link /SUBSYSTEM:WINDOWS /MANIFEST:NO /DYNAMICBASE /NXCOMPAT /GUARD:CF '
                'user32.lib gdi32.lib shell32.lib ole32.lib comctl32.lib cabinet.lib bcrypt.lib\n' % (where, os.path.join(HERE, "Setup.cpp"), exe))
    r = subprocess.run(["cmd", "/c", os.path.join(WORK, "make.cmd")], cwd=WORK, capture_output=True, text=True)
    print(r.stdout[-3000:], r.stderr[-1500:] if r.returncode else "")
    if r.returncode:
        sys.exit("the compiler stopped")
    with open(exe, "rb") as f:
        data = f.read()
    print(exe, len(data), hashlib.sha256(data).hexdigest())


main()
