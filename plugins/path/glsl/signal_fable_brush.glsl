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
vec2 sheet;//The size of the paper in its own texels.

// ---------------------------------------------------------------- chance (the same text as in 05_electron_brush.sim.glsl)
float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float hash2( ivec2 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + 0x9e3779b9U ); }
// Smooth chance on a grid that closes on itself after `wrap` cells in x (a power of two): the scroll may go round without a seam.
float grid( vec2 p, int wrap )
{
	ivec2 i = ivec2( floor( p ) );
	vec2 f = p - vec2( i );
	f = f * f * ( 3.0 - 2.0 * f );
	int x0 = i.x & ( wrap - 1 ), x1 = ( i.x + 1 ) & ( wrap - 1 );
	return mix( mix( hash2( ivec2( x0, i.y ) ), hash2( ivec2( x1, i.y ) ), f.x ), mix( hash2( ivec2( x0, i.y + 1 ) ), hash2( ivec2( x1, i.y + 1 ) ), f.x ), f.y );
}
float wander( float t, uint seed )
{
	float i = floor( t ), f = t - i;
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( hash( uint( i ) + seed * 7919U ), hash( uint( i ) + 1U + seed * 7919U ), f );
}
float sdSegment( vec2 p, vec2 a, vec2 b ) { vec2 d = b - a; return length( p - a - d * clamp( dot( p - a, d ) / max( dot( d, d ), 1.0e-6 ), 0.0, 1.0 ) ); }

// ---------------------------------------------------------------- the paper (the same text as in 05_electron_brush.sim.glsl)
// Long fibres left in the pulp, at a place given in paper units (1080 to the height of the sheet): 1 on a fibre, 0 beside it.
// One fibre to a cell of 80 by 56 units (some cells have none), lying mostly along the scroll, a little bent.
float strands( vec2 q )
{
	const vec2 CELL = vec2( 80.0, 56.0 );
	ivec2 home = ivec2( floor( q / CELL ) );
	float most = 0.0;
	for( int j = -1; j <= 1; ++j )
		for( int i = -1; i <= 1; ++i )
		{
			ivec2 cell = home + ivec2( i, j );
			uint n = uint( cell.x & 1023 ) * 1973U + uint( cell.y + 64 ) * 9277U + 77U;
			vec2 middle = ( vec2( cell ) + vec2( hash( n ), hash( n + 1U ) ) ) * CELL;
			float turn = 1.2 * ( hash( n + 2U ) - 0.5 ) + ( hash( n + 3U ) < 0.18 ? 1.3 : 0.0 ), extent = CELL.x * ( 0.25 + 0.75 * hash( n + 4U ) );
			vec2 way = vec2( cos( turn ), sin( turn ) ), r = q - middle;
			float t = clamp( dot( r, way ) / extent, -0.5, 0.5 ), bend = 0.3 * extent * ( hash( n + 5U ) - 0.5 ) * ( 1.0 - 4.0 * t * t );
			float d = length( r - way * t * extent - vec2( -way.y, way.x ) * bend );
			most = max( most, smoothstep( 0.25, 0.60, hash( n + 6U ) ) * ( 1.0 - smoothstep( 0.35, 1.25, d ) ) * ( 1.0 - 4.0 * t * t ) );
		}
	return most;
}
// How bright the bare paper is at a place (about 1): clouds in the pulp, a fine tooth, and the fibres, each lit on the side
// that faces the light from the upper right. The simulation works this out once for every piece of paper and keeps it.
float tone( vec2 q )
{
	float cloud = 0.6 * grid( vec2( q.x / 256.0, q.y / 170.0 ), 256 ) + 0.4 * grid( vec2( q.x / 64.0, q.y / 47.0 ), 1024 );
	float tooth = hash2( ivec2( int( floor( q.x ) ) & 65535, int( floor( q.y ) ) ) ), lie = strands( q );
	return 0.955 + 0.075 * cloud + 0.022 * ( tooth - 0.5 ) + 0.035 * lie + 0.09 * ( lie - strands( q + vec2( 1.1, 0.9 ) ) );
}

