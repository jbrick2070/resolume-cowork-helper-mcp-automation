#version 410 core
// Put in front of every shader in shaders/. Read-only.
const float TAU = 6.28318530718;

uvec2 pcg2( uvec2 v )
{
	v = v * 1664525u + 1013904223u;
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	v ^= v >> 16u;
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	v ^= v >> 16u;
	return v;
}

vec2 hash2( vec2 cell )
{
	return vec2( pcg2( uvec2( ivec2( cell ) ) ) ) / 4294967295.0;
}

mat2 rot( float a )
{
	float c = cos( a ), s = sin( a );
	return mat2( c, s, -s, c );
}

// Gradient noise whose gradients turn with time, each at its own rate. The field churns
// in place, where a third noise dimension would make it boil. Range is about -1..1.
float corner( vec2 cell, vec2 f, vec2 o, float t )
{
	vec2 h = hash2( cell + o );
	float a = TAU * h.x + t * mix( -1.0, 1.0, h.y );
	return dot( vec2( cos( a ), sin( a ) ), f - o );
}

float flow( vec2 p, float t )
{
	vec2 cell = floor( p ), f = p - cell;
	vec2 u = f * f * f * ( f * ( f * 6.0 - 15.0 ) + 10.0 );
	float a = corner( cell, f, vec2( 0, 0 ), t ), b = corner( cell, f, vec2( 1, 0 ), t );
	float c = corner( cell, f, vec2( 0, 1 ), t ), d = corner( cell, f, vec2( 1, 1 ), t );
	return 1.45 * mix( mix( a, b, u.x ), mix( c, d, u.x ), u.y );
}

// Octaves of flow. form 0 = plain sum, 0.5 = ridges, 1 = turbulence. The octave count is a
// float: the last octave fades in, so turning the knob never pops.
float fbm( vec2 p, float t, float octaves, float form )
{
	float sum = 0.0, amp = 0.5;
	for( int i = 0; i < 8; ++i )
	{
		float weight = clamp( octaves - float( i ), 0.0, 1.0 );
		if( weight <= 0.0 )
			break;
		float n = flow( p, t );
		float ridge = 1.0 - 2.0 * sqrt( abs( n ) );
		float turb = 2.4 * abs( n ) - 0.6;
		n = form < 0.5 ? mix( n, ridge, form * 2.0 ) : mix( ridge, turb, form * 2.0 - 1.0 );
		sum += amp * weight * n;
		amp *= 0.5;
		p = rot( 0.6 ) * p * 2.03 + 17.1;
		t *= 1.3;
	}
	return sum;
}

vec2 curl( vec2 p, float t )
{
	const float e = 0.01;
	float x = flow( p + vec2( e, 0 ), t ) - flow( p - vec2( e, 0 ), t );
	float y = flow( p + vec2( 0, e ), t ) - flow( p - vec2( 0, e ), t );
	return vec2( y, -x ) / ( 2.0 * e );
}

vec3 oklab_to_srgb( vec3 c )
{
	float l = c.x + 0.3963377774 * c.y + 0.2158037573 * c.z;
	float m = c.x - 0.1055613458 * c.y - 0.0638541728 * c.z;
	float s = c.x - 0.0894841775 * c.y - 1.2914855480 * c.z;
	l = l * l * l;
	m = m * m * m;
	s = s * s * s;
	vec3 rgb = vec3( 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
					 -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
					 -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s );
	rgb = clamp( rgb, 0.0, 1.0 );
	return mix( 12.92 * rgb, 1.055 * pow( rgb, vec3( 1.0 / 2.4 ) ) - 0.055, step( 0.0031308, rgb ) );
}

vec3 srgb_to_oklab( vec3 c )
{
	c = max( c, 0.0 );
	c = mix( c / 12.92, pow( ( c + 0.055 ) / 1.055, vec3( 2.4 ) ), step( 0.04045, c ) );
	vec3 k = pow( vec3( 0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b,
						0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b,
						0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b ), vec3( 1.0 / 3.0 ) );
	return vec3( 0.2104542553 * k.x + 0.7936177850 * k.y - 0.0040720468 * k.z,
				 1.9779984951 * k.x - 2.4285922050 * k.y + 0.4505937099 * k.z,
				 0.0259040371 * k.x + 0.7827717662 * k.y - 0.8086757660 * k.z );
}

