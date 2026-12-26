#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
// @sim 720x944 f32 linear clamp x1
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

const float PI = 3.14159265;

// ---------------------------------------------------------------- the still life (the same text as in 01_sinogram.glsl)
const int N = 17;
vec2 gc[ N ];//Where each soft body is,
vec2 gs[ N ];//how wide it is along its own two axes,
vec2 gx[ N ];//the direction of its first axis,
float ga[ N ];//and how bright.

float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float wander( float t, uint seed )
{
	float i = floor( t ), f = t - i;
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( hash( uint( i ) + seed * 7919U ), hash( uint( i ) + 1U + seed * 7919U ), f );
}
// An unseen hand moves each thing to a new place now and then, slowly, by chance.
float slide( uint seed, float period, float t )
{
	float k = floor( t / period ), f = smoothstep( 0.72, 1.0, t / period - k );
	return mix( hash( uint( k ) + seed * 104729U ), hash( uint( k ) + 1U + seed * 104729U ), f ) - 0.5;
}
void put( int i, vec2 c, vec2 s, float turn, float a ) { gc[ i ] = c; gs[ i ] = s; gx[ i ] = vec2( cos( turn ), sin( turn ) ); ga[ i ] = a; }
void lean( int from, int to, vec2 pivot, float a )
{
	float c = cos( a ), s = sin( a );
	for( int i = from; i <= to; ++i )
	{
		vec2 d = gc[ i ] - pivot;
		gc[ i ] = pivot + vec2( c * d.x - s * d.y, s * d.x + c * d.y );
		gx[ i ] = vec2( c * gx[ i ].x - s * gx[ i ].y, s * gx[ i ].x + c * gx[ i ].y );
	}
}
void scene( float t )
{
	put( 0, vec2( 0.0, -0.45 ), vec2( 0.80, 0.008 ), 0.0, 0.42 );//The table.
	//The bowl rocks on its foot with the low notes.
	vec2 foot = vec2( -0.30 + 0.20 * slide( 1U, 163.0, t ), -0.44 ), open = foot + vec2( 0.0, 0.205 );
	put( 1, open, vec2( 0.20, 0.008 ), 0.0, 0.75 );
	for( int j = 0; j < 5; ++j )
	{
		float a = radians( 207.0 + 31.5 * float( j ) );
		put( 2 + j, open + vec2( 0.205 * cos( a ), 0.19 * sin( a ) ), vec2( 0.062, 0.010 ), atan( 0.19 * cos( a ), -0.205 * sin( a ) ), 0.75 );
	}
	put( 7, open + vec2( 0.0, -0.085 ), vec2( 0.115, 0.045 ), 0.0, 0.20 );
	lean( 1, 7, foot, 0.016 * sin( 0.71 * t ) + 0.085 * Bass * sin( 6.9 * t ) );
	//The bottle sways with the middle of the sound.
	vec2 base = vec2( 0.22 + 0.16 * slide( 2U, 131.0, t ), -0.44 );
	put( 8, base + vec2( 0.0, 0.19 ), vec2( 0.070, 0.145 ), 0.0, 0.50 );
	put( 9, base + vec2( 0.0, 0.375 ), vec2( 0.046, 0.040 ), 0.0, 0.50 );
	put( 10, base + vec2( 0.0, 0.49 ), vec2( 0.020, 0.080 ), 0.0, 0.62 );
	put( 11, base + vec2( 0.0, 0.595 ), vec2( 0.030, 0.016 ), 0.0, 0.75 );
	lean( 8, 11, base, 0.010 * sin( 0.93 * t + 1.0 ) + 0.055 * Mids * sin( 11.3 * t ) );
	//The egg trembles with the highs.
	put( 12, vec2( 0.60 + 0.12 * slide( 3U, 97.0, t ), -0.383 ), vec2( 0.082, 0.060 ), 0.22 + 0.10 * Highs * sin( 23.0 * t ), 0.78 );
	//The candle: only its flame never keeps still.
	vec2 stick = vec2( -0.72 + 0.10 * slide( 4U, 211.0, t ), -0.44 );
	vec2 flame = stick + vec2( 0.016 * ( wander( 3.1 * t, 5U ) - 0.5 ) + 0.03 * Highs * sin( 31.0 * t ), 0.262 + 0.012 * ( wander( 2.3 * t, 6U ) - 0.5 ) );
	put( 13, stick + vec2( 0.0, 0.10 ), vec2( 0.021, 0.095 ), 0.0, 0.55 );
	put( 14, flame, vec2( 0.019, 0.048 ), 0.0, 1.0 );
	put( 15, flame, vec2( 0.070, 0.090 ), 0.0, 0.10 );
	//A moon crosses the window in eight minutes.
	float cross = fract( t / 480.0 + 0.30 );
	put( 16, vec2( -0.74 + 1.48 * cross, 0.46 + 0.14 * sin( PI * cross ) ), vec2( 0.082 ), 0.0, 0.42 * smoothstep( 0.0, 0.08, cross ) * smoothstep( 1.0, 0.92, cross ) );
}