// ---------------------------------------------------------------- the page (the same text as in 05_electron_brush.sim.glsl)
// A column is one eighth of a 16:9 picture wide. Four characters stand in it, and a seal at its foot.
const float ROWS = 4.0;
float columnStep() { return floor( 0.2222 * sheet.y + 0.5 ); }
float boxSide() { return 0.166 * sheet.y; }
float rowCentre( float row ) { return sheet.y * ( 0.912 - 0.190 * ( row + 0.5 ) ); }
float firstColumn() { return sheet.x - columnStep() + 0.5 * boxSide(); }
float sealCentre() { return 0.105 * sheet.y; }
float sealHalf() { return 0.027 * sheet.y; }

// ---------------------------------------------------------------- the grammar (the same text as in 05_electron_brush.sim.glsl)
// No real script. A character is a radical (two or three strokes that a whole column shares, on top or on the left) and a
// body of three or four strokes of its own. Seventeen such parts, each drawn in a unit square: x to the right, y up.
// A part says only what each stroke is for (its role) and where it lies. Which kind of stroke fills the role is decided when
// the stroke begins, by the pitch that set it off: low sounds make bars and downstrokes, high sounds dots, hooks and flicks.
const int BAR = 0, SPINE = 1, LFALL = 2, RFALL = 3, DOT = 4, BASE = 5, CORNER = 6, WALL = 7, FLICK = 8, HOOK = 9, OBLIQUE = 10, TURN = 11, NONE = -1, MAYBE = 32;
// The parts. A part is at most four strokes; `at` is four times the number of the part plus the number of the stroke.
// (Written as a switch and not as a table: a constant table would be copied for every texel of the sheet.)
vec4 part( int at, out int role )
{
	switch( at )
	{
		//Radicals that sit on top.
		case 0: role = DOT; return vec4( 0.50, 0.86, 0.50, 0.86 );//A dot over a bar.
		case 1: role = BAR; return vec4( 0.03, 0.14, 0.97, 0.26 );
		case 4: role = LFALL; return vec4( 0.50, 1.00, 0.03, 0.04 );//A roof.
		case 5: role = RFALL; return vec4( 0.53, 0.92, 0.98, 0.02 );
		case 8: role = DOT; return vec4( 0.20, 0.62, 0.20, 0.62 );//Three ticks.
		case 9: role = DOT; return vec4( 0.50, 0.80, 0.50, 0.80 );
		case 10: role = LFALL; return vec4( 0.90, 0.96, 0.72, 0.08 );
		case 12: role = BAR; return vec4( 0.03, 0.42, 0.97, 0.54 );//A bar with two stubs.
		case 13: role = SPINE; return vec4( 0.31, 1.00, 0.31, 0.00 );
		case 14: role = SPINE; return vec4( 0.69, 1.00, 0.69, 0.00 );
		case 16: role = DOT; return vec4( 0.50, 1.00, 0.50, 1.00 );//A cap.
		case 17: role = DOT; return vec4( 0.07, 0.36, 0.07, 0.36 );
		case 18: role = CORNER; return vec4( 0.12, 0.52, 0.94, 0.00 );
		//Radicals that stand on the left.
		case 20: role = LFALL; return vec4( 0.95, 1.00, 0.02, 0.60 );//A falling stroke over a stem.
		case 21: role = SPINE; return vec4( 0.52, 0.74, 0.52, 0.00 );
		case 24: role = DOT; return vec4( 0.50, 0.90, 0.50, 0.90 );//Two dots and a flick.
		case 25: role = DOT; return vec4( 0.26, 0.58, 0.26, 0.58 );
		case 26: role = FLICK; return vec4( 0.06, 0.10, 0.96, 0.36 );
		case 28: role = BAR; return vec4( 0.00, 0.70, 1.00, 0.76 );//A crossed stem.
		case 29: role = SPINE; return vec4( 0.56, 1.00, 0.56, 0.02 );
		case 30: role = FLICK; return vec4( 0.00, 0.24, 1.00, 0.44 );
		case 32: role = WALL; return vec4( 0.14, 0.96, 0.14, 0.02 );//A flag.
		case 33: role = CORNER; return vec4( 0.14, 0.96, 0.98, 0.52 );
		case 34: role = BAR + MAYBE; return vec4( 0.14, 0.50, 0.92, 0.53 );
		//Bodies; each ends low on the right.
		case 36: role = BAR; return vec4( 0.10, 0.86, 0.90, 0.91 );//A ladder.
		case 37: role = BAR + MAYBE; return vec4( 0.22, 0.52, 0.78, 0.56 );
		case 38: role = SPINE; return vec4( 0.50, 0.88, 0.50, 0.10 );
		case 39: role = BASE; return vec4( 0.02, 0.07, 0.98, 0.11 );
		case 40: role = BAR; return vec4( 0.08, 0.74, 0.92, 0.80 );//Legs.
		case 41: role = SPINE; return vec4( 0.50, 1.00, 0.50, 0.36 );
		case 42: role = LFALL; return vec4( 0.48, 0.52, 0.04, 0.05 );
		case 43: role = RFALL; return vec4( 0.52, 0.50, 0.98, 0.03 );
		case 44: role = WALL; return vec4( 0.12, 0.93, 0.12, 0.08 );//A window.
		case 45: role = CORNER; return vec4( 0.12, 0.93, 0.88, 0.05 );
		case 46: role = BAR + MAYBE; return vec4( 0.14, 0.52, 0.84, 0.55 );
		case 47: role = BASE; return vec4( 0.12, 0.08, 0.88, 0.11 );
		case 48: role = TURN; return vec4( 0.10, 0.88, 0.84, 0.46 );//A sail.
		case 49: role = LFALL + MAYBE; return vec4( 0.42, 0.46, 0.10, 0.14 );
		case 50: role = DOT + MAYBE; return vec4( 0.60, 0.64, 0.60, 0.64 );
		case 51: role = RFALL; return vec4( 0.06, 0.38, 0.98, 0.04 );
		case 52: role = BAR; return vec4( 0.10, 0.80, 0.90, 0.86 );//A hook.
		case 53: role = BAR + MAYBE; return vec4( 0.18, 0.50, 0.72, 0.54 );
		case 54: role = DOT + MAYBE; return vec4( 0.84, 0.66, 0.84, 0.66 );
		case 55: role = HOOK; return vec4( 0.42, 0.98, 0.94, 0.08 );
		case 56: role = BAR; return vec4( 0.05, 0.62, 0.80, 0.71 );//A slant.
		case 57: role = LFALL; return vec4( 0.84, 0.46, 0.54, 0.14 );
		case 58: role = DOT; return vec4( 0.82, 0.92, 0.82, 0.92 );
		case 59: role = OBLIQUE; return vec4( 0.40, 0.98, 0.86, 0.06 );
		case 60: role = WALL; return vec4( 0.10, 0.94, 0.10, 0.04 );//A gate.
		case 61: role = BAR + MAYBE; return vec4( 0.34, 0.52, 0.74, 0.54 );
		case 62: role = DOT + MAYBE; return vec4( 0.56, 0.26, 0.56, 0.26 );
		case 63: role = CORNER; return vec4( 0.32, 0.90, 0.92, 0.04 );
		case 64: role = LFALL; return vec4( 0.42, 0.98, 0.06, 0.60 );//A fork.
		case 65: role = BAR; return vec4( 0.28, 0.74, 0.96, 0.80 );
		case 66: role = DOT + MAYBE; return vec4( 0.30, 0.34, 0.30, 0.34 );
		case 67: role = SPINE; return vec4( 0.62, 0.78, 0.62, 0.03 );
	}
	role = NONE;
	return vec4( 0.0 );
}

