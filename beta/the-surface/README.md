# The Surface

*Note 0 is bottom-left. Channel is track. Centre is everything.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, stock Resolume generators, 3D models and schematics drawn by our own plugins. 334 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `The Surface - APC40 mkII + MIDI.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - The Surface.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the `.dll` files and the folders `models` and `pictures` from `plugins/path/bin` at the top of this repository (from the pack folder: `../../plugins/path/bin`) into `Documents/Resolume Avenue/Extra Effects`, and restart Avenue. Without them the 3D models and the schematics are missing; everything else plays. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.

## The five worlds

**1. The Grid** (hardware) - The 5x8 pad grid: note 0 bottom-left, rows of eight, five rows for five layers, the 128-entry RGB velocity palette, two of the light pairs this pack uses (green 21/22, amber 9/10), the Scene Launch column, and the SysEx that puts the controller into Mode 1. A power cycle forgets Mode 1.

Scenes: Note Zero -> Row Of Eight -> Five Rows -> Velocity Palette -> Green 21 -> Amber 9 -> Scene Launch -> Mode 1

**2. The Strips** (hardware) - Eight track strips, each a copy of the last: the per-track buttons keep one note and change only the MIDI channel. Clip Stop 52 ejects, Select 51 selects, Activator 50 is on-air, Solo 49, Record Arm 48 and Crossfade A/B 66 are the first two effect banks in every pack here. Below them the eight faders on CC7, the master on CC14 and the crossfader on CC15 whose centre is everything. The faders on the screen are drawings: they follow the bass, not your hand.

Scenes: Channel = Track -> Clip Stop 52 -> Select 51 -> Activator 50 -> Rec Arm 48 -> A/B 66 -> Faders CC7 -> Crossfader CC15

**3. Knobs + Transport** (hardware) - The right-hand block and the top row: eight Device knobs with LED rings on CC16-23 (the dashboard links), eight Track knobs on CC48-55 (the live FFT and TIME), Cue Level on CC47 (the relative effects master), the relative Tempo encoder on CC13 (the global FFT gain), PLAY and RECORD on notes 91 and 93, Tap and Metronome (the two reset buttons), Nudge, and the footswitch on CC64 that is a momentary blackout in every pack here. The rings and lines on the screen are drawings: they follow the music, not the knobs.

Scenes: Device CC16-23 -> LED Rings -> Track CC48-55 -> Cue Level CC47 -> Tempo CC13 -> Play + Record -> Tap + Nudge -> Footswitch CC64

**4. The Wire** (protocol) - MIDI itself, from the 1983 spec to the preset of this pack: the DIN-5 with its 5 mA current loop, 31,250 baud and ten bits a byte, the status byte with its high bit set, note on and note off (this pack has no Piano clips, so a pad stays on when you let go), control change with 128 steps, the class-compliant USB that powers the whole surface, and the 2^56 (note) and 2^57 (CC) markers Resolume files a raw message under. Red is the wire; green is a message arriving.

Scenes: DIN-5 -> 31,250 Baud -> Status Byte -> Note On / Off -> Control Change -> USB-B -> Resolume Key -> Monitor

**5. SE-500 Mixer** (wildcard) - The Datavideo SE-500, a four-input analog SD video mixer: BNC composite and S-Video inputs with illuminated select buttons, a main and a sub source bus, the T-bar you pull at your own speed, wipes, picture-in-picture, split screen, colour processing, and - the reason it belongs in this pack - RS-232 on a 9-pin D-sub and MIDI control on a five-pin DIN: the APC40's language on the older wire (the APC itself is USB-only).

Scenes: Four Inputs -> Main / Sub -> T-Bar -> Wipe -> PIP -> Split Screen -> Colour Proc -> MIDI + RS-232

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires seven layers at once, composed as one picture; the SCOPE starts with PLAY or SHIFT and then keeps running.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN only change with a scene.
* **The crossfader:** hard left takes out FIGURE and LIGHT, hard right takes out BED, BODY and AURA. TEXT, GRAIN and SCOPE are on no side and stay up. The centre shows everything at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track knobs: depth and release of ECHO (lows, knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).

## FFT philosophy

Bass pushes almost every background pattern, swells the pads, the rows of buttons and the PIP window, raises the eight fader caps, and moves the crossfader bar, the T-bar, the upright line in Control Change and the amber line in Cue Level. Mids swell most of the single round buttons, open the knob rings, swing the thin lines and the SCOPE line, and slide the Wipe edge. Highs only move a faint texture in the SE-500 deck and split the colours of the SCOPE a little. Captions never react, and colours only if you light DRIFT.

## Where the names come from

The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.
