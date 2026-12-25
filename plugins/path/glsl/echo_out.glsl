uniform sampler2D Input, Fast;
uniform float Mix;
out vec4 fragColor;

void main()
{
	vec4 c = mix( texture( Input, uv ), texture( Fast, uv ), Mix );
	fragColor = vec4( min( c.rgb, c.a ), c.a );
}
