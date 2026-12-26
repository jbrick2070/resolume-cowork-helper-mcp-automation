# EarthSearch EP01 — two masters, one instrument

> **STATUS: BUILT AND RIG-VERIFIED — 2026-09-04.**
> 45/45 offline checks, 27/27 live checks against Resolume Avenue 7.27.1 with
> the APC40 mkII connected, including `0 ms drift across 905 seconds`.
> Not yet played by hand — see *What still needs a human* below.

The fifth instrument, and the first one that is not a clip launcher.

The four before it fired content: v1 wrote sentences, v2 quotations, v3
broadcast test signals, Nisei archival testimony. This one has **two clips**,
each 27 minutes long, and they never stop. Everything on the surface shapes the
*look* of a film that is already running.

---

## The show

*EarthSearch* is a 1981 BBC radio science-fiction serial: four young people
raised aboard a starship by two computers, ANGEL 1 and ANGEL 2, searching for a
lost Earth. It was heard, never seen.

Two independent AI renders of Episode 1 now exist — same 324 audio windows,
same 121-frame cut grid, entirely different pictures. The instrument runs both
at once and lets a performer dissolve between them over the original untouched
soundtrack.

---

## The problem this solves

A 27-minute source is the opposite of a VJ loop. One stray pad press and you
have restarted the film, in front of an audience, with no way to get the moment
back. Most of the design is about making that impossible rather than unlikely.

| | |
|---|---|
| The 5×8 pad grid | addresses the five **generative overlay** layers only. There is no pad on the surface that can reach a master. |
| Every layer | sets *Ignore Column Trigger*. No column action — from the preset or from a mis-click in Resolume's own UI — can connect, eject or restart anything. Rig-tested. |
| The preset | contains no seek binding, no `connectnextclip`, no column connect, no deck change, and no fader-start. The generator refuses to write one that does. |
| Starting | is one button carrying three clip-connect shortcuts on a single MIDI key. Measured at **0 ms drift across 905 seconds**. |

---

## Eight layers

| # | Layer | Content | Blend |
|---|---|---|---|
| 1 | `MASTER A` | V2 render, full length + audio | Alpha, crossfader bus **A** |
| 2 | `MASTER B` | V3 render, full length | Alpha, crossfader bus **B** |
| 3 | `SIGNAL` | oscilloscope and radiophonic traces | Add |
| 4 | `STARFIELD` | deep space | Screen |
| 5 | `GRID` | wireframe navigation charts | Add |
| 6 | `CAPTION` | system captions | Alpha |
| 7 | `FLARE` | light accents | Screen |
| 8 | `SCOPE` | the live FFT readout | Add |

The crossfader is the A↔B dissolve. Faders 1–2 trim each master's level
independently; 3–7 bring in the overlays; 8 is the scope.

