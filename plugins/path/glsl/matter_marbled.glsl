// MARBLED PAPER. Paint floats on a bath, and rakes are drawn through it: first a wide one across, then a fine one down, then a stylus.
// The fine rake has a tooth for every pitch. A tooth pulls the paint as far as it hears, and the sheet moves on under it, so the
// pattern is the last second of the music, combed.
vec3 paint( float n )
{
	int k = int( mod( n, 7.0 ) );
	return k == 0 ? vec3( 0.012, 0.030, 0.17 ) : k == 1 ? vec3( 0.80, 0.72, 0.56 ) : k == 2 ? vec3( 0.48, 0.030, 0.022 ) : k == 3 ? vec3( 0.72, 0.36, 0.035 ) : k == 4 ? vec3( 0.010, 0.13, 0.13 ) : k == 5 ? vec3( 0.80, 0.72, 0.56 ) : vec3( 0.018, 0.014, 0.020 );
}
void main()
{
	float wide = Size.x / Size.y, px = 1.0 / Size.y;
	vec2 s = ( uv - 0.5 ) * vec2( wide, 1.0 ), p = s, whole = vec2( 0 );
	//Backwards, from the paper to the paint as it first fell. The stylus came last.
	for( int i = 0; i < 3; ++i )
	{
		float k = float( i );
		vec2 c = vec2( ( k - 1.0 ) * 0.33 * wide + 0.05 * sin( 0.10 * Time + k ), 0.17 * sin( 2.6 * k + 0.9 + 0.07 * Time ) ), d = p - c;
		float r = length( d ), R = 0.105 + 0.02 * sin( k ), pull = ( 1.5 + 1.1 * warmth( 3.0 + 9.0 * k, 0.4 ) ) * exp( -abs( r - R ) / 0.050 );
		p = c + rot( i % 2 == 0 ? pull : -pull ) * d;
	}
	//The fine rake, from below upwards. Its teeth stand a pitch apart.
	float teeth = 32.0, x = ( p.x / wide + 0.5 ) * teeth, tooth = floor( x ), off = abs( x - tooth - 0.5 ) / teeth * wide;
	float ago = clamp( 0.5 - p.y, 0.0, 1.0 ) * 0.9, heardNow = heard( clamp( tooth, 0.0, 31.0 ), ago );
	float gap = wide / teeth;
	p.y -= 0.105 * ( 0.55 + 1.15 * heardNow ) * ( gap * 0.33 ) / ( off + gap * 0.16 );
	//The wide rake across, every other tooth the other way.
	float lane = p.y * 4.2, one = floor( lane ), away = abs( lane - one - 0.5 ) / 4.2;
	p.x += ( mod( one, 2.0 ) < 0.5 ? 0.34 : -0.34 ) * 0.060 / ( away + 0.050 );
	p.x += 0.020 * Time;
	p.y += 0.015 * Time;
	//The paint as it fell: drop into drop into drop.
	vec4 c = cellsAt( p * vec2( 2.1, 3.0 ) + 0.15 * vec2( flow( p * 3.0, 0.0 ), flow( p * 3.0 + 4.0, 0.0 ) ), 1.0, 0.0 );
	float rings = c.y * 13.0, n = floor( rings ), f = rings - n, start = floor( 7.0 * hash1( c.zw ) );
	float w = clamp( fwidth( rings ), 1e-4, 1.0 );
	vec3 col = paint( start + n );
	col = mix( col, paint( start + n + 1.0 ), smoothstep( 1.0 - w, 1.0, f ) * 0.5 );
	col = mix( col, paint( start + n - 1.0 ), smoothstep( w, 0.0, f ) * 0.5 * step( 0.5, n ) );
	//Where the paint was pushed together it is darker, and at its rim stands a line.
	col *= 0.80 + 0.35 * f;
	col *= 1.0 - 0.25 * smoothstep( 0.10 + w, 0.0, f ) * smoothstep( 0.8, 0.2, w );
	col *= 0.80 + 0.36 * rough( p * vec2( 30.0, 60.0 ), 4 );
	//Gold was thrown on it while it was wet.
	vec2 g = p * 95.0, gc = floor( g ), gh = hash2( gc + 5.0 );
	float fleck = step( 0.955, gh.x ) * smoothstep( 0.42, 0.22, length( g - gc - 0.5 ) * ( 0.7 + 0.8 * bumps( g * 3.0 ) ) );
	float glint = 0.5 + 0.5 * sin( 0.9 * Time + TAU * gh.y + 5.0 * s.x );
	col = mix( col, vec3( 0.75, 0.45, 0.12 ) * ( 0.45 + 0.9 * glint * glint + 1.2 * Highs * glint ), fleck );
	//What a tooth hears just now shines wet behind it.
	col *= 1.0 + 1.3 * heardNow * exp( -7.0 * ago ) + 0.35 * heardNow;
	//Paper: fibres, and a sheet that is not quite flat under the lamp.
	float fibre = rough( s * vec2( 210.0, 150.0 ), 3 );
	col *= 0.86 + 0.28 * fibre;
	vec2 bend = vec2( flow( s * 1.1, 0.10 * Time ), flow( s * 1.1 + 6.0, 0.10 * Time ) );
	col *= 0.92 + 0.30 * dot( bend, vec2( -0.6, 0.8 ) ) - 0.30 * dot( s, s ) * 0.7;
	fragColor = film( col * 0.50 );
}
