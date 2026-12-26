#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
// @sim 16x1 f32 nearest clamp x1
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
const float TURN_33 = 2.0 * PI / ( 60.0 * 36.0 );//The platter's slowest speed: one turn in 36 seconds.

float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float wander( float t, uint seed )
{
	float i = floor( t ), f = t - i;
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( hash( uint( i ) + seed * 7919U ), hash( uint( i ) + 1U + seed * 7919U ), f );
}

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heard( int age, int row ) { return texelFetch( Sound, ivec2( ( head() - age + 128 ) % 64, clamp( row, 0, 31 ) ), 0 ).r; }

// The seven registers of pitch that are patched to the seven knobs: rows from..to.
const int EDGE[ 8 ] = int[ 8 ]( 2, 7, 10, 13, 16, 20, 25, 32 );

// How strongly one register has sounded over the last two thirds of a second, 0 to 1. Each row is weighed through a smooth
// window, so that a level which switches thirty times a second arrives here as a steady one; then the loudest row counts
// most, so that one clear note is enough to turn a knob.
float sounded( int which )
{
	float most = 0.0;
	for( int r = EDGE[ which ]; r < EDGE[ which + 1 ]; ++r )
	{
		float sum = 0.0;
		for( int k = 0; k < 8; ++k )
			sum += ( 0.5 - 0.5 * cos( 2.0 * PI * ( float( k ) + 0.5 ) / 8.0 ) ) * heard( 2 + 5 * k, r );
		sum *= 0.25;
		most += sum * sum * sum * sum;
	}
	return sqrt( sqrt( sqrt( most ) ) );//The fourth root of the sum of fourth powers, and a root again: the level, not its square.
}

// In silence an unseen hand goes on trying the knobs, one at a time. Every 29 seconds it takes a new camera, turns it up
// through the whole range and down again to a normal picture, and leaves it there while it tries the next one; only then
// does it turn the first one down. So there is always one plain picture to read the others by.
int chosen( float slot )
{
	const int ORDER[ 6 ] = int[ 6 ]( 0, 3, 1, 4, 2, 5 );
	float round = floor( slot / 6.0 );
	int shift = int( hash( uint( round ) * 31U + 5U ) * 6.0 ), before = int( hash( uint( round - 1.0 ) * 31U + 5U ) * 6.0 );
	if( shift == ( before + 5 ) % 6 )
		shift = ( shift + 1 ) % 6;//Never the same camera twice running.
	return ( ORDER[ int( slot - 6.0 * round ) ] + shift ) % 6;
}
float hand( int which, float t )
{
	float a = t / 29.0 + 0.62, slot = floor( a ), f = a - slot, up = 0.0;
	if( chosen( slot ) == which )
	{
		float top = 0.82 + 0.18 * hash( uint( slot ) * 17U + 3U );
		up = f < 0.45 ? top * smoothstep( 0.0, 0.45, f ) : mix( top, 0.60, smoothstep( 0.45, 1.0, f ) );
	}
	if( chosen( slot - 1.0 ) == which )
		up = max( up, 0.60 * ( 1.0 - smoothstep( 0.70, 1.0, f ) ) );
	return up;
}

