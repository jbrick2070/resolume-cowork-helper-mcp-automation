// Gray-Scott. Two chemicals per texel: A is food, B eats A and makes more B.
uniform sampler2D State;
uniform float Feed, Kill, Flow, Grain;
uniform vec4 Seeds[ 6 ];
out vec4 next;

void main()
{
	vec2 px = 1.0 / Size;
	vec2 aspect = vec2( Size.x / Size.y, 1.0 );
	vec2 from = uv;
	if( Flow > 0.0 )
		from -= Flow * curl( uv * aspect * 2.2, T ) / aspect;
	vec2 s = texture( State, from ).xy;
	vec2 side = texture( State, from + vec2( px.x, 0 ) ).xy + texture( State, from - vec2( px.x, 0 ) ).xy
				+ texture( State, from + vec2( 0, px.y ) ).xy + texture( State, from - vec2( 0, px.y ) ).xy;
	vec2 diag = texture( State, from + px ).xy + texture( State, from - px ).xy
				+ texture( State, from + vec2( px.x, -px.y ) ).xy + texture( State, from + vec2( -px.x, px.y ) ).xy;
	vec2 spread = Grain * ( 0.2 * side + 0.05 * diag - s );

	float eaten = s.x * s.y * s.y;
	s.x += spread.x - eaten + Feed * ( 1.0 - s.x );
	s.y += 0.5 * spread.y + eaten - ( Kill + Feed ) * s.y;

	for( int i = 0; i < 6; ++i )
	{
		vec2 d = ( uv - Seeds[ i ].xy ) * aspect;
		if( dot( d, d ) < Seeds[ i ].z * Seeds[ i ].z )
			s = vec2( 0.4, 0.45 );
	}
	next = vec4( clamp( s, 0.0, 1.0 ), 0.0, 1.0 );
}
