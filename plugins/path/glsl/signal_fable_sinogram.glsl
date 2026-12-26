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

const float PI = 3.14159265;
const float RADIUS = 0.385;//The tube's radius as a share of the picture's height.

// ---------------------------------------------------------------- the still life (the same text as in 01_sinogram.sim.glsl)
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

const float FINE = 0.0065;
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

// Without the memory of the simulation pass there is nothing to add the lines up in. Then the still life is drawn as it is,
// a little dimmed, with the smears of the last four lines over it: a picture of the method, not the method itself.
float direct( vec2 p )
{
	float sum = 0.0;
	for( int i = 0; i < N; ++i )
	{
		vec2 d = p - gc[ i ], q = vec2( dot( d, gx[ i ] ), dot( d, vec2( -gx[ i ].y, gx[ i ].x ) ) ) / gs[ i ];
		sum += ga[ i ] * exp( -0.5 * dot( q, q ) );
	}
	return sum;
}
float rebuilt( vec2 p, float angle )
{
	float sum = 0.75 * direct( p );
	for( int k = 0; k < 4; ++k )
	{
		float a = angle - 0.07 * float( k );
		vec2 m = vec2( cos( a ), sin( a ) );
		sum += 0.012 * exp( -0.6 * float( k ) ) * clamp( sharpened( dot( p, m ), m ), -4.0, 8.0 );
	}
	return sum;
}
// And the last second of sound: sixty-four strokes, each at the direction the line had when the sound arrived.
float fan( vec2 p, float angle )
{
	float sum = 0.0;
	for( int age = 0; age < 64; ++age )
	{
		float a = angle - float( age ) * PI / 780.0, s = abs( p.x * cos( a ) + p.y * sin( a ) );
		int row = int( 3.5 + ( 0.95 - s ) * 28.0 / 0.87 );
		if( row >= 3 && row < 32 )
		{
			float d = s - reach( row );
			sum += heard( age, row ) * ramp( d / ( 1.4142 * FINE ) );//Sharpened, so that strokes cancel where they do not agree.
		}
	}
	return 0.05 * sum;
}

float grain( vec2 at ) { return hash( uint( at.x ) * 1973U + uint( at.y ) * 9277U + uint( mod( Time, 64.0 ) * 60.0 ) * 26699U ); }

