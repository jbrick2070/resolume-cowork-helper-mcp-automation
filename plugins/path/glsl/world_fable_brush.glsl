#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
// @sim full f32 linear clamp x1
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
vec2 sheet;//The size of the paper in its own texels.

// ---------------------------------------------------------------- chance (the same text as in 05_electron_brush.glsl)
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

// ---------------------------------------------------------------- the paper (the same text as in 05_electron_brush.glsl)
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

// ---------------------------------------------------------------- the page (the same text as in 05_electron_brush.glsl)
// A column is one eighth of a 16:9 picture wide. Four characters stand in it, and a seal at its foot.
const float ROWS = 4.0;
float columnStep() { return floor( 0.2222 * sheet.y + 0.5 ); }
float boxSide() { return 0.166 * sheet.y; }
float rowCentre( float row ) { return sheet.y * ( 0.912 - 0.190 * ( row + 0.5 ) ); }
float firstColumn() { return sheet.x - columnStep() + 0.5 * boxSide(); }
float sealCentre() { return 0.105 * sheet.y; }
float sealHalf() { return 0.027 * sheet.y; }
// The scroll does not begin empty: up to three columns from an earlier evening already stand at its right end.
float earlierColumns() { return clamp( floor( ( firstColumn() - 0.3 * sheet.x ) / columnStep() ), 0.0, 3.0 ); }

// ---------------------------------------------------------------- the grammar (the same text as in 05_electron_brush.glsl)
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
// A stroke that ends pressed comes to a stop; the others leave the paper in flight.
bool stops( int kind ) { return kind == ACROSS || kind == DOWN || kind == DASH || kind == CORNERED || kind == DAB || kind == DAB_LEFT; }
// How fast the hand wants to go at each place: slowly in, slowly round a corner, to a halt where it presses, away where it flicks.
float pace( int kind, int legs, int leg, float u )
{
	float p = mix( leg == 0 ? 0.45 : 0.40, 1.0, smoothstep( 0.0, 0.28, u ) );
	if( leg < legs - 1 ) return p * mix( 1.0, 0.40, smoothstep( 0.75, 1.0, u ) );
	return p * ( stops( kind ) ? mix( 1.0, 0.40, smoothstep( 0.70, 1.0, u ) ) : mix( 1.0, 1.8, smoothstep( 0.35, 1.0, u ) ) );
}

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heard( int age, int row ) { return texelFetch( Sound, ivec2( ( head() - age + 128 ) % 64, row ), 0 ).r; }

// ---------------------------------------------------------------- the registers
const int REGISTERS = 22;
vec4 reg[ REGISTERS ];
//The trail: the last four places of the brush, how wide it was at each, and whether each move was made on the paper.
#define Q0 reg[ 0 ].xy
#define Q1 reg[ 0 ].zw
#define Q2 reg[ 1 ].xy
#define Q3 reg[ 1 ].zw
#define HW0 reg[ 2 ].x
#define HW1 reg[ 2 ].y
#define HW2 reg[ 2 ].z
#define HW3 reg[ 2 ].w
#define BOUNDS reg[ 3 ]
#define DRY reg[ 4 ].x
#define DENSE reg[ 4 ].y
#define RUN1 reg[ 4 ].z
#define FRESH reg[ 4 ].w
#define INK1 reg[ 20 ].x
#define INK2 reg[ 20 ].y
#define INK3 reg[ 20 ].z
#define SEED reg[ 20 ].w
#define RUN2 reg[ 19 ].z
#define RUN3 reg[ 19 ].w
//The hand.
#define POS reg[ 5 ].xy
#define VEL reg[ 5 ].zw
#define TOP reg[ 6 ].xy
#define LIFT reg[ 6 ].z
#define HEADING reg[ 6 ].w
#define TARGET reg[ 7 ].xy
#define PROGRESS reg[ 7 ].z
#define PHASE reg[ 7 ].w
#define TIMER reg[ 17 ].x
#define EXTRA reg[ 17 ].y
#define FORCE reg[ 17 ].z
#define PRESSURE reg[ 17 ].w
#define LOAD reg[ 18 ].x
#define HOVER reg[ 18 ].zw
//The stroke it is making.
#define PA reg[ 8 ].xy
#define PB reg[ 8 ].zw
#define PC reg[ 9 ].xy
#define PD reg[ 9 ].zw
#define KIND reg[ 10 ].x
#define BOW reg[ 10 ].y
#define LEGS reg[ 10 ].z
#define WEIGHT reg[ 10 ].w
#define ENTRY reg[ 21 ].xy
#define MOOD reg[ 21 ].z
#define RUSH reg[ 16 ].z
#define WHISPER reg[ 16 ].w
//The page.
#define ROW reg[ 11 ].x
#define STROKE reg[ 11 ].y
#define COLUMN reg[ 11 ].z
#define FRAMES reg[ 11 ].w
#define COUNT reg[ 18 ].y
#define COLX reg[ 12 ].x
#define DEBT reg[ 12 ].y
#define ROLLING reg[ 12 ].z
#define ROLLED reg[ 12 ].w
#define SHIFT reg[ 13 ].x
#define OFFSET reg[ 13 ].y
#define SEALING reg[ 13 ].z
#define SEALX reg[ 13 ].w
#define SEALSEED reg[ 19 ].x
#define TAILY reg[ 19 ].y
//The ears.
#define GAIN reg[ 14 ].x
#define LOUD reg[ 14 ].y
#define URGE reg[ 14 ].z
#define QUIET reg[ 14 ].w
#define NOVEL reg[ 15 ].x
#define NOVELROW reg[ 15 ].y
#define SINCE reg[ 15 ].z
#define PENDING reg[ 15 ].w
#define PITCH reg[ 16 ].x
#define SLOPE reg[ 16 ].y

