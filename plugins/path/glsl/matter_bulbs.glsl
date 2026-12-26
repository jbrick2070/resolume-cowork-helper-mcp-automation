// FILAMENT. Old bulbs on their cords before a brick wall. A wire needs time to get hot and time to cool down, so what one sees is
// the last half second of its pitch: red first, then gold. The wall is lit by nothing else.
const int N = 7;
float along( vec2 p, vec2 a, vec2 b ) { vec2 d = b - a; return length( p - a - d * clamp( dot( p - a, d ) / dot( d, d ), 0.0, 1.0 ) ); }
float bulbAt( vec2 q )// The glass: a ball that runs into a neck. The cap is at y = 0.19.
{
	q.x = abs( q.x );
	float ball = length( q + vec2( 0.0, 0.035 ) ) - 0.125;
	float neck = max( q.x - 0.045, abs( q.y - 0.12 ) - 0.06 );
	float k = 0.085, h = clamp( 0.5 + 0.5 * ( neck - ball ) / k, 0.0, 1.0 );
	return mix( neck, ball, h ) - k * h * ( 1.0 - h );
}
vec3 place( int i, float wide )
{
	float k = float( i ), x = ( k - 3.0 ) / 3.0 * ( wide - 0.17 );
	float swing = 0.045 * sin( 0.8 * Time + 1.9 * k ) * ( 0.4 + 0.8 * warmth( 3.0, 0.5 ) );
	float drop = 0.02 + 0.13 * sin( 2.4 * k + 0.6 );
	return vec3( x + swing * ( 0.7 - drop ), drop, swing );
}
void main()
{
	float wide = 0.5 * Size.x / Size.y, px = 1.0 / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float heat[ N ];
	vec3 where[ N ];
	for( int i = 0; i < N; ++i )
	{
		float row = 1.0 + 4.6 * float( i );
		heat[ i ] = 0.30 + 0.62 * sqrt( 0.5 * ( warmth( row, 0.22 ) + warmth( row + 2.0, 0.22 ) ) );
		where[ i ] = place( i, wide );
	}
	//The wall. Bricks, no two alike, mortar between them, and old whitewash that has come off.
	vec2 w = p * vec2( 4.6, 13.0 ) + vec2( 0.0, 0.3 );
	float line = floor( w.y );
	w.x += 0.5 * mod( line, 2.0 ) + 0.06 * ( hash1( vec2( line, 3.0 ) ) - 0.5 );
	vec2 id = floor( w ), f = w - id, size2 = vec2( 1.0 / 4.6, 1.0 / 13.0 );
	vec2 in2 = min( f, 1.0 - f ) * size2;
	float ragged = 0.0035 * ( rough( p * 70.0, 3 ) - 0.45 ), edge = min( in2.x, in2.y ) - 0.0042 + ragged;
	float face = smoothstep( 0.0, 0.005, edge ), h = 0.006 * face * ( 0.7 + 0.6 * hash1( id ) ) + 0.0045 * rough( p * 46.0 + 9.0 * hash2( id ), 5 );
	vec2 slope = clamp( slopeBefore() * Size.y * 0.02, -1.5, 1.5 );
	vec3 brick = mix( vec3( 0.16, 0.042, 0.022 ), vec3( 0.32, 0.105, 0.050 ), hash1( id + 8.0 ) ) * ( 0.55 + 0.9 * rough( p * 30.0 + id, 4 ) );
	brick = mix( vec3( 0.13, 0.115, 0.10 ), brick, face );
	brick = mix( brick, vec3( 0.36, 0.33, 0.29 ) * ( 0.7 + 0.5 * rough( p * 50.0, 3 ) ), 0.8 * smoothstep( 0.50, 0.58, rough( p * 3.2 + 4.0, 5 ) ) );
	vec3 col = brick * vec3( 0.010, 0.013, 0.024 );
	for( int i = 0; i < N; ++i )
	{
		vec3 to = vec3( where[ i ].xy - vec2( 0.0, 0.035 ) - p, 0.17 );
		float r2 = dot( to, to );
		vec3 n = normalize( vec3( -slope, 1.0 ) );
		float l = max( dot( n, to / sqrt( r2 ) ), 0.0 );
		col += brick * ember( heat[ i ] ) * l * 0.020 * heat[ i ] / ( r2 + 0.004 );
		//The bulb's own shade and cord on the wall.
	}
	for( int i = 0; i < N; ++i )
	{
		vec2 q = p - where[ i ].xy;
		q = rot( where[ i ].z * 1.6 ) * q;
		vec3 glow = ember( heat[ i ] );
		float cord = abs( q.x ) - 0.0042;
		if( q.y > 0.26 )
		{
			float twist = 0.6 + 0.4 * sin( ( q.y * 260.0 + q.x * 420.0 ) );
			col = mix( col, vec3( 0.045, 0.028, 0.016 ) * twist + glow * 0.02, smoothstep( px, -px, cord ) );
		}
		//Light in the air round it.
		float r = length( q + vec2( 0.0, 0.035 ) );
		col += glow * heat[ i ] * ( 0.020 / ( 0.03 + r * r * 9.0 ) ) * 0.12;
		if( r > 0.36 )
			continue;
		//The brass cap: a thread, a shoulder.
		vec2 c = q - vec2( 0.0, 0.215 );
		float cap = max( abs( c.x ) - 0.043 + 0.012 * smoothstep( 0.03, 0.055, c.y ), abs( c.y ) - 0.048 );
		float thread = sin( c.y * 330.0 + c.x * 14.0 );
		vec3 cn = normalize( vec3( c.x / 0.046, 0.35 * thread, 0.75 ) );
		vec3 brass = vec3( 0.42, 0.24, 0.075 ) * ( 0.05 + 0.5 * dot( max( dot( cn, normalize( vec3( -0.6, 0.35, 0.7 ) ) ), 0.0 ), max( dot( cn, normalize( vec3( -0.6, 0.35, 0.7 ) ) ), 0.0 ) ) ) + vec3( 0.8, 0.5, 0.2 ) * glow * 0.06 * max( -cn.y + 0.5, 0.0 );
		brass += vec3( 1.0, 0.8, 0.5 ) * 0.25 * smoothstep( 0.90, 1.0, dot( cn, normalize( vec3( -0.45, 0.2, 0.85 ) ) ) );
		//The glass. It bends the wall a little, holds a window, and shines at its rim.
		float g = bulbAt( q );
		if( g < 0.0 )
		{
			float rim = exp( g * 62.0 ), rim2 = exp( g * 20.0 );
			col *= 1.0 - 0.45 * rim2;
			col += glow * ( 0.16 * rim + 0.030 * rim2 ) + vec3( 0.12, 0.15, 0.20 ) * 0.10 * rim;
			vec2 win = ( q - vec2( -0.052, 0.015 ) ) / vec2( 0.020, 0.036 );
			win.x += 0.35 * win.y * win.y;
			col += vec3( 0.40, 0.52, 0.75 ) * 0.10 * smoothstep( 1.0, 0.9, max( abs( win.x ), abs( win.y ) ) ) * smoothstep( 0.04, 0.10, abs( win.x ) );
			col += vec3( 0.40, 0.52, 0.75 ) * 0.05 * smoothstep( 0.012, 0.0, abs( length( q - vec2( 0.0, -0.035 ) ) - 0.108 ) ) * smoothstep( 0.3, 1.0, dot( normalize( q + vec2( 0.0, 0.035 ) ), vec2( 0.6, -0.8 ) ) );
		}
		//Inside: a stem of glass, two posts, and the wire that goes up and down between two rings of hooks.
		float stem = max( abs( q.x ) - 0.010 - 0.010 * smoothstep( 0.05, 0.16, q.y ), abs( q.y - 0.105 ) - 0.06 );
		col += ( vec3( 0.05, 0.06, 0.07 ) + 0.05 * glow ) * smoothstep( 0.006, 0.0, abs( stem ) );
		float posts = min( along( q, vec2( 0.0, 0.05 ), vec2( 0.0, -0.105 ) ), min( along( q, vec2( 0.012, 0.15 ), vec2( 0.055, 0.055 ) ), along( q, vec2( -0.012, 0.15 ), vec2( -0.055, 0.055 ) ) ) );
		col = mix( col, vec3( 0.035, 0.030, 0.028 ) + 0.10 * glow, smoothstep( 0.0016 + px, 0.0016 - px, posts ) * 0.8 );
		float turn = 0.25 * Time + 1.3 * float( i ), wire = 1e9;
		vec2 last = vec2( 0 );
		for( int k = 0; k <= 12; ++k )
		{
			float a = TAU * float( k ) / 12.0 + turn;
			vec2 at = vec2( ( k % 2 == 0 ? 0.058 : 0.040 ) * sin( a ), ( k % 2 == 0 ? 0.052 : -0.098 ) + 0.010 * cos( a ) );
			if( k > 0 )
				wire = min( wire, along( q, last, at ) );
			last = at;
		}
		float broad = 0.0011 + 0.0011 * heat[ i ];
		col = mix( col, ember( heat[ i ] * 1.12 ) * 2.6 + vec3( 0.05, 0.02, 0.01 ), smoothstep( broad + px, broad - px * 0.5, wire ) );
		col += glow * heat[ i ] * ( 0.40 * exp( -wire * 260.0 ) + 0.05 * exp( -wire * 45.0 ) );
		col = mix( col, brass, smoothstep( px, -px, cap ) );
	}
	col *= 1.1 - 0.5 * dot( p / wide * 0.6, p / wide * 0.6 );
	fragColor = film( col * 0.9, h * 50.0 );
}