void main()
{
	float unit = RADIUS * Size.y, pixel = 1.0 / unit;
	vec2 p = ( uv - 0.5 ) * Size / unit;
	bool live = textureSize( State, 0 ).x > 8;
	vec4 reg = live ? texelFetch( State, ivec2( 0, 0 ), 0 ) : vec4( 0.0 );
	float angle = live ? reg.x : mod( 0.35 + Time * PI / 13.0, 2.0 * PI );
	vec2 n = vec2( cos( angle ), sin( angle ) );
	float rho = length( p ), s = dot( p, n ), off = abs( dot( p, vec2( -n.y, n.x ) ) );
	if( !live )
		scene( Time );
	vec3 c = vec3( 0.0 );

	// ---- the plate inside the tube
	if( rho < 1.0 + pixel )
	{
		float built, newest;
		if( live )
		{
			vec4 v = texture( State, ( vec2( 360.0, 584.0 ) + 360.0 * p ) / vec2( 720.0, 944.0 ) );
			built = v.x;
			newest = v.y;
		}
		else
		{
			built = rebuilt( p, angle ) + fan( p, angle );
			newest = sharpened( s, n );
		}
		//A radar phosphor: what has just been written is blue-white, what stays is amber turning pale green where it is strong.
		float glow = 1.0 - exp( -2.3 * max( built, 0.0 ) ), dip = clamp( -2.5 * built, 0.0, 1.0 );
		vec3 stays = mix( vec3( 0.95, 0.50, 0.12 ), vec3( 0.86, 0.98, 0.80 ), smoothstep( 0.05, 0.80, glow ) );
		vec3 plate = vec3( 0.011, 0.014, 0.013 ) * ( 1.0 - 0.75 * dip ) + stays * glow;
		plate += vec3( 0.45, 0.70, 1.0 ) * min( 0.022 * max( newest, 0.0 ), 0.35 );
		plate *= 1.0 - 0.30 * rho * rho;
		plate += vec3( 0.020, 0.024, 0.030 ) * exp( -dot( p - vec2( -0.42, 0.52 ), p - vec2( -0.42, 0.52 ) ) / 0.07 );
		c = plate * smoothstep( 1.0 + pixel, 1.0 - pixel, rho );
	}

	// ---- the ring that keeps the lines of the last turn
	const float INNER = 1.065, OUTER = 1.295;
	if( rho > INNER - 2.0 * pixel && rho < OUTER + 2.0 * pixel )
	{
		float t = ( rho - 0.5 * ( INNER + OUTER ) ) / ( 0.5 * ( OUTER - INNER ) ), at = atan( p.y, p.x );
		if( at < 0.0 )
			at += 2.0 * PI;
		float v;
		if( live )
			v = texture( State, vec2( at / ( 2.0 * PI ), ( 16.0 + ( clamp( t, -1.0, 1.0 ) + 1.0 ) * 96.0 ) / 944.0 ) ).x;
		else
		{
			v = squeezed( t, vec2( cos( at ), sin( at ) ) );
			float behind = min( mod( angle - at, 2.0 * PI ), mod( angle - at + PI, 2.0 * PI ) ) * 780.0 / PI;//Frames since the line was here.
			int row = int( 3.5 + ( 0.95 - abs( t ) ) * 28.0 / 0.87 );
			if( behind < 63.0 && row >= 3 && row < 32 )
			{
				float d = abs( t ) - reach( row );
				v += 0.9 * heard( int( behind ), row ) * exp( -d * d / 0.00016 );
			}
		}
		float inside = smoothstep( INNER - pixel, INNER + pixel, rho ) * smoothstep( OUTER + pixel, OUTER - pixel, rho );
		c += inside * ( vec3( 1.0, 0.62, 0.22 ) * 0.66 * pow( 1.0 - exp( -2.0 * v ), 1.5 ) + vec3( 0.012, 0.010, 0.008 ) );
		float edge = min( abs( rho - INNER ), abs( rho - OUTER ) );
		c += vec3( 0.20, 0.16, 0.10 ) * smoothstep( 1.4 * pixel, 0.0, edge );
	}
	//The glass edge of the tube, and a little of its light on the wall behind.
	c += vec3( 0.10, 0.12, 0.13 ) * smoothstep( 1.5 * pixel, 0.0, abs( rho - 1.0 ) );
	c += vec3( 0.010, 0.012, 0.016 ) * exp( -2.2 * max( rho - OUTER, 0.0 ) ) * step( OUTER, rho );

	// ---- the line
	if( off < 0.30 )
	{
		float along = 0.0;
		if( abs( s ) < 1.0 )
		{
			if( live )
				along = texture( State, vec2( mod( angle - 0.0045, 2.0 * PI ) / ( 2.0 * PI ), ( 16.0 + ( s + 1.0 ) * 96.0 ) / 944.0 ) ).x;
			else
				along = squeezed( s, n ) + soundSqueezed( s );
		}
		float strength = abs( s ) < 1.0 ? 0.30 + 1.5 * ( 1.0 - exp( -0.8 * along ) ) : abs( s ) < OUTER ? 0.75 : 0.55 * exp( -1.0 * ( abs( s ) - OUTER ) );
		float width = max( 1.5 * pixel, 0.0042 );
		float core = exp( -off * off / ( width * width ) ), halo = 0.16 * exp( -off / 0.030 ) + 0.035 * exp( -off / 0.11 );
		c += vec3( 0.80, 0.91, 1.0 ) * strength * ( core + halo );
	}

	//Encode once, then a little noise in the last bit so that the dark gradients do not band.
	color = vec4( pow( clamp( c, 0.0, 1.0 ), vec3( 1.0 / 2.2 ) ) + ( grain( gl_FragCoord.xy ) - 0.5 ) / 255.0, 1.0 );
}
