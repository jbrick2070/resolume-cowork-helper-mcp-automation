// QUICKSILVER. Drops of mercury in a black dish. They roll, meet, become one drop and part again: a surface that will not
// be cut. Their skin rings with their own pitches, and the only colours are those of the lamps in the room.
const int N = 18;
vec3 drops[ N ];
float bodyAt( vec2 p )
{
	float sum = 0.0;
	for( int i = 0; i < N; ++i )
	{
		vec2 d = p - drops[ i ].xy;
		float r = drops[ i ].z, q = dot( d, d ) / ( r * r );
		sum += q < 6.25 ? pow( 1.0 - q / 6.25, 3.0 ) : 0.0;
	}
	return sum;
}
//How high the metal stands: a drop is round at the rim and flat on top.
float highAt( float body ) { float k = max( body - 0.62, 0.0 ); return 0.135 * sqrt( 1.0 - exp( -3.4 * k ) ); }
vec3 room( vec3 r )
{
	//Three long lamps, a window, and a dark floor.
	float a = atan( r.x, r.z ), high = r.y + 0.10 * sin( 2.0 * a + 0.1 * Time );
	vec3 c = mix( vec3( 0.36, 0.40, 0.46 ), vec3( 0.95, 1.0, 1.05 ), smoothstep( -0.10, 0.75, high ) );//A pale wall
	c = mix( c, vec3( 0.012, 0.014, 0.020 ), smoothstep( -0.10, -0.16, high ) );//above a dark table.
	c = mix( c, vec3( 0.05, 0.055, 0.07 ), smoothstep( 0.03, 0.0, abs( high - 0.22 ) - 0.05 ) );//A shelf.
	c += vec3( 0.30, 0.34, 0.42 ) * smoothstep( 0.05, 0.0, abs( high + 0.42 ) - 0.03 );
	c += vec3( 1.00, 0.95, 0.88 ) * 2.6 * smoothstep( 0.05, 0.0, abs( r.y - 0.62 ) - 0.09 ) * smoothstep( 0.9, 0.8, abs( a + 0.35 ) );
	c += vec3( 1.00, 0.16, 0.34 ) * ( 0.8 + 1.6 * warmth( 6.0, 0.3 ) ) * smoothstep( 0.04, 0.0, abs( a - 1.15 ) - 0.10 ) * smoothstep( -0.75, -0.4, r.y );
	c += vec3( 0.06, 0.42, 1.00 ) * ( 0.9 + 1.6 * warmth( 14.0, 0.3 ) ) * smoothstep( 0.04, 0.0, abs( a + 1.35 ) - 0.12 ) * smoothstep( -0.75, -0.4, r.y );
	vec2 w = vec2( a * 1.4, r.y * 2.2 + 0.9 );
	c += vec3( 0.55, 0.75, 1.0 ) * 1.3 * step( abs( w.x - 0.2 ), 0.42 ) * step( abs( w.y ), 0.30 ) * step( 0.03, abs( w.x - 0.2 ) ) * step( 0.03, abs( w.y ) );
	return c;
}
void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float wide = 0.5 * Size.x / Size.y;
	for( int i = 0; i < N; ++i )
	{
		float k = float( i );
		vec2 h = hash2( vec2( k, 4.0 ) ), h2 = hash2( vec2( k, 9.0 ) );
		float t = 0.16 * Time * ( 0.6 + 0.8 * h2.x );
		vec2 c = vec2( ( wide - 0.10 ) * sin( t + TAU * h.x + 1.1 * sin( 0.43 * t + k ) ), 0.38 * sin( 1.31 * t + TAU * h.y + 0.9 * sin( 0.37 * t ) ) );
		//The bass tilts the dish towards the middle.
		c *= 0.92 - 0.16 * Bass;
		drops[ i ] = vec3( c, 0.045 + 0.085 * h2.y * h2.y + ( i == 0 ? 0.08 : 0.0 ) + 0.012 * heard( 2.0 + 2.0 * k, 0.0 ) );
	}
	float body = bodyAt( p ), e = 0.0022;
	float z = highAt( body );
	//Rings run outwards on every drop from its middle, one for each sound.
	vec2 ringing = vec2( 0 );
	for( int i = 0; i < N; ++i )
	{
		float d = length( p - drops[ i ].xy ) / drops[ i ].z;
		if( d < 1.7 )
			ringing += ( p - drops[ i ].xy ) / ( d * drops[ i ].z + 1e-4 ) * heard( 1.0 + 1.7 * float( i ), 0.03 + 0.22 * d ) * sin( 17.0 * d - 9.0 * Time ) * smoothstep( 0.0, 0.2, d ) * smoothstep( 1.7, 0.6, d );
	}
	vec2 g = vec2( highAt( bodyAt( p + vec2( e, 0 ) ) ) - highAt( bodyAt( p - vec2( e, 0 ) ) ), highAt( bodyAt( p + vec2( 0, e ) ) ) - highAt( bodyAt( p - vec2( 0, e ) ) ) ) / ( 2.0 * e );
	vec3 n = normalize( vec3( -g + 0.20 * ringing + 0.012 * vec2( flow( p * 5.0, 0.4 * Time ), flow( p * 5.0 + 4.0, 0.4 * Time ) ), 1.0 ) );
	vec3 eye = normalize( vec3( p * 0.55, -1.0 ) ), r = reflect( eye, n );
	//The dish: black stone, polished, with the drops mirrored in it and their shade.
	float shade = smoothstep( 0.15, 0.62, body );
	vec3 fn = normalize( vec3( 0.03 * ( rough( p * 60.0, 2 ) - 0.4 ), 0.03 * ( rough( p * 60.0 + 9.0, 2 ) - 0.4 ), 1.0 ) );
	float rim = length( p * vec2( 0.5 / wide, 1.0 ) );
	vec3 stone = vec3( 0.012, 0.013, 0.017 ) * ( 0.7 + 0.9 * rough( p * 9.0, 5 ) ) + 0.012 * room( reflect( eye, fn ) );
	stone *= 1.0 - 0.72 * shade;
	float fresnel = 0.78 + 0.22 * pow( 1.0 - clamp( n.z, 0.0, 1.0 ), 3.0 );
	vec3 metal = room( r ) * fresnel * vec3( 0.96, 0.98, 1.0 );
	metal *= 0.35 + 0.65 * smoothstep( 0.0, 0.07, z );//Close to the stone it mirrors the stone.
	float w = max( fwidth( body ), 1e-6 );//Between the drops body is 0 all round: two equal edges are anything.
	fragColor = film( mix( stone, metal, smoothstep( 0.62 - w, 0.62 + w, body ) ) * ( 1.0 - 0.5 * rim * rim ) );
}
