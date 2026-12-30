#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
sync_to_kit.py - mirror a built pack into the public kit repo checkout
(react-kit/ -> github.com/jbrick2070/resolume-cowork-helper-mcp-automation)
in the same folder shape as beta/earthsearch, beta/nisei, beta/lexicon-ii.

    python -m resolume_build.sync_to_kit packs/dead-air dead-air
    python -m resolume_build.sync_to_kit --tools                    # only the builder itself
    python -m resolume_build.sync_to_kit --plugins                  # plugins/path with bin/, and the scripts of models/ and schematics/

Copies:  <pack>/*.avc *.xml *.py README.md BUILD_REPORT.txt manifest.json
         bible.json decks.json docs/   -> react-kit/beta/<slug>/
         plugins/ shaders/ renders/    -> the same, for a pack that brings its own shaders
         resolume_build/*.py            -> react-kit/beta/tools/resolume_build/
         harvest/harvest_7281.py + out/*.json -> react-kit/beta/tools/harvest/
Never copies the harvest .avc scratch files, anything under _dryrun, or a pack named in private_packs.txt.
Leaves a pack's docs/APC40_MAP_*.html alone: apc_map_html.py --all writes those in the kit, from the kit's own files.
design.py and add_film_layer.py belong to this workspace: some need folders that only exist here, and others would write over
the finished bible.json and decks.json. So the kit's copy begins with a line that stops it and says that it is a record.
"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIT = os.path.join(ROOT, "react-kit", "beta")
PRIVATE = os.path.join(ROOT, "resolume_build", "private_packs.txt")      # one folder name a line; the list is not published either
RECORDS = ("design.py", "add_film_layer.py")
BRAND = ("release.py", "guide.py", "pluspack.py", "menus.json", "install.html", "1_cover.jpg", "2_looks.jpg", "3Dster.thumbnail", "3DsterFX.thumbnail")
RECORD = b'raise SystemExit("Kept here as a record of how this pack was made. It is not meant to be run from this repository.")\n'


def private():
    """Folder names that never leave this computer. Without the list nothing is copied at all."""
    if not os.path.isfile(PRIVATE):
        raise SystemExit("private_packs.txt is missing: it names the packs that must not be published")
    return {line.strip().lower() for line in open(PRIVATE, encoding="utf-8") if line.strip()}


def text(b):
    return b.replace(b"\r\n", b"\n")


def edited_in_kit(src, dst):
    """True if the kit's copy matches neither the root's file nor any committed version of it,
    so copying over it would lose a change that was only ever made in the kit."""
    if not os.path.exists(dst):
        return False
    theirs = text(open(dst, "rb").read())
    if theirs == text(open(src, "rb").read()):
        return False
    rel = os.path.relpath(src, ROOT).replace("\\", "/")
    git = lambda *a: subprocess.run(("git", "-C", ROOT) + a, capture_output=True).stdout
    return not any(theirs == text(git("show", "%s:%s" % (h, rel)))
                   for h in git("log", "--format=%h", "--", rel).decode().split())


def copy(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copy2(src, dst)
    return dst


def copy_record(src, dst):
    """A pack's own script, with RECORD under its #! and coding lines. The script here stays as it is."""
    copy(src, dst)
    lines = text(open(src, "rb").read()).splitlines(True)
    at = next(i for i, line in enumerate(lines) if not line.startswith(b"#"))
    with open(dst, "wb") as f:
        f.write(b"".join(lines[:at] + [RECORD] + lines[at:]))


def main():
    if sys.argv[1:] == ["--tools"]:
        return print("mirrored %d tool files" % sync_tools())
    if sys.argv[1:] == ["--plugins"]:
        return print("mirrored %d plugin files" % sync_plugins())
    pack_dir, slug = sys.argv[1], sys.argv[2]
    pack_dir = os.path.abspath(pack_dir)
    if private() & {slug.lower(), os.path.basename(pack_dir).lower(), os.path.basename(os.path.realpath(pack_dir)).lower()}:
        raise SystemExit("this pack is private: it holds the performer's own clips")
    dst = os.path.join(KIT, slug)
    n = 0
    for name in os.listdir(pack_dir):
        p = os.path.join(pack_dir, name)
        if name.startswith("_") or name.startswith("."):
            continue
        if os.path.isdir(p):
            if name == "clip_pictures":
                for root, _, files in os.walk(p):
                    for f in files:
                        copy(os.path.join(root, f), os.path.join(dst, name, os.path.relpath(root, p), f))
                        n += 1
            if name in ("docs", "plugins", "shaders", "renders"):
                for f in os.listdir(p):
                    if os.path.isfile(os.path.join(p, f)) and not f.startswith("APC40_MAP_"):
                        copy(os.path.join(p, f), os.path.join(dst, name, f))
                        n += 1
            continue
        if name.endswith((".avc", ".xml", ".md", ".txt", ".json", ".py")):
            (copy_record if name in RECORDS else copy)(p, os.path.join(dst, name))
            n += 1
    print("mirrored %d files into %s" % (n + sync_tools(), dst))


def sync_plugins():
    """plugins/path as it is, after `cmake --install`, the models that go into 3Dster.dll, and of brand/ what the downloads are made from."""
    n, top = 0, os.path.dirname(KIT)
    for f in ["plugins/path/brand/" + f for f in BRAND] + ["models/built_in/" + f for f in os.listdir(os.path.join(ROOT, "models", "built_in")) if f.endswith((".glb", ".md"))]:
        copy(os.path.join(ROOT, f), os.path.join(top, f))
        n += 1
    for folder, wanted in (("plugins/path", None), ("models", (".py", "sizes.json")), ("schematics", (".py",))):
        src, dst = os.path.join(ROOT, folder), os.path.join(top, folder)
        for path, dirs, files in os.walk(src):
            dirs[:] = [d for d in dirs if d not in ("build", "__pycache__", "brand") and (wanted is None or path != src)]
            for f in files:
                if wanted is None or f.endswith(wanted):
                    copy(os.path.join(path, f), os.path.join(dst, os.path.relpath(path, src), f))
                    n += 1
    return n


def sync_tools():
    n = 0
    tools = os.path.join(KIT, "tools")
    names = [f for f in os.listdir(os.path.join(ROOT, "resolume_build")) if f.endswith((".py", ".js")) and not f.startswith("_")]
    ahead = [f for f in names if edited_in_kit(os.path.join(ROOT, "resolume_build", f), os.path.join(tools, "resolume_build", f))]
    if ahead:
        raise SystemExit("the kit has its own changes in %s; bring them back to resolume_build/ first" % ", ".join(ahead))
    for f in names:
        copy(os.path.join(ROOT, "resolume_build", f), os.path.join(tools, "resolume_build", f))
        n += 1
    copy(os.path.join(ROOT, "harvest", "harvest_7281.py"),
         os.path.join(tools, "harvest", "harvest_7281.py"))
    for f in os.listdir(os.path.join(ROOT, "harvest", "out")):
        if f.endswith(".json") and not f.startswith("_"):
            copy(os.path.join(ROOT, "harvest", "out", f),
                 os.path.join(tools, "harvest", "out", f))
            n += 1
    out729 = os.path.join(ROOT, "harvest", "out_729")
    if os.path.isdir(out729):
        for f in os.listdir(out729):
            if f.endswith((".json", ".txt")) and not f.startswith("_"):
                copy(os.path.join(out729, f), os.path.join(tools, "harvest", "out_729", f))
                n += 1
    return n


if __name__ == "__main__":
    main()
