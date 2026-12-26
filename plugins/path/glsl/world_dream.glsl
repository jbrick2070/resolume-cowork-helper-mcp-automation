// A machine that has seen thirty-nine raised hands, and dreams of a crowd. It knows only small pieces: what may lie beside what.
// So every piece is right and the whole is not: count the fingers. This is why such machines get hands wrong.
// From noise to picture: every point asks which piece of its memory looks most like what is there now, and all pieces that cover a point vote.
// A.r: the picture (how far the hand comes towards us), A.g: how much noise there is, A.ba: the piece that this point remembers best.
// B.r: the memory.
layout( location = 0 ) out vec4 a;
layout( location = 1 ) out vec4 b;
const ivec2 MANY = ivec2( 13, 3 );

float limb( vec2 p, vec2 u, vec2 v, float r0, float r1 )
{
	vec2 w = v - u;
	float h = clamp( dot( p - u, w ) / dot( w, w ), 0.0, 1.0 ), l = length( p - u - w * h ), r = mix( r0, r1, h );
	return l < r ? sqrt( 1.0 - l * l / ( r * r ) ) * r : -( l - r );
}
float join( float x, float y ) { float k = 0.030, h = clamp( 0.5 + 0.5 * ( x - y ) / k, 0.0, 1.0 ); return mix( y, x, h ) + k * h * ( 1.0 - h ); }
// One hand. p: 0 to 1 upwards. Which fingers stand is one of the numbers from none to five
float hand( vec2 p, int n )
{
	vec2 h1 = hash2( vec2( n, 3 ) ), h2 = hash2( vec2( n, 4 ) );
	int up = n % 8 < 5 ? 5 : n % 8 == 5 ? 2 : n % 8 == 6 ? 1 : 3;
	float side = n % 2 == 0 ? 1.0 : -1.0;
	p.x *= side;
	p = rot( 0.32 * ( h1.x - 0.5 ) ) * ( p - vec2( 0.0, 0.42 ) );
	float d = limb( p, vec2( 0.01, -0.62 ), vec2( 0.0, -0.10 ), 0.080, 0.066 );                       // the arm
	d = join( d, limb( p, vec2( -0.030, -0.03 ), vec2( -0.045, 0.085 ), 0.088, 0.078 ) );            // the palm
	d = join( d, limb( p, vec2( 0.040, -0.03 ), vec2( 0.045, 0.075 ), 0.085, 0.074 ) );
	for( int f = 0; f < 4; ++f )
	{
		float x = -0.088 + 0.059 * float( f ), spread = ( float( f ) - 1.5 ) * ( 0.05 + 0.13 * h1.y );
		float reach = ( f == 0 ? 0.175 : f == 1 ? 0.225 : f == 2 ? 0.240 : 0.200 );
		bool stands = up == 5 || f >= 4 - up;
		if( !stands )
			reach = 0.045;
		vec2 root = vec2( x, 0.105 - 0.10 * x * x * 30.0 ), way = vec2( sin( spread ), cos( spread ) ), bent = rot( ( h2.x - 0.5 ) * 0.30 ) * way;
		float r = f == 0 ? 0.026 : 0.031;
		d = max( d, limb( p, root, root + way * reach * 0.55, r * 1.06, r ) );
		d = join( d, limb( p, root + way * reach * 0.55, root + way * reach * 0.55 + bent * reach * 0.45, r, r * 0.86 ) );
	}
	float open = up == 5 ? 0.75 + 0.35 * h2.y : up == 3 ? 0.8 : -0.35;
	vec2 thumb = vec2( 0.090, -0.055 ), w1 = vec2( sin( open ), cos( open ) );
	d = join( d, limb( p, thumb, thumb + w1 * 0.105, 0.044, 0.034 ) );
	return join( d, limb( p, thumb + w1 * 0.105, thumb + w1 * 0.105 + rot( 0.25 ) * w1 * 0.080, 0.034, 0.027 ) );
}
float memory( ivec2 p )                                    // what it has seen: hands, close together
{
	ivec2 tile = World / MANY, t = clamp( p / tile, ivec2( 0 ), MANY - 1 );
	vec2 q = ( vec2( p - t * tile ) + 0.5 ) / vec2( tile );
	float aspect = float( tile.x ) / float( tile.y );
	return clamp( 0.10 + 6.5 * hand( vec2( ( q.x - 0.5 ) * aspect, q.y * 0.92 + 0.02 ), t.x + t.y * MANY.x ), 0.0, 0.85 );
}

