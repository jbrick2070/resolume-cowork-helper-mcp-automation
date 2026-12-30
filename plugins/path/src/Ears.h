#pragma once
#include <algorithm>
#include <cmath>
#include <vector>

/// Follows the music. The host hands every plugin that asks for it the spectrum of the sound, once a frame, so nobody has to
/// link a knob by hand. A quiet track and a loud one move the picture alike: the loudest of the last seconds counts as full,
/// and what sounds all the time, a hum or one long note, soon counts as nothing.
class Ears
{
public:
	enum Band { kBass, kMids, kHighs, kEverything, kBands };
	static const unsigned kBins = 512;      ///< Asked for: evenly spread from 0 to about 22 kHz.
	static const int kRows = 32, kPast = 64;///< The picture of the sound: pitches from low to high, and sixtieths of a second.

	void Hear( const std::vector< float >& spectrum, double dt, int steps )
	{
		const auto at = [ & ]( size_t bin ) {
			const float v = spectrum[ bin ];
			return std::isfinite( v ) ? std::min( std::max( v, 0.0f ), 1e6f ) : 0.0f;
		};
		const auto mean = [ & ]( size_t from, size_t to ) {
			float sum = 0.0f;
			for( size_t i = from; i < to; ++i )
				sum += at( i );
			return sum / float( to - from );
		};
		const size_t n = spectrum.size();
		if( n < 64 )
			return;
		const size_t low = std::max< size_t >( 1, n / 128 ), high = n / 11;//About 170 Hz and 2 kHz.
		const float now[ 3 ] = { mean( 0, low ), mean( low, high ), mean( high, n ) };
		for( int b = 0; b < 3; ++b )
			level[ b ] = follow[ b ].Of( now[ b ], dt );
		level[ kEverything ] = std::max( { level[ kBass ], 0.8f * level[ kMids ], 0.8f * level[ kHighs ] } );
		playing = std::max( { now[ 0 ], now[ 1 ], now[ 2 ] } ) > kSilence ? std::min( playing + float( dt ), 1.0f ) : std::max( playing - float( 0.3 * dt ), 0.0f );

		float column[ kRows ];
		for( int r = 0; r < kRows; ++r )
		{
			//Each row is a third of an octave or so. High notes are weaker than low ones: every row has its own full mark.
			const auto edge = [ & ]( int row ) { return size_t( std::pow( double( n ), double( row ) / kRows ) ); };
			const size_t from = std::min( edge( r ), n - 1 );
			const float v = Known( mean( from, std::min( std::max( edge( r + 1 ), from + 1 ), n ) ), top[ r ], dt );
			top[ r ] = std::max( { v, top[ r ] * float( std::exp( -dt / 6.0 ) ), kSilence } );
			//The columns run over the model, and what runs past a place is a flash there: a row lights up twice a second,
			//with room left for the spin and the beat.
			const float to = v / top[ r ];
			Light& light = lights[ r ];
			light.since += float( dt );
			if( to > light.now + 0.1f && light.since > 0.45f )
				light.since = 0.0f;
			light.now = light.since < 0.06f ? std::max( light.now, to ) : light.now + std::min( to - light.now, 0.0f ) * float( 1.0 - std::exp( -dt / 0.12 ) );
			column[ r ] = light.now;
		}
		for( int i = std::min( steps, kPast ); i > 0; --i )
		{
			head = ( head + 1 ) % kPast;
			for( int r = 0; r < kRows; ++r )
				past[ r ][ head ] = static_cast< unsigned char >( 255.0f * column[ r ] * column[ r ] );
		}
	}

	float level[ kBands ] = {};             ///< 0 to 1.
	float playing = 0.0f;                   ///< Whether there has been any sound lately, 0 to 1.
	unsigned char past[ kRows ][ kPast ] = {};///< The newest column is the one at `head`.
	int head = 0;

private:
	static constexpr float kSilence = 0.002f;
	/// The full mark rises by half in a sixtieth of a second and no faster, so one broken frame cannot silence the next minute.
	static float Known( float v, float top, double dt ) { return std::min( v, std::max( top, kSilence ) * float( std::exp( 25.0 * std::min( dt, 0.1 ) ) ) ); }
	struct Follow
	{
		float top = kSilence, bottom = 0.0f;
		float Of( float v, double dt )
		{
			v = Known( v, top, dt );
			top = std::max( { v, top * float( std::exp( -dt / 8.0 ) ), kSilence } );
			bottom += ( v - bottom ) * float( 1.0 - std::exp( -dt / ( v < bottom ? 0.08 : 3.0 ) ) );
			const float ground = std::min( bottom, 0.6f * top );
			const float beat = std::min( std::max( ( top - bottom ) / ( 0.3f * top ), 0.0f ), 1.0f );
			return beat * std::min( std::max( ( v - ground ) / ( top - ground ), 0.0f ), 1.0f );
		}
	} follow[ 3 ];
	float top[ kRows ] = {};
	struct Light { float now = 0.0f, since = 1.0f; } lights[ kRows ];
};
