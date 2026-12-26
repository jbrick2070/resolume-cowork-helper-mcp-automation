// The muscle as the heart specialist's camera sees it, lit up by its own voltage, and below it the trace.
out vec4 fragColor;
vec4 state( vec2 g ) { return texture( A, clamp( g, vec2( 1.5 ), vec2( World ) - 1.5 ) / vec2( World ) ); }
float grain( vec2 at ) { return hash2( floor( at ) ).x; }
void main()
{
	vec2 g = uv * vec2( World );
	float k = Size.y / float( World.y );
	vec2 way = normalize( texture( B, uv ).xy );
	// The muscle shortens where it is tense
	vec2 pull = vec2( state( g + vec2( 3.0, 0.0 ) ).b - state( g - vec2( 3.0, 0.0 ) ).b, state( g + vec2( 0.0, 3.0 ) ).b - state( g - vec2( 0.0, 3.0 ) ).b );
	vec2 at = g - 9.0 * pull;
	// Fibres: grains drawn out along the muscle
	float line = 0.0, thick = 0.0;
	vec2 fore = at, back = at, df = way, db = -way;
	for( int i = 0; i < 9; ++i )
	{
		line += grain( fore * k * 0.55 ) + grain( back * k * 0.55 );
		thick += grain( fore * 0.42 + 51.0 ) + grain( back * 0.42 + 51.0 );
		fore += df * 1.35;
		back += db * 1.35;
		vec2 nf = texture( B, fore / vec2( World ) ).xy, nb = texture( B, back / vec2( World ) ).xy;
		df = nf * sign( dot( nf, df ) );
		db = nb * sign( dot( nb, db ) );
	}
	line = clamp( ( line / 18.0 - 0.5 ) * 3.2 + 0.5, 0.0, 1.0 );
	thick = clamp( ( thick / 18.0 - 0.5 ) * 3.0 + 0.5, 0.0, 1.0 );
	vec4 s = state( at );
	float u = clamp( s.r, 0.0, 1.0 ), tired = clamp( s.g / 2.2, 0.0, 1.0 ), rel = 0.45 * line + 0.55 * thick;
	vec3 col = mix( vec3( 0.045, 0.004, 0.018 ), vec3( 0.30, 0.018, 0.055 ), rel );
	col += vec3( 0.95, 0.50, 0.45 ) * pow( rel, 7.0 ) * 0.35;                                                 // it is wet
	// The front of the wave is young: hardly tired yet. Behind it the colour goes from gold over rose to blue
	float young = u * smoothstep( 0.55, 0.0, tired );
	vec3 fire = mix( vec3( 0.90, 0.10, 0.36 ), vec3( 1.00, 0.72, 0.26 ), smoothstep( 0.1, 0.8, young ) );
	col += fire * u * ( 0.42 + 0.75 * rel ) * ( 0.75 + 0.35 * Bass );
	col += vec3( 1.0, 0.95, 0.82 ) * pow( young, 3.0 ) * 0.55;
	col += vec3( 0.04, 0.30, 0.72 ) * smoothstep( 0.10, 0.75, tired ) * ( 1.0 - u ) * ( 0.25 + 0.75 * rel );
	// The trace runs from left to right and writes over itself
	float px = 1.0 / Size.y, x = uv.x * float( World.x ), wide = float( World.x );
	int head = ( Round / 14 ) % World.x;
	float base = 0.125, near = 1.0;
	float shade_ = smoothstep( 0.235, 0.205, uv.y ) * smoothstep( 0.015, 0.035, uv.y );
	col = mix( col, vec3( 0.004, 0.012, 0.020 ), 0.80 * shade_ );
	for( int i = -3; i <= 3; ++i )
	{
		int c = int( floor( x ) ) + i;
		if( c < 0 || c + 1 >= World.x )
			continue;
		vec2 a = vec2( ( float( c ) + 0.5 ) / wide * Size.x / Size.y, base + 0.075 * clamp( 0.75 * texelFetch( A, ivec2( c, 0 ), 0 ).a, -1.0, 1.0 ) );
		vec2 e = vec2( ( float( c ) + 1.5 ) / wide * Size.x / Size.y, base + 0.075 * clamp( 0.75 * texelFetch( A, ivec2( c + 1, 0 ), 0 ).a, -1.0, 1.0 ) );
		vec2 p = vec2( uv.x * Size.x / Size.y, uv.y ), v = e - a;
		near = min( near, length( p - a - v * clamp( dot( p - a, v ) / dot( v, v ), 0.0, 1.0 ) ) );
	}
	float age = mod( float( head ) - x + wide, wide ) / wide, seen = smoothstep( 1.0, 0.90, age ) * ( 0.45 + 0.55 * exp( -3.0 * age ) );
	col += vec3( 0.25, 1.00, 0.62 ) * seen * ( smoothstep( 0.0042 + px, 0.0042 - px, near ) + 0.35 * exp( -near * 130.0 ) );
	col += vec3( 0.8, 1.0, 0.9 ) * shade_ * exp( -abs( x - float( head ) ) * 0.8 ) * 0.5;
	fragColor = opaque( col );
}
