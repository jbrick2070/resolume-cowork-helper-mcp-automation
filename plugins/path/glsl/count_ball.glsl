// MIRROR BALL. It hangs from a cable and comes down for a minute; on the last evening of the year it touches the floor at midnight.
// Behind it a wall of lamps says how long that is. Every little mirror throws a spot on the wall, and every belt of them has its pitch.
void main()
{
	readClock();
	float wide = 0.5 * Size.x / Size.y, px = 1.0 / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	bool broad = wide > 0.62;//On a tall picture the ball hangs above the figures.
	float fall = party ? 1.0 : 1.0 - mod( Left, 60.0 ) / 60.0, R = broad ? 0.165 : 0.120;
	fall = party ? 1.0 : fall;
	vec2 ball = broad ? vec2( wide - 0.255, mix( 0.40, -0.27, fall ) ) : vec2( 0.0, mix( 0.44, 0.20, fall ) );
	vec2 mid = broad ? vec2( -0.235, 0.015 ) : vec2( 0.0, -0.17 ), box = broad ? vec2( max( wide - 0.285, 0.15 ), 0.36 ) : vec2( wide * 0.94, 0.26 );
	float turn = 0.22 * Time;
	//The wall: black boards, and on them lamps in rows.
	const float GRID = 0.0185;
	vec2 cell = floor( p / GRID ), c = ( cell + 0.5 ) * GRID, f = ( p - c ) / GRID;
	vec3 col = vec3( 0.010, 0.010, 0.016 ) * ( 0.7 + 0.6 * rough( p * vec2( 2.0, 40.0 ), 3 ) );
	float d = clockAt( c - mid, box ), strike = lastMinute ? exp( -4.5 * tick ) : 0.0;
	float lit = smoothstep( 0.35 * GRID, -0.25 * GRID, d ), r = length( f );
	vec3 tone = party ? 0.35 + 0.65 * seaOf( 0.6 * c.x + 0.4 * c.y - 0.12 * Time ) : mix( vec3( 1.0, 0.60, 0.22 ), vec3( 1.0, 0.86, 0.64 ), strike );
	float idle = 0.006 + 0.030 * heard( mod( cell.y + 40.0, 32.0 ), clamp( abs( c.x - ball.x ) * 0.55, 0.0, 0.95 ) );
	float glass = smoothstep( 0.42, 0.34, r );
	col = mix( col, vec3( 0.013, 0.012, 0.014 ) * ( 1.0 + 1.2 * smoothstep( 0.30, 0.0, length( f - vec2( -0.12, 0.14 ) ) ) ), glass );
	float bright = lit * ( 1.15 + 0.30 * Bass + 0.6 * strike );
	col += tone * ( bright * ( 1.9 * glass * smoothstep( 0.45, 0.05, r ) + 0.10 ) + idle * ( 1.0 - lit ) * glass );
	//Spots: a net of them that turns, spread by the distance from the ball.
	vec2 v = p - ball;
	float far = length( v );
	vec3 beam = normalize( vec3( v, 0.42 ) );
	beam.xz = rot( turn ) * beam.xz;
	float lat = asin( clamp( beam.y, -1.0, 1.0 ) ), belt = floor( lat * 11.0 ), many = max( floor( 30.0 * cos( ( belt + 0.5 ) / 11.0 ) ), 3.0 );
	float lon = atan( beam.x, beam.z ) / TAU * many, id = floor( lon );
	vec2 g = vec2( fract( lon ) - 0.5, fract( lat * 11.0 ) - 0.5 );
	float soft = 0.05 + 0.10 * far, spot = smoothstep( 0.22 + soft, 0.22 - soft, max( abs( g.x ), abs( g.y ) ) ) * step( 0.35, hash1( vec2( id, belt + 60.0 ) ) );
	float loud = warmth( mod( belt * 5.0 + 90.0, 32.0 ), 0.17 );
	vec3 hue = 0.30 + 0.70 * seaOf( hash1( vec2( belt, id ) ) * ( party ? 1.0 : 0.25 ) + 0.55 + 0.03 * Time );
	col += hue * spot * ( 0.035 + 0.55 * loud * loud + ( party ? 0.10 : 0.0 ) ) * ( 0.25 + 0.9 * exp( -1.1 * far ) ) * ( 1.0 - 0.80 * lit ) * smoothstep( R, R + 0.10, far );
	//The floor and what shines in it.
	if( p.y < -0.435 )
	{
		float deep = -0.435 - p.y;
		col = col * 0.25 + vec3( 0.02, 0.018, 0.022 ) + tone * 0.05 * exp( -9.0 * deep ) + vec3( 0.5, 0.6, 0.8 ) * 0.10 * exp( -14.0 * abs( p.x - ball.x ) ) * smoothstep( 0.3, 1.0, fall );
	}
	//The cable and the ball.
	if( p.y > ball.y && abs( p.x - ball.x ) < 0.02 )
		col = mix( col, vec3( 0.09, 0.09, 0.10 ) * ( 0.6 + 0.5 * sin( p.y * 700.0 + p.x * 900.0 ) ), smoothstep( 0.0022 + px, 0.0022 - px, abs( p.x - ball.x ) ) );
	vec2 cap = abs( v - vec2( 0.0, R + 0.006 ) ) - vec2( 0.020, 0.012 );
	col = mix( col, vec3( 0.16, 0.16, 0.17 ), smoothstep( px, -px, max( cap.x, cap.y ) ) );
	if( far < R + px )
	{
		vec3 n = vec3( v / R, sqrt( max( 1.0 - far * far / ( R * R ), 0.0 ) ) ), q = n;
		q.xz = rot( turn ) * q.xz;
		float la = asin( clamp( q.y, -1.0, 1.0 ) ), row = floor( la * 7.6 ), count = max( floor( 24.0 * cos( ( row + 0.5 ) / 7.6 ) ), 3.0 ), lo = atan( q.x, q.z ) / TAU * count, k = floor( lo );
		vec2 h = hash2( vec2( k + 60.0, row + 20.0 ) ), tile = abs( vec2( fract( lo ), fract( la * 7.6 ) ) - 0.5 );
		//A mirror is flat: all of it looks the same way.
		float a0 = ( k + 0.5 ) / count * TAU, l0 = ( row + 0.5 ) / 7.6;
		vec3 flat2 = vec3( sin( a0 ) * cos( l0 ), sin( l0 ), cos( a0 ) * cos( l0 ) );
		flat2.xz = rot( -turn ) * flat2.xz;
		flat2 = normalize( flat2 + 0.10 * vec3( h - 0.5, 0.0 ) );
		vec3 back = reflect( vec3( 0, 0, -1 ), flat2 );
		float beat = warmth( mod( row * 5.0 + 90.0, 32.0 ), 0.17 );
		vec3 seen = mix( vec3( 0.012, 0.013, 0.020 ), vec3( 0.10, 0.12, 0.17 ), smoothstep( -0.4, 0.9, back.y ) );
		seen += vec3( 1.0, 0.92, 0.80 ) * 3.2 * pow( max( dot( back, normalize( vec3( -0.5, 0.65, 0.57 ) ) ), 0.0 ), 26.0 );
		seen += vec3( 0.25, 0.45, 1.0 ) * 2.2 * pow( max( dot( back, normalize( vec3( 0.75, 0.30, 0.55 ) ) ), 0.0 ), 20.0 );
		seen += tone * 0.55 * smoothstep( 0.25, 0.8, -back.x ) * smoothstep( 0.6, 0.0, abs( back.y ) );
		seen += ( 0.30 + 0.70 * seaOf( h.x + 0.05 * Time ) ) * beat * ( 0.35 + 1.6 * step( 0.7, h.y ) );
		seen *= smoothstep( 0.49, 0.43, max( tile.x, tile.y ) ) * 0.93 + 0.07;
		seen *= 0.35 + 0.65 * n.z;
		col = mix( col, seen, smoothstep( R + px, R - px, far ) );
	}
	col += ( party ? tone : vec3( 0.8, 0.9, 1.0 ) ) * 0.018 / ( 0.05 + far * far * 6.0 ) * ( 0.25 + Bass ) * 0.5;
	if( party )
		for( int layer = 0; layer < 2; ++layer )//Paper in the air.
		{
			float s = 13.0 + 6.0 * float( layer );
			vec2 q = p * s + vec2( 0.6 * sin( 0.7 * Time + float( layer ) ), ( 1.5 + 0.5 * float( layer ) ) * Time ), o = floor( q ), h = hash2( o + 31.0 * float( layer ) );
			vec2 e = rot( TAU * h.x + 2.0 * Time * ( h.y - 0.5 ) ) * ( q - o - 0.5 - 0.3 * ( h - 0.5 ) );
			float flip = 0.25 + 0.75 * abs( cos( 3.0 * Time * ( 0.5 + h.y ) + TAU * h.x ) );
			e.y /= flip;
			col = mix( col, ( 0.15 + 0.85 * seaOf( h.x * 3.0 ) ) * ( 0.25 + 0.55 * flip ), step( h.y, 0.42 ) * smoothstep( 0.03, -0.03, max( abs( e.x ) - 0.16, abs( e.y ) - 0.09 ) ) );
		}
	fragColor = film( col * 0.82 );
}
