#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;
uniform sampler2D State;

const float PI = 3.14159265, TURN = 6.2831853;
const float AX = 1.19, AY = 0.88;//Half the raster at full gain. The glass is 1.333 wide and 1 high (half sizes).
const float SPAN = 1.45;//The tables and the face reach from -SPAN to SPAN across the tube.
const vec3 OPEN = vec3( 0.100, 0.040, 0.012 );//How far low, middle and high rows lift a line of the open raster,
const vec3 SHUT = vec3( 0.170, 0.100, 0.035 );//and a line of the collapsed one.
const vec3 DRIVE = vec3( 1.0, 1.2, 1.5 );
const float SWAY = 0.06;//How far low rows push a line sideways.
const float FIGURE = 15.0;//How bright the closed figure is drawn.
const float LINES = 192.0;
const float BULGE = 0.035;//How far the curved glass draws the flat picture in toward its corners.
const float FRINGE = 0.0022;//How far the red and the blue picture miss the green one at the corners.
const float GREY = 0.115;//How bright the open raster is.
//The light of the three guns. Together: a white that is a little blue.
const vec3 RED = vec3( 0.800, 0.140, 0.060 ), GREEN = vec3( 0.140, 0.920, 0.260 ), BLUE = vec3( 0.140, 0.300, 1.180 );
const vec3 WHITE = vec3( 0.720, 0.907, 1.000 );//The three together, as the colour of everything the tube lights.
const vec3 BROWN = vec3( 0.30, 0.62, 0.92 );//How much of each colour burnt phosphor loses: it turns brown.
const vec3 ROOM = vec3( -0.502, 0.622, 0.602 );//Where the little light of the room comes from: upper left, in front.

float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float soft( float x ) { return x * inversesqrt( 1.0 + x * x ); }
float grit( vec2 at, uint seed ) { return hash( uint( at.x ) * 1973U + uint( at.y ) * 9277U + seed * 26699U ); }
// Smooth noise for the grain of the wood.
float cloud( vec2 at )
{
	vec2 cell = floor( at ), f = at - cell;
	f = f * f * ( 3.0 - 2.0 * f );
	uint n = uint( int( cell.x ) + 4096 ) * 1973U + uint( int( cell.y ) + 4096 ) * 9277U;
	return mix( mix( hash( n ), hash( n + 1973U ), f.x ), mix( hash( n + 9277U ), hash( n + 11250U ), f.x ), f.y );
}

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
// Between two rows at one moment (the host filters the sound picture linearly). Never across moments: the ring has a seam.
float heardRows( int age, float row ) { return textureLod( Sound, vec2( ( float( ( ( head() - age ) % 64 + 64 ) % 64 ) + 0.5 ) / 64.0, ( row + 0.5 ) / 32.0 ), 0.0 ).r; }

// ---------------------------------------------------------------- the third yoke on the raster (the same text as in 06_third_yoke.sim.glsl)
// Every pitch row is a wave along the line: half a wave across the tube for the lowest row, forty-five for the highest.
float waves( float r ) { return 0.5 * exp2( 6.5 * ( r - 3.0 ) / 28.0 ); }
// The waves slide along the lines, each at its own slow pace: a whole number of turns in the ten minutes of the clock.
float slide( int r, float clock )
{
	float turns = floor( 22.0 + 50.0 * hash( uint( r ) * 131U + 7U ) ) * ( ( r & 1 ) == 0 ? 1.0 : -1.0 );
	return TURN * ( fract( turns * clock / 600.0 ) + hash( uint( r ) * 977U + 3U ) );
}
// How many turns further on the wave of a pitch row is at the bottom of the raster than at the top.
float lean( int r ) { return floor( 1.0 + 3.0 * hash( uint( r ) * 53U + 1U ) ) * ( hash( uint( r ) * 71U + 5U ) < 0.5 ? -1.0 : 1.0 ); }
// The hum of the mains: a soft bar that climbs the raster in eleven seconds, kinks the lines and brightens them a little.
vec2 hum( int j, float clock )
{
	float d = float( j ) - 64.0 * ( 1.0 - fract( clock * 55.0 / 600.0 ) );
	d = ( d - 64.0 * floor( d / 64.0 + 0.5 ) ) / 8.0;
	float bar = exp( -0.5 * d * d );
	return vec2( 0.008 * d * bar, bar );
}
// The set is never at rest. Left alone, the third yoke carries four wandering currents of its own: each swells and dies
// over a minute or two, and together they fold the quiet raster, let it go smooth and fold it again. Sound quiets them.
vec4 wander( float clock )
{
	vec4 swell = 0.5 + 0.5 * sin( TURN * ( fract( clock * vec4( 5.0, 7.0, 9.0, 4.0 ) / 600.0 ) + vec4( 0.10, 0.55, 0.80, 0.30 ) ) );
	return vec4( 0.070, 0.050, 0.030, 0.020 ) * smoothstep( 0.15, 0.85, swell );
}
float idle( float u, int j, float clock, float calm )
{
	float v = float( j ) / 64.0;
	return 0.012 * sin( TURN * ( 0.31 * u + v + fract( clock * 23.0 / 600.0 ) ) )
		+ dot( calm * wander( clock ), sin( TURN * ( vec4( 0.4, 0.8, 1.7, 3.1 ) * u + vec4( 1.0, -2.0, 3.0, -4.0 ) * v + fract( clock * vec4( 41.0, -67.0, 97.0, -131.0 ) / 600.0 ) ) ) );
}
float idleMost( float clock, float calm ) { return 0.012 + calm * dot( wander( clock ), vec4( 1.0 ) ); }

