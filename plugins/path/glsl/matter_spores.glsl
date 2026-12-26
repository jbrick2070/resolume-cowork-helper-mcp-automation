// SPORES. Slime moulds, two millimetres high, on a rotten log in the morning. Their heads are thin skins that split light as oil does.
// Every head has its pitch: when it sounds the skin gives way a little and gold dust goes up.
vec3 skin( float cosine, float thick )//what a thin skin throws back
{
	float path = 2.0 * thick * sqrt( 1.0 - ( 1.0 - cosine * cosine ) / 2.4 );
	vec3 wave = path / vec3( 0.650, 0.532, 0.450 );
	return 0.5 - 0.5 * cos( TAU * wave );
}
void main()
{
	float wide = 0.5 * Size.x / Size.y, px = 1.0 / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	//The wood behind, far out of focus.
	vec3 col = mix( vec3( 0.003, 0.006, 0.006 ), vec3( 0.020, 0.040, 0.024 ), smoothstep( -0.5, 0.6, p.y + 0.4 * flow( p * 1.1, 0.05 * Time ) ) );
	for( int i = 0; i < 9; ++i )
	{
		vec2 h = hash2( vec2( float( i ), 5.0 ) ), c = vec2( ( 2.0 * h.x - 1.0 ) * wide + 0.03 * sin( 0.2 * Time + 9.0 * h.y ), 0.52 * h.y );
		float r = 0.06 + 0.07 * fract( 7.0 * h.x ), d = length( p - c );
		col += mix( vec3( 0.10, 0.16, 0.03 ), vec3( 0.20, 0.14, 0.05 ), h.y ) * smoothstep( r, r - 0.018, d ) * ( 0.6 + 0.5 * smoothstep( r * 0.6, r, d ) ) * ( 0.25 + 0.5 * Mids );
	}
	vec3 lamp = normalize( vec3( -0.55, 0.70, 0.55 ) ), eye = vec3( 0, 0, 1 );
	for( int layer = 0; layer < 3; ++layer )
	{
		float L = float( layer ), near = layer == 0 ? 0.52 : layer == 1 ? 1.0 : 1.85, blur = layer == 0 ? 0.016 : layer == 1 ? 1.2 * px : 0.040;
		float base = layer == 0 ? -0.20 : layer == 1 ? -0.385 : -0.62, dim = layer == 0 ? 0.42 : layer == 1 ? 1.0 : 0.65;
		//The log: moss and bark.
		float ground = base + 0.030 * near * ( rough( vec2( p.x * 5.0 / near + 9.0 * L, 1.0 ), 4 ) * 2.0 - 1.0 ) + 0.018 * near * bumps( vec2( p.x * 90.0 / near, L ) );
		float step2 = layer == 0 ? 0.155 : layer == 1 ? 0.275 : 0.62, first = floor( p.x / step2 );
		for( int k = -1; k <= 2; ++k )
		{
			float id = first + float( k );
			if( layer == 2 && mod( id, 3.0 ) != 0.0 )
				continue;
			vec2 h = hash2( vec2( id, 40.0 + L ) ), h2 = hash2( vec2( id, 60.0 + L ) );
			float row = mod( 5.0 * id + 11.0 * L, 32.0 ), loud = warmth( row, 0.20 );
			float R = near * ( 0.062 + 0.026 * h2.x ) * ( 1.0 + 0.05 * loud );
			vec2 foot = vec2( ( id + 0.5 + 0.5 * ( h.x - 0.5 ) ) * step2, base - 0.01 );
			vec2 head = foot + vec2( near * ( 0.05 * ( h2.y - 0.5 ) + 0.007 * sin( 0.9 * Time + 6.0 * h.x ) ), near * ( 0.27 + 0.19 * h.y ) );
			vec2 q = p - head;
			float r = length( q );
			//The stalk.
			float up = clamp( ( p.y - foot.y ) / ( head.y - foot.y ), 0.0, 1.0 ), bow = mix( foot.x, head.x, up * up ) + near * 0.012 * sin( 3.1416 * up ) * ( h.x - 0.5 ) * 4.0;
			float stalk = abs( p.x - bow ) - near * mix( 0.0075, 0.0030, up );
			if( p.y < head.y && p.y > foot.y - 0.05 )
			{
				float round2 = clamp( ( p.x - bow ) / ( near * 0.006 ), -1.0, 1.0 );
				vec3 horn = vec3( 0.030, 0.012, 0.006 ) + vec3( 0.30, 0.15, 0.07 ) * pow( max( 1.0 - abs( round2 + 0.45 ), 0.0 ), 3.0 );
				col = mix( col, horn * dim, smoothstep( blur, -blur, stalk ) );
			}
			//The dust goes up from the head and is carried off.
			if( abs( q.x ) < 0.30 * near && q.y > -R && q.y < 0.55 * near )
				for( int j = 0; j < 9; ++j )
				{
					vec2 g = hash2( vec2( id * 9.0 + float( j ), 70.0 + L ) );
					float life = 1.6 + 1.2 * g.x, age = mod( Time + life * g.y * 7.0, life ), a = age / life;
					vec2 c = vec2( ( g.x - 0.5 ) * R * 1.5, R * 0.8 ) + near * vec2( 0.16 * a * ( g.y - 0.35 ) + 0.02 * sin( 3.0 * age + 9.0 * g.x ), 0.34 * a * ( 0.6 + 0.6 * g.y ) );
					float d = length( q - c ), size = 0.0028 * near + 0.55 * blur;
					col += vec3( 1.0, 0.62, 0.18 ) * smoothstep( size, 0.2 * size, d ) * ( 1.0 - a ) * smoothstep( 0.0, 0.1, a ) * ( 0.10 + 2.6 * heard( row, min( age, 0.95 ) ) * smoothstep( 1.0, 0.6, age ) + 1.3 * loud ) * dim * min( 1.0, 0.0045 * near / size );
				}
			if( r > R + blur )
				continue;
			vec3 n = vec3( q / max( R, r * 1.02 ), 0.0 );
			n.z = sqrt( max( 1.0 - dot( n.xy, n.xy ), 0.0 ) );
			//The skin is wrinkled and torn into plates.
			vec2 on = vec2( atan( n.x, n.z ), asin( clamp( n.y, -1.0, 1.0 ) ) );
			float wrinkle = rough( on * 5.0 + 20.0 * h, 4 );
			vec3 m = normalize( n + 0.35 * vec3( bumps( on * 9.0 + 7.0 * h ) - 0.5, bumps( on * 9.0 + 5.0 + 7.0 * h ) - 0.5, 0.0 ) );
			float cosine = max( dot( m, eye ), 0.0 ), thick = 0.17 + 0.20 * wrinkle + 0.10 * h2.x + 0.05 * loud;
			vec3 film2 = skin( cosine, thick );
			film2 = mix( vec3( dot( film2, vec3( 0.33 ) ) ), film2, 0.72 );
			float l = max( dot( m, lamp ), 0.0 ), edge = pow( max( 1.0 - n.z, 0.0 ), 3.0 );
			vec3 body = film2 * film2 * vec3( 0.55, 0.62, 0.95 ) * ( 0.06 + 0.75 * l + 0.55 * edge );
			body += vec3( 1.0, 0.97, 0.92 ) * ( 0.65 * shine( m, lamp, eye, 0.30 ) + 0.25 * film2 * shine( m, normalize( vec3( 0.7, 0.1, 0.5 ) ), eye, 0.42 ) );
			//Where it is torn one sees the gold inside.
			float torn = smoothstep( 0.012 + 0.03 * loud, 0.0, abs( rough( on * 1.3 + 9.0 * h2, 3 ) - 0.42 ) - 0.02 * loud ) * smoothstep( 0.95, 0.6, 1.0 - n.z );
			body = mix( body, vec3( 0.55, 0.26, 0.045 ) * ( 0.35 + 0.9 * l ) + vec3( 1.0, 0.55, 0.12 ) * 1.6 * loud, 0.85 * torn );
			body *= 0.45 + 0.55 * smoothstep( -1.0, 0.2, n.y );
			col = mix( col, body * dim * 1.25, smoothstep( R + blur, R - blur, r ) );
		}
		//Drops hang in the moss and catch the light.
		float in2 = smoothstep( blur + px, -blur - px, p.y - ground );
		vec3 moss = mix( vec3( 0.010, 0.020, 0.006 ), vec3( 0.045, 0.070, 0.014 ), rough( p * vec2( 60.0, 26.0 ) / near + 5.0 * L, 4 ) ) * ( 0.5 + 1.2 * smoothstep( -0.07 * near, 0.0, p.y - ground ) );
		vec2 g = p * 30.0 / near, c = floor( g );
		vec2 h = hash2( c + 9.0 * L );
		vec2 r = g - c - 0.3 - 0.4 * h;
		if( h.x > 0.72 )
			moss += vec3( 0.55, 0.75, 0.60 ) * ( smoothstep( 0.10, 0.02, length( r + vec2( 0.05, -0.05 ) ) ) + 0.18 * smoothstep( 0.18, 0.15, length( r ) ) ) * 0.35;
		col = mix( col, moss * dim, in2 );
	}
	fragColor = film( col * 1.0 );
}
