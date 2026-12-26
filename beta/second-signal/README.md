# Second Signal

What would a bridge look like if it had to fly like a bird? These four original GLSL 4.10 studies turn familiar video processes into things a performer can play. The swifts lend motion to a city, two copies of a pond trade detail for gold, delay moves a mechanical sculpture, and two currents exchange their printed wakes.

**[Open the gallery](docs/index.html)** from a local copy · [Watch the 48-second reel](renders/second-signal.mp4) · [Browse the shader files](shaders/) · [Read the measurements](check.json)

![Four moments per piece at 1, 4, 7 and 10 seconds, in running order](renders/phases.png)

## Play the set

Open `docs/index.html` in a WebGL 2 browser. The gallery includes the shader text locally so it works offline. Use **1–4** to switch pieces, **Space** to play or pause, **F** for fullscreen, and **C** for a slider between two full-resolution stills at exactly the same instant. Drag toward the right to reveal silence. **3D object** puts a rotating silver knot in front of the live picture and uses that picture for its reflections.

**Demo FFT** supplies synthetic levels without playing music. **Silence** zeros both the bands and the history. **Mic** asks for local microphone access and analyzes the input in the browser. Select Silence or Demo FFT to stop the microphone. If the browser blocks microphone access from a file, serve the pack locally with `python -m http.server 8080 --bind 127.0.0.1` and open [the local gallery](http://127.0.0.1:8080/docs/). Auto adjusts the live resolution between 288p and 1080p. Use the resolution menu to lock it. On slower machines the reel gives a smoother preview.

The silent H.264 reel devotes twelve seconds to each piece. Its pictures use changing synthetic spectra. All images come from the shaders.

### 00:00 · [Borrowed Sky](shaders/01_borrowed_sky.glsl)

[Quiet](renders/01_borrowed_sky_quiet.png) · [Loud](renders/01_borrowed_sky_loud.png) · 6.2 seconds

Follow the train onto the bridge. When the swifts cross a tower, the stone and steel lift off with them. Each block measures how far the flight path has moved over a different interval and uses that vector to look up the city. The water reflects the displaced print. Bass widens the flock and extends the displacement. Mids bend its path, and highs spread the wings and light the broken reflections. Short, separated sounds leave holes in the wake.

### 00:12 · [Gilded Loss](shaders/02_gilded_loss.glsl)

[Quiet](renders/02_gilded_loss_quiet.png) · [Loud](renders/02_gilded_loss_loud.png) · 1 second

Two koi are drawn twice. The fine pass maps overlapping scales and fin rays along an elliptical swimming path. A second evaluation samples block centres and quantizes brightness and colour separately. Where the two images disagree, gold replaces the lost detail. Each block reads a past pitch to decide how many brightness levels survive. Play low sounds for tail motion, mids for the fins and highs for the flash of gold on an individual scale.

### 00:24 · [Cantilever](shaders/03_cantilever.glsl)

[Quiet](renders/03_cantilever_quiet.png) · [Loud](renders/03_cantilever_loud.png) · 6 seconds

Thirty-eight ivory and copper pairs turn on a common spindle. Their pitch readings arrive 24 columns apart, or 400 ms at 60 updates per second. Watch the brass slides after a single note. Each slides one way on arrival and back the other way on the delayed reading. Bass twists the pairs apart, mids change the apertures and highs light the markers. The helix gradually unwinds and winds again. Three subpixel rays sample cut metal, neighbouring shadows and studio reflections.

### 00:36 · [Aftercurrent](shaders/04_aftercurrent.glsl)

[Quiet](renders/04_aftercurrent_quiet.png) · [Loud](renders/04_aftercurrent_loud.png) · 1 second

Two pleated sheets drift in opposite currents. Each receives a rotated, colour-swapped copy of the previous picture. Five-pixel blocks and 21 channel values leave a rough edge in that return. Bass and mids steer and tint the cool and warm plumes. They cross over after 35 and 43 columns, tightening the opposite plume. Highs reveal grains caught in the flow. End a sustained sound abruptly and watch the wake outlive it.

## Host contract

Use one opaque full-screen pass per file. The shader models video processing in GLSL. Running it needs no hardware codec, footage, model or tempo input. These are source files for a compatible host. No Resolume plug-in installation or composition change is included.

| Binding | Supply |
|---|---|
| `uv`, `Size` | Lower-left origin, UVs in 0–1 and framebuffer dimensions in pixels. Composed for 16∶9. |
| `Time` | Monotonic seconds. Keep the clock running through silence. |
| `Bass`, `Mids`, `Highs` | Three FFT envelopes from 0 to 1. Use smoothing appropriate to the performance. |
| `Sound` | 64 × 32 texture. Red stores amplitude in 0–1. Low pitches start at row 0. Add columns toward +x, wrapping after 63. The intended update rate is 60 Hz. Bind a zero-filled texture in silence. |
| `SoundNow` | Float at the centre of the newest column, `(head + 0.5) / 64.0`. Every study wraps integer history reads explicitly. |
| `Last` | For Aftercurrent, swap two separate RGBA8 textures, linear filtered and clamped to the edges. Start black. Binding black every frame gives clean, independent plumes. Feedback decay is per frame, so lower frame rates lengthen the trails in seconds. |
| `Image`, `color` | The optional image is unused. Output alpha is one. The compiler may discard inactive uniforms. |

To put a mesh in front, draw the background first with depth writes off. Retain its colour for feedback, then render the mesh with depth testing on a separate target. This keeps the foreground out of the returned picture.

## Verification

[Full data](check.json) · [Test program](check.py) · [Renderer](render.py)

Desktop OpenGL 4.1 on an NVIDIA GeForce RTX 5080 Laptop GPU, driver 621.47. Per-draw GPU timers at 1920 × 1080 over 120 draws after 48 warm-ups, with a moving simulated spectrum. These figures exclude readback, the viewer, foreground and encoding.

| Study | Median ms | 95th percentile ms | Largest simultaneous flash-pair area |
|---|---:|---:|---:|
| Borrowed Sky | 0.643 | 0.672 | 1.82% |
| Gilded Loss | 0.318 | 0.335 | 2.91% |
| Cantilever | 0.860 | 0.933 | 2.19% |
| Aftercurrent | 0.267 | 0.270 | 1.95% |

The 2 ms goal held for the reported medians and 95th percentiles. During a separate wider timing sweep, isolated Cantilever draws reached 4.87 ms. Allow headroom.

Each piece changed when tested with any one band muted and when older history was erased while preserving the newest column. Identical inputs repeated exactly. Rotating the same history to columns 63, 0 and 31 produced identical RGB8 frames.

The motion screen sampled three eight-second passages per shader at 384 × 216 and 60 Hz. Inputs were silence, a moving spectrum and 6 Hz full-scale gating. It paired opposing changes of at least 0.10 in linear luminance within 15 frames, then counted pairs covering at least a quarter frame in rolling one-second windows. No tested window crossed the three-flash limit. This limited luminance screen cannot certify a live mix or every possible input. All four were viewed in Chrome with the mesh. Testing used synthetic sound. A physical microphone and Resolume were not tested.

To reproduce from this folder with Python, ModernGL, NumPy and Pillow installed, run the following commands. The reel also needs FFmpeg with the H.264 NVENC encoder. The browser bundle replaces only the desktop version directive and supplies ES precision declarations on load.

```sh
python render.py
python render.py --reel
python check.py
```

After editing a shader, `python render.py --bundle` refreshes just the offline source bundle. The report hashes normalize CRLF to LF.

## Sources and next experiments

The creative references are the notebook essays *Dual-Core Canvas: Video Art with Multi-Engine GPUs* (Codec Clash and Infinite Mirror), *Dual NVENC/NVDEC: Creative Visual Pipelines* and *Dual NVENC/NVDEC: Creative Applications and Techniques* (Parallel Reality Mirror, Latency Sculpture and Feedback Loop Orchestra), plus *Dual NVENC GPU: Real-time VJ Video Art Experiments* (parallel processing and live synthesis). The project’s *Shader recipe booklet* supplied the methods for shape construction, inverse maps, noise, colour, history, feedback and porting. All figures and textures are procedural.

Three ideas remain for another set. **Ferry** could pass a moving silhouette between two independently delayed banks of a river. **Cold Storage** could rebuild a street from the few bright surfaces an archival feed retains. **Blind Duet** could let two performers exchange only motion and reconstruct each other’s gestures in different materials.
