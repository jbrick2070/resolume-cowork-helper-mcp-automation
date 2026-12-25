# Ecdysis

*From fifth-instar caterpillar to migrating Painted Lady (Vanessa cardui) in five biological chapters.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, drawn by eight shaders that Neon (Gemini 4) wrote for this story, with stock Resolume generators around them and no media files. 142 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `Ecdysis - Complete Metamorphosis.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - Ecdysis.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the eight DLL files from `plugins/` into `Documents/Resolume Avenue/Extra Effects` and restart Avenue. Without them most of the picture is missing.

## The five worlds

**1. Instar** (Larval growth, Murray's-law tracheal respiration, and the endocrine ecdysone trigger) - Emerald chlorophyll cuticle, luminous bifurcating respiratory trees, and golden pre-pupal hormone waves.

Scenes: Cuticle Grid -> Spiracle Pore -> Murray Trunk -> Peristalsis -> Host Sap -> Hypoxic Mesh -> JH Decline -> 20E Surge

**2. Histolysis** (Programmed apoptotic trigger waves, autophagy, and enzymatic dissolution of the larval body) - Obsidian-umber tissue cavities, blazing vermilion-amber caspase spiral fronts, and churning nutrient soup.

Scenes: Pupal Seal -> Sarcomere -> Caspase Wave -> Fat Lysis -> Autophagy -> Midgut Melt -> Hemocyte Soup -> Primordial

**3. Imaginal** (Imaginal disc awakening, Gray-Scott Turing morphogen fields, and telescopic appendage eversion) - Deep blastoderm cobalt, sculpted cyan activator-inhibitor labyrinths, and luminous axial crosshairs.

Scenes: Disc Awaken -> Leg Eversion -> Hh Boundary -> Wing Pouch -> Dpp Wg Cross -> Eye Furrow -> Hox Stripes -> Thorax Twin

**4. Scales** (Notch-Delta scale spacing, Distal-less eyespots, WntA bands, and chitin structural iridescence) - Melanin-dark wing membranes tiled with shimmering royal-violet, indigo, and orchid-magenta scalloped scales.

Scenes: Notch Socket -> Scale Row -> Chitin Tooth -> Ridge Grating -> Dll Eyespot -> Ocellus Core -> WntA Bands -> Wing Mosaic

**5. Eclosion** (Hydraulic hemolymph wing-vein inflation, bursicon sclerotization, and polarized-sky migration) - High-altitude twilight cobalt sky, sunlit golden inflating wing veins, and hexagonal optical compasses.

Scenes: Split Case -> Costa Pump -> Vein Unfurl -> Bursicon Tan -> Full Span -> Ommatidia -> Sky E-Vector -> North Flight

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires all eight layers at once, composed as one picture.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; the three non-pad layers (AURA, GRAIN, SCOPE) only change with a scene.
* **The crossfader** takes the environment (BED, BODY and AURA) out on the right and FIGURE and LIGHT out on the left. TEXT, GRAIN and SCOPE stay up. Hard right is the figure and its caption on black; centre is everything, at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track Control knobs: depth and release for the low, mid and high anchors, SCOPE depth, and TIME (composition speed 0-2x) on knob 8.

## FFT philosophy

Music enters exclusively through external FFT bands, never BPM or timelines. Bass (low) drives organic scale, hydraulic pressure, and morphogen growth; mids drive ventilation density, enzymatic waves, and Bragg shimmer; highs drive fine ridge detail, spiracle glints, and polarization sparkle. Around 42% of clips react so quiet layers anchor every scene.

## Where the names come from

Parameter names, ranges and choices were read from Avenue's own REST API (`harvest/`). Shape Shifter 3D is left out because it crashes Avenue on save.
