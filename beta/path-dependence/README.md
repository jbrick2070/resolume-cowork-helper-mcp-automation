# Path Dependence

*Five ways to make a picture from a rule. Two of them remember.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, drawn by this repository's own Path plugins (five generators, three effects) with stock Resolume generators around them, and no media files. 212 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `Path Dependence.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - Path Dependence.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the `Path*.dll` files from `plugins/path/bin` into `Documents/Resolume Avenue/Extra Effects` and restart Avenue. Without them the BED and BODY layers are empty.

## The five worlds

**1. Field** (noise) - Smooth random numbers, looked up at places other smooth random numbers chose.

Scenes: Magma -> Slate Bed -> Marbled Paper -> Lichen -> Quicksilver -> Wind Sort -> Undertow -> Survey

**2. Cell** (Voronoi and tiling) - One tile, repeated, then disturbed. Every pixel asks which point is nearest.

Scenes: Leaded Glass -> Leaf Vein -> Courtyard -> Loosening Grid -> Wire -> Cobbles -> Ripple Yard -> Shear

**3. Escape** (fractals) - Square it, add c, do it again. The picture is how many times that took.

Scenes: Seahorse -> Coral Lace -> Dendrite -> Verdigris Whee -> Hung Threads -> Cast Iron -> Deep Zoom -> Afterimage

**4. Memory** (reaction-diffusion) - Two chemicals, one rule for every pixel. No frame exists without the one before it.

Scenes: Spores -> Coral -> Labyrinth -> Churn -> Wavefront -> Comet Field -> Brain Coral -> Woodcut

**5. Swarm** (particles) - A quarter of a million walkers. Each follows the trail, and the trail is where they walked.

Scenes: Mycelium -> Current -> Contours -> Honeycomb -> Filament -> Smoulder -> Repousse -> Weather

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires all eight layers at once, composed as one picture.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; the three non-pad layers (AURA, GRAIN, SCOPE) only change with a scene.
* **The crossfader** takes the environment (BED, BODY and AURA) out on the right and LIGHT out on the left. FIGURE, TEXT, GRAIN and SCOPE stay up. Hard right is the figure and its caption on black; centre is everything, at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track Control knobs: depth and release for the low, mid and high anchors, SCOPE depth, and TIME (composition speed 0-2x) on knob 8.

## FFT philosophy

Bass drives the BED through each plugin's Drive and opens the lens. Mids drive the BODY lines and the scope in the corner.

## Where the names come from

Parameter names, ranges and choices were read from Avenue's own REST API (`harvest/`). Shape Shifter 3D is left out because it crashes Avenue on save.
