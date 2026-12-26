// Heart muscle: every point is a piece of muscle that fires, contracts and has to rest. The equations are those of Aliev and Panfilov (1996).
// Calm music: beats that sweep across. Loud music: sparks in tissue that still rests, and the waves curl up into spirals.
// A: the voltage, how tired it is, how tense, the heart trace (lowest row). B: the way of the fibres.
layout( location = 0 ) out vec4 a;
layout( location = 1 ) out vec4 b;

float fibre( vec2 q ) { return 0.55 + 0.9 * sin( 1.3 * q.x + 0.4 ) * cos( 1.1 * q.y ) + 0.5 * flow( 1.1 * q + 3.0, 0.0 ); }
float volt( ivec2 p ) { return texelFetch( A, inside( p ), 0 ).r; }

void main()
{
	ivec2 p = ivec2( gl_FragCoord.xy );
	vec2 q = gl_FragCoord.xy / float( World.y );
	float th = fibre( q );
	b = vec4( cos( th ), sin( th ), 0.0, 0.0 );
	if( Round == 0 )
	{
		a = vec4( 0.0 );
		return;
	}
	vec4 was = texelFetch( A, p, 0 );
	float u = was.r, v = was.g;
	float n = volt( p + ivec2( 0, 1 ) ), s = volt( p - ivec2( 0, 1 ) ), e = volt( p + ivec2( 1, 0 ) ), w = volt( p - ivec2( 1, 0 ) );
	float ne = volt( p + ivec2( 1, 1 ) ), nw = volt( p + ivec2( -1, 1 ) ), se = volt( p + ivec2( 1, -1 ) ), sw = volt( p - ivec2( 1, 1 ) );
	const float ALONG = 1.5, ACROSS = 0.45;                 // it conducts better along the fibres
	float c = cos( th ), si = sin( th );
	float xx = ACROSS + ( ALONG - ACROSS ) * c * c, yy = ACROSS + ( ALONG - ACROSS ) * si * si, xy = ( ALONG - ACROSS ) * c * si;
	float spread = xx * ( e + w - 2.0 * u ) + yy * ( n + s - 2.0 * u ) + 0.5 * xy * ( ne + sw - nw - se );
	const float K = 8.0, EDGE = 0.13, DT = 0.055;
	float rest = 0.002 + 0.2 * v / ( u + 0.3 );
	float du = spread - K * u * ( u - EDGE ) * ( u - 1.0 ) - u * v;
	float dv = rest * ( -v - K * u * ( u - EDGE - 1.0 ) );
	u += DT * du;
	v += DT * dv;
	const int PER = 14;                                     // rounds in a sixtieth of a second
	// The pacemaker, top left. The bass lets it beat faster
	float beat = fract( Time * 0.62 );
	if( beat < 0.05 && distance( q, vec2( 0.12, 0.80 ) ) < 0.05 )
		u = max( u, 0.95 );
	// Sparks: where the muscle still rests on one side, a wave can only run to the other, and it curls
	if( Round % ( PER * 8 ) == 0 )
	{
		int now = Round / ( PER * 8 );
		vec2 r = dice( ivec2( now, 3 ), 23 ), at = vec2( float( World.x ) / float( World.y ), 1.0 ) * ( 0.06 + 0.88 * dice( ivec2( now, 5 ), 29 ) );
		if( r.x < 0.75 * Highs * Highs + 0.45 * Mids * Mids && distance( q, at ) < 0.055 && v < 1.35 )
			u = max( u, 0.95 );
	}
	// After a long storm the heart finds its beat again
	if( fract( Time / 38.0 ) > 0.994 )
		v = max( v, 1.9 * u + 0.2 );
	float tense = mix( was.b, max( u, 0.0 ), u > was.b ? 0.004 : 0.0012 );
	// The trace: what two electrodes on the skin would see. One column for every sixtieth of a second
	float trace = was.a;
	if( p.y == 0 && p.x == ( Round / PER ) % World.x && Round % PER == 0 )
	{
		trace = 0.0;
		for( int j = 0; j < 9; ++j )
			for( int i = 0; i < 16; ++i )
			{
				ivec2 o = ivec2( ( vec2( i, j ) + 0.5 ) / vec2( 16.0, 9.0 ) * vec2( World ) );
				trace += ( volt( o - ivec2( 7, -7 ) ) - volt( o + ivec2( 7, -7 ) ) ) / 14.0;
			}
	}
	a = vec4( clamp( u, -0.1, 1.2 ), clamp( v, 0.0, 4.0 ), tense, trace );
}
