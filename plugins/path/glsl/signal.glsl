// Pictures from the machines that turn sound and light into signals. Each does what the real one does.
// The alpha of the picture is a memory of its own: what a machine has stored in that place.
uniform sampler2D Sound;   // pitches from low to high, by sixtieths of a second
uniform sampler2D Past;    // the picture before this one
uniform float SoundNow;    // the newest column
uniform sampler2D Land;    // the earth: a point for every degree
uniform sampler2D Heads;   // three faces, one above the other: how far each place stands out
uniform sampler2D Icons;   // little pictures of 16 x 16 points, one above the other: nothing, dark, colour, light
// Picture, a constant: which one this program draws. Each is a program of its own.
uniform float Zoom, Wear, Bass, Mids, Highs, SinceHit, Travel, Keep, KeepLong;
out vec4 fragColor;

vec2 P;      // the middle is 0, the height goes from -1 to 1
vec2 Q;      // from 0 to 1
float Who = -1.0;                                                     // which face; -1: one after the other
float px;    // one pixel

float note( float pitch, float ago ) { return texture( Sound, vec2( SoundNow - ago, pitch ) ).r; }
float box( vec2 p, vec2 half_, float r )
{
	vec2 d = abs( p ) - half_ + r;
	return length( max( d, 0.0 ) ) + min( max( d.x, d.y ), 0.0 ) - r;
}
float seg( vec2 p, vec2 a, vec2 b )
{
	vec2 d = b - a;
	return length( p - a - d * clamp( dot( p - a, d ) / max( dot( d, d ), 1e-9 ), 0.0, 1.0 ) );
}
float on( float d ) { return smoothstep( px, -px, d ); }              // inside a shape
float line( float d, float w ) { return smoothstep( w + px, w - px, abs( d ) ); }
float glow( float d, float w ) { return w * w / ( d * d + w * w ); }
// Television colours: brightness and two colour signals, as they were sent.
vec3 yiq( float y, float i, float q ) { return vec3( y + 0.956 * i + 0.621 * q, y - 0.272 * i - 0.647 * q, y - 1.106 * i + 1.703 * q ); }
vec3 bar( float x )
{
	float n = 7.0 - floor( clamp( x, 0.0, 0.9999 ) * 7.0 );            // 7 white ... 1 blue
	return 0.75 * vec3( mod( floor( n / 2.0 ), 2.0 ), step( 3.5, n ), mod( n, 2.0 ) );
}
vec3 toYiq( vec3 c ) { return vec3( dot( c, vec3( 0.299, 0.587, 0.114 ) ), dot( c, vec3( 0.596, -0.274, -0.322 ) ), dot( c, vec3( 0.211, -0.523, 0.312 ) ) ); }
float wave( float x )      // a curve made of the notes that sound now; without music a quiet hum
{
	float y = 0.0;
	for( int i = 0; i < 7; ++i )
	{
		float k = float( i ), a = note( ( k * 4.0 + 1.5 ) / 32.0, 0.0 );
		y += a * sin( x * ( 2.0 + 3.1 * k ) + T * ( 1.1 + 0.37 * k ) * ( mod( k, 2.0 ) * 2.0 - 1.0 ) ) / ( 1.6 + 0.55 * k );
	}
	return y + ( 0.24 + 0.4 * Drive ) * sin( 3.0 * x + 1.3 * T ) * cos( 0.7 * x - 0.4 * T );
}

// 0: a tube picture, bent by a magnet that the bass swings
vec3 magnet()
{
	vec2 m = vec2( 0.95 * cos( 0.32 * Travel ), 0.55 * sin( 0.53 * Travel ) ), p = P * ( 1.0 + 0.10 * dot( P, P ) );
	vec2 d = p - m;
	float pull = ( 0.40 + 0.45 * Bass ) * exp( -1.6 * dot( d, d ) );
	p = m + rot( 2.6 * pull ) * d * ( 1.0 + 0.9 * pull );
	vec3 c = vec3( 0.0 );
	for( int g = 0; g < 3; ++g )       // the three beams bend by different amounts
	{
		vec2 q = p + d * pull * 0.10 * float( g - 1 );
		float field = abs( fract( q.y * 6.0 * Zoom + 0.35 * sin( 2.0 * q.x + 0.6 * T ) ) - 0.5 );
		float lines = glow( field * 0.9, 0.085 ) + 0.8 * glow( q.x, 0.03 );
		vec3 beam = vec3( equal( ivec3( g ), ivec3( 0, 1, 2 ) ) );
		c += beam * lines;
	}
	float hue = 0.5 + 0.5 * sin( 2.0 * atan( d.y, d.x ) + 3.0 * length( d ) - 0.6 * T );
	return c * mix( vec3( 0.75 ), 1.5 * ink( 0.35 + 0.6 * hue ), 0.35 + 0.65 * clamp( 2.0 * pull, 0.0, 1.0 ) );
}

// 1: a wall of old sets; each listens to its own pitch
vec3 wall()
{
	float rows = floor( mix( 6.0, 2.0, clamp( Zoom - 0.5, 0.0, 1.0 ) ) );
	vec2 q = P * vec2( 0.5, 0.5 ) * rows / vec2( 1.28, 1.0 ) + vec2( 0.5 * mod( rows, 2.0 ) + 20.0 );
	vec2 cell = floor( q ), h = hash2( cell ), h2 = hash2( cell + 91.0 );
	vec2 p = ( fract( q ) - 0.5 ) * vec2( 1.28, 1.0 );
	float e = px * rows * 0.5;
	p += 0.012 * ( h2 - 0.5 );
	float set = box( p, vec2( 0.60, 0.465 ), 0.05 ), glass = box( p + vec2( 0.075, 0.0 ), vec2( 0.45, 0.36 ), 0.11 );
	vec3 wood = mix( vec3( 0.10, 0.055, 0.03 ), vec3( 0.075, 0.08, 0.09 ), step( 0.5, h.x ) ) * ( 0.8 + 0.35 * flow( vec2( p.x * 4.0, p.y * 60.0 ) + 9.0 * cell, 0.0 ) );
	vec3 c = wood * smoothstep( e, -e, set ) * ( 1.0 + 0.8 * smoothstep( 0.02, 0.0, abs( set + 0.012 ) ) );
	for( int k = 0; k < 2; ++k )
		c += vec3( 0.32, 0.29, 0.24 ) * smoothstep( e, -e, length( p - vec2( 0.49, 0.20 - 0.17 * float( k ) ) ) - 0.045 ) * ( 0.6 + 0.4 * sin( 3.0 * atan( p.y - 0.2 + 0.17 * float( k ), p.x - 0.49 ) + 6.0 * h.x ) );
	c += vec3( 0.12 ) * step( abs( p.x - 0.49 ), 0.055 ) * step( abs( p.y + 0.22 ), 0.10 ) * step( 0.5, fract( p.y * 40.0 ) );
	float level = note( ( 1.5 + floor( h.x * 26.0 ) ) / 32.0, 0.02 * h.y );
	level = max( level, 0.6 * Drive * step( 0.45, h2.x ) );
	vec2 s = ( p + vec2( 0.075, 0.0 ) ) / vec2( 0.45, 0.36 );
	s *= 1.0 + 0.09 * dot( s.yx, s.yx );
	s.y = mod( s.y + 1.0 + 2.0 * smoothstep( 0.35, 1.0, level ) * smoothstep( 0.0, 1.0, fract( 0.4 * T + h.x ) ), 2.0 ) - 1.0;   // its note takes the vertical hold
	int show = int( h2.y * 6.0 );
	float t = T * ( 0.6 + 0.8 * h.y ) + 40.0 * h.x;
	vec3 v;
	if( show == 0 )      v = bar( s.x * 0.5 + 0.5 );
	else if( show == 1 ) v = vec3( 0.5, 1.0, 0.65 ) * glow( s.y - 0.55 * wave( 2.5 * s.x + 9.0 * h.x ), 0.055 );
	else if( show == 2 ) v = ink( 0.5 + 0.45 * sin( 9.0 * length( s - 0.3 * vec2( cos( t ), sin( t ) ) ) - 1.5 * t ) );
	else if( show == 3 ) v = ink( 0.25 + 0.7 * smoothstep( 0.05, -0.05, length( s ) - 0.35 - 0.35 * level ) ) ;
	else if( show == 4 )
	{
		vec2 d = s - 0.5 * vec2( cos( t ), sin( 0.7 * t ) );
		vec2 bent = s + d * ( 0.4 + 0.8 * level ) * exp( -3.0 * dot( d, d ) );
		v = ink( 0.55 + 0.4 * bent.x ) * glow( abs( fract( bent.y * 4.0 ) - 0.5 ), 0.10 );
	}
	else                 v = vec3( 0.55 * hash2( floor( s * 70.0 ) + floor( 24.0 * T ) * 7.0 ).x );
	v *= 0.80 + 0.20 * cos( 260.0 * s.y );
	v *= ( 0.62 + 0.75 * level ) * ( 1.0 - 0.30 * dot( s, s ) );
	c = mix( c, v + vec3( 0.03 ) * smoothstep( 0.5, 0.0, length( s - vec2( -0.45, 0.5 ) ) ), smoothstep( e, -e, glass ) );
	c *= 0.35 + 0.65 * smoothstep( 0.0, 0.03, abs( glass ) );
	return c * 1.25;
}