// Five sRGB colours, dark to light, blended without going muddy.
vec3 ramp( float x, vec3 a, vec3 b, vec3 c, vec3 d, vec3 e )
{
	vec3 k[ 5 ] = vec3[ 5 ]( a, b, c, d, e );
	x = clamp( x, 0.0, 1.0 ) * 4.0;
	int i = min( int( x ), 3 );
	return oklab_to_srgb( mix( srgb_to_oklab( k[ i ] ), srgb_to_oklab( k[ i + 1 ] ), smoothstep( 0.0, 1.0, x - float( i ) ) ) );
}

float luma( vec3 c )
{
	return dot( c, vec3( 0.2126, 0.7152, 0.0722 ) );
}

// Lambert plus a small highlight, for anything with a slope. 1 = flat and unlit.
float shade( vec2 slope, float amount, float angle )
{
	vec3 n = normalize( vec3( -slope * amount, 1.0 ) );
	vec3 l = normalize( vec3( cos( angle ), sin( angle ), 1.1 ) );
	float lambert = dot( n, l ) * 1.35;
	float gloss = pow( max( dot( n, normalize( l + vec3( 0, 0, 1 ) ) ), 0.0 ), 60.0 );
	return mix( 1.0, lambert + 0.5 * gloss, clamp( amount * 4.0, 0.0, 1.0 ) );
}

// Half a code value of noise, so slow gradients do not band.
vec3 dither( vec3 c )
{
	return c + ( hash2( gl_FragCoord.xy ).x - 0.5 ) / 255.0;
}

vec4 opaque( vec3 c )
{
	return vec4( clamp( dither( c ), 0.0, 1.0 ), 1.0 );
}

float line_to( vec2 p, vec2 a, vec2 b )
{
	vec2 d = b - a;
	return length( p - a - d * clamp( dot( p - a, d ) / max( dot( d, d ), 1e-12 ), 0.0, 1.0 ) );
}

// Part of a circle, from angle a over `sweep` radians, counter-clockwise.
float arc_to( vec2 p, vec2 c, float r, float a, float sweep )
{
	p -= c;
	float t = mod( atan( p.y, p.x ) - a, TAU );
	vec2 e = r * vec2( cos( a ), sin( a ) ), f = r * vec2( cos( a + sweep ), sin( a + sweep ) );
	return t < sweep ? abs( length( p ) - r ) : min( length( p - e ), length( p - f ) );
}

