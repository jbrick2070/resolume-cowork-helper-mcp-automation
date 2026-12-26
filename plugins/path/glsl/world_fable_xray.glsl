#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
// @sim 960x360 f32 linear clamp x1
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Last;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float PI = 3.14159265;

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
// The mean of four cells of the sound picture: the ages `age` and `age + 1` in the rows `row` and `row + 1`.
float four( int age, int row )
{
	int c = ( head() - age + 128 ) % 64, b = ( c + 63 ) % 64;
	return 0.25 * ( texelFetch( Sound, ivec2( c, row ), 0 ).r + texelFetch( Sound, ivec2( c, row + 1 ), 0 ).r
		+ texelFetch( Sound, ivec2( b, row ), 0 ).r + texelFetch( Sound, ivec2( b, row + 1 ), 0 ).r );
}

// ---------------------------------------------------------------- the pose (the same text as in 11_a_hand_in_three_times.glsl)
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

const ivec2 CELLS = ivec2( 648, 200 ), PLATE = ivec2( 648, 4 );
const vec4 FIELD = vec4( -210.0, -20.0, 420.0, 315.0 );//The part of the hand's own plane that the plate covers, in millimetres.

// How far p is from the line from a to b.
float away( vec2 p, vec2 a, vec2 b )
{
	vec2 ab = b - a, ap = p - a;
	return length( ap - ab * clamp( dot( ap, ab ) / max( dot( ab, ab ), 1.0e-6 ), 0.0, 1.0 ) );
}
vec4 was( int i, int row ) { return texelFetch( Last, CELLS + ivec2( i, row ), 0 ); }

