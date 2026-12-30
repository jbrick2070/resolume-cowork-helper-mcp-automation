// The station's clock. It shows the right time, and no figure looks the same twice: each time one changes it is made of something else.
// In the last hour of the year it counts down, in the last minute it is as large as the picture, and after midnight it is the new year.
uniform sampler2D Sound;
uniform float SoundNow, Bass, Mids, Highs, Time, Travel;
uniform float Now;         // seconds since midnight, by the computer's own clock
uniform float Left;        // seconds to the new year; below zero after it
uniform int Year;
out vec4 fragColor;
const float BOLD = 0.135;

float heard( float pitch ) { return texture( Sound, vec2( SoundNow, clamp( pitch, 0.02, 0.98 ) ) ).r; }
vec3 paint( int i )                                        // a small box of good colours
{
	const vec3 all[ 10 ] = vec3[]( vec3( 0.96, 0.24, 0.20 ), vec3( 0.99, 0.70, 0.12 ), vec3( 0.10, 0.62, 0.52 ), vec3( 0.10, 0.30, 0.78 ), vec3( 0.97, 0.45, 0.62 ),
		vec3( 0.98, 0.93, 0.82 ), vec3( 0.36, 0.16, 0.56 ), vec3( 0.20, 0.72, 0.92 ), vec3( 0.60, 0.80, 0.22 ), vec3( 0.99, 0.52, 0.16 ) );
	return all[ ( i % 10 + 10 ) % 10 ];
}

