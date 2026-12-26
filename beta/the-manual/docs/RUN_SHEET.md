# The Manual - run sheet

## Before the first frame

1. **Install.** Copy `APC 40 MK II - The Manual.xml` into `Documents\Resolume Avenue\Shortcuts\MIDI\` and `The Manual - Avenue 7.28.1.avc` into `Documents\Resolume Avenue\Compositions\`. If Windows keeps your Documents in OneDrive, use that folder.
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

**Vocabulary**
- Hierarchy: Scene Launch 1, then UP once per phrase, seven times. Each scene brings the next word of the manual and a new pattern, and the bass moves the pattern.
- Clip: Scene Launch 5. Track fader 2 fades the green box, the clip's thumbnail. Track fader 3 fades the blue bar under it, the name you click to select the clip.
- Render Order: UP to scene 8. The drawing takes three clips from source to output, and its light is brighter with the bass.

**The Clip**
- Trigger Style: Scene Launch 1. Three green boxes for Normal, Toggle and Piano. All pads here are Normal: one press starts the clip and it stays. CLIP STOP 2 clears the boxes; the first pad in the second row from below brings them back.
- Fader Start: Scene Launch 5. The blue line moves up and down with the bass, the green one left and right with the mids. Track fader 2 fades the blue line, track fader 3 the green one.
- Ignore Column: press PLAY, then walk the scenes with UP and DOWN. The SCOPE, the wavy line at the top, runs on without a break, because its layer ignores the scene buttons. Scene 6 names this setting.

**Parameters**
- External FFT: Scene Launch 4. The bass lights up the drawing. Turn the TEMPO knob up and it reacts more, because TEMPO is the FFT gain. METRONOME puts it back to the middle.
- Glow: in the same scene turn Device knob 5 (GLOW) up. The bright parts glow with the mids. Track knob 3 sets how strongly, Track knob 4 how slowly the glow falls back.
- Dashboard: UP to scene 7. Light one effect in each of the four banks. Device knobs 1 to 4 fade the banks in and out, one knob per bank. BANK LOCK takes all of them out.

**Blend Modes**
- A over B: Scene Launch 1. Track fader 2 is the left disc, track fader 3 the right one; move one up and the other down. Bass swells the left disc, mids the right one.
- Overlay: Scene Launch 4 and the real crossfader. Hard left keeps the blue disc A and the pattern, hard right disc B and the light. The caption and the SCOPE line stay at both ends.
- Add + Screen: Scene Launch 2, then turn Device knob 5 (GLOW) up. Both discs glow, more with the mids.

**This Rig**
- Audio In: Scene Launch 1. The green line jumps with the mids. If it only drifts, no music is coming in: choose the input in Preferences > Audio.
- MIDI: Scene Launch 2, then press any pad. The pads of running clips are bright, the others dim. If they all stay dark, choose APC40 mkII as MIDI output in Preferences > MIDI.
- Shortcut Mode: UP to scene 8 for the last picture, blue boxes with CTRL - SHIFT - K in the middle. RECORD makes it black; press RECORD again to return.
