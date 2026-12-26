// MIDNIGHT TUBES. Counting tubes from before there were screens: ten wires in the shape of ten figures, one behind the other, in a
// little neon. One of them has the current. The lamps under the tubes play the music.
float tube( vec2 q, float w, float top ) { vec2 d = vec2( abs( q.x ), q.y - clamp( q.y, 0.0, top - w ) ); return length( d ) - w; }
void main()
{
	readClock();
	float wide = 0.5 * Size.x / Size.y, px = 1.0 / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	int code[ 11 ], many = 0;
	int s = int( ceil( max( Left, 0.0 ) ) ), days = s / 86400, h = s / 3600 % 24;
	if( party )
	{
		const int words[ 15 ] = int[ 15 ]( 17, 10, 25, 25, 34, 23, 14, 32, -1, -1, 34, 14, 10, 27, -1 );
		int word = int( mod( floor( -Left / 1.6 ), 3.0 ) );
		for( int i = 0; i < 5; ++i )
			if( words[ word * 5 + i ] >= 0 )
				code[ many++ ] = words[ word * 5 + i ];
	}
	else if( lastMinute )
	{
		if( s > 9 ) code[ many++ ] = s / 10;
		code[ many++ ] = s % 10;
	}
	else
	{
		if( days > 99 ) code[ many++ ] = days / 100;
		if( days > 9 ) code[ many++ ] = days / 10 % 10;
		if( days > 0 ) { code[ many++ ] = days % 10; code[ many++ ] = COLON; }
		if( days > 0 || h > 0 ) { code[ many++ ] = h / 10; code[ many++ ] = h % 10; code[ many++ ] = COLON; }
		code[ many++ ] = s / 60 % 60 / 10;
		code[ many++ ] = s / 60 % 10;
		code[ many++ ] = COLON;
		if( many < 10 ) { code[ many++ ] = s % 60 / 10; code[ many++ ] = s % 10; }
		else --many;//With so many days there is no room for seconds.
	}
	float all = 0.0;
	for( int i = 0; i < many; ++i )
		all += code[ i ] == COLON ? 0.36 : 1.0;
	float cell = min( 2.0 * wide * 0.95 / all, 0.46 ), W = 0.44 * cell, tall = min( cell * 1.72, 0.70 ), base = -0.5 * tall - 0.02;
	bool below = p.y < base - 0.055;//The table is polished: below its edge the picture stands on its head.
	vec2 m = p;
	if( below )
		m.y = 2.0 * ( base - 0.055 ) - p.y + 0.004 * flow( p * vec2( 30.0, 90.0 ), 0.0 );
	//Behind: a dark room with a rack, out of focus.
	vec3 col = vec3( 0.006, 0.007, 0.012 ) + vec3( 0.020, 0.012, 0.008 ) * smoothstep( 0.6, -0.2, length( p * vec2( 0.6, 1.0 ) ) );
	for( int i = 0; i < 12; ++i )
	{
		vec2 g = hash2( vec2( float( i ), 9.0 ) ), c = vec2( ( 2.0 * g.x - 1.0 ) * wide, 0.05 + 0.42 * g.y );
		float loud = warmth( 2.0 + 2.4 * float( i ), 0.2 );
		col += mix( vec3( 0.9, 0.08, 0.03 ), vec3( 0.05, 0.55, 0.30 ), step( 0.6, fract( 9.0 * g.y ) ) ) * smoothstep( 0.030, 0.022, length( m - c ) ) * ( 0.03 + 0.20 * loud );
	}
	float x = -0.5 * all * cell, heat = 0.0;
	vec3 lampAll = vec3( 0 );
	for( int i = 0; i < many; ++i )
	{
		float room2 = ( code[ i ] == COLON ? 0.36 : 1.0 ) * cell;
		vec2 q = m - vec2( x + 0.5 * room2, base );
		x += room2;
		float row = mod( 3.0 + 6.0 * float( i ), 32.0 ), loud = warmth( row, 0.16 );
		vec3 lamp = mix( vec3( 0.02, 0.20, 1.0 ), vec3( 0.75, 0.05, 0.85 ), float( i ) / float( max( many - 1, 1 ) ) );
		if( party )
			lamp = seaOf( 0.08 * float( i ) + 0.06 * Time );
		if( code[ i ] == COLON )
		{
			float on = 0.55 + 0.45 * smoothstep( 1.0, 0.0, tick );
			for( int k = 0; k < 2; ++k )
			{
				float r = length( q - vec2( 0.0, tall * ( k == 0 ? 0.30 : 0.58 ) ) );
				col += vec3( 1.0, 0.24, 0.035 ) * on * ( 2.0 * smoothstep( 0.024 * cell * 2.0 + px, 0.024 * cell * 2.0 - px, r ) + 0.0009 / ( 0.0012 + r * r ) * 0.35 );
			}
			continue;
		}
		if( abs( q.x ) > cell * 1.6 )
			continue;
		float g = tube( q, W, tall );
		//Light from below into the glass, and onto the table.
		col += lamp * ( 0.02 + 0.55 * loud ) * exp( -6.5 * length( vec2( q.x, q.y + 0.03 ) * vec2( 1.0, 0.8 ) ) / cell * 0.42 ) * 0.42;
		vec2 f = ( q - vec2( 0.0, 0.5 * ( tall - W * 0.45 ) + 0.005 ) ) / ( cell * 0.86 );//figure space: as high as 1
		if( g < 0.0 )
		{
			col *= 0.62;
			//The mesh before the figures.
			vec2 c = f * vec2( 22.0, 22.0 );
			c.x += 0.5 * mod( floor( c.y ), 2.0 );
			vec2 e = abs( fract( c ) - 0.5 );
			float mesh = smoothstep( 0.40, 0.48, max( e.x, e.y ) );
			col = mix( col, vec3( 0.030, 0.026, 0.024 ), 0.5 * mesh * step( abs( f.x ), 0.40 ) * step( abs( f.y ), 0.66 ) );
			//The wires that are off: thin, and each at its own depth.
			vec2 lean = vec2( 0.012, 0.004 ) * ( q.x / W + 0.3 );
			for( int k = 1; k < 4; ++k )
			{
				int other = ( code[ i ] + 3 * k ) % 10;
				float w = abs( glyphSDF( f / 1.02 + vec2( 0.30, 0.5 ) + lean * float( k ) * 3.0, other == 0 ? 24 : other ) ) - 0.010;
				col = mix( col, vec3( 0.050, 0.036, 0.030 ), 0.55 * smoothstep( 0.010, 0.0, w ) );
			}
		}
		//The one that is on. When it changes the old one still glows for a moment.
		float d = glyphSDF( f / 1.02 + vec2( 0.30, 0.5 ), code[ i ] == 0 ? 24 : code[ i ] ), run = 0.93 + 0.07 * bumps( vec2( Time * 9.0, float( i ) ) );
		float strike = ( i == many - 1 || party ) ? exp( -6.0 * tick ) : 0.0, power = run * ( 1.0 + 0.22 * Bass + 0.35 * strike ) * smoothstep( 0.0, 0.05, tick + ( i == many - 1 ? 0.0 : 1.0 ) );
		float core = smoothstep( 0.088 + 1.5 * px / cell, 0.060, d );
		vec3 neon = vec3( 1.0, 0.24, 0.030 );
		col += neon * power * ( 0.55 * exp( -max( d - 0.05, 0.0 ) * 13.0 ) + 0.10 * exp( -max( d, 0.0 ) * 3.6 ) ) * ( g < 0.0 ? 1.0 : 0.45 );
		col = mix( col, vec3( 1.0, 0.44, 0.115 ) * 2.3 * power, core * 0.96 );
		if( g < 0.0 )
		{
			//Glass: rims, a window, the tip on top.
			float rim = exp( g / W * 13.0 );
			col += ( vec3( 0.12, 0.16, 0.24 ) + 0.55 * neon * 0.30 * power + lamp * 0.5 * loud ) * rim * 0.75;
			float at = q.x / W;
			col += vec3( 0.42, 0.52, 0.70 ) * 0.17 * smoothstep( 0.05, 0.0, abs( at + 0.70 ) - 0.045 ) * smoothstep( 0.02, 0.10, q.y ) * smoothstep( tall - W * 0.5, tall - W * 1.1, q.y );
		}
		float tip = length( ( q - vec2( 0.0, tall + 0.012 * cell ) ) * vec2( 1.0, 0.55 ) ) - 0.030 * cell;
		col += vec3( 0.12, 0.14, 0.18 ) * smoothstep( 0.006, 0.0, abs( tip ) );
		//The socket.
		vec2 b = abs( q - vec2( 0.0, -0.028 ) ) - vec2( W * 1.06, 0.028 );
		float socket = max( b.x, b.y );
		vec3 bakelite = vec3( 0.022, 0.014, 0.011 ) * ( 1.0 + 1.5 * smoothstep( 0.6, 0.0, abs( q.x / W + 0.4 ) ) ) + neon * 0.035 * power * smoothstep( -0.03, 0.0, q.y ) + lamp * loud * 0.28 * smoothstep( -0.012, 0.0, q.y );
		col = mix( col, bakelite, smoothstep( px, -px, socket ) );
	}
	if( below )
	{
		float deep = base - 0.055 - p.y;
		col *= 0.42 * exp( -5.0 * deep );
		float grain = rough( vec2( p.x * 5.0, p.y * 90.0 ), 4 );
		col += vec3( 0.035, 0.014, 0.007 ) * grain * exp( -2.5 * deep );
	}
	col *= 1.08 - 0.35 * dot( p, p );
	fragColor = film( col * 0.95 );
}
