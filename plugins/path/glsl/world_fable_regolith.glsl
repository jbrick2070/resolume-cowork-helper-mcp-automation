#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
// @sim 1536x1536 f32 linear clamp x1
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
const float EDGE = 1.5321;//The map reaches 100 degrees from the middle of the near side: 2 sin( 50 degrees ).
const int SLOTS = 16, SLOT0 = 8, BASINS = 4, BASIN0 = 48, ROW0 = 64, TILE0 = 128, TILES = 16, MOST = 4;
const float LATE = 26.0;//Frames by which the farthest rays land after the bowl has begun.
const float FAR = 18.0;//How many radii of its crater the longest ray flies.
const float MARE = -0.46;//How dark lava is.
const mat3 SKEW = mat3( 0.36, 0.48, -0.8, -0.8, 0.6, 0.0, 0.48, 0.64, 0.6 );//A turn, so that chance does not line up with the picture.

float sq( float v ) { return v * v; }
float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float hash2( ivec2 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + 0x9e3779b9U ); }
float hash3( ivec3 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + uint( p.z ) * 26699U + 0x9e3779b9U ); }
float noise( vec2 p )
{
	ivec2 i = ivec2( floor( p ) );
	vec2 f = p - floor( p );
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( mix( hash2( i ), hash2( i + ivec2( 1, 0 ) ), f.x ), mix( hash2( i + ivec2( 0, 1 ) ), hash2( i + ivec2( 1, 1 ) ), f.x ), f.y );
}
float grain3( vec3 p )
{
	ivec3 i = ivec3( floor( p ) );
	vec3 f = p - floor( p );
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( mix( mix( hash3( i ), hash3( i + ivec3( 1, 0, 0 ) ), f.x ), mix( hash3( i + ivec3( 0, 1, 0 ) ), hash3( i + ivec3( 1, 1, 0 ) ), f.x ), f.y ),
		mix( mix( hash3( i + ivec3( 0, 0, 1 ) ), hash3( i + ivec3( 1, 0, 1 ) ), f.x ), mix( hash3( i + ivec3( 0, 1, 1 ) ), hash3( i + ivec3( 1, 1, 1 ) ), f.x ), f.y ), f.z );
}
float wander( float t, uint seed )
{
	float i = floor( t ), f = t - i;
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( hash( uint( i ) + seed * 7919U ), hash( uint( i ) + 1U + seed * 7919U ), f );
}

// ---------------------------------------------------------------- the map and the sun (the same text as in 03_regolith.glsl)
// m is a place on the map (0 in the middle of the near side), b the same place on the moon: a unit vector whose z points at
// the viewer. The map keeps areas true, so a place drawn by chance on the map is drawn by chance on the moon.
vec3 unmap( vec2 m ) { float q = min( dot( m, m ), 3.9 ); return vec3( m * sqrt( 1.0 - 0.25 * q ), 1.0 - 0.5 * q ); }
vec2 tomap( vec3 b ) { return b.xy * sqrt( 2.0 / ( 1.0 + max( b.z, -0.9 ) ) ); }
// Two directions along the ground at n, at right angles.
void ground( vec3 n, out vec3 e1, out vec3 e2 )
{
	float a = 1.0 / ( 1.0 + max( n.z, -0.9 ) ), k = -n.x * n.y * a;
	e1 = vec3( 1.0 - n.x * n.x * a, k, -n.x );
	e2 = vec3( k, 1.0 - n.y * n.y * a, -n.y );
}
// Where the sun stands, seen from the moon's own ground. One lunation takes six minutes; it begins as a young crescent,
// lit from the left. The sun keeps 20 degrees above the moon's equator, so the light always falls from above (a bowl then
// reads as a bowl), the full moon keeps a line of shadow at its foot and the new moon a thread of light on its head.
vec3 sun( float clock )
{
	float a = 3.962 + 2.0 * PI * clock / 360.0;
	return vec3( 0.940 * sin( a ), 0.342, 0.940 * cos( a ) );
}
// The magnet. Held notes are a magnet at the tube. They pull the light
// sideways, more at one latitude and less at another, so the edge of the day bends into a slow curve and straightens
// again when the notes let go.
vec3 pulled( vec3 s, vec3 b, float held, float clock )
{
	return normalize( s + 0.30 * held * sin( 2.6 * b.y + 0.05 * clock ) * normalize( cross( vec3( 0.0, 1.0, 0.0 ), s ) ) );
}

