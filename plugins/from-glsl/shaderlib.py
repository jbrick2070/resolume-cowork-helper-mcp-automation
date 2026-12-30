"""Reads shaders/*.glsl. Shared by render.py and check.py."""
import glob, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
KEYS = r"(name|params|memory|steps)"
# What Shader.cpp sets and common.glsl declares: a knob cannot be called the same. Drive is the fixed first one.
TAKEN = ("T", "Size", "Frame", "Left", "Seconds", "Year", "State", "TAU", "uv")
KNOB = re.compile(r'(?:"([^"]*)"|([^\s="]+))=(-?(?:\d+(?:\.\d*)?|\.\d+))(?:\s*,\s*|\s+|$)')


def dll_name(name):
    return re.sub(r"\W", "", name.title())


def header(text, where, bad):
    """The `// key: value` lines. A line that means to be one but cannot be read goes to `bad`, never silently away."""
    head, params = {}, []
    for number, line in enumerate(text.splitlines(), 1):
        if not re.match(r"\s*//\s*(?:%s\s*[:=]|params\b.*=)" % KEYS, line, re.I):
            continue
        at = "%s:%d: " % (where, number)
        m = re.match(r"// *%s: *(.*?)\s*$" % KEYS, line)
        if not m:
            bad.append(at + "expected `// name: ...`, `// params: ...`, `// memory: ...` or `// steps: ...`")
            continue
        key, value = m.groups()
        if key in head:
            bad.append(at + "a second %s line" % key)
            continue
        head[key] = value
        if key == "steps" and not re.fullmatch(r"\d+", value):
            bad.append(at + "steps is a whole number, 1 to 8")
            del head[key]
        pos = 0
        while key == "params" and pos < len(value):
            knob = KNOB.match(value, pos)
            if not knob:
                bad.append(at + 'cannot read "%s": expected Name=0.5 or "Two Words"=0.5, separated by spaces or commas, '
                           "no spaces around =" % value[pos:])
                break
            name = (knob.group(2) or knob.group(1)).strip()
            uniform = name.replace(" ", "")
            if not re.fullmatch(r"[A-Za-z]\w*", uniform, re.ASCII):
                bad.append(at + 'knob "%s": a letter first, then letters, digits, _ and spaces' % name)
            elif uniform == "Drive":
                bad.append(at + "Drive is added for you")
            elif uniform in TAKEN:
                bad.append(at + 'knob "%s": %s is built in, call it something else' % (name, uniform))
            elif uniform in [n.replace(" ", "") for n, _ in params]:
                bad.append(at + "two knobs are called %s" % uniform)
            params.append((name, float(knob.group(3))))
            pos = knob.end()
    return head, params


def load(folder):
    out, bad = [], []
    dlls = {}
    for path in sorted(glob.glob(os.path.join(glob.escape(folder), "shaders", "*.glsl"))):
        if path.endswith(".step.glsl"):
            continue
        text = open(path, encoding="utf-8").read()
        slug = os.path.basename(path)[:-5]
        head, params = header(text, "shaders/%s.glsl" % slug, bad)
        step = path[:-5] + ".step.glsl"
        s = {"slug": slug, "name": head.get("name", ""), "params": params, "memory": head.get("memory", "off"),
             "steps": int(head.get("steps", 1)), "image": text,
             "step": open(step, encoding="utf-8").read() if os.path.exists(step) else None}
        for wrong, why in (
                (not 1 <= len(s["name"]) <= 15, "name must be 1 to 15 characters"),
                (len(params) > 9, "at most 9 params"),
                (any(not 0 <= v <= 1 for _, v in params), "params run 0 to 1"),
                (s["memory"] not in ("off", "half", "full"), "memory is off, half or full"),
                ((s["memory"] == "off") != (s["step"] is None), "memory needs %s.step.glsl, and only then" % slug),
                (not 1 <= s["steps"] <= 8, "steps is 1 to 8")):
            if wrong:
                bad.append("shaders/%s.glsl: %s" % (slug, why))
        first = dlls.setdefault(dll_name(s["name"]).lower(), s)
        if first is not s:
            bad.append('shaders/%s.glsl and shaders/%s.glsl: the names "%s" and "%s" make the same %s.dll'
                       % (first["slug"], slug, first["name"], s["name"], dll_name(s["name"])))
        out.append(s)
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
