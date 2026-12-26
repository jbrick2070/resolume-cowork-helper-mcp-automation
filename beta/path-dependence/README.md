# Path Dependence

*Five ways to make a picture from a rule. Two of them remember.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, drawn by this repository's own Path plugins (five generators, three effects) with stock Resolume generators around them, and no media files. 252 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `Path Dependence.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - Path Dependence.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the `Path*.dll` files into `Documents/Resolume Avenue/Extra Effects` and restart Avenue. They are in `plugins/path/bin` at the top of this repository (from the pack folder: `../../plugins/path/bin`). Without them most of the picture and the ECHO, RELIEF and SORT effects are missing. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.

## The five worlds

**1. Field** (noise) - Smooth random numbers, looked up at places other smooth random numbers chose.

Scenes: Magma -> Slate Bed -> Marbled Paper -> Lichen -> Quicksilver -> Wind Sort -> Undertow -> Survey

**2. Cell** (Voronoi and tiling) - One tile, repeated, then disturbed. Every pixel asks which point is nearest.

Scenes: Leaded Glass -> Leaf Vein -> Courtyard -> Loosening Grid -> Wire -> Cobbles -> Ripple Yard -> Shear

**3. Escape** (fractals) - Square it, add c, do it again. The picture is how many times that took.

Scenes: Seahorse -> Coral Lace -> Dendrite -> Verdigris Wheel -> Hung Threads -> Cast Iron -> Deep Zoom -> Afterimage

**4. Memory** (reaction-diffusion) - Two chemicals, one rule for every pixel. No frame exists without the one before it.

Scenes: Spores -> Coral -> Labyrinth -> Churn -> Wavefront -> Comet Field -> Brain Coral -> Woodcut

**5. Swarm** (particles) - Up to a quarter of a million walkers. Each follows the trail, and the trail is where they walked.

Scenes: Mycelium -> Current -> Contours -> Honeycomb -> Filament -> Smoulder -> Repousse -> Weather

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires seven layers at once, composed as one picture; the SCOPE starts with PLAY or SHIFT and then keeps running.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN only change with a scene.
* **The crossfader:** hard left takes out LIGHT, hard right takes out BED, BODY and AURA. FIGURE, TEXT, GRAIN and SCOPE are on no side and stay up. The centre shows everything at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track knobs: depth and release of ECHO (lows, knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).

## FFT philosophy

Bass drives the BED in almost every scene: the noise twists, the cells light up, the fractals brighten, new spots are sown, the walkers run faster. It also opens the lens and the rings and widens the beam of light. Mids move the thin BODY lines and the small wave at lower right; in Marbled Paper, Loosening Grid and Wire they move the BED too. Nothing is tied to the highs except FRINGE (Device knob 7); AURA listens to the music by itself.

## Where the names come from

The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.
