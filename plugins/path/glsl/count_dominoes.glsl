// SIXTY STONES. A ring of dominoes round the figures, one for every second. Each second one falls against the next; when the minute is
// over they all stand up again. The ones that still stand light up from below, each at its pitch.
float roundBox( vec2 p, vec2 b, float r ) { vec2 d = abs( p ) - b + r; return length( max( d, 0.0 ) ) + min( max( d.x, d.y ), 0.0 ) - r; }
//Where stone k stands on the ring, and which way the ring goes there.
vec4 stand( float k, vec2 b, float r )
{
	vec2 in2 = b - r;
	float round2 = 0.5 * 3.14159 * r, all = 4.0 * ( in2.x + in2.y + round2 ), s = mod( ( k + 0.5 ) / 60.0, 1.0 ) * all;
	//Clockwise from the top.
	float legs[ 9 ] = float[ 9 ]( in2.x, round2, 2.0 * in2.y, round2, 2.0 * in2.x, round2, 2.0 * in2.y, round2, in2.x );
	int leg = 0;
	for( ; leg < 8 && s > legs[ leg ]; ++leg )
		s -= legs[ leg ];
	if( leg == 0 ) return vec4( s, b.y, 1, 0 );
	if( leg == 2 ) return vec4( b.x, in2.y - s, 0, -1 );
	if( leg == 4 ) return vec4( in2.x - s, -b.y, -1, 0 );
	if( leg == 6 ) return vec4( -b.x, -in2.y + s, 0, 1 );
	if( leg == 8 ) return vec4( -in2.x + s, b.y, 1, 0 );
	float a = s / r;
	vec2 c = leg == 1 ? in2 : leg == 3 ? vec2( in2.x, -in2.y ) : leg == 5 ? -in2 : vec2( -in2.x, in2.y );
	float from = leg == 1 ? 0.25 * TAU : leg == 3 ? 0.0 : leg == 5 ? -0.25 * TAU : -0.5 * TAU;
	vec2 e = vec2( cos( from - a ), sin( from - a ) );
	return vec4( c + r * e, e.y, -e.x );
}
void main()
{
	readClock();
	float wide = 0.5 * Size.x / Size.y, px = 1.0 / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 ), b = vec2( wide - 0.095 * min( 1.0, wide / 0.22 ), 0.405 );//Narrow and upright: less margin.
	float r = min( 0.17, 0.8 * min( b.x, b.y ) ), gone = party ? 0.0 : 60.0 - Minute;//how many seconds of this minute are over
	if( !party && gone >= 60.0 )
		gone = 0.0;
	//Felt.
	vec3 felt = vec3( 0.010, 0.048, 0.042 ) * ( 0.65 + 0.7 * rough( p * 240.0, 2 ) ) * ( 0.8 + 0.4 * rough( p * 5.0, 3 ) );
	vec3 col = felt * ( 1.25 - 1.3 * dot( p / vec2( wide, 0.5 ) * 0.62, p / vec2( wide, 0.5 ) * 0.62 ) );
	float ringLength = 4.0 * ( b.x + b.y - 2.0 * r + 0.5 * 3.14159 * r ), pitch = ringLength / 60.0, thick = min( 0.30 * pitch, 0.013 ), half2 = 0.048, tall = min( pitch * 1.55, 0.085 );
	vec3 lamp = normalize( vec3( -0.55, 0.60, 0.62 ) );
	//Only the stones that can reach this place are looked at.
	float near = abs( roundBox( p, b, r ) );
	vec3 glow = vec3( 0 ), over = vec3( 0 );
	float shade = 0.0, cover = 0.0;
	if( near < 0.20 )
		for( int i = 0; i < 60; ++i )
		{
			float k = float( i );
			vec4 s = stand( k, b, r );
			vec2 v = p - s.xy;
			if( dot( v, v ) > 0.045 )
				continue;
			vec2 q = vec2( dot( v, s.zw ), dot( v, vec2( -s.w, s.z ) ) );//along the ring, across it
			//It falls in a third of a second, slowly at first, and stops against the next one.
			float t = gone - k, up = smoothstep( 0.0, 1.0, ( k / 60.0 * 0.5 + 0.35 - gone ) * 5.0 );
			float lean = party ? 0.42 * smoothstep( 0.15, 0.85, warmth( mod( 0.5 * k, 32.0 ), 0.18 ) ) : clamp( t * t * 9.0, 0.0, 1.0 ) * step( 0.0, t );

			lean = party ? lean : max( lean, gone < 1.2 ? up : 0.0 );
			float a = lean * 1.22, top = tall * sin( a ), deep = thick * cos( a );
			float row = mod( 0.5 * k + 1.0, 32.0 ), loud = warmth( row, 0.15 );
			vec3 tone = party ? 0.30 + 0.70 * seaOf( k / 60.0 + 0.05 * Time ) : mix( vec3( 1.0, 0.42, 0.10 ), vec3( 1.0, 0.78, 0.42 ), k / 60.0 );
			glow += tone * ( 0.10 + 1.1 * loud ) * ( 1.0 - 0.85 * lean ) * exp( -dot( q * vec2( 1.0, 0.7 ), q * vec2( 1.0, 0.7 ) ) * 900.0 ) * 0.35;
			//The shade, longest while it stands.
			vec2 away = -vec2( dot( lamp.xy, s.zw ), dot( lamp.xy, vec2( -s.w, s.z ) ) ) * tall * mix( 0.95, 0.25, lean );
			float g = clamp( dot( q, away ) / max( dot( away, away ), 1e-6 ), 0.0, 1.0 );
			shade = max( shade, 0.62 * smoothstep( 0.012, -0.004, roundBox( q - away * g - vec2( 0.5 * top * lean, 0.0 ), vec2( thick + 0.5 * top, half2 ), 0.004 ) ) );
			//The stone from above: its upper edge, and, when it lies, its face.
			vec2 z = q - vec2( 0.5 * top, 0.0 );
			float d = roundBox( z, vec2( deep + 0.5 * top, half2 ), 0.0045 );
			if( d < px )
			{
				float face = clamp( ( z.x + deep + 0.5 * top ) / max( 2.0 * deep + top, 1e-4 ), 0.0, 1.0 ), edge = smoothstep( -0.006, 0.0, d );
				vec3 ivory = vec3( 0.74, 0.68, 0.55 ) * ( 0.88 + 0.2 * rough( vec2( z.y * 60.0, k + z.x * 200.0 ), 3 ) );
				float light = mix( 0.95, 0.62 + 0.45 * lamp.z, lean ) - 0.30 * edge;
				vec3 stone = ivory * light;
				if( lean > 0.3 )
				{
					//Pips, and the line between the two halves.
					vec2 h = vec2( ( face - 0.5 ) * 2.0, z.y / half2 );
					float line2 = abs( h.y ) - 0.035;
					int many = 1 + int( 5.99 * hash1( vec2( k, h.y > 0.0 ? 1.0 : 2.0 ) ) );
					vec2 u = vec2( h.x * 1.25, ( abs( h.y ) - 0.5 ) * 2.5 );
					float pip = 9.0;
					if( many % 2 == 1 ) pip = length( u );
					if( many > 1 ) pip = min( pip, min( length( u - 0.55 ), length( u + 0.55 ) ) );
					if( many > 3 ) pip = min( pip, min( length( u - vec2( 0.55, -0.55 ) ), length( u - vec2( -0.55, 0.55 ) ) ) );
					if( many > 5 ) pip = min( pip, min( length( u - vec2( 0.0, 0.55 ) ), length( u - vec2( 0.0, -0.55 ) ) ) );
					stone = mix( stone, vec3( 0.035, 0.028, 0.030 ), smoothstep( 0.3, 0.8, lean ) * max( smoothstep( 0.02, 0.0, line2 ), smoothstep( 0.24, 0.17, pip ) ) );
				}
				stone += tone * loud * ( 1.0 - lean ) * 0.55;
				over = mix( over, stone, smoothstep( px, -px, d ) );
				cover = max( cover, smoothstep( px, -px, d ) );
				shade = 0.0;
			}
		}
	col = col * ( 1.0 - shade ) + glow * ( 1.0 - 0.6 * shade );
	col = mix( col, over, cover );
	//The figures are inlaid in the table: ivory with a dark edge.
	float d = clockAt( p, vec2( max( b.x - 0.125, 0.215 * wide ), b.y - 0.115 ) ), strike = lastMinute || party ? exp( -5.0 * tick ) : 0.0;
	col = mix( col, col * 0.18, smoothstep( 0.022, 0.0, d - 0.004 ) );
	vec3 ink = party ? 0.45 + 0.55 * seaOf( 0.5 * p.x - 0.1 * Time ) : mix( vec3( 0.86, 0.80, 0.66 ), vec3( 1.0, 0.62, 0.22 ), strike );
	ink *= ( 0.62 + 0.25 * rough( vec2( p.x * 40.0, p.y * 9.0 ), 3 ) ) * ( 0.95 + 0.7 * strike + 0.20 * Bass );
	col = mix( col, ink, smoothstep( px, -px, d ) );
	col = mix( col, ink * 0.45, smoothstep( 0.0032, 0.0, abs( d + 0.004 ) ) * 0.7 );
	fragColor = film( col * 0.95 );
}
