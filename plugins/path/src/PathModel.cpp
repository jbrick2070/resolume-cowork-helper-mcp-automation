#include "PathPlugin.h"
#include "Camera.h"
#include "NewYear.h"
#include "Cooked.h"
#include "Desktop.h"
#include "Ears.h"
#include "Steps.h"
#include "Update.h"
#include "built_in.h"
//The shaders that can stand behind the model. Each of these files ends by registering its class: here only the classes are wanted.
#pragma push_macro( "PATH_PLUGIN" )
#undef PATH_PLUGIN
#define PATH_PLUGIN( ... )
#include "PathField.cpp"
#include "PathCells.cpp"
#include "PathEscape.cpp"
#include "PathReaction.cpp"
#include "PathSwarm.cpp"
#include "PathSignal.cpp"
#pragma pop_macro( "PATH_PLUGIN" )
#include "shaders.h"
#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstring>
#include <filesystem>
#include <set>
#include <tuple>
using namespace ffglex;

namespace
{
#ifdef PATH_MODEL_EFFECT
const bool kOnto = true;///< An effect: the model stands in front of the clip it is put on, and the clip shines on it.
#else
const bool kOnto = false;
#endif

enum Knob { kDrive, kAsk, kMusic, kListen, kFrom, kDesktop, kScene, kNextScene, kModel, kNextModel, kBehind, kNextBehind, kAuto, kRandom, kBack, kKeepModel, kKeepShader, kKeepLook, kKeepColors, kKeepShape, kLook, kSkin, kSize, kSpin, kTurn, kTilt, kRoll, kMoveX, kMoveY, kLens, kExplode, kShards, kSplit, kTwist, kRipple, kLathe, kHole, kSparks, kStrings, kCopies, kArray, kSpread, kEcho, kSmooth, kPlay, kDance, kLight, kBright, kGel, kLamps, kGlow, kHue, kTint, kLine, kScan, kFloor, kMirror, kInk, kLevel, kFile, kOwnTurn, kOwnTilt, kOwnRoll, kOwnSpin, kStep, kPivot, kOrbit, kOrbitSpin, kCamera, kFace, kSolo, kWords, kFont, kDepth, kGet, kKnobs };

/// What can stand behind the model: one of the generators of the other Path plugins, with its knobs set.
struct Backdrop
{
	const char *pack, *title;
	int kind;///< 0 Field, 1 Cells, 2 Escape, 3 Reaction, 4 Swarm, 5 Signal.
	std::vector< std::pair< const char*, float > > knobs;
};
const std::vector< Backdrop >& Backdrops()
{
	//Never taken apart: when Resolume ends, a thread may still be reading. So it is with all the tables here.
	static const auto& all = *new std::vector< Backdrop >{
		{ "TV", "Magnet", 5, { { "Picture", 0.0f }, { "Palette", 0.4f } } },
		{ "TV", "Sinogram", 5, { { "Picture", 114.0f } } },
		{ "TV", "Paper Birds", 5, { { "Picture", 36.0f } } },
		{ "TV", "Electron Eye", 5, { { "Picture", 17.0f } } },
		{ "TV", "Video Wall", 5, { { "Picture", 1.0f } } },
		{ "TV", "Counterfield", 5, { { "Picture", 35.0f } } },
		{ "TV", "Antiquity on Air", 5, { { "Picture", 111.0f } } },
		{ "TV", "Eye To Eye", 5, { { "Picture", 37.0f } } },
		{ "TV", "Composite", 5, { { "Picture", 4.0f } } },
		{ "TV", "Satellites", 5, { { "Picture", 10.0f }, { "Palette", 0.6f } } },
		{ "TV", "Thousand Windows", 5, { { "Picture", 50.0f } } },
		{ "TV", "Talking Head", 5, { { "Picture", 11.0f } } },
		{ "TV", "Hold the Echo", 5, { { "Picture", 113.0f } } },
		{ "TV", "Wipe", 5, { { "Picture", 19.0f } } },
		{ "TV", "Head Drum", 5, { { "Picture", 16.0f } } },
		{ "TV", "Third Yoke", 5, { { "Picture", 129.0f } } },
		{ "TV", "Signal Loom", 5, { { "Picture", 49.0f } } },
		{ "TV", "X-Ray Hand", 5, { { "Picture", 132.0f } } },
		{ "TV", "Genlock", 5, { { "Picture", 13.0f }, { "Palette", 0.40f } } },
		{ "TV", "Color Under", 5, { { "Picture", 42.0f } } },
		{ "TV", "Two Eyes", 5, { { "Picture", 39.0f } } },
		{ "TV", "Lens", 5, { { "Picture", 12.0f }, { "Palette", 0.6f } } },
		{ "TV", "Seven Inputs", 5, { { "Picture", 134.0f } } },
		{ "TV", "Degauss", 5, { { "Picture", 135.0f } } },
		{ "TV", "Eight Windows", 5, { { "Picture", 18.0f }, { "Palette", 0.83f } } },
		{ "TV", "Feedback", 5, { { "Picture", 3.0f } } },
		{ "TV", "Video Tape", 5, { { "Picture", 8.0f }, { "Palette", 0.2f } } },
		{ "TV", "Channels", 5, { { "Picture", 14.0f } } },
		{ "Sound", "Strobe Platter", 5, { { "Picture", 101.0f } } },
		{ "Sound", "Timecode", 5, { { "Picture", 102.0f } } },
		{ "Sound", "Afterglow", 5, { { "Picture", 5.0f } } },
		{ "Sound", "String Garden", 5, { { "Picture", 38.0f } } },
		{ "Sound", "Needle", 5, { { "Picture", 15.0f } } },
		{ "Sound", "Side B", 5, { { "Picture", 55.0f } } },
		{ "Sound", "Patch Bay", 5, { { "Picture", 6.0f }, { "Palette", 0.2f } } },
		{ "Sound", "Ripe Microphone", 5, { { "Picture", 58.0f } } },
		{ "Sound", "Wax Cylinder", 5, { { "Picture", 57.0f } } },
		{ "Sound", "Optical Sound", 5, { { "Picture", 53.0f } } },
		{ "Sound", "Piano Teeth", 5, { { "Picture", 56.0f } } },
		{ "Sound", "Record Cutter", 5, { { "Picture", 2.0f } } },
		{ "Sound", "Four Formats", 5, { { "Picture", 105.0f } } },
		{ "Circuit", "Electron Gun", 5, { { "Picture", 59.0f } } },
		{ "Circuit", "Switchboard", 5, { { "Picture", 51.0f } } },
		{ "Circuit", "Oscillator", 5, { { "Picture", 21.0f } } },
		{ "Circuit", "Colorizer", 5, { { "Picture", 41.0f } } },
		{ "Circuit", "Core Memory", 5, { { "Picture", 9.0f } } },
		{ "Circuit", "Summing Amp", 5, { { "Picture", 20.0f } } },
		{ "Circuit", "Wavefolder", 5, { { "Picture", 43.0f } } },
		{ "Circuit", "Transistor Ladder", 5, { { "Picture", 40.0f } } },
		{ "Circuit", "Schematic", 5, { { "Picture", 7.0f } } },
		{ "Circuit", "Ladder Filter", 5, { { "Picture", 22.0f } } },
		{ "Machine", "Cantilever", 5, { { "Picture", 88.0f } } },
		{ "Machine", "Thirty-Two Lines", 5, { { "Picture", 136.0f } } },
		{ "Machine", "Iron Interlace", 5, { { "Picture", 112.0f } } },
		{ "Machine", "Flip Sign", 5, { { "Picture", 77.0f } } },
		{ "Machine", "Reed Wheel", 5, { { "Picture", 81.0f } } },
		{ "Machine", "Robot Hand", 5, { { "Picture", 79.0f } } },
		{ "Machine", "Shadow Walker", 5, { { "Picture", 133.0f } } },
		{ "Machine", "Loose Tape", 5, { { "Picture", 78.0f } } },
		{ "Machine", "Robot Arms", 5, { { "Picture", 80.0f } } },
		{ "Stage", "Theatre", 5, { { "Picture", 60.0f } } },
		{ "Stage", "Night Room", 5, { { "Picture", 131.0f } } },
		{ "Stage", "Puppet", 5, { { "Picture", 61.0f } } },
		{ "Stage", "House Party", 5, { { "Picture", 104.0f } } },
		{ "Stage", "Moving Walkway", 5, { { "Picture", 63.0f } } },
		{ "Stage", "Behind The Curtain", 5, { { "Picture", 64.0f } } },
		{ "Stage", "Water Screen", 5, { { "Picture", 103.0f } } },
		{ "Stage", "Event Score", 5, { { "Picture", 130.0f } } },
		{ "Stage", "Dance Steps", 5, { { "Picture", 62.0f } } },
		{ "Paper", "Low Water", 5, { { "Picture", 109.0f } } },
		{ "Paper", "Electron Brush", 5, { { "Picture", 128.0f } } },
		{ "Paper", "Marbled Ink", 5, { { "Picture", 66.0f } } },
		{ "Paper", "Letterpress", 5, { { "Picture", 67.0f } } },
		{ "Paper", "Silver Bath", 5, { { "Picture", 110.0f } } },
		{ "Paper", "Brush Stroke", 5, { { "Picture", 65.0f } } },
		{ "Paper", "Spin", 5, { { "Picture", 108.0f } } },
		{ "Paper", "Rollers", 5, { { "Picture", 68.0f } } },
		{ "Paper", "Cut Landscape", 5, { { "Picture", 69.0f } } },
		{ "World", "The Night Watch", 5, { { "Picture", 106.0f } } },
		{ "World", "Borrowed Sky", 5, { { "Picture", 86.0f } } },
		{ "World", "Three Departures", 5, { { "Picture", 107.0f } } },
		{ "World", "Night Side", 5, { { "Picture", 70.0f } } },
		{ "World", "Umbrella", 5, { { "Picture", 74.0f } } },
		{ "World", "Tower Bay", 5, { { "Picture", 72.0f } } },
		{ "World", "Solar Eclipse", 5, { { "Picture", 71.0f } } },
		{ "World", "Weather Map", 5, { { "Picture", 75.0f } } },
		{ "World", "Satellite Relay", 5, { { "Picture", 52.0f } } },
		{ "World", "Aqueduct", 5, { { "Picture", 73.0f } } },
		{ "World", "Shoals", 5, { { "Picture", 76.0f } } },
		{ "Space", "Regolith", 5, { { "Picture", 127.0f } } },
		{ "Space", "Nine Eyes", 5, { { "Picture", 116.0f } } },
		{ "Space", "Burnt Sienna", 5, { { "Picture", 120.0f } } },
		{ "Space", "Hot Junction", 5, { { "Picture", 118.0f } } },
		{ "Space", "Three Scars", 5, { { "Picture", 123.0f } } },
		{ "Space", "Seven Roots", 5, { { "Picture", 115.0f } } },
		{ "Space", "Five Ears", 5, { { "Picture", 117.0f } } },
		{ "Space", "Featherweight", 5, { { "Picture", 121.0f } } },
		{ "Space", "Tiger Stripes", 5, { { "Picture", 125.0f } } },
		{ "Space", "Switchback", 5, { { "Picture", 122.0f } } },
		{ "Space", "Keeler Cut", 5, { { "Picture", 119.0f } } },
		{ "Space", "Narrow Gate", 5, { { "Picture", 124.0f } } },
		{ "Space", "The Far Shore", 5, { { "Picture", 126.0f } } },
		{ "Time", "Long Shadow", 5, { { "Picture", 90.0f } } },
		{ "Time", "Water Clock", 5, { { "Picture", 91.0f } } },
		{ "Time", "Stone Calendar", 5, { { "Picture", 92.0f } } },
		{ "Time", "Under The Tree", 5, { { "Picture", 93.0f } } },
		{ "Time", "A Year Of Sun", 5, { { "Picture", 94.0f } } },
		{ "Time", "Song Sand", 5, { { "Picture", 95.0f } } },
		{ "Time", "Scratched Film", 5, { { "Picture", 96.0f } } },
		{ "Time", "Missing Frames", 5, { { "Picture", 97.0f } } },
		{ "Time", "Radar Echo", 5, { { "Picture", 98.0f } } },
		{ "Time", "Dreamed Hands", 5, { { "Picture", 99.0f } } },
		{ "Time", "Countdown Clock", 5, { { "Picture", 100.0f } } },
		{ "Life", "Comb Jelly", 5, { { "Picture", 30.0f } } },
		{ "Life", "Gilded Loss", 5, { { "Picture", 87.0f } } },
		{ "Life", "Nerve", 5, { { "Picture", 23.0f } } },
		{ "Life", "Hawk Moth", 5, { { "Picture", 33.0f } } },
		{ "Life", "Squid Skin", 5, { { "Picture", 28.0f } } },
		{ "Life", "Walking Motor", 5, { { "Picture", 24.0f } } },
		{ "Life", "Spiral Aloe", 5, { { "Picture", 29.0f } } },
		{ "Life", "Blood Hunt", 5, { { "Picture", 45.0f } } },
		{ "Life", "Water Sense", 5, { { "Picture", 27.0f } } },
		{ "Life", "First Tide", 5, { { "Picture", 26.0f } } },
		{ "Life", "Leaf Pores", 5, { { "Picture", 25.0f } } },
		{ "Life", "Wing Scales", 5, { { "Picture", 32.0f } } },
		{ "Life", "Heart", 5, { { "Picture", 46.0f } } },
		{ "Life", "Manta Rays", 5, { { "Picture", 82.0f } } },
		{ "Life", "Breathing Tree", 5, { { "Picture", 31.0f } } },
		{ "Life", "Cell Sorting", 5, { { "Picture", 44.0f } } },
		{ "Life", "Night Flower", 5, { { "Picture", 34.0f } } },
		{ "Life", "Family Tree", 5, { { "Picture", 48.0f } } },
		{ "Life", "Koi Tanks", 5, { { "Picture", 54.0f } } },
		{ "Life", "Mycelium", 4, {} },
		{ "Life", "Living Crystal", 5, { { "Picture", 47.0f } } },
		{ "Life", "Coral", 5, { { "Picture", 152.0f } } },
		{ "Life", "Leaf Vein", 5, { { "Picture", 155.0f } } },
		{ "Life", "Labyrinth", 5, { { "Picture", 153.0f } } },
		{ "Life", "Spores", 5, { { "Picture", 154.0f } } },
		{ "Matter", "Aftercurrent", 5, { { "Picture", 89.0f } } },
		{ "Matter", "Leaded Glass", 5, { { "Picture", 137.0f } } },
		{ "Matter", "Magma", 5, { { "Picture", 138.0f } } },
		{ "Matter", "Incense", 5, { { "Picture", 83.0f } } },
		{ "Matter", "Seahorse", 5, { { "Picture", 142.0f } } },
		{ "Matter", "Torn Cloth", 5, { { "Picture", 84.0f } } },
		{ "Matter", "Wavefront", 5, { { "Picture", 151.0f } } },
		{ "Matter", "Coral Lace", 5, { { "Picture", 143.0f } } },
		{ "Matter", "Quicksilver", 5, { { "Picture", 139.0f } } },
		{ "Matter", "Courtyard", 5, { { "Picture", 146.0f } } },
		{ "Matter", "Borrowed Gravity", 5, { { "Picture", 85.0f } } },
		{ "Matter", "Ripple Yard", 5, { { "Picture", 141.0f } } },
		{ "Matter", "Filament", 5, { { "Picture", 147.0f } } },
		{ "Matter", "Slate", 5, { { "Picture", 148.0f } } },
		{ "Matter", "Honeycomb", 5, { { "Picture", 140.0f } } },
		{ "Matter", "Marbled Paper", 5, { { "Picture", 149.0f } } },
		{ "Matter", "Deep Zoom", 5, { { "Picture", 144.0f } } },
		{ "Matter", "Dendrite", 5, { { "Picture", 145.0f } } },
		{ "Matter", "Current", 5, { { "Picture", 150.0f } } },
		{ "Countdown", "Sky Lanterns", 5, { { "Picture", 161.0f } } },
		{ "Countdown", "Mirror Ball", 5, { { "Picture", 158.0f } } },
		{ "Countdown", "Midnight Tubes", 5, { { "Picture", 157.0f } } },
		{ "Countdown", "Sixty Stones", 5, { { "Picture", 160.0f } } },
		{ "Countdown", "Last Glass", 5, { { "Picture", 159.0f } } },
		{ "Countdown", "Long Fuse", 5, { { "Picture", 156.0f } } },
	};
	return all;
}
int BackdropNamed( const char* title )
{
	for( size_t i = 0; i < Backdrops().size(); ++i )
		if( std::strcmp( Backdrops()[ i ].title, title ) == 0 )
			return int( i ) + 1;
	return 0;
}

enum Looks { kReal, kClay, kBlueprint, kHologram, kWire, kGold, kChrome, kPearl, kPoints, kGlass, kStringsOnly };

/// A whole stage picture at one touch. What it does not name goes back to where it starts.
struct Setting
{
	Knob first;
	float second;
};
struct Scene
{
	const char *pack, *title;
	const char* behind;
	std::vector< Setting > knobs;
};
const std::vector< Scene >& Scenes()
{
	static const auto& all = *new std::vector< Scene >{
		{ "TV", "On Air", "Video Wall", { { kLevel, 0.5f }, { kFloor, 0.55f }, { kSpin, 0.54f }, { kLight, 0.35f } } },
		{ "TV", "World Relay", "Satellites", { { kLook, kChrome }, { kSize, 0.36f }, { kSpin, 0.56f }, { kMirror, 0.8f }, { kGlow, 0.2f } } },
		{ "TV", "Live By Satellite", "Paper Birds", { { kSize, 0.42f }, { kSpin, 0.54f }, { kLevel, 0.6f }, { kGlow, 0.15f } } },
		{ "TV", "Staring Match", "Two Eyes", { { kSize, 0.36f }, { kMirror, 1.0f }, { kLevel, 0.7f }, { kSpin, 0.55f } } },
		{ "TV", "Picture Tube", "Magnet", { { kLook, kChrome }, { kMirror, 1.0f }, { kLevel, 0.6f }, { kInk, 0.75f }, { kSpin, 0.55f } } },
		{ "TV", "Test Card", "Composite", { { kLook, kGlass }, { kSize, 0.6f }, { kSpin, 0.54f } } },
		{ "TV", "Speech", "Talking Head", { { kSkin, 9.0f }, { kLevel, 0.6f }, { kFloor, 0.6f }, { kSize, 0.46f } } },
		{ "TV", "Out Of Step", "Genlock", { { kScan, 0.4f }, { kLevel, 0.65f }, { kSpin, 0.57f }, { kInk, 0.3f } } },
		{ "TV", "Through The Lens", "Lens", { { kSize, 0.34f }, { kMirror, 0.6f }, { kSpin, 0.58f }, { kLevel, 0.75f } } },
		{ "TV", "Airwaves", "", { { kTurn, 0.52f }, { kTilt, 0.53f }, { kRoll, 0.477f }, { kLight, 0.41f }, { kBright, 0.42f }, { kHue, 0.089f }, { kGlow, 0.18f }, { kSparks, 0.5f }, { kLine, 0.32f } } },
		{ "TV", "Afterimage", "", { { kLook, kWire }, { kRoll, 0.527f }, { kHue, 0.958f }, { kGlow, 0.13f }, { kLine, 0.53f }, { kScan, 0.462f }, { kTwist, 0.58f }, { kBright, 0.43f } } },
		{ "TV", "Scope Room", "", { { kSkin, 5.0f }, { kHue, 0.42f }, { kBright, 0.4f }, { kGel, 0.4f }, { kGlow, 0.3f }, { kSplit, 0.2f } } },
		{ "TV", "Old World", "Antiquity on Air", { { kLook, kGold }, { kSize, 0.40f }, { kSpin, 0.54f }, { kLevel, 0.7f }, { kMirror, 0.8f } } },
		{ "Sound", "Needle Drop", "Needle", { { kSize, 0.4f }, { kSpin, 0.55f }, { kMirror, 0.7f }, { kGlow, 0.15f } } },
		{ "Sound", "Harp Garden", "String Garden", { { kLook, kGold }, { kSize, 0.4f }, { kSpin, 0.54f }, { kLevel, 0.6f }, { kMirror, 0.7f } } },
		{ "Sound", "Cutting Room", "Record Cutter", { { kLook, kPearl }, { kMirror, 0.7f }, { kLevel, 0.55f }, { kSpin, 0.45f }, { kGlow, 0.15f } } },
		{ "Sound", "Chladni Plate", "", { { kSkin, 1.0f }, { kHue, 0.6f }, { kBright, 0.42f }, { kGel, 0.3f }, { kGlow, 0.2f } } },
		{ "Sound", "Standing Wave", "", { { kSkin, 2.0f }, { kCopies, 0.21f }, { kArray, 1.0f }, { kEcho, 0.8f }, { kHue, 0.5f }, { kBright, 0.42f }, { kGel, 0.3f }, { kFloor, 0.6f } } },
		{ "Sound", "Spectrum", "", { { kSkin, 9.0f }, { kSpin, 0.54f }, { kTilt, 0.54f }, { kHue, 0.86f }, { kBright, 0.28f }, { kGlow, 0.5f }, { kSmooth, 0.25f }, { kFloor, 0.6f } } },
		{ "Sound", "Interference", "", { { kSkin, 8.0f }, { kCopies, 0.3f }, { kArray, 0.0f }, { kSize, 0.42f }, { kTilt, 0.55f }, { kHue, 0.66f }, { kEcho, 0.7f }, { kBright, 0.42f } } },
		{ "Sound", "Ghost Choir", "", { { kLook, kHologram }, { kSpin, 0.47f }, { kTurn, 0.56f }, { kCopies, 0.16f }, { kArray, 1.0f }, { kEcho, 0.65f }, { kSpread, 0.39f }, { kHue, 0.43f }, { kBright, 0.3f }, { kGlow, 0.16f }, { kFloor, 0.7f } } },
		{ "Sound", "Lamp Dance", "", { { kLook, kClay }, { kSpin, 0.525f }, { kLamps, 0.8f }, { kHue, 0.62f }, { kLight, 0.39f }, { kBright, 0.42f }, { kGlow, 0.17f }, { kSparks, 0.12f }, { kFloor, 0.6f } } },
		{ "Sound", "Dance Floor", "", { { kSpin, 0.5f }, { kSize, 0.66f }, { kCopies, 0.2408f }, { kArray, 1.0f }, { kSpread, 0.5f }, { kEcho, 0.5f }, { kLamps, 0.9f }, { kLight, 0.3f }, { kBright, 0.42f }, { kGlow, 0.24f }, { kHue, 0.86f }, { kGel, 0.55f }, { kFloor, 0.85f } } },
		{ "Sound", "Night Session", "", { { kSpin, 0.53f }, { kTurn, 0.56f }, { kRoll, 0.545f }, { kHue, 0.52f }, { kGel, 1.0f }, { kLight, 0.7f }, { kBright, 0.28f }, { kGlow, 0.38f }, { kScan, 0.5f }, { kFloor, 0.8f } } },
		{ "Circuit", "Control Voltage", "Transistor Ladder", { { kLook, kChrome }, { kSize, 0.36f }, { kLevel, 0.8f }, { kSpin, 0.55f } } },
		{ "Circuit", "Color Zones", "Colorizer", { { kSize, 0.42f }, { kLevel, 0.8f }, { kSpin, 0.54f } } },
		{ "Circuit", "Schematic", "", { { kLook, kBlueprint }, { kSpin, 0.53f }, { kSplit, 0.22f }, { kHue, 0.092f }, { kLine, 0.5f }, { kSize, 0.54f } } },
		{ "Circuit", "Circuit Glass", "Core Memory", { { kLook, kGlass }, { kSkin, 10.0f }, { kHue, 0.46f }, { kLevel, 0.5f }, { kInk, 0.35f } } },
		{ "Circuit", "Filament", "", { { kLook, kStringsOnly }, { kSpin, 0.53f }, { kLine, 0.19f }, { kGlow, 0.2f }, { kTwist, 0.559f }, { kSparks, 0.25f } } },
		{ "Circuit", "Magnetism", "", { { kSkin, 6.0f }, { kHue, 0.94f }, { kBright, 0.4f }, { kGel, 0.3f }, { kGlow, 0.25f }, { kSparks, 0.25f } } },
		{ "Circuit", "Ion Split", "", { { kLook, kClay }, { kSpin, 0.53f }, { kRoll, 0.454f }, { kSplit, 0.48f }, { kHue, 0.562f }, { kGel, 0.89f }, { kTint, 0.84f }, { kBright, 0.3f }, { kGlow, 0.18f } } },
		{ "Machine", "Assembly Line", "Robot Arms", { { kLook, kChrome }, { kSize, 0.40f }, { kSpin, 0.54f }, { kLevel, 0.7f }, { kMirror, 0.8f } } },
		{ "Machine", "Departures", "Flip Sign", { { kLook, kPearl }, { kSize, 0.42f }, { kSpin, 0.55f }, { kLevel, 0.6f } } },
		{ "Machine", "Second Shift", "Iron Interlace", { { kLook, kChrome }, { kSize, 0.42f }, { kSpin, 0.54f }, { kLevel, 0.6f }, { kMirror, 0.9f } } },
		{ "Stage", "Curtain Call", "Behind The Curtain", { { kLook, kGold }, { kSize, 0.42f }, { kSpin, 0.54f }, { kLevel, 0.7f }, { kGlow, 0.15f } } },
		{ "Stage", "Opening Night", "Theatre", { { kSize, 0.40f }, { kSpin, 0.53f }, { kLevel, 0.65f }, { kLamps, 0.4f } } },
		{ "Stage", "Fountain Show", "Water Screen", { { kLook, kChrome }, { kSize, 0.36f }, { kSpin, 0.54f }, { kMirror, 1.0f }, { kGlow, 0.15f } } },
		{ "Paper", "Wet Ink", "Marbled Ink", { { kLook, kGlass }, { kSize, 0.56f }, { kSpin, 0.54f } } },
		{ "Paper", "Still Life", "Brush Stroke", { { kLook, kClay }, { kSize, 0.44f }, { kSpin, 0.53f }, { kLevel, 0.8f } } },
		{ "Paper", "Sun Print", "Low Water", { { kLook, kPearl }, { kSize, 0.44f }, { kSpin, 0.53f }, { kLevel, 0.65f } } },
		{ "World", "Totality", "Solar Eclipse", { { kLook, kChrome }, { kSize, 0.36f }, { kSpin, 0.55f }, { kMirror, 1.0f } } },
		{ "World", "Harbor Lights", "Borrowed Sky", { { kLook, kChrome }, { kSize, 0.38f }, { kSpin, 0.54f }, { kMirror, 1.0f }, { kLevel, 0.8f } } },
		{ "World", "Night Train", "Three Departures", { { kSize, 0.42f }, { kSpin, 0.54f }, { kLevel, 0.65f }, { kMirror, 0.6f } } },
		{ "Space", "Flyby", "Keeler Cut", { { kLook, kChrome }, { kSize, 0.40f }, { kSpin, 0.54f }, { kMirror, 1.0f }, { kLevel, 0.85f } } },
		{ "Space", "Touchdown", "Regolith", { { kSize, 0.40f }, { kSpin, 0.53f }, { kLevel, 0.8f }, { kFloor, 0.35f } } },
		{ "Space", "First Light", "Nine Eyes", { { kLook, kGold }, { kSize, 0.40f }, { kSpin, 0.54f }, { kLevel, 0.8f }, { kMirror, 0.9f } } },
		{ "Space", "Deep Listening", "Five Ears", { { kLook, kPearl }, { kSize, 0.40f }, { kSpin, 0.53f }, { kLevel, 0.75f }, { kMirror, 0.6f } } },
		{ "Time", "High Noon", "Long Shadow", { { kLook, kGold }, { kSize, 0.38f }, { kSpin, 0.54f }, { kLevel, 0.75f } } },
		{ "Time", "Front Row", "Dreamed Hands", { { kLook, kChrome }, { kSize, 0.40f }, { kSpin, 0.55f }, { kLevel, 0.7f }, { kGlow, 0.15f } } },
		{ "Time", "Close Approach", "Radar Echo", { { kLook, kHologram }, { kSize, 0.44f }, { kSpin, 0.53f }, { kHue, 0.08f }, { kGlow, 0.15f } } },
		{ "Life", "Petri Dish", "Cell Sorting", { { kLook, kGlass }, { kSize, 0.5f }, { kSpin, 0.53f }, { kGlow, 0.15f } } },
		{ "Life", "Heartbeat", "Heart", { { kLook, kChrome }, { kSize, 0.42f }, { kLevel, 0.85f }, { kSpin, 0.54f } } },
		{ "Life", "Origin", "Family Tree", { { kLook, kPearl }, { kSize, 0.36f }, { kLevel, 0.85f }, { kSpin, 0.55f } } },
		{ "Life", "Synapse", "Nerve", { { kLook, kGlass }, { kSize, 0.6f }, { kGlow, 0.2f } } },
		{ "Life", "Greenhouse", "Spiral Aloe", { { kLook, kPearl }, { kSize, 0.42f }, { kMirror, 0.7f }, { kLevel, 0.75f } } },
		{ "Life", "Deep Water", "Comb Jelly", { { kLook, kChrome }, { kSize, 0.4f }, { kMirror, 1.0f }, { kLevel, 0.7f }, { kSpin, 0.53f } } },
		{ "Life", "Under Glass", "Water Sense", { { kLook, kGlass }, { kSize, 0.56f }, { kSpin, 0.54f }, { kGlow, 0.15f } } },
		{ "Life", "Night Garden", "Night Flower", { { kLook, kPearl }, { kSize, 0.5f }, { kMirror, 0.8f }, { kSpin, 0.56f }, { kLevel, 0.8f } } },
		{ "Life", "Garden Party", "Labyrinth", { { kLook, kGold }, { kSize, 0.40f }, { kSpin, 0.54f }, { kLevel, 0.8f }, { kMirror, 0.8f }, { kLamps, 0.4f } } },
		{ "Life", "Reef", "Coral", { { kLook, kPearl }, { kSize, 0.42f }, { kSpin, 0.53f }, { kLevel, 0.7f }, { kMirror, 0.7f } } },
		{ "Life", "Hive", "Honeycomb", { { kCopies, 0.6f }, { kArray, 4.0f }, { kLook, kChrome }, { kEcho, 0.8f }, { kLevel, 0.7f } } },
		{ "Matter", "Showroom", "", { { kLight, 0.3f }, { kSpin, 0.56f }, { kFloor, 0.55f } } },
		{ "Matter", "Chrome Stage", "Quicksilver", { { kLook, kChrome }, { kGel, 0.7f }, { kMirror, 1.0f }, { kLevel, 0.45f }, { kFloor, 0.8f } } },
		{ "Matter", "Back Room", "Filament", { { kLook, kChrome }, { kSize, 0.42f }, { kSpin, 0.54f }, { kLevel, 0.75f }, { kMirror, 1.0f } } },
		{ "Matter", "Tile Court", "Courtyard", { { kLook, kGold }, { kSize, 0.40f }, { kSpin, 0.54f }, { kLevel, 0.75f }, { kMirror, 0.9f } } },
		{ "Matter", "Leaded Window", "Leaded Glass", { { kLook, kGlass }, { kInk, 0.7f }, { kSpin, 0.58f }, { kSize, 0.6f } } },
		{ "Matter", "Glass Lens", "Seahorse", { { kLook, kGlass }, { kSize, 0.62f }, { kGlow, 0.2f } } },
		{ "Matter", "Ember", "Magma", { { kSparks, 0.9f }, { kGel, 0.4f }, { kLevel, 0.55f }, { kHue, 0.08f } } },
		{ "Matter", "Event Horizon", "", { { kHole, 0.42f }, { kSparks, 0.8f }, { kLamps, 0.5f }, { kSpin, 0.6f }, { kGlow, 0.45f }, { kHue, 0.06f } } },
		{ "Matter", "Fault Line", "", { { kLook, kGold }, { kSize, 0.48f }, { kSpin, 0.54f }, { kRoll, 0.546f }, { kExplode, 0.085f }, { kShards, 0.32f }, { kGlow, 0.13f }, { kBright, 0.34f }, { kSmooth, 0.48f } } },
		{ "Matter", "Plate Drift", "", { { kLook, kChrome }, { kSpin, 0.535f }, { kRoll, 0.476f }, { kExplode, 0.22f }, { kShards, 0.36f }, { kGel, 0.78f }, { kSize, 0.45f }, { kBright, 0.38f }, { kHue, 0.531f }, { kGlow, 0.15f }, { kSmooth, 0.56f } } },
		{ "Matter", "Moon Rock", "", { { kLook, kPoints }, { kSpin, 0.46f }, { kSize, 0.54f }, { kLine, 0.12f }, { kBright, 0.36f }, { kHue, 0.737f }, { kTint, 0.42f }, { kGlow, 0.14f } } },
		{ "Matter", "Orbitals", "", { { kLook, kPearl }, { kSpin, 0.565f }, { kCopies, 0.32f }, { kSpread, 0.47f }, { kEcho, 0.79f }, { kTilt, 0.62f }, { kRoll, 0.534f }, { kSize, 0.36f }, { kBright, 0.32f }, { kGlow, 0.15f }, { kHue, 0.24f }, { kGel, 0.47f } } },
		{ "Matter", "Pearl Tunnel", "", { { kLook, kPearl }, { kCopies, 0.45f }, { kArray, 3.0f }, { kEcho, 0.7f } } },
		{ "Matter", "Duotone", "", { { kLook, kChrome }, { kSpin, 0.56f }, { kTurn, 0.44f }, { kRoll, 0.582f }, { kLens, 0.47f }, { kHue, 0.855f }, { kGel, 0.94f }, { kBright, 0.32f }, { kGlow, 0.145f }, { kLight, 0.18f } } },
		{ "Matter", "Lacquer", "", { { kLook, kChrome }, { kSkin, 7.0f }, { kHue, 0.58f }, { kGel, 0.5f }, { kSpin, 0.57f }, { kGlow, 0.2f }, { kFloor, 0.7f } } },
	};
	return all;
}

const char kFirstWords[] = "3Dster";

std::vector< PathPlugin::Param > Knobs()
{
	std::vector< std::string > scenes = { "Own" }, models = { "My File", "No Model" }, behind = { kOnto ? "Clip" : "Nothing" };
	for( const Scene& s : Scenes() )
		scenes.push_back( std::string( s.pack ) + ": " + s.title );
	for( const BuiltIn* b = kBuiltIn; b->file; ++b )
		models.push_back( b->title );

	for( const Backdrop& b : Backdrops() )
		behind.push_back( std::string( b.pack ) + ": " + b.title );
	const auto button = []( const char* name ) {
		PathPlugin::Param p = { name, 0.0f };
		p.isButton = true;
		return p;
	};
	const auto text = []( const char* name, const char* start ) {
		PathPlugin::Param p = { name, 0.0f, {}, false, "Words" };
		p.isText = true;
		p.text = start;
		return p;
	};
	//Not a switch: a show or a preset would keep that, and turn it on again where somebody has turned it off.
	PathPlugin::Param ask = button( "Update Check" );
	//Its fold says which version this is, and stands near the top, so that nobody has to open anything to see it. The name of the plugin
	//cannot say it: a shortcut on a controller has that name in its address, and would be lost with the next version.
	ask.group = "3Dster " PATH_VERSION;
	PathPlugin::Param from = { "Sound From", 0.0f }, file = { "File", 0.0f };
	from.isSound = true;
	from.group = "Sound";
	file.files = { "glb", "gltf", "fbx", "obj", "stl", "svg" };
	//Only what is reached for all the time stays in the open: the rest is in folds, and a show does not save which.
	//A saved show finds a knob by its name and a menu entry by its number: new ones only ever go to the end.
	return {
		{ "Drive", 0.0f }, ask, { "Music", 0.6f, {}, false, "Sound" }, { "Listen To", 0.0f, { "Bass", "Mids", "Highs", "Everything" }, false, "Sound" }, from, { "Desktop Audio", 0.0f, {}, true, "Sound" }, { "Scene", 0.0f, scenes }, button( "Next Scene" ), { "Model", 0.0f, models }, button( "Next Model" ), { "Shader", 0.0f, behind }, button( "Next Shader" ), { "Auto", 0.0f, { "Off", "Shaders In Pack", "All Shaders", "Models", "Scenes" } },
		button( "Random" ), button( "Random Back" ), { "Keep Model", 0.0f, {}, true, "Keep" }, { "Keep Shader", 0.0f, {}, true, "Keep" }, { "Keep Look", 0.0f, {}, true, "Keep" }, { "Keep Colors", 0.0f, {}, true, "Keep" }, { "Keep Shape", 0.0f, {}, true, "Keep" },
		{ "Look", 0.0f, { "Real", "Clay", "Blueprint", "Hologram", "Wire", "Gold", "Chrome", "Pearl", "Points", "Glass", "Strings" }, false, "Look" }, { "Skin", 0.0f, { "Its Own", "Chladni", "Standing Wave", "Turing", "Wing Cells", "Oscilloscope", "Magnetic Flux", "Record Grooves", "Interference", "Spectrogram", "Circuit", "Quasicrystal", "Flow Lines" }, false, "Look" },
		{ "Size", 0.5f, {}, false, "Look" }, { "Spin", 0.55f, {}, false, "Look" },
		{ "Turn", 0.5f, {}, false, "Place" }, { "Tilt", 0.5f, {}, false, "Place" }, { "Roll", 0.5f, {}, false, "Place" }, { "Move X", 0.5f, {}, false, "Place" }, { "Move Y", 0.5f, {}, false, "Place" }, { "Lens", 0.2f, {}, false, "Place" },
		{ "Explode", 0.0f, {}, false, "Shape" }, { "Shards", 0.0f, {}, false, "Shape" }, { "Split", 0.0f, {}, false, "Shape" }, { "Twist", 0.5f, {}, false, "Shape" }, { "Ripple", 0.0f, {}, false, "Shape" }, { "Lathe", 0.0f, {}, false, "Shape" }, { "Hole", 0.0f, {}, false, "Shape" }, { "Sparks", 0.0f, {}, false, "Shape" }, { "Strings", 0.0f, {}, false, "Shape" },
		{ "Copies", 0.0f, {}, false, "Copies" }, { "Array", 0.0f, { "Ring", "Row", "Grid", "Tunnel", "Swarm" }, false, "Copies" }, { "Spread", 0.5f, {}, false, "Copies" }, { "Echo", 0.35f, {}, false, "Copies" },
		{ "Smooth", 0.3f, {}, false, "Motion" }, { "Play", 0.5f, {}, false, "Motion" }, { "Dance", 0.0f, { "1", "2", "3", "4", "5", "6", "7", "8" }, false, "Motion" },
		{ "Light", 0.35f, {}, false, "Light" }, { "Bright", 0.5f, {}, false, "Light" }, { "Gel", 0.0f, {}, false, "Light" }, { "Lamps", 0.0f, {}, false, "Light" }, { "Glow", 0.3f, {}, false, "Light" }, { "Hue", 0.55f, {}, false, "Light" }, { "Tint", 0.0f, {}, false, "Light" }, { "Line", 0.35f, {}, false, "Light" }, { "Scan", 0.0f, {}, false, "Light" },
		{ "Floor", 0.0f, {}, false, "Stage" }, { "Mirror", 0.6f, {}, false, "Stage" }, { "Shader Color", 0.5f, {}, false, "Stage" }, { "Level", 1.0f, {}, false, "Stage" }, file,
		{ "Object Turn", 0.5f, {}, false, "Object" }, { "Object Tilt", 0.5f, {}, false, "Object" }, { "Object Roll", 0.5f, {}, false, "Object" }, { "Object Spin", 0.5f, {}, false, "Object" }, { "Copy Step", 0.5f, {}, false, "Object" }, { "Pivot", 0.0f, { "Middle", "Feet" }, false, "Object" },
		{ "Scene Turn", 0.5f, {}, false, "View" }, { "Scene Spin", 0.5f, {}, false, "View" }, { "Camera", 0.0f, { "Off", "Orbit", "Push In", "Fly Past", "Cuts", "Director" }, false, "View" }, { "Face Camera", 0.0f, {}, true, "View" }, { "Solo", 0.0f, {}, true, "View" },
		text( "Text", kFirstWords ), text( "Font", "" ), { "Depth", 0.35f, {}, false, "Words" }, button( "Get Update" ) };
}

enum Arrays { kRing, kRow, kGrid, kTunnel, kSwarm };
enum ModelMenu { kMyFile, kNoModel, kShelf };///< From kShelf on the built-in ones. A saved show keeps the number, so new ones only ever go to the end.
const int kMostCopies = 40;                 ///< As in modelvertex.glsl.
const int kMemory = 128;                    ///< Sixtieths of a second of Drive the plugin remembers.
const size_t kBytesAFrame = 5 * 512 * 1024;///< Shared per-context upload budget per frame, so swaps never stutter.
const size_t kMostDrawn = 2400000;          ///< Triangles, all copies together.
const size_t kMostShaded = 500000;          ///< With more than these there are no shadows.
const int kTail = 28, kFine = 9, kOrbs = 3;            ///< As in modelorb.glsl.
const int kShadow = 1024;                   ///< Pixels along the side of a shadow. Two lie side by side.
const float kPi = 3.14159265f;
const double kClosest = 0.5008;             ///< The logarithm of 1.65, the closest shot of the camera.

struct F3 { float x, y, z; };
/// A turn in space, as a quaternion.
struct Turned { float x, y, z, w; };
inline Turned operator*( const Turned& a, const Turned& b )
{
	return { a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y, a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x, a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w, a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z };
}
inline Turned About( int axis, float angle )
{
	const float s = std::sin( 0.5f * angle );
	return { axis == 0 ? s : 0.0f, axis == 1 ? s : 0.0f, axis == 2 ? s : 0.0f, std::cos( 0.5f * angle ) };
}
inline Turned Back( const Turned& q ) { return { -q.x, -q.y, -q.z, q.w }; }
inline F3 Turn3( const Turned& q, F3 v )
{
	const Turned r = q * Turned{ v.x, v.y, v.z, 0.0f } * Back( q );
	return { r.x, r.y, r.z };
}
/// From one to the other, the short way round.
inline Turned Between( const Turned& a, const Turned& b, float t )
{
	const float to = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w < 0.0f ? -t : t, from = 1.0f - t;
	const Turned q = { from * a.x + to * b.x, from * a.y + to * b.y, from * a.z + to * b.z, from * a.w + to * b.w };
	const float l = 1.0f / std::max( std::sqrt( q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w ), 1e-6f );
	return { q.x * l, q.y * l, q.z * l, q.w * l };
}
inline F3 Linear3( F3 c )
{
	const auto f = []( float v ) { return v <= 0.04045f ? v / 12.92f : std::pow( ( v + 0.055f ) / 1.055f, 2.4f ); };
	return { f( c.x ), f( c.y ), f( c.z ) };
}
inline F3 Hue3( float h )
{
	const auto f = []( float x ) {
		const float fr = x - std::floor( x );
		return std::min( std::max( std::fabs( fr * 6.0f - 3.0f ) - 1.0f, 0.0f ), 1.0f );
	};
	return { f( h ), f( h + 2.0f / 3.0f ), f( h + 1.0f / 3.0f ) };
}
inline F3 Mix3( F3 a, F3 b, float t )
{
	return { a.x + ( b.x - a.x ) * t, a.y + ( b.y - a.y ) * t, a.z + ( b.z - a.z ) * t };
}
inline F3 Norm3( F3 a )
{
	const float l = std::sqrt( a.x * a.x + a.y * a.y + a.z * a.z );
	return l > 0.0f ? F3{ a.x / l, a.y / l, a.z / l } : F3{ 0, 1, 0 };
}
inline F3 Dye3( float h, float s )
{
	return Linear3( Mix3( { 1, 1, 1 }, Hue3( h ), s ) );
}

const char kEnvDownsample[] = R"(
uniform sampler2D Input;
uniform vec2 MaxUV, Step;
out vec4 fragColor;
void main()
{
	vec2 p = uv * MaxUV;
	fragColor = 0.25 * (
		texture( Input, clamp( p + vec2( -Step.x, -Step.y ), vec2( 0.0 ), MaxUV ) ) +
		texture( Input, clamp( p + vec2(  Step.x, -Step.y ), vec2( 0.0 ), MaxUV ) ) +
		texture( Input, clamp( p + vec2( -Step.x,  Step.y ), vec2( 0.0 ), MaxUV ) ) +
		texture( Input, clamp( p + vec2(  Step.x,  Step.y ), vec2( 0.0 ), MaxUV ) )
	);
}
)";

