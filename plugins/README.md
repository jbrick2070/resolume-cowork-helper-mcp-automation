# plugins/ - this kit's own Resolume plugins (source + DLLs)

Extra sources and effects for Resolume Avenue and Arena 7, as FFGL plugins
(the plugin format that Resolume uses). Everything here is for 64-bit
Windows; 3Dster and 3Dster FX are also there for the Mac. There are three groups:

| Group | What it is | Where |
|---|---|---|
| React plugins | five plugins: four imitate old film and video machines, one draws a pulsar | this page; DLLs in [`dll/`](dll) |
| Path plugins | fourteen plugins: [3Dster](path/3DSTER.md), which plays any 3D model with your music, and noise, cells, fractals, particles, feedback, pixel sorting and schematics; and Path Player, an app that runs them without Resolume | [`path/`](path/README.md); DLLs in [`path/bin/`](path/bin) |
| From GLSL | a tool that turns a GLSL shader into a Resolume source | [`from-glsl/`](from-glsl/README.md) |

Three packs bring their own plugins, made with that tool:
[Ecdysis](../beta/ecdysis/README.md),
[The Night Shift](../beta/night-shift/README.md) and
[Open House](../beta/open-house/README.md). [INSTALL.md](../INSTALL.md) says
which pack needs which DLL files.

## The React plugins

Five custom FFGL plugins, written with an AI agent driving the build
([prompt 06](../prompts/06-custom-ffgl.md) documents the method). They come
as ready-to-use DLLs and as full source.

| Plugin | Type | One line |
|---|---|---|
| React Pulsar | SOURCE | 1967 - stacked ridgelines, like the famous plot of the pulsar CP1919; 7 FFT-linkable params |
| React Video Music | SOURCE | 1977 - Atari Video Music: diamonds, bars and rectangles |
| React Gate | EFFECT | 1895 - a film projector's gate: weave, judder, dust and flicker, plus old film stock and grain |
| React Anamorphic | EFFECT | 1953 - a CinemaScope lens: blue streaks, stretch, color fringes, slow breathing |
| React Scanline | EFFECT | 1972 - Rutt/Etra: redraws the picture as lines and pushes them up where it is bright |

Every parameter, its default and suggested FFT links:
[`REACT_OPTICS_NOTES.md`](REACT_OPTICS_NOTES.md).

## Install the DLLs (no coding)

1. Copy the DLLs from `dll/` into `Documents\Resolume Avenue\Extra Effects\`
   (Arena: `Documents\Resolume Arena\Extra Effects\`; create the folder if
   missing). The Path plugins, from `path/bin/`, go into the same folder.
2. RESTART Resolume - it only scans Extra Effects at startup.
3. Sources appear under Sources ("React Pulsar", "React Video Musi" - the
   16-char display limit trims the last one); effects under Video Effects.

SmartScreen may warn on unsigned DLLs - that is expected for community
plugins.

All ready-made DLLs in this repository (these five, the ones in `path/bin/` and
those in the packs' `plugins` folders) were built on 30 December 2026 from the
sources beside them. Take these if you copied older ones: with those, Resolume
could crash when you changed tabs quickly. Names, knobs and menus are the same,
so your shows open as before. Some pictures move a little differently: the
animated React plugins now run at the right speed at every frame rate, and fast
music no longer makes them flash: a knob that brightens the picture still jumps
with a hit, but at most about three times a second, and falls softly. That goes
for the five React plugins, the plugins of the packs, Path Field, Path Cells,
Path Escape, Path Picture and Path Relief. All 42 passed our own tests, in which
clips are opened, drawn, turned and closed on several threads at once. The shows
Ecdysis, The Night Shift, Open House and 3Dster Plus Pack were also played in
Avenue 7.29 on Windows, with two to three tab changes a second.

## Build from source

This is for the five React plugins. Their project files do not build inside
this repository: they use the source code of Resolume's FFGL SDK and import
`..\..\deps\glew.props` from it. So build inside a copy of the SDK:

1. Clone the SDK, [github.com/resolume/ffgl](https://github.com/resolume/ffgl),
   and run `git checkout b1afaf9` in its folder. This is the master branch of
   June 2023; newer commits have not been tried. The 2.2 release is older than
   the GLEW files that these projects need.
2. Copy the five `React...` folders and `path/src/Main.cpp` from here into the
   SDK's `source/plugins/`. `Main.cpp` takes the place of the SDK's `FFGL.cpp`:
   with that one, Resolume can crash when tabs are changed quickly.
3. Copy the `.vcxproj` files from `build/` into the SDK's `build/windows/`.
4. Open "Developer Command Prompt for VS 2022" (part of Visual Studio 2022
   and of its Build Tools; you need the C++ tools), go to the SDK folder and
   build the plugins one by one, for example:
   `MSBuild build\windows\ReactPulsar.vcxproj /p:Configuration=Release /p:Platform=x64`
5. The DLL is in the SDK's `binaries\x64\Release\`. Install it as above.

On 25 December 2026 these steps built all five plugins.

Rules the React plugins follow, good for a first plugin of your own too:
GLSL 410 single pass, x64 Release static CRT, display names 16 chars max
(React Video Music has 17, so Resolume cuts its last letter), 0-1 scalar
params only (Resolume's FFT link drives one band per param), stateless
rendering (no picture is kept between frames).

## Known quirk

On some rigs, a plugin instance created MID-session renders black while
its thumbnail looks fine; instances created at composition load render
correctly. If a freshly added plugin cell is black: save, restart
Resolume, and it renders. Gigs always load the comp fresh, so live use is
unaffected. This was seen with the July build. The December build has a fix
that may cure it; that has not been checked in Avenue.

## License

The plugin code in this folder: MIT (this repo's LICENSE).
Built with the FreeFrame FFGL SDK - its BSD 3-Clause license is reproduced
in `LICENSE-FFGL.md` and covers the SDK portions linked into the DLLs, as
its redistribution terms require. Every plugin DLL in this repository, and
Path Player, also contains GLEW 2.1.0 (Nigel Stewart, Milan Ikits, Marcelo E.
Magallon, Lev Povalahev); its license is in
[`LICENSE-GLEW.txt`](LICENSE-GLEW.txt). Not affiliated with or endorsed by
Resolume or FreeFrame.
