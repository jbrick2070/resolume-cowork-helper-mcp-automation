#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
audit.py - the offline robustness audit for a composition (.avc) and the APC40 preset it selects.

    python -m resolume_build.audit "packs/signal-lost/Signal Lost - Transmission From Tomorrow.avc" \
        [--preset "packs/signal-lost/APC 40 MK II - Signal Lost.xml"]
    python -m resolume_build.audit --all            # every composition here and in the kit

No Avenue needed: it reads the files. What it checks (FAIL means a performer could be hurt or left
with a dead control; WARN means look at it; INFO is a fact):

  structure   XML parses; unique ids; deck/layer/column counts agree; every cell has a source
  safety      nothing flashes more than three times a second: calm_strobes.py, which holds strobes, Infinite Zoom,
              Tunnelines and music-driven brightness, would leave the file as it is. No strobe fills the frame,
              saturated red never strobes. These flash limits FAIL in every composition; the limits for echo, GPU load
              and effect chains are a WARN in a composition without the standard's eight layers
  fft         every FFT binding points at the audio engine, with sane gain, fall-back and range
  look        clip opacity in 0..1, no NaN, no text smaller than the readable floor
  preset      every shortcut resolves to something that exists in this composition (layer, clip,
              column, effect, dashboard link, FFT anchor), the standard's 13 rules pass, and the
              preset the composition selects exists

