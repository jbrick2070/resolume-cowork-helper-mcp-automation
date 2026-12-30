"""Reads every sample in files/ with PathRead and compares what came of it with expected.txt.

    cmake --build build --config Release --target PathRead
    python tools/formats/test.py            compares, then reads 200 damaged copies: none may crash or hang
    python tools/formats/test.py --keep     writes expected.txt anew: look at the changes before you save them
    python tools/formats/test.py --no-webp  leaves out the samples with WebP pictures: Windows Server has no reader for them
"""
import pathlib, random, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = pathlib.Path(__file__).parent
READ = HERE.parents[1] / ("build-mac/bin/PathRead" if sys.platform == "darwin" else "build/bin/Release/PathRead.exe")
KINDS = {".glb", ".gltf", ".fbx", ".obj", ".stl", ".svg"}
SAMPLES = sorted(p for p in (HERE / "files").rglob("*") if p.suffix in KINDS and not ("--no-webp" in sys.argv and "webp" in p.name))


def read(files):
    done = subprocess.run([READ, *map(str, files)], capture_output=True, text=True, encoding="utf-8", timeout=60)
    return done.returncode, done.stdout.splitlines()


def said(line):
    name, *facts, _, _, verdict = line.split(" | ")
    return " | ".join([name, *facts, verdict])


def damaged(folder):
    random.seed(11)
    for n in range(200):
        whole = SAMPLES[n % len(SAMPLES)]
        data = bytearray(whole.read_bytes())
        if n % 4 == 0:
            del data[random.randrange(len(data)):]
        else:
            for _ in range((3, 30, 300)[n % 3]):
                data[random.randrange(len(data))] = random.randrange(256)
        copy = folder / f"{n:03}{whole.suffix}"
        copy.write_bytes(data)
        yield copy


code, lines = read(SAMPLES)
now = "\n".join(map(said, lines)) + "\n"
expected = HERE / "expected.txt"
if "--keep" in sys.argv:
    if "--no-webp" in sys.argv or code != 0 or not SAMPLES or len(lines) != len(SAMPLES):   # a part of the list must not replace all of it
        sys.exit("--keep refused, expected.txt is as it was: " + ("--no-webp leaves samples out" if "--no-webp" in sys.argv
                 else "PathRead ended with %d after %d of %d samples" % (code, len(lines), len(SAMPLES))))
    expected.write_bytes(now.encode("utf-8"))
old = "".join(line for line in expected.read_text(encoding="utf-8").splitlines(True) if not ("--no-webp" in sys.argv and "webp" in line.split(" | ")[0]))
bad = code != 0 or now != old
for a, b in zip(old.splitlines(), now.splitlines()):
    if a != b:
        print("expected", a, "\n     got", b)
print(len(lines), "of", len(SAMPLES), "samples read,", "NOT as expected" if bad else "all as expected")
with tempfile.TemporaryDirectory() as folder, ThreadPoolExecutor(6) as hands:
    def one(file):
        try:
            return read([file])[0]
        except subprocess.TimeoutExpired:
            return "hang"
    files = list(damaged(pathlib.Path(folder)))
    ends = [(f.name, e) for f, e in zip(files, hands.map(one, files)) if e != 0]
print(len(files), "damaged copies,", ends or "no crash, no hang")
sys.exit(bad or bool(ends))