// ---------------------------------------------------------------- without the simulation pass
// How many pitch rows sounded together, over the last second through a soft window: it stands in for the fatigue.
float busyNow()
{
	float sum = 0.0, total = 0.0;
	for( int k = 0; k < 8; ++k )
	{
		float w = 0.5 - 0.5 * cos( TURN * ( float( k ) + 0.5 ) / 8.0 ), busy = 0.0;
		for( int n = 0; n < 14; ++n )
			busy += smoothstep( 0.02, 0.30, heardRows( 2 + 8 * k, 3.5 + 2.0 * float( n ) ) );
		sum += w * busy / 14.0;
		total += w;
	}
	return sum / total;
}
// One sample of one line of the raster, straight from the sound: rows in pairs, no smoothing from moment to moment.
vec4 bendNow( float x, int line, vec4 work, vec2 clocks )
{
	int j = ( line % 64 + 64 ) % 64, age = ( int( clocks.x ) - j + 64 ) % 64;
	float amp[ 14 ];
	float low = 0.0;
	for( int n = 0; n < 14; ++n )
	{
		amp[ n ] = sqrt( heardRows( age, 3.5 + 2.0 * float( n ) ) );
		if( n < 3 )
			low += 1.67 * amp[ n ];
	}
	vec2 bar = hum( j, clocks.y );
	float aside = SWAY * work.y * tanh( 0.8 * low ) * ( 0.6 + 0.4 * sin( TURN * ( float( j ) / 64.0 + fract( clocks.y * 9.0 / 600.0 ) ) ) ) + bar.x;
	float u = ( x - aside ) / ( max( work.y, 0.05 ) * AX );
	vec3 raw = vec3( 0.0 ), leaning = vec3( 0.0 );
	for( int n = 0; n < 14; ++n )
	{
		float phase = PI * waves( 3.5 + 2.0 * float( n ) ) * u + slide( 3 + 2 * n, clocks.y );
		vec2 wave = amp[ n ] * sin( phase + vec2( 0.0, TURN * lean( 3 + 2 * n ) * float( j ) / 64.0 ) );
		if( n < 3 )
		{
			raw.x += 1.67 * wave.x;
			leaning.x += 1.67 * wave.y;
		}
		else if( n < 9 )
		{
			raw.y += 2.0 * wave.x;
			leaning.y += 2.0 * wave.y;
		}
		else
		{
			raw.z += 2.4 * wave.x;
			leaning.z += 2.4 * wave.y;
		}
	}
	float open = min( work.x, 1.0 );
	return vec4( open * ( dot( OPEN, tanh( DRIVE * leaning ) ) + idle( u, j, clocks.y, work.w ) ) + work.z * dot( SHUT, tanh( DRIVE * raw ) ), u, 1.0 + 0.18 * bar.y, work.x );
}

