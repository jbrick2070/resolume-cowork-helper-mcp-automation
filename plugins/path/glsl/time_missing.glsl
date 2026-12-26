// The receiver's picture, as large as the room.
out vec4 fragColor;
void main()
{
	vec2 g = uv * vec2( World ), f = fract( g - 0.5 ), w = clamp( ( f - 0.5 ) * 1.9 + 0.5, 0.0, 1.0 );      // points with soft borders
	vec3 col = texture( A, ( floor( g - 0.5 ) + 0.5 + w ) / vec2( World ) ).rgb;
	fragColor = vec4( pow( clamp( col, 0.0, 1.0 ), vec3( 1.12 ) ), 1.0 );
}
