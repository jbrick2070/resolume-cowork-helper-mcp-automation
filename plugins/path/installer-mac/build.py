"""python3 plugins/path/installer-mac/build.py [--notarize PROFILE] [--same-plugin]: makes the two Mac downloads in brand/out.

    3Dster-<version>-mac.dmg   "Install 3Dster", which puts the plugin (and the Plus Pack, if wanted) into the Resolume folder
    3Dster-<version>-mac.zip   the two bundles, to copy by hand

It builds for Apple silicon and Intel, signs with the Developer ID of this Mac and, with the name of a saved notarytool login, has Apple
check everything. Without --notarize the result is for tests only. With --same-plugin it takes the two bundles out of the finished zip in
brand/out and makes only the installer anew. Test it with installer-mac/test.py."""
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PLUGIN = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(PLUGIN))
BRAND = os.path.join(PLUGIN, "brand")
OUT = os.path.join(BRAND, "out")
BUILD = os.path.join(PLUGIN, "build-universal")
WORK = os.path.join(BUILD, "installer")
PACK = os.path.join(ROOT, "packs", "3dster-plus-pack")
if not os.path.isdir(PACK):
    PACK = os.path.join(ROOT, "beta", "3dster-plus-pack")  # in the public repository
PRESET = "APC 40 MK II - 3Dster Plus Pack.xml"
SIGN = "Developer ID Application"
VERSION = re.search(r"set\(DSTER_VERSION ([\d.]+)\)", open(os.path.join(PLUGIN, "CMakeLists.txt"), encoding="utf-8").read())[1]
PROFILE = sys.argv[sys.argv.index("--notarize") + 1] if "--notarize" in sys.argv else None
SAME = "--same-plugin" in sys.argv
os.environ.setdefault("DEVELOPER_DIR", "/Applications/Xcode.app/Contents/Developer")
sys.path.insert(0, BRAND)
import guide  # noqa: E402
import release  # noqa: E402

INSTALL = """3Dster %s for the Mac, to copy by hand

1. Close Resolume.
2. Copy both files, 3Dster.bundle and 3DsterFX.bundle, into
   Documents/Resolume Avenue/Extra Effects
   With Arena the folder is "Resolume Arena". If "Extra Effects" is missing, create it.
3. Start Resolume. 3Dster is under Sources, 3Dster FX under Effects.

To remove it, delete both files and the folders ~/Library/Caches/3Dster and
~/Library/Application Support/3Dster.
For Resolume Avenue and Arena 7.4 or newer, on macOS 11 or newer. Free, MIT licence.
""" % VERSION


def run(*words, **more):
    done = subprocess.run(words, capture_output=True, text=True, **more)
    if done.returncode:
        sys.exit("%s\n%s%s" % (" ".join(words), done.stdout[-3000:], done.stderr[-3000:]))
    return done.stdout


def sign(path, *more):
    run("codesign", "--force", "--timestamp", "--options", "runtime", *more, "--sign", SIGN, path)
    run("codesign", "--verify", "--strict", "--deep", path)


def notarize(path, *staple):
    """Apple looks at the file; its answer is fastened to what is given in `staple`, so that it counts without internet, too."""
    if not PROFILE:
        return
    sent = path
    if os.path.isdir(path):
        sent = path + ".zip"
        run("ditto", "-c", "-k", "--keepParent", path, sent)
    said = json.loads(run("xcrun", "notarytool", "submit", sent, "--keychain-profile", PROFILE, "--wait", "--output-format", "json"))
    print("Apple says", said["status"], "to", os.path.basename(sent), said["id"], flush=True)
    if said["status"] != "Accepted":
        sys.exit(run("xcrun", "notarytool", "log", said["id"], "--keychain-profile", PROFILE))
    for one in staple:
        run("xcrun", "stapler", "staple", one)


def same_menus():
    """Knobs and menus are what every saved show remembers: they have to be those of the Windows version."""
    with open(os.path.join(BRAND, "menus.json"), encoding="utf-8") as f:
        want = json.load(f)
    for arch in ("arm64", "x86_64"):
        now = json.loads(run("arch", "-" + arch, os.path.join(BUILD, "bin", "PathTest"), "--describe"))
        now = {p["name"]: {k: v if isinstance(v, list) else 0 for k, v in p["params"].items()} for p in now if p["id"] in ("3DST", "3DSF")}
        if now != want or any(list(now[p]) != list(want[p]) for p in want):
            sys.exit("Knobs or menus are not those of the last release (%s)" % arch)


def mac_guide():
    """The guide in 13 languages, with the names a Mac has for things."""
    articles = []
    for code in guide.NAMES:
        with open(os.path.join(PLUGIN, "guide", code + ".md"), encoding="utf-8") as f:
            text = f.read()
        for a, b in guide.MAC.items():
            text = text.replace(a, b)
        if "\\" in text or ".dll" in text or text.count("macOS") != 1 or text.count("Library/Caches") != 1 or text.count("Library/Application Support") != 1:
            sys.exit("%s.md still speaks of Windows" % code)
        articles.append(guide.article(code, text))
    head = " ".join('<a href="#%s" lang="%s">%s</a>' % (c, c, n) for c, n in guide.NAMES.items())
    return (guide.PAGE % (head, "\n".join(articles))).replace('"Segoe UI",', '-apple-system, "Segoe UI",')


