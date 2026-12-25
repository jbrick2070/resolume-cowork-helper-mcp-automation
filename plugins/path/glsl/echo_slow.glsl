// The inner loop: a small, slow memory of the outer loop.
uniform sampler2D Fast, Slow;
uniform float Rate;
out vec4 next;

void main()
{
	next = mix( texture( Slow, uv ), texture( Fast, uv ), Rate );
}
