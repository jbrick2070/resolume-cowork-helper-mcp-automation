// SKY LANTERNS. Paper lanterns over a lake at night. The large ones carry the figures; the small ones rise behind them, each lit by its
// pitch. At midnight the rockets go up, and the lake shows everything a second time.
float body( vec2 q )//a lantern: wide above the middle, narrow at its mouth. One is as high as the paper.
{
	float y = clamp( q.y, -0.5, 0.5 ), w = 0.335 + 0.13 * sin( 1.9 * ( y + 0.42 ) ) - 0.10 * smoothstep( 0.30, 0.5, y ) * smoothstep( 0.30, 0.5, y );
	vec2 d = vec2( abs( q.x ) - w + 0.05, abs( q.y ) - 0.45 );
	return length( max( d, 0.0 ) ) + min( max( d.x, d.y ), 0.0 ) - 0.05;
}
vec3 paperOf( vec2 q, float d, float flame, float seed )
{
	float high = exp( -2.4 * length( ( q - vec2( 0.0, -0.36 ) ) * vec2( 1.0, 0.62 ) ) ), ribs = abs( fract( q.x * 3.0 + 0.5 ) - 0.5 );
	float crease = rough( q * vec2( 7.0, 4.0 ) + seed, 3 );
	vec3 col = mix( vec3( 0.62, 0.085, 0.012 ), vec3( 1.0, 0.56, 0.16 ), clamp( high * 1.5, 0.0, 1.0 ) ) * ( 0.30 + 1.25 * high ) * flame;
	col *= ( 0.80 + 0.40 * crease ) * ( 1.0 - 0.30 * smoothstep( 0.06, 0.0, ribs ) ) * ( 0.65 + 0.35 * smoothstep( 0.0, -0.10, d ) );
	return col;
}
vec3 night( vec2 p, float wide )
{
	vec3 col = mix( vec3( 0.022, 0.026, 0.060 ), vec3( 0.003, 0.005, 0.018 ), smoothstep( -0.32, 0.45, p.y ) );
	vec2 g = p * 52.0, c = floor( g ), h = hash2( c );
	col += vec3( 0.7, 0.8, 1.0 ) * step( 0.94, h.x ) * smoothstep( 0.16, 0.02, length( g - c - 0.2 - 0.6 * h ) ) * ( 0.25 + 0.35 * sin( Time * ( 1.0 + h.y ) + 9.0 * h.y ) * 0.6 + 0.2 );
	//The small ones.
	for( int layer = 0; layer < 3; ++layer )
	{
		float s = 7.5 - 2.0 * float( layer ), L = float( layer );
		vec2 q = vec2( p.x + 0.05 * sin( 0.25 * Time + L ), p.y - ( 0.016 + 0.010 * L ) * Time ) * s + 7.0 * L, o = floor( q ), k = hash2( o + 90.0 + 13.0 * L );
		if( k.x < 0.42 )
			continue;
		float row = floor( 32.0 * k.y ), loud = 0.30 + 1.1 * warmth( row, 0.22 );
		vec2 f = ( q - o - 0.30 - 0.40 * hash2( o + 5.0 ) ) * ( 3.6 + 1.6 * k.y );
		float d = body( f ), blur = 0.05 + 0.03 * ( 2.0 - L );
		col += vec3( 1.0, 0.36, 0.07 ) * loud * 0.035 * exp( -3.0 * length( f ) );
		col = mix( col, paperOf( f, d, 0.75 * loud, 9.0 * k.x ), smoothstep( blur, -blur, d ) * ( 0.55 + 0.2 * L ) );
	}
	return col;
}
void main()
{
	readClock();
	float wide = 0.5 * Size.x / Size.y, px = 1.0 / Size.y, shore = -0.335;
	vec2 s = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 ), p = s;
	bool lake = s.y < shore;
	float deep = shore - s.y;
	if( lake )
	{
		//Small waves tear the picture into strips.
		float wave = flow( vec2( s.x * 3.0, 60.0 * log( 1.0 + 7.0 * deep ) * 0.35 ) + vec2( 0.0, 0.7 * Time ), 0.3 * Time );
		p = vec2( s.x + 0.030 * wave * ( 0.25 + 3.0 * deep ), 2.0 * shore - s.y * 1.0 + 0.9 * deep + 0.030 * wave );
	}
	vec3 col = night( p, wide );
	if( party )
		col += rockets( p, wide ) * 0.9;
	//The large ones, one for each figure.
	for( int line2 = 0; line2 < 2; ++line2 )
	{
		int from = line2 * 10, n = line2 == 0 ? n1 : n2;
		if( n == 0 )
			continue;
		float all = 0.0, colon = 0.34;
		for( int i = 0; i < n; ++i )
			all += say[ from + i ] == COLON || say[ from + i ] == SPACE ? colon : 1.0;
		bool both = n2 > 0;
		float cell = min( 2.0 * wide * 0.96 / all, both ? 0.330 : 0.60 ), tall = cell * 1.18, mid = both ? ( line2 == 0 ? 0.265 : -0.115 ) : 0.075, x = -0.5 * all * cell;
		for( int i = 0; i < n; ++i )
		{
			int c = say[ from + i ];
			float room2 = ( c == COLON || c == SPACE ? colon : 1.0 ) * cell, k = float( from + i );
			vec2 at = vec2( x + 0.5 * room2, mid + 0.012 * sin( 0.7 * Time + 1.7 * k ) );
			x += room2;
			if( c == SPACE || abs( p.x - at.x ) > cell )
				continue;
			float loud = warmth( mod( 3.0 + 5.0 * k, 32.0 ), 0.25 );
			if( c == COLON )
			{
				for( int e = 0; e < 2; ++e )
				{
					float r = length( p - at - vec2( 0.0, ( e == 0 ? -0.15 : 0.15 ) * tall ) );
					col += vec3( 1.0, 0.50, 0.14 ) * ( 1.5 * smoothstep( 0.040 * cell * 1.6 + px, 0.040 * cell * 1.6 - px, r ) + 0.10 * exp( -r / cell * 14.0 ) );
				}
				continue;
			}
			bool fresh = i == n - 1 && ( lastMinute || !both || line2 == 1 ) && !party;
			//The last one is a new one every second: it comes up from below.
			float jump = fresh ? exp( -7.0 * tick ) : 0.0;
			vec2 q = rot( 0.035 * sin( 0.6 * Time + 2.1 * k ) ) * ( p - at + vec2( 0.0, 0.05 * jump ) ) / tall;
			float d = body( q ), flame = 0.44 + 0.26 * loud + 0.16 * bumps( vec2( 5.0 * Time, k ) ) + 0.40 * jump + 0.12 * Bass;
			col += vec3( 1.0, 0.36, 0.07 ) * 0.045 * flame * exp( -5.0 * max( d, 0.0 ) );
			if( d < px / tall )
			{
				vec3 paper = paperOf( q, d, flame * 1.35, 3.0 * k );
				//The figure, painted on with a broad brush and left dark, with a light edge where the paint is thin.
				vec2 f = ( q - vec2( 0.0, 0.03 ) ) / 0.60;
				float g = glyphSDF( f + vec2( 0.30, 0.5 ), c == 0 ? 24 : c ) - 0.150, dry = 0.020 * ( rough( f * vec2( 9.0, 30.0 ), 2 ) - 0.45 );
				paper = mix( paper, paper * 1.7 + vec3( 0.25, 0.10, 0.02 ), smoothstep( 0.10, 0.02, g ) );
				paper = mix( paper, vec3( 0.020, 0.006, 0.006 ), smoothstep( 0.012, -0.012, g + dry ) );
				col = mix( col, paper, smoothstep( px / tall, -px / tall, d ) );
			}
			//The fire at its mouth.
			vec2 m = q - vec2( 0.0, -0.485 );
			col += vec3( 1.0, 0.66, 0.26 ) * 1.1 * flame * exp( -dot( m * vec2( 9.0, 22.0 ), m * vec2( 9.0, 22.0 ) ) );
		}
	}
	if( lake )
	{
		col = col * vec3( 0.42, 0.50, 0.62 ) * exp( -1.2 * deep ) + vec3( 0.002, 0.006, 0.014 );
		col += vec3( 0.03, 0.045, 0.075 ) * exp( -60.0 * deep );
	}
	else
	{
		//Hills on the other side, with a few windows.
		float hill = shore + 0.040 + 0.045 * flow( vec2( p.x * 1.7, 1.0 ), 0.0 ) + 0.016 * rough( vec2( p.x * 16.0, 2.0 ), 3 );
		col = mix( col, vec3( 0.003, 0.004, 0.009 ), smoothstep( px, -px, p.y - hill ) );
		vec2 g = p * vec2( 90.0, 110.0 ), c = floor( g );
		col += vec3( 1.0, 0.62, 0.25 ) * step( 0.965, hash1( c + 7.0 ) ) * step( p.y, shore + 0.022 ) * step( max( abs( g.x - c.x - 0.5 ), abs( g.y - c.y - 0.5 ) ), 0.26 ) * 0.7;
	}
	fragColor = film( col * 0.85 );
}
