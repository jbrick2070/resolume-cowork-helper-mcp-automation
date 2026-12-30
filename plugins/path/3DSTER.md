# 3Dster

**Drop in any 3D model and it plays along with your music.** A free plugin for Resolume Avenue and Arena on Windows
and on the Mac (Resolume 7.4 or newer), with 38 models and 163 shaders inside.

`3Dster` is the source: a model on an empty clip. `3DsterFX` is the effect: the same model in front of the clip it
sits on, with that clip mirrored in its metal and bent by its glass. Keep both files together: the effect takes the
built-in models from the source.

Quick guide: [English](guide/en.md), [日本語](guide/ja.md), [中文](guide/zh.md), [한국어](guide/ko.md), [Deutsch](guide/de.md),
[Français](guide/fr.md), [Español](guide/es.md), [Português](guide/pt.md), [Italiano](guide/it.md), [Nederlands](guide/nl.md),
[Türkçe](guide/tr.md), [ไทย](guide/th.md), [العربية](guide/ar.md)

On a Mac the two files are called `3Dster.bundle` and `3DsterFX.bundle`; the [guide on the web page](https://jbrick2070.github.io/resolume-cowork-helper-mcp-automation/3dster/guide.html) shows the names for your computer.

## Install

Download the installer [**for Windows**](https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.1/3Dster-1.3.1-setup.exe) (version 1.3.1, 46 MB) or [**for the Mac**](https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.1/3Dster-1.3.1-mac.dmg) (version 1.3.1, 59 MB, macOS 11 or newer), close Resolume and open it. It finds your Resolume folder by itself.

By hand: download the zip [for Windows](https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.1/3Dster-1.3.1-win64.zip) (version 1.3.1, 48 MB) or [for the Mac](https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/releases/download/3dster-1.3.1/3Dster-1.3.1-mac.zip) (version 1.3.1, 49 MB) and unpack it.
The two files are called `3Dster.dll` and `3DsterFX.dll` on Windows, `3Dster.bundle` and `3DsterFX.bundle` on the Mac.

Close Resolume. Copy both files into `Documents/Resolume Avenue/Extra Effects` (or `Resolume Arena`). Start Resolume.
**3Dster** is under Sources, **3Dster FX** under Effects.

- If `Extra Effects` is missing, create it. `Documents` may be inside your OneDrive folder.
- **Another computer:** put your own model files into a folder called `models` beside the two plugin files there. A show that
  does not find a model at its old place looks for the same name in that folder, then among the built-in models: a missing
  `robot.obj` is replaced by the built-in Robot. Give your files names of their own.
- **Removing it:** close Resolume and delete the two files, and the folder `%LOCALAPPDATA%\3Dster` (Mac: `~/Library/Caches/3Dster` and `~/Library/Application Support/3Dster`).

## The first minute

1. Drag **3Dster** onto an empty clip. A microphone appears and turns by itself. In the fold **Sound**, set **Sound From** to **External** and it moves
   with your sound input. For music that plays in a clip of Resolume, leave it at **Composition**.
2. Press **Next Scene** a few times. Each of the 76 scenes sets the look, the light and the motion together.
3. Press **Next Model**, or set **Model** to **My File** and drag your own 3D file (`.glb`, `.fbx`, `.obj`, `.stl`) or `.svg`
   drawing onto **File**.
4. Press **Next Shader** to put one of the 163 shaders behind it. Choose **No Model** and the shader has the picture to itself.
5. Choose the model **Robot** and the scene **Dance Floor**. It finds the beat of your music by itself and dances on it.

## The knobs

Drive, Scene, Model, Shader, Auto, Random and File are always open. The rest is in folds: click the name of a fold to open it. A knob that would do
nothing just now is hidden: Array, for example, appears once Copies is up.

| knob | what it does |
|---|---|
| **Drive** | how hard the model is hit. Leave it alone, or link it to a fader or a band of the sound: between Drive and Music the stronger one counts |
| **Music**, **Listen To** | how much it follows the sound by itself, and to what: bass, mids, highs or everything. Music at 0 turns this off |
| **Sound From** | where that sound comes from. **External** is your sound input, **Composition** the music that plays in clips of Resolume, **Local** only the clip or layer it sits in. A new clip starts with Composition |
| **Desktop Audio** | Windows only, new in 1.2.0: hears whatever this computer is playing, in any program, see [Desktop audio](#desktop-audio) |
| **Scene**, **Next Scene** | 76 finished settings. A scene leaves the model, Move X, Move Y, Drive, Music, Listen To, Sound From, Play and Dance alone |
| **Model**, **Next Model** | 38 built-in models, My File, No Model, and at the end two kinds of words and seven shapes |
| **Shader**, **Next Shader** | 163 moving pictures behind the model, or on their own |
| **Auto** | goes on by itself: through the shaders of the pack, through all shaders, the models or the scenes. It waits for a moment when the music comes back in, never changes twice within 16 seconds, and stays put in silence. Off at the start |
| **Random**, **Random Back** | see [Random](#random). New in 1.2.0 |
| Keep | five switches that hold something still while Random changes the rest |
| **Look** | Real, Clay, Blueprint, Hologram, Wire, Gold, Chrome, Pearl, Points, Glass, Strings |
| **Skin** | twelve patterns from science on the surface. Oscilloscope and Spectrogram draw the music that is playing |
| **Size**, **Spin** | Spin stands still in the middle and turns either way. Even at full it never turns faster than a 45 single, and Chrome, Pearl or a skin no faster than an LP. Very large models turn more slowly still |
| Place | Turn, Tilt, Roll, Move X, Move Y, Lens |
| Shape | Explode, Shards, Split, Twist, Ripple, Lathe, Hole, Sparks, Strings |
| Copies | up to 40, as a Ring, Row, Grid, Tunnel or Swarm. Echo sends the beat through them one after another |
| **Object** | **Object Turn, Object Tilt, Object Roll** and **Object Spin** turn every copy on its own axis. **Copy Step** turns each copy a little further than the one before. **Pivot** tips it from its middle or from its feet |
| **View** | **Scene Turn** and **Scene Spin** go round the whole scene. **Camera** moves by itself with the music, see [Camera](#camera). **Face Camera** keeps every copy looking at you. **Solo** shows one copy alone, in front |
| **Words** | **Text**, **Font** and **Depth**, see [Words and shapes](#words-and-shapes) |
| Motion | Smooth, and **Dance** and **Play** for a model that can dance: which dance, and how fast (the middle is normal) |
| Light | Light, Bright, Gel, Lamps (three lights that fly round it with the music), Glow, Hue, Tint, Line, Scan |
| Stage | **Floor** (a polished stage that mirrors the model), Mirror (how much of the shader the metal shows), Shader Color, Level (how bright the shader is) |
| 3Dster 1.3.1 | The fold under Drive. Its name is the version you have; inside is whether 3Dster looks for a newer one, see [Updates](#updates) |

## Camera

A camera that moves with the music. It is in the fold **View** and starts at Off, so every show you have saved looks as it did.

| entry | what it does |
|---|---|
| **Orbit** | swings around the front in a wide arc and back. For full laps there is Scene Spin |
| **Push In** | comes closer over eight beats, arrives on a beat, stays there and draws back slowly |
| **Fly Past** | passes close by from one side to the other and tips a little to the side |
| **Cuts** | holds an angle with a slow drift, then jumps to a new one on a beat |
| **Director** | mixes all of these and rests in between. When the music comes back in after a calm, it goes straight to a close shot |

- It adds to your knobs. Turn, Tilt, Size, Move X, Lens and all the others go on working.
- It finds the beat the way the dancers do. Without a clear beat it goes on at its own speed, and in silence it only drifts.
- It cuts only together with a hit of the music, at least two seconds after the last cut.
- The more room the scene takes, the less it moves: a large model, words, many copies or a Tunnel.
- The lights stay with the stage while the camera goes round it. With **Floor** on, it stays above the floor.
- What stands behind the model does not move with it: neither a shader nor, in **3Dster FX**, the clip.
- Scenes, Random and Auto leave it alone.

## Random

Press **Random** and you get another model, shader, look, colour and shape, all at once. It only picks from what goes well together, so
you can press it in front of an audience. Whatever comes up can be saved like anything else.

- **Random Back** brings back what was there before, up to fifty presses. It appears after the first Random.
- **Keep Model, Keep Shader, Keep Look, Keep Colors** and **Keep Shape**, in the fold Keep, hold that part still. Random and Random Back both leave it alone.
- Your own file on **File**, Your Words, Shader Letters and No Model always stay. So do Music, Listen To, Sound From, Move X, Move Y and the dance.
- In **3Dster FX** the clip stays behind the model, unless you have chosen a shader there.
- The Countdown pack is left out until the last day of the year.
- **Next Scene** goes on from the scene you were at.
- It changes the picture less than three times a second, however fast you press or whatever it is linked to.

## Desktop audio

Windows only. Switch on **Desktop Audio** in the fold Sound, and 3Dster follows whatever this computer is playing: a browser, a
music program, a DJ program. No cable program is needed. **Sound From** is hidden then.

- It hears the device that Windows plays to, also after you plug in headphones.
- It cannot hear a program that plays through ASIO or has the sound card to itself: use Sound From, External there.
- The sound is only measured, on this computer. Nothing is recorded, kept or sent.
- All clips share one listener, and it stops a few seconds after the last one that uses it.

## The packs

The shaders are sorted into twelve packs. Inside a pack they stand in the order of a set. Tap **Next Shader** and every step is a
clear change of colour and energy. The Time pack runs from the first sundial to midnight. Scenes and models are sorted the same way.

| pack | shaders |
|---|---|
| **TV** (28) | Magnet, Sinogram, Paper Birds, Electron Eye, Video Wall, Counterfield, Antiquity on Air, Eye To Eye, Composite, Satellites, Thousand Windows, Talking Head, Hold the Echo, Wipe, Head Drum, Third Yoke, Signal Loom, X-Ray Hand, Genlock, Color Under, Two Eyes, Lens, Seven Inputs, Degauss, Eight Windows, Feedback, Video Tape, Channels |
| **Sound** (13) | Strobe Platter, Timecode, Afterglow, String Garden, Needle, Side B, Patch Bay, Ripe Microphone, Wax Cylinder, Optical Sound, Piano Teeth, Record Cutter, Four Formats |
| **Circuit** (10) | Electron Gun, Switchboard, Oscillator, Colorizer, Core Memory, Summing Amp, Wavefolder, Transistor Ladder, Schematic, Ladder Filter |
| **Machine** (9) | Cantilever, Thirty-Two Lines, Iron Interlace, Flip Sign, Reed Wheel, Robot Hand, Shadow Walker, Loose Tape, Robot Arms |
| **Stage** (9) | Theatre, Night Room, Puppet, House Party, Moving Walkway, Behind The Curtain, Water Screen, Event Score, Dance Steps |
| **Paper** (9) | Low Water, Electron Brush, Marbled Ink, Letterpress, Silver Bath, Brush Stroke, Spin, Rollers, Cut Landscape |
| **World** (11) | The Night Watch, Borrowed Sky, Three Departures, Night Side, Umbrella, Tower Bay, Solar Eclipse, Weather Map, Satellite Relay, Aqueduct, Shoals |
| **Space** (13) | Regolith, Nine Eyes, Burnt Sienna, Hot Junction, Three Scars, Seven Roots, Five Ears, Featherweight, Tiger Stripes, Switchback, Keeler Cut, Narrow Gate, The Far Shore |
| **Time** (11) | Long Shadow, Water Clock, Stone Calendar, Under The Tree, A Year Of Sun, Song Sand, Scratched Film, Missing Frames, Radar Echo, Dreamed Hands, Countdown Clock |
| **Life** (25) | Comb Jelly, Gilded Loss, Nerve, Hawk Moth, Squid Skin, Walking Motor, Spiral Aloe, Blood Hunt, Water Sense, First Tide, Leaf Pores, Wing Scales, Heart, Manta Rays, Breathing Tree, Cell Sorting, Night Flower, Family Tree, Koi Tanks, Mycelium, Living Crystal, Coral, Leaf Vein, Labyrinth, Spores |
| **Matter** (19) | Aftercurrent, Leaded Glass, Magma, Incense, Seahorse, Torn Cloth, Wavefront, Coral Lace, Quicksilver, Courtyard, Borrowed Gravity, Ripple Yard, Filament, Slate, Honeycomb, Marbled Paper, Deep Zoom, Dendrite, Current |
| **Countdown** (6) | Sky Lanterns, Mirror Ball, Midnight Tubes, Sixty Stones, Last Glass, Long Fuse |

Most of them show how a real thing works. Record Cutter cuts your music into the lacquer, Video Tape writes it in slanted
tracks, the capacitor of the Oscillator charges and flips, and in Nerve the signal jumps from gap to gap.

**Countdown Clock** shows the time of your computer. In the last hour of the year it counts down, in the last minute the seconds
fill the picture, and at midnight it turns into the new year by itself. Check that the clock of your computer is right.

**The Countdown pack** is six ways to wait for midnight on New Year's Eve: a glowing fuse, neon tubes, a mirror ball, champagne, dominoes
and lanterns. They show the days, hours, minutes and seconds that are left, in the last minute only the seconds, large, and
after midnight HAPPY NEW YEAR for twelve hours. They work every year. Auto leaves them out until the last day.

The models Television, Buddha, Camera Robot, President and Screen Globe have screens that are switched on: with nothing chosen under
Shader they show twelve programmes of their own, and with a shader they show that one.

## The dancers

| model | Dance 1 to 5 |
|---|---|
| Robot, Alien, Fox, Moth | Groove, Robot, Jump, Moonwalk, Arm Wave |
| Astronaut | Hello, Float, Moon Hop |
| Tentacle | Sway, Curl, Snake |

They look for the beat in the last ten hits of what **Listen To** hears, and step on it. No BPM is needed. Between about 83 and
166 beats a minute every beat is a step; slower and faster music is danced in double or half time. Without a clear beat they
go on at the speed of Play. Your own animated model does the same when its animation is a whole number of half seconds long;
any other keeps its own time, and the music pushes it.

## Your own models

Your logo, your mascot, a scan, a download: set **Model** to **My File**, then drag the file onto **File**, or pick it there. It turns, jumps and lights up with the
music by itself. Then choose a **Look**, and try Explode, Shards, Copies and Echo.

| file | what comes along |
|---|---|
| `.glb` | colours, pictures, bones, dances (at most eight; no shape keys, also called morph targets). **The safest choice.** Draco and meshopt compression are fine |
| `.gltf` | the same, as long as its other files lie beside it |
| `.fbx` | colours, pictures, bones, dances (at most eight; no shape keys). Files from before 2006 are not read |
| `.obj` | colours and pictures. The `.mtl` and the pictures must lie beside it, or in a folder called `textures`, `tex`, `maps` or `images` (beside it or one folder up) |
| `.stl` | the shape alone, in white. Good for logos: choose Gold, Chrome or a Skin |
| `.svg` | a drawing, made into a solid shape |

- Text and curves have to be turned into a mesh before you export them. In an `.svg` turn the text into paths, and expand (unlink) clones and symbols (`<use>`): they are not drawn.
- Pictures of a model can be PNG, JPEG, TGA or PSD, and WebP or TIFF where Windows can read them (on the Mac always). KTX2 is not read.
- A scene fills the picture with everything in it: hide or delete a studio floor before you export.
- 3Dster looks for pictures beside the model, in `<model name>.fbm`, and in `textures`, `tex`, `maps` or `images` (also one
  folder up). A path written in the file counts only if it leads further down from the model's folder.
- Files with a million triangles work. They are thinned to about 250,000 while they load, on a thread of their own, and the
  result is kept in `%LOCALAPPDATA%\3Dster\ready`, on the Mac in `~/Library/Caches/3Dster/ready` (3 GB at most), so the next time is quick. You can delete that folder at any time.
- Saved the model again? Pick the file again and the new version comes in, while the clip plays.
- A material whose name contains `screen` shows a picture: the clip in 3Dster FX, the chosen shader in 3Dster. Call it `screens`
  when every screen has UVs of its own.
- When it cannot read a file, the reason stands beside **File**, and the last model stays.

## Words and shapes

Choose **Your Words** in the Model menu and type into **Text**. What you type becomes a solid model that turns, jumps and takes every Look like any other.

- `|` starts a new line.
- **Font** takes the name of a font on your computer, for example `Impact`. Left empty, it is Arial Black.
- **Depth** makes the letters thinner or thicker while they play.
- **Shader Letters** are the same words with a picture on their front: the chosen shader, or the clip in 3Dster FX.
- The sides are dark, so words can be read in front of anything.
- After Your Words and Shader Letters come Star, Heart, Ring, Bolt, Block, Arrow and Hexagon. **Next Model** goes through these nine by themselves.
- A show opened on another computer needs the same font there.

## Updates

Once a day 3Dster asks GitHub whether there is a newer version. If there is, a button such as "1.2.0 is out" appears that opens our page. Nothing is
downloaded or installed by itself, and the picture never changes.

**What is sent:** the version number of your 3Dster, and nothing else. As with any web page, GitHub sees your internet address.
If GitHub does not answer, 3Dster asks again after an hour.
**To switch it off:** press **Check: On** in the fold with the version number, under Drive. It then says "Check: Off", for every show, as long as you use the same account on this computer.

## Good to know

- **Only a shader, no model:** choose **No Model** in the Model menu. It is the second entry.
- **Shortcuts:** every menu can have a key or a pad for next, previous or a random entry, in Resolume's own shortcut editor.
- **It does not follow the music?** In Resolume under Preferences, Audio, choose your device at Audio Input Device and its
  channels at External Audio FFT Input. Then set **Sound From**, in the fold Sound, to External.
- **The first time:** a shader that has never run on this computer may hitch for a moment. Press once through your scenes before
  the show, and it runs smoothly from then on, also after a restart.
- **No sound input?** Turn Music down and link Drive to anything Resolume offers: a fader, an envelope, or BPM Sync.
- **Floor** needs something solid seen from the front or from above. It does nothing for Blueprint and Strings, for a Tunnel or
  a Swarm, and from below. Under a Grid only the lowest row is mirrored. Lamps, Sparks and Strings have no mirror image.
- **Hole** at full removes the whole model.

## Flashes

3Dster is made for at most three large flashes (over a quarter of the picture) a second. We check this with our own meter,
not a certified one: it tries a number of ways of linking the knobs, not every one, and glittering detail does not count
there. Look at your own show before an audience. Other effects on the same clip can still flash.

## Questions and faults

Tell us on <https://github.com/jbrick2070/resolume-cowork-helper-mcp-automation/issues>: what you did, what you saw, the version of
Resolume and the graphics card. If a file does not load, add the reason that stands beside **File**.

## What is in it

All 163 shaders were written for this project with AI models: 78 by Astra (GPT-6.3, in Codex), 73 by Claude and 12 by
Neon (Gemini 4, in Antigravity). Astra also designed the skins and many of the scenes, and Neon made the drawing faster and
had the idea of taking the spectrum straight from Resolume. Of the 38 models, 21 were built by our own scripts (`models/`), two were made with
Meshy from our own pictures (Microphone, Record Hand), two join a Meshy figure with our own televisions (Buddha, President: nobody
in particular), and eight are the author's own (Trumpet, Neon Tower, Robot, Astronaut,
Tentacle, Alien, Fox, Moth). Five come from [NASA's free 3D models](https://github.com/nasa/NASA-3D-Resources), with the logos painted
over: Voyager and Lunar Module (NASA/Michael D. Carbajal), Gold Telescope (the James Webb Space Telescope, NASA/Christopher R. Meaney), Mars Rover
(NASA/Jet Propulsion Laboratory) and Radio Dish (NASA/Ames Research Center). NASA does not endorse this plugin. The dances were written by hand for this plugin (`models/dance.py`), without motion capture.

Third-party code: [FFGL SDK](https://github.com/resolume/ffgl), GLEW, cgltf (MIT), stb (MIT or public domain), meshoptimizer (MIT), ufbx (MIT), Draco (Apache 2.0). Their licenses
are in `third_party/` and beside the kit.
