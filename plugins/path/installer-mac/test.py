"""python3 plugins/path/installer-mac/test.py [FILE.dmg]: runs "Install 3Dster" without a window in throwaway Documents folders and looks at what
it left there. Then it looks at the signatures and, after a build with --notarize, at what macOS says about a download."""
import concurrent.futures
import glob
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "brand", "out")
VERSION = re.search(r"set\(DSTER_VERSION ([\d.]+)\)", open(os.path.join(ROOT, "CMakeLists.txt"), encoding="utf-8").read())[1]
DMG = sys.argv[1] if len(sys.argv) > 1 else os.path.join(OUT, "3Dster-%s-mac.dmg" % VERSION)
TOP = tempfile.mkdtemp(prefix="3dster_setup_")
DISK = os.path.join(TOP, "disk")
APP = os.path.join(DISK, "Install 3Dster.app")
A, R = "Resolume Avenue", "Resolume Arena"


def tree(d):
    """Every file, and every link and mode, with what is in it."""
    out = {}
    for r, ds, fs in os.walk(d):
        for f in fs + [x for x in ds if os.path.islink(os.path.join(r, x))]:
            p = os.path.join(r, f)
            out[os.path.relpath(p, d)] = "-> " + os.readlink(p) if os.path.islink(p) else hashlib.sha256(open(p, "rb").read()).hexdigest()
    return out


def run(d, *args, app=APP, arch="arm64"):
    return subprocess.run(["arch", "-" + arch, os.path.join(app, "Contents", "MacOS", "Install 3Dster"), "--quiet", "--documents=" + d] + list(args),
                          timeout=120, stderr=subprocess.DEVNULL).returncode


def put(d, rel, data):
    os.makedirs(os.path.dirname(os.path.join(d, rel)), exist_ok=True)
    with open(os.path.join(d, rel), "wb") as f:
        f.write(data)


def place(name, *homes):
    d = os.path.join(TOP, name)
    for h in homes or [""]:
        os.makedirs(os.path.join(d, h))
    return d


def at(home, files):
    return {os.path.join(home, k): v for k, v in files.items()}


def new():
    d = place("new", A)
    ok = run(d) == 0 and tree(d) == at(A, WANT)
    main = os.path.join(d, A, "Extra Effects", "3Dster.bundle")
    return ok and os.access(os.path.join(main, "Contents", "MacOS", "3Dster"), os.X_OK) and not subprocess.run(["codesign", "--verify", "--strict", main]).returncode


def plugin():
    d = place("plugin", A)
    return run(d, "--plugin") == 0 and tree(d) == at(A, PLUGIN)


def intel():
    d = place("intel", A)
    return run(d, arch="x86_64") == 0 and tree(d) == at(A, WANT)


def both():
    d = place("both, with a space and ünïcödé 音", A, R)
    return run(d) == 0 and tree(d) == {**at(A, WANT), **at(R, PLUGIN)}


def update():
    d = place("update", A)
    put(d, A + "/Extra Effects/3Dster.bundle/Contents/MacOS/3Dster", b"old"); put(d, A + "/Extra Effects/3Dster.bundle/Contents/gone.txt", b"old")
    put(d, A + "/Extra Effects/3DsterFX.bundle", b"a file with the name of the bundle")
    put(d, A + "/" + AVC, b"mine a"); put(d, A + "/" + XML, b"mine x")
    put(d, A + "/Extra Effects/Other.bundle/x", b"other"); put(d, A + "/Compositions/My show.avc", b"show")
    first = run(d), tree(d)
    second = run(d), tree(d)
    sha = lambda b: hashlib.sha256(b).hexdigest()
    theirs = at(A, {"Extra Effects/Other.bundle/x": sha(b"other"), "Compositions/My show.avc": sha(b"show"), AVC[:-4] + " (your copy).avc": sha(b"mine a"), XML[:-4] + " (your copy).xml.old": sha(b"mine x")})
    want = {**at(A, WANT), **theirs}
    gone = run(d, "--remove"), tree(d)
    return first == (0, want) and second == first and gone == (0, {**theirs, **at(A, {k: WANT[k] for k in (AVC, XML)})})


def none():
    d = place("none", "Something")
    return run(d) == 2 and not tree(d)


def forbidden():
    d = place("forbidden", A); folder = os.path.join(d, A, "Extra Effects")
    put(d, A + "/Extra Effects/3Dster.bundle/x", b"old")
    os.chmod(folder, 0o500)
    try:
        return run(d) == 4 and run(d, "--remove") == 4 and "%s/Extra Effects/3Dster.bundle/x" % A in tree(d) or print(tree(d)) or False
    finally:
        os.chmod(folder, 0o700)


