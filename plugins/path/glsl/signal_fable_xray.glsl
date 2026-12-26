#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;
uniform sampler2D State;

const float PI = 3.14159265;

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
// Four cells of the sound picture in one read: the mean of the ages `age` and `age + 1` in the rows `row` and `row + 1`.
// The read falls on the corner where the four cells meet, so a host that filters the sound picture gives their mean.
// Where the two columns lie on either side of the picture's edge they are read one by one: the picture need not wrap.
float four( int age, int row )
{
	int c = ( head() - age - 1 + 128 ) % 64;
	float y = ( float( row ) + 1.0 ) / 32.0;
	if( c == 63 )
		return 0.5 * ( texture( Sound, vec2( 63.5 / 64.0, y ) ).r + texture( Sound, vec2( 0.5 / 64.0, y ) ).r );
	return texture( Sound, vec2( ( float( c ) + 1.0 ) / 64.0, y ) ).r;
}

// ---------------------------------------------------------------- the pose (the same text as in 11_a_hand_in_three_times.sim.glsl)
float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float wander( float t, uint seed )
{
	float i = floor( t ), f = t - i;
	f = f * f * ( 3.0 - 2.0 * f );
	uint n = uint( int( i ) ) + seed * 7919U;
	return mix( hash( n ), hash( n + 1U ), f );
}
// A value that holds for most of a period and then glides to its next one: a change of posture.
float settle( uint seed, float period, float t )
{
	float k = floor( t / period ), f = smoothstep( 0.68, 1.0, t / period - k );
	uint n = uint( int( k ) ) + seed * 104729U;
	return mix( hash( n ), hash( n + 1U ), f );
}

// Millimetres, in the palm's own frame: x toward the thumb, y toward the fingertips, z out of the back of the hand.
// Finger 0 is the thumb, 4 the little finger. ROOT: where each metacarpal begins. LONG: the lengths of its bones.
// FAN: how the metacarpals spread from the wrist, in degrees.
const vec3 ROOT[ 5 ] = vec3[ 5 ]( vec3( 27.5, 25.5, -6.0 ), vec3( 13.0, 31.0, 0.0 ), vec3( 2.5, 33.8, 1.5 ), vec3( -8.5, 32.8, 0.0 ), vec3( -18.5, 30.0, -3.0 ) );
const vec4 LONG[ 5 ] = vec4[ 5 ]( vec4( 45.0, 32.0, 23.0, 0.0 ), vec4( 66.0, 40.0, 23.0, 17.0 ), vec4( 65.0, 45.0, 27.0, 18.0 ), vec4( 57.0, 41.0, 26.0, 18.0 ), vec4( 53.0, 33.0, 19.0, 16.0 ) );
const float FAN[ 5 ] = float[ 5 ]( 40.0, 9.0, 1.5, -8.0, -16.0 );
vec3 knuckle( int f ) { float fan = radians( FAN[ f ] ); return ROOT[ f ] + LONG[ f ].x * vec3( sin( fan ), cos( fan ), 0.0 ); }
// How thick the flesh of a finger is round its first bone.
float fat( int f ) { return f == 0 ? 11.0 : f == 1 ? 9.5 : f == 2 ? 10.0 : f == 3 ? 9.3 : 8.0; }

// Each finger listens to its own band of pitch, the thumb lowest. The bands overlap, so a neighbour follows a little:
// the ring finger never moves alone. FIRST is the lowest row of a band, BAND the weight of each pair of rows above it,
// EAGER makes up for high sounds being fainter.
const int FIRST[ 5 ] = int[ 5 ]( 3, 5, 9, 13, 19 ), TAPS[ 5 ] = int[ 5 ]( 3, 4, 5, 6, 6 );
const float BAND[ 30 ] = float[ 30 ](
	1.00, 1.00, 0.45, 0.00, 0.00, 0.00,
	0.25, 0.80, 1.00, 0.50, 0.00, 0.00,
	0.25, 0.70, 1.00, 0.60, 0.20, 0.00,
	0.28, 0.56, 0.80, 0.80, 0.40, 0.20,
	0.20, 0.52, 0.65, 0.65, 0.52, 0.39 );
const float EAGER[ 5 ] = float[ 5 ]( 1.0, 1.0, 1.0, 1.15, 1.5 );
// A finger has weight: it answers what its band held over a fifth of a second, most of all a twentieth of a second
// before. A tired finger answers later.
const float FRESH[ 6 ] = float[ 6 ]( 0.184, 0.264, 0.223, 0.159, 0.104, 0.066 ), TIRED[ 6 ] = float[ 6 ]( 0.08, 0.14, 0.20, 0.22, 0.20, 0.16 );

