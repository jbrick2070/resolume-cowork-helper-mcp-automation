# Dead Air

*Five rooms where someone is listening to the dark, and the dark, occasionally, replies.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, stock Resolume generators, 3D models and schematics drawn by our own plugins. 280 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `Dead Air Listening Posts.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - Dead Air.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the `.dll` files and the folders `models` and `pictures` from `plugins/path/bin` at the top of this repository (from the pack folder: `../../plugins/path/bin`) into `Documents/Resolume Avenue/Extra Effects`, and restart Avenue. Without them the 3D models and the schematics are missing; everything else plays. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.

## The five worlds

**1. Hydrogen Line** (space) - The night shift at a listening post, 1967 to 1995 but always three in the morning: a hut, a chart recorder drawing ninety-six feet of paper a day, a P1 phosphor tube, and a sky that is pure hiss at 2.725 kelvin until it is not. The light is blue-grey, chart-paper white and one amber lamp; red comes once, in Wow Signal. The wonder is clerical: a quarter-inch of scruff that repeats every 1.337 seconds, WOW! in a margin, three thousand galaxies developing on a plate; the dread is that the pulse is too regular to be natural. Register: teletype telemetry in OCR A Extended, bottom-left (only WOW! stands in the middle): 1420.405 MHZ, CP 1919+21, LISTENING, NOT SENDING.

Scenes: Dark Run -> Scruff -> Chart Recorder -> CP 1919 -> Wow Signal -> Deep Field -> No Carrier -> Dawn Chorus

**2. Loss Of Signal** (fusion) - Mission Control's voice loop at the moment the spacecraft goes behind the Moon: LOS, forty-five minutes of dead air, and the whistling the Apollo 10 crew heard on the far side and nearly did not report. The room is console grey, P39 phosphor green and one amber tally lamp; it goes black when the carrier is lost. The SCOPE (SHIFT starts it) is a green line across the full width, low in the picture. The dread is that the loop keeps counting into silence and the voice that eventually answers may not be on the roster; the wonder is AOS, the sunrise that comes back on schedule as a soft white light beside the Moon. Period register is 1969 Houston in Consolas: teletype paper, capcom cadence, left-justified.

Scenes: Go For TLI -> The Loop -> LOS In Ten -> Dead Air -> Whistling -> Alarm 1202 -> Acquisition -> Splashdown

**3. The Sitters** (halloween) - A Victorian parlour seance by one candle, run to a strict protocol: lamp down, hands joined, knock once for yes, never break the circle. The light is a single flame, and everything it does not reach is the brown of a daguerreotype; in Class A the whole room turns cold blue, because something answers. The dread is procedural: the table tilts at 11:47, the trumpet lifts, the glass spells L-E-A-V-E, and the wax cylinder plays back COLD, SHE SAYS. COLD. Period register is 1872 Hackney in Baskerville Old Face with a 1971 overdub in Lucida Console: Raudive's Class A voices under the hiss, Ouija letters spaced across the board.

Scenes: Lights Down -> Join Hands -> Knock Once -> The Table -> Moth To Lamp -> Trumpet Lifts -> Class A -> Break Circle

**4. Hour Of Saturn** (halloween) - A grimoire read under Giallo light in a Rome print lab, 1977: the circle drawn in chalk, the planetary hour struck, the lamp swapped for a red gel and then a blue one, the way a corridor in Suspiria or a Hammer crypt is lit from the wrong side. The body of the world is geometry: the number square of Saturn, green squares, hexagons, and rings that swell with the bass; the gels cut, they never crossfade. The dread is formal: the ritual is a recipe and the recipe is working. Period register is the Key of Solomon in Engravers MT and Perpetua Titling MT, with Italian intertitles in Bodoni MT caps tracked wide (PRIMO TEMPO, NON APRIRE, FINE) and a Carpenter pulse, the SCOPE line, underneath.

Scenes: Chalk Circle -> Hour Struck -> First Seal -> Red Gel -> Blue Gel -> Conjuration -> The Lamp Goes -> Licence To Go

**5. German Bight** (wildcard) - The 0048 shipping forecast after Sailing By: a voice reading sea areas into the dark on 198 kHz long wave for people who may or may not be out there. It is the North Sea at night as a wireframe swell under a lighthouse lamp that turns slowly, and a grey that is almost blue, with a faint port red and starboard green at the edges. The wonder is liturgical: Viking, North Utsire, Dogger, Fisher, a low losing its identity, and the gale warnings carry real dread without a single horror cue. Period register is BBC Radio 4 in Gill Sans MT, a Met Office card read in a flat voice, with the green SCOPE line as the bridge barograph.

Scenes: Sailing By -> Gale Warnings -> Viking Utsire -> Dogger Fisher -> German Bight -> Lundy Fastnet -> Rockall Malin -> Fair Isle

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires seven layers at once, composed as one picture; the SCOPE starts with PLAY or SHIFT and then keeps running.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN only change with a scene.
* **The crossfader:** hard left takes out FIGURE and LIGHT, hard right takes out BED, BODY and AURA. TEXT, GRAIN and SCOPE are on no side and stay up. The centre shows everything at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, VOID. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track knobs: depth and release of ECHO (lows, knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).

## Fonts

Most captions use fonts that come with Microsoft Office, not with Windows 11: OCR A Extended (deck 1),
Baskerville Old Face (deck 3), Bodoni MT, Engravers MT and Perpetua Titling MT (deck 4), Gill Sans MT (deck 5).
If one is missing on your computer, Avenue shows another font in its place, and the words may be wider or narrower.
Consolas (deck 2) and Lucida Console (deck 3, the scene Class A) come with Windows.

## FFT philosophy

Bass does most of the work: it zooms the backgrounds, lifts waves and ridges, and makes rings, flames and the heart swell. Mids set the height of the SCOPE line and make lines and fog softer or denser. Highs touch small things: ripples or soft edges of the SCOPE, grain, rain and dust. Captions never follow the music.

## Where the names come from

The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.
