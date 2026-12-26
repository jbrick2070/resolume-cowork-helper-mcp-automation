// Cells that push, stick and crawl: the cellular Potts model of Graner and Glazier (1992).
// Every point belongs to a cell. A point may go over to its neighbour's cell; it does so when that costs little energy.
// Without HUNT: two tissues, mixed, that sort themselves because each sticks best to its own kind.
// With HUNT: a drop of blood. A white cell smells its way to the bacteria.
// A: whose point it is, its kind. B: how deep inside its cell it lies, its colour, the smell, how lately it changed hands.
layout( location = 0 ) out vec4 a;
layout( location = 1 ) out vec4 b;

#ifdef HUNT
const int HUNTERS = 2, PREY = 7, FIRST = 10;             // cells 1 and 2 hunt, 3 to 9 are bacteria, the rest are red
int kind( int id ) { return id == 0 ? 0 : id <= HUNTERS ? 1 : id < FIRST ? 2 : 3; }
float room( int id ) { int k = kind( id ); return k == 1 ? 2300.0 : k == 2 ? 95.0 : 470.0 + 130.0 * dice( ivec2( id, 2 ), 7 ).x; }
float stick( int i, int j )                              // what a border between two kinds costs
{
	if( i == 0 || j == 0 )
		return i + j == 1 ? 9.0 : i + j == 2 ? 7.0 : 12.0;
	return i == j ? 30.0 : i * j == 2 ? 2.0 : 24.0;      // a white cell clings to a bacterium
}
#else
float room( int id ) { return float( World.x * World.y ) / 336.0; }
float stick( int i, int j ) { return i == 0 || j == 0 ? 20.0 : i != j ? 19.0 + 4.0 * Mids : i == 1 ? 9.0 : 11.0; }
int kind( int id )                                       // now and then a cell changes its mind, and has to find its new people
{
	int flips = 0, now = Round / 5000;
	for( int k = max( now - 24, 1 ); k <= now; ++k )
		flips += dice( ivec2( id, k ), 5 ).x < 0.05 ? 1 : 0;
	return 1 + ( ( dice( ivec2( id, 1 ), 3 ).x < 0.5 ? 0 : 1 ) + flips ) % 2;
}
#endif

#ifdef HUNT
int own( ivec2 p ) { return p == inside( p ) ? int( texelFetch( A, p, 0 ).r + 0.5 ) : 0; }                // plasma lies around it all
#else
int own( ivec2 p ) { return int( texelFetch( A, inside( p ), 0 ).r + 0.5 ); }
#endif
const ivec2 AROUND[ 20 ] = ivec2[]( ivec2( 1, 0 ), ivec2( 1, 1 ), ivec2( 0, 1 ), ivec2( -1, 1 ), ivec2( -1, 0 ), ivec2( -1, -1 ), ivec2( 0, -1 ), ivec2( 1, -1 ),
	ivec2( 2, 0 ), ivec2( 0, 2 ), ivec2( -2, 0 ), ivec2( 0, -2 ), ivec2( 2, 1 ), ivec2( 1, 2 ), ivec2( -1, 2 ), ivec2( -2, 1 ), ivec2( -2, -1 ), ivec2( -1, -2 ), ivec2( 1, -2 ), ivec2( 2, -1 ) );

int start( ivec2 p )
{
#ifdef HUNT
	vec2 q = vec2( p );
	for( int i = 1; i <= HUNTERS; ++i )
		if( distance( q, vec2( World ) * ( i == 1 ? vec2( 0.30, 0.62 ) : vec2( 0.72, 0.30 ) ) ) < 24.0 )
			return i;
	float wide = 31.0;
	ivec2 g = ivec2( floor( q / wide ) );
	vec2 mid = ( vec2( g ) + 0.5 + 0.22 * ( dice( g, 11 ) - 0.5 ) ) * wide;
	int id = FIRST + g.x + g.y * int( ceil( float( World.x ) / wide ) );
	return distance( q, mid ) < 12.0 && dice( g, 12 ).x < 0.88 && id < 1000 ? id : 0;
#else
	vec2 q = vec2( p ) / vec2( World ) * vec2( 24.0, 14.0 );
	ivec2 g = ivec2( floor( q ) );
	float near = 9.0;
	int who = 1;
	for( int j = -1; j <= 1; ++j )
		for( int i = -1; i <= 1; ++i )
		{
			ivec2 h = g + ivec2( i, j );
			if( h.x < 0 || h.y < 0 || h.x > 23 || h.y > 13 )
				continue;
			float d = distance( q, vec2( h ) + 0.5 + 0.6 * ( dice( h, 11 ) - 0.5 ) );
			if( d < near )
				near = d, who = 1 + h.x + 24 * h.y;
		}
	return who;
#endif
}

