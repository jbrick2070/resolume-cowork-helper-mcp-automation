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
const float MS = 1.0;//One unit of the machine's own measure, in picture heights.
const float THIGH = 0.105, SHIN = 0.105, ANKLE = 0.030, SLOT = 0.02, PERIOD = 5.12;
const int WALK = 0, TIP = 1, DOWN = 2, COME = 3, GRIP = 4, LIFT = 5, HOLD = 6, RELEASE = 7;
const float T_COME = 150.0, T_GRIP = 45.0, T_RELEASE = 110.0;

// ---------------------------------------------------------------- chance, shapes
uint mixBits( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return n; }
float hash( uint n ) { return float( mixBits( n ) ) * ( 1.0 / 4294967296.0 ); }
float hash2( ivec2 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + 0x9e3779b9U ); }
float noise( vec2 p )
{
	ivec2 i = ivec2( floor( p ) );
	vec2 f = p - floor( p );
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( mix( hash2( i ), hash2( i + ivec2( 1, 0 ) ), f.x ), mix( hash2( i + ivec2( 0, 1 ) ), hash2( i + ivec2( 1, 1 ) ), f.x ), f.y );
}
float ease( float t ) { t = clamp( t, 0.0, 1.0 ); return t * t * ( 3.0 - 2.0 * t ); }
float sdSegment( vec2 p, vec2 a, vec2 b ) { vec2 d = b - a; return length( p - a - d * clamp( dot( p - a, d ) / max( dot( d, d ), 1e-12 ), 0.0, 1.0 ) ); }
float sdBox( vec2 p, vec2 reach, float round ) { vec2 q = abs( p ) - reach + round; return length( max( q, 0.0 ) ) + min( max( q.x, q.y ), 0.0 ) - round; }
//A rod that is thicker at one end.
float rod( vec2 p, vec2 a, vec2 b, float ra, float rb )
{
	vec2 d = b - a;
	float t = clamp( dot( p - a, d ) / max( dot( d, d ), 1e-12 ), 0.0, 1.0 );
	return length( p - a - d * t ) - mix( ra, rb, t );
}
//How much of the light a shape takes: 1 inside, 0 outside, with a penumbra `soft` wide on either side of the edge.
float shade( float d, float soft ) { return 1.0 - smoothstep( -soft, soft, d ); }

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heardRows( int age, float row ) { return texture( Sound, vec2( ( float( ( head() - age + 128 ) % 64 ) + 0.5 ) / 64.0, ( row + 0.5 ) / 32.0 ) ).r; }

// ---------------------------------------------------------------- what the machine is doing (from the registers, or made up)
bool live;
float place, laps, speed, frames, lean, hipH, foot[ 2 ], lift[ 2 ], pitch[ 2 ], since, falls, way, loose, age, swing, cord, blades, look, ahead, act[ 20 ];
int mode, parts;

void readState()
{
	vec4 r;
	r = texelFetch( State, ivec2( 0, 0 ), 0 ); place = r.x; speed = r.y; laps = r.z; frames = r.w;
	r = texelFetch( State, ivec2( 1, 0 ), 0 ); lean = r.x;
	r = texelFetch( State, ivec2( 2, 0 ), 0 ); hipH = r.x;
	r = texelFetch( State, ivec2( 3, 0 ), 0 ); foot[ 0 ] = r.x;
	r = texelFetch( State, ivec2( 4, 0 ), 0 ); foot[ 1 ] = r.x;
	r = texelFetch( State, ivec2( 5, 0 ), 0 ); lift[ 0 ] = r.x; pitch[ 0 ] = r.w;
	r = texelFetch( State, ivec2( 6, 0 ), 0 ); lift[ 1 ] = r.x; pitch[ 1 ] = r.w;
	r = texelFetch( State, ivec2( 7, 0 ), 0 ); mode = int( r.x + 0.5 ); since = r.y; falls = r.z; way = r.w;
	r = texelFetch( State, ivec2( 8, 0 ), 0 ); loose = r.x; parts = int( r.y + 0.5 ); age = r.z;
	r = texelFetch( State, ivec2( 9, 0 ), 0 ); swing = r.x; cord = r.z; blades = r.w;
	look = texelFetch( State, ivec2( 10, 0 ), 0 ).z;
	ahead = texelFetch( State, ivec2( 11, 0 ), 0 ).x;
	for( int k = 0; k < 20; ++k )
		act[ k ] = texelFetch( State, ivec2( 16 + k, 0 ), 0 ).x;
}

// Without the simulation pass: a walk that repeats, and joints that follow the newest sound directly.
void walkAlone()
{
	float turn = Time / 2.6;
	for( int k = 0; k < 2; ++k )
	{
		float g = fract( turn + 0.5 * float( k ) );
		if( g < 0.68 )
		{
			foot[ k ] = mix( 0.045, -0.045, g / 0.68 );
			lift[ k ] = 0.0;
			pitch[ k ] = 0.0;
		}
		else
		{
			float t = ( g - 0.68 ) / 0.32;
			foot[ k ] = mix( -0.045, 0.045, ease( t ) );
			lift[ k ] = 0.020 * sin( PI * t );
			pitch[ k ] = 0.6 * sin( 2.0 * PI * t ) * ( 1.0 - t );
		}
	}
	for( int k = 0; k < 20; ++k )
	{
		float r = 3.0 + float( k ) * 28.0 / 19.0;
		act[ k ] = smoothstep( 0.10, 0.80, sqrt( ( heardRows( 0, r ) + heardRows( 2, r ) + heardRows( 4, r ) + heardRows( 6, r ) ) * 0.25 ) );
	}
	speed = 0.09 / ( 0.68 * 2.6 );
	float walked = mod( Time, 5.12 * 4096.0 ) * speed;
	laps = floor( walked / PERIOD );
	place = walked - laps * PERIOD;
	frames = 0.0;
	lean = 0.034 + 0.012 * sin( 4.0 * PI * turn + 0.6 ) + 0.30 * act[ 6 ];
	float reach = min( sqrt( 0.0441 - foot[ 0 ] * foot[ 0 ] ), sqrt( 0.0441 - foot[ 1 ] * foot[ 1 ] ) );
	hipH = 0.985 * reach + ANKLE - 0.05 * max( act[ 2 ], act[ 3 ] );
	pitch[ 0 ] += 0.5 * act[ 4 ] * step( lift[ 0 ], 0.0 );
	pitch[ 1 ] -= 0.4 * act[ 5 ] * step( lift[ 1 ], 0.0 );
	mode = WALK; since = 0.0; falls = 0.0; way = 1.0; loose = 0.0; age = 0.0; parts = 7; look = 0.0; ahead = 0.0;
	swing = 0.10 * sin( 4.0 * PI * turn - 1.3 );
	cord = 0.085 + 0.10 * act[ 7 ];
	blades = mod( Time * 3.0, 2.0 * PI );
}

