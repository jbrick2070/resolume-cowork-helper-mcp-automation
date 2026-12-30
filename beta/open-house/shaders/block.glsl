// name: Block
// params: Place=0.0 Tone=0.0 Life=0.55 Sway=0.5 Cue=0.0 Speed=0.3
// memory: off
// An apartment block at night. Place picks one of eight buildings, Tone one of five evenings. From 60 seconds before the new
// year every Place becomes the same two blocks of thirty windows: exactly as many lights as seconds, one shutter per second.
// At zero the last light goes out; a second later all sixty swing open. It needs no hand on it. Idea: Astra.
// Drive moves the people and the awnings. It never touches the brightness or the count.
uniform float Place, Tone, Life, Sway;
out vec4 fragColor;

struct Look { vec3 sky, wall, lamp, cool; };

Look look( float tone )
{
	const Look k[ 5 ] = Look[ 5 ](
		Look( vec3( 0.020, 0.045, 0.130 ), vec3( 0.050, 0.110, 0.300 ), vec3( 1.00, 0.78, 0.42 ), vec3( 0.40, 0.75, 1.00 ) ),      // cobalt
		Look( vec3( 0.120, 0.025, 0.070 ), vec3( 0.330, 0.085, 0.120 ), vec3( 1.00, 0.62, 0.38 ), vec3( 1.00, 0.86, 0.62 ) ),      // coral
		Look( vec3( 0.018, 0.030, 0.090 ), vec3( 0.045, 0.070, 0.180 ), vec3( 1.00, 0.70, 0.26 ), vec3( 1.00, 0.80, 0.45 ) ),      // honey
		Look( vec3( 0.110, 0.070, 0.020 ), vec3( 0.300, 0.190, 0.060 ), vec3( 1.00, 0.88, 0.55 ), vec3( 1.00, 0.72, 0.30 ) ),      // gold
		Look( vec3( 0.030, 0.090, 0.120 ), vec3( 0.150, 0.090, 0.330 ), vec3( 0.55, 1.00, 0.84 ), vec3( 0.80, 0.62, 1.00 ) ) );    // mint
	return k[ int( clamp( tone, 0.0, 1.0 ) * 4.0 + 0.5 ) ];
}

float box( vec2 p, vec2 b ) { return max( abs( p.x ) - b.x, abs( p.y ) - b.y ); }
float px;                                                             // one pixel, set in main
float fill( float d ) { return smoothstep( px, -px, d ); }

// One window: q runs -1..1 across the pane, `open` its shutters, h its own random pair.
vec3 window( vec2 q, float ratio, float open, vec2 h, Look k, float arch )
{
	float soft = 0.03;
	vec3 lamp = mix( k.lamp, k.cool, step( 0.78, h.y ) );
	vec2 lit = q - vec2( h.x - 0.5, 0.75 );
	vec3 room = lamp * ( 0.62 + 0.42 * exp( -1.6 * dot( lit, lit ) ) );                     // a ceiling lamp somewhere
	room *= 1.0 - 0.25 * smoothstep( -0.35, -0.4, q.y );                                    // the floor
	// Somebody is home: a head and shoulders, dancing when there is music.
	float beat = Drive * Sway, side = ( h.y - 0.5 ) * 1.1;
	vec2 m = q - vec2( side + 0.25 * beat * sin( T * 3.0 + h.x * TAU ), -0.45 + 0.18 * beat * abs( sin( T * 2.0 + h.y * TAU ) ) );
	m.x *= ratio;
	float man = min( length( m - vec2( 0, 0.34 ) ) - 0.17, max( length( m * vec2( 1.0, 0.62 ) + vec2( 0, 0.34 ) ) - 0.36, -m.y - 1.0 ) );
	room *= 1.0 - 0.82 * smoothstep( soft, -soft, man ) * step( 0.45, h.x );
	room *= 1.0 - 0.7 * smoothstep( 0.05, 0.02, min( abs( q.x ), abs( q.y - 0.25 ) + 0.01 ) );   // the bars
	float leaf = abs( q.x ) - open;                                                        // shutters slide in from both sides
	float slat = 0.65 + 0.35 * smoothstep( 0.2, 0.5, abs( fract( q.y * 6.0 ) - 0.5 ) );
	vec3 shut = k.wall * 1.55 * slat + lamp * 0.05 * smoothstep( 0.03, 0.0, abs( q.x ) );   // light through the gap
	return mix( room, shut, smoothstep( -soft, soft, leaf ) );
}

