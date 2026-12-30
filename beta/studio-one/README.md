# Studio One

*Everyone forgets. The record doesn't.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, stock Resolume generators, 3D models and schematics drawn by our own plugins. 354 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `Studio One - War Of The Worlds 1938.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - Studio One.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the `.dll` files and the folders `models` and `pictures` from `plugins/path/bin` at the top of this repository (from the pack folder: `../../plugins/path/bin`) into `Documents/Resolume Avenue/Extra Effects`, and restart Avenue. Without them the 3D models and the schematics are missing; everything else plays. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.

## The five worlds

**1. Studio One** (studio) - CBS Studio One, fourth floor, 485 Madison Avenue, 8:00 pm, Sunday 30 October 1938: a windowless, double-height room of microphones, music stands and a foley table that looks like a machine shop. Silver-gelatin newsreel light - charcoal blacks, ivory highlights, soft halation round the practical lamps - and one amber, the glow of the board behind the glass. The RCA 44-BX is the hero object, shown in a labelled drawing; it hears front and back and nothing at its sides. Typed copy in Courier, the network's serif for the opening.

Scenes: 8 PM Air -> Roll It -> Facing Mics -> Foley Table -> Giant Cube -> Orchestra -> The Glass -> Dead Air

**2. Grovers Mill** (account) - The accounts, exactly as the soundtrack gives them: the observatory, the Wilmuth farm, the hum, the cap turning, the feelers in bad light, the heat ray from the mirror, the dead line, forty people. Every scene here is inside a reconstruction, so the optical soundtrack strip, a cream line, runs along the top once PLAY has started it. Night is charcoal-to-grey; the light is car headlights and one beam. The crowd is only a row of dark heads, and Phillips is never shown dead.

Scenes: Observatory -> The Farm -> The Hum -> The Cap -> Emergence -> Heat Ray -> Field Lost -> Forty Dead

**3. The Visitors** (takeover) - The r04 alternate history: the invasion is real, and two visitors with FCC credentials make the broadcasters call it theatre. They never speak, never hurry, never touch first; they knock while holding the keys. A black sedan at the curb, a brass revolving door, a card read with moving lips, a latch, a bare ridged hand on the board, and the red pencil. Red exists only on pencil marks: in The Card and Red Line, and once more in Next Week on the last deck.

Scenes: The Curb -> The Lobby -> The Card -> The Latch -> Gloves Off -> Red Line -> Station Break -> Clock Held

**4. New York** (account) - The second half's accounts: the battery in the Watchung Mountains, the bombers from Langham Field, the dive into the first machine, the roof of Broadcasting Building with smoke over the Hudson, fifty feet away, nineteen machines in Central Park, and the peaceful study. One column is not an account: The Window, the second proof - the avenue outside is wet, lit and untouched. Take the soundtrack strip out there with fader 8.

Scenes: The Battery -> Bombers -> The Dive -> The Roof -> Black Smoke -> The Window -> Nineteen -> Peaceful Study

**5. Morning After** (wildcard) - 9:00 pm and after: the heavy doors burst open on dark uniforms, the switchboard becomes a vast sea of light, flashbulbs at the morning press conference, and the front pages. Then the correction the century took to make: about two percent of the audience was listening, and the panic was printed, not broadcast. It ends on the disc in the rehearsal rack, and next week's script already red-pencilled - the one other place red is allowed.

Scenes: 9 PM Doors -> Switchboard -> Flashbulbs -> Headlines -> Two Percent -> Hooper vs Myth -> The Disc -> Next Week

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires seven layers at once, composed as one picture; the SCOPE starts with PLAY or SHIFT and then keeps running.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN only change with a scene.
* **The crossfader:** hard left takes out FIGURE and LIGHT, hard right takes out BED, BODY and AURA. TEXT, GRAIN and SCOPE are on no side and stay up. The centre shows everything at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track knobs: depth and release of ECHO (lows, knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).

## FILM edition

`Studio One - War Of The Worlds 1938 FILM.avc` + `APC 40 MK II - Studio One FILM.xml`: the same
instrument with a ninth layer, FILM, at the bottom, carrying forty photographic 1080p loop clips
(one per scene, DXV, ping-pong): twenty from Sume's HeyGen Video 1 and twenty from MiniMax H3 run
locally, all from `docs/SUME_CLIP_PROMPTS.md` and `render/`. Built by `add_film_layer.py`; the APC40
layout is unchanged.

**Get it running (Resolume Avenue or Arena 7.29 or newer):**

1. Download the two clip zips (2.4 GB, DXV) from the
   [release](https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/tag/studio-one-film-clips-v1).
2. **Windows, quickest:** extract both into `C:\Resolume Clips\` (each makes a `studio_one` folder)
   and open `Studio One - War Of The Worlds 1938 FILM.avc`. Done.
3. **Any other folder or a Mac:** extract both zips into one folder, then
   `python relink_film.py "<that folder>"` and open the `(relinked).avc` it writes. It reports any
   missing clip. It never writes over an existing `(relinked).avc`: a new run takes the next free name.
4. APC40 mkII: before you start Resolume, copy `APC 40 MK II - Studio One FILM.xml` to
   `Documents/Resolume Avenue/Shortcuts/MIDI` (with Arena: `Resolume Arena`), then pick it in the Shortcuts menu, Edit MIDI.

The clips are not stored in the git repository itself, only on the release page.
The FILM layer is built in the author's workspace; `add_film_layer.py` is kept as a record. To use your own
clips, give them the same names, put them in one folder and run `relink_film.py` on it.

## Fonts

Two fonts come with Microsoft Office, not with Windows: Bodoni MT (8 PM Air, Next Week) and Franklin Gothic Heavy (Headlines).
If they are missing, Avenue shows another font in their place. The other captions use Courier New, which comes with Windows.

## FFT philosophy

Bass makes things bigger: the backgrounds swell, the microphones and clocks move, the heat ray and the doorway get wider. Mids drive the sound line at the top (amber, or cream as the soundtrack strip), the jar lid in Foley Table, the music stands and piano lines in Orchestra, the patch cords in Gloves Off and the pen line in Peaceful Study. Highs do little: they stir faint bars in deck 5 and pull the edges of the sound line apart. Most soft glows on AURA listen to the whole sound; captions and colours never follow the music, and Dead Air hardly moves.

## Where the names come from

The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.
