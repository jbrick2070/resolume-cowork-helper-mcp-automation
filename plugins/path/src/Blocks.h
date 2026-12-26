#pragma once
#include <vector>

/// The three ways the graphics card reads a picture while it stays packed: a quarter to an eighth of the size, on the way there
/// and in its memory.
enum class Packing
{
	None,  ///< RGBA, four bytes a pixel.
	Colour,///< BC1: half a byte a pixel, no transparency.
	Clear, ///< BC3: one byte a pixel, with transparency.
	Pair   ///< BC5: one byte a pixel, two numbers. For bumps: the third follows from them.
};
inline int BlockBytes( Packing p ) { return p == Packing::Colour ? 8 : 16; }
inline size_t PackedSize( int w, int h, Packing p ) { return p == Packing::None ? size_t( w ) * h * 4 : size_t( ( w + 3 ) / 4 ) * ( ( h + 3 ) / 4 ) * BlockBytes( p ); }

/// Packs w x h pixels of RGBA into blocks of 4 x 4. Slow: for the thread that reads the file.
std::vector< unsigned char > Pack( const std::vector< unsigned char >& rgba, int w, int h, Packing how );
bool HasHoles( const std::vector< unsigned char >& rgba );