const char kShadowRigidVS[] = R"(#version 410 core
layout( location = 0 ) in vec3 position;
const int MOST = 40;
layout( std140 ) uniform FrameBlock
{
	vec4 Tip0, Tip1, Tip2;
	vec4 Place[ MOST ];
	vec4 Inst[ MOST ];
	vec4 Late[ MOST / 4 ];
	vec4 Past[ 32 ];
	vec4 Lift, Bend, Axis, P0, P1, P2, P3, P4, P5;
	vec4 Own[ MOST ];
} F;
vec3 turned( vec4 q, vec3 v ) { return v + 2.0 * cross( q.xyz, cross( q.xyz, v ) + q.w * v ); }
uniform mat4 Lamplight;
void main()
{
	float core = min( abs( position.z ), F.Tip0.w );
	vec3 body = vec3( position.xy, position.z + sign( position.z ) * core * ( F.P5.w - 1.0 ) );
	vec4 inst = F.Inst[ gl_InstanceID ];
	vec4 stand = F.Place[ gl_InstanceID ];
	float hit = inst.z, quick = inst.w;
	mat3 turn = mat3( inst.x, 0, -inst.y, 0, 1, 0, inst.y, 0, inst.x );
	vec3 stretch = vec3( 1.0 - 0.10 * quick, 1.0 + 0.22 * quick, 1.0 - 0.10 * quick );
	vec3 p = turn * turned( F.Own[ gl_InstanceID ], body ) * stretch * stand.w * ( 1.0 + 0.18 * hit );
	p += stand.xyz * ( 1.0 + F.Lift.w * hit ) + F.Lift.xyz * hit;
	mat3 tip = mat3( F.Tip0.xyz, F.Tip1.xyz, F.Tip2.xyz );
	gl_Position = Lamplight * vec4( tip * p * F.P0.w, 1.0 );
}
)";

const char kShadowEmptyFS[] = R"(#version 410 core
void main() {}
)";

const char kDepthRigidVS[] = R"(#version 410 core
layout( location = 0 ) in vec3 position;
const int MOST = 40;
layout( std140 ) uniform FrameBlock
{
	vec4 Tip0, Tip1, Tip2;
	vec4 Place[ MOST ];
	vec4 Inst[ MOST ];
	vec4 Late[ MOST / 4 ];
	vec4 Past[ 32 ];
	vec4 Lift, Bend, Axis, P0, P1, P2, P3, P4, P5;
	vec4 Own[ MOST ];
} F;
vec3 turned( vec4 q, vec3 v ) { return v + 2.0 * cross( q.xyz, cross( q.xyz, v ) + q.w * v ); }
void main()
{
	float core = min( abs( position.z ), F.Tip0.w );
	vec3 body = vec3( position.xy, position.z + sign( position.z ) * core * ( F.P5.w - 1.0 ) );
	vec4 inst = F.Inst[ gl_InstanceID ];
	vec4 stand = F.Place[ gl_InstanceID ];
	float hit = inst.z, quick = inst.w;
	mat3 turn = mat3( inst.x, 0, -inst.y, 0, 1, 0, inst.y, 0, inst.x );
	vec3 stretch = vec3( 1.0 - 0.10 * quick, 1.0 + 0.22 * quick, 1.0 - 0.10 * quick );
	vec3 p = turn * turned( F.Own[ gl_InstanceID ], body ) * stretch * stand.w * ( 1.0 + 0.18 * hit );
	p += stand.xyz * ( 1.0 + F.Lift.w * hit ) + F.Lift.xyz * hit;
	mat3 tip = mat3( F.Tip0.xyz, F.Tip1.xyz, F.Tip2.xyz );
	vec3 at = tip * p * F.P0.w;
	float Distance = F.P1.x, Aspect = F.P0.x;
	vec2 Move = F.P2.zw;
	float d = Distance - at.z, near = 0.05, far = 30.0, lens = 0.80 * Distance;
	gl_Position = vec4( at.x * lens / Aspect + Move.x * d, at.y * lens + Move.y * d, ( far + near ) / ( far - near ) * d - 2.0 * far * near / ( far - near ), d );
}
)";

/// The last slot every OpenGL 4.1 card has: the host counts its own from 0.
const GLuint kFrameSlot = 35;

struct FrameUBO
{
	float tip[ 3 ][ 4 ] = {};
	float place[ kMostCopies ][ 4 ] = {};
	float inst[ kMostCopies ][ 4 ] = {};
	float late[ kMostCopies / 4 ][ 4 ] = {};
	float past[ kMemory / 4 ][ 4 ] = {};
	float lift[ 4 ] = {};
	float bend[ 4 ] = {};
	float axis[ 4 ] = {};
	float p0[ 4 ] = {}; // Aspect, Time, Echo, Whole
	float p1[ 4 ] = {}; // Distance, Lately20, Lathe, Split
	float p2[ 4 ] = {}; // Hole, Dot, Move.x, Move.y
	float p3[ 4 ] = {}; // Dye.x, Dye.y, Swirl, Moves
	float p4[ 4 ] = {}; // NeedLip, Look, Calm, the lowest height
	float p5[ 4 ] = {}; // Rings of the Lathe, how fast each object spins, how fast the scene does, Depth
	Turned own[ kMostCopies ] = {}; // The turn of each copy about its own middle.
};