// ---------------------------------------------------------------- craters
// How long an impact takes to dig, in frames: a craterlet a third of a second, a basin two seconds.
float span( float R ) { return 18.0 + 420.0 * R; }
float grown( float t ) { return t * t * t * ( t * ( 6.0 * t - 15.0 ) + 10.0 ); }
// Depth, height of the rim and flatness of the floor for a crater of radius R (everything in radii of the moon).
// Small craters are bowls a third as deep as they are wide; large ones are shallow and their floors flatter.
vec3 shape( float R )
{
	float deep = 0.34 * R / pow( 1.0 + sq( sq( R / 0.03 ) ), 0.1625 ), big = smoothstep( 0.03, 0.12, R );
	return vec3( deep, deep * mix( 0.22, 0.30, big ), mix( 2.0, 3.2, big ) );
}
// The new ground at x radii from the middle, measured from the ground that was struck: floor, wall, rim, blanket.
float profile( float x, vec3 sh, float R )
{
	float wall = x < 1.0 ? -sh.x + ( sh.x + sh.y ) * pow( x, sh.z ) : sh.y / ( x * x * x );
	wall -= 0.30 * sh.y * exp( -sq( ( x - 1.0 ) / 0.07 ) );//The crest is rounded a little: a knife edge would shimmer.
	float peak = smoothstep( 0.035, 0.06, R ) * ( 1.0 - smoothstep( 0.11, 0.15, R ) ), ring = smoothstep( 0.13, 0.17, R );
	return wall + sh.x * ( 0.30 * peak * exp( -x * x / 0.030 ) + ring * ( 0.26 * exp( -sq( ( x - 0.52 ) / 0.075 ) ) + 0.12 * x * x ) );
}
// How strongly a crater of this size throws bright rays: craterlets do, basins do not.
float rayed( float R ) { return 1.0 - 0.80 * smoothstep( 0.012, 0.07, R ) - 0.20 * smoothstep( 0.07, 0.13, R ); }
// A rim is never a true circle: a slow wobble around the compass, five lobes.
float lobes( float turn, uint seed )
{
	float a = turn * 5.0;
	return mix( hash( uint( mod( floor( a ), 5.0 ) ) + seed ), hash( uint( mod( floor( a ) + 1.0, 5.0 ) ) + seed ), smoothstep( 0.0, 1.0, fract( a ) ) );
}
// The blanket around a crater is combed outward: streaks around the compass, `sectors` of them.
float streak( float turn, uint seed, float sectors )
{
	float a = turn * sectors;
	return mix( hash( uint( mod( floor( a ), sectors ) ) + seed + 64U ), hash( uint( mod( floor( a ) + 1.0, sectors ) ) + seed + 64U ), smoothstep( 0.0, 1.0, fract( a ) ) );
}
// The long rays of a lucky crater: a handful of bands, each at its own bearing, of its own strength, width and length.
// `x` is the distance from the middle in radii of the crater; `along` is 0 at the rim and 1 where the longest ray ends.
float rays( float turn, uint seed, float x, float along )
{
	float a = turn * 14.0, sum = 0.0;
	for( int k = -1; k <= 1; ++k )
	{
		float cell = floor( a ) + float( k );
		uint q = uint( mod( cell + 14.0, 14.0 ) ) + seed * 31U + 200U;
		float reach = 0.3 + 0.7 * hash( q + 90U ), across = ( a - cell - 0.5 - 0.7 * ( hash( q ) - 0.5 ) ) * ( 2.0 * PI / 14.0 ) * x / ( 0.35 + 0.5 * hash( q + 70U ) );
		sum += sq( hash( q + 50U ) ) * exp( -across * across ) * ( 1.0 - smoothstep( 0.45 * reach, reach, along ) );
	}
	return sum;
}
// Only a few craters throw rays: small ones (high notes) more often, large ones never. Their rock flies far; that of the others falls close by.
bool lucky( float R, uint seed ) { return rayed( R ) > 0.3 && hash( seed + 2U ) < mix( 0.24, 0.07, smoothstep( 0.008, 0.03, R ) ); }
float flight( float R, uint seed ) { return lucky( R, seed ) ? 10.0 + ( FAR - 10.0 ) * hash( seed + 1U ) : 3.6; }

