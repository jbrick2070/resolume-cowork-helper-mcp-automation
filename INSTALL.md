# INSTALL

Sections 1 to 3 install the APC40 mkII visual twin. This is the stable release:
one tested composition/preset pair. For the other compositions do section 1,
then [Install a pack from `beta/`](#install-a-pack-from-beta).

Windows paths are shown; Arena uses `Resolume Arena` instead of
`Resolume Avenue`. If Windows keeps your Documents in OneDrive, use that
Documents folder.

## 1. Download the kit

On the front page of this repository on GitHub, press the green **Code** button
and choose **Download ZIP** (about 250 MB). Unpack the file. All paths below
start in the unpacked folder.

Only want the 3Dster plugin or the 3Dster Plus Pack? Each has its own small
download at the top of the [front page](README.md).

## 2. Install the composition

Copy:

    compositions\APC40_Visual_QA_148.avc

to:

    Documents\Resolume Avenue\Compositions\

Open it from Resolume's Composition menu. It contains 148 native Text Animator
clips and has no external media dependencies. Its labels use the free font
[Barlow Condensed](https://fonts.google.com/specimen/Barlow+Condensed), which
does not come with Windows. How they look without it has not been tested.

## 3. Install the MIDI preset

Close Resolume, then copy:

    controllers\APC 40 MK II - Visual QA.xml

to:

    Documents\Resolume Avenue\Shortcuts\MIDI\

If the folder is missing, create it. On macOS use:

    ~/Documents/Resolume Avenue/Shortcuts/MIDI/

Start Resolume with the APC40 mkII connected and open the composition. Then:

1. Preferences > MIDI: enable `APC40 mkII` as both MIDI INPUT and MIDI OUTPUT;
2. leave the device in Alternate Ableton Live Mode;
3. Shortcuts menu > Edit MIDI: the Shortcuts panel has a list of presets.
   Choose `APC 40 MK II - Visual QA` if it is not chosen already, then press
   Escape to leave.

Trigger column 1 once if the labels are dark. Grid/buttons should toggle their
matching labels, faders should move vertically, knobs should rotate, and the
crossfader should move horizontally.

## Install a pack from `beta/`

`beta/` holds 21 more compositions, each with its own controller preset. They
are experiments, not part of the verified stable release: their presets have
not been confirmed on the hardware yet. [beta/README.md](beta/README.md) says
more about them.

1. Download the kit: [section 1](#1-download-the-kit).
2. **Copy the plugins, if the pack is in this table.** They are DLL files for
   64-bit Windows; on a Mac only 3Dster works, see its line. They are not signed, so Windows
   may warn about them. Copy them into
   `Documents\Resolume Avenue\Extra Effects\`. If the folder is missing,
   create it.

   | Pack | DLL files to copy | Without them |
   |---|---|---|
   | Open House | the 8 files in `beta\open-house\plugins\` | the picture is missing |
   | The Night Shift | the 7 files in `beta\night-shift\plugins\` | most of the picture is missing |
   | Ecdysis | the 8 files in `beta\ecdysis\plugins\` | most of the picture is missing |
   | 3Dster Plus Pack | `3Dster.dll` and `3DsterFX.dll` in `plugins\path\bin\`. On a Mac use [the installer](https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.2/3Dster-1.3.2-mac.dmg) | the picture is missing |
   | Path Dependence | the `Path*.dll` files in `plugins\path\bin\` | most of the picture is missing |
   | Dead Air, Dew Line, The Library And The Hand, The Manual, The Mixers, Signal Lost, Studio One, The Surface | all `.dll` files in `plugins\path\bin\`, and its folders `models` and `pictures` | the 3D models and the schematics are missing; everything else plays |
   | EarthSearch EP01 | `plugins\dll\ReactPulsar.dll` | one pad, PULSAR, stays empty |

   The other packs need no DLL files.
3. Copy the pack's preset, the `.xml` file, into
   `Documents\Resolume Avenue\Shortcuts\MIDI\`. If the folder is missing,
   create it. The preset is in the pack's folder or in its `controllers`
   folder.
4. Connect the APC40 mkII and start Resolume. If it was already running,
   restart it: it looks for plugins and presets when it starts.
5. Open the pack's `.avc` file from the Composition menu. It is in the pack's
   folder or in its `compositions` folder, and it can stay there. A pack's builder
   scripts write over its show and preset, so save your own changes under
   another name.
6. Enable the APC40 mkII and check the preset as in
   [section 3](#3-install-the-midi-preset). The preset list should show the
   name of the file you copied.
7. Preferences > Audio: set `Audio Input Device` to the input your music comes
   in on (line-in, microphone or a virtual audio cable), and choose its
   channels at `External Audio FFT Input`. The packs react to this sound. The
   one exception is EarthSearch EP01, which listens to its own films.

Res React Live Gen and Res React Orbit Gen are in `beta\compositions\`; their
presets, React v4.4 and Orbit v1, are in `beta\controllers\`.

What some packs also need:

- **Avenue 7.29.** Thirteen packs are made for it: 3Dster Plus Pack, Dead Air,
  Dew Line, Ecdysis, The Library And The Hand, The Night Shift, Open House, Path
  Dependence, Signal Lost, Studio One, The Manual, The Mixers and The Surface.
  Older versions have not been tested with them. All but 3Dster Plus Pack, Dew
  Line, The Night Shift and Open House use picture sources that Avenue 7.28.1
  does not have. The Manual needs 7.29 too, although 7.28.1 is in its name.
- **One setting.** In Lexicon, Lexicon II, Nisei, Test Card and Telemetry the
  eight track knobs follow the clip you launched last. For this,
  `Update panels on external triggers` must be on in Preferences > General.
- **Geometry Pattern Maker**, a Wire patch from JuiceBar that does not come with
  Resolume and is not in this kit. Only Res React Live Gen uses it, in 14 of its
  195 clips. What these clips show without it has not been tested.
- **Video files.** The FILM edition of Studio One plays 40 clips from a
  separate download; [its page](beta/studio-one/README.md) has the link.
  EarthSearch EP01 needs two 27-minute films that are not included, so it
  cannot be played as downloaded.
- **Fonts.** The words use fonts installed on your computer. Cascadia Mono
  (Telemetry, The Library And The Hand, Path Dependence, Ecdysis) comes with
  Windows 11. These do not come with Windows: Barlow Condensed, Montserrat and
  Zilla Slab (Ecdysis; free from Google Fonts), and Gill Sans MT, Bodoni MT,
  Rockwell and a few others (Dead Air, Dew Line, Signal Lost, Studio One). If
  one is missing, Avenue shows another font in its place. How the words look
  then has not been tested.

## Troubleshooting

- No pad colors: enable the APC40 mkII as MIDI OUTPUT as well as INPUT.
- Preset missing: confirm the XML is in `Shortcuts\MIDI`, then restart Resolume.
- Labels remain dark: trigger column 1.
- Open House, The Night Shift, Ecdysis, Path Dependence or the 3Dster Plus Pack
  is mostly black: copy its DLL files into `Extra Effects`, then restart Resolume.
- A turntable, a microphone or a schematic is missing: copy the DLL files and
  the folders `models` and `pictures` from `plugins\path\bin\` into
  `Extra Effects`, then restart Resolume.
- Wrong device behavior: close Ableton or any other app using the APC, then
  power-cycle it before reopening Resolume.
- Full MIDI folder reference:
  https://resolume.com/support/en/directory-list
