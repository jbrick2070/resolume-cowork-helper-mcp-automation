// One pass of the halo. The first makes a small copy of what is bright (Step zero); then one blurs across and one down.
uniform sampler2D Picture;
uniform vec2 Step;
uniform float Floor;
out vec4 fragColor;

vec4 bright( vec2 at ) // a: how much of the model is there
{
	vec4 p = texture( Picture, at );
	vec3 c = p.rgb;
	float l = max( max( c.r, c.g ), c.b );
	return vec4( min( c * max( l - Floor, 0.0 ) / max( l, 1e-4 ), vec3( 8.0 ) ), min( p.a, 1.0 ) );
}

void main()
{
	if( Step == vec2( 0 ) )
	{
		// Sixteen points of the big picture for each small one: with fewer, thin bright lines would flicker.
		vec2 px = 1.0 / vec2( textureSize( Picture, 0 ) );
		fragColor = ( bright( uv + px ) + bright( uv - px ) + bright( uv + px * vec2( 1, -1 ) ) + bright( uv + px * vec2( -1, 1 ) ) ) * 0.25;
		return;
	}
	vec2 s1 = 1.41 * Step, s2 = 3.29 * Step, s3 = 5.18 * Step;
	vec4 sum = texture( Picture, uv ) * 0.196;
	sum += ( texture( Picture, uv + s1 ) + texture( Picture, uv - s1 ) ) * 0.2967;
	sum += ( texture( Picture, uv + s2 ) + texture( Picture, uv - s2 ) ) * 0.0945;
	sum += ( texture( Picture, uv + s3 ) + texture( Picture, uv - s3 ) ) * 0.0108;
	fragColor = sum;
}
