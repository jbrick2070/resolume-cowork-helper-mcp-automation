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
// The picture, from the bottom: the keys, the loom of wires under the floor, the cut edge of the floor, the floor, the wall.
// One unit is the height of a 16:9 picture.
const float KEYS_LEFT = -0.84, KEY_PITCH = 0.0525;
const float Y_KEY0 = 0.014, Y_KEY1 = 0.058, Y_BOARD = 0.072, Y_UNDER = 0.192, Y_SLAB = 0.200, Y_WALL = 0.272;
const float TILT = 0.30;//A step towards the viewer drops this far on the screen: the floor is seen a little from above.
const float LANE_LOW = 0.089, LANE_HIGH = 0.177, LOOM_BEND = 0.011;
const float SPEED = 3.0;//Current runs along a wire at three picture heights a second.

// Where things stand: x, and the distance from the wall. BIG is how much larger than drawn the low things are.
const float BIG = 1.15;
const vec2 HEATER = vec2( -0.655, 0.20 ), FAN = vec2( -0.425, 0.12 ), KETTLE = vec2( -0.20, 0.12 ), TAPE = vec2( 0.0, 0.16 );
const vec2 LAMP = vec2( 0.26, 0.10 ), RADIO = vec2( 0.52, 0.08 );
const vec2 CLOCK = vec2( 0.47, 0.50 );//On the wall: x and height.
const vec4 WINDOW = vec4( 0.565, 0.23, 0.795, 0.58 );//On the wall: left, bottom, right, top of the glass.
const float FAN_LEAN = 0.6;
const float CEILING = 1.06, CORD = 0.223;//Where the ceiling is in the picture, and how long the cord of the hanging bulb.
const float HOME = 32.55;//Where the finger waits while somebody plays.
const vec4 AIR = vec4( -0.92, 0.20, 0.92, 1.06 );//The room's air in the picture: left, bottom, right, top.
const vec3 MOBILE = vec3( -0.15, 0.745, 0.25 );//The hub of the paper mobile: x, height, distance from the wall.

// The thirty-two sockets under the floor, from the left: four bars of the heater, the fan (2), the kettle's ring (2), the tape
// recorder (3), the room's light off, a dead end, the room's light on, the standing lamp (4), the radio (3), the clock, two
// dead ends, eight small bulbs. SOCKET_X is where each wire comes up, SOCKET_TOP how high it runs on the screen.
const float SOCKET_X[ 32 ] = float[ 32 ]( -0.6405, -0.6335, -0.6265, -0.6195, -0.4535, -0.4465, -0.2335, -0.2265, -0.037, -0.030, -0.023,
	0.0165, -0.16, 0.0235, 0.2495, 0.2565, 0.2635, 0.2705, 0.433, 0.440, 0.447, 0.462, 0.35, 0.40,
	0.836, 0.840, 0.844, 0.848, 0.852, 0.856, 0.860, 0.864 );
const float SOCKET_TOP[ 32 ] = float[ 32 ]( 0.212, 0.212, 0.212, 0.212, 0.236, 0.236, 0.236, 0.236, 0.224, 0.224, 0.224,
	0.616, 0.180, 0.616, 0.242, 0.242, 0.242, 0.242, 0.248, 0.248, 0.248, 0.640, 0.180, 0.180,
	0.960, 0.960, 0.960, 0.960, 0.960, 0.960, 0.960, 0.960 );
const int KEY_OFF = 11, KEY_ON = 13;

const vec3 AMBER = vec3( 1.0, 0.56, 0.16 ), COPPER = vec3( 0.105, 0.070, 0.045 ), COLD = vec3( 0.62, 0.80, 1.0 );

int NOW;//The newest column of the sound picture.
bool live;//Is the simulation pass connected?
// What the room is doing: from the simulation pass or, without it, straight from the sound.
float cycle, ceiling, lamp, fanSpeed, fanAngle, ring, boil, dialTime, hour, swing, dust, warmth, day;
vec4 bars, tape, radio, clockIs, bulbsA, bulbsB, finger, press, mobile, weight;
vec3 ambient, skyLight;
vec2 paperAt[ 4 ], paperSize[ 4 ], rodLeft, rodRight, rodSub;//The mobile: its paper shapes (x, height) and the ends of its rods.
vec2 bulbAt[ 8 ];//Where the small bulbs hang on the wall.

// ---------------------------------------------------------------- the sound
float heard( int age, int row ) { return texelFetch( Sound, ivec2( ( NOW - age + 128 ) % 64, row ), 0 ).r; }
float heardAt( float age, int row )
{
	float a = clamp( age, 0.0, 62.999 );
	int k = int( a );
	return mix( heard( k, row ), heard( k + 1, row ), a - float( k ) );
}
// How much current a sound lets through: nothing for a murmur, half for a clear note.
float current( float v ) { return smoothstep( 0.015, 0.45, v ); }
// A row through a window of two thirds of a second: safe for large lights.
float steady( float row )
{
	float sum = 0.0;
	for( int k = 0; k < 8; ++k )
		sum += ( 0.5 - 0.5 * cos( 6.2831853 * ( float( k ) + 0.5 ) / 8.0 ) ) * texture( Sound, vec2( ( float( ( NOW - 2 - 5 * k + 128 ) % 64 ) + 0.5 ) / 64.0, ( row + 0.5 ) / 32.0 ) ).r;
	return sum * 0.25;
}

// ---------------------------------------------------------------- chance
float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float hash2( ivec2 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + 0x9e3779b9U ); }
float noise( vec2 p )
{
	ivec2 i = ivec2( floor( p ) );
	vec2 f = p - floor( p );
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( mix( hash2( i ), hash2( i + ivec2( 1, 0 ) ), f.x ), mix( hash2( i + ivec2( 0, 1 ) ), hash2( i + ivec2( 1, 1 ) ), f.x ), f.y );
}

// ---------------------------------------------------------------- shapes (distances; negative inside)
float sdLine( vec2 p, vec2 a, vec2 b ) { vec2 d = b - a; return length( p - a - d * clamp( dot( p - a, d ) / max( dot( d, d ), 1e-12 ), 0.0, 1.0 ) ); }
float sdBox( vec2 p, vec2 reach, float round ) { vec2 q = abs( p ) - reach + round; return length( max( q, 0.0 ) ) + min( max( q.x, q.y ), 0.0 ) - round; }
float sdOval( vec2 p, vec2 r ) { return ( length( p / r ) - 1.0 ) * min( r.x, r.y ); }
float fill( float d, float pixel ) { return clamp( 0.5 - d / pixel, 0.0, 1.0 ); }
vec2 turn( vec2 p, float a ) { float c = cos( a ), s = sin( a ); return vec2( c * p.x + s * p.y, c * p.y - s * p.x ); }

float keyX( float k ) { return KEYS_LEFT + ( k + 0.5 ) * KEY_PITCH; }
float floorY( float z ) { return Y_WALL - TILT * z; }

// ---------------------------------------------------------------- the things, as flat shapes standing in the room
// Each takes a point measured from the thing's foot: x to the right, y up.
float sdShade( vec2 q )
{
	float side = ( abs( q.x ) - mix( 0.075, 0.047, ( q.y - 0.452 ) / 0.110 ) ) * 0.97;
	return max( side, max( q.y - 0.562, 0.452 - q.y ) );
}
float sdLamp( vec2 q ) { return min( sdShade( q ), min( sdBox( q - vec2( 0.0, 0.23 ), vec2( 0.0035, 0.23 ), 0.0 ), sdBox( q - vec2( 0.0, 0.008 ), vec2( 0.045, 0.008 ), 0.006 ) ) ); }
float sdHeater( vec2 q ) { return min( sdBox( q - vec2( 0.0, 0.088 ), vec2( 0.105, 0.064 ), 0.014 ), sdBox( vec2( abs( q.x ) - 0.08, q.y - 0.013 ), vec2( 0.012, 0.013 ), 0.003 ) ); }
float sdStool( vec2 q )
{
	float seat = sdBox( q - vec2( 0.0, 0.166 ), vec2( 0.058, 0.007 ), 0.003 );
	float legs = sdLine( vec2( abs( q.x ), q.y ), vec2( 0.042, 0.16 ), vec2( 0.060, 0.0 ) ) - 0.0055;
	return min( min( seat, legs ), sdBox( q - vec2( 0.0, 0.06 ), vec2( 0.052, 0.003 ), 0.0 ) );
}
// The fan is seen from the side and blows to the right, leaning back a little.
vec2 fanHead( vec2 q ) { return turn( q - vec2( 0.0, 0.268 ), FAN_LEAN ); }
float sdFan( vec2 q )
{
	float base = sdBox( q - vec2( 0.0, 0.183 ), vec2( 0.034, 0.010 ), 0.009 );
	float neck = min( sdLine( q, vec2( 0.0, 0.19 ), vec2( 0.0, 0.262 ) ) - 0.0055, length( q - vec2( 0.0, 0.268 ) ) - 0.011 );
	vec2 h = fanHead( q );
	float motor = sdLine( h, vec2( -0.036, 0.014 ), vec2( 0.002, 0.014 ) ) - 0.021;
	float cage = sdOval( h - vec2( 0.030, 0.014 ), vec2( 0.020, 0.080 ) );
	return min( min( base, neck ), min( motor, cage ) );
}
float sdKettleBody( vec2 q )
{
	float body = sdBox( q - vec2( 0.0, 0.174 ), vec2( 0.044, 0.031 ), 0.024 );
	float along = clamp( dot( q - vec2( 0.034, 0.166 ), vec2( 0.042, 0.038 ) ) / 0.003208, 0.0, 1.0 );
	float spout = length( q - vec2( 0.034, 0.166 ) - along * vec2( 0.042, 0.038 ) ) - mix( 0.0095, 0.0050, along );
	float handle = max( abs( length( q - vec2( 0.0, 0.198 ) ) - 0.036 ) - 0.003, 0.203 - q.y );
	return min( min( body, spout ), min( handle, length( q - vec2( 0.0, 0.2105 ) ) - 0.0065 ) );
}
float sdKettleTable( vec2 q )
{
	float top = sdBox( q - vec2( 0.0, 0.126 ), vec2( 0.078, 0.005 ), 0.002 );
	float legs = sdLine( vec2( abs( q.x ), q.y ), vec2( 0.062, 0.121 ), vec2( 0.068, 0.0 ) ) - 0.0045;
	float ring = sdBox( q - vec2( 0.0, 0.137 ), vec2( 0.036, 0.006 ), 0.003 );
	return min( min( top, legs ), min( ring, sdBox( q - vec2( 0.0, 0.045 ), vec2( 0.063, 0.003 ), 0.0 ) ) );
}
float sdTapeTable( vec2 q )
{
	float top = sdBox( q - vec2( 0.0, 0.156 ), vec2( 0.118, 0.005 ), 0.002 );
	float legs = sdBox( vec2( abs( q.x ) - 0.104, q.y - 0.0755 ), vec2( 0.005, 0.0755 ), 0.0 );
	return min( min( top, legs ), sdBox( q - vec2( 0.0, 0.142 ), vec2( 0.108, 0.009 ), 0.0 ) );
}
float sdDeck( vec2 q ) { return sdBox( q - vec2( 0.0, 0.226 ), vec2( 0.098, 0.065 ), 0.010 ); }
float sdSideboard( vec2 q )
{
	float body = sdBox( q - vec2( 0.0, 0.108 ), vec2( 0.128, 0.062 ), 0.004 );
	float legs = sdLine( vec2( abs( q.x ), q.y ), vec2( 0.108, 0.046 ), vec2( 0.114, 0.0 ) ) - 0.004;
	return min( body, legs );
}
float sdSet( vec2 q ) { return sdBox( q - vec2( 0.03, 0.222 ), vec2( 0.078, 0.052 ), 0.016 ); }
// The clock hangs on the wall: a round dial above a narrow case for the pendulum. q is measured from the middle of the dial.
float sdClock( vec2 q ) { return min( length( q ) - 0.052, sdBox( q - vec2( 0.0, -0.105 ), vec2( 0.027, 0.075 ), 0.006 ) ); }

