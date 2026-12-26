#!/usr/bin/env python3
# -*- coding: utf-8 -*-
raise SystemExit("Kept here as a record of how this pack was made. It is not meant to be run from this repository.")
"""Generate bible.json and decks.json for 'Ecdysis: Complete Metamorphosis of Vanessa cardui'."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))

# Five unmistakable colour worlds across the hue wheel:
# Deck 1 INSTAR:     Chlorophyll emerald & milkweed gold   (hues ~135, 98, 50)
# Deck 2 HISTOLYSIS: Obsidian umber, rust & molten amber   (hues ~8, 20, 38)
# Deck 3 IMAGINAL:   Blastoderm cobalt, teal & crisp cyan  (hues ~210, 185, 180)
# Deck 4 SCALES:     Melanin indigo, royal violet & orchid (hues ~255, 272, 322)
# Deck 5 ECLOSION:   High-altitude twilight blue & gold    (hues ~222, 44, 48)

PALETTES = {
    "instar": {
        "deep": "#05140a", "mid": "#146b32", "bright": "#5fe346",
        "accent": "#e8d648", "paper": "#ebffd6",
        "entries": [
            {"role": "deep",   "hex": "#05140a", "why": "Shaded host-leaf underside and dense chitin cuticle crevices"},
            {"role": "mid",    "hex": "#146b32", "why": "Living larval epidermis rich in ingested chlorophyll pigment"},
            {"role": "bright", "hex": "#5fe346", "why": "Oxygenated Murray-law tracheal lumens and pulsing hemolymph"},
            {"role": "accent", "hex": "#e8d648", "why": "Cardenolide vesicles and rising 20-hydroxyecdysone hormone peak"},
            {"role": "paper",  "hex": "#ebffd6", "why": "Crisp spiracular valves and legible caption ink against foliage"},
        ],
    },
    "histolysis": {
        "deep": "#160604", "mid": "#8c2210", "bright": "#e85414",
        "accent": "#ffb42b", "paper": "#ffecc2",
        "entries": [
            {"role": "deep",   "hex": "#160604", "why": "Sealed pupal darkness and freshly lysed necrotic cavities"},
            {"role": "mid",    "hex": "#8c2210", "why": "Dense larval muscle sarcomeres and degrading fat-body walls"},
            {"role": "bright", "hex": "#e85414", "why": "Active caspase-3 proteolytic trigger waves tearing tissue"},
            {"role": "accent", "hex": "#ffb42b", "why": "Churning nutrient hemolymph soup and phagocytic hemocytes"},
            {"role": "paper",  "hex": "#ffecc2", "why": "Incandescent apoptotic cleavage lips and high-contrast text"},
        ],
    },
    "imaginal": {
        "deep": "#040d1c", "mid": "#0d4a8a", "bright": "#12b5ba",
        "accent": "#4cf2f5", "paper": "#dffeff",
        "entries": [
            {"role": "deep",   "hex": "#040d1c", "why": "Unpatterned blastoderm matrix awaiting morphogen symmetry breaking"},
            {"role": "mid",    "hex": "#0d4a8a", "why": "Deep epithelial fold troughs of awakening imaginal pouches"},
            {"role": "bright", "hex": "#12b5ba", "why": "Decapentaplegic and Hedgehog concentration domains"},
            {"role": "accent", "hex": "#4cf2f5", "why": "Wingless compartment axes and active Turing activator ridges"},
            {"role": "paper",  "hex": "#dffeff", "why": "Proliferating mitotic tips and Distal-less distal cores"},
        ],
    },
    "scales": {
        "deep": "#0b0518", "mid": "#3c1fa3", "bright": "#8a3dff",
        "accent": "#eb3ca2", "paper": "#f9e3ff",
        "entries": [
            {"role": "deep",   "hex": "#0b0518", "why": "Melanin-dark wing veins and eyespot outer border scales"},
            {"role": "mid",    "hex": "#3c1fa3", "why": "Base chitin lower-lamina thin-film indigo interference"},
            {"role": "bright", "hex": "#8a3dff", "why": "Royal violet Bragg iridescence inside hindwing ocelli cores"},
            {"role": "accent", "hex": "#eb3ca2", "why": "Optix-activated ommochrome magenta rings and band margins"},
            {"role": "paper",  "hex": "#f9e3ff", "why": "Specular chitin ridge glints and white eyespot focal scales"},
        ],
    },
    "eclosion": {
        "deep": "#071024", "mid": "#214b8f", "bright": "#5e9ee0",
        "accent": "#f5be38", "paper": "#fff6de",
        "entries": [
            {"role": "deep",   "hex": "#071024", "why": "Pre-dawn high-altitude sky framing newly emerged wings"},
            {"role": "mid",    "hex": "#214b8f", "why": "Translucent backlit wing membrane panels and sky zenith"},
            {"role": "bright", "hex": "#5e9ee0", "why": "Rayleigh skylight polarization band sensed by dorsal ommatidia"},
            {"role": "accent", "hex": "#f5be38", "why": "Bursicon-tanned chitin veins and sunlit migratory compass gold"},
            {"role": "paper",  "hex": "#fff6de", "why": "Surging hemolymph pressure peaks and sclerotized airfoil ribs"},
        ],
    },
}


def c8(hex6, alpha="ff"):
    return hex6.lower() + alpha.lower()


def fft(band, gain, release, floor, ceiling):
    return {"band": band, "gain": float(gain), "release": int(release),
            "floor": float(floor), "ceiling": float(ceiling)}


def clip(layer, col, name, source, params, why, fft_map=None, effects=None, opacity=1.0):
    assert len(name) <= 18, "Clip name too long (%d): %r" % (len(name), name)
    assert len(why) >= 25, "Clip why too short: %r" % (why,)
    return {
        "layer": layer,
        "column": col,
        "name": name,
        "source": source,
        "params": params,
        "fft": fft_map or {},
        "effects": effects or [],
        "opacity": round(float(opacity), 3),
        "why": why,
    }


def text_block(col, name, text, font, pal, corner, why, size=0.82):
    """Build a verified Text Block caption positioned safely off the centre figure."""
    for ln in text.split("\n"):
        assert len(ln) <= 22, "Text line >22 chars: %r" % (ln,)
        assert all(32 <= ord(ch) < 127 for ch in ln), "Non-ASCII char in %r" % (ln,)
    # Line Width 1000 px: Position X is centre of box; AlignmentVertically anchors frame edge
    line_w = 1000.0
    if corner == "BL":
        align, valign, px, py = "Left", "Bottom", -860.0 + line_w / 2.0, -76.0
    elif corner == "BR":
        align, valign, px, py = "Right", "Bottom", 860.0 - line_w / 2.0, -76.0
    elif corner == "TL":
        align, valign, px, py = "Left", "Top", -860.0 + line_w / 2.0, 68.0
    else:  # TR
        align, valign, px, py = "Right", "Top", 860.0 - line_w / 2.0, 68.0
    return clip(
        5, col, name, "Text Block",
        {
            "Text": text,
            "Font": font,
            "Style": "Bold",
            "Color": c8(pal["paper"]),
            "Size": size,
            "Alignment": align,
            "AlignmentVertically": valign,
            "Line Width": line_w,
            "Position X": px,
            "Position Y": py,
            "Spacing Y": 10.0,
            "Outline Color": c8(pal["deep"]),
            "Outline Width": 0.32,
            "Glow In": 0.0,
            "Glow Out": 0.0,
        },
        why,
        opacity=0.96,
    )


def aura_clip(col, name, pal, gtype, c1, c2, why, op=0.18):
    return clip(
        6, col, name, "Gradient",
        {
            "Method": "2 Colors",
            "Color 1": c8(c1, "ff"),
            "Color 2": c8(c2, "00"),
            "Mode": "Smooth",
            "Dither": 8.0,
            "Type": gtype,
        },
        why,
        opacity=op,
    )


def grain_clip(col, name, pal, kind, why, op=0.11):
    if kind == "static":
        return clip(
            7, col, name, "Static",
            {"Mode": "Grayscale"},
            why,
            effects=[{"effect": "Tint", "params": {"Black To": c8(pal["deep"]), "White To": c8(pal["bright"])}, "fft": {}}],
            opacity=op,
        )
    if kind == "lines":
        return clip(
            7, col, name, "Lines",
            {"Fuzzyness": 0.35, "Amount": 68.0, "Width": 0.08, "Rotation": 0.0 if col % 2 else 90.0,
             "Position": 0.5, "Color": c8(pal["paper"], "ff")},
            why,
            opacity=op,
        )
    return clip(
        7, col, name, "Shaper",
        {"Scale": 0.25, "Noise Type": "Grain", "Noise Amount": 0.55, "Noise Speed": 0.35,
         "Color": c8(pal["bright"]), "Outline": 0.02, "Outline Color": c8(pal["deep"])},
        why,
        opacity=op,
    )


def scope_clip(col, name, pal, waves, mod, pos_y, band, why):
    # Every deck L8 C1 (and all L8 cols) uses Sine Wave with FFT bound on Amplitude
    # so the APC40 SCOPE DEPTH knob (/layers/8/clips/1/video/source/sinewave/amplitude) always trims a real binding.
    return clip(
        8, col, name, "Sine Wave",
        {
            "Waves": float(waves),
            "Mode": "Line",
            "Line Width": 0.045,
            "Fuzzyness": 0.14,
            "Direction": "Horizontal",
            "Mirror": True,
            "Frequency": 2.0 + 0.5 * col,
            "Main Speed": 2.0,
            "Modulator": float(mod),
            "Modulation Depth": 0.45,
            "Modulator Speed": 1.6,
            "Amplitude": 0.04,
            "Position": pos_y,
            "Color": c8(pal["paper"]),
            "BG Color": "#00000000",
        },
        why,
        fft_map={"Amplitude": fft(band, 9.0, 260, 0.02, 0.20)},
        opacity=0.62,
    )


# ---------------------------------------------------------------------------
# DECK 1: INSTAR (Larval Growth, Tracheae & Endocrine Trigger)
# ---------------------------------------------------------------------------
def build_deck_1():
    pal = PALETTES["instar"]
    clips = []

    # Layer 1 BED: Tracheal Tree (all 4 mutually exclusive anatomical modes across C1..C8)
    bed_specs = [
        ("Cuticle Mosaic",  dict(Structure=0.10, Depth=0.35, Angle=0.35, Cuticle=0.90, Pulse=0.32, Tone=0.08, Scale=0.35, Speed=0.36),
         None, "Polygonal emerald larval epidermis and micro-spiracles form the intact fifth-instar body wall."),
        ("Spiracle Hubs",   dict(Structure=0.34, Depth=0.48, Angle=0.50, Cuticle=0.72, Pulse=0.55, Tone=0.18, Scale=0.44, Speed=0.42),
         {"Drive": fft("low", 9.0, 520, 0.05, 0.85)}, "Three paired lateral spiracles open in emerald waves, radiating crisp short primary tracheole hubs."),
        ("Murray Trunks",   dict(Structure=0.56, Depth=0.74, Angle=0.42, Cuticle=0.52, Pulse=0.58, Tone=0.25, Scale=0.45, Speed=0.45),
         {"Drive": fft("low", 8.5, 480, 0.08, 0.82)}, "Main dichotomous tracheal trunks obey Murray's cubic radius law as oxygen pulses ride chitin taenidia."),
        ("Ventilation",     dict(Structure=0.64, Depth=0.86, Angle=0.76, Cuticle=0.42, Pulse=0.80, Tone=0.36, Scale=0.66, Speed=0.52),
         {"Drive": fft("mid", 9.5, 380, 0.10, 0.88)}, "Zoomed respiratory canopy fans widely across larval muscle, brightening with rhythmic oxygen surges."),
        ("Chlorophyll Bed", dict(Structure=0.16, Depth=0.40, Angle=0.55, Cuticle=0.92, Pulse=0.48, Tone=0.54, Scale=0.70, Speed=0.40),
         None, "Magnified chlorophyll-green epidermal domes reflect intense larval feeding and nutrient uptake."),
        ("Hypoxic Sprout",  dict(Structure=0.86, Depth=0.92, Angle=0.62, Cuticle=0.42, Pulse=0.68, Tone=0.40, Scale=0.54, Speed=0.48),
         {"Drive": fft("mid", 9.0, 420, 0.10, 0.85)}, "Oxygen-hungry growing tissues trigger dense terminal tracheole capillaries weaving a luminous lime mesh."),
        ("JH Fall Cuticle", dict(Structure=0.38, Depth=0.58, Angle=0.58, Cuticle=0.64, Pulse=0.64, Tone=0.80, Scale=0.50, Speed=0.44),
         None, "As Juvenile Hormone falls toward zero, spiracular hubs shift from leaf green toward pre-molt amber-gold."),
        ("20E Pre-Pupa",    dict(Structure=0.92, Depth=0.90, Angle=0.72, Cuticle=0.48, Pulse=0.88, Tone=0.98, Scale=0.60, Speed=0.56),
         {"Drive": fft("low", 10.0, 420, 0.12, 0.92)}, "Golden 20-hydroxyecdysone peak floods the terminal tracheole capillary net, committing the larva to pupate."),
    ]
    for col, (nm, prm, ffm, why) in enumerate(bed_specs, 1):
        clips.append(clip(1, col, nm, "Tracheal Tree", prm, why, fft_map=ffm))

    # Layer 2 BODY: Mix of Larval Wave (on black), Tracheal Tree (Cuticle=0), and stock support
    body_specs = [
        ("Spiracle Burst",  "Tracheal Tree", dict(Structure=0.35, Depth=0.48, Angle=0.48, Cuticle=0.0, Pulse=0.52, Tone=0.14, Scale=0.44, Speed=0.40),
         None, [], 0.90, "Isolated bright radial spiracular tracheole sunbursts on black trace gas ducts over dark epidermis."),
        ("Spiracle Row",    "Larval Wave",   dict(Form=0.38, Segments=0.52, Wave=0.55, Shell=0.48, Tone=0.22, Scale=0.48, Speed=0.44),
         {"Drive": fft("mid", 8.5, 400, 0.05, 0.85)}, [], 0.95, "Metachronal lateral spiracular valves with atrial filter combs open sequentially to ventilate tracheae."),
        ("Taenidia Trunks", "Tracheal Tree", dict(Structure=0.58, Depth=0.86, Angle=0.56, Cuticle=0.0, Pulse=0.72, Tone=0.30, Scale=0.52, Speed=0.48),
         {"Drive": fft("high", 9.0, 300, 0.05, 0.80)}, [], 0.88, "Sweeping Murray's-law tracheal trunks isolated on black add crisp branching respiratory depth."),
        ("Dorsal Heart",    "Larval Wave",   dict(Form=0.10, Segments=0.56, Wave=0.68, Shell=0.50, Tone=0.35, Scale=0.50, Speed=0.50),
         {"Drive": fft("low", 9.5, 450, 0.08, 0.90)}, [], 0.95, "Segmented dorsal vessel pumps hemolymph anteriorly via smooth hydro-skeleton peristaltic contraction waves."),
        ("Fat Body Lobes",  "Metaballs",     dict(Grid=5.0, Blend="Minimal", Size=0.36, Distance=0.42, Radius=0.52, Fuzzyness=0.18, Speed=1.4, Color=c8(pal["accent"]), BG_Color="#00000000"),
         {"Radius": fft("low", 8.0, 560, 0.34, 0.72)}, [], 0.78, "Translucent golden lipid droplets coalescing in larval fat body store fuel for pupal reconstruction."),
        ("Capillary Web",   "Tracheal Tree", dict(Structure=0.88, Depth=0.92, Angle=0.70, Cuticle=0.0, Pulse=0.78, Tone=0.55, Scale=0.62, Speed=0.52),
         None, [], 0.88, "Dense terminal tracheole capillary web on pure black captures rapid hypoxic sprouting before wandering."),
        ("Hormone Rings",   "Rings",         dict(**{"Num Rings": 14.0, "Size": 1.35, "Spacing": 0.42, "Line Width": 0.08, "Style": "Stroke", "Gap": 48.0, "Rotation Step": 26.0, "Color 1": c8(pal["bright"]), "Color 2": c8(pal["accent"])}),
         {"Line Width": fft("mid", 8.0, 420, 0.04, 0.22)}, [], 0.74, "Concentric green-to-gold endocrine signal shells echo falling Juvenile Hormone across thoracic segments."),
        ("Ecdysone Wave",   "Larval Wave",   dict(Form=0.90, Segments=0.72, Wave=0.74, Shell=0.55, Tone=0.94, Scale=0.52, Speed=0.54),
         {"Drive": fft("low", 10.0, 380, 0.10, 0.95)}, [], 0.96, "Interfering golden 20-hydroxyecdysone waves radiate from paired prothoracic glands to trigger pupation."),
    ]
    for col, (nm, src, prm, ffm, fx, op, why) in enumerate(body_specs, 1):
        if "BG_Color" in prm:
            prm["BG Color"] = prm.pop("BG_Color")
        clips.append(clip(2, col, nm, src, prm, why, fft_map=ffm, effects=fx, opacity=op))

    # Layer 3 FIGURE: Distinct Larval Wave hero modes + stock figures on pure black (zero neighbor duplicates)
    fig_specs = [
        ("Cuticle Pulse",   "Larval Wave",   dict(Form=0.08, Segments=0.35, Wave=0.45, Shell=0.40, Tone=0.12, Scale=0.45, Speed=0.42),
         {"Drive": fft("low", 8.5, 460, 0.05, 0.82)}, [], 0.90, "Slow anterior-bound peristaltic body wave glides alone on black as the young larva crawls."),
        ("Atrial Valves",   "Rings",         dict(**{"Num Rings": 9.0, "Size": 0.85, "Spacing": 0.35, "Line Width": 0.12, "Style": "Alternate", "Gap": 75.0, "Rotation Step": 40.0, "Color 1": c8(pal["paper"]), "Color 2": c8(pal["bright"])}),
         None, [], 0.72, "Chitinous spiracular filter rings open in alternating rhythm to control tracheal water loss."),
        ("Oxygen Vesicle",  "Larval Wave",   dict(Form=0.66, Segments=0.48, Wave=0.55, Shell=0.48, Tone=0.26, Scale=0.46, Speed=0.46),
         None, [], 0.94, "Circulating emerald hemocyte and nutrient vesicles drift along open tracheal air-sac currents."),
        ("Hemolymph Flow",  "Sine Wave",     dict(Waves=4.0, Mode="Line", **{"Line Width": 0.08, "Fuzzyness": 0.18, "Direction": "Horizontal", "Mirror": True, "Frequency": 3.5, "Main Speed": 3.2, "Modulator": 5.0, "Modulation Depth": 0.9, "Amplitude": 0.18, "Position": 0.5, "Color": c8(pal["paper"]), "BG Color": "#00000000"}),
         {"Amplitude": fft("mid", 8.5, 360, 0.10, 0.36)}, [], 0.80, "Undulating cardiac hemolymph pressure trace pulses forward through the open dorsal aorta."),
        ("Sap Vesicles",    "Larval Wave",   dict(Form=0.68, Segments=0.82, Wave=0.55, Shell=0.56, Tone=0.68, Scale=0.56, Speed=0.46),
         {"Drive": fft("mid", 9.0, 420, 0.08, 0.88)}, [], 0.95, "Dense golden sequestered plant cardenolide vesicles and lipid globules coalesce inside hemolymph."),
        ("Growth Spiral",   "Spiral",        dict(Direction="Clockwise", **{"Control Mode": "Even", "Spread Even": 2.4, "Detail": 2.0, "Speed": 0.65, "Zoom": 1.15, "Leafs": 3.0, "Distortion": 8.0, "Fuzzyness": 0.18, "Color": c8(pal["bright"]), "BG Color": "#00000000"}),
         {"Distortion": fft("high", 8.0, 320, 4.0, 22.0)}, [], 0.70, "Helical chitin taenidia spiral echoes the coiled cuticle rings preventing tracheal collapse."),
        ("PTTH Signal",     "Larval Wave",   dict(Form=0.88, Segments=0.42, Wave=0.55, Shell=0.45, Tone=0.82, Scale=0.44, Speed=0.48),
         {"Drive": fft("mid", 9.0, 400, 0.08, 0.85)}, [], 0.94, "Wide concentric prothoracicotropic hormone ripples prime prothoracic glands for pupation."),
        ("Silk Anchor",     "Line Scape",    dict(Tilt=22.0, Direction=0.0, **{"Position Y": 12.0, "Speed": 0.75, "Height": 10.0, "Jagginess": 0.18, "Wobble": 0.25, "Line Width": 0.8, "Fuzzyness": 0.25, "Color": c8(pal["accent"]), "Show Knots": True}),
         None, [], 0.78, "Suspended silk pad filaments anchor the wandering larva head-down into its pre-pupal J-hang."),
    ]
    for col, (nm, src, prm, ffm, fx, op, why) in enumerate(fig_specs, 1):
        clips.append(clip(3, col, nm, src, prm, why, fft_map=ffm, effects=fx, opacity=op))

    # Layer 4 LIGHT: Sparks, pulses, oxygen glints on black
    light_specs = [
        ("Stoma Glint",     "Spectral Drops", dict(Speed=0.45, Stillness=0.65, Detail=0.35, Glint=0.75, Size=0.42, Force=0.45, Low=c8(pal["mid"]), Mid=c8(pal["bright"]), High=c8(pal["paper"]), Input="External"),
         None, 0.72, "Fine chlorophyll mist glints punctuate cellular oxygen uptake across the fresh larval cuticle."),
        ("O2 Spark",        "Gradient",       dict(Method="2 Colors", **{"Color 1": c8(pal["paper"], "ff"), "Color 2": "#00000000", "Mode": "Smooth", "Dither": 6.0, "Type": "Radial"}),
         {"Dither": fft("high", 7.0, 260, 2.0, 14.0)}, 0.42, "Soft radial oxygen glow pulses softly at spiracular intake openings without flashing the frame."),
        ("Lumen Flash",     "Spectral Eclipse", dict(Reach=0.48, Eclipse=0.28, Softness=0.72, Limb=0.55, Trail=0.45, Glow=0.40, Hue=0.33, Spread=0.14, Input="External"),
         None, 0.68, "Luminous emerald limb halo tracks high-frequency ventilation bursts along primary tracheal trunks."),
        ("Heart Beat",      "Spectral Shape", dict(Amount=14.0, Detail=48.0, Section=0.5, **{"Color 1": c8(pal["paper"]), "Color 2": c8(pal["bright"]), "Thickness": 0.18, "Glow": 0.30, "Scale": 0.34, "Gain": 0.35, "Input": "External"}),
         {"Scale": fft("low", 8.0, 380, 0.24, 0.48)}, 0.72, "Rhythmic audio-driven dorsal aorta ring echoes each systolic contraction pushing hemolymph forward."),
        ("Sap Droplets",    "Spectral Drops", dict(Speed=0.55, Stillness=0.55, Detail=0.50, Glint=0.82, Size=0.52, Force=0.55, Low=c8(pal["bright"]), Mid=c8(pal["accent"]), High=c8(pal["paper"]), Input="External"),
         None, 0.76, "Bright golden sap sparks mark ingested host-plant nutrients circulating through the hemocoel."),
        ("Tip Sprouts",     "Lines",          dict(Fuzzyness=0.45, Amount=26.0, Width=0.10, Rotation=35.0, Position=0.5, Color=c8(pal["bright"])),
         {"Width": fft("high", 8.0, 260, 0.04, 0.24)}, 0.50, "Crisp diagonal tracheole shimmer bars highlight hypoxic oxygen diffusion at terminal tips."),
        ("JH Fade",         "Spectral Bloom", dict(Amount=0.48, Trail=0.45, Hue=0.22, Spread=0.12, Glow=0.65, Flow=0.55, Swirl=0.35, Input="External"),
         None, 0.64, "Warm yellow-green endocrine shimmer signals the vanishing tide of Juvenile Hormone."),
        ("20E Peak Flare",  "Spectral Eclipse", dict(Reach=0.62, Eclipse=0.20, Softness=0.65, Limb=0.65, Trail=0.55, Glow=0.55, Hue=0.14, Spread=0.10, Input="External"),
         None, 0.74, "Radiant gold hormonal corona marks the irreversible 20-hydroxyecdysone commitment to pupate."),
    ]
    for col, (nm, src, prm, ffm, op, why) in enumerate(light_specs, 1):
        clips.append(clip(4, col, nm, src, prm, why, fft_map=ffm, opacity=op))

    # Layer 5 TEXT: True, plain-ASCII captions <=22 chars/line, dark outline, off-centre
    captions = [
        ("Cap Cuticle",  "FIFTH INSTAR\nCHITIN EPIDERMIS",      "BL", "Identifies the final feeding larval instar and its cellular chitin body wall."),
        ("Cap Spiracle", "LATERAL SPIRACLES\nGAS EXCHANGE",       "BR", "Names the paired breathing valves regulating oxygen entry and water balance."),
        ("Cap Murray",   "MURRAY BRANCHING\nr0^3 = r1^3 + r2^3",  "TL", "States Murray's cubic vascular scaling law governing insect tracheal trees."),
        ("Cap Peristal", "DORSAL VESSEL\nHEMOLYMPH PULSE",        "BL", "Labels the tubular larval heart driving forward peristaltic hemolymph waves."),
        ("Cap Lipid",    "FAT BODY STORES\nMETABOLIC FUEL",       "TR", "Notes the lipid and protein reserves built to finance pupal reconstruction."),
        ("Cap Hypoxia",  "TRACHEOLE SPROUTS\nFOLLOW HYPOXIA",     "BR", "Explains how low-oxygen tissue cues direct terminal tracheal branching."),
        ("Cap JH",       "JUVENILE HORMONE\nFALLS TO ZERO",       "TL", "Marks the endocrine drop that removes larval stasis before metamorphosis."),
        ("Cap 20E",      "20-HYDROXYECDYSONE\nPUPATION COMMIT",   "BL", "Names the ecdysteroid surge committing larval tissues to pupal histolysis."),
    ]
    for col, (nm, txt, corner, why) in enumerate(captions, 1):
        clips.append(text_block(col, nm, txt, "Bahnschrift", pal, corner, why))

    # Layer 6 AURA, Layer 7 GRAIN, Layer 8 SCOPE
    aura_types = ["Radial", "Vertical", "Horizontal", "Angular", "Radial", "Vertical", "Angular", "Horizontal"]
    for col in range(1, 9):
        c_hi = pal["accent"] if col >= 7 else pal["bright"]
        clips.append(aura_clip(col, "Leaf Aura %d" % col, pal, aura_types[col - 1], c_hi, pal["deep"],
                               "Subtle chlorophyll-to-gold optical wash unifies larval layers without muting contrast.", op=0.16))
        gk = ("static", "lines", "shaper")[(col - 1) % 3]
        clips.append(grain_clip(col, "Cuticle Grain %d" % col, pal, gk,
                                "Fine bright-field microscopy texture grounds the emerald tissue in living scale.", op=0.10))
        clips.append(scope_clip(col, "Resp Scope %d" % col, pal, 1 + (col % 3), 2 + col, 0.90, "low" if col % 2 else "mid",
                                "Clean horizontal respiratory oscilloscope reads bass and mid rhythm along the bottom edge."))

    return {
        "bible": {
            "name": "Instar",
            "slug": "instar",
            "theme": "Larval growth, Murray's-law tracheal respiration, and the endocrine ecdysone trigger",
            "world": "Emerald chlorophyll cuticle, luminous bifurcating respiratory trees, and golden pre-pupal hormone waves.",
            "palette": pal["entries"],
            "columns": ["Cuticle Grid", "Spiracle Pore", "Murray Trunk", "Peristalsis",
                        "Host Sap", "Hypoxic Mesh", "JH Decline", "20E Surge"],
            "text_corpus": [t.replace("\n", " - ") for _, t, _, _ in captions],
            "moments": [
                "Open on scenes 1 to 3 with faders 3 and 4 down: cells, breathing valves and branching tubes. Raise both on scene 4: white waves run over the heart tube (BODY 4, Dorsal Heart), and the tube lights up with the bass.",
                "On a build press Scene Launch 5, then UP three times: green, then yellow-green, then gold. That is the cue for deck 2.",
            ],
        },
        "deck": {"name": "Instar", "clips": clips},
    }


# ---------------------------------------------------------------------------
# DECK 2: HISTOLYSIS (Caspase-3 Apoptotic Waves & Hemolymph Liquefaction)
# ---------------------------------------------------------------------------
def build_deck_2():
    pal = PALETTES["histolysis"]
    clips = []

    # Layer 1 BED: Caspase Front (memory PDE varying Tissue & Stage structurally across all 8 scenes!)
    bed_specs = [
        ("Pupal Case",      dict(Stage=0.14, Tissue=0.05, Swirl=0.25, Front=0.55, Ground=0.72, Scale=0.35, Heat=0.20, Speed=0.38),
         None, "Intact striated larval muscle bundles sit sealed inside the dark crimson chrysalis as first caspase points ignite."),
        ("Sarcomere Cut",   dict(Stage=0.28, Tissue=0.10, Swirl=0.38, Front=0.68, Ground=0.68, Scale=0.48, Heat=0.35, Speed=0.46),
         {"Drive": fft("low", 9.0, 480, 0.08, 0.85)}, "Expanding apoptotic trigger waves cleave parallel larval sarcomere fibers into dark liquefied pockets."),
        ("Caspase Rings",   dict(Stage=0.46, Tissue=0.38, Swirl=0.50, Front=0.72, Ground=0.64, Scale=0.45, Heat=0.52, Speed=0.52),
         {"Drive": fft("mid", 9.5, 420, 0.10, 0.88)}, "Self-sustaining caspase-3 spiral wavefronts tear relentlessly through polygonal larval fat-body tissue."),
        ("Fat Body Melt",   dict(Stage=0.58, Tissue=0.50, Swirl=0.62, Front=0.64, Ground=0.60, Scale=0.52, Heat=0.62, Speed=0.56),
         {"Drive": fft("low", 9.0, 440, 0.10, 0.88)}, "Dissociating polygonal fat-body cells release molten amber lipid droplets into expanding lysis cavities."),
        ("Autophagosome",   dict(Stage=0.68, Tissue=0.62, Swirl=0.72, Front=0.75, Ground=0.58, Scale=0.58, Heat=0.70, Speed=0.58),
         None, "Autophagic vacuoles multiply behind each proteolytic front, recycling larval cytoplasm into raw monomers."),
        ("Midgut Villi",    dict(Stage=0.76, Tissue=0.88, Swirl=0.78, Front=0.65, Ground=0.58, Scale=0.44, Heat=0.78, Speed=0.60),
         {"Drive": fft("mid", 9.5, 380, 0.12, 0.90)}, "Folded larval midgut epithelium sloughs off and dissolves under colliding incandescent enzyme arcs."),
        ("Hemolymph Churn", dict(Stage=0.88, Tissue=0.95, Swirl=0.92, Front=0.58, Ground=0.54, Scale=0.62, Heat=0.88, Speed=0.64),
         {"Drive": fft("low", 10.0, 400, 0.12, 0.92)}, "Near-total liquefaction turns larval organs into turbulent amber-crimson nutrient soup swept by curl flow."),
        ("Primordial Soup", dict(Stage=0.96, Tissue=0.96, Swirl=0.95, Front=0.35, Ground=0.52, Scale=0.38, Heat=0.55, Speed=0.44),
         None, "Complete liquefaction leaves churning amber-crimson nutrient hemolymph ready to feed surviving imaginal discs."),
    ]
    for col, (nm, prm, ffm, why) in enumerate(bed_specs, 1):
        clips.append(clip(1, col, nm, "Caspase Front", prm, why, fft_map=ffm))

    # Layer 2 BODY: Pure-black Caspase Front rings (Ground=0) paired with dissolving anatomical support
    body_specs = [
        ("First Cleavage",  "Caspase Front", dict(Stage=0.22, Tissue=0.08, Swirl=0.35, Front=0.82, Ground=0.0, Scale=0.42, Heat=0.40, Speed=0.48),
         {"Drive": fft("mid", 9.0, 380, 0.06, 0.85)}, [], 0.92, "Isolated blazing caspase-3 trigger rings drawn on black reveal the advancing proteolytic shockfront."),
        ("Z-Disc Rupture",  "Line Scape",    dict(Tilt=18.0, Direction=90.0, **{"Position Y": 10.0, "Speed": 0.9, "Height": 11.0, "Jagginess": 0.45, "Wobble": 0.55, "Line Width": 0.9, "Fuzzyness": 0.22, "Color": c8(pal["bright"]), "Show Knots": False}),
         {"Jagginess": fft("high", 8.5, 280, 0.20, 0.85)}, [], 0.78, "Warping vermilion striations depict muscle Z-discs losing tension as proteases sever actomyosin."),
        ("Spiral Lysis",    "Caspase Front", dict(Stage=0.54, Tissue=0.45, Swirl=0.65, Front=0.78, Ground=0.0, Scale=0.54, Heat=0.68, Speed=0.56),
         {"Drive": fft("low", 9.5, 420, 0.08, 0.90)}, [], 0.94, "Pure-black excitable spiral cleavage arcs cut sharply across any bed without muddying dark voids."),
        ("Apoptotic Blebs", "Metaballs",     dict(Grid=7.0, Blend="Minimal", Size=0.26, Distance=0.36, Radius=0.46, Fuzzyness=0.14, Speed=2.6, Color=c8(pal["accent"]), **{"BG Color": "#00000000"}),
         {"Radius": fft("low", 8.5, 420, 0.28, 0.68)}, [], 0.82, "Amber apoptotic bodies bud off dying fat-body cells and drift in viscous pupal hemolymph."),
        ("Phagocyte Rim",   "Caspase Front", dict(Stage=0.72, Tissue=0.78, Swirl=0.75, Front=0.70, Ground=0.0, Scale=0.60, Heat=0.78, Speed=0.58),
         None, [], 0.92, "Glowing autophagic rims and floating hemocyte vesicles isolate cellular recycling on black."),
        ("Lumen Collapse",  "Tunnelines",    dict(**{"Color 1": c8(pal["bright"]), "Color 2": c8(pal["accent"]), "Line Width": 0.018, "Zoom": 1.6, "Vertical": 0.14, "Frequency": 0.35, "Horizontal": 0.16}),
         {"Frequency": fft("mid", 8.5, 360, 0.20, 1.10)}, [], 0.68, "Contracting concentric vermilion lines track the inward collapse of the larval midgut lumen."),
        ("Nutrient Eddy",   "Caspase Front", dict(Stage=0.90, Tissue=0.92, Swirl=0.95, Front=0.62, Ground=0.0, Scale=0.48, Heat=0.90, Speed=0.64),
         {"Drive": fft("mid", 9.5, 360, 0.10, 0.90)}, [], 0.94, "Swirling molten proteolytic embers and vesicles capture peak turbulent breakdown of larval organs."),
        ("Cooling Embers",  "Spiral",        dict(Direction="Anti-clockwise", **{"Control Mode": "Even", "Spread Even": 3.0, "Detail": 2.0, "Speed": 0.55, "Zoom": 1.35, "Leafs": 2.0, "Distortion": 18.0, "Fuzzyness": 0.26, "Color": c8(pal["accent"]), "BG Color": "#00000000"}),
         None, [], 0.72, "Slowing amber convection vortex settles dissolved amino acids into a calm pupal reservoir."),
    ]
    for col, (nm, src, prm, ffm, fx, op, why) in enumerate(body_specs, 1):
        clips.append(clip(2, col, nm, src, prm, why, fft_map=ffm, effects=fx, opacity=op))

    # Layer 3 FIGURE: Distinct structural figures on pure black
    fig_specs = [
        ("Seal Ring",       "Rings",         dict(**{"Num Rings": 12.0, "Size": 1.10, "Spacing": 0.28, "Line Width": 0.10, "Style": "Stroke", "Gap": 30.0, "Rotation Step": 22.0, "Color 1": c8(pal["bright"]), "Color 2": c8(pal["accent"])}),
         None, [], 0.78, "Sclerotizing pupal cuticle rings enclose the body cavity before enzymatic breakdown begins."),
        ("Caspase Spark",   "Caspase Front", dict(Stage=0.36, Tissue=0.18, Swirl=0.48, Front=0.88, Ground=0.0, Scale=0.62, Heat=0.58, Speed=0.54),
         {"Drive": fft("high", 9.0, 280, 0.08, 0.88)}, [], 0.92, "Razor-thin proteolytic initiation arcs flare across striated muscle fibers as apoptosis accelerates."),
        ("Wave Trace",      "Sine Wave",     dict(Waves=5.0, Mode="Line", **{"Line Width": 0.06, "Fuzzyness": 0.15, "Direction": "Horizontal", "Mirror": True, "Frequency": 5.5, "Main Speed": 3.8, "Modulator": 7.0, "Modulation Depth": 1.2, "Amplitude": 0.22, "Position": 0.5, "Color": c8(pal["paper"]), "BG Color": "#00000000"}),
         {"Amplitude": fft("mid", 9.0, 340, 0.12, 0.42)}, [], 0.80, "High-energy oscillating protease wave tracks autocatalytic caspase-3 amplification peaks."),
        ("Macrophage Ring", "Caspase Front", dict(Stage=0.64, Tissue=0.52, Swirl=0.68, Front=0.80, Ground=0.0, Scale=0.58, Heat=0.72, Speed=0.58),
         None, [], 0.90, "Isolated bright cleavage fronts and hemocyte clusters show phagocytes engulfing fat-body debris."),
        ("Vacuole Cluster", "Metaballs",     dict(Grid=9.0, Blend="Average", Size=0.22, Distance=0.30, Radius=0.40, Fuzzyness=0.12, Speed=3.0, Color=c8(pal["paper"]), **{"BG Color": "#00000000"}),
         {"Size": fft("mid", 8.5, 360, 0.16, 0.42)}, [], 0.80, "Acidic double-membrane autophagosomes fuse and swell as they digest larval organelles."),
        ("Villus Shear",    "Caspase Front", dict(Stage=0.80, Tissue=0.85, Swirl=0.84, Front=0.74, Ground=0.0, Scale=0.52, Heat=0.82, Speed=0.62),
         {"Drive": fft("low", 9.5, 400, 0.10, 0.90)}, [], 0.92, "Tearing molten ribbons trace midgut cell detachment and apoptosis inside the pupal abdomen."),
        ("Hemocyte Swarm",  "Spectral Drops", dict(Speed=0.72, Stillness=0.35, Detail=0.60, Glint=0.85, Size=0.52, Force=0.68, Low=c8(pal["mid"]), Mid=c8(pal["bright"]), High=c8(pal["paper"]), Input="External"),
         None, [], 0.82, "Motile plasmatocytes and phagocytic hemocytes swarm through the nutrient-laden hemolymph."),
        ("Dormant Niche",   "Rings",         dict(**{"Num Rings": 6.0, "Size": 0.55, "Spacing": 0.35, "Line Width": 0.08, "Style": "Stroke", "Gap": 18.0, "Rotation Step": 55.0, "Color 1": c8(pal["paper"]), "Color 2": c8(pal["accent"])}),
         {"Size": fft("low", 8.0, 620, 0.42, 0.82)}, [], 0.86, "Tiny sheltered pockets of undifferentiated imaginal cells survive untouched amid the liquid debris."),
    ]
    for col, (nm, src, prm, ffm, fx, op, why) in enumerate(fig_specs, 1):
        clips.append(clip(3, col, nm, src, prm, why, fft_map=ffm, effects=fx, opacity=op))

    # Layer 4 LIGHT: Non-red-strobing proteolytic glints, amber plumes, thermal blooms
    light_specs = [
        ("Seal Warmth",     "Gradient",         dict(Method="2 Colors", **{"Color 1": c8(pal["accent"], "ff"), "Color 2": "#00000000", "Mode": "Smooth", "Dither": 8.0, "Type": "Radial"}),
         None, 0.38, "Subtle central amber warmth marks rising metabolic heat inside the newly sealed pupa."),
        ("Protease Spark",  "Spectral Drops",   dict(Speed=0.58, Stillness=0.50, Detail=0.45, Glint=0.80, Size=0.44, Force=0.55, Low=c8(pal["bright"]), Mid=c8(pal["accent"]), High=c8(pal["paper"]), Input="External"),
         None, 0.74, "Bright amber proteolytic sparks erupt where caspase enzymes sever larval muscle filaments."),
        ("Trigger Corona",  "Spectral Eclipse", dict(Reach=0.55, Eclipse=0.25, Softness=0.68, Limb=0.60, Trail=0.52, Glow=0.48, Hue=0.09, Spread=0.08, Input="External"),
         None, 0.68, "Amber-orange halo ring expands with mid-frequency surges along active apoptotic wavefronts."),
        ("Lipid Flare",     "Spectral Bloom",   dict(Amount=0.52, Trail=0.50, Hue=0.10, Spread=0.10, Glow=0.68, Flow=0.62, Swirl=0.55, Input="External"),
         None, 0.66, "Swirling golden lipid bloom tracks bursting fat-body vacuoles fueling pupal biochemistry."),
        ("Lysosome Burst",  "Spectral Shape",   dict(Amount=18.0, Detail=36.0, Section=0.5, **{"Color 1": c8(pal["paper"]), "Color 2": c8(pal["accent"]), "Thickness": 0.16, "Glow": 0.32, "Scale": 0.36, "Gain": 0.38, "Input": "External"}),
         {"Scale": fft("low", 8.5, 360, 0.24, 0.50)}, 0.72, "Pulsing amber lysosomal geometry punctuates peaks of intracellular autophagic digestion."),
        ("Shear Streaks",   "Lines",            dict(Fuzzyness=0.42, Amount=22.0, Width=0.12, Rotation=145.0, Position=0.5, Color=c8(pal["accent"])),
         {"Width": fft("high", 8.0, 260, 0.05, 0.25)}, 0.48, "Diagonal high-frequency amber filaments trace shear currents tearing the dissolving midgut."),
        ("Convection Glow", "Spectral Bloom",   dict(Amount=0.58, Trail=0.58, Hue=0.08, Spread=0.12, Glow=0.72, Flow=0.75, Swirl=0.72, Input="External"),
         None, 0.70, "Molten amber convection glow tracks vigorous hemolymph mixing across the liquid cavity."),
        ("Quiet Ember",     "Gradient",         dict(Method="2 Colors", **{"Color 1": c8(pal["paper"], "ff"), "Color 2": "#00000000", "Mode": "Smooth", "Dither": 10.0, "Type": "Radial"}),
         {"Dither": fft("high", 6.5, 420, 4.0, 14.0)}, 0.36, "Calm ivory-amber focal glow centers on surviving imaginal cell nests as histolysis finishes."),
    ]
    for col, (nm, src, prm, ffm, op, why) in enumerate(light_specs, 1):
        clips.append(clip(4, col, nm, src, prm, why, fft_map=ffm, opacity=op))

    # Layer 5 TEXT
    captions = [
        ("Cap Seal",     "PUPAL CUTICLE\nSEALS THE BODY",          "BL", "Marks the sealed chrysalis stage where external feeding stops completely."),
        ("Cap Muscle",   "20E WITHOUT JH\nTRIGGERS LYSIS",         "TL", "Explains the hormonal rule: ecdysone minus Juvenile Hormone initiates histolysis."),
        ("Cap Caspase",  "CASPASE-3 WAVES\nSELF-PROPAGATE",        "BR", "States the real trigger-wave mechanism of rapid apoptotic spread across tissues."),
        ("Cap FatBody",  "FAT BODY DISSOCIATES\nINTO HEMOLYMPH",   "BL", "Describes larval fat body breaking into buoyant nutrient cells during pupation."),
        ("Cap Auto",     "AUTOPHAGY RECYCLES\nLARVAL PROTEINS",    "TR", "Notes intracellular self-digestion harvesting amino acids for adult organs."),
        ("Cap Midgut",   "LARVAL MIDGUT\nSLOUGHS AND MELTS",       "BR", "Documents real shedding and histolysis of the larval intestinal lining."),
        ("Cap Hemocyte", "PHAGOCYTES CLEAR\nAPOPTOTIC DEBRIS",     "TL", "Names the immune hemocytes engulfing cell fragments inside the pupa."),
        ("Cap Survive",  "IMAGINAL DISCS\nSURVIVE THE SOUP",       "BL", "Bridges directly to Deck 3: dormant diploid clusters resist caspase destruction."),
    ]
    for col, (nm, txt, corner, why) in enumerate(captions, 1):
        clips.append(text_block(col, nm, txt, "Barlow Condensed", pal, corner, why, size=0.88))

    aura_types = ["Vertical", "Radial", "Angular", "Horizontal", "Radial", "Angular", "Vertical", "Radial"]
    for col in range(1, 9):
        clips.append(aura_clip(col, "Lysis Aura %d" % col, pal, aura_types[col - 1], pal["bright"], pal["deep"],
                               "Warm proteolytic amber-rust veil binds dissolving tissue layers in deep pupal heat.", op=0.17))
        gk = ("static", "shaper", "lines")[(col - 1) % 3]
        clips.append(grain_clip(col, "Hemolymph Grn %d" % col, pal, gk,
                                "Fine suspended particulate grain suggests proteins and vesicles drifting in hemolymph.", op=0.11))
        clips.append(scope_clip(col, "Lysis Scope %d" % col, pal, 2 + (col % 3), 3 + col, 0.90, "low" if col % 2 else "mid",
                                "Bottom-edge proteolytic wave readout pulses proportionally to external bass and mid energy."))

    return {
        "bible": {
            "name": "Histolysis",
            "slug": "histolysis",
            "theme": "Programmed apoptotic trigger waves, autophagy, and enzymatic dissolution of the larval body",
            "world": "Dark umber gaps between glowing orange muscle bands and cells, pale amber caspase fronts that curl through them, and churning nutrient soup.",
            "palette": pal["entries"],
            "columns": ["Pupal Seal", "Sarcomere", "Caspase Wave", "Fat Lysis",
                        "Autophagy", "Midgut Melt", "Hemocyte Soup", "Primordial"],
            "text_corpus": [t.replace("\n", " - ") for _, t, _, _ in captions],
            "moments": [
                "Drop: from deck 1, scene 8, press RIGHT. The gold rings stay until you fire a scene. Scene Launch 3 then brings orange cells with black cracks.",
                "Put BODY 3 (Spiral Lysis, thin yellow outlines) over BED 7 (Hemolymph Churn, thick pale curls). Both follow the bass and swim across each other.",
            ],
        },
        "deck": {"name": "Histolysis", "clips": clips},
    }


# ---------------------------------------------------------------------------
# DECK 3: IMAGINAL (Imaginal Discs, Morphogen Gradients & Turing Patterning)
# ---------------------------------------------------------------------------
def build_deck_3():
    pal = PALETTES["imaginal"]
    clips = []

    # Layer 1 BED: Morphogen RD (Gray-Scott Turing PDE spanning all 4 developmental regimes!)
    bed_specs = [
        ("Mitotic Spots",   dict(Regime=0.04, Axis=0.20, Relief=0.65, Contours=0.35, Ground=0.72, Anisotropy=0.05, Scale=0.45, Speed=0.45),
         {"Drive": fft("low", 8.5, 520, 0.06, 0.82)}, "Isolated cyan mitotic morphogen spots divide inside dark blastoderm space as dormant discs awaken."),
        ("Dividing Foci",   dict(Regime=0.16, Axis=0.32, Relief=0.70, Contours=0.52, Ground=0.68, Anisotropy=0.10, Scale=0.52, Speed=0.48),
         {"Drive": fft("mid", 9.0, 440, 0.08, 0.85)}, "Activator-inhibitor foci bud outward in clonal clusters establishing proximal-distal leg coordinates."),
        ("Hh Polarity",     dict(Regime=0.34, Axis=0.75, Relief=0.62, Contours=0.58, Ground=0.66, Anisotropy=0.35, Scale=0.46, Speed=0.50),
         None, "Branching coral morphogen ridges orient along an anterior-posterior Hedgehog organizer gradient."),
        ("Wing Morphogen",  dict(Regime=0.46, Axis=0.50, Relief=0.68, Contours=0.62, Ground=0.65, Anisotropy=0.18, Scale=0.42, Speed=0.50),
         {"Drive": fft("low", 9.0, 480, 0.08, 0.85)}, "Lush labyrinthine Turing primordia sculpt prospective wing-blade folds across embryonic cobalt space."),
        ("Dpp Wg Grid",     dict(Regime=0.58, Axis=0.88, Relief=0.58, Contours=0.78, Ground=0.62, Anisotropy=0.52, Scale=0.50, Speed=0.52),
         {"Drive": fft("mid", 9.0, 400, 0.08, 0.86)}, "Crisp French-flag iso-concentration contours divide the disc into discrete Dpp and Wingless territories."),
        ("Retinal Wave",    dict(Regime=0.96, Axis=0.28, Relief=0.58, Contours=0.68, Ground=0.64, Anisotropy=0.10, Scale=0.48, Speed=0.54),
         {"Drive": fft("high", 9.0, 320, 0.08, 0.85)}, "Oscillating concentric morphogenetic target waves pulse across the eye-antennal sheet ahead of differentiation."),
        ("Hox Parasegment", dict(Regime=0.60, Axis=0.72, Relief=0.72, Contours=0.55, Ground=0.66, Anisotropy=0.88, Scale=0.52, Speed=0.48),
         None, "Strongly anisotropic diffusion stretches Turing labyrinths into crisp parallel Hox parasegmental body bands."),
        ("Body Plan Lock",  dict(Regime=0.78, Axis=0.45, Relief=0.66, Contours=0.74, Ground=0.68, Anisotropy=0.14, Scale=0.42, Speed=0.52),
         {"Drive": fft("low", 9.5, 440, 0.10, 0.90)}, "Concentric segmentation-clock waves lock bilateral thoracic organ primordia into adult body-plan symmetry."),
    ]
    for col, (nm, prm, ffm, why) in enumerate(bed_specs, 1):
        clips.append(clip(1, col, nm, "Morphogen RD", prm, why, fft_map=ffm))

    # Layer 2 BODY: Imaginal Disc (4 real organ primordia!) & pure-black Morphogen RD ridges
    body_specs = [
        ("Awakening Disc",  "Imaginal Disc", dict(Organ=0.10, Evert=0.28, Rings=0.42, Axes=0.45, Cells=0.35, Tone=0.35, Scale=0.48, Speed=0.42),
         None, [], 0.94, "Flat concentric embryonic disc rings stir from dormancy before telescopic appendage eversion begins."),
        ("Leg Telescope",   "Imaginal Disc", dict(Organ=0.14, Evert=0.88, Rings=0.82, Axes=0.70, Cells=0.55, Tone=0.52, Scale=0.62, Speed=0.48),
         {"Drive": fft("low", 9.5, 460, 0.08, 0.90)}, [], 0.96, "Zoomed concentric leg-disc epithelial rings telescope outward around a bright Distal-less tarsal tip."),
        ("Axial Ridges",    "Morphogen RD",  dict(Regime=0.42, Axis=0.80, Relief=0.70, Contours=0.75, Ground=0.0, Anisotropy=0.45, Scale=0.50, Speed=0.52),
         {"Drive": fft("mid", 9.0, 380, 0.08, 0.86)}, [], 0.90, "Isolated cyan Turing morphogen ridges on black trace Hedgehog-induced positional fold boundaries."),
        ("Wing Pouch Fold", "Imaginal Disc", dict(Organ=0.38, Evert=0.55, Rings=0.58, Axes=0.85, Cells=0.50, Tone=0.42, Scale=0.50, Speed=0.46),
         {"Drive": fft("low", 9.0, 440, 0.08, 0.88)}, [], 0.96, "Folded oval wing pouch carries glowing orthogonal Dpp and Wingless morphogen organizer stripes."),
        ("Organizer Axes",  "Geometry Pattern Maker", dict(Bloom=0.35, **{"Shape Types": "Vesica", "Shape Rounding": 0.65, "Line Ammount": 14.0, "Innter Color 1": c8(pal["accent"]), "Inner color 2": c8(pal["mid"]), "Outer Color 1": c8(pal["bright"]), "Outer Color 2": "#00000000"}),
         None, [], 0.72, "Symmetric nested contour rings echo orthogonal compartment intersections inside the growing wing pouch."),
        ("Eye Furrow",      "Imaginal Disc", dict(Organ=0.64, Evert=0.50, Rings=0.68, Axes=0.65, Cells=0.62, Tone=0.62, Scale=0.52, Speed=0.50),
         {"Drive": fft("mid", 9.5, 380, 0.08, 0.88)}, [], 0.96, "Curved morphogenetic furrow sweeps posterior-to-anterior, crystallizing hexagonal photoreceptor rosettes."),
        ("Hox Banding",     "Morphogen RD",  dict(Regime=0.58, Axis=0.75, Relief=0.68, Contours=0.80, Ground=0.0, Anisotropy=0.88, Scale=0.54, Speed=0.50),
         None, [], 0.90, "Anisotropic parallel Hox morphogen bands isolated on black map segmental identity along the trunk."),
        ("Clock Rings",     "Morphogen RD",  dict(Regime=0.96, Axis=0.30, Relief=0.62, Contours=0.75, Ground=0.0, Anisotropy=0.08, Scale=0.46, Speed=0.52),
         {"Drive": fft("low", 9.5, 420, 0.10, 0.92)}, [], 0.92, "Concentric segmentation-clock reaction-diffusion waves isolated on black pulse across thoracic axes."),
    ]
    for col, (nm, src, prm, ffm, fx, op, why) in enumerate(body_specs, 1):
        clips.append(clip(2, col, nm, src, prm, why, fft_map=ffm, effects=fx, opacity=op))

    # Layer 3 FIGURE: Crisp developmental diagrams & secondary imaginal discs on pure black (no duplicates!)
    fig_specs = [
        ("Mitotic Cluster", "Metaballs",     dict(Grid=6.0, Blend="Minimal", Size=0.25, Distance=0.38, Radius=0.42, Fuzzyness=0.14, Speed=1.8, Color=c8(pal["accent"]), **{"BG Color": "#00000000"}),
         {"Radius": fft("low", 8.0, 500, 0.28, 0.65)}, [], 0.82, "Synchronously dividing diploid cells expand each microscopic imaginal disc cluster exponentially."),
        ("Distal Rings",    "Rings",         dict(**{"Num Rings": 11.0, "Size": 0.95, "Spacing": 0.30, "Line Width": 0.09, "Style": "Stroke", "Gap": 20.0, "Rotation Step": 30.0, "Color 1": c8(pal["paper"]), "Color 2": c8(pal["accent"])}),
         None, [], 0.78, "Concentric cyan-white rings trace nested Dachshund and Distal-less gene expression domains."),
        ("Compartment Cut", "Morphogen RD",  dict(Regime=0.12, Axis=0.85, Relief=0.65, Contours=0.60, Ground=0.0, Anisotropy=0.12, Scale=0.56, Speed=0.46),
         {"Drive": fft("high", 8.5, 300, 0.06, 0.84)}, [], 0.92, "Isolated dividing mitotic morphogen foci on black show anterior-posterior clonal proliferation."),
        ("Margin Wave",     "Sine Wave",     dict(Waves=3.0, Mode="Line", **{"Line Width": 0.06, "Fuzzyness": 0.14, "Direction": "Horizontal", "Mirror": True, "Frequency": 4.0, "Main Speed": 2.6, "Modulator": 6.0, "Modulation Depth": 0.85, "Amplitude": 0.16, "Position": 0.5, "Color": c8(pal["paper"]), "BG Color": "#00000000"}),
         {"Amplitude": fft("mid", 8.5, 380, 0.08, 0.34)}, [], 0.80, "Standing dorsal-ventral Wingless concentration wave defines the future perimeter of the butterfly wing."),
        ("Dpp Crosshair",   "Imaginal Disc", dict(Organ=0.42, Evert=0.78, Rings=0.30, Axes=1.00, Cells=0.65, Tone=0.72, Scale=0.68, Speed=0.48),
         None, [], 0.94, "High-magnification orthogonal Dpp and Wg morphogen axes define Cartesian coordinates for wing outgrowth."),
        ("Ommatidia Seeds", "Spectral Shape", dict(Amount=16.0, Detail=6.0, Section=0.5, **{"Color 1": c8(pal["paper"]), "Color 2": c8(pal["accent"]), "Thickness": 0.16, "Glow": 0.32, "Scale": 0.38, "Gain": 0.34, "Input": "External"}),
         {"Scale": fft("high", 8.5, 280, 0.28, 0.50)}, [], 0.78, "Thin rings stand for the photoreceptor clusters that form in precise order behind the eye furrow."),
        ("Hox Ladder",      "Lines",         dict(Fuzzyness=0.22, Amount=18.0, Width=0.14, Rotation=0.0, Position=0.5, Color=c8(pal["accent"])),
         {"Width": fft("low", 8.0, 480, 0.08, 0.32)}, [], 0.72, "Ordered horizontal Hox gene stripes assign thoracic segments T2 and T3 to forewing and hindwing fate."),
        ("Bilateral Pair",  "Imaginal Disc", dict(Organ=0.92, Evert=0.80, Rings=0.72, Axes=0.85, Cells=0.58, Tone=0.70, Scale=0.54, Speed=0.50),
         {"Drive": fft("mid", 9.0, 400, 0.10, 0.88)}, [], 0.95, "Mirror-symmetric right and left thoracic imaginal discs complete eversion into paired pupal wing blades."),
    ]
    for col, (nm, src, prm, ffm, fx, op, why) in enumerate(fig_specs, 1):
        clips.append(clip(3, col, nm, src, prm, why, fft_map=ffm, effects=fx, opacity=op))

    # Layer 4 LIGHT
    light_specs = [
        ("Mitosis Pulse",   "Spectral Drops",   dict(Speed=0.48, Stillness=0.60, Detail=0.42, Glint=0.80, Size=0.42, Force=0.48, Low=c8(pal["mid"]), Mid=c8(pal["bright"]), High=c8(pal["paper"]), Input="External"),
         None, 0.72, "Crisp ice-cyan sparks track rapid synchronous cell divisions across awakening imaginal discs."),
        ("Dll Tip Glow",    "Gradient",         dict(Method="2 Colors", **{"Color 1": c8(pal["paper"], "ff"), "Color 2": "#00000000", "Mode": "Smooth", "Dither": 8.0, "Type": "Radial"}),
         {"Dither": fft("high", 7.0, 300, 3.0, 14.0)}, 0.40, "Focused aqua spotlight marks peak Distal-less concentration at the telescoping leg apex."),
        ("Hh Wave Halo",    "Spectral Eclipse", dict(Reach=0.50, Eclipse=0.26, Softness=0.70, Limb=0.58, Trail=0.46, Glow=0.44, Hue=0.52, Spread=0.10, Input="External"),
         None, 0.68, "Electric cyan eclipse ring echoes short-range Hedgehog signaling across the A/P compartment edge."),
        ("Pouch Sheen",     "Spectral Bloom",   dict(Amount=0.46, Trail=0.48, Hue=0.51, Spread=0.12, Glow=0.62, Flow=0.58, Swirl=0.38, Input="External"),
         None, 0.64, "Translucent cyan morphogen mist highlights folding epithelial sheets inside the wing pouch."),
        ("Axis Beacon",     "Spectral Shape",   dict(Amount=12.0, Detail=4.0, Section=0.5, **{"Color 1": c8(pal["paper"]), "Color 2": c8(pal["accent"]), "Thickness": 0.14, "Glow": 0.34, "Scale": 0.34, "Gain": 0.36, "Input": "External"}),
         {"Scale": fft("mid", 8.5, 360, 0.24, 0.48)}, 0.70, "Four-fold diamond pulse marks the high-concentration intersection of Dpp and Wingless axes."),
        ("Furrow Glint",    "Lines",            dict(Fuzzyness=0.38, Amount=14.0, Width=0.10, Rotation=90.0, Position=0.5, Color=c8(pal["paper"])),
         {"Width": fft("high", 8.5, 240, 0.04, 0.22)}, 0.54, "Vertical ice-white wave lines track the sweeping differentiation front across the retinal field."),
        ("Clock Tick",      "Spectral Drops",   dict(Speed=0.56, Stillness=0.55, Detail=0.52, Glint=0.84, Size=0.46, Force=0.52, Low=c8(pal["bright"]), Mid=c8(pal["accent"]), High=c8(pal["paper"]), Input="External"),
         None, 0.74, "Rhythmic cyan pulses punctuate oscillatory segmentation-clock waves specifying thoracic fate."),
        ("Symmetry Aura",   "Spectral Eclipse", dict(Reach=0.60, Eclipse=0.22, Softness=0.68, Limb=0.62, Trail=0.52, Glow=0.50, Hue=0.50, Spread=0.08, Input="External"),
         None, 0.70, "Luminous teal-white halo crowns completed bilateral disc eversion ready for scale patterning."),
    ]
    for col, (nm, src, prm, ffm, op, why) in enumerate(light_specs, 1):
        clips.append(clip(4, col, nm, src, prm, why, fft_map=ffm, opacity=op))

    # Layer 5 TEXT
    captions = [
        ("Cap Awaken",   "IMAGINAL DISCS\nAWAKEN FROM DORMANCY",   "TL", "Explains that adult organs grow from embryonic diploid clusters spared during lysis."),
        ("Cap Leg",      "TELESCOPIC EVERSION\nFOLDS INTO LEGS",   "BL", "Describes real concentric epithelial rings telescoping outward into jointed legs."),
        ("Cap Hh",       "HEDGEHOG DEFINES\nANTERIOR / POSTERIOR", "TR", "States the conserved Hedgehog compartment boundary patterning insect discs."),
        ("Cap Pouch",    "TURING DIFFUSION\nCARVES PRIMORDIA",     "BR", "Links activator-inhibitor reaction-diffusion directly to embryonic pattern formation."),
        ("Cap DppWg",    "DPP AND WINGLESS\nSET WING AXES",        "TL", "Names the two orthogonal morphogen gradients establishing 2D wing coordinates."),
        ("Cap Furrow",   "MORPHOGENETIC FURROW\nBUILDS THE EYE",   "BL", "Names the real sweeping differentiation wave behind which ommatidia crystallize."),
        ("Cap Hox",      "HOX GENES ASSIGN\nTHORACIC IDENTITY",    "TR", "Notes homeotic transcription factors distinguishing forewing and hindwing discs."),
        ("Cap Bilateral","BILATERAL BODY PLAN\nLOCKED IN PLACE",   "BR", "Marks completion of adult organ morphogenesis before wing-scale differentiation."),
    ]
    for col, (nm, txt, corner, why) in enumerate(captions, 1):
        clips.append(text_block(col, nm, txt, "Cascadia Mono", pal, corner, why, size=0.76))

    aura_types = ["Radial", "Angular", "Horizontal", "Vertical", "Radial", "Horizontal", "Vertical", "Angular"]
    for col in range(1, 9):
        clips.append(aura_clip(col, "Morph Aura %d" % col, pal, aura_types[col - 1], pal["bright"], pal["deep"],
                               "Cool embryonic cyan-cobalt wash reinforces confocal-microscopy depth across the disc.", op=0.16))
        gk = ("lines", "static", "shaper")[(col - 1) % 3]
        clips.append(grain_clip(col, "Disc Grain %d" % col, pal, gk,
                                "Subtle fluorescence grain adds crisp microscopic scale without obscuring Turing contours.", op=0.10))
        clips.append(scope_clip(col, "Morph Scope %d" % col, pal, 1 + (col % 3), 4 + col, 0.90, "mid" if col % 2 else "low",
                                "Cyan morphogenesis waveform tracks live mid and bass amplitude along the lower frame."))

    return {
        "bible": {
            "name": "Imaginal",
            "slug": "imaginal",
            "theme": "Imaginal disc awakening, Gray-Scott Turing morphogen fields, and telescopic appendage eversion",
            "world": "Deep blastoderm cobalt, sculpted cyan activator-inhibitor labyrinths, and luminous axial crosshairs.",
            "palette": pal["entries"],
            "columns": ["Disc Awaken", "Leg Eversion", "Hh Boundary", "Wing Pouch",
                        "Dpp Wg Cross", "Eye Furrow", "Hox Stripes", "Thorax Twin"],
            "text_corpus": [t.replace("\n", " - ") for _, t, _, _ in captions],
            "moments": [
                "From deck 2 press RIGHT, then Scene Launch 1: hot orange gives way to one cold blue disc in the dark.",
                "The BED grows: small islands first, after about twenty seconds they fill the picture. Fire it early. It begins again only after more than ten seconds in other scenes of this deck.",
                "When BED 4 (Wing Morphogen) is full, press BODY 4 (Wing Pouch Fold). Fader 1 is the maze, fader 2 the folded wing disc: raise one while you lower the other.",
            ],
        },
        "deck": {"name": "Imaginal", "clips": clips},
    }


# ---------------------------------------------------------------------------
# DECK 4: SCALES (Notch-Delta Tiling, Dll Eyespots, WntA Bands & Chitin Iridescence)
# ---------------------------------------------------------------------------
def build_deck_4():
    pal = PALETTES["scales"]
    clips = []

    # Layer 1 BED: Chitin Scales (4 distinct patterning regimes + microscope-to-wing macro scale!)
    bed_specs = [
        ("Notch Sockets",   dict(Pattern=0.94, ScaleSize=0.62, Ridges=0.45, Teeth=0.25, Film=0.32, Ground=0.58, Flutter=0.30, Speed=0.42),
         {"Drive": fft("mid", 8.5, 420, 0.06, 0.84)}, "Notch-Delta lateral inhibition spaces glowing nascent scale mother sockets across the bare wing blade."),
        ("Emerging Rows",   dict(Pattern=0.84, ScaleSize=0.48, Ridges=0.58, Teeth=0.42, Film=0.44, Ground=0.56, Flutter=0.38, Speed=0.45),
         None, "Scale precursor cells align into staggered crystalline rows before extending flattened chitin blades."),
        ("Macro Shingles",  dict(Pattern=0.06, ScaleSize=0.86, Ridges=0.82, Teeth=0.85, Film=0.52, Ground=0.62, Flutter=0.44, Speed=0.44),
         {"Drive": fft("high", 9.0, 320, 0.08, 0.86)}, "Microscope close-up of overlapping serrated wing scales reveals five apical teeth and photonic ridges."),
        ("Bragg Carpet",    dict(Pattern=0.14, ScaleSize=0.24, Ridges=0.92, Teeth=0.55, Film=0.64, Ground=0.60, Flutter=0.65, Speed=0.48),
         {"Drive": fft("mid", 9.0, 380, 0.08, 0.88)}, "Thousands of imbricated micro-scales sweep with royal-violet and orchid thin-film Bragg interference."),
        ("Dll Eyespot",     dict(Pattern=0.38, ScaleSize=0.44, Ridges=0.68, Teeth=0.55, Film=0.42, Ground=0.58, Flutter=0.42, Speed=0.46),
         {"Drive": fft("low", 9.5, 460, 0.08, 0.90)}, "Distal-less focal signaling organizes individual scales into a single concentric hindwing eyespot ocellus."),
        ("Ocellus Arc",     dict(Pattern=0.38, ScaleSize=0.32, Ridges=0.78, Teeth=0.64, Film=0.78, Ground=0.60, Flutter=0.48, Speed=0.48),
         None, "Curved submarginal arc of three Vanessa cardui hindwing ocelli shows discrete single-scale color fate."),
        ("WntA Corridors",  dict(Pattern=0.64, ScaleSize=0.46, Ridges=0.72, Teeth=0.60, Film=0.42, Ground=0.60, Flutter=0.45, Speed=0.46),
         {"Drive": fft("low", 9.0, 440, 0.08, 0.88)}, "Dark melanin wing veins frame scalloped WntA symmetry-system bands painted in iridescent violet scales."),
        ("Full Mosaic",     dict(Pattern=0.68, ScaleSize=0.20, Ridges=0.85, Teeth=0.50, Film=0.78, Ground=0.62, Flutter=0.58, Speed=0.50),
         {"Drive": fft("mid", 9.5, 400, 0.10, 0.90)}, "Complete painted wing mosaic unites marginal pearl beads, dark vein borders, and shimmering photonic rows."),
    ]
    for col, (nm, prm, ffm, why) in enumerate(bed_specs, 1):
        clips.append(clip(1, col, nm, "Chitin Scales", prm, why, fft_map=ffm))

    # Layer 2 BODY: Pure-black Chitin Scales accents (Ground=0) & structural grating support
    body_specs = [
        ("Lateral Buds",    "Chitin Scales", dict(Pattern=0.92, ScaleSize=0.56, Ridges=0.50, Teeth=0.20, Film=0.62, Ground=0.0, Flutter=0.35, Speed=0.46),
         {"Drive": fft("high", 9.0, 300, 0.06, 0.85)}, [], 0.92, "Isolated glowing Notch-Delta socket rows on pure black show lateral inhibition spacing in action."),
        ("Socket Lattice",  "Geometry Pattern Maker", dict(Bloom=0.32, **{"Shape Types": "Hexagon", "Shape Rounding": 0.25, "Line Ammount": 16.0, "Innter Color 1": c8(pal["bright"]), "Inner color 2": c8(pal["accent"]), "Outer Color 1": c8(pal["mid"]), "Outer Color 2": "#00000000"}),
         None, [], 0.72, "Hexagonal lateral-inhibition boundaries frame the geometric spacing of emerging wing-scale cells."),
        ("Ridge Grating",   "Lines",         dict(Fuzzyness=0.24, Amount=42.0, Width=0.14, Rotation=90.0, Position=0.5, Color=c8(pal["bright"])),
         {"Width": fft("high", 8.5, 260, 0.06, 0.28)}, [], 0.68, "Parallel longitudinal chitin nanograting bars diffract incident light into royal-violet sheen."),
        ("Bragg Shimmer",   "Chitin Scales", dict(Pattern=0.10, ScaleSize=0.68, Ridges=0.95, Teeth=0.80, Film=0.78, Ground=0.0, Flutter=0.75, Speed=0.50),
         {"Drive": fft("mid", 9.0, 360, 0.08, 0.88)}, [], 0.92, "Pure-black macro shimmering chitin scales sweep radiant violet-magenta Bragg pulses across the frame."),
        ("Ocellus Rings",   "Rings",         dict(**{"Num Rings": 10.0, "Size": 1.05, "Spacing": 0.26, "Line Width": 0.14, "Style": "Alternate", "Gap": 15.0, "Rotation Step": 24.0, "Color 1": c8(pal["accent"]), "Color 2": c8(pal["bright"])}),
         {"Line Width": fft("low", 8.5, 480, 0.08, 0.28)}, [], 0.76, "Concentric magenta and violet target rings echo morphogen thresholds radiating from the eyespot focus."),
        ("Pupil Arc",       "Chitin Scales", dict(Pattern=0.38, ScaleSize=0.34, Ridges=0.80, Teeth=0.62, Film=0.82, Ground=0.0, Flutter=0.45, Speed=0.48),
         {"Drive": fft("low", 9.5, 420, 0.08, 0.90)}, [], 0.95, "Isolated three-ocelli hindwing eyespot arc floats cleanly on pure black for live pad layering."),
        ("Vein Framing",    "Chitin Scales", dict(Pattern=0.66, ScaleSize=0.52, Ridges=0.78, Teeth=0.60, Film=0.48, Ground=0.0, Flutter=0.48, Speed=0.48),
         None, [], 0.94, "Scalloped WntA iridescent bands and marginal pearl beads isolated on black frame dark wing veins."),
        ("Lamella Stack",   "Tunnelines",    dict(**{"Color 1": c8(pal["bright"]), "Color 2": c8(pal["accent"]), "Line Width": 0.015, "Zoom": 1.8, "Vertical": 0.10, "Frequency": 0.28, "Horizontal": 0.12}),
         {"Frequency": fft("mid", 8.5, 360, 0.16, 0.95)}, [], 0.68, "Layered violet-magenta interference fringes illustrate constructive reflection inside chitin lamellae."),
    ]
    for col, (nm, src, prm, ffm, fx, op, why) in enumerate(body_specs, 1):
        clips.append(clip(2, col, nm, src, prm, why, fft_map=ffm, effects=fx, opacity=op))

    # Layer 3 FIGURE: Jewelled eyespot/scale figures & photonic geometry on black
    fig_specs = [
        ("Delta Signals",   "Spectral Shape", dict(Amount=14.0, Detail=6.0, Section=0.5, **{"Color 1": c8(pal["paper"]), "Color 2": c8(pal["bright"]), "Thickness": 0.15, "Glow": 0.30, "Scale": 0.36, "Gain": 0.35, "Input": "External"}),
         {"Scale": fft("mid", 8.0, 380, 0.26, 0.48)}, [], 0.78, "Thin rings stand for the signal with which each committed scale cell silences its immediate neighbors."),
        ("Row Alignment",   "Chitin Scales", dict(Pattern=0.86, ScaleSize=0.42, Ridges=0.65, Teeth=0.40, Film=0.38, Ground=0.0, Flutter=0.40, Speed=0.46),
         None, [], 0.92, "Staggered nascent scale rows emerge cleanly on black as crystalline shingle ordering takes hold."),
        ("Serrated Edge",   "Chitin Scales", dict(Pattern=0.08, ScaleSize=0.90, Ridges=0.90, Teeth=0.92, Film=0.65, Ground=0.0, Flutter=0.52, Speed=0.46),
         {"Drive": fft("high", 9.0, 280, 0.08, 0.88)}, [], 0.94, "Giant backlit serrated chitin scales display five sculpted apical teeth and fine cross-ribs."),
        ("Thin-Film Wave",  "Sine Wave",     dict(Waves=6.0, Mode="Line", **{"Line Width": 0.05, "Fuzzyness": 0.16, "Direction": "Horizontal", "Mirror": True, "Frequency": 4.5, "Main Speed": 2.8, "Modulator": 6.0, "Modulation Depth": 1.0, "Amplitude": 0.18, "Position": 0.5, "Color": c8(pal["paper"]), "BG Color": "#00000000"}),
         {"Amplitude": fft("high", 8.5, 280, 0.10, 0.35)}, [], 0.78, "Constructive thin-film optical interference waves show how chitin thickness selects violet wavelengths."),
        ("Focal Center",    "Chitin Scales", dict(Pattern=0.36, ScaleSize=0.46, Ridges=0.75, Teeth=0.58, Film=0.58, Ground=0.0, Flutter=0.44, Speed=0.48),
         {"Drive": fft("low", 9.5, 440, 0.08, 0.90)}, [], 0.95, "Complete Distal-less ocellus isolated on pure black stands alone as a dramatic iconic wing-spot pad."),
        ("Ommochrome",      "Metaballs",     dict(Grid=5.0, Blend="Minimal", Size=0.30, Distance=0.40, Radius=0.45, Fuzzyness=0.16, Speed=1.8, Color=c8(pal["accent"]), **{"BG Color": "#00000000"}),
         {"Radius": fft("mid", 8.5, 420, 0.30, 0.65)}, [], 0.78, "Optix-activated ommochrome pigment granules flood magenta rings surrounding structural blue-violet cores."),
        ("Band Contour",    "Line Scape",    dict(Tilt=26.0, Direction=0.0, **{"Position Y": 11.0, "Speed": 0.7, "Height": 12.0, "Jagginess": 0.22, "Wobble": 0.30, "Line Width": 0.75, "Fuzzyness": 0.24, "Color": c8(pal["accent"]), "Show Knots": False}),
         None, [], 0.74, "Scalloped magenta elevation contours echo WntA symmetry borders arching between adjacent wing veins."),
        ("Wing Jewel",      "Chitin Scales", dict(Pattern=0.66, ScaleSize=0.34, Ridges=0.88, Teeth=0.64, Film=0.85, Ground=0.0, Flutter=0.62, Speed=0.50),
         {"Drive": fft("mid", 9.5, 360, 0.10, 0.92)}, [], 0.95, "Dense iridescent wing-border mosaic with pearl beads shines on black as scale differentiation finishes."),
    ]
    for col, (nm, src, prm, ffm, fx, op, why) in enumerate(fig_specs, 1):
        clips.append(clip(3, col, nm, src, prm, why, fft_map=ffm, effects=fx, opacity=op))

    # Layer 4 LIGHT
    light_specs = [
        ("Socket Glint",    "Spectral Drops",   dict(Speed=0.46, Stillness=0.62, Detail=0.44, Glint=0.85, Size=0.40, Force=0.46, Low=c8(pal["mid"]), Mid=c8(pal["bright"]), High=c8(pal["paper"]), Input="External"),
         None, 0.74, "Lilac pinpoint flashes mark newly anchored chitin pedicel sockets across the pupal wing sheet."),
        ("Row Sheen",       "Lines",            dict(Fuzzyness=0.40, Amount=28.0, Width=0.08, Rotation=0.0, Position=0.5, Color=c8(pal["paper"])),
         {"Width": fft("high", 8.5, 240, 0.03, 0.18)}, 0.50, "Crisp horizontal diffraction lines sweep softly across newly aligned rows of scale mother cells."),
        ("Ridge Specular",  "Spectral Bloom",   dict(Amount=0.50, Trail=0.46, Hue=0.78, Spread=0.14, Glow=0.68, Flow=0.58, Swirl=0.42, Input="External"),
         None, 0.68, "Iridescent violet-orchid bloom catches grazing angles along parallel chitin ridge nanostructures."),
        ("Bragg Flash",     "Spectral Eclipse", dict(Reach=0.54, Eclipse=0.26, Softness=0.68, Limb=0.60, Trail=0.48, Glow=0.48, Hue=0.80, Spread=0.12, Input="External"),
         None, 0.70, "Shifting violet-magenta interference corona tracks high-frequency structural color glints."),
        ("Pupil Spark",     "Gradient",         dict(Method="2 Colors", **{"Color 1": c8(pal["paper"], "ff"), "Color 2": "#00000000", "Mode": "Smooth", "Dither": 8.0, "Type": "Radial"}),
         {"Dither": fft("high", 7.0, 280, 3.0, 14.0)}, 0.42, "Soft pearl-lilac highlight anchors the white structural focal scales at the center of the ocellus."),
        ("Optix Halo",      "Spectral Shape",   dict(Amount=16.0, Detail=32.0, Section=0.5, **{"Color 1": c8(pal["paper"]), "Color 2": c8(pal["accent"]), "Thickness": 0.15, "Glow": 0.34, "Scale": 0.36, "Gain": 0.36, "Input": "External"}),
         {"Scale": fft("low", 8.5, 400, 0.25, 0.48)}, 0.72, "Glowing orchid-magenta pulse ring echoes Optix pigment gene activation around the eyespot."),
        ("Marginal Beads",  "Spectral Drops",   dict(Speed=0.52, Stillness=0.58, Detail=0.55, Glint=0.88, Size=0.46, Force=0.52, Low=c8(pal["bright"]), Mid=c8(pal["accent"]), High=c8(pal["paper"]), Input="External"),
         None, 0.76, "Bright lilac-white droplets sparkle like submarginal scale spots lining the painted wing edge."),
        ("Iridescent Veil", "Spectral Bloom",   dict(Amount=0.54, Trail=0.52, Hue=0.82, Spread=0.14, Glow=0.70, Flow=0.65, Swirl=0.50, Input="External"),
         None, 0.70, "Rich violet-orchid photonic veil crowns the finished wing pattern inside the mature chrysalis."),
    ]
    for col, (nm, src, prm, ffm, op, why) in enumerate(light_specs, 1):
        clips.append(clip(4, col, nm, src, prm, why, fft_map=ffm, opacity=op))

    # Layer 5 TEXT
    captions = [
        ("Cap Notch",   "NOTCH-DELTA SIGNAL\nSPACES SCALE CELLS",     "TL", "Names the real lateral-inhibition pathway spacing wing-scale precursors into rows."),
        ("Cap Rows",    "IMBRICATED ROWS\nOVERLAP LIKE SHINGLES",    "BL", "Describes the staggered shingle geometry of lepidopteran wing scales."),
        ("Cap Chitin",  "CHITIN LAMELLAE\nDIFFRACT VIOLET LIGHT",    "TR", "Explains structural coloration produced by nanoscale chitin ridge architecture."),
        ("Cap Film",    "LOWER-LAMINA FILM\nTUNES IRIDESCENCE",      "BR", "Cites the real lower-lamina thin-film thickness mechanism in Nymphalid scales."),
        ("Cap Dll",     "DISTAL-LESS FOCUS\nPAINTS THE EYESPOT",     "TL", "Names the Distal-less transcription factor specifying hindwing ocellus centers."),
        ("Cap Optix",   "OPTIX ACTIVATES\nOMMOCHROME PIGMENT",       "BL", "Cites the Optix gene triggering red-magenta ommochrome synthesis in Vanessa cardui."),
        ("Cap WntA",    "WNTA SHAPES VEIN\nSYMMETRY BANDS",          "TR", "Names the WntA ligand establishing vein-bounded borders and symmetry systems."),
        ("Cap Mosaic",  "ONE CELL, ONE SCALE\nONE COMMITTED FATE",   "BR", "States the biological fact that each individual scale cell executes one color fate."),
    ]
    for col, (nm, txt, corner, why) in enumerate(captions, 1):
        clips.append(text_block(col, nm, txt, "Montserrat", pal, corner, why, size=0.78))

    aura_types = ["Angular", "Horizontal", "Radial", "Vertical", "Radial", "Angular", "Horizontal", "Radial"]
    for col in range(1, 9):
        clips.append(aura_clip(col, "Scale Aura %d" % col, pal, aura_types[col - 1], pal["accent"], pal["deep"],
                               "Jewel-toned violet-orchid wash unifies structural color scales across dark melanin membranes.", op=0.17))
        gk = ("shaper", "lines", "static")[(col - 1) % 3]
        clips.append(grain_clip(col, "Chitin Grain %d" % col, pal, gk,
                                "Fine micro-rib texture reinforces scanning-electron scale craft across Deck 4.", op=0.10))
        clips.append(scope_clip(col, "Optic Scope %d" % col, pal, 2 + (col % 2), 3 + col, 0.90, "high" if col % 2 else "mid",
                                "Lilac photonic readout traces crisp high and mid harmonics along the bottom margin."))

    return {
        "bible": {
            "name": "Scales",
            "slug": "scales",
            "theme": "Notch-Delta scale spacing, Distal-less eyespots, WntA bands, and chitin structural iridescence",
            "world": "Melanin-dark wing membranes tiled with shimmering royal-violet, indigo, and orchid-magenta scalloped scales.",
            "palette": pal["entries"],
            "columns": ["Notch Socket", "Scale Row", "Chitin Tooth", "Ridge Grating",
                        "Dll Eyespot", "Ocellus Core", "WntA Bands", "Wing Mosaic"],
            "text_corpus": [t.replace("\n", " - ") for _, t, _, _ in captions],
            "moments": [
                "Scene Launch 3, then 5: from giant toothed scales to a whole eyespot made of small ones.",
                "BED 4 (Bragg Carpet) shimmers with the mids. Put BODY 5 (Ocellus Rings) or BODY 6 (Pupil Arc, three eyespots) on top: the bass makes the rings thicker and the eyespots brighter.",
            ],
        },
        "deck": {"name": "Scales", "clips": clips},
    }


# ---------------------------------------------------------------------------
# DECK 5: ECLOSION (Hemolymph Wing Inflation, Sclerotization & Sky-Compass Flight)
# ---------------------------------------------------------------------------
def build_deck_5():
    pal = PALETTES["eclosion"]
    clips = []

    # Layer 1 BED: Wing Venation (memory hydraulic PDE across 3 anatomical layouts + inflation stages!)
    bed_specs = [
        ("Crumpled Wing",   dict(Layout=0.12, Unfurl=0.16, Branches=0.45, Pulse=0.42, Ground=0.64, Gold=0.30, Scale=0.42, Speed=0.42),
         {"Drive": fft("low", 9.0, 500, 0.08, 0.85)}, "Freshly emerged forewing pleats stay tightly folded as the first cardiac hemolymph pulses reach the hinge."),
        ("Costa Surge",     dict(Layout=0.20, Unfurl=0.52, Branches=0.60, Pulse=0.72, Ground=0.62, Gold=0.50, Scale=0.46, Speed=0.48),
         {"Drive": fft("low", 9.5, 440, 0.10, 0.90)}, "Strong hydraulic hemolymph boluses surge along the curved costal arch and radial veins toward the apex."),
        ("Airfoil Unfurl",  dict(Layout=0.26, Unfurl=0.92, Branches=0.78, Pulse=0.68, Ground=0.60, Gold=0.68, Scale=0.48, Speed=0.48),
         None, "Interveinal wing panels flatten smoothly into a taut sunlit airfoil backlit against deep dawn cobalt."),
        ("Bursicon Tan",    dict(Layout=0.46, Unfurl=0.55, Branches=0.60, Pulse=0.65, Ground=0.62, Gold=0.78, Scale=0.46, Speed=0.46),
         {"Drive": fft("mid", 9.0, 420, 0.08, 0.88)}, "Bilateral paired wings unfurl symmetrically as bursicon cross-links and hardens the golden chitin veins."),
        ("Sclerotized",     dict(Layout=0.52, Unfurl=0.95, Branches=0.75, Pulse=0.70, Ground=0.62, Gold=0.88, Scale=0.45, Speed=0.50),
         {"Drive": fft("low", 9.5, 420, 0.10, 0.92)}, "Fully inflated forewing and hindwing lobes lock rigid in warm sunlit amber-gold over high-altitude blue."),
        ("Discal Lattice",  dict(Layout=0.80, Unfurl=0.72, Branches=0.55, Pulse=0.62, Ground=0.60, Gold=0.52, Scale=0.44, Speed=0.46),
         None, "Close-up of the anastomosing polygonal wing-vein lattice shows hydraulic pressure equilibrating across cells."),
        ("Zenith Membrane", dict(Layout=0.88, Unfurl=0.94, Branches=0.72, Pulse=0.58, Ground=0.64, Gold=0.65, Scale=0.52, Speed=0.48),
         {"Drive": fft("mid", 8.5, 420, 0.08, 0.85)}, "Taut golden-azure micro-vein network gleams under high-altitude polarized dawn skylight before takeoff."),
        ("Soaring Span",    dict(Layout=0.48, Unfurl=1.00, Branches=0.85, Pulse=0.82, Ground=0.66, Gold=0.92, Scale=0.42, Speed=0.52),
         {"Drive": fft("low", 10.0, 400, 0.12, 0.94)}, "Full adult wingspan radiates sunlit ivory-gold hydraulic vitality against the vast cobalt migratory sky."),
    ]
    for col, (nm, prm, ffm, why) in enumerate(bed_specs, 1):
        clips.append(clip(1, col, nm, "Wing Venation", prm, why, fft_map=ffm))

    # Layer 2 BODY: Pure-black Wing Venation skeleton & Sky Compass neuro-optics (paired cleanly with distinct L3!)
    body_specs = [
        ("Hinge Pulse",     "Wing Venation", dict(Layout=0.16, Unfurl=0.40, Branches=0.55, Pulse=0.78, Ground=0.0, Gold=0.60, Scale=0.45, Speed=0.48),
         {"Drive": fft("low", 9.5, 420, 0.08, 0.90)}, [], 0.94, "Isolated golden costal and discal veins on pure black trace rhythmic cardiac hemolymph pumping."),
        ("Vein Skeleton",   "Wing Venation", dict(Layout=0.48, Unfurl=0.82, Branches=0.72, Pulse=0.75, Ground=0.0, Gold=0.82, Scale=0.46, Speed=0.50),
         None, [], 0.94, "Glowing bilateral wing-vein architecture isolated on black highlights hollow chitin pressurization."),
        ("Pleat Tension",   "Line Scape",    dict(Tilt=16.0, Direction=0.0, **{"Position Y": 10.0, "Speed": 0.65, "Height": 9.0, "Jagginess": 0.12, "Wobble": 0.18, "Line Width": 0.7, "Fuzzyness": 0.22, "Color": c8(pal["accent"]), "Show Knots": False}),
         {"Wobble": fft("mid", 8.0, 420, 0.08, 0.45)}, [], 0.72, "Smoothing golden tension ridges echo crumpled wing pleats flattening into a laminar aerodynamic foil."),
        ("Tanning Lattice", "Wing Venation", dict(Layout=0.82, Unfurl=0.88, Branches=0.68, Pulse=0.65, Ground=0.0, Gold=0.85, Scale=0.50, Speed=0.48),
         {"Drive": fft("mid", 9.0, 380, 0.08, 0.88)}, [], 0.92, "Pure-black anastomosing vein mesh glows warm ivory as bursicon cross-links cuticle proteins."),
        ("Full Vein Span",  "Wing Venation", dict(Layout=0.50, Unfurl=0.98, Branches=0.84, Pulse=0.82, Ground=0.0, Gold=0.94, Scale=0.44, Speed=0.50),
         {"Drive": fft("low", 9.5, 420, 0.08, 0.90)}, [], 0.95, "Complete sclerotized forewing and hindwing venation skeleton glows gold on pure black."),
        ("Ommatidial Dome", "Sky Compass",   dict(View=0.12, Facets=0.48, Azimuth=0.32, Aperture=0.62, Gold=0.60, Scale=0.48, Speed=0.44),
         {"Drive": fft("mid", 9.0, 380, 0.08, 0.88)}, [], 0.96, "Curved hexagonal compound-eye ommatidia with 7-rhabdomere rosettes sample dawn polarization."),
        ("DRA Analyzer",    "Sky Compass",   dict(View=0.38, Facets=0.58, Azimuth=0.45, Aperture=0.65, Gold=0.68, Scale=0.50, Speed=0.46),
         {"Drive": fft("high", 9.0, 300, 0.08, 0.88)}, [], 0.96, "Dorsal-rim microvilli rings map the Rayleigh skylight e-vector band perpendicular to solar azimuth."),
        ("Cry1 Sun Clock",  "Sky Compass",   dict(View=0.66, Facets=0.55, Azimuth=0.52, Aperture=0.70, Gold=0.78, Scale=0.50, Speed=0.48),
         {"Drive": fft("low", 9.5, 440, 0.10, 0.90)}, [], 0.96, "Antennal cryptochrome 24-hour circadian dial compensates moving sun angle to lock one constant bearing."),
    ]
    for col, (nm, src, prm, ffm, fx, op, why) in enumerate(body_specs, 1):
        clips.append(clip(2, col, nm, src, prm, why, fft_map=ffm, effects=fx, opacity=op))

    # Layer 3 FIGURE: Distinct Sky Compass & soaring atmospheric geometry on pure black (never duplicates L2!)
    fig_specs = [
        ("Case Split",      "Lines",         dict(Fuzzyness=0.28, Amount=8.0, Width=0.16, Rotation=90.0, Position=0.5, Color=c8(pal["paper"])),
         {"Width": fft("low", 8.5, 420, 0.08, 0.30)}, [], 0.74, "Crisp vertical dorsal seam splits the translucent pupal case as eclosion hormone fires."),
        ("Cardiac Beat",    "Sine Wave",     dict(Waves=3.0, Mode="Line", **{"Line Width": 0.06, "Fuzzyness": 0.16, "Direction": "Horizontal", "Mirror": True, "Frequency": 3.0, "Main Speed": 2.4, "Modulator": 4.0, "Modulation Depth": 0.8, "Amplitude": 0.16, "Position": 0.5, "Color": c8(pal["accent"]), "BG Color": "#00000000"}),
         {"Amplitude": fft("low", 9.0, 380, 0.10, 0.34)}, [], 0.80, "Rhythmic golden abdominal pressure waves pump hemolymph outward through hollow wing veins."),
        ("Wing Compass",    "Sky Compass",   dict(View=0.10, Facets=0.32, Azimuth=0.25, Aperture=0.52, Gold=0.50, Scale=0.44, Speed=0.42),
         None, [], 0.92, "Large hexagonal corneal facets open to daylight for the first time as adult optics come online."),
        ("Airfoil Rings",   "Rings",         dict(**{"Num Rings": 9.0, "Size": 1.15, "Spacing": 0.34, "Line Width": 0.08, "Style": "Stroke", "Gap": 60.0, "Rotation Step": 30.0, "Color 1": c8(pal["accent"]), "Color 2": c8(pal["bright"])}),
         None, [], 0.74, "Open sky-blue and gold horizon rings frame the newly sclerotized wings warming in morning sun."),
        ("Fine Ommatidia",  "Sky Compass",   dict(View=0.14, Facets=0.84, Azimuth=0.55, Aperture=0.68, Gold=0.72, Scale=0.54, Speed=0.46),
         {"Drive": fft("high", 9.0, 280, 0.08, 0.86)}, [], 0.94, "High-density hexagonal compound-eye mosaic sparkles as rhabdomeres lock onto sky light vectors."),
        ("Polarization Arc","Sky Compass",   dict(View=0.40, Facets=0.68, Azimuth=0.60, Aperture=0.74, Gold=0.75, Scale=0.52, Speed=0.48),
         None, [], 0.94, "Concentric sky-blue e-vector polarization bands layer directly over the ommatidial dome on L2."),
        ("Circadian Dial",  "Sky Compass",   dict(View=0.68, Facets=0.60, Azimuth=0.35, Aperture=0.78, Gold=0.84, Scale=0.54, Speed=0.50),
         {"Drive": fft("mid", 9.0, 380, 0.10, 0.90)}, [], 0.95, "Time-compensated 24-hour antennal clock pairs with DRA bands on L2 to compute migratory azimuth."),
        ("Zenith Ascent",   "Sky Compass",   dict(View=0.92, Facets=0.72, Azimuth=0.52, Aperture=0.82, Gold=0.92, Scale=0.52, Speed=0.54),
         {"Drive": fft("low", 9.5, 400, 0.10, 0.92)}, [], 0.96, "Migrating Vanessa cardui flock climbs into high-altitude tailwinds bound thousands of kilometers north."),
    ]
    for col, (nm, src, prm, ffm, fx, op, why) in enumerate(fig_specs, 1):
        clips.append(clip(3, col, nm, src, prm, why, fft_map=ffm, effects=fx, opacity=op))

    # Layer 4 LIGHT
    light_specs = [
        ("Dawn Break",      "Gradient",         dict(Method="2 Colors", **{"Color 1": c8(pal["paper"], "ff"), "Color 2": "#00000000", "Mode": "Smooth", "Dither": 10.0, "Type": "Vertical"}),
         None, 0.36, "Soft dawn ivory light pours from above as the adult butterfly cracks its pupal shell."),
        ("Pressure Surge",  "Spectral Eclipse", dict(Reach=0.54, Eclipse=0.26, Softness=0.70, Limb=0.62, Trail=0.48, Glow=0.48, Hue=0.12, Spread=0.10, Input="External"),
         None, 0.70, "Warm golden corona marks strong rhythmic cardiac strokes inflating the costal wing margin."),
        ("Backlit Foil",    "Spectral Bloom",   dict(Amount=0.48, Trail=0.48, Hue=0.12, Spread=0.12, Glow=0.64, Flow=0.55, Swirl=0.32, Input="External"),
         None, 0.66, "Translucent dawn gold bloom glows through stretched wet wing membranes before sclerotization."),
        ("Bursicon Sheen",  "Spectral Drops",   dict(Speed=0.48, Stillness=0.60, Detail=0.48, Glint=0.84, Size=0.44, Force=0.48, Low=c8(pal["bright"]), Mid=c8(pal["accent"]), High=c8(pal["paper"]), Input="External"),
         None, 0.74, "Golden cross-linking glints sparkle along newly hardened wing veins as bursicon completes tanning."),
        ("Facet Sparkle",   "Spectral Drops",   dict(Speed=0.54, Stillness=0.55, Detail=0.58, Glint=0.88, Size=0.46, Force=0.54, Low=c8(pal["mid"]), Mid=c8(pal["bright"]), High=c8(pal["paper"]), Input="External"),
         None, 0.76, "Crisp azure and gold lens glints shimmer across thousands of corneal facets in morning light."),
        ("Zenith Beam",     "Spectral Eclipse", dict(Reach=0.60, Eclipse=0.22, Softness=0.68, Limb=0.64, Trail=0.52, Glow=0.52, Hue=0.58, Spread=0.10, Input="External"),
         None, 0.70, "High-altitude sky-blue halo tracks the Rayleigh polarization band overhead."),
        ("Azimuth Pulse",   "Spectral Shape",   dict(Amount=14.0, Detail=24.0, Section=0.5, **{"Color 1": c8(pal["paper"]), "Color 2": c8(pal["accent"]), "Thickness": 0.14, "Glow": 0.34, "Scale": 0.36, "Gain": 0.36, "Input": "External"}),
         {"Scale": fft("mid", 8.5, 360, 0.26, 0.48)}, 0.72, "Sunlit circular pulse marks circadian phase synchronization inside the antennal clock."),
        ("Solar Horizon",   "Spectral Bloom",   dict(Amount=0.56, Trail=0.54, Hue=0.11, Spread=0.14, Glow=0.72, Flow=0.68, Swirl=0.40, Input="External"),
         None, 0.72, "Radiant gold-and-sky dawn glow crowns the final soaring migration across open horizon."),
    ]
    for col, (nm, src, prm, ffm, op, why) in enumerate(light_specs, 1):
        clips.append(clip(4, col, nm, src, prm, why, fft_map=ffm, opacity=op))

    # Layer 5 TEXT
    captions = [
        ("Cap Eclose",   "ECLOSION HORMONE\nCRACKS THE CHRYSALIS",    "BL", "Names the neuropeptide cascade triggering adult emergence from the pupal shell."),
        ("Cap Pump",     "HEART PUMPS HEMOLYMPH\nINTO WING VEINS",    "TL", "Explains the real hydraulic mechanism that expands crumpled pupal wings."),
        ("Cap Unfurl",   "CRUMPLED PLEATS\nSTRETCH INTO AIRFOILS",    "BR", "Describes the pleated epithelial wing layers flattening under vein pressure."),
        ("Cap Bursicon", "BURSICON TANNING\nHARDENS THE CUTICLE",     "BL", "Names the hormone driving protein cross-linking and sclerotization of wings."),
        ("Cap Span",     "COSTA, MEDIA, CUBITUS\nLOCK THE WINGSPAN",  "TR", "Lists the true major longitudinal wing veins giving structural flight stiffness."),
        ("Cap Omma",     "DORSAL-RIM OMMATIDIA\nREAD SKY POLARIZATION","TL","States how dorsal compound-eye microvilli sense Rayleigh skylight e-vectors."),
        ("Cap Clock",    "ANTENNAL CRYPTOCHROME\nCOMPENSATES THE SUN","BR", "Cites the real antennal circadian clock enabling time-compensated sun compassing."),
        ("Cap Migrate",  "VANESSA CARDUI\n4000 KM MIGRATION",         "BL", "Closes the biological arc with Painted Lady's real transcontinental flight."),
    ]
    for col, (nm, txt, corner, why) in enumerate(captions, 1):
        clips.append(text_block(col, nm, txt, "Zilla Slab", pal, corner, why, size=0.80))

    aura_types = ["Vertical", "Radial", "Horizontal", "Angular", "Radial", "Angular", "Horizontal", "Vertical"]
    for col in range(1, 9):
        c_hi = pal["accent"] if col in (2, 4, 5, 8) else pal["bright"]
        clips.append(aura_clip(col, "Sky Aura %d" % col, pal, aura_types[col - 1], c_hi, pal["deep"],
                               "Twilight cobalt-and-dawn-gold wash gives eclosion soaring open-air atmosphere.", op=0.16))
        gk = ("static", "lines", "shaper")[(col - 1) % 3]
        clips.append(grain_clip(col, "Air Grain %d" % col, pal, gk,
                                "Delicate atmospheric grain binds golden venation and optical navigation rings cleanly.", op=0.09))
        clips.append(scope_clip(col, "Flight Scope %d" % col, pal, 1 + (col % 3), 2 + col, 0.90, "low" if col % 2 else "mid",
                                "Sunlit ivory telemetry waveform tracks live beat dynamics across the migratory finale."))

    return {
        "bible": {
            "name": "Eclosion",
            "slug": "eclosion",
            "theme": "Hydraulic hemolymph wing-vein inflation, bursicon sclerotization, and polarized-sky migration",
            "world": "High-altitude twilight cobalt sky, a crumpled wing with golden veins that opens scene by scene, and an insect eye made of hexagons.",
            "palette": pal["entries"],
            "columns": ["Split Case", "Costa Pump", "Vein Unfurl", "Bursicon Tan",
                        "Full Span", "Ommatidia", "Sky E-Vector", "North Flight"],
            "text_corpus": [t.replace("\n", " - ") for _, t, _, _ in captions],
            "moments": [
                "On a long breakdown take faders 2 to 4 down and press BED 1 to 5, one by one: a crumpled wing, then half open, then opening with the mids; BED 4 is the creased butterfly, BED 5 the open one.",
                "Climax: BED 5 (Sclerotized, the butterfly), BODY 6 (Ommatidial Dome, the insect eye) and FIGURE 7 (Circadian Dial) together.",
                "End on scene 8: the big butterfly beats its wings with the bass. SOLO 3 (FIGURE alone) leaves only the small pale ones, flying up on black. SOLO 3 again brings the rest back.",
            ],
        },
        "deck": {"name": "Eclosion", "clips": clips},
    }


def main():
    built = [build_deck_1(), build_deck_2(), build_deck_3(), build_deck_4(), build_deck_5()]

    bible = {
        "pack_name": "Ecdysis",
        "comp_name": "Ecdysis - Complete Metamorphosis",
        "tagline": "From fifth-instar caterpillar to migrating Painted Lady (Vanessa cardui) in five biological chapters.",
        "fft_philosophy": (
            "Bass lights up the heart tube and the eyespots and moves the wings of the big butterfly (deck 5, scene 8). "
            "Mids open the breathing valves and the single wing (deck 5, scene 3) and brighten the fine scale carpet. "
            "The breathing tubes, the orange fronts of deck 2, the growing pattern of deck 3 and the light in the wing veins follow bass in some scenes, mids in others, and in some neither; highs work in fewer clips, such as the giant scales and the thin lines. "
            "Most LIGHT clips are Avenue's own Spectral sources and listen by themselves; captions, AURA and GRAIN do not follow the music."
        ),
        "wildcard_rationale": (
            "Each chapter's custom GLSL shaders compute the real biological rule directly "
            "(Murray's branching law, Barkley/FHN apoptotic trigger waves, Gray-Scott Turing morphogenesis, "
            "Notch-Delta imbricated wing scales with thin-film interference, hydraulic wing-vein inflation, "
            "and ommatidial polarization optics), while stock Resolume sources provide captions, halos, grain, and scope."
        ),
        "full_centre": True,
        "layer_blends": {"7": "Add"},
        "layer_transition_ms": {
            "1": 500, "2": 400, "3": 350, "4": 250,
            "5": 200, "6": 600, "7": 400, "8": 200,
        },
        "decks": [b["bible"] for b in built],
    }

    decks = {"decks": [b["deck"] for b in built]}

    # Self-checks before writing
    total_clips = 0
    fft_clips = 0
    for d in decks["decks"]:
        assert len(d["clips"]) == 64, "%s has %d clips" % (d["name"], len(d["clips"]))
        for c in d["clips"]:
            total_clips += 1
            has_fft = bool(c["fft"]) or any(bool(e.get("fft")) for e in c["effects"])
            if has_fft:
                fft_clips += 1
            for p in list(c["fft"]) + [p for e in c["effects"] for p in e.get("fft", {})]:
                assert not any(w in p for w in ("Position", "Rotation", "Text")), "Forbidden FFT param: " + p

    with open(os.path.join(HERE, "bible.json"), "w", encoding="utf-8") as f:
        json.dump(bible, f, indent=2, ensure_ascii=True)
        f.write("\n")
    with open(os.path.join(HERE, "decks.json"), "w", encoding="utf-8") as f:
        json.dump(decks, f, indent=2, ensure_ascii=True)
        f.write("\n")

    print("Wrote bible.json and decks.json: %d clips, %d FFT-reactive (%.1f%%)" % (
        total_clips, fft_clips, 100.0 * fft_clips / total_clips))


if __name__ == "__main__":
    main()
