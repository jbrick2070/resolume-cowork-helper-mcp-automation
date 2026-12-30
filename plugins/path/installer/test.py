"""python plugins/path/installer/test.py [SETUP.exe FOLDER]: runs the setup without a window in throwaway Documents folders and looks at what it left there.

FOLDER is what the setup was made from; without the two it takes the finished downloads in brand/out."""
import concurrent.futures
import ctypes
import getpass
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import zipfile
from ctypes import wintypes

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sha = lambda b: hashlib.sha256(b).hexdigest()
if len(sys.argv) > 2:
    EXE = os.path.abspath(sys.argv[1])
    WANT = {os.path.relpath(os.path.join(r, f), sys.argv[2]): sha(open(os.path.join(r, f), "rb").read()) for r, _, fs in os.walk(sys.argv[2]) for f in fs}
else:
    VERSION = re.search(r"set\(DSTER_VERSION ([\d.]+)\)", open(os.path.join(ROOT, "CMakeLists.txt"), encoding="utf-8").read())[1]
    EXE = os.path.join(ROOT, "brand", "out", "3Dster-%s-setup.exe" % VERSION)
    with zipfile.ZipFile(os.path.join(ROOT, "brand", "out", "3Dster-Plus-Pack-%s-win64.zip" % VERSION)) as z:
        WANT = {n.replace("/", os.sep): sha(z.read(n)) for n in z.namelist() if n.startswith(("Extra", "Comp", "Short"))}
DLLS = {k: v for k, v in WANT.items() if k.startswith("Extra")}
AVC, XML = (next(k for k in WANT if k.endswith(e)) for e in (".avc", ".xml"))
DLL, FX = (os.path.join("Extra Effects", n) for n in ("3Dster.dll", "3DsterFX.dll"))
TOP = tempfile.mkdtemp(prefix="3dster_setup_")
K = ctypes.WinDLL("kernel32", use_last_error=True)
for f in ("LoadLibraryExW", "FindResourceW", "LoadResource", "LockResource", "CreateMutexW"):
    getattr(K, f).restype = ctypes.c_void_p
K.LoadLibraryExW.argtypes = [wintypes.LPCWSTR, ctypes.c_void_p, wintypes.DWORD]
K.FindResourceW.argtypes = [ctypes.c_void_p] * 3
K.LoadResource.argtypes = K.SizeofResource.argtypes = [ctypes.c_void_p] * 2
K.LockResource.argtypes = K.FreeLibrary.argtypes = K.ReleaseMutex.argtypes = K.CloseHandle.argtypes = [ctypes.c_void_p]


def start(d, *args, exe=EXE):
    return subprocess.Popen([exe, "/quiet", "/documents:" + d] + list(args))


ONE = threading.Lock()    # a setup waits ten seconds for another one and then gives up: on a slow computer the tests must not queue up inside it


def run(d, *args, exe=EXE):
    with ONE:
        return start(d, *args, exe=exe).wait(timeout=60)


def tree(d):
    return {os.path.relpath(os.path.join(r, f), d): sha(open(os.path.join(r, f), "rb").read()) for r, _, fs in os.walk(d) for f in fs}


def put(d, rel, data):
    os.makedirs(os.path.dirname(os.path.join(d, rel)), exist_ok=True)
    with open(os.path.join(d, rel), "wb") as f:
        f.write(data)


def place(name, *homes):
    d = os.path.join(TOP, name)
    for h in homes:
        os.makedirs(os.path.join(d, h))
    return d


def at(home, files):
    return {os.path.join(home, k): v for k, v in files.items()}


def old(name, *homes, files=None):
    """An older installation, or what the user has made of it."""
    d = place(name, *homes)
    for h in homes:
        for rel in files or (WANT if h.endswith("Avenue") else DLLS):
            put(d, os.path.join(h, rel), b"mine " + rel.encode())
    return d


def new():
    d = place("new", "Resolume Avenue")
    return run(d) == 0 and tree(d) == at("Resolume Avenue", WANT)


def plugin():
    d = place("plugin", "Resolume Avenue")
    return run(d, "/plugin") == 0 and tree(d) == at("Resolume Avenue", DLLS)


