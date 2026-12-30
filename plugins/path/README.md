# Path

Fourteen FFGL plugins for Resolume Avenue and Arena (Windows, 64-bit; 3Dster and 3Dster FX also for the Mac), and Path Player, a small app that runs
them without Resolume. The shaders were written for this repository, after working through a shader course; none of its code is here.

| plugin | what it does |
|---|---|
| **3Dster**, **3Dster FX** (effect) | any 3D model, playing along with the music: [its own page](3DSTER.md) |
| Path Picture | a still picture or a schematic that draws itself and glows with the bass |
| **Path One** (effect) | everything below in one plugin. Its Picture menu starts at Input, which treats the clip it sits on, and goes on to the five generators. Sort, Relief and Echo are switches |
| **Path One Source** | the same, listed under Sources, for an empty clip |
| Path Signal | 162 shaders: television, records, circuits, machines, stage, paper, the world, time and living things. The same ones are in 3Dster |
| Path Field | noise that looks up noise, lit as a surface |
| Path Cells | Voronoi cells, from a strict grid to a crowd |
| Path Escape | Julia sets that never leave the interesting part |
| Path Reaction | reaction-diffusion: spots, worms, labyrinths, waves |
| Path Swarm | 262,144 walkers that follow the trail they leave |
| Path Echo (effect) | feedback, bent by a second, slower feedback |
| Path Relief (effect) | reads brightness as height and lights it |
| Path Sort (effect) | sorts rows or columns of pixels by brightness |

An FFGL plugin is registered as a source or as an effect, never both, so Path One comes as two files made from one source.

## Install

Copy the `.dll` files from `bin/` into `Documents/Resolume Avenue/Extra Effects` and restart Avenue. To take only the
all-in-one, copy `PathOne.dll` and `PathOneSource.dll`. The composition
[Path Dependence](../../beta/path-dependence/README.md) needs the other eight.

Every plugin starts with **Drive**. Link it to an FFT band and the picture follows the music. **Palette** slides through six
inks: iron, madder, ultramarine, verdigris, sulphur, silver. In Path One each stage has its own Drive, which says how much of
the shared one it gets.

## Path Player

`bin/PathPlayer.exe` opens the forty looks in `looks.txt`, one a line, and listens to what the computer is playing. An APC40
mkII works if you plug it in before you start the app: the pads are the looks.

| key | does |
|---|---|
| Left / Right | previous, next look |
| M | nudge every knob a little |
| S | save the look to `looks.txt` |
| P | save a picture |
| Space, B, F, Tab | pause, blackout, full screen, hide the panel |

Installing, building or downloading the player again can replace `looks.txt`: keep a copy of your saved looks first.

Drag a slider to set it. Click the number beside it to hang it on a band of the music; the wheel sets how much.

```
PathPlayer --shot "Path Escape Palette=0.6 | Path Relief" --out shot.png
PathPlayer --flash "3Dster Model=2 Drive=0~bass:1"      does it flash more than three times a second over a quarter of the picture? With a Camera it watches longer
PathPlayer --again "3Dster Model=2"      start and close a clip 240 times: does memory stay behind?
PathPlayer --test       every plugin: extremes, resizing, GL state, leaks, every knob does something
PathPlayer --compare    Path One draws what the separate plugins draw, pixel for pixel
CameraTest             the camera of 3Dster by itself: when it cuts, how fast it turns, whether it arrives on the beat. Built with --target CameraTest
TabTest FILE.dll      changes tabs faster than a hand can: some threads close clips while others read the knobs. Built with --target TabTest
python tools/strict.py    every shader through the reference compiler: other makers' cards refuse what Nvidia's lets pass
PathPlayer --describe > plugins.json      the list of plugins and knobs for the builder, beta/tools/resolume_build
```

`--test` judges each knob by one picture. It can say that a knob does nothing when it only acts now and then or on a few
pixels, as Judder and Dust in React Gate do.

## Build

Needs Visual Studio 2022 Build Tools, CMake, and Resolume's [FFGL SDK](https://github.com/resolume/ffgl): clone its master
branch into a folder `ffgl` at the top of this repository (`../../ffgl` from here) and run `git checkout b1afaf9` in it.
Newer SDK commits have not been tried. Then, in this folder:

```
cmake -S . -B build -A x64
cmake --build build --config Release
cmake --install build --prefix .
```

The paths on this page are those of the public kit. In the folder the kit is made from, the packs are in `packs/`, not
`beta/`, and `resolume_build` is at the top, not in `beta/tools/`.

## For the next plugin

Avenue draws a new plugin's thumbnail in a second GL context and destroys that instance from its main one. Framebuffers and
vertex arrays are numbered per context, so a plugin that deletes its own there deletes Avenue's: the whole output goes flat
until a restart, once, right after installing. `PathPlugin::DeInitGL` checks which context it is in, and `--test` repeats
the sequence.

## License

The DLLs contain parts of the FFGL SDK, and the DLLs and Path Player contain GLEW 2.1.0. Their licenses are in
[`LICENSE-FFGL.md`](../LICENSE-FFGL.md) and [`LICENSE-GLEW.txt`](../LICENSE-GLEW.txt).
