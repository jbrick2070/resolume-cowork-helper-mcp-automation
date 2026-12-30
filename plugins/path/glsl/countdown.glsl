// The pictures that wait for midnight on New Year's Eve. The computer's clock says how long it still is; no year is ever named.
uniform float Left, Now;                                   // seconds to the new year, below zero after it; seconds since midnight
uniform float Minute;                                      // what is left of the minute before it: months ahead Left has no fraction
uniform int Seconds;                                       // Left rounded up, exact: a year ahead the float cannot tell seconds apart
const int COLON = 40, SPACE = -1;
const float BOLD = 0.135;                                  // half as thick as a stroke, for a figure of height 1
int say[ 20 ], n1 = 0, n2 = 0;                             // what stands on the two lines: say[ 0 ... ] and say[ 10 ... ]
float tick = 0.0;                                          // since the last second struck
bool lastMinute = false, party = false;
int figure = 0;                                            // which one is nearest, and how high it is
float figureTall = 1.0;

int two( int at, int v ) { say[ at ] = v / 10 % 10; say[ at + 1 ] = v % 10; return at + 2; }
void readClock()
{
	party = Left <= 0.0;
	lastMinute = !party && Left <= 60.0;
	tick = party ? fract( -Left ) : 1.0 - fract( Minute );
	int s = max( Seconds, 0 ), days = s / 86400, h = s / 3600 % 24, at = 0;
	for( int i = 0; i < 20; ++i )
		say[ i ] = SPACE;
	if( party )
	{
		say[ 0 ] = 17; say[ 1 ] = 10; say[ 2 ] = 25; say[ 3 ] = 25; say[ 4 ] = 34; n1 = 5;
		say[ 10 ] = 23; say[ 11 ] = 14; say[ 12 ] = 32; say[ 14 ] = 34; say[ 15 ] = 14; say[ 16 ] = 10; say[ 17 ] = 27; n2 = 8;
		return;
	}
	if( lastMinute )
	{
		if( s > 9 ) at = two( 0, s ); else say[ at++ ] = s;
		n1 = at;
		return;
	}
	if( days > 0 )
	{
		if( days > 99 ) say[ at++ ] = days / 100;
		if( days > 9 ) say[ at++ ] = days / 10 % 10;
		say[ at++ ] = days % 10;
		++at;
		say[ at ] = 13; say[ at + 1 ] = 10; say[ at + 2 ] = 34; at += 3;
		if( days > 1 ) say[ at++ ] = 28;
		n1 = at;
		at = 10;
	}
	if( days > 0 || h > 0 )
		at = two( at, h ), say[ at++ ] = COLON;
	at = two( at, s / 60 % 60 );
	say[ at++ ] = COLON;
	at = two( at, s % 60 );
	if( days > 0 ) n2 = at - 10; else n1 = at;
}
float room( int c ) { return c == COLON ? 0.55 : c == SPACE ? 0.55 : 1.02; }
float lineWide( int from, int n )
{
	float w = -0.42;
	for( int i = 0; i < n; ++i )
		w += room( say[ from + i ] );
	return max( w, 0.1 );
}
float line( vec2 q, int from, int n )                      // q: the figures are one high and begin at 0, 0
{
	float d = 9.0, x = 0.0;
	for( int i = 0; i < n; ++i )
	{
		int c = say[ from + i ];
		if( c != SPACE && q.x > x - 0.7 && q.x < x + 1.3 )
		{
			float e = c == COLON ? min( length( q - vec2( x + 0.065, 0.26 ) ), length( q - vec2( x + 0.065, 0.74 ) ) ) - 0.035 : glyphSDF( q - vec2( x, 0.0 ), c == 0 ? 24 : c );
			if( e < d )
				d = e, figure = from + i;
		}
		x += room( c );
	}
	return d;
}
// Everything it says, as large as the box allows. Below zero is inside a stroke.
float clockAt( vec2 p, vec2 box )
{
	float w1 = lineWide( 0, n1 ), full = 1.0 + 2.0 * BOLD;
	if( n2 == 0 )
	{
		figureTall = min( 2.0 * box.y / full, 2.0 * box.x / ( w1 + 2.0 * BOLD ) );
		return ( line( p / figureTall + vec2( 0.5 * w1, 0.5 ), 0, n1 ) - BOLD ) * figureTall;
	}
	float w2 = lineWide( 10, n2 ), t1 = min( 0.92 * box.y / full, 2.0 * box.x / ( w1 + 2.0 * BOLD ) ), t2 = min( 0.92 * box.y / full, 2.0 * box.x / ( w2 + 2.0 * BOLD ) );
	float gap = 0.08 * box.y, seam = 0.5 * ( t2 - t1 ) * full;//The seam between the lines, so that both together stand in the middle.
	float upper = ( line( vec2( p.x, p.y - seam - 0.5 * gap - BOLD * t1 ) / t1 + vec2( 0.5 * w1, 0.0 ), 0, n1 ) - BOLD ) * t1;
	int first = figure;
	float lower = ( line( vec2( p.x, p.y - seam + 0.5 * gap + BOLD * t2 + t2 ) / t2 + vec2( 0.5 * w2, 0.0 ), 10, n2 ) - BOLD ) * t2;
	figureTall = upper < lower ? t1 : t2;
	if( upper < lower )
		figure = first;
	return min( upper, lower );
}
// Rockets that go up and open. Each has its pitch and shines with it; new ones come slowly enough for tired eyes.
vec3 rockets( vec2 p, float wide )
{
	vec3 col = vec3( 0 );
	for( int i = 0; i < 6; ++i )
	{
		float k = float( i ), t = Time / 4.6 + k / 6.0, n = floor( t ), a = ( t - n ) * 4.6;
		vec2 h = hash2( vec2( n, k + 50.0 ) ), h2 = hash2( vec2( n, k + 80.0 ) ), at = vec2( ( 2.0 * h.x - 1.0 ) * wide * 0.85, 0.10 + 0.30 * h.y );
		vec3 tone = 0.35 + 0.65 * seaOf( h2.x );
		float loud = 0.55 + 0.9 * warmth( 2.0 + 28.0 * h2.y, 0.3 );
		if( a < 0.9 )
		{
			float y = mix( -0.55, at.y, 1.0 - dot( 1.0 - a / 0.9, 1.0 - a / 0.9 ) );
			col += vec3( 1.0, 0.62, 0.25 ) * 0.0010 / ( 0.0003 + dot( p - vec2( at.x, y ), p - vec2( at.x, y ) ) * 6.0 ) * smoothstep( y + 0.012, y - 0.004, p.y ) * exp( -90.0 * abs( p.x - at.x ) - 9.0 * max( y - p.y, 0.0 ) );
			continue;
		}
		float b = a - 0.9, R = 0.30 * ( 1.0 - exp( -2.2 * b ) ) * ( 0.75 + 0.5 * h2.x );
		vec2 q = p - at + vec2( 0.0, 0.045 * b * b );
		float r = length( q );
		if( r > R * 1.25 + 0.03 )
			continue;
		float fade = smoothstep( 0.0, 0.25, b ) * smoothstep( 3.6, 1.0, b );
		for( int ring = 0; ring < 3; ++ring )
		{
			float share = 1.0 - 0.30 * float( ring ), many = 26.0 - 7.0 * float( ring ), turn = atan( q.y, q.x ) / TAU * many + h.x * 9.0 + 0.5 * float( ring ), id = floor( turn );
			float own = share * ( 0.90 + 0.16 * hash1( vec2( id + many * 40.0, n + 7.0 * k ) ) ), side = ( turn - id - 0.5 ) / many * TAU * r, d = r - R * own;
			float tail = smoothstep( -0.09 * share - 0.02, 0.0, d ) * smoothstep( 0.004, 0.0, d );
			col += tone * ( 2.6 * exp( -( d * d + side * side ) * 90000.0 ) + 0.45 * tail * exp( -side * side * 160000.0 ) ) * fade * loud;
		}
		col += tone * 0.05 * exp( -r * r / ( R * R + 0.001 ) * 3.0 ) * fade * loud;
	}
	return col;
}
