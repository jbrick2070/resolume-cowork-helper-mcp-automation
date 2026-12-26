// The radar picture: every spot is one cell of time and pitch. Around it the scales of the instrument.
out vec4 fragColor;
vec3 heat( float x )
{
	x = clamp( x, 0.0, 1.0 );
	vec3 c = mix( vec3( 0.010, 0.012, 0.045 ), vec3( 0.110, 0.045, 0.330 ), smoothstep( 0.02, 0.22, x ) );
	c = mix( c, vec3( 0.720, 0.085, 0.380 ), smoothstep( 0.18, 0.44, x ) );
	c = mix( c, vec3( 1.000, 0.440, 0.120 ), smoothstep( 0.40, 0.66, x ) );
	return mix( c, vec3( 1.000, 0.950, 0.700 ), smoothstep( 0.62, 0.98, x ) );
}
void main()
{
	vec2 g = uv * vec2( World ), cell_ = floor( g ), f = fract( g ) - 0.5;
	vec4 s = texelFetch( B, inside( ivec2( cell_ ) ), 0 );
	float x = 1.0 - exp( -1.15 * s.r );
	vec3 col = heat( pow( x, 0.80 ) );
	float dot_ = smoothstep( 0.62, 0.36, length( f ) );
	col *= 0.70 + 0.42 * dot_;
	// The wave front that is on its way through the rock
	col += vec3( 0.10, 0.55, 0.85 ) * s.b * s.b * 0.55 * ( 0.35 + s.g );
	// Scales
	vec2 px = 1.0 / Size;
	float tick = min( abs( fract( uv.x * 32.0 + 0.5 ) - 0.5 ) / 32.0 / px.x, 9.0 ), rung = min( abs( fract( uv.y * 18.0 + 0.5 ) - 0.5 ) / 18.0 / px.y, 9.0 );
	bool long_ = int( uv.x * 32.0 + 0.5 ) % 4 == 0, big = int( uv.y * 18.0 + 0.5 ) % 3 == 0;
	float marks = smoothstep( 1.8, 0.8, tick ) * step( uv.y, long_ ? 0.034 : 0.018 ) + smoothstep( 1.8, 0.8, rung ) * step( uv.x, big ? 0.020 : 0.011 );
	col = mix( col, vec3( 0.55, 0.85, 0.95 ), clamp( marks, 0.0, 1.0 ) * 0.8 );
	col += vec3( 0.20, 0.55, 0.70 ) * smoothstep( 1.4, 0.4, abs( uv.x - 0.5 ) / px.x ) * 0.14 * step( 0.5, fract( uv.y * 40.0 ) );
	fragColor = vec4( col, 1.0 );
}
