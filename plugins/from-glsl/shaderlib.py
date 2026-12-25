"""Reads shaders/*.glsl. Shared by render.py and check.py."""
import glob, os, re
HERE = os.path.dirname(os.path.abspath(__file__))


def load(folder):
    out, bad = [], []
    for path in sorted(glob.glob(os.path.join(folder, "shaders", "*.glsl"))):
        if path.endswith(".step.glsl"):
            continue
        text = open(path, encoding="utf-8").read()
        slug = os.path.basename(path)[:-5]
        head = dict(re.findall(r"^// *(name|params|memory|steps): *(.+?) *$", text, re.M))
        params = [((q or n).strip(), float(v)) for q, n, v in re.findall(r'(?:"([^"]+)"|([A-Za-z]\w*))=([\d.]+)', head.get("params", ""))]
        step = path[:-5] + ".step.glsl"
        s = {"slug": slug, "name": head.get("name", ""), "params": params, "memory": head.get("memory", "off"),
             "steps": int(head.get("steps", 1)), "image": text,
             "step": open(step, encoding="utf-8").read() if os.path.exists(step) else None}
        for wrong, why in (
                (not 1 <= len(s["name"]) <= 15, "name must be 1 to 15 characters"),
                (len(params) > 9, "at most 9 params"),
                (any(not 0 <= v <= 1 for _, v in params), "params run 0 to 1"),
                (any(n == "Drive" for n, _ in params), "Drive is added for you"),
                (s["memory"] not in ("off", "half", "full"), "memory is off, half or full"),
                ((s["memory"] == "off") != (s["step"] is None), "memory needs %s.step.glsl, and only then" % slug),
                (not 1 <= s["steps"] <= 8, "steps is 1 to 8")):
            if wrong:
                bad.append("shaders/%s.glsl: %s" % (slug, why))
        out.append(s)
    if len({s["name"] for s in out}) != len(out):
        bad.append("two shaders share a name")
    return out, bad


def plugins(shaders, prefix="X", known=()):
    """`known` is the pack's plugins.json so far. A shader keeps the id it has there; a new one gets the next free number."""
    ids = {p["name"]: p["id"] for p in known if p["id"][0] == prefix}
    last = max([int(i[1:]) for i in ids.values()] or [0])
    for s in shaders:
        if s["name"] not in ids:
            last += 1
            ids[s["name"]] = "%s%03d" % (prefix, last)
    return [{"name": s["name"], "id": ids[s["name"]], "kind": "source", "params": dict([("Drive", 0.0)] + s["params"])} for s in shaders]
