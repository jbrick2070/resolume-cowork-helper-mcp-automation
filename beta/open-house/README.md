# Open House

*Sixty windows go dark one by one. Then the whole block throws its shutters open.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, drawn by eight shaders written for this evening, with stock Resolume generators around them and no media files. The idea of the block is Astra's (GPT 6.3), the slow ripple of every second and the warm breath out Neon's (Gemini 4), the clock and the shaders are Claude's. 204 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `Open House - New Year Countdown.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - Open House.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the eight DLL files from `plugins/` into `Documents/Resolume Avenue/Extra Effects` and restart Avenue. Without them the picture is missing.

## The five worlds

**1. Street Level** (Doors to 23:00. The street fills up.) - Cobalt shop fronts and passing headlights. Few windows are lit; more people arrive.

Scenes: Shops -> Duplex -> Terrace -> Courtyard -> Towers -> Hotel -> Station -> Skyline

**2. Upstairs** (23:00 to 23:55. The parties find each other.) - Coral staircases zigzag between the flats. This deck moves the most.

Scenes: Shops -> Duplex -> Terrace -> Courtyard -> Towers -> Hotel -> Station -> Skyline

**3. Lights Out** (23:55 through midnight. Hands off.) - Honey-coloured windows in midnight blue. The clock stands in the middle; at sixty seconds the building takes over.

Scenes: Shops -> Duplex -> Terrace -> Courtyard -> Towers -> Hotel -> Count 10 now -> Count 60 now

**4. Open House** (00:00 to 00:05 and as long as it lasts.) - Every shutter open, gold paper in the air, everybody's arms up.

Scenes: Shops -> Duplex -> Terrace -> Courtyard -> Towers -> Hotel -> Station -> Skyline

**5. Rooftops** (00:05 until the lights come on.) - Mint aerials and violet rooflines drift past. The last guests watch the sky get lighter.

Scenes: Shops -> Duplex -> Terrace -> Courtyard -> Towers -> Hotel -> Station -> Skyline

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires all eight layers at once, composed as one picture.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; the three non-pad layers (AURA, GRAIN, SCOPE) only change with a scene.
* **The crossfader** does nothing in this pack, on purpose: no layer is on a side, so no hand can fade the picture away.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track Control knobs: depth and release for the low, mid and high anchors, SCOPE depth, and TIME (composition speed 0-2x) on knob 8.

## The count

From sixty seconds before midnight every BED clip, in every deck, becomes the same building: exactly as many lit windows as seconds, one shutter per second, a large number between them. At zero the last light goes out, a second later all sixty swing open, and HAPPY NEW YEAR and the year stand in the sky. After four minutes the scene you had comes back. The other layers leave by themselves at sixty and return. Nothing has to be pressed.

* It follows **this computer's clock**. Check that against the DJ or the television before the show.
* If they differ, use deck 3: press **column 8 (Count 60 now)** sixty seconds before their midnight, or **column 7 (Count 10 now)** on their ten.
* To rehearse, press column 8 at any time. Launch another column to end it; column 8 then starts at sixty again. Pressing 8 while it counts changes nothing.
* In the last minute keep BED up and VOID, ECHO and the rack effects down. The crossfader is out of action here, so it cannot take the count away.
* The year is read from the clock. Only two TEXT clips name it: deck 3 column 8 (26 > 27) and deck 4 column 8 (HELLO 27).

## FFT philosophy

Bass moves the guests, the traffic and the curtains. Mids tilt shutters and stretch landings. Highs flex aerials and open rockets. Nothing you hear changes the brightness or the count.

## Where the names come from

Parameter names, ranges and choices were read from Avenue's own REST API (`harvest/`). Shape Shifter 3D is left out because it crashes Avenue on save.
