#pragma once
#include <array>
#include <string>
#include <vector>

/// Flat outlines, from an .svg file or from typed words, become solid bodies with a round edge.
using Flat2 = std::array< double, 2 >;
struct Flat
{
	std::vector< std::vector< Flat2 > > loops;///< Closed, y upwards.
	bool evenOdd = false;
	float colour[ 3 ] = { 0.8f, 0.8f, 0.8f };///< As written in the file, not yet as light.
	std::string name;
};
struct Drawing
{
	std::vector< Flat > flats;
	double letter = 0.0;///< The height of a line of words. 0 = as small as the drawing is.
};

/// Things that are made and not read: "made:text\nFont\nWords" or "made:star".
inline bool IsMade( const std::string& name ) { return name.compare( 0, 5, "made:" ) == 0; }
Drawing Made( const std::string& name, std::string& error );
Drawing ReadSvg( const std::string& text, std::string& error );

struct SolidCorner
{
	float at[ 3 ], normal[ 3 ], uv[ 2 ];
};
struct Solid
{
	std::vector< SolidCorner > corners;///< Three by three.
	const Flat* from;
};
/// One body for each letter or closed shape. `core`: how far the straight part of the sides reaches from the middle. The shader stretches only that.
std::vector< Solid > Thick( const Drawing& drawing, float& core, std::string& error );
