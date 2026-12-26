// Two calendars in stone that mesh like gears: one of 260 days, one of 365. A certain pair of teeth meets again only after 18,980 days,
// fifty-two years. The small wheel counts from one to thirteen, bars for five and dots for one; the middle one has twenty signs of the day.
// The signs are drawn for this picture and mean nothing older. Loud music pulls the wheels on, a silence lets them rest between two days.
uniform sampler2D Sound;
uniform float SoundNow, Bass, Mids, Highs, Time, Travel;
out vec4 fragColor;
float heard( float ago, float pitch ) { return texture( Sound, vec2( SoundNow - ago, clamp( pitch, 0.02, 0.98 ) ) ).r; }
float box( vec2 p, vec2 b ) { vec2 d = abs( p ) - b; return length( max( d, 0.0 ) ) + min( max( d.x, d.y ), 0.0 ); }

// What the stone is at a place: how high it stands, which paint lies on it, and which pitch makes it glow
struct Stone { float high; int paint; float glow; };
void raise( inout Stone s, float d, float high, float soft, int paint )
{
	float k = smoothstep( soft, -soft, d );
	s.high = mix( s.high, high + 0.35 * min( -d, soft * 2.0 ), k );
	if( d < 0.0 )
		s.paint = paint;
}
void number( inout Stone s, vec2 p, int n, float high )    // bars and dots
{
	int bars = n / 5, dots = n % 5;
	float y = -0.011 * float( bars + ( dots > 0 ? 1 : 0 ) - 1 );
	for( int i = 0; i < bars; ++i )
	{
		raise( s, box( p - vec2( 0.0, y ), vec2( 0.026, 0.0045 ) ) - 0.003, high, 0.0022, 3 );
		y += 0.022;
	}
	if( dots > 0 )
	{
		float x = p.x + 0.0075 * float( dots - 1 ), i = clamp( round( x / 0.015 ), 0.0, float( dots - 1 ) );
		raise( s, length( vec2( x - 0.015 * i, p.y - y ) ) - 0.0058, high, 0.0022, 3 );
	}
}
void sign_( inout Stone s, vec2 p, int n, float high )     // twenty faces and things in a rounded frame
{
	vec2 h = hash2( vec2( n, 71 ) ), g = hash2( vec2( n, 72 ) );
	raise( s, box( p, vec2( 0.029, 0.026 ) ) - 0.011, high, 0.0030, 1 + n % 2 * 4 );
	raise( s, box( p, vec2( 0.024, 0.021 ) ) - 0.009, high * 0.62, 0.0025, 0 );
	vec2 q = vec2( abs( p.x ), p.y );
	int kind = n % 5;
	if( kind == 0 )                                        // an eye with a ring
	{
		raise( s, abs( length( p - vec2( 0.0, 0.004 ) ) - 0.016 - 0.004 * h.x ) - 0.003, high, 0.0018, 2 );
		raise( s, length( p - vec2( 0.0, 0.004 ) ) - 0.006, high, 0.0018, 3 );
		raise( s, box( p + vec2( 0.0, 0.021 ), vec2( 0.018, 0.0022 ) ), high, 0.0015, 3 );
	}
	else if( kind == 1 )                                   // a face
	{
		raise( s, length( q - vec2( 0.012, 0.007 ) ) - 0.0055, high, 0.0018, 3 );
		raise( s, box( p - vec2( 0.0, -0.001 ), vec2( 0.0028, 0.009 ) ), high * 1.1, 0.0018, 2 );
		raise( s, abs( length( ( p + vec2( 0.0, 0.007 + 0.004 * h.y ) ) * vec2( 0.8, 1.2 ) ) - 0.011 ) - 0.0026 + max( p.y + 0.011, 0.0 ), high, 0.0018, 4 );
	}
	else if( kind == 2 )                                   // a plant: a stem with leaves
	{
		raise( s, box( p, vec2( 0.0022, 0.021 ) ), high, 0.0016, 2 );
		for( int i = 0; i < 3; ++i )
		{
			vec2 l = rot( 0.8 ) * ( q - vec2( 0.010, -0.012 + 0.012 * float( i ) ) );
			raise( s, length( l * vec2( 1.0, 2.4 ) ) - 0.0095, high, 0.0018, i == 2 ? 4 : 2 );
		}
	}
	else if( kind == 3 )                                   // water: three waves
		for( int i = 0; i < 3; ++i )
			raise( s, abs( p.y - 0.012 * float( i - 1 ) - 0.0045 * sin( p.x * ( 190.0 + 90.0 * h.x ) + 2.0 * float( i ) ) ) - 0.0028 + max( abs( p.x ) - 0.022, 0.0 ), high, 0.0016, i == 1 ? 3 : 2 );
	else                                                   // a house with steps, or a star
	{
		for( int i = 0; i < 3; ++i )
			raise( s, box( p + vec2( 0.0, 0.016 - 0.011 * float( i ) ), vec2( 0.020 - 0.006 * float( i ), 0.0042 ) ), high, 0.0016, i % 2 == 0 ? 4 : 3 );
		raise( s, length( p - vec2( 0.0, 0.021 ) ) - 0.0052, high, 0.0016, 3 );
	}
	raise( s, length( q - vec2( 0.031, -0.030 ) ) - 0.0035 * g.x, high, 0.0015, 3 );
}
float tooth( float a, float count )                        // how far a gear's rim stands out at this angle
{
	float f = abs( fract( a / TAU * count ) - 0.5 );
	return smoothstep( 0.17, 0.33, f );
}