// A wall of windows. `cell` is one window with its surround.
vec3 wall( vec2 p, vec2 cell, vec2 pane, float arch, float seed, Look k )
{
	vec2 id = floor( p / cell ), f = ( p / cell - id - 0.5 ) * 2.0;
	vec2 h = hash2( id + seed * 37.0 ), h2 = hash2( id * 3.0 + seed * 11.0 + 5.0 );
	float brick = 0.93 + 0.07 * step( 0.12, abs( fract( p.y / cell.y * 9.0 ) - 0.5 ) );
	vec3 c = k.wall * brick * ( 0.8 + 0.3 * h2.x );
	vec2 q = f / pane;
	// People switch lights on and off, each window in its own time.
	float when = T * 0.05 * ( 0.4 + h2.y ) + h2.x * 9.0, on = hash2( id + floor( when ) * 7.0 + seed ).x < Life ? 1.0 : 0.0;
	float was = hash2( id + ( floor( when ) - 1.0 ) * 7.0 + seed ).x < Life ? 1.0 : 0.0;
	on = mix( was, on, smoothstep( 0.0, 0.08, fract( when ) ) );
	float d = box( q, vec2( 1.0 ) );
	if( arch > 0.5 )
		d = q.y > 0.4 ? length( vec2( q.x, ( q.y - 0.4 ) / 0.6 ) ) - 1.0 : d;
	float ratio = cell.x * pane.x / ( cell.y * pane.y ), soft = 2.0 * px / ( cell.y * pane.y );
	c = mix( c, k.wall * 1.9, smoothstep( 0.16 + soft, 0.16, d ) );                         // the frame
	c = mix( c, window( q, ratio, on, h, k, arch ), smoothstep( soft, 0.0, d ) );
	// Light spills onto the wall below and beside a lit window.
	c += k.lamp * 0.10 * on * exp( -3.0 * max( d, 0.0 ) );
	return c;
}

vec3 awning( vec3 c, vec2 p, float cell, float y, Look k )
{
	float x = p.x / cell, wave = 0.012 * sin( x * 9.0 + T * 2.0 ) * ( 0.4 + 2.0 * Drive * Sway );
	float d = max( p.y - y, y - 0.10 - 0.035 * abs( sin( x * 7.0 * TAU * 0.5 ) ) + wave - p.y );
	vec3 cloth = mix( k.lamp * 0.85, k.wall * 1.4, step( 0.5, fract( x * 3.5 ) ) ) * ( 0.75 + 2.5 * ( y - p.y ) );
	return mix( c, cloth, fill( d ) * step( 0.08, abs( fract( x ) - 0.5 ) * -1.0 + 0.5 ) );
}

vec3 sky( vec2 p, Look k )
{
	vec3 c = k.sky * ( 1.35 - 0.9 * p.y );
	vec2 id = floor( p * 26.0 ), h = hash2( id );
	float star = smoothstep( 0.12, 0.0, length( fract( p * 26.0 ) - 0.2 - 0.6 * h ) ) * step( 0.93, h.x );
	return c + star * ( 0.35 + 0.25 * sin( T * ( 0.6 + h.y ) + h.y * TAU ) ) * mix( k.cool, vec3( 1 ), 0.5 );
}

