// A drop of blood: red cells, bacteria that shine green, and two white cells on their trail.
out vec4 fragColor;
vec4 soft( vec2 g )
{
	vec2 w = vec2( World );
	return 0.25 * ( texture( B, ( g + vec2( 0.7, 0.3 ) ) / w ) + texture( B, ( g + vec2( -0.3, 0.7 ) ) / w ) + texture( B, ( g + vec2( -0.7, -0.3 ) ) / w ) + texture( B, ( g + vec2( 0.3, -0.7 ) ) / w ) );
}
// A red cell is a disc that is thinner in the middle
float disc( float deep )
{
	float r2 = clamp( 1.0 - deep / 1.05, 0.0, 1.0 );
	return sqrt( max( 1.0 - r2, 0.0 ) ) * ( 0.30 + 1.7 * r2 - 0.9 * r2 * r2 );
}
void main()
{
	vec2 g = ( 0.5 + 0.90 * ( uv - 0.5 ) ) * vec2( World );         // the edge of the dish stays outside
	vec4 s = soft( g );
	int id = int( texelFetch( A, inside( ivec2( g ) ), 0 ).r + 0.5 );
	int kind = int( texelFetch( A, inside( ivec2( g ) ), 0 ).g + 0.5 );
	vec4 c = cell( id );
	vec2 mid = c.xy / max( c.z, 1.0 ), d = g - mid, luck = dice( ivec2( id, 7 ), 43 );
	const vec2 X = vec2( 1.0, 0.0 ), Y = vec2( 0.0, 1.0 );
	float ex = soft( g + X ).r, wx = soft( g - X ).r, ny = soft( g + Y ).r, sy = soft( g - Y ).r;
	// The plasma, with the smell of the bacteria in it
	float smell = max( s.b, 0.0 ), haze = smell / ( smell + 0.12 );
	float dust = fbm( 0.045 * g + 0.15 * T, 0.3 * T, 3.0, 0.0 );
	vec3 col = vec3( 0.040, 0.030, 0.110 ) + vec3( 0.030, 0.030, 0.090 ) * dust;
	col += vec3( 0.03, 0.48, 0.22 ) * haze * haze * ( 0.55 + 0.35 * dust + 0.5 * Mids );
	float inside_ = smoothstep( 0.0, 0.14, s.r );
	if( kind == 3 )
	{
		vec2 slope = vec2( disc( ex ) - disc( wx ), disc( ny ) - disc( sy ) );
		vec3 n = normalize( vec3( -5.0 * slope, 1.0 ) ), l = normalize( vec3( -0.5, 0.7, 0.75 ) );
		float lit = max( dot( n, l ), 0.0 ), shine = pow( max( dot( n, normalize( l + vec3( 0.0, 0.0, 1.0 ) ) ), 0.0 ), 40.0 );
		float thick = disc( s.r );
		vec3 red = mix( vec3( 0.26, 0.010, 0.060 ), mix( vec3( 0.90, 0.09, 0.09 ), vec3( 0.95, 0.24, 0.10 ), luck.y ), clamp( thick * 1.05, 0.0, 1.0 ) ) * ( 0.80 + 0.35 * luck.x );
		vec3 body = red * ( 0.25 + 0.95 * lit ) + vec3( 1.0, 0.62, 0.50 ) * shine * 0.45 + vec3( 1.0, 0.25, 0.35 ) * exp( -9.0 * s.r ) * 0.25;
		body *= 0.80 + 0.40 * heard( 0.05 + 0.5 * luck.y );
		col = mix( col, body, inside_ );
	}
	else if( kind == 1 )
	{
		float R = sqrt( max( c.z, 1.0 ) / 3.14159 );
		float grain = flow( 0.55 * d + 9.0 * luck, 1.5 * T ), fine = flow( 1.3 * d - 5.0 * luck, 2.0 * T );
		vec2 slope = vec2( ex - wx, ny - sy );
		vec3 body = mix( vec3( 0.36, 0.62, 0.86 ), vec3( 0.16, 0.24, 0.52 ), clamp( s.r, 0.0, 1.0 ) ) * ( 0.62 + 0.22 * grain );
		body *= 1.0 - 3.0 * dot( slope, vec2( -0.6, 0.8 ) );
		body += vec3( 1.00, 0.75, 0.35 ) * smoothstep( 0.45, 0.85, fine ) * 0.55 * smoothstep( 0.1, 0.4, s.r );
		// Where the skin moves, it is being built: there it glows
		body += vec3( 0.65, 0.95, 1.00 ) * exp( -4.5 * s.r ) * ( 0.35 + 1.0 * s.a );
		// The nucleus has three lobes
		float lobes = 0.0;
		for( int i = 0; i < 3; ++i )
		{
			float turn = 2.1 * float( i ) + 0.5 * sin( 0.7 * T + float( i ) ) + 6.0 * luck.x + 0.25 * T;
			lobes += exp( -dot( length( d - 0.36 * R * vec2( cos( turn ), sin( turn ) ) ) / ( 0.30 * R ), length( d - 0.36 * R * vec2( cos( turn ), sin( turn ) ) ) / ( 0.30 * R ) ) * 1.6 );
		}
		float core = smoothstep( 0.42, 0.60, lobes );
		body = mix( body, vec3( 0.46, 0.10, 0.80 ) * ( 0.75 + 0.45 * grain ) + vec3( 0.80, 0.40, 1.00 ) * 0.40 * Bass, core * 0.92 );
		body += vec3( 0.85, 0.50, 1.00 ) * exp( -26.0 * abs( lobes - 0.50 ) ) * 0.35;
		col = mix( col, body, inside_ );
	}
	else if( kind == 2 )
		col = mix( col, mix( vec3( 0.20, 1.00, 0.35 ), vec3( 0.95, 1.00, 0.70 ), smoothstep( 0.2, 0.9, s.r ) ), smoothstep( 0.0, 0.25, s.r ) );
	fragColor = opaque( col );
}
