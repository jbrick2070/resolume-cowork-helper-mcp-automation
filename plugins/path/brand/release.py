"""python plugins/path/brand/release.py: puts together what people download, brand/out/3Dster-<version>-win64.zip.

It takes the two files from build/bin/Release as they are, so build and test first. The guide is printed from install.html by Edge."""
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import zipfile

from guide import main as quick_guide

HERE = os.path.dirname(os.path.abspath(__file__))
PLUGIN = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(PLUGIN))
KIT = os.path.join(ROOT, "react-kit") if os.path.isdir(os.path.join(ROOT, "react-kit")) else ROOT      # the public repository, or this is it
VERSION = re.search(r"set\(DSTER_VERSION ([\d.]+)\)", open(os.path.join(PLUGIN, "CMakeLists.txt"), encoding="utf-8").read())[1]
BUILT = os.path.join(PLUGIN, "build", "bin", "Release")
MENUS = os.path.join(HERE, "menus.json")
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
CREDITS = """3Dster %s - what is in it

Shaders, scenes, skins and code: written for this project and free under the MIT licence (LICENSE.txt).
The MIT licence covers our own work. NASA's models and the code by others keep their own terms, named below.

Shaders (163)
  Written for this project with AI models: Claude, Astra (GPT-6.3) and Neon (Gemini 4)

Models (38)
  21 built by our own scripts: Turntable, Record, Tape Machine, Radio, Mixer, Controller, Robot Hand, Television, Projector,
  Film Reel, Typewriter, Crystal, Spider, Hourglass, Globe, Satellite, Rocket, Candle, Jukebox,
  Camera Robot, Screen Globe
  2 made with Meshy from our own pictures: Microphone, Record Hand
  2 with a figure made with Meshy and televisions of our own: Buddha, President (nobody in particular)
  8 by the author: Trumpet, Neon Tower, Robot, Astronaut, Tentacle, Alien, Fox, Moth
  The dances of the last six were written for this project, without motion capture
  5 from NASA, free for everyone (github.com/nasa/NASA-3D-Resources), with the logos painted over; NASA does not endorse this plugin:
  Voyager (NASA/Michael D. Carbajal), Gold Telescope (James Webb Space Telescope, NASA/Christopher R. Meaney),
  Lunar Module (NASA/Michael D. Carbajal), Mars Rover (Perseverance, NASA/Jet Propulsion Laboratory),
  Radio Dish (70-meter antenna, NASA/Ames Research Center)

Code by others
%s"""
LICENCES = (("FFGL SDK, github.com/resolume/ffgl", os.path.join(ROOT, "ffgl", "LICENSE.md")),
            ("GLEW, the OpenGL Extension Wrangler Library", os.path.join(KIT, "plugins", "LICENSE-GLEW.txt")),
            ("cgltf, github.com/jkuhlmann/cgltf", os.path.join(PLUGIN, "third_party", "LICENSE-cgltf.txt")),
            ("stb_image and stb_dxt, github.com/nothings/stb", os.path.join(PLUGIN, "third_party", "LICENSE-stb.txt")),
            ("meshoptimizer, github.com/zeux/meshoptimizer", os.path.join(PLUGIN, "third_party", "meshoptimizer", "LICENSE.md")),
            ("ufbx, github.com/ufbx/ufbx", os.path.join(PLUGIN, "third_party", "ufbx", "LICENSE")),
            ("Draco, github.com/google/draco", os.path.join(PLUGIN, "third_party", "draco", "LICENSE")),
            ("Draco, its authors", os.path.join(PLUGIN, "third_party", "draco", "AUTHORS")))


def lines(path):
    with open(path, encoding="utf-8") as f:
        return "\r\n".join(f.read().splitlines()) + "\r\n"


def same_menus():
    """A saved show keeps the names of the knobs and the number of a menu entry. Both have to mean the same for ever: new ones go to the end.

    menus.json is what the last release had. The first release writes it."""
    now = json.loads(subprocess.run([os.path.join(BUILT, "PathPlayer.exe"), "--describe"], capture_output=True, text=True, check=True, timeout=60).stdout)
    now = {p["name"]: {k: v if isinstance(v, list) else 0 for k, v in p["params"].items()} for p in now if p["id"] in ("3DST", "3DSF")}
    if os.path.exists(MENUS):
        with open(MENUS, encoding="utf-8") as f:
            before = json.load(f)
        for plugin, knobs in before.items():
            for knob, menu in knobs.items():
                got = now[plugin].get(knob)
                if got is None or bool(menu) != bool(got) or menu and got[:len(menu)] != menu:
                    raise SystemExit("%s: %s is not what it was in the last release. Saved shows would change." % (plugin, knob))
    with open(MENUS, "w", encoding="utf-8", newline="\n") as f:
        json.dump(now, f, indent=1)


def id_cards():
    """Whoever only reads a file, like Juicebar's upload page, has to find the plugin's own name and id in it, and no others."""
    subprocess.run([sys.executable, os.path.join(PLUGIN, "tools", "card.py")] + [os.path.join(BUILT, f) for f in ("3Dster.dll", "3DsterFX.dll")], check=True)


def main():
    same_menus()
    id_cards()
    page = quick_guide()
    out = os.path.join(HERE, "out")
    os.makedirs(out, exist_ok=True)
    guide = os.path.join(out, "INSTALL.pdf")
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as profile:
        subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--no-first-run", "--user-data-dir=" + profile, "--no-pdf-header-footer",
                        "--print-to-pdf=" + guide, "file:///" + os.path.join(HERE, "install.html").replace("\\", "/").replace(" ", "%20")],
                       check=True, capture_output=True, timeout=120)
    texts = "".join("\n%s\n%s\n\n%s" % ("-" * 100, name, lines(path).replace("\r\n", "\n")) for name, path in LICENCES)
    name = "3Dster-%s-win64.zip" % VERSION
    with zipfile.ZipFile(os.path.join(out, name), "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for f in ("3Dster.dll", "3DsterFX.dll"):
            z.write(os.path.join(BUILT, f), f)
        z.write(guide, "INSTALL.pdf")
        z.write(page, "GUIDE.html")
        z.writestr("LICENSE.txt", lines(os.path.join(KIT, "LICENSE")))
        z.writestr("CREDITS.txt", (CREDITS % (VERSION, texts)).replace("\n", "\r\n"))
    data = open(os.path.join(out, name), "rb").read()
    print("%s: %.1f MB, SHA-256 %s" % (name, len(data) / 1e6, hashlib.sha256(data).hexdigest()))


if __name__ == "__main__":
    main()
