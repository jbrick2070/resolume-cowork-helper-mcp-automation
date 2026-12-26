# Res React Nisei — archival testimony for Nisei Week

> **STATUS: BETA — built 2026-08-08, awaiting rig test.**
> XML validates, all assertions pass, 120 clips / 208 shortcuts / 3 FFT rows.
> **2026-10-23 and 2026-12-25:** loaded in Avenue, first in 7.28.1 and then in 7.29, to
> photograph it for the [gallery](../../gallery/README.md#res-react-nisei): columns on all
> three decks rendered. Nothing else was tested: no shortcut, no FFT row, no APC40 in the
> loop.

The fourth instrument. v1 wrote sentences, v2 fired quotations, v3 was broadcast
test signals — this one is **archival**: testimony, poetry, documents, and places
from the Japanese American experience, built for a Nisei Week pitch to Little Tokyo
venues.

## Three decks, one arc

| Deck | Name | Register |
|---|---|---|
| 1 | **Little Tokyo** | Pre-war community — home, markets, family, the first Nisei Week (1934) |
| 2 | **Executive Order** | Evacuation, camps, testimony, senryu poetry |
| 3 | **Nisei Week** | Return, redress, celebration, continuity — OKAERI |

LEFT and RIGHT surf the decks. The arc tells the story: *before, during, after.*

## Five rows, archival palette

| Row (grid, top-bottom) | Layer | Colour | FFT |
|---|---|---|---|
| **Title** | 5 (top) | festival gold | — steady heading |
| **Signal** | 4 | vermillion | **highs** — snaps |
| **Voice** | 3 | pearl white | **mids** — shimmers |
| **Archive** | 2 | warm amber | — steady anchor |
| **Ground** | 1 (bottom) | indigo | **bass** — breathes |

WaveWarp is **subtle** — gentle archival sway, not broadcast chaos. Behind the words
the Ground row moves as a wall, a tunnel or a ring of type, one look per column; on the
Executive Order deck it is only a wall or a tunnel. The words have a dark edge against
it: the text carries the weight.

## Text sources (all public domain or fair use)

- **Executive Order 9066** (Feb 19, 1942) — US government, public domain
- **"Instructions to All Persons of Japanese Ancestry"** posted notice — US gov, PD
- **CWRIC "Personal Justice Denied"** report findings — US gov publication, PD/CC0
- **Camp senryu translations** from NPS Tule Lake article — US gov publication, PD
- **Short fair-use excerpts** from Portland Assembly Center senryu collection
- **Factual place names, dates, camp names** — not copyrightable
- **Widely-used Japanese community phrases** (shikata ga nai, gaman, kodomo no tame ni)

## Surface (208 shortcuts — every physical control)

Same layout as the Lexicon packs: grid = text pads, track select = fire a column
(scene), scene launch = kill a row, record arm/solo = mute/isolate, faders = row
presence, clip stop 1-5 = comp FX toggles, clip stop 6 = blackout, device knobs =
FX + per-row glow, track knobs = SIZE / GLOW / BLOOM / HALO / THRESH / WARP /
RIPPLE / DRIFT. The controls that work the same in every pack are in
[OPERATOR_STANDARD.md](../OPERATOR_STANDARD.md).

LED colours match on-screen palette: gold (Title), red (Signal), white (Voice),
amber (Archive), violet (Ground).

## Install

1. `compositions/Res React Nisei.avc` -> `Documents\Resolume Avenue\Compositions\`
2. `controllers/APC 40 MK II - Nisei v1.xml` -> `Documents\Resolume Avenue\Shortcuts\MIDI\`
3. Start Resolume with the APC40 connected. Preferences > MIDI: enable `APC40 mkII` for
   input **and** output. Then Shortcuts menu > Edit MIDI: choose `APC 40 MK II - Nisei v1`
   in the list of presets if it is not chosen already, and press Escape to leave.
4. Preferences > General: **"Update panels on external triggers"** ON.
5. Feed Avenue audio: Ground breathes on bass, Voice shimmers on mids, Signal
   snaps on highs. With no audio, sweep floors keep everything visible.

## The pitch

100% native Text Block generators — no media files, no FFGL, no plugins, ~1 MB.
There is nothing else to install. The VJ fires pads and the testimony composites
in real time. Three decks tell the arc of the community: Little Tokyo before the
war, the camps and the poetry that survived them, and the return — Nisei Week
revived, redress won, the next generation carrying the story forward.

The last pad on the last deck says OKAERI. Welcome home.
