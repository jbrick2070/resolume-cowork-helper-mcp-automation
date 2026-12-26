// CURRENT. The sea from above, as threads: every thread is the way a drop has gone. Warm water runs through cold and rolls up into
// eddies. Each eddy has a pitch, turns faster while it sounds, and sends its light outwards along the threads.
const int N = 9;
vec4 eddies[ N ];
vec2 windAt( vec2 p )
{
	vec2 v = vec2( 0.55 + 0.30 * sin( 2.1 * p.y + 0.21 * Time ), 0.30 * cos( 1.7 * p.x - 0.17 * Time ) + 0.14 * sin( 4.3 * p.x + 0.23 * Time ) );
	for( int i = 0; i < N; ++i )
	{
		vec2 d = p - eddies[ i ].xy;
		float r2 = dot( d, d ) / ( eddies[ i ].z * eddies[ i ].z );
		v += vec2( -d.y, d.x ) / eddies[ i ].z * eddies[ i ].w * exp( -0.7 * r2 );
	}
	return v;
}
void main()
{
	float wide = 0.5 * Size.x / Size.y, px = 1.0 / Size.y;
	vec2 s = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float loud[ N ];
	for( int i = 0; i < N; ++i )
	{
		float k = float( i );
		vec2 h = hash2( vec2( k, 21.0 ) );
		float x = mod( ( k + 0.5 ) / float( N ) * 2.0 * wide + 0.030 * Time * ( 0.6 + 0.8 * h.x ), 2.0 * wide + 0.6 ) - wide - 0.3;
		loud[ i ] = warmth( 1.0 + 3.6 * k, 0.45 );
		eddies[ i ] = vec4( x, 0.30 * sin( 2.3 * k + 0.7 ) + 0.05 * sin( 0.2 * Time + k ), 0.10 + 0.08 * h.y, ( i % 2 == 0 ? 1.0 : -1.0 ) * ( 1.7 + 1.6 * loud[ i ] ) * smoothstep( wide + 0.3, wide, abs( x ) ) );
	}
	//Forwards and backwards along the way of the water. What was scattered on it is smeared into threads.
	const int STEPS = 16;
	float step2 = 0.0080, sum = 0.0, all = 0.0, fast = length( windAt( s ) );
	vec2 back = s;
	for( int side = 0; side < 2; ++side )
	{
		vec2 q = s;
		for( int i = 0; i < STEPS; ++i )
		{
			vec2 v = windAt( q );
			v /= max( length( v ), 1e-3 );
			q += ( side == 0 ? 1.0 : -1.0 ) * step2 * v;
			//The grain travels with it: two waves of weight that take over from each other.
			float at = ( float( i ) + 1.0 ) / float( STEPS ) * ( side == 0 ? 1.0 : -1.0 ), wave = 0.5 + 0.5 * cos( TAU * ( at * 0.9 + 0.55 * Time + hash1( floor( q * 90.0 ) ) ) );
			float w = ( 1.0 - abs( at ) ) * ( 0.35 + 0.65 * wave );
			sum += w * hash1( floor( q * 330.0 ) );
			all += w;
		}
		if( side == 1 )
			back = q;
	}
	float thread = clamp( ( sum / all - 0.5 ) * 4.2 + 0.5, 0.0, 1.0 );
	//The temperature came with the water: it is that of where the water was. One step more, and larger ones.
	vec2 q = back;
	for( int i = 0; i < 14; ++i )
		q -= 0.022 * windAt( q );
	float warm = q.y + 0.10 * sin( 3.0 * q.x + 0.12 * Time ) + 0.10 * flow( q * 3.0, 0.1 * Time ) + 0.05 * flow( q * 9.0, 0.1 * Time );
	float heat = smoothstep( -0.26, -0.02, warm ) * ( 1.0 - smoothstep( 0.02, 0.30, warm ) );
	vec3 sea = mix( vec3( 0.002, 0.012, 0.050 ), vec3( 0.004, 0.075, 0.150 ), smoothstep( -0.6, 0.5, warm + 0.3 * flow( q * 2.0, 0.0 ) ) );
	sea = mix( sea, vec3( 0.0, 0.30, 0.30 ), smoothstep( 0.10, 0.45, heat ) );
	sea = mix( sea, vec3( 0.80, 0.22, 0.012 ), smoothstep( 0.42, 0.75, heat ) );
	sea = mix( sea, vec3( 0.95, 0.50, 0.12 ), smoothstep( 0.80, 1.0, heat ) );
	//The threads are silk: they shine where they run across the light.
	vec2 v = windAt( s );
	v /= max( length( v ), 1e-3 );
	vec2 lamp = vec2( cos( 0.11 * Time + 0.8 ), sin( 0.11 * Time + 0.8 ) );
	float sheen = pow( max( 1.0 - abs( dot( v, lamp ) ), 0.0 ), 3.0 );
	vec3 col = sea * ( 0.18 + 1.75 * thread * thread ) * ( 0.75 + 0.35 * fast );
	col += ( 0.35 * sea + vec3( 0.018, 0.030, 0.040 ) ) * sheen * thread * 2.4;
	for( int i = 0; i < N; ++i )
	{
		float r = length( s - eddies[ i ].xy ) / eddies[ i ].z;
		float pitch = 1.0 + 3.6 * float( i ), light = 0.25 * ( heard( pitch, 0.02 + 0.20 * r ) + heard( pitch, 0.08 + 0.20 * r ) + heard( pitch, 0.14 + 0.20 * r ) + heard( pitch, 0.20 + 0.20 * r ) ) * exp( -0.55 * r ) * smoothstep( 4.4, 2.0, r );
		col += ( sea * 2.2 + vec3( 0.02, 0.09, 0.12 ) ) * light * ( 0.25 + 1.3 * thread );
	}
	col *= 1.1 - 0.40 * dot( s, s );
	fragColor = film( col * 0.62 );
}