def papers(folder):
    os.makedirs(folder)
    licences = [(n, p) for n, p in release.LICENCES if not n.startswith("GLEW")]  # Not in the Mac version.
    texts = "".join("\n%s\n%s\n\n%s" % ("-" * 100, n, release.lines(p).replace("\r\n", "\n")) for n, p in licences)
    for name, text in (("GUIDE.html", mac_guide()), ("CREDITS.txt", release.CREDITS % (VERSION, texts)),
                       ("LICENSE.txt", release.lines(os.path.join(release.KIT, "LICENSE")).replace("\r\n", "\n"))):
        with open(os.path.join(folder, name), "w", encoding="utf-8") as f:
            f.write(text)


def main():
    if not SAME:
        run("cmake", "-S", PLUGIN, "-B", BUILD, "-DCMAKE_BUILD_TYPE=Release", "-DCMAKE_OSX_ARCHITECTURES=arm64;x86_64")
        run("cmake", "--build", BUILD, "-j", "6")
        same_menus()
        run(sys.executable, os.path.join(PLUGIN, "tools", "card.py"), *[os.path.join(BUILD, "bin", n + ".bundle", "Contents", "MacOS", n) for n in ("3Dster", "3DsterFX")])
    shutil.rmtree(WORK, ignore_errors=True)
    os.makedirs(OUT, exist_ok=True)

    # The bundles, signed and checked.
    hand = os.path.join(WORK, "3Dster-%s-mac" % VERSION)
    bundles = [os.path.join(hand, n + ".bundle") for n in ("3Dster", "3DsterFX")]
    by_hand = os.path.join(OUT, "3Dster-%s-mac.zip" % VERSION)
    if SAME:
        run("ditto", "-x", "-k", by_hand, WORK)
        for b in bundles:
            run("codesign", "--verify", "--strict", b)
    else:
        os.makedirs(hand)
        for b in bundles:
            run("ditto", os.path.join(BUILD, "bin", os.path.basename(b)), b)
            sign(b)
        notarize(hand, *bundles)
        if os.path.exists(hand + ".zip"):
            os.remove(hand + ".zip")

    # The installer around them.
    app = os.path.join(WORK, "dmg", "Install 3Dster.app")
    inside = os.path.join(app, "Contents", "Resources")
    for folder in (os.path.join(app, "Contents", "MacOS"), inside):
        os.makedirs(folder)
    with open(os.path.join(HERE, "Info.plist"), encoding="utf-8") as f, open(os.path.join(app, "Contents", "Info.plist"), "w", encoding="utf-8") as g:
        g.write(f.read().replace("@VERSION@", VERSION))
    halves = []
    for arch in ("arm64", "x86_64"):
        halves.append(os.path.join(WORK, "install-" + arch))
        run("xcrun", "--sdk", "macosx", "swiftc", "-O", "-target", arch + "-apple-macos11.0", os.path.join(HERE, "Install.swift"), "-o", halves[-1])
    run("lipo", "-create", *halves, "-output", os.path.join(app, "Contents", "MacOS", "Install 3Dster"))
    run("xcrun", "swift", os.path.join(HERE, "icon.swift"), os.path.join(WORK, "icon.iconset"))
    run("iconutil", "-c", "icns", os.path.join(WORK, "icon.iconset"), "-o", os.path.join(inside, "icon.icns"))
    for b in bundles:
        run("ditto", b, os.path.join(inside, "payload", "Extra Effects", os.path.basename(b)))
    with open(os.path.join(PACK, "3Dster Plus Pack.avc"), "rb") as f:
        if re.search(rb'ShortcutPreset"[^>]* value="[^"]', f.read()):
            sys.exit("The show names a control file: opening it would switch the one a person uses.")
    for source, folder in (("3Dster Plus Pack.avc", "Compositions"), (PRESET, "Shortcuts/MIDI")):
        os.makedirs(os.path.join(inside, "payload", folder), exist_ok=True)
        shutil.copyfile(os.path.join(PACK, source), os.path.join(inside, "payload", folder, source))
    run("xattr", "-cr", app)
    sign(app)
    notarize(app, app)
    if os.path.exists(app + ".zip"):
        os.remove(app + ".zip")
    papers(os.path.join(WORK, "dmg", "Guide and licences"))
    dmg = os.path.join(OUT, "3Dster-%s-mac.dmg" % VERSION)
    run("hdiutil", "create", "-volname", "3Dster " + VERSION, "-srcfolder", os.path.join(WORK, "dmg"), "-format", "ULFO", "-ov", dmg)
    run("codesign", "--force", "--timestamp", "--sign", SIGN, dmg)
    notarize(dmg, dmg)

    # The same bundles to copy by hand.
    if SAME:
        return print(os.path.basename(dmg), hashlib.sha256(open(dmg, "rb").read()).hexdigest())
    for name in os.listdir(os.path.join(WORK, "dmg", "Guide and licences")):
        shutil.copyfile(os.path.join(WORK, "dmg", "Guide and licences", name), os.path.join(hand, name))
    with open(os.path.join(hand, "INSTALL.txt"), "w", encoding="utf-8") as f:
        f.write(INSTALL)
    if os.path.exists(by_hand):
        os.remove(by_hand)
    run("ditto", "-c", "-k", "--keepParent", "--norsrc", hand, by_hand)
    for path in (dmg, by_hand):
        with open(path, "rb") as f:
            data = f.read()
        print("%s: %.1f MB, SHA-256 %s" % (os.path.basename(path), len(data) / 1e6, hashlib.sha256(data).hexdigest()))


if __name__ == "__main__":
    main()
