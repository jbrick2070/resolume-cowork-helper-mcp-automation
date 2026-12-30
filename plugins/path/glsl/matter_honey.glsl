// HONEYCOMB. Wax walls, the lamp behind them, and honey. The bees fill a cell with what they hear: every cell has a pitch, and
// its honey stands as high as that pitch has sounded and glows with it. A few cells are closed with a lid of wax.
vec4 combAt( vec2 p )// xy = the place in the cell, zw = which cell. The cells are one wide from wall to wall.
{
	const vec2 s = vec2( 1.0, 1.7320508 );
	vec4 c = floor( vec4( p, p - vec2( 0.5, 0.8660254 ) ) / s.xyxy ) + 0.5;
	vec4 h = vec4( p - c.xy * s, p - ( c.zw + 0.5 ) * s );
	return dot( h.xy, h.xy ) < dot( h.zw, h.zw ) ? vec4( h.xy, c.xy ) : vec4( h.zw, c.zw + 0.5 );
}
float wallAt( vec2 q ) { q = abs( q ); return 0.5 - max( dot( q, vec2( 0.5, 0.8660254 ) ), q.x ); }
//A bee from above, looking to the right. x = body, y = wings, z = how far along the body.
vec3 beeAt( vec2 q, float beat )
{
	float tail = length( ( q + vec2( 0.20, 0.0 ) ) / vec2( 0.27, 0.13 ) ) - 1.0, chest = length( ( q - vec2( 0.09, 0.0 ) ) / vec2( 0.13, 0.12 ) ) - 1.0, head = length( ( q - vec2( 0.245, 0.0 ) ) / vec2( 0.065, 0.085 ) ) - 1.0;
	vec2 w = vec2( q.x, abs( q.y ) );
	vec2 a = rot( 2.35 + 0.25 * beat ) * ( w - vec2( 0.09, 0.07 ) );
	float wing = length( ( a - vec2( 0.19, 0.0 ) ) / vec2( 0.20, 0.065 ) ) - 1.0;
	vec2 l = w - vec2( 0.09, 0.10 );
	float leg = 1.0;
	for( int i = -1; i <= 1; ++i )
	{
		vec2 d = normalize( vec2( 0.75 * float( i ), 1.0 ) );
		float along = clamp( dot( l, d ), 0.0, 0.14 );
		leg = min( leg, length( l - d * along ) / 0.011 - 1.0 );
	}
	return vec3( min( min( tail, min( chest, head ) ), leg ), wing, q.x );
}
void main()
{
	vec2 s = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float far = 1.0 / max( 1.0 + 0.16 * s.x, 0.3 );
	vec2 p = rot( -0.16 ) * s * far * 5.4 + vec2( 0.10 * Time, 3.0 + 0.4 * sin( 0.07 * Time ) );
	float px = 5.4 * far / Size.y;
	vec4 c = combAt( p );
	vec2 q = c.xy, h = hash2( c.zw * 2.0 + 60.0 );
	//The wax is never quite even.
	float wall = wallAt( q + 0.018 * vec2( flow( p * 3.0, 0.0 ), flow( p * 3.0 + 5.0, 0.0 ) ) ), thick = 0.050 + 0.012 * bumps( p * 6.0 );
	float row = floor( 30.0 * h.x ) + 1.0, now = warmth( row, 0.14 ), full = 0.30 + 0.55 * h.y + 0.35 * warmth( row, 0.9 );
	bool lid = hash1( c.zw * 2.0 + 90.0 ) < 0.13;
	vec3 lamp = normalize( vec3( -0.45 + 0.25 * sin( 0.13 * Time ), 0.62, 0.65 ) ), eye = vec3( 0, 0, 1 );
	float day = 0.72 + 0.4 * rough( p * 0.35 + 0.08 * Time, 2 );

	//Down in the cell: the walls run together towards the bottom, where the honey stands.
	float deep = clamp( ( wall - thick ) / ( 0.5 - thick ), 0.0, 1.0 );
	vec2 out2 = q / max( length( q ), 1e-3 );
	float level = smoothstep( 1.0 - full - 0.05, 1.0 - full + 0.05, deep );
	vec3 amber = mix( vec3( 0.95, 0.33, 0.012 ), vec3( 0.78, 0.17, 0.004 ), h.y );
	vec3 waxed = vec3( 0.40, 0.16, 0.030 ) * ( 0.16 + 0.55 * max( dot( normalize( vec3( -out2 * 0.9, 0.5 ) ), lamp ), 0.0 ) ) * ( 1.0 - 0.75 * deep );
	waxed += vec3( 0.9, 0.30, 0.03 ) * 0.10 * day * ( 1.0 + 2.6 * now );//Light comes through the wall from the next cell.
	//The honey: a skin that bulges, a lamp in it, bubbles, and the light from behind, more of it where it is thin.
	vec2 bulge = q * 1.5 + 0.05 * vec2( flow( q * 4.0 + h * 9.0, 0.5 * Time ), flow( q * 4.0 + 3.0 + h * 9.0, 0.5 * Time ) ) + 0.10 * now * sin( 26.0 * length( q ) - 11.0 * Time ) * out2;
	vec3 n = normalize( vec3( bulge, 1.0 ) );
	vec3 honey = pow( amber, vec3( 1.0 + 0.7 * deep ) ) * day * ( 0.30 + 1.9 * now ) * ( 0.75 + 0.5 * dot( q, vec2( 0.5, -0.8 ) ) + 0.25 * deep );
	honey += vec3( 1.0, 0.9, 0.7 ) * ( shine( n, lamp, eye, 0.30 ) * 0.5 + 0.35 * smoothstep( 0.06, 0.03, length( q - vec2( -0.12, 0.17 ) ) ) );
	vec2 b = q * 9.0 + h * 20.0, bc = floor( b );
	float bubble = length( b - bc - 0.5 - 0.25 * ( hash2( bc ) - 0.5 ) ) - 0.13 * step( 0.86, hash1( bc + 7.0 ) );
	honey += vec3( 1.0, 0.7, 0.25 ) * 0.35 * smoothstep( 0.05, 0.0, abs( bubble ) ) * step( 0.86, hash1( bc + 7.0 ) );
	vec3 col = mix( waxed, honey, level );
	if( lid )
	{
		float hh = rough( p * 9.0, 4 );
		vec3 ln = normalize( vec3( ( vec2( rough( p * 9.0 + vec2( 0.05, 0 ), 4 ), rough( p * 9.0 + vec2( 0, 0.05 ), 4 ) ) - hh ) * -9.0 + 0.9 * q, 1.0 ) );
		col = vec3( 0.50, 0.25, 0.07 ) * ( 0.14 + 0.75 * max( dot( ln, lamp ), 0.0 ) ) * ( 0.75 + 0.4 * hh ) + vec3( 0.9, 0.4, 0.06 ) * 0.5 * now;
	}
	//The rim of the wall, rounded, seen from above.
	float up = clamp( wall / thick, 0.0, 1.0 );
	vec2 side = -vec2( dFdx( wall ), dFdy( wall ) ) / max( length( vec2( dFdx( wall ), dFdy( wall ) ) ), 1e-6 );
	vec3 rn = normalize( vec3( -side * up * 1.1 + 0.5 * ( vec2( bumps( p * 24.0 ), bumps( p * 24.0 + 5.0 ) ) - 0.5 ), 1.0 ) );
	vec3 rim = mix( vec3( 0.62, 0.33, 0.09 ), vec3( 0.36, 0.14, 0.022 ), rough( p * 3.0, 3 ) ) * ( 0.22 + 0.85 * max( dot( rn, lamp ), 0.0 ) ) + 0.25 * shine( rn, lamp, eye, 0.5 );
	rim += vec3( 1.0, 0.45, 0.07 ) * 0.40 * now * up;
	col = mix( rim, col, smoothstep( thick - px, thick + px, wall ) );
	col *= 0.55 + 0.45 * smoothstep( thick - 0.01, thick + 0.12, wall + 0.15 * step( wall, thick ) );

	//Bees at work. They walk from cell to cell and stop when it is quiet.
	for( int i = 0; i < 5; ++i )
	{
		float k = float( i ), t = 0.05 * Time + 3.7 * k + 0.02 * sin( 1.7 * Time + k );
		vec2 home = vec2( ( mod( 0.8 * k + 0.5, 4.0 ) - 2.0 ) * 0.42, 0.22 * sin( 2.4 * k + 1.0 ) );
		vec2 a = home + vec2( 0.24 * sin( 1.9 * t + k ), 0.17 * sin( 2.7 * t + 2.0 * k ) );
		vec2 v = vec2( 0.24 * 1.9 * cos( 1.9 * t + k ), 0.17 * 2.7 * cos( 2.7 * t + 2.0 * k ) );
		float turn = atan( v.y, v.x ) + 0.25 * sin( 9.0 * Time + k ) * warmth( 5.0 * k + 4.0, 0.2 );
		vec2 g = rot( turn ) * ( s - a ) * 4.6 ;
		g = vec2( dot( s - a, vec2( cos( turn ), sin( turn ) ) ), dot( s - a, vec2( -sin( turn ), cos( turn ) ) ) ) * 4.6;
		if( dot( g, g ) > 0.6 )
			continue;
		vec3 bee = beeAt( g, sin( 40.0 * Time ) * step( 0.25, heard( 5.0 * k + 4.0, 0.0 ) ) ), shade = beeAt( g - vec2( 0.05, -0.07 ), 0.0 );
		col *= 1.0 - 0.55 * smoothstep( 0.35, -0.3, shade.x );
		float hair = 0.10 * ( bumps( g * vec2( 60.0, 90.0 ) ) - 0.3 ), e = 4.6 / Size.y;
		float w = length( vec2( beeAt( g + vec2( e, 0.0 ), 0.0 ).x, beeAt( g + vec2( 0.0, e ), 0.0 ).x ) - beeAt( g, 0.0 ).x );
		w = max( w, 1e-6 );//Far from the bee nothing changes: two equal edges are anything.
		float band = smoothstep( 0.35, 0.65, 0.5 + 0.5 * sin( 38.0 * bee.z + 1.0 ) );
		vec3 coat = bee.z < -0.03 ? mix( vec3( 0.045, 0.026, 0.016 ), vec3( 0.72, 0.36, 0.05 ), band ) : bee.z < 0.20 ? vec3( 0.42, 0.24, 0.07 ) * ( 0.6 + bumps( g * 70.0 ) ) : vec3( 0.03, 0.02, 0.02 );
		if( min( min( length( ( g + vec2( 0.20, 0.0 ) ) / vec2( 0.27, 0.13 ) ), length( ( g - vec2( 0.09, 0.0 ) ) / vec2( 0.13, 0.12 ) ) ), length( ( g - vec2( 0.245, 0.0 ) ) / vec2( 0.065, 0.085 ) ) ) > 1.0 ) coat = vec3( 0.05, 0.025, 0.012 );
		float round2 = clamp( -bee.x, 0.0, 1.0 );
		coat *= 0.30 + 1.0 * sqrt( round2 ) * ( 0.8 + 0.5 * dot( normalize( g + 1e-4 ), vec2( -0.4, 0.6 ) ) );
		coat += 0.30 * smoothstep( 0.75, 1.0, round2 );
		col = mix( col, coat, smoothstep( w, -w, bee.x + hair * step( 0.0, 0.2 - bee.z ) ) );
		float wing = smoothstep( 0.03, -0.03, bee.y );
		col = mix( col, col * 0.75 + vec3( 0.30, 0.27, 0.20 ) * ( 0.4 + 0.6 * smoothstep( 0.12, 0.0, abs( bee.y + 0.15 ) ) ), 0.65 * wing );
	}
	col *= 1.12 - 0.5 * dot( s, s );
	fragColor = film( col * 0.95 );
}