// The ground before anything was played: an old face, worn soft. Swells, low ridges, four sizes of craters whose rims
// have long gone round, and faint darker provinces. Nothing on it is crisp and nothing is bright.
vec2 ancient( vec3 b, vec2 m )
{
	vec3 q3 = SKEW * b, bent = q3 + 0.45 * vec3( grain3( 2.1 * q3 + 1.0 ), grain3( 2.1 * q3 + 7.0 ), grain3( 2.1 * q3 + 13.0 ) );
	float h = 0.0045 * ( grain3( 2.3 * q3 + 7.1 ) - 0.5 ) + 0.0025 * ( grain3( 5.1 * q3 + 3.3 ) - 0.5 ) + 0.0012 * ( grain3( 11.0 * q3 ) - 0.5 );
	h += 0.0011 * sq( 1.0 - abs( 2.0 * grain3( 6.3 * q3 + 1.9 ) - 1.0 ) );
	float tone = 0.16 * ( grain3( 1.9 * bent + 11.0 ) - 0.5 ) + 0.12 * ( grain3( 4.3 * q3 + 5.0 ) - 0.5 ) + 0.06 * ( grain3( 12.0 * q3 + 2.0 ) - 0.5 );
	tone -= 0.19 * smoothstep( 0.42, 0.70, 0.5 * grain3( 1.5 * bent + 23.0 ) + 0.3 * grain3( 3.3 * bent + 41.0 ) + 0.2 * grain3( 7.1 * bent + 3.0 ) );
	for( int o = 0; o < 4; ++o )
	{
		float size = 0.56 * pow( 0.5, float( o ) );
		ivec2 cell = ivec2( floor( m / size ) );
		for( int j = 0; j < 9; ++j )
		{
			ivec2 at = cell + ivec2( j % 3 - 1, j / 3 - 1 );
			uint q = uint( at.x + 64 ) * 1973U + uint( at.y + 64 ) * 9277U + uint( o ) * 26699U;
			if( hash( q ) > 0.72 )
				continue;
			vec2 mc = ( vec2( at ) + 0.5 + 0.8 * ( vec2( hash( q + 1U ), hash( q + 2U ) ) - 0.5 ) ) * size;
			if( dot( mc, mc ) > 2.4 )
				continue;
			float R = size * ( 0.11 + 0.27 * sq( hash( q + 3U ) ) ), x = length( b - unmap( mc ) ) / R;
			if( x > 2.6 )
				continue;
			float worn = hash( q + 4U ), level = mix( 2.0, 4.0, smoothstep( 0.03, 0.12, R ) );
			h += shape( R ).x * mix( 0.50, 0.15, worn ) * ( -exp( -pow( x / 0.82, level ) ) + 0.28 * exp( -sq( ( x - 1.12 ) / mix( 0.22, 0.45, worn ) ) ) );
		}
	}
	return vec2( h, tone );
}

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heard( int age, int row ) { return texelFetch( Sound, ivec2( ( head() - age + 128 ) % 64, row ), 0 ).r; }

float up[ 32 ];//How much each pitch has risen in the last two frames (0 when it only wavers).
float since[ 32 ];//Frames since each pitch last struck,
float rested[ 32 ];//how rested it is (0 to 1),
vec2 lastAt[ 32 ];//and where its last impact fell.
bool started, grain;//Whether the moon exists yet; whether the blow of this frame is a grain of the moon's own.
int count, pointer, flooding;//How many blows fall in this frame; which impact and which basin are filled next.
vec4 blow[ MOST ];//The blows of this frame: where (map), how wide, and the pitch.

// A pitch strikes when it jumps up, more than its neighbours do, and neither it nor a neighbour has just struck.
// One note is one blow, however many rows it lights and however long it rings.
bool struck( int r )
{
	if( r < 3 || up[ r ] < 0.10 )
		return false;
	for( int j = max( r - 2, 3 ); j <= min( r + 2, 31 ); ++j )
		if( j != r && ( j < r ? up[ j ] >= up[ r ] : up[ j ] > up[ r ] ) || since[ j ] < ( j == r ? 12.0 : 8.0 ) )
			return false;
	return true;
}

// How large: low pitches dig wide, high ones small, and chance spreads every pitch over many sizes: most small, one in
// a hundred three times the usual. A pitch that has rested digs wider than one that is repeated quickly; only a low note
// after a long rest makes a basin.
// The moon's own grains, which fall when nothing is played, are small, and once in a long while not so small.
float reach( int row, uint seed )
{
	float rest = rested[ row ], chance = hash( seed + 5U );
	if( grain )
		return min( 0.005 * pow( chance + 0.004, -0.6 ), 0.06 );
	if( row < 8 )
		return 0.045 * ( 0.7 + 4.6 * rest * rest ) * exp( -1.3 * chance * ( 1.0 - rest * rest ) ) * ( 0.9 + 0.2 * hash( seed + 6U ) );
	return max( mix( 0.042, 0.015, pow( float( row - 8 ) / 23.0, 0.6 ) ) * ( 0.7 + 0.6 * rest ) * clamp( 0.32 * pow( chance + 0.001, -0.5 ), 0.3, 3.0 ), 0.005 );
}