// 2: a record while it is cut, seen through a microscope: the two walls of the groove are the two channels
const float NEEDLE = 0.62;            // how far away the cutter stands
float cut( float y, float side_, float turn )
{
	float s = y + 0.55 * T, ago = clamp( ( NEEDLE - y ) / 1.45, 0.0, 0.90 );
	vec4 loud = vec4( 0.0 );
	if( turn < 0.5 )                  // the groove that is being cut: the last second of the music
		for( int k = 0; k < 3; ++k )  // a cutter cannot jump: every note swells
			loud += vec4( note( 0.08 + 0.05 * side_, ago + 0.035 * float( k ) ), note( 0.30 + 0.09 * side_, ago + 0.035 * float( k ) ), note( 0.55 + 0.06 * side_, ago + 0.035 * float( k ) ), note( 0.82 + 0.05 * side_, ago + 0.035 * float( k ) ) ) / 3.0;
	else                              // earlier turns: music that has gone by
		loud = 0.75 * pow( vec4( 0.5 ) + 0.5 * sin( s * vec4( 1.7, 2.9, 4.3, 6.1 ) + turn * vec4( 5.1, 3.7, 9.2, 1.3 ) + side_ ), vec4( 3.0 ) );
	vec4 osc = sin( s * vec4( 13.0, 27.0, 49.0, 88.0 ) + side_ * vec4( 0.6, 2.1, 4.0, 1.0 ) + turn * 2.4 );
	return 0.055 + dot( loud, vec4( 0.050, 0.030, 0.018, 0.010 ) * osc );
}
float lacquer( vec2 q )               // the height of the surface
{
	const float PITCH = 0.36;
	float n = floor( 0.5 - q.x / PITCH ), x = q.x + n * PITCH;          // the turns lie side by side; on the right all is still smooth
	if( n < 0.0 || ( n < 0.5 && q.y > NEEDLE ) )
		return 0.0;
	float wide = cut( q.y, x < 0.0 ? 0.0 : 1.0, n );
	float open = n < 0.5 ? smoothstep( 0.0, 0.03, NEEDLE - q.y ) : 1.0;
	return -1.15 * max( wide + 0.055 - abs( x ), 0.0 ) * open;
}
vec3 groove()
{
	vec3 eye = vec3( 0.10 + 0.05 * sin( 0.13 * T ), -0.95, 0.95 ), look = normalize( vec3( 0.02, 0.30, 0.0 ) - eye );
	vec3 right = normalize( cross( look, vec3( 0.0, 0.0, 1.0 ) ) ), up = cross( right, look );
	vec3 ray = normalize( look * 2.1 * Zoom + right * P.x + up * P.y );
	float a = -eye.z / ray.z, b = -( eye.z + 0.24 ) / ray.z, step_ = ( b - a ) / 26.0, far_ = a;
	if( ray.z > -0.02 )
		return vec3( 0.0 );
	for( int k = 0; k < 26 && ( eye + ray * a ).z > lacquer( ( eye + ray * a ).xy ); ++k )
		a += step_;
	far_ = a;
	a -= step_;
	for( int k = 0; k < 5; ++k )
	{
		float mid = 0.5 * ( a + far_ );
		if( ( eye + ray * mid ).z > lacquer( ( eye + ray * mid ).xy ) )
			a = mid;
		else
			far_ = mid;
	}
	vec3 at = eye + ray * far_;
	float e = 0.0022 * far_, h = lacquer( at.xy );
	vec3 n = normalize( vec3( lacquer( at.xy - vec2( e, 0.0 ) ) - lacquer( at.xy + vec2( e, 0.0 ) ), lacquer( at.xy - vec2( 0.0, e ) ) - lacquer( at.xy + vec2( 0.0, e ) ), 2.0 * e ) );
	vec3 back = reflect( ray, n );
	// Two lamps, one for each wall, and light that breaks into colours on the fine lines
	float left_ = max( dot( n, normalize( vec3( 0.9, 0.25, 0.45 ) ) ), 0.0 ), right_ = max( dot( n, normalize( vec3( -0.9, 0.25, 0.45 ) ) ), 0.0 );
	float s = at.y + 0.55 * T, fresh = exp( -3.0 * max( NEEDLE - at.y, 0.0 ) ) * step( abs( at.x ), 0.18 );
	vec3 c = vec3( 0.012, 0.012, 0.016 ) + 0.9 * ink( 0.48 ) * dot( left_, left_ ) + 0.9 * ink( 0.80 ) * dot( right_, right_ );
	c *= 0.25 + 0.75 * smoothstep( -0.13, 0.0, h );                      // the bottom lies in the shade
	c += ( 0.5 + 0.5 * cos( TAU * ( 1.6 * back.x + 0.9 * back.y + vec3( 0.0, 0.33, 0.67 ) ) ) ) * 0.10 * smoothstep( 0.2, 1.0, back.z );
	float flat_ = smoothstep( 0.98, 1.0, n.z );
	c += mix( 0.9, 0.22, flat_ ) * pow( max( dot( back, normalize( vec3( 0.55, 0.65, 0.55 ) ) ), 0.0 ), mix( 26.0, 9.0, flat_ ) ) * mix( vec3( 1.0 ), ink( 0.75 ), 0.5 * flat_ );
	c += 0.35 * pow( max( dot( back, normalize( vec3( -0.65, 0.55, 0.50 ) ) ), 0.0 ), 40.0 ) * ink( 0.9 );
	c += 0.018 * flow( vec2( at.x * 70.0, s * 3.0 ), 0.0 );
	c += ink( 0.85 ) * fresh * step( h, -0.004 ) * ( 0.10 + 0.55 * max( Bass, Mids ) );   // just cut, still bright
	// The cutter: a small chisel of ruby, and the thread that it lifts out
	vec3 foot = vec3( 0.0, NEEDLE, -0.05 ) - eye;
	vec2 tip = 2.1 * Zoom * vec2( dot( foot, right ), dot( foot, up ) ) / dot( foot, look );
	tip.x += 0.010 * sin( 60.0 * T ) * Bass;
	vec2 k = P - tip;
	float wide = 0.030 + 0.30 * max( k.y, 0.0 ), chisel = max( abs( k.x - 0.10 * k.y ) - wide * 0.55, -k.y );
	chisel = max( chisel, abs( k.x - 0.10 * k.y ) - 0.12 );
	vec3 stone = mix( ink( 0.42 ), ink( 0.70 ), smoothstep( -0.02, 0.02, k.x - 0.10 * k.y ) ) * ( 0.55 + 0.5 * smoothstep( 0.5, 0.0, k.y ) ) + 0.5 * line( k.x - 0.10 * k.y, 0.004 );
	c *= 1.0 - 0.5 * smoothstep( 0.08, 0.0, length( k * vec2( 1.0, 2.0 ) + vec2( -0.03, 0.02 ) ) );
	c = mix( c, stone, on( chisel ) );
	float curl_ = k.x - 0.05 - 0.5 * k.y - 0.05 * sin( 16.0 * k.y - 7.0 * T ) * smoothstep( 0.0, 0.3, k.y );
	return c + vec3( 0.55, 0.52, 0.50 ) * line( curl_, 0.004 ) * step( 0.0, k.y ) * smoothstep( 1.1, 0.2, k.y );
}

// 3: a camera that films its own screen: one screen after another comes out of the middle
vec3 camera()
{
	vec2 c0 = 0.16 * vec2( cos( 0.31 * T ), sin( 0.43 * T ) );
	vec2 q = rot( 0.010 * sin( 0.21 * T ) + 0.012 * Bass ) * ( P - c0 ) * ( 0.984 - 0.020 * Bass ) + c0;
	vec2 at = q * vec2( Size.y / Size.x, 1.0 ) * 0.5 + 0.5;
	vec3 old = texture( Past, at ).rgb * step( abs( at.x - 0.5 ), 0.5 ) * step( abs( at.y - 0.5 ), 0.5 );
	float y = dot( old, vec3( 0.299, 0.587, 0.114 ) );                  // the colour turns a little with every round
	vec2 iq = rot( 0.028 ) * vec2( dot( old, vec3( 0.596, -0.274, -0.322 ) ), dot( old, vec3( 0.211, -0.523, 0.312 ) ) );
	old = clamp( yiq( y, 1.004 * iq.x, 1.004 * iq.y ) * 0.9955 - 0.0010, 0.0, 1.0 );
	vec2 s = rot( 0.45 * sin( 0.25 * T ) ) * ( P - c0 );
	float set = box( s, vec2( 0.17, 0.125 ) * Zoom, 0.03 ), now = fract( 2.4 * Travel );
	vec3 c = mix( old, vec3( 0.0 ), on( set ) );
	c = max( c, ink( 0.45 + 0.45 * sin( 0.9 * Travel ) ) * line( set, 0.012 ) * smoothstep( 0.36, 0.28, now ) );
	float curve = abs( s.y - 0.13 * wave( 7.0 * s.x ) );
	c = max( c, ink( 0.92 ) * line( curve, 0.007 ) * on( set + 0.02 ) );
	return max( c, ink( 0.62 ) * line( abs( set ) - 0.03, 0.004 ) * max( Mids, 0.6 * Drive ) );
}

