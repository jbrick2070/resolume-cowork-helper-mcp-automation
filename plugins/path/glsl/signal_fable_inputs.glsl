#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Past;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;
uniform sampler2D State;

const float PI = 3.14159265;
const int DEBUG = 0;//1: the six cameras side by side, unfolded (render at 1920x720).
const float SMEAR = 2.5;//How far, in pixels of a 1080-line picture, each frame's share of the last picture is moved to the right.

// ---------------------------------------------------------------- the still life, in the turntable's own space (it turns, the studio does not)
// The platter's top is y = 0 and its radius is 1.
const float PLATTER_DEEP = 0.09;
const vec3 BALL_AT = vec3( 0.60, 0.27, 0.0 );
const float BALL_R = 0.27;
const vec2 CONE_AT = vec2( 0.112, 0.528 );//78 degrees round, 0.54 out
const float CONE_R = 0.24, CONE_HIGH = 0.72;
const vec2 CAN_AT = vec2( -0.537, 0.384 );//144 degrees round, 0.66 out
const float CAN_R = 0.15, CAN_HIGH = 0.60;
const vec3 DOME_AT = vec3( -0.444, 0.0, -0.230 );//207 degrees round, 0.50 out
const float DOME_R = 0.21;
const vec3 BLOCK_AT = vec3( 0.099, 0.17, -0.571 );//280 degrees round, 0.58 out
const vec3 BLOCK_HALF = vec3( 0.17 );
const float BLOCK_YAW = 0.45;
const float PIN_R = 0.028, PIN_HIGH = 0.14;
// The record player's body and the floor stand still in the studio.
const vec3 BODY_AT = vec3( 0.22, -0.23, 0.0 ), BODY_HALF = vec3( 1.40, 0.115, 1.16 );
const float FLOOR = -0.345;
const vec3 KEY = vec3( -0.5661, 0.7548, 0.4246 ), FILL = vec3( 0.7926, 0.1981, 0.5764 ), BACK = vec3( 0.2494, 0.5486, -0.7980 );
const float WIDE = 0.10, NEAR = 0.012;//How wide the key light is, and the least softness of a shadow's edge.
const int BALL = 0, DOME = 1, CONE = 2, CAN = 3, PIN = 4, BLOCK = 5, NONE = 9;

// ---------------------------------------------------------------- what is set once for the picture, and once for each camera
float turn;//The turntable's angle.
vec3 key, fill, back;//The lights, as the turntable sees them.
float unit;//Pixels in half the height of the design frame.
vec3 eye, ray;//The camera and its line of sight through this pixel, in the turntable's space.
float soft;//The angle that one soft pixel covers.
float gain;//This camera's gain knob.
float nearT, nearA, nearV, nextT, nextA, nextV;//The two nearest things on the line of sight.
float edge;//The least softness of a shadow's edge here: the amplifier draws contours inside it, and they must not be thinner than the picture can show.

float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float hash2( ivec2 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + 0x9e3779b9U ); }
float wander( float t, uint seed )
{
	float i = floor( t ), f = t - i;
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( hash( uint( i ) + seed * 7919U ), hash( uint( i ) + 1U + seed * 7919U ), f );
}
vec3 spin( vec3 v, float a ) { float c = cos( a ), s = sin( a ); return vec3( c * v.x - s * v.z, v.y, s * v.x + c * v.z ); }

// ---------------------------------------------------------------- the amplifier
// The camera tube gives a signal that bends over softly at white. The amplifier passes low levels and folds higher ones
// over: at gain one a normal picture, at three a picture with three bands of contours.
float fold( float v )
{
	v = v < 0.75 ? v : 0.75 + 0.25 * ( 1.0 - exp( -( v - 0.75 ) / 0.25 ) );
	return 1.0 - abs( mod( gain * v, 2.0 ) - 1.0 );
}