const int REACH = 3;
float seen( ivec2 p ) { return texelFetch( A, ( p + World ) % World, 0 ).r; }
float known( ivec2 p ) { return texelFetch( B, inside( p ), 0 ).r; }
float miss( ivec2 p, ivec2 m, int wide, float limit )
{
	float s = 0.0;
	for( int j = -REACH; j <= REACH && s < limit; ++j )
		for( int i = -REACH; i <= REACH; ++i )
		{
			float d = seen( p + wide * ivec2( i, j ) ) - known( m + wide * ivec2( i, j ) );
			s += d * d;
		}
	return s;
}

void main()
{
	ivec2 p = ivec2( gl_FragCoord.xy );
	if( Round == 0 )
	{
		vec2 h = dice( p, 1 );
		a = vec4( h.x, 1.0, dice( p, 2 ) * vec2( World ) );
		b = vec4( memory( p ), 0.0, 0.0, 0.0 );
		return;
	}
	b = texelFetch( B, p, 0 );
	vec4 me = texelFetch( A, p, 0 );
	// How deep the sleep is here. Waves of forgetting run through the crowd, and loud pitches wake the dream where they sound
	vec2 q = vec2( p ) / float( World.y );
	float cycle = fract( float( Round ) / 900.0 + 0.55 * q.x + 0.25 * flow( q * 1.5, 0.0 ) );
	float fresh = smoothstep( 0.02, 0.0, abs( cycle - 0.02 ) );
	float noise = max( me.g * 0.988, fresh );
	float loud = heard( 0.04 + 0.92 * float( p.x ) / float( World.x ) );
	noise = max( noise, 0.40 * smoothstep( 0.55, 0.95, loud ) * step( 0.80, dice( p / 24, Round / 40 ).x ) );
	int wide = noise > 0.60 ? 5 : noise > 0.36 ? 4 : noise > 0.22 ? 3 : noise > 0.11 ? 2 : 1;
	// Look for a better piece: the one my neighbour found, one step on; and a wild guess, nearer and nearer
	ivec2 best = ivec2( me.ba );
	float low = miss( p, best, wide, 1e9 );
	const ivec2 SIDE[ 4 ] = ivec2[]( ivec2( 1, 0 ), ivec2( -1, 0 ), ivec2( 0, 1 ), ivec2( 0, -1 ) );
	int jump = 1 << ( Round % 3 );
	for( int i = 0; i < 4; ++i )
	{
		ivec2 o = SIDE[ i ] * jump, at = p + o;
		at = ( at + World ) % World;
		ivec2 m = ivec2( texelFetch( A, at, 0 ).ba ) - o;
		if( m != inside( m ) )
			continue;
		float s = miss( p, m, wide, low );
		if( s < low )
			low = s, best = m;
	}
	for( int i = 0; i < 2; ++i )
	{
		vec2 h = dice( p, Round * 3 + i );
		ivec2 m = i == 0 ? inside( ivec2( h * vec2( World ) ) ) : inside( best + ivec2( ( h - 0.5 ) * 28.0 ) );
		float s = miss( p, m, wide, low );
		if( s < low )
			low = s, best = m;
	}
	// The vote of all pieces that cover this point
	float sum = 0.0, all = 0.0;
	for( int j = -2; j <= 2; ++j )
		for( int i = -2; i <= 2; ++i )
		{
			ivec2 o = wide * ivec2( i, j ), at = ( p + o + World ) % World;
			float w = exp( -0.22 * float( i * i + j * j ) );
			sum += w * known( ivec2( texelFetch( A, at, 0 ).ba ) - o );
			all += w;
		}
	float x = mix( me.r, sum / all, 0.42 );
	vec2 h = dice( p, Round * 3 + 2 );
	float grain = sqrt( -2.0 * log( max( h.x, 1e-5 ) ) ) * cos( TAU * h.y );
	x += grain * 0.22 * noise * noise;
	if( fresh > 0.5 )
		x = mix( x, 0.3 + 0.35 * grain, 0.5 );
	a = vec4( clamp( x, -0.3, 1.2 ), noise, vec2( best ) + 0.25 );
}