// 4: one wire with a colour picture on it, as television sent it, and a set that takes it apart but cannot hold on to it
vec3 card( vec2 p )                   // the picture that is sent
{
	vec3 v = bar( p.x );
	float x = p.x * 7.0;
	if( p.y < 0.30 )
		v = p.y < 0.15 ? vec3( floor( p.x * 11.0 ) / 10.0 ) : vec3( 0.5 + 0.5 * sin( TAU * p.x * 24.0 * exp2( floor( p.x * 4.0 ) ) ) );   // steps, and finer and finer lines
	vec2 q = ( p - vec2( 0.5, 0.58 ) ) * vec2( 1.333, 1.0 );
	float l = length( q );
	if( l < 0.32 )                    // in the middle the pitches that sound now, as rings
		v = ink( 0.12 + 0.86 * max( note( clamp( l / 0.32, 0.03, 0.97 ), 0.35 * l ), 0.30 + 0.30 * sin( 50.0 * l - 2.0 * T ) * ( 1.0 - Drive ) ) );
	return mix( v, vec3( 0.95 ), smoothstep( 0.008, 0.004, abs( l - 0.32 ) ) );
}
const float CYCLES = 227.5;           // of the colour carrier in one line: the half makes neighbours cancel, and the dots crawl
float wire_( float row, float x )     // what is on the wire at this moment of this line; 0 is black
{
	row += floor( x );
	x = fract( x );
	float carrier = TAU * CYCLES * ( row + x );
	float field = mod( row, 262.0 );
	if( field > 241.0 )               // between two pictures: only sync, and a line of hidden data
		return x < 0.075 || ( field > 247.0 && field < 251.0 && x < 0.93 ) ? -0.40 : field > 254.0 && field < 258.0 && x > 0.18 && x < 0.95 ? 0.7 * step( 0.5, hash2( vec2( floor( x * 40.0 ), floor( field + 2.0 * T ) ) ).x ) : 0.0;
	if( x < 0.018 || x > 0.985 ) return 0.0;
	if( x < 0.092 ) return -0.40;     // the pulse that keeps the lines in step
	if( x > 0.105 && x < 0.145 ) return 0.20 * sin( carrier );             // the burst that tells the colours
	if( x < 0.17 ) return 0.0;
	vec3 v = toYiq( card( vec2( ( x - 0.17 ) / 0.815, 1.0 - field / 241.0 ) ) );
	return v.x + v.y * cos( carrier ) + v.z * sin( carrier );
}
vec3 composite()
{
	float shown = ( 1.0 - Q.y ) * 242.0, row = floor( shown );
	// The hold: lines that come a little late add up to a slant; the bass pulls, and then the set catches itself again
	float lost = Wear * ( 0.10 + 1.3 * Drive * exp( -1.6 * SinceHit ) ), y = row / 242.0;
	float roll = floor( 262.0 * fract( 0.035 * T * Wear * 2.0 ) );
	float late = lost * ( 0.35 * y * y + 0.08 * sin( 5.0 * y + 2.0 * T ) ) + 0.05 * Wear * note( clamp( y, 0.03, 0.97 ), 0.0 ) + 0.10 * Wear * sin( 0.35 * T );
	float x = mix( 0.5, Q.x, 1.0 / Zoom ) * 0.97 + 0.03 + late;
	float a = 0.0, i = 0.0, q = 0.0, all = 0.0;
	for( int k = -6; k <= 6; ++k )    // four samples in every cycle of the carrier
	{
		float at = x + float( k ) / ( 4.0 * CYCLES ), s = wire_( row + roll, at );
		float w = 1.0 + cos( TAU * float( k ) / 14.0 ), c = TAU * CYCLES * ( row + roll + floor( at ) + fract( at ) ) + 0.5 * lost;
		a += ( abs( k ) < 2 ? 0.25 : abs( k ) == 2 ? 0.125 : 0.0 ) * s;
		i += w * s * cos( c );
		q += w * s * sin( c );
		all += w;
	}
	a *= 1.0 + 0.45 * Drive * sin( TAU * ( 3.0 * Q.y - 0.7 * T ) );        // sound on vision: the bars that ran through the picture when the music got into it
	vec3 c = yiq( a + 0.12, 2.1 * i / all, 2.1 * q / all );
	c += 0.05 * ( hash2( gl_FragCoord.xy + floor( 30.0 * T ) * 17.0 ).x - 0.5 );
	return c * ( 0.86 + 0.14 * cos( TAU * shown ) );
}

// 5: a radar tube: its phosphor flashes blue, and then glows yellow for seconds. The music pulls the beam round.
float beam()
{
	float d = 9.0;
	vec2 was = vec2( 0.0 );
	vec4 loud = vec4( 0.46, 0.20, 0.12, 0.07 ) + 1.1 * vec4( note( 0.08, 0.0 ), note( 0.33, 0.0 ), note( 0.55, 0.0 ), note( 0.80, 0.0 ) );
	loud /= max( dot( loud, vec4( 1.0 ) ), 1.0 );
	for( int k = 0; k <= 88; ++k )
	{
		vec4 s = float( k ) / 88.0 * TAU * vec4( 1.0, -2.0, 4.0, -7.0 ) + T * vec4( 0.23, 0.31, -0.41, 0.53 );
		vec2 at = 0.98 * Zoom * vec2( 1.25 * dot( loud, cos( s ) ), dot( loud, sin( s ) ) );
		if( k > 0 )
			d = min( d, seg( P, was, at ) );
		was = at;
	}
	return line( d, 0.005 ) + 0.35 * glow( d, 0.012 );
}

// 6: a patch bay: sound runs along the cables
vec3 bay()
{
	vec2 p = P / Zoom;
	vec2 g = p * vec2( 4.0, 4.0 ), id = floor( g ), f = ( fract( g ) - 0.5 ) / 4.0;
	vec3 c = vec3( 0.050, 0.054, 0.064 ) * ( 1.0 + 0.25 * flow( vec2( p.x * 2.0, p.y * 90.0 ), 0.0 ) );
	c += 0.035 * line( abs( f.y ) - 0.122, 0.002 );
	float r = length( f ), at = note( ( mod( id.x + 40.0, 14.0 ) * 2.0 + 2.0 ) / 32.0, 0.0 );
	c = mix( c, vec3( 0.30, 0.29, 0.27 ) * ( 0.8 + 0.5 * f.y / 0.06 ), on( r - 0.052 ) );
	c = mix( c, vec3( 0.006 ), on( r - 0.030 ) );
	c += ink( 0.8 ) * ( 0.08 + 1.1 * at ) * on( length( f - vec2( 0.085, 0.085 ) ) - 0.012 );
	for( int k = 0; k < 11; ++k )
	{
		float n = float( k );
		vec2 h = hash2( vec2( n, 3.0 ) ), h2 = hash2( vec2( n, 8.0 ) );
		float wide = floor( 4.0 * Size.x / Size.y / Zoom );
		vec2 a = ( floor( vec2( ( h.x - 0.5 ) * 2.0 * wide, 1.0 + 3.0 * h.y ) ) + 0.5 ) / 4.0;
		vec2 b = ( floor( vec2( ( h2.x - 0.5 ) * 2.0 * wide, -4.0 + 3.0 * h2.y ) ) + 0.5 ) / 4.0;
		float d = 9.0, along = 0.0, sag = 0.20 + 0.35 * abs( a.x - b.x ) + 0.02 * sin( 0.9 * T + n ) * ( 1.0 + 2.0 * Bass );
		vec2 was = a;
		for( int s = 1; s <= 14; ++s )
		{
			float t = float( s ) / 14.0;
			vec2 now = mix( a, b, smoothstep( 0.0, 1.0, t ) * 0.5 + 0.5 * t ) - vec2( 0.0, sag * 4.0 * t * ( 1.0 - t ) );
			float e = seg( p, was, now );
			if( e < d )
				d = e, along = t;
			was = now;
		}
		vec3 skin = ink( 0.30 + 0.62 * fract( 0.618 * n ) );
		float shadow = smoothstep( 0.05, 0.0, d - 0.010 );
		c *= 1.0 - 0.35 * shadow;
		float round_ = sqrt( max( 1.0 - d * d / 0.000324, 0.0 ) );
		float loud = note( ( 1.5 + 2.6 * n ) / 32.0, 0.55 * along );  // what sounded a moment ago is further along
		loud = max( loud, Drive * exp( -40.0 * dot( along - fract( 0.45 * Travel + 0.618 * n ), along - fract( 0.45 * Travel + 0.618 * n ) ) ) );
		c = mix( c, skin * ( 0.30 + 0.45 * round_ + 0.9 * loud ), on( d - 0.018 ) );
		c += skin * 0.35 * loud * glow( d, 0.02 );
		float plug = min( box( p - a, vec2( 0.024, 0.040 ), 0.01 ), box( p - b, vec2( 0.024, 0.040 ), 0.01 ) );
		c = mix( c, skin * 0.55 + 0.05, on( plug ) );
	}
	return c;
}

