#include "Outline.h"
#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstring>
#include <functional>
#include <map>
#ifdef __APPLE__
#include <CoreText/CoreText.h>
#else
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <Windows.h>
#endif

namespace
{
const size_t kMostPoints = 60000, kMostInOne = 6000, kMostMade = 4000000, kMostCompared = 20000000, kMostStyles = size_t( 4 ) << 20;
const double kTau = 6.283185307179586;
using Loop2 = std::vector< Flat2 >;

Flat2 operator+( Flat2 a, Flat2 b ) { return { a[ 0 ] + b[ 0 ], a[ 1 ] + b[ 1 ] }; }
Flat2 operator-( Flat2 a, Flat2 b ) { return { a[ 0 ] - b[ 0 ], a[ 1 ] - b[ 1 ] }; }
Flat2 operator*( Flat2 a, double s ) { return { a[ 0 ] * s, a[ 1 ] * s }; }
double Cross( Flat2 a, Flat2 b ) { return a[ 0 ] * b[ 1 ] - a[ 1 ] * b[ 0 ]; }
double Dot( Flat2 a, Flat2 b ) { return a[ 0 ] * b[ 0 ] + a[ 1 ] * b[ 1 ]; }
double Length( Flat2 a ) { return std::sqrt( Dot( a, a ) ); }
Flat2 Unit( Flat2 a )
{
	const double l = Length( a );
	return l > 0.0 ? a * ( 1.0 / l ) : Flat2{ 0, 0 };
}
double Area( const Loop2& l )
{
	double sum = 0.0;
	for( size_t i = 0; i < l.size(); ++i )
		sum += Cross( l[ i ], l[ ( i + 1 ) % l.size() ] );
	return 0.5 * sum;
}
int Winding( const Loop2& l, Flat2 p )
{
	int w = 0;
	for( size_t i = 0; i < l.size(); ++i )
	{
		const Flat2 a = l[ i ], b = l[ ( i + 1 ) % l.size() ];
		if( ( a[ 1 ] <= p[ 1 ] ) != ( b[ 1 ] <= p[ 1 ] ) && ( Cross( b - a, p - a ) > 0 ) == ( b[ 1 ] > a[ 1 ] ) )
			w += b[ 1 ] > a[ 1 ] ? 1 : -1;
	}
	return w;
}

/// Draws curves as short lines.
struct Pen
{
	Flat& to;
	std::array< double, 6 > m = { 1, 0, 0, 1, 0, 0 };
	Flat2 now{}, begin{};
	std::vector< Loop2 > open;///< With whether they were closed, for lines that are drawn and not filled.
	std::vector< bool > closed;
	size_t* made = nullptr;///< When given: the points drawn so far, over the whole file.

