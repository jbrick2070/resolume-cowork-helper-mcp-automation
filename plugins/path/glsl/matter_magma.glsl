// MAGMA. A skin of rock floats on what is still molten. The skin tears where it is thinnest, glows, and closes again.
// Every tear has a pitch, and the bass comes up from below: the whole lake swells. In silence it only breathes.
float crustAt( vec2 p, out float tear, out vec2 plate )
{
	vec2 w = p + 0.22 * vec2( flow( p * 1.3, 0.16 * Time ), flow( p * 1.3 + 7.7, 0.16 * Time ) );
	vec4 big = cellsAt( w, 0.95, 0.10 * Time ), small = cellsAt( w * 2.9 + 11.0, 0.95, 0.13 * Time );
	plate = big.zw;
	float heave = warmth( floor( 24.0 * hash1( plate + 5.0 ) ), 0.35 );
	float open = 0.022 + 0.055 * heave + 0.022 * flow( p * 0.7, 0.2 * Time );
	float ragged = 0.05 * ( rough( w * 9.0, 4 ) - 0.47 );
	float a = big.y + ragged, b = small.y / 2.9 + 0.6 * ragged + 0.030 + 0.09 * smoothstep( 0.1, 0.5, big.y );
	tear = min( a - open, b - 0.3 * open );
	//Ropes in the skin, dragged along by the flow, and grit on them.
	float ropes = sin( 46.0 * big.x + 9.0 * rough( w * 3.0, 3 ) ) * smoothstep( 0.0, 0.2, tear );
	return 0.55 * smoothstep( 0.0, 0.16, tear ) + 0.045 * ropes + 0.34 * rough( w * 6.0, 6 ) + 0.10 * hash1( plate );
}
void main()
{
	//Seen at a slant, from the shore.
	vec2 s = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float far = 1.0 / ( 1.45 - 0.95 * s.y );
	vec2 p = vec2( s.x, s.y ) * far * 5.2 + vec2( 0.05 * Time, 0.12 * Time );
	p += 0.012 * vec2( sin( 40.0 * s.y - 5.0 * Time ), 0.0 ) * smoothstep( 0.0, 0.5, s.y );//Hot air.
	float tear;
	vec2 plate;
	float h = crustAt( p, tear, plate );
	vec2 slope = clamp( slopeBefore() * Size.y / ( 5.2 * far ), -4.0, 4.0 );
	vec3 n = normalize( vec3( -slope * 0.42, 1.0 ) ), moon = normalize( vec3( -0.6, 0.75, 0.55 ) ), eye = normalize( vec3( -s * 0.6 + vec2( 0, -0.55 ), 1.0 ) );
	float loud = warmth( floor( 24.0 * hash1( plate + 5.0 ) ), 0.30 );
	float under = 0.50 + 0.16 * flow( p * 2.0, 0.6 * Time ) + 0.15 * flow( p * 6.0 - 0.3 * Time, 0.8 * Time ) + 0.16 * Bass + 0.20 * loud;
	//The melt: darker threads of skin on it that are already setting.
	float skin = smoothstep( 0.52, 0.64, rough( p * 5.0 + 0.5 * vec2( flow( p, 0.4 * Time ), Time * 0.12 ), 5 ) );
	vec3 melt = ember( under - 0.22 * skin ) * 0.95;
	float glow = exp( -max( tear, 0.0 ) * 15.0 ), near = exp( -max( tear, 0.0 ) * 60.0 );
	vec3 rock = mix( vec3( 0.012, 0.012, 0.015 ), vec3( 0.034, 0.028, 0.028 ), hash1( plate ) ) * ( 0.25 + 1.5 * max( dot( n, moon ), 0.0 ) );
	rock += vec3( 0.35, 0.45, 0.7 ) * shine( n, moon, eye, 0.62 ) * 0.14;
	rock += ember( 0.40 * near + 0.26 * glow * ( 0.6 + 0.6 * loud ) ) * ( 0.35 + 0.65 * max( n.z, 0.0 ) ) * 0.7;//The edge is still red, and the melt lights the stone beside it.
	vec3 col = mix( melt, rock, smoothstep( -0.006, 0.010, tear ) );
	//Haze over the far side, red from below.
	col = mix( col, vec3( 0.11, 0.018, 0.006 ) * ( 0.7 + 0.5 * Bass ), 0.55 * smoothstep( 0.05, 0.62, s.y ) );
	//Sparks rise where it tears.
	for( int i = 0; i < 2; ++i )
	{
		vec2 g = s * ( 15.0 + 9.0 * float( i ) ) + vec2( 0.6 * sin( 1.3 * s.y * 6.0 + Time ), -( 2.2 + float( i ) ) * Time ), gc = floor( g );
		vec2 gh = hash2( gc + 50.0 * float( i ) );
		float on = step( 1.0 - 0.07 - 0.10 * Highs, gh.x ), d = length( ( g - gc - 0.2 - 0.6 * gh.yx ) * vec2( 1.0, 0.7 ) );
		col += on * vec3( 1.0, 0.30, 0.04 ) * 1.6 * exp( -d * d * 420.0 );
	}
	fragColor = film( col, h - 0.5 );
}
