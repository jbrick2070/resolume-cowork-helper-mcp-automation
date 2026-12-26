// One song, written four ways at once. On the left it is carved into wax, up and down; then into rust on a tape, as little magnets that change their minds;
// then into lacquer, from side to side; and last as pits in a mirror, where nothing is left of the wave but long and short.
// Behind the four heads the material is still blank. What comes towards you is the music of the last second and a half.
uniform sampler2D Sound;
uniform float SoundNow, Bass, Mids, Highs, Time;
out vec4 fragColor;
const float HEAD = 1.55, PACE = 1.50;                      // where the heads stand, and how fast everything runs under them

float level( float age, float pitch ) { return textureLod( Sound, vec2( fract( SoundNow - ( 1.0 + 42.7 * clamp( age, 0.0, 1.42 ) ) / 64.0 ), pitch ), 0.0 ).r; }
vec3 loud( float age ) { return vec3( 0.13, 0.10, 0.06 ) + vec3( 1.0, 0.95, 0.90 ) * vec3( level( age, 0.10 ), level( age, 0.42 ), level( age, 0.80 ) ); }
float tone( float s, vec3 a )                              // the wave itself: s runs with the material
{
	return 0.62 * a.x * sin( TAU * s / 0.42 ) + 0.42 * a.y * sin( TAU * s / 0.135 + 0.8 * sin( TAU * s / 0.42 ) ) + 0.30 * a.z * sin( TAU * s / 0.052 );
}
vec3 room( vec3 d )                                        // three long lamps over the bench
{
	vec2 p = d.xz / max( d.y, 0.05 );
	vec3 c = mix( vec3( 0.05, 0.05, 0.09 ), vec3( 0.13, 0.12, 0.20 ), clamp( d.y, 0.0, 1.0 ) );
	c += vec3( 1.00, 0.82, 0.60 ) * 1.7 * smoothstep( 0.28, 0.12, abs( p.y - 1.05 ) ) * smoothstep( 2.6, 1.6, abs( p.x ) );
	c += vec3( 0.25, 0.75, 1.00 ) * 1.2 * smoothstep( 0.22, 0.08, abs( p.x + 1.55 ) );
	c += vec3( 1.00, 0.25, 0.60 ) * 1.2 * smoothstep( 0.22, 0.08, abs( p.x - 1.55 ) );
	return c;
}
float relief( int lane, vec2 m, float s, vec3 a, float cut )   // m.x across the lane, 0 to 1; how high the surface is, in hundredths
{
	if( lane == 0 )
	{
		float g = m.x * 13.0, w = tone( s + 0.010 * floor( g ), a );
		return mix( 0.0, -0.95 * ( 0.55 + 0.75 * w ) * ( 0.5 + 0.5 * cos( TAU * ( fract( g ) - 0.5 ) ) ), cut );
	}
	if( lane == 1 )
	{
		float g = m.x * 9.0 + 0.62 * tone( s, a ) * cut, x = abs( fract( g ) - 0.5 );
		return -1.9 * cut * smoothstep( 0.34, 0.02, x );
	}
	return 0.0;
}
float bar( vec3 p, vec3 c, vec3 h, float r ) { vec3 d = abs( p - c ) - h + r; return length( max( d, 0.0 ) ) + min( max( d.x, max( d.y, d.z ) ), 0.0 ) - r; }
float rod( vec3 p, vec3 a, vec3 b, float ra, float rb ) { vec3 v = b - a; float h = clamp( dot( p - a, v ) / dot( v, v ), 0.0, 1.0 ); return length( p - a - h * v ) - mix( ra, rb, h ); }
vec2 heads( vec3 p, float lift, float shake )              // distance, and what it is
{
	vec2 r = vec2( bar( p, vec3( 0.0, 0.78, HEAD + 0.10 ), vec3( 2.3, 0.145, 0.05 ), 0.02 ), 0.0 );
	float lane = clamp( floor( p.x + 2.0 ), 0.0, 3.0 );
	vec3 q = vec3( p.x - lane + 1.5, p.y, p.z - HEAD );
	float d, m = 1.0, what = lane == 1.0 ? 2.0 : lane == 2.0 ? 1.0 : lane;
	if( what < 0.5 )                                       // a flat round box with a skin in it, and a blunt sapphire
	{
		vec3 c = q - vec3( 0.0, 0.30 + lift, 0.10 );
		float tilt = 0.5;
		c.yz = mat2( cos( tilt ), sin( tilt ), -sin( tilt ), cos( tilt ) ) * c.yz;
		d = max( length( c.xy ) - 0.20, abs( c.z ) - 0.045 ) - 0.012;
		d = min( d, rod( q, vec3( 0, 0.17 + lift, 0.05 ), vec3( 0, lift - 0.01, 0 ), 0.028, 0.010 ) );
		d = min( d, rod( q, vec3( 0, 0.40, 0.14 ), vec3( 0, 0.66, 0.21 ), 0.06, 0.045 ) );
	}
	else if( what < 1.5 )                                  // the cutter: a heavy block and a point
	{
		vec3 c = q - vec3( shake, 0, 0 );
		d = bar( c, vec3( 0, 0.31, 0.06 ), vec3( 0.17, 0.11, 0.12 ), 0.03 );
		d = min( d, rod( c, vec3( 0, 0.20, 0.03 ), vec3( 0, 0.0, 0 ), 0.050, 0.004 ) );
		d = min( d, rod( q, vec3( 0, 0.40, 0.10 ), vec3( 0, 0.66, 0.21 ), 0.05, 0.05 ) );
		m = 2.0;
	}
	else if( what < 2.5 )                                  // two halves of a ring, polished, with a gap one cannot see
	{
		vec3 c = q - vec3( 0, 0.225, 0.04 );
		d = max( length( c.yz ) - 0.215, abs( c.x ) - 0.20 ) - 0.008;
		d = min( d, rod( q, vec3( 0, 0.42, 0.08 ), vec3( 0, 0.66, 0.21 ), 0.09, 0.07 ) );
		m = 3.0;
	}
	else                                                   // a lens
	{
		vec3 c = q - vec3( 0, 0.36, 0.0 );
		d = max( length( c.xz ) - 0.17 + 0.25 * max( -c.y, 0.0 ), abs( c.y ) - 0.10 ) - 0.012;
		d = min( d, rod( q, vec3( 0, 0.44, 0.04 ), vec3( 0, 0.66, 0.21 ), 0.07, 0.07 ) );
		m = 4.0;
	}
	if( d < r.x )
		r = vec2( d, m );
	return vec2( r.x * 0.9, r.y );
}
float year( vec2 p, int n )                                // four digits side by side
{
	float d = 9.0;
	for( int i = 0; i < 4; ++i )
	{
		int c = n / int( pow( 10.0, float( 3 - i ) ) + 0.5 ) % 10;
		d = min( d, glyphSDF( ( p - vec2( ( float( i ) - 1.5 ) * 0.170, 0.0 ) ) / 0.150 + vec2( 0.3, 0.5 ), c ) * 0.150 );
	}
	return d;
}
vec3 spectrum( float nm ) { vec3 d = ( nm - vec3( 610.0, 540.0, 455.0 ) ) / vec3( 48.0, 40.0, 32.0 ); return exp( -d * d ); }