const vec2 SMALL = vec2( -0.445, 0.015 );
const float RS = 0.415;                                    // the wheel of 260: here 40 teeth, two for each sign
const float TEETH = 40.0;
float turn, day;

Stone stone( vec2 p )
{
	Stone s = Stone( 0.0, 0, 0.0 );
	// The ground: blocks of a wall, worn
	vec2 b = p * vec2( 3.4, 5.2 ) + vec2( 0.2, 0.3 );
	b.x += 0.5 * mod( floor( b.y ), 2.0 );
	vec2 e = 0.5 - abs( fract( b ) - 0.5 );
	s.high = 0.004 * smoothstep( 0.0, 0.05, min( e.x / 3.4, e.y / 5.2 ) * 4.0 ) + 0.0016 * hash2( floor( b ) ).x;

	vec2 q = p - SMALL;
	float r = length( q ), a = atan( q.y, q.x );
	if( r < RS + 0.03 )
	{
		float w = a - turn;
		raise( s, r - RS + 0.028 * ( 1.0 - tooth( w, TEETH ) ), 0.020, 0.0035, 1 );
		raise( s, abs( r - 0.375 ) - 0.0035, 0.024, 0.002, 3 );
		if( abs( r - 0.312 ) < 0.052 )                     // the ring of the signs
		{
			raise( s, abs( r - 0.312 ) - 0.052, 0.014, 0.003, 5 );
			float k = round( w / TAU * 20.0 ), at = k / 20.0 * TAU + turn;
			vec2 m = q - 0.312 * vec2( cos( at ), sin( at ) );
			m = rot( 1.5708 - at ) * m;                    // their feet to the middle
			int n = int( mod( k + 40.0, 20.0 ) );
			sign_( s, m, n, 0.024 );
			float d = box( m, vec2( 0.040, 0.037 ) );
			if( d < 0.0 )
				s.glow = heard( 0.0, ( float( n ) + 0.5 ) / 20.0 );
		}
		raise( s, abs( r - 0.250 ) - 0.0035, 0.024, 0.002, 3 );
		// The wheel of thirteen runs inside, the other way round
		float wi = a + turn * 20.0 / 13.0;
		raise( s, r - 0.232 + 0.012 * ( 1.0 - tooth( wi, 26.0 ) ), 0.022, 0.003, 4 );
		if( r > 0.105 && r < 0.222 )
		{
			raise( s, abs( r - 0.164 ) - 0.050, 0.015, 0.003, 0 );
			float k = round( wi / TAU * 13.0 ), at = k / 13.0 * TAU - turn * 20.0 / 13.0;
			vec2 m = rot( 1.5708 - at ) * ( q - 0.170 * vec2( cos( at ), sin( at ) ) );
			int n = int( mod( k + 26.0, 13.0 ) ) + 1;
			number( s, m, n, 0.022 );
			if( box( m, vec2( 0.034, 0.034 ) ) < 0.0 )
				s.glow = max( s.glow, heard( 0.0, float( n ) / 14.0 ) * 0.8 );
		}
		// In the middle a sun with a mouth that sings
		raise( s, r - 0.098, 0.027, 0.004, 3 );
		float ray = abs( fract( a / TAU * 16.0 ) - 0.5 );
		raise( s, max( r - 0.094, 0.066 + 0.050 * ray - r ), 0.020, 0.003, 4 );
		vec2 f = vec2( abs( q.x ), q.y );
		raise( s, r - 0.062, 0.030, 0.004, 1 );
		raise( s, length( ( f - vec2( 0.024, 0.014 ) ) * vec2( 1.0, 1.5 ) ) - 0.013, 0.022, 0.002, 3 );
		raise( s, length( f - vec2( 0.024, 0.013 ) ) - 0.0052, 0.027, 0.0015, 0 );
		raise( s, box( q - vec2( 0.0, 0.0 ), vec2( 0.0045, 0.017 ) ) - 0.002, 0.034, 0.003, 1 );
		raise( s, length( ( q + vec2( 0.0, 0.032 ) ) * vec2( 0.62, 1.0 ) ) - 0.008 - 0.009 * Mids, 0.012, 0.002, 0 );
		raise( s, box( f - vec2( 0.066, -0.004 ), vec2( 0.006, 0.016 ) ) - 0.003, 0.033, 0.003, 2 );
	}
	// The great wheel of 365, so large that one sees only its edge: eighteen months of twenty days and five days without a name
	float step_ = TAU * RS * 0.966 / TEETH, RB = step_ * 365.0 / 5.0 / TAU;
	vec2 B = SMALL + vec2( RS * 0.966 + RB, 0.0 );
	q = p - B;
	r = length( q );
	a = atan( q.y, -q.x );                                 // from the place where they touch
	float wb = a - turn * TEETH / 73.0;
	if( r < RB + 0.03 && p.x > SMALL.x + RS * 0.90 )
	{
		raise( s, r - RB * 1.0 - 0.014 + 0.028 * tooth( wb, 73.0 ), 0.020, 0.0035, 5 );
		float in_ = RB - r;
		raise( s, abs( in_ - 0.034 ) - 0.0035, 0.024, 0.002, 3 );
		if( in_ > 0.042 && in_ < 0.168 )                   // the months
		{
			raise( s, abs( in_ - 0.105 ) - 0.060, 0.014, 0.003, 1 );
			float k = round( wb / TAU * 19.0 ), at = k / 19.0 * TAU + turn * TEETH / 73.0;
			vec2 c = B + ( RB - 0.105 ) * vec2( -cos( at ), sin( at ) );
			vec2 m = p - c, along = vec2( -cos( at ), sin( at ) );
			m = vec2( dot( m, vec2( along.y, -along.x ) ), dot( m, along ) );
			int n = int( mod( k + 38.0, 19.0 ) );
			sign_( s, ( m - vec2( 0.030, 0.0 ) ) / 1.25, n + 23, 0.024 );
			number( s, m + vec2( 0.058, 0.0 ), n % 13 + 1, 0.024 );
			if( box( m, vec2( 0.095, 0.05 ) ) < 0.0 )
				s.glow = max( s.glow, heard( 0.25, ( float( n ) + 0.5 ) / 19.0 ) );
		}
		raise( s, abs( in_ - 0.176 ) - 0.0035, 0.024, 0.002, 3 );
		if( in_ > 0.184 )                                  // a snake with feathers goes round inside
		{
			float u = wb * RB * 9.0, body = abs( in_ - 0.250 - 0.022 * sin( u ) );
			raise( s, body - 0.024, 0.026 - 9.0 * body * body, 0.003, 2 );
			float scale = length( vec2( fract( u * 1.6 ) - 0.5, ( in_ - 0.250 - 0.022 * sin( u ) ) * 26.0 ) ) - 0.30;
			raise( s, max( scale * 0.02, body - 0.018 ), 0.029, 0.002, 3 );
			float feather = in_ - 0.250 - 0.022 * sin( u );
			raise( s, max( abs( feather - 0.040 ) - 0.014 * ( 1.0 - 1.6 * abs( fract( u * 2.4 ) - 0.5 ) ), 0.0 ) - 0.0010, 0.020, 0.002, 4 );
			raise( s, 0.330 - in_, 0.016, 0.004, 1 );
			raise( s, abs( in_ - 0.340 ) - 0.0035, 0.024, 0.002, 3 );
			if( in_ > 0.350 )                              // the days since the beginning, counted by twenties, the ones at the bottom
			{
				raise( s, box( q, vec2( 0.112, 0.268 ) ) - 0.020, 0.024, 0.003, 4 );
				raise( s, box( q, vec2( 0.099, 0.255 ) ) - 0.018, 0.013, 0.003, 0 );
				int row = int( clamp( floor( ( q.y + 0.272 ) / 0.136 ), 0.0, 3.0 ) ), days = int( floor( day ) ) + 12753;
				for( int i = 0; i < row; ++i )
					days /= 20;
				vec2 m = ( q - vec2( 0.0, ( float( row ) - 1.5 ) * 0.136 ) );
				if( row > 0 )
					raise( s, box( m + vec2( 0.0, 0.068 ), vec2( 0.090, 0.0020 ) ), 0.019, 0.002, 1 );
				if( days % 20 == 0 )                       // nothing at all is a shell
				{
					raise( s, length( m * vec2( 0.62, 1.0 ) ) - 0.034, 0.024, 0.003, 3 );
					raise( s, abs( abs( m.x ) - 0.022 ) - 0.003 + max( abs( m.y ) - 0.024, 0.0 ), 0.018, 0.002, 1 );
				}
				else
					number( s, m / 1.5, days % 20, 0.024 );
				s.glow = max( s.glow, heard( 0.0, 0.12 + 0.24 * float( row ) ) * 0.8 );
			}
		}
	}
	return s;
}

