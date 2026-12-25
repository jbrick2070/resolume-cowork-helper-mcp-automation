#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
sync_to_kit.py - mirror a built pack into the public kit repo checkout
(react-kit/ -> github.com/jbrick2070/resolume-cowork-helper-mcp-automation)
in the same folder shape as beta/earthsearch, beta/nisei, beta/lexicon-ii.

    python -m resolume_build.sync_to_kit packs/dead-air dead-air
    python -m resolume_build.sync_to_kit --tools                    # only the builder itself

Copies:  <pack>/*.avc *.xml README.md BUILD_REPORT.txt manifest.json
         bible.json decks.json docs/   -> react-kit/beta/<slug>/
         plugins/ shaders/ renders/    -> the same, for a pack that brings its own shaders
         resolume_build/*.py            -> react-kit/beta/tools/resolume_build/
         harvest/harvest_7281.py + out/*.json -> react-kit/beta/tools/harvest/
Never copies the harvest .avc scratch files or anything under _dryrun.
"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIT = os.path.join(ROOT, "react-kit", "beta")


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


def main():
    if sys.argv[1:] == ["--tools"]:
        return print("mirrored %d tool files" % sync_tools())
    pack_dir, slug = sys.argv[1], sys.argv[2]
    pack_dir = os.path.abspath(pack_dir)
    if "motion-dive" in (slug.lower(), os.path.basename(os.path.realpath(pack_dir)).lower()):
        raise SystemExit("motion-dive is private: it holds the performer's own clips")
    dst = os.path.join(KIT, slug)
    n = 0
    for name in os.listdir(pack_dir):
        p = os.path.join(pack_dir, name)
        if name.startswith("_") or name.startswith("."):
            continue
        if os.path.isdir(p):
            if name in ("docs", "plugins", "shaders", "renders"):
                for f in os.listdir(p):
                    if os.path.isfile(os.path.join(p, f)):
                        copy(os.path.join(p, f), os.path.join(dst, name, f))
                        n += 1
            continue
        if name.endswith((".avc", ".xml", ".md", ".txt", ".json")):
            copy(p, os.path.join(dst, name))
            n += 1
    print("mirrored %d files into %s" % (n + sync_tools(), dst))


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