// One sample of one line: from the simulation pass when it runs, else worked out here.
vec4 row( int line, float x, vec4 work, vec2 clocks, bool live )
{
	if( live )
		return textureLod( State, vec2( x / SPAN * 0.5 + 0.5, ( 4.5 + float( ( line % 64 + 64 ) % 64 ) ) / 672.0 ), 0.0 );
	return bendNow( x, line, work, clocks );
}

// ---------------------------------------------------------------- the closed figure (the same text as in 06_third_yoke.sim.glsl)
// One point of it. Sideways the spot still swings to and fro once a turn, as it did along the line. Up and down it now
// swings as a string does that sounds in its harmonics: once a turn for the low rows (that opens the line into an oval),
// two to six times a turn for the rows above. The highest rows fold the sideways swing over, and they pull the three guns
// apart: each gun gets the up-and-down swing a little early, on time or a little late.
// low and high hold the strengths of eight groups of rows; turnedLow and turnedHigh the phases of the waves and, last, the
// tilt of the oval.
vec4 figure( float turn, vec4 low, vec4 high, vec4 turnedLow, vec4 turnedHigh, float gh, float split )
{
	float t = TURN * turn, open = 1.0 - smoothstep( 0.0, 0.9, gh );
	vec4 size = vec4( 0.27, 0.22, 0.19, 0.17 ) * vec4( low.yzw, high.x );
	float oval = 0.28 + 0.30 * low.x, sixth = 0.155 * high.y;
	float fit = open * min( 1.0, 0.86 / ( oval + sixth + dot( size, vec4( 1.0 ) ) ) );//It never leaves the glass.
	vec3 at = t + split * vec3( -1.0, 0.0, 1.0 );
	float x = ( gh * AX + 0.98 * open ) * cos( t ) + fit * 0.30 * max( high.z, high.w ) * cos( 2.0 * t + turnedHigh.y );
	vec3 y = oval * sin( at + 0.5 * sin( turnedHigh.w ) ) + size.x * sin( 2.0 * at + turnedLow.x ) + size.y * sin( 3.0 * at + turnedLow.y )
		+ size.z * sin( 4.0 * at + turnedLow.z ) + size.w * sin( 5.0 * at + turnedLow.w ) + sixth * sin( 6.0 * at + turnedHigh.x );
	return vec4( x, fit * y );
}

// ---------------------------------------------------------------- light (the same text as in 06_third_yoke.sim.glsl)
// How much of t between t0 and t1 has a t t + b t + c below z. Exact, also where the curve turns round.
float below( float a, float b, float c, float z, float t0, float t1 )
{
	float e = c - z;
	if( abs( a ) < 1.0e-7 )
	{
		if( abs( b ) < 1.0e-9 )
			return e <= 0.0 ? t1 - t0 : 0.0;
		float t = clamp( -e / b, t0, t1 );
		return b > 0.0 ? t - t0 : t1 - t;
	}
	float disc = b * b - 4.0 * a * e;
	if( disc <= 0.0 )
		return a < 0.0 ? t1 - t0 : 0.0;
	float root = sqrt( disc ), q = -0.5 * ( b + ( b < 0.0 ? -root : root ) );
	float first = q / a, second = abs( q ) > 1.0e-12 ? e / q : first;
	float inside = clamp( max( first, second ), t0, t1 ) - clamp( min( first, second ), t0, t1 );
	return a > 0.0 ? inside : t1 - t0 - inside;
}
// The light a spot leaves at q while it runs from a to b in a fixed time: a bell across the path, and along it the
// difference of two soft steps, so that strokes join without a seam. A slow stroke is short and therefore bright.
float stroke( vec2 q, vec2 a, vec2 b, float width )
{
	vec2 d = b - a, rel = q - a;
	float len = max( length( d ), 1.0e-5 ), along = dot( rel, d ) / len, across = max( dot( rel, rel ) - along * along, 0.0 );
	float ends = 0.5 * ( soft( along / ( 1.25 * width ) ) - soft( ( along - len ) / ( 1.25 * width ) ) );
	return exp( -0.5 * across / ( width * width ) ) * ends * 0.05 / len;
}