// ---------------------------------------------------------------- the figure: where every part is
vec2 up, fore, hip, crate, knee[ 2 ], ankle[ 2 ], toe[ 2 ], shoulder, elbowN, wristN, bowl, bowlDown, elbowF, wristF, shaft, apex;
vec2 neck0, neck1, fan, headUp, headFore, hinge, lid, lidRight, lidUp, boomA, boomB, iron, ironX, hatchA, hatchB, flapA, flapB;
float spread;

vec2 toward( float angle ) { return fore * sin( angle ) - up * cos( angle ); }//From straight down, turning forward.

void figure()
{
	up = vec2( sin( lean ), cos( lean ) );
	fore = vec2( up.y, -up.x );
	hip = vec2( 0.0, hipH );
	crate = hip + up * 0.125;
	bool limp = mode != WALK;//Fallen or carried, nothing holds the limbs.
	for( int k = 0; k < 2; ++k )
	{
		//The shoe turns about its toe (heel up) or its heel (toe up); the ankle rides on it.
		float t = pitch[ k ];
		vec2 e1 = vec2( cos( t ), -sin( t ) ), e2 = vec2( sin( t ), cos( t ) );
		float tall = k == 1 && ( parts & 4 ) == 0 ? 0.006 : ANKLE;
		vec2 a = t > 0.0 ? vec2( foot[ k ] + 0.040, lift[ k ] ) - 0.040 * e1 + tall * e2 : vec2( foot[ k ] - 0.016, lift[ k ] ) + 0.016 * e1 + tall * e2;
		//Two bones from hip to ankle; the knee goes forward. A leg that cannot reach hangs as far as it goes.
		vec2 d = a - hip;
		float l = length( d ), far = min( l, ( THIGH + SHIN ) * 0.999 );
		vec2 n = d / max( l, 0.0001 );
		float along = ( THIGH * THIGH - SHIN * SHIN + far * far ) / ( 2.0 * far ), off = sqrt( max( THIGH * THIGH - along * along, 0.0 ) );
		knee[ k ] = hip + n * along + vec2( -n.y, n.x ) * off;
		ankle[ k ] = hip + n * far;
		toe[ k ] = e1;
	}
	//The ladle arm, nearest the paper.
	shoulder = crate + up * 0.058 + fore * 0.012;
	float sag = 0.25 * loose;
	float a1 = -0.30 + 1.85 * act[ 8 ] - sag, a2 = a1 + 0.45 + 1.5 * act[ 9 ], a3 = a2 + 1.25 - 1.9 * act[ 10 ];
	elbowN = shoulder + 0.085 * toward( a1 );
	wristN = elbowN + 0.080 * toward( a2 );
	bowl = wristN + 0.040 * toward( a2 );
	bowlDown = toward( a3 );
	//The parasol arm, on the far side.
	float b1 = 0.95 + 1.0 * act[ 11 ] - sag, b2 = b1 + 0.65 + 0.9 * act[ 12 ], b3 = b2 + 0.75 - 0.5 * sag;
	elbowF = shoulder + 0.085 * toward( b1 );
	wristF = elbowF + 0.080 * toward( b2 );
	shaft = toward( b3 );
	apex = wristF + 0.175 * shaft;
	spread = mix( 0.10, 1.18, ease( act[ 13 ] ) );
	//The fan on its stem; it nods, and its hat lever sits behind it.
	neck0 = crate + up * 0.100 + fore * 0.020;
	float nod = -0.22 + 0.80 * act[ 14 ] + 0.5 * age + 0.3 * loose * sin( 5.0 * lean + 2.0 * foot[ 0 ] / 0.05 );
	neck1 = neck0 + ( up * cos( 0.5 * nod ) + fore * sin( 0.5 * nod ) ) * 0.040;
	headUp = up * cos( nod ) + fore * sin( nod );
	headFore = vec2( headUp.y, -headUp.x );
	fan = neck1 + headUp * 0.060;
	hinge = fan - headFore * 0.042 + headUp * 0.050;
	float raise = 1.25 * act[ 17 ];
	float c = cos( raise ), s = sin( raise );
	lidRight = headFore * c + headUp * s;
	lidUp = headUp * c - headFore * s;
	lid = hinge + lidRight * 0.046 + lidUp * 0.014;
	//The boom at the back, its drum, the iron on its string.
	boomA = crate + up * 0.094 - fore * 0.078;
	boomB = boomA + up * 0.052 - fore * 0.088;
	float hang = ( parts & 2 ) != 0 ? cord : 0.5 * cord;
	iron = boomB + hang * vec2( sin( swing ), -cos( swing ) );
	iron.y = max( iron.y, 0.050 );
	ironX = vec2( cos( 0.7 * swing ), sin( 0.7 * swing ) );
	//The bean hatch low at the back, the grille flap high at the front.
	float h = 2.1 * clamp( act[ 19 ], 0.0, 1.0 ), g = 1.6 * clamp( act[ 18 ], 0.0, 1.0 );
	hatchA = crate - up * 0.092 - fore * 0.089;
	hatchB = hatchA + ( up * cos( h ) - fore * sin( h ) ) * 0.044;
	flapA = crate + up * 0.052 + fore * 0.089;
	flapB = flapA + ( -up * cos( g ) + fore * sin( g ) ) * 0.062;
}

