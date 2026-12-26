"""Run with uv run --no-project --with moderngl --with numpy --with pillow python check.py [shader ...].

Uses a desktop OpenGL context. Each run replaces check.json with the selected tests.
The flash proxy screens the rendered test sequences only, without certifying safety.
"""
from contextlib import nullcontext
from hashlib import sha256
import json
from pathlib import Path
import sys

import moderngl as gl
import numpy as np

ROOT = Path(__file__).resolve().parent
FPS, SECONDS, WARM, SAMPLES = 60, 8, 48, 120
HD, SMALL = (1920, 1080), (384, 216)
VERT = """#version 410 core
out vec2 uv;
void main(){
    uv = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
    gl_Position = vec4(uv * 2.0 - 1.0, 0.0, 1.0);
}"""


def signal(n, mode="dynamic"):
    """Logical columns ordered oldest to newest, one update per frame."""
    f = np.arange(n - 63, n + 1)
    t = f / FPS
    if mode == "dynamic":
        bands = np.array([(.5 + .5 * np.cos(11.3*t))**4,
                          .48 + .40 * np.sin(4.2*t + np.sin(2.8*t)),
                          (.5 + .5 * np.cos(29.1*t + np.sin(5*t)))**3])
        y = np.arange(32)[:, None] / 31
        lobes = np.exp(-((y - np.array([.08, .42, .83])) / [.13, .23, .18])**2)
        sound = (lobes @ bands) * (.82 + .18 * np.sin(51*y + 6*t))
    else:
        level = ((f % 10) < 5) if mode == "pulse" else np.zeros(64)
        bands, sound = np.tile(level, (3, 1)), np.tile(level, (32, 1))
    return bands[:, -1].astype(float), sound.clip(0, 1).astype("f4")


class Stage:
    def __init__(self, ctx, program, size):
        self.program = program
        self.quad = ctx.vertex_array(program, [])
        self.sound = ctx.texture((64, 32), 1, dtype="f4")
        self.sound.repeat_y = False
        self.sound.filter = gl.LINEAR, gl.LINEAR
        self.image = ctx.texture((1, 1), 4, bytes(4))
        self.frames = []
        for _ in range(2):
            tex = ctx.texture(size, 4, dtype="f1")
            tex.repeat_x = tex.repeat_y = False
            tex.filter = gl.LINEAR, gl.LINEAR
            self.frames.append(ctx.framebuffer([tex]))
        for name, value in dict(Size=size, Image=0, Last=1, Sound=2).items():
            if name in program:
                program[name].value = value
        self.reset()

    def reset(self):
        for frame in self.frames:
            frame.clear(0, 0, 0, 1)

    def draw(self, n, data, *, head=None, freeze=False, timer=None):
        bands, history = data
        k = n % 64 if head is None else head
        self.sound.write(np.roll(history, k + 1, axis=1).tobytes())
        self.image.use(0)
        target, last = self.frames
        last.color_attachments[0].use(1)
        self.sound.use(2)
        target.use()
        for name, value in zip(("Time", "SoundNow", "Bass", "Mids", "Highs"),
                               (n / FPS, (k + .5) / 64, *bands)):
            if name in self.program:
                self.program[name].value = float(value)
        with timer if timer is not None else nullcontext():
            self.quad.render(vertices=3)
        if not freeze:
            self.frames.reverse()
        return target


def pixels(frame):
    return np.frombuffer(frame.read(components=3, alignment=1), "u1").reshape(-1, 3)


def bench(ctx, program):
    stage = Stage(ctx, program, HD)
    timers = [ctx.query(time=True) for _ in range(SAMPLES)]
    n = 19 * FPS
    for i in range(n - WARM, n):
        stage.draw(i, signal(i))
    ctx.finish()
    for i, timer in enumerate(timers, n):
        stage.draw(i, signal(i), timer=timer)
    ms = np.array([q.elapsed for q in timers]) / 1e6
    if (ms <= 0).any() or (ms >= 4294.967295).any():
        raise RuntimeError("Invalid GL timer result")
    # Same timestamp, same previous frame. Change only the named input(s).
    n += SAMPLES
    bands, history = signal(n)
    bands[:] = [.90, .80, .75]

    def shot(levels=bands, spectrum=history, k=63):
        return pixels(stage.draw(n, (levels, spectrum), head=k, freeze=True)).astype("i2")

    ref = shot()

    def diff(frame):
        d = np.abs(frame - ref)
        return {"mae": round(float(d.mean()), 6), "max": int(d.max())}

    tests = {"repeat": diff(shot()), "wrap_63_to_0": diff(shot(k=0)),
             "rotated_31": diff(shot(k=31)), "silence": diff(shot(*signal(n, "silence")))}
    for i, name in enumerate(("Bass", "Mids", "Highs")):
        levels = bands.copy()
        levels[i] = 0
        tests["mute_" + name] = diff(shot(levels))
    erased = history.copy()
    erased[:, :-1] = 0
    tests["erase_past_keep_newest"] = diff(shot(spectrum=erased))
    return {"median_ms": round(float(np.median(ms)), 5),
            "p95_ms": round(float(np.percentile(ms, 95)), 5), "rgb8_delta": tests}


