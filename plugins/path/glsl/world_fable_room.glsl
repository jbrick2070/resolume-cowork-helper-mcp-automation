#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
// @sim 256x120 f32 linear clamp x1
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

const float PI = 3.14159265, DT = 1.0 / 60.0;
// ---------------------------------------------------------------- the wiring and the room (the same numbers as in the display shader)
const float KEYS_LEFT = -0.84, KEY_PITCH = 0.0525, Y_BOARD = 0.072, Y_WALL = 0.272;
const float SPEED = 3.0;
const float SOCKET_X[ 32 ] = float[ 32 ]( -0.6405, -0.6335, -0.6265, -0.6195, -0.4535, -0.4465, -0.2335, -0.2265, -0.037, -0.030, -0.023,
	0.0165, -0.16, 0.0235, 0.2495, 0.2565, 0.2635, 0.2705, 0.433, 0.440, 0.447, 0.462, 0.35, 0.40,
	0.836, 0.840, 0.844, 0.848, 0.852, 0.856, 0.860, 0.864 );
const float SOCKET_TOP[ 32 ] = float[ 32 ]( 0.212, 0.212, 0.212, 0.212, 0.236, 0.236, 0.236, 0.236, 0.224, 0.224, 0.224,
	0.616, 0.180, 0.616, 0.242, 0.242, 0.242, 0.242, 0.248, 0.248, 0.248, 0.640, 0.180, 0.180,
	0.960, 0.960, 0.960, 0.960, 0.960, 0.960, 0.960, 0.960 );
const int KEY_OFF = 11, KEY_ON = 13;
const float HOME = 32.55;//Where the finger waits while somebody plays: at the end of its rail.
// The air: left, bottom, right and top of the room in the picture, and the first row of the texture that holds it.
const vec4 AIR = vec4( -0.92, 0.20, 0.92, 1.06 );
const int AIR_ROW = 8;
const vec2 FAN_MOUTH = vec2( -0.391, 0.587 ), FAN_AIM = vec2( 0.8253, 0.5646 );
const vec2 SPOUT = vec2( -0.110, 0.474 ), HEATER_TOP = vec2( -0.655, 0.375 ), LAMP_TOP = vec2( 0.26, 0.815 ), BULB = vec2( 0.02, 0.837 ), MOBILE = vec2( -0.15, 0.82 );
const vec4 WINDOW = vec4( 0.565, 0.23, 0.795, 0.58 );//On the wall: left, bottom, right, top of the glass, the heights measured from the floor line.
float keyX( float k ) { return KEYS_LEFT + ( k + 0.5 ) * KEY_PITCH; }

int NOW;
bool started;
float cycle;//Seconds, counted round an hour.

float heard( int age, int row ) { return texelFetch( Sound, ivec2( ( NOW - age + 128 ) % 64, row ), 0 ).r; }
float heardAt( float age, int row )
{
	float a = clamp( age, 0.0, 62.999 );
	int k = int( a );
	return mix( heard( k, row ), heard( k + 1, row ), a - float( k ) );
}
float current( float v ) { return smoothstep( 0.015, 0.45, v ); }
float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float hash2( ivec2 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + 0x9e3779b9U ); }
float noise( vec2 p )
{
	ivec2 i = ivec2( floor( p ) );
	vec2 f = p - floor( p );
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( mix( hash2( i ), hash2( i + ivec2( 1, 0 ) ), f.x ), mix( hash2( i + ivec2( 0, 1 ) ), hash2( i + ivec2( 1, 1 ) ), f.x ), f.y );
}

