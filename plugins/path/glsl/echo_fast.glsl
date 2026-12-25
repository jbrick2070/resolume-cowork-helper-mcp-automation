// The outer loop: last frame, moved and faded, bent by the slope of the slow memory.
uniform sampler2D Input, Fast, Slow;
uniform float Keep, Zoom, Turn, Bend, Bleed;
out vec4 next;

void main()
{
	vec2 aspect = vec2( Size.x / Size.y, 1.0 );
	vec2 e = 4.0 / Size;
	vec2 slope = vec2( luma( texture( Slow, uv + vec2( e.x, 0 ) ).rgb ) - luma( texture( Slow, uv - vec2( e.x, 0 ) ).rgb ),
					   luma( texture( Slow, uv + vec2( 0, e.y ) ).rgb ) - luma( texture( Slow, uv - vec2( 0, e.y ) ).rgb ) );
	vec2 p = rot( Turn ) * ( ( uv - 0.5 ) * aspect ) * Zoom / aspect + 0.5;
	p -= Bend * ( 1.0 + 2.0 * Drive ) * slope / aspect;

	vec4 old = texture( Fast, p );
	vec2 split = Bleed * 6.0 * ( uv - 0.5 ) / Size;
	old.r = texture( Fast, p + split ).r;
	old.b = texture( Fast, p - split ).b;
	vec2 inside = step( vec2( 0 ), p ) * step( p, vec2( 1 ) );
	next = max( texture( Input, uv ), old * Keep * inside.x * inside.y );
}