// ---------------------------------------------------------------- parts that can come off, each in its own frame
// The pan lid: m.x along it, m.y up through its knob.
float sdLid( vec2 m )
{
	float rim = sdBox( m, vec2( 0.056, 0.0032 ), 0.003 );
	float dome = max( max( length( m - vec2( 0.0, -0.078 ) ) - 0.103, -m.y ), abs( m.x ) - 0.049 );
	float knob = min( length( m - vec2( 0.0, 0.0345 ) ) - 0.0085, sdSegment( m, vec2( 0.0, 0.022 ), vec2( 0.0, 0.030 ) ) - 0.0038 );
	return min( min( rim, dome ), knob );
}
// The flat iron: origin where the string holds its handle, nose forward.
float sdIron( vec2 m )
{
	float sole = min( sdBox( m - vec2( -0.006, -0.0405 ), vec2( 0.030, 0.0085 ), 0.003 ), rod( m, vec2( 0.018, -0.0400 ), vec2( 0.045, -0.0455 ), 0.0085, 0.0030 ) );
	float grip = min( min( sdSegment( m, vec2( -0.028, -0.032 ), vec2( -0.021, -0.006 ) ), sdSegment( m, vec2( -0.021, -0.006 ), vec2( 0.010, -0.005 ) ) ), sdSegment( m, vec2( 0.010, -0.005 ), vec2( 0.017, -0.032 ) ) ) - 0.0040;
	return min( sole, grip );
}
// The shoe last: origin at the ankle, m.x to the toe; the floor is at m.y = -ANKLE.
float sdShoe( vec2 m )
{
	float sole = sdBox( m - vec2( 0.021, -0.0195 ), vec2( 0.041, 0.0105 ), 0.0095 );
	float instep = min( sdSegment( m, vec2( -0.003, -0.012 ), vec2( 0.0, 0.003 ) ) - 0.0150, rod( m, vec2( 0.004, -0.006 ), vec2( 0.036, -0.017 ), 0.0105, 0.0085 ) );
	float last = min( sole, instep );
	//A wooden last is cut in two and hinged: a thin slit of light.
	float cut = sdSegment( m, vec2( 0.010, -0.031 ), vec2( 0.021, -0.006 ) ) - 0.0011;
	return max( last, -cut );
}

