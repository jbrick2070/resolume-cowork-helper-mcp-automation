#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
// @sim 768x672 f32 linear clamp x1
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Last;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float PI = 3.14159265, TURN = 6.2831853;
const float FRAME = 1.0 / 60.0;
const float AX = 1.19, AY = 0.88;//Half the raster at full gain. The glass is 1.333 wide and 1 high (half sizes).
const float SPAN = 1.45;//The tables and the face reach from -SPAN to SPAN across the tube.
const vec3 OPEN = vec3( 0.100, 0.040, 0.012 );//How far low, middle and high rows lift a line of the open raster,
const vec3 SHUT = vec3( 0.170, 0.100, 0.035 );//and a line of the collapsed one.
const vec3 DRIVE = vec3( 1.0, 1.2, 1.5 );
const float SWAY = 0.06;//How far low rows push a line sideways.
const float FIGURE = 15.0;//How bright the closed figure is drawn.

float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float soft( float x ) { return x * inversesqrt( 1.0 + x * x ); }

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
// One cell of the last second. age 0 is now; ages below 0 and above 63 go round the ring.
float heard( int age, int row ) { return texelFetch( Sound, ivec2( ( ( head() - age ) % 64 + 64 ) % 64, row ), 0 ).r; }

// How strongly pitch row r was sounding when the slow field wrote a line: a mean over neighbouring moments, wide for low
// rows, so that a low note takes many lines along and a high one only its own. The newest moment lies beside the oldest.
float written( int age, int r )
{
	float sum;
	if( r < 3 )
		return 0.0;
	if( r < 8 )
	{
		sum = heard( age, r );
		for( int k = 1; k <= 5; ++k )
			sum += ( 0.5 + 0.5 * cos( PI * float( k ) / 6.0 ) ) * ( heard( age - k, r ) + heard( age + k, r ) );
		sum /= 6.0;
	}
	else if( r < 20 )
		sum = ( 4.0 * heard( age, r ) + 3.0 * ( heard( age - 1, r ) + heard( age + 1, r ) ) + heard( age - 2, r ) + heard( age + 2, r ) ) / 12.0;
	else
		sum = 0.5 * heard( age, r ) + 0.25 * ( heard( age - 1, r ) + heard( age + 1, r ) );
	return sqrt( sum );
}

// ---------------------------------------------------------------- the third yoke on the raster (the same text as in 06_third_yoke.glsl)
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

// What the set does this frame: the two gains with the set's own unrest, how strongly the traces of a collapsed raster are
// fed, and the weight of the second way of drawing.
vec4 working( vec4 r1, vec4 r2 )
{
	float clock = r2.y;
	float v = r1.x * ( 1.0 + 0.010 * sin( TURN * fract( clock * 83.0 / 600.0 ) ) + 0.006 * sin( TURN * fract( clock * 31.0 / 600.0 ) ) );
	float h = r1.z * ( 1.0 + 0.006 * sin( TURN * fract( clock * 47.0 / 600.0 ) ) );
	//Now and then the vertical sweep sags by itself for a while.
	v *= 1.0 - 0.35 * smoothstep( 0.80, 1.0, sin( TURN * fract( clock * 6.0 / 600.0 ) + 1.0 ) * sin( TURN * fract( clock * 11.0 / 600.0 ) ) );
	float shut = max( 1.0 - r1.x, 0.0 );
	//The traces calm down before the line curls: the figure starts as the same straight line.
	return vec4( v, h, shut * shut * smoothstep( 0.93, 0.995, r1.z ), smoothstep( 0.93, 0.90, r1.z ) );
}

