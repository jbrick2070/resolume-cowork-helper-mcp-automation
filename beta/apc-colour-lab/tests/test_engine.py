import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import pytest

from apc_lab import engine as E
from apc_lab import protocol as P


def test_palette_is_128_and_matches_akai_anchors():
    assert len(E.PALETTE) == 128
    anchors = {0: (0, 0, 0), 3: (255, 255, 255), 5: (255, 0, 0), 9: (255, 84, 0), 13: (255, 255, 0),
               21: (0, 255, 0), 45: (0, 0, 255), 119: (224, 255, 255)}
    for v, rgb in anchors.items():
        assert tuple(E.PALETTE[v]) == rgb


def _velocities(o):
    if isinstance(o, dict):
        for k, v in o.items():
            if k in ("colour", "secondary", "prism") and isinstance(v, int):
                yield v
            else:
                for x in _velocities(v):
                    yield x
    elif isinstance(o, list):
        for x in o:
            if isinstance(x, int):
                yield x
            else:
                for y in _velocities(x):
                    yield y


def test_every_theme_velocity_exists_in_the_palette():
    for key, th in E.THEMES.items():
        for k in ("pairs", "greys"):
            for v in _velocities(th.get(k, [])):
                assert 0 <= v < 128, (key, k, v)
        rest = {k: th[k] for k in th if k in ("playing", "ambient", "touch", "scene")}
        for v in _velocities(rest):
            assert 0 <= v < 128, (key, v)
    assert set(E.THEME_ORDER) == set(E.THEMES)


# ---- the surface emulation ---------------------------------------------------
def test_surface_primary_and_off():
    s = E.Surface()
    s.apply(P.on(1, 5, 21), 0.0)
    assert s.rgb(5, 1.0) == [0, 255, 0]
    s.apply(P.off(1, 5), 1.0)
    assert s.rgb(5, 1.0) == [0, 0, 0]


def test_surface_pulsing_breathes_between_primary_and_secondary():
    s = E.Surface()
    s.apply(P.on(1, 3, 22), 0.0)                                       # dim green primary
    s.apply(P.on(P.mode_to_channel("pulsing", "1/4"), 3, 21), 0.0)     # pulse to bright green
    bpm = 120.0                                                        # 1/4 = one beat = 0.5 s
    assert s.rgb(3, 0.0, bpm) == pytest.approx([0, 89, 0])
    assert s.rgb(3, 0.25, bpm) == pytest.approx([0, 255, 0])           # half a period: fully secondary
    assert s.rgb(3, 0.5, bpm) == pytest.approx([0, 89, 0], abs=1e-6)
    assert s.rgb(3, 0.25, 240.0) == pytest.approx([0, 89, 0], abs=1e-6)   # twice the tempo: one full period


def test_surface_blinking_and_oneshot():
    s = E.Surface()
    s.apply(P.on(1, 0, 5), 0.0)
    s.apply(P.on(P.mode_to_channel("blinking", "1/4"), 0, 3), 0.0)
    assert s.rgb(0, 0.1, 120) == [255, 255, 255] and s.rgb(0, 0.3, 120) == [255, 0, 0]
    o = E.Surface()
    o.apply(P.on(1, 0, 5), 0.0)
    o.apply(P.on(P.mode_to_channel("oneshot", "1/4"), 0, 3), 1.0)
    assert o.rgb(0, 1.2, 120) == [255, 255, 255]                       # the flash
    assert o.rgb(0, 1.6, 120) == [255, 0, 0]                           # back to primary


def test_primary_on_channel_one_cancels_an_animation():
    s = E.Surface()
    s.apply(P.on(1, 0, 5), 0.0)
    s.apply(P.on(P.mode_to_channel("blinking", "1/8"), 0, 3), 0.0)
    s.apply(P.on(1, 0, 5), 0.2)
    assert s.rgb(0, 0.2, 120) == s.rgb(0, 0.7, 120) == [255, 0, 0]


# ---- the router --------------------------------------------------------------
def test_press_is_forwarded_untouched():
    r = E.Router("halloween")
    to_res, _ = r.from_apc(P.on(1, 12, 100), 0.0)
    assert to_res == [P.on(1, 12, 100)]


def test_identity_theme_passes_feedback_through():
    r = E.Router("pack")
    assert r.from_resolume(P.on(1, 8, 21), 0.0) == [P.on(1, 8, 21)]
    assert r.from_resolume(P.on(1, 9, 22), 0.0) == [P.on(1, 9, 22)]