// Distance to the centre line of a character, 1 high and about 0.56 wide: the digits and A E H N P R W Y, by ASCII code.
float glyph( vec2 p, int c )
{
	int n = c - 48;
	if( n == 0 )
		return abs( length( vec2( p.x, max( abs( p.y ) - 0.24, 0.0 ) ) ) - 0.26 );
	if( n == 1 )
		return min( line_to( p, vec2( 0.07, -0.5 ), vec2( 0.07, 0.5 ) ), line_to( p, vec2( 0.07, 0.5 ), vec2( -0.14, 0.34 ) ) );
	if( n == 2 )
		return min( arc_to( p, vec2( 0, 0.24 ), 0.26, -0.62, 3.6 ), min( line_to( p, vec2( 0.212, 0.089 ), vec2( -0.26, -0.5 ) ), line_to( p, vec2( -0.26, -0.5 ), vec2( 0.27, -0.5 ) ) ) );
	if( n == 3 )
		return min( arc_to( p, vec2( -0.01, 0.255 ), 0.245, -1.57, 4.1 ), arc_to( p, vec2( -0.01, -0.24 ), 0.26, -2.6, 4.17 ) );
	if( n == 4 )
		return min( line_to( p, vec2( 0.12, -0.5 ), vec2( 0.12, 0.5 ) ), min( line_to( p, vec2( 0.12, 0.5 ), vec2( -0.28, -0.2 ) ), line_to( p, vec2( -0.28, -0.2 ), vec2( 0.29, -0.2 ) ) ) );
	if( n == 5 )
		return min( arc_to( p, vec2( -0.02, -0.21 ), 0.29, -2.6, 4.9 ), min( line_to( p, vec2( 0.23, 0.5 ), vec2( -0.21, 0.5 ) ), line_to( p, vec2( -0.21, 0.5 ), vec2( -0.213, 0.006 ) ) ) );
	if( n == 7 )
		return min( line_to( p, vec2( -0.27, 0.5 ), vec2( 0.27, 0.5 ) ), line_to( p, vec2( 0.27, 0.5 ), vec2( -0.08, -0.5 ) ) );
	if( n == 8 )
		return min( abs( length( p - vec2( 0, 0.265 ) ) - 0.235 ), abs( length( p - vec2( 0, -0.235 ) ) - 0.265 ) );
	if( c == 65 )
		return min( line_to( p, vec2( -0.27, -0.5 ), vec2( 0, 0.5 ) ), min( line_to( p, vec2( 0.27, -0.5 ), vec2( 0, 0.5 ) ), line_to( p, vec2( -0.18, -0.17 ), vec2( 0.18, -0.17 ) ) ) );
	if( c == 72 || c == 78 )
		return min( min( line_to( p, vec2( -0.24, -0.5 ), vec2( -0.24, 0.5 ) ), line_to( p, vec2( 0.24, -0.5 ), vec2( 0.24, 0.5 ) ) ),
					c == 72 ? line_to( p, vec2( -0.24, 0 ), vec2( 0.24, 0 ) ) : line_to( p, vec2( -0.24, 0.5 ), vec2( 0.24, -0.5 ) ) );
	if( c == 69 )
		return min( min( line_to( p, vec2( -0.22, -0.5 ), vec2( -0.22, 0.5 ) ), line_to( p, vec2( -0.22, 0 ), vec2( 0.17, 0 ) ) ),
					line_to( vec2( p.x, abs( p.y ) ), vec2( -0.22, 0.5 ), vec2( 0.24, 0.5 ) ) );
	if( c == 80 || c == 82 )
	{
		float d = min( line_to( p, vec2( -0.22, -0.5 ), vec2( -0.22, 0.5 ) ), arc_to( p, vec2( 0.02, 0.25 ), 0.25, -0.25 * TAU, 0.5 * TAU ) );
		d = min( d, line_to( vec2( p.x, abs( p.y - 0.25 ) ), vec2( -0.22, 0.25 ), vec2( 0.02, 0.25 ) ) );
		return c == 80 ? d : min( d, line_to( p, vec2( 0.02, 0 ), vec2( 0.26, -0.5 ) ) );
	}
	if( c == 87 )
		return min( line_to( vec2( abs( p.x ), p.y ), vec2( 0.34, 0.5 ), vec2( 0.18, -0.5 ) ), line_to( vec2( abs( p.x ), p.y ), vec2( 0.18, -0.5 ), vec2( 0, 0.2 ) ) );
	if( c == 89 )
		return min( line_to( vec2( abs( p.x ), p.y ), vec2( 0.28, 0.5 ), vec2( 0 ) ), line_to( p, vec2( 0 ), vec2( 0, -0.5 ) ) );
	if( n == 9 )
		p = -p;
	return min( abs( length( p - vec2( 0, -0.23 ) ) - 0.27 ), line_to( p, vec2( -0.232, -0.092 ), vec2( 0.11, 0.5 ) ) );
}

// Distance to a whole number with `count` digits, centred.
float number( vec2 p, int n, int count )
{
	float d = 1e3;
	n = max( n, 0 );                                  // % of a negative number is anything
	p.x -= 0.5 * 0.78 * float( count - 1 );
	for( int i = 0; i < count; ++i, n /= 10, p.x += 0.78 )
		if( abs( p.x ) < 1.6 )
			d = min( d, glyph( p, 48 + n % 10 ) );
	return d;
}

in vec2 uv;
uniform vec2 Size;
uniform float T;
uniform float Drive;
uniform float Left;                      // seconds to the next local 1 January; below zero for 12 hours after it
uniform int Seconds;                     // Left rounded up, exact: a year ahead the float moves in steps of two seconds
uniform int Year;                        // the year that 1 January begins
