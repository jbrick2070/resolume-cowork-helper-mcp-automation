# apc40mkii-kit

<a href="https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.1/3Dster-1.3.1-setup.exe"><img src="https://jbrick2070.github.io/resolume-cowork-helper-mcp-automation/gallery/3dster/install.png" alt="Install 3Dster 1.3.1: free, for Resolume on Windows" width="560"></a>

**Windows: version 1.3.1**, plugin + Plus Pack, 46 MB

<a href="https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.1/3Dster-1.3.1-mac.dmg"><img src="https://jbrick2070.github.io/resolume-cowork-helper-mcp-automation/gallery/3dster/install-mac.png" alt="Install 3Dster 1.3.1: free, for Resolume on the Mac" width="560"></a>

**Mac: version 1.3.1**, plugin + Plus Pack, 59 MB

**3Dster: drop in any 3D model and it plays along with your music.** For Resolume
Avenue and Arena 7.4 or newer, on Windows and on the Mac.

### [See the film and the pictures on the 3Dster page](https://jbrick2070.github.io/resolume-cowork-helper-mcp-automation/3dster/)

1. Press the button for your computer (Windows 1.3.1, 46 MB; Mac 1.3.1, 59 MB) and close Resolume.
2. Open the file and press **Install everything**. It finds your Resolume folder by itself.
   - With only Resolume Arena the button says **Install**, and the show and APC40 profile are left out.
   - A show or controller preset that you changed is kept as "... (your copy)" (remove `.old` from the preset's name to
     use it again), or press **Only the plugin**.
   - **Windows:** the file is not signed yet, so you may see a blue warning: press **More info**, then **Run anyway**.
   - **Mac:** double-click **Install 3Dster** in the window that opens. If macOS asks, let it use your Documents folder:
     Resolume keeps its plugins there. For macOS 11 or newer, Apple silicon and Intel.
3. Start Resolume and drag **3Dster** from Sources onto an empty clip.

**The whole pack is in that one download.** The [3Dster Plus Pack](beta/3dster-plus-pack) is a ready-made show with every shader and every
model, 224 scenes. You can play it with the mouse, no controller needed. With an Akai APC40 mkII
you also get the profile, with a job for every button. The show needs Avenue 7.29.

<details><summary>Copy the files yourself instead</summary>

**Windows:** download [3Dster-1.3.1-win64.zip](https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.1/3Dster-1.3.1-win64.zip) and unpack it. Close Resolume. Press
**Windows + R**, paste this line and press Enter. Your plugin folder opens:

```
shell:Personal\Resolume Avenue\Extra Effects
```

Copy `3Dster.dll` and `3DsterFX.dll` into it. With Arena, write `Resolume Arena` in that line. Folder not
found? Open `shell:Personal\Resolume Avenue` and make a folder called `Extra Effects`.

**Mac:** download [3Dster-1.3.1-mac.zip](https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.1/3Dster-1.3.1-mac.zip) and unpack it. Close Resolume. In the Finder press
**Shift + Command + G**, paste this line and press Return:

```
~/Documents/Resolume Avenue/Extra Effects
```

Copy `3Dster.bundle` and `3DsterFX.bundle` into it. With Arena, write `Resolume Arena` in that line. Folder not found? Open
`~/Documents/Resolume Avenue` and make a folder called `Extra Effects`.

For Windows the Plus Pack has [its own download](https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.1/3Dster-Plus-Pack-1.3.1-win64.zip); `START HERE.txt` in it says where the
three folders go. On the Mac, use the installer.

</details>

### Or ask your AI

If your AI assistant can work with the files on your computer, paste this. On Windows:

```
Install the free Resolume plugin 3Dster on this Windows PC.
1. Download https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.1/3Dster-1.3.1-win64.zip
   Its SHA-256 must be b2a4bde369fd911dfb9a64e46a53e840251397920c4ba5a32ec6c74b8576eab7. If it is not, stop.
2. If Resolume is running, ask me to close it.
3. Copy 3Dster.dll and 3DsterFX.dll from the zip into the folder "Extra Effects" in my Resolume Avenue
   folder in Documents (Resolume Arena if I use that). Documents may be inside OneDrive.
   Make "Extra Effects" if it is missing.
4. Change nothing else. Then tell me how to find 3Dster in Resolume.
```

On a Mac:

