// A house, seen from above, and the sound in it. Two loudspeakers push the air, and every step the air pushes its neighbours: the wave equation, nothing more.
// All the rest comes by itself. Walls throw the wave back, the sofa swallows it, high notes run straight through a door, and the bass bends round every corner.
// A: r the pressure, g the pressure one step ago, b how loud it has been here. B: r how far to the next wall, g to the next piece of furniture, b its number and height, a the room.
layout( location = 0 ) out vec4 a;
layout( location = 1 ) out vec4 b;

const vec4 WALL[ 27 ] = vec4[]( vec4( -0.72, -0.36, -0.52, -0.36 ), vec4( -0.40, -0.36, 0.72, -0.36 ), vec4( -0.72, 0.36, 0.72, 0.36 ), vec4( -0.72, -0.36, -0.72, 0.36 ),
	vec4( 0.72, -0.36, 0.72, 0.0 ), vec4( 0.72, 0.075, 0.72, 0.15 ), vec4( 0.72, 0.31, 0.72, 0.36 ), vec4( -0.10, -0.36, -0.10, -0.03 ), vec4( -0.10, 0.09, -0.10, 0.10 ),
	vec4( -0.72, 0.10, -0.60, 0.10 ), vec4( -0.47, 0.10, 0.0, 0.10 ), vec4( 0.09, 0.10, 0.38, 0.10 ), vec4( 0.50, 0.10, 0.72, 0.10 ),
	vec4( -0.30, 0.10, -0.30, 0.17 ), vec4( -0.30, 0.28, -0.30, 0.36 ), vec4( 0.16, 0.10, 0.16, 0.36 ),
	vec4( -0.10, -0.03, 0.0, -0.03 ), vec4( 0.09, -0.03, 0.33, -0.03 ), vec4( 0.41, -0.03, 0.54, -0.03 ), vec4( 0.65, -0.03, 0.72, -0.03 ),
	vec4( 0.28, -0.36, 0.28, -0.03 ), vec4( 0.46, -0.36, 0.46, -0.03 ),
	vec4( -0.86, -0.47, -0.52, -0.47 ), vec4( -0.40, -0.47, 0.86, -0.47 ), vec4( -0.86, -0.47, -0.86, 0.47 ), vec4( -0.86, 0.47, 0.86, 0.47 ), vec4( 0.86, -0.47, 0.86, 0.10 ) );
// Two plain tables: with one table of structs Apple's compiler breaks down, and the picture is then drawn without the graphics card.
const vec4 THING[ 21 ] = vec4[]( vec4( -0.708, -0.305, -0.664, -0.250 ), vec4( -0.708, -0.010, -0.664, 0.045 ), vec4( -0.700, -0.215, -0.645, -0.045 ), vec4( -0.31, -0.350, -0.13, -0.290 ), vec4( -0.27, -0.262, -0.17, -0.225 ),
	vec4( -0.708, 0.310, -0.42, 0.350 ), vec4( -0.362, 0.305, -0.312, 0.350 ), vec4( -0.16, 0.195, 0.03, 0.270 ), vec4( 0.23, 0.185, 0.49, 0.295 ), vec4( 0.07, -0.350, 0.20, -0.180 ),
	vec4( -0.090, -0.340, -0.050, -0.200 ), vec4( 0.298, -0.350, 0.442, -0.285 ), vec4( 0.680, -0.340, 0.710, -0.080 ), vec4( 0.50, -0.350, 0.64, -0.300 ), vec4( -0.835, 0.10, -0.755, 0.18 ),
	vec4( -0.840, 0.31, -0.750, 0.40 ), vec4( -0.830, -0.38, -0.760, -0.31 ), vec4( 0.755, -0.36, 0.840, -0.275 ), vec4( 0.765, -0.12, 0.830, -0.055 ), vec4( 0.10, 0.385, 0.165, 0.450 ),
	vec4( -0.32, 0.385, -0.255, 0.450 ) );
const vec2 SHAPE[ 21 ] = vec2[]( vec2( 0.080, 0.003 ), vec2( 0.080, 0.003 ), vec2( 0.036, 0.004 ), vec2( 0.030, 0.014 ), vec2( 0.014, 0.004 ), vec2( 0.036, 0.003 ), vec2( 0.072, 0.004 ),
	vec2( 0.030, 0.030 ), vec2( 0.034, 0.026 ), vec2( 0.024, 0.010 ), vec2( 0.072, 0.003 ), vec2( 0.024, 0.024 ), vec2( 0.072, 0.002 ), vec2( 0.034, 0.004 ),
	vec2( 0.060, 0.038 ), vec2( 0.080, 0.042 ), vec2( 0.055, 0.034 ), vec2( 0.070, 0.041 ), vec2( 0.050, 0.032 ), vec2( 0.050, 0.032 ), vec2( 0.050, 0.032 ) );                     // how high, how round
