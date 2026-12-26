// Shared by the pictures made of real stuff: what each pitch does, light that adds up as light does, and a film to catch it.
uniform float Time, Bass, Mids, Highs, SoundNow;
uniform sampler2D Sound, Past;
out vec4 fragColor;

// How loud one of the 32 pitches was, so many seconds ago: up to one. Silence is 0.
float heard( float row, float ago )
{
	return textureLod( Sound, vec2( fract( SoundNow - clamp( ago, 0.0, 0.98 ) * 0.9375 ), ( clamp( row, 0.0, 31.0 ) + 0.5 ) / 32.0 ), 0.0 ).r;
}
// The same for something that warms up and cools down.
float warmth( float row, float cool )
{
	float sum = 0.0, all = 0.0;
	for( int i = 0; i < 12; ++i )
	{
		float ago = ( float( i ) + 0.5 ) / 12.5, w = exp( -ago / cool );
		sum += w * heard( row, ago );
		all += w;
	}
	return sum / all;
}
float hash1( vec2 cell ) { return hash2( cell ).x; }
float bumps( vec2 p )
{
	vec2 c = floor( p ), f = p - c;
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( mix( hash1( c ), hash1( c + vec2( 1, 0 ) ), f.x ), mix( hash1( c + vec2( 0, 1 ) ), hash1( c + vec2( 1, 1 ) ), f.x ), f.y );
}
float rough( vec2 p, int octaves )
{
	float sum = 0.0, amp = 0.5;
	for( int i = 0; i < octaves; ++i, amp *= 0.5, p = rot( 0.65 ) * p * 2.07 + 13.7 )
		sum += amp * bumps( p );
	return sum;
}
// x = distance to the nearest site, y = to the nearest border, zw = the cell. loose: 0 a grid, 1 none. The sites wander with t.
vec2 siteOf( vec2 cell, float loose, float t ) { vec2 h = hash2( cell ); return 0.5 + 0.46 * loose * sin( t * ( 0.4 + h.yx ) + TAU * h ); }
vec4 cellsAt( vec2 p, float loose, float t )
{
	vec2 base = floor( p ), f = p - base, near = vec2( 0 ), own = vec2( 0 );
	float d1 = 1e9, border = 1e9;
	for( int i = 0; i < 9; ++i )
	{
		vec2 o = vec2( i % 3 - 1, i / 3 - 1 ), r = o + siteOf( base + o, loose, t ) - f;
		if( dot( r, r ) < d1 )
			d1 = dot( r, r ), near = o, own = r;
	}
	for( int i = 0; i < 25; ++i )
	{
		vec2 o = near + vec2( i % 5 - 2, i / 5 - 2 ), r = o + siteOf( base + o, loose, t ) - f;
		if( dot( r - own, r - own ) > 1e-5 )
			border = min( border, dot( 0.5 * ( own + r ), normalize( r - own ) ) );
	}
	return vec4( sqrt( d1 ), border, base + near );
}
// Only the nearest site of a loose heap: x = how far, yz = which.
vec3 grainAt( vec2 p )
{
	vec2 base = floor( p ), f = p - base;
	vec3 best = vec3( 1e9 );
	for( int i = 0; i < 9; ++i )
	{
		vec2 o = vec2( i % 3 - 1, i / 3 - 1 ), r = o + hash2( base + o ) - f;
		if( dot( r, r ) < best.x )
			best = vec3( dot( r, r ), base + o );
	}
	return vec3( sqrt( best.x ), best.yz );
}
// The height of the picture before stands in its fourth channel: from it comes the slope, for the price of four looks. A pixel is 1.
vec2 slopeBefore()
{
	vec2 e = 1.0 / vec2( textureSize( Past, 0 ) );
	return 0.5 * vec2( textureLod( Past, uv + vec2( e.x, 0 ), 0.0 ).a - textureLod( Past, uv - vec2( e.x, 0 ), 0.0 ).a, textureLod( Past, uv + vec2( 0, e.y ), 0.0 ).a - textureLod( Past, uv - vec2( 0, e.y ), 0.0 ).a );
}
// The shine of a lamp on something smooth (small a) or dull (large a).
float shine( vec3 n, vec3 toLamp, vec3 toEye, float a )
{
	vec3 h = normalize( toLamp + toEye );
	float d = max( dot( n, h ), 0.0 ), a2 = a * a * a * a, k = d * d * ( a2 - 1.0 ) + 1.0;
	return a2 / ( 3.1416 * k * k ) * max( dot( n, toLamp ), 0.0 ) * ( 0.04 + 0.96 * pow( 1.0 - clamp( dot( h, toEye ), 0.0, 1.0 ), 5.0 ) );
}
// What glows from heat alone: 0 is hardly red, 1 is white.
vec3 ember( float heat )
{
	heat = max( heat, 0.0 );
	return vec3( 1.0, 0.0, 0.0 ) * smoothstep( 0.0, 0.5, heat ) * heat * 2.2 + vec3( 0.0, 0.62, 0.04 ) * pow( heat, 2.4 ) * 2.0 + vec3( 0.0, 0.1, 0.9 ) * pow( heat, 5.0 ) * 1.4;
}
vec3 seaOf( float x ) { return 0.5 + 0.5 * cos( TAU * ( x + vec3( 0.0, 0.33, 0.67 ) ) ); }
// Light to screen: a soft shoulder, then the screen's own curve.
vec4 film( vec3 c, float height )
{
	c = max( c, 0.0 );
	c = c * ( 2.51 * c + 0.03 ) / ( c * ( 2.43 * c + 0.59 ) + 0.14 );
	return vec4( clamp( dither( pow( clamp( c, 0.0, 1.0 ), vec3( 1.0 / 2.2 ) ) ), 0.0, 1.0 ), height );
}
vec4 film( vec3 c ) { return film( c, 1.0 ); }
