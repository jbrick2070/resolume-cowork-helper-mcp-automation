// The tree of a family of animals, as it grows. Its food, the music, stands at the right edge.
out vec4 fragColor;
vec3 dye( float x ) { return 0.55 + 0.45 * cos( TAU * ( 1.15 * x + vec3( 0.02, 0.36, 0.64 ) ) ); }
void main()
{
	const float NOW = 0.84;
	float wide = float( World.x ), aspect = Size.x / Size.y, px = 1.5 / Size.y;
	vec2 p = vec2( uv.x * aspect, uv.y );
	int head = max( Round - 1, 0 ) % World.x;
	float back = ( NOW - uv.x ) * wide, line = float( head ) + 0.5 - back;
	// Layers of rock, one for every age
	float age = float( Round ) - back, era = mod( age, 780.0 );
	vec3 col = mix( vec3( 0.010, 0.022, 0.050 ), vec3( 0.022, 0.040, 0.085 ), 0.5 + 0.5 * sin( age * 0.021 ) * sin( age * 0.0083 + 1.0 ) );
	col += vec3( 0.05, 0.10, 0.18 ) * smoothstep( 0.03, 0.0, abs( fract( age / 120.0 ) - 0.5 ) ) * 0.35 * step( uv.x, NOW );
	if( uv.x < NOW )
	{
		vec4 s = texture( A, vec2( line / wide, uv.y ) );
		vec4 up = texture( A, vec2( line / wide, uv.y + 1.6 / float( World.y ) ) ), down = texture( A, vec2( line / wide, uv.y - 1.6 / float( World.y ) ) );
		float n = s.r, seen = smoothstep( 0.0, 0.10, uv.x );
		float body = smoothstep( 0.03, 0.30, n ), edge = clamp( abs( up.r - down.r ) * 6.0, 0.0, 1.0 ) * smoothstep( 0.01, 0.08, n );
		vec3 c = dye( s.g );
		float veins = smoothstep( 0.20, 0.0, abs( fract( s.g * 40.0 ) - 0.5 ) );
		col += c * ( 0.55 * body + 0.65 * edge ) * seen * ( 0.72 + 0.45 * veins );
		col += ( 0.5 + 0.5 * c ) * exp( -0.010 * back ) * body * 0.55 * seen;
		col += c * 0.12 * smoothstep( 0.0, 0.05, n ) * seen;
		// The layer of ash that the great dying left behind
		if( age > 780.0 )
			col += vec3( 1.00, 0.55, 0.22 ) * ( smoothstep( 7.0, 0.0, abs( era - 7.0 ) ) * 0.55 + 0.16 * exp( -0.05 * era ) ) * seen * ( 0.7 + 0.3 * hash2( vec2( floor( age ), floor( uv.y * 288.0 ) ) ).x );
	}
	else
	{
		// What there is to eat, pitch by pitch
		float bar = floor( uv.y * 48.0 ), mid = ( bar + 0.5 ) / 48.0;
		vec4 s = texelFetch( A, ivec2( head, int( mid * float( World.y ) ) ), 0 );
		float full = clamp( s.b / 1.35, 0.0, 1.0 ), x = ( uv.x - NOW - 0.012 ) / ( 1.0 - NOW - 0.030 );
		float on = step( 0.0, x ) * step( x, full ) * smoothstep( 0.42, 0.32, abs( fract( uv.y * 48.0 ) - 0.5 ) );
		col += mix( vec3( 0.10, 0.26, 0.45 ), dye( s.g ), smoothstep( 0.03, 0.2, s.r ) ) * on * ( 0.35 + 0.9 * smoothstep( 0.03, 0.3, s.r ) );
	}
	col += vec3( 0.9, 0.95, 1.0 ) * smoothstep( 0.0016 + px, 0.0016 - px, abs( uv.x - NOW ) * aspect ) * 0.6;
	// How many kinds there are
	const float H = 0.062;
	vec2 corner_ = vec2( 0.055, 0.885 );
	if( p.y > corner_.y - 0.03 && p.y < corner_.y + H + 0.03 && p.x < corner_.x + 11.0 * H )
	{
		int kinds = 0;
		bool in_ = false;
		for( int y = 0; y < World.y; ++y )
		{
			float n = texelFetch( A, ivec2( head, y ), 0 ).r;
			if( !in_ && n > 0.09 )
				in_ = true, ++kinds;
			else if( in_ && n < 0.045 )
				in_ = false;
		}
		const int WORD[ 7 ] = int[]( 28, 25, 14, 12, 18, 14, 28 );                                               // SPECIES
		float d = 9.0;
		vec2 at = ( p - corner_ ) / H;
		int digits = kinds > 9 ? 2 : 1;
		for( int i = 0; i < 10; ++i )
		{
			int code = i < digits ? ( digits == 2 && i == 0 ? kinds / 10 : kinds % 10 ) : i == digits ? -1 : i - digits - 1 < 7 ? WORD[ min( i - digits - 1, 6 ) ] : -1;
			if( kinds == 1 && i - digits - 1 == 6 )
				code = 28;
			vec2 l = at - vec2( 0.92 * float( i ), 0.0 );
			if( code >= 0 && l.x > -0.4 && l.x < 1.0 )
				d = min( d, glyphSDF( l, code ) );
		}
		col = applyLabelScreen( col, d * H, H, vec3( 1.0, 0.96, 0.86 ), px );
	}
	fragColor = opaque( col );
}