// The picture squeezed onto a line of direction n: what a raster shows when it has collapsed onto that line.
float squeezed( float s, vec2 n )
{
	float sum = 0.0;
	for( int i = 0; i < N; ++i )
	{
		float along = dot( n, gx[ i ] ), across = dot( n, vec2( -gx[ i ].y, gx[ i ].x ) );
		float var = gs[ i ].x * gs[ i ].x * along * along + gs[ i ].y * gs[ i ].y * across * across, d = s - dot( gc[ i ], n );
		sum += ga[ i ] * 2.5066 * gs[ i ].x * gs[ i ].y * inversesqrt( var ) * exp( -0.5 * d * d / var );
	}
	return sum;
}
// A bell curve after the ramp filter of tomography, in closed form (the derivative of Dawson's function, fitted to 0.6 %).
float ramp( float z )
{
	float z2 = z * z;
	return -z2 / ( 2.0 * z2 * z2 - 3.0 * z2 + 6.0 ) + exp( -z2 ) * ( 1.0 + z2 * ( -0.87283 + z2 * ( 0.28187 - 0.07582 * z2 ) ) );
}
// The squeezed picture, sharpened so that smearing it back across the tube rebuilds the picture.
float sharpened( float s, vec2 n )
{
	float sum = 0.0;
	for( int i = 0; i < N; ++i )
	{
		float along = dot( n, gx[ i ] ), across = dot( n, vec2( -gx[ i ].y, gx[ i ].x ) );
		float var = gs[ i ].x * gs[ i ].x * along * along + gs[ i ].y * gs[ i ].y * across * across, d = s - dot( gc[ i ], n );
		sum += ga[ i ] * gs[ i ].x * gs[ i ].y / var * ramp( d * inversesqrt( 2.0 * var ) );
	}
	return sum;
}

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heard( int age, int row ) { return texelFetch( Sound, ivec2( ( head() - age + 128 ) % 64, row ), 0 ).r; }
// Every pitch has its own distance from the centre of the tube: low notes far out, high notes near the middle.
float reach( int row ) { return 0.95 - 0.87 * float( row - 3 ) / 28.0; }

const float FINE = 0.0065, GAIN = 2.6;
// The newest sound, fed into the line as if it were picture: sharpened, ready to be smeared back.
float soundSharpened( float s )
{
	float sum = 0.0;
	for( int r = 3; r < 32; ++r )
	{
		float a = 0.5 * ( heard( 0, r ) + heard( 1, r ) );
		if( a > 0.004 )
			sum += a * ( ramp( ( s - reach( r ) ) / ( 1.4142 * FINE ) ) + ramp( ( s + reach( r ) ) / ( 1.4142 * FINE ) ) );
	}
	return GAIN * sum;
}
float soundSqueezed( float s )
{
	float sum = 0.0;
	for( int r = 3; r < 32; ++r )
	{
		float a = 0.5 * ( heard( 0, r ) + heard( 1, r ) ), d = abs( s ) - reach( r );
		sum += a * exp( -d * d / 0.00016 );
	}
	return 0.9 * sum;
}

