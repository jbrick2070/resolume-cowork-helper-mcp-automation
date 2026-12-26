# Ecdysis

*From fifth-instar caterpillar to migrating Painted Lady (Vanessa cardui) in five biological chapters.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, drawn by eight shaders that Neon (Gemini 4) wrote for this story, with stock Resolume generators around them and no media files. 195 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `Ecdysis - Complete Metamorphosis.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - Ecdysis.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the eight DLL files from `plugins/` into `Documents/Resolume Avenue/Extra Effects` and restart Avenue. Without them most of the picture is missing. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.

## The five worlds

**1. Instar** (Larval growth, Murray's-law tracheal respiration, and the endocrine ecdysone trigger) - Emerald chlorophyll cuticle, luminous bifurcating respiratory trees, and golden pre-pupal hormone waves.

Scenes: Cuticle Grid -> Spiracle Pore -> Murray Trunk -> Peristalsis -> Host Sap -> Hypoxic Mesh -> JH Decline -> 20E Surge

**2. Histolysis** (Programmed apoptotic trigger waves, autophagy, and enzymatic dissolution of the larval body) - Dark umber gaps between glowing orange muscle bands and cells, pale amber caspase fronts that curl through them, and churning nutrient soup.

Scenes: Pupal Seal -> Sarcomere -> Caspase Wave -> Fat Lysis -> Autophagy -> Midgut Melt -> Hemocyte Soup -> Primordial

**3. Imaginal** (Imaginal disc awakening, Gray-Scott Turing morphogen fields, and telescopic appendage eversion) - Deep blastoderm cobalt, sculpted cyan activator-inhibitor labyrinths, and luminous axial crosshairs.

Scenes: Disc Awaken -> Leg Eversion -> Hh Boundary -> Wing Pouch -> Dpp Wg Cross -> Eye Furrow -> Hox Stripes -> Thorax Twin

**4. Scales** (Notch-Delta scale spacing, Distal-less eyespots, WntA bands, and chitin structural iridescence) - Melanin-dark wing membranes tiled with shimmering royal-violet, indigo, and orchid-magenta scalloped scales.

Scenes: Notch Socket -> Scale Row -> Chitin Tooth -> Ridge Grating -> Dll Eyespot -> Ocellus Core -> WntA Bands -> Wing Mosaic

**5. Eclosion** (Hydraulic hemolymph wing-vein inflation, bursicon sclerotization, and polarized-sky migration) - High-altitude twilight cobalt sky, a crumpled wing with golden veins that opens scene by scene, and an insect eye made of hexagons.

Scenes: Split Case -> Costa Pump -> Vein Unfurl -> Bursicon Tan -> Full Span -> Ommatidia -> Sky E-Vector -> North Flight

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires seven layers at once, composed as one picture; the SCOPE starts with PLAY or SHIFT and then keeps running.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN only change with a scene.
* **The crossfader:** hard left takes out FIGURE and LIGHT, hard right takes out BED, BODY and AURA. TEXT, GRAIN and SCOPE are on no side and stay up. The centre shows everything at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track knobs: depth and release of ECHO (lows, knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).

## Fonts

Three decks use caption fonts that do not come with Windows 11: **Barlow Condensed** (deck 2, Histolysis), **Montserrat** (deck 4, Scales) and **Zilla Slab** (deck 5, Eclosion), each in Bold.
All three are free from Google Fonts. Install them before you open the composition: without them Avenue shows these captions in another letter.

## FFT philosophy

Bass lights up the heart tube and the eyespots and moves the wings of the big butterfly (deck 5, scene 8). Mids open the breathing valves and the single wing (deck 5, scene 3) and brighten the fine scale carpet. The breathing tubes, the orange fronts of deck 2, the growing pattern of deck 3 and the light in the wing veins follow bass in some scenes, mids in others, and in some neither; highs work in fewer clips, such as the giant scales and the thin lines. Most LIGHT clips are Avenue's own Spectral sources and listen by themselves; captions, AURA and GRAIN do not follow the music.

## Where the names come from

The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.