vec4 was( int x, int y ) { return texelFetch( Last, ivec2( x, y ), 0 ); }
// The finger's pressure, `age` seconds after it began to press, when it holds for `hold` seconds.
float pressed( float age, float hold ) { return 0.85 * smoothstep( 0.0, 0.12, age ) * ( 1.0 - smoothstep( 0.0, 0.20, age - hold ) ); }
// The current that reaches the thing at the end of socket s: the sound of its key, as long ago as the wire is long.
float arriving( int s )
{
	if( !started )
		return 0.0;
	vec4 plug = was( s, 2 );
	if( plug.z < 1.0 )
		return 0.0;
	int key = int( plug.x + 0.5 );
	float along = SOCKET_TOP[ s ] - Y_BOARD + abs( SOCKET_X[ s ] - keyX( float( key ) ) );
	float i = current( heardAt( along * 60.0 / SPEED, key ) );
	vec4 press = was( 6, 0 );
	int finger = int( press.z + 0.5 );
	if( finger == key || ( finger < 4 && key < 4 ) )
		i = max( i, pressed( press.x - along / SPEED, press.y ) );
	//The weight that lies on one key holds it half down.
	vec4 weight = was( 8, 0 );
	int under = int( weight.x + 0.5 );
	if( weight.z >= 1.0 && ( under == key || ( under < 4 && key < 4 ) ) )
		i = max( i, 0.45 );
	return i;
}
// Towards a value, with one time to rise and another to fall.
float follow( float v, float to, float rise, float fall ) { return v + ( to - v ) * DT / ( to > v ? rise : fall ); }

// How fast the fan's air moves at the place r of the picture, in picture heights a second: a jet that widens and slows.
float jet( vec2 r, float speed )
{
	vec2 f = r - FAN_MOUTH;
	float along = dot( f, FAN_AIM ), across = dot( f, vec2( -FAN_AIM.y, FAN_AIM.x ) ), wide = 0.030 + 0.16 * max( along, 0.0 );
	return speed * 0.9 * exp( -across * across / ( wide * wide ) ) * min( 1.0, 0.09 / wide ) * smoothstep( -0.02, 0.03, along );
}
// A slow swirl without sources: the curl of a soft noise.
vec2 swirl( vec2 r, float t )
{
	vec2 q = r * 5.0 + vec2( 0.13, -0.21 ) * t;
	float n = noise( q ), e = 0.35;
	return vec2( noise( q + vec2( 0.0, e ) ) - n, n - noise( q + vec2( e, 0.0 ) ) ) / e;
}
// The wind at the place r, where the air holds `here` (steam, warmth).
vec2 wind( vec2 r, vec4 here, float fanSpeed, float warmth )
{
	//The whole room turns slowly: up where it is warm, to the right under the ceiling, down the cold window, back over the floor.
	vec2 c = ( r - AIR.xy ) / ( AIR.zw - AIR.xy ) * PI;
	float roll = 0.004 + 0.012 * warmth;
	vec2 v = roll * vec2( -sin( c.x ) * cos( c.y ) * PI / ( AIR.w - AIR.y ), cos( c.x ) * sin( c.y ) * PI / ( AIR.z - AIR.x ) );
	//Warm air and steam rise.
	v.y += 0.30 * here.g + 0.17 * here.r;
	//The fan, and the gusts in its jet.
	float j = jet( r, fanSpeed );
	v += j * ( FAN_AIM + 0.8 * swirl( r * 1.6, cycle * 3.0 ) );
	//The air is never quite still.
	v += 0.010 * swirl( r * 0.6 + 7.0, cycle );
	//Nothing leaves through the walls, the floor or the ceiling.
	v.x *= v.x > 0.0 ? smoothstep( AIR.z, AIR.z - 0.07, r.x ) : smoothstep( AIR.x, AIR.x + 0.07, r.x );
	v.y *= v.y > 0.0 ? smoothstep( AIR.w, AIR.w - 0.07, r.y ) : smoothstep( AIR.y, AIR.y + 0.07, r.y );
	return v;
}