// ---------------------------------------------------------------- the machine's shadow
// Three sheets at three distances from the paper: the near leg and the ladle arm sharp against it, the body a little off,
// the far leg and the parasol further off again, softer, larger and lighter. Returns what is left of the light.
vec3 machine( vec2 q, float fine )
{
	float softN = max( 1.1 * fine, 0.0011 ), softB = max( 1.1 * fine, 0.0026 ), softF = max( 1.1 * fine, 0.0060 );
	bool hasLid = ( parts & 1 ) != 0, hasIron = ( parts & 2 ) != 0, hasShoe = ( parts & 4 ) != 0;

	// ---- far sheet: leg, parasol arm
	float dF = min( rod( q, hip, knee[ 1 ], 0.0135, 0.0110 ), rod( q, knee[ 1 ], ankle[ 1 ], 0.0110, 0.0085 ) );
	dF = min( dF, length( q - knee[ 1 ] ) - 0.0180 );
	vec2 m = q - ankle[ 1 ];
	m = vec2( dot( m, toe[ 1 ] ), dot( m, vec2( -toe[ 1 ].y, toe[ 1 ].x ) ) );
	dF = min( dF, hasShoe ? sdShoe( m ) : length( m - vec2( 0.0, -0.002 ) ) - 0.0075 );
	dF = min( dF, min( sdSegment( q, shoulder, elbowF ), sdSegment( q, elbowF, wristF ) ) - 0.0042 );
	dF = min( dF, min( length( q - elbowF ) - 0.0095, length( q - wristF ) - 0.0075 ) );
	dF = min( dF, sdSegment( q, wristF - 0.022 * shaft, apex + 0.014 * shaft ) - 0.0030 );
	dF = min( dF, length( q - ( wristF - 0.026 * shaft + 0.006 * vec2( -shaft.y, shaft.x ) ) ) - 0.0065 );//The crook of the handle.
	float holeF = min( length( q - knee[ 1 ] ) - 0.0050, length( q - elbowF ) - 0.0032 );
	//The parasol: ribs from the tip, oiled red paper between them.
	vec2 w = q - apex;
	float t = -dot( w, shaft ), n = dot( w, vec2( -shaft.y, shaft.x ) ), rho = length( w ), alpha = atan( n, t );
	float panel = alpha / ( 0.5 * spread ), nearest = clamp( floor( panel + 0.5 ), -2.0, 2.0 ) * 0.5 * spread;
	float between = abs( fract( panel ) - 0.5 ) * 2.0;
	float edge = 0.128 * ( 0.93 + 0.07 * between * between );
	float cloth = max( rho - edge, ( abs( alpha ) - spread ) * rho );
	float ribs = max( abs( sin( alpha - nearest ) ) * rho - 0.0012, rho - 0.130 );
	if( cos( alpha - nearest ) < 0.0 ) ribs = rho - 0.0012;
	dF = min( dF, ribs );
	float open = smoothstep( 0.10, 0.9, spread );
	vec3 paperRed = mix( vec3( 0.16, 0.035, 0.02 ), vec3( 0.80, 0.21, 0.085 ), open ) * ( 0.88 + 0.12 * between );
	vec3 light = mix( vec3( 1.0 ), paperRed, shade( cloth, softF ) );
	light *= 1.0 - 0.84 * shade( max( dF - 0.0015, -holeF ), softF );

	// ---- the body sheet: crate, hub, fan, hat, boom, iron, hatch, flap
	vec2 l = vec2( dot( q - crate, fore ), dot( q - crate, up ) );
	float dB = sdBox( l, vec2( 0.085, 0.100 ), 0.005 );
	dB = min( dB, min( sdSegment( q, hip, hip + up * 0.030 ) - 0.0170, length( q - hip ) - 0.0240 ) );
	dB = min( dB, sdSegment( q, hatchA, hatchB ) - 0.0036 );
	dB = min( dB, sdSegment( q, flapA, flapB ) - 0.0036 );
	//Slits between the planks, rivets at their ends, the hub's pin, and the grille, whose holes widen when the flap opens.
	float holeB = max( abs( abs( l.y ) - 0.034 ) - 0.0021, abs( l.x ) - 0.066 );
	holeB = min( holeB, min( length( vec2( abs( l.x ) - 0.0745, abs( l.y ) - 0.069 ) ), length( vec2( abs( l.x ) - 0.0745, l.y ) ) ) - 0.0030 );
	holeB = min( holeB, length( q - hip ) - 0.0060 );
	holeB = min( holeB, length( vec2( mod( l.x + 0.0745, 0.0213 ) - 0.01065, abs( l.y ) - 0.0905 ) ) - 0.0024 + 1.0 * step( 0.070, abs( l.x ) ) );
	vec2 g = l - vec2( 0.012, 0.001 );
	const vec2 pitchOf = vec2( 0.0196, 0.0196 * 1.7320508 );
	vec2 ga = mod( g, pitchOf ) - 0.5 * pitchOf, gb = mod( g - 0.5 * pitchOf, pitchOf ) - 0.5 * pitchOf;
	vec2 gn = dot( ga, ga ) < dot( gb, gb ) ? ga : gb;
	if( length( g - gn ) < 0.045 )
		holeB = min( holeB, length( gn ) - mix( 0.0030, 0.0082, clamp( act[ 18 ], 0.0, 1.0 ) ) );
	//The fan: stem, motor, cage. Seen from the side when it looks ahead, round when it turns to the hall.
	dB = min( dB, sdSegment( q, neck0 - fore * 0.024, neck0 + fore * 0.024 ) - 0.0050 );
	dB = min( dB, sdSegment( q, neck0, neck1 ) - 0.0060 );
	dB = min( dB, sdSegment( q, neck1, fan ) - 0.0055 );
	vec2 hl = vec2( dot( q - fan, headFore ), dot( q - fan, headUp ) );
	float facing = sin( 0.5 * PI * clamp( act[ 15 ], 0.0, 1.0 ) ), wide = mix( 0.017, 0.058, facing );
	dB = min( dB, sdBox( hl - vec2( -0.030 * ( 1.0 - facing ), 0.0 ), vec2( mix( 0.021, 0.016, facing ), 0.017 ), 0.010 ) );
	vec2 e = hl / vec2( wide, 0.058 );
	float rr = length( e ), slope = length( e / vec2( wide, 0.058 ) ) / max( rr, 0.001 ), around = atan( e.y, e.x );
	dB = min( dB, abs( rr - 1.0 ) / slope - 0.0030 );//The rim of the cage.
	float wires = min( abs( rr - 0.36 ), abs( rr - 0.68 ) ) / slope - 0.0008;
	wires = min( wires, max( abs( sin( 6.0 * around ) ) * rr / ( 6.0 * slope ) - 0.0008, rr - 1.0 ) );
	float whirl = smoothstep( 0.06, 0.45, act[ 16 ] );
	float blade = max( ( 0.30 - cos( 3.0 * ( around - blades ) ) ) * rr / ( 3.0 * slope ), max( rr - 0.90, 0.17 - rr ) / slope );
	blade = min( blade, ( rr - 0.20 ) / slope );
	//The hat lever, and the lid if it still has one.
	dB = min( dB, sdSegment( q, hinge - lidRight * 0.016, lid ) - 0.0034 );
	dB = min( dB, length( q - hinge ) - 0.0080 );
	if( hasLid )
		dB = min( dB, sdLid( vec2( dot( q - lid, lidRight ), dot( q - lid, lidUp ) ) ) );
	holeB = min( holeB, length( q - hinge ) - 0.0028 );
	//The boom, its drum and crank, the string, the iron.
	dB = min( dB, rod( q, boomA, boomB, 0.0065, 0.0050 ) );
	dB = min( dB, length( q - boomB ) - 0.0135 );
	vec2 crank = boomB + 0.021 * vec2( cos( 70.0 * cord ), sin( 70.0 * cord ) );
	dB = min( dB, min( sdSegment( q, boomB, crank ) - 0.0028, length( q - crank ) - 0.0052 ) );
	holeB = min( holeB, length( q - boomB ) - 0.0040 );
	float string = sdSegment( q, boomB, iron ) - 0.0010;
	if( hasIron )
		dB = min( dB, sdIron( vec2( dot( q - iron, ironX ), dot( q - iron, vec2( -ironX.y, ironX.x ) ) ) ) );
	light *= 1.0 - 0.97 * shade( max( dB, -holeB ), softB );
	light *= 1.0 - 0.80 * shade( min( wires, string ), softN );
	light *= 1.0 - shade( blade, softB ) * mix( 0.95, 0.0, whirl ) - 0.45 * whirl * shade( ( rr - 0.90 ) / slope, softB );

	// ---- the near sheet: leg, ladle arm
	float dN = min( rod( q, hip, knee[ 0 ], 0.0135, 0.0110 ), rod( q, knee[ 0 ], ankle[ 0 ], 0.0110, 0.0085 ) );
	dN = min( dN, length( q - knee[ 0 ] ) - 0.0180 );
	m = q - ankle[ 0 ];
	m = vec2( dot( m, toe[ 0 ] ), dot( m, vec2( -toe[ 0 ].y, toe[ 0 ].x ) ) );
	dN = min( dN, sdShoe( m ) );
	dN = min( dN, min( sdSegment( q, shoulder, elbowN ), sdSegment( q, elbowN, wristN ) ) - 0.0042 );
	dN = min( dN, sdSegment( q, wristN, bowl ) - 0.0032 );
	dN = min( dN, min( length( q - shoulder ) - 0.0140, min( length( q - elbowN ) - 0.0095, length( q - wristN ) - 0.0070 ) ) );
	dN = min( dN, max( length( q - bowl ) - 0.0260, -dot( q - bowl, bowlDown ) - 0.002 ) );
	float holeN = min( min( length( q - knee[ 0 ] ) - 0.0050, length( q - ankle[ 0 ] ) - 0.0030 ), min( length( q - shoulder ) - 0.0048, length( q - elbowN ) - 0.0032 ) );
	light *= 1.0 - 0.985 * shade( max( dN, -holeN ), softN );
	return light;
}