**One pad needs a plugin.** PULSAR, the seventh pad of the top row (`FLARE`), is
drawn by React Pulsar, which comes from this repository, not with Resolume. Copy
[`ReactPulsar.dll`](../../plugins/dll/ReactPulsar.dll) from `plugins/dll` into
`Documents\Resolume Avenue\Extra Effects\` (create the folder if it is missing)
and restart Resolume. Without it that one pad stays empty. The file is for 64-bit
Windows only.

---

## 38 effects, five banks

`COLOUR` · `BROADCAST` · `LIGHT` · `SPACE` · `FRACTURE`, all loading bypassed,
and fourteen of them carrying a **wet ceiling** so the bank knob's full travel
is already a value chosen for a drama. GRAIN is capped at 0.12 because at full
it is television snow, and BROADCAST is the row a hand falls on first.

**BROADCAST is the signature bank**, built on Resolume's **CRT** emulation —
it squeezes the picture into an emulated cathode-ray resolution and lights one
RGB triad per pixel. For a 1981 BBC serial rendered as television, that one
effect does more than any amount of colour grading. Alongside it: **Radar**,
**WarpSpeed**, **Dot Screen**, **Raster**, **Delay RGB**, **Static**, **Noisy**.

Each bank's dry/wet hangs off one composition dashboard link, which is what
lets **one press clean the entire chain** — five banks, five overlay layers and
the scope, all to zero, without touching playback.

---

## Audio reactivity that is actually measured

**This composition listens to its own films, not to the sound input.** It uses
Composition FFT, driven by the programme audio **embedded in the master
itself**. No virtual cable, no second player, no routing — the analysis is
frame-locked to the picture by construction. Music on the audio input does
nothing here.

Bands and gains were measured against this episode's real soundtrack with
`tools/calibrate_fft.ps1`, and the measurements overturned the house recipe
card:

* **3–6 dB is far too quiet for a 1981 mono broadcast.** Every parameter moved
  under 6 % of its range. This source needs around 30 dB.
* **A 0.66–1.00 high band is dead here** — 9 % of range even at 42 dB. Pulled
  down to 0.58–0.82 the same band moves 86 %.
* Resolume's spectrum axis is perceptual, not linear.

Live depth and release per band sit on the Track Control knobs, with the SCOPE
layer as the readout.

---

## Everything on the surface has a job

**169 shortcuts across 149 physical controls. Nothing unmapped.**
See [`docs/APC40_CONTROL_MAP.md`](docs/APC40_CONTROL_MAP.md).

---

## Verified against the running application, not inferred

Resolume's REST API and OSC output were used to settle every uncertain
construct against the live application. That is how three real bugs were
caught that nothing else would have found:

* **`ParamColor`'s uint32 is ABGR, not ARGB.** Every colour in the pack was
  channel-swapped — phosphor green loaded as acid yellow, distress red as blue.
  Nothing looked broken; it just looked like somebody else's show.
* **Bloom's parameter is `amount`, not `brightness`** as an older preset in
  this repo claims. It was renamed between Resolume versions, so the old preset
  is evidence about an old Resolume.
* **The crossfader `Phase` runs −1..1**, so the home of `0` this shipped with
  opened the show on a 50/50 double exposure while every document said pure A.

`reference/` carries all 109 Avenue 7.27.1 video effects with their true XML
type names, uniqueTypeIds and parameters, harvested by adding every one of them
to a real composition through the REST API and parsing the result. Future packs
in this repo should read that file instead of guessing an id.

Two XML shapes were harvested live that this workspace had never written
before: `CrossFaderGroup` and `Ignore Column Trigger`.

---

## Media

Avenue **cannot open `.mkv` at all** (it gates readers by extension) and
**will not decode an MP3 audio stream in any container** — both measured here.
A straight remux produces a clip with no audio track, and Composition FFT then
has nothing to analyse, which fails silently.

The performance copies are `.mov` with the video **stream-copied bit-for-bit**
and the audio decoded to **PCM** — the exact decode of the original, no second
lossy generation. The `.mkv` archive masters and the original `.mp3` are
untouched, and the delivered soundtrack still comes from the untouched original
in Resolve.

The two films are not in this repo, so the composition cannot be played as
downloaded. Paths are in [`docs/BUILD_LOG.md`](docs/BUILD_LOG.md) §3.

---

## Build

```bash
cd tools
python build_earthsearch.py
python gen_preset_earthsearch.py
python make_control_map_doc.py
python validate_earthsearch.py
```

In order: the `.avc`, the MIDI preset, the layout card, the offline checks. The
`.avc` and the preset go into `earthsearch/output/`. The first command stops if it
does not find the films; `python build_earthsearch.py --allow-missing` builds the
composition anyway.

Three jobs on the surface are newer than these scripts: those of the TEMPO knob, Cue
Level and METRONOME
([what changed](../OPERATOR_STANDARD.md#what-changed-in-the-older-presets)). The preset
that the scripts write still has the old jobs. To bring it up to date, copy it over the
one in `controllers/` and run the patch tool of
[OPERATOR_STANDARD.md](../OPERATOR_STANDARD.md#who-follows-it) with
`--only "EarthSearch EP01"`. The old jobs also go into the layout card,
`docs/APC40_CONTROL_MAP.md`, so keep a copy of it first.

Against a running Resolume (Webserver REST on 8080, OSC 7000/7001), still in
`tools`:

```bash
powershell -File verify_on_rig.ps1 -SkipOpen
python harvest_osc_paths.py
```

The first runs the live checks, sync drift included, on the composition that is
open. The second asks Resolume for its OSC addresses.

---

## What still needs a human

* **Nobody has pressed the hardware.** Every path is proven to resolve and the
  preset loads and becomes active, but the buttons have not been played.
* **LED palette indices** are inherited from earlier packs in this repo and
  have not been eyeballed on the APC for *this* preset.
* **No frame-rate measurement** was taken with all 38 effects instantiated
  (bypassed) alongside two 1080p decodes.
* **The CAPTION layer's text** is a starting point, not an editorial decision.
  Editable in Resolume's own text field in two clicks.
* The imagery is AI-assisted interpretation of a radio serial. It is not
  documentation.
