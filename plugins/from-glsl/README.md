# From GLSL to Resolume

Write a fragment shader, get a Resolume source. No C++ and no Wire. Windows only.

```
python plugins/from-glsl/make.py beta/<pack> --prefix X --credit "who wrote it"
```

Run it at the top of this repository. It reads `beta/<pack>/shaders/*.glsl` and writes `plugins/*.dll` and `plugins.json`
beside `shaders/`. In that `plugins/` folder it deletes only what is its own: the DLLs that `plugins.json` listed and that
are not built any more (a shader was renamed or removed), and the linker's `.lib`, `.exp` and `.pdb` files beside the DLLs
it knows. Folders and other files stay. Copy the DLLs into
`Documents/Resolume Avenue/Extra Effects` and restart Avenue. The builder, `beta/tools/resolume_build`, finds `plugins.json`
by itself, so the pack can use the shaders by name.

`--prefix` is the letter that the plugins' ids start with. Give every pack its own: Ecdysis has N, The Night Shift Q and
Open House K. The tool refuses A, F, H, J, M, P, R and S.

Needs Python 3, Visual Studio 2022 Build Tools, CMake, and Resolume's [FFGL SDK](https://github.com/resolume/ffgl): clone
its master branch into a folder `ffgl` at the top of this repository and run `git checkout b1afaf9` in it. Newer SDK commits
have not been tried.

The paths on this page are those of the public kit. In the folder the kit is made from, the packs are in `packs/`, not
`beta/`, and `resolume_build` is at the top, not in `beta/tools/`.

## The contract

```glsl
// name: Short Name
// params: Scale=0.4 Speed=0.3 "Wall Width"=0.2
uniform float Scale, WallWidth;
out vec4 fragColor;
void main() { fragColor = opaque( vec3( uv, Drive ) ); }
```

- `name` has 1 to 15 characters. `params` lists up to 9 knobs and their defaults, from 0 to 1. A name in quotes can have a
  space; in the shader it has none: `WallWidth`. Write nothing else on these lines.
- `common.glsl` is put in front: `uv`, `Size`, `T`, `Drive`, `Left`, `Seconds`, `Year`, noise, curl, lighting, OKLab ramps,
  dithering and digits. Do not declare these again, or the shader does not compile.
- `Drive` is added as the first parameter. Link it to an FFT band.
- `T` is seconds times 2 x Speed, integrated, so turning Speed never jumps.
- `Left` is the seconds until the next 1 January, 00:00 on the PC's clock. It runs on below zero for twelve hours after.
  With a parameter named `Cue` above 0, midnight comes Cue x 60 seconds after the clip was launched instead: for a DJ whose
  clock is off, and for practice.
- `Seconds` (an int) is `Left` rounded up, and exact. Use it for a clock: `Left` is a float, and a year ahead it moves in
  steps of two seconds.
- `Year` (an int) is the year that 1 January begins.
- Memory is for a picture that grows out of the one before. It takes two more lines, `// memory: half` (half size, or `full`)
  and `// steps: 4` (1 to 8), and a second file, `short.step.glsl` beside `short.glsl`. The second file declares
  `uniform sampler2D State`, `uniform int Frame` and `out vec4 next`. It reads the old `State`, writes the new one to `next`,
  and runs `steps` times per 1/60 s. `Frame` counts from 0; seed on 0. `short.glsl` reads `State` too, to show it.

## See it without Resolume

Copy `render.py`, `shaderlib.py` and `common.glsl` into the pack folder, beside `shaders/`, and run `python render.py` there
(needs `moderngl`, `numpy`, `Pillow`). It writes pictures of every shader into `renders/`.

[Path Player](../path/README.md) runs the finished DLLs: `PathPlayer --plugins <folder> --shot "Short Name Scale=0.7"`, and
`--test` with `PathCells.dll` in the same folder.

## License

Every DLL made with this tool contains parts of the FFGL SDK and GLEW 2.1.0. Their licenses are in
[`LICENSE-FFGL.md`](../LICENSE-FFGL.md) and [`LICENSE-GLEW.txt`](../LICENSE-GLEW.txt); pass them on with your DLLs.