// 0: lamp, 1: radio and sideboard, 2: kettle, 3: fan and stool, 4: tape recorder, 5: heater, 6: clock.
// q is a place in the room: x, and the height above the floor.
float flat_( int which, vec2 q )
{
	if( which == 0 ) return sdLamp( q - vec2( LAMP.x, 0.0 ) );
	if( which == 6 ) return sdClock( q - CLOCK );
	vec2 s = vec2( q.x - ( which == 1 ? RADIO.x : which == 2 ? KETTLE.x : which == 3 ? FAN.x : which == 4 ? TAPE.x : HEATER.x ), q.y ) / BIG;
	if( which == 1 ) return BIG * min( sdSideboard( s ), sdSet( s ) );
	if( which == 2 ) return BIG * min( sdKettleTable( s ), sdKettleBody( s ) );
	if( which == 3 ) return BIG * min( sdStool( s ), sdFan( s ) );
	if( which == 4 ) return BIG * min( sdTapeTable( s ), sdDeck( s ) );
	return BIG * sdHeater( s );
}
const float FLAT_Z[ 7 ] = float[ 7 ]( 0.10, 0.08, 0.12, 0.12, 0.16, 0.20, 0.02 );
const float FLAT_X[ 7 ] = float[ 7 ]( 0.26, 0.52, -0.20, -0.425, 0.0, -0.655, 0.47 );
const float FLAT_WIDE[ 7 ] = float[ 7 ]( 0.08, 0.15, 0.095, 0.105, 0.14, 0.125, 0.055 );
const float FLAT_HIGH[ 7 ] = float[ 7 ]( 0.57, 0.32, 0.255, 0.44, 0.34, 0.18, 0.56 );

// ---------------------------------------------------------------- light
// Three lights throw shadows: the bulb that hangs from the ceiling, the standing lamp, the heater.
// For each: where it is (x, height above the floor, distance from the wall), its colour times its strength.
vec3 lightAt[ 3 ];
vec3 lightIs[ 3 ];
const float LIGHT_SIZE = 0.018;
// What is left when every lamp is out: a little from everywhere, and more near the window.
vec3 ambientAt( vec3 r )
{
	vec2 d = r.xy - vec2( 0.68, 0.40 );
	return ambient + skyLight * 0.25 / ( 1.0 + dot( d, d ) / 0.10 );
}
// How much of the sky's light passes the window at the place w of the wall: nothing through wall and glazing bars.
float glassAt( vec2 w, float soft )
{
	vec2 g = w - WINDOW.xy, size = WINDOW.zw - WINDOW.xy, pane = vec2( 0.5 * size.x, size.y / 3.0 ), h = mod( g, pane ) - 0.5 * pane;
	return fill( max( sdBox( h, 0.5 * pane - 0.0045, 0.0 ), sdBox( g - 0.5 * size, 0.5 * size, 0.0 ) ), soft );
}

// How much of a light leaves in the direction d: the hanging bulb has a tin shade above it, the lamp a cloth one around it.
float through( int which, vec3 d )
{
	float across = length( d.xz );
	if( which == 0 )
		return 0.03 + 0.97 * smoothstep( -0.12, 0.30, -d.y / across - 0.33 );
	if( which == 1 )
	{
		float up = smoothstep( -0.08, 0.08, d.y / across - 1.25 ), down = smoothstep( -0.10, 0.10, -d.y / across - 0.67 );
		return 0.15 + 0.85 * max( up, down );
	}
	return 1.0;
}
// Where the ray from the place r to the light at l passes the plane of the flat thing i, and how soft a shadow is there.
// False if the thing does not stand between, or the ray misses it by far.
bool passes( vec3 r, vec3 l, int i, float pixel, out vec2 q, out float soft )
{
	float z = FLAT_Z[ i ];
	if( ( l.z - z ) * ( r.z - z ) >= 0.0 )
		return false;
	float t = ( z - r.z ) / ( l.z - r.z );
	soft = max( LIGHT_SIZE * t, pixel );
	q = mix( r.xy, l.xy, t );
	return abs( q.x - FLAT_X[ i ] ) < FLAT_WIDE[ i ] + soft && q.y < FLAT_HIGH[ i ] + soft && q.y > -soft;
}
float shade( float d, float soft ) { return clamp( 0.5 + 0.5 * d / soft, 0.0, 1.0 ); }
// How much of the light `which` reaches the place r past the flat things that stand between.
float lit( vec3 r, int which, float pixel )
{
	vec3 l = lightAt[ which ];
	float open = 1.0, soft;
	vec2 q;
	if( passes( r, l, 0, pixel, q, soft ) ) open *= shade( flat_( 0, q ), soft );
	if( passes( r, l, 1, pixel, q, soft ) ) open *= shade( flat_( 1, q ), soft );
	if( passes( r, l, 2, pixel, q, soft ) ) open *= shade( flat_( 2, q ), soft );
	if( passes( r, l, 3, pixel, q, soft ) ) open *= shade( flat_( 3, q ), soft );
	if( passes( r, l, 4, pixel, q, soft ) ) open *= shade( flat_( 4, q ), soft );
	if( passes( r, l, 5, pixel, q, soft ) ) open *= shade( flat_( 5, q ), soft );
	if( passes( r, l, 6, pixel, q, soft ) ) open *= shade( flat_( 6, q ), soft );
	//The paper shapes of the mobile: only the hanging bulb is in front of them.
	if( which == 0 && r.z < MOBILE.z )
	{
		float t = ( MOBILE.z - r.z ) / ( l.z - r.z ), soft = max( LIGHT_SIZE * t, pixel );
		vec2 q = mix( r.xy, l.xy, t );
		if( abs( q.x - MOBILE.x ) < 0.19 && q.y > MOBILE.y - 0.24 && q.y < MOBILE.y )
			for( int i = 0; i < 4; ++i )
				open *= clamp( 0.5 + 0.5 * sdOval( q - paperAt[ i ], paperSize[ i ] ) / soft, 0.0, 1.0 );
	}
	return open;
}
// The light that falls on the wall or the floor at r, which faces n.
vec3 lightOn( vec3 r, vec3 n, float pixel )
{
	vec3 sum = ambientAt( r );
	if( n.y > 0.5 )
	{
		//The sky's light comes steeply through the window and lies on the floor, with the shadows of the glazing bars.
		float g = glassAt( vec2( r.x + r.z, 3.3 * r.z ), 0.010 );
		if( g > 0.0 )
		{
			//Only the sideboard with the radio and the standing lamp can stand in that light.
			if( r.z > FLAT_Z[ 1 ] )
				g *= shade( flat_( 1, vec2( r.x + r.z - FLAT_Z[ 1 ], 3.3 * ( r.z - FLAT_Z[ 1 ] ) ) ), 0.006 );
			if( r.z > FLAT_Z[ 0 ] )
				g *= shade( flat_( 0, vec2( r.x + r.z - FLAT_Z[ 0 ], 3.3 * ( r.z - FLAT_Z[ 0 ] ) ) ), 0.006 );
			sum += skyLight * 1.6 * g;
		}
	}
	for( int i = 0; i < 3; ++i )
	{
		vec3 d = r - lightAt[ i ];
		float d2 = dot( d, d ), facing = max( -dot( d, n ), 0.0 );
		vec3 e = lightIs[ i ] * facing * through( i, d ) / ( d2 * sqrt( d2 ) );
		if( max( e.x, e.z ) > 0.0012 )
			e *= lit( r, i, pixel );
		sum += e;
	}
	return sum;
}
// The same for the front of a flat thing: no shadows, and a little light even from lamps that stand behind it.
vec3 lightFront( vec3 r )
{
	vec3 sum = ambientAt( r );
	for( int i = 0; i < 3; ++i )
	{
		vec3 d = r - lightAt[ i ];
		float d2 = dot( d, d );
		sum += lightIs[ i ] * through( i, d ) * ( max( -d.z, 0.0 ) / ( d2 * sqrt( d2 ) ) + 0.045 / d2 );
	}
	return sum;
}
// The light that catches the edge of a flat thing from the side. n points out of the thing.
vec3 lightRim( vec3 r, vec2 n )
{
	vec3 sum = vec3( 0.0 );
	for( int i = 0; i < 3; ++i )
	{
		vec3 to = lightAt[ i ] - r;
		float d2 = dot( to, to );
		sum += lightIs[ i ] * through( i, -to ) * max( dot( n, to.xy ) * inversesqrt( d2 ), 0.0 ) / d2;
	}
	return sum;
}
vec3 rim( int which, vec2 q, float d, vec3 r )
{
	float edge = smoothstep( -0.007, -0.0008, d );
	if( edge <= 0.0 )
		return vec3( 0.0 );
	vec2 n = normalize( vec2( flat_( which, q + vec2( 0.002, 0.0 ) ) - d, flat_( which, q + vec2( 0.0, 0.002 ) ) - d ) + 1.0e-6 );
	return lightRim( r, n ) * edge;
}
// The colour of something hot: a dull red first, orange later, a little yellow at the top.
vec3 ember( float t ) { return vec3( 1.0, 0.17, 0.025 ) * pow( t, 2.4 ) * 1.25 + vec3( 0.9, 0.55, 0.12 ) * smoothstep( 0.55, 1.0, t ) * 0.8; }

