"""python3 plugins/path/installer-mac/test.py [FILE.dmg]: runs "Install 3Dster" without a window in throwaway Documents folders and looks at what
it left there. Then it looks at the signatures and, after a build with --notarize, at what macOS says about a download."""
import concurrent.futures
import contextlib
import fcntl
import glob
import hashlib
import os
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import time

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


def start(d, *args, app=APP, arch="arm64"):
    return subprocess.Popen(["arch", "-" + arch, os.path.join(app, "Contents", "MacOS", "Install 3Dster"), "--quiet", "--documents=" + d] + list(args),
                            stderr=subprocess.DEVNULL)


def run(d, *args, **more):
    return start(d, *args, **more).wait(timeout=120)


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


def old(name, *homes):
    """An older installation, and what the user has made of the show and the preset."""
    d = place(name, *homes)
    for h in homes:
        for n in ("3Dster", "3DsterFX"):
            put(d, h + "/Extra Effects/%s.bundle/x" % n, b"old " + n.encode())
    put(d, A + "/" + AVC, b"mine a"); put(d, A + "/" + XML, b"mine x")
    return d


def held(d, rel, *args):
    """The user's lock on one thing: it cannot be renamed. True when the installer ends with 4 and all is as before."""
    before = tree(d); path = os.path.join(d, rel); os.chflags(path, stat.UF_IMMUTABLE)
    try:
        return run(d, *args) == 4 and tree(d) == before and not [x for _, ds, _ in os.walk(d) for x in ds if x.startswith(".")]
    finally:
        os.chflags(path, 0)


def second_arena():
    """The last plugin cannot be replaced: Avenue, its show and its preset come back too."""
    return held(old("second in arena", A, R), R + "/Extra Effects/3DsterFX.bundle")


def second_preset():
    return held(old("second preset", A), A + "/" + XML)


def remove_second():
    return held(old("remove second", A, R), R + "/Extra Effects/3DsterFX.bundle", "--remove")


def remove_stuck():
    """One file of a plugin cannot be deleted: that is not a success."""
    d = old("remove stuck", A); os.chflags(os.path.join(d, A, "Extra Effects/3Dster.bundle/x"), stat.UF_IMMUTABLE)
    try:
        code = run(d, "--remove"); names = os.listdir(os.path.join(d, A, "Extra Effects"))
        return code == 4 and len(names) == 1 and names[0].startswith(".3Dster.bundle.")
    finally:
        for r, _, fs in os.walk(d):
            for f in fs:
                os.chflags(os.path.join(r, f), 0)


def other_disk():
    """A disk that cannot swap two names: the same promises, and it installs."""
    image, disk = os.path.join(TOP, "other.dmg"), os.path.join(TOP, "other")
    subprocess.run(["hdiutil", "create", "-size", "300m", "-fs", "HFS+", "-volname", "3Dster other", image], check=True, capture_output=True)
    subprocess.run(["hdiutil", "attach", image, "-nobrowse", "-mountpoint", disk], check=True, capture_output=True)
    try:
        for h in (A, R):
            put(disk, "d/" + h + "/Extra Effects/3Dster.bundle/x", b"old"); put(disk, "d/" + h + "/Extra Effects/3DsterFX.bundle/x", b"old")
        d = os.path.join(disk, "d")
        ok = held(d, R + "/Extra Effects/3DsterFX.bundle")
        return ok and run(d) == 0 and tree(d) == {**at(A, WANT), **at(R, PLUGIN)}
    finally:
        subprocess.run(["hdiutil", "detach", disk, "-force"], capture_output=True)


def unseen():
    """A folder that may not be looked into is not an empty one."""
    d = old("unseen", A); before = tree(d); folder = os.path.join(d, A, "Extra Effects"); os.chmod(folder, 0)
    try:
        codes = run(d, "--remove"), run(d)
    finally:
        os.chmod(folder, 0o700)
    return codes == (4, 4) and tree(d) == before