// The light of the raster at q for the three guns. For every stretch of the slow field that can reach the pixel: how much of
// it falls inside the pixel (that is the light: lines that crowd are bright), and, where single lines can be told apart,
// where the pixel lies between two of them. grain is the size of a pixel on the face.
vec3 raster( vec2 q, float grain, vec4 work, float far, vec2 clocks, bool live )
{
	float h = 0.6 * grain, gain = max( work.x * AY, 1.0e-4 ), middle = 32.0 * ( 1.0 - q.y / gain );
	far = ( far + 0.004 + h ) * 32.0 / gain + 1.5;
	if( middle + far < 0.0 || middle - far > 64.0 )
		return vec3( 0.0 );
	int from = int( clamp( floor( middle - far ), 0.0, 64.0 ) ), to = int( clamp( ceil( middle + far ), 0.0, 64.0 ) );
	//The spot of the beam and the pixel together, in pixels; and how far the outer guns miss here.
	float spot = 0.16 * 2.0 * AY / LINES / grain, blur = spot * spot + 0.1225;
	vec3 miss = FRINGE * dot( q, q ) * vec3( -1.0, 0.0, 1.0 ), sum = vec3( 0.0 );
	vec4 here = row( from - 1, q.x, work, clocks, live ), next = row( from, q.x, work, clocks, live );
	float c0, c1 = here.a * AY * ( 1.0 - float( from - 1 ) / 32.0 ) + here.x, c2 = next.a * AY * ( 1.0 - float( from ) / 32.0 ) + next.x;
	for( int j = from; j <= to; ++j )
	{
		here = next;
		next = row( j + 1, q.x, work, clocks, live );
		c0 = c1;
		c1 = c2;
		c2 = next.a * AY * ( 1.0 - float( j + 1 ) / 32.0 ) + next.x;
		//Between three neighbouring lines of the table the field runs along a parabola: smooth from stretch to stretch.
		float a = 0.5 * ( c0 - 2.0 * c1 + c2 ), b = c1 - c0, c = 0.5 * ( c0 + c1 );
		float t0 = j == 0 ? 0.5 : 0.0, t1 = j == 64 ? 0.5 : 1.0;
		float share = below( a, b, c, q.y + h, t0, t1 ) - below( a, b, c, q.y - h, t0, t1 );
		if( share > 0.0 )
		{
			vec3 lines = vec3( 1.0 );
			float e = c - q.y, disc = b * b - 4.0 * a * e;
			if( disc > 0.0 )
			{
				float root = sqrt( disc ), gap = root * 64.0 / LINES / grain;//The distance between two lines, in pixels.
				if( gap > 2.2 )
				{
					float t = -e / b;
					if( abs( a ) >= 1.0e-7 )
					{
						float k = -0.5 * ( b + ( b < 0.0 ? -root : root ) ), first = k / a;
						t = first > t0 - 0.01 && first < t1 + 0.01 ? first : abs( k ) > 1.0e-12 ? e / k : first;
					}
					vec3 at = TURN * ( LINES * ( float( j ) - 0.5 + clamp( t, t0, t1 ) ) / 64.0 + miss * q.y * LINES / ( 64.0 * root ) );
					//Only as sharp as a pixel can show without beating against the lines.
					lines = max( 1.0 - 2.0 * exp( -19.74 * blur / ( gap * gap ) ) * smoothstep( 2.2, 3.4, gap ) * cos( at )
						+ 2.0 * exp( -78.96 * blur / ( gap * gap ) ) * smoothstep( 4.4, 6.8, gap ) * cos( 2.0 * at ), 0.0 );
				}
			}
			vec3 edge = clamp( ( 1.0 - abs( here.y ) * ( 1.0 + miss ) ) * work.y * AX / grain + 0.5, 0.0, 1.0 );
			sum += share * here.z * edge * lines;
		}
	}
	return sum / ( 2.0 * h ) * AY / 32.0 / max( work.y, 0.05 );
}

