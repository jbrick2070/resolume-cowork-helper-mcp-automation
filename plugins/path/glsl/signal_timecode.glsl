// The record that tells a computer where the needle is. Left and right groove carry the same tone, a quarter turn apart: together
// they are a coil. Seen from its end it is the ring in every digital DJ's window; lit from above and from the front it throws two waves, and those are the
// two channels. A turn that is wide is a one, a narrow one a zero, and so the coil spells its own position, sixteen turns to a number.
// Forward it winds one way, backward the other: high notes pull the record back like a hand.
uniform sampler2D Sound;
uniform float SoundNow, Bass, Mids, Highs, Time, Travel;
out vec4 fragColor;
const float THICK = 3.1, FLOOR = -1.18, WALL = 1.22, END = 2.75;   // turns to a unit of length; where the walls stand
float where;                                               // turn that passes the middle

float bit( float turn )                                    // two ones, a nought, and the number of this group of sixteen
{
	float k = mod( turn, 16.0 );
	uint n = uint( mod( floor( turn / 16.0 ), 8192.0 ) ) * 5741u;
	return k < 2.0 ? 1.0 : k < 3.0 ? 0.0 : float( ( n >> uint( k - 3.0 ) ) & 1u );
}
float wide( float s )                                      // how wide the coil is there. It changes while the wave is at its lowest
{
	float k = floor( s ), f = s - k;
	return mix( 0.50, 0.86, mix( bit( k ), bit( k + 1.0 ), smoothstep( 0.72, 1.0, f ) ) );
}
float loud( float x )                                      // the music runs along the wire and makes it swell
{
	float at = fract( SoundNow - ( 0.02 + 0.13 * ( x + 3.0 ) ) );
	return texture( Sound, vec2( at, 0.12 ) ).r + 0.6 * texture( Sound, vec2( at, 0.45 ) ).r;
}
float coil( vec3 p, out float s )
{
	float a = atan( p.z, p.y ) / TAU, x = p.x * THICK + where;
	s = floor( x - a + 0.5 ) + a;                          // the nearest turn
	float across = ( x - s ) / THICK, l = length( p.yz ), next = s + ( x > s ? 1.0 : -1.0 );
	float d = length( vec2( across, l - wide( s ) ) ), d2 = length( vec2( ( x - next ) / THICK, l - wide( next ) ) );
	if( d2 < d )
		d = d2, s = next;
	return 0.72 * ( d - 0.040 - 0.032 * clamp( loud( p.x ), 0.0, 1.0 ) );
}
float wave( vec2 q, float quarter )                        // one channel, as the shadow on a wall: how far from the line
{
	float s = q.x * THICK + where, d = 1e3;
	vec2 from = vec2( 0 );
	for( int i = -7; i <= 7; ++i )                         // so steep a line has to be measured piece by piece
	{
		float x = ( floor( s * 18.0 ) + float( i ) ) / 18.0;
		vec2 to = vec2( ( x - s ) / THICK, wide( x ) * cos( TAU * ( x - quarter ) ) - q.y );
		if( i > -7 )
		{
			vec2 way = to - from;
			d = min( d, length( from + way * clamp( -dot( from, way ) / dot( way, way ), 0.0, 1.0 ) ) );
		}
		from = to;
	}
	return d - 0.040 - 0.032 * clamp( loud( q.x ), 0.0, 1.0 );
}

