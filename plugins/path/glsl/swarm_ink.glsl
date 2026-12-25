uniform sampler2D Trail;
uniform float Exposure, Light;
out vec4 fragColor;

void main()
{
	vec4 t = texture( Trail, 0.5 + ( uv - 0.5 ) * 0.86 );//The agents thin out near the edge, so the edge is kept out of frame.
	float density = 1.0 - exp( -t.x * Exposure );
	vec2 mean = t.yz / max( t.x, 1e-4 );
	float sheen = 0.5 + 0.5 * dot( mean, vec2( 0.8, 0.6 ) );
	fragColor = opaque( ink( density * mix( 1.0, 0.45 + 0.85 * sheen, Light ) ) );
}
