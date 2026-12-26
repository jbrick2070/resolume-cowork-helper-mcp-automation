"""python plugins/path/installer/build.py [FOLDER]: makes 3Dster-<version>-setup.exe. Needs Visual Studio with C++.

FOLDER holds "Extra Effects", "Compositions" and "Shortcuts/MIDI", as Resolume keeps them; the setup is put beside it. Without FOLDER the files are taken
out of the finished Plus Pack download in brand/out, so that the setup installs the same bytes. Work files go to plugins/path/build/installer."""
import ctypes
import hashlib
import os
import re
import shutil
import subprocess
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "brand", "out")
WORK = os.path.join(os.path.dirname(HERE), "build", "installer")
VERSION = re.search(r"set\(DSTER_VERSION ([\d.]+)\)", open(os.path.join(os.path.dirname(HERE), "CMakeLists.txt"), encoding="utf-8").read())[1]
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


def main():
    os.makedirs(WORK, exist_ok=True)
    rows, rc = [], ['#include <winver.h>', '1 ICON "setup.ico"', '1 24 "%s"' % os.path.join(HERE, "setup.manifest").replace("\\", "/")]
    source = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(OUT, "3Dster-Plus-Pack-%s-win64.zip" % VERSION)
    with open(os.devnull) if os.path.isdir(source) else zipfile.ZipFile(source) as z:
        for i, (inside, folder, name, plus, keep) in enumerate(FILES):
            if os.path.isdir(source):
                with open(os.path.join(source, inside), "rb") as f:
                    data = f.read()
            else:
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
    shutil.copy(os.path.join(HERE, "setup.ico"), WORK)
    where = subprocess.run([os.environ["ProgramFiles(x86)"] + "/Microsoft Visual Studio/Installer/vswhere.exe", "-latest", "-prerelease", "-products", "*", "-property", "installationPath"],
                           capture_output=True, text=True).stdout.strip()
    exe = os.path.join(os.path.dirname(source), "3Dster-%s-setup.exe" % VERSION)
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
