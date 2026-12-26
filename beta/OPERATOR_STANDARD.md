# One APC40 mkII, every composition

If you play more than one composition from this kit, the controls below do the same thing in all of them, except
where the table names a group. Learn them once.

Two kinds of composition are exempt on purpose: the controller twins and simulators (Visual QA,
Visual Twin, Electric Zentropa and its AUTOTEST), which show the hardware button for button, and the
one-off live show EarthSearch EP01, whose arrow buttons are effect toggles.

This page uses two group names:

- **Instrument packs** have eight layers. BED, BODY, FIGURE, LIGHT and TEXT are on the pads; AURA and GRAIN change
  with the scene. SCOPE does not: PLAY or SHIFT starts it, and it keeps running. The instrument packs are Signal Lost,
  Studio One, The Library And The Hand, The Manual, The Surface, The Mixers, Dead Air, Dew Line, Path Dependence,
  Ecdysis, The Night Shift and Open House.
- **Older packs** are the React family: Res React Live Gen, Orbit Gen, Lexicon, Lexicon II, Nisei, Test Card
  and Telemetry.

## The standard

| control | does |
|---|---|
| **TEMPO knob** (CC13) | **FFT INPUT GAIN.** Avenue's global audio gain, the same knob in every composition. Turn it up when the picture is too calm for the room, down when it slams. Relative, so it never jumps. |
| **Track knob 8** | Instrument packs: **TIME.** Composition speed, 0 to 2x with 1x at the centre. Lexicon, Lexicon II, Nisei, Test Card and Telemetry: how fast the wave on the selected clip moves. Live Gen and Orbit Gen: nothing is linked to it. |
| **CUE LEVEL knob** (CC47) | Instrument packs: **FX MASTER**, nudges all four effect banks together, anticlockwise toward the clean picture. Older packs: **TIME** (composition speed). Relative, so it never jumps. |
| **METRONOME** | Instrument packs: FFT gain home, puts the gain back to the middle. Older packs: tempo resync. |
| **TAP TEMPO** | Instrument packs: TIME home, puts composition speed back to exactly 1x. Older packs: tap tempo. |
| **UP / DOWN** | Next / previous scene (column). UP walks forward. |
| **RIGHT / LEFT** | Next / previous deck. Lexicon has only one deck, so there they walk the scenes. |
| **PLAY** | Open the show: scene 1. Instrument packs also re-arm the scope. |
| **STOP** (note 92) | The APC40 mkII this kit was made on has no STOP button, and nothing on it sends note 92. Use STOP ALL CLIPS to eject everything, or RECORD for a blackout. The presets still map the note, for units that have the button: instrument packs clear the five pad layers, BED included, and keep AURA, GRAIN and SCOPE; older packs eject everything. |
| **STOP ALL CLIPS** | Eject everything. |
| **RECORD** | Blackout toggle. Press again to return. |
| **FOOTSWITCH** | Momentary blackout. |
| **MASTER fader** | Composition master level. |
| **CROSSFADER** | Instrument packs: BED, BODY and AURA are on the left side (A), FIGURE and LIGHT on the right side (B). Hard left takes FIGURE and LIGHT out, hard right takes BED, BODY and AURA out, the centre shows everything at full brightness. TEXT, GRAIN and SCOPE are on no side, so the captions stay up at both ends. Exceptions are below. |

Where the crossfader differs:

- In Path Dependence FIGURE is on no side either, so hard left takes only LIGHT out.
- In 3Dster Plus Pack hard right leaves the object alone on black, and hard left takes only its second outline out.
  For the shader without the object, pull track faders 3 and 4 down.
- In Open House it does nothing, on purpose: no layer is on a side, so the crossfader cannot fade the countdown away.
  The MASTER fader, the track faders and RECORD still can.
- In the FILM edition of Studio One the FILM layer is on the left side too.
- In the older packs it does nothing, because no layer is on a side.

In the instrument packs, track fader 5 (the TEXT layer) or CLIP STOP 5 takes a caption away.

Every preset in the table below maps all 149 controls that `preset_patch --check` counts. Note 92 (STOP) is one of
them. A mapped control can still change nothing in the picture, like the crossfader in Open House.

The audio-reactive motion needs Avenue's External FFT pointed at a real input (Preferences, Audio).
Without one nothing follows the music: every reactive parameter sits at its floor, and only what moves by itself
goes on.

## Who follows it

`preset_patch --check` reads the preset files and tests them against thirteen rules. In this repository, run it
from `beta/tools`:

```
cd beta/tools
python -m resolume_build.preset_patch --check
```

A dot is a pass, an X is a miss. The result:

| preset | rules passed |
|---|---|
| Signal Lost, Studio One, Studio One FILM, The Library And The Hand, The Manual, The Surface, The Mixers | 13 of 13 |
| Dead Air, Dew Line, Path Dependence, Ecdysis, The Night Shift, Open House, 3Dster Plus Pack | 13 of 13 |
| Lexicon v2, Nisei v1, TestCard v1, Orbit v1, React v4.4 | 13 of 13 |
| Lexicon v1 | 13 of 13 (it has one deck, so the two deck rules are not tested) |
| Telemetry v1 | 13 of 13 (opened 25 Dec 2026; this rebuilt version has not been on the hardware) |
| EarthSearch EP01 | 7 of 13 (live show; arrows, PLAY and STOP ALL stay as designed) |