def test_halloween_remaps_playing_and_loaded_green():
    r = E.Router("halloween")
    play = r.from_resolume(P.on(1, 8, 21), 0.0)
    div = E.THEMES["halloween"]["playing"]["div"]
    assert play[0] == P.on(1, 8, 94) and play[1][1] == P.mode_to_channel("pulsing", div)
    assert play[1][3] == 96                                            # breathes to pumpkin
    assert r.from_resolume(P.on(1, 9, 22), 0.0) == [P.on(1, 9, 51)]    # loaded = dim violet


def test_unknown_velocities_pass_through():
    r = E.Router("halloween")
    assert r.from_resolume(P.on(1, 8, 127), 0.0) == [P.on(1, 8, 127)]


def test_diffing_sends_nothing_when_nothing_changed():
    r = E.Router("halloween")
    r.tick(0.0)
    assert r.tick(0.0) == []
    assert E.Router("pack").tick(5.0) == []                            # identity + no ambient: silence


def test_dark_pad_returns_to_ambient_when_resolume_clears_it():
    r = E.Router("christmas")
    r.tick(0.0)
    r.from_resolume(P.on(1, 4, 21), 0.0)
    msgs = r.from_resolume(P.off(1, 4), 0.0)                           # Resolume says: dark now
    assert all(m[2] == 4 for m in msgs)


def test_ripple_is_a_ring_ordered_by_distance():
    r = E.Router("halloween")
    r.tick(0.0)
    touch = E.THEMES["halloween"]["touch"]
    ch = P.mode_to_channel("oneshot", touch["div"])
    _, immediate = r.from_apc(P.on(1, 20, 100), 1.0)                   # pad (4, 2)
    assert immediate == [P.on(ch, 20, 94)]
    got = []
    t = 1.0
    while r.queue and t < 3.0:
        t = round(t + 0.01, 3)
        got += [(t, m) for m in r.tick(t) if m[1] == ch]

    def dist(n):
        c, row = P.pad_col_row(n)
        return max(abs(c - 4), abs(row - 2))
    times = {m[2]: tt for tt, m in got}
    assert len(times) == 39                                            # every other pad, once
    for n, tt in times.items():
        assert tt == pytest.approx(1.0 + dist(n) * touch["step"], abs=0.02)


def test_invert_flips_lit_and_dark_pads():
    r = E.Router("inverse")
    r.from_resolume(P.on(1, 0, 21), 0.0)                               # pad 0 lit
    _, out = r.from_apc(P.on(1, 5, 100), 0.0)
    by_note = {m[2]: m[3] for m in out}
    assert by_note[0] == 1 and by_note[1] == 3                         # lit goes dark, dark goes white


def test_ambient_is_deterministic():
    a, b = E.Router("halloween"), E.Router("halloween")
    assert a.tick(3.3) == b.tick(3.3)
    assert a.tick(3.9) == b.tick(3.9)


def test_every_theme_runs_a_press_and_ten_seconds_without_error():
    for key in E.THEME_ORDER:
        r = E.Router(key)
        for n in (0, 12, 39):
            r.from_resolume(P.on(1, n, 21 if n % 2 else 22), 0.0)
        r.from_apc(P.on(1, 12, 90), 0.5)
        total = 0
        for k in range(0, 1000):
            out = r.tick(k * 0.01)
            total += len(out)
            for m in out:
                assert 1 <= m[1] <= 16 and 0 <= m[2] < 128 and 0 <= m[3] < 128
        assert total > 0 or key == "pack"


def test_hash_is_stable_and_in_range():
    vals = [E.hash01(a, b) for a in range(5) for b in range(5)]
    assert all(0 <= v < 1 for v in vals) and len(set(vals)) == len(vals)
    assert E.hash01(7, 11) == E.hash01(7, 11)


# ---- rings and clock -----------------------------------------------------------
def test_ring_meter_only_sends_changes():
    m = E.RingMeter()
    assert m.set(0, 0.5) == [P.cc(1, 56, 2), P.cc(1, 48, 64)]          # style first, then value
    assert m.set(0, 0.5) == []
    assert m.set(0, 1.0) == [P.cc(1, 48, 127)]
    assert m.set(8, 0.0, "pan") == [P.cc(1, 24, 3), P.cc(1, 16, 0)]


def test_clock_is_24_per_quarter_note():
    assert E.clock_ticks(0.0, 0.5, 120.0) == 24                        # one beat at 120 bpm
    assert E.clock_ticks(0.0, 1.0, 60.0) == 24
    pieces = sum(E.clock_ticks(i / 10.0, (i + 1) / 10.0, 133.0) for i in range(100))
    assert pieces == E.clock_ticks(0.0, 10.0, 133.0)