// Where: when the pitch next to this one struck a moment ago, the blow lands beside that one (a glide or a run draws a
// chain). Otherwise six places are drawn by chance and the best is taken: close to the edge of the light, where it can be
// read at once, and at a latitude that leans with the pitch (low notes south, high notes north).
vec2 place( int row, uint seed, float R, vec3 s, float clock )
{
	int beside = -1;
	for( int j = row - 1; j <= row + 1; j += 2 )
		if( j >= 3 && j <= 31 && since[ j ] < 40.0 && since[ row ] > 60.0 && ( beside < 0 || since[ j ] < since[ beside ] ) )
			beside = j;
	if( beside >= 0 )
	{
		float turn = 4.0 * PI * wander( float( row ) * 0.07 + clock / 25.0, 3U ) + 0.9 * ( hash( seed + 13U ) - 0.5 );
		vec2 m = lastAt[ beside ] + ( 2.0 + 1.2 * hash( seed + 14U ) ) * R * vec2( cos( turn ), sin( turn ) );
		if( dot( m, m ) < 1.6 )
			return m;
	}
	float want = mix( -0.22, 0.42, hash( seed + 11U ) ), lean = mix( -0.62, 0.62, float( row - 3 ) / 28.0 ), least = 1.0e9;
	float room = R > 0.11 ? 0.85 : 1.26;//A basin is kept well inside the face.
	vec2 best = vec2( 0.0 );
	for( int j = 0; j < 6; ++j )
	{
		uint q = seed + uint( j ) * 7919U;
		float turn = 2.0 * PI * hash( q + 1U );
		vec2 m = room * sqrt( hash( q ) ) * vec2( cos( turn ), sin( turn ) );
		vec3 b = unmap( m );
		float cost = sq( dot( b, s ) - want ) + 0.35 * sq( b.y - lean );
		if( cost < least )
		{
			least = cost;
			best = m;
		}
	}
	return best;
}

uint number( float frames, float row ) { return uint( frames ) * 9781U + uint( row ) * 6271U; }

// What the sound does in this frame: which pitches strike, how wide and where.
void listen( float frames, float countdown, vec3 s, float clock )
{
	for( int r = 0; r < 32; ++r )
	{
		vec4 q = texelFetch( Last, ivec2( ROW0 + r, 0 ), 0 );
		since[ r ] = started ? q.x : 1000.0;
		rested[ r ] = started ? q.y : 1.0;
		lastAt[ r ] = q.zw;
		float now = heard( 0, r ), before = min( heard( 1, r ), heard( 2, r ) );
		up[ r ] = now > 1.6 * before + 0.05 ? now - before : 0.0;
	}
	int rows[ MOST ];
	count = 0;
	for( int r = 3; r < 32; ++r )
		if( count < MOST && struck( r ) )
			rows[ count++ ] = r;
	//Left alone, the moon is struck by a grain of its own now and then.
	grain = count == 0 && started && countdown <= 0.0;
	if( grain )
		rows[ count++ ] = 21 + int( 10.0 * hash( uint( frames ) * 4099U ) );
	for( int k = 0; k < count; ++k )
	{
		uint seed = number( frames, float( rows[ k ] ) );
		float R = reach( rows[ k ], seed ) * ( grain ? 1.0 : 0.72 + 0.56 * smoothstep( 0.1, 0.9, up[ rows[ k ] ] ) );//A loud blow digs wider.
		blow[ k ] = vec4( place( rows[ k ], seed, R, s, clock ), R, float( rows[ k ] ) );
	}
}

// Impact i as it stands after this frame: where, how wide, how many frames ago it began. `which` names the blow of this
// frame that takes the place, if one does; `own` is the impact's own number, `over` the frame at which it is finished.
vec4 impact( int i, float frames, out int which, out float own, out float over )
{
	vec4 A = texelFetch( Last, ivec2( SLOT0 + 2 * i, 0 ), 0 );
	own = texelFetch( Last, ivec2( SLOT0 + 2 * i + 1, 0 ), 0 ).w;
	float age = started ? A.w + 1.0 : 1.0e6;
	int k = ( i - pointer + SLOTS ) % SLOTS;
	which = k < count && age >= span( A.z ) + 1.4 * flight( A.z, uint( own * 65536.0 ) ) + 2.0 ? k : -1;
	if( which >= 0 )
	{
		A = vec4( blow[ which ].xyz, 0.0 );
		own = hash( number( frames, blow[ which ].w ) + 3U );
		age = 0.0;
	}
	over = span( A.z ) + 1.4 * flight( A.z, uint( own * 65536.0 ) ) + 2.0;
	return vec4( A.xyz, min( age, 1.0e6 ) );
}