// How far finger f was pressed down, `age` sixtieths of a second ago: 1 is all the way, below 0 it is lifted.
// It strikes at a note, eases while the note is held and lifts a little when the note has gone: what counts is how
// much louder its band is than it was on average over the half second before. So the hand stays open and keeps
// moving in a loud passage as well.
float press( int f, int age, float tired )
{
	float quick = 0.0, usual = 0.0;
	for( int k = 0; k < 14; ++k )
	{
		float column = 0.0;
		for( int i = 0; i < TAPS[ f ]; ++i )
			column += BAND[ 6 * f + i ] * four( age + 2 * k, FIRST[ f ] + 2 * i );
		usual += column * min( 1.0, float( 14 - k ) / 4.5 );
		if( k < 6 )
			quick += mix( FRESH[ k ], TIRED[ k ], tired ) * column;
	}
	float x = EAGER[ f ] * ( 3.2 * quick - 0.18 * usual );
	x *= inversesqrt( 1.0 + x * x );
	return x * ( 0.65 + 0.35 * x );
}
// The slow things the whole hand takes from the sound at an age. x: how much low sound there was. With `whole`, which
// only the simulation pass can afford, also y: where the pitch lay, -1 low to 1 high, and z: how much sounded at all.
vec3 mood( int age, bool whole )
{
	float low = 0.0, all = 0.0, where = 0.0;
	for( int k = 0; k < 6; ++k )
		low += ( 0.5 - 0.5 * cos( 2.0 * PI * ( float( k ) + 0.5 ) / 6.0 ) ) * ( four( age + 2 * k, 3 ) + four( age + 2 * k, 5 ) );
	low = 1.0 - exp( -0.7 * low );
	if( !whole )
		return vec3( low, 0.0, low );
	for( int k = 0; k < 12; ++k )
	{
		float w = 0.5 - 0.5 * cos( 2.0 * PI * ( float( k ) + 0.5 ) / 12.0 );
		for( int i = 0; i < 14; ++i )
		{
			float v = w * four( age + 2 * k, 3 + 2 * i );
			all += v;
			where += v * float( i );
		}
	}
	return vec3( low, clamp( ( where / max( all, 1.0e-4 ) - 6.0 ) / 4.0, -1.0, 1.0 ) * smoothstep( 0.1, 1.2, all ), 1.0 - exp( -0.3 * all ) );
}
// How bright each gun burns: the red one follows the low sounds of the last half second, the green one the middle
// sounds, the blue one the high sounds. Never dark: a hand that does not move is white, tinted by what sounds.
vec3 guns()
{
	vec3 sum = vec3( 0.0 );
	for( int k = 0; k < 14; ++k )
		sum += ( 0.5 - 0.5 * cos( 2.0 * PI * ( float( k ) + 0.5 ) / 14.0 ) ) * vec3( four( 2 * k, 3 ) + four( 2 * k, 5 ),
			four( 2 * k, 9 ) + four( 2 * k, 13 ) + four( 2 * k, 17 ), four( 2 * k, 21 ) + four( 2 * k, 25 ) + four( 2 * k, 29 ) );
	return 0.78 + 0.22 * ( 1.0 - exp( -vec3( 0.5, 0.35, 0.7 ) * sum ) );
}

// Now and then one of the two older moments falls further behind, up to a second and a half, and catches up again:
// then the three hands part even where no sound moves them. Only what the clock moves can lag so far.
float stray( int moment )
{
	if( moment == 0 )
		return 0.0;
	float x = wander( Time / 13.0, 40U + uint( moment ) );
	return 1.5 * smoothstep( 0.55, 0.9, x );
}

mat3 turnX( float a ) { float c = cos( a ), s = sin( a ); return mat3( 1.0, 0.0, 0.0, 0.0, c, s, 0.0, -s, c ); }
mat3 turnY( float a ) { float c = cos( a ), s = sin( a ); return mat3( c, 0.0, -s, 0.0, 1.0, 0.0, s, 0.0, c ); }
mat3 turnZ( float a ) { float c = cos( a ), s = sin( a ); return mat3( c, s, 0.0, -s, c, 0.0, 0.0, 0.0, 1.0 ); }