# ---- the record-sleeve themes -------------------------------------------------
def _dark_grid_router(key):
    """Resolume sends nothing, so every pad is the theme's ambient."""
    r = E.Router(key)
    r.tick(0.0)
    return r


def test_prism_draws_a_beam_a_prism_and_a_spectrum():
    a = E.THEMES["darkside"]["ambient"]
    r = _dark_grid_router("darkside")
    assert r.desired(P.pad_note(0, 2), 0.0)[0] == a["beam"][0]         # the lit beam pad: the light starts at column 0
    assert r.desired(P.pad_note(1, 2), 0.0)[0] == a["beam"][1]         # the rest of the beam, dim
    assert r.desired(P.pad_note(0, 0), 0.0)[0] == 0                    # off the beam: dark
    assert r.desired(P.pad_note(3, 1), 0.0)[0] == a["prism"]           # the prism's flank
    assert r.desired(P.pad_note(3, 0), 0.0)[0] == 0
    for row in range(5):                                               # five rows of spectrum
        assert r.desired(P.pad_note(5, row), 0.0)[0] == a["spectrum"][row][1]


def test_prism_light_walks_the_whole_way_then_rests():
    a = E.THEMES["darkside"]["ambient"]
    r = _dark_grid_router("darkside")
    step = 1.0 / a["rate"]
    lit = []
    for k in range(10):
        t = k * step + step / 2
        lit.append([c for c in range(8) if r.desired(P.pad_note(c, 2), t)[0] in
                    (a["beam"][0], a["spectrum"][2][0])])
    assert lit[:8] == [[c] for c in range(8)]                          # one bright column per step
    assert lit[8] == lit[9] == []                                      # two steps of rest


def test_pulsar_lines_lift_where_a_lump_lands():
    a = E.THEMES["pulsar"]["ambient"]
    bright, base = a["colours"]
    r = _dark_grid_router("pulsar")
    seen_gap = seen_peak = False
    for k in range(40):
        t = (k + 0.5) / a["rate"]
        for c in range(8):
            for row in range(5):
                v = r.desired(P.pad_note(c, row), t)[0]
                assert v in (0, bright, base)
                below = row > 0 and r.desired(P.pad_note(c, row - 1), t)[0] == 0
                if v == bright:
                    assert below                                       # a peak sits above a gap
                    seen_peak = True
                if v == 0:
                    seen_gap = True
    assert seen_gap and seen_peak
    for k in range(40):                                                # the two edge columns never lift
        t = (k + 0.5) / a["rate"]
        assert all(r.desired(P.pad_note(0, row), t)[0] == base for row in range(5))
        assert all(r.desired(P.pad_note(7, row), t)[0] == base for row in range(5))


def test_sparkle_spread_comes_from_the_theme():
    r = E.Router("purplerain")
    r.tick(0.0)
    r.from_apc(P.on(1, 12, 100), 1.0)
    spread = E.THEMES["purplerain"]["touch"]["spread"]
    sparks = [due for due, _, msg in r.queue if not isinstance(msg, int)]
    assert sparks and max(sparks) <= 1.0 + spread + 1e-9
    assert max(sparks) > 1.0 + 0.35              # wider than the default


def test_a_playing_pad_pulses_again_after_a_touch_effect():
    for name, th in E.THEMES.items():
        if "playing" not in th or th["touch"]["kind"] not in ("ripple", "cross", "invert"):
            continue
        r = E.Router(name)
        r.tick(0.0)
        r.from_resolume(P.on(1, 12, 21), 0.1)
        r.tick(0.2)
        want = r.desired(12, 0.2)[1]
        if want is None:
            continue
        r.from_apc(P.on(1, 12, 100), 1.0)
        later = [m for k in range(80) for m in r.tick(1.0 + k * 0.05)]
        pulse = P.on(P.mode_to_channel(want[1], want[2]), 12, want[0])
        assert pulse in later, name
        assert r.sent[12][1] == want, name
        break
    else:
        raise AssertionError("no theme exercises this")


def test_default_tempo_is_the_slowed_one():
    assert P.DEFAULT_BPM == 60.0
    assert E.Router("pack").bpm == P.DEFAULT_BPM
    for th in E.THEMES.values():
        for key in ("playing", "scene", "ambient"):                    # held animations: 1/4 at the fastest
            if key in th and "div" in th[key]:
                assert th[key]["div"] in ("1/4", "1/2"), (th["name"], key)
        if "div" in th.get("touch", {}):                               # one-shot flashes: 1/8 at the fastest
            assert th["touch"]["div"] in ("1/8", "1/4", "1/2"), th["name"]