// The light of the three figures at q, from the points that the simulation pass has laid out.
vec3 traced( vec2 q, float width )
{
	vec3 sum = vec3( 0.0 );
	for( int k = 0; k < 24; ++k )
	{
		vec4 ring = texelFetch( State, ivec2( k, 2 ), 0 );
		vec2 d = q - ring.xy;
		float far = ring.z + 3.5 * width;
		if( dot( d, d ) < far * far )
		{
			vec4 a = texelFetch( State, ivec2( 8 * k, 1 ), 0 );
			for( int m = 1; m <= 8; ++m )
			{
				vec4 b = texelFetch( State, ivec2( 8 * k + m, 1 ), 0 );
				sum += vec3( stroke( q, a.xy, b.xy, width ), stroke( q, a.xz, b.xz, width ), stroke( q, a.xw, b.xw, width ) );
				a = b;
			}
		}
	}
	return sum;
}
// The same without the simulation pass: 48 strokes, each point worked out here, each stroke with its own soft halo.
vec3 tracedNow( vec2 q, float width, vec4 low, vec4 high, vec4 turnedLow, vec4 turnedHigh, float gh, float split )
{
	vec3 sum = vec3( 0.0 );
	vec4 a = figure( 0.0, low, high, turnedLow, turnedHigh, gh, split );
	for( int m = 1; m <= 48; ++m )
	{
		vec4 b = figure( float( m ) / 48.0, low, high, turnedLow, turnedHigh, gh, split );
		sum += vec3( stroke( q, a.xy, b.xy, width ), stroke( q, a.xz, b.xz, width ), stroke( q, a.xw, b.xw, width ) )
			+ 0.05 * vec3( stroke( q, a.xy, b.xy, 6.0 * width ), stroke( q, a.xz, b.xz, 6.0 * width ), stroke( q, a.xw, b.xw, 6.0 * width ) );
		a = b;
	}
	return 4.0 * sum;
}

// ---------------------------------------------------------------- the set
// A shape between an oval and a box, as old tubes have: the distance to its edge (roughly; negative inside) and the way out.
vec3 oval( vec2 p, vec2 semi )
{
	vec2 a = abs( p ) / semi, a5 = a * a * a * a * a;
	float f = pow( a5.x * a.x + a5.y * a.y, 1.0 / 6.0 );
	vec2 g = sign( p ) * a5 / ( semi * max( pow( f, 5.0 ), 1.0e-5 ) );
	float steep = max( length( g ), 0.25 );
	return vec3( ( f - 1.0 ) / steep, g / steep );
}
// The room in the glass: a tall window behind the viewer, bent by the curve of the tube.
float window( vec2 p )
{
	vec2 w = p * ( 1.0 + 0.16 * dot( p, p ) ) - vec2( -0.84, 0.50 );
	w = vec2( w.x + 0.14 * w.y, w.y - 0.10 * w.x );
	vec2 d = abs( w ) - vec2( 0.13, 0.27 );
	float bars = smoothstep( 0.010, 0.028, abs( w.x ) ) * smoothstep( 0.010, 0.028, abs( abs( w.y ) - 0.09 ) );
	return smoothstep( 0.035, -0.035, max( d.x, d.y ) ) * ( 0.3 + 0.7 * bars ) * ( 0.8 + 0.2 * w.y / 0.27 );
}
// A little of the tube's light falls on what stands round it: from six places of the raster, or of the figure.
float spill( vec2 p, vec4 r6, bool live )
{
	float sum = 0.0;
	if( r6.z < 1.0 )
	{
		//A collapsed raster gives less light than an open one: its phosphor cannot give more.
		vec2 semi = vec2( 0.66 * r6.y * AX, max( 0.6 * r6.x * AY, 0.02 ) );
		float power = ( 1.0 - r6.z ) * mix( 0.4, 1.0, smoothstep( 0.0, 0.7, r6.x ) );
		for( int i = -1; i <= 1; ++i )
			for( int j = -1; j <= 1; j += 2 )
			{
				vec2 d = p - vec2( float( i ), float( j ) ) * semi;
				sum += power / ( 6.0 + 60.0 * dot( d, d ) );
			}
	}
	if( r6.z > 0.0 )
		for( int k = 0; k < 6; ++k )
		{
			vec2 d = p - ( live ? texelFetch( State, ivec2( 4 * k, 2 ), 0 ).xy : vec2( 0.75, 0.5 ) * cos( float( k ) * 1.0472 - vec2( 0.0, 1.5708 ) ) );
			sum += 0.4 * r6.z / ( 6.0 + 60.0 * dot( d, d ) );
		}
	return sum;
}
// A knob on the front of the cabinet. at is the place in knob radii from its middle, aa the size of a pixel there;
// its pointer shows what one of the sweeps is doing.
vec3 knob( vec2 at, float aa, float turned, float lit, vec3 under )
{
	float r = length( at );
	vec3 c = under * ( 0.4 + 0.6 * smoothstep( 1.0, 1.4, length( at - vec2( 0.10, -0.12 ) ) ) );//Its shadow on the wood.
	//A short cylinder: flat on top, rounded at the edge, with ribs to grip it by.
	vec3 normal = normalize( vec3( at * smoothstep( 0.62, 1.0, r ) * 1.5, 1.0 ) );
	float ribs = 1.0 - 0.3 * smoothstep( 0.66, 0.9, r ) * ( 0.5 + 0.5 * sin( 36.0 * atan( at.y, at.x ) ) );
	float room = max( dot( normal, ROOM ), 0.0 ), tube = max( dot( normal, vec3( -0.87, 0.10, 0.48 ) ), 0.0 );
	vec3 body = ( vec3( 0.020, 0.018, 0.017 ) * ( 0.2 + 1.5 * room * room ) + 0.06 * lit * tube * tube * WHITE ) * ribs;
	vec2 way = vec2( sin( turned ), cos( turned ) );
	float along = dot( at, way ), across = abs( at.x * way.y - at.y * way.x );
	float mark = smoothstep( 0.065 + aa, 0.065 - aa, across ) * smoothstep( 0.22, 0.28, along ) * smoothstep( 0.60, 0.54, along );
	body = mix( body, vec3( 0.150, 0.125, 0.085 ) * ( 0.25 + 1.2 * room ) + 0.10 * lit * WHITE, mark );
	return mix( c, body, smoothstep( 1.0 + aa, 1.0 - aa, r ) );
}

