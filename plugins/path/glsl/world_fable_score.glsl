#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
// @sim 1280x136 f32 nearest clamp x1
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

// ---------------------------------------------------------------- the deck (the same text as in 07_event_score.glsl)
const int ZONE = 0, QUIET = 1, HOLD = 2, SLOPE = 3, COUNT = 4, CHORD = 5, BOTH = 6, ECHO = 7, TRUST = 8, SAME = 9, LONGER = 10, AGAIN = 11;
const int CARDS = 16;
const int KIND[ CARDS ] = int[]( ZONE, QUIET, ZONE, ECHO, CHORD, TRUST, HOLD, SLOPE, SLOPE, COUNT, COUNT, BOTH, SAME, LONGER, AGAIN, ZONE );
const vec4 PARAM[ CARDS ] = vec4[](
	vec4( 0.0, 0.25, 1.0, 0.0 ),//Make one low sound: the zone from, to; seconds.
	vec4( 0.0, 0.0, 10.0, 0.0 ),//Now nothing for ten seconds: seconds.
	vec4( 0.5, 1.0, 1.0, 0.0 ),//Higher.
	vec4( 0.0, 0.0, 0.0, 0.0 ),//Answer the line.
	vec4( 12.0, 0.0, 2.0, 0.0 ),//Everybody, a different note: bands that must sound at once; seconds.
	vec4( 0.0, 0.0, 7.5, 0.0 ),//Close your eyes: seconds until it is taken on trust.
	vec4( 0.075, 0.0, 3.0, 0.0 ),//One note, hold it: how far the pitch may stray; seconds.
	vec4( 1.0, 0.2, 1.0, 0.0 ),//Start low, end high: direction; the climb, as a share of the stave; the least seconds it takes.
	vec4( -1.0, 0.2, 1.0, 0.0 ),//Start high, end low.
	vec4( 3.0, 30.0, 0.0, 0.0 ),//Three short sounds: how many; the longest a short sound may last, in frames; silence after.
	vec4( 1.0, 30.0, 3.0, 0.0 ),//One clap, only one.
	vec4( 0.0, 0.0, 1.0, 0.0 ),//Low and high at the same time: seconds.
	vec4( 0.0, 0.0, 6.0, 0.0 ),//Ignore this card: seconds without change.
	vec4( 0.0, 0.0, 0.0, 0.0 ),//Longer than last time: the seconds come from the record.
	vec4( 0.0, 0.0, 0.0, 0.0 ),//Again: the card before, once more.
	vec4( 0.0, 1.0, 0.5, 0.0 ) );//Say something.
const float SPAN[ CARDS ] = float[]( 12.0, 16.0, 12.0, 14.0, 12.0, 10.0, 14.0, 12.0, 12.0, 12.0, 12.0, 12.0, 10.0, 16.0, 12.0, 10.0 );//Seconds across the stave.
const int ORDER[ CARDS ] = int[]( 0, 1, 7, 2, 11, 15, 14, 12, 8, 13, 4, 5, 3, 9, 6, 10 );//The first time through the deck.
const float READY = 36.0;//Frames before a new card begins to listen.
const float PATIENT = 480.0;//Frames of silence before the screen plays the card itself, when somebody has been heard lately;
const float IMPATIENT = 250.0;//and when nobody has been heard for half a minute.
const float SHOWN = 100.0;//Frames a result is shown before the next card comes.
const float LEAST = 330.0;//No card is on show for less than this many frames.
const float ANSWER = 190.0;//Frames the screen takes to draw the line that is to be answered.