struct AsyncTrash
{
	HMODULE self = nullptr;
	std::vector< Model::Vertex > vertices;
	std::vector< Model::Skin > skins;
	std::vector< uint32_t > indices;
	std::vector< std::vector< std::vector< unsigned char > > > levels;
};

DWORD WINAPI FreeTrashThread( void* p )
{
	HMODULE self = nullptr;
	{
		std::unique_ptr< AsyncTrash > trash( static_cast< AsyncTrash* >( p ) );
		self = trash->self;
	}
	if( self )
		FreeLibraryAndExitThread( self, 0 );
	return 0;
}

uint64_t HashBytes( uint64_t h, const void* data, size_t bytes )
{
	const auto* p = static_cast< const unsigned char* >( data );
	for( size_t i = 0; i < bytes; ++i )
		h = ( h ^ p[ i ] ) * 1099511628211ull;
	return h;
}

/// Shared per-context upload budget: multiple clips swapping on the same frame never multiply upload work.
struct UploadGate
{
	double lastHost = -1e30;
	std::chrono::steady_clock::time_point lastTick{};
	size_t budget = 0;
	int late = 0, timely = 4;

	size_t& ForFrame( double hostTime )
	{
		const auto now = std::chrono::steady_clock::now();
		if( hostTime != lastHost || now - lastTick > std::chrono::milliseconds( 4 ) )
		{
			//While the computer is struggling a new model takes its time: a fifth of the bytes until four frames in a row
			//were on time. A long pause is not a late frame: nothing was being sent then.
			const auto gap = now - lastTick;
			if( gap > std::chrono::milliseconds( 80 ) && gap < std::chrono::seconds( 2 ) )
				timely = ++late > 1 ? 0 : timely;
			else
				late = 0, timely = std::min( timely + 1, 4 );
			lastHost = hostTime;
			lastTick = now;
			budget = timely < 4 ? kBytesAFrame / 5 : kBytesAFrame;
		}
		return budget;
	}
};

std::mutex& gateLock = *new std::mutex;
auto& uploadGates = *new std::map< HGLRC, UploadGate >;

/// One model on the graphics card, shared by all clips that show it.
class OnCard
{
public:
	explicit OnCard( std::shared_ptr< Model > from ) :
		model( std::move( from ) ), context( wglGetCurrentContext() )
	{
		textures.resize( model->textures.size(), 0 );
	}
	~OnCard()
	{
		if( wglGetCurrentContext() != context )
			return;//See PathPlugin::DeInitGL: these numbers would be somebody else's here.
		if( array )
			glDeleteVertexArrays( 1, &array );
		if( triArray )
			glDeleteVertexArrays( 1, &triArray );
		if( points )
			glDeleteBuffers( 1, &points );
		if( skinBuf )
			glDeleteBuffers( 1, &skinBuf );
		if( stringBuf )
			glDeleteBuffers( 1, &stringBuf );
		if( triIndexBuf )
			glDeleteBuffers( 1, &triIndexBuf );
		if( pbo[ 0 ] || pbo[ 1 ] )
			glDeleteBuffers( 2, pbo );
		if( !textures.empty() )
			glDeleteTextures( GLsizei( textures.size() ), textures.data() );
	}
	OnCard( const OnCard& ) = delete;

	bool Ready() const { return stage == kDone; }

	/// Once everything is on the card, keeps only what moves it, unless somebody else still needs the rest.
	void Tidy()
	{
		if( !Ready() || tidy )
			return;
		// Forget from Reader cache BEFORE checking use_count so another thread cannot lock weak_ptr concurrently.
		if( !forgotten )
			Reader< Model >::Forget( model );
		forgotten = true;
		if( model.use_count() != 1 )//Another clip still holds it: asked again in a later frame.
			return;
		tidy = true;
		auto trash = std::make_unique< AsyncTrash >();
		trash->vertices.swap( model->vertices );
		trash->skins.swap( model->skins );
		trash->indices.swap( model->indices );
		trash->levels.reserve( model->textures.size() );
		for( Model::Texture& t : model->textures )
		{
			trash->levels.emplace_back();
			trash->levels.back().swap( t.levels );
		}
		const HANDLE thread = GetModuleHandleExW( GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, reinterpret_cast< LPCWSTR >( &FreeTrashThread ), &trash->self )
			? CreateThread( nullptr, 0, &FreeTrashThread, trash.get(), 0, nullptr ) : nullptr;
		if( thread )
		{
			CloseHandle( thread );
			trash.release();
		}
		else if( trash->self )
			FreeLibrary( trash->self );
	}

	/// Streams geometry and textures incrementally within the shared per-frame byte budget.
	void Send( size_t& left )
	{
		if( left == 0 || Ready() )
			return;
		if( stage == kInit )
		{
			InitBuffers();
			stage = kVerts;
			//Let buffer allocation settle before streaming data on the next frame.
			left = 0;
			return;
		}
		if( stage == kVerts )
		{
			const size_t all = model->vertices.size() * sizeof( Model::Vertex ), now = std::min( all - sent, left );
			if( now > 0 )
			{
				glBindBuffer( GL_ARRAY_BUFFER, points );
				glBufferSubData( GL_ARRAY_BUFFER, sent, now, reinterpret_cast< const char* >( model->vertices.data() ) + sent );
				glBindBuffer( GL_ARRAY_BUFFER, 0 );
				sent += now;
				left -= now;
			}
			if( sent == all )
			{
				sent = 0;
				stage = !model->skins.empty() ? kSkins : !model->strings.empty() ? kStrings : !model->indices.empty() ? kIndices : textures.empty() ? kDone : kTexAlloc;
			}
		}
		if( stage == kSkins && left > 0 )
		{
			const size_t all = model->skins.size() * sizeof( Model::Skin ), now = std::min( all - sent, left );
			if( now > 0 )
			{
				glBindBuffer( GL_ARRAY_BUFFER, skinBuf );
				glBufferSubData( GL_ARRAY_BUFFER, sent, now, reinterpret_cast< const char* >( model->skins.data() ) + sent );
				glBindBuffer( GL_ARRAY_BUFFER, 0 );
				sent += now;
				left -= now;
			}
			if( sent == all )
			{
				sent = 0;
				stage = !model->strings.empty() ? kStrings : !model->indices.empty() ? kIndices : textures.empty() ? kDone : kTexAlloc;
			}
		}
		if( stage == kStrings && left > 0 )
		{
			const size_t all = model->strings.size() * sizeof( uint32_t ), now = std::min( all - sent, left );
			if( now > 0 )
			{
				glBindBuffer( GL_COPY_WRITE_BUFFER, stringBuf );
				glBufferSubData( GL_COPY_WRITE_BUFFER, sent, now, reinterpret_cast< const char* >( model->strings.data() ) + sent );
				glBindBuffer( GL_COPY_WRITE_BUFFER, 0 );
				sent += now;
				left -= now;
			}
			if( sent == all )
			{
				sent = 0;
				stage = !model->indices.empty() ? kIndices : textures.empty() ? kDone : kTexAlloc;
			}
		}
		if( stage == kIndices && left > 0 )
		{
			const size_t all = model->indices.size() * sizeof( uint32_t ), now = std::min( all - sent, left );
			if( now > 0 )
			{
				glBindBuffer( GL_COPY_WRITE_BUFFER, triIndexBuf );
				glBufferSubData( GL_COPY_WRITE_BUFFER, sent, now, reinterpret_cast< const char* >( model->indices.data() ) + sent );
				glBindBuffer( GL_COPY_WRITE_BUFFER, 0 );
				sent += now;
				left -= now;
			}
			if( sent == all )
			{
				sent = 0;
				stage = textures.empty() ? kDone : kTexAlloc;
			}
		}
		while( left > 0 && !Ready() )
		{
			if( stage == kTexAlloc )
			{
				sent = 0;
				smaller = 0;
				if( !AllocTexture( texIndex ) )
					stage = kTexData;
				else
					stage = ++texIndex < textures.size() ? kTexAlloc : kDone;
				left = 0;//Making a large texture is work enough for one frame.
				break;
			}
			const Model::Texture& t = model->textures[ texIndex ];
			const int w = std::max( 1, t.width >> smaller ), h = std::max( 1, t.height >> smaller );
			//sent and rows count rows of pixels, or of blocks: four pixels high.
			const bool packed = t.packing != Packing::None;
			const int high = packed ? ( h + 3 ) / 4 : h;
			const size_t rowBytes = PackedSize( w, 1, t.packing );
			const int rows = std::min( high - int( sent ), std::max( 1, int( left / rowBytes ) ) );
			const size_t chunk = size_t( rows ) * rowBytes;
			const unsigned char* src = t.levels[ smaller ].data() + sent * rowBytes;

			glBindTexture( GL_TEXTURE_2D, textures[ texIndex ] );
			const auto place = [ & ]( const void* from ) {
				if( packed )
					glCompressedTexSubImage2D( GL_TEXTURE_2D, smaller, 0, GLint( sent ) * 4, w, std::min( rows * 4, h - int( sent ) * 4 ), Format( t ), GLsizei( chunk ), from );
				else
					glTexSubImage2D( GL_TEXTURE_2D, smaller, 0, GLint( sent ), w, rows, GL_RGBA, GL_UNSIGNED_BYTE, from );
			};
			if( chunk > 64 * 1024 )
			{
				if( !pbo[ 0 ] )
					glGenBuffers( 2, pbo );
				glBindBuffer( GL_PIXEL_UNPACK_BUFFER, pbo[ pboIndex ] );
				glBufferData( GL_PIXEL_UNPACK_BUFFER, chunk, nullptr, GL_STREAM_DRAW );
				if( void* dst = glMapBufferRange( GL_PIXEL_UNPACK_BUFFER, 0, chunk, GL_MAP_WRITE_BIT | GL_MAP_INVALIDATE_BUFFER_BIT | GL_MAP_UNSYNCHRONIZED_BIT ) )
				{
					std::memcpy( dst, src, chunk );
					glUnmapBuffer( GL_PIXEL_UNPACK_BUFFER );
				}
				else
					glBufferSubData( GL_PIXEL_UNPACK_BUFFER, 0, chunk, src );
				place( nullptr );
				glBindBuffer( GL_PIXEL_UNPACK_BUFFER, 0 );
				pboIndex ^= 1;
			}
			else
				place( src );

			left -= std::min( left, chunk );
			sent += rows;
			if( int( sent ) < high )
				continue;
			sent = 0;
			if( ++smaller == int( t.levels.size() ) )
			{
				++texIndex;
				stage = texIndex < textures.size() ? kTexAlloc : kDone;
			}
		}
		if( Ready() && ( pbo[ 0 ] || pbo[ 1 ] ) )
		{
			glDeleteBuffers( 2, pbo );
			pbo[ 0 ] = pbo[ 1 ] = 0;
		}
	}

	std::shared_ptr< Model > model;
	std::vector< GLuint > textures;
	GLuint array = 0, triArray = 0, points = 0, skinBuf = 0, stringBuf = 0, triIndexBuf = 0;

private:
	enum Stage { kInit, kVerts, kSkins, kStrings, kIndices, kTexAlloc, kTexData, kDone };

	static GLenum Format( const Model::Texture& t )
	{
		switch( t.packing )
		{
			case Packing::Colour: return t.colour ? GL_COMPRESSED_SRGB_S3TC_DXT1_EXT : GL_COMPRESSED_RGB_S3TC_DXT1_EXT;
			case Packing::Clear: return t.colour ? GL_COMPRESSED_SRGB_ALPHA_S3TC_DXT5_EXT : GL_COMPRESSED_RGBA_S3TC_DXT5_EXT;
			case Packing::Pair: return GL_COMPRESSED_RG_RGTC2;
			default: return t.colour ? GL_SRGB8_ALPHA8 : GL_RGBA8;
		}
	}

	void InitBuffers()
	{
		glGenVertexArrays( 1, &array );
		glGenBuffers( 1, &points );
		glBindVertexArray( array );
		glBindBuffer( GL_ARRAY_BUFFER, points );
		glBufferData( GL_ARRAY_BUFFER, model->vertices.size() * sizeof( Model::Vertex ), nullptr, GL_STATIC_DRAW );
		using V = Model::Vertex;
		const struct { GLuint loc; int size; GLenum type; bool scaled; size_t at; } parts[] = {
			{ 0, 3, GL_FLOAT, false, offsetof( V, position ) },
			{ 1, 4, GL_INT_2_10_10_10_REV, true, offsetof( V, normal ) },
			{ 2, 4, GL_INT_2_10_10_10_REV, true, offsetof( V, smooth ) },
			{ 3, 2, GL_FLOAT, false, offsetof( V, uv ) },
			{ 4, 4, GL_SHORT, true, offsetof( V, middle ) },
			{ 5, 4, GL_SHORT, true, offsetof( V, part ) },
			{ 8, 4, GL_UNSIGNED_BYTE, true, offsetof( V, colour ) },
			{ 9, 4, GL_SHORT, true, offsetof( V, plate ) },
		};
		for( const auto& p : parts )
		{
			glEnableVertexAttribArray( p.loc );
			glVertexAttribPointer( p.loc, p.size, p.type, p.scaled, sizeof( V ), reinterpret_cast< const void* >( p.at ) );
		}
		if( !model->skins.empty() )
		{
			glGenBuffers( 1, &skinBuf );
			glBindBuffer( GL_ARRAY_BUFFER, skinBuf );
			glBufferData( GL_ARRAY_BUFFER, model->skins.size() * sizeof( Model::Skin ), nullptr, GL_STATIC_DRAW );
			using S = Model::Skin;
			glEnableVertexAttribArray( 6 );
			glVertexAttribIPointer( 6, 4, GL_UNSIGNED_SHORT, sizeof( S ), reinterpret_cast< const void* >( offsetof( S, joint ) ) );
			glEnableVertexAttribArray( 7 );
			glVertexAttribPointer( 7, 4, GL_UNSIGNED_BYTE, GL_TRUE, sizeof( S ), reinterpret_cast< const void* >( offsetof( S, weight ) ) );
		}
		if( !model->strings.empty() )
		{
			glGenBuffers( 1, &stringBuf );
			glBindBuffer( GL_ELEMENT_ARRAY_BUFFER, stringBuf );
			glBufferData( GL_ELEMENT_ARRAY_BUFFER, model->strings.size() * sizeof( uint32_t ), nullptr, GL_STATIC_DRAW );
		}
		if( !model->indices.empty() )
		{
			glGenVertexArrays( 1, &triArray );
			glGenBuffers( 1, &triIndexBuf );
			glBindVertexArray( triArray );
			glBindBuffer( GL_ARRAY_BUFFER, points );
			for( const auto& p : parts )
			{
				glEnableVertexAttribArray( p.loc );
				glVertexAttribPointer( p.loc, p.size, p.type, p.scaled, sizeof( V ), reinterpret_cast< const void* >( p.at ) );
			}
			if( skinBuf )
			{
				glBindBuffer( GL_ARRAY_BUFFER, skinBuf );
				using S = Model::Skin;
				glEnableVertexAttribArray( 6 );
				glVertexAttribIPointer( 6, 4, GL_UNSIGNED_SHORT, sizeof( S ), reinterpret_cast< const void* >( offsetof( S, joint ) ) );
				glEnableVertexAttribArray( 7 );
				glVertexAttribPointer( 7, 4, GL_UNSIGNED_BYTE, GL_TRUE, sizeof( S ), reinterpret_cast< const void* >( offsetof( S, weight ) ) );
			}
			glBindBuffer( GL_ELEMENT_ARRAY_BUFFER, triIndexBuf );
			glBufferData( GL_ELEMENT_ARRAY_BUFFER, model->indices.size() * sizeof( uint32_t ), nullptr, GL_STATIC_DRAW );
		}
		glBindVertexArray( 0 );
		glBindBuffer( GL_ARRAY_BUFFER, 0 );
		glBindBuffer( GL_ELEMENT_ARRAY_BUFFER, 0 );
	}

	/// True when all that is in the texture went to the card with it.
	bool AllocTexture( size_t t )
	{
		const Model::Texture& from = model->textures[ t ];
		glGenTextures( 1, &textures[ t ] );
		glBindTexture( GL_TEXTURE_2D, textures[ t ] );
		const GLenum internal = Format( from );
		const bool storage = GLEW_ARB_texture_storage && glTexStorage2D;
		if( storage )
			glTexStorage2D( GL_TEXTURE_2D, GLsizei( from.levels.size() ), internal, from.width, from.height );
		else
			for( size_t level = 0; level < from.levels.size(); ++level )
				if( from.packing != Packing::None )
					glCompressedTexImage2D( GL_TEXTURE_2D, GLint( level ), internal, std::max( 1, from.width >> level ), std::max( 1, from.height >> level ), 0, GLsizei( from.levels[ level ].size() ), from.levels[ level ].data() );
				else
				glTexImage2D( GL_TEXTURE_2D, GLint( level ), internal, std::max( 1, from.width >> level ), std::max( 1, from.height >> level ), 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAX_LEVEL, GLint( from.levels.size() ) - 1 );
		for( int i = 0; i < 2; ++i )
			glTexParameteri( GL_TEXTURE_2D, i ? GL_TEXTURE_WRAP_T : GL_TEXTURE_WRAP_S, from.edge[ i ] == 1 ? GL_CLAMP_TO_EDGE : from.edge[ i ] == 2 ? GL_MIRRORED_REPEAT : GL_REPEAT );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
		if( GLEW_EXT_texture_filter_anisotropic )
			glTexParameterf( GL_TEXTURE_2D, GL_TEXTURE_MAX_ANISOTROPY_EXT, 8.0f );
		//Without storage a packed one is made with its blocks in it, as not every card makes one without: not sent again.
		return !storage && from.packing != Packing::None;
	}

	HGLRC context;
	Stage stage = kInit;
	size_t texIndex = 0, sent = 0;
	int smaller = 0;
	bool tidy = false, forgotten = false;
	GLuint pbo[ 2 ] = {};
	int pboIndex = 0;
};

std::mutex& cardLock = *new std::mutex;
auto& cards = *new std::map< std::pair< HGLRC, std::string >, std::weak_ptr< OnCard > >;
}// namespace

/// A .glb file, lit, turned, danced and taken apart live. Transparent where the model is not.
class PathModel : public PathEffect
{
public:
	PathModel() :
		PathEffect( kOnto ? 1 : 0, Knobs() )
	{
		ShowKnobs( false );
	}

	FFResult SetFloatParameter( unsigned int index, float value ) override
	{
		if( index == kFrom || index == kFile || index == kWords || index == kFont )//What they hold arrives by another way.
			return FF_SUCCESS;
		const float before = index < kKnobs ? P( index ) : 0.0f;
		const FFResult result = PathEffect::SetFloatParameter( index, value );
		if( result != FF_SUCCESS || P( index ) == before )
			return result;
		if( index >= kScene && index <= kBack )
			stayed = 0.0;
		if( index == kScene )
			sceneWas = 0;
		//Opening a composition sets every knob, the menu of scenes among them: only a hand on a running clip changes the scene.
		if( index == kScene && frames > 0 )
			Play( int( P( kScene ) + 0.5f ) );
		if( index == kNextScene && value > 0.5f )
			NextScene();
		if( index == kNextModel && value > 0.5f )
			NextModel();
		//Without a model there has to be something to see.
		if( index == kModel && frames > 0 && !kOnto && Bare() && P( kBehind ) < 0.5f )
			Turn( kBehind, 1.0f );
		if( index == kNextBehind && value > 0.5f )
			NextShader( false );
		if( index == kModel || ( index == kNextModel && value > 0.5f ) )
			Ahead();
		if( index == kRandom && value > 0.5f && Ready() )
			Surprise();
		if( index == kBack && value > 0.5f && Ready() )
			TakeBack();
		if( index == kAsk && value > 0.5f && frames > 0 )
			update::Switch( !update::On() );
		if( index == kGet && value > 0.5f && frames > 0 && !update::Newer().empty() )
			update::OpenPage();
		ShowKnobs( true );
		return result;
	}

	FFResult SetTextParameter( unsigned int index, const char* value ) override
	{
		if( index == kWords || index == kFont )
		{
			std::string& mine = index == kWords ? said : face;
			std::string given = value ? value : "";
			if( index == kFont )//The name of a font is one line. The words begin after it.
				given.erase( std::remove_if( given.begin(), given.end(), []( char c ) { return c == '\n' || c == '\r'; } ), given.end() );
			if( mine != given )
			{
				mine = given;
				if( frames > 0 )
					typed = std::chrono::steady_clock::now();//Not after every key: Load() waits for a short pause.
				else if( Lettered() )
					Ahead();
			}
			return FF_SUCCESS;
		}
		if( index != kFile )
			return FF_FAIL;
		const std::string wanted = value ? value : "";
		//Saving a model again and picking it again shows the new one. A host that sends the name with every picture is not
		//somebody picking it, and must not make the disk answer every time.
		const auto now = std::chrono::steady_clock::now();
		//After a file that could not be read (its key is empty then) the pause has to be longer: a host that says the name every
		//second must not have it read and refused for ever.
		const bool hand = now - named > std::chrono::milliseconds( key.second.empty() ? 3000 : 500 );
		named = now;
		if( wanted != name || !asked || ( hand && int( P( kModel ) + 0.5f ) == kMyFile && Saved() ) )
		{
			name = wanted;
			if( int( P( kModel ) + 0.5f ) == kMyFile )
				Ahead();
		}
		return FF_SUCCESS;
	}

	char* GetTextParameter( unsigned int index ) override
	{
		return index == kFile ? const_cast< char* >( name.c_str() ) : index == kWords ? const_cast< char* >( said.c_str() ) : index == kFont ? const_cast< char* >( face.c_str() ) : nullptr;
	}

	FFResult InitGL( const FFGLViewportStruct* vp ) override
	{
		const FFResult r = PathPlugin::InitGL( vp );
		warm = false;
		if( r == FF_SUCCESS && PreAllocate( vp ) && Settled() )
			Warmup();
		return r;
	}

	FFResult DeInitGL() override
	{
		Leaving();
		//In another context these numbers belong to somebody else: then they are only forgotten.
		if( AtHome() )
		{
			glDeleteTextures( 1, &poseTex );
			glDeleteTextures( 1, &soundTex );
			back.Release();
		}
		poseTex = soundTex = 0;
		poseHeight = 0;
		back = Loop();
		painted = false;
		scratch.reset();
		card.reset();
		full.reset();
		next.reset();
		LeaveCrowd();
		for( auto& g : generators )
			if( g )
				g->DeInitGL(), g.reset();
		generating = -1;
		refused = nullptr;
		asked = false;//Whoever opens it again finds its model again.
		job = {};
		return PathEffect::DeInitGL();
	}

protected:
	int TextureUnits() const override { return 9; }

	bool Compile() override
	{
		if( !Build( showHost, glsl::copy ) || !Build( envCopy, kEnvDownsample ) )
			return false;
		sharedShaders.insert( sharedShaders.end(), { &solid, &solidFast, &solidSkin, &spark, &orb, &shadowRigid, &shadowDeform, &depthRigid } );
		return solid.Compile( glsl::modelvertex, Variant( glsl::model, false, true, true ).c_str() )
			   && solidFast.Compile( glsl::modelvertex, Variant( glsl::model, true, false, false ).c_str() )
			   && solidSkin.Compile( glsl::modelvertex, Variant( glsl::model, true, true, false ).c_str() )
			   && Build( finish, glsl::modelfinish ) && Build( bloom, glsl::modelbloom )
			   && spark.Compile( glsl::modelvertex, glsl::modelspark ) && orb.Compile( glsl::modelorb, glsl::modelspark )
			   && shadowRigid.Compile( kShadowRigidVS, kShadowEmptyFS ) && shadowDeform.Compile( glsl::modelvertex, kShadowEmptyFS )
			   && depthRigid.Compile( kDepthRigidVS, kShadowEmptyFS );
	}

	void Settle() override
	{
		for( const Shader* s : { &solid, &solidFast, &solidSkin, &spark, &shadowRigid, &shadowDeform, &depthRigid } )
			glUniformBlockBinding( s->GetGLID(), glGetUniformBlockIndex( s->GetGLID(), "FrameBlock" ), kFrameSlot );
	}

	/// Builds a fragment variant of model.glsl with preprocessor defines and optional modelskin include.
	static std::string Variant( const std::string& text, bool opaque, bool withSkin, bool withCrack )
	{
		const size_t line = text.find( '\n' ) + 1;
		std::string defs = std::string( "#define SOLID_OPAQUE " ) + ( opaque ? "1\n" : "0\n" )
						   + "#define SOLID_SKIN " + ( withSkin ? "1\n" : "0\n" )
						   + "#define SOLID_CRACK " + ( withCrack ? "1\n" : "0\n" );
		return text.substr( 0, line ) + defs + ( withSkin ? std::string( glsl::modelskin ) + "\n" : "" ) + text.substr( line );
	}

