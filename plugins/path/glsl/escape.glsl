// Julia sets. C walks the edge of the Mandelbrot set's main cardioid, where the shapes are richest.
uniform float Orbit, Offset, Zoom, Turn, Bands, Trap;
out vec4 fragColor;

vec2 cmul( vec2 a, vec2 b )
{
	return vec2( a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x );
}

vec3 julia( vec2 z, vec2 c )
{
	const int LIMIT = 220;
	vec2 dz = vec2( 1, 0 );
	float trap = 1e9;
	int i = 0;
	for( ; i < LIMIT; ++i )
	{
		dz = 2.0 * cmul( z, dz );
		z = cmul( z, z ) + c;
		trap = min( trap, min( abs( z.x ), abs( z.y ) ) );
		if( dot( z, z ) > 256.0 )
			break;
	}
	if( i == LIMIT )
		return ink( 0.05 + 0.5 * Trap * exp( -9.0 * trap ) );

	float steps = float( i ) + 1.0 - log2( log2( dot( z, z ) ) * 0.5 );
	float reach = length( z ) * log( length( z ) ) / length( dz );
	float filament = exp( -reach * Size.y / Zoom * 0.35 );
	float band = 0.5 - 0.5 * cos( TAU * ( sqrt( max( steps, 0.0 ) ) * mix( 0.15, 1.2, Bands ) - 0.05 * T ) );
	float tone = 0.08 + 0.5 * band * smoothstep( 0.0, 14.0, steps );
	tone = mix( tone, exp( -5.0 * trap ), 0.6 * Trap );
	return ink( tone + ( 0.5 + 0.3 * Drive ) * filament );
}

void main()
{
	vec2 e = vec2( cos( Orbit ), sin( Orbit ) );
	vec2 c = ( 0.5 * e - 0.25 * cmul( e, e ) ) * ( 1.0 + Offset + 0.012 * Drive );
	vec3 sum = vec3( 0 );
	for( int s = 0; s < 4; ++s )
	{
		vec2 jitter = ( vec2( float( ( s * 2 + 1 ) % 4 ), float( s ) ) + 0.5 ) * 0.25 - 0.5;
		vec2 p = ( gl_FragCoord.xy + jitter - 0.5 * Size ) / Size.y;
		sum += julia( rot( Turn ) * p * Zoom, c );
	}
	fragColor = opaque( sum * 0.25 );
}
