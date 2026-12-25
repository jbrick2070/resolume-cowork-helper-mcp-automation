// Bring strips of the live picture back in, a few at a time, so the sort always has work to do.
uniform sampler2D Input, State;
uniform float Refresh, Frame, Vertical;
out vec4 next;

void main()
{
	float strip = floor( ( Vertical > 0.5 ? gl_FragCoord.x : gl_FragCoord.y ) / 3.0 );
	float take = step( hash2( vec2( strip, Frame ) ).x, Refresh );
	next = mix( texture( State, uv ), texture( Input, uv ), take );
}
