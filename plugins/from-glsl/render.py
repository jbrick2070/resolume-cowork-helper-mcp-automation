"""See your shaders. Writes PNG files to renders/.

python render.py               every shader: three moments, quiet above and loud below
python render.py --decks       every deck: your clips on rows 1 to 4 as decks.json sets them
python render.py --only slug   one shader
python render.py --left 30,3   every shader that reads Left, that many seconds before midnight (below zero: after)
"""
import json, math, os, sys
import moderngl, numpy as np
from PIL import Image, ImageDraw
import shaderlib
HERE = os.path.dirname(os.path.abspath(__file__))
VERTEX = """#version 410 core
layout( location = 0 ) in vec2 p; out vec2 uv; void main() { uv = p * 0.5 + 0.5; gl_Position = vec4( p, 0, 1 ); }"""
ctx = moderngl.create_standalone_context(require=410)
quad = ctx.buffer(np.array([-1, -1, 3, -1, -1, 3], "f4").tobytes())
COMMON = open(os.path.join(HERE, "common.glsl"), encoding="utf-8").read() + "\n#line 1\n"


class Shader:
    def __init__(self, s):
        self.s = s
        self.image = self.program(s["image"], s["slug"])
        self.step = self.program(s["step"], s["slug"] + ".step") if s["step"] else None

    def program(self, text, name):
        try:
            prog = ctx.program(vertex_shader=VERTEX, fragment_shader=COMMON + text)
        except Exception as e:
            raise SystemExit("shaders/%s.glsl does not compile:\n%s" % (name, e))
        return prog, ctx.vertex_array(prog, [(quad, "2f", "p")])

    def use(self, pair, size, t, drive, values, state=None, frame=0, left=3600.0):
        prog, _ = pair
        for n, v in [("Size", size), ("T", t), ("Drive", drive), ("Frame", frame), ("Left", left), ("Seconds", math.ceil(left)), ("Year", 2027)] + [
                (n.replace(" ", ""), v) for n, v in values.items()]:
            if n in prog:
                prog[n].value = v
        if state is not None and "State" in prog:
            state.use(0)
            prog["State"].value = 0

    def run(self, values, times, drive, size=(960, 540), left=None):
        """Images at `times` seconds. `drive` is a number, as the music would hold it. `left` is Left at time 0; without it an hour, or Cue x 60 seconds."""
        values = dict(self.s["params"], **values)
        speed = values.get("Speed", 0.5)
        if left is None:                                     # as Shader.cpp: Cue above 0 puts midnight that soon after launch
            left = 60.0 * values["Cue"] if values.get("Cue", 0) > 0 else 3600.0
        out = ctx.texture(size, 4)
        target = ctx.framebuffer([out])
        k = 2 if self.s["memory"] == "half" else 1
        loop = [ctx.texture((size[0] // k, size[1] // k), 4, dtype="f4") for _ in range(2)] if self.step else []
        fbos = [ctx.framebuffer([x]) for x in loop]
        for f, x in zip(fbos, loop):
            x.repeat_x = x.repeat_y = True
            f.clear()
        shots, front, n, ms = [], 0, 0, 0.0
        for t in times:
            while self.step and n < max(1, int(t * 60)) * self.s["steps"]:
                self.use(self.step, loop[0].size, n / 60.0 / self.s["steps"] * 2 * speed, drive, values, loop[front], n,
                         left - n / 60.0 / self.s["steps"])
                fbos[1 - front].use()
                self.step[1].render()
                front, n = 1 - front, n + 1
            self.use(self.image, size, t * 2 * speed, drive, values, loop[front] if loop else None, n, left - t)
            target.use()
            q = ctx.query(time=True)
            with q:
                self.image[1].render()
            ms = q.elapsed / 1e6
            shots.append(Image.frombytes("RGB", size, target.read(components=3)).transpose(Image.FLIP_TOP_BOTTOM))
        for x in loop + fbos + [out, target]:
            x.release()
        return shots, ms


def sheet(cells, columns, path, size=(480, 270)):
    rows = (len(cells) + columns - 1) // columns
    im = Image.new("RGB", (columns * size[0], rows * (size[1] + 16)), "#202020")
    d = ImageDraw.Draw(im)
    for i, (label, shot) in enumerate(cells):
        x, y = i % columns * size[0], i // columns * (size[1] + 16)
        if shot is not None:
            im.paste(shot.resize(size, Image.LANCZOS), (x, y + 16))
        d.text((x + 4, y + 2), label, fill="#ffffff")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)
    print("wrote", path)


def light(im):
    return np.asarray(im.convert("L").resize((64, 36))).astype("f4") / 255


def main(folder=HERE):
    listed, bad = shaderlib.load(folder)
    if bad:
        raise SystemExit("\n".join(bad))
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else None
    ready = {s["name"]: Shader(s) for s in listed if only in (None, s["slug"])}
    if "--left" in sys.argv:
        moments = [float(x) for x in sys.argv[sys.argv.index("--left") + 1].split(",")]
        for name, sh in ready.items():
            if "Left" in sh.s["image"] + (sh.s["step"] or ""):
                sheet([("%s  Left %g" % (name, x), sh.run({}, (6,), 0.6, left=x + 6)[0][0]) for x in moments], 4,
                      os.path.join(folder, "renders", sh.s["slug"] + ".left.png"))
        return
    if "--decks" not in sys.argv:
        for name, sh in ready.items():
            quiet, _ = sh.run({}, (2, 8, 20), 0.0)
            loud, _ = sh.run({}, (2, 8, 20), 1.0)
            _, ms = sh.run({}, (0.1,), 1.0, (1920, 1080))
            jump = float(np.mean([np.mean(np.abs(light(a) - light(b)) > 0.1) for a, b in zip(quiet, loud)]))
            print("%-16s brightness %.2f quiet, %.2f loud | Drive changes %d%% of the frame | %.1f ms at 1080p" % (
                name, np.mean([light(x).mean() for x in quiet]), np.mean([light(x).mean() for x in loud]), 100 * jump, ms))
            sheet([("%s  %ds  Drive %d" % (name, t, d), x) for d, r in ((0, quiet), (1, loud)) for t, x in zip((2, 8, 20), r)],
                  3, os.path.join(folder, "renders", sh.s["slug"] + ".png"))
        return
    decks = json.load(open(os.path.join(folder, "decks.json"), encoding="utf-8"))
    if isinstance(decks, dict):                  # build_cli writes the bare list
        decks = decks["decks"]
    for i, deck in enumerate(decks, 1):
        grid = {(c["layer"], c["column"]): c for c in deck["clips"]}
        cells = []
        for layer in (4, 3, 2, 1):
            for col in range(1, 9):
                c = grid.get((layer, col), {"name": "-", "source": "-"})
                sh = ready.get(c["source"])
                shot = sh.run({k: v for k, v in c.get("params", {}).items() if k != "Drive"}, (8,), 0.5, (480, 270))[0][0] if sh else None
                cells.append(("%s | %s" % (c["name"], c["source"]), shot))
        sheet(cells, 8, os.path.join(folder, "renders", "deck%d.png" % i), (320, 180))


if __name__ == "__main__":
    main()
