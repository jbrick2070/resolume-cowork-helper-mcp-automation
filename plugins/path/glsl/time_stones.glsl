// A day in a circle of stones. Every stone is a pitch, every ring a moment that is over: the inner one is now. A stone is as tall as its note was loud.
// The Sun goes the way it goes at 37 degrees north, and the shadows go with it: short at noon, as long as the whole field in the evening.
// The needle in the middle is a sundial that is right: its edge points to the pole, and the lines of the hours lie where they must.
uniform sampler2D Sound;
uniform float SoundNow, Bass, Mids, Highs, Time, Travel;
out vec4 fragColor;
const int PITCHES = 24, RINGS = 6;
const float NORTH = 0.6458, FIRST = 1.55, STEP = 0.62, TOP = 1.13;     // 37 degrees; the inner ring; from ring to ring

float tall( vec2 id )                                      // how tall the stone is that stands there
{
	float age = 2.0 + id.y * 9.0;
	float x = fract( SoundNow - age / 64.0 ), y = ( abs( id.x - 11.5 ) * 2.0 + 0.5 ) / 24.0;
	float v = 0.0;
	for( int i = -1; i <= 1; ++i )
		v += texture( Sound, vec2( fract( x + 1.5 * float( i ) / 64.0 ), 0.03 + 0.90 * y ) ).r;
	return 0.13 + 0.15 * hash2( id + 3.0 ).x + 0.72 * v * ( 1.0 - 0.09 * id.y );
}
float bare;                                                 // how far the stone itself is
float stone( vec3 p, out vec2 id )                         // near is as good as exact: nobody steps over a border of a cell unseen
{
	float l = length( p.xy ), a = atan( p.y, p.x ) / TAU;
	id = vec2( mod( floor( a * float( PITCHES ) ), float( PITCHES ) ), clamp( floor( ( l - FIRST ) / STEP + 0.5 ), 0.0, float( RINGS - 1 ) ) );
	float R = FIRST + STEP * id.y, turn = ( id.x + 0.5 ) / float( PITCHES ) * TAU;
	vec2 luck = hash2( id + 17.0 );
	vec2 q = rot( -turn - 0.16 * ( luck.x - 0.5 ) ) * p.xy - vec2( R + 0.08 * ( luck.y - 0.5 ), 0.0 );
	float h = tall( id );
	vec2 wide = vec2( 0.075 + 0.03 * luck.x, 0.115 + 0.022 * id.y + 0.04 * luck.y ) * ( 1.0 - 0.18 * clamp( p.z / h, 0.0, 1.0 ) );
	vec3 d = abs( vec3( q, p.z - 0.5 * h + 0.5 ) ) - vec3( wide, 0.5 * h + 0.5 );
	float box = length( max( d, 0.0 ) ) + min( max( d.x, max( d.y, d.z ) ), 0.0 ) - 0.018;
	bare = box;
	vec2 border = vec2( abs( abs( l - R ) - 0.5 * STEP ), ( 0.5 - abs( fract( a * float( PITCHES ) ) - 0.5 ) ) * TAU / float( PITCHES ) * l );
	if( l < FIRST - 0.5 * STEP )
		border.x = FIRST - 0.5 * STEP - l + 0.05;
	return min( box, max( min( border.x, border.y ), 0.0 ) + 0.036 );
}
float needle( vec3 p )                                     // a thin fin; its long edge rises to the north at the angle of the pole
{
	vec2 n = vec2( sin( NORTH ), -cos( NORTH ) );
	float d = max( max( abs( p.x ) - 0.030, -p.y - 0.72 ), dot( p.yz + vec2( 0.72, 0.0 ), vec2( -n.x, -n.y ) ) );
	return max( d, p.y - 0.72 );
}
float field( vec3 p, out vec2 id, out bool brass )
{
	float s = stone( p, id ), n = needle( p );
	brass = n < s;
	return min( s, n );
}