const int HOVERING = 0, TRAVELLING = 1, WRITING = 2, EXTENDING = 3, AFTER = 4;

// The half width of the trace for a pressure, in texels: a hair at nothing, a broad stroke at the full weight of the hand.
float halfWidth( float pressure ) { return 0.5 * sheet.y * ( 0.0030 + 0.0190 * pow( max( pressure, 0.0 ), 1.25 ) ); }

void advance()
{
	float unit = sheet.y, side = boxSide(), stride = columnStep();
	int count;

	// ---- the first frame: an empty sheet, a full brush, the hand on its way to the first stroke
	if( FRAMES < 0.5 )
	{
		for( int i = 0; i < REGISTERS; ++i )
			reg[ i ] = vec4( 0.0 );
		COLUMN = earlierColumns();
		COLX = firstColumn() - COLUMN * stride;
		Stroke first = plan( COLUMN, 0.0, 0, 0.3, vec2( COLX, rowCentre( 0.0 ) ), side, count );
		COUNT = float( count );
		HOVER = first.a + side * vec2( -0.02, 0.025 );
		POS = HOVER + vec2( 0.30, 0.12 ) * side;
		Q0 = POS;
		Q1 = POS;
		Q2 = POS;
		Q3 = POS;
		TOP = POS;
		TARGET = HOVER;
		LIFT = 1.0;
		LOAD = 1.0;
		SEALING = 99.0;
		TAILY = 1.0e9;
		SINCE = 99.0;
		PITCH = 10.0;
	}
	FRAMES = FRAMES > 4.0e6 ? 1.0 : FRAMES + 1.0;

	// ---- the paper has just moved on by whole texels: everything that lies on it moves with it
	float moved = SHIFT;
	Q0.x += moved;
	Q1.x += moved;
	Q2.x += moved;
	Q3.x += moved;
	BOUNDS.xz += moved;
	POS.x += moved;
	TOP.x += moved;
	TARGET.x += moved;
	HOVER.x += moved;
	PA.x += moved;
	PB.x += moved;
	PC.x += moved;
	PD.x += moved;
	COLX += moved;
	SEALX += moved;
	OFFSET = mod( OFFSET + moved, floor( 65536.0 * unit / 1080.0 + 0.5 ) );
	//How far it moves next: gently up to one texel a frame (at 1080 lines), gently down again, always by whole texels.
	float fastest = max( unit / 1080.0, 0.2 ), wish = min( fastest, sqrt( 0.04 * fastest * DEBT ) );
	ROLLING += clamp( wish - ROLLING, -0.02 * fastest, 0.02 * fastest );
	ROLLED += ROLLING;
	SHIFT = min( floor( ROLLED ), DEBT );
	ROLLED -= SHIFT;
	DEBT -= SHIFT;
	if( DEBT < 0.5 )
	{
		ROLLING = 0.0;
		ROLLED = 0.0;
	}

	// ---- the ears
	float mean = 0.0, peak = 0.0, novel = 0.0, novelRow = 0.0, nowSum = 0.0, nowRow = 0.0, thenSum = 0.0, thenRow = 0.0;
	for( int r = 3; r < 32; ++r )
	{
		float a = heard( 0, r ), b = heard( 1, r ), up = max( a - b, 0.0 ), n = up * up / max( a, 0.001 );//A row that was already sounding counts little.
		mean += a / 29.0;
		peak = max( peak, a );
		novel += n;
		novelRow += n * float( r );
		float lately = a + heard( 3, r ) + heard( 6, r ), earlier = heard( 36, r ) + heard( 44, r ) + heard( 52, r );
		nowSum += lately * lately;
		nowRow += lately * lately * float( r );
		thenSum += earlier * earlier;
		thenRow += earlier * earlier * float( r );
	}
	float level = clamp( 0.55 * peak + 1.6 * mean, 0.0, 1.0 );
	GAIN += ( level - GAIN ) * ( level > GAIN ? 0.5 : 0.10 );//Loudness as the hand feels it now.
	FORCE = max( FORCE * 0.975, GAIN );//The weight it has taken up: a struck note lets go of the hand slowly.
	LOUD += ( level - LOUD ) * ( level > LOUD ? 0.06 : 0.02 );//And over the last second: is anything sounding at all?
	QUIET = level < 0.06 ? min( QUIET + 1.0 / 60.0, 1.0e4 ) : 0.0;
	NOVEL = 0.5 * NOVEL + novel;
	NOVELROW = 0.5 * NOVELROW + novelRow;
	SINCE = min( SINCE + 1.0, 1000.0 );
	bool onset = NOVEL > 0.8 && SINCE > 5.0;
	if( onset )
	{
		SINCE = 0.0;
		PENDING = 1.0;
		PITCH = NOVELROW / NOVEL;
		URGE = min( URGE + 0.22, 1.0 );//Many onsets make a hurried hand.
	}
	else if( nowSum > 0.02 )
		PITCH += ( nowRow / nowSum - PITCH ) * 0.06;
	URGE *= 0.988;
	//The contour of the last second: where the weight of the sound lies now against where it lay three quarters of a second ago.
	float lean = nowSum > 0.02 && thenSum > 0.02 ? clamp( ( nowRow / nowSum - thenRow / thenSum ) / 4.0, -1.0, 1.0 ) : 0.0;
	SLOPE += ( lean - SLOPE ) * 0.15;

	// ---- the hand
	int phase = int( PHASE + 0.5 );
	float timer = TIMER + 1.0;
	Stroke now = Stroke( int( KIND + 0.5 ), int( LEGS + 0.5 ), PA, PB, PC, PD, BOW, WEIGHT );
	vec2 pos = POS, vel = VEL, before = TARGET;
	bool down = false, follow = false;
	float want = 0.0, spring = 0.05, drag = 0.28, height = 1.0;
	float breath = wander( FRAMES / 230.0, 3U );
	float strength = WHISPER > 0.5 ? max( GAIN, MOOD > 0.0 ? MOOD : 0.03 + 0.09 * breath ) : max( mix( FORCE, GAIN, 0.4 ), 0.05 );

	//After a stroke: which stroke is next, of which character, in which column.
	if( phase == AFTER )
	{
		STROKE += 1.0;
		if( STROKE + 0.5 > COUNT )
		{
			//The character is done. A tail that ran far down takes the place of the next one.
			float foot = rowCentre( ROW ) - 0.5 * side;
			ROW += TAILY < foot - 0.3 * side ? 2.0 : 1.0;
			STROKE = 0.0;
			TAILY = 1.0e9;
			//Alone, the hand is not always the same: most characters are hairlines, now and then one is written with some weight.
			float whim = hash( uint( COLUMN ) * 613U + uint( ROW ) * 29U + 11U );
			MOOD = whim < 0.3 ? 0.20 + 0.8 * whim : 0.0;
			bool dip = LOAD < 0.30 + 0.45 * hash( uint( COLUMN ) * 131U + uint( ROW ) * 17U + 3U );
			if( ROW > ROWS - 0.5 )
			{
				//The column is done: the seal comes down at its foot, and the next column begins to the left of it.
				SEALX = COLX;
				SEALING = 0.0;
				SEALSEED = COLUMN;
				COLUMN = COLUMN > 1.0e6 ? 0.0 : COLUMN + 1.0;
				ROW = 0.0;
				COLX -= stride;
				if( COLX + DEBT < 0.24 * sheet.x )
					DEBT += stride;//The sheet is full: the scroll moves on by one column.
				dip = true;
			}
			if( dip )
				LOAD = 1.0;//Now and then the brush is dipped again.
		}
		Stroke next = plan( COLUMN, ROW, int( STROKE + 0.5 ), 0.3, vec2( COLX, rowCentre( ROW ) ), side, count );
		COUNT = float( count );
		HOVER = next.a + side * vec2( -0.02, 0.025 );
		SEED = fract( SEED + 0.61803 );
		phase = HOVERING;
		timer = 0.0;
	}
	//Hovering over the place where the next stroke begins, until something sets it off.
	if( phase == HOVERING )
	{
		TARGET = HOVER + 0.03 * side * ( vec2( wander( FRAMES / 97.0, 1U ), wander( FRAMES / 71.0, 2U ) ) - 0.5 );
		uint here = uint( COLUMN ) * 31U + uint( ROW ) * 7U + uint( STROKE );
		bool sounding = LOUD > 0.20 && timer > 60.0 * mix( 0.30, 0.05, URGE );//Sound that goes on keeps the hand writing.
		bool alone = QUIET > 1.5 && timer > 45.0 + 80.0 * hash( here * 2654435761U + 1U ) + ( hash( here * 747796405U + 3U ) > 0.82 ? 260.0 : 0.0 );//In silence it writes for itself, slowly, and sometimes it waits.
		if( PENDING > 0.5 || sounding || alone )
		{
			WHISPER = PENDING > 0.5 || sounding ? 0.0 : 1.0;
			float light = WHISPER > 0.5 ? 0.55 * hash( here * 40503U + 9U ) : clamp( ( PITCH - 5.0 ) / 15.0, 0.0, 1.0 );
			now = plan( COLUMN, ROW, int( STROKE + 0.5 ), light, vec2( COLX, rowCentre( ROW ) ), side, count );
			now.bow += 0.20 * SLOPE + ( WHISPER > 0.5 ? 0.16 * ( hash( here * 9781U + 5U ) - 0.5 ) : 0.0 );//A rising line bends the stroke to the left of its way, a falling line to the right; alone, the hand bends it as it likes.
			//The brush comes down a little above and to the left of the stroke and is drawn into it: that makes the head.
			bool pointed = now.kind == DAB || now.kind == DAB_LEFT || now.kind == DASH;
			strength = WHISPER > 0.5 ? max( MOOD, 0.08 ) : max( mix( FORCE, GAIN, 0.4 ), 0.05 );
			ENTRY = pointed ? vec2( 0.0 ) : halfWidth( press( now.kind, 0, 0.0 ) * now.weight * strength ) * vec2( -0.60, 0.70 );
			PROGRESS = 0.0;
			PENDING = 0.0;
			RUSH = 0.0;
			EXTRA = 0.0;
			phase = distance( pos, now.a + ENTRY ) > 0.05 * side ? TRAVELLING : WRITING;
			timer = 0.0;
			if( phase == WRITING )
				RUN3 = 0.0;
		}
	}
	//On the way to the start of the stroke. A hurried hand does not quite leave the paper between the strokes of a character.
	if( phase == TRAVELLING )
	{
		TARGET = now.a + ENTRY;
		spring = 0.42;
		drag = 0.80;
		height = 0.4;
		if( URGE > 0.7 && WHISPER < 0.5 && STROKE > 0.5 && distance( POS, TARGET ) < 0.5 * side && hash( uint( COLUMN ) * 977U + uint( ROW ) * 131U + uint( STROKE ) * 17U ) < 0.6 )
		{
			down = true;
			want = 0.02;
			height = 0.0;
			PRESSURE = min( PRESSURE, 0.05 );
		}
		if( distance( pos, TARGET ) < 0.045 * side || timer > 14.0 )
		{
			phase = WRITING;
			timer = 0.0;
			RUN3 = 0.0;
		}
	}
	//Writing: the grammar leads, the hand follows with its own weight.
	if( phase == WRITING )
	{
		if( onset && timer > 2.0 )
		{
			RUSH = 1.0;//A new sound while the old stroke is not finished: hurry.
			WHISPER = 0.0;
		}
		int leg;
		float u, whole = max( reach( now ), 1.0 );
		float boxes = WHISPER > 0.5 ? 0.38 + 0.22 * breath : ( 1.5 + 1.7 * URGE ) * ( RUSH > 0.5 ? 1.4 : 1.0 );//Box sides a second.
		trace( now, PROGRESS, leg, u );
		PROGRESS = min( PROGRESS + boxes * side / 60.0 / whole * pace( now.kind, now.legs, leg, u ), 1.0 );
		TARGET = trace( now, PROGRESS, leg, u ) + ENTRY * ( 1.0 - smoothstep( 0.0, 1.0, PROGRESS * whole / ( 2.2 * length( ENTRY ) + 1.0 ) ) );
		want = press( now.kind, leg, u ) * now.weight * strength * smoothstep( -0.3, 1.0, PROGRESS * whole / ( 1.8 * length( ENTRY ) + 1.0 ) );
		down = true;
		follow = timer > 1.5;
		spring = 0.26;
		drag = stops( now.kind ) ? mix( 0.46, 0.72, smoothstep( 0.8, 1.0, PROGRESS ) ) : 0.46;
		height = 0.0;
		if( PROGRESS >= 1.0 )
		{
			EXTRA += 1.0;
			vec2 last = now.legs > 2 ? now.d - now.c : now.legs > 1 ? now.c - now.b : now.b - now.a;
			if( !stops( now.kind ) )
			{
				//A stroke that ends in flight: the hand runs on while the brush leaves the paper.
				TARGET += min( EXTRA, 3.0 ) * 0.8 * boxes * side / 60.0 * normalize( last + vec2( 1.0e-4, 0.0 ) );
				want = 0.0;
			}
			if( stops( now.kind ) ? distance( pos, TARGET ) < 0.012 * side || EXTRA > 8.0 : PRESSURE < 0.08 || EXTRA > 3.0 )
			{
				//A sound that is still held when the last stroke of a character is done draws that stroke on.
				bool held = STROKE + 1.5 > COUNT && stops( now.kind ) && now.kind != DAB && now.kind != DAB_LEFT && now.kind != DASH && LOAD > 0.08 && ( WHISPER > 0.5 ? hash( uint( COLUMN ) * 167U + uint( ROW ) * 53U + 7U ) < 0.45 : PENDING < 0.5 && GAIN > 0.25 );//Alone, it sometimes sweeps the last stroke on of its own accord.
				phase = held ? EXTENDING : AFTER;
				HEADING = atan( last.y, last.x + 1.0e-4 );
				EXTRA = 0.0;
				timer = 0.0;
			}
		}
	}
	//Drawing a held sound on: slowly, bending with the pitch, and falling down the column in the end.
	else if( phase == EXTENDING )
	{
		float turn = mod( -0.5 * PI - HEADING + PI, 2.0 * PI ) - PI, limit = ( WHISPER > 0.5 ? 0.85 : 1.15 ) * side, run = ( WHISPER > 0.5 ? 0.4 : 0.7 ) * side / 60.0;
		HEADING += ( 2.2 * SLOPE + 3.2 * clamp( turn, -1.0, 1.0 ) ) / 60.0;
		TARGET += run * vec2( cos( HEADING ), sin( HEADING ) );
		EXTRA += run;
		want = 0.85 * now.weight * strength * ( 1.0 - smoothstep( 0.6, 1.0, EXTRA / limit ) );
		down = true;
		follow = true;
		spring = 0.14;
		drag = 0.42;
		height = 0.0;
		TAILY = min( TAILY, TARGET.y );
		if( PENDING > 0.5 || ( WHISPER < 0.5 && GAIN < 0.14 ) || EXTRA > limit || LOAD < 0.04 || TARGET.y < 0.17 * unit || abs( TARGET.x - COLX ) > 0.55 * stride )
		{
			phase = AFTER;
			timer = 0.0;
		}
	}

	//The hand has mass: a spring pulls it to where the grammar points, and it overshoots, hooks and settles by itself.
	vel += spring * ( TARGET - pos ) + drag * ( ( follow ? 0.8 : 0.0 ) * ( TARGET - before ) - vel );
	pos = clamp( pos + vel, vec2( 2.0 ), sheet - 2.0 );

	//Pressure follows what the stroke asks for, and the width follows the pressure.
	float gone = distance( pos, Q3 ), hurry = smoothstep( 0.006, 0.016, distance( pos, POS ) / unit );
	PRESSURE = down ? PRESSURE + ( want - PRESSURE ) * ( want > PRESSURE ? 0.38 : 0.42 ) : 0.0;
	float girth = down ? halfWidth( PRESSURE ) * ( 0.94 + 0.12 * wander( RUN3 / ( 0.03 * unit ), 7U ) ) : 0.0;

	//The trail. The piece between its middle two places is laid on the paper in the next frame; the pieces before and
	//after it are needed to decide which piece inks which texel, so that each texel is inked once.
	FRESH = 0.0;
	if( gone >= 0.35 || ( !down && ( INK2 > 0.5 || INK3 > 0.5 ) ) )
	{
		Q0 = Q1;
		Q1 = Q2;
		Q2 = Q3;
		Q3 = pos;
		HW0 = HW1;
		HW1 = HW2;
		HW2 = HW3;
		HW3 = girth;
		INK1 = INK2;
		INK2 = INK3;
		INK3 = down ? 1.0 : 0.0;
		RUN1 = RUN2;
		RUN2 = RUN3;
		RUN3 += gone;
		FRESH = INK2;
		float margin = max( HW1, HW2 ) + 2.0;
		BOUNDS = vec4( min( Q1, Q2 ) - margin, max( Q1, Q2 ) + margin );
		//The ink runs out with every stroke.
		LOAD = max( LOAD - INK3 * 2.0 * girth * gone / ( 1.5 * side * side ), 0.0 );
	}
	//A full, slow brush lays wet black; a spent or hurried one breaks into streaks.
	DRY = 0.85 * smoothstep( 0.42, 0.0, LOAD ) + 0.35 * hurry;
	DENSE = ( 1.3 + 1.1 * LOAD * ( 1.0 - 0.6 * hurry ) ) * ( WHISPER > 0.5 ? 0.8 : 1.0 );

	TOP += ( pos - TOP ) * 0.045;//The far end of the brush, in the hand, is slower than its tip.
	LIFT += ( height - LIFT ) * ( height < LIFT ? 0.30 : 0.10 );
	if( SEALING < 90.0 )
		SEALING += 1.0;
	POS = pos;
	VEL = vel;
	PHASE = float( phase );
	TIMER = timer;
	KIND = float( now.kind );
	LEGS = float( now.legs );
	BOW = now.bow;
	WEIGHT = now.weight;
	PA = now.a;
	PB = now.b;
	PC = now.c;
	PD = now.d;
}

