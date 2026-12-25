# From GLSL to Resolume

Write a fragment shader, get a Resolume source. No C++ and no Wire.

```
python plugins/from-glsl/make.py packs/<pack> --prefix N --credit "who wrote it"
```

reads `packs/<pack>/shaders/*.glsl` and writes `plugins/*.dll` and `plugins.json` beside them. Copy the DLLs into
`Documents/Resolume Avenue/Extra Effects` and restart Avenue. `resolume_build` finds `plugins.json` by itself, so the pack
can use the shaders by name.

## The contract

```glsl
// name: Short Name                               1 to 15 characters
// params: Scale=0.4 Speed=0.3 "Wall Width"=0.2   up to 9, from 0 to 1
// memory: half                                   off, half or full
// steps: 4                                       1 to 8, only with memory
uniform float Scale, WallWidth;
out vec4 fragColor;
void main() { fragColor = opaque( vec3( uv, Drive ) ); }
```

- `common.glsl` is put in front: `uv`, `Size`, `T`, `Drive`, noise, curl, lighting, OKLab ramps, dithering.
- `Drive` is added as the first parameter. Link it to an FFT band.
- `T` is seconds times 2 x Speed, integrated, so turning Speed never jumps.
- `Left` is the seconds until the next 1 January, 00:00 on the PC's clock. It runs on below zero for twelve hours after.
  A parameter named `Trim` moves midnight by up to 60 s either way (0.5 is the PC's clock), to match a DJ's or a TV's.
  With one named `Rehearse` above 0.5, every second full minute is midnight, for practice.
- `Year` (an int) is the year that 1 January begins.
- Memory needs a second file, `<slug>.step.glsl`: it reads `sampler2D State`, writes `next`, and runs `steps` times per
  1/60 s. `Frame` counts from 0; seed on 0.

## See it without Resolume

`render.py` and `shaderlib.py` go beside a folder's `shaders/`: `python render.py` (needs `moderngl`, `numpy`, `Pillow`).
Path Player runs the finished DLLs: `PathPlayer --plugins <folder> --shot "Short Name Scale=0.7"`, and `--test` with
`PathCells.dll` in the same folder.

Needs Visual Studio 2022 Build Tools, CMake and the FFGL SDK in `../../ffgl`. Windows only.