// 7: a valve amplifier, as a textbook draws one: pick-up, two valves, transformer, loudspeaker, and its supply on the right.
// The sound walks through it from left to right. The small screens show it on the way: every valve makes it larger and turns it over.
float resistor( vec2 p )              // upright, 0.24 high, the wires included
{
	float z = abs( fract( p.y / 0.045 ) - 0.5 ) * 4.0 - 1.0;
	return abs( p.y ) < 0.09 ? abs( p.x - 0.032 * z ) * 0.60 : seg( vec2( p.x, abs( p.y ) ), vec2( 0.0, 0.09 ), vec2( 0.0, 0.12 ) );
}
float capacitor( vec2 p )             // upright, 0.24 high
{
	p.y = abs( p.y );
	return min( seg( p, vec2( -0.055, 0.016 ), vec2( 0.055, 0.016 ) ), seg( p, vec2( 0.0, 0.016 ), vec2( 0.0, 0.12 ) ) );
}
float coil( vec2 p )                  // upright, 0.30 high, open to the left
{
	return abs( p.y ) < 0.15 && p.x < px ? abs( length( vec2( p.x, ( fract( p.y / 0.075 ) - 0.5 ) * 0.075 ) ) - 0.034 ) : length( vec2( p.x, abs( p.y ) - 0.15 ) );
}
float triode( vec2 p )                // the grid comes in from the left
{
	float d = abs( length( p ) - 0.135 );
	d = min( d, seg( p, vec2( -0.060, 0.062 ), vec2( 0.060, 0.062 ) ) );
	d = min( d, seg( p, vec2( 0.0, 0.062 ), vec2( 0.0, 0.20 ) ) );
	d = min( d, abs( p.x ) < 0.09 ? max( abs( p.y ), 0.016 - abs( fract( p.x / 0.045 ) - 0.5 ) * 0.045 ) : 9.0 );
	d = min( d, seg( p, vec2( -0.20, 0.0 ), vec2( -0.085, 0.0 ) ) );
	d = min( d, seg( p, vec2( -0.050, -0.060 ), vec2( 0.050, -0.060 ) ) );
	return min( d, seg( p, vec2( 0.0, -0.060 ), vec2( 0.0, -0.20 ) ) );
}
float way( vec2 p, vec2 a, vec2 b, vec2 c ) { return min( seg( p, a, b ), seg( p, b, c ) ); }
vec3 schematic()
{
	float fit = min( Size.x / Size.y / 1.72, 1.0 ) * Zoom;
	vec2 p = P / fit;
	float was = px;
	px /= fit;
	vec3 paper = vec3( 0.008, 0.030, 0.075 ), pen = vec3( 0.66, 0.86, 1.0 ), hot = ink( 0.80 );
	vec2 m = abs( fract( p * 10.0 + 0.5 ) - 0.5 ) / 10.0, m5 = abs( fract( p * 2.0 + 0.5 ) - 0.5 ) / 2.0;
	vec3 c = paper + pen * ( 0.030 * ( line( m.x, 0.001 ) + line( m.y, 0.001 ) ) + 0.035 * ( line( m5.x, 0.001 ) + line( m5.y, 0.001 ) ) );
	// What the sound runs through
	float d = 9.0, valves = min( length( p - vec2( -0.62, 0.0 ) ), length( p - vec2( 0.42, 0.0 ) ) ) - 0.135;
	d = min( abs( length( p - vec2( -1.45, -0.20 ) ) - 0.085 ), abs( length( p - vec2( -1.45, -0.20 ) ) < 0.075 ? p.y + 0.20 - 0.035 * sin( 48.0 * ( p.x + 1.45 ) ) : 9.0 ) );
	d = min( d, way( p, vec2( -1.45, -0.115 ), vec2( -1.45, 0.0 ), vec2( -1.27, 0.0 ) ) );
	d = min( d, capacitor( ( p - vec2( -1.15, 0.0 ) ).yx ) );
	d = min( d, seg( p, vec2( -1.03, 0.0 ), vec2( -0.82, 0.0 ) ) );
	d = min( d, min( triode( p - vec2( -0.62, 0.0 ) ), triode( p - vec2( 0.42, 0.0 ) ) ) );
	d = min( d, seg( p, vec2( -0.62, 0.20 ), vec2( -0.42, 0.20 ) ) );
	d = min( d, capacitor( ( p - vec2( -0.30, 0.20 ) ).yx ) );
	d = min( d, way( p, vec2( -0.18, 0.20 ), vec2( -0.06, 0.20 ), vec2( -0.06, -0.13 ) ) );
	d = min( d, resistor( p - vec2( -0.06, -0.25 ) ) );                 // the volume knob, and the arrow that taps it
	d = min( d, min( way( p, vec2( -0.015, -0.25 ), vec2( 0.13, -0.25 ), vec2( 0.13, 0.0 ) ), seg( p, vec2( 0.13, 0.0 ), vec2( 0.22, 0.0 ) ) ) );
	d = min( d, seg( vec2( p.x, abs( p.y + 0.25 ) ), vec2( -0.018, 0.0 ), vec2( 0.020, 0.024 ) ) );
	d = min( d, seg( p, vec2( 0.42, 0.20 ), vec2( 0.42, 0.29 ) ) );
	d = min( d, coil( vec2( 0.42 - p.x, p.y - 0.44 ) ) );               // the output transformer
	d = min( d, seg( vec2( abs( p.x - 0.52 ), p.y ), vec2( 0.012, 0.29 ), vec2( 0.012, 0.59 ) ) );
	d = min( d, coil( vec2( p.x - 0.62, p.y - 0.44 ) ) );
	d = min( d, seg( vec2( p.x, abs( p.y - 0.44 ) ), vec2( 0.62, 0.15 ), vec2( 0.86, 0.15 ) ) );
	d = min( d, seg( vec2( p.x, abs( p.y - 0.44 ) ), vec2( 0.86, 0.15 ), vec2( 0.86, 0.055 ) ) );
	d = min( d, abs( box( p - vec2( 0.875, 0.44 ), vec2( 0.032, 0.055 ), 0.0 ) ) );
	d = min( d, seg( vec2( p.x, abs( p.y - 0.44 ) ), vec2( 0.907, 0.055 ), vec2( 1.0, 0.13 ) ) );
	d = min( d, seg( p, vec2( 1.0, 0.31 ), vec2( 1.0, 0.57 ) ) );
	// What only holds it up: resistors, the smoothing, the supply
	float e = min( seg( p, vec2( -0.62, 0.72 ), vec2( 1.36, 0.72 ) ), seg( p, vec2( -1.45, -0.72 ), vec2( 1.36, -0.72 ) ) );
	e = min( e, seg( p, vec2( -1.45, -0.285 ), vec2( -1.45, -0.72 ) ) );
	e = min( e, min( resistor( p - vec2( -0.94, -0.36 ) ), min( seg( p, vec2( -0.94, 0.0 ), vec2( -0.94, -0.24 ) ), seg( p, vec2( -0.94, -0.48 ), vec2( -0.94, -0.72 ) ) ) ) );
	e = min( e, min( resistor( p - vec2( -0.62, 0.46 ) ), min( seg( p, vec2( -0.62, 0.20 ), vec2( -0.62, 0.34 ) ), seg( p, vec2( -0.62, 0.58 ), vec2( -0.62, 0.72 ) ) ) ) );
	e = min( e, seg( p, vec2( -0.06, -0.37 ), vec2( -0.06, -0.72 ) ) );
	e = min( e, seg( p, vec2( 0.42, 0.59 ), vec2( 0.42, 0.72 ) ) );
	for( int k = 0; k < 2; ++k )       // under each valve: a resistor and a capacitor side by side
	{
		vec2 u = p - vec2( k == 0 ? -0.62 : 0.42, -0.46 );
		e = min( e, min( resistor( u ), capacitor( u - vec2( 0.20, 0.0 ) ) ) );
		e = min( e, min( seg( u, vec2( 0.0, 0.26 ), vec2( 0.0, 0.12 ) ), seg( u, vec2( 0.0, -0.12 ), vec2( 0.0, -0.26 ) ) ) );
		e = min( e, min( way( u, vec2( 0.0, 0.18 ), vec2( 0.20, 0.18 ), vec2( 0.20, 0.12 ) ), way( u, vec2( 0.0, -0.18 ), vec2( 0.20, -0.18 ), vec2( 0.20, -0.12 ) ) ) );
	}
	e = min( e, coil( vec2( 1.36 - p.x, p.y + 0.42 ) ) );               // the supply: transformer, rectifier, reservoir
	e = min( e, seg( vec2( abs( p.x - 1.46 ), p.y ), vec2( 0.012, -0.57 ), vec2( 0.012, -0.27 ) ) );
	e = min( e, coil( vec2( p.x - 1.56, p.y + 0.42 ) ) );
	e = min( e, seg( vec2( p.x, abs( p.y + 0.42 ) ), vec2( 1.56, 0.15 ), vec2( 1.66, 0.15 ) ) );
	e = min( e, abs( length( vec2( p.x - 1.68, abs( p.y + 0.42 ) - 0.15 ) ) - 0.018 ) );
	e = min( e, min( seg( p, vec2( 1.36, -0.57 ), vec2( 1.36, -0.72 ) ), seg( p, vec2( 1.36, -0.27 ), vec2( 1.36, 0.72 ) ) ) );
	vec2 r = p - vec2( 1.36, 0.0 );
	e = min( e, min( seg( vec2( abs( r.x ), r.y ), vec2( 0.055, -0.045 ), vec2( 0.0, 0.045 ) ), min( seg( r, vec2( -0.055, -0.045 ), vec2( 0.055, -0.045 ) ), seg( r, vec2( -0.055, 0.045 ), vec2( 0.055, 0.045 ) ) ) ) );
	e = min( e, min( capacitor( p - vec2( 1.12, -0.10 ) ), min( way( p, vec2( 1.36, 0.16 ), vec2( 1.12, 0.16 ), vec2( 1.12, 0.02 ) ), seg( p, vec2( 1.12, -0.22 ), vec2( 1.12, -0.72 ) ) ) ) );
	for( int k = 0; k < 3; ++k )       // earth
		e = min( e, seg( vec2( abs( p.x + 1.20 ), p.y ), vec2( 0.0, -0.76 - 0.03 * float( k ) ), vec2( 0.06 - 0.022 * float( k ), -0.76 - 0.03 * float( k ) ) ) );
	e = min( e, seg( p, vec2( -1.20, -0.72 ), vec2( -1.20, -0.76 ) ) );
	float joint = 9.0;
	const vec2 joints[] = vec2[]( vec2( -0.94, 0.0 ), vec2( -0.62, 0.20 ), vec2( -0.62, -0.28 ), vec2( 0.42, -0.28 ), vec2( -0.62, -0.64 ), vec2( 0.42, -0.64 ), vec2( 0.42, 0.72 ), vec2( 1.36, 0.16 ), vec2( -0.94, -0.72 ), vec2( -0.62, -0.72 ), vec2( -0.06, -0.72 ), vec2( 0.42, -0.72 ), vec2( 1.12, -0.72 ), vec2( -1.20, -0.72 ) );
	for( int k = 0; k < joints.length(); ++k )
		joint = min( joint, length( p - joints[ k ] ) - 0.014 );
	// A pen draws it once, from left to right; then the sound walks along it
	float window = 9.0, trace = 9.0, probe = 9.0;
	for( int k = 0; k < 3; ++k )
	{
		vec3 w = k == 0 ? vec3( -1.24, 0.40, 0.17 ) : k == 1 ? vec3( -0.14, 0.50, 0.17 ) : vec3( 0.88, -0.20, 0.17 );
		vec2 to = k == 0 ? vec2( -1.03, 0.0 ) : k == 1 ? vec2( -0.06, 0.20 ) : vec2( 0.42, 0.24 ), q = p - w.xy;
		float l = length( q ), gain = k == 0 ? 0.13 : k == 1 ? -0.42 : 1.0, then_ = ( w.x + 1.45 ) / 2.45 * 0.55, y = 0.0, slope = 0.0;
		window = min( window, l - w.z );
		if( l < w.z )
		{
			for( int j = 0; j < 4; ++j )
			{
				float f = 34.0 + 31.0 * float( j ), loud = note( 0.08 + 0.24 * float( j ), then_ ) + 0.45 * exp( -1.2 * float( j ) );
				y += loud * sin( f * q.x + ( 1.3 + float( j ) ) * T ) / ( 1.0 + 0.6 * float( j ) );
				slope += loud * f * cos( f * q.x + ( 1.3 + float( j ) ) * T ) / ( 1.0 + 0.6 * float( j ) );
			}
			trace = abs( q.y - 0.10 * gain * y ) / sqrt( 1.0 + 0.01 * gain * gain * slope * slope );
		}
		vec2 way_ = to - w.xy;
		float l2 = length( way_ ), s = dot( q, way_ ) / l2;
		if( s > w.z && s < l2 && fract( s * 22.0 ) < 0.55 )
			probe = min( probe, abs( dot( q, vec2( -way_.y, way_.x ) ) / l2 ) );
	}
	float drawn = smoothstep( 0.0, 0.10, 1.1 * T - 1.75 - p.x + 0.15 * p.y ), tip = drawn * ( 1.0 - drawn ) * 4.0;
	float place = clamp( ( p.x + 1.45 ) / 2.45, 0.0, 1.0 ), ago = 0.55 * place;
	float signal = max( note( 0.08, ago ), max( 0.9 * note( 0.36, ago ), 0.8 * note( 0.62, ago ) ) );
	float off = fract( place * 0.8 - 0.35 * T ) - 0.5;
	signal = max( signal, 0.30 * exp( -22.0 * off * off ) );
	float ink_ = max( line( d, 0.0065 ), max( line( e, 0.0045 ), on( joint ) ) );
	c += drawn * pen * ( 0.95 * line( d, 0.0065 ) + 0.62 * max( line( e, 0.0045 ), on( joint ) ) ) * ( 1.0 - 0.75 * signal * line( d, 0.0065 ) );
	c += drawn * hot * signal * ( 1.25 * line( d, 0.0085 ) + 0.55 * glow( d, 0.020 ) );
	c += drawn * hot * ( 0.10 + 0.40 * signal ) * on( valves ) * smoothstep( -0.16, 0.0, valves + 0.03 );   // the valves glow
	float cone = length( ( p - vec2( 1.03, 0.44 ) ) * vec2( 1.0, 0.75 ) ), out_ = max( note( 0.08, 0.55 ), note( 0.36, 0.55 ) );
	if( p.x > 1.03 )                   // and what comes out
		for( int k = 0; k < 3; ++k )
			c += drawn * hot * ( 0.15 + 0.85 * note( 0.08 + 0.26 * float( k ), 0.55 + 0.06 * float( k ) ) ) * line( cone - 0.09 - 0.075 * float( k ), 0.007 ) * smoothstep( 0.75, 0.85, ( p.x - 1.03 ) / max( cone, 1e-3 ) );
	c = mix( c, mix( c, vec3( 0.004, 0.012, 0.020 ), drawn ), on( window ) );
	c += drawn * ( pen * ( 0.75 * line( window, 0.006 ) + 0.55 * line( probe, 0.0035 ) ) + hot * ( 1.0 * line( trace, 0.006 ) + 0.45 * glow( trace, 0.014 ) ) * on( window ) );
	c += tip * hot * ink_;
	px = was;
	return c;
}