// The hand as a whole at one moment: where the wrist is, how the forearm and the palm are turned, and the posture the
// fingers rest in. In millimetres as the viewer sees it: x to the right of the forearm, y along it, z toward the viewer.
struct Frame
{
	mat3 palm, arm;
	vec3 wrist;
	float t, spread, curl, cascade, tuck, tired, figure;
};
Frame frame( float t, vec3 feel, float tired )
{
	Frame h;
	h.t = t;
	h.tired = tired;
	//The viewer's place drifts slowly, so that the bones cross and uncross. It is the same for all three moments.
	vec2 view = vec2( 0.20 * sin( Time * 2.0 * PI / 97.0 ), 0.30 * sin( Time * 2.0 * PI / 71.0 + 1.0 ) );
	//Every two minutes and a third the hand turns over.
	float turn = PI * ( mod( floor( t / 140.0 ), 2.0 ) + smoothstep( 0.90, 1.0, fract( t / 140.0 ) ) );
	float roll = view.y + 0.55 * ( wander( t / 7.0, 11U ) - 0.5 ) + turn;
	//The whole arm swings from the elbow toward the pitch that sounds, as a hand travels along a keyboard.
	float sway = 0.12 * ( wander( t / 9.0, 12U ) - 0.5 ) + 0.04 * feel.y;
	h.arm = turnZ( sway ) * turnX( view.x ) * turnY( roll );
	vec3 elbow = vec3( 0.0, -260.0, 0.0 );
	h.wrist = elbow - turnZ( sway ) * elbow + vec3( 0.0, 16.0 * ( wander( t / 19.0, 15U ) - 0.5 ), 0.0 );
	//The wrist leans the same way, and nods to low sounds.
	float lean = 0.34 * ( wander( t / 5.0, 13U ) - 0.5 ) + 0.10 * feel.y;
	float bend = 0.10 + 0.45 * ( wander( t / 6.0, 14U ) - 0.5 ) + 0.16 * feel.x + 0.08 * tired;
	h.palm = h.arm * turnZ( lean ) * turnX( -bend );
	h.spread = 0.25 + 0.5 * settle( 21U, 23.0, t ) + 0.35 * feel.z;
	h.curl = 0.08 + 0.45 * settle( 22U, 31.0, t ) * settle( 23U, 19.0, t ) + 0.12 * tired;
	h.cascade = 0.30 * settle( 24U, 41.0, t );
	h.tuck = settle( 25U, 27.0, t );
	h.figure = smoothstep( 0.35, 0.75, wander( t / 8.0, 26U ) );
	return h;
}
// The four points of one finger at that moment: knuckle, middle joint, end joint, tip (the thumb: the root of its
// metacarpal, knuckle, joint, tip). The end joint follows the middle joint at two thirds, as the tendons make it.
void finger( int f, Frame h, float down, out vec3 a, out vec3 b, out vec3 c, out vec3 e )
{
	float tremor = ( 0.004 + 0.035 * h.tired ) * ( wander( 9.0 * h.t, 31U + uint( f ) ) - 0.5 );
	float breath = 0.035 * sin( 0.62 * h.t + 1.3 * float( f ) );
	//Left alone, the fingers try a slow figure of their own now and then: one after another, from the little finger.
	float idle = sin( 1.1 * h.t - 0.8 * float( f ) );
	down = down * ( 1.0 - 0.3 * h.tired ) + 0.45 * h.figure * idle * idle * idle * idle;
	if( f == 0 )
	{
		//The thumb lies in another plane and bends about another axis: it closes across the palm.
		float side = radians( mix( 44.0, 24.0, 0.6 * down + 0.4 * h.tuck ) ) + 0.5 * breath, drop = radians( mix( -18.0, -40.0, 0.7 * down + 0.3 * h.tuck ) );
		vec3 fore = vec3( sin( side ) * cos( drop ), cos( side ) * cos( drop ), sin( drop ) );
		vec3 ref = vec3( -0.75, -0.25, -0.60 ), under = normalize( ref - fore * dot( ref, fore ) );
		float a1 = 0.12 + 0.25 * h.tuck + 0.40 * down + tremor, a2 = 0.15 + 0.30 * h.tuck + 0.55 * max( down, 0.0 ) + breath;
		a = ROOT[ 0 ];
		b = a + LONG[ 0 ].x * fore;
		c = b + LONG[ 0 ].y * ( fore * cos( a1 ) + under * sin( a1 ) );
		e = c + LONG[ 0 ].z * ( fore * cos( a1 + a2 ) + under * sin( a1 + a2 ) );
	}
	else
	{
		float curl = min( h.curl + h.cascade * float( f - 1 ) / 3.0, 0.6 ) + breath, deep = down * ( 1.0 - 0.35 * curl );
		float a1 = 0.06 + 0.42 * curl + 0.70 * deep + tremor, a2 = 0.16 + 0.75 * curl + 0.42 * deep, a3 = 0.67 * a2;
		//Spread fingers close as they bend.
		float splay = 0.55 * radians( FAN[ f ] ) + radians( 9.0 ) * h.spread * ( 1.5 - float( f ) ) * ( 1.0 - 0.7 * smoothstep( 0.3, 1.2, a1 ) );
		vec3 fore = vec3( sin( splay ), cos( splay ), 0.0 ), under = vec3( 0.0, 0.0, -1.0 );
		a = knuckle( f );
		b = a + LONG[ f ].y * ( fore * cos( a1 ) + under * sin( a1 ) );
		c = b + LONG[ f ].z * ( fore * cos( a1 + a2 ) + under * sin( a1 + a2 ) );
		e = c + LONG[ f ].w * ( fore * cos( a1 + a2 + a3 ) + under * sin( a1 + a2 + a3 ) );
	}
	a = h.wrist + h.palm * a;
	b = h.wrist + h.palm * b;
	c = h.wrist + h.palm * c;
	e = h.wrist + h.palm * e;
}