// The kinds of stroke the hand knows.
const int ACROSS = 0, DOWN = 1, NEEDLE = 2, FALL_LEFT = 3, FALL_RIGHT = 4, DAB = 5, DAB_LEFT = 6, DASH = 7, HOOKED = 8, CORNERED = 9, CORNER_HOOKED = 10, FLICKED = 11, SWEEP = 12, SLANT = 13, TURNED = 14;
// A stroke is at most three legs: a to b (which may bow), b to c, c to d.
struct Stroke { int kind; int legs; vec2 a, b, c, d; float bow; float weight; };

// Fill a role with a kind of stroke. A and C are the two places the part gives; light is the pitch, 0 low to 1 high.
Stroke shape( int role, vec2 A, vec2 C, float light, float h )
{
	Stroke s = Stroke( ACROSS, 1, A, C, C, C, 0.0, 1.0 );
	bool lite = light > 0.40 + 0.5 * h, heavy = light < 0.22;
	vec2 dab = vec2( -0.022, 0.032 ), dabTo = vec2( 0.036, -0.040 );
	if( role == BAR || role == BASE )
	{
		if( lite && role == BAR ) { vec2 m = mix( A, C, 0.3 + 0.4 * h ) + vec2( 0.0, 0.015 ); s.kind = DAB; s.a = m + dab; s.b = m + dabTo; s.weight = 1.1; }
		else { s.bow = 0.035; s.weight = role == BASE ? 1.1 : 1.0; }
	}
	else if( role == SPINE )
	{
		if( lite ) { s.kind = HOOKED; s.legs = 2; s.c = C + vec2( -0.115, 0.105 ); }
		else s.kind = h < 0.45 && A.y - C.y > 0.4 ? NEEDLE : DOWN;
	}
	else if( role == LFALL )
	{
		if( lite ) { vec2 m = mix( A, C, 0.3 ); s.kind = DAB_LEFT; s.a = m + vec2( 0.028, 0.034 ); s.b = m + vec2( -0.036, -0.036 ); s.weight = 1.1; }
		else { s.kind = FALL_LEFT; s.bow = 0.16; }
	}
	else if( role == RFALL )
	{
		if( lite ) { vec2 m = mix( A, C, 0.35 ); s.kind = DAB; s.a = m + dab; s.b = m + dabTo; s.weight = 1.1; }
		else { s.kind = FALL_RIGHT; s.legs = 2; s.bow = -0.07; s.b = mix( A, C, 0.84 ) + vec2( 0.0, -0.012 ); s.c = s.b + vec2( 0.2 * length( C - A ), -0.025 ); }
	}
	else if( role == DOT )
	{
		if( heavy ) { s.kind = DASH; s.a = A + vec2( -0.05, -0.005 ); s.b = A + vec2( 0.06, 0.008 ); }
		else { s.kind = DAB; s.a = A + dab; s.b = A + dabTo; s.weight = 1.15; }
	}
	else if( role == CORNER )
	{
		s.kind = CORNERED; s.legs = 2; s.bow = 0.03; s.b = vec2( C.x, A.y + 0.03 ); s.c = vec2( C.x - 0.02, C.y );
		if( lite ) { s.kind = CORNER_HOOKED; s.legs = 3; s.d = s.c + vec2( -0.10, 0.09 ); }
	}
	else if( role == WALL )
	{
		if( lite ) { s.kind = FALL_LEFT; s.bow = 0.08; s.b = C + vec2( -0.07, 0.0 ); }
		else s.kind = DOWN;
	}
	else if( role == FLICK ) s.kind = FLICKED;
	else if( role == HOOK ) { s.kind = SWEEP; s.legs = 3; s.b = vec2( A.x - 0.01, C.y ); s.c = vec2( C.x, C.y + 0.015 ); s.d = s.c + vec2( 0.012, 0.15 ); }
	else if( role == OBLIQUE ) { s.kind = SLANT; s.legs = 2; s.bow = -0.12; s.c = C + vec2( 0.035, 0.15 ); }
	else { s.kind = TURNED; s.legs = 2; s.bow = 0.03; s.b = vec2( C.x, A.y + 0.03 ); s.c = vec2( mix( A.x, C.x, 0.40 ), C.y ); }
	s.weight *= 1.12 - 0.30 * light;
	return s;
}