vec3 sunAt( float hour )                                   // hour: from noon, in turns of the Earth. A day in late spring
{
	float t = hour * TAU, tilt = 0.26;
	float s = sin( NORTH ), c = cos( NORTH );
	return vec3( -cos( tilt ) * sin( t ), c * sin( tilt ) - s * cos( tilt ) * cos( t ), s * sin( tilt ) + c * cos( tilt ) * cos( t ) );
}

void main()
{
	vec2 q = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	// By day the Sun, by night the Moon, which is as slow and as true
	float day = Travel / 38.0, part = fract( day );
	bool night = part > 0.72;
	float hour = night ? mix( -0.19, 0.19, ( part - 0.72 ) / 0.28 ) : mix( -0.283, 0.283, part / 0.72 );
	vec3 sun = sunAt( hour );
	sun = normalize( vec3( sun.xy, max( sun.z, 0.0 ) + 0.012 ) );
	float high = sun.z, strong = smoothstep( 0.010, 0.10, high );
	vec3 lamp = night ? vec3( 0.42, 0.62, 1.00 ) * 0.62 : mix( vec3( 1.60, 0.52, 0.16 ), mix( vec3( 1.55, 1.05, 0.62 ), vec3( 1.30, 1.18, 1.00 ), smoothstep( 0.35, 0.85, high ) ), smoothstep( 0.03, 0.38, high ) );
	vec3 sky = night ? vec3( 0.030, 0.052, 0.120 ) : mix( vec3( 0.260, 0.200, 0.420 ), vec3( 0.200, 0.300, 0.440 ), smoothstep( 0.02, 0.45, high ) );

	// From a tower that slowly walks round
	float walk = 0.035 * Time + 0.4;
	vec3 eye = vec3( 5.4 * sin( walk ), -5.4 * cos( walk ), 5.6 + 0.5 * sin( 0.11 * Time ) );
	vec3 fw = normalize( vec3( 0.0, 0.0, -0.25 ) - eye ), side = normalize( cross( fw, vec3( 0, 0, 1 ) ) ), up = cross( side, fw );
	vec3 rd = normalize( fw * 1.32 + q.x * side + q.y * up );
	vec2 id = vec2( 0 ), dud;
	bool brass = false, b2;
	float t = max( ( TOP - eye.z ) / rd.z, 0.0 ), hit = -1.0, ground = -eye.z / rd.z;
	for( int i = 0; i < 72 && t < ground; ++i )
	{
		float d = field( eye + rd * t, id, brass );
		if( d < 0.0018 * t ) { hit = t; break; }
		t += 0.93 * d;
	}
	bool floor_ = hit < 0.0;
	if( !floor_ )                                          // it may have stepped in a little too far: back to the skin
		for( int i = 0; i < 4; ++i )
			hit += field( eye + rd * hit, id, brass );
	vec3 p = eye + rd * ( floor_ ? ground : hit ), n = vec3( 0, 0, 1 );
	float l = length( p.xy );
	vec3 base;
	if( floor_ )
	{
		float g = fbm( p.xy * 1.7, 0.0, 5.0, 0.0 ), fine = flow( p.xy * 42.0, 0.0 );
		base = mix( vec3( 0.62, 0.47, 0.34 ), vec3( 0.74, 0.61, 0.46 ), 0.5 + 0.6 * g ) * ( 0.93 + 0.10 * fine );
		vec2 e = vec2( 0.012, 0.0 );
		n = normalize( vec3( -0.77 * ( vec2( fbm( p.xy * 5.0 + e.xy * 5.0, 0.0, 3.0, 0.2 ), fbm( p.xy * 5.0 + e.yx * 5.0, 0.0, 3.0, 0.2 ) ) - fbm( p.xy * 5.0, 0.0, 3.0, 0.2 ) ), 1.0 ) );
		// The dial: where the shadow of the pole's edge lies at every full hour
		if( l < 1.24 )
		{
			base = mix( base, vec3( 0.80, 0.74, 0.64 ), 0.75 );
			vec2 foot = p.xy + vec2( 0.0, 0.72 );
			for( int h = -7; h <= 7; ++h )
			{
				float x = float( h ) * TAU / 24.0;
				vec2 way = normalize( vec2( sin( x ) * sin( NORTH ), cos( x ) ) );
				float off = abs( dot( foot, vec2( way.y, -way.x ) ) ), along = dot( foot, way );
				base *= 1.0 - 0.72 * smoothstep( 0.014, 0.006, off * ( h % 3 == 0 ? 0.6 : 1.0 ) ) * step( 0.30, along ) * smoothstep( 1.20, 1.18, l );
			}
		}
		base *= 1.0 - 0.55 * smoothstep( 0.022, 0.012, abs( l - 1.24 ) );
	}
	else
	{
		const vec2 e = vec2( 0.004, -0.004 );
		n = normalize( e.xyy * field( p + e.xyy, dud, b2 ) + e.yyx * field( p + e.yyx, dud, b2 ) + e.yxy * field( p + e.yxy, dud, b2 ) + e.xxx * field( p + e.xxx, dud, b2 ) );
		vec2 luck = hash2( id + 5.0 );
		float rough = fbm( vec2( atan( p.y, p.x ) * 9.0 + 3.0 * id.y, p.z * 4.0 ) + 9.0 * luck, 0.0, 5.0, 0.0 );
		n = normalize( n + 0.22 * vec3( flow( p.xz * 16.0, 0.0 ), flow( p.yz * 16.0, 1.0 ), 0.0 ) );
		base = brass ? vec3( 0.80, 0.50, 0.16 ) : mix( vec3( 0.50, 0.46, 0.43 ), vec3( 0.66, 0.55, 0.45 ), luck.x ) * ( 0.88 + 0.32 * rough );
	}
	// The shadow. The Sun is no point, so a shadow grows soft with the way it has come
	float lit = strong;
	{
		float s = 0.02, open = 1.0, w = 0.030;
		vec3 o = p + n * 0.012;
		for( int i = 0; i < 52 && s < 9.0; ++i )
		{
			vec3 x = o + sun * s;
			if( x.z > TOP )
				break;
			float d = field( x, dud, b2 );
			open = min( open, 0.5 + 0.5 * min( bare, needle( x ) ) / ( w * s + 0.002 ) );
			if( open < 0.01 )
				break;
			s += max( 0.90 * abs( d ), 0.012 + 0.010 * s );
		}
		open = clamp( open, 0.0, 1.0 );
		lit *= open * open * ( 3.0 - 2.0 * open );
	}
	stone( p + vec3( 0, 0, 0.02 ), dud );
	float close = floor_ ? smoothstep( -0.02, 0.16, min( bare, needle( p ) ) ) : smoothstep( -0.05, 0.30, p.z );
	vec3 col = base * ( lamp * lit * max( dot( n, sun ), 0.0 ) * ( floor_ ? 1.0 + 1.3 * ( 1.0 - high ) : 1.0 ) + sky * ( 0.55 + 0.45 * n.z ) * mix( 0.45, 1.0, close ) );
	if( !floor_ && !brass )                                // a stone that sounds is warm inside
	{
		float loud = smoothstep( 0.40, 1.3, tall( id ) );
		col += mix( vec3( 1.0, 0.36, 0.08 ), vec3( 0.20, 0.75, 1.0 ), id.x < 12.0 ? 1.0 - id.x / 11.0 : ( id.x - 12.0 ) / 11.0 ) * loud * ( night ? 0.70 : 0.16 ) * smoothstep( 0.0, 0.7, p.z ) * ( id.y < 0.5 ? 1.0 : 0.5 );
	}
	if( brass )
		col += lamp * lit * pow( max( dot( reflect( rd, n ), sun ), 0.0 ), 24.0 ) * 0.9;
	col *= 1.0 - 0.30 * smoothstep( 4.6, 7.5, l );
	fragColor = vec4( pow( max( col, 0.0 ), vec3( 0.80 ) ), 1.0 );
}
