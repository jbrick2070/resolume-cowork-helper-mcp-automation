# The Surface - run sheet

## Before the first frame

1. **Install.** Copy `APC 40 MK II - The Surface.xml` into `Documents\Resolume Avenue\Shortcuts\MIDI\` and `The Surface - APC40 mkII + MIDI.avc` into `Documents\Resolume Avenue\Compositions\`. If Windows keeps your Documents in OneDrive, use that folder.
2. **Plugins.** Copy the `.dll` files and the folders `models` and `pictures` from `plugins/path/bin` at the top of this repository (from the pack folder: `../../plugins/path/bin`) into `Documents/Resolume Avenue/Extra Effects`, and restart Avenue. Without them the 3D models and the schematics are missing; everything else plays. They are for 64-bit Windows only. If the `Extra Effects` folder is missing, create it.
3. **Audio in.** Preferences > Audio: choose the input your music comes in on: line-in, microphone or a virtual cable such as VB-Audio. The composition listens to it through the external FFT; without an input nothing follows the music.
4. **Controller.** Preferences > MIDI: `APC40 mkII` as input AND output (the output lights the pads).
5. Open the composition. It selects its own MIDI preset.
6. All eight faders up, the CROSSFADER in the centre.

## Opening

* **PLAY** fires scene 1 of the current deck and starts the SCOPE, the line on layer 8 (fader 8).
* **Sound check:** Track knob 7 up until the SCOPE breathes with the music. If it does not follow the music, the audio input is not set.
* Track knobs 1-6 shape ECHO (1 depth, 2 release), GLOW (3, 4) and FRINGE (5, 6) once Device knobs 5-7 are up.
* **FFT GAIN is the TEMPO knob:** Avenue's global audio gain. Turn it up when the picture is too calm for the room, down when it slams. METRONOME puts it back to the middle.
* **TIME is Track knob 8**: composition speed, 0 to 2x with 1x at the centre. TAP TEMPO puts it back to exactly 1x.

## Playing

* Scenes with Scene Launch 1-5 and UP/DOWN (UP is the next scene); worlds with LEFT/RIGHT.
* Pads mix the five playable layers across all eight scenes.
* Effects: lit button = active. Device knobs 1-4 are the four banks' wetness, 5-8 the macros. CUE LEVEL nudges all four banks together (anticlockwise toward the clean picture).
* **STOP ALL CLIPS** ejects everything. **RECORD** is blackout (press again to return). The footswitch is a momentary blackout.
* **STOP** clears the five pad layers, BED included; AURA, GRAIN and SCOPE stay. Your APC40 mkII may not have this button: CLIP STOP 1-5 clear the same layers one by one.
* **BANK LOCK = CLEAN.** Every effect dry, every macro off, picture untouched. Avenue has no soft-takeover: after CLEAN the physical knobs are where you left them, so the next knob you touch jumps. Sweep CUE LEVEL to come back smoothly.

## Signature moments, deck by deck

**The Grid**
- Note Zero: Scene Launch 1. The green square is note 0, the pad at the bottom left. CLIP STOP 3 takes it out; the first pad in the third row from below brings it back.
- Velocity Palette: Scene Launch 4, a wall of small squares in all colours. Press RECORD ARM 3 (DRIFT): the colours shift a little with the bass. Device knob 1 sets how much you see of it.
- Mode 1: UP to scene 8. The thin red lines swing with the mids. The caption is the message that puts the controller into Mode 1; the pack does not send it.

**The Strips**
- Clip Stop: Scene Launch 2. Press CLIP STOP 3: it ejects layer 3, and the green disc on the screen goes out. Scene Launch 2 brings it back.
- Rec Arm: Scene Launch 5. The eight amber rings stand for RECORD ARM 1 to 8, the COLOUR effects. Press 5 (POSTERIZE) or 6 (NEGATIVE) and fade it with Device knob 1.
- Crossfader: UP to scene 8. The green bar moves with the bass, not with your hand. The real crossfader takes it out at hard left; hard right keeps the bar and takes the pattern out.

**Knobs + Transport**
- Tempo: Scene Launch 5. Turn the TEMPO knob up: the thin red lines swing wider and the whole picture follows the music more strongly, because TEMPO is the FFT gain. METRONOME puts it back to the middle.
- Cue Level: Scene Launch 4. Press DEVICE < (KALEIDO). CUE LEVEL anticlockwise fades the effect out, clockwise brings it back. It moves all four banks at once.
- Blackout: UP to scene 6. The red disc stands for RECORD. Press the real RECORD and the picture goes black; press it again and it returns. The footswitch makes black only while it is down.

**The Wire**
- 31,250 Baud: Scene Launch 2. The drawing is one Note On, bit by bit. Light runs along the signal, brighter with the bass. Track fader 3 fades the drawing.
- Note On / Off: Scene Launch 4. CLIP STOP 2 takes the green square out. The fourth pad in the second row from below lights it again, and it stays when you let go.
- Control Change: Scene Launch 5. The white upright line runs with the bass. Track fader 2 fades it: that is CC7 on channel 2, from 0 to 127.

**SE-500 Mixer**
- T-Bar: Scene Launch 3. The amber bar moves with the bass. The real crossfader takes it out at hard left and brings it back in the centre.
- Wipe to PIP: Scene Launch 4, then UP. The broad green bar becomes a small window at the top right. Press DEVICE LOCK (GRID CLONE): nine small copies of the whole picture. Press it again to return.
- MIDI + RS-232: UP to scene 8. Track fader 3 fades the five pins, track fader 2 the round socket around them.
