// CORAL. A brain coral under six metres of water. Its folds are grown, not drawn: two stuffs feed each other and make them. The light
// that the waves gather runs over it, and along the valleys, where the animals sit, it shines by itself, every valley at its pitch.
uniform sampler2D A;
uniform ivec2 World;
float fold( vec2 at )
{
	vec2 e = 0.6 / vec2( World );
	return 0.25 * ( texture( A, at + e ).g + texture( A, at - e ).g + texture( A, at + vec2( e.x, -e.y ) ).g + texture( A, at + vec2( -e.x, e.y ) ).g );
}
float sunlight( vec2 p )//what the waves above gather
{
	float sum = 0.0;
	for( int i = 0; i < 2; ++i )
	{
		vec2 q = p * ( 2.2 + 1.3 * float( i ) ) + vec2( 0.13, 0.08 ) * Time * ( i == 0 ? 1.0 : -1.3 );
		q += 0.35 * vec2( flow( q * 0.9, 0.35 * Time ), flow( q * 0.9 + 7.0, 0.35 * Time ) );
		vec2 c = floor( q );
		float d1 = 9.0, d2 = 9.0;
		for( int k = 0; k < 9; ++k )
		{
			vec2 o = c + vec2( k % 3 - 1, k / 3 - 1 ), r = o + siteOf( o, 1.0, 1.1 * Time ) - q;
			float d = dot( r, r );
			if( d < d1 )
				d2 = d1, d1 = d;
			else
				d2 = min( d2, d );
		}
		sum += exp( -9.0 * ( sqrt( d2 ) - sqrt( d1 ) ) );
	}
	return sum;
}
void main()
{
	float wide = 0.5 * Size.x / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float v = fold( uv ), ridge = smoothstep( 0.08, 0.30, v );

	float teeth = rough( p * 130.0, 3 ), h = 0.030 * ridge + 0.0035 * teeth * ridge + 0.0022 * rough( p * 60.0, 3 );
	vec2 slope = clamp( slopeBefore() * Size.y * 0.030, -2.2, 2.2 );
	vec3 eye = vec3( 0, 0, 1 ), n = normalize( normalize( vec3( -slope, 1.0 ) ) + vec3( 1.15 * p, 0.0 ) );//The head is round.
	vec3 sun = normalize( vec3( -0.42, 0.62, 0.72 ) );
	//Each valley sounds: neighbours are close in pitch, as they are close in place.
	float row = 31.0 * clamp( 0.5 + 0.5 * p.x / wide * 0.9 + 0.14 * sin( 5.0 * p.y + 1.0 ), 0.0, 1.0 );
	float sounding = warmth( row, 0.16 );
	vec3 rock = mix( vec3( 0.42, 0.17, 0.10 ), vec3( 0.62, 0.36, 0.13 ), rough( p * 3.4 + 2.0, 4 ) + 0.25 * p.y );
	rock = mix( rock, vec3( 0.62, 0.25, 0.32 ), smoothstep( 0.5, 0.75, rough( p * 1.7 + 11.0, 4 ) ) );
	vec3 flesh = mix( vec3( 0.004, 0.070, 0.060 ), vec3( 0.010, 0.13, 0.035 ), rough( p * 2.6 + 30.0, 3 ) );
	//The animals: their arms stand in rows along the foot of the ridge.
	float foot = smoothstep( 0.05, 0.12, v ) * smoothstep( 0.24, 0.14, v );
	vec2 g = p * 120.0 + 0.7 * vec2( flow( p * 8.0, 0.5 * Time ), flow( p * 8.0 + 3.0, 0.5 * Time ) );
	float arms = smoothstep( 0.42, 0.12, grainAt( g ).x ) * foot;
	vec3 skin = mix( flesh, rock * ( 0.7 + 0.6 * teeth ), ridge );
	float light = max( dot( n, sun ), 0.0 ), deep = mix( 0.35, 1.0, smoothstep( 0.0, 0.7, ridge ) );
	float caught = sunlight( p + 0.05 * n.xy );
	vec3 sea = vec3( 0.80, 0.90, 0.95 );//The red has stayed in the water above.
	vec3 col = skin * sea * ( light * light * deep * ( 0.12 + 3.4 * caught ) + 0.07 * deep );
	col += sea * 0.10 * shine( n, sun, eye, 0.42 ) * ( 0.4 + caught );
	col += arms * vec3( 0.30, 0.62, 0.38 ) * ( 0.10 + 0.35 * light );
	//What it makes itself: green light in the valleys, and it runs along them.
	float run = 0.55 + 0.45 * sin( 40.0 * v + 9.0 * p.x + 7.0 * p.y - 5.0 * Time );
	col += ( vec3( 0.02, 0.85, 0.30 ) * ( 1.0 - ridge ) * ( 0.5 + 0.6 * run ) + vec3( 0.75, 1.0, 0.35 ) * arms * 1.4 ) * smoothstep( 0.15, 0.9, sounding ) * 0.75;
	//Water between here and there, and the head falls away into it.
	float away = smoothstep( 0.22, 0.72, length( ( p - vec2( -0.10, 0.06 ) ) / vec2( 1.35, 1.0 ) ) );
	col = mix( col, vec3( 0.001, 0.020, 0.045 ), 0.92 * away );
	//Sand that floats by.
	vec2 f = p * 13.0 + vec2( 0.25 * Time, 0.07 * Time ), c = floor( f ), r2 = hash2( c + 90.0 );
	col += vec3( 0.35, 0.55, 0.60 ) * smoothstep( 0.05, 0.0, length( f - c - 0.2 - 0.6 * r2 ) ) * step( 0.80, r2.x ) * 0.35;
	fragColor = film( col * 0.95, h * 34.0 );
}