def both():
    d = place("both, with a space and ünïcödé 音", "Resolume Avenue", "Resolume Arena")
    return run(d) == 0 and tree(d) == {**at("Resolume Avenue", WANT), **at("Resolume Arena", DLLS)}


def update():
    d = place("update", "Resolume Avenue"); h = "Resolume Avenue"
    for rel in WANT:
        put(d, os.path.join(h, rel), b"mine " + rel.encode())
    put(d, h + "/Extra Effects/Other.dll", b"other"); put(d, h + "/Compositions/My show.avc", b"show")
    first = run(d), tree(d)
    second = run(d), tree(d)
    want = {**at(h, WANT), os.path.join(h, "Extra Effects", "Other.dll"): sha(b"other"), os.path.join(h, "Compositions", "My show.avc"): sha(b"show"),
            os.path.join(h, AVC[:-4] + " (your copy).avc"): sha(b"mine " + AVC.encode()), os.path.join(h, XML[:-4] + " (your copy).xml.old"): sha(b"mine " + XML.encode())}
    gone = run(d, "/remove"), tree(d)
    return first == (0, want) and second == first and gone == (0, {k: v for k, v in want.items() if "3Dster.dll" not in k and "3DsterFX.dll" not in k})


def none():
    return run(place("none", "Something")) == 2 and not tree(os.path.join(TOP, "none"))


def locked():
    d = place("locked", "Resolume Avenue"); rel = "Resolume Avenue/Extra Effects/3Dster.dll"
    put(d, rel, b"old")
    with open(os.path.join(d, rel), "rb"):                 # Python opens it without the right to delete, as Resolume does with a plugin
        code = run(d)
    return code == 4 and tree(d) == {os.path.normpath(rel): sha(b"old")}


def readonly():
    d = place("in the way", "Resolume Avenue"); put(d, "Resolume Avenue/Extra Effects", b"a file, not a folder")
    return run(d) == 4 and len(tree(d)) == 1


