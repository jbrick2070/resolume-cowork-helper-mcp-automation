// The crowd in the light of the stage. Where the machine is still unsure one sees the noise that it dreams from.
out vec4 fragColor;
float soft( vec2 g )
{
	vec2 w = vec2( World );
	return 0.25 * ( texture( A, ( g + vec2( 0.6, 0.3 ) ) / w ).r + texture( A, ( g + vec2( -0.3, 0.6 ) ) / w ).r + texture( A, ( g + vec2( -0.6, -0.3 ) ) / w ).r + texture( A, ( g + vec2( 0.3, -0.6 ) ) / w ).r );
}
vec4 crowd( vec2 g, float t )                              // rgb: lit by two lamps, a: is somebody there
{
	float h = soft( g );
	vec2 slope = vec2( soft( g + vec2( 1.0, 0.0 ) ) - soft( g - vec2( 1.0, 0.0 ) ), soft( g + vec2( 0.0, 1.0 ) ) - soft( g - vec2( 0.0, 1.0 ) ) );
	vec3 n = normalize( vec3( -2.6 * slope, 1.0 ) );
	// A warm lamp from the left that beats with the bass, a cold one from the right that sings with the high notes
	float sweep = 0.5 + 0.5 * sin( 0.018 * g.x - 0.5 * t + 0.01 * g.y );
	vec3 warm = mix( vec3( 1.00, 0.42, 0.10 ), vec3( 1.00, 0.14, 0.44 ), sweep ) * ( 1.15 + 0.80 * Bass ), cold = mix( vec3( 0.10, 0.42, 1.00 ), vec3( 0.05, 0.86, 0.78 ), sweep ) * ( 1.15 + 0.80 * Highs );
	vec3 skin = vec3( 0.95, 0.80, 0.74 );
	vec3 lit = skin * ( vec3( 0.12, 0.05, 0.15 ) + warm * pow( max( dot( n, normalize( vec3( -0.80, 0.30, 0.50 ) ) ), 0.0 ), 1.4 ) + cold * pow( max( dot( n, normalize( vec3( 0.80, 0.35, 0.50 ) ) ), 0.0 ), 1.4 ) );
	lit += vec3( 1.0, 0.86, 0.95 ) * pow( max( dot( n, normalize( vec3( 0.0, 0.75, 0.66 ) ) ), 0.0 ), 7.0 ) * 0.42;
	return vec4( lit, smoothstep( 0.08, 0.20, h ) );
}
void main()
{
	vec2 g = uv * vec2( World );
	// Smoke and light behind the crowd
	vec3 col = mix( vec3( 0.44, 0.07, 0.36 ), vec3( 0.06, 0.03, 0.22 ), smoothstep( 0.0, 1.0, uv.y ) ) * ( 0.75 + 0.5 * Mids );
	float ray = 0.5 + 0.5 * sin( atan( uv.x - 0.5, 1.25 - uv.y ) * 26.0 + 0.4 * Time );
	col += vec3( 0.50, 0.22, 0.62 ) * pow( ray, 3.0 ) * exp( -1.6 * ( 1.0 - uv.y ) ) * 0.55;
	// Two rows farther back: other places of the same dream
	for( int k = 2; k >= 1; --k )
	{
		float f = float( k );
		vec2 far_ = ( g - vec2( 0.5, 0.35 ) * vec2( World ) ) * ( 1.0 + 0.22 * f ) + vec2( ( 0.31 + 0.37 * f ) * float( World.x ) + 5.0 * f * sin( 0.3 * Time + f ), ( 0.40 + 0.13 * f ) * float( World.y ) + 3.0 * Bass );
		far_ = mod( far_, vec2( World ) );
		vec4 c = crowd( far_, Time + 3.0 * f );
		col = mix( col, mix( c.rgb, col + vec3( 0.03, 0.0, 0.05 ), 0.30 + 0.24 * f ), c.a );
	}
	vec2 mine = g + vec2( 0.0, -2.0 * Bass );
	vec4 c = crowd( mine, Time );
	col *= 1.0 - 0.55 * smoothstep( 0.02, 0.10, soft( mine + vec2( -2.0, 3.0 ) ) );                 // their shadow on the row behind
	col = mix( col, c.rgb, c.a );
	// Where the machine is still unsure one sees the noise that it dreams from
	float noise = texture( A, uv ).g, grain = texelFetch( A, inside( ivec2( g ) ), 0 ).r;
	vec3 dust = mix( vec3( 0.10, 0.04, 0.22 ), vec3( 0.85, 0.62, 0.95 ), clamp( grain, 0.0, 1.0 ) );
	col = mix( col, dust * 0.75, smoothstep( 0.30, 0.90, noise ) * 0.9 );
	fragColor = vec4( pow( max( col, 0.0 ), vec3( 0.88 ) ), 1.0 );
}