	/// A traced photo is stopped here, long before the points that are kept are counted: it would fill the memory first.
	bool Over() const { return made && *made > kMostMade; }
	Flat2 Place( Flat2 p ) const { return { m[ 0 ] * p[ 0 ] + m[ 2 ] * p[ 1 ] + m[ 4 ], m[ 1 ] * p[ 0 ] + m[ 3 ] * p[ 1 ] + m[ 5 ] }; }
	void Move( Flat2 p )
	{
		if( made )
			++*made;
		open.push_back( { p } );
		closed.push_back( false );
		now = begin = p;
	}
	void Line( Flat2 p )
	{
		if( Over() )
			return;
		if( open.empty() || closed.back() )
			Move( now );
		if( made )
			++*made;
		open.back().push_back( p );
		now = p;
	}
	void Cubic( Flat2 a, Flat2 b, Flat2 c )
	{
		const Flat2 s = now;
		for( int i = 1; i <= 12; ++i )
		{
			const double t = i / 12.0, u = 1.0 - t;
			Line( s * ( u * u * u ) + a * ( 3 * u * u * t ) + b * ( 3 * u * t * t ) + c * ( t * t * t ) );
		}
	}
	void Quad( Flat2 a, Flat2 c ) { Cubic( now + ( a - now ) * ( 2.0 / 3 ), c + ( a - c ) * ( 2.0 / 3 ), c ); }
	void Close()
	{
		if( !open.empty() )
			closed.back() = true;
		now = begin;
	}
	void Arc( double rx, double ry, double turn, bool large, bool sweep, Flat2 p )//As the standard describes it, in F.6.5.
	{
		rx = std::fabs( rx ), ry = std::fabs( ry );
		if( rx < 1e-12 || ry < 1e-12 )
			return Line( p );
		const double c = std::cos( turn ), s = std::sin( turn );
		const Flat2 h = ( now - p ) * 0.5, q = { c * h[ 0 ] + s * h[ 1 ], -s * h[ 0 ] + c * h[ 1 ] };
		const double over = q[ 0 ] * q[ 0 ] / ( rx * rx ) + q[ 1 ] * q[ 1 ] / ( ry * ry );
		if( over < 1e-18 )
			return;
		if( !std::isfinite( over ) )
			return Line( p );
		if( over > 1.0 )
			rx *= std::sqrt( over ), ry *= std::sqrt( over );
		const double low = rx * rx * q[ 1 ] * q[ 1 ] + ry * ry * q[ 0 ] * q[ 0 ];
		const double k = ( large == sweep ? -1 : 1 ) * std::sqrt( std::max( 0.0, ( rx * rx * ry * ry - low ) / low ) );
		const Flat2 mid = { k * rx * q[ 1 ] / ry, -k * ry * q[ 0 ] / rx };
		const Flat2 at = Flat2{ c * mid[ 0 ] - s * mid[ 1 ], s * mid[ 0 ] + c * mid[ 1 ] } + ( now + p ) * 0.5;
		const double from = std::atan2( ( q[ 1 ] - mid[ 1 ] ) / ry, ( q[ 0 ] - mid[ 0 ] ) / rx );
		double by = std::atan2( ( -q[ 1 ] - mid[ 1 ] ) / ry, ( -q[ 0 ] - mid[ 0 ] ) / rx ) - from;
		by += sweep && by < 0 ? kTau : !sweep && by > 0 ? -kTau : 0.0;
		if( !std::isfinite( by ) )
			return Line( p );
		const int steps = std::max( 2, int( std::ceil( std::fabs( by ) / kTau * 48 ) ) );
		for( int i = 1; i <= steps; ++i )
		{
			const double a = from + by * i / steps, x = rx * std::cos( a ), y = ry * std::sin( a );
			Line( i == steps ? p : Flat2{ c * x - s * y, s * x + c * y } + at );
		}
	}
	void Fill()
	{
		for( const Loop2& l : open )
			if( l.size() > 2 )
			{
				to.loops.emplace_back();
				for( const Flat2& p : l )
					to.loops.back().push_back( Place( p ) );
			}
	}
	/// A line becomes a narrow surface: every stretch of it for itself, and a round joint between two.
	void Stroke( double wide )
	{
		const double r = 0.5 * wide;
		for( size_t k = 0; k < open.size(); ++k )
		{
			Loop2 l;
			for( const Flat2& p : open[ k ] )
				if( l.empty() || Length( p - l.back() ) > 1e-3 * wide )
					l.push_back( p );
			const bool round = closed[ k ] && l.size() > 2;
			if( round && Length( l.front() - l.back() ) < 1e-3 * wide )
				l.pop_back();
			if( l.size() < 2 )
				continue;
			Loop2 left, right;
			for( size_t i = 0; i < l.size(); ++i )
			{
				const Flat2 in = i > 0 || round ? Unit( l[ i ] - l[ ( i + l.size() - 1 ) % l.size() ] ) : Unit( l[ 1 ] - l[ 0 ] );
				const Flat2 on = i + 1 < l.size() || round ? Unit( l[ ( i + 1 ) % l.size() ] - l[ i ] ) : in;
				const Flat2 a = { -in[ 1 ], in[ 0 ] }, b = { -on[ 1 ], on[ 0 ] };
				const Flat2 m2 = ( a + b ) * ( 1.0 / std::max( 0.35, 1.0 + Dot( a, b ) ) );
				left.push_back( Place( l[ i ] + m2 * r ) );
				right.push_back( Place( l[ i ] - m2 * r ) );
			}
			std::reverse( right.begin(), right.end() );
			if( round )
				to.loops.push_back( left ), to.loops.push_back( right );
			else
				left.insert( left.end(), right.begin(), right.end() ), to.loops.push_back( left );
		}
	}
};

/// Numbers as every computer writes them, whatever its language is set to.
bool NumberIn( const char*& p, const char* end, double& v )
{
	while( p < end && ( std::isspace( (unsigned char)*p ) || *p == ',' ) )
		++p;
	const char* s = p;
	double sign = 1.0, all = 0.0, step = 1.0;
	bool any = false;
	if( s < end && ( *s == '-' || *s == '+' ) )
		sign = *s++ == '-' ? -1.0 : 1.0;
	for( ; s < end && std::isdigit( (unsigned char)*s ); ++s )
		all = all * 10 + ( *s - '0' ), any = true;
	if( s < end && *s == '.' )
		for( ++s; s < end && std::isdigit( (unsigned char)*s ); ++s )
			all += ( *s - '0' ) * ( step *= 0.1 ), any = true;
	if( !any )
		return false;
	if( s + 1 < end && ( *s == 'e' || *s == 'E' ) && ( std::isdigit( (unsigned char)s[ 1 ] ) || ( s + 2 < end && ( s[ 1 ] == '-' || s[ 1 ] == '+' ) && std::isdigit( (unsigned char)s[ 2 ] ) ) ) )
	{
		const bool less = *++s == '-';
		if( *s == '-' || *s == '+' )
			++s;
		int e = 0;
		for( ; s < end && std::isdigit( (unsigned char)*s ); ++s )
			e = std::min( 99, e * 10 + *s - '0' );
		all *= std::pow( 10.0, less ? -e : e );
	}
	v = sign * all;
	p = s;
	return std::isfinite( v );
}
std::vector< double > NumbersIn( const std::string& t )
{
	std::vector< double > all;
	const char *p = t.data(), *end = p + t.size();
	for( double v; NumberIn( p, end, v ); )
		all.push_back( v );
	return all;
}

void PathIn( const std::string& d, Pen& pen )
{
	const char *p = d.data(), *end = p + d.size();
	char what = 0, before = 0;
	Flat2 pull{};
	while( p < end && !pen.Over() )
	{
		while( p < end && ( std::isspace( (unsigned char)*p ) || *p == ',' ) )
			++p;
		if( p >= end )
			break;
		if( std::isalpha( (unsigned char)*p ) )
			what = *p++;
		else if( what == 'M' || what == 'm' )
			what = what == 'M' ? 'L' : 'l';
		const char big = char( std::toupper( (unsigned char)what ) );
		if( big == 'Z' )
		{
			pen.Close();
			before = big;
			what = 0;
			continue;
		}
		const char* const known = std::strchr( "M2L2H1V1C6S4Q4T2A7", big );
		if( !what || !known || !std::isalpha( (unsigned char)*known ) )
			return;
		double v[ 7 ] = {};
		for( int i = 0; i < known[ 1 ] - '0'; ++i )
		{
			if( big == 'A' && ( i == 3 || i == 4 ) )//Two flags, which may stand without a gap.
			{
				while( p < end && ( std::isspace( (unsigned char)*p ) || *p == ',' ) )
					++p;
				if( p >= end )
					return;
				v[ i ] = *p++ == '1';
			}
			else if( !NumberIn( p, end, v[ i ] ) )
				return;
		}
		const bool relative = what != big;
		const Flat2 from = relative ? pen.now : Flat2{ 0, 0 };
		const auto at = [ & ]( int i ) { return Flat2{ v[ i ], v[ i + 1 ] } + from; };
		const Flat2 mirror = pen.now * 2.0 - pull;
		switch( big )
		{
		case 'M': pen.Move( at( 0 ) ); break;
		case 'L': pen.Line( at( 0 ) ); break;
		case 'H': pen.Line( { v[ 0 ] + from[ 0 ], pen.now[ 1 ] } ); break;
		case 'V': pen.Line( { pen.now[ 0 ], v[ 0 ] + from[ 1 ] } ); break;
		case 'C': pull = at( 2 ), pen.Cubic( at( 0 ), pull, at( 4 ) ); break;
		case 'S':
		{
			const Flat2 a = before == 'C' || before == 'S' ? mirror : pen.now;
			pull = at( 0 ), pen.Cubic( a, pull, at( 2 ) );
			break;
		}
		case 'Q': pull = at( 0 ), pen.Quad( pull, at( 2 ) ); break;
		case 'T': pull = before == 'Q' || before == 'T' ? mirror : pen.now, pen.Quad( pull, at( 0 ) ); break;
		case 'A': pen.Arc( v[ 0 ], v[ 1 ], v[ 2 ] * kTau / 360, v[ 3 ] != 0, v[ 4 ] != 0, at( 5 ) ); break;
		}
		before = big;
	}
}

using Styles = std::map< std::string, std::string >;
std::string Trim( const std::string& t )
{
	const size_t a = t.find_first_not_of( " \t\r\n" ), b = t.find_last_not_of( " \t\r\n" );
	return a == std::string::npos ? "" : t.substr( a, b - a + 1 );
}
void Declare( const std::string& text, Styles& to )
{
	for( size_t at = 0; at < text.size(); )
	{
		const size_t end = std::min( text.find( ';', at ), text.size() ), colon = text.find( ':', at );
		//Only what is used, and nothing long: each group hands its styles on to all that is in it.
		if( colon < end && colon - at < 64 && end - colon < 256 )
			if( const std::string what = Trim( text.substr( at, colon - at ) ); what == "fill" || what == "stroke" || what == "stroke-width" || what == "fill-rule" || what == "color" || what == "display" || what == "opacity" || what == "fill-opacity" || what == "stroke-opacity" )
				to[ what ] = Trim( text.substr( colon + 1, end - colon - 1 ) );
		at = end + 1;
	}
}

/// An opacity of nothing: 0, 0.0 or 0%. What is partly seen through is painted solid.
bool Unseen( const std::string& t )
{
	const char *p = t.data(), *end = p + t.size();
	double v = 1.0;
	if( !NumberIn( p, end, v ) || v != 0.0 )
		return false;
	if( p < end && *p == '%' )
		++p;
	return p == end;
}

bool ColourIn( std::string t, float* to )
{
	for( char& c : t )
		c = char( std::tolower( (unsigned char)c ) );
	//These lists are never taken apart: a thread may still be reading when the program ends.
	static const auto& names = *new std::map< std::string, unsigned >{ { "black", 0 }, { "white", 0xffffff }, { "red", 0xff0000 }, { "green", 0x008000 }, { "lime", 0x00ff00 }, { "blue", 0x0000ff }, { "yellow", 0xffff00 }, { "cyan", 0x00ffff }, { "aqua", 0x00ffff }, { "magenta", 0xff00ff }, { "fuchsia", 0xff00ff }, { "orange", 0xffa500 }, { "purple", 0x800080 }, { "pink", 0xffc0cb }, { "gray", 0x808080 }, { "grey", 0x808080 }, { "silver", 0xc0c0c0 }, { "gold", 0xffd700 }, { "navy", 0x000080 }, { "teal", 0x008080 }, { "brown", 0xa52a2a } };
	unsigned v = 0;
	if( t[ 0 ] == '#' )
	{
		std::string h;
		for( size_t i = 1; i < t.size() && std::isxdigit( (unsigned char)t[ i ] ); ++i )
			h += t[ i ], h += t.size() < 7 ? std::string( 1, t[ i ] ) : "";
		if( h.size() < 6 )
			return false;
		v = unsigned( std::strtoul( h.substr( 0, 6 ).c_str(), nullptr, 16 ) );
	}
	else if( t.compare( 0, 3, "rgb" ) == 0 )
	{
		const size_t open = t.find( '(' );
		std::vector< double > n = open == std::string::npos ? std::vector< double >() : NumbersIn( t.substr( open + 1 ) );
		if( n.size() < 3 )
			return false;
		for( int i = 0; i < 3; ++i )
			v = v << 8 | unsigned( std::min( 255.0, std::max( 0.0, n[ i ] ) ) );
	}
	else if( const auto name = names.find( t ); name != names.end() )
		v = name->second;
	else
		return false;
	for( int i = 0; i < 3; ++i )
		to[ i ] = ( v >> ( 16 - 8 * i ) & 255 ) / 255.0f;
	return true;
}

using M6 = std::array< double, 6 >;
M6 Times( const M6& a, const M6& b )
{
	return { a[ 0 ] * b[ 0 ] + a[ 2 ] * b[ 1 ], a[ 1 ] * b[ 0 ] + a[ 3 ] * b[ 1 ], a[ 0 ] * b[ 2 ] + a[ 2 ] * b[ 3 ], a[ 1 ] * b[ 2 ] + a[ 3 ] * b[ 3 ], a[ 0 ] * b[ 4 ] + a[ 2 ] * b[ 5 ] + a[ 4 ], a[ 1 ] * b[ 4 ] + a[ 3 ] * b[ 5 ] + a[ 5 ] };
}
M6 Turned( const std::string& t, M6 m )
{
	for( size_t at = 0; at < t.size(); )
	{
		const size_t open = t.find( '(', at ), end = t.find( ')', at );
		if( open == std::string::npos || end == std::string::npos || end < open )
			break;
		std::string what = Trim( t.substr( at, open - at ) );
		what.erase( 0, what.find_first_not_of( ", " ) == std::string::npos ? 0 : what.find_first_not_of( ", " ) );
		std::vector< double > v = NumbersIn( t.substr( open + 1, end - open - 1 ) );
		const size_t n = v.size();
		v.resize( 6 );
		if( what == "matrix" && n == 6 )
			m = Times( m, { v[ 0 ], v[ 1 ], v[ 2 ], v[ 3 ], v[ 4 ], v[ 5 ] } );
		else if( what == "translate" )
			m = Times( m, { 1, 0, 0, 1, v[ 0 ], v[ 1 ] } );
		else if( what == "scale" )
			m = Times( m, { v[ 0 ], 0, 0, n > 1 ? v[ 1 ] : v[ 0 ], 0, 0 } );
		else if( what == "rotate" )
		{
			const double c = std::cos( v[ 0 ] * kTau / 360 ), s = std::sin( v[ 0 ] * kTau / 360 );
			m = Times( Times( Times( m, { 1, 0, 0, 1, v[ 1 ], v[ 2 ] } ), { c, s, -s, c, 0, 0 } ), { 1, 0, 0, 1, -v[ 1 ], -v[ 2 ] } );
		}
		else if( what == "skewX" )
			m = Times( m, { 1, 0, std::tan( v[ 0 ] * kTau / 360 ), 1, 0, 0 } );
		else if( what == "skewY" )
			m = Times( m, { 1, std::tan( v[ 0 ] * kTau / 360 ), 0, 1, 0, 0 } );
		at = end + 1;
	}
	return m;
}

/// Cuts a surface with holes into triangles: every hole is joined to the outline by a cut, then ears are taken off one by one.
void Ears( const std::vector< Flat2 >& at, std::vector< std::vector< int > > loops, std::vector< int >& out )
{
	const auto inside = [ & ]( Flat2 a, Flat2 b, Flat2 c, Flat2 p ) { return Cross( b - a, p - a ) >= 0 && Cross( c - b, p - b ) >= 0 && Cross( a - c, p - c ) >= 0; };
	const auto right = [ & ]( const std::vector< int >& l ) { return *std::max_element( l.begin(), l.end(), [ & ]( int a, int b ) { return at[ a ][ 0 ] < at[ b ][ 0 ]; } ); };
	std::vector< int > ring = loops[ 0 ];
	std::sort( loops.begin() + 1, loops.end(), [ & ]( const auto& a, const auto& b ) { return at[ right( a ) ][ 0 ] > at[ right( b ) ][ 0 ]; } );
	for( size_t h = 1; h < loops.size(); ++h )
	{
		std::vector< int > hole = loops[ h ];
		std::rotate( hole.begin(), std::find( hole.begin(), hole.end(), right( hole ) ), hole.end() );
		const Flat2 m = at[ hole[ 0 ] ];
		double best = 1e300;
		size_t to = 0;
		Flat2 hit{};
		for( size_t i = 0; i < ring.size(); ++i )
		{
			const Flat2 a = at[ ring[ i ] ], b = at[ ring[ ( i + 1 ) % ring.size() ] ];
			if( !( a[ 1 ] <= m[ 1 ] && b[ 1 ] >= m[ 1 ] && a[ 1 ] != b[ 1 ] ) )
				continue;
			const double x = a[ 0 ] + ( b[ 0 ] - a[ 0 ] ) * ( m[ 1 ] - a[ 1 ] ) / ( b[ 1 ] - a[ 1 ] );
			if( x >= m[ 0 ] && x < best )
				best = x, hit = { x, m[ 1 ] }, to = a[ 0 ] > b[ 0 ] ? i : ( i + 1 ) % ring.size();
		}
		if( best > 1e299 )
			continue;
		//Nothing may stand between the two ends of the cut.
		const Flat2 q = at[ ring[ to ] ];
		double steep = 1e300;
		const size_t first = to;
		for( size_t i = 0; i < ring.size(); ++i )
		{
			const Flat2 p = at[ ring[ i ] ], a = at[ ring[ ( i + ring.size() - 1 ) % ring.size() ] ], b = at[ ring[ ( i + 1 ) % ring.size() ] ];
			if( i == first || Cross( p - a, b - p ) > 0 || p[ 0 ] < m[ 0 ] || !( inside( m, hit, q, p ) || inside( m, q, hit, p ) ) )
				continue;
			const double slope = std::fabs( p[ 1 ] - m[ 1 ] ) / std::max( 1e-12, p[ 0 ] - m[ 0 ] );
			if( slope < steep )
				steep = slope, to = i;
		}
		std::vector< int > joined( ring.begin(), ring.begin() + to + 1 );
		joined.insert( joined.end(), hole.begin(), hole.end() );
		joined.push_back( hole[ 0 ] );
		joined.insert( joined.end(), ring.begin() + to, ring.end() );
		ring = std::move( joined );
	}
	int n = int( ring.size() ), idle = 0, i = 0;
	std::vector< int > next( n ), last( n );
	for( int k = 0; k < n; ++k )
		next[ k ] = ( k + 1 ) % n, last[ k ] = ( k + n - 1 ) % n;
	for( int left = n; left > 2; )
	{
		const int a = last[ i ], c = next[ i ];
		const Flat2 A = at[ ring[ a ] ], B = at[ ring[ i ] ], C = at[ ring[ c ] ];
		const double turn = Cross( B - A, C - B );
		bool ear = turn > 0;
		for( int k = next[ c ]; ear && k != a; k = next[ k ] )
			if( const Flat2 p = at[ ring[ k ] ]; p != A && p != B && p != C && inside( A, B, C, p ) )
				ear = false;
		if( ear || turn == 0 || idle > left )//When there is none left, the outline crosses itself: any corner will do.
		{
			if( turn > 0 )
				out.insert( out.end(), { ring[ a ], ring[ i ], ring[ c ] } );
			next[ a ] = c, last[ c ] = a;
			--left, idle = 0;
			i = next[ c ];
		}
		else
			++idle, i = c;
	}
}

/// A new line: | or \n. No more than a dozen of them, and 200 bytes in each.
std::vector< std::string > Lines( const std::string& words )
{
	std::vector< std::string > lines( 1 );
	bool full = false;
	for( size_t i = 0; i < words.size(); ++i )
		if( words[ i ] == '\n' || words[ i ] == '|' || words.compare( i, 2, "\\n" ) == 0 )
		{
			if( lines.size() == 12 )
				break;
			i += words[ i ] == '\\';
			lines.emplace_back();
			full = false;
		}
		else//Never half a sign: a line ends where a new one would begin.
		{
			full = full || lines.back().size() >= 204 || ( lines.back().size() >= 200 && ( (unsigned char)words[ i ] & 0xC0 ) != 0x80 );
			if( !full )
				lines.back() += words[ i ];
		}
	return lines;
}

#ifdef __APPLE__
Drawing Letters( const std::string& words, const std::string& font, std::string& error )
{
	Drawing all;
	all.letter = 700.0;
	const auto text = []( const std::string& t ) { return CFStringCreateWithBytes( nullptr, reinterpret_cast< const UInt8* >( t.data() ), CFIndex( t.size() ), kCFStringEncodingUTF8, false ); };
	const CFStringRef name = text( font.empty() ? "Arial Black" : font );
	if( !name )
		return all;
	const CTFontRef face = CTFontCreateWithName( name, 1000.0, nullptr );
	CFRelease( name );
	const std::vector< std::string > lines = Lines( words );
	for( size_t row = 0; row < lines.size(); ++row )
	{
		const CFStringRef line = text( lines[ row ] );
		if( !line )
			continue;
		const void* keys[] = { kCTFontAttributeName };
		const void* values[] = { face };
		const CFDictionaryRef how = CFDictionaryCreate( nullptr, keys, values, 1, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks );
		const CFAttributedStringRef full = CFAttributedStringCreate( nullptr, line, how );
		const CTLineRef set = CTLineCreateWithAttributedString( full );
		const double wide = CTLineGetTypographicBounds( set, nullptr, nullptr, nullptr );
		const CFArrayRef runs = CTLineGetGlyphRuns( set );
		for( CFIndex r = 0; r < CFArrayGetCount( runs ); ++r )
		{
			const CTRunRef run = static_cast< CTRunRef >( CFArrayGetValueAtIndex( runs, r ) );
			const CTFontRef used = static_cast< CTFontRef >( CFDictionaryGetValue( CTRunGetAttributes( run ), kCTFontAttributeName ) );
			const CFIndex many = CTRunGetGlyphCount( run );
			std::vector< CGGlyph > glyphs( many );
			std::vector< CGPoint > places( many );
			CTRunGetGlyphs( run, { 0, many }, glyphs.data() );
			CTRunGetPositions( run, { 0, many }, places.data() );
			for( CFIndex g = 0; g < many; ++g )
			{
				const CGPathRef path = CTFontCreatePathForGlyph( used, glyphs[ g ], nullptr );
				if( !path )
					continue;
				Flat letter;
				Pen pen{ letter };
				pen.m = { 1, 0, 0, 1, places[ g ].x - 0.5 * wide, places[ g ].y - 1000.0 * double( row ) };
				CGPathApply( path, &pen, []( void* to, const CGPathElement* e ) {
					Pen& pen = *static_cast< Pen* >( to );
					const auto p = [ e ]( int i ) { return Flat2{ e->points[ i ].x, e->points[ i ].y }; };
					switch( e->type )
					{
					case kCGPathElementMoveToPoint: pen.Move( p( 0 ) ); break;
					case kCGPathElementAddLineToPoint: pen.Line( p( 0 ) ); break;
					case kCGPathElementAddQuadCurveToPoint: pen.Quad( p( 0 ), p( 1 ) ); break;
					case kCGPathElementAddCurveToPoint: pen.Cubic( p( 0 ), p( 1 ), p( 2 ) ); break;
					default: pen.Close();
					}
				} );
				CGPathRelease( path );
				pen.Fill();
				if( !letter.loops.empty() )
					all.flats.push_back( std::move( letter ) );
			}
		}
		CFRelease( set ), CFRelease( full ), CFRelease( how ), CFRelease( line );
	}
	CFRelease( face );
	if( all.flats.empty() )
		error = "has no letters to show";
	return all;
}
#else
/// Signs that change with their neighbours, stand on top of them or run from right to left: Hebrew, Arabic, the scripts of
/// India, Thai, Khmer, accents and parts of Korean and Japanese signs that come as a sign of their own.
bool Together( const std::wstring& line )
{
	return std::any_of( line.begin(), line.end(), []( wchar_t c ) {
		return ( c >= 0x0300 && c < 0x0370 ) || ( c >= 0x0590 && c < 0x10A0 ) || ( c >= 0x1100 && c < 0x1200 ) || ( c >= 0x1780 && c < 0x1800 ) || c == 0x3099 || c == 0x309A || c == 0x200C || c == 0x200D || ( c >= 0xFB1D && c < 0xFE00 ) || ( c >= 0xFE70 && c < 0xFEFF );
	} );
}
/// The same with Windows' own means: every sign for itself, as a path of the device. A line of the others is one path, so that Windows can join them.
Drawing Letters( const std::string& words, const std::string& font, std::string& error )
{
	Drawing all;
	all.letter = 700.0;
	const auto wide = []( const std::string& t ) {
		std::wstring w( size_t( MultiByteToWideChar( CP_UTF8, 0, t.data(), int( t.size() ), nullptr, 0 ) ), L'\0' );
		if( !w.empty() )
			MultiByteToWideChar( CP_UTF8, 0, t.data(), int( t.size() ), &w[ 0 ], int( w.size() ) );
		return w;
	};
	const HDC dc = CreateCompatibleDC( nullptr );
	const std::wstring name = ( font.empty() ? std::wstring( L"Arial Black" ) : wide( font ) ).substr( 0, LF_FACESIZE - 1 );
	const HFONT face = CreateFontW( -1000, 0, 0, 0, FW_DONTCARE, FALSE, FALSE, FALSE, DEFAULT_CHARSET, OUT_TT_PRECIS, CLIP_DEFAULT_PRECIS, DEFAULT_QUALITY, DEFAULT_PITCH, name.c_str() );
	if( !dc || !face )
	{
		if( face )
			DeleteObject( face );
		if( dc )
			DeleteDC( dc );
		error = "cannot be drawn";
		return all;
	}
	const HGDIOBJ had = SelectObject( dc, face );
	SetBkMode( dc, TRANSPARENT );//Or the path would hold the box behind the letter.
	SetTextAlign( dc, TA_BASELINE | TA_LEFT );
	const std::vector< std::string > lines = Lines( words );
	for( size_t row = 0; row < lines.size(); ++row )
	{
		const std::wstring line = wide( lines[ row ] );
		if( line.empty() )
			continue;
		std::vector< int > ends( line.size() );//Where each sign ends.
		SIZE size = {};
		if( !GetTextExtentExPointW( dc, line.c_str(), int( line.size() ), 0, nullptr, ends.data(), &size ) )
			continue;
		const bool whole = Together( line );
		for( size_t i = 0, n; i < line.size(); i += n )
		{
			n = whole ? line.size() : line[ i ] >= 0xD800 && line[ i ] < 0xDC00 && i + 1 < line.size() ? 2 : 1;//Two halves of one sign.
			BeginPath( dc );
			TextOutW( dc, 0, 0, line.c_str() + i, int( n ) );
			EndPath( dc );
			const int count = GetPath( dc, nullptr, nullptr, 0 );
			if( count <= 0 )
				continue;
			std::vector< POINT > at( size_t( count ), POINT{} );
			std::vector< BYTE > kind( size_t( count ), BYTE( 0 ) );
			GetPath( dc, at.data(), kind.data(), count );
			AbortPath( dc );
			Flat letter;
			Pen pen{ letter };
			pen.m = { 1, 0, 0, -1, ( i > 0 ? ends[ i - 1 ] : 0 ) - 0.5 * size.cx, -1000.0 * double( row ) };//Its y goes down.
			const auto p = [ & ]( int k ) { return Flat2{ double( at[ size_t( k ) ].x ), double( at[ size_t( k ) ].y ) }; };
			for( int k = 0; k < count; ++k )
			{
				const int what = kind[ size_t( k ) ] & ~PT_CLOSEFIGURE;
				if( what == PT_MOVETO )
					pen.Move( p( k ) );
				else if( what == PT_LINETO )
					pen.Line( p( k ) );
				else if( what == PT_BEZIERTO && k + 2 < count )
					pen.Cubic( p( k ), p( k + 1 ), p( k + 2 ) ), k += 2;
				if( kind[ size_t( k ) ] & PT_CLOSEFIGURE )
					pen.Close();
			}
			pen.Fill();
			if( !letter.loops.empty() )
				all.flats.push_back( std::move( letter ) );
		}
	}
	SelectObject( dc, had );
	DeleteObject( face );
	DeleteDC( dc );
	if( all.flats.empty() )
		error = "has no letters to show";
	return all;
}
#endif
}// namespace