// ---------------------------------------------------------------- light
// How much of the key light reaches p past a rounded stick from a to b, thick ra at a and rb at b. The light is a little
// wide, so the edge of a shadow grows softer the further it has fallen.
float past( vec3 p, vec3 a, vec3 b, float ra, float rb )
{
	vec3 u = b - a, w = p - a;
	float bb = dot( key, u ), cc = dot( u, u ), dd = dot( key, w ), ee = dot( u, w );
	float along = clamp( ( ee - bb * dd ) / max( cc - bb * bb, 1e-5 ), 0.0, 1.0 );
	float s = max( along * bb - dd, 0.0 );
	float d = length( w + s * key - along * u ) - mix( ra, rb, along );
	return smoothstep( 0.0, 1.0, 0.5 + d / ( WIDE * s + edge ) );
}
// The same past the block: how long the light's path through it is tells how deep in its shadow p lies.
float pastBlock( vec3 p )
{
	float c = cos( BLOCK_YAW ), s = sin( BLOCK_YAW );
	vec3 o = p - BLOCK_AT, d = key;
	o = vec3( c * o.x + s * o.z, o.y, -s * o.x + c * o.z );
	d = vec3( c * d.x + s * d.z, d.y, -s * d.x + c * d.z );
	d = mix( d, vec3( 1e-4 ), lessThan( abs( d ), vec3( 1e-4 ) ) );
	vec3 one = ( -BLOCK_HALF - o ) / d, two = ( BLOCK_HALF - o ) / d, lo = min( one, two ), hi = max( one, two );
	float enter = max( max( lo.x, lo.y ), max( lo.z, 0.0 ) ), leave = min( hi.x, min( hi.y, hi.z ) );
	return 1.0 - smoothstep( 0.0, 1.0, ( leave - enter ) / ( 2.0 * ( WIDE * enter + edge ) ) );
}
// The light on a point p whose surface looks along n. `self` is the solid it belongs to (a solid does not shade itself:
// its own far side is dark already). `under` is for the record player's body and the floor, which the platter shades too.
float lit( vec3 p, vec3 n, int self, bool under )
{
	float direct = clamp( ( dot( n, key ) + 0.12 ) / 1.12, 0.0, 1.0 ), open = 1.0;
	if( direct > 0.0 )
	{
		edge = max( NEAR, 1.5 * gain * dot( p - eye, ray ) * soft );
		if( self != BALL ) open = min( open, past( p, BALL_AT, BALL_AT, BALL_R, BALL_R ) );
		if( self != DOME ) open = min( open, past( p, DOME_AT, DOME_AT, DOME_R, DOME_R ) );
		if( self != CONE ) open = min( open, past( p, vec3( CONE_AT.x, 0.0, CONE_AT.y ), vec3( CONE_AT.x, CONE_HIGH, CONE_AT.y ), CONE_R, 0.0 ) );
		if( self != CAN ) open = min( open, past( p, vec3( CAN_AT.x, 0.0, CAN_AT.y ), vec3( CAN_AT.x, CAN_HIGH - 0.7 * CAN_R, CAN_AT.y ), CAN_R, CAN_R ) );
		if( self != PIN ) open = min( open, past( p, vec3( 0.0 ), vec3( 0.0, PIN_HIGH - PIN_R, 0.0 ), PIN_R, PIN_R ) );
		if( self != BLOCK ) open = min( open, pastBlock( p ) );
		if( under )
		{
			float s = ( -0.5 * PLATTER_DEEP - p.y ) / key.y;
			open = min( open, smoothstep( 0.0, 1.0, 0.5 + ( length( p.xz + s * key.xz ) - 1.0 ) / ( WIDE * s + edge ) ) );
		}
	}
	float side = 0.5 + 0.5 * dot( n, fill );
	float light = 0.95 * direct * open + 0.30 * side * side + 0.40 * max( dot( n, back ), 0.0 ) + 0.04 * ( 0.6 + 0.4 * n.y );
	if( under )
	{
		vec3 q = spin( p, turn ) - vec3( 0.1, 0.0, 0.0 );
		light *= exp( -dot( q.xz, q.xz ) / 5.0 );//The key is a spot: its pool ends not far beyond the record player.
	}
	return light;
}

// ---------------------------------------------------------------- the solids: exact hits, and how much of the pixel each covers
// Every edge is softened over about one pixel by asking how far, as an angle, the line of sight passes from the edge.
float cover( float angle ) { return clamp( 0.5 + angle / soft, 0.0, 1.0 ); }
// A painted band from lo to hi, its edges softened over w.
float band( float x, float lo, float hi, float w ) { return clamp( 0.5 + min( x - lo, hi - x ) / w, 0.0, 1.0 ); }
// The angle at which a line of sight passes a point: for a line of sight that leaves a face beside its edge.
float aside( vec3 from, vec3 dir, vec3 point )
{
	vec3 d = point - from;
	return length( cross( dir, d ) ) / max( dot( dir, d ), 1e-6 );
}

void put( float t, float a, float v )
{
	if( a <= 0.0 )
		return;
	if( t < nearT )
	{
		nextT = nearT; nextA = nearA; nextV = nearV;
		nearT = t; nearA = a; nearV = v;
	}
	else if( t < nextT )
	{
		nextT = t; nextA = a; nextV = v;
	}
}