// ---------------------------------------------------------------- a hand on a stick
// h: the place in the hand's own frame (origin in the palm, y to the fingertips, x to the thumb). curl 0 open, 1 closed.
float sdHand( vec2 h, float curl )
{
	float d = sdBox( h, vec2( 0.046, 0.050 ), 0.022 );
	d = min( d, sdBox( h - vec2( 0.0, -0.058 ), vec2( 0.031, 0.022 ), 0.014 ) );
	for( int i = 0; i < 4; ++i )
	{
		float x = -0.0345 + 0.0230 * float( i ), longer = i == 0 ? 0.060 : i == 1 ? 0.078 : i == 2 ? 0.086 : 0.076;
		float a = ( float( i ) - 1.5 ) * 0.075 + 0.95 * curl, b = a + 1.0 * curl;
		vec2 base = vec2( x, 0.042 ), mid = base + 0.55 * longer * vec2( sin( a ), cos( a ) ), tip = mid + 0.45 * longer * vec2( sin( b ), cos( b ) );
		float thick = i == 0 ? 0.0092 : 0.0108;
		d = min( d, min( sdSegment( h, base, mid ), sdSegment( h, mid, tip ) ) - thick );
	}
	float a = 1.15 - 0.75 * curl, b = a - 0.55 - 0.5 * curl;
	vec2 base = vec2( 0.036, -0.018 ), mid = base + 0.036 * vec2( sin( a ), cos( a ) ), tip = mid + 0.030 * vec2( sin( b ), cos( b ) );
	d = min( d, min( sdSegment( h, base, mid ) - 0.0135, sdSegment( h, mid, tip ) - 0.0115 ) );
	return d;
}

// ---------------------------------------------------------------- the paper
// Long fibres laid by chance, as in hand-made paper: each cell of a grid holds one, bent a little.
float fibres( vec2 p, float cell, float width, uint salt )
{
	vec2 g = p / cell;
	ivec2 base = ivec2( floor( g ) );
	float sum = 0.0;
	for( int j = -1; j <= 1; ++j )
		for( int i = -1; i <= 1; ++i )
		{
			ivec2 c = base + ivec2( i, j );
			uint a = mixBits( uint( c.x ) * 1973U + uint( c.y ) * 9277U + salt ), b = mixBits( a + 0x68bc21ebU );
			vec2 mid = ( vec2( c ) + vec2( float( a & 0xffffU ), float( a >> 16 ) ) / 65535.0 ) * cell;
			float turn = PI * float( b & 0xffffU ) / 65535.0, reach = cell * ( 0.30 + 0.65 * float( ( b >> 16 ) & 0xffU ) / 255.0 );
			float bend = float( b >> 24 ) / 255.0 - 0.5;
			vec2 along = vec2( cos( turn ), sin( turn ) ), d = p - mid;
			float x = dot( d, along ), y = dot( d, vec2( -along.y, along.x ) ) - bend * 0.22 * ( x * x / reach - reach );
			sum += ( 1.0 - smoothstep( 0.55 * reach, reach, abs( x ) ) ) * ( 1.0 - smoothstep( 0.35 * width, width, abs( y ) ) ) * ( 0.35 + 0.65 * float( a & 0xffU ) / 255.0 );
		}
	return sum;
}

