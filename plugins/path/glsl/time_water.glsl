// A clock of the eleventh century that runs on water. A tank with an even level lets a jet fall into the scoop of a great wheel.
// Only a full scoop is heavy enough to push the lever down: then the wheel turns by one scoop, and is caught again. That is the first escapement.
// Here the music is the water: the louder it is the thicker the jet, and the sooner the next step. At each step the figures in the tower move on.
// Drawn as such machines were drawn: ink on paper, a few colours laid in with a brush.
uniform sampler2D Sound;
uniform float SoundNow, Bass, Mids, Highs, Time, Travel;
out vec4 fragColor;
const int SCOOPS = 24;
vec3 col;
float px;
float heard( float ago, float pitch ) { return texture( Sound, vec2( SoundNow - ago, clamp( pitch, 0.02, 0.98 ) ) ).r; }
float box( vec2 p, vec2 b ) { vec2 d = abs( p ) - b; return length( max( d, 0.0 ) ) + min( max( d.x, d.y ), 0.0 ); }
float seg( vec2 p, vec2 a, vec2 b ) { vec2 w = b - a; return length( p - a - w * clamp( dot( p - a, w ) / dot( w, w ), 0.0, 1.0 ) ); }
const vec3 INK = vec3( 0.03, 0.02, 0.06 );
void fill( float d, vec3 c, float grain )                  // a colour laid in: a little uneven, a little darker at its edge
{
	float a = smoothstep( px, -px, d );
	col = mix( col, col * mix( c, vec3( 1.0 ), 0.10 + 0.16 * grain ) * ( 1.0 - 0.13 * smoothstep( -0.012, 0.0, d ) ), a );
}
void hide( float d ) { col = mix( col, vec3( 0.945, 0.890, 0.770 ), smoothstep( px, -px, d ) ); }
void line( float d, float w ) { col = mix( col, INK, smoothstep( w + px, w - px, abs( d ) ) * 0.94 ); }
void shape( float d, vec3 c, float w, float grain ) { hide( d ); fill( d, c, grain ); line( d, w ); }

void figure( vec2 p, float n, float arm )                  // a small person with a drum, a bell or a gong
{
	int what = int( mod( n, 3.0 ) );
	vec3 robe = what == 0 ? vec3( 0.86, 0.30, 0.22 ) : what == 1 ? vec3( 0.28, 0.48, 0.62 ) : vec3( 0.86, 0.64, 0.24 );
	float body = max( max( abs( p.x ) - 0.014 - 0.10 * max( 0.040 - p.y, 0.0 ) * 1.6, p.y - 0.044 ), -p.y );
	shape( body, robe, 0.0016, 0.3 );
	shape( length( p - vec2( 0.0, 0.054 ) ) - 0.0105, vec3( 0.98, 0.84, 0.68 ), 0.0014, 0.2 );
	shape( box( p - vec2( 0.0, 0.066 ), vec2( 0.0085, 0.0035 ) ), vec3( 0.20, 0.18, 0.22 ), 0.0012, 0.2 );
	vec2 hand = vec2( 0.026, 0.030 + 0.016 * arm );
	line( seg( p, vec2( 0.008, 0.038 ), hand ), 0.0026 );
	line( seg( p, hand, hand + vec2( 0.012, -0.014 + 0.018 * arm ) ), 0.0014 );
	vec2 m = p - vec2( 0.041, 0.020 );
	if( what == 0 )
		shape( length( m ) - 0.0125, vec3( 0.95, 0.80, 0.55 ), 0.0022, 0.2 );
	else if( what == 1 )
		shape( max( abs( m.x ) - 0.008 - 0.25 * max( 0.012 - m.y, 0.0 ), abs( m.y ) - 0.013 ), vec3( 0.45, 0.62, 0.52 ), 0.0018, 0.2 );
	else
	{
		shape( length( m ) - 0.0125, vec3( 0.90, 0.70, 0.28 ), 0.0016, 0.2 );
		line( length( m ) - 0.0065, 0.0008 );
	}
}