void ball( vec3 centre, float radius, float albedo, float shine, int self )
{
	vec3 oc = centre - eye;
	float b = dot( oc, ray ), d2 = dot( oc, oc ) - b * b;
	if( b <= 0.0 )
		return;
	float t = b - sqrt( max( radius * radius - d2, 0.0 ) );
	vec3 p = eye + t * ray;
	float foot = p.y >= 0.0 ? p.y * sqrt( 1.0 - ray.y * ray.y ) / t : -aside( eye, ray, vec3( p.x, 0.0, p.z ) );
	float a = cover( min( ( radius - sqrt( d2 ) ) / b, foot ) );
	if( a <= 0.0 )
		return;
	vec3 n = normalize( p - centre );
	float glint = shine * pow( max( dot( n, normalize( key - ray ) ), 0.0 ), 24.0 ), light = lit( p, n, self, false );
	float w = t * soft / radius / max( -dot( n, ray ), 0.15 );
	if( self == BALL )
	{
		// A beach ball: six gores, light and dark, round a tilted axis, and a pale cap at each pole.
		const vec3 AXIS = vec3( 0.4975, 0.7960, 0.3449 ), ONE = vec3( 0.8480, -0.5300, 0.0 ), TWO = vec3( 0.1828, 0.2925, -0.9386 );
		float up = dot( n, AXIS ), wide = 3.0 * w / ( 2.0 * PI * sqrt( max( 1.0 - up * up, 1e-3 ) ) );
		float gore = fract( 3.0 * atan( dot( n, ONE ), dot( n, TWO ) ) / ( 2.0 * PI ) );
		float dark = ( band( gore, 0.0, 0.5, wide ) + band( gore, 1.0, 1.5, wide ) + band( gore, -1.0, -0.5, wide ) ) * ( 1.0 - band( abs( up ), 0.94, 2.0, w ) );
		put( t, a, mix( fold( albedo * light + glint ), fold( 0.34 * light + glint ), clamp( dark, 0.0, 1.0 ) ) );
	}
	else
	{
		// A jelly turned out of its mould: twelve soft flutes down its side.
		float flute = 0.80 + 0.20 * cos( 12.0 * atan( n.z, n.x ) ) * smoothstep( 0.95, 0.55, n.y );
		put( t, a, fold( albedo * flute * light + glint ) );
	}
}

void cone( vec2 at, float radius, float high, float albedo, int self )
{
	vec2 o = eye.xz - at, d = ray.xz;
	float k = radius / high, kk = k * k, w = high - eye.y;
	float a = dot( d, d ) - kk * ray.y * ray.y, b = dot( o, d ) + kk * w * ray.y, c = dot( o, o ) - kk * w * w, h = b * b - a * c;
	float t = abs( a ) > 1e-4 ? ( -b - sqrt( max( h, 0.0 ) ) ) / a : -0.5 * c / b;
	if( t <= 0.0 )
		return;
	vec3 p = eye + t * ray;
	if( p.y > high )
		return;//That was the mirror image of the cone above its tip.
	vec2 out2 = ( p.xz - at ) / max( length( p.xz - at ), 1e-5 );
	float edge = 1e9;
	if( a > 0.0 )
	{
		float mid = -b / a, here = k * ( w - mid * ray.y );
		edge = h / a / ( 2.0 * max( here, 1e-4 ) * sqrt( 1.0 + kk ) * mid );
	}
	vec3 down = normalize( vec3( out2.x * radius, -high, out2.y * radius ) );
	float along = dot( down, ray );
	float base = p.y >= 0.0 ? p.y * length( vec2( radius, high ) ) / high * sqrt( max( 1.0 - along * along, 0.0 ) ) / t
		: -aside( eye, ray, vec3( at.x + out2.x * radius, 0.0, at.y + out2.y * radius ) );
	float cov = cover( min( edge, base ) );
	if( cov <= 0.0 )
		return;
	vec3 n = normalize( vec3( out2.x, k, out2.y ) );
	// A paper hat: two dark bands round it.
	float light = lit( p, n, self, false ), wide = t * soft / max( -dot( n, ray ), 0.15 ) / high, up = p.y / high;
	float dark = max( band( up, 0.16, 0.30, wide ), band( up, 0.50, 0.62, wide ) );
	put( t, cov, mix( fold( albedo * light ), fold( 0.28 * light ), dark ) );
}