```
Install the free Resolume plugin 3Dster on this Mac.
1. Download https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.1/3Dster-1.3.1-mac.zip
   Its SHA-256 must be 081701edc1aa594d17d2c436b0a2c860a10da727a86358bd445694c22582d14e. If it is not, stop.
2. If Resolume is running, ask me to close it.
3. Unpack it with ditto and copy 3Dster.bundle and 3DsterFX.bundle into the folder "Extra Effects" in my
   Resolume Avenue folder in Documents (Resolume Arena if I use that). Make "Extra Effects" if it is missing.
4. Change nothing else. Then tell me how to find 3Dster in Resolume.
```

### Your own 3D models

![An own logo is loaded into 3Dster in Resolume, turns to chrome and blueprint, comes apart and becomes many](gallery/3dster/your-own-model.gif)

Recorded in Resolume. Set **Model** to **My File** and drop your logo, a scan or a download onto **File**: `.glb`, `.gltf`, `.fbx`,
`.obj`, `.stl` or an `.svg` drawing. `.glb` is the safest choice. [Tips for your files](plugins/path/3DSTER.md#your-own-models)

### What it does

- **Follows the music by itself**: bass, mids, highs or everything.
- **Camera** (new in 1.3.0): moves around your model with the music, comes close, flies past or cuts on the beat.
- **Desktop Audio** (Windows): moves to whatever your computer is playing, in any program.
- **Random**: another model, shader, look, color and shape with one press, and back again.
- **Inside:** [38 models](gallery/3dster/models.jpg), [163 shaders](gallery/3dster/shaders.jpg) and 76 scenes that set
  everything with one press. The shaders also play without a model.
- **Solid words and shapes:** choose **Your Words** and type: it becomes a 3D model, in any font on your computer.
- **Turns every object on its own axis**, or the whole scene.
- **Changes any model**: eleven looks such as chrome, glass and blueprint, twelve skins, explode, twist, up to 40 copies.
- **Two plugins**: 3Dster is a source, 3Dster FX puts the model in front of any clip.
- **Free and open source** (MIT), made with the help of AI tools. [Guide in 13 languages](plugins/path/3DSTER.md)

### Safety and privacy

- **On Windows:** the files are not signed yet, so Windows may show a blue warning. The checksum (SHA-256) of every file is on the [release page](https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases), and the source is in this repository.
- **On the Mac:** the installer and both plugins are signed with the author's Apple Developer ID and checked by Apple (notarized).
- **Who is responsible:** [jbrick2070](https://github.com/jbrick2070) writes and reviews the code and approves every release by hand.
- **Privacy:** once a day 3Dster asks GitHub whether there is a newer version, and after an hour again if nobody answers. It sends its version number and nothing else;
  as with any web page, GitHub sees your internet address ([GitHub's privacy statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement)). Nothing is downloaded by itself. **Check: On** in the fold
  with the version number, under Drive, switches it off for all your shows. Apart from this, 3Dster transfers no information to other networked systems.
- **Remove it:** open the installer again and press **Remove**. Copies it prepared of your own models and the note about updates stay in
  `%LOCALAPPDATA%\3Dster`, on the Mac in `~/Library/Caches/3Dster` and `~/Library/Application Support/3Dster`; you can delete those folders.

## The rest of this kit

**An AI agent can build your Resolume compositions and customized controller
shortcut layouts.** The stable release is a complete APC40 mkII visual twin:
148 native Text Animator clips ("witnesses"), one for each control, driven by
a verified 203-shortcut MIDI preset. The repository also includes 21
experimental compositions that follow the music (`beta/`), FFGL plugins,
reusable prompts and control maps. [How to install them](INSTALL.md)

> Tested on Windows 11. The visual twin: Resolume Avenue 7.27.1 and Resolume
> MCP 7.26. The newer packs in `beta/`: opened and photographed in Avenue 7.29.0.
> Version drift is real; pin your expectations here.

<!-- gallery:start -->
## The compositions

23 compositions; 21 of them photographed from Avenue's own output. Click a frame for its full card, or see
the [whole gallery](gallery/README.md).

| | |
|---|---|
| <a href="gallery/README.md#apc40-visual-qa-148"><img src="gallery/visual-qa-148/hero.jpg" alt="APC40 Visual QA 148" width="320"></a> | **APC40 Visual QA 148** · stable<br>The stable release: every physical control of the APC40 mkII mirrored on screen by 148 native Text Animator witnesses.<br>[`compositions/`](compositions) |
| <a href="gallery/README.md#electric-zentropa"><img src="gallery/electric-zentropa/hero.jpg" alt="Electric Zentropa" width="320"></a> | **Electric Zentropa** · clips not included<br>An on-screen APC40 mkII made of animated video clips, in two editions: Lost Buttons and True Button Toggles. Both need 270 video clips that are not in this repository; without them the on-screen controls stay empty. [Which edition?](#electric-zentropa)<br>[`compositions/`](compositions) |
| <a href="gallery/README.md#res-react-live-gen"><img src="gallery/res-react-live-gen/hero.jpg" alt="Res React Live Gen" width="320"></a> | **Res React Live Gen** · beta<br>An audio-reactive generative instrument: FFT-driven generators across six decks.<br>[`beta/compositions/`](beta/compositions) |
| <a href="gallery/README.md#res-react-orbit-gen"><img src="gallery/res-react-orbit-gen/hero.jpg" alt="Res React Orbit Gen" width="320"></a> | **Res React Orbit Gen** · beta<br>Orbit: five FFT-reactive decks about space: Physics, Planets, Stellar, Galactic and Cosmic.<br>[`beta/compositions/`](beta/compositions) |
| <a href="gallery/README.md#res-react-lexicon"><img src="gallery/lexicon/hero.jpg" alt="Res React Lexicon" width="320"></a> | **Res React Lexicon** · beta<br>The controller as a sentence machine: five pad rows are the five slots of a sentence, 512 grammatical sentences.<br>[`beta/lexicon/`](beta/lexicon) |
| <a href="gallery/README.md#res-react-lexicon-ii---eighties-ism"><img src="gallery/lexicon-ii/hero.jpg" alt="Res React Lexicon II - Eighties-ism" width="320"></a> | **Res React Lexicon II - Eighties-ism** · beta<br>The sequel: 200 pads of found broadcast-age text across five decks.<br>[`beta/lexicon-ii/`](beta/lexicon-ii) |
| <a href="gallery/README.md#res-react-test-card"><img src="gallery/testcard/hero.jpg" alt="Res React Test Card" width="320"></a> | **Res React Test Card** · beta<br>Pure signal: every pad a typographic test pattern. The bottom row moves by itself; the other rows start almost still, so their words can be read.<br>[`beta/testcard/`](beta/testcard) |
| <a href="gallery/README.md#res-react-nisei"><img src="gallery/nisei/hero.jpg" alt="Res React Nisei" width="320"></a> | **Res React Nisei** · beta<br>Archival testimony, poetry, documents and places from the Japanese American experience, for Nisei Week.<br>[`beta/nisei/`](beta/nisei) |
| *no picture yet* | **Res React Telemetry** · beta<br>Five fictional instruments that all measure the room: a heart monitor, a seismograph, VU meters, a polygraph and a Geiger counter. Opened in Avenue 7.29, not yet played to music.<br>[`beta/telemetry/`](beta/telemetry) |
| *no picture: its two 27-minute films are not included* | **EarthSearch EP01 Live Mix** · beta<br>Not a clip launcher: two 27-minute masters that never stop, and a surface that shapes them.<br>[`beta/earthsearch/`](beta/earthsearch) |
| <a href="gallery/README.md#dead-air---listening-posts"><img src="gallery/dead-air/hero.jpg" alt="Dead Air - Listening Posts" width="320"></a> | **Dead Air - Listening Posts** · beta<br>Five rooms where someone is listening to the dark, and the dark, occasionally, replies.<br>[`beta/dead-air/`](beta/dead-air) |
| <a href="gallery/README.md#dew-line---the-spinningwork"><img src="gallery/dew-line/hero.jpg" alt="Dew Line - The Spinningwork" width="320"></a> | **Dew Line - The Spinningwork** · beta<br>A spider builds an early-warning station out of silk and casts her shadow on every star the net catches.<br>[`beta/dew-line/`](beta/dew-line) |
| <a href="gallery/README.md#the-library-and-the-hand---gusto"><img src="gallery/library-hand/hero.jpg" alt="The Library And The Hand - GUSTO" width="320"></a> | **The Library And The Hand - GUSTO** · beta<br>GUSTO, a proposed robot that fetches, flips, mixes and scratches real vinyl; stylus-cyan is documented, cue-orange proposed.<br>[`beta/library-hand/`](beta/library-hand) |
| <a href="gallery/README.md#studio-one---war-of-the-worlds-1938"><img src="gallery/studio-one/hero.jpg" alt="Studio One - War Of The Worlds 1938" width="320"></a> | **Studio One - War Of The Worlds 1938** · beta<br>For the broadcast's 88th anniversary: CBS Studio One, Grovers Mill, the Visitors, New York, the Morning After.<br>[`beta/studio-one/`](beta/studio-one) |
| <a href="gallery/README.md#signal-lost---transmission-from-tomorrow"><img src="gallery/signal-lost/hero.jpg" alt="Signal Lost - Transmission From Tomorrow" width="320"></a> | **Signal Lost - Transmission From Tomorrow** · beta<br>The OldTimeRadio pipeline as a show, including a VJ journey through the workflow one node per scene.<br>[`beta/signal-lost/`](beta/signal-lost) |
| <a href="gallery/README.md#the-manual---avenue-7281"><img src="gallery/the-manual/hero.jpg" alt="The Manual - Avenue 7.28.1" width="320"></a> | **The Manual - Avenue 7.28.1** · beta<br>A composition about Resolume itself: the vocabulary, the clip, parameter animation, the 62 blend modes, this rig.<br>[`beta/the-manual/`](beta/the-manual) |
| <a href="gallery/README.md#the-surface---apc40-mkii--midi"><img src="gallery/the-surface/hero.jpg" alt="The Surface - APC40 mkII + MIDI" width="320"></a> | **The Surface - APC40 mkII + MIDI** · beta<br>The controller every pack here is played on, drawn as schematics; its numbers come from Akai's protocol document.<br>[`beta/the-surface/`](beta/the-surface) |
| <a href="gallery/README.md#the-mixers---v-4-mxpro-mx-1--jvc"><img src="gallery/the-mixers/hero.jpg" alt="The Mixers - V-4, MXPro, MX-1 + JVC" width="320"></a> | **The Mixers - V-4, MXPro, MX-1 + JVC** · beta<br>Three video mixers (Edirol V-4, Videonics MXPro, MX-1), a JVC S-VHS deck beside a pro edit controller, and the APC40 itself; LEFT and RIGHT walk the six decks.<br>[`beta/the-mixers/`](beta/the-mixers) |
| <a href="gallery/README.md#open-house---new-year-countdown"><img src="gallery/open-house/hero.jpg" alt="Open House - New Year Countdown" width="320"></a> | **Open House - New Year Countdown** · beta<br>Sixty windows go dark one by one, then the whole block throws its shutters open. The last minute runs by itself, from every scene.<br>[`beta/open-house/`](beta/open-house) |
| <a href="gallery/README.md#the-night-shift"><img src="gallery/night-shift/hero.jpg" alt="The Night Shift" width="320"></a> | **The Night Shift** · beta<br>A moth drinks from one Datura flower and carries pollen to another. Drawn by seven shaders that Astra (GPT 6.3) wrote.<br>[`beta/night-shift/`](beta/night-shift) |
| <a href="gallery/README.md#ecdysis---complete-metamorphosis"><img src="gallery/ecdysis/hero.jpg" alt="Ecdysis - Complete Metamorphosis" width="320"></a> | **Ecdysis - Complete Metamorphosis** · beta<br>A caterpillar takes itself apart and becomes a Painted Lady butterfly. Drawn by eight shaders that Neon (Gemini 4) wrote.<br>[`beta/ecdysis/`](beta/ecdysis) |
| <a href="gallery/README.md#path-dependence"><img src="gallery/path-dependence/hero.jpg" alt="Path Dependence" width="320"></a> | **Path Dependence** · beta<br>Pictures that remember how they got here, made with this kit's own Path plugins.<br>[`beta/path-dependence/`](beta/path-dependence) |
| <a href="gallery/README.md#3dster-plus-pack"><img src="gallery/3dster-plus-pack/hero.jpg" alt="3Dster Plus Pack" width="320"></a> | **3Dster Plus Pack** · beta<br>All 163 shaders and all 38 objects of the 3Dster plugin, one scene each: 28 decks in the order of its Shader menu.<br>[`beta/3dster-plus-pack/`](beta/3dster-plus-pack) |

<!-- gallery:end -->

Fourteen of the packs use this kit's own plugins. 3Dster and its Plus Pack run on Windows and on the
Mac; the other plugins are DLL files for Windows only. Open House, The Night Shift, Ecdysis, Path Dependence and the 3Dster
Plus Pack are mostly black without them; EarthSearch leaves one pad empty; the other eight only lose their 3D models
and schematics.
[Install a pack from `beta/`](INSTALL.md#install-a-pack-from-beta) lists what
each pack needs.

## What this is

Four things, in Resolume's own terms:

1. **A verified controller visual twin.** `APC40_Visual_QA_148.avc` mirrors
   every physical control without external media. Its matching preset makes
   buttons toggle, faders travel, knobs rotate, and hardware LEDs follow the
   APC40 mkII's actual color capabilities.
2. **Electric Zentropa.** A second on-screen APC40 mkII, made of animated
   video clips, with a controller preset for each of its two editions. The
   clips are not included: read [its section](#electric-zentropa) first.
3. **Experimental performance instruments.** Twenty-one compositions under
   `beta/`, each with its own controller preset: from the first
   audio-reactive and Orbit sets to Open House, a New Year countdown. They
   are useful building material, but their controller pairings are not part
   of the verified stable release. The Orbit manifests are in `manifests/`.
   The FFGL plugins are in `plugins/`; those of Open House, The Night Shift
   and Ecdysis are in the packs' own folders.
4. **The prompts and protocols behind them.** Ten copy-paste prompts
   so an agent does the same against YOUR composition and YOUR hardware,
   plus the crash-tested rules for letting an agent drive Avenue at all.

No external clip files are required by the stable visual twin. Its labels use a
free font that does not come with Windows:
[Barlow Condensed](INSTALL.md#2-install-the-composition).

## Repo tree

```
apc40mkii-kit/
  compositions/ APC40_Visual_QA_148.avc - verified 148-control APC40 twin
                two Electric Zentropa editions (their 270 clips are not included)
  controllers/  APC 40 MK II - Visual QA.xml - verified 203-shortcut preset
                the Electric Zentropa presets
  beta/         21 more compositions, each with its own preset
                OPERATOR_STANDARD.md - the controls that most packs share
                compositions/ controllers/ - Res React Live Gen and Orbit Gen
                lexicon/ lexicon-ii/ testcard/ nisei/ telemetry/
                  - instruments made of text
                dead-air/ dew-line/ library-hand/ studio-one/ signal-lost/
                the-manual/ the-surface/ the-mixers/
                  - packs whose 3D models and schematics need the DLL
                    files in plugins/path/ (Windows only)
                open-house/ night-shift/ ecdysis/ path-dependence/
                  - packs that need DLL files (Windows only)
                3dster-plus-pack/ - the 3Dster show (Windows and Mac)
                earthsearch/ - needs two long films that are not included,
                  and React Pulsar for one pad
                apc-colour-lab/ - try pad colors on an emulated APC40
                streamdeck-animated-v3/ - working files of Electric Zentropa
                tools/ - the scripts that build and check the packs
  plugins/      dll/ - the five React plugins, ready to copy
                path/ - 3Dster, which plays any 3D model with your music, the
                  other Path plugins, and an app that runs them without Resolume
                from-glsl/ - turns a shader into a Resolume source
  gallery/      a picture card for every photographed composition
  manifests/    orbit_gen_O1..O5.json - the five Orbit decks of July 2026 as
                machine-readable specs: per cell source, FFT
                band/gain/fallback/floor, mood notes, user slots, native
                fallbacks for custom sources
  prompts/      01-first-contact      - verify the agent<->Resolume loop (5 min)
                02-fft-starter-comp   - build a 4-layer reactive instrument
                03-apc40-layout       - agent WRITES your controller preset
                04-apc-mini-painter   - dual-surface rig + grid painter script
                05-your-clips         - curate + wire YOUR library, safely
                06-custom-ffgl        - build a plugin from the FFGL SDK
                07-orbit-gen-rebuild  - rebuild this whole set from manifests/
                08-your-topic-pack    - ANY topic -> full 4x8-bank-optimized set
                09-any-controller     - bring your own hardware; agent researches
                                        its banks/colors and maps to it
                10-apc40-v2-overnight - unattended V2 chassis + FFT build on top
                                        of the frozen 148-control visual twin
  docs/         CONTROL_LOGIC.md          - THE control law: safety rails + knob design
                CONTROLLER_VISUAL_TWIN_PLAYBOOK.md - reusable build guide + lessons learned
                APC40_Standard_Layout.md  - beta performance-layout design
                APC40_Control_Map.xlsx    - beta performance map + provenance
                APC40_Standard_Layout.png - one-page readable layout picture
                fft-recipe-card.md        - the wiring convention and why it feels alive
                stability-protocol.md     - how not to crash Avenue while an agent drives
                orbit-placards.md         - the science, scene by scene, read-aloud ready
  LICENSE       MIT
```

## Just want to play? -> [INSTALL.md](INSTALL.md)

One page: download the kit, install the visual twin, or install a pack from
`beta/` with its plugins, controller preset and audio input. No AI, no coding.

## Installing the APC40 mkII shortcuts (never done this before? read this)

The preset is just an XML file you copy into one folder, then pick from a
menu. Step by step:

1. Open [`controllers/APC 40 MK II - Visual QA.xml`](controllers/APC%2040%20MK%20II%20-%20Visual%20QA.xml)
   on GitHub and press its download button. If you downloaded the whole kit,
   you already have the file.
2. Close Resolume if it is running.
3. Open File Explorer (Finder on Mac) and go to your Documents folder,
   then into `Resolume Avenue` > `Shortcuts` > `MIDI`. Notes: if you run
   Arena the folder says `Resolume Arena`; if Windows keeps your Documents
   in OneDrive, it is OneDrive's Documents folder; if `Shortcuts\MIDI`
   does not exist yet, create it.
4. Copy the XML file into that `MIDI` folder. That is the whole install.
5. Plug in the APC40 mkII BEFORE starting Resolume, then start Resolume
   and open `compositions/APC40_Visual_QA_148.avc`.
6. In Resolume: Avenue (or Arena) menu > Preferences > MIDI. You will see
   "APC40 mkII" listed as a device. Turn it ON as an input AND as an
   output - both checkboxes. Output is what makes the pads light up.
   Close Preferences.
7. Open the Shortcuts menu > Edit MIDI. The Shortcuts panel has a list of
   presets: choose `APC 40 MK II - Visual QA` if it is not chosen already.
   Press Escape to leave.
8. Trigger column 1 once if the labels are dark.
   Buttons toggle their matching witnesses; faders move vertically; knobs
   rotate; the crossfader moves horizontally.

If something misbehaves: no lights means output was not enabled (step 6);
wrong clips launching means another app (like Ableton) grabbed the
controller first - close it and power-cycle the APC; the preset missing
from the list means the XML landed in the wrong folder (step 3).
Full troubleshooting: `controllers/INSTALL.md`. The stable control inventory
is in `docs/APC40_Visual_QA_Control_Map.xlsx` and
`docs/APC40_native_addresses.md`.

## Never coded? Start here (the from-zero path)

You do not need to program anything. You type sentences; the agent does the
clicking. Five installs-and-pastes:

1. **Resolume Avenue or Arena 7** - resolume.com (the trial works; it
   watermarks output but everything in this kit functions).
2. **Claude** - either the Claude desktop app (Cowork mode) or Claude Code
   (the terminal version) from claude.com. If a terminal scares you, use
   the desktop app - same brain.
3. **The official Resolume Arena/Avenue and Wire MCP servers** - these
   adapters ship with Resolume 7.26+ and let Claude see and drive Resolume.
   In Claude Desktop, open Settings > Extensions > Advanced settings >
   Install Extension, then choose the bundled
   `resolume_arena_mcp_server.mcpb` (Arena/Avenue) and, if you use Wire,
   `resolume_wire_mcp_server.mcpb` from the program's `mcp` folder. On
   macOS, you can double-click the same `.mcpb` bundles. Follow
   [Resolume's official MCP setup guide](https://resolume.com/support/en/mcp-servers)
   for the exact file locations. One-time setup, roughly ten minutes.
4. Start Resolume with any composition open, even an empty one.
5. Open `prompts/01-first-contact.md` from this kit, copy everything below
   the line, paste it to Claude, and watch it read your rig out loud.
   That is the whole skill. Every other prompt works exactly the same way:
   open file, copy, paste. The agent will ask before it saves anything.

## Quickstart (10 minutes to first light, if you are already set up)

1. Connect your agent to a Resolume MCP; open any comp in Avenue/Arena 7.
2. Run `prompts/01-first-contact.md`. If the reads match your screen, go.
3. Or skip the agent entirely: open
   `compositions/APC40_Visual_QA_148.avc`.
4. Install `controllers/APC 40 MK II - Visual QA.xml`; enable the APC40
   mkII as input AND output; select that preset.
5. Trigger column 1 if needed, then touch the hardware and watch the twin.

## Who this is for

VJs and tinkerers who want a controller twin without hand-building 148
layers and 203 shortcuts. The verified composition and preset work with
zero AI involved; the prompts document how to repeat the method.

## Beta performance experiments

Nine cells in the five Orbit manifests name sources that are not stock
Avenue: one uses React Pulsar, this kit's own FFGL source in `plugins/`
(CP1919 pulsar ridgelines, stateless, 7 scalar params), and eight use two
Wire patches that are not included (Golden Flicker Reel, Geometry Pattern
Maker, four cells each). Every such cell is marked `custom_source` with a
native `fallback` - the set plays without them, and the shipped Orbit
composition uses none of the three. That composition got new pictures on
25 December 2026; the manifests describe the version of July. The
audio-reactive and Orbit `.avc` files and their controller presets are retained
under `beta/`; they are not claimed as end-to-end controller-verified builds.
Prompt 06 documents the plugin build path.

### Res React Lexicon — the controller as a sentence machine

What if every pad were a word?

`beta/lexicon/` turns the whole APC40 mkII into a typographic instrument. The five pad
rows are the five slots of a sentence, stacked in the same order they appear on screen,
so the grid reads like the output:

```
THE ARCHIVE          <- top pad row     Subject
MISREADS             <-                 Verb
A BORROWED NAME      <-                 Object
::                   <-                 Mark
— — — — — — — —      <- bottom pad row  Field
```

8 subjects x 8 verbs x 8 objects = **512 grammatical sentences**, x 8 marks, over 8
typographic grounds. Every combination parses. Track Select fires a whole sentence; the
scene buttons drop a single grammar slot out of it; the faders are how present each slot
is. Every one of the 40 pads carries its own eight dials, and dial 1 runs Text Block Size
across 0.5-10 — a small turn takes one word from a line of text to the entire screen.
Field rides the bass and Mark rides the highs, while the three word rows do not follow the
music, because the sentence has to stay readable.

All 40 clips are **native Text Block** with effects that come with Avenue. No video files, no
plugins, nothing to install — 5 layers, 8 columns, 208 shortcuts.

**Not verified yet.** It was built and played through the API on Avenue 7.27.1, but the
hardware has not been in the loop — no pad physically pressed, no LED colour confirmed on
the unit. The first-test checklist is in
[`beta/lexicon/README.md`](beta/lexicon/README.md). It stays in `beta/` until it survives
a real set.

## Make your OWN pack (the actual point)

Orbit is one theme: space, told in five physics regimes. The format is the
reusable part - a pack is just five things: themed deck manifests (steal the
JSON schema in `manifests/`, it is self-explanatory), an energy-contour
column order, placards that tell the truth, a matching controller preset,
and the discipline in `docs/`. `prompts/08-your-topic-pack.md` is the
one-paste version: fill in your topic ([deep sea, fungi, Detroit techno
history, the Roman aqueducts...]) and your agent designs, builds,
FFT-wires, and controller-maps the whole set - shaped to the APC40's 4x8
pad bank from the first design decision, placards cited, energy contour
enforced. Not an APC40 owner? `prompts/09-any-controller.md` has the agent
research YOUR hardware's actual banks, buttons, and color system, derive
the grid rule for it, and author the preset to match - plus your own
stated requirements.

Claude is what this kit was built and tested with, but the prompts are
plain text and the manifests are plain JSON - any agent that can drive a
Resolume MCP can play. If you make a pack, publish it the same way this
one shipped: manifests + prompts + preset + placards, no clip files, no
personal paths. That is the whole tradition. Send a link.

## Build a controller visual twin

Start with the
[controller visual-twin playbook](docs/CONTROLLER_VISUAL_TWIN_PLAYBOOK.md).
It turns the APC40 build's failures and fixes into a reusable workflow for any
controller: inventory, manifests, specimen-first XML, a small hardware pilot,
live calibration, extreme-state QA, process hygiene, and rollback. Then give
the [any-controller execution prompt](docs/ANY_CONTROLLER_VISUAL_TWIN_PROMPT.md)
to an agent.

Choose the product deliberately: the beta 199-shortcut performance design
launches and controls a show; the stable 148-control, 203-shortcut Visual QA
preset mirrors the physical surface for diagnosis. A visual twin may
intentionally fan one raw CC into wake, opacity, and motion records. That is
not a duplicate mapping bug, and it does not replace the stricter
performance-preset rules in [Control Logic](docs/CONTROL_LOGIC.md).

The APC40 mkII reference set is the
[ready-to-open composition](compositions/APC40_Visual_QA_148.avc), the
[accepted MIDI preset](controllers/APC%2040%20MK%20II%20-%20Visual%20QA.xml),
the [control-map workbook](docs/APC40_Visual_QA_Control_Map.xlsx), and the
[native address map](docs/APC40_native_addresses.md).

![APC40 mkII visual twin](docs/APC40_Visual_Twin.png)

Open the `.avc`, install the matching XML, enable the APC40 mkII as both MIDI
input and output, and select `APC 40 MK II - Visual QA`. The composition has
148 native Text Animator clips, one per physical control, and no external
media dependencies.

## Safety, support, license

The stability protocol in `docs/` is not optional reading - every rule in it
was paid for with a real crash. Saves always require the human's explicit
confirmation; the prompts are written that way on purpose.

As-is, PRs welcome, no support promised. Everything made for this kit is under
the MIT license (see [LICENSE](LICENSE)): text, manifests, prompts,
compositions, controller presets, shaders, code and the plugin DLL files. The
DLL files also contain parts of the FFGL SDK and of GLEW, which have their own
licenses: see the [plugin page](plugins/README.md). Words that a pack quotes
from other people are not ours to license. Placard facts carry their citations
inline - corrections are the most welcome PR of all.


## Electric Zentropa

An on-screen APC40 mkII made of animated video clips: touch a control on the
hardware and its picture reacts. There are two editions, each with a
composition in `compositions/` and a preset in `controllers/`.

**The clips are not included.** Both compositions need the same 270 video
files, which are not in this repository. Without them the on-screen controls
stay empty. If you want an on-screen APC40 that needs no clips, use the
stable visual twin.

Which edition to choose:

1. **Lost Buttons** (`APC40MKII_Electric_Zentropa_Lost_Buttons`), if the
   picture matters most. Every press of a button switches its picture
   (`connectnextclip`), but the button lamps on the APC40 do not show on and
   off.
2. **True Button Toggles** (`APC40MKII_Electric_Zentropa_True_Button_Toggles`),
   if the lamps matter most. Every button is a Resolume toggle and its lamp
   shows on and off, except the eight crossfader A/B buttons, whose lamps do
   not change. In heavy use the picture can get out of step.

Faders and knobs are mapped the same way in both.

The first picture shows Electric Zentropa with its clips. The second shows the
controls as text labels with their MIDI addresses.

![Electric Zentropa performance interface](docs/Electric_Zentropa_Interface.png)
![Electric Zentropa animated controller mapping](docs/Electric_Zentropa_Animated_Mapping.jpg)

### Electric Zentropa in Motion

Three 720p videos with sound.

**Demo 1 - Performance interface**

https://github.com/user-attachments/assets/ee7890c9-cb91-4c9e-bf00-fe257dc55bb1

**Demo 2 - Animated mapping**

https://github.com/user-attachments/assets/a11cd356-343e-4407-bb1f-489c4fece759

**Demo 3 - Full controller response**

https://github.com/user-attachments/assets/cd932d0e-1d80-4dd5-ad71-44f53244eb99

### Installing the Presets

The steps are the same as for
[the visual twin](#installing-the-apc40-mkii-shortcuts-never-done-this-before-read-this),
with the edition's own `.avc` and `.xml`.
The `.avc` and the `.xml` of an edition have the same file name, but the preset
has another name inside the file. Look for both names in the list; we have not
tested which one Avenue shows.

| Edition | Name inside the preset file |
|---|---|
| Lost Buttons | `APC 40 MK II - Visual QA` |
| True Button Toggles | `APC40MKII_ELECTRIC_ZENTROPA_BUTTONPULSE_FFT_v2` |

The Lost Buttons preset has the same inside name as the preset of the visual
twin, so keep only one of those two files in the `MIDI` folder. The Lost Buttons
composition asks for another preset when it opens: choose this one by hand.

## Dedication

Electric Zentropa was finished on 20 July 2026 - **Nam June Paik's birthday** -
and is dedicated to his memory. Paik taught the machine to sing; this project
tries, in a small way, to let the controller listen back.
백남준 선생님을 기리며 (In memory of Nam June Paik).
