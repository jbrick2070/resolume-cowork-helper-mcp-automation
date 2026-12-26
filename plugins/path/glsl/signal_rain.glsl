// A ring of 264 valves that prints with water. A valve opens when its note sounds, and what it lets go falls as things fall: twice the time, four times the way.
// So the picture is the last second of the music, stretched by gravity. Three lasers stand in the middle; nobody sees their light until a drop falls through it.
uniform sampler2D Sound;
uniform float SoundNow, Bass, Mids, Highs, Time, Travel;
out vec4 fragColor;
const float R = 1.70, TOP = 0.74, POOL = -0.70, G = 1.85, VALVES = 264.0, RATE = 27.0;

float note( float age, float pitch ) { return textureLod( Sound, vec2( fract( SoundNow - ( 1.0 + 42.7 * age ) / 64.0 ), clamp( pitch, 0.03, 0.97 ) ), 0.0 ).r; }
float pitch_of( float a ) { return abs( fract( 3.0 * a / TAU + 0.5 ) - 0.5 ) * 2.0; }
float open_( float a, float when, float age )              // how far the valve was open when this drop left it
{
	float x = 6.0 * a / TAU, idle = max( smoothstep( 0.10, 0.06, abs( fract( x + 0.42 * when ) - 0.5 ) ), smoothstep( 0.10, 0.06, abs( fract( x - 0.42 * when ) - 0.5 ) ) );
	float p = pitch_of( a );
	return max( 0.62 * idle, smoothstep( 0.10, 0.55, note( age, p ) * ( 0.85 + 0.6 * p ) ) );
}
float line_( float a, int k )                              // the figure that a laser draws round the ring
{
	float band = k == 0 ? Bass : k == 1 ? Mids : Highs, n = k == 0 ? 3.0 : k == 1 ? 7.0 : 16.0;
	return -0.30 + 0.33 * float( k ) + ( 0.035 + 0.26 * band ) * sin( n * a + ( k == 1 ? -1.0 : 1.0 ) * ( 0.7 + 0.35 * float( k ) ) * Travel ) + 0.05 * sin( 2.0 * a + 0.31 * Time + 2.0 * float( k ) );
}
vec3 laser( int k ) { return k == 0 ? vec3( 1.00, 0.10, 0.22 ) : k == 1 ? vec3( 0.10, 1.00, 0.35 ) : vec3( 0.25, 0.42, 1.00 ); }

vec4 curtain( vec3 p, float wide )                         // light of the drops at this spot of the ring, and how much they hide. wide: a pixel there
{
	float a = atan( p.x, -p.z ), i = floor( a / TAU * VALVES + 0.5 ), at = i / VALVES * TAU, x = ( a - at ) * R;
	float down = TOP - p.y;
	if( down < 0.0 || p.y < POOL )
		return vec4( 0.0 );
	vec2 h = hash2( vec2( i, 11 ) );
	float age = sqrt( 2.0 * down / G ), k0 = floor( ( Time - age ) * RATE + h.x );
	vec3 col = vec3( 0 );
	float hide = 0.0;
	for( int k = -1; k <= 1; ++k )
	{
		float left = ( k0 + float( k ) + 0.5 - h.x ) / RATE + 0.012 * ( hash2( vec2( i, k0 + float( k ) ) ).x - 0.5 ), t = Time - left;
		if( t < 0.0 )
			continue;
		float size_ = open_( at, left, t );
		if( size_ < 0.02 )
			continue;
		float v = G * t, y = TOP - 0.5 * G * t * t, r = 0.0135 * sqrt( size_ ), tail = 0.5 * v / 60.0;
		vec2 q = vec2( x + 0.006 * ( hash2( vec2( k0 + float( k ), i ) ).y - 0.5 ) * t, p.y - y );
		q.y -= clamp( q.y, -tail, tail );
		float d = length( q ), body = smoothstep( r + wide, r - wide, d ) * min( 1.0, r / wide );
		vec2 n = q / r;
		float shine = smoothstep( 0.55, 0.10, length( n - vec2( -0.35, 0.40 ) ) ), rim = smoothstep( 0.35, 1.0, length( n ) );
		// Lamps lie in the pool under the ring; from above comes the cold light of the pipe
		vec3 lamp = 0.5 + 0.5 * cos( vec3( 0.2, 2.0, 3.6 ) + 3.0 * at + 0.17 * Time );
		vec3 from_below = mix( lamp, vec3( 1.0, 0.75, 0.45 ), 0.35 ) * exp( -1.25 * ( p.y - POOL ) ) * 1.15, from_above = vec3( 0.30, 0.62, 1.00 ) * exp( -1.5 * down ) * 0.9;
		vec3 c = ( from_below + from_above + 0.04 ) * ( 0.22 + 0.75 * rim + 1.5 * shine );
		for( int j = 0; j < 3; ++j )
		{
			float off = abs( p.y - line_( at, j ) );
			c += laser( j ) * ( 5.0 * smoothstep( 0.030, 0.0, off ) + 0.35 * exp( -off * 14.0 ) );
		}
		col = mix( col, c, body );
		hide = max( hide, body );
	}
	return vec4( col, hide );
}
vec3 scene( vec3 eye, vec3 rd, float far_, bool twice )
{
	// Both walls of water: first the one behind
	float a = dot( rd.xz, rd.xz ), b = dot( eye.xz, rd.xz ), h = b * b - a * ( dot( eye.xz, eye.xz ) - R * R );
	vec3 col = vec3( 0.010, 0.013, 0.028 ) + vec3( 0.020, 0.035, 0.075 ) * exp( -3.0 * abs( rd.y + 0.05 ) );
	if( h <= 0.0 )
		return col;
	float t2 = ( -b + sqrt( h ) ) / a, t1 = ( -b - sqrt( h ) ) / a;
	if( t2 > 0.0 && t2 < far_ )
	{
		vec4 w = curtain( eye + rd * t2, 0.62 * t2 / Size.y );
		col = mix( col, w.rgb * 0.80, w.a );
	}
	// The beams between the lasers and the water: a mist hangs in the ring
	if( twice )
	{
		vec3 head = vec3( 0.0, POOL + 0.10, 0.0 );
		for( int k = 0; k < 3; ++k )
			for( int i = 0; i < 15; ++i )
			{
				float w = TAU * ( float( i ) + 0.5 * float( k ) ) / 15.0 + 0.23 * float( k - 1 ) * Time + 0.1 * Travel;
				vec3 to = vec3( R * sin( w ), line_( w, k ), -R * cos( w ) ) - head;
				vec3 m = cross( rd, to );
				float d = abs( dot( eye - head, m ) ) / max( length( m ), 1e-4 );
				vec3 o = eye - head;
				float dd = dot( to, to ), e = dot( rd, to ), f = dot( rd, o ), g = dot( to, o ), den = dd - e * e;
				float s = ( g - e * f ) / max( den, 1e-4 ), t = e * s - f;
				if( s > 0.0 && s < 1.0 && t > 0.0 && t < far_ )
					col += laser( k ) * ( 0.40 * exp( -d * d * 26000.0 ) + 0.055 * exp( -d * 55.0 ) ) * ( 1.0 - 0.55 * s );
			}
	}
	if( t1 > 0.0 && t1 < far_ )
	{
		vec4 w = curtain( eye + rd * t1, 0.62 * t1 / Size.y );
		col = mix( col, w.rgb, 0.92 * w.a );
	}
	return col;
}
float swell( vec2 p )                                      // the rings that the drops make in the pool
{
	float l = length( p ), a = atan( p.x, -p.y ), away = abs( l - R ), late = 0.10 * away;
	float hit = 0.25 + 1.4 * note( min( 1.25 + late, 1.40 ), pitch_of( a ) );
	return 0.0060 * hit * exp( -1.9 * away ) * sin( 34.0 * away - 13.0 * Time ) + 0.0035 * flow( p * 5.0, 1.2 * Time );
}