void main()
{
	float aspect = Size.x / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( aspect, 1.0 );
	px = 0.75 / Size.y;
	float fibre = flow( p * vec2( 60.0, 9.0 ), 0.0 ) * 0.5 + flow( p * vec2( 14.0, 90.0 ), 0.0 ) * 0.5, blot = flow( p * 3.0, 0.0 );
	col = vec3( 0.945, 0.890, 0.770 ) * ( 1.0 + 0.030 * fibre + 0.035 * blot );
	p += 0.0011 * vec2( flow( p * 34.0, 0.0 ), flow( p * 34.0 + 9.0, 0.0 ) );                              // drawn by hand

	// How far the clock is. The water that has fallen, in scoops
	float water = Travel * 0.55, step_ = floor( water ), full = fract( water );
	float swing = clamp( full / 0.16, 0.0, 1.0 ), moved = 1.0 - exp( -5.0 * swing ) * cos( 7.0 * swing );
	moved = mix( 0.0, moved, smoothstep( 0.0, 0.05, swing ) );
	float turn = -TAU / float( SCOOPS ) * ( step_ - 1.0 + moved );
	float jet = 0.30 + 0.70 * clamp( 0.35 * Bass + 0.50 * Mids + 0.35 * Highs, 0.0, 1.0 );

	// Hills far away, washed in with thin ink
	for( int i = 0; i < 3; ++i )
	{
		float f = float( i ), h = 0.21 - 0.12 * f + 0.09 * flow( vec2( p.x * ( 1.6 + f ) + 7.0 * f, 2.0 ), 0.0 ) + 0.03 * flow( vec2( p.x * 7.0 + f, 5.0 ), 0.0 );
		float d = p.y - h;
		col = mix( col, col * mix( vec3( 0.74, 0.83, 0.84 ), vec3( 0.60, 0.72, 0.72 ), f / 2.0 ), smoothstep( 0.0, -0.004, d ) * smoothstep( -0.24, 0.0, d ) );
	}

	vec2 hub = vec2( -0.10, 0.015 );
	const float R = 0.355;
	// The frame that carries the wheel
	for( int s = -1; s <= 1; s += 2 )
	{
		float x = hub.x + 0.475 * float( s );
		shape( box( p - vec2( x, -0.02 ), vec2( 0.020, 0.44 ) ), vec3( 0.74, 0.36, 0.26 ), 0.0022, 0.5 + 0.5 * fibre );
	}
	shape( box( p - vec2( hub.x, 0.445 ), vec2( 0.53, 0.018 ) ), vec3( 0.74, 0.36, 0.26 ), 0.0022, 0.5 + 0.5 * fibre );

	// The wheel
	vec2 q = p - hub;
	float r = length( q ), a = atan( q.x, q.y );           // from the top, to the right
	hide( max( r - R * 0.90, R * 0.80 - r ) );
	fill( max( r - R * 0.90, R * 0.80 - r ), vec3( 0.93, 0.72, 0.42 ), 0.5 + 0.5 * fibre );
	line( r - R * 0.90, 0.0020 );
	line( r - R * 0.80, 0.0016 );
	float sector = TAU / float( SCOOPS );
	for( int k = -1; k <= 1; ++k )
	{
		float n = floor( ( a + turn ) / sector + 0.5 ) + float( k );
		float w = n * sector - turn;                       // where this arm stands, from the top to the right
		vec2 along = vec2( sin( w ), cos( w ) ), side = vec2( along.y, -along.x );
		vec2 m = vec2( dot( q, side ), dot( q, along ) );
		if( mod( n, 2.0 ) < 0.5 )
			shape( box( m - vec2( 0.0, R * 0.46 ), vec2( 0.0065, R * 0.36 ) ), vec3( 0.93, 0.72, 0.42 ), 0.0016, 0.5 );
		// A scoop hangs in its hinge and stays upright until it is past the lowest point
		vec2 at = along * R * 0.985;
		float past = atan( along.x, along.y );             // -pi .. pi; the jet falls in on the right
		float tip = past > 0.0 ? smoothstep( 2.45, 3.05, past ) : 1.0 - smoothstep( -2.7, -1.7, past );
		float lean = -2.1 * tip;
		vec2 c = rot( lean ) * ( q - at );
		float cup = max( max( abs( c.x ) - 0.027 - 0.16 * c.y, abs( c.y ) - 0.020 ), -9.0 );
		shape( cup, vec3( 0.86, 0.30, 0.22 ), 0.0019, 0.3 );
		// How much water is in it: from the jet on down it is full, the one under the jet is filling
		float mine = round( ( past - 1.36 ) / sector );    // 0: under the jet
		float level = mine < -0.5 || past < 0.0 ? 0.0 : mine < 0.5 ? smoothstep( 0.10, 1.0, full ) : 1.0 - smoothstep( 2.45, 2.9, past );
		vec2 up = q - at;
		if( level > 0.01 )
		{
			float wet = max( cup + 0.004, up.y + 0.018 - 0.034 * level - 0.0015 * sin( up.x * 260.0 + 9.0 * Time ) );
			hide( wet );
			fill( wet, vec3( 0.20, 0.42, 0.66 ), 0.2 );
		}
	}
	shape( r - 0.052, vec3( 0.74, 0.36, 0.26 ), 0.0022, 0.4 );
	shape( r - 0.020, vec3( 0.30, 0.28, 0.32 ), 0.0018, 0.4 );

	// The lever that holds the wheel, and the chain that lifts it
	float nod = exp( -9.0 * full );
	vec2 stop = hub + vec2( 0.0, R + 0.055 );
	vec2 l = rot( -0.16 * nod ) * ( p - stop );
	shape( box( l - vec2( 0.03, 0.0 ), vec2( 0.17, 0.0075 ) ), vec3( 0.36, 0.52, 0.42 ), 0.0018, 0.4 );
	shape( box( l + vec2( 0.012, 0.022 ), vec2( 0.0065, 0.018 ) ), vec3( 0.36, 0.52, 0.42 ), 0.0016, 0.4 );
	line( seg( p, stop + rot( 0.16 * nod ) * vec2( 0.19, 0.0 ), vec2( stop.x + 0.19, hub.y + R * 0.52 ) ), 0.0012 + 0.0010 * step( 0.5, fract( p.y * 60.0 ) ) );

	vec2 weight = p - vec2( stop.x + 0.19, hub.y + R * 0.45 );
	shape( max( abs( weight.x ) - 0.016 - 0.3 * max( 0.0 - weight.y, 0.0 ), abs( weight.y ) - 0.026 ), vec3( 0.45, 0.62, 0.52 ), 0.0018, 0.3 );

	// The two tanks: the upper one feeds the lower one, whose level never changes, for what is too much runs over
	vec2 t1 = vec2( 0.505, 0.300 ), t2 = vec2( 0.475, 0.135 );
	float ripple = 0.0022 * sin( p.x * 160.0 + 5.0 * Time ) * ( 0.4 + Mids );
	for( int k = 0; k < 2; ++k )
	{
		vec2 m = p - ( k == 0 ? t1 : t2 ), b = k == 0 ? vec2( 0.090, 0.062 ) : vec2( 0.075, 0.044 );
		shape( box( m, b ), vec3( 0.93, 0.72, 0.42 ), 0.0024, 0.5 + 0.5 * fibre );
		float inside_ = max( box( m, b - 0.010 ), m.y - 0.020 - ripple );
		hide( box( m, b - 0.010 ) );
		fill( inside_, vec3( 0.24, 0.48, 0.70 ), 0.3 + 0.4 * step( 0.5, fract( ( m.y + ripple * 2.0 ) * 70.0 ) ) );
		line( box( m, b - 0.010 ), 0.0014 );
	}
	float drop = p.x - ( t1.x + 0.02 );
	float pipe = max( abs( drop ) - 0.004 - 0.001 * sin( p.y * 200.0 + 30.0 * Time ), abs( p.y - 0.205 ) - 0.040 );
	hide( pipe );
	fill( pipe, vec3( 0.24, 0.48, 0.70 ), 0.2 );
	line( pipe, 0.0012 );
	// The jet: a parabola from the spout into the scoop
	vec2 spout = t2 + vec2( -0.083, -0.012 ), aim = hub + R * 0.985 * vec2( sin( 1.36 ), cos( 1.36 ) ) + vec2( 0.006, 0.0 );
	shape( box( p - spout - vec2( 0.006, 0.0 ), vec2( 0.012, 0.0075 ) ), vec3( 0.36, 0.52, 0.42 ), 0.0016, 0.3 );
	float fall = clamp( ( spout.y - p.y ) / ( spout.y - aim.y ), 0.0, 1.0 ), jx = mix( spout.x - 0.006, aim.x, sqrt( fall ) );
	float slope = ( spout.x - 0.006 - aim.x ) * 0.5 / max( sqrt( fall ), 0.02 ) / ( spout.y - aim.y );    // the thickness of a jet is measured across it
	float stream = max( abs( p.x - jx ) / sqrt( 1.0 + slope * slope ) - ( 0.0030 + 0.0115 * jet ) * ( 1.0 - 0.30 * fall ) - 0.0010 * sin( p.y * 190.0 + 34.0 * Time ), max( max( p.y - spout.y - 0.008, aim.y - 0.004 - p.y ), max( p.x - spout.x, aim.x - 0.016 - p.x ) ) );
	hide( stream );
	fill( stream, vec3( 0.20, 0.44, 0.70 ), 0.5 + 0.5 * step( 0.0, sin( p.y * 130.0 + 26.0 * Time ) ) );
	line( stream, 0.0014 );
	for( int i = 0; i < 9; ++i )                           // splashes, one for every pitch
	{
		vec2 h = hash2( vec2( float( i ), floor( Time * 2.6 + float( i ) * 0.37 ) ) );
		float t = fract( Time * 2.6 + float( i ) * 0.37 ), power = heard( 0.0, 0.1 * float( i ) + 0.05 );
		vec2 at = aim + vec2( ( h.x - 0.5 ) * 0.16 * t, ( 0.05 + 0.10 * h.y ) * t * ( 0.4 + power ) - 0.11 * t * t );
		float d = length( p - at ) - 0.0045 * power * ( 1.0 - t * 0.5 );
		if( power > 0.15 )
			shape( d, vec3( 0.24, 0.48, 0.70 ), 0.0010, 0.2 );
	}

	// The tower: on every floor one figure stands in the door; at each step the next one comes
	vec2 T = vec2( 0.735, -0.400 );
	shape( box( p - vec2( T.x, -0.475 ), vec2( 0.165, 0.075 ) ), vec3( 0.72, 0.70, 0.68 ), 0.0022, 0.5 + 0.5 * fibre );
	{
		vec2 b = ( p - vec2( T.x, -0.475 ) ) * vec2( 14.0, 27.0 );
		b.x += 0.5 * mod( floor( b.y ), 2.0 );
		vec2 e = abs( fract( b ) - 0.5 );
		line( max( min( ( 0.5 - e.x ) / 14.0, ( 0.5 - e.y ) / 27.0 ), box( p - vec2( T.x, -0.475 ), vec2( 0.165, 0.075 ) ) ), 0.0009 );
	}
	for( int f = 0; f < 4; ++f )
	{
		float g = float( f ), half_ = 0.125 - 0.012 * g, y0 = T.y + 0.180 * g;
		vec2 m = p - vec2( T.x, y0 );
		shape( box( m - vec2( 0.0, 0.070 ), vec2( half_, 0.070 ) ), vec3( 0.94, 0.84, 0.66 ), 0.0018, 0.5 );
		float eave = max( abs( m.y - 0.155 ) - 0.016, abs( m.x ) - half_ - 0.032 + 1.1 * ( m.y - 0.142 ) - 0.012 * smoothstep( half_ - 0.03, half_ + 0.04, abs( m.x ) ) );
		shape( eave, vec3( 0.30, 0.50, 0.46 ), 0.0020, 0.4 );
		line( max( abs( fract( m.x * 48.0 ) - 0.5 ) / 48.0 - 0.0002, max( eave + 0.003, 0.0 ) ), 0.0008 );
		vec2 door = m - vec2( 0.0, 0.058 );
		float hole = box( door, vec2( half_ - 0.034, 0.050 ) );
		shape( hole, vec3( 0.52, 0.46, 0.52 ), 0.0022, 0.3 );
		if( hole < 0.0 )
		{
			float each = f == 0 ? 1.0 : f == 1 ? 2.0 : f == 2 ? 4.0 : 8.0;                       // the higher the floor the slower
			float n = floor( step_ / each ), go = mod( step_, each ) < 0.5 ? moved : 1.0;
			for( int k = 0; k < 2; ++k )
			{
				vec2 at = k == 0 ? vec2( 0.19 * ( 1.0 - go ), 0.0 ) : vec2( -0.19 * go, 0.0 );
				figure( ( door - at + vec2( 0.012, 0.050 ) ) / 1.02, k == 0 ? n + g : n + g - 1.0, k == 0 ? heard( 0.0, 0.12 + 0.25 * g ) : 0.0 );
			}
		}
		line( hole, 0.0022 );
		for( int s = -1; s <= 1; s += 2 )
			shape( box( m - vec2( ( half_ - 0.017 ) * float( s ), 0.068 ), vec2( 0.0065, 0.066 ) ), vec3( 0.86, 0.30, 0.22 ), 0.0014, 0.3 );
	}
	// On top the globe of the stars turns with the wheel
	vec2 G = p - vec2( T.x, T.y + 0.808 );
	shape( box( G + vec2( 0.0, 0.080 ), vec2( 0.010, 0.020 ) ), vec3( 0.86, 0.30, 0.22 ), 0.0018, 0.3 );
	shape( length( G ) - 0.066, vec3( 0.28, 0.44, 0.62 ), 0.0024, 0.3 );
	if( length( G ) < 0.066 )
	{
		float z = sqrt( 0.004356 - dot( G, G ) ) / 0.066, lon = atan( G.x / 0.066, z ) + 0.4 * turn, lat = asin( G.y / 0.066 );
		vec2 s = vec2( lon * 5.0, lat * 5.0 ), id = floor( s );
		vec2 h = hash2( id + 100.0 );
		float star = length( ( fract( s ) - 0.25 - 0.5 * h ) * vec2( cos( lat ), 1.0 ) ) - 0.13 - 0.12 * h.y;
		col = mix( col, vec3( 0.97, 0.90, 0.72 ), smoothstep( 0.05, -0.05, star ) * step( h.x, 0.85 ) );
	}
	float ring = length( G * vec2( 1.0, 3.2 ) ) - 0.096;
	if( G.y < 0.0 || length( G ) > 0.067 )
		line( ring, 0.0040 );

	// The basin at the foot, and its waves: each one a pitch
	float shore = -0.395;
	for( int k = 0; k < 4; ++k )
	{
		float f = float( k ), y = shore - 0.030 * f, w = 0.056 + 0.012 * f;
		float x = p.x + 0.5 * w * f + 0.018 * Time * ( mod( f, 2.0 ) < 0.5 ? 1.0 : -1.0 ), id = floor( x / w ), u = ( fract( x / w ) - 0.5 ) * w;
		float loud = heard( 0.06 * f, fract( id * 0.137 + 0.21 * f ) );
		float crest = length( vec2( u, p.y - y + 0.55 * w ) ) - 0.58 * w * ( 0.86 + 0.26 * loud );
		float wave = p.y < y - 0.55 * w ? -0.01 : crest;
		if( box( p - vec2( T.x, -0.475 ), vec2( 0.168, 0.078 ) ) > 0.0 )
		{
			hide( wave );
			fill( wave, mix( vec3( 0.55, 0.74, 0.80 ), vec3( 0.16, 0.34, 0.56 ), f / 3.0 ), 0.2 );
			for( int c = 0; c < 3; ++c )
				line( max( abs( crest + 0.0095 * float( c ) ), p.y < y - 0.55 * w ? 1.0 : 0.0 ), 0.0014 - 0.0002 * float( c ) );
		}
	}
	fragColor = vec4( col, 1.0 );
}