// From the box of a character to the paper, with a slight lean to the right, as in a quick hand.
vec2 put( vec2 b, vec2 centre, float side ) { return centre + side * vec2( b.x - 0.5 + 0.07 * ( b.y - 0.5 ), b.y - 0.5 ); }

// Stroke k of the character in this row of this column, in texels of the paper; count is how many strokes the character has.
Stroke plan( float column, float row, int k, float light, vec2 centre, float side, out int count )
{
	uint cs = uint( column ) * 7919U + 17U, hs = cs * 31U + uint( row ) * 104729U + 5U;
	bool top = hash( cs ) < 0.55;//The whole column carries the same radical: its characters are relatives.
	int radical = top ? int( 5.0 * hash( cs + 1U ) ) : 5 + int( 4.0 * hash( cs + 1U ) );
	int body = 9 + ( int( 8.0 * hash( cs + 2U ) ) + int( row ) * ( 1 + 2 * int( 3.0 * hash( cs + 3U ) ) ) ) % 8;
	float split = 0.04 * ( hash( hs + 1U ) - 0.5 );
	vec4 radicalBox = top ? vec4( 0.06, 0.715 + split, 0.94, 0.975 ) : vec4( 0.03, 0.06, 0.30 + split, 0.95 );
	vec4 bodyBox = top ? vec4( 0.07, 0.03, 0.93, 0.635 + split ) : vec4( 0.375 + split, 0.04, 0.97, 0.96 );
	int n = 0, role = BAR;
	vec4 g = vec4( 0.2, 0.5, 0.8, 0.5 ), region = bodyBox;
	uint js = hs;
	for( int i = 0; i < 8; ++i )
	{
		int r;
		vec4 lies = part( ( i < 4 ? radical : body ) * 4 + ( i & 3 ), r );
		if( r == NONE )
			continue;
		if( r >= MAYBE )
		{
			if( hash( hs + uint( i ) * 131U + 7U ) < 0.42 )
				continue;
			r -= MAYBE;
		}
		if( n == k )
		{
			role = r;
			g = lies;
			region = i < 4 ? radicalBox : bodyBox;
			js = hs + uint( i + 1 ) * 977U;
		}
		++n;
	}
	count = n;
	vec2 span = region.zw - region.xy;
	vec2 A = region.xy + g.xy * span + 0.03 * ( vec2( hash( js + 1U ), hash( js + 2U ) ) - 0.5 );
	vec2 C = region.xy + g.zw * span + 0.03 * ( vec2( hash( js + 3U ), hash( js + 4U ) ) - 0.5 );
	Stroke s = shape( role, A, C, light, hash( js + 11U ) );
	s.a = put( s.a, centre, side );
	s.b = put( s.b, centre, side );
	s.c = put( s.c, centre, side );
	s.d = put( s.d, centre, side );
	return s;
}

