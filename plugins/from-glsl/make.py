"""Turn every shader in <folder>/shaders into a Resolume plugin.

    python plugins/from-glsl/make.py packs/<pack> --prefix N --credit "who wrote it"

Writes <folder>/plugins/*.dll and <folder>/plugins.json (what resolume_build knows about them).
A plugin's four-letter id is the prefix and its number, e.g. N001: keep the prefix different for every pack. A shader keeps
the id that plugins.json already has for its name, so compositions keep finding it; a new name gets the next number.
"""
import argparse, json, os, shutil, subprocess, tempfile
import shaderlib
from shaderlib import dll_name
HERE = os.path.dirname(os.path.abspath(__file__))
CMAKE = shutil.which("cmake") or r"C:\Program Files\CMake\bin\cmake.exe"
TAKEN = "AFHJMPRS"                          # first letters of Resolume's own ids and of our older plugins; A006 is its Alpha blend
CHUNK = 12000                               # MSVC refuses string literals over 16 KB, so long shaders are joined from pieces


def literal(text):
    return "\n".join('R"glsl(%s)glsl"' % text[i:i + CHUNK] for i in range(0, max(1, len(text)), CHUNK))


def header(s, plugin, credit, common):
    q = json.dumps
    params = ", ".join("{ %s, %rf }" % (q(n), float(v)) for n, v in plugin["params"].items())
    return "\n".join([
        "#pragma once", '#include "PathPlugin.h"', "namespace glsl", "{",
        "const char common[] = %s;" % literal(common + "\n#line 1\n"),
        'const char copy[] = "";', "}", "namespace self", "{",
        "const char id[] = %s;" % q(plugin["id"]), "const char name[] = %s;" % q(s["name"]),
        "const char about[] = %s;" % q("Shader source: " + s["slug"]), "const char credit[] = %s;" % q(credit),
        "const int memory = %d, steps = %d;" % ({"off": 0, "full": 1, "half": 2}[s["memory"]], s["steps"]),
        "const std::vector< PathPlugin::Param > params = { %s };" % params,
        "const char image[] = %s;" % literal(s["image"]), "const char step[] = %s;" % literal(s["step"] or ""), "}", ""])


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("folder")
    ap.add_argument("--prefix", required=True, help="one letter")
    ap.add_argument("--credit", default="Res_Fable")
    a = ap.parse_args()
    if len(a.prefix) != 1 or not a.prefix.isalpha() or a.prefix.upper() in TAKEN:
        ap.error("--prefix is one letter, and not one of %s: Resolume would mix the plugin up with its own" % TAKEN)
    folder = os.path.abspath(a.folder)
    shaders, bad = shaderlib.load(folder)
    if bad or not shaders:
        raise SystemExit("\n".join(bad) or "no shaders in %s" % folder)
    listing = os.path.join(folder, "plugins.json")
    known = json.load(open(listing, encoding="utf-8")) if os.path.exists(listing) else []
    listed = shaderlib.plugins(shaders, a.prefix.upper(), known)
    common = open(os.path.join(HERE, "common.glsl"), encoding="utf-8").read()
    out = os.path.join(folder, "plugins")
    built = set()
    with tempfile.TemporaryDirectory() as tmp:
        for s, p in zip(shaders, listed):
            dll = dll_name(s["name"])
            built.add(dll + ".dll")
            d = os.path.join(tmp, "generated", dll)
            os.makedirs(d)
            with open(os.path.join(d, "shaders.h"), "w", encoding="utf-8") as f:
                f.write(header(s, p, a.credit, common))
        fwd = lambda x: x.replace("\\", "/")
        subprocess.run([CMAKE, "-S", HERE, "-B", os.path.join(tmp, "b"), "-A", "x64", "-DGENERATED=" + fwd(os.path.join(tmp, "generated")),
                        "-DOUT=" + fwd(out)], check=True, stdout=subprocess.DEVNULL)
        r = subprocess.run([CMAKE, "--build", os.path.join(tmp, "b"), "--config", "Release", "--parallel"], capture_output=True, text=True)
        if r.returncode:
            raise SystemExit(r.stdout[-3000:] + "\n" + r.stderr[-3000:])
    # Only what is this tool's own goes: the DLL of a shader that was renamed or removed (plugins.json knows it), and the
    # linker's leftovers beside a DLL it knows. Folders and other people's files stay.
    now = {f.lower() for f in built}
    own = now | {(dll_name(p["name"]) + ".dll").lower() for p in known}
    for f in os.listdir(out):
        stem, ext = os.path.splitext(f.lower())
        gone = ext == ".dll" and f.lower() in own and f.lower() not in now
        leftover = ext in (".lib", ".exp", ".pdb") and stem + ".dll" in own
        if (gone or leftover) and os.path.isfile(os.path.join(out, f)):
            os.remove(os.path.join(out, f))
    with open(listing, "w", encoding="utf-8") as f:
        f.write("[\n" + ",\n".join("  " + json.dumps(p) for p in listed) + "\n]\n")
    print("%d plugins in %s" % (len(listed), out))


if __name__ == "__main__":
    main()
