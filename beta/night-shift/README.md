# The Night Shift

*A moth drinks from one flower. Another makes seeds.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, drawn by seven shaders that Astra (GPT 6.3) wrote for this story, with stock Resolume generators around them and no media files. 132 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `The Night Shift.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - The Night Shift.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the seven DLL files from `plugins/` into `Documents/Resolume Avenue/Extra Effects` and restart Avenue. Without them most of the picture is missing. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.

## The five worlds

**1. Vespers** (At dusk a Datura flower opens.) - Moonlit botanical plates against a backlit leaf. Alternate the side section with the view down the throat.

Scenes: Twisted bud -> Neighbours -> Pleats -> Flaring lip -> Visitor view -> Down the tube -> Anthers -> After sunset

**2. Downwind** (Air carries a broken trail to a moth.) - False colour in moving air. Follow one concentration band until it reaches the two feelers.

Scenes: Emission -> Two banks -> Meander -> Roll up -> Intermittent -> Contact -> Sensilla -> Signal

**3. The Visitor** (A hawkmoth turns upwind and takes pollen to a second flower.) - Slow motion in warm light from the spotted back to the tip of the proboscis.

Scenes: Casting -> Upwind -> Uncoil -> Hover -> Drink -> Pickup -> Departure -> Second bloom

**4. Two Fusions** (One pollen tube delivers two sperm.) - A longitudinal cut through the recipient flower. Pink records the path and moving cream marks living contents.

Scenes: Stigma -> Hydration -> Germination -> Style -> Passengers -> Guidance -> Delivery -> Double fusion

**5. Thorn Apple** (The ovary becomes a dry capsule that releases seeds.) - Field cuts in olive and straw. Turn the fruit on end and peel back four valves.

Scenes: After bloom -> Fruit set -> Cross section -> Long section -> Ripening -> Seams -> Four valves -> Seed rain

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires seven layers at once, composed as one picture; the SCOPE starts with PLAY or SHIFT and then keeps running.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN only change with a scene.
* **The crossfader:** hard left takes out FIGURE and LIGHT, hard right takes out BED, BODY and AURA. TEXT, GRAIN and SCOPE are on no side and stay up. The centre shows everything at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track knobs: depth and release of ECHO (lows, knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).

## FFT philosophy

Bass moves decks 1, 3 and 5: it opens the flowers a little, widens the wingbeat and spreads the split fruit. Mids feed the scent in deck 2, make the pollen tubes in deck 4 grow faster and move the small wave at upper right. Highs brighten the LIGHT layer in eight scenes. BED, captions, AURA and GRAIN do not follow the music.

## Where the names come from

The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.