vec3 place( vec2 p, int n, Look k )
{
	if( n == 0 )                                                      // shops: big windows, awnings, flats above
	{
		vec3 c = p.y > 0.12 ? wall( p, vec2( 0.23, 0.27 ), vec2( 0.5, 0.62 ), 0.0, 1.0, k ) : wall( p + vec2( 0, 0.5 ), vec2( 0.59, 0.62 ), vec2( 0.86, 0.72 ), 0.0, 2.0, k );
		return awning( c, p, 0.59, 0.12, k );
	}
	if( n == 1 )                                                      // two tall flats
		return wall( p + vec2( 0.225, 0 ), vec2( 0.45, 0.5 ), vec2( 0.72, 0.78 ), 0.0, 3.0, k );
	if( n == 2 )                                                      // a terrace under gables
	{
		float x = abs( fract( p.x / 0.444 ) - 0.5 ) * 0.444, roof = 0.36 - x * 0.75 - p.y;
		return roof < 0.0 ? sky( p, k ) : mix( k.wall * 0.55, wall( p, vec2( 0.222, 0.25 ), vec2( 0.55, 0.66 ), 0.0, 4.0, k ), fill( p.y - 0.25 ) );
	}
	if( n == 3 )                                                      // a courtyard, looking straight up
	{
		vec2 a = abs( p );
		bool sideways = a.x > a.y * 1.35;
		float far = max( sideways ? a.x : a.y * 1.35, 1e-4 ), along = ( sideways ? p.y * 1.35 : p.x ) / far;
		if( far < 0.17 )
			return sky( p, k ) * 1.6;
		vec3 c = wall( vec2( along * 0.6, 0.55 / far ), vec2( 0.2, 0.36 ), vec2( 0.6, 0.62 ), 0.0, sideways ? sign( p.x ) + 8.0 : sign( p.y ) + 12.0, k );
		return c * smoothstep( 0.1, 0.5, far );
	}
	if( n == 4 )                                                      // towers from the pavement
	{
		float tall = 1.0 + 0.55 * ( p.y + 0.5 );
		vec2 q = vec2( p.x * tall, ( p.y + 0.5 ) * tall );
		float x = mod( q.x + 0.31, 0.62 ) - 0.31;
		return abs( x ) > 0.235 ? sky( p, k ) : wall( vec2( x + 0.235, q.y ), vec2( 0.094, 0.11 ), vec2( 0.62, 0.6 ), 0.0, floor( ( q.x + 0.31 ) / 0.62 ) + 20.0, k );
	}
	if( n == 5 )                                                      // the hotel: a wall of small windows
		return wall( p, vec2( 0.127, 0.125 ), vec2( 0.62, 0.66 ), 0.0, 5.0, k );
	if( n == 6 )                                                      // the station: three tall arches
		return wall( p + vec2( 0.29, 0.5 ), vec2( 0.58, 1.04 ), vec2( 0.8, 0.84 ), 1.0, 6.0, k );
	vec3 c = sky( p, k );                                             // the skyline, three rows deep
	for( int i = 0; i < 3; ++i )
	{
		float z = float( i ), size = 0.16 + 0.07 * z, x = p.x + T * 0.012 * ( 1.0 + z ) + z * 3.7, id = floor( x / size );
		float h = 0.30 - 0.21 * z + 0.24 * ( hash2( vec2( id, z ) ).x - 0.5 );
		Look near = k;
		near.wall *= 0.45 + 0.35 * z;
		if( p.y < h )
			c = wall( vec2( x - id * size, p.y ), vec2( size / 4.0, size / 3.6 ), vec2( 0.55, 0.55 ), 0.0, id + z * 50.0, near );
	}
	return c;
}