// The length of a stroke.
float reach( Stroke s )
{
	return length( s.b - s.a ) * ( 1.0 + 2.0 * s.bow * s.bow ) + ( s.legs > 1 ? length( s.c - s.b ) : 0.0 ) + ( s.legs > 2 ? length( s.d - s.c ) : 0.0 );
}
// The place at progress t (0 to 1) of a stroke; which leg that is, and how far along the leg.
vec2 trace( Stroke s, float t, out int leg, out float u )
{
	float l1 = length( s.b - s.a ) * ( 1.0 + 2.0 * s.bow * s.bow ), l2 = s.legs > 1 ? length( s.c - s.b ) : 0.0, l3 = s.legs > 2 ? length( s.d - s.c ) : 0.0;
	float x = clamp( t, 0.0, 1.0 ) * ( l1 + l2 + l3 );
	if( x <= l1 || s.legs == 1 )
	{
		leg = 0;
		u = clamp( x / max( l1, 1.0e-3 ), 0.0, 1.0 );
		vec2 chord = s.b - s.a, knee = 0.5 * ( s.a + s.b ) + 2.0 * s.bow * vec2( -chord.y, chord.x );
		return mix( mix( s.a, knee, u ), mix( knee, s.b, u ), u );
	}
	if( x <= l1 + l2 || s.legs == 2 )
	{
		leg = 1;
		u = clamp( ( x - l1 ) / max( l2, 1.0e-3 ), 0.0, 1.0 );
		return mix( s.b, s.c, u );
	}
	leg = 2;
	u = clamp( ( x - l1 - l2 ) / max( l3, 1.0e-3 ), 0.0, 1.0 );
	return mix( s.c, s.d, u );
}
// How hard the brush presses along a stroke of each kind (1 is the full weight of the hand).
float press( int kind, int leg, float u )
{
	float steady = 1.0 - 0.16 * sin( PI * u ), away = pow( max( 1.0 - u, 0.0 ), 1.25 ), bar = 0.90 - 0.20 * sin( PI * u ) + 0.25 * smoothstep( 0.8, 1.0, u );
	float falling = mix( 1.0, 0.03, pow( smoothstep( 0.05, 1.0, u ), 0.8 ) );
	if( kind == ACROSS ) return 1.0 - 0.26 * sin( PI * u );
	if( kind == DOWN ) return steady;
	if( kind == NEEDLE ) return 1.0 - 0.97 * smoothstep( 0.30, 1.0, u );
	if( kind == FALL_LEFT ) return falling;
	if( kind == FALL_RIGHT ) return leg == 0 ? mix( 0.30, 1.12, smoothstep( 0.0, 0.95, u ) ) : 1.12 * away;
	if( kind == DAB || kind == DAB_LEFT ) return mix( 0.55, 1.10, u );
	if( kind == DASH ) return 1.0;
	if( kind == HOOKED ) return leg == 0 ? steady : 0.9 * away;
	if( kind == CORNERED ) return leg == 0 ? bar : steady;
	if( kind == CORNER_HOOKED ) return leg == 0 ? bar : leg == 1 ? steady : 0.9 * away;
	if( kind == FLICKED ) return 0.03 + 0.95 * away;
	if( kind == SWEEP ) return leg == 0 ? 0.85 : leg == 1 ? 0.95 : 0.9 * away;
	if( kind == SLANT ) return leg == 0 ? 0.60 + 0.45 * sin( PI * min( u, 0.8 ) / 1.6 ) : 0.95 * away;
	return leg == 0 ? bar : falling;
}

