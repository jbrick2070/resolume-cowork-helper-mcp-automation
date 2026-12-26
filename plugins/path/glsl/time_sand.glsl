// The box of sand in the evening sun: every grain is seen, and every layer is a moment of the song.
out vec4 fragColor;
bool sand( ivec2 p ) { return texelFetch( A, inside( p ), 0 ).r > 0.5; }
float neck( float x, out int who )
{
	float g = x / float( World.x ) * 9.0;
	who = clamp( int( g ), 0, 8 );
	return abs( g - float( who ) - 0.5 ) * float( World.x ) / 9.0;
}
vec3 dye( float x )                                        // round and round: rose, orange, sand, teal, blue, violet
{
	x = fract( x ) * 6.0;
	const vec3 c[ 7 ] = vec3[]( vec3( 0.93, 0.27, 0.40 ), vec3( 0.98, 0.52, 0.16 ), vec3( 0.98, 0.82, 0.46 ), vec3( 0.16, 0.66, 0.60 ), vec3( 0.10, 0.36, 0.66 ), vec3( 0.40, 0.20, 0.56 ), vec3( 0.93, 0.27, 0.40 ) );
	int i = int( x );
	return mix( c[ i ], c[ i + 1 ], smoothstep( 0.25, 0.75, fract( x ) ) );
}
void main()
{
	vec2 g = uv * vec2( World );
	ivec2 p = ivec2( g );
	vec4 s = texelFetch( A, inside( p ), 0 );
	// Behind the glass the evening
	vec3 col = mix( vec3( 1.00, 0.88, 0.74 ), vec3( 0.66, 0.82, 0.90 ), smoothstep( 0.0, 1.0, uv.y ) );
	col = mix( col, vec3( 1.00, 0.80, 0.62 ), 0.55 * exp( -5.0 * length( ( uv - vec2( 0.72, 0.40 ) ) * vec2( 1.6, 1.0 ) ) ) );
	int who;
	float away = neck( g.x, who ), mid = g.y - 0.5 * float( World.y );
	float loud = heard( 0.04 + 0.90 * ( float( who ) + 0.5 ) / 9.0 ), open = 0.75 + 5.5 * smoothstep( 0.10, 0.85, loud );
	float rise = max( away - open, 0.0 ) / ( float( World.x ) / 18.0 ), edge = 1.5 + 0.105 * float( World.y ) * pow( rise, 1.25 ) - abs( mid );
	bool glass = away > open && edge > 0.0;
	if( !glass && s.r > 0.5 && s.r < 1.5 )
	{
		vec2 f = fract( g ) - 0.5;
		// Light comes from the upper left; a grain at the border of the heap catches it
		float near = 0.0;
		for( int k = 1; k <= 5; ++k )
			near += sand( p + ivec2( -k, k ) ) ? 0.0 : 0.2 / float( k ) * 2.2;
		vec3 c = dye( s.g );
		c *= 0.80 + 0.34 * s.b + 0.42 * min( near, 1.0 );
		c *= 1.0 - 0.30 * smoothstep( 0.28, 0.62, length( f + vec2( 0.10, -0.10 ) ) );
		c += vec3( 1.0, 0.95, 0.85 ) * step( 0.985, s.b ) * 0.45;              // here and there one is of glass
		col = c;
	}
	else if( !glass )                                      // the shadow of the heap on the back wall
	{
		float shade_ = 0.0;
		for( int k = 1; k <= 6; ++k )
			shade_ += sand( p + ivec2( -3 * k, 3 * k ) ) ? 1.0 / 6.0 : 0.0;
		col *= 1.0 - 0.22 * shade_;
	}
	if( glass )
	{
		// Thick glass: it bends what lies behind it
		float bend = clamp( edge / 26.0, 0.0, 1.0 );
		vec3 c = mix( vec3( 0.62, 0.86, 0.86 ), vec3( 0.16, 0.44, 0.52 ), dot( 1.0 - bend, 1.0 - bend ) * 0.75 );
		// between two necks it takes a little of both colours
		float side = g.x / float( World.x ) * 9.0 - float( who ) - 0.5;
		int next = clamp( who + ( side > 0.0 ? 1 : -1 ), 0, 8 );
		float loud2 = heard( 0.04 + 0.90 * ( float( next ) + 0.5 ) / 9.0 ), k = abs( side );
		c = mix( c, mix( dye( 0.011 * Time + 0.30 * loud + 0.05 * float( who ) ), dye( 0.011 * Time + 0.30 * loud2 + 0.05 * float( next ) ), k ), 0.25 + 0.45 * mix( loud, loud2, k ) );
		c += vec3( 1.0 ) * ( smoothstep( 1.6, 0.4, abs( edge - 2.2 ) ) * ( mid > 0.0 ? 0.65 : 0.25 ) );
		c += 0.16 * smoothstep( 0.2, 0.0, abs( fract( uv.x * 9.0 - uv.y * 6.0 ) - 0.5 ) );
		col = c;
	}
	fragColor = vec4( col, 1.0 );
}