void main()
{
	ivec2 px = ivec2( gl_FragCoord.xy );
	vec4 old = texelFetch( Last, px, 0 ), reg = texelFetch( Last, ivec2( 0, 0 ), 0 );
	bool started = reg.a > 0.5;
	float angle = started ? reg.x : 0.35, loud = started ? reg.y : 0.0, calm = started ? reg.z : 0.0;
	vec2 n = vec2( cos( angle ), sin( angle ) );
	color = vec4( 0.0 );

	if( px.y == 0 )
	{
		//The registers. Loudness follows the sound in half a second and lets go in two; calm grows only in long silence.
		float now = 0.0;
		for( int age = 0; age < 6; ++age )
			for( int r = 2; r < 32; r += 2 )
				now += heard( age, r );
		now /= 90.0;
		loud += ( now - loud ) * ( now > loud ? 0.035 : 0.008 );
		float quiet = 1.0 - smoothstep( 0.004, 0.03, loud );
		calm += ( quiet - calm ) * ( quiet > calm ? 1.0 / 1500.0 : 1.0 / 200.0 );
		//Half a turn takes 13 seconds, 8.5 when it is loud, 26 after long silence. The steps add up; time is never multiplied by sound.
		float period = mix( mix( 13.0, 8.5, smoothstep( 0.02, 0.30, loud ) ), 26.0, calm );
		color = vec4( mod( angle + PI / ( 60.0 * period ), 2.0 * PI ), loud, calm, min( reg.a + 1.0, 1.0e6 ) );
	}
	else if( px.y == 1 )
	{
		//A camera picture, when there is one: squeezed onto the line by adding it up along 40 points, and sharpened with 17 taps.
		float q = 0.0;
		ivec2 size = ivec2( 1 );
		if( size.x > 8 )
		{
			float s = ( float( px.x ) + 0.5 ) / 360.0 - 1.0;
			vec2 fit = 0.5 * vec2( min( 1.0, float( size.y ) / float( size.x ) ), min( 1.0, float( size.x ) / float( size.y ) ) );
			const float d = 1.0 / 72.0;
			for( int k = -15; k <= 15; ++k )
			{
				if( k != 0 && ( k & 1 ) == 0 )
					continue;
				float weight = k == 0 ? 0.25 : -1.0 / ( 9.8696 * float( k * k ) ), sk = s - float( k ) * d, line = 0.0;
				for( int j = 0; j < 40; ++j )
				{
					vec2 at = sk * n + ( ( float( j ) + 0.5 ) / 20.0 - 1.0 ) * vec2( -n.y, n.x );
					float r2 = dot( at, at );
					if( r2 < 1.0 )
						line += dot( vec4( 0.0 ).rgb, vec3( 0.2126, 0.7152, 0.0722 ) ) * smoothstep( 1.0, 0.6, r2 );
				}
				q += weight * line / 20.0;
			}
			q *= PI / d;
		}
		color = vec4( q, angle, 0.0, 1.0 );
	}
	else if( px.y >= 16 && px.y < 208 )
	{
		//The sinogram. The two ends of the line write the two columns they point at; the rest fades over a minute.
		float at = ( float( px.x ) + 0.5 ) / 720.0 * 2.0 * PI, s = ( float( px.y - 16 ) + 0.5 ) / 96.0 - 1.0;
		float near = abs( mod( at - angle + PI, 2.0 * PI ) - PI ), far = abs( mod( at - angle, 2.0 * PI ) - PI );
		color = vec4( old.x * ( 1.0 - 1.0 / 4200.0 ), 0.0, 0.0, 1.0 );
		if( min( near, far ) < 0.0052 )
		{
			scene( Time );
			float side = near < far ? 1.0 : -1.0;
			color.x = squeezed( side * s, n ) + soundSqueezed( s );
		}
	}
	else if( px.y >= 224 )
	{
		//The plate. Each frame the sharpened line is smeared straight across it and added to what was there.
		vec2 p = ( vec2( px ) + 0.5 - vec2( 360.0, 584.0 ) ) / 360.0;
		float newest = 0.0;
		if( dot( p, p ) < 1.08 )
		{
			scene( Time );
			float s = dot( p, n );
			newest = sharpened( s, n ) + soundSharpened( s );
			vec4 row = texelFetch( Last, ivec2( 0, 1 ), 0 );
			if( row.a > 0.5 && ivec2( 1 ).x > 8 )
			{
				float x = ( dot( p, vec2( cos( row.y ), sin( row.y ) ) ) + 1.0 ) * 360.0 - 0.5;
				int x0 = clamp( int( floor( x ) ), 0, 718 );
				newest += 0.8 * mix( texelFetch( Last, ivec2( x0, 1 ), 0 ).x, texelFetch( Last, ivec2( x0 + 1, 1 ), 0 ).x, clamp( x - float( x0 ), 0.0, 1.0 ) );
			}
		}
		//It remembers for 30 seconds, for 16 when it is loud, for 90 after long silence: always more than two half turns, so that
		//every direction weighs nearly the same. At the very start it simply averages what it has.
		float memory = mix( mix( 30.0, 16.0, smoothstep( 0.02, 0.30, loud ) ), 90.0, calm );
		color = vec4( started ? mix( old.x, newest, max( 1.0 / ( 60.0 * memory ), 1.0 / ( reg.a + 1.0 ) ) ) : 0.0, newest, 0.0, 1.0 );
	}
}