// A drum standing upright: its wall and its lid, each with the share of the pixel it covers.
void drum( vec2 at, float radius, float low, float high, out float wallT, out float wallA, out float lidT, out float lidA )
{
	vec2 o = eye.xz - at, d = ray.xz;
	float a = dot( d, d ), b = dot( o, d ), c = dot( o, o ) - radius * radius;
	wallA = 0.0; lidA = 0.0; wallT = 1e9; lidT = 1e9;
	if( c > 0.0 && a > 1e-8 && b < 0.0 )
	{
		float mid = -b / a, flat2 = sqrt( a );
		wallT = ( -b - sqrt( max( b * b - a * c, 0.0 ) ) ) / a;
		float y = eye.y + wallT * ray.y;
		float limb = ( radius - sqrt( max( dot( o, o ) - b * b / a, 0.0 ) ) ) / mid;
		float ends = y >= low && y <= high ? min( high - y, y - low ) * flat2 / wallT : -aside( eye, ray, vec3( eye.x + wallT * ray.x, clamp( y, low, high ), eye.z + wallT * ray.z ) );
		wallA = cover( min( limb, ends ) );
	}
	if( eye.y > high && ray.y < 0.0 )
	{
		lidT = ( high - eye.y ) / ray.y;
		vec2 q = o + lidT * d;
		float rho = length( q ), along = dot( q, d ) / max( rho, 1e-6 );
		lidA = cover( rho <= radius ? ( radius - rho ) * sqrt( max( 1.0 - along * along, 0.0 ) ) / lidT : -aside( eye, ray, vec3( at.x + q.x / rho * radius, high, at.y + q.y / rho * radius ) ) );
	}
}

void can( vec2 at, float radius, float high, float albedo, int self )
{
	float wallT, wallA, lidT, lidA;
	drum( at, radius, 0.0, high, wallT, wallA, lidT, lidA );
	float a = min( wallA + lidA, 1.0 ), v = 0.0;
	if( a <= 0.0 )
		return;
	if( wallA > 0.0 )
	{
		vec3 p = eye + wallT * ray, n = vec3( normalize( p.xz - at ), 0.0 ).xzy;
		float light = lit( p, n, self, false );
		if( self == CAN )
		{
			// A tin: grey metal, a pale paper label round it, one dark stripe on the label.
			float w = wallT * soft / max( -dot( n, ray ), 0.15 ), h = p.y / high;
			float paper = band( h, 0.16, 0.80, w / high ), stripe = band( h, 0.42, 0.54, w / high );
			v += wallA * mix( mix( fold( 0.42 * light ), fold( 0.92 * light ), paper ), fold( 0.22 * light ), stripe );
		}
		else
			v += wallA * fold( albedo * light );
	}
	if( lidA > 0.0 )
	{
		vec3 p = eye + lidT * ray;
		float light = lit( p, vec3( 0.0, 1.0, 0.0 ), self, false ), groove = self == CAN ? band( length( p.xz - at ) / radius, 0.62, 0.80, lidT * soft / radius / max( -ray.y, 0.15 ) ) : 0.0;
		v += lidA * mix( fold( ( self == CAN ? 0.55 : albedo ) * light ), fold( 0.25 * light ), groove );
	}
	put( wallA > lidA ? wallT : lidT, a, v / ( wallA + lidA ) );
}

// A box with its faces along its own axes: at most three faces look at the camera, and each covers part of the pixel.
void box( vec3 centre, vec3 half3, float yaw, float albedo, int self, bool under, out float depth, out float cov, out float value )
{
	float c = cos( yaw ), s = sin( yaw );
	vec3 o = eye - centre, d = ray;
	o = vec3( c * o.x + s * o.z, o.y, -s * o.x + c * o.z );
	d = vec3( c * d.x + s * d.z, d.y, -s * d.x + c * d.z );
	depth = 1e9; cov = 0.0; value = 0.0;
	for( int i = 0; i < 3; ++i )
	{
		if( abs( d[ i ] ) < 1e-5 || ( i == 1 && d.y > 0.0 ) )
			continue;
		float side = -sign( d[ i ] ), t = ( side * half3[ i ] - o[ i ] ) / d[ i ];
		if( t <= 0.0 )
			continue;
		vec3 p = o + t * d;
		int j = ( i + 1 ) % 3, k = ( i + 2 ) % 3;
		float a = abs( p[ j ] ) <= half3[ j ] && abs( p[ k ] ) <= half3[ k ]
			? min( ( half3[ j ] - abs( p[ j ] ) ) * sqrt( max( 1.0 - d[ j ] * d[ j ], 0.0 ) ), ( half3[ k ] - abs( p[ k ] ) ) * sqrt( max( 1.0 - d[ k ] * d[ k ], 0.0 ) ) ) / t
			: -aside( o, d, clamp( p, -half3, half3 ) );
		a = cover( a );
		if( a <= 0.0 )
			continue;
		vec3 n = vec3( 0.0 );
		n[ i ] = side;
		vec3 pw = centre + vec3( c * p.x - s * p.z, p.y, s * p.x + c * p.z ), nw = vec3( c * n.x - s * n.z, n.y, s * n.x + c * n.z );
		float light = lit( pw, nw, self, under );
		if( self == BLOCK )
		{
			// A toy block: on every face a dark frame, and a dark disc in the middle.
			float w = t * soft / max( abs( d[ i ] ), 0.15 ) / half3.x;
			float mark = max( band( max( abs( p[ j ] ), abs( p[ k ] ) ) / half3.x, 0.60, 0.80, w ), band( length( vec2( p[ j ], p[ k ] ) ) / half3.x, -1.0, 0.30, w ) );
			value += a * mix( fold( albedo * light ), fold( 0.26 * light ), mark );
		}
		else
			value += a * fold( albedo * light );
		cov += a;
		depth = min( depth, t );
	}
	if( cov > 0.0 )
		value /= cov;
	cov = min( cov, 1.0 );
}

