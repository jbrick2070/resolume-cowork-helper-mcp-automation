// Domain warping: noise looks up noise looks up noise.
uniform float Scale, Warp, Form, Octaves;
uniform vec2 Drift;
layout( location = 0 ) out vec4 height;

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 ) * Scale + Drift;
	float push = Warp * ( 1.0 + 0.6 * Drive );
	vec2 q = vec2( fbm( p, T, 3.0, 0.0 ), fbm( p + vec2( 5.2, 1.3 ), T, 3.0, 0.0 ) );
	vec2 r = vec2( fbm( p + push * q + vec2( 1.7, 9.2 ), T, 4.0, 0.0 ),
				   fbm( p + push * q + vec2( 8.3, 2.8 ), T, 4.0, 0.0 ) );
	height = vec4( fbm( p + push * r, T, Octaves, Form ), q.x, r );
}