The instrument packs get there by construction: they are all generated from one control table.
Lexicon, Lexicon II, Nisei, Test Card, Live Gen, Orbit Gen and EarthSearch EP01 were made by earlier generators,
so their presets were patched with the same tool. `python -m resolume_build.preset_patch --only "Lexicon v1" --out <folder>`
reads that preset from its pack, writes a patched copy and a change log to the folder you name, and leaves
the original alone. Telemetry was built before the standard with other jobs on those controls, so its own
generator was changed instead and now asserts the thirteen rules before it writes.

### Press every button without the controller

`press_test` sends what each control sends, over OSC, to the composition that is open in Avenue, and reads back what
Avenue did: clips start, scenes change, decks turn, layers go empty, switches go on and off, knobs go to both ends
and home again.

```
python -m resolume_build.press_test "path/to/APC 40 MK II - The Manual.xml"
```

It needs OSC input on port 7000 and OSC output on port 7001 (Preferences, OSC), and it plays through the open composition,
so do not run it during a show. On 26 December 2026 it found that track knob 7 (SCOPE DEPTH) did nothing in any
instrument pack: Avenue wants the generator's name in the address, `video/source/sinewave/amplitude`. All of them are
corrected, and `audit` checks for it now. All instrument packs pass with 149 of 149.
The test does not replace a hand on the device: it cannot see lamps or feel step sizes.

Avenue is busy for a moment after a change of deck. RIGHT and LEFT pressed twice a second count, apart from a rare one that
gets lost while a deck loads; at eight a second many are lost. The test presses again when that happens and says so.

Avenue 7.29.0 itself keeps about 31 MB of the graphics card for every "Spectral Shape" clip that was ever started. The packs
draw the same arcs with Rings instead (`spectral_pass.ring_aura`), so a long night does not fill the card.

## What changed in the older presets

| preset family | changed |
|---|---|
| React family (Lexicon, Nisei, TestCard, Orbit, React) | Free controls filled: TEMPO, UP, DOWN, STOP, RECORD, FOOTSWITCH. PLAY now opens scene 1 (tempo resync moved to METRONOME). CUE LEVEL was an absolute scrub on a relative knob and is now TIME. Nisei and TestCard had RIGHT and LEFT reversed. Orbit and React moved RIGHT and LEFT from scenes to decks, because UP and DOWN now walk the scenes. |
| React family, again (24 Dec 2026) | About 50 controls did nothing. They now hold next and previous clip, a remix row, layer levels, speed and FFT gain steps, knob resets and a clean button. The Bloom knobs pointed at "brightness", which Bloom does not have, so the glow never came up in Lexicon, Nisei, TestCard and Telemetry; they now turn its Amount. |
| Dead Air, Dew Line | UP and DOWN were the old direction. TEMPO, METRONOME, TAP and CUE LEVEL as above. |
| EarthSearch EP01 | TEMPO is FFT gain. CUE LEVEL is relative. METRONOME is FFT gain home. |

## What differs on purpose

- Which layer each pad row plays, and what the five scene buttons do, in the React family.
  Those presets were built around compositions of four or five layers, not the eight-layer instrument.
- Which effects sit on the four FX banks, and the LED colours. Those are the look of a pack.
- Dead Air, Dew Line and Path Dependence have an Overlay GRAIN layer; the other instrument packs use Add. Dew Line's
  eighth macro is SILK, not VOID, because that pack's rack puts a stroke effect there.
- EarthSearch EP01 takes its FFT from the composition's own audio, the sound of its films, not from the input
  device. The FFT gain knob is Avenue's input-device gain, so it does nothing there. Every instrument pack and every
  older pack listens to the External FFT.

## Not yet confirmed on the hardware

The standard was assembled from the performer's own saved presets, which is where the FFT gain path and the relative
reading of CUE LEVEL come from. The finished presets have not been confirmed on the APC40 itself. Two things need a
look first: the lamp behaviour of METRONOME and TAP after they became reset buttons, and the feel of the relative step
sizes (FFT gain 128 steps, FX master 64, TIME on CUE LEVEL 256).

## Five-minute hardware check

Restart Avenue so it reads the new presets, open any instrument pack (The Manual is a good one) with music playing
into the input, and try these in order.

1. Turn the TEMPO knob slowly clockwise: the audio-driven motion gets livelier. Anticlockwise: calmer.
   Press METRONOME: the gain returns to the middle.
2. Turn CUE LEVEL anticlockwise: the four effect banks fall away together. Clockwise: they come back, smoothly,
   with no jump. If it jumps instead, CUE LEVEL is sending positions, not steps; say so and it is a one-line flip.
3. Track knob 8 at its centre is 1x speed. Turn it, then press TAP TEMPO: speed returns to exactly 1x.
4. UP then DOWN walk the scenes, RIGHT then LEFT walk the decks, RECORD blacks out and returns, the footswitch
   blacks out while held.
5. Look at the METRONOME and TAP lamps after pressing them. They were tempo buttons and are now reset buttons, and
   nobody has seen yet how the lamps behave.
