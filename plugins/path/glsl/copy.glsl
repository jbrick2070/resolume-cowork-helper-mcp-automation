uniform sampler2D Input;
uniform vec2 MaxUV;
out vec4 fragColor;

void main()
{
	fragColor = texture( Input, uv * MaxUV );
}
