// How one kind of animal becomes many (Dieckmann and Doebeli, 1999). Upwards: a trait, say the size of a beak. To the right: time.
// Those who are alike eat the same food and starve each other, so the crowd splits. The food is the music: every trait lives from one pitch.
// A: how many live, their family's mark, the food. One column of the picture for every generation, round and round.
layout( location = 0 ) out vec4 a;
layout( location = 1 ) out vec4 b;

void main()
{
	ivec2 p = ivec2( gl_FragCoord.xy );
	b = vec4( 0.0 );
	float x = ( gl_FragCoord.y ) / float( World.y );
	if( Round == 0 )
	{
		float n = exp( -2500.0 * ( x - 0.5 ) * ( x - 0.5 ) );
		a = p.x == 0 ? vec4( n, 0.5, 0.0, 0.0 ) : vec4( 0.0 );
		return;
	}
	a = texelFetch( A, p, 0 );
	if( p.x != Round % World.x )
		return;
	int last = ( Round - 1 ) % World.x;
	#define at( row ) texelFetch( A, ivec2( last, clamp( row, 0, World.y - 1 ) ), 0 )
	// The rivals: everybody whose trait is near
	float rivals = 0.0, sum = 0.0;
	for( int k = -30; k <= 30; ++k )                        // a flat top and steep sides: only then do gaps open between the kinds
	{
		float d = float( k * k ) / 441.0, w = exp( -d * d );
		rivals += w * ( p.y + k < 0 || p.y + k >= World.y ? 0.0 : at( p.y + k ).r );
		sum += w;
	}
	rivals /= sum;
	// The children differ a little from their parents. They bear the mark of the family, and it changes slowly
	vec4 me = at( p.y ), up = at( p.y + 1 ), down = at( p.y - 1 ), up2 = at( p.y + 2 ), down2 = at( p.y - 2 );
	float born = 0.80 * me.r + 0.080 * ( up.r + down.r ) + 0.020 * ( up2.r + down2.r );
	float mark = ( 0.80 * me.r * me.g + 0.080 * ( up.r * up.g + down.r * down.g ) + 0.020 * ( up2.r * up2.g + down2.r * down2.g ) ) / max( born, 1e-6 );
	mark += 0.0011 * ( x - 0.5 ) + 0.007 * ( dice( ivec2( p.y / 14, Round / 24 ), 31 ).x - 0.5 );
	float lean = 0.5 + 0.20 * sin( 0.21 * Time ) + 0.10 * sin( 0.13 * Time + 1.0 );
	float food = 0.50 * exp( -8.65 * ( x - lean ) * ( x - lean ) ) + 0.85 * heard( x );
	// Now and then something falls from the sky: for a while hardly anybody finds food, except in one narrow place
	const int ERA = 780;
	int era = Round / ERA, since = Round % ERA;
	float haven = 0.18 + 0.64 * dice( ivec2( era, 9 ), 37 ).x;
	bool famine = era > 0 && since < 90;
	if( famine )
		food *= exp( -190.0 * ( x - haven ) * ( x - haven ) );
	food = mix( me.b, food, famine ? 0.35 : 0.10 ) * smoothstep( 0.0, 0.04, x ) * smoothstep( 1.0, 0.96, x );
	float n = born * ( 1.0 + clamp( 0.45 * ( 1.0 - 3.2 * rivals / max( food, 0.0005 ) ), -0.6, 0.45 ) );
	n = n < ( famine ? 0.040 : 0.002 ) ? 0.0 : min( n, 1.5 );                   // the last few do not find each other
	if( Round % 240 == 0 && abs( x - haven ) < 0.01 )       // somebody always comes in from outside
		n = max( n, 0.05 ), mark = born > 0.01 ? mark : dice( ivec2( era, 4 ), 39 ).x;
	a = vec4( n, clamp( mark, 0.0, 1.0 ), food, 0.0 );
}