// ---------------------------------------------------------------- the wires
// The wire of one socket on its way through the loom, from the key at x = from to the socket at x = to. It leaves the key
// straight up, crosses over in its own lane and arrives straight up. Returns how far p is from it and how far along it p is.
vec2 wire( vec2 p, float from, float to, float lane )
{
	float u = clamp( ( p.y - lane ) / LOOM_BEND, -1.0, 1.0 ), s = 0.5 + u * ( 0.75 - 0.25 * u * u );
	float slope = ( to - from ) * 0.75 * ( 1.0 - u * u ) / LOOM_BEND;
	return vec2( abs( p.x - mix( from, to, s ) ) * inversesqrt( 1.0 + slope * slope ), p.y - Y_BOARD + abs( to - from ) * s );
}
// Wires that run to the right take the higher lane the further left they start, so that they nest and never cross;
// wires that run to the left do the opposite.
float laneOf( float from, float to )
{
	float k = ( from - KEYS_LEFT ) / KEY_PITCH - 0.5;
	return LANE_LOW + ( LANE_HIGH - LANE_LOW ) * mix( k, 31.0 - k, smoothstep( -0.04, 0.04, to - from ) ) / 31.0;
}
// A socket: the key it is wired to, the key it was wired to before, and how far its wire has moved over (1: plugged in).
vec3 plugOf( int socket ) { return live ? texelFetch( State, ivec2( socket, 2 ), 0 ).xyz : vec3( float( socket ), float( socket ), 1.0 ); }
// The finger's pressure on its key, `age` seconds after it began to press.
float pressed( float age ) { return 0.85 * smoothstep( 0.0, 0.12, age ) * ( 1.0 - smoothstep( 0.0, 0.20, age - press.y ) ); }
bool fingerOn( int key ) { int at = int( press.z + 0.5 ); return live && ( at == key || ( at < 4 && key < 4 ) ); }
bool weightOn( int key ) { int at = int( weight.x + 0.5 ); return weight.z >= 1.0 && ( at == key || ( at < 4 && key < 4 ) ); }
// What a wire shows at a place that is `along` from its key: the sound that went in that long ago.
float running( int key, float along )
{
	float i = current( heardAt( along * 60.0 / SPEED, key ) );
	if( weightOn( key ) )
		i = max( i, 0.45 );
	return fingerOn( key ) ? max( i, pressed( press.x - along / SPEED ) ) : i;
}
// The two wires of the room's light are pale; all the others are copper and glow amber.
vec3 wireGlow( int socket ) { return socket == KEY_OFF || socket == KEY_ON ? vec3( 0.75, 0.90, 1.0 ) : AMBER; }
vec3 wireCloth( int socket ) { return socket == KEY_OFF || socket == KEY_ON ? vec3( 0.11, 0.12, 0.125 ) : COPPER; }

vec3 below( vec2 p, float pixel )
{
	vec3 c = vec3( 0.0080, 0.0078, 0.0092 ) * ( 0.7 + 0.5 * smoothstep( 0.0, Y_UNDER, p.y ) );
	if( p.y > Y_BOARD - 0.004 )
	{
		//The loom.
		vec3 glow = vec3( 0.0 );
		for( int s = 0; s < 32; ++s )
		{
			vec3 plug = plugOf( s );
			int key = int( plug.x + 0.5 );
			float move = plug.z * plug.z * ( 3.0 - 2.0 * plug.z );
			float from = mix( keyX( plug.y ), keyX( plug.x ), move ), to = SOCKET_X[ s ];
			vec2 w = wire( p, from, to, laneOf( from, to ) );
			float top = min( SOCKET_TOP[ s ], Y_UNDER + 0.01 );
			if( p.y > top )
				w.x = length( vec2( w.x, p.y - top ) );
			if( w.x > 0.014 )
				continue;
			c = mix( c, wireCloth( s ) * ( 0.55 + 0.45 * plug.z ), fill( w.x - 0.0007, pixel ) );
			//A dead end is closed with a small cap; a plug sits where the wire meets the board.
			if( top < Y_UNDER )
				c = mix( c, vec3( 0.13, 0.10, 0.07 ), fill( length( p - vec2( to, top ) ) - 0.0028, pixel ) );
			c = mix( c, vec3( 0.20, 0.15, 0.08 ), fill( length( p - vec2( from, Y_BOARD + 0.0015 + 0.008 * sin( PI * plug.z ) ) ) - 0.0026, pixel ) );
			if( plug.z >= 1.0 )
				glow += wireGlow( s ) * running( key, w.y ) * ( 1.6 * fill( w.x - 0.0010, pixel ) + 0.5 * exp( -w.x / 0.0028 ) );
		}
		c += glow;
		//The cut edge of the floor.
		c = mix( c, vec3( 0.16, 0.135, 0.105 ) * ( 0.75 + 0.5 * smoothstep( Y_UNDER, Y_SLAB, p.y ) ), fill( Y_UNDER - p.y, pixel ) );
	}
	if( p.y < Y_BOARD + 0.004 )
	{
		//The keys and the board with their pilot lamps.
		float at = ( p.x - KEYS_LEFT ) / KEY_PITCH, k = floor( at );
		if( k >= 0.0 && k < 32.0 )
		{
			int key = int( k );
			float down = current( max( heard( 0, key ), heard( 1, key ) ) );
			if( fingerOn( key ) )
				down = max( down, pressed( press.x ) );
			if( weightOn( key ) )
				down = max( down, 0.45 );
			bool marked = key == KEY_OFF || key == KEY_ON;
			vec2 q = vec2( ( at - k - 0.5 ) * KEY_PITCH, p.y );
			float body = sdBox( q - vec2( 0.0, 0.5 * ( Y_KEY0 + Y_KEY1 ) - 0.0018 * down ), vec2( 0.5 * KEY_PITCH - 0.0020, 0.5 * ( Y_KEY1 - Y_KEY0 ) ), 0.0045 );
			float up = ( q.y - Y_KEY0 ) / ( Y_KEY1 - Y_KEY0 );
			vec3 ivory = ( marked ? vec3( 0.045, 0.040, 0.040 ) : vec3( 0.60, 0.55, 0.45 ) ) * ( 0.070 + 0.035 * up ) * ( 1.0 - 0.45 * down );
			ivory *= 1.0 - 0.5 * smoothstep( -0.0035, 0.0, body );
			ivory += ( marked ? vec3( 0.75, 0.90, 1.0 ) * 0.05 : AMBER * 0.17 ) * down * exp( -( Y_KEY1 + 0.007 - q.y ) / 0.02 );
			if( marked )
			{
				//The two keys of the room's light carry the signs of a switch: a ring for off, a bar for on. The one that was last obeyed glows.
				float sign_ = key == KEY_OFF ? abs( length( q - vec2( 0.0, 0.034 ) ) - 0.0085 ) - 0.0019 : sdBox( q - vec2( 0.0, 0.034 ), vec2( 0.0019, 0.0105 ), 0.0 );
				float on = key == KEY_OFF ? 1.0 - ceiling : ceiling;
				ivory = mix( ivory, vec3( 0.50, 0.50, 0.46 ) * ( 0.10 + 0.9 * on ) + vec3( 0.75, 0.90, 1.0 ) * 0.5 * on, fill( sign_, pixel ) );
			}
			c = mix( c, ivory, fill( body, pixel ) );
			float board = fill( max( Y_KEY1 + 0.0015 - p.y, p.y - Y_BOARD ), pixel );
			c = mix( c, vec3( 0.014, 0.011, 0.010 ) + vec3( 0.03, 0.022, 0.012 ) * smoothstep( 0.0015, 0.0, abs( p.y - Y_BOARD + 0.0012 ) ), board );
			float lamp_ = length( q - vec2( 0.0, Y_KEY1 + 0.0075 ) );
			vec3 jewel = marked ? vec3( 0.75, 0.90, 1.0 ) : AMBER;
			c = mix( c, jewel * 0.035, fill( lamp_ - 0.0042, pixel ) );
			c += jewel * down * ( 2.2 * fill( lamp_ - 0.0036, pixel ) + 0.55 * exp( -lamp_ / 0.006 ) );
		}
		//A batten ties the four lowest keys together: they are one pitch.
		vec2 b = p - vec2( keyX( 1.5 ), 0.047 );
		float batten = sdBox( b, vec2( 2.0 * KEY_PITCH - 0.006, 0.0042 ), 0.002 );
		c = mix( c, vec3( 0.16, 0.115, 0.06 ) * ( 0.10 + 0.05 * smoothstep( -0.004, 0.004, b.y ) ), fill( batten, pixel ) );
		//The brass weight that lies on one key; while it is carried to another it is lifted.
		float carried = weight.z * weight.z * ( 3.0 - 2.0 * weight.z );
		vec2 g = p - vec2( keyX( mix( weight.y, weight.x, carried ) ), 0.0345 + 0.012 * sin( PI * weight.z ) - 0.0008 * step( 1.0, weight.z ) );
		float brass = min( sdBox( g, vec2( 0.0125, 0.0075 ), 0.002 ), sdBox( g - vec2( 0.0, 0.0105 ), vec2( 0.0045, 0.004 ), 0.0015 ) );
		c = mix( c, c * 0.45, smoothstep( 0.008, 0.0, brass ) * 0.8 );
		c = mix( c, vec3( 0.50, 0.36, 0.13 ) * ( 0.10 + 0.22 * smoothstep( -0.012, 0.012, g.y ) + 0.25 * exp( -( g.x + 0.004 ) * ( g.x + 0.004 ) / 0.00001 ) ), fill( brass, pixel ) );
		//The finger on its rail.
		c = mix( c, vec3( 0.022, 0.017, 0.010 ), fill( abs( p.y - 0.0065 ) - 0.0010, pixel ) * step( abs( p.x ), 0.878 ) );
		if( live )
		{
			float push = pressed( press.x ) / 0.85;
			vec2 f = p - vec2( keyX( finger.x ), 0.0 );
			float slider = min( sdBox( f - vec2( 0.0, 0.0065 ), vec2( 0.011, 0.0045 ), 0.002 ), sdLine( f, vec2( 0.0, 0.010 ), vec2( 0.0, 0.019 + 0.005 * push ) ) - 0.0030 );
			c = mix( c, vec3( 0.20, 0.15, 0.07 ) * ( 0.12 + 0.25 * push ), fill( slider, pixel ) );
		}
	}
	return c;
}