	/// Transient per-frame targets shared across instances in the same GL context and size.
	struct Scratch
	{
		HGLRC context = nullptr;
		int width = 0, height = 0, envW = 0, envH = 0;
		bool shaped = false, hasEnv = false;
		GLuint fbo[ 2 ] = {}, buffer[ 3 ] = {}, tex[ 2 ] = {}, envFbo = 0, envTex = 0, shadeFbo = 0, shade = 0, bare = 0, ubo = 0;///< bare: for points that come from no buffer.
		const void* shadeOwner = nullptr;
		uint64_t shadeKey = 0;
		Loop near_, wide;

		~Scratch()
		{
			if( wglGetCurrentContext() != context )
				return;
			glDeleteFramebuffers( 2, fbo );
			glDeleteRenderbuffers( 3, buffer );
			glDeleteTextures( 2, tex );
			glDeleteFramebuffers( 1, &shadeFbo );
			glDeleteTextures( 1, &shade );
			glDeleteVertexArrays( 1, &bare );
			if( ubo )
				glDeleteBuffers( 1, &ubo );
			if( envFbo )
				glDeleteFramebuffers( 1, &envFbo );
			if( envTex )
				glDeleteTextures( 1, &envTex );
			near_.Release();
			wide.Release();
		}

		bool Create( int w, int h, bool wantShape, bool wantEnv )
		{
			context = wglGetCurrentContext();
			width = w;
			height = h;
			shaped = wantShape;
			hasEnv = wantEnv;
			GLint host = 0, most = 4;
			glGetIntegerv( GL_FRAMEBUFFER_BINDING, &host );
			glGetIntegerv( GL_MAX_SAMPLES, &most );
			const int samples = std::min( 4, int( most ) );
			glGenFramebuffers( 2, fbo );
			glGenRenderbuffers( 3, buffer );
			glGenTextures( 2, tex );
			glBindFramebuffer( GL_FRAMEBUFFER, fbo[ 0 ] );
			const GLenum kinds[] = { GL_RGBA16F, GL_RGBA16F, GL_DEPTH_COMPONENT24 }, places[] = { GL_COLOR_ATTACHMENT0, GL_COLOR_ATTACHMENT1, GL_DEPTH_ATTACHMENT };
			for( int i = 0; i < 3; ++i )
			{
				if( i == 1 && !shaped )
					continue;
				glBindRenderbuffer( GL_RENDERBUFFER, buffer[ i ] );
				glRenderbufferStorageMultisample( GL_RENDERBUFFER, samples, kinds[ i ], w, h );
				glFramebufferRenderbuffer( GL_FRAMEBUFFER, places[ i ], GL_RENDERBUFFER, buffer[ i ] );
			}
			bool ok = glCheckFramebufferStatus( GL_FRAMEBUFFER ) == GL_FRAMEBUFFER_COMPLETE;
			glBindFramebuffer( GL_FRAMEBUFFER, fbo[ 1 ] );
			for( int i = 0; i < ( shaped ? 2 : 1 ); ++i )
			{
				glBindTexture( GL_TEXTURE_2D, tex[ i ] );
				glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA16F, w, h, 0, GL_RGBA, GL_FLOAT, nullptr );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
				glFramebufferTexture2D( GL_FRAMEBUFFER, places[ i ], GL_TEXTURE_2D, tex[ i ], 0 );
			}
			ok = ok && glCheckFramebufferStatus( GL_FRAMEBUFFER ) == GL_FRAMEBUFFER_COMPLETE;
			glGenVertexArrays( 1, &bare );
			glGenBuffers( 1, &ubo );
			glBindBuffer( GL_UNIFORM_BUFFER, ubo );
			glBufferData( GL_UNIFORM_BUFFER, sizeof( FrameUBO ), nullptr, GL_STREAM_DRAW );
			glBindBuffer( GL_UNIFORM_BUFFER, 0 );
			glGenTextures( 1, &shade );
			glBindTexture( GL_TEXTURE_2D, shade );
			glTexImage2D( GL_TEXTURE_2D, 0, GL_DEPTH_COMPONENT24, 2 * kShadow, kShadow, 0, GL_DEPTH_COMPONENT, GL_UNSIGNED_INT, nullptr );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_COMPARE_MODE, GL_COMPARE_REF_TO_TEXTURE );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_COMPARE_FUNC, GL_LEQUAL );
			glGenFramebuffers( 1, &shadeFbo );
			glBindFramebuffer( GL_FRAMEBUFFER, shadeFbo );
			glFramebufferTexture2D( GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_TEXTURE_2D, shade, 0 );
			glDrawBuffer( GL_NONE );
			glReadBuffer( GL_NONE );
			ok = ok && glCheckFramebufferStatus( GL_FRAMEBUFFER ) == GL_FRAMEBUFFER_COMPLETE;
			if( wantEnv )
			{
				envW = std::max( 1, w / 2 );
				envH = std::max( 1, h / 2 );
				glGenTextures( 1, &envTex );
				glGenFramebuffers( 1, &envFbo );
				glBindTexture( GL_TEXTURE_2D, envTex );
				int mips = 1;
				for( int s = std::max( envW, envH ); s > 1; s >>= 1 )
					++mips;
				if( GLEW_ARB_texture_storage && glTexStorage2D )
					glTexStorage2D( GL_TEXTURE_2D, mips, GL_RGBA8, envW, envH );
				else
					glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA8, envW, envH, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
				if( !( GLEW_ARB_texture_storage && glTexStorage2D ) )
					glGenerateMipmap( GL_TEXTURE_2D );
				glBindFramebuffer( GL_FRAMEBUFFER, envFbo );
				glFramebufferTexture2D( GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, envTex, 0 );
				ok = ok && glCheckFramebufferStatus( GL_FRAMEBUFFER ) == GL_FRAMEBUFFER_COMPLETE;
			}
			glBindTexture( GL_TEXTURE_2D, 0 );
			glBindRenderbuffer( GL_RENDERBUFFER, 0 );
			glBindFramebuffer( GL_FRAMEBUFFER, host );
			return ok && near_.Create( std::max( 1, w / 4 ), std::max( 1, h / 4 ), GL_RGBA16F, GL_LINEAR, GL_CLAMP_TO_EDGE )
				   && wide.Create( std::max( 1, w / 16 ), std::max( 1, h / 16 ), GL_RGBA16F, GL_LINEAR, GL_CLAMP_TO_EDGE );
		}
	};

	static std::shared_ptr< Scratch > AcquireScratch( int w, int h, bool wantShape, bool wantEnv )
	{
		static std::mutex& lock = *new std::mutex;
		static auto& pool = *new std::map< std::tuple< HGLRC, int, int, bool, bool >, std::weak_ptr< Scratch > >;
		const auto key = std::make_tuple( wglGetCurrentContext(), w, h, wantShape, wantEnv );
		std::lock_guard< std::mutex > hold( lock );
		if( auto found = pool[ key ].lock() )
			return found;
		auto made = std::make_shared< Scratch >();
		if( !made->Create( w, h, wantShape, wantEnv ) )
			return nullptr;
		pool[ key ] = made;
		return made;
	}

	bool Allocate( int w, int h ) override
	{
		const bool wanted = int( P( kLook ) + 0.5f ) == kBlueprint;//The second pair is only for drawing outlines, and not small.
		if( auto made = AcquireScratch( w, h, wanted, true ) )
		{
			scratch = std::move( made );
			shaped = wanted;
			if( !poseTex )
			{
				const Unpack guard;
				glGenTextures( 1, &poseTex );
				glBindTexture( GL_TEXTURE_2D, poseTex );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
				const float eye[ 16 ] = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 };
				glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA32F, 4, 1, 0, GL_RGBA, GL_FLOAT, eye );
				poseHeight = 1;
			}
			return true;
		}
		return false;
	}

	void Free() override
	{
		scratch.reset();
		back.Release();
		if( poseTex )
		{
			glDeleteTextures( 1, &poseTex );
			poseTex = 0;
			poseHeight = 0;
		}
		glDeleteTextures( 1, &soundTex );
		soundTex = 0;
	}

	/// The last second of the music, for the skins that draw it.
	void ShowSound( const Shader& shader )
	{
		{
			const Unpack plain;
			const bool fresh = soundTex == 0;
			if( fresh )
				glGenTextures( 1, &soundTex );
			glBindTexture( GL_TEXTURE_2D, soundTex );
			if( fresh )
			{
				glTexImage2D( GL_TEXTURE_2D, 0, GL_R8, Ears::kPast, Ears::kRows, 0, GL_RED, GL_UNSIGNED_BYTE, sound.past );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
			}
			else
				glTexSubImage2D( GL_TEXTURE_2D, 0, 0, 0, Ears::kPast, Ears::kRows, GL_RED, GL_UNSIGNED_BYTE, sound.past );
		}
		Texture( shader, "Sound", 8, soundTex );
		shader.Set( "SoundNow", ( sound.head + 0.5f ) / Ears::kPast, P( kMusic ) > 0.0f ? sound.playing : 0.0f );
	}

	/// Draws one point with each shader: what a driver puts off until then does not wait for the first beat.
	void Warmup()
	{
		if( !scratch || warm )
			return;
		warm = true;
		static std::mutex& warmLock = *new std::mutex;
		static auto& warmed = *new std::set< std::pair< HGLRC, GLuint > >;
		const auto key = std::make_pair( wglGetCurrentContext(), solid.GetGLID() );
		{
			std::lock_guard< std::mutex > hold( warmLock );
			if( !warmed.insert( key ).second )
				return;
		}
		GLint hostFbo = 0, hostVp[ 4 ] = {}, hostProg = 0, hostVao = 0, hostVbo = 0, hostUnit = GL_TEXTURE0, hostTex = 0;
		glGetIntegerv( GL_FRAMEBUFFER_BINDING, &hostFbo );
		glGetIntegerv( GL_VIEWPORT, hostVp );
		glGetIntegerv( GL_CURRENT_PROGRAM, &hostProg );
		glGetIntegerv( GL_VERTEX_ARRAY_BINDING, &hostVao );
		glGetIntegerv( GL_ARRAY_BUFFER_BINDING, &hostVbo );
		glGetIntegerv( GL_ACTIVE_TEXTURE, &hostUnit );
		glActiveTexture( GL_TEXTURE0 );
		glGetIntegerv( GL_TEXTURE_BINDING_2D, &hostTex );
		const GLboolean hadDepth = glIsEnabled( GL_DEPTH_TEST ), hadBlend = glIsEnabled( GL_BLEND );
		glDisable( GL_DEPTH_TEST );
		glDisable( GL_BLEND );

		GLuint vao = 0, vbo = 0;
		glGenVertexArrays( 1, &vao );
		glGenBuffers( 1, &vbo );
		glBindVertexArray( vao );
		glBindBuffer( GL_ARRAY_BUFFER, vbo );
		const Model::Vertex zeros[ 3 ] = {};
		glBufferData( GL_ARRAY_BUFFER, sizeof( zeros ), zeros, GL_STATIC_DRAW );
		using V = Model::Vertex;
		const struct { GLuint loc; int size; GLenum type; bool scaled; size_t at; } parts[] = {
			{ 0, 3, GL_FLOAT, false, offsetof( V, position ) },
			{ 1, 4, GL_INT_2_10_10_10_REV, true, offsetof( V, normal ) },
			{ 2, 4, GL_INT_2_10_10_10_REV, true, offsetof( V, smooth ) },
			{ 3, 2, GL_FLOAT, false, offsetof( V, uv ) },
			{ 4, 4, GL_SHORT, true, offsetof( V, middle ) },
			{ 5, 4, GL_SHORT, true, offsetof( V, part ) },
			{ 8, 4, GL_UNSIGNED_BYTE, true, offsetof( V, colour ) },
			{ 9, 4, GL_SHORT, true, offsetof( V, plate ) },
		};
		for( const auto& p : parts )
		{
			glEnableVertexAttribArray( p.loc );
			glVertexAttribPointer( p.loc, p.size, p.type, p.scaled, sizeof( V ), reinterpret_cast< const void* >( p.at ) );
		}

		glViewport( 0, 0, 1, 1 );
		FrameUBO zeroUbo = {};
		zeroUbo.tip[ 0 ][ 0 ] = zeroUbo.tip[ 1 ][ 1 ] = zeroUbo.tip[ 2 ][ 2 ] = 1.0f;
		zeroUbo.place[ 0 ][ 3 ] = 1.0f;
		zeroUbo.inst[ 0 ][ 0 ] = 1.0f;
		zeroUbo.p0[ 0 ] = 1.0f;
		zeroUbo.p0[ 3 ] = 1.0f;
		zeroUbo.p1[ 0 ] = 4.0f;
		GLint hostBlock = 0;
		glGetIntegerv( GL_UNIFORM_BUFFER_BINDING, &hostBlock );
		glBindBufferBase( GL_UNIFORM_BUFFER, kFrameSlot, scratch->ubo );
		glBufferData( GL_UNIFORM_BUFFER, sizeof( FrameUBO ), &zeroUbo, GL_STREAM_DRAW );

		glBindFramebuffer( GL_FRAMEBUFFER, scratch->shadeFbo );
		const GLfloat eye4[ 16 ] = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 };
		for( const Shader* s : { &shadowRigid, &shadowDeform } )
		{
			glUseProgram( s->GetGLID() );
			glUniformMatrix4fv( s->FindUniform( "Lamplight" ), 1, GL_FALSE, eye4 );
			if( s == &shadowDeform )
				s->Set( "Kind", 1 );
			glDrawArraysInstanced( GL_TRIANGLES, 0, 3, 1 );
		}

		glBindFramebuffer( GL_FRAMEBUFFER, scratch->fbo[ 0 ] );
		glUseProgram( depthRigid.GetGLID() );
		glDrawArraysInstanced( GL_TRIANGLES, 0, 3, 1 );
		glActiveTexture( GL_TEXTURE0 + 7 );
		glBindTexture( GL_TEXTURE_2D, scratch->shade );
		glActiveTexture( GL_TEXTURE0 );
		for( const Shader* s : { &solid, &solidFast, &solidSkin } )
		{
			glUseProgram( s->GetGLID() );
			s->Set( "Distance", 4.0f );
			s->Set( "Whole", 1.0f );
			s->Set( "Look", 0 );
			s->Set( "Kind", 0 );
			s->Set( "Ground", 0.0f, 1.0f, 0.0f, -1.0f );
			s->Set( "Eye", 0.0f, 0.0f, 4.0f );
			s->Set( "Shadow", 7 );//Every kind of sampler needs a unit of its own, also while nothing is looked up.
			glDrawArraysInstanced( GL_TRIANGLES, 0, 3, 1 );
		}
		glUseProgram( spark.GetGLID() );
		spark.Set( "Distance", 4.0f );
		for( const int kind : { 2, 3 } )
		{
			spark.Set( "Kind", kind );
			glDrawArraysInstanced( kind == 2 ? GL_POINTS : GL_LINES, 0, 2, 1 );
		}
		glUseProgram( orb.GetGLID() );
		orb.Set( "Kind", 4 );
		glDrawArrays( GL_POINTS, 0, 1 );
		glBindBufferBase( GL_UNIFORM_BUFFER, kFrameSlot, 0 );
		glBindBuffer( GL_UNIFORM_BUFFER, hostBlock );
		glBindVertexArray( 0 );
		glBindBuffer( GL_ARRAY_BUFFER, 0 );
		glDeleteVertexArrays( 1, &vao );
		glDeleteBuffers( 1, &vbo );

		glBindFramebuffer( GL_FRAMEBUFFER, scratch->near_.Write() );
		glUseProgram( bloom.GetGLID() );
		bloom.Set( "Step", 0.0f, 0.0f );
		Quad();
		glBindFramebuffer( GL_FRAMEBUFFER, scratch->envFbo );
		glUseProgram( finish.GetGLID() );
		finish.Set( "Onto", 0 );
		finish.Set( "Look", 0 );
		Quad();
		{
			glUseProgram( envCopy.GetGLID() );
			Quad();
		}

		glActiveTexture( GL_TEXTURE0 + 7 );
		glBindTexture( GL_TEXTURE_2D, 0 );
		glBindFramebuffer( GL_FRAMEBUFFER, hostFbo );
		glViewport( hostVp[ 0 ], hostVp[ 1 ], hostVp[ 2 ], hostVp[ 3 ] );
		glUseProgram( hostProg );
		glBindVertexArray( hostVao );
		glBindBuffer( GL_ARRAY_BUFFER, hostVbo );
		glActiveTexture( GL_TEXTURE0 );
		glBindTexture( GL_TEXTURE_2D, hostTex );
		glActiveTexture( hostUnit );
		hadDepth ? glEnable( GL_DEPTH_TEST ) : glDisable( GL_DEPTH_TEST );
		hadBlend ? glEnable( GL_BLEND ) : glDisable( GL_BLEND );
	}

	void UpdateEnv( const FFGLTextureStruct& src, const FFGLTexCoords& max )
	{
		glBindFramebuffer( GL_FRAMEBUFFER, scratch->envFbo );
		glViewport( 0, 0, scratch->envW, scratch->envH );
		Use( envCopy, scratch->envW, scratch->envH, 0.0f );
		Texture( envCopy, "Input", 0, src.Handle );
		envCopy.Set( "MaxUV", max.s, max.t );
		envCopy.Set( "Step", 0.5f * max.s / float( width ), 0.5f * max.t / float( height ) );
		Quad();
		glActiveTexture( GL_TEXTURE0 );
		glBindTexture( GL_TEXTURE_2D, scratch->envTex );
		glGenerateMipmap( GL_TEXTURE_2D );
	}

	/// Without a model there is still what stands behind it.
	void ShowStage( const FFGLTextureStruct& src )
	{
		const FFGLTexCoords max = GetMaxGLTexCoords( src );
		ToHost();
		Use( showHost, width, height, 0.0f );
		Texture( showHost, "Input", 0, src.Handle );
		showHost.Set( "MaxUV", max.s, max.t );
		Quad();
	}

	void Draw() override
	{
		Warmup();
		News();
		Load();
		Listen();
		Auto();
		Crowd();
		//Behind the model stands the clip, one of our own shaders, or nothing.
		const int behind = int( ear[ kBehind ] + 0.5f );
		//The screens of our own sculptures are never dark: with nothing behind them they have a programme of their own.
		const bool alone = !kOnto && behind == 0 && card && picture > 0;
		painted = painted && ( behind > 0 || alone );
		FFGLTextureStruct stage = {};
		bool onto = kOnto;
		if( kOnto )
			stage = *frame->inputTextures[ 0 ];
		const bool plays = ( behind > 0 || alone ) && Generate( Backdrops()[ ( alone ? picture : behind ) - 1 ] );
		if( plays )
		{
			stage = { FFUInt32( width ), FFUInt32( height ), FFUInt32( width ), FFUInt32( height ), back.Read() };
			onto = !alone;
		}
		const GLfloat none[ 4 ] = {}, far_[] = { 1.0f };
		if( !card )
		{
			if( onto )
				return ShowStage( stage );
			ToHost();
			glClearBufferfv( GL_COLOR, 0, none );
			return;
		}
		const Model& model = *card->model;
		const int look = int( ear[ kLook ] + 0.5f );
		const float drive = ear[ kDrive ], lens = ear[ kLens ];
		arrival = std::max( 0.0f, arrival - float( dt ) / 0.9f );
		const float explode = std::max( ear[ kExplode ], 0.55f * arrival * arrival );
		const float strings = look == kStringsOnly ? 1.0f : ear[ kStrings ], sparks = ear[ kSparks ], lamps = ear[ kLamps ];
		//Spin: the middle of the knob stands still, and beats push it on. Nothing turns faster than a single, 45 times a minute:
		//dark side and bright side would flicker. Copies that chase each other have to be slower, and so do
		//the bright pictures of a skin, and what chrome and pearl reflect: those keep to a long-playing record. So does every
		//model that fills the picture, and thin bright lines and dots, which are all edge, then turn 15 times a minute.
		const bool thin = look == kWire || look == kPoints || look == kGlass || look == kStringsOnly;
		//The camera stands still, and the scene is turned and brought closer in front of it. While it is Off all of this is nothing.
		Shoot( model );
		const Camera::View shot = camera.Now();
		const double nearer = std::exp( shot.closer ), size = ear[ kSize ] * nearer, turning = camera.Turning();
		const double s = 2.0 * ear[ kSpin ] - 1.0, wanted = std::fabs( s ) < 0.01 ? 0.0 : s * std::fabs( s ) * ( 1.0 + 2.5 * drive );
		const int array = int( ear[ kArray ] + 0.5f );
		const double many = std::min( ( Copies() - 1 ) / 12.0, 1.0 ), round = ear[ kSkin ] > 0.5f || look == kChrome || look == kPearl ? 100.0 / 180.0 : 0.75;
		const auto close = [ & ]( double from ) { return std::min( std::max( ( size - from ) / 0.2, 0.0 ), 1.0 ); };
		const double single = std::min( round, 0.75 - 0.2 * close( 0.58 ) - 0.3 * std::max( thin && look != kStringsOnly ? close( 0.58 ) : 0.0, std::max( strings, sparks ) * close( 0.36 ) ) );
		double fastest = array == kTunnel ? single - 0.4 * many : array == kRow || array == kGrid ? single : single - 0.15 * many;
		//Words and shapes are flat: their whole face lights up at once, and flying lamps light it once more on each turn. Large
		//letters that cross each other, in a swarm or in a ring that looks at us, are stripes on top of that.
		const bool crossing = Copies() > 1 && ( array == kSwarm || ( facing > 0.0f && array == kRing ) );
		if( model.core > 0.0f )
			fastest *= 1.0 - ( crossing ? 0.86 : 0.08 + 0.42 * lamps ) * close( 0.45 );
		//Object Spin and Scene Spin go the same way as Spin. All three together stay under the same limit.
		const auto speed = [ & ]( Knob k ) { const double v = 2.0 * ear[ k ] - 1.0; return std::fabs( v ) < 0.01 ? 0.0 : v * std::fabs( v ) * ( 1.0 + 2.5 * drive ); };
		//Copies that go round pass the same place one after another: a turn in three seconds at most, and large ones a turn in seven.
		//The more there are of them, the more pass in a second. Fourteen is the most that stand on one floor; of a row, both halves pass.
		const double laps = Copies() > 1 ? std::min( ( 0.35 - 0.21 * std::min( std::max( ( size - 0.5 ) / 0.3, 0.0 ), 1.0 ) ) * ( model.core > 0.0f ? 1.0 - 0.5 * close( 0.45 ) : 1.0 ), ( array == kRow ? 1.0 : 2.5 ) / std::min( Copies(), 14 ) ) : fastest;
		const double lapsLeft = std::max( laps - turning, 0.0 );//The camera goes round them as well.
		const double ownWanted = speed( kOwnSpin ), orbitWanted = std::min( std::max( speed( kOrbitSpin ), -lapsLeft ), lapsLeft );
		const double sum = std::fabs( wanted ) + std::fabs( ownWanted ) + std::fabs( orbitWanted );
		//In a full tunnel of large thin things the limit falls below nothing. Shows made with 1.0.0 count on what Spin does then.
		const bool more = ownWanted != 0.0 || orbitWanted != 0.0;
		const double most = std::max( std::fabs( fastest ), 0.05 ), hold = more && sum > most ? most / sum : 1.0;
		double swirl = 6.283185307 * ( more ? wanted * hold : std::min( std::max( wanted, -fastest ), fastest ) ), ownSwirl = 6.283185307 * ownWanted * hold, orbitSwirl = 6.283185307 * orbitWanted * hold;
		//The camera's turning counts, too: at the limit the three spins make room for it. It never takes more than half of what there is.
		if( const double all = ( std::fabs( swirl ) + std::fabs( ownSwirl ) + std::fabs( orbitSwirl ) ) / 6.283185307; turning > 0.0 && all > 0.0 && all + turning > most )
		{
			const double left = std::max( most - turning, 0.0 ) / all;
			swirl *= left, ownSwirl *= left, orbitSwirl *= left;
		}
		pace = 0.5 * ( Copies() > 1 ? std::min( most, laps ) : most );
		//Spin wraps after twenty turns: the ring and the swarm move by 0.35, 0.65, 1.35 and 0.5 of it, whole turns only then.
		const float spin = float( std::fmod( Drift( 0, swirl ), 20.0 * 6.283185307179586 ) );
		const float ownTurn = ( ear[ kOwnTurn ] - 0.5f ) * 2.0f * kPi + float( std::fmod( Drift( 4, ownSwirl ), 6.283185307 ) );
		const float orbit = ( ear[ kOrbit ] - 0.5f ) * 2.0f * kPi + float( std::fmod( Drift( 5, orbitSwirl ), 6.283185307 ) ) + float( shot.turn );
		//Time runs for hours: every wave takes it modulo a whole number of its own turns.
		const float time = float( std::fmod( clock, 1256.6370614 ) );

		if( look == kBlueprint && !shaped )
		{
			if( !Allocate( width, height ) )//The card is full: the clip goes on without a model.
			{
				if( onto )
					return ShowStage( stage );
				ToHost();
				return glClearBufferfv( GL_COLOR, 0, none );
			}
		}

		FFGLTexCoords stageMax = { 1.0f, 1.0f };
		GLuint stageHandle = 0;
		const float mirrorAmt = onto ? ear[ kMirror ] : 0.0f;
		const bool live = onto || ( alone && plays );//The screens show something.
		if( live )
		{
			const FFGLTextureStruct& src = stage;
			stageHandle = src.Handle;
			stageMax = GetMaxGLTexCoords( src );
			bool screens = false;
			for( const Model::Batch& b : model.batches )
				screens = screens || b.screen;
			if( look != kHologram && look != kWire && look != kPoints && look != kStringsOnly && ( mirrorAmt > 0.0f || screens ) )
				UpdateEnv( src, stageMax );
		}

		const bool moves = !model.dances.empty();
		const int dance = moves ? std::min( { int( ear[ kDance ] + 0.5f ), int( model.dances.size() ) - 1, Model::kDances - 1 } ) : 0;
		if( moves )
		{
			const Model::Dance& d = model.dances[ dance ];
			//A dance that is a whole number of beats long steps on the beats of the music. Any other is only pushed by them.
			const double beats = d.seconds / Steps::kBeat, wanted = 2.0 * ear[ kPlay ], loose = wanted * ( 1.0 + 1.2 * drive );
			const bool counted = beats > 0.98 && std::fabs( beats - std::floor( beats + 0.5 ) ) < 0.02;
			const double now = std::fmod( Drift( 1, counted ? feet.Rate( clock, danced, wanted, loose ) : loose ), 86400.0 );
			danced = std::fmod( now, double( d.seconds ) );
			std::vector< M4 > bones = model.Pose( dance, danced );
			//From one dance to the next it moves over in a third of a second.
			if( card->model != dancer )
				moved = 1.0f;
			else if( dance != danceNow )
				moved = 0.0f, posed = shown;
			dancer = card->model;
			danceNow = dance;
			moved = std::min( moved + float( dt / 0.35 ), 1.0f );
			if( moved < 1.0f && posed.size() == bones.size() )
				for( size_t i = 0; i < bones.size(); ++i )
					for( int k = 0; k < 16; ++k )
						bones[ i ].m[ k ] = posed[ i ].m[ k ] + ( bones[ i ].m[ k ] - posed[ i ].m[ k ] ) * moved * moved * ( 3.0f - 2.0f * moved );
			shown = bones;
			const Unpack guard;
			if( !poseTex )
			{
				glGenTextures( 1, &poseTex );
				glBindTexture( GL_TEXTURE_2D, poseTex );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
			}
			else
				glBindTexture( GL_TEXTURE_2D, poseTex );
			const GLsizei rows = GLsizei( bones.size() );
			if( rows != poseHeight )
			{
				glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA32F, 4, rows, 0, GL_RGBA, GL_FLOAT, bones.data() );
				poseHeight = rows;
			}
			else
				glTexSubImage2D( GL_TEXTURE_2D, 0, 0, 0, 4, rows, GL_RGBA, GL_FLOAT, bones.data() );
		}

		int copies = Arrange( spin, std::max( 1, int( kMostDrawn / std::max< size_t >( 1, Triangles( model ) ) ) ), float( size ) );
		const float splitAmt = moves ? 0.0f : ear[ kSplit ];
		const float scanAmt = ear[ kScan ], latheAmt = ear[ kLathe ], gelAmt = ear[ kGel ], aspect = float( width ) / float( height );
		//While their number changes the gaps between the rings run over the model, away from its middle: so it changes slowly,
		//by no more than 4.4 rings a second. Rings that have not been there for a while come with the right number at once.
		const float ringsWanted = 6.0f + 34.0f * latheAmt;
		ringless = latheAmt > 0.0f ? 0.0f : ringless + float( dt );
		if( latheAmt > 0.0f )
			rings += ringsSeen ? std::min( std::max( ringsWanted - rings, float( -4.4 * dt ) ), float( 4.4 * dt ) ) : ringsWanted - rings;
		ringsSeen = ringless < 1.0f;
		const int needLip = ( splitAmt > 0.0f || scanAmt > 0.0f ) ? 1 : 0;
		//Solo: the scene stands straight while one copy is in front, and moves on underneath.
		const float alone1 = solo * solo * ( 3.0f - 2.0f * solo ), others = 1.0f - alone1, faces = facing * facing * ( 3.0f - 2.0f * facing );
		//Seen from below the floor mirrors nothing: with one the camera stays above it.
		const float dip = float( shot.tilt < 0.0 ? shot.tilt * ( 1.0 - stands ) : shot.tilt );
		const float tilt = ( ( ear[ kTilt ] - 0.5f ) * others + pose[ 0 ] ) * kPi + dip * others, roll = ( ear[ kRoll ] - 0.5f ) * others * -2.0f * kPi + float( shot.roll ) * others;
		const float tc = std::cos( tilt ), ts = std::sin( tilt ), rc = std::cos( roll ), rs = std::sin( roll );
		// Column-major mat3(rc, rs, 0, -rs, rc, 0, 0, 0, 1) * mat3(1, 0, 0, 0, tc, ts, 0, -ts, tc)
		//The scene turns about the upright axis before it is tipped, so the floor stays under its feet.
		const float oc = std::cos( orbit ), os = std::sin( orbit ), tipX[ 3 ] = { rc, rs, 0.0f }, tipZ[ 3 ] = { rs * ts, -rc * ts, tc };
		const GLfloat tipMat[ 9 ] = {
			oc * tipX[ 0 ] - os * tipZ[ 0 ], oc * tipX[ 1 ] - os * tipZ[ 1 ], oc * tipX[ 2 ] - os * tipZ[ 2 ],
			-rs * tc, rc * tc, ts,
			os * tipX[ 0 ] + oc * tipZ[ 0 ], os * tipX[ 1 ] + oc * tipZ[ 1 ], os * tipX[ 2 ] + oc * tipZ[ 2 ],
		};
		//Each copy about its own middle: first round its own axis, every copy a step further than the last, then that axis is tipped.
		Turned own[ kMostCopies ];
		{
			const Turned lean = About( 2, ( ear[ kOwnRoll ] - 0.5f ) * -2.0f * kPi ) * About( 0, ( ear[ kOwnTilt ] - 0.5f ) * 2.0f * kPi );
			const Turned view = About( 2, roll ) * About( 0, tilt ) * About( 1, orbit );
			//A few files look away from us and are turned round at the start: they show their face, too.
			const Turned front = About( 1, std::fabs( pose[ 1 ] ) > 0.25f ? pose[ 1 ] * 2.0f * kPi : 0.0f );
			if( solo <= 0.0f )
				star = -1;
			else if( star < 0 || star >= copies )//The one that is nearest to the middle and to us comes forward, and stays the one.
			{
				float best = -1e9f;
				star = 0;//Should no copy score, it is the first one, never none.
				for( int i = 0; i < copies; ++i )
				{
					const GLfloat* const p = place[ i ];
					const float x = tipMat[ 0 ] * p[ 0 ] + tipMat[ 3 ] * p[ 1 ] + tipMat[ 6 ] * p[ 2 ], y = tipMat[ 1 ] * p[ 0 ] + tipMat[ 4 ] * p[ 1 ] + tipMat[ 7 ] * p[ 2 ], z = tipMat[ 2 ] * p[ 0 ] + tipMat[ 5 ] * p[ 1 ] + tipMat[ 8 ] * p[ 2 ];
					if( const float good = std::min( z, 1.5f ) - std::sqrt( x * x + y * y ); good > best )
						best = good, star = i;
				}
			}
			for( int i = 0; i < copies; ++i )
			{
				const Turned self = lean * About( 1, ownTurn + float( i ) * ( ear[ kStep ] - 0.5f ) * kPi );
				own[ i ] = self;
				const float yaw = std::atan2( inst[ i ][ 1 ], inst[ i ][ 0 ] );
				if( faces > 0.0f )//Whatever carries it round is taken back, its own turn stays.
					own[ i ] = Between( own[ i ], Back( view * About( 1, yaw ) ) * front * self, faces );
				if( solo > 0.0f && i == star )
				{
					own[ i ] = Between( own[ i ], About( 1, -orbit - yaw ) * front, alone1 );
					for( int k = 0; k < 3; ++k )
						place[ i ][ k ] *= others;
					place[ i ][ 3 ] += ( 1.0f - place[ i ][ 3 ] ) * alone1;
				}
				else if( solo > 0.0f )
					place[ i ][ 3 ] *= others;
			}
			//Tipped from the feet and not from the middle: it falls over where it stands, as on a hinge.
			if( const float down = feetDown * feetDown * ( 3.0f - 2.0f * feetDown ) * model.foot[ dance ]; down != 0.0f )
				for( int i = 0; i < copies; ++i )
				{
					const Turned& q = own[ i ];
					const float x = -2.0f * ( q.x * q.y - q.w * q.z ) * down, y = 2.0f * ( q.x * q.x + q.z * q.z ) * down, z = -2.0f * ( q.y * q.z + q.w * q.x ) * down, c = inst[ i ][ 0 ], s = inst[ i ][ 1 ], w = place[ i ][ 3 ];
					place[ i ][ 0 ] += w * ( c * x + s * z ), place[ i ][ 1 ] += w * y, place[ i ][ 2 ] += w * ( c * z - s * x );
				}
			for( float& l : lift )
				l *= others;
			if( solo >= 1.0f )//The others are gone: nothing is drawn for them.
			{
				std::copy( place[ star ], place[ star ] + 4, place[ 0 ] );
				std::copy( inst[ star ], inst[ star ] + 4, inst[ 0 ] );
				late[ 0 ] = late[ star ];
				own[ 0 ] = own[ star ];
				copies = 1;
			}
		}
		//What comes apart takes more room: step back a little, by the knob and not by the beat, which must still be seen to push.
		const float bits = std::min( ear[ kShards ] * 4.0f, 1.0f ), plates = bits * bits * ( 3.0f - 2.0f * bits );
		const float onFloor = look != kBlueprint && look != kStringsOnly ? ear[ kFloor ] : 0.0f;//It makes room for its image: up a little, and back.
		const float still = ( 1.0f - 0.16f * onFloor ) * 2.0f * pose[ 2 ] * ear[ kSize ] / ( 1.0f + 0.35f * splitAmt + ( 0.75f + 0.55f * plates ) * room + 0.6f * 0.55f * arrival * arrival ), distance = Far( lens );
		//The scene that much larger is the same picture as the eye that much closer.
		const float whole = still * float( nearer );
		//Close to a figure it looks at the head and not at the belly. Words stay in the middle, and so does a crowd.
		const float aim = ( model.core > 0.0f ? 0.0f : moves ? 0.7f : 0.12f ) * ( 1.0f - std::min( ( copies - 1 ) / 6.0f, 1.0f ) ) * 0.8f * still * std::max( float( nearer ) - 1.0f, 0.0f );
		const float moveX = 2.0f * ear[ kMoveX ] - 1.0f + float( shot.x ) - aim * tipMat[ 3 ] / aspect, moveY = 2.0f * ear[ kMoveY ] - 1.0f + 0.11f * onFloor + float( shot.y ) - aim * tipMat[ 4 ];
		const float dot = 0.0045f * float( height ) * ( 0.5f + 1.5f * ear[ kLine ] );
		//Upload all shared vertex/frame parameters once via UBO.
		FrameUBO ubo;
		ubo.tip[ 0 ][ 0 ] = tipMat[ 0 ]; ubo.tip[ 0 ][ 1 ] = tipMat[ 1 ]; ubo.tip[ 0 ][ 2 ] = tipMat[ 2 ];
		ubo.tip[ 1 ][ 0 ] = tipMat[ 3 ]; ubo.tip[ 1 ][ 1 ] = tipMat[ 4 ]; ubo.tip[ 1 ][ 2 ] = tipMat[ 5 ];
		ubo.tip[ 2 ][ 0 ] = tipMat[ 6 ]; ubo.tip[ 2 ][ 1 ] = tipMat[ 7 ]; ubo.tip[ 2 ][ 2 ] = tipMat[ 8 ];
		std::memcpy( ubo.place, place, size_t( copies ) * 4 * sizeof( float ) );
		std::memcpy( ubo.inst, inst, size_t( copies ) * 4 * sizeof( float ) );
		std::memcpy( ubo.late, late, size_t( copies ) * sizeof( float ) );
		std::memcpy( ubo.past, memory, kMemory * sizeof( float ) );
		std::memcpy( ubo.lift, lift, 4 * sizeof( float ) );
		ubo.bend[ 0 ] = explode; ubo.bend[ 1 ] = ear[ kShards ]; ubo.bend[ 2 ] = ( ear[ kTwist ] - 0.5f ) * 2.0f * kPi; ubo.bend[ 3 ] = ear[ kRipple ];
		std::memcpy( ubo.axis, model.axis, 4 * sizeof( float ) );
		ubo.p0[ 0 ] = aspect; ubo.p0[ 1 ] = time; ubo.p0[ 2 ] = ear[ kEcho ]; ubo.p0[ 3 ] = whole;
		ubo.p1[ 0 ] = distance; ubo.p1[ 1 ] = memory[ 20 ]; ubo.p1[ 2 ] = latheAmt; ubo.p1[ 3 ] = splitAmt;
		ubo.p2[ 0 ] = ear[ kHole ]; ubo.p2[ 1 ] = dot; ubo.p2[ 2 ] = moveX; ubo.p2[ 3 ] = moveY;
		ubo.p3[ 0 ] = ear[ kHue ]; ubo.p3[ 1 ] = ear[ kTint ]; ubo.p3[ 2 ] = faces + solo > 0.0f ? 0.0f : float( swirl ); ubo.p3[ 3 ] = moves ? 1.0f : 0.0f;
		ubo.p4[ 0 ] = float( needLip ); ubo.p4[ 1 ] = float( look ); ubo.p4[ 2 ] = calm; ubo.p4[ 3 ] = 0.5f + 0.5f * model.foot[ dance ];
		//Depth stretches the straight part of the sides only: the round edge keeps its form.
		const float deep = model.core > 0.0f ? std::max( 0.01f, ear[ kDepth ] * ear[ kDepth ] / 0.1225f ) : 1.0f;
		ubo.p5[ 3 ] = deep; ubo.tip[ 0 ][ 3 ] = model.core;
		ubo.p5[ 0 ] = rings; ubo.p5[ 1 ] = solo > 0.0f ? 0.0f : float( ownSwirl ); ubo.p5[ 2 ] = faces + solo > 0.0f ? 0.0f : float( orbitSwirl );
		std::copy( own, own + copies, ubo.own );
		GLint hostBlock = 0;
		glGetIntegerv( GL_UNIFORM_BUFFER_BINDING, &hostBlock );
		glBindBufferBase( GL_UNIFORM_BUFFER, kFrameSlot, scratch->ubo );
		glBufferData( GL_UNIFORM_BUFFER, sizeof( FrameUBO ), &ubo, GL_STREAM_DRAW );//A new one: another clip may still be drawn from the last.

		const auto shape = [ & ]( const Shader& to, int kind ) {
			glUseProgram( to.GetGLID() );
			to.Set( "Kind", kind );
			if( moves )
				Texture( to, "Pose", 4, poseTex );
			else
				to.Set( "Pose", 4 );
		};
		const GLboolean hadScissor = glIsEnabled( GL_SCISSOR_TEST );
		GLint scissor[ 4 ] = {};
		glGetIntegerv( GL_SCISSOR_BOX, scissor );
		if( hadScissor )
			glDisable( GL_SCISSOR_TEST );
		glEnable( GL_DEPTH_TEST );
		glDepthFunc( GL_LEQUAL );
		glDepthMask( GL_TRUE );

		Dance( lamps, still, drive );
		const float lampAngle = ear[ kLight ] * 2.0f * kPi;
		const F3 lamp = Norm3( { std::cos( lampAngle ), 0.75f, 0.9f * std::fabs( std::sin( lampAngle ) ) + 0.55f } );
		F3 keyDir = lamp, sideDir = Norm3( { -lamp.x, 0.15f, 0.25f * lamp.z - 0.35f } );
		if( !camera.Off() )
		{
			//The lamps stand on the stage: where the camera goes they stay, or a new angle would look like a model that was turned.
			//Back to the stage as it stands without the camera, and from there to where the camera sees it.
			const Turned now = About( 2, roll ) * About( 0, tilt ) * About( 1, orbit );
			const Turned goes = now * Back( About( 2, roll - float( shot.roll ) * others ) * About( 0, tilt - dip * others ) * About( 1, orbit - float( shot.turn ) ) );
			keyDir = Turn3( goes, keyDir );
			sideDir = Turn3( goes, sideDir );
			const float by = float( nearer );
			const auto carry = [ & ]( GLfloat* p ) { const F3 at = Turn3( goes, { p[ 0 ], p[ 1 ], p[ 2 ] } ); Put3( p, at.x * by, at.y * by, at.z * by ); };
			for( auto& orb : orbs )
				carry( orb );
			for( int i = 0; i < kOrbs; ++i )
			{
				carry( orbPlace[ i ] );
				for( float& c : orbColour[ i ] )//Farther from what they light, by as much as that has grown.
					c *= by * by;
			}
		}
		const bool body = look != kPoints && look != kStringsOnly, plain = look == kHologram || look == kWire || look == kGlass;
		const bool shades = body && !plain && size_t( copies ) * Triangles( model ) <= kMostShaded;
		const bool rigidGeom = !moves && explode == 0.0f && ear[ kRipple ] == 0.0f && ear[ kTwist ] == 0.5f && latheAmt == 0.0f && splitAmt == 0.0f && ear[ kHole ] == 0.0f;
		const bool canIndexed = card->triIndexBuf != 0;
		const bool shadowIndexed = canIndexed && !( explode > 0.0f && ear[ kShards ] > 0.55f ) && splitAmt == 0.0f;
		const bool solidIndexed = shadowIndexed && look != kHologram && look != kWire && scanAmt == 0.0f;
		const bool cullClosed = model.closed && rigidGeom;
		const auto drawBatch = [ & ]( const Model::Batch& b, bool indexed ) {
			if( indexed )
				glDrawElementsInstanced( GL_TRIANGLES, b.count, GL_UNSIGNED_INT, reinterpret_cast< const void* >( size_t( b.first ) * sizeof( uint32_t ) ), copies );
			else
				glDrawArraysInstanced( GL_TRIANGLES, b.first, b.count, copies );
		};
		GLfloat lamplight[ 2 ][ 16 ] = {};
		if( shades )
		{
			//What each lamp sees: the model and, when it comes apart or stands in a row, as much of it as matters.
			const float room = whole * ( 1.15f + 1.3f * explode + 0.6f * splitAmt + ( copies > 1 ? 1.4f : 0.0f ) );
			Lamplight( lamplight[ 0 ], keyDir, 0.0f, room );
			Lamplight( lamplight[ 1 ], { orbs[ 0 ][ 0 ], orbs[ 0 ][ 1 ], orbs[ 0 ][ 2 ] }, 1.0f, room );

			const bool rigidShadow = rigidGeom;
			uint64_t sKey = 14695981039346656037ull;
			const void* cardPtr = card.get();
			sKey = HashBytes( sKey, &cardPtr, sizeof( cardPtr ) );
			sKey = HashBytes( sKey, &copies, sizeof( copies ) );
			sKey = HashBytes( sKey, lamplight[ 0 ], sizeof( lamplight[ 0 ] ) );
			sKey = HashBytes( sKey, ubo.tip, sizeof( ubo.tip ) );
			sKey = HashBytes( sKey, &ubo.p5[ 3 ], sizeof( float ) );
			sKey = HashBytes( sKey, ubo.own, size_t( copies ) * sizeof( Turned ) );
			sKey = HashBytes( sKey, ubo.place, size_t( copies ) * 4 * sizeof( float ) );
			sKey = HashBytes( sKey, ubo.inst, size_t( copies ) * 4 * sizeof( float ) );
			sKey = HashBytes( sKey, ubo.lift, sizeof( ubo.lift ) );
			sKey = HashBytes( sKey, ubo.bend, sizeof( ubo.bend ) );
			sKey = HashBytes( sKey, &whole, sizeof( whole ) );
			sKey = HashBytes( sKey, &ubo.p2[ 0 ], sizeof( float ) );
			const bool staticCandidate = !moves && explode == 0.0f && ear[ kRipple ] == 0.0f && latheAmt == 0.0f && splitAmt == 0.0f;
			const bool skip0 = staticCandidate && scratch->shadeOwner == this && scratch->shadeKey == sKey;
			scratch->shadeOwner = staticCandidate ? this : nullptr;
			scratch->shadeKey = sKey;

			const int firstLamp = skip0 ? 1 : 0;
			const int lampCount = lamps > 0.0f ? 2 : 1;
			if( firstLamp < lampCount )
			{
				glBindFramebuffer( GL_FRAMEBUFFER, scratch->shadeFbo );
				if( skip0 )
				{
					glEnable( GL_SCISSOR_TEST );
					glScissor( kShadow, 0, kShadow, kShadow );
					glClearBufferfv( GL_DEPTH, 0, far_ );
					glDisable( GL_SCISSOR_TEST );
				}
				else
				{
					glViewport( 0, 0, 2 * kShadow, kShadow );
					glClearBufferfv( GL_DEPTH, 0, far_ );
				}
				glEnable( GL_POLYGON_OFFSET_FILL );
				glPolygonOffset( 2.0f, 4.0f );
				glBindVertexArray( shadowIndexed ? card->triArray : card->array );
				if( cullClosed )
					glEnable( GL_CULL_FACE );
				const Shader& fastShadow = rigidShadow ? shadowRigid : shadowDeform;
				for( int i = firstLamp; i < lampCount; ++i )
				{
					glViewport( i * kShadow, 0, kShadow, kShadow );
					int mode = -1;//0 = fastShadow (no discard), 1 = spark (alpha test / lathe)
					for( const Model::Batch& b : model.batches )
					{
						if( b.glass )
							continue;
						const bool needAlpha = latheAmt > 0.0f || b.cutoff > 0.0f;
						const int wantMode = needAlpha ? 1 : 0;
						if( wantMode != mode )
						{
							mode = wantMode;
							if( mode == 0 )
							{
								glUseProgram( fastShadow.GetGLID() );
								if( !rigidShadow )
								{
									fastShadow.Set( "Kind", 1 );
									if( moves )
										Texture( fastShadow, "Pose", 4, poseTex );
									else
										fastShadow.Set( "Pose", 4 );
								}
								glUniformMatrix4fv( fastShadow.FindUniform( "Lamplight" ), 1, GL_FALSE, lamplight[ i ] );
							}
							else
							{
								shape( spark, 1 );
								spark.Set( "ColourMap", 0 );
								spark.Set( "Lathe", latheAmt ), spark.Set( "Rings", rings );
								glUniformMatrix4fv( spark.FindUniform( "Lamplight" ), 1, GL_FALSE, lamplight[ i ] );
							}
						}
						if( mode == 1 )
						{
							spark.Set( "Cutoff", b.cutoff );
							spark.Set( "Cover", b.colour[ 3 ], b.colourImage >= 0 ? 1.0f : 0.0f );
							if( b.cutoff > 0.0f && b.colourImage >= 0 )
							{
								glActiveTexture( GL_TEXTURE0 );
								glBindTexture( GL_TEXTURE_2D, card->textures[ b.colourImage ] );
							}
						}
						drawBatch( b, shadowIndexed );
					}
				}
				if( cullClosed )
					glDisable( GL_CULL_FACE );
				glDisable( GL_POLYGON_OFFSET_FILL );
				glPolygonOffset( 0.0f, 0.0f );
			}
		}

		glBindFramebuffer( GL_FRAMEBUFFER, scratch->fbo[ 0 ] );
		const GLenum places[] = { GL_COLOR_ATTACHMENT0, GL_COLOR_ATTACHMENT1 };
		glDrawBuffers( look == kBlueprint ? 2 : 1, places );
		glViewport( 0, 0, width, height );
		glClearBufferfv( GL_COLOR, 0, none );
		if( look == kBlueprint )
			glClearBufferfv( GL_COLOR, 1, none );
		glClearBufferfv( GL_DEPTH, 0, far_ );
		if( look == kHologram )//All its layers shine through each other.
		{
			glDepthMask( GL_FALSE );
			glEnable( GL_BLEND );
			glBlendFunc( GL_ONE, GL_ONE );
		}

		const int skinId = int( ear[ kSkin ] + 0.5f );
		//Two skins draw the music themselves: the lamp and the glow leave every beat to them, or each would light up twice.
		const float swell = ( skinId == 5 || skinId == 9 ) && P( kMusic ) > 0.0f ? calm * ( 1.0f - sound.playing ) : calm;
		bool hasCutoff = false;
		for( const Model::Batch& b : model.batches )
			if( b.cutoff > 0.0f )
				hasCutoff = true;
		const bool opaqueShader = body && look != kWire && look != kGold && look != kPoints && latheAmt == 0.0f && !hasCutoff;
		const Shader& mainProg = opaqueShader ? ( skinId > 0 ? solidSkin : solidFast ) : solid;

		//Depth first, for heavy models: what is hidden is then never lit. A little further away than it is, because another
		//program may round differently and must not hide what is in front.
		if( opaqueShader && rigidGeom && look != kHologram && look != kGlass && size_t( copies ) * Triangles( model ) > 40000 )
		{
			glColorMask( GL_FALSE, GL_FALSE, GL_FALSE, GL_FALSE );
			glEnable( GL_POLYGON_OFFSET_FILL );
			glPolygonOffset( 1.0f, 2.0f );
			glUseProgram( depthRigid.GetGLID() );
			glBindVertexArray( canIndexed ? card->triArray : card->array );
			if( cullClosed )
				glEnable( GL_CULL_FACE );
			for( const Model::Batch& b : model.batches )
			{
				if( b.glass && look == kReal )
					continue;
				drawBatch( b, canIndexed );
			}
			if( cullClosed )
				glDisable( GL_CULL_FACE );
			glDisable( GL_POLYGON_OFFSET_FILL );
			glPolygonOffset( 0.0f, 0.0f );
			glColorMask( GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE );
		}

		shape( mainProg, 0 );
		mainProg.Set( "Image", 0.0f, 0.0f );
		mainProg.Set( "Eye", 0.0f, 0.0f, distance );
		mainProg.Set( "Time", time );
		mainProg.Set( "Lathe", latheAmt ), mainProg.Set( "Rings", rings );
		mainProg.Set( "Distance", distance );
		mainProg.Set( "Whole", whole );
		mainProg.Set( "Dye", ear[ kHue ], ear[ kTint ] );
		mainProg.Set( "Look", look );
		mainProg.Set( "NeedLip", needLip );
		mainProg.Set( "Gel", gelAmt );
		mainProg.Set( "Scan", scanAmt );
		mainProg.Set( "Mirror", mirrorAmt );
		mainProg.Set( "Level", ear[ kLevel ] );
		mainProg.Set( "EnvBias", live ? 1.0f - std::log2( float( width ) / float( scratch->envW ) ) : 0.0f );
		mainProg.Set( "StageMax", stageMax.s, stageMax.t );
		mainProg.Set( "Canvas", float( width ), float( height ) );
		mainProg.Set( "Onto", onto ? 1 : 0 );
		mainProg.Set( "Crack", explode );
		GLfloat wave[ 8 ];
		for( int i = 0; i < 8; ++i )
			wave[ i ] = 1.0f - 0.55f * awake + 1.1f * shine[ i * ( kShine - 1 ) / 7 ];
		glUniform1fv( mainProg.FindUniform( "Shine" ), 8, wave );
		mainProg.Set( "SkinId", skinId );
		mainProg.Set( "SkinTime", float( std::fmod( Drift( 3, 0.24 + 1.2 * drive ), 628.318530717959 ) ) );
		if( skinId > 0 )
			ShowSound( mainProg );
		glUniform3fv( mainProg.FindUniform( "OrbAt" ), kOrbs, orbPlace[ 0 ] );
		glUniform3fv( mainProg.FindUniform( "OrbCol" ), kOrbs, orbColour[ 0 ] );
		mainProg.Set( "Orbs", lamps > 0.0f ? kOrbs : 0 );
		Texture( mainProg, "Shadow", 7, scratch->shade );
		glUniformMatrix4fv( mainProg.FindUniform( "ShadowOf" ), 2, GL_FALSE, lamplight[ 0 ] );
		mainProg.Set( "Cast", shades ? 0.85f : 0.0f, shades && lamps > 0.0f ? 1.0f : 0.0f );
		const float hueVal = ear[ kHue ], tintVal = ear[ kTint ];
		//The brighter the dancing lamps, the darker the studio: at the end only they are left.
		const float studioLight = 1.0f - 0.7f * lamps;
		mainProg.Set( "Lamp", lampAngle, 2.0f * ear[ kBright ] * ( 1.0f + 0.35f * swell ), ear[ kLine ], swell );
		const F3 rawHue = Hue3( hueVal );
		const F3 coolCol = Linear3( rawHue );
		const F3 warmCol = Linear3( Hue3( hueVal + 0.545f ) );
		const F3 dye80 = Dye3( hueVal, 0.8f );
		const F3 stripCol = Mix3( { 0.9f, 1.05f, 1.35f }, { 1.6f * dye80.x, 1.6f * dye80.y, 1.6f * dye80.z }, 0.5f );
		const F3 rimMix = Mix3( { 1.0f, 0.86f, 0.7f }, rawHue, 0.45f );
		const F3 rimTint = { 0.65f * rimMix.x, 0.65f * rimMix.y, 0.65f * rimMix.z };
		const F3 dyeTint = Mix3( { 1.0f, 1.0f, 1.0f }, { 1.8f * coolCol.x, 1.8f * coolCol.y, 1.8f * coolCol.z }, 0.85f );
		const F3 dye75 = Dye3( hueVal, 0.75f );
		const F3 goldBase = Mix3( { 3.2f, 1.45f, 0.28f }, { 3.2f * coolCol.x + 0.1f, 3.2f * coolCol.y + 0.1f, 3.2f * coolCol.z + 0.1f }, tintVal );
		const float goldScale = 0.55f + 1.1f * calm;
		const F3 goldCol = { goldBase.x * goldScale, goldBase.y * goldScale, goldBase.z * goldScale };
		const F3 directTint = Mix3( { 2.1f, 2.0f, 1.9f }, { 0.95f + 0.4f * coolCol.x, 0.95f + 0.4f * coolCol.y, 0.95f + 0.4f * coolCol.z }, gelAmt );
		mainProg.Set( "Studio", studioLight );
		mainProg.Set( "KeyDir", keyDir.x, keyDir.y, keyDir.z );
		mainProg.Set( "SideDir", sideDir.x, sideDir.y, sideDir.z );
		mainProg.Set( "CoolCol", coolCol.x, coolCol.y, coolCol.z );
		mainProg.Set( "WarmCol", warmCol.x, warmCol.y, warmCol.z );
		mainProg.Set( "StripCol", stripCol.x, stripCol.y, stripCol.z );
		mainProg.Set( "RimTint", rimTint.x, rimTint.y, rimTint.z );
		mainProg.Set( "DyeTint", dyeTint.x, dyeTint.y, dyeTint.z );
		mainProg.Set( "Dye75", dye75.x, dye75.y, dye75.z );
		mainProg.Set( "GoldCol", goldCol.x, goldCol.y, goldCol.z );
		mainProg.Set( "DirectTint", directTint.x, directTint.y, directTint.z );

		static const char* maps[] = { "ColourMap", "MetalMap", "BumpMap", "GlowMap" };
		for( int i = 0; i < 4; ++i )
			mainProg.Set( maps[ i ], i );
		if( live )
		{
			Texture( mainProg, "Stage", 5, stageHandle );
			Texture( mainProg, "Env", 6, scratch->envTex );
		}
		const auto paint = [ & ] {
			glBindVertexArray( ( body && solidIndexed ) ? card->triArray : card->array );
			GLuint bound[ 4 ] = { 0, 0, 0, 0 };
			bool alphaCover = false;
			const bool solidCull = cullClosed && opaqueShader && look != kHologram && look != kGlass;
			bool culling = false;
			if( look == kPoints )
			{
				mainProg.Set( "Has", 0.0f, 0.0f, 0.0f, 0.0f );
				mainProg.Set( "Colour", 1.0f, 1.0f, 1.0f, 1.0f );
				glEnable( GL_PROGRAM_POINT_SIZE );
				glDrawArraysInstanced( GL_POINTS, model.dots, copies > 12 ? model.dotCount / 4 : model.dotCount, copies );
			}
			else if( body ) for( const Model::Batch& b : model.batches )
			{
				const int images[] = { b.colourImage, b.metalImage, b.bumpImage, b.glowImage };
				for( int i = 0; i < 4; ++i )
				{
					if( images[ i ] < 0 )
						continue;
					const GLuint texId = card->textures[ images[ i ] ];
					if( bound[ i ] != texId )
					{
						glActiveTexture( GL_TEXTURE0 + i );
						glBindTexture( GL_TEXTURE_2D, texId );
						bound[ i ] = texId;
					}
				}
				mainProg.Set( "Has", b.colourImage >= 0 ? 1.0f : 0.0f, b.metalImage >= 0 ? 1.0f : 0.0f, b.bumpImage >= 0 ? b.bump : 0.0f, b.glowImage >= 0 ? 1.0f : 0.0f );
				mainProg.Set( "Colour", b.colour[ 0 ], b.colour[ 1 ], b.colour[ 2 ], b.colour[ 3 ] );
				mainProg.Set( "Glow", b.glow[ 0 ], b.glow[ 1 ], b.glow[ 2 ] );
				mainProg.Set( "Surface", b.metal, b.rough, b.cutoff, b.shadow );
				mainProg.Set( "Plain", live && b.screen ? ( b.wall ? 3 : 2 ) : b.unlit ? 1 : 0 );
				if( live && b.screen )
				{
					mainProg.Set( "Across", b.across[ 0 ], b.across[ 1 ], b.across[ 2 ], b.across[ 3 ] );
					mainProg.Set( "Up", b.up[ 0 ], b.up[ 1 ], b.up[ 2 ], b.up[ 3 ] );
				}
				mainProg.Set( "Glass", b.glass ? 1 : 0 );
				//Glass and hair: as many of the four samples as the material covers, in any order.
				const bool wantCover = b.glass && look == kReal;
				if( wantCover != alphaCover )
				{
					for( const GLenum how : { GL_SAMPLE_ALPHA_TO_COVERAGE, GL_SAMPLE_ALPHA_TO_ONE } )
						wantCover ? glEnable( how ) : glDisable( how );
					alphaCover = wantCover;
				}
				const bool wantCull = solidCull && !b.glass;
				if( wantCull != culling )
				{
					wantCull ? glEnable( GL_CULL_FACE ) : glDisable( GL_CULL_FACE );
					culling = wantCull;
				}
				drawBatch( b, solidIndexed );
			}
			if( culling )
				glDisable( GL_CULL_FACE );
			if( alphaCover )
			{
				glDisable( GL_SAMPLE_ALPHA_TO_COVERAGE );
				glDisable( GL_SAMPLE_ALPHA_TO_ONE );
			}
		};
		paint();
		//A polished floor under its feet: the model once more, upside down, wherever nothing of the model is in front. Tilt and
		//Roll tip the floor with it, as if the camera moved. From below there is nothing to see in it.
		if( ear[ kFloor ] > 0.0f && look != kBlueprint && look != kStringsOnly && ( copies == 1 || array < kTunnel ) && size_t( copies ) * Triangles( model ) <= kMostDrawn / 2 )
		{
			float to = 1e9f;
			for( int i = 0; i < copies; ++i )
			{
				//Which way is up for this copy, seen from itself.
				const Turned& q = own[ i ];
				const float x = 2.0f * ( q.x * q.y + q.w * q.z ), y = 1.0f - 2.0f * ( q.x * q.x + q.z * q.z ), z = 2.0f * ( q.y * q.z - q.w * q.x );
				const float low = model.Lowest( dance, x, y, z ) - model.core * ( deep - 1.0f ) * std::fabs( z );
				to = std::min( to, place[ i ][ 1 ] + place[ i ][ 3 ] * low );
			}
			ground = !floored || to < ground ? to : ground + ( to - ground ) * 0.06f;
			floored = true;
			const float upX = tipMat[ 3 ], upY = tipMat[ 4 ], upZ = tipMat[ 5 ], high = ground * whole - 0.004f, over = distance * upZ - high;
			if( over > 0.0f )
			{
				mainProg.Set( "Kind", 5 );
				mainProg.Set( "Ground", upX, upY, upZ, high );
				mainProg.Set( "Image", 0.62f * ear[ kFloor ] * std::min( 3.0f * over, 1.0f ), ( 2.6f - 1.6f * ear[ kFloor ] ) );
				mainProg.Set( "Eye", -2.0f * over * upX, -2.0f * over * upY, distance - 2.0f * over * upZ );
				glEnable( GL_CLIP_DISTANCE0 );
				glFrontFace( GL_CW );
				paint();
				glFrontFace( GL_CCW );
				glDisable( GL_CLIP_DISTANCE0 );
			}
		}
		else
			floored = false;
		//Light that is added on top: behind the model it is hidden, and it hides nothing itself.
		if( sparks > 0.0f || strings > 0.0f || lamps > 0.0f )
		{
			glBindVertexArray( card->array );
			glDepthMask( GL_FALSE );
			glEnable( GL_BLEND );
			glBlendFuncSeparate( GL_ONE, GL_ONE, GL_ONE, GL_ONE_MINUS_SRC_ALPHA );
			glEnable( GL_PROGRAM_POINT_SIZE );
			if( sparks > 0.0f || strings > 0.0f )
			{
				shape( spark, strings > 0.0f ? 3 : 2 );
				spark.Set( "ColourMap", 0 );
				spark.Set( "Lathe", latheAmt ), spark.Set( "Rings", rings );
				spark.Set( "Distance", distance );
				spark.Set( "Dye", ear[ kHue ], ear[ kTint ] );
				spark.Set( "CoolCol", coolCol.x, coolCol.y, coolCol.z );
				spark.Set( "WarmCol", warmCol.x, warmCol.y, warmCol.z );
				spark.Set( "DyeTint", dyeTint.x, dyeTint.y, dyeTint.z );
			}
			if( strings > 0.0f && card->stringBuf )
			{
				//Many strings close together are dimmed, or they would flood the picture with white on every beat.
				const float wide = std::max( 1.0f, float( height ) / 1080.0f * ( 0.8f + 1.6f * ear[ kLine ] ) );
				float cover = 0.0f;
				for( int i = 0; i < copies; ++i )
					cover += model.thread * whole * place[ i ][ 3 ] * 0.41f * wide / float( width );
				spark.Set( "Much", strings * std::min( 1.0f, 0.15f / std::max( cover, 0.01f ) ) );
				glLineWidth( wide );
				glDrawElementsInstanced( GL_LINES, GLsizei( model.strings.size() ), GL_UNSIGNED_INT, nullptr, copies );
				glLineWidth( 1.0f );
			}
			if( sparks > 0.0f )
			{
				spark.Set( "Kind", 2 );
				spark.Set( "Much", sparks );
				glDrawArraysInstanced( GL_POINTS, model.dots, copies > 6 ? model.dotCount / 6 : model.dotCount, copies );
			}
			if( lamps > 0.0f )
			{
				glUseProgram( orb.GetGLID() );
				orb.Set( "Kind", 4 );
				orb.Set( "Aspect", aspect );
				orb.Set( "Distance", distance );
				orb.Set( "Whole", whole );
				orb.Set( "Dot", 0.0068f * float( height ) );
				orb.Set( "Move", moveX, moveY );
				glUniform4fv( orb.FindUniform( "Orb" ), kOrbs * kTail, orbs[ 0 ] );
				glUniform3fv( orb.FindUniform( "OrbCol" ), kOrbs, orbColour[ 0 ] );
				glBindVertexArray( scratch->bare );
				glDrawArrays( GL_POINTS, 0, kOrbs * kTail * kFine );
			}
			glDepthMask( GL_TRUE );
			glBlendFunc( GL_ONE, GL_ZERO );
		}
		glDisable( GL_PROGRAM_POINT_SIZE );
		glBindVertexArray( 0 );
		glDisable( GL_BLEND );
		glDisable( GL_DEPTH_TEST );

		//Average the four samples of each pixel.
		glBindFramebuffer( GL_READ_FRAMEBUFFER, scratch->fbo[ 0 ] );
		glBindFramebuffer( GL_DRAW_FRAMEBUFFER, scratch->fbo[ 1 ] );
		for( int i = 0; i < ( look == kBlueprint ? 2 : 1 ); ++i )
		{
			glReadBuffer( places[ i ] );
			glDrawBuffer( places[ i ] );
			glBlitFramebuffer( 0, 0, width, height, 0, 0, width, height, GL_COLOR_BUFFER_BIT, GL_NEAREST );
		}
		if( glInvalidateFramebuffer )
		{
			const GLenum discard[] = { GL_COLOR_ATTACHMENT0, GL_DEPTH_ATTACHMENT, GL_COLOR_ATTACHMENT1 };
			glInvalidateFramebuffer( GL_READ_FRAMEBUFFER, look == kBlueprint ? 3 : 2, discard );
		}
		glReadBuffer( GL_COLOR_ATTACHMENT0 );
		const bool needHalo = look != kBlueprint && ( ear[ kGlow ] > 0.0f || ( onto && !( look >= 2 && look <= 4 ) ) );
		if( needHalo )
		{
			Halo( scratch->near_, scratch->tex[ 0 ], look == kReal || look == kClay || look == kChrome || look == kPearl || look == kGlass ? 2.3f : 0.6f );
			Halo( scratch->wide, scratch->near_.Read(), 0.0f );
		}
		glScissor( scissor[ 0 ], scissor[ 1 ], scissor[ 2 ], scissor[ 3 ] );
		if( hadScissor )
			glEnable( GL_SCISSOR_TEST );
		ToHost();
		Use( finish, width, height, time );
		Texture( finish, "Picture", 0, scratch->tex[ 0 ] );
		Texture( finish, "Shape", 1, scratch->tex[ 1 ] );
		Texture( finish, "Near", 2, scratch->near_.Read() );
		Texture( finish, "Wide", 3, scratch->wide.Read() );
		if( onto )
			Texture( finish, "Stage", 4, stageHandle );
		finish.Set( "Level", ear[ kLevel ] );
		finish.Set( "StageMax", stageMax.s, stageMax.t );
		finish.Set( "Onto", onto ? 1 : 0 );
		finish.Set( "Look", look );
		finish.Set( "Dye", ear[ kHue ], ear[ kTint ] );
		finish.Set( "Line", ear[ kLine ] );
		finish.Set( "Glow", ear[ kGlow ] * ( 1.0f + 0.6f * swell ) );
		Quad();
		for( int unit = TextureUnits() - 1; unit > 3; --unit )
		{
			glActiveTexture( GL_TEXTURE0 + unit );
			glBindTexture( GL_TEXTURE_2D, 0 );
		}
		glBindBufferBase( GL_UNIFORM_BUFFER, kFrameSlot, 0 );
		glBindBuffer( GL_UNIFORM_BUFFER, hostBlock );
	}

