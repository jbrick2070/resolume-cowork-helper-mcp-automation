// A rock in space, as a radar sees it. Upwards: how early the echo comes back. Across: how much the turning changes its pitch.
// All points with the same way and the same speed fall on one spot, so the picture is folded: nobody has ever stood where it was taken from.
// A.r: how far the ground of the rock is from its middle, in every direction. B: the echoes, added up look after look.
layout( location = 0 ) out vec4 a;
layout( location = 1 ) out vec4 b;

vec3 toward( vec2 m ) { float lat = ( m.y - 0.5 ) * 3.14159, lon = m.x * TAU; return vec3( cos( lat ) * cos( lon ), cos( lat ) * sin( lon ), sin( lat ) ); }
float lump( vec3 d, float f ) { return flow( d.xy * f + d.z * 1.7, 1.0 ) + flow( d.yz * f + 5.0, 2.0 ) + flow( d.zx * f - 9.0, 3.0 ); }
float ground( vec3 d )
{
	float r = 1.0 / length( d / vec3( 1.12, 0.70, 0.66 ) );
	r *= 1.0 - 0.20 * exp( -9.0 * ( d.x - 0.08 ) * ( d.x - 0.08 ) );      // a waist: once it was two
	r += 0.050 * lump( d, 1.3 ) + 0.018 * lump( d, 4.0 ) + 0.008 * lump( d, 11.0 );
	for( int i = 0; i < 26; ++i )
	{
		vec2 h = hash2( vec2( i, 71 ) );
		vec3 c = toward( vec2( h.x, 0.5 + asin( 2.0 * h.y - 1.0 ) / 3.14159 ) );
		float size_ = 0.09 + 0.30 * pow( hash2( vec2( i, 72 ) ).x, 2.5 ), x = acos( clamp( dot( c, d ), -1.0, 1.0 ) ) / size_;
		if( x < 1.7 )
			r += size_ * 0.36 * ( x < 1.0 ? ( x * x - 1.0 ) * 0.75 + 0.10 : 0.10 * exp( -9.0 * ( x - 1.0 ) ) );
	}
	return r;
}
float far( vec3 p )                                        // above the ground: more than 0
{
	float l = length( p );
	vec3 d = p / max( l, 1e-5 );
	return l - textureLod( A, vec2( atan( d.y, d.x ) / TAU + ( d.y < 0.0 ? 1.0 : 0.0 ), 0.5 + asin( clamp( d.z, -1.0, 1.0 ) ) / 3.14159 ), 0.0 ).r;
}

void main()
{
	vec2 m = gl_FragCoord.xy / vec2( World );
	if( Round < 2 )
	{
		a = vec4( ground( toward( m ) ), 0.0, 0.0, 0.0 );
		b = vec4( 0.0 );
		return;
	}
	ivec2 at = ivec2( gl_FragCoord.xy );
	a = texelFetch( A, at, 0 );
	vec4 old = texelFetch( B, at, 0 );
	float spin = 0.42 * Time, lean = 0.55 * sin( 0.083 * Time ) + 0.15;
	mat3 body = mat3( cos( spin ), sin( spin ), 0.0, -sin( spin ), cos( spin ), 0.0, 0.0, 0.0, 1.0 ) * mat3( cos( lean ), 0.0, -sin( lean ), 0.0, 1.0, 0.0, sin( lean ), 0.0, cos( lean ) );
	// x to the radar, y how fast the ground comes nearer; along z everything falls together
	vec2 q = vec2( ( m.y - 0.45 ) * 2.12, ( m.x - 0.5 ) * 2.12 * float( World.x ) / float( World.y ) );
	float power = 0.0, reach = 1.46 - dot( q, q );
	if( reach > 0.0 )
	{
		reach = sqrt( reach );
		vec3 start = body * vec3( q, -reach ), way = body * vec3( 0.0, 0.0, 1.0 ), radar = body * vec3( 1.0, 0.0, 0.0 );
		const int STEPS = 40;
		float step_ = 2.0 * reach / float( STEPS ), before = far( start );
		for( int i = 1; i <= STEPS; ++i )
		{
			float z = float( i ) * step_, now = far( start + way * z );
			if( now * before < 0.0 )
			{
				vec3 p = start + way * ( z - step_ * now / ( now - before ) );
				const vec2 e = vec2( 0.010, 0.0 );
				float f = far( p );
				vec3 n = normalize( vec3( far( p + e.xyy ), far( p + e.yxy ), far( p + e.yyx ) ) - f );
				float facing = dot( n, radar );
				if( facing > 0.0 )
				{
					float seen = 1.0;                      // does another hill stand in the way?
					for( int k = 1; k <= 7; ++k )
						seen *= smoothstep( -0.012, 0.010, far( p + radar * 0.035 * float( k * k ) * 0.45 + n * 0.012 ) );
					power += seen * pow( facing, 1.7 ) / max( abs( dot( n, way ) ), 0.13 );
				}
			}
			before = now;
		}
	}
	// The wave that is sent out is the music, and it runs through the rock from the near side to the far side
	float late = clamp( ( 1.15 - q.x ) / 2.4, 0.0, 1.0 ), x = fract( SoundNow - ( 2.0 + 40.0 * late ) / 64.0 );
	float wave = 0.0;
	for( int k = 0; k < 6; ++k )
		wave += texture( Sound, vec2( x, 0.05 + 0.15 * float( k ) ) ).r / 6.0;
	power *= 0.55 + 2.6 * wave;
	// One look is almost all noise. Many looks together are a picture
	vec2 luck = dice( at, Round );
	float look = -log( max( luck.x, 1e-4 ) ) * ( power * 0.62 + 0.050 + 0.075 * Highs );
	b = vec4( mix( old.r, look, 0.16 ), mix( old.g, power, 0.25 ), mix( old.b, wave, 0.3 ), 0.0 );
}