// ---------------------------------------------------------------- what the simulation pass keeps
// Its picture is 960 x 360. On the left, sixteen moments of the camera: four tiles of 320 x 180, one moment in each
// channel. On the right the plate (240 x 180): the warmth the fingertips have left and the faint exposure of where the
// fingers have been. Below it single cells that hold numbers: row 0 the slow things, rows 1 to 3 the hand at its three moments.
const ivec2 CELLS = ivec2( 648, 200 );
const vec4 WARM = vec4( 648.0, 4.0, 240.0, 180.0 ), FIELD = vec4( -210.0, -20.0, 420.0, 315.0 );
bool live;//Is there a simulation pass?
vec4 cell( int i, int row ) { return texelFetch( State, CELLS + ivec2( i, row ), 0 ); }

// ---------------------------------------------------------------- the radiograph
const float SHELL = 0.23, SPONGE = 0.030, MARROW = 0.006;//How much a millimetre of hard bone, spongy bone and marrow stops of the rays.
float fuzz, fine;//Half the width of the film's unsharpness in millimetres, and how well the picture shows fine grain.

// How much of a round bar of radius r the ray passes through, at the distance d from its middle. The edge is
// softened over the film's unsharpness, exactly: this is the mean of the true value over that width.
float thick( float r, float d )
{
	float inside = r - abs( d );
	vec2 x = max( vec2( inside + fuzz, inside - fuzz ), 0.0 );
	return 2.0 * sqrt( max( r + abs( d ), 0.0 ) ) * ( x.x * sqrt( x.x ) - x.y * sqrt( x.y ) ) / ( 3.0 * fuzz );
}
// The fine mesh inside spongy bone, drawn out along the bone: -1 to 1.
float weave( vec2 x ) { return sin( 1.7 * x.x + 2.1 * sin( 2.3 * x.y ) ) * sin( 3.4 * x.y + 1.6 * sin( 1.3 * x.x + 1.0 ) ); }

// How thick a bone is at its near end and at its waist, and half the width of the head at its far end.
// Kinds: 0 metacarpal, 1 first, 2 second, 3 last bone of a finger.
vec3 girth( int f, int kind )
{
	vec3 g = kind == 0 ? vec3( 6.6, 4.2, 7.0 ) : kind == 1 ? vec3( 7.7, 4.5, 5.3 ) : kind == 2 ? vec3( 6.4, 3.8, 4.5 ) : vec3( 5.2, 2.5, 3.3 );
	if( f == 0 && kind == 0 )
		g = vec3( 7.3, 4.6, 6.5 );
	return g * ( f == 0 ? 1.14 : f == 1 ? 1.0 : f == 2 ? 1.04 : f == 3 ? 0.95 : 0.84 );
}

// One long bone, as the rays see it. It is drawn in its own two measures, along and across, and squeezed along as it
// leans toward the viewer; the rays then pass through more of it, so it grows brighter. It widens to a base at the
// near end, which is hollowed round the head it turns on (`before` is that head's radius), and swells to a rounded
// head at the far end. ends: how long the widening is, how long the swelling, and how slanted the near end.
float bone( vec2 p, vec3 a, vec3 b, float len, vec3 g, float before, vec3 ends )
{
	vec2 along = b.xy - a.xy;
	float seen = length( along ), lean = max( seen / len, 0.25 );
	along /= max( seen, 1.0e-3 );
	vec2 q = p - a.xy;
	float v = along.x * q.y - along.y * q.x, s = dot( q, along ) / lean - ends.z * v;
	if( abs( v ) > max( g.x, g.z ) + fuzz || s < -1.0 || s > len + 0.75 * g.z + 1.0 )
		return 0.0;
	//The outline: base, waist, and a head that ends in a flattened dome.
	float flare = 1.0 - smoothstep( 0.0, 1.0, s / ends.x ), knob = smoothstep( len - ends.y, len - 0.1 * ends.y, s );
	float w = g.y + ( g.x - g.y ) * flare * flare + ( g.z - g.y ) * knob;
	float dome = clamp( ( len + 0.75 * g.z - s ) / ( 0.95 * g.z ), 0.0, 1.0 ), corner = clamp( ( s - 0.35 * before ) / 1.8, 0.0, 1.0 );
	w *= sqrt( dome * ( 2.0 - dome ) ) * sqrt( corner * ( 2.0 - corner ) );
	//Hard walls and marrow in the shaft, a thin skin over spongy bone at both ends.
	float shaft = smoothstep( 0.25, 0.85, s / ends.x ) * ( 1.0 - smoothstep( len - 1.2 * ends.y, len - 0.5 * ends.y, s ) );
	float wall = mix( 0.5, 0.42 * g.y, shaft ), mesh = 1.0 + 0.32 * fine * weave( vec2( s, v ) + 7.0 * g.xy );
	float outer = thick( w, v ), inner = thick( max( w - wall, 0.0 ), v );
	float body = ( SHELL * ( outer - inner ) + mix( SPONGE * mesh, MARROW, shaft ) * inner ) * min( 1.0 / lean, 2.2 );
	//The base is a shallow cup: it thins toward the head it sits on, without a gap drawn round it.
	if( before > 0.0 )
		body *= smoothstep( 0.55 * before, before + 1.5, length( q ) + 0.3 * abs( v ) );
	return body;
}
// A small round bone.
float bead( vec2 p, vec3 c, float r )
{
	float d = length( p - c.xy );
	return SHELL * ( thick( r, d ) - thick( r - 0.5, d ) ) + SPONGE * thick( r - 0.5, d );
}