void main()
{
	float aspect = Size.x / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( aspect, 1.0 );
	// One day after another: the wheels move on by two teeth, slow down, and rest
	day = Travel * 0.42;
	float f = fract( day );
	turn = -TAU / 20.0 * ( floor( day ) + smoothstep( 0.0, 1.0, clamp( f / 0.72, 0.0, 1.0 ) ) );
	Stone s = stone( p );
	const float e = 0.0011;
	float hx = stone( p + vec2( e, 0.0 ) ).high, hy = stone( p + vec2( 0.0, e ) ).high;
	float chip = fbm( p * 9.0, 0.0, 5.0, 0.0 );
	vec2 rough = 0.10 * vec2( flow( p * 120.0, 0.0 ), flow( p * 120.0 + 7.0, 0.0 ) ) + 0.10 * vec2( flow( p * 31.0, 0.0 ), flow( p * 31.0 + 3.0, 0.0 ) );
	vec3 n = normalize( vec3( -vec2( hx - s.high, hy - s.high ) / e * 0.62 + rough, 1.0 ) );
	// Low sun from the upper left, that wanders a little, and the blue of the sky
	vec3 sun = normalize( vec3( -0.80 + 0.25 * sin( 0.13 * Time ), 0.62, 0.62 ) );
	float shadow = 1.0;
	for( int i = 1; i <= 7; ++i )
	{
		float t = 0.0042 * float( i );
		shadow = min( shadow, 1.0 - smoothstep( 0.0, 0.0035, stone( p + sun.xy * t ).high - s.high - t * 0.72 ) );
	}
	const vec3 PAINT[ 6 ] = vec3[]( vec3( 0.66, 0.60, 0.50 ), vec3( 0.80, 0.22, 0.13 ), vec3( 0.05, 0.56, 0.52 ), vec3( 0.97, 0.88, 0.66 ), vec3( 0.95, 0.60, 0.12 ), vec3( 0.13, 0.30, 0.58 ) );
	vec3 c = PAINT[ s.paint ];
	c = mix( c, vec3( 0.70, 0.63, 0.52 ), smoothstep( 0.10, 0.42, chip + 0.20 * flow( p * 44.0, 0.0 ) ) * 0.72 );           // where the paint has come off
	c *= 0.88 + 0.22 * flow( p * 70.0, 0.0 );
	float ground = smoothstep( 0.004, 0.012, s.high );
	c *= mix( 0.55, 1.0, ground );
	vec3 col = c * ( vec3( 1.32, 1.14, 0.90 ) * max( dot( n, sun ), 0.0 ) * shadow + vec3( 0.20, 0.25, 0.34 ) * ( 0.55 + 0.45 * n.y ) );
	// The signs answer: light comes out of the cuts
	float g = smoothstep( 0.25, 0.95, s.glow );
	float cut_ = smoothstep( 0.021, 0.014, s.high );
	col += g * ( cut_ * vec3( 1.0, 0.50, 0.12 ) * 0.95 + 0.20 * c * vec3( 1.2, 1.0, 0.7 ) );
	col *= 1.0 - 0.32 * dot( uv - 0.5, uv - 0.5 ) * 2.0;
	fragColor = vec4( col, 1.0 );
}