void main()
{
	ivec2 p = ivec2( gl_FragCoord.xy );
	if( Round == 0 )
	{
		int id = start( p );
		a = vec4( id, kind( id ), 0.0, 0.0 );
		b = vec4( 0.0, kind( id ), 0.0, 0.0 );
		return;
	}
	int s = own( p ), t = s;
	vec4 past = texelFetch( B, p, 0 );
	float changed = past.a * 0.9985;
#ifdef HUNT
	// A bacterium that is gone comes in again somewhere else
	for( int id = 1 + HUNTERS; id < FIRST; ++id )
		if( cell( id ).z < 1.0 && Round % 960 == ( id * 96 ) % 960 && distance( vec2( p ), vec2( World ) * ( 0.08 + 0.84 * dice( ivec2( id, Round ), 13 ) ) ) < 5.4 )
			s = t = id;
#endif
	// Points that could disturb each other never move in the same step
	int turn = Round % 4;
	int order = int( dice( ivec2( Round / 4, 3 ), 17 ).x * 3.999 );
	if( ( ( p.x & 1 ) + 2 * ( p.y & 1 ) ) == ( ( turn + order ) & 3 ) )
	{
		vec2 r = dice( p, Round );
		ivec2 way = AROUND[ int( r.x * 7.999 ) ];
		int n = own( p + way );
		if( n != s )
		{
			int ks = kind( s ), kn = kind( n );
			float cost = 0.0, arcs = 0.0;
			int ring[ 8 ];
			for( int i = 0; i < 20; ++i )
			{
				int o = own( p + AROUND[ i ] );
				if( i < 8 )
					ring[ i ] = o;
				float w = i < 4 ? ( i % 2 == 0 ? 1.0 : 0.7 ) : i < 8 ? ( i % 2 == 0 ? 1.0 : 0.7 ) : i < 12 ? 0.5 : 0.45;
				int ko = kind( o );
				cost += w * ( ( o != n ? stick( kn, ko ) : 0.0 ) - ( o != s ? stick( ks, ko ) : 0.0 ) );
			}
			for( int i = 0; i < 8; ++i )
				arcs += ring[ i ] == s && ring[ ( i + 1 ) % 8 ] != s ? 1.0 : 0.0;
			vec4 cs = cell( s ), cn = cell( n );
			vec2 ahead = -normalize( vec2( way ) );
#ifdef HUNT
			const float FIRM = 0.10;
			float heat = 8.0 + 5.0 * Highs;
#else
			const float FIRM = 0.08;
			float heat = 7.0 + 6.0 * Highs;
#endif
			if( n > 0 )
				cost += FIRM * ( 2.0 * ( cn.z - room( n ) ) + 1.0 );
			if( s > 0 )
				cost += FIRM * ( 1.0 - 2.0 * ( cs.z - room( s ) ) );
#ifdef HUNT
			// It creeps to where it smells stronger, as white cells do. Bacteria run, tumble and run on
			float scent = log( texelFetch( B, p, 0 ).b + 2e-4 ) - log( texelFetch( B, inside( p + way ), 0 ).b + 2e-4 );
			if( kn == 1 )
				cost -= ( 230.0 + 260.0 * Bass ) * clamp( scent, -0.25, 0.25 );
			if( ks == 1 )
				cost -= ( 230.0 + 260.0 * Bass ) * clamp( scent, -0.25, 0.25 );
			for( int k = 0; k < 2; ++k )
			{
				int id = k == 0 ? n : s;
				if( kind( id ) == 2 )
				{
					float go = TAU * dice( ivec2( id, int( floor( 0.8 * Time + 0.37 * float( id ) ) ) ), 19 ).x;
					cost -= ( 22.0 + 26.0 * Mids ) * dot( ahead, vec2( cos( go ), sin( go ) ) );
				}
			}
			// What lies deep in a white cell is digested
			if( kn == 1 && ks == 2 )
				cost -= 8.0;
			if( ks == 1 && kn == 2 )
				cost += 14.0;
#else
			// Each creeps along with those around it, more so when the bass is loud
			vec2 q = vec2( p ) / float( World.y );
			vec2 stream = curl( 1.7 * q, 0.35 * Time );
			cost -= ( 3.0 + 13.0 * Bass ) * dot( ahead, stream / ( 0.6 + length( stream ) ) );
#endif
			bool whole = arcs < 1.5 && !( s > 0 && cs.z < 4.0 && kind( s ) != 2 );
			if( whole && ( cost <= 0.0 || r.y < exp( -cost / heat ) ) )
				t = n, changed = 1.0;
		}
	}
	// How deep it lies: the solution of a soap film over the cell. The colour of the kind, softened
	float deep = 0.0, tone = 0.0, smell = 0.0;
	for( int i = 0; i < 8; i += 2 )
	{
		ivec2 o = inside( p + AROUND[ i ] );
		vec4 v = texelFetch( B, o, 0 );
		deep += own( o ) == t ? 0.25 * v.r : 0.0;
		tone += 0.25 * v.g;
		smell += 0.25 * v.b;
	}
	int k = kind( t );
	deep = min( deep + 3.6 / max( t > 0 ? room( t ) : 1e5, 40.0 ), 1.6 );
#ifdef HUNT
	smell = smell * 0.99990 + ( k == 2 ? 0.02 : 0.0 );
#endif
	a = vec4( t, k, 0.0, 0.0 );
	b = vec4( t == own( p ) || Round == 0 ? mix( past.r, deep, 0.9 ) : 0.0, mix( tone, float( k ), 0.25 ), smell, changed );
}
