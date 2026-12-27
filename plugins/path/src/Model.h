#pragma once
#include "Blocks.h"
#include "Files.h"
#include <array>
#include <cstdint>

/// Column by column, as in glTF and OpenGL.
struct M4
{
	float m[ 16 ] = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 };
};
M4 operator*( const M4& a, const M4& b );

/// A 3D file, flattened: one list of triangles, one batch per material, pictures with their smaller copies.
/// It is centred and scaled so that it fits a sphere of radius 1, whichever way it is turned.
struct Model
{
	struct Vertex
	{
		float position[ 3 ];
		uint32_t normal, smooth;///< Packed. smooth: averaged over all corners in one place, so that no seam opens when it is pushed.
		float uv[ 2 ];
		int16_t middle[ 4 ];    ///< The middle of its triangle. [3]: which of the three edges are worth drawing, one bit each.
		int16_t part[ 4 ];      ///< The middle of the piece it belongs to.
		int16_t plate[ 4 ];     ///< The middle of its plate: the whole model broken into 240, like a dropped vase.
		uint8_t colour[ 4 ];
	};
	struct Skin
	{
		uint16_t joint[ 4 ];
		uint8_t weight[ 4 ];
	};
	struct Batch
	{
		int first = 0, count = 0;
		float colour[ 4 ] = { 1, 1, 1, 1 }, glow[ 3 ] = {}, metal = 1, rough = 1, bump = 1, cutoff = 0, shadow = 0;
		bool glass = false, unlit = false, screen = false, wall = false;///< screen: its material is called so, and it shows the clip. wall: it is called screens, and its own places say which piece.
		float across[ 4 ] = {}, up[ 4 ] = {};             ///< screen: from a place on the model to a place in the picture.
		int colourImage = -1, metalImage = -1, bumpImage = -1, glowImage = -1;
	};
	struct Texture
	{
		int width = 0, height = 0;
		bool colour = false;///< sRGB, as opposed to numbers.
		int edge[ 2 ] = {}; ///< Past its left and lower edge: 0 it goes on from the other side, 1 it stops, 2 it turns back.
		Packing packing = Packing::None;///< Pair before it is packed: a picture of bumps, to be packed that way.
		std::vector< std::vector< unsigned char > > levels;
	};
	/// What moves: the file's nodes, and for each number a vertex can carry, the matrix that takes it from where it is stored to where it is.
	struct Node
	{
		int parent = -1;
		float move[ 3 ] = {}, turn[ 4 ] = { 0, 0, 0, 1 }, size[ 3 ] = { 1, 1, 1 };
		bool fixed = false;///< The file gives a matrix instead.
		M4 matrix;
	};
	struct Track
	{
		int node = 0, what = 0, form = 0;///< what: 0 move, 1 turn, 2 size. form: 0 straight, 1 steps, 2 curves.
		std::vector< float > times, values;
	};
	struct Dance
	{
		std::string name;
		float seconds = 0;
		std::vector< Track > tracks;
	};
	struct Joint
	{
		int node = 0;
		M4 stored;
	};
	std::vector< Vertex > vertices;
	std::vector< Skin > skins;///< One for each vertex when there are dances, else none.
	std::vector< uint32_t > strings;///< Pairs of points to draw a line between.
	std::vector< uint32_t > indices;///< Vertex-cache-ordered triangle indices referencing deduplicated vertices.
	std::vector< Batch > batches;
	std::vector< Texture > textures;
	std::vector< Node > nodes;
	std::vector< Dance > dances;///< Empty: nothing moves, and the joints of the vertices mean nothing.
	std::vector< Joint > joints;
	M4 fit;
	float axis[ 4 ] = { 0, 1, 0, 1 };///< Along its longest side, and half the length of that. It is cut into kSlices across it.
	static const int kSlices = 14;
	int dots = 0, dotCount = 0;///< Points spread evenly over the surface, in its colours: they follow the triangles in `vertices`.
	static const int kDances = 8;///< So many of its dances can be chosen.
	float foot[ kDances ] = { -1, -1, -1, -1, -1, -1, -1, -1 };///< How low it reaches in each of them. Not kept in a file: Stand() finds it.
	std::vector< std::array< float, 3 > > brim[ kDances ];///< Its outermost places in each of them, for a floor under a model that is tipped over.
	/// How low it reaches when it is turned: x, y and z are the second row of the turn.
	float Lowest( int dance, float x, float y, float z ) const;
	float core = 0.0f;///< Of words and drawings: how far the straight part of the sides reaches from the middle. Depth stretches it.
	float thread = 0.0f;                                       ///< How long all its strings are together. Stand() measures it.
	void Stand();
	bool closed = false;///< True when the mesh is a closed, outward-oriented manifold (safe for backface culling).
	std::string error, warning;///< error is empty when it loaded.

	/// Where every joint is at a moment of a dance, ready for the shader.
	std::vector< M4 > Pose( int dance, double seconds ) const;
	size_t Bytes() const
	{
		size_t all = vertices.size() * sizeof( Vertex ) + skins.size() * sizeof( Skin ) + indices.size() * sizeof( uint32_t );
		for( const Texture& t : textures )
			for( const auto& level : t.levels )
				all += level.size();
		for( const Dance& d : dances )
			for( const Track& t : d.tracks )
				all += ( t.times.size() + t.values.size() ) * sizeof( float );
		return all + strings.size() * sizeof( uint32_t );
	}
};

/// Reads one file. Slow: call it from a thread of its own.
std::shared_ptr< Model > LoadModel( const std::string& path, bool forCrowd = false );