// Basin j as it stands after this frame. A: where, how wide, how high its lava stands. B: how high it may rise, its age,
// a number of its own, and whether it still flows.
void basin( int j, float frames, float shake, float scale, out vec4 A, out vec4 B )
{
	A = texelFetch( Last, ivec2( BASIN0 + 2 * j, 0 ), 0 );
	B = texelFetch( Last, ivec2( BASIN0 + 2 * j + 1, 0 ), 0 );
	if( !started )
		A = B = vec4( 0.0 );
	//Only the lowest blow of a frame can be a low one, and only a wide low one opens a basin that lava will fill.
	if( count > 0 && !grain && blow[ 0 ].w < 7.5 && blow[ 0 ].z > 0.07 && j == flooding )
	{
		float wide = blow[ 0 ].z, deep = shape( wide ).x;
		uint seed = number( frames, blow[ 0 ].w );
		vec3 c = unmap( blow[ 0 ].xy ), e1, e2;
		ground( c, e1, e2 );
		float base = 0.25 * ( texture( Last, ( tomap( normalize( c + 0.8 * wide * e1 ) ) * scale + 0.5 * Size ) / Size ).x + texture( Last, ( tomap( normalize( c - 0.8 * wide * e1 ) ) * scale + 0.5 * Size ) / Size ).x
			+ texture( Last, ( tomap( normalize( c + 0.8 * wide * e2 ) ) * scale + 0.5 * Size ) / Size ).x + texture( Last, ( tomap( normalize( c - 0.8 * wide * e2 ) ) * scale + 0.5 * Size ) / Size ).x );
		A = vec4( blow[ 0 ].xy, wide, base - 1.3 * deep );
		B = vec4( base - deep * ( 0.75 - 0.30 * hash( seed + 9U ) ), 0.0, hash( seed + 3U ), 1.0 );
	}
	else if( B.w > 0.5 )
	{
		//The lava waits until the basin is dug, then rises: slowly by itself, nine times faster while notes are held.
		B.y += 1.0;
		if( B.y > span( A.z ) + 40.0 )
			A.w = min( A.w + shape( A.z ).x * ( 0.006 + 0.048 * shake ) / 60.0, B.x );
		if( A.w >= B.x )
			B.w -= 1.0 / 900.0;//Once it stands, it sets.
	}
}