// Where the straight-on ray at p enters and leaves a round-ended rod from a to b (depths; y < x: it misses).
vec2 rod( vec2 p, vec3 a, vec3 b, float r )
{
	vec3 ab = b - a;
	float len = length( ab );
	vec3 n = ab / len;
	vec2 q = p - a.xy;
	float u = dot( q, n.xy ), qq = dot( q, q );
	float A = max( 1.0 - n.z * n.z, 1.0e-5 ), B = -u * n.z, C = qq - u * u - r * r, h = B * B - A * C;
	if( h <= 0.0 )
		return vec2( 1.0e9, -1.0e9 );
	h = sqrt( h );
	float t0 = ( -B - h ) / A, t1 = ( -B + h ) / A, y0 = u + t0 * n.z, y1 = u + t1 * n.z;
	vec2 qb = q - ab.xy;
	float capA = sqrt( max( r * r - qq, 0.0 ) ), capB = sqrt( max( r * r - dot( qb, qb ), 0.0 ) );
	float near = y0 < 0.0 ? -capA : y0 > len ? ab.z - capB : t0, far = y1 < 0.0 ? capA : y1 > len ? ab.z + capB : t1;
	if( far <= near )
		return vec2( 1.0e9, -1.0e9 );
	return a.z + vec2( near, far );
}
// The same for a ray o + t d given in a body's own frame.
vec2 rodIn( vec3 o, vec3 d, vec3 a, vec3 b, float r )
{
	vec3 ab = b - a, oa = o - a;
	float len = length( ab );
	vec3 n = ab / len;
	float dn = dot( d, n ), on = dot( oa, n ), od = dot( oa, d ), oo = dot( oa, oa );
	float A = max( 1.0 - dn * dn, 1.0e-5 ), B = od - on * dn, C = oo - on * on - r * r, h = B * B - A * C;
	if( h <= 0.0 )
		return vec2( 1.0e9, -1.0e9 );
	h = sqrt( h );
	float t0 = ( -B - h ) / A, t1 = ( -B + h ) / A, y0 = on + t0 * dn, y1 = on + t1 * dn;
	vec3 ob = oa - ab;
	float bd = dot( ob, d ), capA = sqrt( max( od * od - oo + r * r, 0.0 ) ), capB = sqrt( max( bd * bd - dot( ob, ob ) + r * r, 0.0 ) );
	float near = y0 < 0.0 ? -od - capA : y0 > len ? -bd - capB : t0, far = y1 < 0.0 ? -od + capA : y1 > len ? -bd + capB : t1;
	if( far <= near )
		return vec2( 1.0e9, -1.0e9 );
	return vec2( near, far );
}
vec2 join( vec2 a, vec2 b ) { return vec2( min( a.x, b.x ), max( a.y, b.y ) ); }

// A slab with rounded edges: everything within r of a flat six-cornered plate. The ray is given in the plate's frame.
vec2 slab( vec3 o, vec3 d, vec2 c[ 6 ], float r )
{
	float dz = abs( d.z ) < 1.0e-4 ? 1.0e-4 : d.z, ta = ( -r - o.z ) / dz, tb = ( r - o.z ) / dz;
	vec2 inside = vec2( min( ta, tb ), max( ta, tb ) ), all = vec2( 1.0e9, -1.0e9 );
	for( int i = 0; i < 6; ++i )
	{
		vec2 from = c[ i ], to = c[ ( i + 1 ) % 6 ], e = to - from, w = o.xy - from;
		float f0 = e.x * w.y - e.y * w.x, f1 = e.x * d.y - e.y * d.x;
		if( f1 > 1.0e-6 )
			inside.x = max( inside.x, -f0 / f1 );
		else if( f1 < -1.0e-6 )
			inside.y = min( inside.y, -f0 / f1 );
		else if( f0 < 0.0 )
			inside = vec2( 1.0e9, -1.0e9 );
		all = join( all, rodIn( o, d, vec3( from, 0.0 ), vec3( to, 0.0 ), r ) );
	}
	if( inside.y > inside.x )
		all = join( all, inside );
	return all;
}

