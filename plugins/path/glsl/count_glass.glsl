// LAST GLASS. A glass of something golden, very near. The bubbles come up in strings, each string with its pitch, and hold together
// for as long as they say how late it is.
vec3 bubbles( vec2 p, float size, float speed, float inside, float seed, out float cover )
{
	//A sheet of bubbles that rises. inside: how much a figure swells them. Gives slope in xy and thickness in z.
	vec2 q = vec2( p.x + 0.010 * sin( 9.0 * p.y + seed + 0.6 * Time ), p.y - speed * Time ) / size, c = floor( q );
	vec3 best = vec3( 0 );
	cover = 0.0;
	for( int i = 0; i < 9; ++i )
	{
		vec2 o = c + vec2( i % 3 - 1, i / 3 - 1 ), h = hash2( o + seed );
		float loud = heard( floor( 32.0 * fract( o.x * 0.371 + seed ) ), 0.15 + 0.35 * h.y );
		float r = ( 0.10 + 0.16 * h.x * h.x ) * mix( 0.35 + 0.9 * loud, 1.75, inside );
		vec2 v = ( q - o - 0.5 - 0.42 * ( h.yx - 0.5 ) ) / r;
		float l = dot( v, v );
		if( l < 1.0 && 1.0 - l > best.z * 0.0 && h.y > mix( 0.72, 0.0, inside ) )
		{
			best = vec3( v, sqrt( 1.0 - l ) );
			cover = smoothstep( 1.0, 0.80, l );
		}
	}
	return best;
}
void main()
{
	readClock();
	float wide = 0.5 * Size.x / Size.y, px = 1.0 / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float strike = lastMinute || party ? exp( -4.0 * tick ) : 0.0;
	vec2 sway = 0.004 * vec2( flow( p * 3.0, 0.8 * Time ), flow( p * 3.0 + 5.0, 0.8 * Time ) );
	float d = clockAt( p + sway, vec2( wide * 0.90, 0.37 ) );
	//The drink: light comes from behind and below, the wall of the glass is dark at the sides.
	float side = abs( p.x ) / wide, up = p.y + 0.5;
	vec3 col = mix( vec3( 0.42, 0.170, 0.018 ), vec3( 0.62, 0.36, 0.060 ), smoothstep( 0.0, 1.0, up + 0.25 * flow( p * 1.4, 0.15 * Time ) ) );
	col *= mix( 1.0, 0.16, smoothstep( 0.45, 1.05, side ) ) * ( 0.42 + 0.55 * exp( -2.6 * dot( p - vec2( 0.1, -0.15 ), p - vec2( 0.1, -0.15 ) ) ) ) * ( 0.80 + 0.35 * Bass );
	//Threads of light that the curved glass throws.
	float fold = abs( flow( vec2( p.x * 3.0, p.y * 0.8 ) + 0.4 * flow( p * 2.0, 0.2 * Time ), 0.12 * Time ) );
	col += vec3( 1.0, 0.62, 0.16 ) * 0.20 * pow( 1.0 - min( fold * 2.2, 1.0 ), 8.0 ) * ( 1.0 - 0.8 * smoothstep( 0.5, 1.0, side ) );
	//Behind the figures the drink is dark, so that they stand out.
	float in2 = smoothstep( 0.004, -0.006, d ), shade = smoothstep( 0.050, 0.0, d );
	col = mix( col, vec3( 0.050, 0.014, 0.002 ), 0.80 * shade );
	col = mix( col, vec3( 0.98, 0.78, 0.40 ) * ( 0.62 + 0.45 * strike + 0.15 * Bass ), in2 );
	vec3 lamp = normalize( vec3( -0.4, 0.65, 0.65 ) );
	for( int layer = 0; layer < 3; ++layer )
	{
		float L = float( layer ), size = layer == 0 ? 0.030 : layer == 1 ? 0.044 : 0.075, cover;
		vec3 b = bubbles( p + 0.31 * L, size, 0.05 + 0.035 * L + 0.02 * L * L, layer == 2 ? 0.0 : in2, 17.0 * L + 3.0, cover );
		if( cover <= 0.0 )
			continue;
		//A bubble is a hole in the drink: dark at its rim, bright where the light goes straight through, and a star on it.
		vec3 n = vec3( b.xy, b.z );
		float rim = dot( 1.0 - b.z, 1.0 - b.z ), star = smoothstep( 0.90, 0.985, dot( n, lamp ) ), under = smoothstep( 0.55, 1.0, dot( b.xy, vec2( 0.35, -0.75 ) ) );
		vec3 seen = mix( col * mix( 1.15, 1.30, in2 ), mix( vec3( 0.20, 0.070, 0.006 ), vec3( 0.55, 0.27, 0.05 ), in2 ), 0.80 * rim ) + vec3( 1.0, 0.80, 0.42 ) * 0.75 * under + vec3( 1.0, 0.97, 0.88 ) * 1.5 * star;
		col = mix( col, seen, cover * ( layer == 2 ? 0.75 : 1.0 ) );
	}
	//At midnight it foams over.
	float foam = party ? 0.18 + 0.06 * sin( 0.4 * Time ) : 0.055, top = 0.5 - foam + 0.012 * flow( vec2( p.x * 6.0, 0.4 * Time ), 0.0 );
	if( p.y > top - 0.03 )
	{
		vec4 c = cellsAt( vec2( p.x, p.y + 0.02 * Time ) * mix( 34.0, 60.0, smoothstep( top, 0.5, p.y ) ), 1.0, 0.6 * Time );
		float in3 = smoothstep( -0.012, 0.012, p.y - top );
		vec3 white = mix( vec3( 0.50, 0.33, 0.13 ), vec3( 0.95, 0.86, 0.66 ), smoothstep( 0.0, 0.30, c.y ) ) * ( 0.55 + 0.35 * hash1( c.zw ) + 0.5 * heard( floor( 32.0 * hash1( c.zw + 3.0 ) ), 0.1 ) );
		col = mix( col, white * ( 1.0 - 0.6 * smoothstep( 0.6, 1.0, side ) ), in3 * ( 1.0 - in2 ) * ( 1.0 - 0.7 * shade ) );
	}
	if( party )
		col += rockets( p, wide ) * vec3( 0.9, 0.7, 0.4 ) * 0.55 * ( 1.0 - in2 );
	//The glass itself: two long lights at its sides.
	col += vec3( 0.75, 0.82, 0.95 ) * 0.20 * smoothstep( 0.020, 0.0, abs( side - 0.90 ) ) * smoothstep( -0.5, 0.2, p.y );
	col += vec3( 0.75, 0.82, 0.95 ) * 0.10 * smoothstep( 0.012, 0.0, abs( side - 0.955 ) );
	fragColor = film( col * 0.85 );
}
