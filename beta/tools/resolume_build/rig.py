#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
rig.py - talk to the running Resolume Avenue over its REST API (port 8080). To open a file use gallery.open_and_wait.

    from resolume_build import rig
    rig.alive()
    rig.save_composition(path)        # NEVER call without the user's say-so
    comp = rig.composition()
    rig.ensure_running()              # restart Avenue after a crash
"""
import json
import os
import subprocess
import time
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

BASE = "http://127.0.0.1:8080/api/v1"
AVENUE_EXE = r"C:\Program Files\Resolume Avenue\Avenue.exe"


def req(method, path, body=None, timeout=60):
    data = None
    headers = {}
    if body is not None:
        if isinstance(body, str):
            data = body.encode("utf-8")
            headers["Content-Type"] = "text/plain"
        else:
            data = json.dumps(body).encode("utf-8")
            headers["Content-Type"] = "application/json"
    r = urllib.request.Request(BASE + path, data=data, method=method,
                               headers=headers)
    with urllib.request.urlopen(r, timeout=timeout) as resp:
        raw = resp.read()
        if not raw:
            return None
        try:
            return json.loads(raw.decode("utf-8"))
        except ValueError:
            return raw.decode("utf-8", "replace")


def get(path, timeout=60):
    return req("GET", path, timeout=timeout)


def put(path, body, timeout=60):
    return req("PUT", path, body, timeout=timeout)


def post(path, body=None, timeout=60):
    return req("POST", path, body, timeout=timeout)


def alive():
    try:
        return get("/product", timeout=5) is not None
    except Exception:
        return False


def product():
    return get("/product")


def file_url(path):
    return "file:///" + urllib.parse.quote(os.path.abspath(path)
                                          .replace("\\", "/"))


def composition():
    return get("/composition", timeout=120)


def composition_name():
    try:
        return composition()["name"]["value"]
    except Exception:
        return None


def complete(path):
    """True if the composition on disk is whole: it parses and ends with the closing tag of its root."""
    try:
        with open(path, "rb") as f:
            data = f.read()
        return data.rstrip().endswith(b"</%s>" % ET.fromstring(data).tag.encode())
    except (OSError, ET.ParseError):
        return False


def aside(path, end):
    """Give a file a name of its own beside the old one, so that nothing is written over or deleted. Returns that name."""
    new, n = "%s.%s" % (path, end), 1
    while os.path.exists(new):
        n += 1
        new = "%s.%s%d" % (path, end, n)
    os.replace(path, new)
    return new


def save_composition(path, timeout=240):
    """Save the open composition to `path`. Caller must have user consent."""
    # The old file steps aside until the new one is on disk: Avenue can die in the middle of a save.
    kept = path + ".previous"
    if os.path.exists(path):
        if complete(path) or not complete(kept):
            os.replace(path, kept)
        else:
            aside(path, "unfinished")   # half a file from an earlier try: .previous is the last good one
    try:
        post("/composition/save", file_url(path), timeout=timeout)
    except Exception as exc:
        print("  save call: %s" % exc)
    for _ in range(timeout):
        if complete(path):
            time.sleep(1)
            if os.path.exists(kept):
                os.remove(kept)
            return True
        time.sleep(1)
    # No whole file in time. What came may still be good (a slow save, or a character that Python's reader refuses): it is kept.
    try:
        if os.path.exists(path):
            print("  the new file could not be checked and is kept as %s" % aside(path, "unchecked"))
        if os.path.exists(kept):
            os.replace(kept, path)
    except OSError as exc:
        print("  left as it is, the show from before is %s (%s)" % (kept, exc))
    return False


def new_composition():
    return post("/composition/new")


def pid():
    try:
        out = subprocess.check_output(
            ["powershell", "-NoProfile", "-Command",
             "(Get-Process Avenue -ErrorAction SilentlyContinue).Id"],
            text=True).strip()
        return int(out) if out else None
    except Exception:
        return None


def ensure_running(wait=120):
    """If Avenue is gone, start it and wait for the REST API."""
    if alive():
        return True
    if pid() is None:
        print("  Avenue is not running - starting it")
        subprocess.Popen([AVENUE_EXE], close_fds=True)
    for _ in range(wait):
        time.sleep(1)
        if alive():
            time.sleep(3)
            return True
    return False


def kill():
    subprocess.call(["powershell", "-NoProfile", "-Command",
                     "Stop-Process -Name Avenue -Force -ErrorAction "
                     "SilentlyContinue"])


# ---- read-back helpers ------------------------------------------------------
def layer_json(n):
    return get("/composition/layers/%d" % n)


def clip_json(layer, column):
    return get("/composition/layers/%d/clips/%d" % (layer, column))


def deck_select(n):
    return post("/composition/decks/%d/select" % n)


def source_params(layer, column):
    c = clip_json(layer, column)
    v = c.get("video") or {}
    return (v.get("sourceparams") or {}), c


def param_value(p):
    """Collapse a REST parameter object to a plain comparable value."""
    if p is None:
        return None
    vt = p.get("valuetype")
    if vt == "ParamChoice":
        return p.get("value")
    return p.get("value")