// ---------------------------------------------------------------- the room
vec3 paper( vec2 w, float pixel )
{
	vec3 a = vec3( 0.150, 0.215, 0.205 );
	a *= 1.0 + 0.07 * cos( w.x * 2.0 * PI / 0.036 );
	a *= 0.86 + 0.28 * noise( w * 4.0 ) + 0.06 * noise( w * vec2( 260.0, 40.0 ) ) * clamp( 0.0015 / pixel, 0.0, 1.0 );
	//The wainscot and the skirting board.
	float panel = fill( w.y - 0.205, pixel );
	vec3 wood = vec3( 0.105, 0.070, 0.045 ) * ( 0.90 + 0.20 * noise( w * vec2( 30.0, 3.0 ) ) ) * ( 1.0 - 0.4 * fill( abs( fract( w.x / 0.052 ) - 0.5 ) * 0.052 - 0.0008, pixel ) );
	a = mix( a, wood, panel );
	a *= 1.0 + 0.6 * fill( abs( w.y - 0.2105 ) - 0.0035, pixel ) - 0.4 * fill( abs( w.y - 0.2045 ) - 0.0012, pixel );
	a *= 1.0 + 0.35 * step( w.y, 0.032 ) - 0.5 * fill( abs( w.y - 0.033 ) - 0.0012, pixel );
	return a;
}
vec3 boards( vec2 f, float pixel )
{
	vec3 a = vec3( 0.125, 0.085, 0.052 ) * ( 0.85 + 0.3 * noise( f * vec2( 14.0, 60.0 ) ) );
	a *= 1.0 - 0.45 * fill( abs( fract( f.x / 0.071 ) - 0.5 ) * 0.071 - 0.0008, pixel );
	return a;
}

void thing( inout vec3 front, inout float clear, float d, vec3 c, float pixel )
{
	float a = fill( d, pixel );
	front += clear * a * c;
	clear *= 1.0 - a;
}

void heater( vec2 p, float pixel, inout vec3 front, inout float clear )
{
	vec2 q = vec2( p.x - HEATER.x, p.y - floorY( HEATER.y ) ) / BIG;
	if( abs( q.x ) > 0.11 || q.y > 0.16 || q.y < -0.004 )
		return;
	float px = pixel / BIG, d = sdHeater( q );
	if( d > px )
		return;
	vec3 r = vec3( p.x, q.y * BIG, HEATER.y ), face = lightFront( r );
	vec3 c = vec3( 0.085, 0.060, 0.048 ) * face * ( 0.7 + 0.6 * smoothstep( 0.02, 0.15, q.y ) );
	c += vec3( 0.05, 0.04, 0.035 ) * face * fill( abs( q.y - 0.1465 ) - 0.002, px );
	float recess = sdBox( q - vec2( 0.0, 0.088 ), vec2( 0.088, 0.047 ), 0.006 );
	if( recess < px )
	{
		vec3 inside = vec3( 0.030, 0.028, 0.027 ) * face;
		for( int j = 0; j < 4; ++j )
		{
			float dy = q.y - ( 0.052 + 0.024 * float( j ) );
			vec3 hot = ember( bars[ j ] );
			inside += hot * 0.20 * exp( -abs( dy ) / 0.010 );
			float rod = fill( abs( dy ) - 0.0030, px ) * step( abs( q.x ), 0.081 );
			inside = mix( inside, vec3( 0.07, 0.06, 0.055 ) * face + hot * ( 1.5 + 0.8 * cos( q.x * 2.0 * PI / 0.0062 ) ), rod );
		}
		inside *= 1.0 - 0.8 * fill( abs( mod( q.x + 0.015, 0.03 ) - 0.015 ) - 0.0009, px );
		inside *= 0.55 + 0.45 * smoothstep( 0.0, 0.006, -recess );
		c = mix( c, inside, fill( recess, px ) );
	}
	c += vec3( 0.25, 0.20, 0.16 ) * rim( 5, vec2( p.x, q.y * BIG ), d * BIG, r );
	thing( front, clear, d * BIG, c, pixel );
}

void fan( vec2 p, float pixel, inout vec3 front, inout float clear )
{
	vec2 q = vec2( p.x - FAN.x, p.y - floorY( FAN.y ) ) / BIG;
	if( abs( q.x ) > 0.09 || q.y > 0.385 || q.y < -0.004 )
		return;
	float px = pixel / BIG, stool = sdStool( q ), body = sdFan( q ), d = min( stool, body );
	if( d > px )
		return;
	vec3 r = vec3( p.x, q.y * BIG, FAN.y ), face = lightFront( r );
	vec3 c = vec3( 0.16, 0.095, 0.055 ) * face * ( 0.8 + 0.4 * noise( q * vec2( 300.0, 30.0 ) ) );
	if( body < stool )
	{
		vec2 h = fanHead( q );
		c = vec3( 0.030, 0.050, 0.045 ) * face * ( 1.0 + 1.2 * smoothstep( 0.012, 0.0, abs( h.y - 0.024 ) ) );
		vec2 g = h - vec2( 0.030, 0.014 );
		float cage = sdOval( g, vec2( 0.020, 0.080 ) );
		if( cage < px )
		{
			//Inside the cage: what is behind shows through, the blades as slivers that melt into a blur as they gather speed.
			vec3 inside = vec3( 0.0 );
			float see = 0.72;
			float blur = smoothstep( 0.10, 0.45, fanSpeed ), blades = 0.0;
			for( int j = 0; j < 3; ++j )
			{
				float a = fanAngle + 2.0944 * float( j ), tip = 0.070 * cos( a );
				blades = max( blades, fill( sdLine( g, vec2( -0.004, 0.0 ), vec2( 0.004 + 0.004 * sin( a ), tip ) ) - 0.0045, px ) );
			}
			blades = mix( blades, 0.45 * step( abs( g.x ), 0.0085 ) * smoothstep( 0.074, 0.060, abs( g.y ) ), blur );
			vec3 blade = vec3( 0.20, 0.17, 0.11 ) * face;
			//The wires of the cage: brass.
			float ribs = min( abs( cage + 0.001 ) - 0.0010, min( abs( sdOval( g, vec2( 0.011, 0.080 ) ) ) - 0.0007, abs( g.x ) - 0.0007 ) );
			ribs = min( ribs, abs( abs( g.y ) - 0.040 ) - 0.0007 );
			float wires = fill( ribs, px );
			vec3 brass = vec3( 0.42, 0.30, 0.12 ) * ( face + 0.6 * lightRim( r, vec2( 0.3, 0.95 ) ) );
			c = mix( blade * blades, brass, wires );
			float cover = max( wires, blades );
			//What is not wire or blade lets the wall through.
			float a = fill( d, px ) * cover;
			front += clear * a * c;
			clear *= 1.0 - a;
			return;
		}
	}
	c += vec3( 0.22, 0.20, 0.16 ) * rim( 3, vec2( p.x, q.y * BIG ), d * BIG, r );
	thing( front, clear, d * BIG, c, pixel );
}

void kettle( vec2 p, float pixel, inout vec3 front, inout float clear )
{
	vec2 q = vec2( p.x - KETTLE.x, p.y - floorY( KETTLE.y ) ) / BIG;
	if( abs( q.x ) > 0.085 || q.y > 0.225 || q.y < -0.004 )
		return;
	float px = pixel / BIG, table = sdKettleTable( q ), body = sdKettleBody( q ), d = min( table, body );
	if( d > px )
		return;
	vec3 r = vec3( p.x, q.y * BIG, KETTLE.y ), face = lightFront( r );
	vec3 c = vec3( 0.15, 0.09, 0.05 ) * face * ( 0.8 + 0.4 * noise( q * vec2( 40.0, 300.0 ) ) );
	//The ring glows under the kettle.
	float coil = sdBox( q - vec2( 0.0, 0.137 ), vec2( 0.036, 0.006 ), 0.003 );
	c = mix( c, vec3( 0.025, 0.022, 0.020 ) * face + ember( ring ) * ( 0.9 + 0.5 * cos( q.x * 2.0 * PI / 0.008 ) ), fill( coil, px ) );
	if( body < table )
	{
		//Copper: a bright stripe where the light sits, dark towards the edges.
		float round_ = 0.30 + 0.9 * exp( -( q.x + 0.015 ) * ( q.x + 0.015 ) / 0.00022 ) + 0.25 * exp( -( q.x - 0.030 ) * ( q.x - 0.030 ) / 0.00006 );
		c = vec3( 0.50, 0.23, 0.10 ) * face * round_ * ( 0.75 + 0.35 * smoothstep( 0.143, 0.205, q.y ) );
		c += ember( ring ) * 0.35 * smoothstep( 0.165, 0.143, q.y );
		c *= 1.0 - 0.5 * fill( abs( q.y - 0.197 ) - 0.0010, px ) * step( abs( q.x ), 0.03 );
	}
	c += vec3( 0.50, 0.30, 0.18 ) * rim( 2, vec2( p.x, q.y * BIG ), d * BIG, r ) * ( body < table ? 1.6 : 0.5 );
	thing( front, clear, d * BIG, c, pixel );
}