// The half width of the trace for a pressure, in texels: a hair at nothing, a broad stroke at the full weight of the hand.
float halfWidth( float pressure ) { return 0.5 * sheet.y * ( 0.0030 + 0.0190 * pow( max( pressure, 0.0 ), 1.25 ) ); }

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heard( int age, int row ) { return texelFetch( Sound, ivec2( ( head() - age + 128 ) % 64, row ), 0 ).r; }
// How loud it was so many frames ago. Ten rows are enough to tell.
float loudness( int age )
{
	float top = 0.0, sum = 0.0;
	for( int r = 4; r < 32; r += 3 )
	{
		float v = heard( age, r );
		top = max( top, v );
		sum += v;
	}
	return clamp( 0.55 * top + 0.16 * sum, 0.0, 1.0 );
}

// ---------------------------------------------------------------- light
// Fresh ink is light: almost white at the tip, phosphor green behind it for a second, then amber, then for some seconds a
// brown ember, then matt black. fresh is 1 where the brush is, and falls by a quarter every two thirds of a second.
vec3 ember( float fresh )
{
	float hot = smoothstep( 0.52, 0.95, fresh ), warm = smoothstep( 0.10, 0.50, fresh ) * ( 1.0 - smoothstep( 0.50, 0.80, fresh ) ), dull = smoothstep( 0.015, 0.16, fresh ) * ( 1.0 - smoothstep( 0.16, 0.42, fresh ) );
	return 1.05 * vec3( 0.16, 1.00, 0.34 ) * hot * hot + 0.46 * vec3( 1.00, 0.50, 0.07 ) * warm + 0.13 * vec3( 1.00, 0.30, 0.06 ) * dull + 0.55 * vec3( 0.80, 1.00, 0.86 ) * smoothstep( 0.92, 1.0, fresh );
}
// The shadow of a rod that is thin and sharp at a and broad and soft at b; x, a, b and the sizes in the same unit.
float rod( vec2 x, vec2 a, vec2 b, float thinA, float thinB, float softA, float softB )
{
	vec2 d = b - a;
	float h = clamp( dot( x - a, d ) / max( dot( d, d ), 1.0e-6 ), 0.0, 1.0 ), r = mix( thinA, thinB, h ), soft = mix( softA, softB, h );
	return 1.0 - smoothstep( r - soft, r + soft, length( x - a - d * h ) );
}
// A piece of a trace from a to b, as wide as ra at a and rb at b: how much of this texel it covers.
float piece( vec2 x, vec2 a, vec2 b, float ra, float rb )
{
	vec2 d = b - a;
	float h = clamp( dot( x - a, d ) / max( dot( d, d ), 1.0e-6 ), 0.0, 1.0 );
	return clamp( mix( ra, rb, h ) - length( x - a - d * h ) + 0.5, 0.0, 1.0 ) * step( 0.01, max( ra, rb ) );
}

