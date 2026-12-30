# Checks every shader with the reference compiler for GLSL (glslang, inside the shaderc_shared.dll that comes with Blender or the
# Vulkan SDK). Nvidia's driver lets a lot pass that the rules forbid, words such as "half" or "cast" as names for example, and
# the cards of other makers may refuse it. No window and no graphics card needed.
#   python tools/strict.py [folder with shaderc_shared.dll]
import ctypes as C, os, re, sys, glob
D = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname((glob.glob(r"C:\Program Files\Blender Foundation\*\blender.shared\shaderc_shared.dll") or [""])[-1])
if not D: sys.exit("Where is shaderc_shared.dll? Give its folder.")
os.add_dll_directory(D)
S = C.CDLL(os.path.join(D, "shaderc_shared.dll"))
P = C.c_void_p
for n, r, a in [("shaderc_compiler_initialize", P, []), ("shaderc_compile_options_initialize", P, []),
    ("shaderc_compile_options_set_target_env", None, [P, C.c_int, C.c_uint32]),
    ("shaderc_compile_options_set_auto_bind_uniforms", None, [P, C.c_bool]),
    ("shaderc_compile_options_set_auto_map_locations", None, [P, C.c_bool]),
    ("shaderc_compile_into_spv", P, [P, C.c_char_p, C.c_size_t, C.c_int, C.c_char_p, C.c_char_p, P]),
    ("shaderc_result_get_compilation_status", C.c_int, [P]), ("shaderc_result_get_error_message", C.c_char_p, [P]),
    ("shaderc_result_release", None, [P])]:
    f = getattr(S, n); f.restype = r; f.argtypes = a
comp = S.shaderc_compiler_initialize(); opt = S.shaderc_compile_options_initialize()
S.shaderc_compile_options_set_target_env(opt, 1, 450)
S.shaderc_compile_options_set_auto_bind_uniforms(opt, True); S.shaderc_compile_options_set_auto_map_locations(opt, True)
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
G = {os.path.basename(p)[:-5]: open(p, encoding="utf-8").read() for p in glob.glob(R + r"\glsl\*.glsl")}
def check(name, text, kind=1):
    b = text.encode("utf-8"); r = S.shaderc_compile_into_spv(comp, b, len(b), kind, name.encode(), b"main", opt)
    st = S.shaderc_result_get_compilation_status(r); m = (S.shaderc_result_get_error_message(r) or b"").decode("utf-8", "replace"); S.shaderc_result_release(r)
    return st, m
def where(text, line, parts):
    # line in the joined text -> file and line
    n = 1
    for f, t in parts:
        k = t.count("\n")
        if n <= line <= n + k - (1 if t.endswith("\n") else 0): return f"{f}:{line-n+1}"
        n += k
    return f"?:{line}"
def run(label, parts, kind=1):
    text = "".join(t for _, t in parts)
    st, m = check(label, text, kind)
    bad = [l for l in m.splitlines() if "error" in l.lower()]
    warn = [l for l in m.splitlines() if "warning" in l.lower()]
    if st or bad:
        print("FAIL", label)
        for l in bad[:6]:
            q = re.match(r".*?:(\d+): error: (.*)", l)
            print("    ", (where(text, int(q[1]), parts) + "  " + q[2]) if q else l)
    for l in warn[:4]: print("  warn", label, l[:200])
    return st == 0 and not bad
if __name__ == "__main__":
    src = open(R + r"\src\PathSignal.cpp", encoding="utf-8").read()
    ok = n = 0
    def F(k): return (k + ".glsl", G[k])
    def go(label, parts, kind=1):
        global ok, n
        n += 1; ok += run(label, parts, kind)
    alive_shows = set()
    for k, t in sorted(G.items()):
        if k in ("common", "world", "letters", "matter", "countdown", "signal", "model", "modelskin"): continue   # pieces of others; signal and model are checked below
        if k in ("world_sums_vertex", "modelvertex", "modelorb", "swarm_draw_vertex"):
            go(k, [F(k)], 0); continue
        if t.startswith("#version"): go(k, [F(k)]); continue
        if k.startswith("world_"):
            go(k, [F("common"), F("world"), F(k)])
            if k == "world_potts": go(k + "+HUNT", [F("common"), F("world"), ("m", "#define HUNT\n"), F(k)])
            continue
        counts = "readClock()" in t
        letters = ([F("letters")] if counts or "glyphSDF" in t else []) + ([F("matter")] if "film(" in t else []) + ([F("countdown")] if counts else [])
        world = [F("world")] if k.startswith("show_") and "film(" not in t else []
        for m in (["", "#define LACE\n", "#define DEEP\n", "#define FROST\n"] if k == "matter_julia" else [""]):
            parts = [F("common")] + world + letters + [("m", m)] + [F(k)]
            if world == [] and (k.startswith("time_") or k == "signal_rooms"):
                st, _ = check(k, "".join(x for _, x in parts))
                if st: parts = [F("common"), F("world")] + letters + [F(k)]
            go(k + (("+" + m[8:].strip()) if m else ""), parts)
    for i in range(15): go(f"signal Picture={i}", [F("common"), ("p", f"const int Picture = {i};\n"), F("signal")])
    if "signal_gaze" in G: go("signal_gaze+PAIRED", [("v", "#version 410 core\n#define PAIRED 1\n"), ("signal_gaze.glsl", G["signal_gaze"][G["signal_gaze"].index("\n"):])])
    top = G["model"].index("\n") + 1      # model.glsl in the three variants PathModel.cpp builds (Variant), modelskin inside two
    for name, opaque, skin, crack in (("plain", 0, 1, 1), ("opaque", 1, 0, 0), ("opaque+skin", 1, 1, 0)):
        go("model " + name, [("model.glsl", G["model"][:top]), ("d", f"#define SOLID_OPAQUE {opaque}\n#define SOLID_SKIN {skin}\n#define SOLID_CRACK {crack}\n")]
           + ([("modelskin.glsl", G["modelskin"] + "\n")] if skin else []) + [("model.glsl(after line 1)", G["model"][top:])])
    print(ok, "of", n, "accepted")
    sys.exit(ok != n)
