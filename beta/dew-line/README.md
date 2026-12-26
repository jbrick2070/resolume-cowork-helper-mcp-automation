# Dew Line

*A spider builds an early-warning station out of silk, takes her own scaffold down before dawn, and casts her shadow on every star the net catches.*

A live instrument for **Resolume Avenue 7.29** and an **Akai APC40 mkII**: 320 clips, stock Resolume generators, 3D models and schematics drawn by our own plugins. 285 parameters follow the music through Resolume's external FFT.

| | |
|---|---|
| `Dew Line - The Spinningwork.avc` | the composition: 5 decks x 8 layers x 8 scenes |
| `APC 40 MK II - Dew Line.xml` | the APC40 mkII preset - every control has a job |
| `docs/RUN_SHEET.md` | plug in, set the audio input, press PLAY |
| `docs/CONTROL_MAP.md` | every button, pad, knob and fader |
| `docs/DECKS.md` | the five worlds, scene by scene |
| `BUILD_REPORT.txt` | what the builder repaired, if anything |

**Install first:** copy the `.dll` files and the folders `models` and `pictures` from `plugins/path/bin` at the top of this repository (from the pack folder: `../../plugins/path/bin`) into `Documents/Resolume Avenue/Extra Effects`, and restart Avenue. Without them the 3D models and the schematics are missing; everything else plays. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.

## The five worlds

**1. Orb Plate 1889** (the web as geometry) - An orb web built from nothing between two hedge stems before sunrise, drawn the way Henry McCook engraved it in 1889 and labelled the way a 1962 drawing office would label it: bone thread and ochre on slate, with a typed field note bottom-left. The light is the grey half-hour before the sun finds the dew. The wonder is procedural: one animal, one line, forty minutes, a structure whose scaffold she eats as she lays the capture spiral and whose finished work she eats at dawn so the protein can be spun again. Register: Victorian plate engraving and drafting-office notes.

Scenes: Bridge Line -> Y Frame -> Thirty Radii -> The Hub -> Dry Spiral -> Capture Spiral -> Dew Load -> Eaten at Dawn

**2. Sit and Wait** (the hunt, read by vibration) - A funnel web in long grass at three in the morning, seen from inside the funnel: the silk sheet is a drumskin and the spider is downstairs in the retreat, reading it through slits in her legs. A sodium streetlamp is the only light from above; she waits until something lands, and then bearing, amplitude, decision, rush. The dread is that stillness is the trap and she can wait twelve days; the wonder is that she tells wind from rain from prey by frequency alone. Register: 1970s nocturnal field biology, with the SCOPE as the seismograph pen, a thick pale line along the bottom.

Scenes: Funnel Mouth -> Twelve Days -> First Tremor -> Triangulate -> Pluck the Line -> The Rush -> Swathe -> The Husk

**3. Arachne's Loom** (the weavers' myth) - Two weavers who became the stories they told, shown at closing time in a museum: Arachne, Idmon's daughter of Lydia, who wove the gods' crimes without a flaw and was struck with the shuttle, hanged, and told to live; and Kwaku Ananse, who paid the sky god Nyame four captures for every story in the world and keeps them in his web. The light is gallery halogen on bronze and gilt thread on wine-dark warp, with the title card of a BBC Schools 'Myth and Legend' broadcast on 16mm. The dread is the verdict, with one slow red pulse behind it; the wonder is Ananse's web of gilt rings with a slow beam of light across it. Everything is weave: chequers are warp and weft, rings and hexagons are the tapestry, the tall oval is the woman and the eight discs are the spider she becomes, and the tab switch into this deck is a change of century.

Scenes: Warp and Weft -> Gods' Crimes -> Shuttle Thrown -> The Verdict -> Hang Forever -> Nyame's Price -> Story Nodes -> Ananse Web