// Paper strips, flat and turning. `age` moves them, so they never jump.
vec4 paper( vec2 p, float age, float size, float seed, Look k )
{
	vec4 o = vec4( 0 );
	for( int i = 0; i < 3; ++i )
	{
		vec2 q = p / size + vec2( 0.25 * sin( age * 0.7 + float( i ) * 2.0 ), age * ( 0.8 + 0.3 * float( i ) ) ) + seed + float( i ) * 7.3;
		vec2 id = floor( q ), h = hash2( id + seed ), h2 = hash2( id * 5.0 + 3.0 );
		vec2 f = q - id - 0.25 - 0.5 * h;
		float turn = age * ( 1.5 + 2.0 * h2.x ) + h.x * TAU;
		f = rot( h2.y * TAU + 0.4 * sin( turn * 0.5 ) ) * f;
		f.y += 0.10 * ( 0.3 + Drive ) * sin( f.x * 9.0 + turn );                             // the bass curls it
		float d = box( f, vec2( 0.17, 0.045 * abs( cos( turn ) ) + 0.004 ) );
		vec3 c = mix( k.lamp, mix( k.cool, vec3( 1.0, 0.97, 0.9 ), h2.x ), step( 0.5, h2.y ) ) * ( 0.55 + 0.45 * abs( cos( turn ) ) );
		float a = smoothstep( px / size, -px / size, d ) * step( 0.35, h.y );
		o = mix( o, vec4( c, 1 ), a );
		size *= 0.72;
	}
	return o;
}

void ink( inout vec3 c, float d, float w, float high, vec3 face, vec3 edge, float show )
{
	d -= w;
	float e = px / high;
	c *= 1.0 - 0.7 * show * exp( -5.0 * max( d, 0.0 ) );
	c = mix( c, edge, show * smoothstep( 0.05 + e, 0.05 - e, d ) );
	c = mix( c, face, show * smoothstep( e, -e, d ) );
}