void main()
{
	ivec2 px = ivec2( gl_FragCoord.xy );
	NOW = int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) );
	vec4 clock = was( 0, 0 );
	started = clock.a > 0.5;
	cycle = started ? clock.y : 0.0;
	uint frame = uint( clock.x );
	color = vec4( 0.0 );

	if( px.y == 0 )
	{
		vec4 v = started ? was( px.x, 0 ) : vec4( 0.0 );
		if( px.x == 0 )
		{
			//Frames; seconds round an hour; the minute hand, in seconds round an hour, which runs slow when the pendulum is
			//warm; the mark that says the memory has been started.
			float warmth = started ? was( 2, 0 ).w : 0.0;
			color = vec4( mod( v.x + 1.0, 1.6e7 ), mod( v.y + DT, 3600.0 ), mod( v.z + DT / ( 1.0 + 0.25 * warmth ), 3600.0 ), 1.0 );
		}
		else if( px.x == 1 )
		{
			//The hanging light: its brightness (through two soft steps, so that it takes more than a second and a half), what
			//it is heading for, and how long ago it last changed its mind. It may not change again within five seconds.
			vec4 tug = started ? was( 2, 0 ) : vec4( 0.0 );
			float aim = v.z, since = min( v.w + DT, 100.0 );
			if( !started )
				since = 9.0;
			if( since > 5.0 && aim < 0.5 && tug.x > 0.35 )
			{
				aim = 1.0;
				since = 0.0;
			}
			else if( since > 5.0 && aim > 0.5 && tug.x < -0.35 )
			{
				aim = 0.0;
				since = 0.0;
			}
			float half_ = v.y + ( aim - v.y ) * DT / 0.5;
			color = vec4( v.x + ( half_ - v.x ) * DT / 0.5, half_, aim, since );
		}
		else if( px.x == 2 )
		{
			//The tug between the key that switches the light on and the key that switches it off; how long it has been silent;
			//how loud it is; how warm the room has become.
			float tug = clamp( ( v.x + 0.10 * ( arriving( KEY_ON ) - arriving( KEY_OFF ) ) ) * exp( -DT / 2.0 ), -1.0, 1.0 );
			float sum = 0.0;
			for( int r = 3; r < 32; ++r )
				sum += heard( 0, r ) + heard( 2, r );
			sum /= 58.0;
			float loud = v.z + ( sum - v.z ) * ( sum > v.z ? 0.05 : 0.012 );
			float quiet = loud > 0.004 ? v.y * 0.8 : min( v.y + DT / 5.0, 1.0 );
			vec4 bars = started ? was( 0, 3 ) : vec4( 0.0 );
			float stove = 0.25 * ( bars.x + bars.y + bars.z + bars.w ) + ( started ? 0.3 * was( 2, 3 ).x + 0.2 * was( 4, 3 ).x + 0.15 * was( 1, 0 ).x : 0.0 );
			float warmth = v.w + ( stove * ( 1.0 - v.w ) / 45.0 - v.w / 300.0 ) * DT;
			color = vec4( tug, quiet, loud, warmth );
		}
		else if( px.x == 3 )
		{
			//The bulb hangs on its cord and swings in the fan's wind: its angle and how fast that changes. And the dust that
			//the fan has stirred up, which settles over minutes.
			float fanSpeed = started ? was( 1, 3 ).x : 0.0;
			float push = jet( BULB, fanSpeed ) * ( 0.35 + 1.3 * noise( vec2( cycle * 0.9, 3.0 ) ) );
			float rate = v.y + ( 1.3 * push - 4.7 * v.x - 0.13 * v.y ) * DT;
			color = vec4( clamp( v.x + rate * DT, -0.5, 0.5 ), rate, 0.0, v.w + ( fanSpeed * ( 1.0 - v.w ) / 25.0 - v.w / 240.0 ) * DT );
		}
		else if( px.x == 4 )
		{
			//The paper mobile hangs on a thread. The wind twists it up; the thread untwists it again, slowly, to and fro.
			//Two angles (the long rod, the short rod) and how fast they change.
			float fanSpeed = started ? was( 1, 3 ).x : 0.0;
			float push = jet( MOBILE, fanSpeed ) * ( 0.6 + 0.8 * noise( vec2( cycle * 0.6, 9.0 ) ) );
			float rateA = v.y + ( 1.25 * push - 0.020 * v.x - 0.05 * v.y ) * DT;
			float rateB = v.w + ( -2.1 * push - 0.045 * v.z - 0.08 * v.w ) * DT;
			color = vec4( v.x + rateA * DT, rateA, v.z + rateB * DT, rateB );
		}
		else if( px.x == 5 || px.x == 6 )
		{
			//The finger: a slider on a rail under the keys. When nobody has played for five seconds it travels to a key drawn
			//by chance, holds it down for a few seconds, rests, and travels on. As soon as there is sound it lets go and
			//runs back to the end of its rail. finger: where it is (in keys), how fast, where it is going, how long it still rests.
			//press: seconds since it began to press, how long it holds, which key, and what it is doing (0 resting, 1 travelling, 2 pressing).
			vec4 f = started ? was( 5, 0 ) : vec4( HOME, 0.0, HOME, 2.0 ), press = started ? was( 6, 0 ) : vec4( 90.0, 0.0, 40.0, 0.0 );
			float quiet = started ? was( 2, 0 ).y : 0.0, aim = started ? was( 1, 0 ).z : 0.0;
			float mode = press.w;
			f.y += ( ( f.z - f.x ) * 14.0 - f.y * 7.5 ) * DT;
			f.x += f.y * DT;
			f.w -= DT;
			press.x = min( press.x + DT, 90.0 );
			if( mode < 0.5 )
			{
				if( f.w <= 0.0 && quiet > 0.5 )
				{
					//Where next? The first time the standing lamp. Later, one time in five, the key that changes the room's
					//light; otherwise any key that is wired to something.
					float u = hash( frame * 3U + 11U ), k = floor( 32.0 * hash( frame * 7U + 5U ) );
					if( k == 12.0 || k == 22.0 || k == 23.0 )
						k = 14.0 + floor( 4.0 * hash( frame * 31U + 4U ) );
					if( u < 0.2 )
						k = aim > 0.5 ? float( KEY_OFF ) : float( KEY_ON );
					if( press.z > 39.0 )
						k = 15.0;
					f.z = k;
					mode = 1.0;
				}
			}
			else if( mode < 1.5 )
			{
				if( quiet < 0.5 )
				{
					f.z = HOME;
					f.w = 1.0;
					mode = 0.0;
				}
				else if( abs( f.z - f.x ) < 0.04 && abs( f.y ) < 0.3 && quiet > 0.99 )
				{
					press = vec4( 0.0, 2.0 + 4.5 * hash( frame * 13U + 3U ), f.z, 2.0 );
					mode = 2.0;
				}
			}
			else
			{
				if( quiet < 0.5 )
					press.y = min( press.y, press.x );
				if( press.x > press.y + 0.25 )
				{
					mode = 0.0;
					f.w = 1.5 + 4.0 * hash( frame * 17U + 1U );
					if( quiet < 0.5 )
						f.z = HOME;
				}
			}
			press.w = mode;
			color = px.x == 5 ? f : press;
		}
		else if( px.x == 7 )
		{
			//Chance: every three minutes or so two wires change keys. For one frame w holds 1: then the two sockets swap.
			//x counts the seconds down to the next time.
			float left = started ? v.x - DT : 128.0;
			float a = v.y, b = v.z, fire = 0.0;
			if( left < 0.0 )
			{
				//Never the two wires of the room's light: those two keys stay where they are marked.
				a = floor( 32.0 * hash( frame * 19U + 7U ) );
				b = mod( a + 1.0 + floor( 31.0 * hash( frame * 23U + 9U ) ), 32.0 );
				if( a == float( KEY_OFF ) || a == float( KEY_ON ) )
					a = 14.0;
				if( b == float( KEY_OFF ) || b == float( KEY_ON ) || b == a )
					b = a < 20.0 ? 26.0 : 6.0;
				fire = 1.0;
				left = 150.0 + 80.0 * hash( frame * 29U + 2U );
			}
			color = vec4( left, a, b, fire );
		}
		else if( px.x == 8 )
		{
			//A brass weight lies on one key and holds it half down. Every minute or two it is moved to another key: the key
			//it lies on, the key it lay on before, how far it has been carried over (three seconds), and the seconds until it moves again.
			if( !started )
				v = vec4( 21.0, 21.0, 1.0, 50.0 );
			v.z = min( v.z + DT / 3.0, 1.0 );
			v.w -= DT;
			if( v.w < 0.0 )
			{
				float k = floor( 32.0 * hash( frame * 37U + 13U ) );
				if( k == 11.0 || k == 12.0 || k == 13.0 || k == 22.0 || k == 23.0 || k == v.x )
					k = k < 16.0 ? 5.0 + 4.0 * floor( 3.0 * hash( frame * 41U + 6U ) ) : 18.0 + 3.0 * floor( 2.0 * hash( frame * 43U + 8U ) );
				v = vec4( k, v.x, 0.0, 60.0 + 55.0 * hash( frame * 47U + 3U ) );
			}
			color = v;
		}
	}
	else if( px.y == 2 && px.x < 32 )
	{
		//A socket: the key it is wired to, the key it was wired to before, and how far its wire has moved from the one to the other.
		vec4 v = started ? was( px.x, 2 ) : vec4( float( px.x ), float( px.x ), 1.0, 0.0 );
		vec4 plug = started ? was( 7, 0 ) : vec4( 0.0 );
		if( plug.w > 0.5 && ( int( plug.y + 0.5 ) == px.x || int( plug.z + 0.5 ) == px.x ) )
		{
			int other = int( plug.y + 0.5 ) == px.x ? int( plug.z + 0.5 ) : int( plug.y + 0.5 );
			v = vec4( was( other, 2 ).x, v.x, 0.0, 0.0 );
		}
		else
			v.z = min( v.z + DT / 4.0, 1.0 );
		color = v;
	}
	else if( px.y == 3 )
	{
		vec4 v = started ? was( px.x, 3 ) : vec4( 0.0 );
		if( px.x == 0 )
		{
			//The heater: each bar needs seconds to glow and stays hot for half a minute.
			for( int j = 0; j < 4; ++j )
				v[ j ] += arriving( j ) * ( 1.1 - v[ j ] ) * DT / 2.6 - v[ j ] * DT / 22.0;
			color = v;
		}
		else if( px.x == 1 )
		{
			//The fan spins up in a second and coasts for seven. Its angle adds up.
			float i = min( arriving( 4 ) + arriving( 5 ), 1.0 );
			float speed = max( v.x + i * ( 1.0 - v.x ) * DT / 1.2 - v.x * DT / 7.0 - 0.004 * DT, 0.0 );
			color = vec4( speed, mod( v.y + speed * 30.0 * DT, 2.0 * PI ), 0.0, 0.0 );
		}
		else if( px.x == 2 )
		{
			//The kettle: the ring glows in two seconds; the water needs ten seconds of a full ring before it boils, and
			//stays warm for a minute. Steam comes only while it boils and the ring is still hot.
			float i = min( arriving( 6 ) + arriving( 7 ), 1.0 );
			float ring = v.x + i * ( 1.05 - v.x ) * DT / 2.0 - v.x * DT / 9.0;
			float water = min( v.y + ( ring * ring / 9.0 - v.y / 50.0 ) * DT, 1.03 );
			color = vec4( ring, water, smoothstep( 0.93, 1.0, water ) * smoothstep( 0.25, 0.6, ring ), 0.0 );
		}
		else if( px.x == 3 )
		{
			//The tape runs only while a key is held. Ten minutes fill the right-hand reel; then it winds back by itself.
			float i = min( arriving( 8 ) + arriving( 9 ) + arriving( 10 ), 1.0 );
			bool back = v.y < -0.5;
			float speed = back ? v.y : follow( max( v.y, 0.0 ), i, 0.2, 0.5 ), at = v.x + speed * DT / 600.0;
			if( at >= 1.0 )
				speed = -30.0;
			if( back && at <= 0.0 )
				speed = 0.0;
			at = clamp( at, 0.0, 1.0 );
			float left = sqrt( 0.04 + 0.96 * ( 1.0 - at ) ), right = sqrt( 0.04 + 0.96 * at );
			color = vec4( at, speed, mod( v.z + speed * 2.2 * DT / left, 2.0 * PI ), mod( v.w + speed * 2.2 * DT / right, 2.0 * PI ) );
		}
		else if( px.x == 4 )
		{
			//The standing lamp: the current is smoothed, then the filament follows: it cannot flicker.
			float i = min( 0.55 * ( arriving( 14 ) + arriving( 15 ) + arriving( 16 ) + arriving( 17 ) ), 1.0 );
			float soft = follow( v.y, i, 0.22, 0.8 );
			color = vec4( v.x + ( soft - v.x ) * DT / 0.28, soft, 0.0, 0.0 );
		}
		else if( px.x == 5 )
		{
			//The radio: valves warm slowly and glow on. The first key pulls the needle down the dial, the third up.
			float a = arriving( 18 ), b = arriving( 19 ), c = arriving( 20 );
			float power = follow( v.x, min( a + b + c, 1.0 ), 0.7, 3.0 );
			float pull = ( c - a ) * 0.22 + 0.03 * power * sin( 2.0 * PI * cycle / 18.0 + 2.0 * sin( 2.0 * PI * cycle / 50.0 ) );
			float speed = v.z + ( pull - v.z ) * DT / 0.5, needle = started ? v.y + speed * DT : 0.42;
			if( needle < 0.03 || needle > 0.97 )
				speed = 0.0;
			needle = clamp( needle, 0.03, 0.97 );
			float tuned = 0.0;
			for( int s = 0; s < 5; ++s )
			{
				float d = needle - ( 0.14 + 0.19 * float( s ) );
				tuned = max( tuned, exp( -d * d / 0.0006 ) );
			}
			color = vec4( power, needle, speed, tuned * power );
		}
		else if( px.x == 6 )
		{
			//The clock: the phase of its pendulum, whose rod grows as the room warms, so that it swings more slowly; the lamp
			//behind its dial; the hour.
			float warmth = started ? was( 2, 0 ).w : 0.0;
			float hour = started ? v.w : 10.0;
			if( clock.z + DT >= 3600.0 )
				hour = mod( hour + 1.0, 12.0 );
			color = vec4( mod( v.x + 2.0 * PI * DT / ( 1.7 * ( 1.0 + 0.25 * warmth ) ), 2.0 * PI ), follow( v.y, arriving( 21 ), 0.15, 0.6 ), 0.0, hour );
		}
		else if( px.x == 7 || px.x == 8 )
		{
			//Eight small bulbs.
			for( int j = 0; j < 4; ++j )
				v[ j ] = follow( v[ j ], arriving( 24 + 4 * ( px.x - 7 ) + j ), 0.07, 0.22 );
			color = v;
		}
	}
	else if( px.y > AIR_ROW && px.y < 119 && px.x > 0 && px.x < 255 && started )
	{
		//The air. Each cell takes what the wind brings, loses a little, and gains what the kettle, the heater and the lamps give off.
		vec2 r = mix( AIR.xy, AIR.zw, vec2( float( px.x ) + 0.5, float( px.y - AIR_ROW ) + 0.5 ) / vec2( 256.0, 112.0 ) );
		vec4 here = was( px.x, px.y ), bars = was( 0, 3 ), kettle = was( 2, 3 );
		float fanSpeed = was( 1, 3 ).x, warmth = was( 2, 0 ).w;
		vec2 at = ( r - wind( r, here, fanSpeed, warmth ) * DT - AIR.xy ) / ( AIR.zw - AIR.xy );
		at = clamp( at, vec2( 1.0 / 256.0, 1.0 / 112.0 ), vec2( 255.0 / 256.0, 111.0 / 112.0 ) );
		vec4 air = texture( Last, vec2( at.x, ( float( AIR_ROW ) + at.y * 112.0 ) / 120.0 ) );
		float steam = air.r * exp( -DT / 9.0 ), warm = air.g * exp( -DT / 3.5 );
		vec2 d = ( r - SPOUT ) / 0.011;
		steam += kettle.z * 9.0 * DT * exp( -dot( d, d ) );
		d = ( r - HEATER_TOP ) / vec2( 0.095, 0.020 );
		warm += 0.25 * dot( bars, bars ) * 6.0 * DT * exp( -dot( d, d ) );
		d = ( r - SPOUT - vec2( -0.09, -0.07 ) ) / vec2( 0.05, 0.015 );
		warm += kettle.x * 1.5 * DT * exp( -dot( d, d ) );
		d = ( r - LAMP_TOP ) / vec2( 0.04, 0.012 );
		warm += was( 4, 3 ).x * 2.0 * DT * exp( -dot( d, d ) );
		//Steam settles on the cold glass, and the glass clears again over two minutes.
		float fog = 0.0;
		vec2 glass = vec2( r.x, r.y - Y_WALL );
		if( glass.x > WINDOW.x - 0.01 && glass.x < WINDOW.z + 0.01 && glass.y > WINDOW.y - 0.01 && glass.y < WINDOW.w + 0.01 )
			fog = clamp( here.b + ( ( 1.6 * steam + 0.04 * warmth ) * ( 1.0 - here.b ) / 4.0 - here.b / 110.0 ) * DT, 0.0, 1.0 );
		color = vec4( min( steam, 1.0 ), min( warm, 1.0 ), fog, 0.0 );
	}
}