void main()
{
	float unit = min( Size.y, Size.x / 1.25 ), pixel = 1.0 / unit;
	vec2 p = ( uv - 0.5 ) * Size / unit;
	float halfW = 0.5 * Size.x / unit, halfH = 0.5 * Size.y / unit;
	float yFloor = -halfH + 0.190;

	// ---- the paper and its lamp. None of this ever moves or answers the sound.
	vec2 lamp = vec2( 0.10 * halfW, yFloor + 0.39 );
	float away = dot( p - lamp, p - lamp ), fall = pow( 1.0 + away / 0.30, -1.5 );
	//The sheet is not even: clouds where the pulp lay thicker, a tooth, and long fibres.
	float cloud = noise( p * 34.0 ) * noise( p * 13.0 + 5.0 );
	float thick = 0.10 * ( noise( p * 2.3 + 7.0 ) - 0.5 ) + 0.10 * ( cloud - 0.25 ) + 0.05 * ( noise( gl_FragCoord.xy * 0.41 ) - 0.5 );
	float thread = 0.075 * fibres( p, 0.055, max( 0.0008, 1.0 * pixel ), 1U ) + 0.085 * fibres( p + 3.3, 0.190, max( 0.0015, 1.3 * pixel ), 2U );
	//A seam: two sheets overlap along a torn edge.
	float seamAt = -0.46 * halfW + 0.004 * ( noise( vec2( p.y * 14.0, 3.0 ) ) - 0.5 ) + 0.0015 * ( noise( vec2( p.y * 90.0, 5.0 ) ) - 0.5 );
	float seam = smoothstep( -0.0012, 0.0012, p.x - seamAt ) * ( 1.0 - smoothstep( -0.0012, 0.0012, p.x - seamAt - 0.016 ) );
	float glow = ( 0.13 + 0.87 * fall + 0.06 * exp( -away / 0.010 ) ) * ( 1.0 - thick - thread ) * ( 1.0 - 0.17 * seam );
	vec3 sheet = 0.98 * glow * pow( vec3( 0.84, 0.53, 0.20 ), vec3( 1.0 + 0.85 * ( 1.0 - fall ) + 0.35 * seam ) );

	// ---- the machine's state
	live = textureSize( State, 0 ).x > 8;
	if( live ) readState(); else walkAlone();
	float xm = 0.33 * halfW + ahead * MS;//Where the hips are on the screen. Forward is to the left.
	vec2 q = vec2( xm - p.x, p.y - yFloor ) / MS;
	float fine = pixel / MS;
	vec3 light = vec3( 1.0 );

	// ---- things standing further off, nearer the lamp: large, soft, and passing faster
	{
		float along = 1.5 * place + q.x * 0.8;
		float index = floor( along / 1.28 ), inCell = along - index * 1.28 - 0.64;
		uint seed = uint( int( laps ) * 6 + int( index ) ) * 2654435761U;
		float kind = hash( seed ), size = 0.85 + 0.3 * hash( seed + 1U );
		vec2 s = vec2( inCell, q.y * 0.8 ) / size;
		float d = 1.0;
		if( kind < 0.30 )
		{
			//A stepladder.
			d = min( sdSegment( s, vec2( -0.13, 0.0 ), vec2( -0.02, 0.56 ) ), sdSegment( s, vec2( 0.15, 0.0 ), vec2( 0.02, 0.56 ) ) ) - 0.011;
			for( int i = 1; i < 5; ++i )
			{
				float y = 0.105 * float( i );
				d = min( d, sdSegment( s, vec2( -0.13 + 0.11 * y / 0.56, y ), vec2( -0.13 + 0.11 * y / 0.56 + 0.07, y ) ) - 0.008 );
			}
			d = min( d, sdBox( s - vec2( 0.0, 0.565 ), vec2( 0.045, 0.012 ), 0.004 ) );
		}
		else if( kind < 0.55 )
		{
			//A lamp shade on its cord, hanging from above.
			float top = ( halfH * 2.0 - 0.19 ) / MS * 0.8 / size;
			d = sdSegment( s, vec2( 0.0, 0.62 ), vec2( 0.0, top + 0.2 ) ) - 0.004;
			d = min( d, max( abs( s.x ) - ( 0.03 + 0.9 * ( 0.62 - s.y ) ), abs( s.y - 0.575 ) - 0.045 ) );
			d = min( d, length( s - vec2( 0.0, 0.515 ) ) - 0.026 );
		}
		else if( kind < 0.80 )
		{
			//A chair.
			d = min( sdBox( s - vec2( 0.0, 0.21 ), vec2( 0.10, 0.012 ), 0.004 ), sdSegment( s, vec2( -0.09, 0.0 ), vec2( -0.085, 0.47 ) ) - 0.010 );
			d = min( d, sdSegment( s, vec2( 0.09, 0.0 ), vec2( 0.085, 0.21 ) ) - 0.010 );
			d = min( d, min( sdBox( s - vec2( -0.087, 0.44 ), vec2( 0.012, 0.035 ), 0.004 ), sdSegment( s, vec2( -0.088, 0.10 ), vec2( 0.088, 0.10 ) ) - 0.006 ) );
		}
		light *= 1.0 - 0.42 * shade( d * size, 0.022 );
	}

	// ---- things standing on the floor beside its path
	if( q.y < 0.27 )
	{
		float along = place + q.x;
		float index = floor( along / 0.64 ), inCell = along - index * 0.64 - 0.32;
		uint seed = uint( int( laps ) * 8 + int( index ) ) * 2246822519U + 77U;
		float kind = hash( seed ), size = 0.9 + 0.25 * hash( seed + 1U );
		vec2 s = vec2( inCell + 0.12 * ( hash( seed + 2U ) - 0.5 ), q.y ) / size;
		float d = 1.0, glass = 1.0, wine = 1.0;
		if( kind < 0.22 )
		{
			//A three-legged stool.
			d = sdBox( s - vec2( 0.0, 0.150 ), vec2( 0.062, 0.009 ), 0.004 );
			d = min( d, min( sdSegment( s, vec2( -0.045, 0.145 ), vec2( -0.066, 0.0 ) ), sdSegment( s, vec2( 0.045, 0.145 ), vec2( 0.066, 0.0 ) ) ) - 0.0065 );
			d = min( d, min( sdSegment( s, vec2( 0.004, 0.145 ), vec2( 0.012, 0.0 ) ) - 0.0060, sdSegment( s, vec2( -0.056, 0.060 ), vec2( 0.056, 0.060 ) ) - 0.0040 ) );
		}
		else if( kind < 0.50 )
		{
			//Two bottles: glass lets the lamp through, the wine in them less.
			for( int i = 0; i < 2; ++i )
			{
				vec2 b = s - vec2( i == 0 ? -0.035 : 0.040, 0.0 );
				float tall = i == 0 ? 0.150 : 0.118, fat = i == 0 ? 0.023 : 0.027;
				float body = min( sdBox( b - vec2( 0.0, 0.5 * tall * 0.62 ), vec2( fat, 0.5 * tall * 0.62 ), 0.008 ), rod( b, vec2( 0.0, tall * 0.60 ), vec2( 0.0, tall * 0.80 ), fat * 0.80, 0.0080 ) );
				body = min( body, sdBox( b - vec2( 0.0, tall * 0.90 ), vec2( 0.0080, tall * 0.11 ), 0.002 ) );
				glass = min( glass, body );
				wine = min( wine, max( body + 0.004, b.y - tall * ( i == 0 ? 0.34 : 0.52 ) ) );
			}
			d = max( glass, -( glass + 0.0034 ) );//Only the wall of the glass is dark.
		}
		else if( kind < 0.72 )
		{
			//A bucket with its handle down.
			d = max( abs( s.x ) - ( 0.040 + 0.16 * s.y ), abs( s.y - 0.050 ) - 0.050 );
			d = min( d, abs( length( s - vec2( 0.0, 0.098 ) ) - 0.058 ) - 0.0028 );
			d = max( d, -( s.y + 0.0 ) );
			d = min( d, sdBox( s - vec2( 0.0, 0.100 ), vec2( 0.059, 0.0035 ), 0.002 ) );
		}
		light *= mix( vec3( 1.0 ), vec3( 0.80, 0.84, 0.70 ), shade( glass * size, 0.0030 ) * step( glass, 0.5 ) );
		light *= mix( vec3( 1.0 ), vec3( 0.42, 0.07, 0.05 ), shade( wine * size, 0.0030 ) * step( wine, 0.5 ) );
		light *= 1.0 - 0.93 * shade( d * size, 0.0034 );
	}

	// ---- the machine
	bool handsOut = live && mode >= COME;
	bool nearIt = abs( q.x - 0.08 ) < 0.70 && q.y < 0.96 && q.y > -0.02;
	if( nearIt || handsOut )
		figure();
	if( nearIt )
		light *= machine( q, fine );

	// ---- beans, falling and fallen, and parts left behind
	if( live && q.y < 0.34 && q.y > -0.01 )
	{
		float along = mod( place + q.x, PERIOD ), dBean = 1.0;
		int slot = int( floor( along / SLOT ) );
		for( int i = -1; i <= 1; ++i )
			for( int row = 1; row <= 4; ++row )
			{
				int at = ( slot + i + 256 ) % 256;
				vec4 bean = texelFetch( State, ivec2( at, row ), 0 );
				if( bean.w < 0.5 )
					continue;
				uint seed = uint( at * 4 + row ) * 7919U + uint( bean.y );
				float size = 0.0056 + 0.0022 * hash( seed ), hop = 0.030 * ( hash( seed + 1U ) - 0.5 );
				float t = ( frames - bean.y ) / 60.0, drop = sqrt( 2.0 * max( bean.z - size, 0.0 ) / 3.2 ), bounce = ( 0.22 + 0.2 * hash( seed + 2U ) ) * 3.2 * drop;
				float t1 = t - drop, y = t1 < 0.0 ? bean.z - 1.6 * t * t : max( size + bounce * t1 - 1.6 * t1 * t1, size );
				float x = ( float( at ) + bean.x ) * SLOT - hop * ( 1.0 - clamp( t1 * 1.6 / max( 2.0 * bounce, 0.001 ), 0.0, 1.0 ) );
				float dx = mod( along - x + 0.5 * PERIOD, PERIOD ) - 0.5 * PERIOD;
				float turn = 6.2831 * hash( seed + 3U ) + 9.0 * min( t, drop + 2.0 * bounce / 3.2 );
				vec2 b = vec2( dx, q.y - y );
				b = vec2( b.x * cos( turn ) + b.y * sin( turn ), -b.x * sin( turn ) + b.y * cos( turn ) );
				dBean = min( dBean, ( length( b / vec2( 1.0, 0.72 ) ) - size ) * 0.86 );
			}
		for( int i = 0; i < 4; ++i )
		{
			vec4 lying = texelFetch( State, ivec2( 48 + i, 0 ), 0 );
			int kind = int( lying.y + 0.5 );
			if( kind == 0 || abs( q.x - lying.x ) > 0.5 )
				continue;
			float t = lying.z / 60.0;
			if( kind == 1 )
			{
				//The lid falls, rolls away on its rim, wobbles down flat.
				float rolled = lying.w * 0.26 * ( 1.0 - exp( -t / 0.8 ) ), lain = smoothstep( 1.5, 2.4, t ), squash = mix( 1.0, 0.16, lain );
				float y = max( 0.052 * squash, 0.47 - 1.6 * t * t );
				vec2 b = vec2( q.x - lying.x - rolled, q.y - y );
				float disc = length( b / vec2( 1.0, squash ) ) - 0.052;
				disc = max( disc * squash, -( length( b ) - 0.006 * ( 1.0 - lain ) ) );
				float lies = sdLid( vec2( b.x, q.y - 0.004 ) );
				dBean = min( dBean, mix( disc, lies, smoothstep( 2.0, 2.5, t ) ) );
			}
			else if( kind == 2 )
				dBean = min( dBean, sdIron( vec2( q.x - lying.x, q.y - max( 0.050, 0.11 - 1.6 * t * t ) ) ) );
			else
				dBean = min( dBean, sdShoe( vec2( q.x - lying.x, q.y - ANKLE ) ) );
		}
		light *= 1.0 - 0.97 * shade( dBean, max( 1.1 * fine, 0.0016 ) );
	}

	// ---- the floor: a row of boards on edge, with gaps
	{
		float along = place + q.x, board = fract( along / 0.4267 ) * 0.4267;
		float top = -0.0010 - 0.0022 * noise( vec2( along * 60.0, 1.0 ) ) - 0.0030 * noise( vec2( along * 7.0, 2.0 ) );
		float slit = max( 0.2116 - abs( board - 0.2133 ), -0.075 - q.y );
		float d = max( q.y - top, -slit );
		light *= 1.0 - 0.985 * shade( d, max( 1.1 * fine, 0.0014 ) );
	}

	// ---- the hands
	if( handsOut )
	{
		float come = mode == COME ? ease( since / T_COME ) : mode == RELEASE ? 1.0 - ease( ( since - 0.3 * T_RELEASE ) / ( 0.7 * T_RELEASE ) ) : 1.0;
		float grip = mode == COME ? 0.0 : mode == GRIP ? ease( since / T_GRIP ) : mode == RELEASE ? 1.0 - ease( since / ( 0.3 * T_RELEASE ) ) : 1.0;
		int missing = ( parts & 1 ) == 0 ? 1 : ( parts & 2 ) == 0 ? 2 : ( parts & 4 ) == 0 ? 3 : 0;
		bool carries = missing > 0 && ( mode < HOLD || ( mode == HOLD && since < 80.0 ) );
		float trip = mode == HOLD && ( missing > 0 || since >= 80.0 ) ? ease( ( since - 25.0 ) / 50.0 ) * ( 1.0 - ease( ( since - 95.0 ) / 45.0 ) ) : 0.0;
		const float HS = 1.5;//The hands are a person's, the machine a toy's.
		vec2 carryAt = vec2( 0.0, -0.085 * HS );
		for( int k = 0; k < 2; ++k )
		{
			float side = k == 0 ? 1.0 : -1.0;//The front hand is on the left of the picture.
			vec2 corner = crate + up * 0.100 + fore * 0.085 * side;
			vec2 hold = vec2( xm - corner.x * MS, yFloor + corner.y * MS ) + vec2( -side * 0.030, 0.050 );
			vec2 rest = vec2( xm - side * 0.26, halfH + 0.42 ), hover = hold + vec2( -side * 0.050, 0.120 );
			vec2 at = mix( mix( rest, hover, come ), hold, grip );
			float curl = 0.08 + 0.62 * grip;
			if( k == 1 && trip > 0.0 )
			{
				//The rear hand leaves the shoulder and brings what was lost to where it belongs.
				vec2 mount = missing == 1 || ( missing == 0 && since >= 80.0 ) ? lid : missing == 2 ? iron : ankle[ 1 ];
				vec2 there = vec2( xm - mount.x * MS, yFloor + mount.y * MS ) - carryAt;
				at = mix( at, there, trip );
				curl = mix( curl, 0.35, trip );
			}
			vec2 anchor = vec2( at.x - side * 0.10 * ( 1.0 - come ) + 0.03 * side, halfH + 1.4 );
			vec2 axis = normalize( at - anchor );//From the stick's far end down to the fingers.
			vec2 across = vec2( axis.y, -axis.x ) * side;
			vec2 h = vec2( dot( p - at, across ), dot( p - at, axis ) ) / HS;
			float d = sdHand( h, curl ) * HS;
			float stick = ( sdSegment( h, vec2( 0.0, -0.06 ), vec2( 0.0, -3.0 ) ) - 0.0060 ) * HS;
			float soft = 0.0060;
			//Thin hide, scraped and oiled: the light comes through it, darker at the cut edge.
			float inside = shade( d, soft );
			light *= mix( vec3( 1.0 ), vec3( 0.50, 0.29, 0.15 ) * ( 0.80 + 0.20 * smoothstep( 0.0, 0.012, -d ) ), inside );
			light *= 1.0 - 0.9 * shade( stick, soft );
			if( k == 1 && carries )
			{
				vec2 c = ( vec2( xm, yFloor ) - ( at + carryAt ) ) * vec2( 1.0, -1.0 ) / MS;//Where the part hangs, in the machine's measure.
				vec2 w = vec2( q.x - c.x, q.y - c.y );
				float part = missing == 1 ? sdLid( vec2( dot( w, lidRight ), dot( w, lidUp ) ) ) : missing == 2 ? sdIron( vec2( dot( w, ironX ), dot( w, vec2( -ironX.y, ironX.x ) ) ) ) : sdShoe( vec2( dot( w, toe[ 1 ] ), dot( w, vec2( -toe[ 1 ].y, toe[ 1 ].x ) ) ) );
				light *= 1.0 - 0.95 * shade( part, 0.0030 );
			}
		}
	}

	// ---- the frame: where the paper is glued to it no light passes
	vec2 inner = vec2( halfW - 0.042, halfH );
	float sideGap = inner.x - abs( p.x ), topGap = halfH - 0.042 - p.y, bottomGap = p.y + halfH - 0.070;
	float gap = min( sideGap, min( topGap, bottomGap ) );
	light *= smoothstep( 0.002, 0.016, gap ) * ( 0.80 + 0.20 * smoothstep( 0.0, 0.07, gap ) );
	vec3 c = sheet * light + vec3( 0.0055, 0.0036, 0.0024 ) * ( 1.0 - 2.0 * thick - 2.0 * thread );
	if( gap < pixel )
	{
		//Dark wood in a dim room, its grain along each rail; a little of the paper's glow on the inner edge.
		bool rail = min( topGap, bottomGap ) < sideGap;
		vec2 grainAt = rail ? vec2( p.x * 3.0, p.y * 70.0 ) : vec2( p.y * 3.0, p.x * 70.0 );
		float grain = noise( grainAt ) * 0.6 + noise( grainAt * vec2( 2.3, 3.1 ) ) * 0.4;
		vec3 wood = vec3( 0.030, 0.019, 0.011 ) * ( 0.55 + 0.9 * grain );
		wood += vec3( 0.30, 0.17, 0.06 ) * ( 0.15 + 0.85 * fall ) * smoothstep( 0.006, 0.0, -gap ) * 0.5;
		//The tally of falls, in chalk on the bottom rail: four strokes and one across.
		float n = live ? falls : 0.0;
		vec2 t = vec2( p.x + halfW - 0.080, p.y + halfH - 0.040 );
		if( n > 0.5 && abs( t.y ) < 0.034 && t.x > -0.02 )
		{
			n = mod( n - 1.0, 30.0 ) + 1.0;
			float group = floor( t.x / 0.105 ), x = t.x - group * 0.105, chalk = 1.0;
			for( int i = 0; i < 5; ++i )
			{
				float number = group * 5.0 + float( i ) + 1.0;
				if( number > n || group > 5.5 )
					continue;
				float grows = number == n && mode == DOWN ? ease( since / 45.0 ) : 1.0;
				float lean = 0.004 * ( hash( uint( number ) * 5U ) - 0.5 );
				vec2 a = i < 4 ? vec2( 0.012 + 0.017 * float( i ) + lean, 0.022 ) : vec2( -0.002, -0.012 + 0.01 * lean );
				vec2 b = i < 4 ? vec2( 0.012 + 0.017 * float( i ) - lean, -0.022 ) : vec2( 0.078, 0.014 );
				chalk = min( chalk, sdSegment( vec2( x, t.y ), a, mix( a, b, grows ) ) - 0.0036 );
			}
			float dust = 0.55 + 0.45 * noise( p * 520.0 ) * noise( p * 170.0 + 9.0 ) * 2.0;
			wood = mix( wood, vec3( 0.66, 0.63, 0.56 ) * clamp( dust, 0.0, 1.0 ), shade( chalk + 0.0008 * ( noise( p * 300.0 ) - 0.5 ), 1.2 * pixel ) );
		}
		c = mix( c, wood, smoothstep( pixel, -pixel, gap ) );
	}

	//Encode once, then a little noise in the last bit so that the long gradient of the paper does not band.
	color = vec4( pow( clamp( c, 0.0, 1.0 ), vec3( 1.0 / 2.2 ) ) + ( hash2( ivec2( gl_FragCoord.xy ) + 37 ) - 0.5 ) / 255.0, 1.0 );
}