private:
	static size_t Triangles( const Model& m )
	{
		return m.batches.empty() ? 0 : size_t( m.batches.back().first + m.batches.back().count ) / 3;
	}

	/// Which of the built-in models is chosen. Below zero: none, but a file, or no model at all.
	int Shelf() const { return int( P( kModel ) + 0.5f ) - kShelf; }
	bool Bare() const { return int( P( kModel ) + 0.5f ) == kNoModel; }

	/// The file of the chosen model. With nothing chosen and no file it is the first one inside, or else one from the folder.
	std::string Wanted() const
	{
		if( Bare() )
			return {};
		if( Shelf() < 0 && ( !name.empty() || !Bundled() ) )
			return FindFile( name, L"models", L".glb" );
		const std::string what = kBuiltIn[ std::max( 0, Shelf() ) ].file;
		if( what[ 0 ] != '=' )
			return "inside:" + what;
		return "made:" + what.substr( 1 ) + ( IsWords( what ) ? "\n" + face + "\n" + said : "" );
	}
	/// Built without the .glb files there are only words and shapes, and those never stand in for a file.
	static bool Bundled() { return kBuiltIn[ 0 ].file && kBuiltIn[ 0 ].file[ 0 ] != '='; }
	static bool IsWords( const std::string& what ) { return what == "=text" || what == "=screen"; }
	/// The model is made of typed words.
	bool Lettered() const { return Shelf() >= 0 && IsWords( kBuiltIn[ Shelf() ].file ); }

	/// The file of this name is another one than the one that was asked for last.
	bool Saved() const
	{
		const std::string path = Wanted();
		return !path.empty() && path + Stamp( path ) != key.second;
	}

	/// A deck names its files long before their clips are started: they are read now, one after the other, in the background.
	void Ahead()
	{
		asked = false;
		early = {};
		wish = std::make_shared< int >();
		aheadPath = Wanted();
		aheadStamp = aheadPath.empty() ? std::string() : Stamp( aheadPath );
		aheadReady = true;
		if( !aheadPath.empty() )
			early = Reader< Model >::Ahead( aheadPath, &LoadCooked, wish );
	}

	/// These belong to the hand, and no scene turns them: how loud, which model, where.
	static bool ByHand( int k )
	{
		return k == kDrive || k == kMusic || k == kListen || k == kFrom || k == kDesktop || k == kScene || k == kNextScene || k == kModel || k == kNextModel || k == kNextBehind || k == kAuto || ( k >= kRandom && k <= kKeepShape )
			   || k == kMoveX || k == kMoveY || k == kDance || k == kPlay || k == kFile || k == kPivot || k == kCamera || k == kFace || k == kSolo || k == kWords || k == kFont || k == kDepth || k == kAsk || k == kGet;
	}

	/// Turns every other knob to where the scene wants it.
	void Play( int number )
	{
		if( number < 1 || number > int( Scenes().size() ) )
			return;
		static const auto& start = *new std::vector< Param >( Knobs() );
		const Scene& scene = Scenes()[ number - 1 ];
		for( int k = 0; k < kKnobs; ++k )
		{
			if( ByHand( k ) )
				continue;
			float to = k == kBehind ? float( BackdropNamed( scene.behind ) ) : start[ k ].value;
			for( const auto& knob : scene.knobs )
				if( knob.first == k )
					to = knob.second;
			if( k == kBehind && to < 0.5f && !kOnto && Bare() )//Without a model there has to be something to see.
				to = P( kBehind ) > 0.5f ? P( kBehind ) : 1.0f;
			Turn( k, to );
		}
	}

	void NextScene()
	{
		const int now = int( P( kScene ) + 0.5f );
		Turn( kScene, float( 1 + ( now > 0 ? now : sceneWas ) % int( Scenes().size() ) ) );
		Play( int( P( kScene ) + 0.5f ) );
	}
	void NextModel()
	{
		//Things from the shelf follow each other as they always did; words and shapes have a round of their own.
		int models = 0, made = 0;
		for( const BuiltIn* b = kBuiltIn; b->file; ++b )
			++( b->file[ 0 ] == '=' ? made : models );
		if( Shelf() >= models && made > 0 )
			Turn( kModel, float( kShelf + models + ( Shelf() - models + 1 ) % made ) );
		else if( models > 0 )//Without a file of the user's own the first one is on screen already.
			Turn( kModel, float( kShelf + ( Bare() ? 0 : Shelf() >= 0 ? Shelf() + 1 : name.empty() ? 1 : 0 ) % models ) );
	}
	void NextShader( bool inPack )
	{
		const auto& all = Backdrops();
		const int now = int( P( kBehind ) + 0.5f );
		int next = 1 + now % int( all.size() );
		if( inPack && now > 0 && std::strcmp( all[ next - 1 ].pack, all[ now - 1 ].pack ) != 0 )//Back to the first one of the pack.
			for( next = now; next > 1 && std::strcmp( all[ next - 2 ].pack, all[ now - 1 ].pack ) == 0; )
				--next;
		Turn( kBehind, float( next ) );
	}

	/// The switch that keeps Random away from this knob, or 0 if Random never turns it.
	static int Keeper( int k )
	{
		switch( k )
		{
		case kModel:
			return kKeepModel;
		case kBehind: case kMirror: case kLevel:
			return kKeepShader;
		case kLook: case kSkin: case kLine: case kScan:
			return kKeepLook;
		case kLight: case kBright: case kGel: case kLamps: case kGlow: case kHue: case kTint: case kInk:
			return kKeepColors;
		default:
			return ByHand( k ) ? 0 : kKeepShape;
		}
	}
	/// Whether Random may turn this knob. A file of the user's own, typed words and an empty stage are there on purpose.
	bool Free( int k ) const
	{
		if( k == kModel && ( Bare() || Lettered() || ( Shelf() < 0 && !name.empty() ) ) )
			return false;
		return Keeper( k ) && P( Keeper( k ) ) < 0.5f;
	}

	/// Random hangs on a beat as easily as any knob: it, too, changes the picture less than three times a second.
	bool Ready()
	{
		if( frames != rolledAt && clock - rolled < 0.36 )
			return false;
		rolled = clock;
		rolledAt = frames;
		return true;
	}

	/// Another model, shader, look, colour and shape, all at once. Not just any number for any knob: most of those would be
	/// a mess, or black. Every knob starts where it starts and is turned within what the scenes have shown to look good.
	void Surprise()
	{
		static const auto& start = *new std::vector< Param >( Knobs() );
		const auto between = [ this ]( float from, float to ) { return std::uniform_real_distribution< float >( from, to )( dice ); };
		const auto chance = [ & ]( float of ) { return between( 0.0f, 1.0f ) < of; };
		const auto one = [ this ]( const std::vector< int >& from ) { return from[ std::uniform_int_distribution< size_t >( 0, from.size() - 1 )( dice ) ]; };
		float to[ kKnobs ];
		for( int k = 0; k < kKnobs; ++k )
			to[ k ] = Free( k ) ? start[ k ].value : P( k );

		if( Free( kModel ) )
		{
			//With nothing chosen the first one is on screen.
			const int now = std::max( 0, Shelf() );
			std::vector< int > models;
			for( int i = 0; kBuiltIn[ i ].file; ++i )
				if( kBuiltIn[ i ].file[ 0 ] != '=' && i != now )
					models.push_back( kShelf + i );
			to[ kModel ] = models.empty() ? P( kModel ) : float( one( models ) );
		}

		//The effect was put on a clip to show that clip: it stays, unless one of the shaders has taken its place already.
		const int behindNow = int( P( kBehind ) + 0.5f );
		if( Free( kBehind ) )
		{
			std::vector< int > shaders;
			for( size_t i = 0; i < Backdrops().size(); ++i )
				if( int( i ) + 1 != behindNow && ( std::strcmp( Backdrops()[ i ].pack, "Countdown" ) != 0 || NewYear().left <= 86400.0 ) )
					shaders.push_back( int( i ) + 1 );
			const bool none = kOnto ? behindNow == 0 : !Bare() && chance( 0.2f );
			to[ kBehind ] = none ? 0.0f : float( one( shaders ) );
		}
		const bool shader = to[ kBehind ] > 0.5f, behind = shader || kOnto;
		if( shader )
		{
			to[ kLevel ] = Free( kLevel ) ? between( 0.6f, 0.9f ) : to[ kLevel ];
			to[ kMirror ] = Free( kMirror ) ? between( 0.6f, 1.0f ) : to[ kMirror ];
		}

		if( Free( kLook ) )
		{
			//In front of a picture only what has a surface can be read. Lines and points want the dark.
			std::vector< int > looks = { kReal, kReal, kChrome, kChrome, kGold, kPearl, kGlass, kGlass, kClay };
			if( !behind )
				looks = { kReal, kReal, kClay, kBlueprint, kHologram, kWire, kGold, kChrome, kPearl, kPoints, kStringsOnly };
			looks.erase( std::remove( looks.begin(), looks.end(), int( P( kLook ) + 0.5f ) ), looks.end() );
			to[ kLook ] = float( one( looks ) );
			const int look = int( to[ kLook ] );
			if( ( look == kReal || look == kClay || look == kChrome || look == kPearl || look == kGlass ) && chance( 0.35f ) )
				to[ kSkin ] = float( std::uniform_int_distribution< int >( 1, int( start[ kSkin ].choices.size() ) - 1 )( dice ) );
			to[ kLine ] = look == kPoints ? between( 0.12f, 0.25f ) : between( 0.2f, 0.5f );
			to[ kScan ] = !behind && chance( 0.15f ) ? between( 0.35f, 0.5f ) : 0.0f;
		}
		const int look = int( to[ kLook ] + 0.5f );

		if( Free( kHue ) )
		{
			to[ kHue ] = between( 0.0f, 1.0f );
			to[ kLight ] = between( 0.25f, 0.45f );
			to[ kGlow ] = between( 0.13f, 0.3f );
			to[ kGel ] = chance( 0.5f ) ? between( 0.3f, 0.9f ) : 0.0f;
			to[ kLamps ] = chance( 0.25f ) ? between( 0.4f, 0.9f ) : 0.0f;
			to[ kTint ] = chance( 0.15f ) ? between( 0.3f, 0.8f ) : 0.0f;
			if( !behind )//Lines and points alone in the dark need more light than a surface.
				to[ kBright ] = look == kReal || look == kClay || look == kGold || look == kChrome || look == kPearl || look == kGlass ? between( 0.36f, 0.48f ) : between( 0.48f, 0.6f );
			if( shader && chance( 0.5f ) )
				to[ kInk ] = between( 0.0f, 1.0f );
		}

		if( Free( kSize ) )
		{
			const auto either = [ & ]( float from, float to ) { const float by = between( from, to ); return chance( 0.5f ) ? 0.5f + by : 0.5f - by; };
			to[ kSize ] = look == kGlass ? between( 0.48f, 0.6f ) : behind ? between( 0.38f, 0.48f ) : between( 0.5f, 0.58f );
			to[ kSpin ] = either( 0.03f, 0.075f );
			for( const Knob k : { kTurn, kTilt, kRoll } )
				if( chance( 0.4f ) )
					to[ k ] = either( 0.015f, 0.045f );
			if( !behind && chance( 0.4f ) )
				to[ kFloor ] = between( 0.5f, 0.8f );
			if( chance( 0.25f ) )
				to[ kSparks ] = between( 0.15f, 0.6f );
			//One thing at a time: a crowd that is also torn and twisted is only noise.
			switch( std::uniform_int_distribution< int >( 0, 9 )( dice ) )
			{
			case 0: case 1: case 2:
				to[ kCopies ] = between( 0.13f, 0.4f );
				to[ kArray ] = float( std::uniform_int_distribution< int >( 0, int( start[ kArray ].choices.size() ) - 1 )( dice ) );
				to[ kSpread ] = between( 0.4f, 0.55f );
				to[ kEcho ] = between( 0.4f, 0.8f );
				to[ kSize ] = std::min( to[ kSize ], 0.46f );
				break;
			case 3: to[ kTwist ] = either( 0.03f, 0.08f ); break;
			case 4: to[ kSplit ] = between( 0.15f, 0.4f ); break;
			case 5: to[ kExplode ] = between( 0.06f, 0.15f ), to[ kShards ] = between( 0.25f, 0.4f ); break;
			case 6: to[ kRipple ] = between( 0.1f, 0.3f ); break;
			default: break;
			}
		}

		std::vector< float > was( kKnobs );
		bool other = false;
		for( int k = 0; k < kKnobs; ++k )
			was[ k ] = P( k ), other = other || ( Free( k ) && to[ k ] != P( k ) );
		if( !other )//Everything is kept.
			return;
		if( trail.size() >= 50 )
			trail.erase( trail.begin() );
		trail.push_back( was );
		PutUp( to );
		//It is no scene any more. Next Scene still goes on from the one that was there.
		const int scene = int( P( kScene ) + 0.5f );
		sceneWas = scene > 0 ? scene : sceneWas;
		Turn( kScene, 0.0f );
	}

	/// What was there before the last Random, with everything a hand had changed in it. What is kept stays.
	void TakeBack()
	{
		if( trail.empty() )
			return;
		const std::vector< float > was = std::move( trail.back() );
		trail.pop_back();
		PutUp( was.data() );
		Turn( kScene, was[ kScene ] );
	}

	void PutUp( const float* to )
	{
		const float model = P( kModel );
		for( int k = 0; k < kKnobs; ++k )
			if( Free( k ) && !( k == kBehind && to[ k ] < 0.5f && !kOnto && Bare() ) )//Without a model there has to be something to see.
				Turn( k, to[ k ] );
		if( P( kModel ) != model )
			Ahead();
	}

	/// The plugin's own hand. It goes on when the music comes back in after a calm, sixteen seconds after the last change at
	/// the earliest. If nothing like that happens, any strong beat will do after half a minute. In silence it waits.
	void Auto()
	{
		const int what = int( P( kAuto ) + 0.5f );
		const float loud = sound.level[ Ears::kEverything ];
		stayed = what == 0 ? 0.0 : stayed + dt;
		const bool hit = loud > 0.75f && lately < loud - 0.3f;
		const bool go = hit && stayed > ( lately < 0.22f ? 16.0 : 30.0 );
		//The camera's Director waits for the same moment, but for the first such hit in two seconds only.
		if( hit && lately < 0.22f && clock - struck > 2.0 )
			dropped = clock;
		if( hit )
			struck = clock;
		lately += ( loud - lately ) * float( 1.0 - std::exp( -dt / 2.0 ) );
		if( !go )
			return;
		stayed = 0.0;
		if( what == 3 )
			NextModel(), Ahead();
		else if( what == 4 )
			NextScene();
		else
		{
			const auto pack = [ this ] { const int now = int( P( kBehind ) + 0.5f ); return std::string( now > 0 ? Backdrops()[ now - 1 ].pack : "" ); };
			const bool waiting = pack() == "Countdown";
			NextShader( what == 1 );
			if( !waiting && pack() == "Countdown" && NewYear().left > 86400.0 )//They come by themselves on the last day of the year only.
				Turn( kBehind, 1.0f );
		}
		ShowKnobs( true );
	}

	/// How far away the eye stands.
	static float Far( float lens ) { return 1.5f + 6.0f * ( 1.0f - lens ) * ( 1.0f - lens ); }

	/// The camera takes its next step. It hears what the model hears, and moves as far as there is room for.
	void Shoot( const Model& model )
	{
		//Without a beat it goes on at its own speed, and in silence it only drifts. Drive can be linked to something else than the sound.
		const Hit& beat = hits[ kDrive ];
		const double alive = beat.began >= 0.0 && clock - beat.began < 4.0 ? 1.0 : P( kMusic ) > 0.0f ? sound.playing : 0.0;
		Camera::Music music;
		music.clock = clock;
		music.rate = feet.Rate( clock, camera.At(), 1.0, 0.2 + 0.8 * alive );
		//The sound is often at its loudest a picture or two after Drive has begun to rise. What lies that close together counts as one hit, in Listen(), too.
		//So after a calm the Director waits that long before an ordinary cut, or it would have cut already when the strong hit shows itself.
		const int wanted = int( P( kCamera ) + 0.5f );
		const double since = clock - beat.began;
		if( since == 0.0 )
			waits = true;
		music.drop = since < 0.05 && clock - dropped < 0.05;
		music.hit = waits && ( since >= 0.035 || wanted != Camera::kDirector || lately >= 0.22f );
		if( music.hit )
			waits = false;

		Camera::Reach reach;
		const double many = std::min( ( Copies() - 1 ) / 12.0, 1.0 );
		reach.turn = 1.0 - 0.25 * many;
		reach.closer = 1.0 - 0.4 * many;
		if( Copies() > 1 && int( ear[ kArray ] + 0.5f ) == kTunnel )//It is long: turned far, its other end would leave the picture.
			reach.turn = reach.tilt = 0.16, reach.closer = 0.5, reach.shift = 0.5;
		else if( model.core > 0.0f )//Words have to be read, and are as wide as the picture already.
			reach.turn = 0.65 * reach.turn, reach.tilt = 0.65, reach.closer = 0.5 * reach.closer, reach.roll = 0.5;
		//Never through the model, and no closer than a Size of .85, unless the owner's own is above that.
		const float large = std::max( rest[ 1 ], 0.02f ), most = std::min( 0.85f / large, 0.62f * Far( ear[ kLens ] ) / ( 2.0f * pose[ 2 ] * large ) );
		reach.closer = std::min( reach.closer, std::max( std::log( double( most ) ) / kClosest, 0.0 ) );
		reach.fastest = std::min( 0.12, pace );
		camera.Step( wanted, dt, music, reach );
		stands += std::min( std::max( ( ear[ kFloor ] > 0.0f ? 1.0 : 0.0 ) - stands, -dt ), dt );
	}

	/// Knobs that would do nothing just now stay out of sight.
	void ShowKnobs( bool tellHost )
	{
		const int look = int( P( kLook ) + 0.5f );
		const bool many = P( kCopies ) > 0.0f, behind = P( kBehind ) > 0.5f, moves = card && !card->model->dances.empty(), bare = Bare();
		for( int k = kLook; k <= kMirror; ++k )
			SetParamVisibility( k, !bare, tellHost );
		SetParamVisibility( kDesktop, desktop::kThere, tellHost );
		SetParamVisibility( kFrom, !desktop::kThere || P( kDesktop ) < 0.5f, tellHost );
		SetParamVisibility( kBack, !trail.empty(), tellHost );
		for( const Knob k : { kKeepModel, kKeepLook, kKeepShape } )
			SetParamVisibility( k, !bare, tellHost );
		SetParamVisibility( kDepth, !bare && card && card->model->core > 0.0f, tellHost );
		for( const Knob k : { kWords, kFont } )
			SetParamVisibility( k, Lettered(), tellHost );
		for( int k = kOwnTurn; k <= kSolo; ++k )
			SetParamVisibility( k, !bare && ( k != kStep || many ), tellHost );
		for( const Knob k : { kArray, kSpread, kEcho } )
			SetParamVisibility( k, many && !bare, tellHost );
		for( const Knob k : { kPlay, kDance } )
			SetParamVisibility( k, moves && !bare, tellHost );
		SetParamVisibility( kGet, newer, tellHost );
		SetParamVisibility( kInk, behind, tellHost );
		for( const Knob k : { kMirror, kLevel } )
			SetParamVisibility( k, ( behind || kOnto ) && !bare, tellHost );
		SetParamVisibility( kLine, look == kBlueprint || look == kWire || look == kPoints || look == kStringsOnly || P( kStrings ) > 0.0f || P( kSparks ) > 0.0f ? !bare : false, tellHost );
		SetParamVisibility( kShards, ( P( kExplode ) > 0.0f || look == kGold ) && !bare, tellHost );
	}

	/// Lets the generator behind the model draw its next picture.
	bool Generate( const Backdrop& b )
	{
		if( back.width != width || back.height != height )
		{
			painted = false;
			if( !back.Create( width, height, GL_RGBA8, GL_LINEAR, GL_CLAMP_TO_EDGE ) )
				return false;
		}
		if( refused == &b )//It cannot start here: trying in every frame would only hold up the show.
			return false;
		refused = nullptr;
		//Each of them stays once it is there: to put one away and to start another would be a dropped frame. What it holds
		//on the card it gives back by itself when it has not been drawn for a while.
		std::unique_ptr< PathPlugin >& generator = generators[ b.kind ];
		const bool made = !generator;
		if( made )
			switch( b.kind )
			{
			case 0: generator = std::make_unique< PathField >(); break;
			case 1: generator = std::make_unique< PathCells >(); break;
			case 2: generator = std::make_unique< PathEscape >(); break;
			case 3: generator = std::make_unique< PathReaction >(); break;
			case 4: generator = std::make_unique< PathSwarm >(); break;
			default: generator = std::make_unique< PathSignal >();
			}
		static const std::vector< Param >* const starts = new std::vector< Param >[ 6 ]{ PathField().Params(), PathCells().Params(), PathEscape().Params(), PathReaction().Params(), PathSwarm().Params(), PathSignal().Params() };
		const std::vector< Param >& start = starts[ b.kind ];
		for( unsigned int i = 0; i < start.size(); ++i )
		{
			float v = i == 0 ? calm : start[ i ].value;
			for( const auto& knob : b.knobs )
				if( start[ i ].name == knob.first )
					v = i == 0 ? calm * knob.second : knob.second;//Drive: how much of the music gets through.
			if( start[ i ].name == "Palette" )//Round and round, but the middle of the knob changes nothing.
			{
				v += ear[ kInk ] - 0.5f;
				v += v < 0.0f ? 1.0f : v > 1.0f ? -1.0f : 0.0f;
			}
			generator->SetFloatParameter( i, v );
		}
		if( made && generator->InitGL( &currentViewport ) != FF_SUCCESS )
		{
			generator.reset();
			refused = &b;
			return false;
		}
		returns = returns || generating != b.kind;
		generating = b.kind;
		if( b.kind == 5 )
		{
			PathSignal& signal = static_cast< PathSignal& >( *generator );
			signal.Share( &sound, P( kMusic ) );
			if( returns && !signal.Comes() )
				return painted;//It would show the shader it had before.
		}
		ProcessOpenGLStruct gl = { 0, nullptr, back.Write() };
		if( generator->DrawHosted( &gl, width, height, hostTime ) != FF_SUCCESS )
			return painted;//Its shaders are not finished: the last picture stays until they are.
		returns = false;
		back.Swap();
		return painted = true;
	}

	/// What is wrong with a file stands beside its name, not only in Resolume's log.
	void Say( const std::string& problem )
	{
		SetParamDisplayName( kFile, problem.empty() || Lettered() ? "File" : "File: " + problem, true );
		SetParamDisplayName( kWords, problem.empty() || !Lettered() ? "Text" : "Text: " + problem, true );
	}

	/// The panel says when there is a newer version. The picture never does. Resolume has room for about fourteen letters.
	void News()
	{
		update::Moment();
		if( heardOf == update::Changes() + 1 )
			return;
		heardOf = update::Changes() + 1;
		const std::string version = update::Newer();
		newer = !version.empty();
		SetParamDisplayName( kAsk, update::On() ? "Check: On" : "Check: Off", true );
		SetParamDisplayName( kGet, newer ? version + " is out" : "Get Update", true );
		SetParamVisibility( kGet, newer, true );
	}

	void Load()
	{
		for( OnCard* const held : { full.get(), crowd.get() } )
			if( held )
				held->Tidy();//Until it has worked. After that, and before it is all there, this costs nothing.
		if( typed != std::chrono::steady_clock::time_point() && std::chrono::steady_clock::now() - typed > std::chrono::milliseconds( 200 ) )
		{
			typed = {};
			if( Lettered() )
				Ahead();
		}
		if( lookAgain > 0.0 && clock > lookAgain )//The drive may be there by now.
		{
			lookAgain = clock + 3.0;
			asked = asked && Wanted().empty();
		}
		if( !asked )
		{
			asked = true;
			lookAgain = 0.0;
			job = {};
			next.reset();
			const std::string path = aheadReady ? aheadPath : Wanted();
			const std::string stamp = aheadReady ? aheadStamp : ( path.empty() ? std::string() : Stamp( path ) );
			aheadReady = false;
			const bool ours = !Bare() && ( Shelf() >= 0 || ( name.empty() && Bundled() ) );
			const BuiltIn& shelf = kBuiltIn[ ours ? std::max( 0, Shelf() ) : 0 ];
			//A file from a folder of one's own is seen a little from above: most things look best that way.
			coming[ 0 ] = ours ? shelf.tilt : name.find_first_of( "/\\" ) != std::string::npos ? 0.05f : 0.0f;
			coming[ 1 ] = ours ? shelf.turn : 0.0f;
			coming[ 2 ] = ours ? shelf.larger : 1.0f;
			comingPicture = ours ? BackdropNamed( shelf.picture ) : 0;
			Say( "" );
			if( Bare() )
			{
				card.reset();
				full.reset();
				LeaveCrowd();
				ShowKnobs( true );
				return;
			}
			if( path.empty() && !name.empty() )
			{
				Say( "not found" );
				lookAgain = clock + 3.0;
				FFGLLog::LogToHost( ( "3Dster: there is no " + name + ", neither there nor in the models folder beside the plugin" ).c_str() );
				return;
			}
			//The same name can be a new file: saving a model again and picking it again shows the new one.
			key = { wglGetCurrentContext(), path + stamp };
			comingPath = path;
			{
				std::lock_guard< std::mutex > hold( cardLock );
				const auto there = cards.find( key );
				next = there == cards.end() ? nullptr : there->second.lock();
			}
			if( !next )//It looks at the file, which may take a while: the other clips do not wait for it.
				job = Reader< Model >::Read( path, &LoadCooked );
			early = {};
			wish.reset();
		}
		if( job.valid() && job.wait_for( std::chrono::seconds( 0 ) ) == std::future_status::ready )
		{
			const std::shared_ptr< Model > model = job.get();
			job = {};
			if( !model->error.empty() || !model->warning.empty() )
				FFGLLog::LogToHost( ( "3Dster: " + ( Lettered() ? "the text" : name ) + ( model->error.empty() ? ": " + model->warning : " " + model->error ) ).c_str() );
			Say( model->error );
			if( !model->error.empty() )
			{
				key.second.clear();//Picking the same file again reads it again: what was missing may be there now.
				return;//The last model stays.
			}
			std::lock_guard< std::mutex > hold( cardLock );
			for( auto old = cards.begin(); old != cards.end(); )//Every word that was typed had a name of its own.
				old = old->second.expired() ? cards.erase( old ) : std::next( old );
			next = cards[ key ].lock();
			if( !next )
				cards[ key ] = next = std::make_shared< OnCard >( model );
		}
		if( !next )
			return;
		if( Sent( *next ) )
		{
			card = full = next;
			LeaveCrowd();
			crowdName = ForCrowd( comingPath );
			crowdKey = crowdName + Stamp( crowdName );
			std::copy( coming, coming + 3, pose );
			picture = comingPicture;
			next.reset();
			card->Tidy();
			ShowKnobs( true );
			arrival = 1.0f;//A new model comes in pieces and puts itself together.
		}
	}

	/// Sends another piece to the card, as much as this frame has room for. True when all of it is there.
	bool Sent( OnCard& to )
	{
		if( to.Ready() )
			return true;
		size_t* budget = nullptr;
		{
			std::lock_guard< std::mutex > hold( gateLock );
			budget = &uploadGates[ wglGetCurrentContext() ].ForFrame( hostTime );
		}
		if( *budget > 0 )
		{
			const Unpack guard;
			to.Send( *budget );
		}
		return to.Ready();
	}

	/// Many copies of a big model are more than a card can draw in time, and each of them is small on the screen: a lighter
	/// version of the same file stands in for it. Until that is there, or when there is none, fewer copies are shown.
	void Crowd()
	{
		if( !full )
			return;
		const bool many = Triangles( *full->model ) * size_t( Copies() ) > kMostDrawn;
		//A lighter one that is not wanted any more is let go before it is done. A short while is waited: Copies may hang on a
		//beat and come straight back.
		if( many )
			crowded = clock;
		else if( clock - crowded > 2.0 )
			crowdNext.reset(), crowdJob = {};
		if( many && !crowd && !crowdNext && !crowdName.empty() )
		{
			const std::pair< HGLRC, std::string > its = { wglGetCurrentContext(), crowdKey };
			if( !crowdJob.valid() )
			{
				{
					std::lock_guard< std::mutex > hold( cardLock );
					const auto there = cards.find( its );
					crowdNext = there == cards.end() ? nullptr : there->second.lock();
				}
				if( !crowdNext )
					crowdJob = Reader< Model >::Read( crowdName, &LoadCooked );
			}
			else if( crowdJob.wait_for( std::chrono::seconds( 0 ) ) == std::future_status::ready )
			{
				const std::shared_ptr< Model > model = crowdJob.get();
				crowdJob = {};
				std::lock_guard< std::mutex > hold( cardLock );
				if( !model->error.empty() )
					crowdName.clear();//Not again.
				else if( !( crowdNext = cards[ its ].lock() ) )
					cards[ its ] = crowdNext = std::make_shared< OnCard >( model );
			}
		}
		if( crowdNext && Sent( *crowdNext ) )
		{
			crowd = std::move( crowdNext );
			crowdNext.reset();
			crowd->Tidy();
		}
		card = many && crowd ? crowd : full;
	}

	void LeaveCrowd()
	{
		crowd.reset();
		crowdNext.reset();
		crowdJob = {};
	}

	/// The knobs that a beat may move follow it quickly up and slowly down, and the plugin remembers the last two seconds.
	void Listen()
	{
		const float kMovement = 1.2f;
		const double release = 0.02 + 0.9 * P( kSmooth ) * P( kSmooth );
		//The music pushes Drive by itself, from wherever the hand or a link has put it.
		const int steps = StepsAt60();
		if( P( kDesktop ) < 0.5f || !desktop::Hear( notes ) )
		{
			const auto& bins = FindParamInfo( kFrom )->elements;
			notes.resize( bins.size() );
			std::transform( bins.begin(), bins.end(), notes.begin(), []( const auto& bin ) { return bin.value; } );
		}
		sound.Hear( notes, dt, steps );
		const float push = P( kMusic ) * sound.level[ int( P( kListen ) + 0.5f ) ];
		//Light glides: it may cross its whole range twice a second and no faster.
		const float step = float( 2.0 * dt );
		const auto slowly = [ & ]( float now, float to ) { return heard ? now + std::min( std::max( to - now, -step ), step ) : to; };
		for( int k = 0; k < kKnobs; ++k )
		{
			//Every hit gets its full strength, but a knob's next one can only begin a third of a second after its last. The
			//knobs that throw the model about also share one beat: what rises together counts once, and a second has room for
			//three such hits. So whatever is linked to these knobs, nothing jumps or flashes more than three times a second.
			float to = k == kDrive ? std::max( P( k ), push ) : P( k );
			if( !Params()[ k ].choices.empty() || Params()[ k ].isButton || !heard )
			{
				raw[ k ] = hits[ k ].turn = to;
				continue;
			}
			Hit& hit = hits[ k ];
			hit.turn = hit.on ? std::max( hit.turn, to ) : std::min( hit.turn, to );
			if( hit.on && to < hit.turn - 0.08f )
				hit = { false, to, hit.began };
			else if( !hit.on && to > hit.turn + 0.08f )
			{
				const bool thrown = k == kDrive || k == kSize || k == kExplode || k == kSplit || k == kTwist || k == kRipple || k == kHole || ( k >= kTurn && k <= kLens ) || ( k >= kOwnTurn && k <= kOwnRoll ) || k == kStep || k == kOrbit || k == kDepth;
				const bool joins = !thrown || clock - beats[ 0 ] < 0.05;
				if( clock - hit.began < 0.36 || ( !joins && clock - beats[ 2 ] < 1.02 ) )
					to = std::min( to, raw[ k ] );
				else
				{
					hit = { true, to, clock };
					if( !joins )
					{
						beats[ 2 ] = beats[ 1 ];
						beats[ 1 ] = beats[ 0 ];
						beats[ 0 ] = clock;
					}
				}
			}
			switch( k )
			{
			case kDrive: case kSize: case kExplode: case kSplit: case kTwist: case kRipple: case kHole://What the music throws falls back softly.
				raw[ k ] += ( to - raw[ k ] ) * float( 1.0 - std::exp( -dt / ( to > raw[ k ] ? 0.012 : release ) ) );
				break;
			case kBright: case kGlow: case kLamps: case kLevel: case kStrings: case kDepth:
				raw[ k ] = slowly( raw[ k ], to );
				break;
			case kStep://The last copy turns as many times further as there are copies: once a second is its limit.
			{
				const float most = heard ? float( dt ) * 2.0f / float( std::max( 1, CopiesAt( raw[ kCopies ] ) - 1 ) ) : 1.0f;
				raw[ k ] += std::min( std::max( to - raw[ k ], -most ), most );
				break;
			}
			default:
				raw[ k ] = to;
			}
		}
		if( hits[ kDrive ].on && hits[ kDrive ].began == clock )
			feet.Hit( clock );
		//The knobs that throw the model about share one amount of movement: a few of them hit fully, and with everything
		//linked each gives a little less. Growing and flying apart at once sweeps pieces twice over the same place: then the
		//jump in size is half as big, and gone when Drive pushes too. `rest` is where a knob was before the hit; one that was
		//turned by hand and left there soon counts as resting.
		const struct { int k; float weight; } share[ kThrown ] = { { kDrive, 0.5f }, { kSize, 1.5f }, { kExplode, 1.0f }, { kSplit, 0.8f }, { kTwist, 0.8f }, { kRipple, 0.6f }, { kHole, 1.0f } };
		float jump[ kThrown ], all = 0.0f;
		for( int i = 0; i < kThrown; ++i )
		{
			const float now = raw[ share[ i ].k ];
			rest[ i ] = heard ? std::min( now, now + ( rest[ i ] - now ) * float( std::exp( -dt / 2.5 ) ) ) : now;
			jump[ i ] = now - rest[ i ];
		}
		const auto up = [ & ]( int i ) { return std::max( jump[ i ], 0.0f ); };
		//Many small copies cross the same places as well when the whole crowd grows while each of them jumps.
		const float crowded = std::min( ( Copies() - 1 ) / 6.0f, 1.0f );
		jump[ 1 ] -= up( 1 ) * std::min( 1.0f, 2.0f * up( 2 ) + up( 3 ) ) * ( 0.5f + 0.5f * up( 0 ) );
		jump[ 1 ] -= up( 1 ) * crowded * ( int( P( kArray ) + 0.5f ) == kTunnel ? 1.0f : 0.6f + 0.4f * up( 0 ) );
		for( int i = 0; i < kThrown; ++i )
			all += share[ i ].weight * up( i );
		std::copy( raw, raw + kKnobs, ear );
		for( int i = 0; i < kThrown; ++i )
			ear[ share[ i ].k ] = rest[ i ] + ( jump[ i ] > 0.0f ? jump[ i ] * std::min( 1.0f, kMovement / std::max( all, kMovement ) ) : jump[ i ] );
		calm = slowly( calm, ear[ kDrive ] );
		room = slowly( room, ear[ kExplode ] );
		if( !heard )
		{
			std::fill( memory, memory + kMemory, ear[ kDrive ] );
			std::fill( shine, shine + kShine, calm );
		}
		awake = std::max( calm, awake - float( 0.25 * dt ) );
		const auto glide = [ & ]( float now, Knob k ) { const float to = ear[ k ] > 0.5f ? 1.0f : 0.0f, by = float( dt / 0.3 ); return heard ? now + std::min( std::max( to - now, -by ), by ) : to; };
		facing = glide( facing, kFace );
		solo = glide( solo, kSolo );
		feetDown = glide( feetDown, kPivot );
		heard = true;
		for( int i = steps; i > 0; --i )
		{
			std::copy_backward( memory, memory + kMemory - 1, memory + kMemory );
			memory[ 0 ] = ear[ kDrive ];
			std::copy_backward( shine, shine + kShine - 1, shine + kShine );
			shine[ 0 ] = calm;
		}
	}

	/// How many the knob asks for.
	int Copies() const
	{
		return CopiesAt( ear[ kCopies ] );
	}
	static int CopiesAt( float knob ) { return std::min( 1 + int( std::lround( ( kMostCopies - 1 ) * std::pow( knob, 1.6f ) ) ), kMostCopies ); }

	/// Puts the copies in their places. Each fits the picture at Spread 0.5; above it they leave its edges.
	int Arrange( float spin, int most, float size )
	{
		const float spread = ear[ kSpread ], aspect = float( width ) / float( height ), turn = spin + ( ear[ kTurn ] - 0.5f + pose[ 1 ] ) * 2.0f * kPi;
		const int n = std::min( Copies(), most );
		const int how = int( ear[ kArray ] + 0.5f );
		const float open = 0.55f + 0.9f * spread;
		float own[ kMostCopies ][ 2 ] = { { turn, 0 } };
		Put( place[ 0 ], 0, 0, 0, 1 );
		std::fill( lift, lift + 4, 0.0f );
		if( n > 1 && how == kRing )
		{
			//More than a dozen would be a string of beads: they become a carousel with floors that turn against each other.
			const int floors = n <= 12 ? 1 : n <= 26 ? 2 : 3, most = ( n + floors - 1 ) / floors;
			const float size = std::min( floors > 1 ? 0.8f / floors : 0.62f, 1.05f * std::sin( kPi / most ) ), r = 1.32f * open;
			for( int i = 0; i < n; ++i )
			{
				const int level = i % floors, here = ( n - level + floors - 1 ) / floors;
				const float a = 2 * kPi * ( i / floors + 0.5f * ( level % 2 ) ) / here + ( level % 2 ? -0.35f : 0.35f ) * turn;
				Put( place[ i ], std::sin( a ) * r, ( ( floors - 1 ) * 0.5f - level ) * 2.0f * size * open, std::cos( a ) * r, size );
				own[ i ][ 0 ] = a + ( level % 2 ? 1.35f : 0.65f ) * turn;
				own[ i ][ 1 ] = float( i ) / n;
			}
			lift[ 3 ] = 0.10f;
		}
		else if( n > 1 && how == kRow )
		{
			//A long row stands like a choir, one rank above and behind the other.
			const int ranks = n <= 9 ? 1 : ( n + 8 ) / 9, most = ( n + ranks - 1 ) / ranks;
			const float gap = 2.1f * aspect / most * open, size = std::min( 0.9f, 1.05f * aspect / most );
			for( int i = 0; i < n; ++i )
			{
				const int rank = i / most, here = std::min( most, n - rank * most );
				const float a = i % most - ( here - 1 ) * 0.5f, up = rank - ( ranks - 1 ) * 0.5f;
				Put( place[ i ], a * gap, up * 1.5f / ranks * open, ranks > 1 ? -0.7f * rank : 0.0f, size );
				own[ i ][ 0 ] = turn;
				own[ i ][ 1 ] = std::fabs( a ) / ( most * 0.5f );
			}
			lift[ 1 ] = 0.18f;
		}
		else if( n > 1 && how == kGrid )
		{
			const int columns = std::max( 1, std::min( n, int( std::ceil( std::sqrt( n * aspect ) - 0.3f ) ) ) ), rows = ( n + columns - 1 ) / columns;
			const float cell = std::min( 2.15f / rows, 2.15f * aspect / columns );
			for( int i = 0; i < n; ++i )
			{
				const int row = i / columns, inRow = std::min( columns, n - row * columns );
				const float cx = ( i % columns - ( inRow - 1 ) * 0.5f ) * cell * open, cy = ( ( rows - 1 ) * 0.5f - row ) * cell * open;
				Put( place[ i ], cx, cy, 0, cell * 0.48f );
				own[ i ][ 0 ] = turn;
				own[ i ][ 1 ] = std::min( 1.0f, std::sqrt( cx * cx + cy * cy ) / ( aspect * 1.2f ) );
			}
			lift[ 2 ] = 0.35f;
		}
		else if( n > 1 && how == kTunnel )
		{
			const float flow = turn / ( 2 * kPi );
			for( int i = 0; i < n; ++i )
			{
				float z = float( i ) / n + flow;
				z -= std::floor( z );//0 = far away, 1 = past the lens.
				const float a = 2.399963f * i, r = 0.45f + 0.9f * spread;
				Put( place[ i ], std::cos( a ) * r * 1.35f, std::sin( a ) * r, -11.0f + 17.0f * z, 0.5f * std::min( 1.0f, 6.0f * z ) );
				own[ i ][ 0 ] = a + 3.0f * turn;
				own[ i ][ 1 ] = 1.0f - z;
			}
			lift[ 3 ] = 0.05f;
		}
		else if( n > 1 )
		{
			const float size = 1.3f / std::sqrt( float( n ) ), r = 1.25f * open;
			for( int i = 0; i < n; ++i )
			{
				const float y = 1.0f - 2.0f * ( i + 0.5f ) / n, q = std::sqrt( 1.0f - y * y ), a = 2.399963f * i + 0.5f * turn;
				Put( place[ i ], std::cos( a ) * q * r * 1.3f, y * r * 0.8f, std::sin( a ) * q * r, size * ( 0.7f + 0.6f * float( i * 7 % 10 ) / 9.0f ) );
				own[ i ][ 0 ] = a + turn;
				own[ i ][ 1 ] = float( i * 13 % n ) / n;
			}
			lift[ 3 ] = 0.16f;
		}
		const float echo = ear[ kEcho ], echoStep = 0.05f / std::max( echo, 0.05f );
		auto pastAt = [ & ]( float age ) {
			const float p = std::min( std::max( 0.0f, age * echo * 126.0f ), 127.0f );//This way round it is 0 for what is no number.
			const int idx = int( p );
			const float frac = p - float( idx );
			return memory[ idx ] + ( memory[ std::min( idx + 1, 127 ) ] - memory[ idx ] ) * frac;
		};
		//The bright cells of the Spectrogram cross many places when a model that fills the picture grows: there it grows less.
		const float poise = int( ear[ kSkin ] + 0.5f ) == 9 ? 1.0f - 0.7f * std::min( std::max( ( size - 0.6f ) / 0.3f, 0.0f ), 1.0f ) : 1.0f;
		for( int i = 0; i < n; ++i )
		{
			const float hit = pastAt( own[ i ][ 1 ] );
			const float quick = hit - pastAt( own[ i ][ 1 ] + echoStep );
			inst[ i ][ 0 ] = std::cos( own[ i ][ 0 ] );
			inst[ i ][ 1 ] = std::sin( own[ i ][ 0 ] );
			inst[ i ][ 2 ] = hit * poise;
			inst[ i ][ 3 ] = quick * poise;
			late[ i ] = own[ i ][ 1 ];
		}
		return n;
	}

	/// Three lamps circle the model on tilted rounds and hurry with the music. The second and third hear it a little later.
	void Dance( float much, float size, float drive )
	{
		const double rate = 0.55 + 2.4 * drive, way = Drift( 2, rate );
		const float hues[ kOrbs ] = { 0.0f, 0.545f, 0.28f }, r = 0.95f * std::max( size, 0.35f );
		for( int i = 0; i < kOrbs; ++i )
		{
			//One after the other they answer the beat.
			float& beat = flare[ i ];
			beat += std::min( std::max( memory[ std::min( kMemory - 1, 7 * i ) ] - beat, float( -2.0 * dt ) ), float( 2.0 * dt ) );
			const float bright = much * ( 0.55f + 0.9f * beat );
			const F3 colour = Linear3( Hue3( ear[ kHue ] + hues[ i ] ) );
			const float power = 3.6f * bright * size * size * ( i == 0 ? 1.0f : i == 1 ? 0.62f : 0.38f );//One leads: three alike would wash everything in one colour.
			Put3( orbColour[ i ], ( colour.x + 0.07f ) * power, ( colour.y + 0.07f ) * power, ( colour.z + 0.07f ) * power );
			for( int k = 0; k < kTail; ++k )
			{
				//Whole turns of all three rates come together: what grows for hours is taken modulo that.
				const double a = std::fmod( way - k * 0.030 * ( 1.0 + 0.4 * rate ), 200.0 * kPi ) * ( i == 1 ? -1.0 : 1.0 );
				const float round = float( a * ( 1.0 + 0.11 * i ) + 2.0943951 * i ), sway = float( a * 0.37 + 1.7 * i );
				const float x = std::cos( round ), z = std::sin( round ), y = 0.62f * std::sin( float( a * 0.71 ) + 2.1f * i );
				const float lean = 0.5f * std::sin( sway );
				Put( orbs[ i * kTail + k ], r * ( x * std::cos( lean ) - y * std::sin( lean ) ), r * ( y * std::cos( lean ) + x * std::sin( lean ) ), r * z, bright );
			}
			Put3( orbPlace[ i ], orbs[ i * kTail ][ 0 ], orbs[ i * kTail ][ 1 ], orbs[ i * kTail ][ 2 ] );
		}
	}

	/// What a lamp sees, as a matrix. near 0: it stands infinitely far away in that direction. 1: it stands there.
	static void Lamplight( GLfloat* to, F3 from, float nearBy, float room )
	{
		room = std::max( room, 1e-4f );
		const float far_ = std::sqrt( from.x * from.x + from.y * from.y + from.z * from.z );
		const F3 back = Norm3( from ), up = std::fabs( back.y ) > 0.95f ? F3{ 1, 0, 0 } : F3{ 0, 1, 0 };
		const F3 right = Norm3( { up.y * back.z - up.z * back.y, up.z * back.x - up.x * back.z, up.x * back.y - up.y * back.x } );
		const F3 top = { back.y * right.z - back.z * right.y, back.z * right.x - back.x * right.z, back.x * right.y - back.y * right.x };
		const F3 rows[] = { right, top };
		if( nearBy == 0.0f )
		{
			for( int c = 0; c < 2; ++c )
				to[ c ] = ( &rows[ c ].x )[ 0 ] / room, to[ 4 + c ] = ( &rows[ c ].x )[ 1 ] / room, to[ 8 + c ] = ( &rows[ c ].x )[ 2 ] / room, to[ 12 + c ] = 0;
			to[ 2 ] = -back.x / room, to[ 6 ] = -back.y / room, to[ 10 ] = -back.z / room, to[ 14 ] = 0;
			to[ 3 ] = to[ 7 ] = to[ 11 ] = 0, to[ 15 ] = 1;
			return;
		}
		//So wide that a ball of this size just fits; a lamp inside it sees what lies ahead.
		const float d = std::max( far_, 0.05f ), n = std::max( d - room, 0.12f * d ), f = d + room, wide = 1.0f / std::tan( std::min( 1.15f, std::asin( std::min( room / d, 0.95f ) ) ) );
		const float a = ( f + n ) / ( f - n ), b = -2.0f * f * n / ( f - n );
		for( int c = 0; c < 2; ++c )
			to[ c ] = wide * ( &rows[ c ].x )[ 0 ], to[ 4 + c ] = wide * ( &rows[ c ].x )[ 1 ], to[ 8 + c ] = wide * ( &rows[ c ].x )[ 2 ], to[ 12 + c ] = 0;
		//How far ahead of the lamp: d - back.p
		to[ 3 ] = -back.x, to[ 7 ] = -back.y, to[ 11 ] = -back.z, to[ 15 ] = d;
		to[ 2 ] = -a * back.x, to[ 6 ] = -a * back.y, to[ 10 ] = -a * back.z, to[ 14 ] = a * d + b;
	}
	static void Put3( GLfloat* p, float x, float y, float z ) { p[ 0 ] = x, p[ 1 ] = y, p[ 2 ] = z; }
	static void Put( GLfloat* p, float x, float y, float z, float w ) { p[ 0 ] = x, p[ 1 ] = y, p[ 2 ] = z, p[ 3 ] = w; }

	/// A quarter of the size, blurred across and down.
	void Halo( Loop& to, GLuint from, float floor )
	{
		for( int pass = 0; pass < 3; ++pass )
		{
			Into( to );
			Use( bloom, to.width, to.height, 0.0f );
			Texture( bloom, "Picture", 0, pass ? to.Read() : from );
			bloom.Set( "Step", pass == 1 ? 1.0f / float( to.width ) : 0.0f, pass == 2 ? 1.0f / float( to.height ) : 0.0f );
			bloom.Set( "Floor", pass ? 0.0f : floor );
			Quad();
			to.Swap();
		}
	}

	Ears sound;
	Steps feet;
	Camera camera;
	double pace = 0.12;                 ///< The fastest the camera may turn, in turns a second: half of what everything together may.
	double stands = 0.0;                ///< 1 = there is a floor under the scene, and the camera stays above it.
	double struck = -9.0, dropped = -9.0;///< The last strong hit, and the last one after a calm.
	bool waits = false;                 ///< A hit the camera has not been told of yet.
	double danced = 0.0;                ///< Where the dance stands, in seconds.
	int danceNow = 0;
	float moved = 1.0f;                 ///< From the last dance to this one, 0 to 1.
	std::shared_ptr< const Model > dancer;
	std::vector< M4 > shown, posed;     ///< The joints of the last frame, and those the last dance left behind.
	std::vector< float > notes;///< The spectrum of this frame.
	std::string said = kFirstWords, face;///< The words, and the name of a font on this computer.
	std::chrono::steady_clock::time_point typed{};///< When the words were changed last. 0 = they are on their way already.
	float facing = 0.0f, solo = 0.0f;   ///< How far Face Camera and Solo have come: they glide.
	float feetDown = 0.0f;              ///< 1 = every copy turns about its feet.
	int star = -1;                      ///< The copy that comes forward.
	std::string name, aheadPath, aheadStamp;
	bool asked = false, heard = false, shaped = false, aheadReady = false, warm = false;
	bool painted = false;               ///< back holds a picture.
	float rings = 6.0f, ringless = 1.0f;///< How many rings the Lathe shows now, and for how long there were none.
	bool ringsSeen = false;
	std::chrono::steady_clock::time_point named{};///< When the host last sent the file's name.
	std::pair< HGLRC, std::string > key;
	std::shared_future< std::shared_ptr< Model > > job;
	std::unique_ptr< PathPlugin > generators[ 6 ];///< Of what stands behind, by kind.
	int picture = 0, comingPicture = 0;  ///< What the model's screens show with nothing behind it: a place in the menu.
	int generating = -1;                 ///< Which generator it is.
	const Backdrop* refused = nullptr;   ///< The last shader that could not start.
	bool returns = false;                ///< It has not drawn anything since it was chosen.
	Loop back;
	Reader< Model >::Job early;///< The same file, read before the clip was started, as long as `wish` lives.
	std::shared_ptr< int > wish;
	std::shared_ptr< OnCard > card, next;///< The model on screen, and the one on its way.
	std::shared_ptr< OnCard > full, crowd, crowdNext;///< What card can be: the whole model, or the lighter one for many copies.
	std::shared_future< std::shared_ptr< Model > > crowdJob;
	double crowded = 0.0;///< When the lighter one was wanted last.
	std::string comingPath, crowdName, crowdKey;
	double lookAgain = 0.0;              ///< When to look for a missing file once more. 0 = nothing is missing.
	float pose[ 3 ] = { 0, 0, 1 }, coming[ 3 ] = { 0, 0, 1 };///< Tilt, turn and size that suit them, for the built-in ones.
	unsigned int heardOf = 0;         ///< The news the panel shows, and one more.
	bool newer = false;
	float raw[ kKnobs ] = {};         ///< Every knob, following the hand and the music.
	float ear[ kKnobs ] = {}, memory[ kMemory ] = {}, arrival = 0.0f;
	struct Hit
	{
		bool on = false;
		float turn = 0.0f;///< The highest since it went up, or the lowest since it came down.
		double began = -1.0;
	} hits[ kKnobs ];
	std::mt19937 dice{ std::random_device{}() };///< Of Random alone: every clip and every evening is another one.
	std::vector< std::vector< float > > trail; ///< All knobs as they were before each Random, the newest last.
	double rolled = -9.0;      ///< When Random last changed something, and in which frame.
	unsigned int rolledAt = 0;
	int sceneWas = 0;          ///< The scene that Random took down: Next Scene goes on from there.
	double stayed = 0.0;       ///< Seconds since Auto, or a hand, last went on.
	float lately = 1.0f;       ///< How loud the last two seconds were, 0 to 1.
	double beats[ 3 ] = { -9, -9, -9 };///< When the last three hits began, the newest first.
	static const int kThrown = 7;
	float rest[ kThrown ] = {};       ///< Where the knobs were before the last hit.
	static const int kShine = 36;
	float shine[ kShine ] = {}, awake = 0.0f;///< The light of the last .6 seconds, and the most there was lately.
	float ground = 0.0f;///< How low the model reaches: followed at once downwards, slowly upwards.
	bool floored = false;
	float calm = 0.0f, room = 0.0f, flare[ kOrbs ] = {};///< Light: it follows more slowly than motion.
	GLfloat place[ kMostCopies ][ 4 ] = {}, inst[ kMostCopies ][ 4 ] = {}, late[ kMostCopies ] = {}, lift[ 4 ] = {};///< The copies.
	GLfloat orbs[ kOrbs * kTail ][ 4 ] = {}, orbPlace[ kOrbs ][ 3 ] = {}, orbColour[ kOrbs ][ 3 ] = {};             ///< The dancing lamps.
	std::shared_ptr< Scratch > scratch;
	GLuint poseTex = 0, soundTex = 0;
	GLsizei poseHeight = 0;
	Shader solid, solidFast, solidSkin, spark, orb, finish, bloom, showHost, envCopy, shadowRigid, shadowDeform, depthRigid;
};