// 8: a video tape under a magnetic glass. The head runs across it on a slant and writes one track after the other; its two
// halves lean different ways, so that neither reads the other's tracks. Every track holds a moment, from its low notes to its high ones.
vec4 tape()
{
	const float WIDE = 0.185, RATE = 5.0;                                 // of a track; tracks a second
	vec2 p = P / Zoom, slant = vec2( cos( 1.13 ), sin( 1.13 ) );
	float half_ = Size.x / Size.y / Zoom, n0 = floor( ( -half_ - 0.55 ) / WIDE ), many = 2.0 * floor( ( half_ + 0.55 ) / WIDE ) + 2.0;
	float across = p.x - p.y * slant.x / slant.y, n = floor( across / WIDE ), w = fract( across / WIDE ) - 0.5;
	float along = ( p.y + 0.80 ) / 1.60;
	float head = T * RATE, now = mod( floor( head ), many ), here = mod( n - n0, many );
	float ago = ( mod( now - here + many, many ) + fract( head ) - along );
	if( ago < 0.0 )
		ago += many;
	vec3 was = texture( Past, uv ).rgb;
	vec3 c = vec3( 0.020, 0.016, 0.014 );
	float grain = 0.75 + 0.5 * hash2( floor( gl_FragCoord.xy * 0.5 ) ).x, lit = exp( -1.4 * ago );
	if( along > 0.0 && along < 1.0 )
	{
		float level = note( mix( 0.03, 0.97, along ), min( ago / RATE, 0.95 ) );
		float lean = mod( n, 2.0 ) * 2.0 - 1.0;
		float phase = p.y * 27.0 + lean * w * 1.3 + 2.6 * level;             // what is loud moves the lines: the music is in their distance
		float bars_ = smoothstep( -0.35, 0.35, sin( TAU * phase ) );
		vec3 both = mix( ink( 0.34 ), ink( 0.70 ), step( 0.0, lean ) ) * mix( 1.7, 1.0, step( 0.0, lean ) );
		c = both * ( 0.14 + 0.80 * bars_ ) * ( 0.70 + 0.30 * level ) * grain + ink( 0.93 ) * level * bars_ * 0.75;
		c *= smoothstep( 0.5, 0.44, abs( w ) );
		if( ago > 4.5 )                                                       // written longer ago than the plugin remembers: it is still on the tape
			c = was * step( ago, many - 0.02 ) * 0.9994;
		else
			c += ink( 0.95 ) * lit * exp( -9.0 * ago ) * 0.8;
	}
	else
	{
		float s = p.x + 0.12 * T;
		if( along < -0.02 )           // below it the control track: one pulse for every picture
			c = ink( 0.72 ) * step( 0.5, fract( s * 5.0 ) ) * step( abs( p.y + 0.90 ), 0.045 ) * 0.6 * grain;
		else if( along > 1.02 )       // above it the sound, written along the tape
			c = mix( ink( 0.30 ), ink( 0.85 ), smoothstep( -0.2, 0.2, sin( 90.0 * s + 7.0 * sin( 5.0 * s ) ) ) ) * step( abs( p.y - 0.90 ), 0.045 ) * ( 0.25 + 0.7 * Bass ) * grain;
	}
	// The head itself
	vec2 at = vec2( ( now + n0 + 0.5 ) * WIDE, 0.0 );
	at.y = -0.80 + 1.60 * fract( head );
	at.x += at.y * slant.x / slant.y;
	c += ink( 1.0 ) * ( on( box( rot( -0.44 ) * ( p - at ), vec2( 0.060, 0.022 ), 0.006 ) ) + 0.25 * glow( length( p - at ), 0.05 ) );
	return vec4( c, 1.0 );
}

