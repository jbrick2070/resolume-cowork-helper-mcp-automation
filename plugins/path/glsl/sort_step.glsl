// Odd-even transposition: each pixel looks at one neighbour and swaps if they are out of order.
uniform sampler2D State;
uniform float Floor, Odd, Vertical, Sign;
out vec4 next;

void main()
{
	ivec2 at = ivec2( gl_FragCoord.xy ), axis = Vertical > 0.5 ? ivec2( 0, 1 ) : ivec2( 1, 0 );
	int place = Vertical > 0.5 ? at.y : at.x, last = int( Vertical > 0.5 ? Size.y : Size.x ) - 1;
	int side = ( ( place + int( Odd ) ) & 1 ) == 0 ? 1 : -1;
	vec4 me = texelFetch( State, at, 0 );
	next = me;
	if( place + side < 0 || place + side > last )
		return;
	vec4 other = texelFetch( State, at + axis * side, 0 );
	float a = luma( me.rgb ), b = luma( other.rgb );
	if( min( a, b ) > Floor && ( a - b ) * float( side ) * Sign > 0.0 )
		next = other;
}