def damaged():
    d = place("damaged", "Resolume Avenue"); bad = os.path.join(TOP, "damaged.exe"); b = bytearray(open(EXE, "rb").read())
    for i in range(20):
        b[len(b) // 3 + i * 100000] ^= 255
    open(bad, "wb").write(b)
    return run(d, exe=bad) == 4 and not tree(d)


def damaged_one():
    """Each packed file damaged alone, over an older installation: nothing changes at all."""
    d = old("damaged one", "Resolume Avenue"); before = tree(d); data = open(EXE, "rb").read(); ok = True
    module = K.LoadLibraryExW(EXE, None, 0x22)             # only to read its resources
    for number in range(101, 101 + len(WANT)):
        r = K.FindResourceW(module, number, 10); size = K.SizeofResource(module, r)
        where = data.find(ctypes.string_at(K.LockResource(K.LoadResource(module, r)), size))
        b = bytearray(data)
        for i in range(where + size // 2, where + size // 2 + 64):
            b[i] ^= 255
        bad = os.path.join(TOP, "damaged %d.exe" % number)
        with open(bad, "wb") as f:
            f.write(b)
        ok &= where > 0 and run(d, exe=bad) == 4 and tree(d) == before
    K.FreeLibrary(module)
    return ok


def held(name, home, rel):
    """One file cannot be replaced: the ones replaced before it come back, and nothing is left lying about."""
    d = old(name, "Resolume Avenue", "Resolume Arena"); before = tree(d)
    with open(os.path.join(d, home, rel), "rb"):
        code = run(d)
    return code == 4 and tree(d) == before


def locked_second():
    return held("locked second", "Resolume Avenue", FX)


def locked_preset():
    return held("locked preset", "Resolume Avenue", XML)   # by then the DLLs are in and the show has been renamed


def locked_arena():
    return held("locked arena", "Resolume Arena", FX)


def remove_locked():
    d = old("remove locked", "Resolume Avenue"); before = tree(d)
    with open(os.path.join(d, "Resolume Avenue", FX), "rb"):
        code = run(d, "/remove")
    return code == 4 and tree(d) == before


def remove_loaded():
    """A loaded DLL can be renamed but not deleted: both stay."""
    d = place("remove loaded", "Resolume Avenue")
    ok = run(d, "/plugin") == 0
    before = tree(d)
    module = K.LoadLibraryExW(os.path.join(d, "Resolume Avenue", FX), None, 0x20)
    try:
        ok &= bool(module) and run(d, "/remove") == 4 and tree(d) == before
    finally:
        K.FreeLibrary(module)
    return ok and run(d, "/remove") == 0 and not tree(d)


def hidden():
    """A folder that may not be looked into is not an empty one."""
    d = old("hidden", "Resolume Avenue"); before = tree(d); folder = os.path.join(d, "Resolume Avenue", "Extra Effects")
    who = getpass.getuser()
    subprocess.run(["icacls", folder, "/deny", who + ":(OI)(CI)(RD,RA)"], check=True, capture_output=True)
    try:
        codes = run(d, "/remove"), run(d)
    finally:
        subprocess.run(["icacls", folder, "/remove:d", who], check=True, capture_output=True)
    return codes == (4, 4) and tree(d) == before


def foreign():
    """What lies under a temporary name of an older setup is not ours."""
    d = old("foreign", "Resolume Avenue")
    theirs = {os.path.join("Resolume Avenue", DLL + e): hashlib.sha256(e.encode()).hexdigest() for e in (".new", ".old")}
    for k in theirs:
        put(d, k, k[-4:].encode())
    kept = lambda: all(tree(d).get(k) == v for k, v in theirs.items())
    return run(d) == 0 and kept() and run(d, "/remove") == 0 and kept()


def twice():
    d = old("twice", "Resolume Avenue", files=DLLS)
    with ONE:
        a, b = start(d), start(d)
        codes = a.wait(60), b.wait(60)
    return codes == (0, 0) and tree(d) == at("Resolume Avenue", WANT)


def name_in_path():
    d = place(os.path.join("Resolume Avenue", "Documents"), "Resolume Arena")
    return run(d) == 0 and tree(d) == at("Resolume Arena", DLLS)


class Avenue:
    """A program with Resolume's name."""
    def __enter__(self):
        fake = os.path.join(TOP, "Avenue.exe")
        shutil.copy(os.path.join(os.environ["WINDIR"], "System32", "PING.EXE"), fake)
        self.p = subprocess.Popen([fake, "-n", "30", "127.0.0.1"], stdout=subprocess.DEVNULL, creationflags=0x08000000)

    def __exit__(self, *_):
        self.p.kill(); self.p.wait()


def running():
    d = place("running", "Resolume Avenue")
    with Avenue():
        return run(d) == 3 and not tree(d)


def waiting(name, meanwhile, *args):
    """Holds the setups' lock as another setup would, and does something while this one waits for it."""
    d = old(name, "Resolume Avenue"); before = tree(d)
    lock = K.CreateMutexW(None, True, "Local\\3DsterSetup")
    try:
        p = start(d, *args)
        time.sleep(2)
        code = meanwhile(p, lock)
    finally:
        K.CloseHandle(lock)
    return code, tree(d) == before


def busy():
    return waiting("busy", lambda p, lock: p.wait(60)) == (4, True)


def started_late():
    """Resolume is started while the setup is at work: it looks again before it changes anything."""
    def late(p, lock):
        with Avenue():
            time.sleep(1)
            K.ReleaseMutex(lock)
            return p.wait(60)
    return waiting("late", late) == (3, True) and waiting("late remove", late, "/remove") == (3, True)


try:
    with concurrent.futures.ThreadPoolExecutor(3) as ex:
        jobs = [(t.__name__, ex.submit(t)) for t in (new, plugin, both, update, none, locked, readonly, damaged, damaged_one, locked_second, locked_preset,
                                                     locked_arena, remove_locked, remove_loaded, hidden, foreign, twice, name_in_path)]
        results = [(n, j.result()) for n, j in jobs]
    for t in (running, busy, started_late):                # last and alone: the others would see it too
        results.append((t.__name__, t()))
finally:
    shutil.rmtree(TOP, ignore_errors=True)
for n, ok in results:
    print("ok  " if ok else "FAIL", n)
sys.exit(not all(ok for _, ok in results))