// The top of the platter: a paper label with one dark half, a rubber mat with two pale rings, a metal rim with strobe bars.
float lid( vec2 q, float w, float light )
{
	float rho = length( q ), at = atan( q.y, q.x ) / ( 2.0 * PI );
	float u, wu;
	float wedge = clamp( 0.5 + q.y / w, 0.0, 1.0 ) * clamp( 0.5 + min( rho - 0.075, 0.27 - rho ) / w, 0.0, 1.0 );
	float label = mix( fold( 0.60 * light ), fold( 0.09 * light ), wedge );
	float ring = clamp( 0.5 + ( 0.007 - min( abs( rho - 0.52 ), abs( rho - 0.74 ) ) ) / w, 0.0, 1.0 );
	float vinyl = mix( fold( 0.07 * light ), fold( 0.22 * light ), ring );
	u = fract( 48.0 * at );
	wu = max( w * 48.0 / ( 2.0 * PI * rho ), 1e-4 );
	float bar = clamp( 0.5 + ( 0.25 - abs( u - 0.25 ) ) / wu, 0.0, 1.0 ) * clamp( 0.5 + min( rho - 0.945, 0.988 - rho ) / w, 0.0, 1.0 );
	float rim = mix( fold( 0.45 * light ), fold( 0.04 * light ), bar );
	return mix( mix( label, vinyl, clamp( 0.5 + ( rho - 0.33 ) / w, 0.0, 1.0 ) ), rim, clamp( 0.5 + ( rho - 0.925 ) / w, 0.0, 1.0 ) );
}

// ---------------------------------------------------------------- the six places
// Each camera is composed as a picture of its own: where it stands, what it looks at, how long its lens is, and where in
// the frame its subject sits.
void place( int which, vec2 q, float scale )
{
	vec3 from, at, up = vec3( 0.0, 1.0, 0.0 );
	float lens;
	vec2 shift;
	bool rides = false;
	if( which == 0 )
	{
		from = vec3( 0.95, 2.2, 4.1 ); at = vec3( 0.0, 0.10, 0.0 ); lens = 4.3; shift = vec2( 0.30, -0.22 );//Wide, from above: the whole record player.
	}
	else if( which == 1 )
	{
		from = vec3( -4.8, 0.20, -6.4 ); at = vec3( 0.0, 0.42, 0.0 ); lens = 12.0; shift = vec2( 0.0, -0.08 );//Table level, a long lens: the procession.
	}
	else if( which == 2 )
	{
		from = vec3( 0.0, 6.5, 0.0 ); at = vec3( 0.0 ); up = vec3( 0.3, 0.0, -1.0 ); lens = 5.0; shift = vec2( -0.95, 0.10 );//Straight down the spindle.
	}
	else if( which == 3 )
	{
		from = vec3( 1.455, 1.25, -1.221 ); at = vec3( 0.0, 0.15, 0.0 ); lens = 2.0; shift = vec2( 0.80, 0.38 ); rides = true;//Riding on the platter.
	}
	else if( which == 4 )
	{
		from = vec3( 0.957, 0.30, -0.803 ); at = vec3( 0.512, 0.25, -0.272 ); lens = 1.6; shift = vec2( 0.8, -0.1 );//Close, where the things pass.
	}
	else
	{
		from = vec3( 0.0, 0.34, 0.0 ); at = vec3( -0.36, 0.28, -0.48 ); lens = 1.15; shift = vec2( 0.0, 0.0 );//On the spindle, looking out: each thing passes close.
	}
	vec3 f = normalize( at - from ), r = normalize( cross( f, up ) ), u = cross( r, f );
	vec3 d = lens * f + ( q.x - shift.x ) * r + ( q.y - shift.y ) * u;
	float len = length( d );
	eye = rides ? from : spin( from, -turn );
	ray = rides ? d / len : spin( d / len, -turn );
	soft = max( 1.25, scale / 270.0 ) * lens / ( len * len * scale );//A soft picture, as a camera of the time gave: 1/540 of the height, and never under a pixel and a quarter.
}