void main()
{
	vec2 q = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	vec3 eye = vec3( 0.42 * sin( 0.09 * Time ), 1.28 + 0.06 * sin( 0.13 * Time ), -1.30 );
	vec3 fw = normalize( vec3( 0.05 * sin( 0.07 * Time ), 0.15, 1.02 ) - eye ), side = normalize( cross( vec3( 0, 1, 0 ), fw ) ), up = cross( fw, side );
	vec3 rd = normalize( 1.18 * fw + q.x * side + q.y * up ), sun = normalize( vec3( -0.35, 0.55, 0.62 ) );
	float t = rd.y < -0.01 ? -eye.y / rd.y : 1e3;
	vec3 now = loud( 0.0 ), p = eye + rd * t;
	vec3 col = vec3( 0.045, 0.040, 0.075 ) + vec3( 0.10, 0.06, 0.14 ) * exp( -6.0 * abs( rd.y ) );
	float run = PACE * mod( Time, 840.0 ), beam = 0.0;     // 840 s are a whole number of every wave
	if( t < 40.0 )
	{
		float x = p.x + 2.0;
		int lane = int( clamp( floor( x ), 0.0, 3.0 ) );
		lane = lane == 1 ? 2 : lane == 2 ? 1 : lane;           // wax, tape, record, disc
		vec2 m = vec2( ( fract( x ) - 0.04 ) / 0.92, p.z );
		float edge = min( m.x, 1.0 - m.x ), cut = smoothstep( HEAD + 0.004, HEAD - 0.012, p.z ), s = p.z + run, px = 1.6 * t / Size.y;
		bool on = edge > 0.0 && x > 0.0 && x < 4.0;
		vec3 a = loud( ( HEAD - p.z ) / PACE );
		if( on )
		{
			const float e = 0.0022;
			float h = relief( lane, m, s, a, cut ), clear = smoothstep( 0.060, 0.012, px / max( -rd.y, 0.2 ) * ( lane == 0 ? 13.0 : 9.0 ) * 0.10 );
			vec3 n = normalize( vec3( ( h - relief( lane, m + vec2( e, 0 ), s, a, cut ) ) * 0.010 / e * clear, 1.0, ( h - relief( lane, m, s + e, a, cut ) ) * 0.010 / e ) );
			vec3 back = reflect( rd, n );
			back.y = abs( back.y );
			float lit = max( dot( n, sun ), 0.0 ), gloss = pow( 1.0 - max( dot( n, -rd ), 0.0 ), 4.0 );
			if( lane == 0 )
				col = vec3( 0.80, 0.40, 0.10 ) * ( 0.10 + 1.05 * lit ) * ( 1.0 + 0.20 * h ) + vec3( 0.30, 0.10, 0.01 ) * 0.5 + room( back ) * ( 0.10 + 0.30 * gloss );
			else if( lane == 1 )
			{
				float w = tone( s, a ), g = m.x * 9.0 + 0.55 * w * cut, x_ = fract( g ) - 0.5, turn = ( tone( s + 0.006, a ) - w ) / 0.006 * 0.55 / 9.0 * 0.92;
				float soft = clamp( 9.0 * px, 0.02, 0.5 ), wall = cut * smoothstep( 0.36 + soft, 0.36 - soft, abs( x_ ) );
				vec3 face = normalize( vec3( sign( x_ ) * -0.85, 1.0, turn * sign( x_ ) * 0.85 ) );            // a wall leans by 45 degrees and follows the wave
				vec3 shine = vec3( 1.00, 0.72, 0.42 ) * pow( max( dot( reflect( rd, face ), normalize( vec3( -0.75, 0.45, 0.55 ) ) ), 0.0 ), 14.0 ) * 1.5
						   + vec3( 0.25, 0.65, 1.00 ) * pow( max( dot( reflect( rd, face ), normalize( vec3( 0.80, 0.40, 0.45 ) ) ), 0.0 ), 14.0 ) * 1.5;
				vec3 flat_ = vec3( 0.022, 0.020, 0.028 ) + min( room( reflect( rd, vec3( 0, 1, 0 ) ) ), vec3( 0.5 ) ) * 0.10;
				float deep = smoothstep( 0.0, 0.10, abs( x_ ) );
				col = mix( flat_, vec3( 0.012 ) + shine * ( 0.25 + 0.75 * deep ) * 0.95, wall );
			}
			else if( lane == 2 )
			{
				float w = tone( s + ( m.x > 0.5 ? 0.030 : 0.0 ), a ), track = smoothstep( 0.040, 0.050, abs( m.x - 0.5 ) ) * smoothstep( 0.03, 0.05, edge );
				float near_ = tone( s + 0.004 + ( m.x > 0.5 ? 0.030 : 0.0 ), a ), slope = ( near_ - w ) / 0.004;
				float turn = smoothstep( 1.8 * px + 0.0045, 0.0, abs( w ) / max( abs( slope ), 1.5 ) );
				vec3 rust = vec3( 0.34, 0.17, 0.10 ) * ( 0.92 + 0.10 * flow( vec2( p.x * 160.0, s * 60.0 ), 0.0 ) );
				col = mix( rust, mix( vec3( 0.10, 0.045, 0.045 ), vec3( 0.80, 0.46, 0.20 ), 0.5 + 0.5 * tanh( 3.2 * w ) ), track * cut * 0.90 );
				col += vec3( 1.00, 0.92, 0.75 ) * turn * track * cut * 0.75;
				col = col * ( 0.45 + 0.65 * lit ) + room( back ) * ( 0.07 + 0.35 * gloss );
			}
			else
			{
				float rows = 15.0, g = m.x * rows, row = floor( g ), cell = floor( s * 46.0 + hash2( vec2( row, 2 ) ).x * 7.0 );
				float best = 0.0, wide = 0.27, soft = max( px * rows, 0.02 );
				vec2 f = vec2( fract( g ) - 0.5, fract( s * 46.0 + hash2( vec2( row, 2 ) ).x * 7.0 ) );
				float here = 0.0, prev = 0.0, next = 0.0;
				for( int i = -1; i <= 1; ++i )
				{
					float c = ( cell + float( i ) + 0.5 - hash2( vec2( row, 2 ) ).x * 7.0 ) / 46.0, b = step( 0.0, tone( c, a ) + 0.42 * ( hash2( vec2( row, cell + float( i ) ) ).x - 0.5 ) );
					if( i < 0 ) prev = b; else if( i > 0 ) next = b; else here = b;
				}
				float along = f.y < 0.5 ? ( prev > 0.5 ? 0.0 : 0.5 - f.y ) : ( next > 0.5 ? 0.0 : f.y - 0.5 );   // round ends where a pit begins and stops
				float d = length( vec2( f.x, max( along - 0.24, 0.0 ) * rows / 46.0 * 1.9 ) ) - wide;
				float pit = here * cut * smoothstep( soft, -soft, d ) * smoothstep( 0.0, 0.02, edge );
				vec3 mirror_ = min( room( back ), vec3( 0.45 ) ) * 0.28 + vec3( 0.09, 0.10, 0.14 ), rainbow = vec3( 0.0 );
				// The rows lie 1.6 thousandths of a millimetre apart: a grating. Way in plus way out is a whole number of waves, for each colour somewhere else
				for( int l = 0; l < 3; ++l )
				{
					vec3 lamp = normalize( vec3( -2.6 + 2.6 * float( l ) + 0.5 * sin( 0.21 * Time + float( l ) ), 1.5, 2.2 ) - p );
					float way = 1600.0 * abs( lamp.x - rd.x );
					for( int o = 1; o <= 3; ++o )
						rainbow += spectrum( way / float( o ) ) / float( o ) * exp( -abs( lamp.z - 0.45 ) * 1.2 );
				}
				col = mirror_ * ( 1.0 - 0.72 * pit ) + rainbow * ( 0.10 + cut * ( 0.45 + 0.75 * dot( a, vec3( 0.4 ) ) ) ) * ( 1.0 - 0.45 * pit );
				col += vec3( 0.9 ) * here * cut * smoothstep( soft * 1.6, 0.0, abs( d ) ) * step( f.x, 0.0 ) * 0.35;
			}
			// the shadow of the head, and in the last lane its red spot
			vec2 c = vec2( fract( x ) - 0.5, p.z - HEAD - 0.05 );
			col *= 1.0 - 0.55 * exp( -dot( c, c ) * 26.0 );
			if( lane == 3 )
				col += vec3( 1.0, 0.05, 0.05 ) * ( 1.8 * exp( -length( c + vec2( 0, 0.05 ) ) * 46.0 ) + 0.35 * exp( -length( c + vec2( 0, 0.05 ) ) * 9.0 ) );
		}
		else
			col = vec3( 0.025, 0.026, 0.035 ) + room( reflect( rd, vec3( 0, 1, 0 ) ) ) * 0.06;
		col = mix( col, vec3( 0.070, 0.055, 0.110 ), smoothstep( 2.6, 7.0, t ) );
	}
	// The heads and the bar that carries them
	float lift = 0.050 * tone( HEAD + run, now ), shake = 0.055 * tone( HEAD + run, now ), a0 = ( HEAD - 0.30 - eye.z ) / rd.z, a1 = min( ( HEAD + 0.45 - eye.z ) / rd.z, t );
	float r = max( a0, 0.0 ), kind = -1.0;
	for( int i = 0; i < 64 && r < a1; ++i )
	{
		vec2 d = heads( eye + rd * r, lift, shake );
		if( d.x < 0.0008 * r ) { kind = d.y; break; }
		r += d.x;
	}
	if( kind >= 0.0 )
	{
		vec3 h = eye + rd * r;
		const vec2 e = vec2( 0.0015, -0.0015 );
		vec3 n = normalize( e.xyy * heads( h + e.xyy, lift, shake ).x + e.yyx * heads( h + e.yyx, lift, shake ).x + e.yxy * heads( h + e.yxy, lift, shake ).x + e.xxx * heads( h + e.xxx, lift, shake ).x );
		vec3 back = reflect( rd, n ), key = normalize( vec3( -0.35, 0.65, -0.60 ) );
		vec3 coat = kind < 0.5 ? vec3( 0.10, 0.11, 0.15 ) : kind < 1.5 ? vec3( 0.85, 0.60, 0.25 ) : kind < 2.5 ? vec3( 0.85, 0.13, 0.10 ) : kind < 3.5 ? vec3( 0.75, 0.76, 0.80 ) : vec3( 0.16, 0.18, 0.24 );
		float metal = kind > 0.5 && kind < 1.5 || kind > 2.5 && kind < 3.5 ? 0.65 : 0.18;
		vec3 lamp = room( vec3( back.x, abs( back.y ) + 0.15, back.z ) );
		col = coat * ( 0.20 + 0.95 * max( dot( n, key ), 0.0 ) + 0.25 * max( n.y, 0.0 ) ) * ( 1.0 - 0.6 * metal ) + mix( vec3( 1.0 ), coat, metal ) * lamp * ( metal + 0.12 );
		if( kind < 0.5 && n.z < -0.5 )
		{
			float lane = clamp( floor( h.x + 2.0 ), 0.0, 3.0 );
			vec2 at = vec2( h.x - lane + 1.5, h.y - 0.78 );
			float d = year( at, lane < 0.5 ? 1888 : lane < 1.5 ? 1935 : lane < 2.5 ? 1948 : 1982 ), px = 0.9 * r / Size.y;
			vec3 paint = lane < 0.5 ? vec3( 1.00, 0.72, 0.25 ) : lane < 1.5 ? vec3( 0.98, 0.90, 0.78 ) : lane < 2.5 ? vec3( 1.00, 0.30, 0.24 ) : vec3( 0.40, 0.85, 1.00 );
			col = mix( col, vec3( 0.01 ), smoothstep( px, -px, d - 0.031 ) );
			col = mix( col, paint * 1.05, smoothstep( px, -px, d - 0.0150 ) );
		}
		if( kind > 2.5 && kind < 3.5 )
			col *= 1.0 - 0.85 * smoothstep( 0.010, 0.004, abs( h.z - HEAD - 0.04 ) );
	}
	// The light of the laser on its way down
	{
		vec3 c = vec3( 1.5, 0.0, HEAD );
		float s = ( c.z - eye.z ) / rd.z;
		vec3 h = eye + rd * s;
		float w = 0.012 + 0.11 * clamp( h.y / 0.26, 0.0, 1.0 );
		if( h.y > 0.0 && h.y < 0.27 && s < t && ( kind < 0.0 || r > s ) )
			col += vec3( 1.0, 0.07, 0.06 ) * smoothstep( w, w * 0.5, abs( h.x - c.x ) ) * 0.55 * ( 0.012 + 0.05 ) / w * 0.6;
	}
	col = 1.0 - exp( -1.55 * max( col, 0.0 ) );
	fragColor = vec4( col, 1.0 );
}