void recorder( vec2 p, float pixel, inout vec3 front, inout float clear )
{
	vec2 q = vec2( p.x - TAPE.x, p.y - floorY( TAPE.y ) ) / BIG;
	if( abs( q.x ) > 0.125 || q.y > 0.30 || q.y < -0.004 )
		return;
	float px = pixel / BIG, table = sdTapeTable( q ), deck = sdDeck( q ), d = min( table, deck );
	if( d > px )
		return;
	vec3 r = vec3( p.x, q.y * BIG, TAPE.y ), face = lightFront( r );
	vec3 c = vec3( 0.15, 0.09, 0.05 ) * face * ( 0.8 + 0.4 * noise( q * vec2( 40.0, 300.0 ) ) );
	if( deck < table )
	{
		c = vec3( 0.060, 0.075, 0.070 ) * face * ( 0.85 + 0.3 * noise( q * 700.0 ) * clamp( 0.002 / px, 0.0, 1.0 ) );
		//The plate that carries the reels.
		float plate = sdBox( q - vec2( 0.0, 0.243 ), vec2( 0.090, 0.041 ), 0.006 );
		c = mix( c, vec3( 0.33, 0.31, 0.26 ) * face, fill( plate, px ) );
		for( int side = 0; side < 2; ++side )
		{
			vec2 g = q - vec2( side == 0 ? -0.047 : 0.047, 0.245 );
			float rr = length( g ), wound = side == 0 ? 1.0 - tape.x : tape.x;
			float pack = 0.012 + 0.024 * sqrt( 0.04 + 0.96 * wound ), a = atan( g.y, g.x ) - ( side == 0 ? tape.z : tape.w );
			//The tape on the reel, the flange with its three windows, the hub.
			vec3 reel = mix( vec3( 0.055, 0.035, 0.025 ) * face * ( 0.8 + 0.4 * cos( rr * 2600.0 ) * clamp( 0.0012 / px, 0.0, 1.0 ) ), vec3( 0.30, 0.29, 0.27 ) * face, fill( pack - rr, px ) );
			float windows = smoothstep( 0.55, 0.75, cos( 3.0 * a ) ) * fill( abs( rr - 0.024 ) - 0.009, px );
			reel = mix( vec3( 0.42, 0.42, 0.40 ) * face, reel, 0.45 + 0.55 * windows );
			reel = mix( reel, vec3( 0.10, 0.10, 0.10 ) * face, fill( rr - 0.0105, px ) );
			reel = mix( reel, vec3( 0.50, 0.50, 0.48 ) * face, fill( abs( rr - 0.0385 ) - 0.0008, px ) );
			float spokes = fill( abs( sin( 1.5 * a ) ) * rr - 0.0016, px ) * fill( rr - 0.0105, px );
			reel = mix( reel, vec3( 0.45, 0.45, 0.43 ) * face, spokes );
			c = mix( c, reel, fill( rr - 0.0393, px ) );
		}
		//The heads, the keys, the meter and the small lamp that shows the tape is running.
		c = mix( c, vec3( 0.045, 0.045, 0.045 ) * face, fill( sdBox( q - vec2( 0.0, 0.2075 ), vec2( 0.020, 0.0055 ), 0.002 ), px ) );
		float keys = sdBox( vec2( mod( q.x + 0.056, 0.016 ) - 0.008, q.y - 0.176 ), vec2( 0.0062, 0.0075 ), 0.0015 );
		c = mix( c, vec3( 0.42, 0.40, 0.34 ) * face, fill( keys, px ) * step( abs( q.x + 0.024 ), 0.032 ) );
		vec2 m = q - vec2( 0.045, 0.178 );
		float meter = sdBox( m, vec2( 0.017, 0.009 ), 0.002 );
		vec3 dial = vec3( 0.50, 0.44, 0.30 ) * ( face + AMBER * 0.25 * abs( tape.y ) );
		float swing = -0.7 + 1.4 * clamp( abs( tape.y ), 0.0, 1.0 );
		dial = mix( dial, vec3( 0.02 ), fill( sdLine( m, vec2( 0.0, -0.007 ), vec2( 0.012 * sin( swing ), -0.007 + 0.012 * cos( swing ) ) ) - 0.0006, px ) );
		c = mix( c, dial, fill( meter, px ) );
		float pilot = length( q - vec2( 0.080, 0.178 ) );
		c = mix( c, vec3( 0.05, 0.02, 0.01 ) + AMBER * 1.8 * clamp( abs( tape.y ), 0.0, 1.0 ), fill( pilot - 0.0038, px ) );
	}
	c += vec3( 0.20, 0.20, 0.18 ) * rim( 4, vec2( p.x, q.y * BIG ), d * BIG, r );
	thing( front, clear, d * BIG, c, pixel );
}

void standingLamp( vec2 p, float pixel, inout vec3 front, inout float clear )
{
	vec2 q = vec2( p.x - LAMP.x, p.y - floorY( LAMP.y ) );
	if( abs( q.x ) > 0.085 || q.y > 0.57 || q.y < -0.004 )
		return;
	float d = sdLamp( q );
	if( d > pixel )
		return;
	vec3 r = vec3( p.x, q.y, LAMP.y ), face = lightFront( r );
	//Brass.
	vec3 c = vec3( 0.36, 0.25, 0.10 ) * ( face * ( 0.5 + 1.2 * exp( -( q.x + 0.0012 ) * ( q.x + 0.0012 ) / 0.000003 ) ) + 0.5 * lightRim( r, vec2( sign( q.x ), 0.3 ) ) );
	float cloth = sdShade( q );
	if( cloth < pixel )
	{
		//The shade: parchment, lit from inside. The bulb shows through as a soft bright place; the pleats run from top to bottom.
		float across = q.x / mix( 0.075, 0.047, ( q.y - 0.452 ) / 0.110 ), pleats = 0.94 + 0.06 * cos( asin( clamp( across, -1.0, 1.0 ) ) * 38.0 );
		vec3 lit_ = lightIs[ 1 ] * 30.0 * ( 0.42 + 0.9 * exp( -dot( q - vec2( 0.0, 0.500 ), q - vec2( 0.0, 0.500 ) ) / 0.0016 ) ) * ( 1.0 - 0.35 * across * across );
		vec3 shade = ( vec3( 0.50, 0.42, 0.30 ) * lightFront( vec3( p.x, q.y, 0.2 ) ) + lit_ * vec3( 1.0, 0.92, 0.80 ) ) * pleats;
		shade *= 1.0 - 0.45 * fill( min( abs( q.y - 0.457 ), abs( q.y - 0.557 ) ) - 0.0022, pixel );
		c = mix( c, shade, fill( cloth, pixel ) );
	}
	thing( front, clear, d, c, pixel );
}

void wireless( vec2 p, float pixel, inout vec3 front, inout float clear )
{
	vec2 q = vec2( p.x - RADIO.x, p.y - floorY( RADIO.y ) ) / BIG;
	if( abs( q.x ) > 0.135 || q.y > 0.28 || q.y < -0.004 )
		return;
	float px = pixel / BIG, board = sdSideboard( q ), set = sdSet( q ), d = min( board, set );
	if( d > px )
		return;
	vec3 r = vec3( p.x, q.y * BIG, RADIO.y ), face = lightFront( r );
	//The sideboard: teak, two doors.
	vec3 c = vec3( 0.20, 0.105, 0.050 ) * face * ( 0.8 + 0.4 * noise( q * vec2( 25.0, 260.0 ) ) );
	c *= 1.0 - 0.5 * fill( abs( q.x ) - 0.0009, px ) * step( 0.052, q.y ) - 0.35 * fill( abs( q.y - 0.160 ) - 0.0009, px );
	c = mix( c, vec3( 0.40, 0.30, 0.12 ) * face, fill( length( vec2( abs( q.x ) - 0.012, q.y - 0.110 ) ) - 0.0035, px ) );
	if( set < board )
	{
		vec2 s = q - vec2( 0.03, 0.222 );
		//The set: dark bakelite; cloth over the loudspeaker on the left, the lit dial on the right, two knobs.
		c = vec3( 0.075, 0.040, 0.028 ) * face * ( 0.8 + 0.5 * smoothstep( -0.05, 0.05, s.y ) );
		float grille = sdBox( s - vec2( -0.030, 0.004 ), vec2( 0.036, 0.034 ), 0.010 );
		vec3 cloth = vec3( 0.30, 0.23, 0.12 ) * face * ( 0.8 + 0.2 * cos( s.x * 2.0 * PI / 0.0035 ) * cos( s.y * 2.0 * PI / 0.0035 ) * clamp( 0.0012 / px, 0.0, 1.0 ) );
		cloth += vec3( 1.0, 0.45, 0.12 ) * 0.10 * radio.x * exp( -dot( s - vec2( -0.030, -0.006 ), s - vec2( -0.030, -0.006 ) ) / 0.0004 );
		cloth *= 1.0 - 0.6 * fill( abs( mod( s.y + 0.0085, 0.017 ) - 0.0085 ) - 0.0011, px );
		c = mix( c, cloth, fill( grille, px ) );
		vec2 g = s - vec2( 0.042, 0.014 );
		float glass = sdBox( g, vec2( 0.026, 0.018 ), 0.004 );
		if( glass < px )
		{
			vec3 dial = vec3( 0.30, 0.27, 0.18 ) * face + vec3( 1.0, 0.86, 0.52 ) * radio.x * ( 0.9 + 0.5 * smoothstep( 0.018, -0.018, g.y ) );
			float ticks = fill( abs( mod( g.x + 0.002, 0.004 ) - 0.002 ) - 0.0005, px ) * step( abs( g.y - 0.004 ), mod( floor( ( g.x + 0.002 ) / 0.004 ), 4.0 ) < 0.5 ? 0.006 : 0.003 );
			dial *= 1.0 - 0.75 * ticks * step( abs( g.x ), 0.022 );
			float needle = abs( g.x - ( radio.y - 0.5 ) * 0.044 ) - 0.0007;
			dial = mix( dial, vec3( 0.55, 0.05, 0.02 ) * ( face + radio.x ), fill( needle, px ) * step( abs( g.y ), 0.014 ) );
			c = mix( c, dial, fill( glass, px ) );
		}
		float knobs = length( vec2( abs( g.x ) - 0.014, g.y + 0.036 ) ) - 0.0075;
		c = mix( c, vec3( 0.50, 0.45, 0.33 ) * face * ( 0.7 + 0.6 * smoothstep( 0.0, -0.007, knobs ) ), fill( knobs, px ) );
		//The magic eye closes when a station is found.
		float eye = length( s - vec2( 0.042, 0.040 ) ) - 0.0052;
		c = mix( c, vec3( 0.01, 0.02, 0.01 ) + vec3( 0.25, 1.0, 0.45 ) * radio.x * ( 0.35 + 1.4 * radio.w ), fill( eye, px ) );
	}
	c += vec3( 0.25, 0.18, 0.12 ) * rim( 1, vec2( p.x, q.y * BIG ), d * BIG, r );
	thing( front, clear, d * BIG, c, pixel );
}

