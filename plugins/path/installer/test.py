"""python plugins/path/installer/test.py [SETUP.exe FOLDER]: runs the setup without a window in throwaway Documents folders and looks at what it left there.

FOLDER is what the setup was made from; without the two it takes the finished downloads in brand/out."""
import concurrent.futures
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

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
TOP = tempfile.mkdtemp(prefix="3dster_setup_")


def run(d, *args, exe=EXE):
    return subprocess.run([exe, "/quiet", "/documents:" + d] + list(args), timeout=60).returncode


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


def running():
    d = place("running", "Resolume Avenue"); fake = os.path.join(TOP, "Avenue.exe")
    shutil.copy(os.path.join(os.environ["WINDIR"], "System32", "PING.EXE"), fake)
    p = subprocess.Popen([fake, "-n", "30", "127.0.0.1"], stdout=subprocess.DEVNULL, creationflags=0x08000000)
    try:
        return run(d) == 3 and not tree(d)
    finally:
        p.kill(); p.wait()


try:
    with concurrent.futures.ThreadPoolExecutor(3) as ex:
        jobs = [(t.__name__, ex.submit(t)) for t in (new, plugin, both, update, none, locked, readonly, damaged)]
        results = [(n, j.result()) for n, j in jobs]
    results.append(("running", running()))                 # last and alone: the others would see it too
finally:
    shutil.rmtree(TOP, ignore_errors=True)
for n, ok in results:
    print("ok  " if ok else "FAIL", n)
sys.exit(not all(ok for _, ok in results))