// One of the eight small bones of the wrist: a rounded pebble, given in the palm's frame.
float pebble( vec3 o, vec3 d, vec3 c, vec3 size, float turn )
{
	float cs = cos( turn ), sn = sin( turn );
	vec3 w = o - c;
	w = vec3( cs * w.x + sn * w.y, cs * w.y - sn * w.x, w.z ) / size;
	vec3 e = vec3( cs * d.x + sn * d.y, cs * d.y - sn * d.x, d.z ) / size;
	float A = dot( e, e ), B = dot( w, e ), C = dot( w, w ) - 1.0, h = B * B - A * C;
	if( h <= 0.0 )
		return 0.0;
	float whole = 2.0 * sqrt( h ) / A, core = 2.0 * sqrt( max( h - 0.2 * A, 0.0 ) ) / A;
	return 0.6 * SHELL * ( whole - core ) + SPONGE * ( 1.0 + 0.32 * fine * weave( o.yx + 3.0 * c.xy ) ) * core;
}

// How far p is from the line from a to b.
float away( vec2 p, vec2 a, vec2 b )
{
	vec2 ab = b - a, ap = p - a;
	return length( ap - ab * clamp( dot( ap, ab ) / dot( ab, ab ), 0.0, 1.0 ) );
}

const vec2 PALM[ 6 ] = vec2[ 6 ]( vec2( 17.0, -4.0 ), vec2( 22.0, 92.0 ), vec2( 4.0, 97.0 ), vec2( -16.0, 88.0 ), vec2( -30.0, 77.0 ), vec2( -17.0, -4.0 ) );
const vec2 ARM[ 6 ] = vec2[ 6 ]( vec2( 20.0, -60.0 ), vec2( 16.0, 0.0 ), vec2( -16.0, 0.0 ), vec2( -20.0, -60.0 ), vec2( -30.0, -360.0 ), vec2( 30.0, -360.0 ) );

// One finger from its four points: x what its three bones stop, y the millimetres of its flesh that stand out of the palm.
vec2 digit( vec2 p, int f, vec3 a, vec3 b, vec3 c, vec3 e, vec2 body, mat3 palm )
{
	float hard, wide = fat( f );
	vec2 through;
	vec3 ends = vec3( 0.45, 0.30, 0.0 );
	if( f == 0 )
	{
		hard = bone( p, a, b, LONG[ 0 ].x, girth( 0, 0 ), 0.0, ends * LONG[ 0 ].x );
		hard += bone( p, b, c, LONG[ 0 ].y, girth( 0, 1 ), girth( 0, 0 ).z, ends * LONG[ 0 ].y );
		hard += bone( p, c, e, LONG[ 0 ].z, girth( 0, 3 ), girth( 0, 1 ).z, ends * LONG[ 0 ].z );
		//Two seed-like bones lie in the tendons under the thumb's knuckle.
		vec3 fore = normalize( b - a ), ref = palm * vec3( -0.75, -0.25, -0.60 ), under = normalize( ref - fore * dot( ref, fore ) ), side = cross( fore, under );
		hard += bead( p, b - 1.5 * fore + 6.5 * under + 4.0 * side, 2.4 ) + bead( p, b - 1.0 * fore + 6.5 * under - 3.6 * side, 2.0 );
		through = join( rod( p, a, b, 13.5 ), rod( p, b, c, wide ) );
		through = join( through, rod( p, c, mix( c, e, 1.0 - 5.0 / LONG[ 0 ].z ), 0.84 * wide ) );
	}
	else
	{
		hard = bone( p, a, b, LONG[ f ].y, girth( f, 1 ), girth( f, 0 ).z, ends * LONG[ f ].y );
		hard += bone( p, b, c, LONG[ f ].z, girth( f, 2 ), girth( f, 1 ).z, ends * LONG[ f ].z );
		hard += bone( p, c, e, LONG[ f ].w, girth( f, 3 ), girth( f, 2 ).z, ends * LONG[ f ].w );
		through = join( rod( p, a, b, wide ), rod( p, b, c, 0.89 * wide ) );
		through = join( through, rod( p, c, mix( c, e, 1.0 - 4.0 / LONG[ f ].w ), 0.76 * wide ) );
	}
	return vec2( hard, max( through.y - through.x, 0.0 ) - max( min( through.y, body.y ) - max( through.x, body.x ), 0.0 ) );
}