// What one camera sees at q, already through its amplifier.
float view( int which, vec2 q, float scale, float knob )
{
	place( which, q, scale );
	gain = knob;
	// The far wall: a pool of light opposite the key, a little above the horizon. Then the floor near the record player.
	vec3 far = spin( ray, turn );
	float behind = 0.05 * dot( clamp( 0.5 - 0.5 * dot( normalize( far.xz + 1e-6 ), normalize( KEY.xz ) ), 0.0, 1.0 ), clamp( 0.5 - 0.5 * dot( normalize( far.xz + 1e-6 ), normalize( KEY.xz ) ), 0.0, 1.0 ) ) * exp( -dot( ( far.y - 0.10 ) / 0.30, ( far.y - 0.10 ) / 0.30 ) );
	if( ray.y < 0.0 )
	{
		vec3 p = eye + ( FLOOR - eye.y ) / ray.y * ray;
		behind += 0.10 * lit( p, vec3( 0.0, 1.0, 0.0 ), NONE, true );
	}
	float ground = fold( behind );
	// The record player's body, then the platter on it: nothing on the platter is ever behind them, seen from above.
	float depth, cov, value;
	box( spin( BODY_AT, -turn ), BODY_HALF, -turn, 0.09, NONE, true, depth, cov, value );
	ground = mix( ground, value, cov );
	vec3 oc = vec3( 0.0, 0.3, 0.0 ) - eye;
	float b = dot( oc, ray );
	if( dot( oc, oc ) - b * b > 1.32 )
		return ground;//Nothing of the turntable is near this line of sight.
	float wallT, wallA, lidT, lidA;
	drum( vec2( 0.0 ), 1.0, -PLATTER_DEEP, 0.0, wallT, wallA, lidT, lidA );
	if( wallA > 0.0 )
	{
		vec3 p = eye + wallT * ray, n = vec3( p.x, 0.0, p.z );
		float w = wallT * soft / max( abs( dot( n, ray ) ), 0.15 ), u = fract( 48.0 * atan( p.z, p.x ) / ( 2.0 * PI ) );
		float dot2 = clamp( 0.5 + min( ( 0.21 - abs( u - 0.25 ) ) * 2.0 * PI / 48.0, 0.024 - abs( p.y + 0.045 ) ) / w, 0.0, 1.0 );
		float light = lit( p, n, NONE, false );
		ground = mix( ground, mix( fold( 0.12 * light ), fold( 0.65 * light ), dot2 ), wallA );
	}
	if( lidA > 0.0 )
	{
		vec3 p = eye + lidT * ray;
		ground = mix( ground, lid( p.xz, lidT * soft / max( -ray.y, 0.08 ), lit( p, vec3( 0.0, 1.0, 0.0 ), NONE, false ) ), lidA );
	}
	nearT = 1e9; nextT = 1e9; nearA = 0.0; nextA = 0.0; nearV = 0.0; nextV = 0.0;
	ball( BALL_AT, BALL_R, 0.92, 0.25, BALL );
	ball( DOME_AT, DOME_R, 0.62, 0.30, DOME );
	cone( CONE_AT, CONE_R, CONE_HIGH, 0.84, CONE );
	can( CAN_AT, CAN_R, CAN_HIGH, 0.74, CAN );
	can( vec2( 0.0 ), PIN_R, PIN_HIGH, 0.80, PIN );
	box( BLOCK_AT, BLOCK_HALF, BLOCK_YAW, 0.88, BLOCK, false, depth, cov, value );
	put( depth, cov, value );
	return mix( mix( ground, nextV, nextA ), nearV, nearA );
}