void wallClock( vec2 p, float pixel, inout vec3 front, inout float clear )
{
	vec2 q = vec2( p.x, p.y - Y_WALL + TILT * 0.02 ) - CLOCK;
	if( abs( q.x ) > 0.056 || q.y > 0.056 || q.y < -0.185 )
		return;
	float d = sdClock( q );
	if( d > pixel )
		return;
	vec3 r = vec3( p.x, q.y + CLOCK.y, 0.02 ), face = lightFront( r );
	vec3 c = vec3( 0.13, 0.075, 0.040 ) * face * ( 0.8 + 0.4 * noise( q * vec2( 300.0, 30.0 ) ) );
	//The pendulum behind its glass: the rod grows as the room warms, and then it swings more slowly.
	float glass = sdBox( q - vec2( 0.0, -0.110 ), vec2( 0.020, 0.062 ), 0.004 );
	if( glass < pixel )
	{
		vec3 inside = vec3( 0.022, 0.016, 0.012 ) * face;
		float rod = 0.105 + 0.022 * warmth, a = 0.20 * sin( clockIs.x );
		vec2 bob = vec2( 0.0, -0.048 ) + rod * vec2( sin( a ), -cos( a ) );
		inside = mix( inside, vec3( 0.30, 0.22, 0.09 ) * face, fill( sdLine( q, vec2( 0.0, -0.048 ), bob ) - 0.0010, pixel ) );
		float disc = length( q - bob ) - 0.0115;
		inside = mix( inside, vec3( 0.55, 0.40, 0.14 ) * ( face * ( 0.6 + 0.9 * smoothstep( 0.012, 0.0, length( q - bob + vec2( 0.003, -0.003 ) ) ) ) + 0.004 ), fill( disc, pixel ) );
		c = mix( c, inside, fill( glass, pixel ) );
	}
	float rr = length( q );
	if( rr < 0.05 )
	{
		//The dial: lit from behind while its key is held, and faintly luminous otherwise.
		vec3 dial = vec3( 0.52, 0.48, 0.38 ) * face + vec3( 0.90, 0.96, 0.80 ) * ( 0.012 + 1.3 * clockIs.y ) * ( 1.0 - 0.4 * rr * rr / 0.002 );
		float a = atan( q.x, q.y ), tick = abs( mod( a + PI / 12.0, PI / 6.0 ) - PI / 12.0 ) * rr;
		dial *= 1.0 - 0.85 * fill( tick - 0.0011, pixel ) * step( 0.035, rr ) * step( rr, 0.041 );
		float minutes = dialTime / 3600.0 * 2.0 * PI, hours = ( hour + dialTime / 3600.0 ) / 12.0 * 2.0 * PI;
		float hands = min( sdLine( q, vec2( 0.0 ), 0.024 * vec2( sin( hours ), cos( hours ) ) ) - 0.0019, sdLine( q, vec2( 0.0 ), 0.036 * vec2( sin( minutes ), cos( minutes ) ) ) - 0.0013 );
		dial = mix( dial, vec3( 0.012 ), fill( min( hands, rr - 0.0035 ), pixel ) );
		c = mix( c, dial, fill( rr - 0.044, pixel ) );
	}
	thing( front, clear, d, c, pixel );
}

// The sky: night for most of the time, and now and then a dawn. `up` is the height in the sky, 0 at the horizon.
vec3 sky( float up )
{
	vec3 dark = mix( vec3( 0.034, 0.056, 0.105 ), vec3( 0.008, 0.016, 0.042 ), smoothstep( 0.0, 0.30, up ) );
	vec3 dawn = mix( vec3( 0.80, 0.47, 0.33 ), vec3( 0.16, 0.27, 0.44 ), smoothstep( 0.0, 0.34, up ) );
	return mix( dark, dawn, day );
}
float star( vec2 g, float soft )
{
	vec2 cell = floor( g * 38.0 ), f = g * 38.0 - cell - 0.5;
	float h = hash2( ivec2( cell ) + 77 );
	return step( 0.86, h ) * ( 0.4 + 0.6 * fract( h * 57.0 ) ) * smoothstep( 0.10 + 0.5 * soft, 0.0, length( f - 0.5 * ( vec2( fract( h * 13.0 ), fract( h * 29.0 ) ) - 0.5 ) ) ) * ( 1.0 - day );
}
// What is seen through the glass: sky, a house across the street with a few lit windows, a street lamp. `soft` is how much the glass is fogged.
vec3 night( vec2 g, float soft, float pixel )
{
	float blur = pixel + 0.05 * soft;
	vec3 c = sky( g.y ) + vec3( 0.7, 0.8, 1.0 ) * 0.55 * star( g, soft ) * step( 0.17, g.y ) / ( 1.0 + 6.0 * soft );
	//The house: a roof, a chimney, three windows; one of them goes dark and light again over minutes.
	float house = max( g.y - 0.150 + 0.55 * abs( g.x - 0.150 ), g.y - 0.135 );
	house = min( house, max( abs( g.x - 0.205 ) - 0.010, g.y - 0.172 ) );
	house = max( house, 0.045 - g.x );
	c = mix( c, mix( vec3( 0.004, 0.006, 0.012 ), vec3( 0.10, 0.09, 0.10 ), day ), smoothstep( blur, -blur, house ) );
	for( int j = 0; j < 3; ++j )
	{
		vec2 w = g - vec2( 0.090 + 0.045 * float( j ), j == 1 ? 0.060 : 0.098 );
		float glow = ( j == 2 ? smoothstep( -0.2, 0.2, sin( 2.0 * PI * cycle / 300.0 + 1.0 ) ) : j == 0 ? 0.55 : 1.0 ) * ( 1.0 - 0.8 * day );
		c += vec3( 1.0, 0.62, 0.25 ) * 0.42 * glow * smoothstep( blur, -blur, sdBox( w, vec2( 0.008, 0.011 ), 0.0 ) ) * ( 0.012 * 0.016 ) / ( 0.012 * 0.016 + 0.9 * blur * blur );
	}
	//The street lamp: a cold point with a halo, which swells when the glass is fogged.
	vec2 l = g - vec2( 0.045, 0.118 );
	c = mix( c, vec3( 0.003, 0.004, 0.008 ), smoothstep( blur, -blur, max( abs( l.x + 0.012 ) - 0.0022, l.y ) ) );
	float d2 = dot( l, l ), size = 0.006 + 0.045 * soft;
	c += COLD * ( 1.0 - day ) * ( 1.4 * exp( -d2 / ( size * size ) ) * 0.000036 / ( size * size ) * ( 1.0 + 25.0 * soft ) + 0.05 * exp( -sqrt( d2 ) / 0.05 ) );
	return c;
}

// The air at the place p of the picture: steam, warm air, fog on the window.
vec4 airAt( vec2 p )
{
	if( !live )
		return vec4( 0.0 );
	vec2 at = clamp( ( p - AIR.xy ) / ( AIR.zw - AIR.xy ), vec2( 0.0, 0.5 / 112.0 ), vec2( 1.0 ) );
	return texture( State, vec2( at.x, ( 8.0 + at.y * 112.0 ) / 120.0 ) );
}
// The light that something small in the air catches at the place r of the room: no shadows.
vec3 lightInAir( vec3 r )
{
	vec3 sum = ambientAt( r ) * 0.7 + skyLight * 1.2 * glassAt( vec2( r.x + r.z, r.y + 3.3 * r.z ), 0.012 );
	for( int i = 0; i < 3; ++i )
	{
		vec3 d = r - lightAt[ i ];
		sum += lightIs[ i ] * through( i, d ) * 0.30 / ( dot( d, d ) + 0.004 );
	}
	return sum;
}

// The paper mobile: threads, two rods, four paper shapes that turn.
void mobileHangs( vec2 p, float pixel, inout vec3 front, inout float clear )
{
	vec2 q = vec2( p.x, p.y - Y_WALL + TILT * MOBILE.z );
	if( abs( q.x - MOBILE.x ) > 0.15 || q.y < MOBILE.y - 0.215 )
		return;
	vec3 face = lightFront( vec3( q, MOBILE.z ) );
	float lines = min( sdLine( q, MOBILE.xy, MOBILE.xy + vec2( 0.0, 1.0 ) ), sdLine( q, rodLeft, rodRight ) );
	lines = min( lines, min( sdLine( q, rodLeft, rodSub ), sdLine( q, rodSub - vec2( rodSub.x - paperAt[ 0 ].x, 0.0 ), rodSub + vec2( paperAt[ 1 ].x - rodSub.x, 0.0 ) ) ) );
	lines = min( lines, min( sdLine( q, vec2( paperAt[ 0 ].x, rodSub.y ), paperAt[ 0 ] ), sdLine( q, vec2( paperAt[ 1 ].x, rodSub.y ), paperAt[ 1 ] ) ) );
	lines = min( lines, sdLine( q, rodRight, paperAt[ 3 ] ) );
	thing( front, clear, lines - 0.0008, vec3( 0.20, 0.17, 0.12 ) * face, pixel );
	for( int i = 0; i < 4; ++i )
	{
		float d = sdOval( q - paperAt[ i ], paperSize[ i ] );
		if( d > pixel )
			continue;
		float turned = paperSize[ i ].x / paperSize[ i ].y;
		vec3 sheet = ( i == 2 ? vec3( 0.60, 0.11, 0.05 ) : vec3( 0.62, 0.58, 0.50 ) ) * face * ( 0.45 + 0.55 * turned );
		thing( front, clear, d, sheet, pixel );
	}
}

// Dust in the air: specks that drift, and show only where light falls on them.
vec3 motes( vec2 p, float pixel )
{
	vec3 c = vec3( 0.0 );
	for( int layer = 0; layer < 2; ++layer )
	{
		float grid = layer == 0 ? 0.083 : 0.127;
		vec2 cell = floor( p / grid + float( layer ) * 0.37 );
		ivec2 id = ivec2( cell ) + 131 * layer;
		float h = hash2( id ), k = hash2( id + 71 );
		if( h > 0.22 + 0.60 * dust )
			continue;
		vec2 at = ( cell - float( layer ) * 0.37 + 0.5 + 0.34 * vec2( sin( 2.0 * PI * cycle * floor( 60.0 + 90.0 * k ) / 3600.0 + 40.0 * h ), sin( 2.0 * PI * cycle * floor( 50.0 + 70.0 * h ) / 3600.0 + 50.0 * k ) ) ) * grid;
		float d = length( p - at );
		if( d > 1.6 * pixel + 0.0006 || at.y < Y_WALL - 0.02 )
			continue;
		float z = 0.22 + 0.20 * fract( k * 17.0 );
		c += lightInAir( vec3( at.x, at.y - Y_WALL + TILT * z, z ) ) * ( 0.25 + 0.75 * fract( h * 91.0 ) ) * 0.35 * smoothstep( 1.2 * pixel + 0.0005, 0.0, d );
	}
	return c;
}