// 9: core memory. A ring of iron keeps one bit, by the way round it is magnetised. Half a current in a row and half in a
// column are too weak alone: only where they cross does a ring turn over. The rows are pitches, and the music walks along the columns.
vec4 cores()
{
	const float RATE = 7.0;            // columns a second
	float scale = 4.5 / Zoom;
	vec2 g = P * scale, id = floor( g ), f = fract( g ) - 0.5;
	float half_ = floor( Size.x / Size.y * scale ) + 1.0, many = 2.0 * half_, column = id.x + half_;
	float time = T * RATE, now = mod( floor( time ), many ), at = fract( time );
	float pitch = clamp( ( id.y + scale + 0.5 ) / ( 2.0 * scale ), 0.03, 0.97 );
	// The memory is the alpha in the middle of each ring's cell
	vec2 middle = ( id + 0.5 ) / scale * vec2( Size.y / Size.x, 1.0 ) * 0.5 + 0.5;
	float keeps = texture( Past, middle ).a, sound = note( pitch, 0.0 );
	if( abs( middle.x - 0.5 ) > 0.5 || abs( middle.y - 0.5 ) > 0.5 )
		keeps = 0.0;
	float writes = column == now ? 1.0 : 0.0;
	if( writes > 0.5 )
		keeps = at < 0.25 ? 0.0 : max( keeps, max( sound, step( 0.86, hash2( vec2( id.y, floor( time ) ) ).x ) * ( 0.75 - 0.75 * Drive ) ) );
	float e = px * scale, bit = smoothstep( 0.25, 0.55, keeps );
	vec3 c = vec3( 0.016, 0.018, 0.024 ) + 0.010 * hash2( floor( P * 160.0 ) ).x;
	float lean = mod( id.x + id.y, 2.0 ) * 2.0 - 1.0;
	vec2 q = rot( lean * 0.785 ) * f;
	vec2 oval = q * vec2( 1.0, 2.1 );  // a ring that stands on its edge
	float l = length( oval ), ring = abs( l - 0.33 ) - 0.115, front = step( q.y, 0.0 );
	float shade_ = sqrt( max( 1.0 - dot( ( l - 0.33 ) / 0.115, ( l - 0.33 ) / 0.115 ), 0.0 ) );
	vec3 iron = vec3( 0.30, 0.29, 0.32 ) * ( 0.30 + 0.9 * shade_ ) + 0.35 * pow( max( dot( normalize( vec3( oval * sign( l - 0.33 ), 0.6 ) ), normalize( vec3( -0.4, 0.7, 0.7 ) ) ), 0.0 ), 8.0 );
	iron = mix( iron, ink( 0.52 + 0.42 * pitch ) * ( 0.35 + 0.95 * shade_ ) + 0.12, bit );
	float body = smoothstep( e, -e, ring );
	c += ink( 0.55 + 0.4 * pitch ) * bit * 0.45 * exp( -4.0 * length( f ) );
	c = mix( c, iron * 0.75, body * ( 1.0 - front ) );                   // the far side, the wires through the middle, the near side
	float copper = 0.020 + 0.5 * e;
	float rowOn = smoothstep( 0.25, 0.6, sound ), columnOn = writes;
	vec3 metal = vec3( 0.75, 0.40, 0.22 );
	for( int k = 0; k < 3; ++k )
	{
		float d = k == 0 ? f.x + 0.0 : k == 1 ? f.y : dot( f, vec2( 0.7071, -0.7071 * lean ) ) + 0.055, live = k == 0 ? columnOn : k == 1 ? rowOn : 0.0;
		float thick = k == 2 ? 0.011 : 0.022, round_ = sqrt( max( 1.0 - d * d / ( thick * thick ), 0.0 ) );
		vec3 wire = ( k == 2 ? vec3( 0.55, 0.16, 0.14 ) : metal ) * ( 0.30 + 0.9 * round_ ) + ink( 0.97 ) * live * ( 0.35 + 0.65 * round_ );
		c *= 1.0 - 0.45 * smoothstep( thick + 0.05, thick, abs( d + 0.015 ) );
		c = mix( c, wire, smoothstep( thick + e, thick - e, abs( d ) ) );
		c += ink( 0.85 ) * live * 0.10 * glow( d, 0.05 );
	}
	c = mix( c, iron, body * front );
	return vec4( c, keeps );
}

// 10: the signal goes round the world by satellite, at its real speed: up and down again takes a quarter of a second.
vec3 place( float east, float north ) { return vec3( sin( east ) * cos( north ), sin( north ), cos( east ) * cos( north ) ); }
const vec2 STOP[ 7 ] = vec2[]( vec2( -1.291, 0.711 ), vec2( -0.61, 0.0 ), vec2( 0.041, 0.853 ), vec2( 1.13, 0.0 ), vec2( 2.216, 0.656 ), vec2( 3.14, 0.0 ), vec2( -2.063, 0.594 ) );
float craft( vec2 p, float size_, float turn )
{
	p = rot( turn ) * p / size_;
	return min( box( p, vec2( 0.30, 0.42 ), 0.08 ), min( max( box( vec2( abs( p.x ) - 1.0, p.y ), vec2( 0.55, 0.30 ), 0.02 ), 0.02 - abs( fract( p.x * 4.0 ) - 0.5 ) ), box( p, vec2( 1.2, 0.04 ), 0.0 ) ) ) * size_;
}
vec3 satellites()
{
	const float EARTH = 0.64, HIGH = 2.05;                               // the ring where they stand still over one place (drawn at a third of its height)
	vec2 p = P / Zoom / EARTH;
	float spin = TAU * T / 80.0 + 0.4, tip = 0.36 + 0.10 * sin( 0.05 * T ), s = sin( tip ), k = cos( tip ), l = length( p ), e = px / Zoom / EARTH;
	vec3 c = vec3( 0.0 );
	vec3 sun = normalize( vec3( -0.75, 0.35, 0.55 ) );
	if( l < 1.0 )
	{
		vec3 n = vec3( p, sqrt( 1.0 - l * l ) );
		vec3 g = vec3( n.x, n.y * k + n.z * s, n.z * k - n.y * s );       // on the globe
		float north = asin( clamp( g.y, -1.0, 1.0 ) ), east = atan( g.x, g.z ) - spin;
		// The land is laid out in dots of red, green and blue, as on a picture tube
		const float ROW = 0.040;
		float row = floor( north / ROW ), many = max( floor( TAU * cos( ( row + 0.5 ) * ROW ) / ROW ), 1.0 ), turn = east / TAU * many + 0.5 * mod( row, 2.0 ), dot_ = floor( turn );
		vec2 off = vec2( ( fract( turn ) - 0.5 ) * cos( north ) * TAU / many, ( fract( north / ROW ) - 0.5 ) * ROW );
		float at = ( dot_ + 0.5 - 0.5 * mod( row, 2.0 ) ) / many;
		float land = smoothstep( 0.4, 0.6, textureLod( Land, vec2( at + 0.5, ( row + 0.5 ) * ROW / TAU * 2.0 + 0.5 ), 0.0 ).r );
		float day = smoothstep( -0.15, 0.35, dot( n, sun ) ), far_ = 9.0;
		float lit = 0.0;
		for( int i = 0; i < 7; i += 2 )                                   // a town hears it, and it runs on over the country
		{
			float away = acos( clamp( dot( g, place( STOP[ i ].x + spin, STOP[ i ].y ) ), -1.0, 1.0 ) );
			lit = max( lit, note( 0.10 + 0.55 * clamp( away, 0.0, 1.0 ), 0.112 * float( i ) + 0.35 * away ) * exp( -2.2 * away ) );
			far_ = min( far_, away );
		}
		vec3 three = mix( vec3( 1.0 ), 3.0 * vec3( equal( ivec3( int( mod( dot_ + row, 3.0 ) ) ), ivec3( 0, 1, 2 ) ) ), 0.42 );
		float pearl = smoothstep( 0.44 * ROW + e, 0.44 * ROW - e, length( off ) );
		c = ink( 0.18 ) * ( 0.25 + 0.5 * day ) * n.z;
		c += pearl * land * three * ( ink( 0.62 ) * ( 0.10 + 0.75 * day ) + 1.5 * ink( 0.92 ) * lit );
		c += ink( 0.9 ) * 0.5 * lit * exp( -6.0 * far_ );
		c += ink( 0.42 ) * pow( 1.0 - n.z, 3.0 ) * 0.9;
	}
	else
		c = ink( 0.40 ) * 0.45 * exp( -9.0 * ( l - 1.0 ) ) * ( 0.4 + 0.6 * smoothstep( -1.0, 1.0, dot( p, sun.xy ) ) );
	// The ring over the equator
	vec2 flat_ = vec2( p.x, -p.y / s );
	if( flat_ == vec2( 0.0 ) )                                           // the middle pixel of an odd size: atan and a division need a way to look
		flat_.y = 1e-5;
	float behind = step( flat_.y, 0.0 ) * step( l, 1.0 ), around = abs( length( flat_ ) - HIGH ) / length( vec2( flat_.x, flat_.y / s ) / max( length( flat_ ), 1e-3 ) );
	c += ink( 0.45 ) * 0.45 * smoothstep( 0.006 + e, 0.006 - e, around ) * ( 1.0 - behind ) * step( 0.35, fract( atan( flat_.x, flat_.y ) * 24.0 / TAU - 24.0 * spin / TAU ) );
	// Low ones hurry round in an hour and a half
	for( int i = 0; i < 15; ++i )
	{
		float a = TAU * ( T / 5.0 + float( i ) * 0.2 ), lean = 0.9, node = TAU * float( i ) / 15.0;
		vec3 o = 1.13 * vec3( cos( a ) * cos( node ) - sin( a ) * cos( lean ) * sin( node ), sin( a ) * sin( lean ), cos( a ) * sin( node ) + sin( a ) * cos( lean ) * cos( node ) );
		o = vec3( o.x, o.y * k - o.z * s, o.y * s + o.z * k );
		if( o.z > 0.0 || length( o.xy ) > 1.0 )
			c += ( 0.3 + note( ( float( i ) + 1.0 ) / 17.0, 0.0 ) ) * ink( 0.95 ) * ( smoothstep( 0.014 + e, 0.014 - e, length( p - o.xy ) ) + 0.20 * glow( length( p - o.xy ), 0.035 ) );
	}
	// From town to satellite to town, once round the world. What is heard here now is heard there a moment later.
	vec3 stop[ 7 ];
	for( int i = 0; i < 7; ++i )
	{
		vec3 o = place( STOP[ i ].x + spin, STOP[ i ].y ) * ( ( i & 1 ) == 1 ? HIGH : 1.0 );
		stop[ i ] = vec3( o.x, o.y * k - o.z * s, o.y * s + o.z * k );
	}
	for( int i = 0; i < 6; ++i )
	{
		vec3 a = stop[ i ], b = stop[ i + 1 ];
		vec2 way = b.xy - a.xy;
		float len = max( length( way ), 1e-3 ), f = clamp( dot( p - a.xy, way ) / ( len * len ), 0.0, 1.0 ), z = mix( a.z, b.z, f );
		float side = dot( p - a.xy, vec2( -way.y, way.x ) / len ), past_ = length( p - mix( a.xy, b.xy, f ) );
		if( ( z < 0.0 && l < 1.0 ) || past_ > 0.2 )
			continue;
		float ends = smoothstep( 0.0, 0.03, f ) * smoothstep( 1.0, 0.97, f );
		for( int j = 0; j < 4; ++j )
		{
			float loud = note( 0.08 + 0.26 * float( j ), 0.112 * ( float( i ) + f ) ), d = side - ( float( j ) - 1.5 ) * 0.030 * sin( 3.14159 * f );
			c += ends * ink( 0.50 + 0.15 * float( j ) ) * ( ( 0.22 + 1.5 * loud ) * smoothstep( 0.0060 + e, 0.0060 - e, abs( d ) ) + 0.8 * loud * glow( d, 0.014 ) );
		}
	}
	for( int i = 0; i < 7; ++i )
	{
		vec3 o = stop[ i ];
		if( o.z < 0.0 && length( o.xy ) < 1.02 )
			continue;
		float heard = note( 0.10, 0.112 * float( i ) ), d = ( i & 1 ) == 1 ? craft( p - o.xy, 0.085, 0.3 * sin( spin + float( i ) ) ) : length( p - o.xy ) - 0.016;
		c = mix( c, ink( 0.80 ) + 0.5 * heard, smoothstep( e, -e, d ) );
		c += ink( 0.95 ) * heard * 0.5 * glow( max( d, 0.0 ), 0.03 );
	}
	return c;
}

