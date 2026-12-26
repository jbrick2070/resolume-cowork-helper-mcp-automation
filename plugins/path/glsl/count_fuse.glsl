// LONG FUSE. A cord lies round a brass plate, three times, and burns. Three times round takes a minute, and
// then a new one is laid. The last one ends at midnight. The sparks fly as far as the bass is strong.
float roundBox( vec2 p, vec2 b, float r ) { vec2 d = abs( p ) - b + r; return length( max( d, 0.0 ) ) + min( max( d.x, d.y ), 0.0 ) - r; }
const float GAP = 0.064, TURNS = 3.0;
void main()
{
	readClock();
	float wide = 0.5 * Size.x / Size.y, px = 1.0 / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 ), plate = vec2( max( wide - 0.245, 0.10 ), 0.255 );
	float rest = party ? 0.0 : mod( Left, 60.0 ) / 60.0 * TURNS;
	if( !party && Left >= 60.0 && rest == 0.0 )
		rest = TURNS;
	//Where on the cord is this place? How far outside, and how far round.
	float d = roundBox( p, plate, 0.09 ), a = fract( atan( p.y / plate.y, p.x / plate.x ) / TAU + 0.25 ), u = ( d - 0.034 ) / GAP - a, turn = clamp( floor( u + 0.5 ), 0.0, TURNS - 1.0 );
	float across = ( u - turn ) * GAP, along = turn + a, loop = 4.0 * ( plate.x + plate.y + 2.0 * GAP * along ) * 0.93;
	//The burning end.
	float ha = fract( rest ), ht = min( floor( rest ), TURNS ), lo = 0.2, hi = 3.0;
	float angle = ( ha - 0.25 ) * TAU;
	vec2 dir = vec2( cos( angle ) * plate.x, sin( angle ) * plate.y );
	for( int i = 0; i < 14; ++i )
	{
		float m = 0.5 * ( lo + hi );
		if( ( roundBox( dir * m, plate, 0.09 ) - 0.034 ) / GAP - ha > ht ) hi = m; else lo = m;
	}
	vec2 head = dir * lo;
	float live = party ? 0.0 : 1.0, spit = 0.55 + 0.75 * Bass + 0.25 * bumps( vec2( Time * 17.0, 1.0 ) );
	//The table: old boards.
	float board = floor( p.y * 5.2 + 0.3 ), by = fract( p.y * 5.2 + 0.3 );
	vec2 w = vec2( p.x * 1.3 + 9.0 * hash1( vec2( board, 1.0 ) ), p.y * 5.2 );
	float ring = 0.5 + 0.5 * sin( 34.0 * ( w.y + 0.16 * flow( w * vec2( 1.6, 1.0 ), 0.0 ) ) + 6.0 * flow( w * vec2( 1.2, 0.5 ), 0.0 ) ), grain = rough( w * vec2( 9.0, 60.0 ), 3 );
	vec3 wood = mix( vec3( 0.060, 0.026, 0.012 ), vec3( 0.17, 0.082, 0.036 ), 0.35 * ring + 0.65 * grain ) * ( 0.75 + 0.5 * hash1( vec2( board, 4.0 ) ) );
	wood *= smoothstep( 0.0, 0.035, by ) * smoothstep( 1.0, 0.975, by ) * 0.85 + 0.15;
	float h = 0.10 * grain + 0.10 * ring;
	vec3 stuff = wood;
	//Scorched where it has burnt.
	bool cord = d > 0.0 && u > -0.6 && u < TURNS - 0.4 && turn >= 0.0;
	float burnt = cord ? smoothstep( 0.0, 0.02, ( along - rest ) * loop ) : 0.0;
	if( cord )
	{
		stuff *= 1.0 - 0.72 * burnt * exp( -across * across * 2600.0 );
		float thick = 0.0125, c = abs( across ) / thick;
		//Its shade, then a braid of two threads.
		stuff *= 1.0 - 0.45 * ( 1.0 - burnt ) * smoothstep( 2.2, 0.6, abs( across + 0.006 ) / thick );
		if( c < 1.0 && burnt < 0.5 )
		{
			float q = along * loop * 46.0, braid = abs( fract( q + 0.55 * across / thick ) - 0.5 ) + 0.0, other = abs( fract( q - 0.55 * across / thick + 0.5 ) - 0.5 );
			float red = step( other, braid ) * step( 0.5, fract( 0.25 * q ) );
			stuff = mix( vec3( 0.50, 0.44, 0.33 ), vec3( 0.50, 0.035, 0.022 ), red ) * ( 0.55 + 0.7 * max( braid, other ) );
			h = 1.1 * sqrt( 1.0 - c * c ) + 0.35 * max( braid, other );
		}
		else if( burnt > 0.5 )
		{
			float ash = smoothstep( 0.55, 0.75, rough( vec2( along * loop * 90.0, across * 160.0 ), 3 ) + 0.35 * exp( -across * across * 9000.0 ) );
			stuff = mix( stuff, vec3( 0.20, 0.175, 0.150 ), 0.8 * ash );
		}
	}
	//The plate: brass, with the figures cut out and light behind them.
	float cut = 9.0;
	if( d < 0.012 )
	{
		h = 0.7 * smoothstep( 0.010, -0.004, d );
		cut = clockAt( p, plate - vec2( 0.045, 0.040 ) );
		float brushed = rough( vec2( p.x * 5.0, p.y * 420.0 ), 3 );
		stuff = mix( stuff, vec3( 0.52, 0.31, 0.085 ) * ( 0.55 + 0.7 * brushed ), smoothstep( px, -px, d ) );
		h -= 0.6 * smoothstep( 0.003, -0.003, cut );
		h -= 0.25 * smoothstep( 0.004, 0.0, abs( d + 0.016 ) );
		vec2 s = abs( p ) - plate + 0.034;
		float screw = length( s ) - 0.010;
		stuff = mix( stuff, vec3( 0.30, 0.20, 0.08 ) * ( 0.7 + 0.6 * step( 0.0022, abs( dot( s, vec2( 0.8, 0.6 ) ) ) ) ), smoothstep( px, -px, screw ) );
	}
	vec2 slope = clamp( slopeBefore() * Size.y * 0.010, -1.8, 1.8 );
	vec3 n = normalize( vec3( -slope, 1.0 ) ), eye = vec3( 0, 0, 1 ), room = normalize( vec3( -0.5, 0.75, 0.55 ) );
	float metal = smoothstep( px, -px, d );
	vec3 col = stuff * ( vec3( 0.20, 0.23, 0.32 ) * ( 0.25 + 0.75 * max( dot( n, room ), 0.0 ) ) );
	col += vec3( 0.30, 0.34, 0.42 ) * 0.35 * shine( n, room, eye, mix( 0.6, 0.38, metal ) );
	vec3 to = vec3( head - p, 0.055 ), warm = vec3( 1.0, 0.60, 0.24 );
	float r2 = dot( to, to );
	vec3 tl = to / sqrt( r2 );
	col += stuff * warm * live * spit * 0.11 * max( dot( n, tl ), 0.0 ) / ( r2 + 0.006 );
	col += warm * live * spit * 0.10 * shine( n, tl, eye, mix( 0.55, 0.30, metal ) ) / ( r2 + 0.05 ) * mix( 0.25, 1.0, metal );
	//Light through the cut figures. In the last ten seconds it grows with each one.
	float urge = party ? 1.0 : lastMinute ? mix( 0.55, 1.0, smoothstep( 60.0, 0.0, Left ) ) : 0.55, strike = lastMinute ? exp( -4.0 * tick ) : 0.0;
	vec3 inside = mix( vec3( 1.0, 0.70, 0.30 ), vec3( 1.0, 0.86, 0.60 ), strike ) * ( 1.0 + 0.7 * strike + 0.25 * Bass ) * ( 1.1 + 0.8 * urge );
	col = mix( col, vec3( 0.03, 0.012, 0.004 ), smoothstep( 0.0075 + px, 0.0075 - px, cut ) );
	col = mix( col, inside, smoothstep( px, -px, cut ) );
	//The spark itself, and what flies from it.
	vec2 q = p - head;
	float r = length( q );
	col += live * spit * ( vec3( 1.0, 0.86, 0.62 ) * 0.00055 / ( 0.00008 + r * r ) * smoothstep( 0.22, 0.0, r ) + warm * 0.05 * exp( -r * 11.0 ) );
	if( r < 0.42 )
		for( int i = 0; i < 26; ++i )
		{
			float k = float( i ), life = 0.30 + 0.45 * hash1( vec2( k, 3.0 ) ), t = Time / life + hash1( vec2( k, 5.0 ) ), id = floor( t ), age = ( t - id ) * life;
			vec2 g = hash2( vec2( k, mod( id, 512.0 ) ) );
			float fly = ( 0.18 + 0.55 * g.y ) * ( 0.55 + 0.8 * Bass );
			vec2 v = vec2( cos( TAU * g.x ), sin( TAU * g.x ) ), c = v * fly * ( 1.0 - exp( -3.0 * age ) ) / 1.6, e = c * 0.82;
			vec2 z = q - e, ee = c - e;
			float s = length( z - ee * clamp( dot( z, ee ) / max( dot( ee, ee ), 1e-6 ), 0.0, 1.0 ) );
			col += live * mix( vec3( 1.0, 0.85, 0.55 ), vec3( 1.0, 0.30, 0.05 ), age / life ) * 1.6 * smoothstep( 0.0022, 0.0004, s ) * ( 1.0 - age / life );
		}
	//Smoke along the way it came.
	col += vec3( 0.055, 0.058, 0.065 ) * live * smoothstep( 0.35, 0.9, rough( p * 4.0 + vec2( 0.2 * Time, -0.35 * Time ), 4 ) + 0.5 * exp( -7.0 * length( q - vec2( 0.03, 0.10 ) ) ) ) * exp( -4.5 * length( q - vec2( 0.03, 0.12 ) ) );
	if( party )
		col = col * 0.55 + rockets( p, wide ) * ( 1.0 - 0.75 * metal );
	fragColor = film( col * 0.95, h );
}
