#version 410 core
// Shared by every Path shader. No textures of noise, no borrowed noise: it is all computed here.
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

// Five ink stops, dark to light, already in OKLab. The plugin blends them on the CPU.
uniform vec3 Ramp[ 5 ];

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

vec3 ink( float x )
{
	x = clamp( x, 0.0, 1.0 ) * 4.0;
	int i = min( int( x ), 3 );
	return oklab_to_srgb( mix( Ramp[ i ], Ramp[ i + 1 ], smoothstep( 0.0, 1.0, x - float( i ) ) ) );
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

in vec2 uv;
uniform vec2 Size;
uniform float T;
uniform float Drive;
