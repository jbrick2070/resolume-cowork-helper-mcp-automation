"""python models/unpack.py [3Dster.dll] [folder]: takes the built-in models out of a finished plugin and writes them as .glb files
into models/out/unpacked, or the folder given. A file already there with other contents stops it before anything is written.

The models also lie in models/built_in, where plugins/path/CMakeLists.txt looks for them. This is for looking into a 3Dster.dll you have."""
import ctypes
import os
import sys
from ctypes import wintypes

HERE = os.path.dirname(os.path.abspath(__file__))


def main(dll, folder):
    k = ctypes.WinDLL("kernel32", use_last_error=True)
    k.LoadLibraryExW.restype = k.FindResourceW.restype = k.LoadResource.restype = k.LockResource.restype = ctypes.c_void_p
    k.LoadLibraryExW.argtypes = (wintypes.LPCWSTR, ctypes.c_void_p, wintypes.DWORD)
    k.FindResourceW.argtypes = (ctypes.c_void_p, wintypes.LPCWSTR, wintypes.LPCWSTR)
    k.LoadResource.argtypes = k.SizeofResource.argtypes = (ctypes.c_void_p, ctypes.c_void_p)
    k.LockResource.argtypes = (ctypes.c_void_p,)
    each = ctypes.WINFUNCTYPE(wintypes.BOOL, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p)
    k.EnumResourceNamesW.argtypes = (ctypes.c_void_p, wintypes.LPCWSTR, each, ctypes.c_void_p)
    home = k.LoadLibraryExW(os.path.abspath(dll), None, 0x2)            # as data: nothing in it runs
    if not home:
        raise SystemExit("cannot open %s" % dll)
    names = []
    k.EnumResourceNamesW(home, "GLB", each(lambda m, t, name, p: names.append(ctypes.wstring_at(name)) or True), None)
    files = {}
    for name in names:
        found = k.FindResourceW(home, name, "GLB")
        files[os.path.join(folder, name.lower() + ".glb")] = ctypes.string_at(k.LockResource(k.LoadResource(home, found)), k.SizeofResource(home, found))
    others = []                                          # somebody's own version of a model: not to be written over
    for path, data in files.items():
        if os.path.exists(path):
            with open(path, "rb") as f:
                if f.read() != data:
                    others.append(os.path.basename(path))
    if others:
        raise SystemExit("nothing written: %d files in %s differ from the ones in the plugin (%s). Name another folder."
                         % (len(others), folder, ", ".join(others[:5])))
    os.makedirs(folder, exist_ok=True)
    for path, data in files.items():
        with open(path, "wb") as f:
            f.write(data)
    print("%d models in %s" % (len(names), folder))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "plugins", "path", "bin", "3Dster.dll"),
         sys.argv[2] if len(sys.argv) > 2 else os.path.join(HERE, "out", "unpacked"))