// ---------------------------------------------------------------- the seal
// A small block cut with the path of a raster: line after line and back again. Pattern, not words. p runs -1 to 1 across it.
float stamp( vec2 p, float seed, float soft )
{
	uint n = uint( seed ) * 2654435761U + 99U;
	float turn = 0.09 * ( hash( n ) - 0.5 );
	p = mat2( cos( turn ), -sin( turn ), sin( turn ), cos( turn ) ) * p;
	if( hash( n + 1U ) < 0.5 )
		p = p.yx;
	if( hash( n + 2U ) < 0.5 )
		p.x = -p.x;
	vec2 e = abs( p ) - 0.78 - 0.05 * ( grid( p * 3.0 + 40.0 * hash( n + 3U ), 1024 ) - 0.5 );
	float outside = length( max( e, 0.0 ) ) + min( max( e.x, e.y ), 0.0 ) - 0.18, cut = 1.0e9;
	for( int i = 0; i < 4; ++i )
	{
		float y = -0.57 + 0.38 * float( i ), x = ( i & 1 ) == 0 ? 0.56 : -0.56;
		cut = min( cut, sdSegment( p, vec2( -0.56, y ), vec2( 0.56, y ) ) );
		if( i < 3 )
			cut = min( cut, sdSegment( p, vec2( x, y ), vec2( x, y + 0.38 ) ) );
	}
	float body = smoothstep( soft, -soft, outside ) * smoothstep( 0.085 - soft, 0.085 + soft, cut );
	//A carved stone does not print evenly.
	return body * ( 0.84 + 0.16 * grid( p * 7.0 + 17.0, 1024 ) ) * mix( 0.5, 1.0, smoothstep( 0.93, 0.80, grid( p * 23.0 + 5.0, 1024 ) ) );
}