// ---------------------------------------------------------------- without the simulation pass
// Nothing is remembered then. A clock stands in for the ears: a stroke every 1.4 seconds, drawn in one. What is shown is the
// part of it that the hand has made in the last second, and it fades as it ages. Its width is the loudness at that moment.
const float SLOT = 1.4, DRAWN = 0.72;
Stroke slotStroke( float slot, out vec2 centre )
{
	float character = floor( slot / 6.0 ), row = mod( character, ROWS ), column = floor( character / ROWS ), side = boxSide();
	int count;
	centre = vec2( floor( 0.30 * sheet.x ) + 0.5, rowCentre( row ) );
	plan( column, row, 0, 0.3, centre, side, count );
	return plan( column, row, int( mod( slot, 6.0 ) ) % count, hash( uint( slot ) * 2654435761U + 5U ), centre, side, count );
}
void alone( vec2 x, out float ink, out float heat, out vec2 tip, out vec2 top, out float lift )
{
	float slot = floor( Time / SLOT ), side = boxSide(), u;
	int leg;
	vec2 centre, before, after;
	Stroke now = slotStroke( slot, centre ), last = slotStroke( slot - 1.0, before ), next = slotStroke( slot + 1.0, after );
	float f = Time / SLOT - slot, z = smoothstep( DRAWN, 1.0, f );
	tip = mix( trace( now, smoothstep( 0.0, 1.0, min( f / DRAWN, 1.0 ) ), leg, u ), next.a, z );
	lift = min( 6.0 * z * ( 1.0 - z ), 1.0 );
	top = mix( centre, tip, 0.4 );
	ink = 0.0;
	heat = 0.0;
	if( max( abs( x.x - centre.x ), min( abs( x.y - centre.y ), abs( x.y - before.y ) ) ) > 0.8 * side )
		return;
	vec2 was = vec2( 0.0 );
	float wasSlot = -1.0, wasWide = 0.0, wasDone = 0.0;
	for( int i = 0; i <= 30; ++i )
	{
		float age = float( i ) / 30.0, t = Time - age, s = floor( t / SLOT ), g = t / SLOT - s;
		Stroke of = s == slot ? now : last;
		vec2 here = trace( of, smoothstep( 0.0, 1.0, min( g / DRAWN, 1.0 ) ), leg, u );
		float wide = halfWidth( press( of.kind, leg, u ) * of.weight * max( loudness( 2 * i ), 0.06 ) );
		wide = i > 0 && s == wasSlot ? mix( wasWide, wide, 0.4 ) : wide;//The ears hear in steps; the hand does not move in steps.
		if( s == wasSlot && wasDone < DRAWN )
		{
			float cover = piece( x, here, was, wide, wasWide );
			ink = max( ink, 1.9 * cover * smoothstep( 1.0, 0.5, age ) );
			heat = max( heat, cover * pow( 0.9925, 60.0 * age ) );
		}
		was = here;
		wasSlot = s;
		wasWide = wide;
		wasDone = g;
	}
}

