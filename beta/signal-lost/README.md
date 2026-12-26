# Signal Lost

*Good evening. This is SIGNAL LOST.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, stock Resolume generators, 3D models and schematics drawn by our own plugins. 392 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `Signal Lost - Transmission From Tomorrow.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - Signal Lost.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the `.dll` files and the folders `models` and `pictures` from `plugins/path/bin` at the top of this repository (from the pack folder: `../../plugins/path/bin`) into `Documents/Resolume Avenue/Extra Effects`, and restart Avenue. Without them the 3D models and the schematics are missing; everything else plays. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.

## The five worlds

**1. Sign-On** (radio) - A cathedral radio warming up in a dark room: cold filaments, then the dial lamp, drawings of the receiver and the transmitter, the magic-eye ring that closes with the voices. Tonight's headline comes off the RSS feed and seeds the script; the theme swells; then the picture turns red, the ON AIR lamp swells, and the announcer says the only line every episode shares. Midnight bakelite, dial amber, cream paper, magic-eye green, and red for ON AIR.

Scenes: Warm Up -> Tuning -> Lock -> Tonight's News -> Theme -> Good Evening -> Act One -> Station Break

**2. Writers Room** (pipeline) - The script's birth, node by node: OTR_LedgerScriptWriter takes a premise, characters, a plot and a setting and writes the play; the parser pulls [SFX:] [MUSIC:] [BEAT] [PAUSE] [ACT] out of the text; OTR_LedgerFreezeCascade normalizes it for speech and audits visual coverage; then the ledger locks and the script becomes the source of truth for every later node. The writer node is amber boxes, one inside the next; the hexagons of the freeze cascade and the locked ledger are magic-eye green.

Scenes: Premise -> Characters -> Plot -> Setting -> Cue Markup -> Beat -> Freeze Cascade -> Ledger Locked

**3. The Cast** (voices) - Who speaks, and in what tongue. OTR_CastLock binds a Kokoro voice to each name for the whole episode; the announcer gets the ring, the red and the ON AIR lamp; eight languages are eight bands under one switch; the voice pool is a field of small dots with two big green ones. Dialogue is two sets of lines, green and amber, that rise with the voices. Captions are set in Bahnschrift and mirror the written line. It ends on the credits: written, cast, performed, scored, drawn, cut, on one machine.

Scenes: Cast Lock -> Kokoro -> Announcer -> Eight Languages -> Voice Pool -> Dialogue -> Captions -> Credit Roll

**4. The Graph** (pipeline) - A VJ journey through otr_canonical.json, one node per scene in signal order: ScriptWriter, FreezeCascade, CastLock, Voices, SceneSequencer, Assembler, RenderBatch, MasterAudioMux. Each column is one node as it stands in the workflow: a box with a picture of its job, its inputs on the left, its outputs on the right, and a line of plain words that says what it does. Light runs along its wires with the bass. The last node hands over the finished .mp4.

Scenes: ScriptWriter -> FreezeCascade -> CastLock -> Voices -> SceneSequencer -> Assembler -> RenderBatch -> MasterAudioMux

**5. Shivering Gauge** (wildcard) - The episode itself, drawn as the pack draws everything: a film archivist and an apprentice racing vinegar syndrome through one night in the lab. Storybook-engraving hatching, developing tanks, the reels, and a gauge whose red needle sits past the line and swings with the voices, until its rings shiver on the highs. Safelight amber, acetate haze, first light, and the sign-off: this has been SIGNAL LOST. Good night.

Scenes: Lab After Hours -> Developing Tanks -> The Gauge -> Vinegar -> Reel By Reel -> Shivering -> Dawn -> Sign-Off

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires seven layers at once, composed as one picture; the SCOPE starts with PLAY or SHIFT and then keeps running.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN only change with a scene.
* **The crossfader:** hard left takes out FIGURE and LIGHT, hard right takes out BED, BODY and AURA. TEXT, GRAIN and SCOPE are on no side and stay up. The centre shows everything at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track knobs: depth and release of ECHO (lows, knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).

## Fonts

Four captions use Rockwell: Lock, Act One, Beat and Credit Roll. It comes with Microsoft Office, not with Windows.
If it is missing, Avenue shows another font in its place. Courier New and Bahnschrift come with Windows.

## FFT philosophy

Bass makes things bigger: the backgrounds swell, boxes and rings get thicker, dots grow. Mids move the lines: the sound line near the top, the needle, the magic eye and the voices in Dialogue. In The Graph the bass sends light along the wires. Highs blur the hatching and shake the rings of the gauge in Shivering. Most soft glows on AURA listen to the whole sound; captions and colours never follow the music, and in Beat almost only the sound line moves.

## Where the names come from

The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.