void main()
{
	//The tube stands a little left of the middle, as large as the picture allows.
	float unit = min( 0.46 * Size.y, 0.342 * Size.x ), pixel = 1.0 / unit;
	vec2 p = ( uv * Size - vec2( 0.5 * Size.x - 0.14 * ( Size.x - 2.924 * unit ), 0.5 * Size.y ) ) * pixel;
	bool live = textureSize( State, 0 ).x > 8;

	//What the set does this frame: vertical gain, horizontal gain, the weight of the second way of drawing, the yoke's reach.
	vec4 r6, low = vec4( 0.0 ), high = vec4( 0.0 ), turnedLow = vec4( 0.0 ), turnedHigh = vec4( 0.0 );
	vec2 clocks;
	float feed = 0.0, split = 0.018, calm = 1.0;//How strongly the traces of the collapsed raster are fed; how far the guns are apart.
	if( live )
	{
		r6 = texelFetch( State, ivec2( 6, 0 ), 0 );
		clocks = texelFetch( State, ivec2( 2, 0 ), 0 ).xy;
	}
	else
	{
		//Without the registers the gains follow how busy the last second was, and the hiccup comes by the clock.
		float clock = mod( Time, 600.0 ), busy = busyNow(), late = mod( Time, 41.0 ) - 27.0;
		float gv = ( 1.0 - smoothstep( 0.22, 0.34, busy ) ) * ( 1.0 - 0.97 * exp( -4.0 * ( late - 0.8 ) * ( late - 0.8 ) ) * step( busy, 0.01 ) );
		float gh = 1.0 - smoothstep( 0.40, 0.50, busy ), shut = max( 1.0 - gv, 0.0 );
		feed = shut * shut * smoothstep( 0.93, 0.995, gh );
		calm = 1.0 - smoothstep( 0.02, 0.15, busy );
		gv *= 1.0 + 0.010 * sin( TURN * fract( clock * 83.0 / 600.0 ) ) + 0.006 * sin( TURN * fract( clock * 31.0 / 600.0 ) );
		gh *= 1.0 + 0.006 * sin( TURN * fract( clock * 47.0 / 600.0 ) );
		float open = min( gv, 1.0 );
		r6 = vec4( gv, gh, smoothstep( 0.93, 0.90, gh ), dot( open * OPEN + feed * SHUT, vec3( 1.0 ) ) + idleMost( clock, calm ) * open );
		clocks = vec2( mod( floor( Time * 60.0 + 0.5 ), 64.0 ), clock );
		if( r6.z > 0.0 )
		{
			//The strengths of the figure's waves: each group of rows over the last two thirds of a second.
			float group[ 8 ] = float[ 8 ]( 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 );
			for( int k = 0; k < 4; ++k )
				for( int n = 0; n < 14; ++n )
					group[ n < 3 ? 0 : n < 9 ? 1 + ( 2 * n - 5 ) / 3 : 5 + ( n - 9 ) / 2 ] += heardRows( 3 + 12 * k, 3.5 + 2.0 * float( n ) ) * 0.25;
			low = 1.0 - exp( -7.0 * vec4( group[ 0 ] / 3.0, group[ 1 ], group[ 2 ] / 2.0, group[ 3 ] ) );
			high = 1.0 - exp( -7.0 * vec4( group[ 4 ] / 2.0, group[ 5 ] / 2.0, group[ 6 ] / 2.0, group[ 7 ] ) );
			turnedLow = TURN * fract( clock * vec4( 20.0, -16.0, 25.0, -30.0 ) / 600.0 );
			turnedHigh = TURN * fract( clock * vec4( 35.0, -28.0, 31.0, 22.0 ) / 600.0 );
			split = 0.018 + 0.10 * ( high.y + high.z + high.w ) / 3.0;
		}
	}

	vec3 mask = oval( p, vec2( 1.385, 1.045 ) );//The opening of the cabinet: negative on the glass.
	float lit = spill( p, r6, live ), r2 = dot( p, p );
	vec3 c = vec3( 0.0 );

	if( mask.x < pixel )
	{
		// ---- the glass. The picture lies on a curved face: toward the corners it is drawn in.
		vec2 q = p * ( 1.0 + BULGE * r2 );
		float grain = pixel * ( 1.0 + 2.0 * BULGE * r2 );
		vec3 guns = vec3( 0.0 );
		if( r6.z < 1.0 )
			guns += ( 1.0 - r6.z ) * raster( q, grain, vec4( r6.x, r6.y, feed, calm ), r6.w, clocks, live );
		if( r6.z > 0.0 )
		{
			float width = max( 0.0042, 1.2 * grain );
			guns += r6.z * FIGURE * ( live ? traced( q, width ) : tracedNow( q, width, low, high, turnedLow, turnedHigh, r6.y, split ) );
		}
		//The face as the simulation pass keeps it: burn, afterglow, and the glow in the glass.
		vec3 kept = vec3( 0.0 );
		if( live )
			kept = textureLod( State, vec2( q.x / SPAN * 0.5 + 0.5, ( 96.0 + ( q.y / ( 0.75 * SPAN ) * 0.5 + 0.5 ) * 576.0 ) / 672.0 ), 0.0 ).xyz;
		else
		{
			//Without it: no burn, no afterglow, and the glow only round the raster.
			vec2 d = abs( q ) - vec2( r6.y * AX, r6.x * AY );
			kept.z = ( 1.0 - r6.z ) * ( 1.0 - exp( -0.125 / ( max( r6.y, 0.05 ) * max( r6.x, 0.03 ) ) ) ) * exp( -max( max( d.x, d.y ), 0.0 ) / 0.066 );
		}
		//Burnt phosphor answers less, and least in the blue.
		vec3 worn = 1.0 - ( 1.0 - exp( -kept.x ) ) * BROWN;
		vec3 light = ( guns.r * RED + guns.g * GREEN + guns.b * BLUE + 4.0 * pow( kept.y, 1.3 ) * vec3( 0.75, 0.90, 1.00 ) ) * worn;
		//Thick glass: darker toward the corners and in the shadow of the cabinet at its edge.
		float deep = smoothstep( 0.0, 0.10, -mask.x );
		c = ( 1.0 - exp( -GREY * light ) ) * ( 1.0 - 0.08 * r2 ) * mix( 0.5, 1.0, deep );
		c += 0.11 * kept.z * WHITE * mix( 0.6, 1.0, deep );
		//The phosphor itself in the little light of the room: grey, browner where it is burnt. And the room in the glass.
		c += vec3( 0.0050, 0.0058, 0.0054 ) * ( 0.75 + 0.25 * worn ) * mix( 0.35, 1.0, deep ) * ( 1.0 + 0.30 * p.y - 0.15 * p.x );
		vec2 sheen = p - vec2( -0.95, 0.80 );
		c += vec3( 0.75, 0.86, 1.00 ) * ( 0.028 * window( p ) + 0.005 * exp( -1.6 * dot( sheen, sheen ) ) );
	}
	if( mask.x > -pixel )
	{
		// ---- the cabinet. From the glass outward: a thin lip of brass, a dark surround that slopes toward the glass,
		// a ridge, and the wooden front with two knobs.
		float d = mask.x;
		vec2 out2 = mask.yz;
		vec3 around;
		if( d < 0.024 )
		{
			float s = clamp( d / 0.024, 0.0, 1.0 );
			vec3 normal = vec3( -out2 * cos( PI * s ), sin( PI * s ) );
			float room = max( dot( normal, ROOM ), 0.0 ), tube = max( dot( normal, normalize( vec3( -out2, 0.35 ) ) ), 0.0 );
			around = vec3( 0.85, 0.60, 0.25 ) * ( 0.012 + 0.110 * room * room * room ) + vec3( 1.00, 0.85, 0.60 ) * WHITE * 0.60 * lit * tube;
		}
		else if( d < 0.105 )
		{
			vec3 normal = normalize( vec3( -0.5 * out2, 1.0 ) );
			float room = max( dot( normal, ROOM ), 0.0 ), near = 1.0 - smoothstep( 0.024, 0.105, d );
			around = vec3( 0.016, 0.015, 0.014 ) * ( 0.10 + 0.9 * room ) + 0.090 * lit * WHITE * ( 0.4 + 0.6 * near );
			around *= 0.55 + 0.45 * smoothstep( 0.024, 0.038, d );//The shadow of the lip.
		}
		else
		{
			//The front. Dark wood, its grain running across, lit a little from the upper left.
			float s = clamp( ( d - 0.105 ) / 0.016, 0.0, 1.0 );
			vec3 normal = normalize( vec3( -out2 * ( 1.0 - s ) * 1.2, 1.0 ) );
			float room = max( dot( normal, ROOM ), 0.0 );
			float grainOfWood = 0.75 + 0.35 * cloud( vec2( 1.7 * p.x, 46.0 * p.y ) ) + 0.2 * cloud( vec2( 5.0 * p.x + 3.0, 150.0 * p.y ) );
			vec3 wood = vec3( 0.050, 0.030, 0.018 ) * grainOfWood * ( 0.05 + 0.50 * room ) * ( 1.0 + 0.35 * uv.y - 0.35 * uv.x ) + 0.045 * lit * WHITE * grainOfWood;
			//Two knobs, right of the tube: height above, width below. The set turns them itself.
			const float KNOB = 0.092;
			vec2 upper = ( p - vec2( 1.93, -0.16 ) ) / KNOB, lower = ( p - vec2( 1.93, -0.52 ) ) / KNOB;
			float there = spill( vec2( 1.93, -0.34 ), r6, live );
			if( dot( upper, upper ) < 2.6 )
				wood = knob( upper, pixel / KNOB, mix( -2.2, 2.2, clamp( r6.x, 0.0, 1.15 ) / 1.15 ), there, wood );
			else if( dot( lower, lower ) < 2.6 )
				wood = knob( lower, pixel / KNOB, mix( -2.2, 2.2, clamp( r6.y, 0.0, 1.15 ) / 1.15 ), there, wood );
			around = wood;
		}
		//The room is dark and darker toward the edge of the picture.
		vec2 corner = uv * 2.0 - 1.0;
		around *= 1.0 - 0.55 * smoothstep( 0.55, 1.45, length( corner * vec2( 1.0, 0.8 ) ) );
		c = mix( c, around, clamp( 0.5 + mask.x / pixel, 0.0, 1.0 ) );
	}

	//Encode once, then a little noise in the last bit so that the dark gradients do not band.
	color = vec4( pow( clamp( c, 0.0, 1.0 ), vec3( 1.0 / 2.2 ) ) + ( grit( gl_FragCoord.xy, uint( mod( Time, 64.0 ) * 60.0 ) ) - 0.5 ) / 255.0, 1.0 );
}