Exit code 0 when nothing FAILs.
"""
import argparse
import collections
import glob
import json
import os
import re
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from resolume_build import calm_strobes                  # noqa: E402
from resolume_build import kinetic as K                  # noqa: E402
from resolume_build import library as LIB                # noqa: E402
from resolume_build import preset_patch as PP            # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIDI = PP.MIDI
LAYER_NAMES = ["BED", "BODY", "FIGURE", "LIGHT", "TEXT", "AURA", "GRAIN", "SCOPE"]
DASH_NAMES = ["COLOUR", "TEXTURE", "SPACE", "FRACTURE", "GLOW", "ECHO", "FRINGE", "VOID"]
GLOBAL_PATHS = {
    "/composition/speed", "/composition/master", "/composition/bypassed", "/composition/crossfader/phase",
    "/composition/disconnectall", "/composition/select", "/composition/selectnextdeck", "/composition/selectprevdeck",
    "/composition/connectnextcolumn", "/composition/connectprevcolumn", "/audiodevicemanager/params/fftinputgain",
    "/composition/tempocontroller/tempo", "/composition/tempocontroller/tempotap", "/composition/tempocontroller/resync",
}
# Where the compositions are, seen from TOP: in the kit that is the folder that holds beta/, else the workspace.
TOP = os.path.dirname(PP.BETA) if PP.IN_KIT else ROOT
COMPS = ("compositions/*.avc", "beta/**/*.avc")
if not PP.IN_KIT:
    COMPS = ("packs/*/*.avc", "lexicon/**/Res*.avc", "nisei/**/Res*.avc", "testcard/Res*.avc",
             "earthsearch/output/*.avc") + tuple("react-kit/" + comp for comp in COMPS)
FLASH_CAPS = [" %s %s=" % cap for cap in K.PARAM_CAPS if cap[1] in ("Frequency", "Zoom")]     # the other caps: GPU load and echo
MAX_CLIP_EFFECTS = 5
TEXT_SOURCES = ("Text Block", "Text Animator")


def slug(s):
    return re.sub(r"[^a-z0-9]", "", s.lower())


def fnum(v, default=None):
    try:
        return float(v)
    except (TypeError, ValueError):
        return default


def _by_xml_name(entries, wanted):
    """{slug of any name Avenue writes: library item} for the items the rules in kinetic.py name."""
    out = {}
    for name in wanted:
        item = entries(name)
        for alias in (item.display_name, item.xml_name, item.xml_type):
            out[slug(alias)] = item
    return out


_LIB = LIB.Library()
_RULED = {n for n, _ in list(K.PARAM_CAPS) + list(K.PARAM_FLOORS)} | set(K.STROBE_SOURCES + K.STROBE_EFFECTS + K.HEAVY_EFFECTS)
SOURCES = _by_xml_name(_LIB.source, [n for n in _RULED if n in _LIB.raw["sources"]])
EFFECTS = _by_xml_name(_LIB.effect, [n for n in _RULED if n in _LIB.raw["effects"]])


EFFECT_PARAMS = {}
for _name in _LIB.raw["effects"]:
    try:
        _item = _LIB.effect(_name)
    except KeyError:                          # banned or third-party
        continue
    EFFECT_PARAMS[slug(_item.xml_name)] = {slug(p) for p in _item.params}


def display(xml_name, items):
    item = items.get(slug(xml_name or ""))
    return item.display_name if item else None


def peak(name, params, pname, items):
    """The value furthest from zero that a parameter can reach: as set, or where the music or a knob takes it."""
    spec, el = items[slug(name)].params.get(pname), params.get(pname)
    if el is None:
        return abs(fnum(spec.default, 0.0)) if spec else 0.0
    reach = [fnum(el.get("value"), 0.0)]
    if any(k.tag.startswith("PhaseSource") and k.tag != "PhaseSourceStatic" for k in el):
        sweep = el.find("ValueRange")
        reach += [fnum(sweep.get(end), 0.0) for end in ("min", "max")] if sweep is not None else [spec.max if spec else 1.0]
    return max(map(abs, reach))


def over_caps(where, name, params, items):
    shown = display(name, items)
    if shown == "Grid Cloner":
        copies = peak(name, params, "Columns", items) * peak(name, params, "Rows", items)
        return ["%s %s %.0f copies>%d" % (where, shown, copies, K.MAX_GRID_COPIES)] if copies > K.MAX_GRID_COPIES else []
    reach = {(n, p): peak(name, params, p, items) for n, p in K.PARAM_CAPS if n == shown}
    return ["%s %s %s=%.3g>%.3g" % (where, shown, p, most, K.PARAM_CAPS[n, p]) for (n, p), most in reach.items()
            if most > K.PARAM_CAPS[n, p] + 1e-9]


def is_strobe(name, params, items):
    return (display(name, items) in K.STROBE_SOURCES + K.STROBE_EFFECTS
            and peak(name, params, "Frequency", items) > K.SLOW_LAMP_FREQUENCY)


def strobe_colours(params):
    out = []
    for name, el in params.items():
        if name.startswith("Color") and (el.get("value") or "").isdigit():
            abgr = int(el.get("value"))
            out.append("#%02x%02x%02x" % (abgr & 255, (abgr >> 8) & 255, (abgr >> 16) & 255))
    return out


class Report(object):
    def __init__(self, name):
        self.name = name
        self.rows = []                    # (level, check, detail)
        self.counts = collections.Counter()

    def add(self, level, check, detail=""):
        self.rows.append((level, check, detail))
        self.counts[level] += 1

    def ok(self, check, detail=""):
        self.add("PASS", check, detail)

    def text(self, verbose=False):
        out = ["== %s" % self.name]
        for level, check, detail in self.rows:
            if level == "PASS" and not verbose:
                continue
            out.append("  %-5s %-34s %s" % (level, check, detail))
        out.append("  -> %d pass, %d warn, %d fail" % (self.counts["PASS"], self.counts["WARN"], self.counts["FAIL"]))
        return "\n".join(out)


def params_of(node):
    """{name: element} for the direct parameter children of a Params block."""
    d = {}
    for p in node.findall("Params"):
        for c in p:
            nm = c.get("name")
            if nm:
                d[nm] = c
    return d


def pvalue(el):
    return None if el is None else el.get("value")


def fft_of(el):
    """The FFT binding of a parameter element, as a dict, or None."""
    f = el.find("PhaseSourceFFT")
    if f is None:
        return None
    pp = params_of(f)
    vr = el.find("ValueRange")
    fr = pp.get("FrequencyRange")
    frv = fr.find("ValueRange") if fr is not None else None
    return dict(link=f.get("linkId"), gain=fnum(pvalue(pp.get("Gain"))), fallback=fnum(pvalue(pp.get("Fallback"))),
                band_lo=fnum(frv.get("min")) if frv is not None else None, band_hi=fnum(frv.get("max")) if frv is not None else None,
                lo=fnum(vr.get("min")) if vr is not None else None, hi=fnum(vr.get("max")) if vr is not None else None,
                value=fnum(el.get("value")))


class Clip(object):
    pass


def read_clips(root):
    clips = []
    for deck in root.iter("Deck"):
        di = int(deck.get("deckIndex", "0"))
        for c in deck.iter("Clip"):
            k = Clip()
            k.deck, k.layer, k.col = di, int(c.get("layerIndex", "0")) + 1, int(c.get("columnIndex", "0")) + 1
            cp = params_of(c)
            k.name = pvalue(cp.get("Name")) or ""
            vt = c.find("VideoTrack")
            k.opacity = None
            k.effects = []
            k.src = None
            k.src_params = {}
            if vt is not None:
                vp = params_of(vt)
                k.opacity = fnum(pvalue(vp.get("Opacity")))
                chain = vt.find("RenderPass")
                if chain is not None:
                    for rp in chain.findall("RenderPass"):
                        if rp.get("name") == "Transform":
                            continue
                        k.effects.append(rp)
                ps = vt.find("PrimarySource")
                if ps is not None:
                    gen = ps.find(".//RenderPass")
                    film = ps.find(".//VideoFormatReaderSource")
                    if gen is not None:
                        k.src = gen.get("type") or gen.get("name")
                        k.src_params = params_of(gen)
                    elif film is not None:
                        k.src = "file " + os.path.basename((film.get("fileName") or "").replace("\\", "/"))
            clips.append(k)
    return clips


def effect_params(rp):
    """Parameters of an effect RenderPass, looking one level into the DryWet wrapper."""
    d = dict(params_of(rp))
    inner = rp.find("RenderPass")
    if inner is not None:
        d.update(params_of(inner))
    return d


def effect_name(rp):
    inner = rp.find("RenderPass")
    return (inner.get("type") if inner is not None and inner.get("type") not in (None, "WireEffect")
            else rp.get("name")) or rp.get("name") or ""


def audit_comp(avc, preset=None, quiet_pass=True):
    name = os.path.basename(avc)
    R = Report(name)
    try:
        tree = ET.parse(avc)
    except ET.ParseError as e:
        R.add("FAIL", "xml parses", str(e))
        return R
    root = tree.getroot()
    R.ok("xml parses", "%.1f MB" % (os.path.getsize(avc) / 1048576.0))

    # ---- structure
    ids = [e.get("uniqueId") for e in root.iter() if e.get("uniqueId") and e.tag != "FFGLPlugin"]   # there it is a type
    dup = [i for i, n in collections.Counter(ids).items() if n > 1]
    nd, nl, nc = (int(root.get(a, "0")) for a in ("numDecks", "numLayers", "numColumns"))
    decks = list(root.iter("Deck"))
    layers = [l for l in root.iter("Layer")]
    R.add("PASS" if len(decks) == nd else "FAIL", "deck count", "%d decks (header says %d)" % (len(decks), nd))
    R.add("PASS" if len(layers) == nl else "FAIL", "layer count", "%d layers (header says %d)" % (len(layers), nl))
    clips = read_clips(root)
    want = nd * nl * nc
    R.add("PASS" if len(clips) == want else "WARN", "cells filled", "%d clips of %d cells" % (len(clips), want))
    comp_params = params_of(root)
    lnames = [pvalue(params_of(l).get("Name")) for l in layers]
    instrument = lnames[:8] == LAYER_NAMES
    R.add(("FAIL" if instrument else "WARN") if dup else "PASS", "unique ids",
          ("%d duplicated, e.g. %s" % (len(dup), dup[:3])) if dup else "%d ids" % len(ids))
    nosrc = [c for c in clips if not c.src]
    if instrument:
        R.add("FAIL" if nosrc else "PASS", "every clip has a source",
              ("%d without, e.g. deck %d layer %d col %d" % (len(nosrc), nosrc[0].deck + 1, nosrc[0].layer, nosrc[0].col)) if nosrc else "")
    else:
        R.add("INFO", "empty cells", "%d of %d (a sparse grid is normal outside the instrument)" % (len(nosrc), len(clips)))
    R.add("INFO", "layers", " ".join(str(n) for n in lnames))
    dash = root.find("Params[@name='Dashboard']")
    dnames = [p.get("altName") for p in dash] if dash is not None else []
    if instrument:
        R.add("PASS" if dnames == DASH_NAMES else "WARN", "dashboard names",
              "standard" if dnames == DASH_NAMES else " ".join(map(str, dnames)))
        grain = next((l for l in layers if pvalue(params_of(l).get("Name")) == "GRAIN"), None)
        if grain is not None:
            bl = grain.find("VideoTrack/ChoosableMixer[@name='Blend']/RenderPass")
            if bl is not None and bl.get("name") != "Add":
                R.add("INFO", "GRAIN blend", "%s (newer packs use Add)" % bl.get("name"))
        # Avenue halves both sides of an Alpha crossfader at its centre, and an additive layer above 0.5 fades what is under it.
        xmix = root.find("CrossFader/VideoTrack/ChoosableMixer/RenderPass")
        sided = [l for l in layers if pvalue(params_of(l).get("CrossFaderGroup")) in ("1", "2")]
        halved = bool(sided) and xmix is not None and xmix.get("name") == "Alpha"
        fading = []
        for l in layers[1:]:
            bl = l.find("VideoTrack/ChoosableMixer[@name='Blend']/RenderPass")
            op = l.find("VideoTrack/Params/ParamRange[@name='Opacity']")
            if bl is not None and bl.get("name") in ("Add", "Screen") and op is not None and (fnum(pvalue(op)) or 0) > 0.5:
                fading.append(str(pvalue(params_of(l).get("Name"))))
        R.add("WARN" if halved or fading else "PASS", "full brightness at the crossfader's centre",
              "; ".join(["the Alpha crossfader halves it"] * halved + ["dims what is under it: " + " ".join(fading)] * bool(fading)))
    speed = fnum(pvalue(comp_params.get("Speed")))
    R.add("PASS" if speed is not None and abs(speed - 1.0) < 1e-6 else "WARN", "composition speed at load", str(speed))

    # ---- safety
    with open(avc, encoding="utf-8", newline="") as f:
        text = f.read()
    calm = calm_strobes.patch(text) == text
    R.add("PASS" if calm else "FAIL", "under three flashes a second",
          "" if calm else 'run: python -m resolume_build.calm_strobes "%s"' % avc)
    # The clone and slice limits are about GPU load when eight clips run at once, so on the composition's one rack
    # they are only worth a mention.
    caps, fills, redstrobe, heavy_bad, chain_bad, text_small, rack = [], [], [], [], [], [], []
    for c in clips:
        where = "deck %d L%d C%d %s" % (c.deck + 1, c.layer, c.col, c.name[:18])
        caps += over_caps(where, c.src, c.src_params, SOURCES)
        strobing = is_strobe(c.src, c.src_params, SOURCES)
        colours = strobe_colours(c.src_params) if strobing else []
        live = [rp for rp in c.effects if pvalue(effect_params(rp).get("Bypassed")) != "1"]
        for rp in live:
            ep = effect_params(rp)
            caps += over_caps(where, effect_name(rp), ep, EFFECTS)
            if is_strobe(effect_name(rp), ep, EFFECTS):
                strobing = True
                colours += strobe_colours(ep)
        heavy = [effect_name(rp) for rp in live if display(effect_name(rp), EFFECTS) in K.HEAVY_EFFECTS]
        if len(heavy) > K.MAX_HEAVY_PER_CLIP:
            heavy_bad.append("%s %d heavy effects" % (where, len(heavy)))
        if len(c.effects) > MAX_CLIP_EFFECTS:
            chain_bad.append("%s %d effects" % (where, len(c.effects)))
        if strobing and (1.0 if c.opacity is None else c.opacity) > K.MAX_STROBE_OPACITY + 1e-9:
            fills.append("%s opacity %.2f" % (where, 1.0 if c.opacity is None else c.opacity))
        if any(K.is_saturated_red(x) for x in colours):
            redstrobe.append(where)
        if display(c.src, SOURCES) in TEXT_SOURCES and "Size" in c.src_params:
            sz = fnum(pvalue(c.src_params["Size"]), 1.0)
            if sz < K.PARAM_FLOORS[(display(c.src, SOURCES), "Size")]:
                text_small.append("%s size %.2f" % (where, sz))
    chains = [("layer %s" % (pvalue(params_of(l).get("Name")) or l.get("layerIndex")), l) for l in layers]
    for where, node in chains + [("composition", root)]:
        for rp in node.findall("VideoTrack/RenderPass/RenderPass"):
            en, ep = effect_name(rp), effect_params(rp)
            over = over_caps(where, en, ep, EFFECTS)
            flashes = display(en, EFFECTS) in K.STROBE_EFFECTS + ("Trails",)
            (caps if node is not root or flashes else rack).extend(over)
            if is_strobe(en, ep, EFFECTS) and any(K.is_saturated_red(x) for x in strobe_colours(ep)):
                redstrobe.append(where)
    fast = [line for line in caps + rack if any(cap in line for cap in FLASH_CAPS)]
    caps, rack = ([line for line in lines if line not in fast] for lines in (caps, rack))
    if rack:
        R.add("INFO", "rack above the per-clip GPU caps", "; ".join(rack))
    for label, bad, always in (("strobe and zoom speed", fast, True), ("no strobe fills the frame", fills, True),
                               ("no saturated-red strobe", redstrobe, True), ("cloner / bloom / echo caps", caps, False),
                               ("one heavy effect per clip", heavy_bad, False), ("effect chain length", chain_bad, False),
                               ("text above the readable floor", text_small, False)):
        R.add(("FAIL" if always or instrument else "WARN") if bad else "PASS", label,
              ("%d, e.g. %s" % (len(bad), "; ".join(bad[:3]))) if bad else "")

    # ---- fft
    fft_n, bad_link, bad_gain, bad_fb, bad_band, bad_rng, nan_vals, hot_gain = 0, [], [], [], [], [], [], []
    for el in root.iter("ParamRange"):
        f = fft_of(el)
        if f is None:
            continue
        fft_n += 1
        if not (f["link"] or "").startswith("/audioengine/"):
            bad_link.append(el.get("name"))
        if f["gain"] is not None and not (0.0 <= f["gain"] <= 100.0):
            bad_gain.append("%s gain %s" % (el.get("name"), f["gain"]))
        elif f["gain"] is not None and f["gain"] > 20.0:
            hot_gain.append(el.get("name"))
        if f["fallback"] is not None and not (0.0 <= f["fallback"] <= 3000.0):
            bad_fb.append("%s fallback %s" % (el.get("name"), f["fallback"]))
        if f["band_lo"] is not None and not (0.0 <= f["band_lo"] < f["band_hi"] <= 1.0 + 1e-9):
            bad_band.append("%s band %s..%s" % (el.get("name"), f["band_lo"], f["band_hi"]))
        if f["lo"] is not None and f["hi"] is not None and f["lo"] == f["hi"]:   # floor above ceiling is fine: the louder, the smaller
            bad_rng.append("%s range %s..%s" % (el.get("name"), f["lo"], f["hi"]))
    for el in root.iter("ParamRange"):
        v = el.get("value", "")
        if v.lower() in ("nan", "inf", "-inf"):
            nan_vals.append(el.get("name"))
    R.add("INFO", "fft bindings", "%d%s" % (fft_n, (", %d with gain above 20" % len(hot_gain)) if hot_gain else ""))
    for label, bad in (("fft link is the audio engine", bad_link), ("fft gain 0..100", bad_gain), ("fft fall-back 0..3000", bad_fb),
                       ("fft band inside 0..1", bad_band), ("fft range has a width", bad_rng), ("no NaN values", nan_vals)):
        R.add("FAIL" if bad else "PASS", label, ("%d, e.g. %s" % (len(bad), "; ".join(map(str, bad[:3])))) if bad else "")
    bad_op = [c for c in clips if c.opacity is not None and not (0.0 <= c.opacity <= 1.0)]
    R.add("FAIL" if bad_op else "PASS", "clip opacity 0..1", "%d out of range" % len(bad_op) if bad_op else "")

    # ---- preset
    midi_name = pvalue(comp_params.get("MidiShortcutPreset")) or ""
    pre = preset
    if not pre and midi_name:
        for d in (os.path.dirname(avc), MIDI):
            p = os.path.join(d, midi_name + ".xml")
            if os.path.exists(p):
                pre = p
                break
    beside = glob.glob(os.path.join(os.path.dirname(avc), "APC 40 MK II - *.xml"))
    if beside and midi_name and not preset:
        own = os.path.join(os.path.dirname(avc), midi_name + ".xml") in beside
        R.add("PASS" if own else "FAIL", "selects its own preset", midi_name)
    if midi_name and not pre:
        R.add("WARN", "selected preset exists", "%s is not installed or next to the composition" % midi_name)
    if pre:
        R.add("PASS", "selected preset exists", os.path.basename(pre))
        audit_preset(R, root, pre, nl, nc, nd, clips)
    return R


def effect_slugs(node):
    """{address slug: effect} on the composition's or a layer's own chain."""
    out = {}
    vt = node.find("VideoTrack")
    chain = vt.find("RenderPass") if vt is not None else None
    if chain is not None:
        for rp in chain.findall("RenderPass"):
            out[slug(rp.get("name") or "")] = rp
    return out


def audit_preset(R, root, pre, nl, nc, nd, clips):
    try:
        ptree = ET.parse(pre)
    except ET.ParseError as e:
        R.add("FAIL", "preset parses", str(e))
        return
    sc = list(ptree.getroot().iter("Shortcut"))
    ids = [s.get("uniqueId") for s in sc]
    dup = len(ids) - len(set(ids))
    R.add("FAIL" if dup else "PASS", "preset ids unique", "%d shortcuts%s" % (len(sc), (", %d duplicate ids" % dup) if dup else ""))
    fx = effect_slugs(root)
    layer_fx = {i: effect_slugs(l) for i, l in enumerate(root.iter("Layer"), start=1)}

    def has_param(rp, key, param):    # Avenue leaves parameters at their default out of the file, so ask the library too
        return slug(param) in {slug(k) for k in effect_params(rp)} | EFFECT_PARAMS.get(key, set())
    dead, anchors, scope = [], [], []
    for s in sc:
        pe = s.find("ShortcutPath[@name='InputPath']")
        path = pe.get("path") if pe is not None else ""
        m = re.match(r"/composition/layers/(\d+)(/.*)?$", path)
        if m:
            n = int(m.group(1))
            if not 1 <= n <= nl:
                dead.append(path)
                continue
            mm = re.match(r"/composition/layers/\d+/clips/(\d+)/(?:video/source/(.+)/behaviour/)?", path)
            if mm and not 1 <= int(mm.group(1)) <= nc:
                dead.append(path)
            elif mm and mm.group(2):
                scope.append((path, n, int(mm.group(1)), mm.group(2)))
            em = re.match(r"/composition/layers/\d+/video/effects/([^/]+)/(?:effect/([^/]+)$)?", path)
            if em and (em.group(1) not in layer_fx[n]
                       or em.group(2) and not has_param(layer_fx[n][em.group(1)], em.group(1), em.group(2))):
                dead.append(path)
            continue
        m = re.match(r"/composition/columns/(\d+)/connect$", path)
        if m:
            if not 1 <= int(m.group(1)) <= nc:
                dead.append(path)
            continue
        m = re.match(r"/composition/dashboard/link(\d+)$", path)
        if m:
            if not 1 <= int(m.group(1)) <= 8:
                dead.append(path)
            continue
        m = re.match(r"/composition/video/effects/([^/]+)/(.*)$", path)
        if m:
            if m.group(1) not in fx:
                dead.append(path)
            elif "behaviour/" in m.group(2):
                anchors.append((path, m.group(1), m.group(2)))
            elif m.group(2).startswith("effect/"):
                if not has_param(fx[m.group(1)], m.group(1), m.group(2).split("/")[1]):
                    dead.append(path)
            continue
        if path in GLOBAL_PATHS or path.startswith("/composition/selectedclip/") or path.startswith("/composition/tempocontroller/"):
            continue
        dead.append(path)
    R.add("FAIL" if dead else "PASS", "every shortcut resolves", ("%d dead, e.g. %s" % (len(dead), "; ".join(sorted(set(dead))[:3]))) if dead else "")
    # FFT anchors: the effect parameter the knob trims must carry an FFT binding
    bad_anchor = []
    for path, es, rest in anchors:
        rp = fx[es]
        pm = re.match(r"effect/([^/]+)/behaviour/(gain|fallback)$", rest)
        if not pm:
            continue
        ep = effect_params(rp)
        el = next((v for k, v in ep.items() if slug(k) == pm.group(1)), None)
        if el is None or el.find("PhaseSourceFFT") is None:
            bad_anchor.append(path.replace("/composition/video/effects/", ""))
    R.add("FAIL" if bad_anchor else "PASS", "fft knobs trim a real binding", ("%d, e.g. %s" % (len(bad_anchor), "; ".join(bad_anchor[:3]))) if bad_anchor else "%d anchors" % len(anchors))
    # Knobs that trim a clip's own binding follow the open deck, so the cell must carry it in each deck.
    cells = {(c.deck, c.layer, c.col): c for c in clips}
    unbound = []
    for path, layer, col, param in scope:
        for d in range(nd):
            c = cells.get((d, layer, col))
            # Avenue knows the knob only with the generator's name in front: .../source/sinewave/amplitude
            el = next((v for k, v in c.src_params.items() if "%s/%s" % (slug(c.src or ""), slug(k)) == param), None) if c else None
            if el is None or el.find("PhaseSourceFFT") is None:
                unbound.append("deck %d %s" % (d + 1, path.replace("/composition/", "")))
    if scope:
        R.add("FAIL" if len(unbound) == nd * len(scope) else "WARN" if unbound else "PASS", "clip knobs trim a real binding",
              "%d missing, e.g. %s" % (len(unbound), "; ".join(unbound[:2])) if unbound else "%d anchors" % len(scope))
    # the standard's 13 rules
    res = PP.check(pre, {"decks": nd > 1})
    failed = [l for l, ok in res if not ok]
    R.add("PASS" if not failed else "WARN", "operator standard", "13/13" if not failed else "%d/%d, missing: %s" % (
        len(res) - len(failed), len(res), ", ".join(failed)))


def find_all():
    """Every composition that is kept here or in the kit."""
    out = []
    for comp in COMPS:
        found = sorted(os.path.normpath(p) for p in glob.glob(os.path.join(glob.escape(TOP), comp), recursive=True))
        if not found:
            print("nothing found: %s" % comp)
        out += found
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("avc", nargs="?")
    ap.add_argument("--preset")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--verbose", action="store_true")
    ap.add_argument("--json", help="write the findings as JSON to this path")
    a = ap.parse_args()
    files = find_all() if a.all else [a.avc]
    if not files or files == [None]:
        ap.error("give a composition or --all")
    reports = [audit_comp(f, a.preset if not a.all else None) for f in files]
    for r, f in zip(reports, files):
        if a.all:                         # a composition and its copy in the kit have the same name, so show the path
            r.name = os.path.relpath(f, TOP).replace("\\", "/")
        print(r.text(a.verbose))
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump([dict(name=r.name, rows=r.rows, counts=dict(r.counts)) for r in reports], f, indent=1)
    print()
    print("%5s %5s %5s  %s" % ("pass", "warn", "fail", "composition"))
    for r in reports:
        print("%5d %5d %5d  %s" % (r.counts["PASS"], r.counts["WARN"], r.counts["FAIL"], r.name))
    sys.exit(1 if any(r.counts["FAIL"] for r in reports) else 0)


if __name__ == "__main__":
    main()
