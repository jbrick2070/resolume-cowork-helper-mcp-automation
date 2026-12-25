uniform sampler2D Trail;
uniform float Keep, Blur;
out vec4 next;

void main()
{
	vec2 px = 1.0 / Size;
	vec4 c = texture( Trail, uv ), sum = vec4( 0 );
	for( int y = -1; y <= 1; ++y )
		for( int x = -1; x <= 1; ++x )
			sum += texture( Trail, uv + vec2( x, y ) * px );
	next = mix( c, sum / 9.0, Blur ) * Keep;
}