// One sample of one line of the raster. x is the place across the tube; line 0 is the top one.
vec4 bend( float x, int j, vec4 work, vec4 r2, float calm )
{
	float clock = r2.y;
	float amp[ 32 ];
	for( int k = 0; k < 8; ++k )
	{
		vec4 four = texelFetch( Last, ivec2( j, 70 + k ), 0 );
		amp[ 4 * k ] = four.x;
		amp[ 4 * k + 1 ] = four.y;
		amp[ 4 * k + 2 ] = four.z;
		amp[ 4 * k + 3 ] = four.w;
	}
	//Low rows push the line sideways, by how much they sounded at its moment.
	vec2 bar = hum( j, clock );
	float low = amp[ 3 ] + amp[ 4 ] + amp[ 5 ] + amp[ 6 ] + amp[ 7 ];
	float aside = SWAY * work.y * tanh( 0.8 * low ) * ( 0.6 + 0.4 * sin( TURN * ( float( j ) / 64.0 + fract( clock * 9.0 / 600.0 ) ) ) ) + bar.x;
	float u = ( x - aside ) / ( max( work.y, 0.05 ) * AX );
	//And every row lifts it by its own wave. On the open raster the wave leans: from line to line it is a little further
	//on, so that even a held note crowds the lines here and spreads them there. On the collapsed one all traces agree.
	vec3 raw = vec3( 0.0 ), leaning = vec3( 0.0 );
	for( int r = 3; r < 32; ++r )
	{
		float phase = PI * waves( float( r ) ) * u + slide( r, clock );
		float wave = amp[ r ] * sin( phase ), leans = amp[ r ] * sin( phase + TURN * lean( r ) * float( j ) / 64.0 );
		if( r < 8 )
		{
			raw.x += wave;
			leaning.x += leans;
		}
		else if( r < 20 )
		{
			raw.y += wave;
			leaning.y += leans;
		}
		else
		{
			raw.z += wave;
			leaning.z += leans;
		}
	}
	float open = min( work.x, 1.0 );
	return vec4( open * ( dot( OPEN, tanh( DRIVE * leaning ) ) + idle( u, j, clock, calm ) ) + work.z * dot( SHUT, tanh( DRIVE * raw ) ), u, 1.0 + 0.18 * bar.y, work.x );
}

// The furthest the yoke lifts any line this frame: the picture uses it to know which lines can reach a pixel.
float reach( vec4 work, float clock, float calm )
{
	vec3 most = vec3( 0.0 );
	for( int j = 0; j < 64; ++j )
	{
		vec4 low = texelFetch( Last, ivec2( j, 71 ), 0 ), middle = texelFetch( Last, ivec2( j, 72 ), 0 ) + texelFetch( Last, ivec2( j, 73 ), 0 ) + texelFetch( Last, ivec2( j, 74 ), 0 );
		vec4 high = texelFetch( Last, ivec2( j, 75 ), 0 ) + texelFetch( Last, ivec2( j, 76 ), 0 ) + texelFetch( Last, ivec2( j, 77 ), 0 );
		most = max( most, vec3( texelFetch( Last, ivec2( j, 70 ), 0 ).w + dot( low, vec4( 1.0 ) ), dot( middle, vec4( 1.0 ) ), dot( high, vec4( 1.0 ) ) ) );
	}
	float open = min( work.x, 1.0 );
	return dot( open * OPEN + work.z * SHUT, tanh( DRIVE * most ) ) + idleMost( clock, calm ) * open;
}

// ---------------------------------------------------------------- the closed figure (the same text as in 06_third_yoke.glsl)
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

// ---------------------------------------------------------------- light (the same text as in 06_third_yoke.glsl)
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

// The light of the raster at q on the face, taken from the lines of the frame before. No single lines here: only how
// crowded they are.
float rasterLight( vec2 q, vec4 r6, float h )
{
	float gain = max( r6.x * AY, 1.0e-4 ), middle = 32.0 * ( 1.0 - q.y / gain ), far = ( r6.w + 0.004 + h ) * 32.0 / gain + 1.5;
	if( middle + far < 0.0 || middle - far > 64.0 )
		return 0.0;
	int from = int( clamp( floor( middle - far ), 0.0, 64.0 ) ), to = int( clamp( ceil( middle + far ), 0.0, 64.0 ) );
	float column = q.x / SPAN * 0.5 + 0.5, sum = 0.0;
	vec4 here = texture( Last, vec2( column, ( 4.5 + float( ( from + 63 ) % 64 ) ) / 672.0 ) );
	vec4 next = texture( Last, vec2( column, ( 4.5 + float( from % 64 ) ) / 672.0 ) );
	float c0, c1 = here.a * AY * ( 1.0 - float( from - 1 ) / 32.0 ) + here.x, c2 = next.a * AY * ( 1.0 - float( from ) / 32.0 ) + next.x;
	for( int j = from; j <= to; ++j )
	{
		here = next;
		next = texture( Last, vec2( column, ( 4.5 + float( ( j + 1 ) % 64 ) ) / 672.0 ) );
		c0 = c1;
		c1 = c2;
		c2 = next.a * AY * ( 1.0 - float( j + 1 ) / 32.0 ) + next.x;
		float a = 0.5 * ( c0 - 2.0 * c1 + c2 ), b = c1 - c0, c = 0.5 * ( c0 + c1 );
		float t0 = j == 0 ? 0.5 : 0.0, t1 = j == 64 ? 0.5 : 1.0;
		float share = below( a, b, c, q.y + h, t0, t1 ) - below( a, b, c, q.y - h, t0, t1 );
		sum += share * here.z * clamp( ( 1.0 - abs( here.y ) ) * 60.0 + 0.5, 0.0, 1.0 );
	}
	return sum / ( 2.0 * h ) * AY / 32.0 / max( r6.y, 0.05 );
}