vec3 midnight( vec2 p )
{
	Look k = look( 0.5 );
	int n = int( ceil( Left ) );
	float f = float( n ) - Left, since = -Left;
	float apart = smoothstep( 60.0, 105.0, since ) * 0.62;                                   // later the walls slide away
	vec3 c = sky( p, k );
	float side = p.x < 0.0 ? 0.0 : 1.0;
	vec2 w = vec2( abs( p.x ) - 0.40 - apart, p.y + 0.47 ), cell = vec2( 0.0835, 0.188 );
	if( w.x > -0.012 && w.y < cell.y * 5.0 + 0.012 )
	{
		vec2 id = floor( w / cell ), g = ( w / cell - id - 0.5 ) * 2.0;
		c = k.wall * ( 0.9 + 0.1 * step( 0.1, abs( fract( w.y * 45.0 ) - 0.5 ) ) );
		if( id.x >= 0.0 && id.x < 6.0 && id.y >= 0.0 && id.y < 5.0 )
		{
			// The outer windows close first; the last ten stand five a side next to the number, the very last in the middle.
			const float order[ 5 ] = float[ 5 ]( 3.0, 1.0, 0.0, 2.0, 4.0 );
			float rank = id.x * 10.0 + order[ int( id.y ) ] * 2.0 + side;
			float open = rank < float( n ) ? 1.0 : rank == float( n ) ? 1.0 - smoothstep( 0.0, 0.35, f ) : 0.0;
			vec2 h = hash2( id + side * 91.0 + 4.0 );
			if( Left <= 0.0 )
				open = smoothstep( 1.0, 1.9, since - 0.10 * id.x );
			vec2 q = g / vec2( 0.68, 0.70 );
			float d = box( q, vec2( 1.0 ) ), soft = 2.0 * px / ( cell.y * 0.7 );
			c = mix( c, k.wall * 2.0, smoothstep( 0.16 + soft, 0.16, d ) );
			c = mix( c, window( q, cell.x * 0.68 / ( cell.y * 0.7 ), open, h, k, 0.0 ), smoothstep( soft, 0.0, d ) );
			c += k.lamp * 0.12 * open * exp( -3.0 * max( d, 0.0 ) );
		}
	}
	vec3 cream = vec3( 1.0, 0.96, 0.86 );
	vec2 up = p - vec2( 0, 0.04 );                                                             // the captions stand below the number
	if( n > 0 )
	{
		bool last = n <= 10;
		float high = n > 9 ? 0.44 : 0.62, wave = 0.72 * f + 0.1;
		c += k.lamp * ( last ? 0.16 : 0.07 ) * smoothstep( 0.05, 0.0, abs( length( up ) - wave ) ) * ( 1.0 - f ) * ( 1.0 - f );   // Neon's one slow ripple a second
		ink( c, number( up / high, min( n, 60 ), n > 9 ? 2 : 1 ), last ? 0.115 : 0.09, high, cream, k.lamp, smoothstep( 61.0, 60.0, Left ) );
	}
	else
	{
		// Zero: a hollow gold ring for one second, then it opens like the windows.
		float grow = smoothstep( 1.0, 2.0, since ), high = 0.62 * ( 1.0 + 3.0 * grow );
		float d = abs( glyph( up / high, 48 ) - 0.05 ) - 0.035;
		c = mix( c, k.lamp, smoothstep( px / high, -px / high, d ) * ( 1.0 - grow ) );
		c += k.lamp * vec3( 1.0, 0.85, 0.6 ) * 0.38 * smoothstep( 1.0, 1.8, since ) * exp( -0.16 * max( since - 1.8, 0.0 ) ) * exp( -1.3 * dot( p, p ) );   // the warm breath out
		if( since > 1.0 && since < 240.0 )
		{
			float a = since - 1.0;
			vec4 burst = paper( p / ( 0.12 + 1.5 * a ) + vec2( 0, 0.05 * a * a ), 0.4 * a, 0.35, 5.0, k );
			c = mix( c, burst.rgb, burst.a * smoothstep( 0.0, 0.2, a ) * smoothstep( 3.2, 1.8, a ) );
			vec4 rain = paper( p, a * 0.55, 0.16, 11.0, k );
			c = mix( c, rain.rgb, rain.a * smoothstep( 0.0, 0.2, p.y - 0.75 + 0.45 * a ) * smoothstep( 240.0, 120.0, since ) );
		}
		float show = smoothstep( 1.8, 3.0, since ) * smoothstep( 240.0, 200.0, since ), big = 1.0 + 0.16 * smoothstep( 60.0, 105.0, since );
		p.y -= 0.045;                                                                          // clear of the guests' heads
		const int happy[ 5 ] = int[ 5 ]( 72, 65, 80, 80, 89 ), newyear[ 8 ] = int[ 8 ]( 78, 69, 87, 32, 89, 69, 65, 82 );
		vec2 a = ( p - vec2( 0, 0.25 * big * 0.85 ) ) / ( 0.17 * big ), b = ( p - vec2( 0, 0.02 * big ) ) / ( 0.112 * big );
		float d1 = 1e3, d2 = 1e3;
		if( show > 0.0 )
		{
			for( int i = 0; i < 5; ++i )
				d1 = min( d1, glyph( a - vec2( 0.80 * float( i - 2 ), 0 ), happy[ i ] ) );
			for( int i = 0; i < 8; ++i )
				if( i != 3 )
					d2 = min( d2, glyph( b - vec2( 0.80 * ( float( i ) - 3.4 ), 0 ), newyear[ i ] ) );
			ink( c, d1, 0.09, 0.17 * big, cream, k.lamp, show );
			ink( c, d2, 0.09, 0.112 * big, cream, k.lamp, show );
			float high = 0.21 * big;
			ink( c, number( ( p + vec2( 0, 0.23 * big ) ) / high, Year, 4 ), 0.10, high, k.lamp, vec3( 0.35, 0.16, 0.03 ), show );
		}
	}
	return c;
}

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	px = 0.75 / Size.y;
	float count = smoothstep( 65.0, 61.0, Left ) * ( 1.0 - smoothstep( 205.0, 260.0, -Left ) );                 // back while the greeting fades
	vec3 c = vec3( 0 );
	if( count < 1.0 )
		c = place( p, int( clamp( Place, 0.0, 1.0 ) * 7.0 + 0.5 ), look( Tone ) );
	if( count > 0.0 )
		c = mix( c, midnight( p ), count );
	fragColor = opaque( c );
}
