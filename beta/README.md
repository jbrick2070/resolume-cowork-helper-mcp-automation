# Beta

These files are useful experiments, not the verified stable release.

| Composition | Matching controller preset |
|---|---|
| `compositions/Res React Live Gen.avc` | `controllers/APC 40 MK II - React v4.4.xml` |
| `compositions/Res React Orbit Gen.avc` | `controllers/APC 40 MK II - Orbit v1.xml` |
| `lexicon/compositions/Res React Lexicon.avc` | `lexicon/controllers/APC 40 MK II - Lexicon v1.xml` |
| `lexicon-ii/compositions/Res React Lexicon II.avc` | `lexicon-ii/controllers/APC 40 MK II - Lexicon v2.xml` |
| `nisei/compositions/Res React Nisei.avc` | `nisei/controllers/APC 40 MK II - Nisei v1.xml` |
| `testcard/compositions/Res React Test Card.avc` | `testcard/controllers/APC 40 MK II - TestCard v1.xml` |
| `telemetry/compositions/Res React Telemetry.avc` | `telemetry/controllers/APC 40 MK II - Telemetry v1.xml` |
| `earthsearch/compositions/EarthSearch_EP01_Live_Mix.avc` | `earthsearch/controllers/APC 40 MK II - EarthSearch EP01.xml` |

Most of the other packs keep the composition and its preset side by side in their own folder.

**One APC40, every composition.** The TEMPO knob is the global FFT gain, UP and DOWN walk the scenes,
RIGHT and LEFT walk the decks (Lexicon has one deck, so there they walk the scenes), and RECORD and the footswitch
are blackout, in every composition here except the controller twins and EarthSearch EP01. See
[OPERATOR_STANDARD.md](OPERATOR_STANDARD.md). The presets were brought into line on 2026-10-23 from the performer's
own saved presets and are not yet confirmed on the hardware.

