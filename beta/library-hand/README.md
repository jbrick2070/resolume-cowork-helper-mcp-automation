# The Library And The Hand

*The library has precedents. The hand still needs a test.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, stock Resolume generators, 3D models and schematics drawn by our own plugins. 375 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `The Library And The Hand - GUSTO.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - The Library And The Hand.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the `.dll` files and the folders `models` and `pictures` from `plugins/path/bin` at the top of this repository (from the pack folder: `../../plugins/path/bin`) into `Documents/Resolume Avenue/Extra Effects`, and restart Avenue. Without them the 3D models and the schematics are missing; everything else plays. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.

## The five worlds

**1. The Plinths** (documented) - A long hall of plinths, each holding a machine that already exists: a domed cabinet, a chrome jukebox, an aluminium rail, two industrial arms, a servo on a fader. A soft light swells with the bass. Everything documented is stylus-cyan; the one thing that does not exist yet, the whole machine, is orange. Register: feasibility-study captions in Cascadia Mono, bottom-left.

Scenes: Cold Open -> Six Jobs -> Glenton 150 -> Rocket LP -> Maker Rail -> Juke Bots -> Scripted Shows -> DJ I Robot

**2. The Hand** (proposal) - The pressure is physical and the light swells with the bass. One desk, one lamp, a hobby servo on a fader; then the seven-inch against the twelve-inch, and I = 1/2 m r^2 in orange because it is a model. The proposed hand stands over Deck A. Nothing in this deck has been measured: what is only proposed is cue-orange, and cyan is kept for what builders published and one checked sum, $247.

Scenes: Scratchbot -> Five Hour Clock -> Seven vs Twelve -> Inertia Gap -> Two Separations -> Circle Trap -> Millimetres -> Swing-In Hand

**3. The Catalog** (policy) - The middle zone, where a record waits under a ring light to be told what it is. Tags, cameras, an optional black-and-white marker; then the marker's cells become a grid of switches and the switches become a permission table. An AI assistant asks to scratch a play-only copy and the local controller refuses: REFUSED AT THE CONTROLLER in big white letters, while the hand stays up. Beneath the floor, three layers and one clock; at the front, a mushroom stop.

Scenes: What Record -> NFC Tier -> Camera Tier -> ArUco Tier -> Who May Touch -> Refused -> Three Layers -> Interlocks

**4. The Ledger** (estimate) - What GUSTO must earn, in the order it must spend. A six-rung ladder with precedents on the cyan left and targets on the orange right; a ledger with three totals; a road of gates that have not been run. Then the rings of the cold open come back round a mixer, and the viewer sees what was missing: the test. The last scene is the list of sources on a dark picture.

Scenes: The Ladder -> The Ledger -> Gate 1A -> Gate 1B -> Stage Two -> Stage Three -> Coda -> End Card

**5. SL-1210MKX** (wildcard) - The Technics SL-1210MKX (ADE, October 2026) drawn as schematics: the die-cast platter from above, the under-platter DIP switches, the new +-4 / +-50 % pitch slot, the S-tonearm in a labelled drawing, the slipmat letting the record reverse above a forward platter. Internals not yet published for the MKX are labelled MK7 PLATFORM. Everything the manual documents is cyan; the one orange column is the scratch, because that is the job GUSTO has not yet earned. It ends in the run-out groove with the blemish the whole film's click was built from.

Scenes: 33 1/3 -> DIP Switches -> Pitch Fader -> S-Tonearm -> Slipmat -> 45 -> Reverse -> Lock Groove

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires seven layers at once, composed as one picture; the SCOPE starts with PLAY or SHIFT and then keeps running.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN only change with a scene.
* **The crossfader:** hard left takes out FIGURE and LIGHT, hard right takes out BED, BODY and AURA. TEXT, GRAIN and SCOPE are on no side and stay up. The centre shows everything at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track knobs: depth and release of ECHO (lows, knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).

## FFT philosophy

Bass makes things bigger and thicker (the record's rings, the orange bar in The Ladder, the backgrounds) and throws the outlines of the 3D things outwards. Mids drive the sound line near the top and a few parts: the rings in NFC Tier, the knob in Pitch Fader, the turn of most 3D things. Highs blur thin lines (the clock ticks, the records on edge, the comb slots, the hatching) and make the small dot in Lock Groove grow. Captions and colours never follow the music. LIGHT mostly grows with the bass, but wanders and turns on its own clock.

## Where the names come from

The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.