def foreign():
    """What lies under a temporary name of an older installer is not ours."""
    d = old("foreign", A)
    for e in (".new", ".old"):
        put(d, A + "/Extra Effects/.3Dster.bundle%s/theirs" % e, e.encode())
    theirs = {k: v for k, v in tree(d).items() if "theirs" in k}
    kept = lambda: len(theirs) == 2 and all(tree(d).get(k) == v for k, v in theirs.items())
    return run(d) == 0 and kept() and run(d, "--remove") == 0 and kept()


def twice():
    d = old("twice", A)
    a, b = start(d), start(d)
    codes = a.wait(120), b.wait(120)
    got = tree(d)
    return codes == (0, 0) and {k: v for k, v in got.items() if "your copy" not in k} == at(A, WANT) and len(got) == len(WANT) + 2


def name_in_path():
    d = place(os.path.join(A, "Documents"), R)
    return run(d) == 0 and tree(d) == at(R, PLUGIN)


def damaged_one():
    """Each file of the payload damaged alone, over an older installation: nothing changes at all."""
    d = old("damaged one", A); before = tree(d); ok = True
    for n, rel in enumerate(("Extra Effects/3Dster.bundle/Contents/MacOS/3Dster", "Extra Effects/3DsterFX.bundle/Contents/MacOS/3DsterFX", AVC, XML)):
        app = os.path.join(TOP, "Damaged %d.app" % n)
        subprocess.run(["ditto", APP, app], check=True)
        with open(os.path.join(app, "Contents/Resources/payload", rel), "r+b") as f:
            f.seek(50000); b = f.read(1); f.seek(50000); f.write(bytes([b[0] ^ 255]))
        ok &= run(d, app=app) in (4, -9) and tree(d) == before
    return ok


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


@contextlib.contextmanager
def avenue():
    """A program with Resolume's name."""
    fake = os.path.join(TOP, "Avenue")
    if not os.path.exists(fake):
        with open(fake + ".c", "w") as f:
            f.write("#include <unistd.h>\nint main() { sleep( 60 ); }\n")
        subprocess.run(["clang", fake + ".c", "-o", fake], check=True)
    p = subprocess.Popen([fake])
    try:
        yield
    finally:
        p.kill(); p.wait()


def running():
    d = place("running", A)
    with avenue():
        return run(d) == 3 and not tree(d)


def waiting(name, meanwhile, *args):
    """Holds the installers' lock as another one would, and does something while this one waits for it."""
    d = old(name, A); before = tree(d)
    with open(os.path.join(subprocess.check_output(["getconf", "DARWIN_USER_TEMP_DIR"], text=True).strip(), "3dster-setup.lock"), "a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        p = start(d, *args)
        time.sleep(3)
        code = meanwhile(p, lock)
    return code, tree(d) == before


def busy():
    return waiting("busy", lambda p, lock: p.wait(120)) == (4, True)


def started_late():
    """Resolume is started while the installer is at work: it looks again before it changes anything."""
    def late(p, lock):
        with avenue():
            time.sleep(1)
            fcntl.flock(lock, fcntl.LOCK_UN)
            return p.wait(120)
    return waiting("late", late) == (3, True) and waiting("late remove", late, "--remove") == (3, True)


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
        jobs = [(t.__name__, ex.submit(t)) for t in (new, plugin, intel, both, update, none, forbidden, half, in_the_way, full, damaged, damaged_one,
                                                     second_arena, second_preset, remove_second, remove_stuck, other_disk, unseen, foreign, twice, name_in_path, signatures, apple)]
        results = [(n, j.result()) for n, j in jobs]
    for t in (running, busy, started_late):                # last and alone: the others would see it too
        results.append((t.__name__, t()))
finally:
    subprocess.run(["hdiutil", "detach", DISK, "-force"], capture_output=True)
    shutil.rmtree(TOP, ignore_errors=True)
for n, ok in results:
    print("ok  " if ok else "FAIL", n)
sys.exit(not results or not all(ok for _, ok in results))