Both generative compositions, Live Gen and Orbit Gen, remain useful as references for the FFT prompts,
manifests, and FFGL plugins. Their APC40 controller pairings have not been
accepted as end-to-end verified builds. Use them for experimentation, not as
the stable install path. In 14 of its 195 clips Live Gen uses Geometry Pattern Maker, a Wire patch that does not
come with Resolume. On 25 December 2026 both got new pictures: a palette and backgrounds of its own for each
deck, drawn by `tools/resolume_build/older_comps.py`. Their decks, layers and pad positions are as they were.
Their presets grew, from 93 (Live Gen) and 94 (Orbit Gen) shortcuts to 199 each, so every control is now mapped.
The eight track knobs, the crossfader and SHIFT still change nothing there: nothing is linked to the knobs, and no
layer is on a crossfader side. [OPERATOR_STANDARD.md](OPERATOR_STANDARD.md#what-changed-in-the-older-presets) lists
the changes.

## Packs in one line

These five draw most of their picture with plugins from this repository. Copy the DLL files first, as each README
says. They are 64-bit Windows files; on a Mac only 3Dster and 3Dster FX work (use their installer).

- [`open-house/`](open-house) is **Open House**, a New Year countdown. In the last minute sixty lit windows go dark
  one by one, by the computer's clock; at midnight the whole block opens its shutters.
- [`night-shift/`](night-shift) is **The Night Shift**. A moth drinks from one flower and carries pollen to a second one.
- [`ecdysis/`](ecdysis) is **Ecdysis**. A caterpillar becomes a Painted Lady butterfly.
- [`path-dependence/`](path-dependence) is **Path Dependence**. Noise, tiles, fractals, reaction-diffusion and
  particles, drawn by the [Path plugins](../plugins/path).
- [`3dster-plus-pack/`](3dster-plus-pack) is the **3Dster Plus Pack**. Every shader and every 3D object of the
  [3Dster plugin](../plugins/path/3DSTER.md): 163 shaders, 38 objects, 224 scenes. Every clip shows its own picture.

Eight packs use stock Resolume generators, and this repository's plugins for their 3D models and schematics:
Dead Air, Dew Line, The Library And The Hand, The Manual, The Mixers, Signal Lost, Studio One and The Surface. Copy the
`.dll` files and the folders `models` and `pictures` from [`../plugins/path/bin`](../plugins/path/bin). Without them the
models and schematics are missing and everything else plays. Two of the eight in one line, the others below:

- [`dead-air/`](dead-air) is **Dead Air**. Five rooms where someone is listening to the dark.
- [`dew-line/`](dew-line) is **Dew Line**. A spider builds an early-warning station out of silk.

These two use stock Resolume generators only, with no media files and no plugins:

- [`nisei/`](nisei) is **Res React Nisei**. Testimony, poetry and documents from the Japanese American experience,
  as 120 text pads on three decks.
- [`testcard/`](testcard) is **Res React Test Card**. Broadcast test patterns made of type, 120 pads on three decks.

These two play video files that are not in the repository:

- [`earthsearch/`](earthsearch) is **EarthSearch EP01**, a live mix of two full-length videos of one 1981 radio
  episode. One pad, PULSAR, also needs `ReactPulsar.dll` from [`../plugins/dll`](../plugins/dll).
- [`streamdeck-animated-v3/`](streamdeck-animated-v3) is an animated APC40 for the screen: the V3 twin and Electric
  Zentropa.

Four folders are working material. [`tools/`](tools) has the Python scripts that build, patch and check the
compositions and presets. [`docs/`](docs), [`screenshots/`](screenshots) and [`media/`](media) hold control maps, test
pictures and video frames, most of them from the APC40 twins of July 2026. The other packs are described below.

## Packs in detail

The twelve instrument packs ([the list](OPERATOR_STANDARD.md)) are made for Avenue 7.29. Nine of them need it, because
they use the Spectral generators, which Avenue 7.28 does not have: Signal Lost, Studio One, The Library And The Hand,
The Manual, The Surface, The Mixers, Dead Air, Path Dependence and Ecdysis. The read-back results below (18/18 checks,
0/320 mismatches) are from the first builds of October 2026 on Avenue 7.28.1; the files here have changed since.

`lexicon/` is a self-contained wordplay instrument — 40 pads, 40 words, a
sentence machine built entirely from native Text Block sources. Played on the
rig but **never yet touched by the hardware**; see `lexicon/README.md` for the
first-test checklist.

`lexicon-ii/` is the sequel — "Eighties-ism". Same five-row sentence machine,
but 200 pads across five decks of found broadcast-age text, and LEFT and RIGHT
become a channel dial. **Opened for photographs, never played:** on 2026-10-23
(Avenue 7.28.1) and on 2026-12-25 (7.29) it loaded and all five decks rendered for the
[gallery](../gallery/README.md), but no shortcut, pad or knob has been tested. It is here
for the curious, not for a show; see `lexicon-ii/README.md`.

`telemetry/` is "The Measuring Room" — five fictional instruments (EKG,
seismograph, VU array, polygraph, Geiger counter) that all measure the room's
audio; the FFT is the subject, not the garnish. 200 native-generator pads drawn
in block-element raster typography, one shortcut on each of the **149 physical
controls**, and the operator standard built into its generator (13 of 13).
Opened in Avenue 7.29 and photographed on 25 December 2026; **the rebuilt files have not been played on the hardware**; see
`telemetry/README.md`.

`library-hand/` is **The Library And The Hand**, a procedural pack cut from a
feasibility script about GUSTO, a proposed robot that fetches, flips, mixes and
scratches real vinyl. Five decks: The Plinths (machines that already exist), The
Hand (the proposed scratch head), The Catalog (identity and permission), The
Ledger (budgets and test gates), and SL-1210MKX (the newest Technics deck drawn
as schematics). Its colours follow the script's rule: stylus-cyan is documented,
cue-orange is proposed. It has 320 clips and no media files. It was opened on Avenue 7.28.1 and every clip was read back: 18/18
checks, 0/320 mismatches. See `library-hand/README.md`.

`studio-one/` is **Studio One - War Of The Worlds 1938**, made for the
broadcast's 88th anniversary (30 October 2026). Its five decks are the room
(CBS Studio One, the RCA 44-BX, the foley table), Grovers Mill, The Visitors
(an alternate history in which the invasion is real), New York, and the
Morning After (the panic was printed, not broadcast). It uses a
silver-gelatin palette, and red appears only where a red pencil drew it. It
has 320 clips and no media files. It was opened on
Avenue 7.28.1 and every clip was read back: 18/18 checks, 0/320 mismatches.
The same folder holds a **FILM edition**: the same instrument with a ninth
layer of forty 1080p video loops, one per scene. Those clips (two zip files,
2.4 GB) are not in the repository;
[its README](studio-one/README.md#film-edition) says where to download them.

`signal-lost/` is **Signal Lost - Transmission From Tomorrow**, drawn from the
ComfyUI-OldTimeRadio pipeline: the set signing on, the writers' room, the cast,
a VJ journey through the canonical workflow one node per scene with its real
input and output sockets, and The Shivering Gauge, the episode the pack's README
opens on. It has 320 clips and no media files. It was
opened on Avenue 7.28.1 and every clip was read back: 18/18 checks, 0/320
mismatches.

`the-manual/` is **The Manual - Avenue 7.28.1**: a composition about Resolume
itself. Its five decks are the Basic Vocabulary (Composition, Deck, Layer,
Group, Clip, Column, the render order), the Clips chapter (Trigger Style, Beat
Snap, Clip Target, Resize, Fader Start, Ignore Column Trigger, Auto Pilot,
Transition), Parameter Animation (the cogwheel, Timeline, BPM Sync, External
FFT, Gain and Fall, Envelopes, the Dashboard, Clip Position), the 62 blend
modes grouped as the manual groups them, and this rig's own Preferences. Every
term is the manual's, and the visual grammar is the interface's own: charcoal
panels, blue selection, green playing clips. It has 320 clips and no
media files, and was read back on Avenue 7.28.1: 18/18 checks,
0/320 mismatches.

`the-surface/` is **The Surface - APC40 mkII + MIDI**: the controller every
pack here is played on, drawn as schematics. The grid (notes 0-39, the RGB
velocity palette, the Mode 1 SysEx), the strips (note fixed, channel = track;
CC7, CC14, CC15), the knobs and transport (CC16-23 with LED rings, CC48-55,
Cue Level, the relative tempo encoder, PLAY STOP RECORD, the footswitch), MIDI
itself (DIN-5, 31,250 baud, status bytes, the 2^56 key Resolume files a raw
message under), and a Datavideo SE-500 video mixer as the wildcard, because it
is controlled over the same five-pin wire. The controller's numbers are from the
Akai APC40 Mk2 Communications Protocol v1.2. 320 clips, no media files.

`apc-colour-lab/` is a MIDI router proof of concept for the APC40 mkII. A pad's note-on
velocity picks its colour from a 128-entry palette and its MIDI channel picks an animation
(static, one-shot, pulsing, blinking) that the controller runs by itself, so a router on the
LED path can re-theme any pack's feedback, fill dark pads with an ambient show and answer
every press. It has thirteen themes (Halloween, Christmas, Valentine's, Stars & Stripes,
Dia de Muertos, Synthwave, two black-and-white ones, four record-sleeve ones: a prism,
a plotted pulsar, one blue, one purple; and the packs' own colours), a Python engine with 59
unit tests, a JavaScript port that sends the same messages (see
[what is verified](apc-colour-lab/README.md#what-is-verified-and-what-is-not)), a
one-file interactive demo, `apc40_colour_lab.html`, looping GIFs of every theme in
`docs/media/`, and a tool that turns any picture (an album sleeve, say) into a theme by
mapping its dominant colours to the nearest of the APC's 128 LED colours. Animation rates
default to a slow 60 bpm after a first look at a real controller found the first ones too
fast. The palette and pulsing were watched on a real APC40 mkII; the other animations are
emulated from Akai's protocol document and Ableton's skin and are not yet confirmed.

`the-mixers/` is **The Mixers - V-4, MXPro, MX-1 + JVC**: six decks of hands-on video
hardware drawn as schematics, walked with the APC40 mkII's own LEFT and RIGHT buttons
(previous / next deck). The APC40 mkII as an object; the Edirol V-4 (2002: TAP and BPM SYNC
from MIDI clock, input select on MIDI notes 36-48, no audio at all); the Videonics MXPro
(1997: 501 transitions, a CURRENT and a NEXT row instead of A/B buses); the Videonics MX-1
(1994: the Take-bar, 210 numbered effects, the manual's own nightclub); a JVC deck pairing the
1999 HR-S7600U S-VHS VCR with the RM-G850E, which turned out to be a professional U-matic
edit controller rather than its remote, so the deck says they never met; and a patch bay of
the words they all share. Every caption is sourced in `the-mixers/docs/SOURCES_*.md`.
384 clips, no media files.
