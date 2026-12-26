// FOUR JULIA SETS, each made of something: the same rule, z to z squared plus c, and a lamp over it.
// The way to the edge gives the slope, so the endless detail is a relief that light can fall on. A beat goes round by round
// down into it: what happened a moment ago is one turn deeper now.
vec2 mul( vec2 a, vec2 b ) { return vec2( a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x ); }
vec2 over( vec2 a, vec2 b ) { return vec2( dot( a, b ), a.y * b.x - a.x * b.y ) / dot( b, b ); }
vec2 logc( vec2 a ) { return vec2( 0.5 * log( dot( a, a ) ), atan( a.y, a.x ) ); }
vec2 expc( vec2 a ) { return exp( a.x ) * vec2( cos( a.y ), sin( a.y ) ); }
struct Edge { float round2, away, trap, turn; vec2 slope; bool inside; };
Edge follow( vec2 z, vec2 dz, vec2 c, vec2 still, int limit )
{
	//z is kept as the way from a point that stays where it is: small ways stay exact however small they are.
	Edge e;
	e.trap = 1e9;
	e.inside = true;
	vec2 w = still + z;
	int i = 0;
	for( ; i < limit; ++i )
	{
		dz = 2.0 * mul( w, dz );
		z = mul( z, 2.0 * still + z );
		w = still + z;
		e.trap = min( e.trap, dot( w, w ) );
		if( dot( w, w ) > 4096.0 )
		{
			e.inside = false;
			break;
		}
	}
	float l = length( w );
	e.round2 = float( i ) + 1.0 - log2( log2( max( l, 1.001 ) ) );
	e.away = l * log( max( l, 1.001 ) ) / max( length( dz ), 1e-30 );
	vec2 u = over( w, dz );
	e.slope = u / max( length( u ), 1e-30 );
	e.turn = atan( w.y, w.x ) / TAU + 0.5;
	return e;
}
float open;//How far this place is from anything fine, in pixels.
vec3 look( vec2 p, float px )
{
	vec3 lamp = normalize( vec3( cos( 0.21 * Time + 2.0 ), 0.55 + 0.3 * sin( 0.17 * Time ), 0.80 ) ), eye = vec3( 0, 0, 1 );
#if defined( DEEP )
	//DEEP ZOOM. Near a point that stays where it is, the set repeats itself, smaller and turned, for ever. One step of that is one
	//turn of a spiral, so the fall never ends and never has to jump back.
	vec2 c = vec2( -0.7746, 0.1242 );
	vec2 q = vec2( 1.0, 0.0 ) - 4.0 * c, root = expc( 0.5 * logc( q ) ), still = 0.5 * ( vec2( 1.0, 0.0 ) - root ), k = 2.0 * still, turn = logc( k );
	float depth = fract( 0.055 * Time );
	const float STEPS = 2.0;//The spiral has two kinds of arms, so two steps bring it back.
	vec2 w = mul( p * 0.040, expc( -turn * STEPS * depth ) );
	//How ways grow there, exactly to the fourth order: the start is already far down.
	vec2 k2 = mul( k, k ), a2 = over( vec2( 1.0, 0.0 ), k2 - k ), a3 = over( 2.0 * a2, mul( k2, k ) - k ), a4 = over( 2.0 * a3 + mul( a2, a2 ), mul( k2, k2 ) - k );
	vec2 z = w + mul( mul( w, w ), a2 + mul( w, a3 + mul( w, a4 ) ) );
	vec2 dz = mul( vec2( 1.0, 0.0 ) + mul( w, 2.0 * a2 + mul( w, 3.0 * a3 + 4.0 * mul( w, a4 ) ) ), 0.040 * expc( -turn * STEPS * depth ) );
	Edge e = follow( z, dz, c, still, 300 );
	float rounds = e.round2, sunk = STEPS * depth, gone = STEPS * floor( 0.055 * Time );
#elif defined( LACE )
	vec2 c = vec2( -0.8350, 0.2321 ) + 0.0020 * vec2( cos( 0.11 * Time ), sin( 0.13 * Time ) );
#elif defined( FROST )
	vec2 c = vec2( 0.0, 1.0 ) + 0.010 * vec2( sin( 0.10 * Time ), cos( 0.13 * Time ) );
#else
	vec2 c = vec2( -0.7463, 0.1102 ) + 0.0016 * vec2( cos( 0.12 * Time ), sin( 0.09 * Time ) );
#endif
#if !defined( DEEP )
	//Ways are counted from the point that stays where it is, as above.
	vec2 root = expc( 0.5 * logc( vec2( 1.0, 0.0 ) - 4.0 * c ) ), still = 0.5 * ( vec2( 1.0, 0.0 ) + root );
#if defined( LACE )
	float size = 1.45;
	vec2 z0 = rot( 0.02 * Time + 0.4 ) * p * size;
	Edge e = follow( z0 - still, rot( 0.02 * Time + 0.4 ) * vec2( size, 0.0 ), c, still, 180 );
#elif defined( FROST )
	float size = 1.75;
	vec2 z0 = p * size + vec2( 0.0, 0.05 );
	Edge e = follow( z0 - still, vec2( size, 0.0 ), c, still, 120 );
#else
	float size = 1.18;
	vec2 z0 = rot( 0.5 + 0.015 * Time ) * p * size;
	Edge e = follow( z0 - still, rot( 0.5 + 0.015 * Time ) * vec2( size, 0.0 ), c, still, 220 );
#endif
	float rounds = e.round2, sunk = 0.0, gone = 0.0;
#endif
	float away = e.away / px;//in pixels
	open = e.inside ? 0.0 : away;
	vec3 col;
#if defined( LACE )
	//CORAL LACE. White coral on the floor of a warm sea, light from the waves above playing over it.
	float in2 = e.inside ? 1.0 : exp( -0.0022 * away * 1080.0 * px );
	float deep = clamp( e.away * 30.0, 0.0, 1.0 );
	vec2 sea = p * 5.0 + 0.6 * vec2( flow( p * 2.0, 0.6 * Time ), flow( p * 2.0 + 5.0, 0.6 * Time ) );
	vec4 net = cellsAt( sea, 1.0, 1.1 * Time );
	float play = exp( -9.0 * net.y ) * 0.9 + 0.35;
	float up = 1.0 - smoothstep( 0.0, 1.0, deep );
	vec3 n = normalize( vec3( ( e.inside ? vec2( 0 ) : e.slope ) * ( 0.25 + 1.5 * up ), 0.75 ) );
	float ring = heard( floor( mod( rounds, 32.0 ) ), 0.02 * rounds );
	vec3 sand = mix( vec3( 0.003, 0.030, 0.050 ), vec3( 0.008, 0.095, 0.115 ), rough( p * 3.0, 4 ) ) * ( 0.55 + 0.9 * play );
	sand *= 0.35 + 0.65 * smoothstep( 0.0, 0.10, e.away );//The coral's own shade.
	vec3 coral = mix( vec3( 0.55, 0.060, 0.045 ), vec3( 0.85, 0.42, 0.30 ), smoothstep( 6.0, 40.0, rounds ) );
	coral *= ( 0.16 + 0.95 * max( dot( n, lamp ), 0.0 ) ) * ( 0.65 + 0.6 * play );
	coral += vec3( 1.0, 0.45, 0.20 ) * 0.9 * ring * up + 0.2 * shine( n, lamp, eye, 0.45 );
	if( e.inside )
		coral = vec3( 0.012, 0.055, 0.080 ) * ( 0.6 + play ) + vec3( 0.5, 0.9, 0.8 ) * 0.05 * exp( -14.0 * e.trap );
	col = mix( sand, coral, e.inside ? 1.0 : smoothstep( 0.022, 0.010, e.away ) );
#elif defined( FROST )
	//DENDRITE. Ice on a window at night. The rule draws the same twig that ice draws. The street outside is out of focus,
	//and the frost creeps out while it is quiet and draws back a little from the bass.
	vec3 street = vec3( 0.004, 0.007, 0.018 ) + vec3( 0.010, 0.018, 0.05 ) * smoothstep( -0.5, 0.5, p.y );
	for( int i = 0; i < 13; ++i )
	{
		vec2 h = hash2( vec2( float( i ), 77.0 ) ), at = vec2( 1.9 * h.x - 0.95, 0.62 * h.y - 0.42 );
		float r = 0.055 + 0.05 * h.y, d = length( p - at - 0.01 * vec2( sin( 0.2 * Time + 9.0 * h.x ), 0.0 ) );
		vec3 lampColor = i % 4 == 0 ? vec3( 1.0, 0.10, 0.04 ) : i % 4 == 1 ? vec3( 1.0, 0.50, 0.12 ) : i % 4 == 2 ? vec3( 0.12, 0.65, 0.40 ) : vec3( 1.0, 0.68, 0.32 );
		street += lampColor * ( 0.05 + 0.42 * warmth( 2.0 + 2.2 * float( i ), 0.2 ) ) * smoothstep( r, r * 0.86, d ) * ( 0.75 + 0.5 * smoothstep( 0.6 * r, r, d ) );
	}
	vec2 q0 = rot( 2.5 ) * ( p - vec2( 0.55, 0.12 ) ) * 2.6;
	Edge e2 = follow( q0 - still, rot( 2.5 ) * vec2( 2.6, 0.0 ), c, still, 90 );
	if( e2.inside || ( !e.inside && e2.away < e.away ) )
		e = e2, rounds = e2.round2, away = e2.away / px, open = away;
	float reach = 0.046 * ( 1.25 - 0.55 * Bass ), body = e.inside ? 1.0 : smoothstep( reach, 0.0, e.away ), twig = e.inside ? 1.0 : smoothstep( 1.6, 0.2, away );
	float feather = pow( 0.5 + 0.5 * cos( TAU * ( 12.0 * e.turn + rounds ) ), 6.0 );
	vec3 n = normalize( vec3( e.slope * ( 0.9 + 0.5 * feather ) + 0.35 * ( vec2( bumps( p * 160.0 ), bumps( p * 160.0 + 7.0 ) ) - 0.5 ), 0.55 ) );
	vec3 ice = vec3( 0.30, 0.52, 0.85 ) * ( 0.10 + 0.55 * max( dot( n, lamp ), 0.0 ) ) + street * 0.8;
	ice += vec3( 0.85, 0.95, 1.0 ) * ( 0.9 * shine( n, lamp, eye, 0.38 ) + 0.65 * twig );
	ice += vec3( 0.55, 0.75, 1.0 ) * 0.9 * heard( floor( 31.0 * e.turn ), 0.05 * rounds ) * body;
	float mist = 0.26 * smoothstep( 0.35, 0.80, rough( p * 5.0, 5 ) + 0.55 * exp( -7.0 * e.away ) );//The rest of the pane is only misted.
	col = mix( street, vec3( 0.045, 0.080, 0.16 ) + street * 0.35, mist );
	col = mix( col, ice, body * ( 0.45 + 0.55 * max( twig, feather ) ) );
	vec2 g = p * 170.0, gc = floor( g );
	float star = step( 0.985, hash1( gc ) ) * body * pow( 0.5 + 0.5 * sin( 2.0 * Time + TAU * hash1( gc + 3.0 ) ), 12.0 );
	col += vec3( 0.9, 0.97, 1.0 ) * star * ( 0.6 + 2.0 * Highs ) * smoothstep( 0.5, 0.1, length( g - gc - 0.5 ) );
#else
	//SEAHORSE and DEEP ZOOM. Enamel between golden wires: every round is a field of its own colour, melted glass, higher at the wire.
	float field = floor( rounds ), f = rounds - field, tone = field - sunk;//The fields keep their place, their colours change without a jump.
	//Too narrow to be seen as fields: only gold is left.
	float wideOne = e.away / px;
	float ring = heard( 1.0 + mod( ( field + gone ) * 3.0, 29.0 ), min( 0.028 * ( rounds - sunk ), 0.9 ) );
#if defined( DEEP )
	vec3 glaze = mix( vec3( 0.005, 0.020, 0.16 ), vec3( 0.35, 0.010, 0.075 ), 0.5 + 0.5 * sin( TAU * tone / 26.0 ) );
	glaze = mix( glaze, vec3( 0.0, 0.17, 0.19 ), 0.6 * smoothstep( 0.2, 0.9, 0.5 + 0.5 * sin( TAU * tone / 26.0 + 2.4 ) ) );
#else
	vec3 glaze = mix( vec3( 0.0, 0.065, 0.14 ), vec3( 0.0, 0.23, 0.20 ), 0.5 + 0.5 * sin( 0.21 * field ) );
	glaze = mix( glaze, vec3( 0.32, 0.028, 0.020 ), smoothstep( 0.55, 0.95, sin( 0.21 * field + 2.6 ) ) );
#endif
	//The wire runs where one round ends. Its breadth is in pixels, but it never closes the field.
	float slopeOf = px / max( e.away, px * 0.2 ) * 1.0, wire = min( f, 1.0 - f ) / max( slopeOf, 1e-5 );//Pixels to the next wire, roughly.
	float broad = clamp( 0.0018 / px, 1.0, 5.0 );
	float gold = max( smoothstep( broad + 0.8, broad - 0.8, wire ), smoothstep( 5.0, 1.0, wideOne ) );
	vec3 n = normalize( vec3( e.slope * ( 0.55 * ( f - 0.5 ) * 2.0 ), 1.0 ) );
	float speck = rough( 9.0 * vec2( cos( TAU * e.turn ), sin( TAU * e.turn ) ) + vec2( 3.0 * f, 5.0 * f ) + 7.0 * mod( field + gone, 64.0 ), 4 );
	vec3 enamel = 0.40 * glaze * ( 0.25 + 0.7 * max( dot( n, lamp ), 0.0 ) ) * ( 0.25 + 1.5 * speck ) * ( 0.45 + 0.75 * sin( 3.1416 * f ) ) * ( 0.7 + 4.0 * ring );
	enamel += vec3( 1.0, 0.95, 0.9 ) * 0.10 * shine( n, lamp, eye, 0.30 ) + 0.004 * vec3( 0.5, 0.7, 1.0 );
	vec3 gn = normalize( vec3( e.slope * ( 0.8 + 0.4 * sin( 3.0 * rounds ) ), 0.7 ) );
	float worn = 0.35 + 0.65 * smoothstep( 0.0, 1.0, sin( 0.55 * ( rounds - sunk ) ) * 0.5 + 0.5 );
	vec3 metal = vec3( 0.62, 0.27, 0.045 ) * worn * ( 0.05 + 0.60 * pow( max( dot( gn, lamp ), 0.0 ), 3.0 ) ) + vec3( 1.0, 0.68, 0.28 ) * ( 0.35 * shine( gn, lamp, eye, 0.40 ) + 0.45 * ring );
	col = mix( enamel, metal, gold );
	if( e.inside )
		col = vec3( 0.004, 0.005, 0.012 ) + vec3( 1.0, 0.60, 0.20 ) * 0.10 * exp( -18.0 * e.trap );
#endif
	return col;
}
void main()
{
	float px = 1.0 / Size.y;
	//Four looks for every pixel, two now and two in the next frame. Where nothing is fine, one is enough.
	vec4 before = textureLod( Past, uv, 0.0 );
	bool other = before.a > 0.5;
	vec3 sum = vec3( 0 );
	float looks = 0.0;
	for( int s = other ? 2 : 0; looks < 2.0; ++s )
	{
		vec2 jitter = ( vec2( float( ( s * 2 + 1 ) % 4 ), float( s ) ) + 0.5 ) * 0.25 - 0.5;
		vec3 c = look( ( gl_FragCoord.xy + jitter - 0.5 * Size ) / Size.y, px );
		sum += c / ( 1.0 + max( c.r, max( c.g, c.b ) ) );//So one bright quarter does not outshine the other three.
		looks += 1.0;
		if( open > 9.0 )
			break;
	}
	sum /= looks;
	sum /= 1.0 - min( max( sum.r, max( sum.g, sum.b ) ), 0.95 );
	vec2 s = gl_FragCoord.xy / Size - 0.5;
	fragColor = film( sum * ( 1.1 - 0.9 * dot( s, s ) ), other ? 0.0 : 1.0 );
	fragColor.rgb = mix( before.rgb, fragColor.rgb, 0.45 );
}
