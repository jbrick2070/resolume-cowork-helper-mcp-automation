# Res React Test Card — broadcast signals for the APC40 mkII

> **STATUS: BETA — rig-verified via API on 2026-08-06, the day it was built.**
> Loaded in Avenue 7.27.1, all three decks fired live, WaveWarp motion confirmed on the
> program output. The APC40 hardware itself has not yet been in the loop — LED colours
> and knob feel are designed, not hand-verified.
> Added since and not covered by that test: 110 of the 208 shortcuts, the dark edge of the
> Ident row, and the effects that turn the Carrier row into a moving wall, tunnel or ring
> (photographed in Avenue on 2026-12-25).

The third instrument. v1 ([lexicon](../lexicon/)) wrote sentences, v2
([lexicon-ii](../lexicon-ii/)) fired quotations — this one is **pure signal**. Every pad
is a typographic test pattern. The bottom row **moves on its own**; in the four rows above
it WaveWarp starts flat or almost flat, so the words can be read, and track knob 6 (WARP)
brings it up. Three of the five rows ride the external FFT.

| Row (grid, top→bottom) | Layer | Colour | FFT |
|---|---|---|---|
| **Ident** | 5 (top) | broadcast white | — steady station voice |
| **Pulse** | 4 | tally orange-red | **highs** — snaps |
| **Tone** | 3 | phosphor teal | **mids** — shimmers |
| **Sweep** | 2 | test-card yellow | — steady anchor |
| **Carrier** | 1 (bottom) | translucent slate | **bass** — breathes |

**Three decks, LEFT / RIGHT to surf:** `Test Card` (calibration morning) → `On Air`
(dense, bright, fast) → `Dead Air` (late-night decay: SIGNAL LOST, PLEASE STAND BY,
GOODNIGHT). 120 pads. Pad LED colours match the row's on-screen colour.

100% native Text Block generators — no media, no FFGL, no plugins, ~1 MB.

## Surface (208 shortcuts — every physical control)

Same layout as both Lexicon packs: grid = patterns, track select = fire a column,
scene launch = kill a band, record arm/solo = mute/isolate, faders = band presence,
clip stop 1-5 = comp FX toggles (Hue / RGB / LoRez / Invert / Mirror), clip stop 6 =
blackout, device knobs = FX + per-band glow, track knobs = SIZE · GLOW · BLOOM · HALO ·
THRESH · WARP · RIPPLE · DRIFT. The controls that work the same in every pack are in
[OPERATOR_STANDARD.md](../OPERATOR_STANDARD.md).

## Install

1. `compositions/Res React Test Card.avc` → `Documents\Resolume Avenue\Compositions\`
2. `controllers/APC 40 MK II - TestCard v1.xml` → `Documents\Resolume Avenue\Shortcuts\MIDI\`
3. Start Resolume with the APC40 connected. Preferences > MIDI: enable `APC40 mkII` for
   input **and** output. Then Shortcuts menu > Edit MIDI: choose `APC 40 MK II - TestCard v1`
   in the list of presets if it is not chosen already, and press Escape to leave.
4. Preferences > General: **"Update panels on external triggers"** ON.
5. Feed Avenue audio and the Carrier breathes on bass, Tone on mids, Pulse on highs.
   With no audio everything sits at its sweep floor and stays visible.

Rebuild: edit the `GRID` table in `tools/build_testcard.py`, then run in
`beta/testcard/tools/`:

```
python build_testcard.py
cd ../../tools
python -m resolume_build.type_walls "../testcard/tools/Res React Test Card.avc"
```

The last command makes the Carrier row move and gives the Ident row its dark edge. The new
composition is `beta/testcard/tools/Res React Test Card.avc`; copy it to
`Documents\Resolume Avenue\Compositions\`. `type_walls` needs Pillow, Windows and the font
Arial Bold. The build refuses to write unless the XML parses, IDs are unique and all counts
hold.
