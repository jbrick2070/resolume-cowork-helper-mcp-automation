# Res React Telemetry — the build note

The Measuring Room: five fictional instruments on one APC40, all measuring the same
signal — the room. Built 2026-08-07, entirely from the XML up, **never yet opened in
Resolume**; the preset was brought up to the operator standard on 2026-11-27. This note
records what was built, which donors every block clones, and where the risk is.

**Rig test, 2026-11-27 and 29.** The first build was then opened on the rig (Avenue
7.29) and played from the APC40. Nine findings came back and the generators were
changed for each; section 7 lists them. The rebuild has not been back on the rig.

## 1. The idea

When this was built the kit's packs were about *language* (Lexicon: a sentence machine;
Lexicon II: a found-text channel dial) or *pictures* (Live Gen, Orbit Gen). Telemetry
is about the **FFT itself**: every deck is an instrument whose entire fiction is
"I am measuring the music". The audio analysis isn't decorating the content — it *is*
the content. A VU meter that actually meters, an EKG that actually beats.

Second experiment: **raster typography**. All 185 text cells are native Text Block
generators, but the text is Unicode block elements and box drawing — `█▓▒░`,
`▁▂▃▅▇`, `┼─│▲` — so the Text Block becomes a character-cell framebuffer. Graph paper,
seismic needles, VU bars, click fields: drawn in type, no media, no plugins.

## 2. Structure

- 5 decks × 5 layers × 8 columns = **200 clips**.
- Layers, bottom→top: **PAPER** (the bed) / **TRACE** / **NEEDLE** / **STAMP** (the hot
  verdicts) / **READOUT** (captions). TRACE and NEEDLE are Screen layers and STAMP an Add
  layer, but every word cell on them blends with Alpha, so its dark edge can cover what
  lies behind the letters.
- Columns 1–5 escalate each instrument (RESTING → DEFIB, CALM → THE BIG ONE,
  -20 dB → RED…); columns 6–8 are the service bay: CAL cards, utility states, SNOW.
- Fixed service coordinates shared by every deck (so one hardware button works on all
  five): TONE (L1C6), BARS (L1C7), SNOW (L1C8), DATA CARD (L3C6), CAL DIAL (L3C8),
  PILOT (L4C8), SLATE (L5C6), SIGNAL LOST (L5C7), TEST CARD (L5C8).
- **Font:** the 74 drawn Text Blocks (block elements / box drawing) are set in Cascadia
  Mono (all 24 non-ASCII glyphs, monospaced); the 111 word cells keep Avenue's default
  Arial Bold. The build refuses any glyph outside the set the rig test checked.
- **Row bands** (px from the frame centre, +Y down, frame ±540): READOUT −505…−355
  (centre −430), TRACE −330…−30 (−180), NEEDLE 5…195 (100), STAMP 205…495 (350); PAPER
  is the bed under all of them. The VU meter columns share one band of their own
  (−345…505) and the three-line TEST CARD another (−515…−265). PILOT and the CAL DIAL
  sit in the STAMP and NEEDLE bands through their clip Transform (Position Y, Scale
  12% and 17%).
- **Fitting:** a Text Block draws at 127.6 px per em at Size 1.0 and wraps at word
  spaces at the frame width (measured on the rig frames). Each cell gets the largest
  Size, up to its row cap, at which every line is at most 1804.8 px wide (a 3% margin)
  and the block, glow included, stays in its band. Lines with words or spaces are held
  to that in Arial Bold as well, the font Avenue falls back to. The build asserts all
  of it and writes each cell's box into `_grid_manifest.tsv`.

## 3. FFT wiring (the star of the pack)

External FFT (`/audioengine/externalfft`), per the house recipe card. 118 of the 200
cells ride the audio; per-deck personalities, table in `build_telemetry.py`:

| Deck | PAPER | TRACE | NEEDLE | STAMP |
|---|---|---|---|---|
| EKG | bass 0dB/1500ms/.55 | **bass 0–.25, +6dB, 150ms/.12** | static | highs 41/1000/.45 |
| RICHTER | bass 0/1800/.55 | bass 3/1200/.30 | mids 23/1000/.45 | highs 41/1000/.45 |
| VU | bass 0/1500/.60 | bass 3/800/.45 | mids 23/1000/.45 | highs 41/1000/.45 |
| POLYGRAPH | bass 0/1500/.55 | mids 23/1000/.25 | mids 23/1000/.45 | highs 41/1000/.45 |
| GEIGER | bass 0/1500/.55 | mids 23/1000/.20 | static | highs 41/1000/.45 |

Each entry is gain in dB / release in ms / lowest opacity. A cell that is a word never goes
below .45, whatever its row says, so it can be read between the beats.