// The light of the three figures of the frame before, added up.
float figureLight( vec2 q, float width )
{
	float sum = 0.0;
	for( int k = 0; k < 24; ++k )
	{
		vec4 ring = texelFetch( Last, ivec2( k, 2 ), 0 );
		vec2 d = q - ring.xy;
		float far = ring.z + 3.5 * width;
		if( dot( d, d ) < far * far )
		{
			vec4 a = texelFetch( Last, ivec2( 8 * k, 1 ), 0 );
			for( int m = 1; m <= 8; ++m )
			{
				vec4 b = texelFetch( Last, ivec2( 8 * k + m, 1 ), 0 );
				sum += stroke( q, a.xy, b.xy, width ) + stroke( q, a.xz, b.xz, width ) + stroke( q, a.xw, b.xw, width );
				a = b;
			}
		}
	}
	return sum / 3.0;
}

void main()
{
	ivec2 px = ivec2( gl_FragCoord.xy );
	vec4 r0 = texelFetch( Last, ivec2( 0, 0 ), 0 ), r1 = texelFetch( Last, ivec2( 1, 0 ), 0 ), r2 = texelFetch( Last, ivec2( 2, 0 ), 0 );
	vec4 r3 = texelFetch( Last, ivec2( 3, 0 ), 0 ), r4 = texelFetch( Last, ivec2( 4, 0 ), 0 ), r5 = texelFetch( Last, ivec2( 5, 0 ), 0 );
	vec4 r7 = texelFetch( Last, ivec2( 7, 0 ), 0 ), r8 = texelFetch( Last, ivec2( 8, 0 ), 0 );
	bool started = r0.a > 0.5;
	if( !started )
	{
		r0 = r2 = r3 = r4 = r5 = r7 = r8 = vec4( 0.0 );
		r1 = vec4( 1.0, 0.0, 1.0, 0.0 );
	}
	vec4 work = working( r1, r2 );
	color = vec4( 0.0 );

	if( px.y == 0 && px.x < 9 )
	{
		// ---- the registers
		//Hearing: how many of the pitch rows sound at this moment (busy), and how strongly each of eight groups of rows.
		float busy = 0.0;
		float group[ 8 ] = float[ 8 ]( 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 );
		for( int r = 3; r < 32; ++r )
		{
			float level = 0.25 * ( heard( 0, r ) + heard( 1, r ) + heard( 2, r ) + heard( 3, r ) );
			busy += smoothstep( 0.02, 0.30, level ) / 29.0;
			if( r < 8 )
				group[ 0 ] += level / 5.0;
			else if( r < 20 )
				group[ 1 + ( r - 8 ) / 3 ] += level / 3.0;
			else
				group[ 5 + ( r - 20 ) / 4 ] += level / 4.0;
		}
		float crowd = r0.x + ( busy - r0.x ) * ( busy > r0.x ? 0.06 : 0.02 );
		//Fatigue. Many rows sounding together tire the vertical sweep in a second or two, and denser playing still the
		//horizontal one. Quiet rests them: the vertical sweep in a second or two, the horizontal one only when it is
		//really quiet.
		float aim = 1.05 * smoothstep( 0.17, 0.33, crowd ), tiredV = r0.y, tiredH = r0.z;
		tiredV += ( aim - tiredV ) * FRAME / ( aim > tiredV ? 1.2 : 1.6 );
		aim = 1.05 * smoothstep( 0.38, 0.50, crowd );
		tiredH += ( aim - tiredH ) * FRAME / ( aim > tiredH ? 1.0 : mix( 1.2, 6.0, smoothstep( 0.10, 0.25, crowd ) ) );
		//In silence the vertical sweep gives way by itself now and then.
		float quiet = crowd < 0.02 ? r2.w + FRAME : 0.0, hiccups = r2.z;
		if( quiet > 25.6 + 26.0 * hash( uint( hiccups ) * 7919U + 11U ) )
		{
			tiredV = 4.0;
			if( mod( hiccups, 2.0 ) > 0.5 )
				tiredH = 9.0;//Every second time the line curls open into an eye before the raster comes back.
			hiccups += 1.0;
			quiet = 0.0;
		}
		//A tired sweep gives up all at once and comes back all at once, like a fuse: the vertical one first, the
		//horizontal one only after it, and they come back in the other order.
		float goneV = r7.x, goneH = r7.y;
		if( tiredH > 0.80 && goneV > 0.5 && r1.x < 0.1 )
			goneH = 1.0;
		if( tiredH < 0.60 )
			goneH = 0.0;
		if( tiredV > 0.80 )
			goneV = 1.0;
		if( tiredV < 0.55 && goneH < 0.5 && r1.z > 0.93 )
			goneV = 0.0;
		//The gains hang on springs. Before it gives up the vertical sweep sags; closing is heavy; opening is lively and
		//swings past the mark: the raster bounces open.
		float want = goneV > 0.5 ? 0.0 : 1.0 - 0.5 * smoothstep( 0.55, 0.80, tiredV ), gv = r1.x, speedV = r1.y, gh = r1.z, speedH = r1.w;
		speedV += ( ( want > gv ? 25.0 : 16.0 ) * ( want - gv ) - ( want > gv ? 4.4 : 8.0 ) * speedV ) * FRAME;
		gv += speedV * FRAME;
		if( gv < 0.0 )
		{
			gv = 0.0;
			speedV = max( speedV, 0.0 );
		}
		want = goneH > 0.5 ? 0.0 : 1.0;
		float stiff = goneH > 0.5 ? 3.0 : 8.0;
		speedH += ( stiff * stiff * ( want - gh ) - 1.6 * stiff * speedH ) * FRAME;
		gh += speedH * FRAME;
		if( gh < 0.0 )
		{
			gh = 0.0;
			speedH = max( speedH, 0.0 );
		}
		//The figure's waves follow their groups of rows in a quarter of a second and let go in two thirds.
		float strength[ 8 ] = float[ 8 ]( r3.x, r3.y, r3.z, r3.w, r4.x, r4.y, r4.z, r4.w );
		for( int n = 0; n < 8; ++n )
		{
			float to = 1.0 - exp( -7.0 * group[ n ] );
			strength[ n ] += ( to - strength[ n ] ) * FRAME / ( to > strength[ n ] ? 0.25 : 0.70 );
		}
		//Their phases creep, faster while their rows sound: small steps added up, never time multiplied by sound.
		vec4 paceLow = vec4( 0.21, -0.17, 0.26, -0.31 ) * ( 1.0 + 2.0 * vec4( strength[ 1 ], strength[ 2 ], strength[ 3 ], strength[ 4 ] ) );
		vec3 paceHigh = vec3( 0.37, -0.29, 0.33 ) * ( 1.0 + 2.0 * vec3( strength[ 5 ], strength[ 6 ], strength[ 7 ] ) );
		//High rows pull the three guns apart.
		float split = r8.w + ( 0.018 + 0.10 * ( strength[ 5 ] + strength[ 6 ] + strength[ 7 ] ) / 3.0 - r8.w ) * FRAME / 0.3;
		if( px.x == 0 )
			color = vec4( crowd, tiredV, tiredH, min( r0.a + 1.0, 1.0e6 ) );
		else if( px.x == 1 )
			color = vec4( gv, speedV, gh, speedH );
		else if( px.x == 2 )
			color = vec4( mod( r2.x + 1.0, 64.0 ), mod( r2.y + FRAME, 600.0 ), hiccups, quiet );
		else if( px.x == 3 )
			color = vec4( strength[ 0 ], strength[ 1 ], strength[ 2 ], strength[ 3 ] );
		else if( px.x == 4 )
			color = vec4( strength[ 4 ], strength[ 5 ], strength[ 6 ], strength[ 7 ] );
		else if( px.x == 5 )
			color = mod( r5 + paceLow * FRAME, TURN );
		else if( px.x == 6 )
			color = vec4( work.x, work.y, work.w, reach( work, r2.y, 1.0 - smoothstep( 0.02, 0.15, r0.x ) ) );
		else if( px.x == 7 )
			color = vec4( goneV, goneH, work.z, 0.0 );
		else
			color = vec4( mod( r8.xyz + paceHigh * FRAME, TURN ), split );
	}
	else if( px.y == 1 && px.x <= 192 )
		color = figure( float( px.x ) / 192.0, r3, r4, r5, vec4( r8.xyz, TURN * fract( r2.y * 22.0 / 600.0 ) ), work.y, r8.w );
	else if( px.y == 2 && px.x < 24 )
	{
		//A circle round nine points of the three figures.
		vec2 least = vec2( 1.0e9 ), most = vec2( -1.0e9 );
		for( int m = 0; m <= 8; ++m )
		{
			vec4 at = figure( float( 8 * px.x + m ) / 192.0, r3, r4, r5, vec4( r8.xyz, TURN * fract( r2.y * 22.0 / 600.0 ) ), work.y, r8.w );
			least = min( least, vec2( at.x, min( at.y, min( at.z, at.w ) ) ) );
			most = max( most, vec2( at.x, max( at.y, max( at.z, at.w ) ) ) );
		}
		color = vec4( 0.5 * ( least + most ), 0.5 * length( most - least ), 1.0 );
	}
	else if( px.y >= 4 && px.y < 68 )
		color = bend( ( ( float( px.x ) + 0.5 ) / 768.0 * 2.0 - 1.0 ) * SPAN, px.y - 4, work, r2, 1.0 - smoothstep( 0.02, 0.15, r0.x ) );
	else if( px.y >= 70 && px.y < 78 && px.x < 64 )
	{
		//What each pitch row was doing when this line was written.
		int age = ( int( r2.x ) - px.x + 64 ) % 64, r = 4 * ( px.y - 70 );
		color = vec4( written( age, r ), written( age, r + 1 ), written( age, r + 2 ), written( age, r + 3 ) );
	}
	else if( px.y >= 96 )
	{
		// ---- the face of the tube
		vec2 q = ( ( vec2( px.x, px.y - 96 ) + 0.5 ) / vec2( 768.0, 576.0 ) * 2.0 - 1.0 ) * vec2( SPAN, 0.75 * SPAN );
		vec4 old = texelFetch( Last, px, 0 ), r6 = texelFetch( Last, ivec2( 6, 0 ), 0 );
		float light = 0.0;
		if( started && pow( abs( q.x ) / 1.37, 6.0 ) + pow( abs( q.y ) / 1.04, 6.0 ) < 1.0 )
		{
			const float GRID = 2.0 * SPAN / 768.0;
			if( r6.z < 1.0 )
				light += ( 1.0 - r6.z ) * rasterLight( q, r6, 0.75 * GRID );
			if( r6.z > 0.0 )
				light += r6.z * FIGURE * figureLight( q, 1.1 * GRID );
		}
		//The burn: only light well above that of the open raster wears the phosphor, and no place wears deeper than the
		//strongest light it has seen can bring about. It never heals.
		float excess = max( light - 3.0, 0.0 ), deepest = 2.2 * ( 1.0 - exp( -excess / 12.0 ) ), burn = old.x;
		if( burn < deepest )
			burn = min( burn + 1.2 * excess / ( excess + 20.0 ) * FRAME, deepest );
		//The afterglow: what was bright a moment ago, fading and spreading a little. And the glow in the thick glass
		//round everything bright, which spreads further and fades more slowly.
		vec2 at = ( vec2( px ) + 0.5 ) / vec2( 768.0, 672.0 ), hop = 0.9 / vec2( 768.0, 672.0 );
		vec2 near = 0.25 * ( texture( Last, at + hop ).yz + texture( Last, at - hop ).yz + texture( Last, at + vec2( hop.x, -hop.y ) ).yz + texture( Last, at + vec2( -hop.x, hop.y ) ).yz );
		hop *= 3.4;
		float wide = 0.25 * ( texture( Last, at + vec2( hop.x, 0.0 ) ).z + texture( Last, at - vec2( hop.x, 0.0 ) ).z + texture( Last, at + vec2( 0.0, hop.y ) ).z + texture( Last, at - vec2( 0.0, hop.y ) ).z );
		color = vec4( burn, max( 1.0 - exp( -0.05 * max( light - 2.5, 0.0 ) ), 0.92 * near.x ), max( 1.0 - exp( -light / 8.0 ), 0.985 * mix( near.y, wide, 0.7 ) ), 1.0 );
	}
}