Drawing ReadSvg( const std::string& text, std::string& error )
{
	struct Level
	{
		std::string tag;
		Styles style;
		M6 m;
		bool hidden;
	};
	Drawing all;
	std::vector< Level > stack = { { "", {}, { 1, 0, 0, -1, 0, 0 }, false } };//Its y goes down, ours up.
	std::map< std::string, Styles > classes;
	size_t styled = 0, made = 0;
	bool coloured = false;
	for( size_t at = 0; ( at = text.find( '<', at ) ) != std::string::npos; )
	{
		if( text.compare( at, 4, "<!--" ) == 0 )
		{
			at = std::min( text.find( "-->", at ), text.size() );
			continue;
		}
		size_t end = at + 1;
		for( char quote = 0; end < text.size() && ( quote || text[ end ] != '>' ); ++end )
			if( quote ? text[ end ] == quote : text[ end ] == '"' || text[ end ] == '\'' )
				quote = quote ? 0 : text[ end ];
		std::string tag = text.substr( at + 1, end - at - 1 );
		at = std::min( end + 1, text.size() );
		if( tag.empty() || tag[ 0 ] == '?' || tag[ 0 ] == '!' )
			continue;
		if( tag[ 0 ] == '/' )
		{
			if( stack.size() > 1 )
				stack.pop_back();
			continue;
		}
		const bool alone = tag.back() == '/';
		const size_t gap = std::min( tag.find_first_of( " \t\r\n/" ), tag.size() );
		std::string kind = tag.substr( 0, gap );
		kind = kind.substr( kind.find( ':' ) == std::string::npos ? 0 : kind.find( ':' ) + 1 );
		Styles given;
		for( size_t i = gap; i < tag.size(); )
		{
			const size_t eq = tag.find( '=', i ), open = tag.find_first_of( "\"'", eq == std::string::npos ? tag.size() : eq );
			const size_t shut = open == std::string::npos ? open : tag.find( tag[ open ], open + 1 );
			if( shut == std::string::npos )
				break;
			given[ Trim( tag.substr( i, eq - i ) ) ] = tag.substr( open + 1, shut - open - 1 );
			i = shut + 1;
		}
		if( kind == "style" && !alone )//.one,.two{fill:#f00}
		{
			const size_t close = std::min( text.find( "</", at ), text.size() );
			const std::string css = text.substr( at, close - at );
			for( size_t i = 0, open; ( open = css.find( '{', i ) ) != std::string::npos; )
			{
				const size_t shut = std::min( css.find( '}', open ), css.size() );
				const std::string who = css.substr( i, open - i );
				//A drawing program writes a few kilobytes. A list of classes that shares one long text would fill the memory.
				for( size_t dot = who.find( '.' ); dot != std::string::npos && ( styled += shut - open + 64 ) < kMostStyles; dot = who.find( '.', dot + 1 ) )
					Declare( css.substr( open + 1, shut - open - 1 ), classes[ who.substr( dot + 1, std::min( who.find_first_of( " ,.\t\r\n:", dot + 1 ), who.size() ) - dot - 1 ) ] );
				i = shut + 1;
			}
		}
		if( stack.size() > 200 )
			break;
		Level level = stack.back();
		level.tag = kind;
		level.style.erase( "opacity" );//Not handed on like the others: a group without it hides all that is in it.
		for( const char* name : { "fill", "stroke", "stroke-width", "fill-rule", "color", "opacity", "fill-opacity", "stroke-opacity" } )
			if( given.count( name ) && given[ name ].size() < 256 )
				level.style[ name ] = Trim( given[ name ] );
		level.style.erase( "display" );
		for( size_t i = 0; i < given[ "class" ].size(); )
		{
			const size_t space = std::min( given[ "class" ].find( ' ', i ), given[ "class" ].size() );
			for( const auto& one : classes[ given[ "class" ].substr( i, space - i ) ] )
				level.style[ one.first ] = one.second;
			i = space + 1;
		}
		Declare( given[ "style" ], level.style );
		level.m = Turned( given[ "transform" ], level.m );
		level.hidden = level.hidden || kind == "defs" || kind == "clipPath" || kind == "mask" || kind == "symbol" || kind == "pattern" || kind == "marker" || given[ "display" ] == "none" || level.style[ "display" ] == "none" || Unseen( level.style[ "opacity" ] );
		const auto number = [ & ]( const char* name ) { const auto v = NumbersIn( given[ name ] ); return v.empty() ? 0.0 : v[ 0 ]; };
		const std::string fill = level.style[ "fill" ], line = level.style[ "stroke" ];
		Flat flat;
		Pen pen{ flat, level.m };
		pen.made = &made;
		if( !level.hidden )
		{
			if( kind == "path" )
				PathIn( given[ "d" ], pen );
			else if( kind == "polygon" || kind == "polyline" )
			{
				const std::vector< double > v = NumbersIn( given[ "points" ] );
				for( size_t i = 0; i + 1 < v.size() && !pen.Over(); i += 2 )
					i ? pen.Line( { v[ i ], v[ i + 1 ] } ) : pen.Move( { v[ i ], v[ i + 1 ] } );
				if( kind == "polygon" )
					pen.Close();
			}
			else if( kind == "line" )
				pen.Move( { number( "x1" ), number( "y1" ) } ), pen.Line( { number( "x2" ), number( "y2" ) } );
			else if( kind == "circle" || kind == "ellipse" )
			{
				const double x = number( "cx" ), y = number( "cy" ), rx = number( kind == "circle" ? "r" : "rx" ), ry = number( kind == "circle" ? "r" : "ry" );
				if( rx > 0 && ry > 0 )
					pen.Move( { x - rx, y } ), pen.Arc( rx, ry, 0, false, true, { x + rx, y } ), pen.Arc( rx, ry, 0, false, true, { x - rx, y } ), pen.Close();
			}
			else if( kind == "rect" )
			{
				const double x = number( "x" ), y = number( "y" ), w = number( "width" ), h = number( "height" );
				double rx = given.count( "rx" ) ? number( "rx" ) : number( "ry" ), ry = given.count( "ry" ) ? number( "ry" ) : rx;
				rx = std::min( rx, w / 2 ), ry = std::min( ry, h / 2 );
				if( w > 0 && h > 0 )
				{
					pen.Move( { x + rx, y } ), pen.Line( { x + w - rx, y } ), pen.Arc( rx, ry, 0, false, true, { x + w, y + ry } );
					pen.Line( { x + w, y + h - ry } ), pen.Arc( rx, ry, 0, false, true, { x + w - rx, y + h } );
					pen.Line( { x + rx, y + h } ), pen.Arc( rx, ry, 0, false, true, { x, y + h - ry } );
					pen.Line( { x, y + ry } ), pen.Arc( rx, ry, 0, false, true, { x + rx, y } ), pen.Close();
				}
			}
		}
		if( pen.Over() )
		{
			error = "is drawn with too many points";
			return {};
		}
		if( !pen.open.empty() )
		{
			flat.name = given[ "id" ];
			flat.evenOdd = level.style[ "fill-rule" ] == "evenodd";
			const auto paint = [ & ]( Flat one, const std::string& with ) {
				if( ColourIn( with == "currentColor" ? level.style[ "color" ] : with.empty() ? "black" : with, one.colour ) )
					coloured = coloured || one.colour[ 0 ] + one.colour[ 1 ] + one.colour[ 2 ] > 0.3f;
				if( !one.loops.empty() )
					all.flats.push_back( std::move( one ) );
			};
			if( fill != "none" && fill != "transparent" && kind != "line" && !Unseen( level.style[ "fill-opacity" ] ) )
			{
				pen.Fill();
				paint( flat, fill );
				flat.loops.clear();
			}
			if( !line.empty() && line != "none" && line != "transparent" && !Unseen( level.style[ "stroke-opacity" ] ) )
			{
				const std::vector< double > wide = NumbersIn( level.style[ "stroke-width" ] );
				flat.evenOdd = false;
				pen.Stroke( wide.empty() ? 1.0 : wide[ 0 ] );
				paint( flat, line );
			}
		}
		if( !alone )
			stack.push_back( std::move( level ) );
	}
	if( !coloured )//A black sign on a black stage would not be seen.
		for( Flat& f : all.flats )
			f.colour[ 0 ] = f.colour[ 1 ] = f.colour[ 2 ] = 0.9f;
	if( all.flats.empty() )
		error = "holds no shapes (turn text into paths first)";
	return all;
}