**4. Goose Summer** (the nursery and the ballooning) - Inside the egg sac is the quietest room in the world: three hundred eggs in wound silk, lit through from outside like a lamp through linen, with the mother on the outside not eating and not leaving, and in some species the first meal. Then the moult, where a spider leaves an exact ghost of herself and walks out soft; then the spiderlings on tiptoe at the top of a fence post, abdomens to the wind, throwing a line into the sky's electric field and letting go. Darwin found the Beagle's rigging coated in their silk sixty miles from land, and Middle English called the stuff gossamer, goose summer. The light is amber at first and pale blue-grey later, 16mm natural history circa 1979, microscope-close and heavy with grain; the register is a naturalist's tenderness in lower case, and this is the deck you switch to when the room needs to breathe.

Scenes: Egg Sac -> Three Hundred -> The Gift -> Moult -> Ecdysis -> Tiptoe -> Balloon -> Beagle Rigging

**5. Dew Line Station** (silk as signal) - A Cold War early-warning radar station whose range rings look like an orb web: the DEW Line of 1957 and dew on a web at dawn are the same picture, a net strung across the dark that catches light so you can see what is coming. The dome is a telescope too, and every telescope already contains a spider: the four vanes that hold the secondary mirror cast a cross on every bright star, and surveyors once strung their reticles with a single strand of silk. Louise Bourgeois' Maman stands over the dance floor, nine metres of steel seen from underneath with marble eggs held in the sac; Arabella spun in Skylab in 1973; CP1919 ticks every 1.337 seconds and was not a signal, it was a clock. The light is P7 phosphor, signal white and tape-reel amber on blue-black, 1981 regional continuity with no warmth at all, and the deck ends in a legitimate black, a test card, and a stop.

Scenes: Carrier -> Sweep -> Silk Crosshair -> Maman -> Eight O'Clock -> Net of Light -> Blackout -> Sign Off

## How it plays

* **Decks are worlds.** LEFT / RIGHT walk the five deck tabs.
* **Columns are scenes.** Scene Launch 1-5 fire scenes 1-5; UP / DOWN walk all eight. A scene fires seven layers at once, composed as one picture; the SCOPE starts with PLAY or SHIFT and then keeps running.
* **Pads are the five playable layers.** Bottom row = BED, then BODY, FIGURE, LIGHT, TEXT. Mix any pad with any other; AURA and GRAIN only change with a scene.
* **The crossfader:** hard left takes out FIGURE and LIGHT, hard right takes out BED, BODY and AURA. TEXT, GRAIN and SCOPE are on no side and stay up. The centre shows everything at full brightness.
* **The rack** is 30 effects in four banks on the button rows (RECORD ARM, CROSSFADE A/B, the DEVICE row, and PAN/SENDS/USER/NUDGE/SESSION REC), each bank's wetness on Device knobs 1-4, plus four always-armed macros on knobs 5-8: GLOW, ECHO, FRINGE, SILK. BANK LOCK is CLEAN - every link to zero.
* **FFT** lives on the Track knobs: depth and release of ECHO (lows, knobs 1-2), GLOW (mids, 3-4) and FRINGE (highs, 5-6), and the depth of the SCOPE (7). Knob 8 is TIME, the composition speed (0-2x).

## Fonts

Many captions use fonts that come with Microsoft Office, not with Windows 11: OCR A Extended (deck 2 and the scene
Capture Spiral), Perpetua Titling MT (deck 3, scenes 1 to 5), Gill Sans MT (deck 3, scenes 6 to 8, and deck 5).
If one is missing on your computer, Avenue shows another font in its place, and the words may be wider or narrower.
Consolas (deck 1) and Georgia (deck 4) come with Windows.

## FFT philosophy

Bass does the heavy work: it zooms the backgrounds, lifts the waves, and makes rings and webs swell. Mids set the height of the SCOPE line and the speed of spirals and drifting dots. Highs touch fine things: the ripples of the SCOPE, soft thread edges, dew and rough outlines. Captions, colours and the tint over the picture (AURA) never follow the music, and the lamps pulse in their own time.

## Where the names come from

The names, ranges and choices of Avenue's own sources and effects were read from the REST API of Avenue 7.29; the lists are in `beta/tools/harvest/`. Shape Shifter 3D is left out because it crashed Avenue 7.28.1 on save.