void main()
{
	vec2 q = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float round_ = 0.06 * Time;
	vec3 eye = vec3( 0.25 * sin( round_ ), 0.34 + 0.10 * sin( 0.11 * Time ), -4.10 );
	vec3 fw = normalize( vec3( 0.0, -0.045, 0.0 ) - eye ), side = normalize( cross( vec3( 0, 1, 0 ), fw ) ), up = cross( fw, side );
	vec3 rd = normalize( 1.62 * fw + q.x * side + q.y * up );
	float pool = rd.y < 0.0 ? ( POOL - eye.y ) / rd.y : 1e4;
	vec3 col = scene( eye, rd, pool, true );
	if( pool < 30.0 )
	{
		vec3 p = eye + rd * pool;
		float l = length( p.xz );
		const float e = 0.012;
		float s = swell( p.xz );
		vec3 n = normalize( vec3( ( s - swell( p.xz + vec2( e, 0 ) ) ) / e, 1.0, ( s - swell( p.xz + vec2( 0, e ) ) ) / e ) ), back = reflect( rd, n );
		back.y = abs( back.y );
		float mirror_ = 0.16 + 0.84 * pow( 1.0 - max( dot( n, -rd ), 0.0 ), 3.0 );
		vec3 water = scene( p + vec3( 0, 0.001, 0 ), back, 1e4, false ) * mirror_ * 1.5;
		float a = atan( p.x, -p.z ), foam = exp( -42.0 * abs( l - R ) ) * ( 0.25 + 1.6 * note( 1.25, pitch_of( a ) ) ) * ( 0.6 + 0.6 * hash2( floor( p.xz * 90.0 ) + floor( Time * 20.0 ) ).x );
		vec3 lamp = 0.5 + 0.5 * cos( vec3( 0.2, 2.0, 3.6 ) + 3.0 * a + 0.17 * Time );
		water += mix( lamp, vec3( 1.0, 0.75, 0.45 ), 0.35 ) * ( 0.75 * foam + 0.20 * exp( -7.0 * abs( l - R ) ) );
		water *= exp( -0.10 * max( l - R, 0.0 ) * 6.0 );
		// what is in front of the pool has been drawn already
		float a2 = dot( rd.xz, rd.xz ), b2 = dot( eye.xz, rd.xz ), h2 = b2 * b2 - a2 * ( dot( eye.xz, eye.xz ) - R * R );
		float t1 = h2 > 0.0 ? ( -b2 - sqrt( h2 ) ) / a2 : 1e4;
		float front = t1 < pool ? curtain( eye + rd * t1, 0.62 * t1 / Size.y ).a : 0.0;
		col += water * ( 1.0 - front );
	}
	// The pipe with its valves
	for( int i = 0; i < 2; ++i )
	{
		float t = ( TOP + 0.035 - eye.y ) / rd.y;
		if( t > 0.0 )
		{
			vec3 p = eye + rd * t;
			float d = abs( length( p.xz ) - R );
			float pipe = smoothstep( 0.050, 0.044, d );
			col = mix( col, vec3( 0.10, 0.12, 0.16 ) + vec3( 0.35, 0.50, 0.70 ) * smoothstep( 0.05, 0.0, abs( d - 0.018 ) ) * 0.5, pipe );
		}
	}
	col = 1.0 - exp( -1.5 * col );
	fragColor = vec4( col, 1.0 );
}
