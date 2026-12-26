#include "Blocks.h"
#include "Files.h"
#include <cstring>
#pragma warning( push )
#pragma warning( disable : 4244 4505 )
#define STB_DXT_IMPLEMENTATION
#define STB_DXT_STATIC
#include "../third_party/stb_dxt.h"
#pragma warning( pop )

std::vector< unsigned char > Pack( const std::vector< unsigned char >& rgba, int w, int h, Packing how )
{
	const int across = ( w + 3 ) / 4, down = ( h + 3 ) / 4, bytes = BlockBytes( how );
	std::vector< unsigned char > out( size_t( across ) * down * bytes );
	Share( size_t( across ) * down, [ & ]( size_t from, size_t to ) {
		for( size_t i = from; i < to; ++i )
		{
			const int bx = int( i % across ) * 4, by = int( i / across ) * 4;
			unsigned char block[ 64 ], two[ 32 ];
			for( int y = 0; y < 4; ++y )//Past the edge its last pixels go on.
				for( int x = 0; x < 4; ++x )
					std::memcpy( block + ( y * 4 + x ) * 4, &rgba[ ( size_t( std::min( by + y, h - 1 ) ) * w + std::min( bx + x, w - 1 ) ) * 4 ], 4 );
			unsigned char* to2 = &out[ i * bytes ];
			if( how == Packing::Pair )
			{
				for( int k = 0; k < 16; ++k )
					two[ 2 * k ] = block[ 4 * k ], two[ 2 * k + 1 ] = block[ 4 * k + 1 ];
				stb_compress_bc5_block( to2, two );
			}
			else
				stb_compress_dxt_block( to2, block, how == Packing::Clear, STB_DXT_HIGHQUAL );
		}
	} );
	return out;
}

bool HasHoles( const std::vector< unsigned char >& rgba )
{
	for( size_t i = 3; i < rgba.size(); i += 4 )
		if( rgba[ i ] < 255 )
			return true;
	return false;
}