- **The gains carry a tilt.** Music carries less energy the higher you go. Measured in
  Avenue 7.29 with loud music, the mids need about 17 dB more than the bass and the highs
  about 32 dB more before they fill the same range, so the gain rises with the band: bass
  beds 0 dB, bass +3, mids +23, highs +41; the EKG heartbeat, the one snap cell on the
  bass, is +6. The tempo knob (global FFT gain) remains the live trim.
- **Nothing here flashes more than three times a second.** The mids and highs fall back
  within a second, and never below .45 on the large cells.

- READOUT stays static everywhere — captions must be legible no matter what the music
  does (the Lexicon word-row rule).
- The VU deck's three rows are shifted into three screen columns by clip Transform
  `Position X` (−520 / 0 / +520) — the deck IS a 3-band analyzer. All fifteen meter
  cells share one cap, band and width budget, so BASS, MID and HIGH are the same size
  in every column and a louder reading is simply more segments.
- One pilot lamp per deck (PILOT, L4C8): narrowed bass 0–0.25, gain +3, fallback 800 ms,
  opacity 0 to .45, and the build asserts exactly five exist. It
  is a lamp about 230 × 130 px in the STAMP row, not a full-frame flash.
- Service cells are hand-driven (`fft='none'`) so the trim faders and readability hold.
- Sweep floors everywhere else keep every instrument visible with no audio.

## 4. The full surface (149/149)

`gen_preset_telemetry.py` builds every shortcut from one central table, then asserts
the decoded key set equals the complete APC40 mkII census — 40 pads, 5 scene, stop-all,
master, 6×8 per-track buttons, the 25 global buttons, 8+8 knobs, cue, tempo, 8 faders,
master fader, crossfader, footswitch. `docs/_control_map.tsv` is generated from the
same table; the census layout itself is documented in
`../../../docs/APC40_native_addresses.md`.

Where the proven action vocabulary is smaller than the surface, the same cue appears
under a second finger as a declared **mirror** (e.g. Nudge mirrors the ▲▼ paper feed,
Bank < > mirrors the ◀▶ instrument dial, Pan/Sends/User re-fire the TONE/BARS/SNOW
pads). Validation fails on any duplicated path that is not in the `MIRRORS` allowlist,
and on any allowlisted mirror whose count drifts.

Notable choices:

- **The operator standard is built in** (`../../OPERATOR_STANDARD.md`). The generator
  asserts the thirteen rules that `resolume_build/preset_patch.py --check` tests:
  **CC13 (tempo)** is the global FFT input gain and **CC47 (cue level)** is TIME
  (composition speed), both through the relative `behaviour="16392"` species (128 and
  256 steps); ▲ is the next column and ▼ the previous; ◀ ▶ walk the decks; Play
  connects column 1; Stop and Stop All disconnect everything; Record toggles
  `/composition/bypassed` and **CC64 (footswitch)** holds it, so both are blackout.
- **What that replaced.** As first built, CC13 turned the CAL DIAL clip's
  `transform/rotationz` and CC64 drove comp ShiftRGB `distance` as a momentary RGB
  split; Cue Level scrubbed the selected clip, Play was tempo resync, Stop was the
  blackout, and Record and Metronome re-fired the SLATE and PILOT pads. Tempo resync
  moved to Metronome, as in the Lexicon family. The Rotation Z is still serialized on
  the CAL DIAL with nothing bound to it, and ShiftRGB still ships **active** (at
  Distance 0, i.e. invisible) so Device Knob 2 splits the RGB from a cold load. For
  that the effect's own R and B amounts are written too (+0.3 / −0.3): left at their
  default 0, Distance has nothing to scale and the knob does nothing.
- **Record lamp:** velocity 0 off / 127 on, like every other kit preset with the
  blackout on Record (it was 3 / 13).
- **Stop.** Note 92 keeps its standard mapping, but this APC40 mkII has no button that
  sends it (top transport row: Play, Record, Session). Stop All Clips is the eject.
- **Comp rack** (all bypassed on load except ShiftRGB): HueRotate, ShiftRGB, LoRez,
  InvertRGB, MirrorQuad, Twitch, ShiftGlitch, Vignette on the Clip Stop row;
  Bloom / WaveWarp / Tunnel on Device On/Off / Lock / Clip-Dev. **No Trails, no
  Freeze** anywhere — the freeze-lock footgun stays banned.
- Tier rule held: CC48–55 exist only as `/composition/selectedclip/dashboard/linkN`
  (translationType 4), asserted.

## 5. Serializer provenance

Every emitted block is a clone of a shape some rig-saved file already contains:

| Block | Donor |
|---|---|
| Clip wrapper, Text Block, dashboard, FFT-on-opacity, Bloom, WaveWarp, layer/deck/comp scaffolding | Lexicon II build (itself cloned from rig-saved React v4.4-era files) |
| ShaperGenerator | `Res React Orbit Gen.avc` (25 rig-played instances) |
| StaticGenerator, StroboscopeGenerator | `Res React Live Gen.avc` |
| Transform with serialized `Position X` / `Position Y` / `Scale` / `Rotation Z` | `APC40_Visual_QA_148.avc` |
| Text Block `Font` choice (`Cascadia Mono`) | `The Library And The Hand - GUSTO.avc` (29 Text Blocks), `APC40_Visual_Twin_V2_*.avc` |
| ShiftRGB with `Mode` / `R` / `B` / `Distance` | `Dead Air Listening Posts.avc`, `The Mixers - V-4, MXPro, MX-1 + JVC.avc` |
| ParamColor with channel sub-params (Brightness on a dashboard dial) | Lexicon II Text Block + rig-saved TextGenerator instances |
| Relative-encoder shortcuts (`behaviour="16392"`), footswitch range shortcut, Play | the operator-standard block of `APC 40 MK II - Lexicon v2.xml`, block for block |
| All other shortcut species | React v4.4 via the Lexicon generators |

Resolume serializes sparsely — params not written take their defaults — so the
generator blocks carry only rig-observed parameter names; nothing is invented.

## 6. Known risks, ranked

1. **Block glyphs.** Settled on the rig: Arial lacks nine of them, Cascadia Mono has
   all 24, so the pack names Cascadia Mono for the drawn cells. The risk that remains is a machine
   without that font: the layout still holds there (word rows are fitted for Arial
   Bold too) but the nine glyphs are boxes. `ASCII_FALLBACK = True` in
   `build_telemetry.py` swaps every glyph for an ASCII stand-in, one line + one rebuild.
2. **Shaper default look.** The CAL DIAL relies on the Shaper's default shape (only
   colours are serialized, as in the Orbit donors). If the default is a centred disc
   the rotation may read poorly — the risk is a boring dial, not a broken comp.
3. **The standard controls.** The tempo, cue level, footswitch and Play shortcuts are
   the same blocks the Lexicon family carries, but the standard itself is not yet
   confirmed on the hardware: the relative step sizes (FFT gain 128, TIME 256) have
   not been felt. See `../../OPERATOR_STANDARD.md`.
4. **Footswitch polarity.** CC64 sends 127 down / 0 up on the mkII per the protocol
   doc. A pedal wired the other way round would hold the picture dark until it is
   pressed; unplug it. The same is true of every pack on the standard.
5. **VU geometry.** The −520/0/+520 offsets were seen on the rig; the first build's bar
   sizes were uneven and BASS ran into MID. The sizes are now computed from the rig's
   own px-per-em and asserted equal and apart, but the rebuilt deck has not been seen.
6. **The rig-test fixes are computed, not seen.** The layout proof rests on a width
   model that matched 46 rig frames (41 of them within 20 px on the 1920 px frame, none
   more than 15 px wider than predicted), and on Cascadia
   Mono's published metrics checked against one live trial frame. The lamp and dial
   use Transform shapes saved by the rig, but nobody has watched them flash. The new
   FFT gains are a reasoned guess from one track.

## 7. What the rig test changed (2026-11-29)

| # | Seen on the rig | Change |
|---|---|---|
| 1 | 9 glyphs drew as boxes in Arial (12 cells) | Drawn Text Blocks set in Cascadia Mono, word cells stay Arial Bold |
| 2 | Column 8 strobe filled the frame on every deck | PILOT and CAL DIAL placed and scaled by clip Transform |
| 3 | Text wrapped and ran off the frame | Sizes fitted from measured font metrics, 3% margin, asserted |
| 4 | STAMP over NEEDLE, captions over the VU columns | Separate row bands, asserted column by column |
| 5 | VU BASS larger than MID and HIGH | One cap, band and width for all fifteen meter cells |
| 6 | Bass pinned, treble at its floor | Gains tilted: beds 0, bass +3, mids +6, highs +9 |
| 7 | Device Knob 2 did nothing | ShiftRGB written with R +0.3, B −0.3, Distance 0 |
| 8 | Record lamp sent 3 / 13 | 0 / 127 |
| 9 | No Stop button on this APC40 | Documented; Stop All Clips is the eject |

## 8. What would make it v2

- A home for the CAL DIAL's rotation and for a momentary RGB split, now that the tempo
  knob and the footswitch belong to the operator standard.
- Per-deck LED palettes if the single-preset LED map proves too monochrome per row.
- A sixth "OSCILLOSCOPE" deck once someone confirms how far the raster trick stretches.
- Swapping the POLYGRAPH stamp row to a second narrowed band (voice sibilance) after
  hearing it in a real room.