Drawing Made( const std::string& name, std::string& error )
{
	const std::string what = name.substr( 5, name.find( '\n' ) == std::string::npos ? std::string::npos : name.find( '\n' ) - 5 );
	if( what == "text" || what == "screen" )
	{
		const size_t font = name.find( '\n' ) + 1, words = name.find( '\n', font ) + 1;
		Drawing all = Letters( name.substr( words ), name.substr( font, words - font - 1 ), error );
		for( Flat& f : all.flats )
			f.name = what == "screen" ? "screen" : "";
		return all;
	}
	static const auto& shapes = *new std::map< std::string, std::string >{
		{ "star", "<path d='M0-100 L23.5-32.4 95.1-30.9 38 12.4 58.8 80.9 0 40 -58.8 80.9 -38 12.4 -95.1-30.9 -23.5-32.4Z'/>" },
		{ "heart", "<path d='M0 85 C-30 55-95 20-95-30 C-95-62-72-80-48-80 C-26-80-8-68 0-50 C8-68 26-80 48-80 C72-80 95-62 95-30 C95 20 30 55 0 85Z'/>" },
		{ "ring", "<path fill-rule='evenodd' d='M-100 0A100 100 0 1 1 100 0A100 100 0 1 1-100 0Z M-62 0A62 62 0 1 1 62 0A62 62 0 1 1-62 0Z'/>" },
		{ "bolt", "<path d='M18-100 L-58 14 -8 14 -26 100 58-26 6-26Z'/>" },
		{ "block", "<path d='M-80-80H80V80H-80Z'/>" },
		{ "arrow", "<path d='M-100-32H10V-78L100 0 10 78V32H-100Z'/>" },
		{ "hexagon", "<path d='M100 0 50 86.6 -50 86.6 -100 0 -50-86.6 50-86.6Z'/>" } };
	const auto shape = shapes.find( what );
	return shape == shapes.end() ? ( error = "is not known", Drawing() ) : ReadSvg( shape->second, error );
}