// Where each knob wants to be. A register that sounds turns its camera up: at least to a normal picture, and the louder
// the further into the folds. But a player has two hands: only the two strongest registers are held up (three when the
// music is dense), the others are let go. So dense music does not turn everything up at once.
float drive[ 7 ];
float dense()
{
	float sum = 0.0;
	for( int i = 0; i < 6; ++i )
		sum += smoothstep( 0.15, 0.45, drive[ i ] );
	return sum / 6.0;
}
float wanted( int which, float quiet )
{
	float rest = 0.14 * wander( Time / 53.0 + 7.3 * float( which ), uint( 40 + which ) );
	if( which == 6 )
	{
		// The camera at the monitor: the highest register turns it up, and every 96 seconds the hand does, for a while.
		float u = mod( Time + 56.0, 96.0 );
		return max( rest + ( 1.0 - rest ) * drive[ 6 ], smoothstep( 0.0, 7.0, u ) * ( 1.0 - smoothstep( 15.0, 24.0, u ) ) );
	}
	vec4 top = vec4( 0.0 );//The four strongest registers, strongest first.
	for( int i = 0; i < 6; ++i )
	{
		float d = drive[ i ];
		if( d > top.x ) top = vec4( d, top.xyz );
		else if( d > top.y ) top = vec4( top.x, d, top.yz );
		else if( d > top.z ) top = vec4( top.xy, d, top.z );
		else if( d > top.w ) top.w = d;
	}
	float rival = mix( top.z, top.w, smoothstep( 0.50, 0.80, dense() ) );
	float sound = smoothstep( 0.03, 0.20, drive[ which ] ) * ( 0.50 + 0.50 * drive[ which ] ) * smoothstep( 0.0, 0.12, drive[ which ] - rival + 0.02 );
	// The hand's plain picture is held whatever is played, so that one camera can always be read; its trying-out of the
	// whole range is kept for silence.
	float h = hand( which, Time );
	return max( rest, max( sound, min( h, 0.60 ) + quiet * max( h - 0.60, 0.0 ) ) );
}
// One knob. Sound pulls it up quickly (but never faster than the smooth window allows). While music plays, a knob that
// is let go comes down in two seconds; when the music has stopped, the hand lets it down at an even, slow pace, about ten
// seconds for the whole way. So what was played last can still be read in the picture afterwards.
float knob( float was, int which, float quiet )
{
	float want = wanted( which, quiet ), strongest = 0.0;
	for( int i = 0; i < 6; ++i )
		strongest = max( strongest, drive[ i ] );
	return want > was ? was + ( want - was ) * 0.041 : max( want, was - ( 0.10 + 0.45 * strongest ) / 60.0 );
}