void main()
{
	ivec2 px = ivec2( gl_FragCoord.xy );
	vec4 keep = texelFetch( Last, px, 0 ), next = vec4( 0.0 );
	float count = mod( was( 0, 0 ).x + 1.0, 48.0 );
	if( px.x < 640 )
	{
		//The delay line: every third frame the next of sixteen slots begins to take the camera's picture.
		int slot = ( int( count ) / 3 + 1 ) % 16;
		next = keep;
		if( slot / 4 == px.x / 320 + 2 * ( px.y / 180 ) )
		{
			float light = 0.0;
			if( ivec2( 1 ).x > 8 )
			{
				vec2 at = ( vec2( px % ivec2( 320, 180 ) ) + 0.5 ) / vec2( 320.0, 180.0 ), step = 0.25 / vec2( 320.0, 180.0 );
				vec3 sum = vec4( 0.0 ).rgb + vec4( 0.0 ).rgb
					+ vec4( 0.0 ).rgb + vec4( 0.0 ).rgb;
				light = dot( 0.25 * sum, vec3( 0.2126, 0.7152, 0.0722 ) );
			}
			next[ slot % 4 ] = light;
		}
	}
	else if( px.x >= PLATE.x && px.x < PLATE.x + 240 && px.y >= PLATE.y && px.y < PLATE.y + 180 )
	{
		//The plate. g: the fingers as they lay at each exposure, fading in a minute. r: those of them that pressed, as warmth that cools in twenty seconds.
		ivec2 low = PLATE, high = PLATE + ivec2( 239, 179 );
		vec2 around = 0.25 * ( texelFetch( Last, clamp( px + ivec2( 1, 0 ), low, high ), 0 ).rg + texelFetch( Last, clamp( px - ivec2( 1, 0 ), low, high ), 0 ).rg
			+ texelFetch( Last, clamp( px + ivec2( 0, 1 ), low, high ), 0 ).rg + texelFetch( Last, clamp( px - ivec2( 0, 1 ), low, high ), 0 ).rg );
		float heat = mix( keep.r, around.x, 0.01 ) * 0.9976, shown = mix( keep.g, around.y, 0.004 ) * 0.9992;
		vec2 at = FIELD.xy + ( vec2( px - low ) + 0.5 ) / vec2( 240.0, 180.0 ) * FIELD.zw;
		//Every two and a half seconds the plate takes the hand as it is, in a twelfth of a second.
		float near = 1.0e9, expose = fract( Time / 2.4 ) < 0.035 ? 1.0 : 0.0;
		for( int f = 0; f < 5; ++f )
		{
			vec4 a = was( 9 + 5 * f, 1 ), b = was( 10 + 5 * f, 1 ), c = was( 11 + 5 * f, 1 ), e = was( 12 + 5 * f, 1 );
			float own = min( away( at, a.xy, b.xy ), min( away( at, b.xy, c.xy ), away( at, c.xy, e.xy ) ) );
			//A finger that presses warms the plate in its own shape.
			heat += 0.3 * expose * smoothstep( 0.1, 0.5, e.w ) * ( 1.0 - smoothstep( 2.0, 4.5, own ) ) * ( 1.0 - heat );
			near = min( near, own );
		}
		shown += 0.22 * expose * ( 1.0 - smoothstep( 1.5, 4.0, near ) ) * ( 1.0 - shown );
		next = vec4( heat, shown, 0.0, 0.0 );
	}
	else if( px.y >= CELLS.y && px.y <= CELLS.y + 3 && px.x >= CELLS.x && px.x < CELLS.x + 34 )
	{
		int i = px.x - CELLS.x, row = px.y - CELLS.y;
		vec4 slowly = was( 2, 0 );//x: how tired the hand is. y: how hard it works now.
		if( row == 0 )
		{
			if( i == 0 )
				next = vec4( count, 0.0, 0.0, 1.0 );
			else if( i == 1 )
			{
				//The guns follow their recorders slowly. Before the first frame they burn at their lowest.
				vec3 burn = was( 0, 0 ).a > 0.5 ? was( 1, 0 ).rgb : vec3( 0.78 );
				next = vec4( burn + ( guns() - burn ) / 20.0, 1.0 );
			}
			else if( i == 2 )
			{
				//Pressing tires the hand in some ten seconds; it recovers in a quarter of a minute.
				float work = 0.0;
				for( int f = 0; f < 5; ++f )
					work += 0.2 * max( was( 12 + 5 * f, 1 ).w, 0.0 );
				next = vec4( clamp( slowly.x + ( work * ( 1.0 - slowly.x ) / 5.0 - slowly.x / 16.0 ) / 60.0, 0.0, 1.0 ), mix( slowly.y, work, 0.03 ), 0.0, 0.0 );
			}
		}
		else
		{
			//The hand at one of its three moments.
			int moment = row - 1, age = 18 * moment;
			Frame h = frame( Time - float( age ) / 60.0 - stray( moment ), mood( age, true ), slowly.x );
			vec3 point[ 20 ];
			float down[ 5 ];
			vec2 hub = ( h.wrist + h.palm * vec3( -4.0, 45.0, 0.0 ) ).xy, low = hub - 70.0, high = hub + 70.0;
			for( int f = 0; f < 5; ++f )
			{
				down[ f ] = press( f, age, slowly.x );
				finger( f, h, down[ f ], point[ 4 * f ], point[ 4 * f + 1 ], point[ 4 * f + 2 ], point[ 4 * f + 3 ] );
				for( int j = 0; j < 4; ++j )
				{
					low = min( low, point[ 4 * f + j ].xy - 15.0 );
					high = max( high, point[ 4 * f + j ].xy + 15.0 );
				}
			}
			if( i < 3 )
				next = vec4( h.palm[ i ], 0.0 );
			else if( i < 6 )
				next = vec4( h.arm[ i - 3 ], 0.0 );
			else if( i == 6 )
				next = vec4( h.wrist, 0.0 );
			else if( i == 7 )
				next = vec4( 0.5 * ( low + high ), 0.5 * length( high - low ), 0.0 );//A circle that holds the palm and all fingers.
			else if( i == 8 )
				next = vec4( ( h.wrist + h.arm * vec3( 0.0, 8.0, 0.0 ) ).xy, ( h.wrist + h.arm * vec3( 0.0, -360.0, 0.0 ) ).xy );//The forearm's middle line.
			else
			{
				int f = ( i - 9 ) / 5, j = ( i - 9 ) % 5;
				if( j < 4 )
					next = vec4( point[ 4 * f + j ], down[ f ] );
				else
				{
					//A circle that holds this finger.
					low = min( min( point[ 4 * f ].xy, point[ 4 * f + 1 ].xy ), min( point[ 4 * f + 2 ].xy, point[ 4 * f + 3 ].xy ) );
					high = max( max( point[ 4 * f ].xy, point[ 4 * f + 1 ].xy ), max( point[ 4 * f + 2 ].xy, point[ 4 * f + 3 ].xy ) );
					next = vec4( 0.5 * ( low + high ), 0.5 * length( high - low ) + ( f == 0 ? 15.0 : fat( f ) + 1.5 ), 0.0 );
				}
			}
		}
	}
	color = next;
}