std::vector< Solid > Thick( const Drawing& drawing, float& core, std::string& error )
{
	Flat2 low = { 1e300, 1e300 }, high = { -1e300, -1e300 };
	size_t points = 0;
	std::vector< std::vector< Loop2 > > clean;
	for( const Flat& f : drawing.flats )
		for( const Loop2& l : f.loops )
			for( const Flat2& p : l )
				for( int c = 0; c < 2; ++c )
					low[ c ] = std::min( low[ c ], p[ c ] ), high[ c ] = std::max( high[ c ], p[ c ] );
	const Flat2 size = high - low, middle = ( high + low ) * 0.5;
	const double large = std::max( size[ 0 ], size[ 1 ] );
	if( !( large > 0.0 ) || !( large < 1e18 ) )//No drawing is as big as that, and what is made of it would no longer be numbers.
	{
		error = "holds no shapes";
		return {};
	}
	const double unit = drawing.letter > 0.0 ? drawing.letter : std::max( std::min( size[ 0 ], size[ 1 ] ), 0.05 * large );
	const double most = 0.022 * unit, straight = 0.13 * unit;
	core = float( straight );
	struct Box
	{
		Flat2 low, high;
		int layer;
	};
	std::vector< Box > boxes;
	std::vector< Solid > all;
	for( const Flat& f : drawing.flats )
	{
		std::vector< Loop2 > loops;
		Box box = { { 1e300, 1e300 }, { -1e300, -1e300 }, 0 };
		for( const Loop2& from : f.loops )
		{
			//Points that say nothing go: doubled ones and those on a straight line.
			Loop2 l;
			for( const Flat2& p : from )
				if( std::isfinite( p[ 0 ] + p[ 1 ] ) && ( l.empty() || Length( p - l.back() ) > 2e-4 * unit ) )
					l.push_back( p );
			while( l.size() > 1 && Length( l.front() - l.back() ) <= 2e-4 * unit )
				l.pop_back();
			Loop2 kept;
			for( size_t i = 0; i < l.size(); ++i )
			{
				const Flat2 a = kept.empty() ? l.back() : kept.back(), b = l[ i ], c = l[ ( i + 1 ) % l.size() ];
				if( std::fabs( Cross( Unit( b - a ), c - b ) ) > 2e-4 * unit || Dot( b - a, c - b ) < 0 )
					kept.push_back( b );
			}
			if( kept.size() < 3 || std::fabs( Area( kept ) ) < 1e-6 * unit * unit )
				continue;
			points += kept.size();
			if( kept.size() > kMostInOne || points > kMostPoints )
			{
				error = "is drawn with too many points";
				return {};
			}
			for( const Flat2& p : kept )
				for( int c = 0; c < 2; ++c )
					box.low[ c ] = std::min( box.low[ c ], p[ c ] ), box.high[ c ] = std::max( box.high[ c ], p[ c ] );
			loops.push_back( std::move( kept ) );
		}
		if( loops.empty() )
			continue;
		size_t own = 0;
		for( const Loop2& l : loops )
			own += l.size();
		if( loops.size() * own > kMostCompared )
		{
			error = "is drawn with too many points";
			return {};
		}
		//What is painted over something else stands a little higher, or the two would flicker.
		if( drawing.letter <= 0.0 )
			for( const Box& b : boxes )
				if( b.low[ 0 ] < box.high[ 0 ] && b.high[ 0 ] > box.low[ 0 ] && b.low[ 1 ] < box.high[ 1 ] && b.high[ 1 ] > box.low[ 1 ] )
					box.layer = std::max( box.layer, b.layer + 1 );
		boxes.push_back( box );
		const double raised = 0.02 * unit * std::min( box.layer, 12 );

		//Which outlines hold something and which are holes in it.
		std::vector< size_t > solid, holes;
		size_t compared = 0;
		for( size_t i = 0; i < loops.size(); ++i )
		{
			//Some fonts lay strokes across each other. One side of such a loop may run inside the next one and say nothing: ask others, too.
			const Loop2& l = loops[ i ];
			const size_t tries = std::min< size_t >( l.size(), 24 );
			for( size_t k = 0; k < tries && ( k == 0 || compared < kMostCompared ); ++k )
			{
				compared += k > 0 ? own : 0;
				const size_t a = k * l.size() / tries;
				const Flat2 p = l[ a ], q = l[ ( a + 1 ) % l.size() ];
				const Flat2 along = Unit( q - p ), mid = ( p + q ) * 0.5, in = Flat2{ -along[ 1 ], along[ 0 ] } * ( ( Area( l ) > 0 ? 1.0 : -1.0 ) * 5e-5 * unit );
				int within = 0, without = 0;
				for( const Loop2& other : loops )
					within += Winding( other, mid + in ), without += Winding( other, mid - in );
				const auto filled = [ & ]( int w ) { return f.evenOdd ? w % 2 != 0 : w != 0; };
				if( filled( within ) == filled( without ) )
					continue;
				( filled( within ) ? solid : holes ).push_back( i );
				break;
			}
		}
		for( const size_t i : solid )
			if( Area( loops[ i ] ) < 0 )
				std::reverse( loops[ i ].begin(), loops[ i ].end() );
		for( const size_t i : holes )
			if( Area( loops[ i ] ) > 0 )
				std::reverse( loops[ i ].begin(), loops[ i ].end() );
		std::map< size_t, std::vector< size_t > > bodies;
		for( const size_t i : solid )
			bodies[ i ];
		for( const size_t h : holes )
		{
			size_t home = loops.size();
			for( const size_t s : solid )
				if( Winding( loops[ s ], loops[ h ][ 0 ] ) != 0 && ( home == loops.size() || Area( loops[ s ] ) < Area( loops[ home ] ) ) )
					home = s;
			if( home < loops.size() )
				bodies[ home ].push_back( h );
		}
		for( const auto& body : bodies )
		{
			Solid made;
			made.from = &f;
			std::vector< size_t > rings = { body.first };
			rings.insert( rings.end(), body.second.begin(), body.second.end() );
			size_t joined = 0;
			for( const size_t r : rings )
				joined += loops[ r ].size() + 2;
			if( joined > kMostInOne )//The holes become one outline with what they are in.
			{
				error = "is drawn with too many points";
				return {};
			}
			double area = 0.0, around = 0.0;
			for( const size_t r : rings )
			{
				area += Area( loops[ r ] );
				for( size_t i = 0; i < loops[ r ].size(); ++i )
					around += Length( loops[ r ][ ( i + 1 ) % loops[ r ].size() ] - loops[ r ][ i ] );
			}
			const double edge = std::min( most, 0.22 * 2.0 * std::max( area, 0.0 ) / around ), top = straight + raised + edge;
			const auto corner = [ & ]( Flat2 p, double z, Flat2 out, double up ) {
				SolidCorner c;
				c.at[ 0 ] = float( p[ 0 ] - middle[ 0 ] ), c.at[ 1 ] = float( p[ 1 ] - middle[ 1 ] ), c.at[ 2 ] = float( z );
				c.normal[ 0 ] = float( out[ 0 ] ), c.normal[ 1 ] = float( out[ 1 ] ), c.normal[ 2 ] = float( up );
				c.uv[ 0 ] = float( ( p[ 0 ] - low[ 0 ] ) / size[ 0 ] ), c.uv[ 1 ] = float( 1.0 - ( p[ 1 ] - low[ 1 ] ) / size[ 1 ] );
				made.corners.push_back( c );
			};
			std::vector< Flat2 > face;
			std::vector< std::vector< int > > numbers;
			for( const size_t r : rings )
			{
				const Loop2& l = loops[ r ];
				const size_t n = l.size();
				std::vector< Flat2 > in( n ), out( n );
				for( size_t i = 0; i < n; ++i )
				{
					const Flat2 d = Unit( l[ ( i + 1 ) % n ] - l[ i ] );
					out[ i ] = { d[ 1 ], -d[ 0 ] };//Of the side that begins here.
				}
				numbers.emplace_back();
				for( size_t i = 0; i < n; ++i )
				{
					const Flat2 a = out[ ( i + n - 1 ) % n ], b = out[ i ];
					in[ i ] = ( a + b ) * ( -1.0 / std::max( 0.3, 1.0 + Dot( a, b ) ) );
					numbers.back().push_back( int( face.size() ) );
					face.push_back( l[ i ] + in[ i ] * edge );
				}
				for( size_t i = 0; i < n; ++i )
				{
					const size_t k = ( i + 1 ) % n;
					const Flat2 before = out[ ( i + n - 1 ) % n ], own = out[ i ], after = out[ k ];
					const Flat2 na = Dot( before, own ) > 0.77 ? Unit( before + own ) : own, nb = Dot( after, own ) > 0.77 ? Unit( after + own ) : own;
					//From the back over the round edge along the side to the front.
					static const int kSteps = 3;
					const auto ring = [ & ]( int s, Flat2 p, Flat2 inwards, Flat2 n2, bool dull ) {
						const bool front = s > kSteps;
						const double angle = kTau / 4 * ( front ? s - kSteps - 1 : kSteps - s ) / kSteps, sign = front ? 1.0 : -1.0;
						corner( p + inwards * ( edge * ( 1.0 - std::cos( angle ) ) ), sign * ( top - edge + edge * std::sin( angle ) ), n2 * ( dull ? 1.0 : std::cos( angle ) ), dull ? 0.0 : sign * std::sin( angle ) );
					};
					for( int s = 0; s < 2 * kSteps + 1; ++s )
					{
						const bool side = s == kSteps;
						ring( s, l[ i ], in[ i ], na, side ), ring( s, l[ k ], in[ k ], nb, side ), ring( s + 1, l[ k ], in[ k ], nb, side );
						ring( s, l[ i ], in[ i ], na, side ), ring( s + 1, l[ k ], in[ k ], nb, side ), ring( s + 1, l[ i ], in[ i ], na, side );
					}
				}
			}
			std::vector< int > cut;
			Ears( face, numbers, cut );
			for( size_t t = 0; t + 2 < cut.size(); t += 3 )
			{
				for( const int k : { 0, 1, 2 } )
					corner( face[ cut[ t + k ] ], top, { 0, 0 }, 1.0 );
				for( const int k : { 0, 2, 1 } )
					corner( face[ cut[ t + k ] ], -top, { 0, 0 }, -1.0 );
			}
			all.push_back( std::move( made ) );
		}
	}
	if( all.empty() )
		error = "holds no shapes";
	return all;
}