// ---------------------------------------------------------------- the sound and the hand, for when there is no simulation pass
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heardRows( int age, float row ) { return texture( Sound, vec2( ( float( ( head() - age + 128 ) % 64 ) + 0.5 ) / 64.0, ( row + 0.5 ) / 32.0 ) ).r; }
const int EDGE[ 8 ] = int[ 8 ]( 2, 7, 10, 13, 16, 20, 25, 32 );
float sounded( int which )
{
	float sum = 0.0, n = 0.0;
	for( int k = 0; k < 8; ++k )
	{
		float w = 0.5 - 0.5 * cos( 2.0 * PI * ( float( k ) + 0.5 ) / 8.0 );
		for( int r = EDGE[ which ]; r < EDGE[ which + 1 ]; r += 2 )
		{
			sum += w * heardRows( 2 + 5 * k, float( r ) + 0.5 );
			n += w;
		}
	}
	return sqrt( sum / n );
}
int chosen( float slot )
{
	const int ORDER[ 6 ] = int[ 6 ]( 0, 3, 1, 4, 2, 5 );
	float round = floor( slot / 6.0 );
	int shift = int( hash( uint( round ) * 31U + 5U ) * 6.0 ), before = int( hash( uint( round - 1.0 ) * 31U + 5U ) * 6.0 );
	if( shift == ( before + 5 ) % 6 )
		shift = ( shift + 1 ) % 6;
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

vec3 tintOf( float hue )
{
	vec3 c = clamp( abs( fract( hue + vec3( 0.0, 2.0, 1.0 ) / 3.0 ) * 6.0 - 3.0 ) - 1.0, 0.0, 1.0 );
	c /= 0.7 + 0.3 * ( c.r + c.g + c.b );//Yellow, cyan and magenta are two guns each: a little less of each, so that no camera shouts.
	return c + max( 0.50 - dot( c, vec3( 0.299, 0.587, 0.114 ) ), 0.0 );//And the dark colours, blue above all, are lifted with a little white, so that every camera can carry a picture.
}

void main()
{
	unit = 0.5 * sqrt( Size.x * Size.y * 9.0 / 16.0 );
	vec2 q = ( uv - 0.5 ) * Size / unit;
	bool live = textureSize( State, 0 ).x > 8, loop = textureSize( Past, 0 ).x > 8;
	float knob[ 7 ], plug[ 6 ], hueKnob;
	vec4 echo;
	if( live )
	{
		vec4 clock = texelFetch( State, ivec2( 0, 0 ), 0 ), a = texelFetch( State, ivec2( 1, 0 ), 0 ), b = texelFetch( State, ivec2( 2, 0 ), 0 );
		vec4 pa = texelFetch( State, ivec2( 5, 0 ), 0 ), pb = texelFetch( State, ivec2( 6, 0 ), 0 );
		turn = clock.x;
		knob = float[ 7 ]( a.x, a.y, a.z, a.w, b.x, b.y, b.z );
		plug = float[ 6 ]( pa.x, pa.y, pa.z, pa.w, pb.x, pb.y );
		hueKnob = b.w;
		echo = texelFetch( State, ivec2( 3, 0 ), 0 );
	}
	else
	{
		turn = mod( Time, 36.0 ) * 2.0 * PI / 36.0 + 0.9;
		for( int i = 0; i < 7; ++i )
		{
			float rest = 0.14 * wander( Time / 53.0 + 7.3 * float( i ), uint( 40 + i ) );
			float u = mod( Time + 56.0, 96.0 );
			knob[ i ] = max( rest, max( 0.7 * clamp( ( sounded( i ) - 0.08 ) / 0.85, 0.0, 1.0 ), i < 6 ? hand( i, Time ) : smoothstep( 0.0, 7.0, u ) * ( 1.0 - smoothstep( 15.0, 24.0, u ) ) ) );
			if( i < 6 )
				plug[ i ] = float( i ) / 6.0;
		}
		hueKnob = fract( Time / 170.0 );
		echo = vec4( 0.70 + 0.20 * ( wander( Time / 23.0, 21U ) - 0.5 ), 0.60 + 0.16 * ( wander( Time / 31.0, 22U ) - 0.5 ), 0.24 * ( wander( Time / 37.0, 23U ) - 0.5 ), 0.47 + 0.10 * ( wander( Time / 29.0, 24U ) - 0.5 ) );
	}
	key = spin( KEY, -turn );
	fill = spin( FILL, -turn );
	back = spin( BACK, -turn );
	vec3 c = vec3( 0.0 );
	if( DEBUG == 1 )
	{
		vec2 cell = floor( uv * vec2( 3.0, 2.0 ) ), in2 = fract( uv * vec2( 3.0, 2.0 ) ) - 0.5;
		float cellUnit = 0.5 * Size.y / 2.0;
		c = vec3( view( int( cell.x ) + 3 * int( 1.0 - cell.y ), in2 * Size / vec2( 3.0, 2.0 ) / cellUnit, cellUnit, 1.0 ) );
		color = vec4( c + ( hash2( ivec2( gl_FragCoord.xy ) ) - 0.5 ) / 255.0, 1.0 );
		return;
	}

	// ---- six cameras through six amplifiers into the matrix: each is given one colour, and the colours add
	// The patch is not always the whole wheel of colours: for minutes the six sockets lie close together (one family of
	// colour), then spread. When the camera at the monitor is turned right up, the six are turned down to let it take over.
	float spread = 0.14 + 0.86 * smoothstep( 0.30, 0.70, wander( Time / 61.0 + 0.45, 31U ) );
	float strong = 0.22 + 0.78 * smoothstep( 0.12, 0.55, wander( Time / 83.0 + 0.2, 32U ) );
	float lead = 1.0 * ( 1.0 - 0.30 * smoothstep( 0.50, 0.95, knob[ 6 ] ) );
	for( int i = 0; i < 6; ++i )
		c += lead * tintOf( spread * ( plug[ i ] - 0.42 ) ) * view( i, q, unit, 0.30 * pow( 13.3, knob[ i ] ) );

	// ---- the seventh camera looks at the monitor from a little way off: the whole last picture, smaller and turned, with
	// itself inside it, and that again. Its colour is white.
	float line = max( 2.0, floor( Size.y / 360.0 + 0.5 ) );
	if( loop )
	{
		vec2 from = ( uv - echo.xy ) * Size;
		float cs = cos( echo.z ), sn = sin( echo.z );
		from = vec2( cs * from.x + sn * from.y, -sn * from.x + cs * from.y ) / echo.w;
		vec2 at = echo.xy + from / Size, up = vec2( 0.0, 0.25 * line / Size.y ), side = vec2( 0.25 / ( echo.w * Size.x ), 0.0 );
		// Four looks: two a half line apart, so that the monitor's own lines cancel, and two side by side against shimmer.
		vec3 seen3 = texture( Past, at + up + side ).rgb + texture( Past, at - up + side ).rgb + texture( Past, at + up - side ).rgb + texture( Past, at - up - side ).rgb;
		float seen = 0.25 * dot( seen3, vec3( 0.299, 0.587, 0.114 ) );
		vec2 rim = ( abs( at - 0.5 ) - 0.5 + 0.06 ) * Size / Size.y;//The tube's face has round corners.
		float face = clamp( 0.5 - ( length( max( rim, 0.0 ) ) - 0.06 ) * Size.y * echo.w / 2.0, 0.0, 1.0 );
		gain = 1.0;
		c += ( 0.42 + 0.53 * knob[ 6 ] ) * face * ( fold( seen ) + 0.02 );
	}

	// ---- the encoder bends over softly where much is added, and the one hue knob turns every colour together
	c = mix( c, 0.55 + 0.45 * ( 1.0 - exp( -( c - 0.55 ) / 0.45 ) ), step( 0.55, c ) );
	float luma = dot( c, vec3( 0.299, 0.587, 0.114 ) ), cs = cos( 2.0 * PI * hueKnob ), sn = sin( 2.0 * PI * hueKnob );
	vec2 chroma = vec2( dot( c, vec3( 0.596, -0.274, -0.322 ) ), dot( c, vec3( 0.211, -0.523, 0.312 ) ) );
	chroma = strong * vec2( cs * chroma.x - sn * chroma.y, sn * chroma.x + cs * chroma.y );
	c = clamp( luma + vec3( 0.956 * chroma.x + 0.621 * chroma.y, -0.272 * chroma.x - 0.647 * chroma.y, -1.106 * chroma.x + 1.703 * chroma.y ), 0.0, 1.0 );

	// ---- the monitor, shot by a camera: a faint line structure, darker towards the corners, and every bright edge
	// smeared a little to the right, as a slow amplifier smears it
	float rows = 1.0 - 0.12 * ( 0.5 - 0.5 * cos( 2.0 * PI * gl_FragCoord.y / line ) );
	vec2 corner = 2.0 * uv - 1.0;
	c *= rows * ( 1.0 - 0.22 * dot( 0.5 * dot( corner, corner ), 0.5 * dot( corner, corner ) ) );
	if( loop )
		c = mix( c, texture( Past, uv - vec2( SMEAR * Size.y / 1080.0 / Size.x, 0.0 ) ).rgb, 0.4 );
	color = vec4( c + ( hash2( ivec2( gl_FragCoord.xy ) ) - 0.5 ) / 255.0, 1.0 );
}
