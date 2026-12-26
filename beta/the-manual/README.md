# The Manual

*Composition > Deck > Group > Layer > Clip. Click the cogwheel.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, stock Resolume generators, 3D models and schematics drawn by our own plugins. 333 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `The Manual - Avenue 7.28.1.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - The Manual.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the `.dll` files and the folders `models` and `pictures` from `plugins/path/bin` at the top of this repository (from the pack folder: `../../plugins/path/bin`) into `Documents/Resolume Avenue/Extra Effects`, and restart Avenue. Without them the 3D models and the schematics are missing; everything else plays. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.

## The five worlds

**1. Vocabulary** (manual) - Basic Vocabulary, one word per scene: composition, deck, layer, group, clip, column, source and effects, render order. The caption names the word and a small drawing stands beside it: the deck's clips with the playing one in green, eight layer strips, a clip's green thumbnail and its name handle, a column lit top to bottom. Moving patterns run behind. Blue marks whatever is selected, green whatever is playing.

Scenes: Composition -> Deck -> Layer -> Group -> Clip -> Column -> Source + FX -> Render Order

**2. The Clip** (manual) - The Clips chapter, one setting per scene: Trigger Style (Normal, Toggle, Piano), Beat Snap (1/4 Bar to 8 Bars), Clip Target (Own, Active, Free Layer), Resize (Fill, Fit, Stretch, Original), Fader Start, Ignore Column Trigger (the SCOPE layer in every pack uses it), Auto Pilot and the Transition (Layer Determined at the clip, Alpha at the layer). Every option name is the manual's.

Scenes: Trigger Style -> Beat Snap -> Clip Target -> Resize -> Fader Start -> Ignore Column -> Auto Pilot -> Transition

**3. Parameters** (manual) - Parameter Animation, the cogwheel's menu: Timeline with in and out points, BPM Sync in beats with Tap, Resync and Nudge, External FFT on this rig's CABLE Output with L M H bands, Gain and Fall, the Envelope's eight curves, the Dashboard's dials with In, Out, Invert and Dial Range, and Clip Position. The dials and curves on the screen are drawings: they follow the music, not the knobs. This is the chapter every pack in this repo is built on.

Scenes: Cogwheel -> Timeline -> BPM Sync -> External FFT -> Gain + Fall -> Envelope -> Dashboard -> Clip Position

**4. Blend Modes** (manual) - Sixty-two blend modes harvested from this rig, grouped as the Blend Modes chapter groups them: General, Darken, Lighten, Contrast, Comparative, Composite and the Transitions, plus the ten '50' modes the harvest lists (the chapter documents only 50 Mask, under Composite). Scenes 1 to 6 show two overlapping discs, A on the left and B on the right; scene 7 shows one disc, scene 8 a ring and a broad bar. The caption names the modes; the picture itself always uses the pack's own: Add on most layers, Screen on FIGURE, Alpha on TEXT, and Overlay or 50 Add on AURA.

Scenes: Alpha -> Add + Screen -> Multiply + Burn -> Overlay -> Difference -> Luma Key -> 50 Mask -> Transitions

**5. This Rig** (wildcard) - The Nerds chapter as it was set on the computer this pack was made on: Audio input CABLE Output for the External FFT, the APC40 mkII as MIDI in and out so the pads light, the REST API on 8080 that read every clip of every pack back, OSC on 7000 and 7001, DMA Textures on Autodetect (the manual recommends Force ON), the Defaults (Add, Timeline, Loop), the harvest - what was read out of Avenue 7.28.1.26535: 22 sources, 115 effects, 1,094 parameters and 62 blend modes - and Shortcut mode, where the interface turns blue. Your own settings can differ.

Scenes: Audio In -> MIDI -> Webserver -> OSC -> Video -> Defaults -> The Harvest -> Shortcut Mode

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires seven layers at once, composed as one picture; the SCOPE starts with PLAY or SHIFT and then keeps running.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN only change with a scene.
* **The crossfader:** hard left takes out FIGURE and LIGHT, hard right takes out BED, BODY and AURA. TEXT, GRAIN and SCOPE are on no side and stay up. The centre shows everything at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track knobs: depth and release of ECHO (lows, knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).

## FFT philosophy

Bass pushes almost every background pattern, swells the clip boxes, the pads, disc A and the single curves in decks 2 and 3, and moves the blue line in Fader Start and the broad bar in Transitions. Mids run most of the thin upright lines, raise the jagged line in Audio In, open the dials, and swell disc B and the SCOPE line. Highs do little: a faint texture in some scenes and a small colour split on the SCOPE. Captions never react, and colours only if you light DRIFT.

## Where the names come from

The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.