// 11: a scan processor. A face drawn with some seventy lines, as a camera sees it; its brightness also lifts the beam, and the music bends it.
float face( vec2 q, float who )
{
	vec2 u = vec2( q.x / 1.5 + 0.5, ( clamp( q.y * 0.5 + 0.5, 0.004, 0.996 ) + who ) / 3.0 );
	return textureLod( Heads, u, 0.0 ).r * 1.25 * smoothstep( 0.74, 0.70, abs( q.x ) );
}
float Said;                            // how far the mouth is open
vec3 Faces;                            // from, to, how much
float head( vec2 q )
{
	float jaw = Said * smoothstep( -0.20, -0.26, q.y ) * smoothstep( -0.95, -0.55, q.y ) * smoothstep( 0.60, 0.30, abs( q.x ) );
	float a = face( q + vec2( 0.0, Faces.x > 0.5 ? jaw : 0.0 ), Faces.x );
	return Faces.z > 0.0 ? mix( a, face( q + vec2( 0.0, Faces.y > 0.5 ? jaw : 0.0 ), Faces.y ), Faces.z ) : a;
}
vec3 speaker()
{
	float turn = T / 9.0;
	Faces = Who < 0.0 ? vec3( mod( floor( turn ), 3.0 ), mod( floor( turn ) + 1.0, 3.0 ), smoothstep( 0.86, 1.0, fract( turn ) ) ) : vec3( Who, Who, 0.0 );
	Said = 0.13 * max( note( 0.42, 0.0 ), 0.8 * Mids );
	float a = 0.42 * sin( 0.37 * T ), sa = sin( a ), ca = cos( a );
	const float LINES = 74.0, LIFT = 0.17;
	vec2 p = P / Zoom / 0.96;
	float e = px / Zoom / 0.96, gap = 2.0 / LINES, k = floor( ( p.y + 0.03 ) / gap );
	vec3 c = vec3( 0.0 );
	for( int i = 0; i < 11; ++i, k -= 1.0 )
	{
		float y = ( k + 0.5 ) * gap, h = 0.0, x = p.x;
		if( abs( y ) > 1.0 )
			continue;
		for( int j = 0; j < 3; ++j )                                      // where the turned head meets this column
			x = ( p.x - ( h - 0.45 ) * sa ) / ca, h = head( vec2( x, y ) );
		float hx = head( vec2( x + 0.014, y ) ), hy = head( vec2( x, y + 0.014 ) );
		vec3 n = normalize( vec3( h - hx, h - hy, 0.014 ) );
		float there = smoothstep( 0.02, 0.10, h ), light = there * ( 0.10 + 0.95 * max( dot( n, normalize( vec3( -0.55 - sa, 0.50, 0.62 ) ) ), 0.0 ) + 0.25 * dot( 1.0 - n.z, 1.0 - n.z ) );
		float far_ = 0.35 * abs( p.x ), pitch = 0.05 + 0.90 * ( y * 0.5 + 0.5 );      // a soft edge where a note begins
		float pull = ( note( pitch, far_ ) + note( pitch, far_ + 0.04 ) + note( pitch, far_ + 0.08 ) + note( pitch, far_ + 0.12 ) ) * 0.25 * exp( -0.9 * abs( p.x ) );
		float up = LIFT * h + 0.055 * pull * sin( 26.0 * p.x + 5.0 * T + k ) * ( 1.0 - 0.75 * there );
		float steep = ( hx - h ) / 0.014 * LIFT, d = abs( p.y - y - up ) / sqrt( 1.0 + steep * steep );
		float wide = 0.0022 + 0.0075 * light;
		c += ink( 0.30 + 0.62 * clamp( light + 0.5 * pull * ( 1.0 - there ), 0.0, 1.0 ) ) * ( 0.16 + 0.92 * light + 0.9 * pull * ( 1.0 - there ) ) * ( smoothstep( wide + e, wide - e, d ) + 0.16 * glow( d, 0.009 ) );
	}
	return c;
}

// 12: a camera lens looks at you. Every surface of its glass is a mirror too: a hollow one turns the lamps upside down, a round one does not.
vec3 lens()
{
	vec2 p = P / Zoom;
	float l = length( p ), a = atan( p.y, p.x ), e = px / Zoom;
	float open = 0.17 + 0.05 * sin( 0.21 * T ) + 0.30 * Bass;            // the hole between the blades: the bass opens it
	vec3 c = vec3( 0.012, 0.012, 0.015 );
	const float BLADES = 9.0;
	// Nine blades lie on each other in a ring
	float side = -1.0, edge = 0.0, twist = 1.3 * open + 0.2;
	for( float i = 0.0; i < BLADES; ++i )
	{
		vec2 n = vec2( cos( TAU * i / BLADES + twist ), sin( TAU * i / BLADES + twist ) ), m = vec2( cos( TAU * ( i - 1.0 ) / BLADES + twist ), sin( TAU * ( i - 1.0 ) / BLADES + twist ) );
		float here = dot( p, n ) - open, before = dot( p, m ) - open;
		if( here > 0.0 && before <= 0.0 )
			side = i, edge = min( here, -before );
	}
	float hole = side < 0.0 ? 1.0 : 0.0;
	if( side >= 0.0 && l < 0.72 )
	{
		float round_ = 0.5 + 0.5 * cos( TAU * side / BLADES + twist - 2.1 );
		c = vec3( 0.13, 0.13, 0.15 ) * ( 0.35 + 1.3 * round_ ) * ( 0.75 + 0.25 * hash2( vec2( floor( l * 260.0 ), side ) ).x ) + 0.75 * exp( -90.0 * edge ) * vec3( 0.5, 0.52, 0.6 ) * round_;
		c *= smoothstep( 0.72, 0.52, l );
	}
	else if( l < 0.72 )
	{
		vec2 q = -p / 0.34 * vec2( 0.75, 1.0 ) * 0.5 + 0.5;               // behind it the picture, small and upside down
		if( q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0 )
			c += 0.75 * card( q ) * ( 0.7 + 0.3 * cos( q.y * 200.0 ) ) * smoothstep( open, open * 0.6, l );
	}
	// Seven surfaces, how strongly each is curved, and the colour of its coating
	const float CURVE[ 7 ] = float[]( 1.45, -1.05, 0.80, -0.52, 0.42, -0.85, 1.10 );
	if( l < 0.74 )
		for( int i = 0; i < 5; ++i )
		{
			float w = T * ( 0.21 + 0.05 * float( i ) ) + 1.26 * float( i ), loud = 0.42 + 1.1 * note( 0.08 + 0.21 * float( i ), 0.0 );
			vec2 lamp_ = vec2( 0.62 * cos( w ), 0.50 * sin( 1.3 * w ) );
			for( int s = 0; s < 7; ++s )
			{
				vec2 q = p - lamp_ * CURVE[ s ] * 0.92;
				float size_ = 0.115 * abs( CURVE[ s ] );
				float d = box( q, vec2( 1.33, 1.0 ) * size_, 0.35 * size_ ), deep = s < 3 ? 1.0 : hole;   // the last four lie behind the blades
				vec3 coat = 0.5 + 0.5 * cos( TAU * ( vec3( 0.0, 0.33, 0.67 ) + 0.17 * float( s ) + 0.08 ) );
				float lines_ = 0.72 + 0.28 * cos( TAU * q.y / size_ * 5.0 );
				c += deep * loud * ( s == 0 ? 0.62 : 0.42 ) * mix( coat, ink( 0.5 + 0.1 * float( i ) ), s == 0 ? 0.65 : 0.25 ) * ( smoothstep( 0.012 + e, -0.012 - e, d ) * lines_ + 0.16 * glow( max( d, 0.0 ), 0.06 ) );
			}
			// Light bends round the blades: nine of them make a star with eighteen points, longer when the hole is small
			vec2 q = p - lamp_ * CURVE[ 0 ] * 0.92;
			float far_ = length( q ), ray = pow( abs( cos( BLADES * ( atan( q.y, q.x ) - twist ) ) ), 60.0 );
			c += ink( 0.9 ) * ( loud - 0.36 ) * ray * exp( -far_ * ( 5.0 + 14.0 * open ) ) * 0.8;
		}
	c += ink( 0.38 ) * 0.35 * pow( l / 0.74, 7.0 ) * step( l, 0.74 );
	// The ring round it: a thread, a grip, a scale that turns
	if( l > 0.74 )
	{
		float grip = 0.0, turned = a + 0.25 * Travel;
		vec2 to = vec2( cos( a - 2.1 ), 0.0 );
		float metal = 0.22 + 0.55 * pow( 0.5 + 0.5 * cos( 2.0 * ( a - 2.1 ) ), 3.0 ) + 0.25 * pow( 0.5 + 0.5 * cos( 5.0 * a + 1.0 ), 8.0 );
		if( l < 0.86 )      c = vec3( 0.7, 0.72, 0.78 ) * metal * ( 0.35 + 0.65 * smoothstep( -0.4, 0.4, cos( l * TAU / 0.0125 ) ) );
		else if( l < 1.02 )
		{
			float n = turned * 60.0 / TAU, tick = abs( fract( n ) - 0.5 ) * TAU * l / 60.0, big = step( mod( floor( n ), 5.0 ), 0.5 );
			c = vec3( 0.020 ) + 0.10 * metal;
			c += ink( 0.75 + 0.2 * big ) * smoothstep( 0.0035 + 0.0035 * big + e, 0.0035 + 0.0035 * big - e, tick ) * step( 0.985 - 0.045 * big, l ) * step( l, 1.01 );
			float at = floor( turned * 12.0 / TAU );
			vec2 r = vec2( ( fract( turned * 12.0 / TAU ) - 0.5 ) * TAU * l / 12.0, l - 0.915 );
			c += ink( 0.62 ) * smoothstep( e, -e, abs( length( r ) - 0.018 ) - 0.005 ) * ( 0.35 + note( ( mod( at, 12.0 ) + 0.5 ) / 12.0, 0.0 ) );
		}
		else
		{
			grip = smoothstep( -0.25, 0.25, cos( 72.0 * turned ) );
			c = vec3( 0.7, 0.72, 0.78 ) * metal * ( 0.18 + 0.55 * grip ) * smoothstep( 2.4, 1.0, l );
		}
		c *= smoothstep( 0.0, 0.02, abs( l - 0.86 ) ) * smoothstep( 0.0, 0.02, abs( l - 1.02 ) );
	}
	return c;
}

