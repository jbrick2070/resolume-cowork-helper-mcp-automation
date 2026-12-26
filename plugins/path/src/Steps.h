#pragma once
#include <algorithm>
#include <cmath>
#include <vector>

/// Keeps a dance in time with the music. Nobody types in a tempo: the beat is looked for in the moments when the music hit, the
/// last ten of them. The dance then runs a little faster or slower until its own beats fall on those of the music.
class Steps
{
public:
	static constexpr double kBeat = 0.5;///< A beat of the built-in dances lasts half a second.

	void Hit( double now )
	{
		if( !times.empty() && ( now < times.back() || now - times.back() > 6.0 ) )
			times.clear();
		times.push_back( now );
		if( times.size() > 10 )
			times.erase( times.begin() );
		if( times.size() < 4 )
		{
			sure = 0.0;
			return;
		}
		//How well do the hits fall on one beat, for every length of a beat from .36 to .72 seconds? That is an octave: a
		//faster or slower tempo counts as its half or its double.
		double best = -1.0;
		const double before = beat;
		for( double length = 0.36; length < 0.72; length += 0.002 )
		{
			double x = 0.0, y = 0.0, all = 0.0, weight = 1.0;
			for( size_t i = times.size(); i-- > 0; weight *= 0.88 )
			{
				const double turn = 6.283185307179586 * ( times[ i ] - now ) / length;
				x += weight * std::cos( turn );
				y += weight * std::sin( turn );
				all += weight;
			}
			const double fits = std::sqrt( x * x + y * y ) / all, liked = fits + ( std::fabs( length - before ) < 0.02 ? 0.06 : 0.0 );
			if( liked > best )
			{
				best = liked;
				beat = length;
				sure = fits;
				first = now + std::atan2( y, x ) / 6.283185307179586 * length;
			}
		}
	}

	/// Seconds of dance for each second. `at` is where the dance stands, `wanted` the speed on the knob, `loose` the speed when
	/// there is no beat to follow.
	double Rate( double now, double at, double wanted, double loose ) const
	{
		if( sure < 0.65 || times.empty() || now - times.back() > 2.5 )
			return loose;
		const double speed = wanted * kBeat / beat, whole = std::floor( wanted + 0.5 );
		if( whole < 1.0 || std::fabs( wanted - whole ) > 0.06 )
			return speed;
		double late = ( now - first ) / beat * whole - at / kBeat;
		late -= std::floor( late + 0.5 );
		return speed * ( 1.0 + std::min( std::max( 1.6 * late, -0.55 ), 0.8 ) );
	}
	double Sure() const { return sure; }

private:
	std::vector< double > times;///< When the music hit.
	double beat = kBeat, first = 0.0, sure = 0.0;
};
