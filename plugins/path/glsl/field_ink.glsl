uniform sampler2D Height;
uniform float Contrast, Light;
out vec4 fragColor;

void main()
{
	vec2 grid = vec2( textureSize( Height, 0 ) ), px = 1.0 / grid;
	vec4 h = texture( Height, uv );
	vec2 slope = vec2( texture( Height, uv + vec2( px.x, 0 ) ).x - texture( Height, uv - vec2( px.x, 0 ) ).x,
					   texture( Height, uv + vec2( 0, px.y ) ).x - texture( Height, uv - vec2( 0, px.y ) ).x ) * grid.y * 0.05;
	float tone = 0.42 + Contrast * ( 0.9 * h.x + 0.55 * h.z ) + 0.12 * Drive;
	vec3 c = ink( tone );
	c = mix( c, ink( 1.0 - tone ), 0.55 * smoothstep( 0.12, 0.5, h.w ) );
	fragColor = opaque( c * shade( slope, Light, 2.2 ) );
}