float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
// The n-th card of the evening. The first sixteen come in a set order; after that every sixteen are shuffled anew.
int deal( int n )
{
	int round = n / CARDS, i = n - CARDS * round;
	if( round > 0 )
	{
		uint h = uint( round ) * 2654435761U;
		h ^= h >> 15;
		i = int( ( uint( i ) * ( ( h & 7U ) * 2U + 1U ) + ( h >> 8 ) ) & 15U );//An odd step and a shift: every card once.
	}
	return ORDER[ i ];
}
// The three steps of the line that is to be answered: 0 low, 1 middle, 2 high; neighbours differ.
vec3 steps( int n )
{
	uint h = uint( hash( uint( n ) * 7919U + 17U ) * 4096.0 );
	float a = float( h % 3U ), b = mod( a + 1.0 + float( ( h >> 4 ) & 1U ), 3.0 ), c = mod( b + 1.0 + float( ( h >> 6 ) & 1U ), 3.0 );
	return vec3( a, b, c );
}
vec2 zone( float z ) { return z < 0.5 ? vec2( 0.0, 0.25 ) : z < 1.5 ? vec2( 0.25, 0.5 ) : vec2( 0.5, 1.0 ); }
float middle( float z ) { return z < 0.5 ? 0.125 : z < 1.5 ? 0.375 : 0.72; }
// How long the screen needs to play a card itself, in seconds.
float needs( int kind, vec4 par, float seconds )
{
	if( kind == SLOPE ) return 2.4;
	if( kind == COUNT ) return 0.6 * ( par.x - 1.0 ) + 0.3 + par.z;
	if( kind == ECHO ) return 2.0;
	return seconds + 0.3;
}

// ---------------------------------------------------------------- the ear
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heard( int age, int row ) { return texelFetch( Sound, ivec2( ( head() - age + 128 ) % 64, row ), 0 ).r; }

// What the screen plays when nobody else does: x its pitch, y whether it sounds. tau is seconds since it began.
// It plays as a machine would: exactly what the card asks, no more.
vec2 imagined( int kind, vec4 par, float tau, vec3 pattern, float seconds )
{
	float t = max( tau, 0.0 ), on = step( 0.0, tau );
	if( kind == ZONE )
		return vec2( par.y - par.x > 0.9 ? 0.42 : 0.5 * ( par.x + par.y ), on * step( t, seconds + 0.25 ) );
	if( kind == HOLD )
		return vec2( 0.42, on * step( t, seconds + 0.25 ) );
	if( kind == LONGER )
		return vec2( 0.3, on * step( t, seconds + 0.25 ) );
	if( kind == CHORD || kind == BOTH )
		return vec2( 0.5, on * step( t, seconds + 0.25 ) );
	if( kind == SLOPE )
		return vec2( ( par.x > 0.0 ? 0.14 : 0.74 ) + par.x * 0.34 * smoothstep( 0.0, 1.6, t ), on * step( t, 2.1 ) );
	if( kind == COUNT )
	{
		float k = floor( t / 0.6 );
		return vec2( 0.6, k < par.x && t - 0.6 * k < 0.12 ? on : 0.0 );
	}
	if( kind == ECHO )
	{
		float k = floor( t / 0.6 );
		return vec2( middle( k < 0.5 ? pattern.x : k < 1.5 ? pattern.y : pattern.z ), on * step( t, 1.8 ) );
	}
	return vec2( 0.0 );
}

vec4 reg( int x ) { return texelFetch( Last, ivec2( x, 0 ), 0 ); }