void main()
{
	vec2 q = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	where = 1.55 * Travel - 1.5 * Highs - 0.9 * Mids + 64.0;
	float turn = 0.09 * sin( 0.11 * Time );
	vec3 eye = vec3( -2.35 + 0.4 * turn, 1.55 + 0.12 * sin( 0.13 * Time ), -4.35 );
	vec3 fw = normalize( vec3( 0.30, -0.16, 0.0 ) - eye ), side = normalize( cross( vec3( 0, 1, 0 ), fw ) ), up = cross( fw, side );
	vec3 rd = normalize( 1.42 * fw + q.x * side + q.y * up );
	// Three walls: the floor, the back and the end, where the ring is
	float tf = ( FLOOR - eye.y ) / rd.y, tb = ( WALL - eye.z ) / rd.z, te = ( END - eye.x ) / rd.x;
	tf = tf < 0.0 ? 1e4 : tf; tb = tb < 0.0 ? 1e4 : tb; te = te < 0.0 ? 1e4 : te;
	float far_ = min( tf, min( tb, te ) );
	vec3 p = eye + rd * far_;
	vec3 paper = vec3( 0.97, 0.93, 0.86 ), col;
	const vec3 A = vec3( 0.93, 0.16, 0.24 ), B = vec3( 0.05, 0.36, 0.88 );   // left and right
	float edge = min( abs( p.y - FLOOR ) + ( tf == far_ ? 9.0 : 0.0 ), min( abs( p.z - WALL ) + ( tb == far_ ? 9.0 : 0.0 ), abs( p.x - END ) + ( te == far_ ? 9.0 : 0.0 ) ) );
	float corner_ = 0.72 + 0.28 * smoothstep( 0.0, 0.9, edge );
	if( te == far_ )
	{
		col = paper * vec3( 0.90, 0.93, 1.0 ) * corner_;
		// What the needle has drawn: two rings, and the brush that draws them
		vec2 c = vec2( p.y, p.z );
		float l = length( c ), a = atan( c.y, c.x ) / TAU, now = where + END * THICK;
		float ink_ = 0.0;
		for( int i = 0; i < 9; ++i )
		{
			float s = floor( now - a ) + a - float( i );
			float d = abs( l - wide( s ) ) - 0.030;
			ink_ = max( ink_, smoothstep( 0.012, -0.004, d ) * exp( -0.20 * ( now - s ) ) );
		}
		col = mix( col, vec3( 0.13, 0.09, 0.30 ), 0.92 * ink_ );
		col *= 1.0 - 0.25 * smoothstep( 0.010, 0.0, min( abs( c.x ), abs( c.y ) ) - 0.002 ) * step( l, 1.02 );
	}
	else
	{
		bool down = tf == far_;
		vec2 at = vec2( p.x, down ? p.z : p.y );
		col = paper * ( down ? vec3( 1.0, 0.97, 0.93 ) : vec3( 1.0 ) ) * corner_;
		float d = wave( at, down ? 0.25 : 0.0 ), soft = 0.010 + 0.004 * far_;
		float in_ = smoothstep( -3.0, -2.6, at.x );
		col = mix( col, col * ( down ? B : A ) * 1.10, 0.92 * smoothstep( soft, -soft, d ) * in_ );
		// A second, wide and pale: the shadow of the room's own light
		col *= 1.0 - 0.10 * smoothstep( 0.11, -0.05, d ) * in_;
		float grid = min( abs( fract( at.x * THICK * 0.5 + 0.5 * where ) - 0.5 ), 1.0 );
		col *= 1.0 - 0.10 * smoothstep( 0.010, 0.0, 0.5 - grid - 0.006 );
	}
	// The coil
	vec2 near_far;
	{
		float a = dot( rd.yz, rd.yz ), b = dot( eye.yz, rd.yz ), h = b * b - a * ( dot( eye.yz, eye.yz ) - 0.96 * 0.96 );
		near_far = h > 0.0 ? vec2( -b - sqrt( h ), -b + sqrt( h ) ) / a : vec2( 1.0, 0.0 );
	}
	float t = near_far.x, s = 0.0, hit = -1.0, last = min( near_far.y, far_ );
	for( int i = 0; i < 110 && t < last; ++i )
	{
		float d = coil( eye + rd * t, s );
		if( d < 0.0009 * t ) { hit = t; break; }
		t += d;
	}
	if( hit > 0.0 )
	{
		vec3 h = eye + rd * hit;
		const vec2 e = vec2( 0.002, -0.002 );
		float dud;
		vec3 n = normalize( e.xyy * coil( h + e.xyy, dud ) + e.yyx * coil( h + e.yyx, dud ) + e.yxy * coil( h + e.yxy, dud ) + e.xxx * coil( h + e.xxx, dud ) );
		float one = smoothstep( 0.55, 0.80, wide( s ) );
		vec3 paint = mix( vec3( 0.16, 0.12, 0.42 ), vec3( 1.00, 0.70, 0.08 ), one );
		vec3 sun = normalize( vec3( -0.35, 0.85, -0.65 ) ), back = reflect( rd, n );
		float inside = clamp( 0.5 - 0.5 * dot( n.yz, normalize( h.yz ) ), 0.0, 1.0 );
		vec3 light = vec3( 1.05, 1.0, 0.94 ) * max( dot( n, sun ), 0.0 ) + vec3( 0.50, 0.55, 0.66 ) * ( 0.6 + 0.4 * n.y ) + vec3( 0.40, 0.33, 0.26 ) * max( -n.y, 0.0 );
		col = paint * light * mix( 1.0, 0.62, inside );
		float window = smoothstep( 0.05, 0.0, abs( back.x + 0.25 ) - 0.22 ) * smoothstep( 0.05, 0.0, abs( back.z + 0.42 ) - 0.20 ) * step( 0.0, back.y );
		col += vec3( 0.95 ) * window * 0.55 + 0.22 * paper * pow( 1.0 - max( dot( n, -rd ), 0.0 ), 4.0 );
	}
	col *= 1.0 - 0.20 * dot( q, q );
	fragColor = vec4( pow( max( col, 0.0 ), vec3( 0.92 ) ), 1.0 );
}