// How far x is from the piece a to b; t says where along it the nearest place lies (below 0 before a, above 1 beyond b).
float nearest( vec2 x, vec2 a, vec2 b, out float t )
{
	vec2 e = b - a;
	t = dot( x - a, e ) / max( dot( e, e ), 1.0e-6 );
	return length( x - a - e * clamp( t, 0.0, 1.0 ) );
}

// What an earlier evening left at the right end of the scroll: ink (x) and seal (y) at a texel. Worked out once, on the
// first frame. Another hand: it follows the grammar exactly, without weight or hurry, and its ink has faded.
vec2 earlier( vec2 x )
{
	float stride = columnStep(), side = boxSide(), column = floor( ( firstColumn() - x.x ) / stride + 0.5 );
	if( column < 0.0 || column >= earlierColumns() )
		return vec2( 0.0 );
	float middle = firstColumn() - column * stride, row = floor( ( 0.912 * sheet.y - x.y ) / ( 0.190 * sheet.y ) );
	vec2 p = ( x - vec2( middle, sealCentre() ) ) / sealHalf();
	float seal = max( abs( p.x ), abs( p.y ) ) < 1.25 ? stamp( p, column, 1.0 / sealHalf() ) : 0.0;
	if( row < 0.0 || row >= ROWS || abs( x.x - middle ) > 0.62 * side )
		return vec2( 0.0, seal );
	uint n = uint( column ) * 311U + uint( row ) * 37U + 1U;
	vec2 centre = vec2( middle, rowCentre( row ) );
	float force = mix( 0.22, 0.80, hash( uint( column ) * 59U + 2U ) ) * ( 0.75 + 0.5 * hash( n ) ), cover = 0.0;
	int count, leg;
	plan( column, row, 0, 0.3, centre, side, count );
	for( int k = 0; k < 7; ++k )
	{
		if( k >= count )
			break;
		Stroke s = plan( column, row, k, hash( n + uint( k ) * 7U + 3U ), centre, side, count );
		vec2 was = s.a;
		float u, wasWide = 0.0;
		for( int i = 1; i <= 14; ++i )
		{
			vec2 here = trace( s, float( i ) / 14.0, leg, u );
			float wide = halfWidth( press( s.kind, leg, u ) * s.weight * force ), t, d = nearest( x, was, here, t );
			cover = max( cover, clamp( mix( wasWide, wide, clamp( t, 0.0, 1.0 ) ) - d + 0.5, 0.0, 1.0 ) );
			was = here;
			wasWide = wide;
		}
	}
	return vec2( cover * mix( 0.45, 0.95, hash( uint( column ) * 83U + 9U ) ), seal );
}