# Convert sRGB code values to linear light once, then sum weighted channels.
v = np.arange(256, dtype="f4") / 255
Y = np.where(v <= .04045, v / 12.92, ((v + .055) / 1.055)**2.4)
R, G, B = (Y * w for w in (.2126, .7152, .0722))


def motion(stage, mode):
    stage.reset()
    start = {"silence": 0, "dynamic": 17, "pulse": 37}[mode] * FPS
    count = FPS * SECONDS
    steps, jumps, crossings, pairs = [], [], [], []
    for i in range(count + 1):
        n = start + i
        r, g, b = pixels(stage.draw(n, signal(n, mode))).T
        y = R[r] + G[g] + B[b]
        if i == 0:
            prev = low = high = y
            direction = np.zeros(y.size, "i1")
            pending = np.full(y.size, -FPS, "i4")
            continue
        dy = np.abs(y - prev)
        steps.append(float(dy.mean()))
        jumps.append(int(np.count_nonzero(dy >= .10)))
        prev = y
        # Track multi-frame excursions too. Count each opposing pair once.
        up = (direction != 1) & (y - low >= .10)
        down = (direction != -1) & (high - y >= .10)
        high = np.where(up, y, np.maximum(high, y))
        low = np.where(down, y, np.minimum(low, y))
        direction[up], direction[down] = 1, -1
        event = up | down
        paired = event & (i - pending <= FPS // 4)
        pending[event] = i
        pending[paired] = -FPS
        crossings.append(int(event.sum()))
        pairs.append(int(paired.sum()))
    big = np.array(pairs) >= y.size / 4
    windows = np.convolve(big, np.ones(FPS, dtype=int), mode="valid")
    return {"mean_abs_dY": round(float(np.mean(steps)), 7),
            "peak_mean_abs_dY": round(max(steps), 7),
            "peak_jump_fraction": round(max(jumps) / y.size, 7),
            "peak_crossing_fraction": round(max(crossings) / y.size, 7),
            "peak_pair_fraction": round(max(pairs) / y.size, 7),
            "peak_quarter_frame_pairs_in_1s": int(windows.max()),
            "violating_1s_windows": int(np.count_nonzero(windows > 3))}


def main():
    names = {Path(s).stem for s in sys.argv[1:]}
    paths = sorted((ROOT / "shaders").glob("*.glsl"))
    if not paths or names - {p.stem for p in paths}:
        raise SystemExit("Choose from " + ", ".join(p.name for p in paths))
    ctx = gl.create_standalone_context(require=410)
    ctx.gc_mode = "auto"
    results = {}
    report = {"gpu": ctx.info["GL_RENDERER"], "gl": ctx.info["GL_VERSION"],
              "moderngl": gl.__version__, "numpy": np.__version__,
              "timing": {"size": HD, "warmup": WARM, "draws": SAMPLES,
                         "method": "GL_TIME_ELAPSED per draw only, dynamic spectrum"},
              "ab": "Mean and max absolute RGB8 change vs loud at 21s, frozen Last. Wrap tests relocate the same history.",
              "motion": {"size": SMALL, "fps": FPS, "seconds_each": SECONDS,
                         "input": "Silence from 0s, dynamic from 17s, 6 Hz full on/off from 37s. Black Last at each start.",
                         "proxy": "Linear Y. Jumps are single steps >=0.10. Crossings accumulate >=0.10 since opposite extreme. Pair opposite crossings within 15 frames per pixel without reuse. Flag >3 pair completions covering >=25% each in any rolling 60 frames. Screening only."},
              "shaders": results}
    for path in paths:
        if names and path.stem not in names:
            continue
        # Normalize checkout line endings before fingerprinting the shader.
        src = path.read_bytes().replace(b"\r\n", b"\n")
        program = ctx.program(vertex_shader=VERT, fragment_shader=src.decode("utf-8-sig"))
        stats = bench(ctx, program)
        stage = Stage(ctx, program, SMALL)
        scans = {mode: motion(stage, mode) for mode in ("silence", "dynamic", "pulse")}
        error = ctx.error
        if error != "GL_NO_ERROR":
            raise RuntimeError(f"{error} testing {path.name}")
        results[path.stem] = {"sha256": sha256(src).hexdigest(), **stats, "motion": scans}
        print(path.name, stats["median_ms"], "ms median,", stats["p95_ms"], "ms p95,",
              sum(s["violating_1s_windows"] for s in scans.values()), "flagged windows", flush=True)
    (ROOT / "check.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