// What a figure is made of. p: one is as high as a figure
vec3 stuff( int kind, vec2 p, int luck, float deep )
{
	vec3 one = paint( luck ), two = paint( luck + 3 + luck % 4 ), pale = paint( 5 );
	float t = Time;
	if( kind == 0 )                                        // awning cloth in the wind
	{
		float x = ( p.x + p.y ) * 7.0 + 0.35 * sin( 5.0 * p.y + 2.0 * t ), f = abs( fract( x ) - 0.5 );
		return mix( one, pale, smoothstep( 0.24, 0.27, f ) ) * ( 0.86 + 0.20 * sin( TAU * x * 0.5 + 1.0 ) );
	}
	if( kind == 1 )                                        // chrome balls on a chessboard, as every computer of 1990 drew them
	{
		vec2 c = p * 4.2, id = floor( c ), f = 2.0 * fract( c ) - 1.0;
		float r = dot( f, f ) / 0.80;
		vec2 floor_ = p * 8.4 + vec2( t * 0.6, 0.0 );
		vec3 board = mix( two, pale, mod( floor( floor_.x ) + floor( floor_.y ), 2.0 ) );
		if( r > 1.0 )
			return board * mix( 0.45, 1.0, smoothstep( 1.0, 1.7, dot( f - vec2( 0.25, -0.3 ), f - vec2( 0.25, -0.3 ) ) / 0.80 ) );
		vec3 n = vec3( f / 0.894, sqrt( 1.0 - r ) ), v = reflect( vec3( 0, 0, -1 ), n );
		vec3 sky = mix( vec3( 0.95, 0.75, 0.65 ), vec3( 0.16, 0.34, 0.86 ), smoothstep( 0.0, 0.9, v.y ) );
		vec2 g = v.xz / max( -v.y, 0.03 ) * 1.4 + vec2( t, 0.0 );
		vec3 low = mix( two * 0.7, pale, mod( floor( g.x ) + floor( g.y ), 2.0 ) );
		return mix( sky, mix( low, vec3( 0.95, 0.75, 0.65 ), exp( 3.0 * v.y ) * 0.6 ), step( v.y, 0.0 ) ) + pow( max( dot( v, normalize( vec3( -0.5, 0.7, 0.6 ) ) ), 0.0 ), 40.0 );
	}
	if( kind == 2 )                                        // no station here
	{
		vec2 c = floor( p * vec2( 60.0, 90.0 ) );
		return vec3( 0.12 + 0.80 * hash2( c + 97.0 * floor( t * 12.0 ) ).x ) * vec3( 0.92, 0.97, 1.05 );
	}
	if( kind == 3 )                                        // a printed dot that listens
	{
		vec2 c = rot( 0.45 ) * p * 13.0, id = floor( c );
		float r = 0.24 + 0.42 * heard( hash2( id + 5.0 ).x ) + 0.10 * sin( id.x * 0.7 + id.y * 0.4 + 2.0 * t );
		return mix( pale, one, smoothstep( 0.04, -0.04, length( fract( c ) - 0.5 ) - r ) );
	}
	if( kind == 4 )                                        // a wall
	{
		vec2 c = p * vec2( 5.5, 13.0 );
		c.x += 0.5 * mod( floor( c.y ), 2.0 );
		vec2 f = abs( fract( c ) - 0.5 ), h = hash2( floor( c ) + 9.0 );
		float lit = smoothstep( 0.55, 1.0, heard( h.x ) * 1.6 );
		vec3 brick = mix( vec3( 0.72, 0.24, 0.14 ), vec3( 0.86, 0.42, 0.24 ), h.y ) * ( 0.90 + 0.16 * flow( p * 50.0, 0.0 ) );
		return mix( vec3( 0.82, 0.76, 0.68 ), mix( brick, vec3( 1.0, 0.80, 0.35 ), lit ), smoothstep( 0.47, 0.44, f.x ) * smoothstep( 0.44, 0.38, f.y ) );
	}
	if( kind == 5 )                                        // the bottom of a pool
	{
		vec2 w = p * 5.0 + 0.55 * vec2( flow( p * 4.0, 1.3 * t ), flow( p * 4.0 + 7.0, 1.3 * t ) );
		float c = 1.0 - abs( flow( w, 0.9 * t ) );
		return mix( vec3( 0.02, 0.42, 0.62 ), vec3( 0.25, 0.86, 0.90 ), 0.5 + 0.4 * flow( p * 2.0, t ) ) + vec3( 0.75, 0.95, 0.85 ) * pow( max( c, 0.0 ), 9.0 );
	}
	if( kind == 6 )                                        // fur
	{
		vec2 q = p;
		float hair = 0.0;
		for( int i = 0; i < 5; ++i )
		{
			vec2 lay = vec2( 0.35 + 0.30 * flow( q * 2.0, 0.6 * t ), 1.0 );
			hair += ( 0.5 + 0.5 * flow( vec2( ( q.x * lay.y - q.y * lay.x ) * 70.0, ( q.y + q.x * lay.x ) * 6.0 ) + 13.0 * float( i ), 0.0 ) ) * 0.2;
			q += 0.013;
		}
		float spot = smoothstep( 0.02, 0.10, flow( p * 5.5 + 0.03 * hair, 0.0 ) - 0.02 );
		return mix( one, vec3( 0.13, 0.07, 0.09 ), spot * 0.92 ) * ( 0.45 + 1.0 * hair );
	}
	if( kind == 7 )                                        // slices of fruit
	{
		vec2 c = p * 3.1;
		c.x += 0.5 * mod( floor( c.y ), 2.0 );
		vec2 id = floor( c ), f = fract( c ) - 0.5, h = hash2( id + 21.0 );
		float r = length( f ), a = atan( f.y, f.x ) + ( h.x - 0.5 ) * 2.0 * t;
		int k = int( h.y * 3.0 );
		vec3 flesh = k == 0 ? vec3( 0.98, 0.56, 0.10 ) : k == 1 ? vec3( 0.97, 0.80, 0.18 ) : vec3( 0.62, 0.80, 0.20 );
		float wedge = abs( fract( a / TAU * 9.0 ) - 0.5 );
		vec3 cut = mix( pale, flesh, smoothstep( 0.47, 0.42, wedge ) * smoothstep( 0.03, 0.06, r ) * smoothstep( 0.40, 0.385, r ) );
		cut *= 0.92 + 0.12 * flow( vec2( a * 9.0, r * 24.0 ), 0.0 );
		cut = mix( cut, flesh * 0.86, smoothstep( 0.415, 0.43, r ) );
		return mix( cut, two, smoothstep( 0.455, 0.465, r ) );
	}
	if( kind == 8 )                                        // the music itself
	{
		float x = floor( p.x * 24.0 ) / 24.0, y = floor( p.y * 30.0 ) / 30.0;
		float v = heard( fract( x * 1.3 ) );
		vec3 bar = mix( vec3( 0.10, 0.90, 0.50 ), mix( vec3( 1.0, 0.80, 0.10 ), vec3( 1.0, 0.20, 0.25 ), smoothstep( 0.60, 0.90, y ) ), smoothstep( 0.35, 0.60, y ) );
		return mix( vec3( 0.05, 0.07, 0.10 ), bar, ( y < 0.10 + 0.95 * v ? 1.0 : 0.16 ) * step( 0.18, fract( p.x * 24.0 ) ) * step( 0.22, fract( p.y * 30.0 ) ) );
	}
	if( kind == 9 )                                        // zebra
		return mix( vec3( 0.07, 0.06, 0.09 ), pale, smoothstep( -0.10, 0.10, sin( 30.0 * p.y + 9.0 * flow( p * vec2( 2.6, 2.0 ), 0.5 * t ) ) ) );
	if( kind == 10 )                                       // planks
	{
		float y = floor( p.y * 7.0 );
		vec2 q = vec2( p.x * 1.3 + 7.0 * hash2( vec2( y, 3 ) ).x, p.y * 7.0 );
		float ring = sin( 26.0 * ( q.y + 0.25 * flow( q * vec2( 2.0, 1.0 ), 0.0 ) ) + 9.0 * flow( q * vec2( 1.4, 0.8 ), 0.0 ) );
		return mix( vec3( 0.52, 0.28, 0.13 ), vec3( 0.84, 0.56, 0.30 ), 0.5 + 0.35 * ring + 0.3 * ( hash2( vec2( y, 8 ) ).y - 0.5 ) ) * ( 0.55 + 0.45 * smoothstep( 0.0, 0.07, fract( q.y ) ) );
	}
	if( kind == 11 )                                       // hills on a map
	{
		float h = fbm( p * 2.2 + 3.0, 0.35 * t, 3.0, 0.0 ) * 5.0 + 0.8 * Bass, f = abs( fract( h ) - 0.5 );
		vec3 land = mix( vec3( 0.12, 0.42, 0.40 ), vec3( 0.96, 0.80, 0.46 ), clamp( 0.5 + 0.22 * floor( h ), 0.0, 1.0 ) );
		return mix( land, vec3( 0.99, 0.96, 0.88 ), smoothstep( 0.42, 0.46, f ) );
	}
	// lamps round a mirror
	vec2 c = p * 9.0, id = floor( c );
	float on = 0.35 + 0.65 * step( 0.5, fract( 0.25 * ( id.x + id.y ) - 0.5 * t ) ), r = length( fract( c ) - 0.5 );
	return one * 0.42 + vec3( 1.0, 0.82, 0.50 ) * on * ( smoothstep( 0.30, 0.24, r ) + 0.45 * exp( -9.0 * r ) );
}

