// The two tissues under a fluorescence microscope. Every nucleus listens to one pitch.
out vec4 fragColor;
vec4 soft( vec2 g )
{
	vec2 w = vec2( World );
	return 0.25 * ( texture( B, ( g + vec2( 0.7, 0.3 ) ) / w ) + texture( B, ( g + vec2( -0.3, 0.7 ) ) / w ) + texture( B, ( g + vec2( -0.7, -0.3 ) ) / w ) + texture( B, ( g + vec2( 0.3, -0.7 ) ) / w ) );
}
void main()
{
	vec2 g = ( 0.5 + 0.90 * ( uv - 0.5 ) ) * vec2( World );         // the edge of the dish stays outside
	vec4 s = soft( g );
	float h = clamp( s.r, 0.0, 1.4 );
	vec2 slope = vec2( soft( g + vec2( 1.0, 0.0 ) ).r - soft( g - vec2( 1.0, 0.0 ) ).r, soft( g + vec2( 0.0, 1.0 ) ).r - soft( g - vec2( 0.0, 1.0 ) ).r );
	int id = int( texelFetch( A, inside( ivec2( g ) ), 0 ).r + 0.5 );
	vec4 c = cell( id );
	vec2 mid = c.xy / max( c.z, 1.0 ), d = g - mid;
	float R = sqrt( max( c.z, 1.0 ) / 3.14159 ), k = smoothstep( 1.25, 1.75, s.g );
	vec2 luck = dice( ivec2( id, 7 ), 41 );
	float note = heard( 0.05 + 0.9 * luck.x );
	float grain = flow( d * 0.33 + 17.0 * luck, 0.4 * T );
	// Bodies: deep blue against wine red, lit from the upper left
	vec3 low = mix( vec3( 0.010, 0.045, 0.150 ), vec3( 0.130, 0.008, 0.095 ), k ), high = mix( vec3( 0.020, 0.300, 0.520 ), vec3( 0.560, 0.050, 0.300 ), k );
	vec3 col = mix( low, high, smoothstep( 0.05, 1.1, h ) * ( 0.75 + 0.35 * grain ) );
	col *= 1.0 + 2.2 * dot( slope, vec2( -0.6, 0.8 ) ) * -1.0;
	// The skin between the cells
	float skin = exp( -11.0 * h );
	vec3 edge = mix( vec3( 0.10, 0.95, 1.00 ), vec3( 1.00, 0.50, 0.16 ), k );
	col += edge * skin * ( 0.75 + 0.45 * Bass );
	col += vec3( 1.0, 0.95, 0.85 ) * exp( -26.0 * h ) * 0.25 * ( 0.4 + s.a );
	// The nucleus and its little body
	float turn = TAU * luck.y + 0.4 * T;
	vec2 e = rot( turn ) * d * vec2( 1.0, 1.28 );
	float n = length( e ) / ( 0.50 * R ) + 0.10 * grain;
	float core = smoothstep( 1.0, 0.84, n ) * smoothstep( 0.02, 0.25, h );
	vec3 seed = mix( vec3( 0.30, 0.72, 1.00 ), vec3( 1.00, 0.70, 0.34 ), k );
	col = mix( col, seed * ( 0.30 + 0.20 * grain + 0.85 * note ), core );
	col += seed * exp( -5.0 * abs( n - 0.92 ) ) * 0.28 * smoothstep( 0.02, 0.2, h ) * ( 0.5 + note );
	float dot_ = length( e - 0.16 * R * ( luck - 0.5 ) * 2.0 ) / ( 0.13 * R );
	col += vec3( 1.0, 0.97, 0.90 ) * smoothstep( 1.0, 0.5, dot_ ) * core * ( 0.35 + 0.6 * note );
	fragColor = opaque( col );
}
