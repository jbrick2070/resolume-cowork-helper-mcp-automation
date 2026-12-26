// LABYRINTH. A garden of hedges by night. In every room of it either the way north is open or the way east, never both, never none: so
// whoever goes on arrives. Four people with lanterns do, each at the pace of the piece, and lamps in the corners have their pitch.
const float HIGH = 0.62, THICK = 0.155;
float seg( vec2 p, vec2 a, vec2 b ) { vec2 d = b - a; return length( p - a - d * clamp( dot( p - a, d ) / dot( d, d ), 0.0, 1.0 ) ); }
bool north( vec2 c ) { return hash1( c + 31.0 ) > 0.5; }//Is the way north open? If not, the one east is.
float hedge( vec2 p )
{
	vec2 c = floor( p ), f = p - c;
	float d = 9.0;
	if( north( c ) ) d = min( d, seg( f, vec2( 1, 0 ), vec2( 1, 1 ) ) ); else d = min( d, seg( f, vec2( 0, 1 ), vec2( 1, 1 ) ) );
	if( north( c - vec2( 1, 0 ) ) ) d = min( d, seg( f, vec2( 0, 0 ), vec2( 0, 1 ) ) );
	if( !north( c - vec2( 0, 1 ) ) ) d = min( d, seg( f, vec2( 0, 0 ), vec2( 1, 0 ) ) );
	vec2 q = min( f, 1.0 - f );
	return min( d, length( q ) ) - THICK;
}
const float PACE = 0.80;//seconds from room to room
vec2 garden( float t ) { return vec2( 0.5 / PACE * t ); }
vec3 walker( int i )//where, and how bright
{
	float k = float( i ), life = 21.0, t = Time + 5.3 * k + 200.0, turn = floor( t / life ), age = t - turn * life;
	vec2 c = floor( garden( Time - age ) + vec2( -1.8 + 1.3 * k, 1.9 - 1.3 * k ) + 1.0 );
	float s = age / PACE, n = floor( s );
	for( int j = 0; j < 27; ++j )
	{
		if( float( j ) >= n )
			break;
		c += north( c ) ? vec2( 0, 1 ) : vec2( 1, 0 );
	}
	vec2 to = north( c ) ? vec2( 0, 1 ) : vec2( 1, 0 );
	return vec3( c + 0.5 + to * ( s - n ), smoothstep( 0.0, 1.5, age ) * smoothstep( life, life - 1.5, age ) );
}
void main()
{
	vec2 s = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	const float A = -0.7854;
	vec3 at = vec3( garden( Time ), 5.6 ), way = normalize( vec3( s.x * 1.02, 0.62 + 0.80 * s.y, -1.0 + 0.45 * s.y ) );
	at.xy += rot( A ) * vec2( 0.0, -3.5 );
	way.xy = rot( A ) * way.xy;
	vec4 people[ 4 ];
	for( int i = 0; i < 4; ++i )
		people[ i ] = vec4( walker( i ), 0.55 + 0.9 * warmth( 2.0 + 8.0 * float( i ), 0.28 ) );
	//Down to the top of the hedges, then on in small steps.
	float t = ( at.z - HIGH - 0.05 ) / -way.z, dt = ( HIGH + 0.05 ) / -way.z / 16.0;
	bool leaf = false;
	vec3 p = at + way * t;
	for( int i = 0; i < 17; ++i )
	{
		p = at + way * t;
		float crown = HIGH - 0.05 * smoothstep( -0.10, 0.0, hedge( p.xy ) );
		if( p.z < crown && hedge( p.xy ) + 0.030 * ( bumps( p.xy * 26.0 + p.z * 17.0 ) - 0.5 ) < 0.0 )
		{
			leaf = true;
			break;
		}
		t += dt;
	}
	if( leaf )
	{
		float lo = t - dt, hi = t;
		for( int i = 0; i < 4; ++i )
		{
			t = 0.5 * ( lo + hi );
			p = at + way * t;
			if( p.z < HIGH - 0.03 && hedge( p.xy ) < 0.0 ) hi = t; else lo = t;
		}
	}
	else
		p = at + way * ( at.z / -way.z );
	vec2 e = vec2( 0.03, 0.0 );
	float d0 = hedge( p.xy );
	vec2 out2 = vec2( hedge( p.xy + e.xy ) - d0, hedge( p.xy + e.yx ) - d0 ) / e.x;
	float top = leaf ? smoothstep( HIGH - 0.09, HIGH - 0.02, p.z ) : 1.0;
	vec3 n = leaf ? normalize( mix( vec3( out2, 0.15 ), vec3( 0.25 * out2, 1.0 ), top ) ) : vec3( 0, 0, 1 );
	vec3 stuff;
	if( leaf )
	{
		//Small leaves, each turned its own way.
		vec2 q = top > 0.5 ? p.xy * 24.0 : vec2( ( abs( n.x ) > abs( n.y ) ? p.y : p.x ) * 24.0, p.z * 24.0 );
		vec3 g = grainAt( q );
		vec2 h = hash2( g.yz );
		n = normalize( n + 0.95 * vec3( h - 0.5, 0.0 ) );
		stuff = mix( vec3( 0.016, 0.075, 0.022 ), vec3( 0.050, 0.15, 0.030 ), h.x ) * ( 1.15 - 0.9 * g.x );
		stuff = mix( stuff, vec3( 0.75, 0.68, 0.62 ), step( 0.975, h.y ) * smoothstep( 0.42, 0.25, g.x ) );//White roses.
		stuff *= 0.35 + 0.65 * smoothstep( 0.0, HIGH, p.z );
	}
	else
	{
		vec3 g = grainAt( p.xy * 19.0 );
		vec2 h = hash2( g.yz );
		n = normalize( vec3( 0.8 * ( h - 0.5 ), 1.0 ) );
		stuff = mix( vec3( 0.20, 0.155, 0.11 ), vec3( 0.33, 0.27, 0.20 ), h.x ) * ( 1.1 - 0.7 * g.x ) * ( 0.45 + 0.55 * smoothstep( 0.0, 0.14, d0 ) );
	}
	vec3 moon = normalize( vec3( 0.55, 0.10, 0.62 ) );
	float shade = 1.0;
	if( !leaf || top < 0.6 )
		for( int i = 1; i <= 5; ++i )
		{
			vec3 q = p + moon * 0.17 * float( i );
			if( q.z < HIGH )
				shade = min( shade, smoothstep( -0.03, 0.03, hedge( q.xy ) ) );
		}
	vec3 light = vec3( 0.10, 0.17, 0.36 ) * ( 0.30 + 1.5 * shade * max( dot( n, moon ), 0.0 ) );
	vec3 haze = vec3( 0 );
	for( int i = 0; i < 4; ++i )
	{
		vec3 lamp = vec3( people[ i ].xy, 0.30 ), to = lamp - p;
		float r = length( to ), on = people[ i ].z * people[ i ].w;
		//The light in the air, along the line of sight.
		vec3 o = lamp - at;
		float b = dot( o, way ), near = length( o - way * b );
		haze += vec3( 1.0, 0.52, 0.17 ) * on * ( b < t + 0.2 ? 1.0 : 0.25 ) * ( 0.0045 / ( 0.004 + near * near ) + 0.020 / ( 0.10 + near * near ) );
		if( r > 3.4 || on < 0.01 )
			continue;
		float seen = 1.0;
		for( int j = 1; j <= 7; ++j )
		{
			vec2 q = mix( p.xy, lamp.xy, ( float( j ) - 0.3 ) / 7.6 );
			seen = min( seen, smoothstep( -0.05, 0.05, hedge( q ) + ( leaf && j == 1 ? 0.12 : 0.0 ) ) );
		}
		seen = mix( seen, 1.0, leaf ? 0.25 * top : 0.03 );
		light += vec3( 1.0, 0.50, 0.16 ) * 3.4 * on * seen * ( 0.12 + 0.88 * max( dot( n, to / r ), 0.0 ) ) / ( 0.10 + 1.6 * r * r );
	}
	//Lamps on posts, where two hedges meet.
	vec2 home = floor( p.xy + 0.5 );
	for( int i = 0; i < 9; ++i )
	{
		vec2 c = home + vec2( i % 3 - 1, i / 3 - 1 ), h = hash2( c + 77.0 );
		if( h.x < 0.86 )
			continue;
		vec3 lamp = vec3( c, HIGH + 0.16 ), to = lamp - p;
		float r = length( to ), on = 0.10 + 1.7 * warmth( floor( 32.0 * h.y ), 0.15 );
		vec3 tone = mix( vec3( 0.12, 0.62, 1.0 ), vec3( 0.65, 0.25, 1.0 ), fract( 7.0 * h.y ) );
		light += tone * 1.5 * on * max( dot( n, to / r ), 0.0 ) / ( 0.12 + 2.6 * r * r );
		vec3 o = lamp - at;
		float b = dot( o, way ), near = length( o - way * b );
		haze += tone * on * ( 0.0035 / ( 0.0016 + near * near ) + 0.006 / ( 0.05 + near * near ) ) * 0.55;
	}
	vec3 col = stuff * light + haze * 0.40;
	float fog = 1.0 - exp( -0.055 * max( t - 4.5, 0.0 ) * ( 1.0 + 0.6 * flow( p.xy * 0.8, 0.3 * Time ) ) );
	col = mix( col, vec3( 0.020, 0.036, 0.080 ), fog );
	fragColor = film( col * 1.15 );
}