// Outside the room, for screens that are taller or wider than sixteen to nine: the house stands in the night.
vec3 outside( vec2 p, float pixel )
{
	vec3 c = sky( 0.06 + ( p.y - 0.2 ) * 0.30 ) * 0.7 + vec3( 0.7, 0.8, 1.0 ) * 0.5 * star( p * 0.45, 0.0 );
	//The moon.
	float moon = length( p - vec2( 0.38, 2.42 ) );
	c += vec3( 0.80, 0.86, 0.95 ) * ( 1.0 - 0.7 * day ) * ( fill( moon - 0.045, pixel ) + 0.10 * exp( -moon / 0.16 ) );
	//The roof over the room, and what is under it.
	float roof = p.y - CEILING - 0.045 - 0.62 * ( 1.0 - abs( p.x ) / 1.04 );
	if( roof < 0.012 && p.y > CEILING )
	{
		vec3 attic = vec3( 0.0085, 0.0080, 0.0090 ) * ( 1.0 + 0.6 * fill( abs( mod( p.x + 0.13, 0.26 ) - 0.13 ) - 0.006, pixel ) );
		attic = mix( attic, vec3( 0.16, 0.135, 0.105 ) * 0.9, fill( p.y - CEILING - 0.035, pixel ) );
		c = mix( c, mix( attic, vec3( 0.035, 0.030, 0.030 ), smoothstep( -0.014, -0.010, roof ) ), fill( roof, pixel ) );
	}
	//The side walls, cut, and the ground.
	if( p.y <= CEILING + 0.035 )
		c = mix( c, vec3( 0.16, 0.135, 0.105 ) * 0.9, fill( abs( abs( p.x ) - 0.9475 ) - 0.0175, pixel ) );
	c = mix( c, vec3( 0.0080, 0.0078, 0.0092 ) * 0.8, fill( p.y - Y_SLAB, pixel ) );
	return c;
}

// ---------------------------------------------------------------- the picture
vec3 room( vec2 p, float pixel )
{
	vec3 front = vec3( 0.0 );
	float clear = 1.0;
	//The air first: warm air bends the sight of everything behind it.
	vec2 seen = p;
	vec4 air = airAt( p );
	if( air.g > 0.008 )
		p += air.g * 0.0045 * ( vec2( noise( p * 60.0 + vec2( 0.0, -2.5 * cycle ) ), noise( p * 60.0 + vec2( 31.0, -2.5 * cycle ) ) ) - 0.5 );
	//The hanging bulb under its tin shade, nearest to us. It swings on its cord.
	vec2 e = p - vec2( 0.02, CEILING ), pb = vec2( e.x * cos( swing ) + e.y * sin( swing ), e.y * cos( swing ) - e.x * sin( swing ) + CORD );
	if( abs( pb.x ) < 0.07 )
	{
		float tin = max( abs( pb.x ) - mix( 0.050, 0.010, ( pb.y - 0.004 ) / 0.034 ), max( pb.y - 0.038, 0.004 - pb.y ) );
		float cord = max( abs( pb.x ) - 0.0013, max( 0.036 - pb.y, pb.y - CORD ) );
		float bulb = length( pb - vec2( 0.0, -0.004 ) ) - 0.0135;
		vec3 glass = vec3( 0.05, 0.055, 0.06 ) * ( 0.2 + 30.0 * ambientAt( vec3( 0.02, 0.7, 0.45 ) ) ) + lightIs[ 0 ] * 40.0;
		thing( front, clear, min( tin, cord ), vec3( 0.022, 0.050, 0.040 ) * ( 0.012 + 12.0 * lightFront( vec3( 0.02, 0.8, 0.5 ) ) ) + lightIs[ 0 ] * 1.5 * smoothstep( 0.012, 0.004, pb.y ), pixel );
		thing( front, clear, bulb, glass, pixel );
	}
	mobileHangs( p, pixel, front, clear );
	//The flat things, from the nearest to the furthest; between them the steam.
	heater( p, pixel, front, clear );
	recorder( p, pixel, front, clear );
	if( air.r > 0.003 )
	{
		float veil = 1.0 - exp( -2.6 * air.r * ( 0.45 + 1.1 * noise( seen * 22.0 + vec2( 0.3, -0.8 ) * cycle ) ) );
		front += clear * veil * 1.6 * lightInAir( vec3( seen.x, seen.y - Y_WALL + TILT * 0.14, 0.14 ) );
		clear *= 1.0 - 0.8 * veil;
	}
	fan( p, pixel, front, clear );
	kettle( p, pixel, front, clear );
	standingLamp( p, pixel, front, clear );
	wireless( p, pixel, front, clear );
	wallClock( p, pixel, front, clear );
	vec3 c = front;
	bool isWall = p.y >= Y_WALL;
	vec2 w = vec2( p.x, p.y - Y_WALL );
	//The small bulbs on their string.
	vec3 small = vec3( 0.0 );
	if( w.y > 0.36 && p.x > 0.05 )
	{
		for( int j = 0; j < 8; ++j )
		{
			vec2 d = w - bulbAt[ j ];
			float level = j < 4 ? bulbsA[ j ] : bulbsB[ j - 4 ], d2 = dot( d, d );
			small += COLD * level * 0.000030 / pow( d2 + 0.0006, 1.5 );
		}
	}
	if( clear > 0.004 )
	{
		vec3 r = isWall ? vec3( w, 0.0 ) : vec3( p.x, 0.0, -w.y / TILT );
		vec3 light = lightOn( r, isWall ? vec3( 0.0, 0.0, 1.0 ) : vec3( 0.0, 1.0, 0.0 ), pixel ) + small;
		vec3 back;
		vec2 g = w - WINDOW.xy, size = WINDOW.zw - WINDOW.xy;
		float frame = isWall ? sdBox( g - 0.5 * size, 0.5 * size + 0.016, 0.0 ) : 1.0;
		if( frame < pixel )
		{
			//The window: a painted frame and six panes. Steam fogs the glass.
			float glass = glassAt( w, pixel );
			vec3 wood = vec3( 0.36, 0.37, 0.34 ) * ( light + skyLight * 0.25 ) * ( 0.75 + 0.35 * smoothstep( -0.016, 0.0, sdBox( g - 0.5 * size, 0.5 * size, 0.0 ) ) );
			vec3 through_ = night( g, air.b, pixel ) + ( vec3( 0.010, 0.012, 0.013 ) + 0.02 * smoothstep( 0.3, 0.0, g.y - g.x ) ) * light;
			through_ = mix( through_, vec3( 0.42, 0.45, 0.48 ) * ( light * 0.6 + skyLight * 2.2 ), 0.6 * air.b );
			back = mix( wood, through_, glass );
			back = mix( paper( w, pixel ) * light, back, fill( frame, pixel ) );
		}
		else
		{
			vec3 a = isWall ? paper( w, pixel ) : boards( r.xz, pixel );
			if( isWall )
			{
				//The sill and its shadow.
				float sill = sdBox( w - vec2( 0.5 * ( WINDOW.x + WINDOW.z ), WINDOW.y - 0.022 ), vec2( 0.5 * size.x + 0.026, 0.006 ), 0.002 );
				a *= 1.0 - 0.45 * smoothstep( 0.02, 0.0, sill ) * step( w.y, WINDOW.y - 0.02 );
				a = mix( a, vec3( 0.36, 0.37, 0.34 ), fill( sill, pixel ) );
				//The switch of the room's light, where its two wires end, and the pipe that leads on to the ceiling.
				vec2 k = p - vec2( 0.02, 0.646 );
				if( abs( k.x ) < 0.03 )
				{
					a = mix( a, a * 1.35 + 0.012, fill( abs( k.x ) - 0.0022, pixel ) * step( 0.0, k.y ) );
					float box = sdBox( k, vec2( 0.020, 0.030 ), 0.004 );
					vec3 plate = vec3( 0.085, 0.060, 0.045 ) * ( 1.0 + 0.8 * smoothstep( -0.006, 0.0, box ) );
					vec2 tip = 0.0135 * normalize( vec2( 0.5, mix( -1.0, 1.0, ceiling ) ) );
					plate = mix( plate, vec3( 0.46, 0.45, 0.40 ), fill( sdLine( k, vec2( 0.0 ), tip ) - 0.0032, pixel ) );
					plate = mix( plate, vec3( 0.20, 0.19, 0.17 ), fill( length( k ) - 0.0045, pixel ) );
					a = mix( a, plate, fill( box, pixel ) );
				}
			}
			//The wires that run across the floor and up the wall.
			float off = 1.0;
			int socket = 0;
			if( !isWall || abs( p.x - 0.02 ) < 0.02 || abs( p.x - 0.462 ) < 0.014 || abs( p.x - 0.85 ) < 0.03 )
			{
				for( int s = 0; s < 32; ++s )
				{
					float d = abs( p.x - SOCKET_X[ s ] );
					if( d < off && p.y < SOCKET_TOP[ s ] )
					{
						off = d;
						socket = s;
					}
				}
			}
			a = mix( a, wireCloth( socket ) * 0.6, 0.9 * fill( off - 0.0008, pixel ) );
			back = a * light;
			if( off < 0.012 )
			{
				vec3 plug = plugOf( socket );
				if( plug.z >= 1.0 )
				{
					float run = running( int( plug.x + 0.5 ), p.y - Y_BOARD + abs( SOCKET_X[ socket ] - keyX( plug.x ) ) );
					back += wireGlow( socket ) * run * ( 1.3 * fill( off - 0.0010, pixel ) + 0.4 * exp( -off / 0.0028 ) );
				}
			}
			if( !isWall )
			{
				//The floor is polished: the heater's glow lies on it.
				vec2 m = vec2( p.x - HEATER.x, floorY( HEATER.y ) - p.y ) / BIG;
				float mirror = sdBox( m - vec2( 0.0, 0.088 ), vec2( 0.088, 0.047 ), 0.006 );
				back += lightIs[ 2 ] * 3.5 * smoothstep( 0.03 + 0.5 * m.y, -0.01, mirror ) * exp( -m.y / 0.07 ) * step( 0.0, m.y );
			}
		}
		//The string and the glass of the small bulbs.
		if( isWall && w.y > 0.55 && p.x > 0.25 )
		{
			float string = 1.0;
			for( int j = 0; j < 2; ++j )
			{
				vec2 a0 = j == 0 ? vec2( 0.875, 0.690 ) : vec2( 0.585, 0.694 ), a1 = j == 0 ? vec2( 0.585, 0.694 ) : vec2( 0.320, 0.684 );
				float t = clamp( ( w.x - a0.x ) / ( a1.x - a0.x ), 0.0, 1.0 );
				string = min( string, abs( w.y - mix( a0.y, a1.y, t ) + 0.14 * t * ( 1.0 - t ) ) );
			}
			back = mix( back, vec3( 0.012 ) * ( 1.0 + 40.0 * light ), fill( string - 0.0011, pixel ) * step( 0.32, w.x ) * step( w.x, 0.875 ) );
			for( int j = 0; j < 8; ++j )
			{
				vec2 d = w - bulbAt[ j ];
				float level = j < 4 ? bulbsA[ j ] : bulbsB[ j - 4 ];
				float glass = min( length( d ) - 0.0068, sdLine( d, vec2( 0.0, 0.004 ), vec2( 0.0, 0.011 ) ) - 0.0028 );
				back = mix( back, vec3( 0.03, 0.035, 0.04 ) * ( 0.3 + 30.0 * light ) + COLD * 2.6 * level, fill( glass, pixel ) );
				back += COLD * level * 0.7 * exp( -length( d ) / 0.012 );
			}
		}
		c += clear * back;
	}
	//The glow around what shines.
	c += lightIs[ 0 ] * 1.1 * exp( -length( pb - vec2( 0.0, -0.004 ) ) / 0.035 );
	vec2 ls = p - vec2( LAMP.x, floorY( LAMP.y ) + 0.505 );
	c += lightIs[ 1 ] * 2.2 * exp( -length( ls * vec2( 0.8, 1.0 ) ) / 0.07 );
	vec2 hs = p - vec2( HEATER.x, floorY( HEATER.y ) + 0.088 * BIG );
	c += lightIs[ 2 ] * 1.6 * exp( -length( hs * vec2( 0.7, 1.0 ) ) / 0.085 );
	vec2 ks = p - vec2( KETTLE.x, floorY( KETTLE.y ) + 0.140 * BIG );
	c += ember( ring ) * 0.20 * exp( -length( ks * vec2( 0.6, 1.0 ) ) / 0.03 );
	vec2 ds = p - vec2( RADIO.x + 0.076 * BIG, floorY( RADIO.y ) + 0.236 * BIG );
	c += vec3( 1.0, 0.82, 0.48 ) * 0.22 * radio.x * exp( -length( ds ) / 0.035 );
	vec2 cs = p - vec2( CLOCK.x, Y_WALL + CLOCK.y - TILT * 0.02 );
	c += vec3( 0.90, 0.96, 0.80 ) * 0.25 * clockIs.y * exp( -length( cs ) / 0.04 );
	return c + motes( seen, pixel );
}