// 13: a computer lays its picture over a camera's. It has to draw every line in step with the other; when a beat knocks
// it out of step its lines slide, until its clock has caught up again. Colours in steps of 16, as such machines had them.
vec3 dye( float x ) { return 0.55 + 0.45 * cos( TAU * ( x + vec3( 0.0, 0.33, 0.67 ) ) ); }
vec3 genlock()
{
	float off = Wear * 2.0 * exp( -2.6 * SinceHit ) * cos( 8.0 * SinceHit );                // how far it is out of step
	float lost = smoothstep( 0.25, 0.7, abs( off ) );
	Who = mod( floor( T / 14.0 ), 2.0 ) + 1.0;
	vec3 c = speaker() * 0.95;
	const float ROWS = 216.0;
	float wide = ROWS * Size.x / Size.y, row = floor( ( 1.0 - Q.y ) * ROWS );
	float y = mod( row + floor( off * 22.0 ), ROWS ), x = floor( Q.x * wide + off * 46.0 * ( row / ROWS - 0.3 ) + 3.0 * off * sin( row * 0.7 ) );
	c = mix( c, c * 0.60 + vec3( 0.0, 0.05, 0.20 ), lost );
	float bars_ = 0.0;
	vec3 g = vec3( 0.0 );
	// One coprocessor changes a colour at the start of every line
	for( int i = 0; i < 5; ++i )
	{
		float f = float( i ), loud = note( 0.06 + 0.2 * f, 0.0 ), d = abs( y - ROWS * ( 0.5 + 0.44 * sin( 0.55 * T + 0.55 * f ) ) ) / ( 4.0 + 4.0 * loud );
		if( d < 1.0 )
			g = mix( dye( 0.2 * f + 0.03 * T ), vec3( 1.0 ), 0.45 * ( 1.0 - d ) ) * ( 1.0 - 0.90 * d ) * ( 0.75 + 0.3 * loud ), bars_ = 1.0;
	}
	// Another copies little pictures to their next place
	for( int i = 11; i >= 0; --i )
	{
		float f = float( i ), loud = note( ( f + 1.0 ) / 13.0, 0.0 ), w = 0.55 * T - 0.21 * f;
		vec2 at = floor( vec2( wide * ( 0.5 + 0.44 * sin( w ) ), ROWS * ( 0.5 + 0.36 * sin( 1.7 * w + 0.6 ) ) - 14.0 * loud ) - 16.0 ), q = floor( ( vec2( x, y ) - at ) / 2.0 );
		if( q.x < 0.0 || q.y < 0.0 || q.x > 15.0 || q.y > 15.0 )
			continue;
		float dot_ = floor( texelFetch( Icons, ivec2( int( q.x ), i * 16 + int( q.y ) ), 0 ).r * 3.0 + 0.5 );
		if( dot_ > 0.5 )
			g = dot_ < 1.5 ? vec3( 0.0 ) : dot_ < 2.5 ? dye( f / 12.0 ) * ( 0.85 + 0.5 * loud ) : vec3( 1.0, 0.97, 0.90 ), bars_ = 1.0;
	}
	g = floor( clamp( g, 0.0, 1.0 ) * 15.0 + 0.5 ) / 15.0 * ( 0.80 + 0.20 * cos( TAU * ( ( 1.0 - Q.y ) * ROWS - 0.5 ) ) );
	return mix( c, g, bars_ );
}

// 14: twelve programmes at once, four by three. The sets of a sculpture each show one of them.
vec3 snow()
{
	vec2 q = floor( gl_FragCoord.xy / 2.0 );
	float n = hash2( q + floor( T * 24.0 ) * vec2( 37.0, 17.0 ) ).x, roll = exp( -18.0 * abs( fract( Q.y + 0.35 * T ) - 0.5 ) );
	return vec3( 0.42 * n * ( 0.6 + 0.8 * Highs ) + 0.12 * roll ) * mix( vec3( 1.0 ), ink( 0.75 ), 0.3 );
}
vec3 one( int which )
{
	return which == 0 ? magnet() : which == 1 ? wall() : which == 2 ? groove() : which == 3 ? camera() : which == 4 ? composite() : which == 6 ? bay() : which == 7 ? schematic()
		 : which == 10 ? satellites() : which == 11 ? speaker() : which == 12 ? lens() : which == 13 ? genlock() : which == 5 ? ink( 0.8 ) * beam() : snow();
}
const int PROGRAMME[ 12 ] = int[]( 11, 10, 0, 12, 4, 11, 5, 13, 2, 15, 11, 6 );
vec3 channels()
{
	vec2 q = uv * vec2( 4.0, 3.0 ), cell = min( floor( q ), vec2( 3.0, 2.0 ) );
	int n = int( cell.x + 4.0 * cell.y );
	Q = q - cell;
	P = ( Q * 2.0 - 1.0 ) * vec2( Size.x / Size.y * 0.75, 1.0 );
	px *= 3.0;
	Who = n == 0 ? 0.0 : n == 5 ? 1.0 : 2.0;
	vec3 c = one( PROGRAMME[ n ] );
	if( n != 4 )                                                          // every station has colours of its own
		c = n % 3 == 1 ? c.bgr : n % 3 == 2 ? mix( c.gbr, c.rgb, 0.25 ) : c;
	return c * ( 0.93 + 0.07 * cos( TAU * 120.0 * Q.y ) );
}

void main()
{
	Q = uv;
	P = ( uv * 2.0 - 1.0 ) * vec2( Size.x / Size.y, 1.0 );
	px = 1.5 / Size.y;
	if( Picture == 5 )                 // two glows of one phosphor: red keeps the blue flash, green the yellow that stays
	{
		float now = beam();
		vec2 was = texture( Past, uv ).rg;
		fragColor = vec4( max( was.r * Keep, now ), max( ( was.g - 0.0004 ) * KeepLong, 0.75 * now ), 0.0, 1.0 );
		return;
	}
	if( Picture == 8 || Picture == 9 )
	{
		fragColor = clamp( Picture == 8 ? tape() : cores(), 0.0, 1.0 );
		return;
	}
	vec3 c = clamp( Picture == 14 ? channels() : one( Picture ), 0.0, 1.0 );
	if( Picture < 2 || Picture == 6 || Picture == 7 || Picture == 10 || Picture == 11 )
		c = max( c, texture( Past, uv ).rgb * Keep - 0.004 );            // light leaves slowly
	fragColor = vec4( c, 1.0 );
}
