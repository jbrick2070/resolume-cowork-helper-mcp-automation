# Res React Lexicon II — "Eighties-ism"

> **STATUS: BETA — opened for photographs only, never played. Not on hardware.**
> Built overnight 2026-08-06 from the XML up. Every claim below was verified against the
> *file format* — it parses, the IDs are unique, the counts hold, the shortcut paths match
> rig-proven donors.
>
> **2026-10-23 and 2026-12-25:** opened in Avenue, first in 7.28.1 and then in 7.29, to
> photograph it for the [gallery](../../gallery/README.md#res-react-lexicon-ii---eighties-ism).
> It loaded, and columns on all five decks rendered their text. The moving Field row runs
> behind the words and in some columns made them harder to read; since then the words have a
> dark edge. That is all that was tested: no pad has been pressed, no shortcut exercised, no
> knob turned, and the APC40 was not in the loop.
>
> For the brave: it's two files. If it doesn't behave, everything can be rebuilt from
> `tools/`; see the rebuild cycle under [Contents](#contents).

The sequel to the [Lexicon](../lexicon/) sentence machine. Same instrument — five rows =
**SUBJECT / VERB / OBJECT / MARK / FIELD**, eight pads per row, every press-path writes a
line live at drum-fill speed — but the vocabulary is a **found-text corpus of 120 lines**
from the broadcast age: art-world slogans, film intertitles, agitprop, Rrose Sélavy French
wordplay. Sliced into cells, mixed with period television language.

**Five decks. LEFT and RIGHT are a channel dial.**

| CH | Deck | Register | Sample fire |
|---|---|---|---|
| 01 | **Master** | everything mushed together | `AMERICA IS NOT AMERICA'S FLAG` |
| 02 | **Ad Break** | consumer broadcast | `TELEVISION DELIVERS PEOPLE` |
| 03 | **The Sermon** | truisms and commandments | `PEACE COMES AS NO SURPRISE — GOD` |
| 04 | **The Reel** | film language | `THE AUTHOR TOOK PITY ON A SIXTH PART OF THE WORLD` |
| 05 | **La Nuit** | French wordplay | `LA MOËLLE DE L'ÉPÉE DONNE UNE PAIRE DE CISEAUX` |

200 pads. 8×8×8 = **512 sentences per channel, 2,560 across the five**, over 8 marks and
8 grounds. **100% native Text Block** — no media, no FFGL, no PNG pad images, nothing to
install. 25 of the 40 Field clips also use Grid Cloner, a Wire effect that comes with Avenue.
The composition is about 2 MB.

## What's different from v1

- **Channel surf.** LEFT / RIGHT = previous / next deck (`selectprevdeck` / `selectnextdeck`,
  wrapping). One 40-pad shortcut set drives all five decks — pad LEDs follow the active one.
- **True text generators, no thumbnails.** v1 shipped 40 injected PNG pad images because
  Resolume's auto-thumbnails came out blank for 6 of them. v2 has none: every pad is a live
  Text Block, so saving from Avenue can't clobber anything.
- **Colour and opacity on knobs.** Dial 3 = **BRIGHT** (text colour brightness, driven
  through the clip's own colour channels). Dial 4 = **FADE** (clip opacity) on the word
  rows, **THRESH** on Field and Mark — those two rows give their opacity to the audio.
  Dial 2 (GLOW) widens the dark halo of the words; the light round them is BLOOM, dial 5.
  *Fonts on a knob are not possible:* a font is a choice from a list, and a dashboard knob
  only turns numbers, so colour, opacity and size are the knobbable axes.
- **Auto-sized type.** Each clip's Size is computed from its own character count and line
  count, so a 19-word sentence and the word `HEAT` both land inside their band.
- Unchanged from v1: palette and LED map, FFT (Field breathes on bass, Mark snaps on highs,
  sweep floors keep both visible with no audio), comp FX rack bypassed on load, faders /
  scene launch / record arm / solo / clip-stop.

## Contents

```
beta/lexicon-ii/
  compositions/  Res React Lexicon II.avc          5 decks x 5 layers x 8 columns,
                                                   200 Text Block clips, 1,600 dashboard links
  controllers/   APC 40 MK II - Lexicon v2.xml     208 shortcuts, every physical control
  tools/         lexicon2_content.py               THE WORDS — edit here
                 build_lexicon2.py                 regenerates the .avc + the manifest
                 gen_preset2.py                    writes the first 98 shortcuts of the preset
                 gen_padmap2.py                    regenerates the pad map
                 TERMS_SOURCE.txt                  the 120-line source corpus
  docs/          lexicon2_pad_map.html             the words on all five channels (its SURFACE
                                                   box is out of date)
                 APC40_MAP_Res_React_Lexicon_II.html   what every control does
                 LEXICON_II_INSTRUMENT.md          the full build note
                 _grid_manifest.tsv                every pad: deck/row/column/size/source
```

Rebuild cycle: edit `lexicon2_content.py`, then run in `beta/lexicon-ii/tools/`:

```
python build_lexicon2.py
python gen_padmap2.py
cd ../../tools
python -m resolume_build.type_walls "../lexicon-ii/tools/Res React Lexicon II.avc"
```

The last command makes the Field row move and gives the words their dark edge. The new
composition is `beta/lexicon-ii/tools/Res React Lexicon II.avc`; copy it to
`Documents\Resolume Avenue\Compositions\`. `type_walls` needs Pillow, Windows and the font
Arial Bold.

The build refuses to write unless the XML parses, IDs are unique, counts hold, **every cell
is a verbatim cut of a real source line**, and **all 120 source lines are still on the
grid**. 188 of the 200 pads are corpus cuts; 12 are added broadcast-age words, marked `ADDED`
in the manifest.

To change the preset, edit `gen_preset2.py` and run `python ../tools/gen_preset2.py` in
`beta/lexicon-ii/controllers/`. That replaces the preset there with its first 98 shortcuts.
Then run the patch tool in [OPERATOR_STANDARD.md](../OPERATOR_STANDARD.md#who-follows-it) with
`--only "Lexicon v2"`: it reads that file and adds the other 110 in a new copy.

## First test — what to check

1. Copy the `.avc` to `Documents\Resolume Avenue\Compositions\` and the `.xml` to
   `Documents\Resolume Avenue\Shortcuts\MIDI\`.
2. Start Resolume with the APC40 connected. Preferences > MIDI: enable `APC40 mkII` as MIDI
   **input AND output** (output lights the pads). Then Shortcuts menu > Edit MIDI: choose
   `APC 40 MK II - Lexicon v2` in the list of presets if it is not chosen already, and press
   Escape to leave.
3. Preferences > General: turn ON **"Update panels on external triggers"**, or the track knobs
   feel dead — they follow the last-launched clip.
4. Open the comp and check in this order:
   - do five deck tabs appear, Master first?
   - fire Master column 1 — does the stack read top-to-bottom with the mark at the bottom?
   - **the two known risks:** does the long Field text of La Nuit, column 1, stand on two
     lines, or run on as one? And does **La Nuit** show its accents (`É È ë ô`) or
     missing-glyph boxes? (In the photographs of 2026-12-25 a two-line caption broke where
     it should, and `É` and `È` were drawn.)
   - LEFT and RIGHT — do they channel-surf all five decks and wrap around?
   - track knob 3 (BRIGHT) — does the text dim and lift?
   - with audio running, does the Field row breathe on the bass and the Mark row snap on
     the highs?

If a Field text runs away, shrink `wrapChars` of the Field row in the `LAYERS` table in
`build_lexicon2.py` and rebuild. In the other rows `type_walls` sets the lines. If a glyph is
missing, swap that cell's text in `lexicon2_content.py` and rebuild. Both are one-line edits.

## Provenance

The corpus was supplied as a list of found texts and used as given, minus three
AIDS-related lines removed at the author's request and two exact duplicates folded in.
Nothing was invented except the 12 marked broadcast words. Cells are verbatim cuts —
the build asserts it.