void main()
{
	ivec2 px = ivec2( gl_FragCoord.xy );
	vec4 reg = texelFetch( Last, ivec2( 0, 0 ), 0 ), held = texelFetch( Last, ivec2( 1, 0 ), 0 );
	started = reg.y > 0.5;
	float clock = started ? reg.x : 30.0, frames = started ? reg.y : 0.0, shake = started ? held.x : 0.0;
	float scale = ( 0.5 * Size.y - 3.0 ) / EDGE;//Texels for one unit of the map.
	vec3 s = sun( clock );
	color = vec4( 0.0 );

	if( px.y == 0 )
	{
		// ---- the registers
		if( px.x >= TILE0 + TILES * TILES )
			return;
		pointer = int( reg.z + 0.5 );
		flooding = int( reg.w + 0.5 );
		listen( frames, held.z, s, clock );
		bool opens = count > 0 && !grain && blow[ 0 ].w < 7.5 && blow[ 0 ].z > 0.07;

		if( px.x == 0 )
		{
			//The clock adds up sixtieths and starts again after an hour, which is ten lunations; the pointers say which
			//impact and which basin are filled next.
			color = vec4( mod( clock + 1.0 / 60.0, 3600.0 ), frames > 8.0e6 ? 1.0 : frames + 1.0, float( ( pointer + count ) % SLOTS ), float( ( flooding + ( opens ? 1 : 0 ) ) % BASINS ) );
		}
		else if( px.x == 1 )
		{
			//What is held: pitches that have sounded without a break for two thirds of a second. It rises in a second and
			//lets go in three. The second number says whether anything is being dug; the third counts down to the next grain.
			float sum = 0.0, busy = 0.0;
			for( int r = 3; r < 32; ++r )
				sum += min( min( heard( 0, r ), heard( 13, r ) ), min( heard( 26, r ), heard( 39, r ) ) );
			float to = smoothstep( 0.02, 0.12, sum / 29.0 );
			shake += ( to - shake ) * ( to > shake ? 0.02 : 0.006 );
			for( int i = 0; i < SLOTS; ++i )
			{
				int which;
				float own, over;
				vec4 A = impact( i, frames, which, own, over );
				busy += A.w < over ? 1.0 : 0.0;
			}
			color = vec4( shake, busy, !started ? 420.0 : grain ? 300.0 + 700.0 * hash( uint( frames ) * 3571U ) : held.z - 1.0, 0.0 );
		}
		else if( px.x >= TILE0 )
		{
			//One tile of the map: which impacts (bits 0 to 15) and which basins (bits 16 to 19) can change it in the next
			//frame. Most of the map then need not ask about any of them.
			int tile = px.x - TILE0, mask = 0;
			vec2 reach = 0.5 * Size / ( scale * float( TILES ) ), middle = ( vec2( tile % TILES, tile / TILES ) + 0.5 ) * 2.0 * reach - 0.5 * Size / scale;
			reach += 1.0 / scale;
			for( int i = 0; i < SLOTS; ++i )
			{
				int which;
				float own, over;
				vec4 A = impact( i, frames, which, own, over );
				vec2 d = max( abs( A.xy - middle ) - reach, 0.0 );
				if( A.w < over && dot( d, d ) <= 2.6 * sq( min( 1.0 + ( A.w + 2.0 ) / 1.4, flight( A.z, uint( own * 65536.0 ) ) ) * A.z ) )
					mask |= 1 << i;
			}
			for( int j = 0; j < BASINS; ++j )
			{
				vec4 A, B;
				basin( j, frames, shake, scale, A, B );
				vec2 d = max( abs( A.xy - middle ) - reach, 0.0 );
				if( B.w >= 0.5 && dot( d, d ) <= 2.6 * A.z * A.z )
					mask |= 1 << ( 16 + j );
			}
			color = vec4( float( mask ), 0.0, 0.0, 0.0 );
		}
		else if( px.x >= ROW0 && px.x < ROW0 + 32 )
		{
			//One pitch: when it last struck, how rested it is, where its impact fell. A grain of the moon's own is no note.
			int r = px.x - ROW0, hit = -1;
			for( int k = 0; k < count; ++k )
				if( !grain && int( blow[ k ].w + 0.5 ) == r )
					hit = k;
			float rest = rested[ r ] + ( 1.0 - rested[ r ] ) / ( 60.0 * ( r < 8 ? 26.0 : r < 20 ? 8.0 : 4.0 ) );
			if( hit >= 0 || ( count > 0 && !grain && blow[ 0 ].w < 7.5 && r < 8 ) )
				rest *= 0.2;//A low blow tires all the low pitches: they are one voice.
			color = vec4( hit >= 0 ? 0.0 : min( since[ r ] + 1.0, 10000.0 ), rest, hit >= 0 ? blow[ hit ].xy : lastAt[ r ] );
		}
		else if( px.x >= SLOT0 && px.x < SLOT0 + 2 * SLOTS )
		{
			//One impact being dug: where (map), how wide, how many frames ago it began; the ground it struck (height and
			//tilt) and a number of its own.
			int i = ( px.x - SLOT0 ) / 2, which;
			float own, over;
			vec4 A = impact( i, frames, which, own, over ), B = texelFetch( Last, ivec2( SLOT0 + 2 * i + 1, 0 ), 0 );
			if( which >= 0 )
			{
				float R = A.z;
				vec3 c = unmap( A.xy ), e1, e2;
				ground( c, e1, e2 );
				float east = texture( Last, ( tomap( normalize( c + 0.8 * R * e1 ) ) * scale + 0.5 * Size ) / Size ).x, west = texture( Last, ( tomap( normalize( c - 0.8 * R * e1 ) ) * scale + 0.5 * Size ) / Size ).x;
				float north = texture( Last, ( tomap( normalize( c + 0.8 * R * e2 ) ) * scale + 0.5 * Size ) / Size ).x, south = texture( Last, ( tomap( normalize( c - 0.8 * R * e2 ) ) * scale + 0.5 * Size ) / Size ).x;
				B = vec4( 0.25 * ( east + west + north + south ), clamp( vec2( east - west, north - south ) / ( 1.6 * R ), -0.08, 0.08 ), own );
			}
			color = ( ( px.x - SLOT0 ) & 1 ) == 0 ? A : B;
		}
		else if( px.x >= BASIN0 && px.x < BASIN0 + 2 * BASINS )
		{
			vec4 A, B;
			basin( ( px.x - BASIN0 ) / 2, frames, shake, scale, A, B );
			color = ( ( px.x - BASIN0 ) & 1 ) == 0 ? A : B;
		}
		return;
	}

	// ---- the map
	vec2 m = ( vec2( px ) + 0.5 - 0.5 * Size ) / scale;
	float away = dot( m, m );
	if( away > EDGE * EDGE * 1.012 )
		return;
	vec3 b = unmap( m );
	if( !started )
	{
		color = vec4( ancient( b, m ), 1.0, 0.0 );
		return;
	}
	vec4 old = texelFetch( Last, px, 0 );
	s = pulled( s, b, shake, clock );
	float h = old.x, tone = old.y, age = old.z, mu = dot( b, s );

	//Weathering: the ground creeps (rims soften, small things go first) and open rock darkens in a quarter of an hour.
	//Held notes shake the dust where it is night: there the creep is seven times faster, and it shows only at dawn.
	if( away < EDGE * EDGE * 0.985 )
	{
		vec4 around = texelFetch( Last, px + ivec2( 1, 0 ), 0 ) + texelFetch( Last, px - ivec2( 1, 0 ), 0 ) + texelFetch( Last, px + ivec2( 0, 1 ), 0 ) + texelFetch( Last, px - ivec2( 0, 1 ), 0 );
		float creep = 1.2e-4 * sq( Size.y / 1024.0 ) * ( 1.0 + 6.0 * shake * ( 1.0 - smoothstep( -0.12, 0.05, mu ) ) );
		h += creep * ( around.x - 4.0 * old.x );
		tone += creep * ( around.y - 4.0 * old.y );
		age += creep * ( around.z - 4.0 * old.z );
	}
	age = min( age + 1.0 / ( 60.0 * 900.0 ), 1.0 );

	//Impacts. Each one is dug a little every frame, so nothing appears at once. Inside its rim the old ground is replaced
	//by the new bowl; outside, rim and blanket are laid on top of what was there. Fresh rock is thrown out over the
	//neighbourhood and, from a few craters, far out in rays, which land later the farther they fly.
	ivec2 tile = px * TILES / ivec2( Size );
	int mask = int( texelFetch( Last, ivec2( TILE0 + tile.y * TILES + tile.x, 0 ), 0 ).x );
	for( int bits = mask & 65535; bits != 0; bits &= bits - 1 )
	{
		int i = findLSB( bits );
		vec4 A = texelFetch( Last, ivec2( SLOT0 + 2 * i, 0 ), 0 );
		float R = A.z, life = span( R );
		//At any moment only a ring of ground is being changed: first the bowl, then the rock that lands farther out.
		vec2 dm = m - A.xy;
		if( A.w >= life + LATE || dot( dm, dm ) > 2.6 * sq( min( 1.0 + ( A.w + 1.0 ) / 1.4, FAR ) * R ) )
			continue;
		vec3 c = unmap( A.xy ), u = b - c, e1, e2;
		float x = length( u ) / R, wait = 1.4 * max( x - 1.0, 0.0 );
		float done = grown( clamp( ( A.w - wait ) / life, 0.0, 1.0 ) ), more = grown( clamp( ( A.w + 1.0 - wait ) / life, 0.0, 1.0 ) ) - done;
		if( more <= 0.0 )
			continue;
		vec4 B = texelFetch( Last, ivec2( SLOT0 + 2 * i + 1, 0 ), 0 );
		uint seed = uint( B.w * 65536.0 );
		bool far = lucky( R, seed );
		float fly = flight( R, seed );
		if( x >= fly )
			continue;
		ground( c, e1, e2 );
		vec2 on = vec2( dot( u, e1 ), dot( u, e2 ) );
		float turn = atan( on.y, on.x ) / ( 2.0 * PI ) + 0.5, combed = streak( turn, seed, 29.0 ), big = smoothstep( 0.03, 0.12, R );
		float xr = x * ( 1.0 + ( 0.10 + 0.14 * big ) * ( lobes( turn, seed + 9U ) - 0.5 ) + 0.07 * big * ( streak( turn, seed + 19U, 11.0 ) - 0.5 ) ), x1 = max( xr, 1.0 ), fade = 1.0 - smoothstep( 0.6 * fly, fly, x );
		vec3 sh = shape( R ) * vec3( vec2( 0.8 + 0.35 * hash( seed + 21U ) ), 1.0 );//No two are equally deep.
		float inside = 1.0 - smoothstep( 0.90, 1.30, xr );
		h += ( 1.0 - inside ) * more * fade * sh.y / ( x1 * x1 * x1 ) * ( 0.6 + 1.2 * combed );
		//The floor of a large one is no clean dish: it is broken ground, so that lava will find its own shore.
		float bowl = B.x + dot( B.yz, on ) + profile( xr, sh, R );
		if( big > 0.0 )
			bowl += big * sh.x * ( 0.50 * ( grain3( b * ( 2.6 / R ) + 9.0 * B.w ) - 0.5 ) + 0.22 * ( grain3( b * ( 7.0 / R ) + 5.0 * B.w ) - 0.5 ) ) * ( 1.0 - smoothstep( 0.75, 1.25, xr ) );
		h = bowl + ( h - bowl ) * pow( 1.0 - min( inside, 0.985 ), more );
		//Fresh rock: the bowl and its crest, a soft collar that thins quickly, and the long bands of the lucky. Some dig up
		//brighter rock than others. The age is kept so that the picture shows just this much brightness now, and less of
		//it with every minute.
		float glare = far ? 1.0 : 0.35 + 0.65 * sq( hash( seed + 23U ) ), throwing = rayed( R ) * fade;
		float fresh = ( mix( 0.90, 0.40, smoothstep( 0.012, 0.045, R ) ) + 0.30 * smoothstep( 0.2, 0.85, xr ) ) * ( 1.0 - smoothstep( 1.0, mix( 1.45, 1.08, big ), xr ) ) * mix( 1.0, 0.5, big )
			+ throwing * ( 0.30 + 0.70 * combed ) * pow( x1, -3.0 ) * smoothstep( 0.85, 1.1, xr );
		if( far )
			fresh += throwing * 3.0 * rays( turn, seed, x, ( x - 1.0 ) / ( fly - 1.0 ) ) * pow( x1, -0.45 ) * ( 0.45 + 1.1 * noise( m * scale / 5.0 ) ) * smoothstep( 0.9, 1.3, xr );
		age = mix( age, min( age, 1.0 - pow( min( glare * fresh, 1.0 ), 0.4 ) ), more / max( 1.0 - done, 1.0e-4 ) );
		//What it dug up is not the tone of what lay there: its floor, and raggedly the ground around it, stay a little
		//lighter or darker for good. So the played face can still be read when the sun stands high and the rays have faded.
		float stain = 0.34 * ( hash( seed + 27U ) - 0.42 ), cover = smoothstep( 0.010, 0.035, R ) * ( 1.0 - smoothstep( 0.8, 2.6, xr * ( 1.3 - 0.6 * combed ) ) );
		tone = stain + ( tone - stain ) * pow( 1.0 - 0.97 * cover, more );
	}

	//Lava. In a basin that still flows, everything below the level of the lava is raised to it and darkened: it drowns the
	//craters on the floor, leaves the peaks as islands, and stops at the wall.
	for( int bits = mask >> 16; bits != 0; bits &= bits - 1 )
	{
		int j = findLSB( bits );
		vec4 A = texelFetch( Last, ivec2( BASIN0 + 2 * j, 0 ), 0 ), B = texelFetch( Last, ivec2( BASIN0 + 2 * j + 1, 0 ), 0 );
		vec2 dm = m - A.xy;
		if( B.w < 0.5 || dot( dm, dm ) > 2.6 * A.z * A.z )
			continue;
		float x = length( b - unmap( A.xy ) ) / A.z;
		if( x > 1.0 )
			continue;
		float under = A.w - 1.5 * shape( A.z ).x * smoothstep( 0.72, 1.0, x ) - h;
		if( under > 0.0 )
		{
			float wet = smoothstep( 0.0, 2.0e-5, under );
			h += min( 0.07 * under, 3.0e-5 );//It creeps in: a crater dug into flowing lava is drowned in a few seconds, not at once.
			tone += ( MARE * ( 0.85 + 0.30 * grain3( b * ( 1.8 / A.z ) + 31.0 * B.z ) ) - tone ) * 0.035 * wet;
			age += ( 1.0 - age ) * 0.035 * wet;
		}
	}

	//Light. A ray of the sun keeps its distance from the line through the middle of the moon that points at the sun. So a
	//place lies in shadow when some place between it and the sun stands farther from that line. That greatest distance is
	//handed on from texel to texel, one step a frame, away from the sun: long shadows cost one read, and peaks beyond the
	//edge of the night catch the light as they should.
	float ring = sqrt( max( 1.0 - mu * mu, 0.0 ) ), deep = 0.0;
	if( ring > 0.03 )
	{
		vec3 toward = normalize( b + ( s - mu * b ) / ( ring * scale ) );
		vec2 mt = tomap( toward );
		if( dot( mt, mt ) < EDGE * EDGE * 0.97 )
		{
			vec4 there = texture( Last, ( mt * scale + 0.5 * Size ) / Size );
			float mu2 = dot( toward, s );
			deep = clamp( ( 1.0 + there.x ) * sqrt( max( 1.0 - mu2 * mu2, 0.0 ) ) + there.w - ( 1.0 + h ) * ring, 0.0, 1.0 );
		}
	}
	color = vec4( clamp( h, -0.2, 0.2 ), tone, age, deep );
}