const vec4 ROOM[ 8 ] = vec4[]( vec4( -0.72, -0.36, -0.10, 0.10 ), vec4( -0.72, 0.10, -0.30, 0.36 ), vec4( -0.30, 0.10, 0.16, 0.36 ), vec4( 0.16, 0.10, 0.72, 0.36 ), vec4( -0.10, -0.03, 0.72, 0.10 ),
	vec4( -0.10, -0.36, 0.28, -0.03 ), vec4( 0.28, -0.36, 0.46, -0.03 ), vec4( 0.46, -0.36, 0.72, -0.03 ) );

float box( vec2 p, vec4 r )
{
	vec2 d = abs( p - 0.5 * ( r.xy + r.zw ) ) - 0.5 * ( r.zw - r.xy );
	return length( max( d, 0.0 ) ) + min( max( d.x, d.y ), 0.0 );
}
vec4 house( vec2 p )
{
	float wall = 9.0, near_ = 9.0, what = 0.0, room = 0.0;
	for( int i = 0; i < 27; ++i )
		wall = min( wall, box( p, WALL[ i ] ) - ( i < 22 ? 0.0075 : 0.0050 ) );
	for( int i = 0; i < 21; ++i )
	{
		float d = box( p, THING[ i ] + SHAPE[ i ].y * vec4( 1, 1, -1, -1 ) ) - SHAPE[ i ].y;
		if( d < near_ )
			near_ = d, what = float( i ) + SHAPE[ i ].x;
	}
	for( int i = 0; i < 8; ++i )
		if( p.x > ROOM[ i ].x && p.x <= ROOM[ i ].z && p.y > ROOM[ i ].y && p.y <= ROOM[ i ].w )
			room = float( i + 1 );
	return vec4( wall, near_, what, room );
}
vec2 place( ivec2 at ) { return ( ( vec2( at ) + 0.5 ) / vec2( World ) - 0.5 ) * vec2( float( World.x ) / float( World.y ), 1.0 ); }

void main()
{
	ivec2 at = ivec2( gl_FragCoord.xy );
	vec2 p = place( at );
	if( Round < 2 )
	{
		a = vec4( 0.0 );
		b = house( p );
		return;
	}
	vec4 old = texelFetch( A, at, 0 );
	b = texelFetch( B, at, 0 );
	if( b.r < 0.0 )
	{
		a = vec4( 0.0 );
		return;
	}
	const ivec2 side[ 4 ] = ivec2[]( ivec2( 1, 0 ), ivec2( -1, 0 ), ivec2( 0, 1 ), ivec2( 0, -1 ) );
	float sum = 0.0, loud = 0.0;
	for( int i = 0; i < 4; ++i )
	{
		ivec2 n = inside( at + side[ i ] );
		vec4 v = texelFetch( B, n, 0 ).r < 0.0 ? old : texelFetch( A, n, 0 );          // a wall does not give way: it throws the wave back
		sum += v.r;
		loud += v.b;
	}
	float now = 2.0 * old.r - old.g + 0.36 * ( sum - 4.0 * old.r );
	// Two loudspeakers. Low, middle and high have the wave lengths they have: from as long as a room to as short as a hand
	float low = heard( 0.08 ), mid = heard( 0.45 ), high = heard( 0.82 );
	float push = ( 0.20 * smoothstep( 0.2, 1.0, sin( 1.9 * Time ) ) + 0.90 * low ) * sin( TAU * float( Round % 112 ) / 112.0 ) + 0.75 * mid * sin( TAU * float( Round % 44 ) / 44.0 ) + 0.80 * high * sin( TAU * float( Round % 20 ) / 20.0 );
	float cone_ = exp( -dot( p - vec2( -0.652, -0.278 ), p - vec2( -0.652, -0.278 ) ) * 9000.0 ) + exp( -dot( p - vec2( -0.652, 0.018 ), p - vec2( -0.652, 0.018 ) ) * 9000.0 );
	now += 0.26 * push * cone_;
	// What swallows sound: a little everywhere, the furniture more, and beyond the fence there is nothing that sends it back
	vec2 rim = min( gl_FragCoord.xy, vec2( World ) - gl_FragCoord.xy );
	float keep = 0.9962 - ( b.g < 0.0 ? 0.03 : 0.0 ) - 0.10 * smoothstep( 14.0, 0.0, min( rim.x, rim.y ) );
	now = clamp( ( now - old.r ) * keep + old.r * ( 0.9988 - ( 1.0 - keep ) * 0.5 ), -4.0, 4.0 );
	a = vec4( now, old.r, mix( old.b, 0.25 * loud, 0.6 ) * 0.9975 + 0.012 * now * now, 1.0 );
}
