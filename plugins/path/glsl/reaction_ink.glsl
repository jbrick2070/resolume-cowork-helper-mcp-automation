uniform sampler2D State;
uniform float Light, Contrast;
out vec4 fragColor;

void main()
{
	vec2 px = 1.0 / vec2( textureSize( State, 0 ) );
	vec2 s = texture( State, uv ).xy;
	vec2 slope = vec2( texture( State, uv + vec2( px.x, 0 ) ).y - texture( State, uv - vec2( px.x, 0 ) ).y,
					   texture( State, uv + vec2( 0, px.y ) ).y - texture( State, uv - vec2( 0, px.y ) ).y );
	float body = smoothstep( 0.08, 0.36, s.y );
	float tone = mix( 0.06 + 0.22 * ( 1.0 - s.x ), 0.34 + Contrast * 0.62 * body, body ) + 0.12 * Drive * body;
	fragColor = opaque( ink( tone ) * shade( -slope * 14.0, Light, 2.2 ) );
}
