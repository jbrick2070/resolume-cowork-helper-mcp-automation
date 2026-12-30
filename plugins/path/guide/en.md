# 3Dster: quick guide

**Drop in any 3D model and it plays along with your music.** Free, for Resolume Avenue and Arena 7.4 or newer on Windows. The names of the knobs are English in every country; this page says what they do.

## Install

1. Close Resolume.
2. Copy `3Dster.dll` and `3DsterFX.dll` into `Documents\Resolume Avenue\Extra Effects`. With Arena the folder is `Resolume Arena`. If `Extra Effects` is missing, create it.
3. Start Resolume. **3Dster** is under Sources, **3Dster FX** under Effects.

## The first minute

1. Drag **3Dster** onto an empty clip. It turns by itself. Set **Sound From** (in the fold **Sound**) to **External** and it moves with your sound input. For music that plays in a clip of Resolume, leave it at **Composition**.
2. Press **Next Scene**. Each of the 76 scenes sets look, light and motion together.
3. Press **Next Model** for one of 38 models, or set Model to **My File** and drag your own 3D file onto **File**.
4. Press **Next Shader** for one of 163 moving pictures behind it. With **No Model** in the Model menu you see the shader alone.
5. Choose the model **Robot** and the scene **Dance Floor**. It finds the beat and dances.

## The knobs

Most knobs are in folds, such as **Sound** and **Look**. Click a fold to open it.

| knob | what it does |
|---|---|
| **Drive** | pushes the model by hand, by fader or by a band of the sound |
| **Music**, **Listen To**, **Sound From** | how much it follows the sound by itself, what it listens to (bass, mids, highs or everything), and where the sound comes from |
| **Auto** | goes on by itself through shaders, models or scenes when the music comes back in |
| **Random**, **Random Back** | another model, shader, look, colour and shape with one press, and back again. The switches in the fold **Keep** hold a part still |
| **Look**, **Skin** | the material, from chrome and glass to blueprint, and a pattern from science on top |
| **Size**, **Spin** | how large, and which way it turns. Spin stands still in the middle |
| **Explode**, **Shards**, **Split**, **Twist**, **Ripple**, **Lathe**, **Hole** | take the shape apart and bend it |
| **Copies**, **Array**, **Echo** | up to 40 copies, how they stand, and the beat running through them |
| **Object Turn**, **Object Spin**, **Copy Step** | turn every copy on its own axis, keep it turning, and turn each copy a little further than the last |
| **Scene Turn**, **Scene Spin**, **Face Camera**, **Solo** | go round the whole scene, keep every copy facing you, and show one copy alone, up front |
| **Camera** | moves by itself with the music. **Orbit** swings round the front, **Push In** comes closer and arrives on a beat, **Fly Past** passes close by, **Cuts** jumps to a new angle on a beat, and **Director** mixes them all |
| **Text**, **Font**, **Depth** | words as a solid model: what they say, the font, and how thick they are |
| **Dance**, **Play**, **Smooth** | which dance, how fast, and how softly it moves |
| **Light**, **Bright**, **Gel**, **Lamps**, **Glow**, **Hue** | light and colour |
| **Floor**, **Mirror**, **Level** | a polished stage, how much of the shader the metal shows, and how bright the shader is |

## Your own models

- `.glb` is the safest choice: colours, pictures, bones and up to eight dances come along; shape keys (morph targets) do not.
- `.gltf`, `.fbx` and `.obj` bring their colours too, when their pictures lie beside them. `.stl` is the shape alone.
- Turn text and curves into a mesh before you export, and hide the studio floor.
- A material whose name contains `screen` shows the clip or the shader.
- When a file cannot be read, the reason stands beside **File**.

## Words and shapes

- Choose **Your Words** in the Model menu and type into **Text**. `|` starts a new line. **Font** takes the name of a font on your computer.
- **Shader Letters** are the same words, filled with the shader, or with the clip in **3Dster FX**.
- A star, a heart, a ring, a bolt, a block, an arrow and a hexagon stand at the end of the menu.
- With Model on **My File**, an `.svg` drawing on **File** becomes a solid shape. First turn its text into paths and expand its clones (`<use>`).

## New Year's Eve

The six shaders of the pack **Countdown** count down to midnight on New Year's Eve and then wish a happy new year. They use the clock of your computer: check that it is right.

## Good to know

- **It does not follow the music?** In Resolume under Preferences, Audio, choose your device at **Audio Input Device** and its channels at **External Audio FFT Input**. Then set **Sound From** to **External**, or turn up **Music**.
- **The first time:** a shader that has never run on this computer may hitch for a moment. Press once through your scenes before the show, and it runs smoothly from then on.
- **3Dster FX** needs both files in the same folder.
- **Another computer:** put your model files into a folder called `models` beside the two plugin files.
- **Updates:** once a day 3Dster asks GitHub for a newer version. It sends only its version number. As with any page, GitHub also sees your internet address. Nothing is downloaded by itself. To switch it off, open the fold with the version number, under **Drive**, and press **Check: On**.
- **Removing it:** delete both files and the folder `%LOCALAPPDATA%\3Dster`.
- **Flashes:** 3Dster is made for at most three large flashes (over a quarter of the picture) a second. We check this with our own meter, not with a certified one. Look at your own show before an audience.

## In short

3D models + shaders that play your music. Drop in your own file, or start with the 38 models inside. 163 shaders, 76 scenes, 11 looks, six figures that dance on the beat. Free and open source.
