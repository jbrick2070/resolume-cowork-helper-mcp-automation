#version 410 core
// The water of a ripple tank: the real wave equation, a step of it. r = height, g = height one step ago, b = how strongly it has
// been moving here lately. A bar taps the water on the left with the bass, a finger above it with the middle notes.
in vec2 uv;
uniform sampler2D Last;
uniform float Bass, Mids, Highs, Time;
uniform int Round;
out vec4 next;
bool stone( vec2 p, vec2 size )// The wall with two gaps.
{
	float x = p.x - 0.40 * size.x, y = abs( p.y - 0.5 * size.y );
	return abs( x ) < 3.0 && !( abs( y - 0.115 * size.y ) < 0.042 * size.y );
}
void main()
{
	ivec2 at = ivec2( gl_FragCoord.xy );
	vec2 size = vec2( textureSize( Last, 0 ) ), p = gl_FragCoord.xy;
	vec4 s = texelFetch( Last, at, 0 );
	if( Round == 0 )
		s = vec4( 0.0 );
	if( stone( p, size ) )
	{
		next = vec4( 0.0 );
		return;
	}
	ivec2 top = ivec2( size ) - 1;
	float n = 0.0;
	const ivec2 to[ 4 ] = ivec2[ 4 ]( ivec2( 1, 0 ), ivec2( -1, 0 ), ivec2( 0, 1 ), ivec2( 0, -1 ) );
	for( int i = 0; i < 4; ++i )
	{
		ivec2 q = clamp( at + to[ i ], ivec2( 0 ), top );
		n += stone( vec2( q ) + 0.5, size ) ? s.r : texelFetch( Last, q, 0 ).r;//A wall throws the wave back.
	}
	const float C2 = 0.42;
	float h = 2.0 * s.r - s.g + C2 * ( n - 4.0 * s.r );
	//The shore: soft, so nothing comes back from the edge.
	float edge = min( min( p.x, size.x - p.x ), min( p.y, size.y - p.y ) ), soft = smoothstep( 0.0, 34.0, edge );
	h = mix( s.r * 0.90, h, 0.90 + 0.10 * soft ) * mix( 0.965, 0.9994, soft );
	float t = float( Round % 10625 ), slow = smoothstep( 0.0, 200.0, float( Round ) );//After so many rounds both waves are where they began.
	float w = 0.648 * 6.2831853 / 17.0;//A wave of 17 cells.
	if( abs( p.x - 0.075 * size.x ) < 1.5 && abs( p.y - 0.5 * size.y ) < 0.40 * size.y )
		h += slow * ( 0.050 + 0.150 * Bass ) * sin( w * t );
	if( length( p - vec2( 0.20, 0.80 ) * size ) < 3.0 )
		h += slow * 0.22 * Mids * sin( 1.6 * w * t );
	h = clamp( h, -3.0, 3.0 );
	next = vec4( h, s.r, mix( s.b, h * h, 0.012 ), 1.0 );
}