void main()
{
	ivec2 px = ivec2( gl_FragCoord.xy );
	vec4 b0 = reg( 0 ), b1 = reg( 1 ), clock = reg( 18 );
	bool started = clock.w > 0.5;
	bool leave = started && b1.y > 1.5 && b1.w >= max( SHOWN, LEAST - b1.x );//The result has been shown: the next card comes.
	vec4 old = texelFetch( Last, px, 0 );
	color = vec4( 0.0 );
	if( px.y >= 8 )
	{
		//The drawing. What the two pens drew one frame ago is added to everything they drew before.
		if( !started )
			return;
		color = old * 0.99995;
		float f = b1.x, at = ( float( px.x ) + 0.5 ) / 1280.0 * b0.w - 1.0, y = ( float( px.y - 8 ) + 0.5 ) / 128.0;
		if( b1.y > 1.5 || f < 2.0 || at < f - 2.0 || at >= f - 1.0 )
			return;
		vec4 A = texelFetch( Last, ivec2( int( f ) - 2, 2 ), 0 ), B = texelFetch( Last, ivec2( int( f ) - 1, 2 ), 0 );
		float w = at - ( f - 2.0 ), broad = mix( A.y * ( 0.17 + 9.0 * A.z ), B.y * ( 0.17 + 9.0 * B.z ), w ) / 30.0;
		color.r = max( color.r, mix( A.y, B.y, w ) * ( 1.0 - smoothstep( broad, broad + 0.012, abs( y - mix( A.x, B.x, w ) ) ) ) );
		if( A.w >= 0.0 && B.w >= 0.0 )
		{
			int kind = KIND[ int( b0.z ) ], rules = kind == CHORD ? 4 : kind == BOTH ? 2 : 1;
			for( int j = 0; j < rules; ++j )
			{
				float shift = rules == 4 ? 0.25 * float( j ) - 0.375 : rules == 2 ? 0.625 * float( j ) - 0.375 : 0.0;
				color.g = max( color.g, 1.0 - smoothstep( 0.008, 0.02, abs( y - mix( A.w, B.w, w ) - shift ) ) );
			}
		}
		return;
	}
	if( px.y > 3 || ( px.y == 0 && px.x > 21 ) )
		return;
	if( px.y == 3 )
	{
		color = leave ? texelFetch( Last, ivec2( px.x, 2 ), 0 ) : old;
		return;
	}
	if( px.y == 1 )
	{
		//The ledger: when a card leaves, the texel with its number keeps who played it (2 room, 3 screen, 4 nobody, 5 on trust).
		color = leave && px.x == int( mod( b0.y, 1280.0 ) ) ? vec4( b1.y, b0.x, 0.0, 1.0 ) : old;
		return;
	}
	if( px.y == 2 && ( !started || leave || px.x != int( b1.x ) || b1.y > 1.5 ) )
	{
		color = started && !leave ? old : vec4( 0.0 );
		return;
	}

	// ---- from here on: the registers, and the one texel of the strip that is written in this frame
	vec4 b2 = reg( 2 ), b3 = reg( 3 ), b4 = reg( 4 ), ear = reg( 16 ), tally = reg( 17 ), lasting = reg( 19 ), remark = reg( 20 ), pending = reg( 21 );
	vec4 o0 = reg( 8 ), o1 = reg( 9 ), o2 = reg( 10 ), o3 = reg( 11 ), o4 = reg( 12 );

	//The ear. From the two newest columns: is there a sound, where is its weight, how broad is it, are both ends sounding.
	float top = 0.0, sum = 0.0, at = 0.0, plain = 0.0, plainAt = 0.0, plainSquare = 0.0, bands = 0.0, low = 0.0, high = 0.0;
	for( int r = 3; r < 32; ++r )
	{
		float v = 0.5 * ( heard( 0, r ) + heard( 1, r ) ), w = v * v, y = float( r );
		top = max( top, v );
		sum += w;
		at += w * y;
		plain += v;
		plainAt += v * y;
		plainSquare += v * y * y;
		bands += step( 0.08, v );
		if( r <= 9 ) low = max( low, v );
		if( r >= 16 ) high = max( high, v );
	}
	float pitch = clamp( ( at / max( sum, 1.0e-6 ) - 3.0 ) / 26.0, 0.0, 1.0 ), centre = plainAt / max( plain, 1.0e-6 );
	float spread = sqrt( max( plainSquare / max( plain, 1.0e-6 ) - centre * centre, 0.0 ) ) / 26.0;
	float on = top > ( ear.z > 0.5 ? 0.045 : 0.10 ) ? 1.0 : 0.0;//A sound begins above a tenth and lasts until it has all but gone.
	float quiet = on > 0.5 ? 0.0 : min( ear.w + 1.0, 1.0e6 );
	float ended = on < 0.5 && ear.z > 0.5 ? lasting.x : 0.0;//The length, in frames, of a sound that has just stopped.
	//The pen. It jumps to a new sound, follows a lasting one with a little weight, and presses down and lifts like a brush.
	//What the pen draws is what is judged.
	float penY = on > 0.5 ? ( ear.z > 0.5 ? mix( ear.x, pitch, 0.3 ) : pitch ) : ear.x;
	float press = ear.y + ( on - ear.y ) * ( on > ear.y ? 0.5 : 0.2 );
	float broad = on > 0.5 ? ( ear.z > 0.5 ? mix( lasting.z, spread, 0.3 ) : spread ) : lasting.z;
	float many = on > 0.5 ? ( ear.z > 0.5 ? mix( lasting.w, bands, 0.3 ) : bands ) : 0.0;

	float f = b1.x, phase = b1.y, p = b1.z, g = b1.w + 1.0;
	int card = int( b0.x ), n = int( b0.y ), e = int( b0.z ), kind = KIND[ e ];
	vec4 par = PARAM[ e ];
	float span = b0.w, seconds = b4.x, patience = b4.y, begun = b4.z, first = b4.w;
	vec3 pattern = steps( n );
	float screenY = -1.0;

	if( !started )
	{
		//The first frame of the evening: deal the first card. Nobody has been heard yet.
		card = deal( 0 );
		e = KIND[ card ] == AGAIN ? 0 : card;
		b0 = vec4( float( card ), 0.0, float( e ), 60.0 * SPAN[ e ] );
		b1 = vec4( 0.0 );
		b2 = vec4( 1000.0, 0.3, 0.0, 0.0 );
		b3 = vec4( 0.0 );
		b4 = vec4( KIND[ e ] == LONGER ? 2.5 : PARAM[ e ].z, IMPATIENT, -1.0, 0.0 );
		ear = vec4( 0.3, 0.0, 0.0, 1.0e5 );
		tally = vec4( 0.0 );
		clock = vec4( 0.0, 2.0, float( e ), 1.0 );
		lasting = vec4( 0.0 );
		remark = vec4( 0.0, 0.0, 1000.0, 0.0 );
		pending = vec4( 0.0 );
	}
	else
	{
		ear = vec4( penY, press, on, quiet );
		lasting = vec4( on > 0.5 ? lasting.x + 1.0 : 0.0, ended > 0.0 ? ended : lasting.y, broad, many );
		clock.x = min( clock.x + 1.0, 1.0e7 );
		float say = 0.0;//What the scorekeeper has to say in this frame.
		if( leave )
		{
			//The card on show becomes the card before; the next is dealt. "Again" takes the test of the card it follows.
			o0 = b0; o1 = b1; o2 = b2; o3 = b3; o4 = b4;
			clock.z = float( e );
			n += 1;
			card = deal( n );
			e = KIND[ card ] == AGAIN ? e : card;
			b0 = vec4( float( card ), float( n ), float( e ), 60.0 * SPAN[ e ] );
			b1 = vec4( 0.0 );
			b2 = vec4( KIND[ e ] == SLOPE ? 0.0 : 1000.0, KIND[ e ] == SLOPE ? ( PARAM[ e ].x > 0.0 ? 0.14 : 0.74 ) : penY, 0.0, 0.0 );
			b3 = vec4( 0.0 );
			//A room that has said nothing for half a minute is not waited for so long.
			b4 = vec4( KIND[ e ] == LONGER ? 1.1 * clock.y + 0.3 : PARAM[ e ].z, quiet > 1800.0 ? IMPATIENT : PATIENT, -1.0, 0.0 );
			remark = vec4( 0.0, 0.0, 1000.0, 0.0 );
			pending = vec4( 0.0 );
		}
		else
		{
			float t = f / 60.0, wait = kind == ECHO ? ANSWER : 0.0;
			bool fits = f + 30.0 + 60.0 * needs( kind, par, seconds ) <= span;//There is time left for the screen to play it.
			float want = b3.w < 0.5 ? pattern.x : b3.w < 1.5 ? pattern.y : pattern.z;//The step that is to be answered next.
			if( phase < 1.5 )
			{
				//Who is playing: the room, or (phase 1) the screen itself.
				float sOn = on, sY = penY, sMany = many, sLow = step( 0.3, low ), sHigh = step( 0.3, high ), sEnded = ended, sQuiet = quiet;
				if( phase > 0.5 )
				{
					float tau = ( f - begun ) / 60.0 - 0.5;
					vec2 now = imagined( kind, par, tau, pattern, seconds ), before = imagined( kind, par, tau - 1.0 / 60.0, pattern, seconds );
					sOn = now.y;
					sY = now.x;
					sMany = kind == CHORD ? 29.0 : 1.0;
					sLow = sHigh = kind == BOTH ? sOn : 0.0;
					sEnded = before.y > 0.5 && sOn < 0.5 ? 7.0 : 0.0;
					sQuiet = sOn > 0.5 ? 0.0 : max( 60.0 * ( tau - 0.6 * ( par.x - 1.0 ) - 0.12 ), 0.0 );
					screenY = sOn > 0.5 ? sY : -1.0;
				}
				if( kind == ECHO && f >= 60.0 && f < 186.0 )
					screenY = middle( f < 102.0 ? pattern.x : f < 144.0 ? pattern.y : pattern.z );//The line to be answered.
				if( f == READY )
					first = ear.z;
				if( kind == COUNT || kind == ECHO )
					b2.x = min( b2.x + 1.0, 1000.0 );//Frames since the number changed, for the figure that turns over.
				if( ( kind == HOLD || kind == LONGER ) && p <= 0.0 )
					b2.y = sY;//The note that is to be held is the one that begins.
				if( kind == SLOPE && b2.z < 0.5 )
					b2.xy = vec2( t, par.x > 0.0 ? 0.14 : 0.74 );

				bool failed = false;
				if( f >= max( READY, wait ) )
				{
					//Progress is earned by the second. What is lost by leaving the form is lost at half that speed:
					//music moves, and one wrong moment should not undo a right second.
					float up = 1.0 / ( 60.0 * max( seconds, 0.1 ) );
					if( kind == ZONE )
						p += sOn > 0.5 && sY >= par.x && sY <= par.y ? up : -0.5 * up;
					else if( kind == QUIET )
						p += sOn < 0.5 ? up : -0.8 / 60.0;//A sound takes back eight seconds for every second it lasts.
					else if( kind == HOLD )
						p += sOn > 0.5 && abs( sY - b2.y ) <= par.x ? up : -3.0 * up;
					else if( kind == LONGER )
						p += sOn > 0.5 ? up : -1.0 / 15.0;
					else if( kind == CHORD )
						p += sOn > 0.5 && sMany >= par.x ? up : -0.5 * up;
					else if( kind == BOTH )
						p += sLow > 0.5 && sHigh > 0.5 ? up : -0.5 * up;
					else if( kind == SAME )
						p += ( first > 0.5 ? quiet < 30.0 : on < 0.5 ) ? up : -1.0 / 30.0;//Whatever the room was doing, it goes on doing.
					else if( kind == TRUST )
						p += up;
					else if( kind == SLOPE )
					{
						if( sOn < 0.5 && sQuiet >= 15.0 )
						{
							//The breath has ended.
							p = max( p - 1.0 / 18.0, 0.0 );
							b2.z = 0.0;
						}
						else if( sOn > 0.5 )
						{
							//The climb is counted on a slow copy of the pen, from its lowest point in this breath:
							//a drum beat is not a climb.
							b2.w = b2.z < 0.5 ? sY : mix( b2.w, sY, 0.04 );
							if( b2.z < 0.5 || par.x * ( b2.w - b2.y ) < 0.0 )
								b2.xy = vec2( t, b2.w );
							b2.z = 1.0;
							p = min( p + 1.0 / ( 60.0 * par.z ), clamp( par.x * ( b2.w - b2.y ) / par.y, 0.0, 1.0 ) );
						}
					}
					else if( kind == COUNT )
					{
						if( sEnded > 0.0 && sEnded <= par.y && b3.w < 2.5 )
						{
							//A short sound has ended: note when it began.
							float began = t - sEnded / 60.0;
							if( b3.w < 0.5 ) b3.x = began; else if( b3.w < 1.5 ) b3.y = began; else b3.z = began;
							b3.w += 1.0;
							b2.x = 0.0;
						}
						if( par.x > 1.5 )
							p = b3.w / par.x;
						else
						{
							//Only one: after it, silence must follow. A second sound spoils it.
							if( b3.w > 0.5 && b3.w < 1.5 && sOn > 0.5 )
								b3.w = 2.0;
							p = b3.w > 0.5 ? 0.25 + 0.75 * clamp( sQuiet / ( 60.0 * par.z ), 0.0, 1.0 ) : 0.0;
							failed = b3.w > 1.5;
						}
					}
					else if( kind == ECHO && b3.w < 2.5 )
					{
						vec2 z = zone( want );
						b2.z = clamp( b2.z + ( sOn > 0.5 && sY >= z.x && sY <= z.y ? 1.0 / 24.0 : -1.0 / 60.0 ), 0.0, 1.0 );
						if( b2.z >= 1.0 )
						{
							if( b3.w < 0.5 ) b3.x = t; else if( b3.w < 1.5 ) b3.y = t; else b3.z = t;
							b3.w += 1.0;
							b2.z = 0.0;
							b2.x = 0.0;
						}
						p = ( b3.w + b2.z ) / 3.0;
					}
					p = clamp( p, 0.0, 1.0 );
					//When what is still to be earned no longer fits on the stave, the card is over.
					if( kind == ZONE || kind == QUIET || kind == HOLD || kind == LONGER || kind == CHORD || kind == BOTH || kind == SAME )
						failed = f + 60.0 * ( 1.0 - p ) * seconds > span;
				}
				f += 1.0;
				if( p >= 0.9999 )
				{
					//Done. One for the room, one for the screen, or one taken on trust.
					p = 1.0;
					g = 0.0;
					if( kind == TRUST ) { phase = 5.0; tally.w += 1.0; }
					else if( phase > 0.5 ) { phase = 3.0; tally.y += 1.0; }
					else { phase = 2.0; tally.x += 1.0; if( kind == LONGER ) clock.y = min( seconds, 12.0 ); }
				}
				else if( phase < 0.5 && ( failed || f >= span ) )
				{
					//Not done: time is up.
					phase = 4.0;
					g = 0.0;
					tally.z += 1.0;
					if( kind == LONGER )
						clock.y = max( 0.9 * clock.y, 1.5 );//A record nobody reaches comes down a little.
				}
				else if( phase < 0.5 && kind != QUIET && kind != SAME && kind != TRUST && p <= 0.0 && fits
					&& min( quiet, f - wait ) >= patience )
				{
					//Nobody plays. The screen plays the card itself.
					phase = 1.0;
					g = 0.0;
					begun = f;
					b3 = vec4( 0.0 );
					b2.z = 0.0;
				}
				b1 = vec4( f, phase, p, g );
				b4 = vec4( seconds, patience, begun, first );
			}
			else
				b1.w = g;

			//The remark. A verdict is said at once; anything else only when it has held for a moment, and not too often.
			if( phase > 1.5 )
				say = phase == 4.0 && kind == COUNT && par.x < 1.5 && b3.w > 1.5 ? 21.0 : phase + 3.0;
			else if( phase > 0.5 )
				say = 4.0;
			else if( kind == TRUST )
				say = f >= 360.0 ? 9.0 : 0.0;
			else if( kind == ECHO && f < ANSWER )
				say = 10.0;
			else if( f < READY )
				say = 0.0;
			else if( on > 0.5 )
			{
				say = 2.0;
				if( kind == QUIET )
					say = 13.0;
				else if( kind == SAME )
					say = first > 0.5 ? 0.0 : 19.0;
				else if( kind == ZONE || kind == ECHO )
				{
					vec2 z = kind == ZONE ? par.xy : zone( want );
					say = penY < z.x ? 11.0 : penY > z.y ? 12.0 : 2.0;
				}
				else if( kind == HOLD )
					say = p > 0.0 && abs( penY - b2.y ) > par.x ? 14.0 : 2.0;
				else if( kind == COUNT )
					say = lasting.x > par.y ? 15.0 : 2.0;
				else if( kind == CHORD )
					say = many < par.x ? 16.0 : 2.0;
				else if( kind == BOTH )
					say = low > 0.3 && high > 0.3 ? 2.0 : low > 0.3 ? 17.0 : high > 0.3 ? 18.0 : 20.0;
			}
			else
			{
				say = 3.0;
				if( kind == SAME )
					say = first > 0.5 && quiet >= 30.0 ? 19.0 : 0.0;
				else if( kind != QUIET && p <= 0.0 && fits && patience - min( quiet, f - wait ) <= 300.0 )
					say = 1.0;
			}
			bool verdict = ( say >= 4.0 && say <= 8.0 ) || say == 21.0;
			if( say == pending.x )
				pending.y += 1.0;
			else
				pending.xy = vec2( say, 0.0 );
			remark.z = min( remark.z + 1.0, 1.0e4 );
			if( pending.x != remark.x && ( verdict || ( pending.y >= 8.0 && remark.z >= 36.0 ) ) )
				remark = vec4( pending.x, remark.x, 0.0, 0.0 );
		}
	}

	if( px.y == 2 )
	{
		color = vec4( penY, press, broad, screenY );
		return;
	}
	color = px.x == 0 ? b0 : px.x == 1 ? b1 : px.x == 2 ? b2 : px.x == 3 ? b3 : px.x == 4 ? b4
		: px.x == 8 ? o0 : px.x == 9 ? o1 : px.x == 10 ? o2 : px.x == 11 ? o3 : px.x == 12 ? o4
		: px.x == 16 ? ear : px.x == 17 ? tally : px.x == 18 ? clock : px.x == 19 ? lasting
		: px.x == 20 ? remark : px.x == 21 ? pending : vec4( 0.0 );
}