void main()
{
	ivec2 px = ivec2( gl_FragCoord.xy );
	sheet = Size;
	color = vec4( 0.0 );
	if( px.y == 0 && px.x < REGISTERS )
	{
		for( int i = 0; i < REGISTERS; ++i )
			reg[ i ] = texelFetch( Last, ivec2( i, 0 ), 0 );
		advance();
		color = reg[ px.x ];
		return;
	}
	if( px.y < 2 )
		return;

	// ---- the paper. It moves by whole texels, so the ink is never blurred by the move.
	vec4 page = texelFetch( Last, ivec2( 13, 0 ), 0 );
	bool begun = texelFetch( Last, ivec2( 11, 0 ), 0 ).w > 0.5;
	ivec2 from = px - ivec2( int( page.x + 0.5 ), 0 );//Where this piece of paper was a frame ago.
	vec2 x = vec2( from ) + 0.5;
	float unit = sheet.y;
	if( !begun || from.x < 0 )
	{
		//New paper: the whole sheet at the start, later the strip that the scroll brings in on the left.
		color = vec4( 0.0, tone( vec2( x.x - ( begun ? page.y : 0.0 ), x.y ) * 1080.0 / unit ), 0.0, 0.0 );
		if( !begun )
			color.ra = earlier( x );
		return;
	}
	vec4 old = texelFetch( Last, from, 0 );
	float ink = old.r, fresh = old.b * 0.9925, seal = old.a;

	//Wet ink creeps into the paper beside it, further along a fibre than across, further still where two wet strokes meet.
	//Only near the hand: further away everything has dried.
	vec2 tip = texelFetch( Last, ivec2( 5, 0 ), 0 ).xy - x;
	if( dot( tip, tip ) < 0.2 * unit * unit )
	{
		ivec2 low = ivec2( 0, 2 ), high = ivec2( sheet ) - 1;
		vec4 n0 = texelFetch( Last, clamp( from + ivec2( 1, 0 ), low, high ), 0 ), n1 = texelFetch( Last, clamp( from - ivec2( 1, 0 ), low, high ), 0 );
		vec4 n2 = texelFetch( Last, clamp( from + ivec2( 0, 1 ), low, high ), 0 ), n3 = texelFetch( Last, clamp( from - ivec2( 0, 1 ), low, high ), 0 );
		vec4 inks = vec4( n0.r, n1.r, n2.r, n3.r ), wets = vec4( n0.b, n1.b, n2.b, n3.b );
		vec4 pulls = inks * smoothstep( 0.30, 0.85, wets ) * smoothstep( 1.5, 2.3, inks );
		float pull = max( max( pulls.x, pulls.y ), max( pulls.z, pulls.w ) );
		float creep = 0.42 * pull * ( 0.25 + 0.75 * clamp( ( old.g - 0.99 ) / 0.08, 0.0, 1.0 ) );
		if( creep > ink )
		{
			ink += 0.07 * ( creep - ink );
			fresh = max( fresh, 0.8 * max( max( wets.x, wets.y ), max( wets.z, wets.w ) ) );
		}
	}

	//The newest piece of the trail is laid down: a row of bristles swept along it.
	vec4 lay = texelFetch( Last, ivec2( 4, 0 ), 0 );
	if( lay.w > 0.5 )
	{
		vec4 bounds = texelFetch( Last, ivec2( 3, 0 ), 0 );
		if( x.x > bounds.x && x.x < bounds.z && x.y > bounds.y && x.y < bounds.w )
		{
			vec4 t01 = texelFetch( Last, ivec2( 0, 0 ), 0 ), t23 = texelFetch( Last, ivec2( 1, 0 ), 0 ), wide = texelFetch( Last, ivec2( 2, 0 ), 0 ), inked = texelFetch( Last, ivec2( 20, 0 ), 0 );
			vec2 q0 = t01.xy, q1 = t01.zw, q2 = t23.xy, q3 = t23.zw, e = q2 - q1;
			float t0, t1, t2, d1 = nearest( x, q1, q2, t1 ), girth = mix( wide.y, wide.z, clamp( t1, 0.0, 1.0 ) );
			float cover = clamp( girth - d1 + 0.5, 0.0, 1.0 );
			if( cover > 0.0 )
			{
				//Where two pieces overlap, the one that passes nearer inks the texel (beside a joint, the earlier one), and
				//the other adds only what the first leaves uncovered: together they make their union, and no more.
				if( inked.x > 0.5 )
				{
					float d0 = nearest( x, q0, q1, t0 );
					if( !( t1 > 0.0 && d1 <= d0 ) )
						cover = max( cover - clamp( mix( wide.x, wide.y, clamp( t0, 0.0, 1.0 ) ) - d0 + 0.5, 0.0, 1.0 ), 0.0 );
				}
				if( inked.z > 0.5 )
				{
					float d2 = nearest( x, q2, q3, t2 ), other = clamp( mix( wide.z, wide.w, clamp( t2, 0.0, 1.0 ) ) - d2 + 0.5, 0.0, 1.0 );
					if( t2 > 0.0 && d2 <= d1 && other > 0.0 )
						cover = min( cover, max( clamp( girth - d1 + 0.5, 0.0, 1.0 ) - other, 0.0 ) );
				}
				if( cover > 0.0 )
				{
					//Each bristle carries its own share of ink along the whole stroke; the gaps open as the brush runs dry,
					//first at its edges, and first where the paper lies low between its fibres.
					float across = ( e.x * ( x.y - q1.y ) - e.y * ( x.x - q1.x ) < 0.0 ? -1.0 : 1.0 ) * d1 / max( girth, 0.5 );
					float run = ( lay.z + clamp( t1, 0.0, 1.0 ) * length( e ) ) * 1080.0 / unit, shift = 97.0 * inked.w;
					float bristle = 0.5 * grid( vec2( across * 3.5 + 31.0 + shift, run / 70.0 ), 1024 ) + 0.3 * grid( vec2( across * 9.0 + 7.0 + shift, run / 30.0 ), 1024 ) + 0.2 * grid( vec2( across * 21.0 + shift, run / 13.0 ), 1024 );
					float dry = lay.x * ( 1.0 + 0.5 * across * across ) * ( 1.12 - 0.24 * clamp( ( old.g - 0.99 ) / 0.08, 0.0, 1.0 ) );
					float laid = cover * smoothstep( 1.3 * dry - 0.3, 1.3 * dry, bristle );
					ink = min( ink + laid * lay.y, 4.0 );
					fresh = max( fresh, smoothstep( 0.0, 0.2, laid ) );
				}
			}
		}
	}

	//The seal is pressed slowly: half a second of contact.
	if( page.z >= 18.0 && page.z < 48.0 )
	{
		vec2 p = ( x - vec2( page.w, sealCentre() ) ) / sealHalf();
		if( max( abs( p.x ), abs( p.y ) ) < 1.25 )
			seal = min( seal + stamp( p, texelFetch( Last, ivec2( 19, 0 ), 0 ).x, 1.0 / sealHalf() ) / 30.0, 1.0 );
	}
	color = vec4( ink, old.g, fresh, seal );
}