void main()
{
	bool live = textureSize( State, 0 ).x > 8;
	sheet = live ? vec2( textureSize( State, 0 ) ) : Size;
	float unit = sheet.y, pixel = sheet.y / Size.y;//One pixel of the picture, in texels of the paper.
	vec2 x = uv * sheet;

	// ---- what lies on the paper here, and where the hand is
	float ink = 0.0, heat = 0.0, seal = 0.0, lift = 1.0, offset = 0.0, gain = 0.0, weave;
	vec2 tip, top;
	vec3 halo = vec3( 0.0 );
	if( live )
	{
		vec4 paper = texture( State, uv ), hand = texelFetch( State, ivec2( 6, 0 ), 0 );
		ink = paper.r;
		weave = paper.g;
		heat = paper.b;
		seal = paper.a;
		tip = texelFetch( State, ivec2( 5, 0 ), 0 ).xy;
		top = hand.xy;
		lift = hand.z;
		offset = texelFetch( State, ivec2( 13, 0 ), 0 ).y;
		gain = texelFetch( State, ivec2( 14, 0 ), 0 ).x;
		float near = distance( x, tip ) / unit;
		if( near < 0.26 )
		{
			//The paper is one step behind the hand: the last two pieces of the trace are drawn here, so that the line reaches the tip.
			vec4 t01 = texelFetch( State, ivec2( 0, 0 ), 0 ), t23 = texelFetch( State, ivec2( 1, 0 ), 0 ), wide = texelFetch( State, ivec2( 2, 0 ), 0 );
			vec4 inked = texelFetch( State, ivec2( 20, 0 ), 0 );
			float cover = max( inked.y * piece( x, t01.zw, t23.xy, wide.y, wide.z ), inked.z * piece( x, t23.xy, t23.zw, wide.z, wide.w ) );
			ink = max( ink, cover * texelFetch( State, ivec2( 4, 0 ), 0 ).y );
			heat = max( heat, cover );
			//The glow of the fresh trace spills a little onto the paper around it.
			float fade = smoothstep( 0.26, 0.18, near );
			for( int i = 0; i < 12; ++i )
			{
				float turn = 2.0 * PI * ( float( i ) + 0.5 * float( i & 1 ) ) / 12.0, far = ( ( i & 1 ) == 0 ? 0.0052 : 0.0125 ) * unit;
				vec4 s = texture( State, uv + far * vec2( cos( turn ), sin( turn ) ) / sheet );
				halo += fade * ember( s.b ) * ( 1.0 - exp( -3.0 * s.r ) ) / 12.0;
			}
		}
	}
	else
	{
		alone( x, ink, heat, tip, top, lift );
		weave = tone( x * 1080.0 / unit );
	}

	// ---- the paper: warm, a little uneven, lit from the upper right
	vec3 page = vec3( 0.665, 0.615, 0.515 ) * weave * ( 1.0 + 0.09 * dot( uv - 0.5, vec2( 0.75, 0.66 ) ) );

	// ---- the shadow of the brush, and of the hand that holds it: the hand itself is never seen
	vec2 fall = vec2( -0.78, -0.62 );
	vec2 foot = tip + fall * unit * ( 0.003 + 0.030 * lift ), grip = top + fall * unit * ( 0.20 + 0.03 * lift );
	float shade = 0.34 * rod( x, foot, grip, 0.0015 * unit, 0.0085 * unit, 0.0015 * unit + 0.006 * unit * lift, 0.016 * unit );
	shade = max( shade, 0.17 * rod( x, grip + fall * 0.02 * unit, grip + unit * vec2( 0.50, -0.78 ), 0.045 * unit, 0.075 * unit, 0.045 * unit, 0.075 * unit ) );
	page *= 1.0 - shade;

	// ---- ink, seal, light
	vec3 c = page * exp( -ink * vec3( 2.25, 2.40, 2.60 ) ) + vec3( 0.010, 0.010, 0.011 ) * ( 1.0 - exp( -2.4 * ink ) );
	c = mix( c, vec3( 0.72, 0.060, 0.030 ) * ( 2.0 * weave - 1.0 ) * ( 1.0 - shade ), 0.96 * seal );
	c += ember( heat ) * ( 1.0 - exp( -3.0 * ink ) ) + 0.55 * halo;
	//The tip itself: a small hard light where it touches, a faint one while it hovers.
	float near = distance( x, tip ) / unit, touch = 1.0 - lift;
	c += vec3( 0.45, 1.00, 0.55 ) * ( ( 0.10 + 0.26 * touch * ( 0.5 + 0.5 * gain ) ) * exp( -near * near / ( 0.012 * 0.012 ) ) + ( 0.42 + 0.3 * touch ) * exp( -near * near / ( 0.0036 * 0.0036 ) ) );

	// ---- the edges of the sheet, on a dark mount
	if( x.y < 0.07 * unit || x.y > 0.93 * unit )
	{
		vec2 q = vec2( x.x - offset, x.y ) * 1080.0 / unit;
		float ragged = 0.0035 * unit * ( grid( vec2( q.x / 16.0, 3.5 ), 4096 ) + 0.5 * grid( vec2( q.x / 4.0, 9.5 ), 16384 ) - 0.75 );
		float low = 0.036 * unit + ragged, high = 0.964 * unit + 0.8 * ragged;
		float inside = clamp( ( x.y - low ) / pixel + 0.5, 0.0, 1.0 ) * clamp( ( high - x.y ) / pixel + 0.5, 0.0, 1.0 );
		c *= 1.0 - 0.16 * exp( -max( x.y - low, 0.0 ) / ( 0.006 * unit ) ) - 0.05 * exp( -max( high - x.y, 0.0 ) / ( 0.004 * unit ) );
		vec3 mount = vec3( 0.050, 0.044, 0.040 ) * ( 1.0 - 0.75 * exp( -max( low - x.y, 0.0 ) / ( 0.012 * unit ) ) ) * ( 0.9 + 0.2 * hash2( ivec2( floor( q ) ) & 65535 ) );
		c = mix( mount, c, inside );
	}

	// ---- the lens, and out
	vec2 v = ( uv - 0.5 ) * vec2( 1.0, 0.8 );
	c *= 1.0 - 0.20 * smoothstep( 0.25, 0.80, length( v ) );
	c = mix( c, 0.82 + 0.18 * ( 1.0 - exp( -( c - 0.82 ) / 0.18 ) ), step( 0.82, c ) );
	color = vec4( pow( clamp( c, 0.0, 1.0 ), vec3( 1.0 / 2.2 ) ) + ( hash2( ivec2( gl_FragCoord.xy ) ) - 0.5 ) / 255.0, 1.0 );
}