float figure( vec2 p, int c )                              // a digit, or ten for a colon
{
	if( c == 10 )
		return min( length( p - vec2( 0.02, 0.26 ) ), length( p - vec2( 0.02, 0.74 ) ) ) - BOLD * 0.95;
	return glyphSDF( p, c == 0 ? 24 : c ) - BOLD;
}

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float aspect = Size.x / Size.y;
	// What it says
	int show[ 8 ], many;
	float turned[ 8 ];                                     // how many times each figure has changed: its stuff hangs on that
	float left = max( Left, 0.0 ), tick;
	bool eve = Left < 3600.0 && Left > 0.0, after = Left <= 0.0 && Left > -3600.0;
	if( after )
	{
		many = 4;
		int y = Year;
		for( int i = 3; i >= 0; --i )
			show[ i ] = y % 10, y /= 10, turned[ i ] = floor( ( -Left + float( i ) * 0.5 ) / 2.0 );
		tick = -Left;
	}
	else if( eve && left < 60.0 )
	{
		int s = int( ceil( left ) );
		many = s > 9 ? 2 : 1;
		show[ 0 ] = many == 2 ? s / 10 : s;
		show[ 1 ] = s % 10;
		turned[ 0 ] = many == 2 ? float( s / 10 ) : float( s );
		turned[ 1 ] = float( s );
		tick = 1.0 - fract( left );
	}
	else
	{
		int s = eve ? int( ceil( left ) ) : int( Now );
		int h = s / 3600, m = eve ? s / 60 : s / 60 % 60, sec = s % 60;//The last hour begins at 60:00, not at 00:00.
		many = eve ? 5 : 8;
		int v[ 8 ] = int[]( h / 10, h % 10, 10, m / 10, m % 10, 10, sec / 10, sec % 10 );
		int per[ 8 ] = int[]( 36000, 3600, 60, 600, 60, 60, 10, 1 );
		for( int i = 0; i < many; ++i )
		{
			int k = eve ? i + 3 : i;
			show[ i ] = v[ k ];
			turned[ i ] = float( s / per[ k ] );
		}
		tick = eve ? 1.0 - fract( left ) : fract( Now );
	}
	// Hours and minutes on one line, the seconds on a second one
	bool two = many == 8;
	float wide = 0.0;
	for( int i = 0; i < min( many, 5 ); ++i )
		wide += show[ i ] == 10 ? 0.44 : 1.02;
	wide -= 0.42;                                          // the last one needs no room after it
	float tall = min( ( aspect * 0.90 ) / ( wide + 2.0 * BOLD ), two ? 0.345 : 0.70 );
	tall *= 1.0 + 0.030 * Bass;
	vec2 q = p / tall + vec2( 0.5 * wide, 0.5 );
	float px = 1.0 / ( Size.y * tall );

	// Behind it one large colour with a slow pattern, another one every minute
	int minute = int( Now / 60.0 );
	int dress = after ? int( floor( -Left / 8.0 ) ) : minute;
	vec3 ground = paint( dress * 3 + 1 ), other = paint( dress * 3 + 4 + dress % 3 );
	float ray = after ? 0.5 + 0.5 * sin( atan( p.y, p.x ) * 18.0 + 0.5 * Time ) : 0.5 + 0.5 * sin( ( p.x * 0.5 + p.y ) * 34.0 + 0.4 * Time + 2.5 * flow( p * 1.5, 0.3 * Time ) );
	vec3 col = mix( ground, mix( ground, other, 0.34 ), smoothstep( 0.44, 0.56, ray ) );
	col *= 1.0 - 0.30 * dot( p, p );
	if( after )                                            // paper in the air
		for( int layer = 0; layer < 3; ++layer )
		{
			float s = 9.0 + 5.0 * float( layer );
			vec2 c = p * s + vec2( 0.6 * sin( 0.7 * Time + float( layer ) ), ( 1.1 + 0.3 * float( layer ) ) * Time * 1.6 ), id = floor( c ), h = hash2( id + 31.0 * float( layer ) );
			vec2 f = rot( TAU * h.x + 2.0 * Time * ( h.y - 0.5 ) ) * ( fract( c ) - 0.5 - 0.3 * ( h - 0.5 ) );
			f.y /= 0.25 + 0.75 * abs( cos( 3.0 * Time * ( 0.5 + h.y ) + TAU * h.x ) );
			col = mix( col, paint( int( 40.0 * h.x ) ), step( h.y, 0.55 ) * smoothstep( 0.02, -0.02, max( abs( f.x ) - 0.16, abs( f.y ) - 0.10 ) ) );
		}

	// Every figure is a thick block: first its side, then its face
	for( int i = 0; i < many; ++i )
	{
		int luck = int( mod( turned[ i ], 1000.0 ) ) * 7 + i * 5;
		int kind = ( int( mod( turned[ i ], 13.0 ) ) * 5 + i * 4 ) % 13;
		bool moves = after || turned[ i ] == turned[ many - 1 ] || many < 3;
		float jump = ( moves && i == many - 1 ) || after ? exp( -7.0 * tick ) * 0.10 : 0.0;
		// Where it stands. Added up anew for each one: kept in a table, Apple's graphics put all but the first in one place.
		vec2 at = vec2( 0.0, two ? 0.68 : 0.0 );
		for( int k = 0; k < min( i, 5 ); ++k )
			at.x += show[ k ] == 10 ? 0.44 : 1.02;
		if( i > 4 )
			at = i == 5 ? vec2( -9.0 ) : vec2( 0.5 * wide + ( i == 6 ? -0.81 : 0.21 ), -0.68 );
		vec2 f = q - at - vec2( 0.0, jump );
		if( f.x < -0.5 || f.x > 1.1 || f.y < -0.6 || f.y > 1.3 )
			continue;
		const vec2 back = vec2( 0.115, -0.115 );
		float side = 9.0;
		for( int k = 1; k <= 12; ++k )
			side = min( side, figure( f - back * float( k ) / 12.0, show[ i ] ) );
		float face = figure( f, show[ i ] );
		vec3 dark = vec3( 0.055, 0.040, 0.085 );
		col = mix( col, col * 0.52, smoothstep( 0.10, -0.06, figure( f - back * 1.9, show[ i ] ) ) );
		col = mix( col, dark, smoothstep( px, -px, side - 0.030 ) );
		col = mix( col, dark, smoothstep( px, -px, face - 0.034 ) );
		vec3 made = stuff( kind, f, luck, face );
		col = mix( col, mix( paint( 5 ), paint( luck + 2 ), 0.25 ), smoothstep( px, -px, face ) );            // a light rim, then the stuff
		col = mix( col, made, smoothstep( px, -px, face + 0.020 ) );
	}
	fragColor = vec4( col, 1.0 );
}