def half():
    """Arena may not be changed: then Avenue stays as it was too, and nothing is left lying about."""
    d = place("half", A, R)
    for h in (A, R):
        for n in ("3Dster", "3DsterFX"):
            put(d, h + "/Extra Effects/%s.bundle/x" % n, b"old")
    before = tree(d); folder = os.path.join(d, R, "Extra Effects"); os.chmod(folder, 0o500)
    try:
        return run(d) == 4 and tree(d) == before
    finally:
        os.chmod(folder, 0o700)


def in_the_way():
    d = place("in the way", A); put(d, A + "/Extra Effects", b"a file, not a folder")
    return run(d) == 4 and len(tree(d)) == 1


def full():
    """A disk with 20 MB: the old plugin is still there afterwards, and nothing half written."""
    image, disk = os.path.join(TOP, "small.dmg"), os.path.join(TOP, "small")
    subprocess.run(["hdiutil", "create", "-size", "20m", "-fs", "HFS+", "-volname", "3Dster test", image], check=True, capture_output=True)
    subprocess.run(["hdiutil", "attach", image, "-nobrowse", "-mountpoint", disk], check=True, capture_output=True)
    try:
        put(disk, A + "/Extra Effects/3Dster.bundle/x", b"old")
        before = tree(os.path.join(disk, A))
        return run(disk) == 4 and tree(os.path.join(disk, A)) == before
    finally:
        subprocess.run(["hdiutil", "detach", disk, "-force"], capture_output=True)


def damaged():
    d = place("damaged", A); app = os.path.join(TOP, "Damaged.app")
    subprocess.run(["ditto", APP, app], check=True)
    with open(os.path.join(app, "Contents/Resources/payload/Extra Effects/3Dster.bundle/Contents/MacOS/3Dster"), "r+b") as f:
        f.seek(500000); b = f.read(1); f.seek(500000); f.write(bytes([b[0] ^ 255]))
    return run(d, app=app) in (4, -9) and not tree(d)  # Once Apple knows the installer, macOS kills a changed one before it can say so.


def running():
    d = place("running", A); fake = os.path.join(TOP, "Avenue")
    with open(fake + ".c", "w") as f:
        f.write("#include <unistd.h>\nint main() { sleep( 60 ); }\n")
    subprocess.run(["clang", fake + ".c", "-o", fake], check=True)
    p = subprocess.Popen([fake])
    try:
        return run(d) == 3 and not tree(d)
    finally:
        p.kill(); p.wait()


def signatures():
    ok = True
    for path in [APP] + [os.path.join(APP, "Contents/Resources/payload/Extra Effects", n) for n in ("3Dster.bundle", "3DsterFX.bundle")]:
        said = subprocess.run(["codesign", "-dvv", path], capture_output=True, text=True).stderr
        ok &= "Authority=Developer ID Application" in said and "runtime" in said and "Timestamp=" in said
        ok &= not subprocess.run(["codesign", "--verify", "--deep", "--strict", "--all-architectures", path], capture_output=True).returncode
        ok &= {"arm64", "x86_64"} == set(subprocess.run(["lipo", "-archs", os.path.join(path, "Contents/MacOS", os.path.splitext(os.path.basename(path))[0])], capture_output=True, text=True).stdout.split())
    return ok


def apple():
    """What a Mac says to it that has just downloaded it."""
    for path, kind in ((DMG, ["open", "--context", "context:primary-signature"]), (APP, ["exec"])):
        said = subprocess.run(["spctl", "-a", "-vv", "-t"] + kind + [path], capture_output=True, text=True).stderr
        if "accepted" not in said or "Notarized Developer ID" not in said:
            print(said.strip()); return False
    bundles = glob.glob(os.path.join(APP, "Contents/Resources/payload/Extra Effects/*.bundle"))
    return all(not subprocess.run(["xcrun", "stapler", "validate", p], capture_output=True).returncode for p in [DMG, APP] + bundles)


results = []
try:
    subprocess.run(["hdiutil", "attach", DMG, "-nobrowse", "-readonly", "-mountpoint", DISK], check=True, capture_output=True)
    WANT = tree(os.path.join(APP, "Contents", "Resources", "payload"))
    PLUGIN = {k: v for k, v in WANT.items() if k.startswith("Extra")}
    AVC, XML = (next(k for k in WANT if k.endswith(e)) for e in (".avc", ".xml"))
    with concurrent.futures.ThreadPoolExecutor(4) as ex:
        jobs = [(t.__name__, ex.submit(t)) for t in (new, plugin, intel, both, update, none, forbidden, half, in_the_way, full, damaged, signatures, apple)]
        results = [(n, j.result()) for n, j in jobs]
    results.append(("running", running()))                 # last and alone: the others would see it too
finally:
    subprocess.run(["hdiutil", "detach", DISK, "-force"], capture_output=True)
    shutil.rmtree(TOP, ignore_errors=True)
for n, ok in results:
    print("ok  " if ok else "FAIL", n)
sys.exit(not results or not all(ok for _, ok in results))
