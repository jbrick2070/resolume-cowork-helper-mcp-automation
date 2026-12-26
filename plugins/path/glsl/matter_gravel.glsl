// RIPPLE YARD. A garden of raked gravel by the last light of the day. Around each stone the rake went round, elsewhere it went
// straight, and the two run into each other. A sound starts at a stone and goes outwards through the furrows as a swell.
const int N = 4;
const vec4 stones[ N ] = vec4[ N ]( vec4( -0.95, 0.30, 0.34, 0.6 ), vec4( -0.42, 0.02, 0.17, 1.9 ), vec4( 1.05, -0.42, 0.26, 3.1 ), vec4( 0.75, 1.15, 0.30, 4.4 ) );
float outline( vec2 q, float seed ) { if( dot( q, q ) > 4.0 ) return length( q ); float a = atan( q.y, q.x ); return length( q ) * ( 1.0 + 0.13 * sin( 2.0 * a + seed ) + 0.07 * sin( 3.0 * a + 2.0 * seed ) + 0.03 * sin( 7.0 * a + seed ) ); }
const float FURROW = 11.5;
float groundAt( vec2 p, out float round2 )
{
	//Which stone rules here, and how firmly.
	float phase = p.y + 0.035 * sin( 1.3 * p.x + 0.4 ), swell = 0.0, hold = 0.0;
	round2 = 1e9;
	for( int i = 0; i < N; ++i )
	{
		vec2 q = p - stones[ i ].xy;
		float d = outline( q, stones[ i ].w ) - stones[ i ].z;
		round2 = min( round2, d );
		float k = 1.0 - smoothstep( 0.42, 0.50, d );
		phase = mix( phase, d, step( 0.5, k ) );
		hold = max( hold, k );
		float row = 3.0 + 7.0 * float( i );
		swell += ( heard( row, 0.05 + 0.42 * max( d, 0.0 ) ) + heard( row + 3.0, 0.05 + 0.42 * max( d, 0.0 ) ) ) * exp( -0.9 * max( d, 0.0 ) );
	}
	float f = abs( fract( phase * FURROW ) - 0.5 ) * 2.0;//0 in the furrow, 1 on the ridge
	float edge = abs( hold - 0.5 ) * 2.0;
	return 0.017 * smoothstep( 0.0, 1.0, f ) * ( 1.0 + 1.3 * swell ) + 0.040 * swell;
}
void main()
{
	vec2 s = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	//The eye stands on the veranda and looks down at a slant; the garden passes very slowly.
	float far = 1.0 / ( 1.22 - 0.80 * s.y );
	vec2 p = vec2( s.x * 2.25, 2.4 * s.y + 0.25 ) * far + vec2( 0.10 * sin( 0.06 * Time ), 0.05 * sin( 0.05 * Time ) );
	float px = 2.4 * far * far / Size.y, round2;
	float h = groundAt( p, round2 );
	vec2 slope = clamp( slopeBefore() * Size.y / ( vec2( 2.25, 3.0 ) * far ), -1.6, 1.6 );
	float a = 2.55 + 0.10 * sin( 0.05 * Time );
	vec3 sun = normalize( vec3( cos( a ), sin( a ), 0.40 ) ), eye = normalize( vec3( -0.3 * s.x, -0.8, 0.9 ) );
	//Every pebble has its own tilt and shade. Far away they run together.
	vec2 g = p * 120.0;
	vec3 grit = grainAt( g );
	float fine = 1.0 - smoothstep( 0.25, 0.9, px * 120.0 );
	vec2 tilt = ( hash2( grit.yz ) - 0.5 ) * 1.5 * fine;
	vec3 n = normalize( vec3( -slope * 1.1 + tilt * 0.6, 1.0 ) );
	float pale = mix( 0.5, hash1( grit.yz + 5.0 ), fine );
	vec3 stoneColor = mix( vec3( 0.15, 0.14, 0.145 ), vec3( 0.42, 0.39, 0.36 ), pale );
	float lit = max( dot( n, sun ), 0.0 );
	//The stones' long shadows.
	float shadow = 1.0;
	for( int i = 0; i < N; ++i )
		for( int k = 1; k <= 7; ++k )
		{
			float t = 0.10 * float( k );
			vec2 q = p + sun.xy / length( sun.xy ) * t - stones[ i ].xy;
			if( dot( q, q ) > 0.25 )
				continue;
			float top = 0.95 * stones[ i ].z * sqrt( max( 1.0 - dot( outline( q, stones[ i ].w ) / stones[ i ].z, outline( q, stones[ i ].w ) / stones[ i ].z ), 0.0 ) );
			shadow = min( shadow, 1.0 - 0.85 * smoothstep( -0.02, 0.05, top - t * 0.42 ) );
		}
	vec3 warm = vec3( 1.55, 0.86, 0.42 ), sky = vec3( 0.13, 0.17, 0.33 );
	vec3 col = stoneColor * ( warm * lit * shadow * 1.5 + sky * ( 0.75 + 0.25 * n.y ) );
	col *= 0.62 + 0.38 * smoothstep( 0.0, 0.017, h ) ;
	col *= mix( 1.0, 1.12 - 0.55 * smoothstep( 0.2, 0.8, grit.x ), fine );
	//Moss, where the stones come out of the ground.
	float moss = smoothstep( 0.075, 0.045, round2 + 0.05 * ( rough( p * 14.0, 3 ) - 0.45 ) );
	vec3 mossy = mix( vec3( 0.012, 0.028, 0.006 ), vec3( 0.07, 0.105, 0.014 ), rough( p * 60.0, 3 ) ) * ( warm * shadow * ( 0.35 + 0.8 * rough( p * 34.0 + 2.0, 2 ) ) + sky );
	col = mix( col, mossy, moss );
	//The stones stand up: they are looked up again from where the eye meets them.
	for( int i = N - 1; i >= 0; --i )
	{
		float rr = stones[ i ].z;
		vec2 q = p - stones[ i ].xy;
		if( dot( q, q ) > 0.6 )
			continue;
		//Marching along the slanted line of sight through the stone.
		float hit = -1.0, zz = 0.0;
		vec2 qq = q;
		for( int k = 0; k < 26; ++k )
		{
			float t = rr * 1.15 * ( 1.0 - float( k ) / 26.0 );
			vec2 at = q - vec2( -0.25 * s.x, 1.0 ) * t * 0.85;
			float o = outline( at, stones[ i ].w ) / rr;
			float top = rr * ( 0.95 * sqrt( max( 1.0 - o * o, 0.0 ) ) );
			if( o < 1.0 && top > t ) { hit = t; qq = at; zz = top; break; }
		}
		if( hit < 0.0 )
			continue;
		float ee = 0.012;
		vec3 sn = normalize( vec3( qq / rr * 1.15, max( zz / rr, 0.05 ) ) );
		float r0 = rough( qq * 9.0 + 7.0 * float( i ), 5 );
		sn = normalize( sn + 1.6 * vec3( rough( qq * 9.0 + vec2( 0.06, 0 ) + 7.0 * float( i ), 5 ) - r0, rough( qq * 9.0 + vec2( 0, 0.06 ) + 7.0 * float( i ), 5 ) - r0, 0.0 ) * -5.0 );
		vec3 body = mix( vec3( 0.030, 0.030, 0.036 ), vec3( 0.15, 0.135, 0.135 ), r0 );
		body = mix( body, vec3( 0.045, 0.060, 0.016 ), smoothstep( 0.50, 0.64, rough( qq * 6.0 + 3.0, 4 ) ) * 0.7 );
		float ring = heard( 3.0 + 7.0 * float( i ), 0.0 );
		col = body * ( warm * 1.7 * max( dot( sn, sun ), 0.0 ) + sky * ( 0.9 + 0.7 * sn.z ) ) + vec3( 1.0, 0.6, 0.3 ) * 0.12 * shine( sn, sun, eye, 0.6 );
		col *= 0.45 + 0.55 * smoothstep( 0.0, 0.10, hit );
	}
	//Evening mist at the far side.
	col = mix( col, vec3( 0.19, 0.085, 0.085 ), 0.42 * smoothstep( 0.10, 0.62, s.y ) );
	col *= 1.10 - 0.45 * dot( s, s );
	fragColor = film( col * 1.1, h );
}