// What the hand stopped of the rays at p at one of its three moments (0: now, 1: a third of a second ago, 2: two
// thirds): x what its bones stopped, y the millimetres of flesh on the way. With a simulation pass the hand's points
// are read from its cells; without one they are worked out here, for every pixel that the hand can reach.
vec2 stopped( vec2 p, int moment )
{
	int age = 18 * moment, row = moment + 1;
	Frame h;
	mat3 palm, arm;
	vec3 wrist;
	vec4 all, fore;
	if( live )
	{
		all = cell( 7, row );
		fore = cell( 8, row );
	}
	else
	{
		h = frame( Time - float( age ) / 60.0 - stray( moment ), mood( age, false ), 0.0 );
		palm = h.palm;
		arm = h.arm;
		wrist = h.wrist;
		all = vec4( ( wrist + palm * vec3( 0.0, 75.0, 0.0 ) ).xy, 132.0, 0.0 );
		fore = vec4( ( wrist + arm * vec3( 0.0, 8.0, 0.0 ) ).xy, ( wrist + arm * vec3( 0.0, -360.0, 0.0 ) ).xy );
	}
	float beside = away( p, fore.xy, fore.zw );
	vec2 off = p - all.xy;
	if( dot( off, off ) > all.z * all.z && beside > 46.0 )
		return vec2( 0.0 );
	if( live )
	{
		palm = mat3( cell( 0, row ).xyz, cell( 1, row ).xyz, cell( 2, row ).xyz );
		arm = mat3( cell( 3, row ).xyz, cell( 4, row ).xyz, cell( 5, row ).xyz );
		wrist = cell( 6, row ).xyz;
	}
	vec3 o = ( vec3( p, 0.0 ) - wrist ) * palm, d = vec3( 0.0, 0.0, 1.0 ) * palm;
	vec2 body = vec2( 1.0e9, -1.0e9 );
	float hard = 0.0;
	if( beside < 46.0 )
	{
		//The forearm and its two bones. The radius is broad and slanted at the wrist; the ulna ends in a small head.
		body = slab( ( vec3( p, 0.0 ) - wrist ) * arm, vec3( 0.0, 0.0, 1.0 ) * arm, ARM, 14.5 );
		hard += bone( p, wrist + arm * vec3( 9.5, -1.5, 0.0 ), wrist + arm * vec3( 12.5, -301.5, 0.0 ), 300.0, vec3( 15.0, 7.4, 8.0 ), 0.0, vec3( 56.0, 1.0, -0.25 ) );
		hard += bone( p, wrist + arm * vec3( -13.5, -306.0, -2.0 ), wrist + arm * vec3( -15.0, -8.0, -2.0 ), 298.0, vec3( 6.0, 5.2, 7.2 ), 0.0, vec3( 1.0, 26.0, 0.0 ) );
	}
	vec3 mid = o - vec3( -4.0, 45.0, 0.0 );
	float past = dot( mid, d );
	if( dot( mid, mid ) - past * past < 70.0 * 70.0 )
	{
		//The palm, the eight bones of the wrist and the four metacarpals of the fingers.
		body = join( body, slab( o, d, PALM, 12.0 ) );
		hard += pebble( o, d, vec3( 15.0, 9.5, -1.0 ), vec3( 9.5, 5.3, 5.5 ), radians( 38.0 ) );//Scaphoid
		hard += pebble( o, d, vec3( 1.0, 6.5, 0.0 ), vec3( 6.8, 6.0, 6.5 ), 0.0 );//Lunate
		hard += pebble( o, d, vec3( -12.0, 9.0, 0.0 ), vec3( 6.3, 5.3, 5.5 ), radians( -35.0 ) );//Triquetrum
		hard += pebble( o, d, vec3( -15.0, 8.5, -9.0 ), vec3( 4.5, 4.8, 4.5 ), 0.0 );//Pisiform
		hard += pebble( o, d, vec3( 22.0, 20.5, -3.0 ), vec3( 6.6, 5.8, 6.0 ), radians( 25.0 ) );//Trapezium
		hard += pebble( o, d, vec3( 12.8, 24.5, 0.0 ), vec3( 4.6, 5.2, 5.5 ), 0.0 );//Trapezoid
		hard += pebble( o, d, vec3( 2.5, 22.0, 0.5 ), vec3( 6.3, 10.2, 7.0 ), radians( 5.0 ) );//Capitate
		hard += pebble( o, d, vec3( -9.5, 23.0, 0.0 ), vec3( 5.4, 8.6, 7.5 ), radians( -8.0 ) );//Hamate
		for( int f = 1; f < 5; ++f )
			hard += bone( p, wrist + palm * ROOT[ f ], wrist + palm * knuckle( f ), LONG[ f ].x, girth( f, 0 ), 0.0, vec3( 0.45, 0.30, 0.0 ) * LONG[ f ].x );
	}
	float soft = max( body.y - body.x, 0.0 );
	for( int f = 0; f < 5; ++f )
	{
		vec3 a, b, c, e;
		if( live )
		{
			vec4 reach = cell( 13 + 5 * f, row );
			off = p - reach.xy;
			if( dot( off, off ) > reach.z * reach.z )
				continue;
			a = cell( 9 + 5 * f, row ).xyz;
			b = cell( 10 + 5 * f, row ).xyz;
			c = cell( 11 + 5 * f, row ).xyz;
			e = cell( 12 + 5 * f, row ).xyz;
		}
		else
		{
			//Without the cells: first see whether the finger could reach this pixel at all, then ask how it is bent.
			float far = ( f == 0 ? 100.0 : LONG[ f ].y + LONG[ f ].z + LONG[ f ].w ) + 15.0;
			off = p - ( wrist + palm * ( f == 0 ? ROOT[ 0 ] : knuckle( f ) ) ).xy;
			if( dot( off, off ) > far * far )
				continue;
			finger( f, h, press( f, age, 0.0 ), a, b, c, e );
		}
		vec2 s = digit( p, f, a, b, c, e, body, palm );
		hard += s.x;
		soft += s.y;
	}
	return vec2( hard, soft );
}