void main()
{
	ivec2 px = ivec2( gl_FragCoord.xy );
	vec4 clock = texelFetch( Last, ivec2( 0, 0 ), 0 ), old = texelFetch( Last, px, 0 );
	bool started = clock.z > 0.5;
	float loud = started ? clock.w : 0.0, quiet = 1.0 - smoothstep( 0.02, 0.15, loud );
	color = vec4( 0.0 );
	if( px.y != 0 )
		return;
	if( px.x <= 2 )
		for( int i = 0; i < 7; ++i )
			drive[ i ] = clamp( ( sounded( i ) - 0.08 ) / 0.85, 0.0, 1.0 );
	if( px.x == 0 )
	{
		// The clock. How many registers have sounded over the last seconds chooses the speed, as the selector of a record
		// player does (33, 45, 78), and the motor takes a few seconds to follow. The angle adds up small steps: time is never
		// multiplied by sound.
		float now = dense();
		loud += ( now - loud ) * ( now > loud ? 1.0 / 240.0 : 1.0 / 540.0 );
		float want = TURN_33 * ( 1.0 + 0.35 * smoothstep( 0.20, 0.32, loud ) + 0.99 * smoothstep( 0.45, 0.60, loud ) );
		float speed = started ? clock.y + ( want - clock.y ) / 150.0 : TURN_33;
		color = vec4( mod( ( started ? clock.x : 0.9 ) + speed, 2.0 * PI ), speed, min( clock.z + 1.0, 1.0e6 ), loud );
	}
	else if( px.x == 1 )
	{
		color = vec4( knob( started ? old.x : 0.1, 0, quiet ), knob( started ? old.y : 0.1, 1, quiet ), knob( started ? old.z : 0.1, 2, quiet ), knob( started ? old.w : 0.1, 3, quiet ) );
	}
	else if( px.x == 2 )
	{
		color.xyz = vec3( knob( started ? old.x : 0.1, 4, quiet ), knob( started ? old.y : 0.1, 5, quiet ), knob( started ? old.z : 0.1, 6, quiet ) );
		// The hue knob: a slow drift of its own (a turn in seven minutes), and the pitch centre of what was last heard.
		float centre = texelFetch( Last, ivec2( 4, 0 ), 0 ).w;
		float want = Time / 170.0 + 0.55 * ( centre - 0.40 ), hue = started ? old.w : fract( want );
		color.w = fract( hue + ( fract( want - hue + 0.5 ) - 0.5 ) / 80.0 );
	}
	else if( px.x == 3 || px.x == 4 || px.x == 9 )
	{
		// The camera that looks at the monitor stands on a tripod that somebody keeps brushing against: it wanders by
		// itself, and every beginning of a low sound gives it a push from which it swings back.
		vec4 speed = texelFetch( Last, ivec2( 4, 0 ), 0 );
		vec3 swing = started ? texelFetch( Last, ivec2( 9, 0 ), 0 ).xyz : vec3( 0.0 ), v = started ? speed.xyz : vec3( 0.0 );
		float low = 0.0, lowBefore = 0.0;
		for( int r = 2; r < 12; ++r )
		{
			low += heard( 0, r ) + heard( 2, r ) + heard( 4, r );
			lowBefore += heard( 10, r ) + heard( 16, r ) + heard( 22, r );
		}
		float push = clamp( ( low - lowBefore ) / 12.0, 0.0, 1.0 );
		uint beat = uint( mod( Time, 4096.0 ) * 3.0 );
		vec3 way = vec3( hash( beat * 3U + 1U ) - 0.5, hash( beat * 3U + 2U ) - 0.5, 0.25 * ( hash( beat * 3U + 3U ) - 0.5 ) );
		v += 0.0030 * push * way - 0.0040 * swing - 0.075 * v;
		swing += v;
		if( px.x == 3 )
		{
			vec3 drift = vec3( 0.20 * ( wander( Time / 23.0, 21U ) - 0.5 ), 0.16 * ( wander( Time / 31.0, 22U ) - 0.5 ), 0.24 * ( wander( Time / 37.0, 23U ) - 0.5 ) );
			color = vec4( vec3( 0.70, 0.60, 0.0 ) + drift + swing, 0.47 + 0.10 * ( wander( Time / 29.0, 24U ) - 0.5 ) );
		}
		else if( px.x == 9 )
			color = vec4( swing, 1.0 );
		else
		{
			// The pitch centre: where, from low (0) to high (1), the sound of the last moments lay. It moves only while
			// something sounds, and stays where the last note left it.
			float weight = 0.0, where = 0.0;
			for( int age = 0; age < 12; age += 2 )
				for( int r = 3; r < 32; ++r )
				{
					float a = heard( age, r );
					weight += a;
					where += a * float( r - 3 ) / 28.0;
				}
			float centre = started ? speed.w : 0.4;
			centre += ( where / max( weight, 1e-4 ) - centre ) * min( weight / 6.0, 1.0 ) / 50.0;
			color = vec4( v, centre );
		}
	}
	else if( px.x >= 5 && px.x <= 8 )
	{
		// The patch. Every two and a half minutes one cable is moved: the camera goes to the free colour socket if there is
		// one, otherwise to its neighbour's. Its colour does not jump: it slides through the hues in a few seconds.
		vec4 shownA = texelFetch( Last, ivec2( 5, 0 ), 0 ), shownB = texelFetch( Last, ivec2( 6, 0 ), 0 );
		vec4 plugA = texelFetch( Last, ivec2( 7, 0 ), 0 ), plugB = texelFetch( Last, ivec2( 8, 0 ), 0 );
		float plug[ 6 ] = float[ 6 ]( plugA.x, plugA.y, plugA.z, plugA.w, plugB.x, plugB.y );
		float shown[ 6 ] = float[ 6 ]( shownA.x, shownA.y, shownA.z, shownA.w, shownB.x, shownB.y );
		float move = floor( Time / 150.0 + 0.36 );
		if( !started )
		{
			for( int i = 0; i < 6; ++i )
			{
				plug[ i ] = float( i );
				shown[ i ] = float( i ) / 6.0;
			}
		}
		else if( move != shownB.z )
		{
			int who = int( hash( uint( move ) * 97U + 13U ) * 6.0 ), free = -1;
			for( int socket = 0; socket < 6 && free < 0; ++socket )
			{
				bool used = false;
				for( int i = 0; i < 6; ++i )
					used = used || int( plug[ i ] + 0.5 ) == socket;
				if( !used )
					free = socket;
			}
			plug[ who ] = free >= 0 ? float( free ) : mod( plug[ who ] + ( hash( uint( move ) * 41U + 3U ) < 0.5 ? 1.0 : 5.0 ), 6.0 );
		}
		for( int i = 0; i < 6; ++i )
			shown[ i ] = fract( shown[ i ] + clamp( fract( plug[ i ] / 6.0 - shown[ i ] + 0.5 ) - 0.5, -1.0 / 1800.0, 1.0 / 1800.0 ) );
		if( px.x == 5 )
			color = vec4( shown[ 0 ], shown[ 1 ], shown[ 2 ], shown[ 3 ] );
		else if( px.x == 6 )
			color = vec4( shown[ 4 ], shown[ 5 ], move, 1.0 );
		else if( px.x == 7 )
			color = vec4( plug[ 0 ], plug[ 1 ], plug[ 2 ], plug[ 3 ] );
		else
			color = vec4( plug[ 4 ], plug[ 5 ], 0.0, 1.0 );
	}
}
