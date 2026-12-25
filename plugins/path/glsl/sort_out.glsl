uniform sampler2D Input, State;
uniform float Mix;
out vec4 fragColor;

void main()
{
	fragColor = mix( texture( Input, uv ), texture( State, uv ), Mix );
}