void main()
{
	float unit = min( Size.y, Size.x * 0.5625 ), pixel = 1.0 / unit;
	vec2 p = vec2( ( uv.x - 0.5 ) * Size.x, uv.y * Size.y ) * pixel;
	NOW = int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) );
	live = textureSize( State, 0 ).x > 8;

	if( live )
	{
		vec4 v = texelFetch( State, ivec2( 0, 0 ), 0 );
		cycle = v.y;
		dialTime = v.z;
		ceiling = texelFetch( State, ivec2( 1, 0 ), 0 ).x;
		warmth = texelFetch( State, ivec2( 2, 0 ), 0 ).w;
		v = texelFetch( State, ivec2( 3, 0 ), 0 );
		swing = v.x;
		dust = v.w;
		mobile = texelFetch( State, ivec2( 4, 0 ), 0 );
		finger = texelFetch( State, ivec2( 5, 0 ), 0 );
		press = texelFetch( State, ivec2( 6, 0 ), 0 );
		weight = texelFetch( State, ivec2( 8, 0 ), 0 );
		bars = texelFetch( State, ivec2( 0, 3 ), 0 );
		v = texelFetch( State, ivec2( 1, 3 ), 0 );
		fanSpeed = v.x;
		fanAngle = v.y;
		v = texelFetch( State, ivec2( 2, 3 ), 0 );
		ring = v.x;
		boil = v.z;
		tape = texelFetch( State, ivec2( 3, 3 ), 0 );
		lamp = texelFetch( State, ivec2( 4, 3 ), 0 ).x;
		radio = texelFetch( State, ivec2( 5, 3 ), 0 );
		clockIs = texelFetch( State, ivec2( 6, 3 ), 0 );
		hour = clockIs.w;
		bulbsA = texelFetch( State, ivec2( 7, 3 ), 0 );
		bulbsB = texelFetch( State, ivec2( 8, 3 ), 0 );
	}
	else
	{
		//Without the simulation pass nothing warms up, coasts or adds up: every thing follows the smoothed level of its own keys.
		cycle = mod( Time, 3600.0 );
		dialTime = cycle;
		hour = 10.0;
		ceiling = 0.5;
		warmth = 0.4;
		swing = 0.0;
		dust = 0.5;
		mobile = vec4( 1.2 * sin( 2.0 * PI * cycle / 40.0 ), 0.0, 1.9 * sin( 2.0 * PI * cycle / 25.0 + 1.0 ), 0.0 );
		finger = vec4( HOME, 0.0, HOME, 0.0 );
		press = vec4( 90.0, 0.0, 40.0, 0.0 );
		weight = vec4( 40.0, 40.0, 1.0, 0.0 );
		bars = vec4( current( steady( 1.5 ) ) );
		fanSpeed = current( steady( 4.5 ) );
		fanAngle = mod( 9.0 * Time, 2.0 * PI );
		ring = current( steady( 6.5 ) );
		boil = 0.0;
		tape = vec4( 0.45, current( steady( 9.0 ) ), mod( 2.4 * Time, 2.0 * PI ), mod( 2.9 * Time, 2.0 * PI ) );
		lamp = current( 1.1 * ( steady( 14.5 ) + steady( 16.5 ) ) );
		radio = vec4( current( steady( 19.0 ) ), 0.42 + 0.3 * sin( 2.0 * PI * cycle / 60.0 ), 0.0, 0.0 );
		clockIs = vec4( mod( 2.0 * PI * Time / 1.7, 2.0 * PI ), current( steady( 21.0 ) ), 0.0, 0.0 );
		for( int j = 0; j < 4; ++j )
		{
			bulbsA[ j ] = current( 0.5 * ( heard( 3, 24 + j ) + heard( 9, 24 + j ) ) );
			bulbsB[ j ] = current( 0.5 * ( heard( 3, 28 + j ) + heard( 9, 28 + j ) ) );
		}
	}
	//Every twenty minutes a dawn comes up behind the window, stays some minutes and goes again.
	float phase = fract( cycle / 1200.0 );
	day = smoothstep( 0.42, 0.56, phase ) * ( 1.0 - smoothstep( 0.72, 0.86, phase ) );
	skyLight = mix( vec3( 0.100, 0.145, 0.250 ), vec3( 0.34, 0.32, 0.33 ), day );
	ambient = mix( vec3( 0.0090, 0.0130, 0.0210 ), vec3( 0.0140, 0.0120, 0.0105 ), warmth );
	float heat = 0.25 * ( bars.x * bars.x + bars.y * bars.y + bars.z * bars.z + bars.w * bars.w );
	lightAt[ 0 ] = vec3( 0.02 + CORD * sin( swing ), 0.70 + CORD * ( 1.0 - cos( swing ) ), 0.45 );
	//Eyes get used to the dark: with every lamp out the room is dim and blue, never black.
	float used = ( 1.0 - clamp( ceiling, 0.0, 1.0 ) ) * ( 1.0 - 0.6 * clamp( lamp, 0.0, 1.0 ) ) * ( 1.0 - day );
	ambient *= 1.0 + 2.6 * used;
	skyLight *= 1.0 + 0.5 * used;
	lightIs[ 0 ] = vec3( 0.80, 0.93, 1.0 ) * 0.42 * ceiling;
	lightAt[ 1 ] = vec3( LAMP.x, 0.505, LAMP.y );
	lightIs[ 1 ] = vec3( 1.0, 0.60, 0.26 ) * 0.075 * lamp;
	lightAt[ 2 ] = vec3( HEATER.x, 0.088 * BIG, HEATER.y + 0.015 );
	lightIs[ 2 ] = vec3( 1.0, 0.20, 0.04 ) * 0.22 * heat;
	//The small bulbs hang from a string that sags between three nails.
	for( int j = 0; j < 8; ++j )
	{
		float t = ( float( j % 4 ) + 0.5 ) / 4.0;
		vec2 a0 = j < 4 ? vec2( 0.875, 0.690 ) : vec2( 0.585, 0.694 ), a1 = j < 4 ? vec2( 0.585, 0.694 ) : vec2( 0.320, 0.684 );
		bulbAt[ j ] = mix( a0, a1, t ) - vec2( 0.0, 0.14 * t * ( 1.0 - t ) + 0.013 );
	}
	//The mobile: a long rod on a thread; a short rod under its left end; paper shapes under the ends.
	rodLeft = MOBILE.xy - vec2( 0.105 * cos( mobile.x ), 0.0 );
	rodRight = MOBILE.xy + vec2( 0.105 * cos( mobile.x ), 0.0 );
	rodSub = rodLeft - vec2( 0.0, 0.05 );
	paperSize[ 0 ] = vec2( 0.024 * max( abs( cos( 1.7 * mobile.z + 1.0 ) ), 0.07 ), 0.024 );
	paperSize[ 1 ] = vec2( 0.018 * max( abs( cos( 2.3 * mobile.z - 2.0 ) ), 0.07 ), 0.030 );
	paperSize[ 2 ] = vec2( 0.032 * max( abs( cos( 1.3 * mobile.x + 0.5 ) ), 0.07 ), 0.032 );
	paperSize[ 3 ] = vec2( 0.014 * max( abs( cos( 2.1 * mobile.x ) ), 0.07 ), 0.014 );
	paperAt[ 0 ] = rodSub - vec2( 0.05 * cos( mobile.z ), 0.059 );
	paperAt[ 1 ] = rodSub + vec2( 0.05 * cos( mobile.z ), -0.100 );
	paperAt[ 2 ] = rodRight - vec2( 0.0, 0.092 );
	paperAt[ 3 ] = rodRight - vec2( 0.0, 0.170 );

	vec3 c;
	if( abs( p.x ) > 0.93 || p.y > CEILING )
		c = outside( p, pixel );
	else if( p.y < Y_SLAB )
		c = below( p, pixel );
	else
		c = room( p, pixel );
	c = 1.0 - exp( -c );
	color = vec4( pow( c, vec3( 1.0 / 2.2 ) ) + ( hash2( ivec2( gl_FragCoord.xy ) ) - 0.5 ) / 255.0, 1.0 );
}
