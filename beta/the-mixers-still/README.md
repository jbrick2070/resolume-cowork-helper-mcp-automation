# The Mixers

*Three mixers, a VCR, an edit controller and the APC40. LEFT and RIGHT walk between them.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 384 clips, stock Resolume generators, 3D models and schematics drawn by our own plugins. 259 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `The Mixers - V-4, MXPro, MX-1 + JVC.avc` | the composition: 6 decks x 8 layers x 8 scenes |
| `APC 40 MK II - The Mixers.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the six worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the `.dll` files and the folders `models` and `pictures` from `plugins/path/bin` at the top of this repository (from the pack folder: `../../plugins/path/bin`) into `Documents/Resolume Avenue/Extra Effects`, and restart Avenue. Without them the 3D models and the schematics are missing; everything else plays. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.

## The six worlds

**1. APC40 mkII** (the controller) - The controller as an object before it is a protocol: the 424 x 254 x 46 mm chassis, 40 RGB pads with note 0 bottom-left, nine 45 mm faders, sixteen knobs with LED rings, the crossfader, the USB-B socket that also powers it, the three modes set by SysEx, and the two buttons this pack is walked with: LEFT and RIGHT, previous and next deck.

Scenes: The Object -> 40 Pads -> 9 Faders -> 16 Knobs -> Crossfader -> USB-B -> Three Modes -> On The Desk

**2. Edirol V-4** (beat sync) - Roland's 2002 four-channel mixer that VJs carried for a decade: four composite inputs, two frame synchronizers, an A and a B bus, a T-bar of over 100 steps, more than 200 wipes, eight effects, a TAP button and BPM SYNC that cut on the beat from MIDI clock, input select on MIDI notes, and no audio at all.

Scenes: The Box -> Four Inputs -> A / B Buses -> T-Bar -> Effects -> BPM Sync -> MIDI -> Output Fade

**3. Videonics MXPro** (the keypad) - The 1997 upgrade to the MX-1, built in Campbell, California: four inputs with audio, a CURRENT row and a NEXT row instead of A/B buses, 501 transitions in five categories including hearts, stars and keyholes, a keypad to type them by number, PLAY instead of the slack T-bar, input effects, a 16-image multi-PIP placed by joystick, and LEARN scripts of 250 steps.

Scenes: The Box -> Current / Next -> 501 -> Shapes -> Keypad + Play -> Input F/X -> Multi-PIP -> Learn

**4. Videonics MX-1** (the original) - The 1994 four-input mixer from Campbell, California that put a frame synchronizer, dual TBC, 210 numbered effects and a Take-bar on a desk for about a thousand dollars; the manual's own example is a nightclub, a music video on one input and a camera on the dance floor on the other.

Scenes: The Original -> Take-Bar -> Numbered -> Quad Preview -> Film Look -> Chroma Key -> Freeze -> The Club

**5. JVC S-VHS + Edit** (the tape) - Two JVC machines that never worked together: the 1999 HR-S7600U S-VHS deck, with its jog dial and shuttle ring on the front panel, DA-4 heads, digital TBC with 3-DNR and S-VHS ET; and the RM-G850E, a wired professional edit controller with a player dial, a recorder dial and a red PERFORM key, built to drive JVC's U-matic editing decks.

Scenes: The Deck -> Jog -> Shuttle -> Heads -> TBC + 3-DNR -> S-VHS ET -> RM-G850E -> Perform

**6. Patch Bay** (how they talk) - The deck that joins the others: a mixer's four inputs beside Resolume's eight layers, the T-bar beside the crossfader, a composite picture on its tube, and the four verbs every box here shares: dissolve, wipe, key, freeze.

Scenes: Four Into Eight -> T-Bar / Crossfader -> Composite / USB -> Dissolve -> Wipe -> Key -> Freeze -> The Shared Words

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the six deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires seven layers at once, composed as one picture; the SCOPE starts with PLAY or SHIFT and then keeps running.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN only change with a scene.
* **The crossfader:** hard left takes out FIGURE and LIGHT, hard right takes out BED, BODY and AURA. TEXT, GRAIN and SCOPE are on no side and stay up. The centre shows everything at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track knobs: depth and release of ECHO (lows, knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).

## Two editions

This is the quiet edition of The Mixers: the same decks, scenes, captions and controls on a plain black background, without the moving patterns. Its composition and its APC40 preset have the same file names as those of The Mixers, so copying one edition over the other replaces it.

The facts in the captions of decks 2 to 5 are listed with their links in the `docs` folder of The Mixers (`SOURCES_V-4.md`, `SOURCES_MXPRO.md`, `SOURCES_MX-1.md`, `SOURCES_JVC.md`).

## FFT philosophy

Bass swells the pads, buttons, discs and small pictures, moves the amber bars, the nine fader caps and the 3D things. Mids open the big dials, swell the red PERFORM disc, move the amber line in Shuttle and the Wipe edge, and swing the SCOPE line; highs only blur the loose tape lines in TBC + 3-DNR. The black background never moves, and the faint glow (AURA) follows the music by itself. Captions never react, and colours only if you light DRIFT.

## Where the names come from

The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.