/// The picture in Resolume's list. Without one Resolume takes its own, and that is empty: the model is still on its way then.
//Made once and never taken apart: the SDK keeps pointing at it, and may be asked for it while Resolume ends.
struct Thumbnail
{
	std::unique_ptr< CFFGLThumbnailInfo > info;
	Thumbnail()
	{
#ifdef _WIN32
		HMODULE self = nullptr;
		GetModuleHandleExW( GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, reinterpret_cast< LPCWSTR >( &Knobs ), &self );
		const HRSRC found = FindResourceW( self, L"THUMBNAIL", L"#10" );//10: plain data
		if( const HGLOBAL held = found && SizeofResource( self, found ) == 160 * 120 * 4 ? LoadResource( self, found ) : nullptr )
			info = std::make_unique< CFFGLThumbnailInfo >( 160, 120, static_cast< const CFFGLColor* >( LockResource( held ) ) );
#else
		const std::vector< char > dots = ReadFileBytes( InBundle( "thumbnail" ) );
		std::vector< CFFGLColor > colours( 160 * 120 );
		if( dots.size() == colours.size() * sizeof( CFFGLColor ) )
		{
			std::memcpy( static_cast< void* >( colours.data() ), dots.data(), dots.size() );
			info = std::make_unique< CFFGLThumbnailInfo >( 160, 120, std::move( colours ) );
		}
#endif
	}
};
const Thumbnail& thumbnail = *new Thumbnail;

#undef PATH_ABOUT
#define PATH_ABOUT "3Dster " PATH_VERSION ". Free, MIT licence"
#ifdef PATH_MODEL_EFFECT
PATH_PLUGIN( PathModel, "3DSF", "3Dster FX", FF_EFFECT, "Puts a 3D model in front of the clip. The clip shines on it, and plays on any part whose material is called screen" )
#else
PATH_PLUGIN( PathModel, "3DST", "3Dster", FF_SOURCE, "A 3D model that spins, dances and comes apart with the music" )
#endif