// The camera's picture as slot m of the delay line holds it (0 to 15), at the place `at` of the picture (0 to 1).
float kept( int m, vec2 at )
{
	m = ( m + 64 ) % 16;
	vec2 corner = vec2( 320.0 * float( ( m / 4 ) % 2 ), 180.0 * float( m / 8 ) );
	return texture( State, ( corner + clamp( at * vec2( 320.0, 180.0 ), vec2( 0.5 ), vec2( 319.5, 179.5 ) ) ) / vec2( 960.0, 360.0 ) )[ m % 4 ];
}
// The camera's picture as it was `delay` frames ago. The line takes a new moment every third frame; between two of
// them the picture is their mixture, so that the delayed pictures move as evenly as the newest. n counts the frames.
float seen( int delay, vec2 at, int n )
{
	if( delay == 0 )
		return kept( n / 3 + 1, at );
	int j = ( n + 49 - delay ) / 3;
	return mix( kept( j, at ), kept( j + 1, at ), float( ( n + 49 - delay ) % 3 ) / 3.0 );
}

float grain( vec2 at ) { return hash( uint( at.x ) * 1973U + uint( at.y ) * 9277U + uint( mod( Time, 64.0 ) * 60.0 ) * 26699U ); }

void main()
{
	live = textureSize( State, 0 ).x > 8;
	//Where the hand lies in the picture: the wrist toward the lower right corner, the fingers toward the upper left.
	float wide = Size.x / Size.y;
	vec2 at = vec2( 0.5 * wide - 0.02 - 0.17 * min( wide, 1.778 ), -0.19 ), to = vec2( -0.35 * min( wide, 2.2 ), 0.07 + 0.24 * clamp( 1.2 - wide, 0.0, 1.0 ) );
	float scale = min( length( to - at ) / 198.0, 0.0062 );
	vec2 dir = normalize( to - at ), q = ( uv - 0.5 ) * Size / Size.y - at;
	vec2 p = vec2( dir.y * q.x - dir.x * q.y, dot( dir, q ) ) / scale;
	fuzz = 0.75 / ( scale * Size.y );
	fine = clamp( 0.16 / fuzz - 0.4, 0.0, 1.0 );

	//Each gun of the tube draws the hand of another moment.
	vec3 gun;
	for( int k = 0; k < 3; ++k )
	{
		vec2 s = stopped( p, k );
		float white = pow( 1.0 - exp( -s.x ), 1.5 );
		gun[ k ] = white + ( 1.0 - white ) * 0.11 * ( 1.0 - exp( -s.y / 16.0 ) );
	}
	if( gun.r + gun.g + gun.b > 0.0 )
		gun *= live ? cell( 1, 0 ).rgb : guns();
	if( live && ivec2( 1 ).x > 8 )
	{
		//The audience, split in time the same way.
		vec2 shape = vec2( ivec2( 1 ) );
		float ratio = wide * shape.y / shape.x;
		vec2 spot = ( uv - 0.5 ) * ( ratio > 1.0 ? vec2( 1.0, 1.0 / ratio ) : vec2( ratio, 1.0 ) ) + 0.5;
		int n = int( cell( 0, 0 ).x );
		vec3 crowd = pow( vec3( seen( 0, spot, n ), seen( 18, spot, n ), seen( 36, spot, n ) ), vec3( 2.2 ) );
		gun = 1.0 - ( 1.0 - gun ) * ( 1.0 - 0.32 * crowd );
	}

	vec3 c = gun;
	if( live )
	{
		//The plate remembers: warmth where the fingertips pressed, and a faint exposure of where the fingers have been.
		vec2 where = ( p - FIELD.xy ) / FIELD.zw;
		if( where == clamp( where, 0.0, 1.0 ) )
		{
			vec4 plate = texture( State, ( WARM.xy + where * WARM.zw ) / vec2( 960.0, 360.0 ) );
			vec2 rim = smoothstep( 0.0, 0.12, where ) * smoothstep( 0.0, 0.12, 1.0 - where );
			c += rim.x * rim.y * ( vec3( 0.42, 0.10, 0.012 ) * plate.r + vec3( 0.050, 0.060, 0.080 ) * plate.g );
		}
	}
	c *= 1.0 + 0.10 * ( grain( gl_FragCoord.xy ) - 0.5 );
	color = vec4( pow( clamp( c, 0.0, 1.0 ), vec3( 1.0 / 2.2 ) ) + ( grain( gl_FragCoord.xy + 31.0 ) - 0.5 ) / 255.0, 1.0 );
}
