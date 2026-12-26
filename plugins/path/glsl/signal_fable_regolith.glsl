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
const float ZOOM = 1.9;//How much larger the moon is drawn when the view is close to the edge of the day.
const float EDGE = 1.5321;//The map reaches 100 degrees from the middle of the near side: 2 sin( 50 degrees ).
const int SLOTS = 16, SLOT0 = 8;
const float MARE = -0.46;//How dark lava is.
const vec3 SUNLIGHT = vec3( 1.0, 0.985, 0.955 ), EARTHLIGHT = vec3( 0.50, 0.68, 1.0 );

float sq( float v ) { return v * v; }
float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float hash2( ivec2 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + 0x9e3779b9U ); }
float hash3( ivec3 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + uint( p.z ) * 26699U + 0x9e3779b9U ); }
float grain3( vec3 p )
{
	ivec3 i = ivec3( floor( p ) );
	vec3 f = p - floor( p );
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( mix( mix( hash3( i ), hash3( i + ivec3( 1, 0, 0 ) ), f.x ), mix( hash3( i + ivec3( 0, 1, 0 ) ), hash3( i + ivec3( 1, 1, 0 ) ), f.x ), f.y ),
		mix( mix( hash3( i + ivec3( 0, 0, 1 ) ), hash3( i + ivec3( 1, 0, 1 ) ), f.x ), mix( hash3( i + ivec3( 0, 1, 1 ) ), hash3( i + ivec3( 1, 1, 1 ) ), f.x ), f.y ), f.z );
}
// The same smooth chance together with its slope: the slope in xyz, the value in w.
vec4 noised( vec3 p )
{
	ivec3 i = ivec3( floor( p ) );
	vec3 f = p - floor( p ), u = f * f * ( 3.0 - 2.0 * f ), du = 6.0 * f * ( 1.0 - f );
	float a = hash3( i ), b = hash3( i + ivec3( 1, 0, 0 ) ), c = hash3( i + ivec3( 0, 1, 0 ) ), d = hash3( i + ivec3( 1, 1, 0 ) );
	float e = hash3( i + ivec3( 0, 0, 1 ) ), f1 = hash3( i + ivec3( 1, 0, 1 ) ), g = hash3( i + ivec3( 0, 1, 1 ) ), h = hash3( i + ivec3( 1, 1, 1 ) );
	float k1 = b - a, k2 = c - a, k3 = e - a, k4 = a - b - c + d, k5 = a - c - e + g, k6 = a - b - e + f1, k7 = -a + b + c - d + e - f1 - g + h;
	return vec4( du * vec3( k1 + k4 * u.y + k6 * u.z + k7 * u.y * u.z, k2 + k5 * u.z + k4 * u.x + k7 * u.z * u.x, k3 + k6 * u.x + k5 * u.y + k7 * u.x * u.y ),
		a + k1 * u.x + k2 * u.y + k3 * u.z + k4 * u.x * u.y + k5 * u.y * u.z + k6 * u.z * u.x + k7 * u.x * u.y * u.z );
}
float fill( float d, float pixel ) { return clamp( 0.5 - d / pixel, 0.0, 1.0 ); }

// ---------------------------------------------------------------- the map and the sun (the same text as in 03_regolith.sim.glsl)
// m is a place on the map (0 in the middle of the near side), b the same place on the moon: a unit vector whose z points at
// the viewer. The map keeps areas true, so a place drawn by chance on the map is drawn by chance on the moon.
vec3 unmap( vec2 m ) { float q = min( dot( m, m ), 3.9 ); return vec3( m * sqrt( 1.0 - 0.25 * q ), 1.0 - 0.5 * q ); }
vec2 tomap( vec3 b ) { return b.xy * sqrt( 2.0 / ( 1.0 + max( b.z, -0.9 ) ) ); }
// Two directions along the ground at n, at right angles.
void ground( vec3 n, out vec3 e1, out vec3 e2 )
{
	float a = 1.0 / ( 1.0 + max( n.z, -0.9 ) ), k = -n.x * n.y * a;
	e1 = vec3( 1.0 - n.x * n.x * a, k, -n.x );
	e2 = vec3( k, 1.0 - n.y * n.y * a, -n.y );
}
// Where the sun stands, seen from the moon's own ground. One lunation takes six minutes; it begins as a young crescent,
// lit from the left. The sun keeps 20 degrees above the moon's equator, so the light always falls from above (a bowl then
// reads as a bowl), the full moon keeps a line of shadow at its foot and the new moon a thread of light on its head.
vec3 sun( float clock )
{
	float a = 3.962 + 2.0 * PI * clock / 360.0;
	return vec3( 0.940 * sin( a ), 0.342, 0.940 * cos( a ) );
}
// The magnet. Held notes are a magnet at the tube. They pull the light
// sideways, more at one latitude and less at another, so the edge of the day bends into a slow curve and straightens
// again when the notes let go.
vec3 pulled( vec3 s, vec3 b, float held, float clock )
{
	return normalize( s + 0.30 * held * sin( 2.6 * b.y + 0.05 * clock ) * normalize( cross( vec3( 0.0, 1.0, 0.0 ), s ) ) );
}

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heard( int age, int row ) { return texelFetch( Sound, ivec2( ( head() - age + 128 ) % 64, clamp( row, 0, 31 ) ), 0 ).r; }

// ---------------------------------------------------------------- the sky
// A few steady stars. They drift very slowly, so that now and then one goes out behind the dark limb.
vec3 stars( vec2 at, float clock, float unit )
{
	const float CELL = 0.085;
	vec2 q = ( at + vec2( clock * 128.0 * CELL / 3600.0, 0.0 ) ) / CELL;
	ivec2 cell = ivec2( floor( q ) );
	uint k = uint( cell.x & 63 ) * 1973U + uint( cell.y & 63 ) * 9277U + 77U;
	if( hash( k ) > 0.15 )
		return vec3( 0.0 );
	vec2 d = ( q - floor( q ) - 0.15 - 0.70 * vec2( hash( k + 1U ), hash( k + 2U ) ) ) * CELL * unit;//In pixels.
	float bright = 0.05 + pow( hash( k + 3U ), 5.0 ), wide = ( 0.65 + 0.8 * sqrt( bright ) ) * max( unit / 1080.0, 0.7 );
	return mix( vec3( 0.72, 0.84, 1.0 ), vec3( 1.0, 0.90, 0.74 ), hash( k + 4U ) ) * 1.4 * bright * exp( -dot( d, d ) / ( 2.0 * wide * wide ) );
}

// ---------------------------------------------------------------- the face without a memory
// Depth, height of the rim and flatness of the floor for a crater of radius R (the same as in the simulation pass).
vec3 shape( float R )
{
	float deep = 0.34 * R / pow( 1.0 + sq( sq( R / 0.03 ) ), 0.1625 ), big = smoothstep( 0.03, 0.12, R );
	return vec3( deep, deep * mix( 0.22, 0.30, big ), mix( 2.0, 3.2, big ) );
}
// A fixed face: four sizes of craters laid out by chance, a few crisp, most worn, and soft dark plains that have drowned
// some. It gives the slope of the ground, its tone, and how much of the sun a place sees. Without the map there are no
// thrown shadows: the ground only turns away from the light.
void face( vec3 b, vec2 m, vec3 s, out vec3 slope, out float tone, out float seen )
{
	const mat3 SKEW = mat3( 0.36, 0.48, -0.8, -0.8, 0.6, 0.0, 0.48, 0.64, 0.6 );
	vec3 q3 = SKEW * b, bent = q3 + 0.45 * vec3( grain3( 2.1 * q3 + 1.0 ), grain3( 2.1 * q3 + 7.0 ), grain3( 2.1 * q3 + 13.0 ) );
	float plain = smoothstep( 0.52, 0.62, 0.5 * grain3( 1.5 * bent + 3.7 ) + 0.3 * grain3( 3.3 * bent + 1.2 ) + 0.2 * grain3( 7.1 * bent ) );
	slope = vec3( 0.0 );
	tone = 0.9 * MARE * plain + 0.16 * ( grain3( 1.9 * bent + 11.0 ) - 0.5 ) + 0.10 * ( grain3( 4.3 * q3 + 5.0 ) - 0.5 );
	seen = smoothstep( -0.03, 0.05, dot( b, s ) );
	for( int o = 0; o < 4; ++o )
	{
		float size = 0.56 * pow( 0.5, float( o ) );
		ivec2 cell = ivec2( floor( m / size ) );
		for( int j = 0; j < 9; ++j )
		{
			ivec2 at = cell + ivec2( j % 3 - 1, j / 3 - 1 );
			uint q = uint( at.x + 256 ) * 1973U + uint( at.y + 256 ) * 9277U + uint( o ) * 26699U;
			if( hash( q ) > 0.72 )
				continue;
			float R = size * ( 0.11 + 0.27 * sq( hash( q + 3U ) ) );
			vec3 u = b - unmap( ( vec2( at ) + 0.5 + 0.8 * ( vec2( hash( q + 1U ), hash( q + 2U ) ) - 0.5 ) ) * size );
			float x = length( u ) / R;
			if( x > 2.6 )
				continue;
			float worn = sqrt( hash( q + 4U ) ), level = mix( 2.0, 4.0, smoothstep( 0.03, 0.12, R ) ), wide = mix( 0.12, 0.45, worn );
			float deep = shape( R ).x * mix( 0.85, 0.15, worn ) * ( 1.0 - 0.8 * plain * worn ), bowl = pow( x / 0.82, level );
			float steep = deep * ( level / max( x, 1.0e-3 ) * bowl * exp( -bowl ) - 0.56 * ( x - 1.12 ) / ( wide * wide ) * exp( -sq( ( x - 1.12 ) / wide ) ) );
			slope += steep / R * normalize( u - dot( u, b ) * b + 1.0e-7 );
			tone += 0.25 * sq( 1.0 - worn ) * ( 1.0 - plain ) / ( 1.0 + x * x * x );
		}
	}
}

// The grain of the regolith, finer than the map can hold: a roughness of two sizes and, in two sizes, old pits worn to
// soft dimples. It lies on ground that has lain open for long; fresh rock and lava have buried it. `fine` is the size of
// a pixel on the ground, in radians. The answer is a slope, to be added to the slope of the map.
vec3 regolith( vec3 b, vec2 m, float fine, float old )
{
	vec3 slope = 0.075 * smoothstep( 1.2, 3.0, 1.0 / ( 150.0 * fine ) ) * noised( 150.0 * b ).xyz + 0.065 * smoothstep( 1.2, 3.0, 1.0 / ( 61.0 * fine ) ) * noised( 61.0 * b + 17.0 ).xyz;
	for( int o = 0; o < 2; ++o )
	{
		float CELL = o == 0 ? 0.036 : 0.015, show = old * smoothstep( 0.8, 2.0, 0.11 * CELL / fine );
		if( show <= 0.0 )
			continue;
		ivec2 cell = ivec2( floor( m / CELL ) );
		for( int j = 0; j < 9; ++j )
		{
			ivec2 at = cell + ivec2( j % 3 - 1, j / 3 - 1 );
			uint q = uint( at.x + 512 ) * 1973U + uint( at.y + 512 ) * 9277U + uint( o ) * 26699U + 5U;
			if( hash( q ) > 0.75 )
				continue;
			vec3 u = b - unmap( ( vec2( at ) + vec2( hash( q + 1U ), hash( q + 2U ) ) ) * CELL );
			float R = CELL * min( 0.065 * pow( hash( q + 3U ) + 0.02, -0.55 ), 0.34 ), x2 = dot( u, u ) / ( R * R );
			if( x2 > 5.0 )
				continue;
			float steep = ( 0.10 + 0.30 * hash( q + 4U ) ) * ( 2.6 * exp( -1.3 * x2 ) - 0.27 * exp( -0.45 * x2 ) );
			slope += show * steep * ( u - dot( u, b ) * b ) / R;
		}
	}
	return slope;
}

// Without a memory the sound only sparks: each pitch that jumps flashes once, at a place drawn by chance.
float sparks( vec3 b )
{
	float sum = 0.0, frame = floor( Time * 60.0 + 0.5 );
	for( int r = 3; r < 32; ++r )
		for( int e = 0; e < 2; ++e )
		{
			float epoch = floor( frame / 32.0 ) - float( e );
			uint q = uint( mod( epoch, 65536.0 ) ) * 9781U + uint( r ) * 6271U;
			float turn = 2.0 * PI * hash( q + 1U );
			vec3 c = unmap( 1.26 * sqrt( hash( q ) ) * vec2( cos( turn ), sin( turn ) ) );
			float d2 = dot( b - c, b - c );
			if( d2 > 0.0012 )
				continue;
			for( int f = 0; f < 32; ++f )
			{
				int age = int( frame - epoch * 32.0 ) - f;
				if( age < 0 || age > 30 )
					continue;
				float rise = heard( age, r ) - heard( age + 1, r );
				if( rise > 0.25 && rise > heard( age, r - 1 ) - heard( age + 1, r - 1 ) )
					sum += exp( -float( age ) / 5.0 ) * exp( -d2 / 0.00004 );
			}
		}
	return sum;
}

float grain( vec2 at ) { return hash( uint( at.x ) * 1973U + uint( at.y ) * 9277U + uint( mod( Time, 64.0 ) * 60.0 ) * 26699U ); }

void main()
{
	bool live = textureSize( State, 0 ).x > 8;
	vec4 reg = live ? texelFetch( State, ivec2( 0, 0 ), 0 ) : vec4( 0.0 );
	float clock = live ? reg.x : mod( Time, 3600.0 );
	//The moon fills 85 % of the height and sits left of the middle; on a narrow screen it shrinks and moves to the middle.
	float unit = min( Size.y, Size.x / 1.15 ), radius = 0.425 * unit;
	float aside = clamp( 0.5 * Size.x - 1.18 * radius, 0.0, 0.27 * unit );
	vec3 s = sun( clock );
	//The moon nods a little, as the real one does: at times a strip beyond the mean limb comes into view.
	float nodX = 0.115 * sin( 2.0 * PI * clock * 41.0 / 3600.0 ), nodY = 0.095 * sin( 2.0 * PI * clock * 29.0 / 3600.0 + 1.3 );
	mat3 nod = mat3( cos( nodX ), 0.0, -sin( nodX ), 0.0, 1.0, 0.0, sin( nodX ), 0.0, cos( nodX ) ) * mat3( 1.0, 0.0, 0.0, 0.0, cos( nodY ), sin( nodY ), 0.0, -sin( nodY ), cos( nodY ) );
	vec3 eye = nod * vec3( 0.0, 0.0, 1.0 );
	//The earth is full when the moon is new, and its light is never quite steady: weather passes over it.
	float weather = clock / 23.0, cloud = fract( weather );
	float earth = ( 0.5 - 0.5 * dot( s, eye ) ) * ( 0.7 + 0.6 * mix( hash( uint( floor( weather ) ) + 911U ), hash( uint( floor( weather ) ) + 912U ), cloud * cloud * ( 3.0 - 2.0 * cloud ) ) );
	//The view goes slowly in to the edge of the day, where the relief is read, stays, and comes back: once in 150 seconds.
	//Close by, the edge of the day lies across the middle of the picture: lit relief on one side, the night in earthlight on
	//the other. The view keeps to the edge as it travels, and wanders slowly along it.
	float near = smoothstep( 0.15, 0.85, 0.5 - 0.5 * cos( 2.0 * PI * ( clock - 20.0 ) / 150.0 ) );
	vec3 edge = normalize( eye - dot( eye, s ) * s );//The place on the edge of the day that is nearest to us.
	float along = 0.30 * sin( 2.0 * PI * ( clock - 20.0 ) / 75.0 );
	edge = ( cos( along ) * edge + sin( along ) * normalize( cross( s, edge ) ) ) * nod;
	radius *= 1.0 + ZOOM * near;
	float pixel = 1.0 / radius;
	vec2 middle = mix( vec2( 0.5 * Size.x - aside, 0.5 * Size.y ), 0.5 * Size - radius * edge.xy * min( 1.0, 0.85 / max( length( edge.xy ), 1.0e-4 ) ), near );
	//The eye that has come close to the dark side opens: there the earthlight never falls below a dim glow.
	earth = max( earth, 0.9 * near );
	vec2 p = ( uv * Size - middle ) / radius;
	float magnet = live ? texelFetch( State, ivec2( 1, 0 ), 0 ).x : 0.0;
	if( !live )
	{
		for( int row = 3; row < 32; ++row )
			magnet += min( min( heard( 0, row ), heard( 13, row ) ), min( heard( 26, row ), heard( 39, row ) ) ) / 29.0;
		magnet = smoothstep( 0.02, 0.12, magnet );
	}

	vec3 c = stars( ( uv * Size - 0.5 * Size ) / unit, clock, unit );
	float r = length( p );
	if( r < 1.0 + pixel )
	{
		vec3 n = r < 1.0 ? vec3( p, sqrt( 1.0 - r * r ) ) : vec3( p / r, 0.0 );
		vec3 b = nod * n, e1, e2, slope;
		vec3 day = pulled( s, b, magnet, clock );
		ground( b, e1, e2 );
		float tone, age = 1.0, seen, sparkle = 0.0;
		float limb = smoothstep( 0.0, 0.22, n.z );//Near the limb a pixel covers too much ground for detail: let it fade.
		if( live )
		{
			float size = float( textureSize( State, 0 ).y ), scale = ( 0.5 * size - 3.0 ) / EDGE;
			vec4 g = texture( State, ( tomap( b ) * scale + 0.5 * size ) / size );
			float reach = max( 1.0 / scale, 0.6 * pixel / max( n.z, 0.1 ) );
			float east = texture( State, ( tomap( normalize( b + reach * e1 ) ) * scale + 0.5 * size ) / size ).x, west = texture( State, ( tomap( normalize( b - reach * e1 ) ) * scale + 0.5 * size ) / size ).x;
			float north = texture( State, ( tomap( normalize( b + reach * e2 ) ) * scale + 0.5 * size ) / size ).x, south = texture( State, ( tomap( normalize( b - reach * e2 ) ) * scale + 0.5 * size ) / size ).x;
			slope = ( ( east - west ) * e1 + ( north - south ) * e2 ) / ( 2.0 * reach );
			tone = g.y;
			age = g.z;
			seen = clamp( 1.0 - g.w / 0.0005, 0.0, 1.0 );
			slope += regolith( b, tomap( b ), pixel / max( n.z, 0.1 ), smoothstep( 0.05, 0.6, age ) * smoothstep( -0.40, -0.30, tone ) );
			//The impacts being dug right now flash where they strike.
			for( int i = 0; i < ( texelFetch( State, ivec2( 1, 0 ), 0 ).y > 0.5 ? SLOTS : 0 ); ++i )
			{
				vec4 A = texelFetch( State, ivec2( SLOT0 + 2 * i, 0 ), 0 );
				if( A.w > 30.0 )
					continue;
				vec3 d = b - unmap( A.xy );
				float core = 0.003 + 0.06 * A.z;
				sparkle += exp( -A.w / 5.0 ) * exp( -dot( d, d ) / ( core * core ) );
			}
		}
		else
		{
			face( b, tomap( b ), day, slope, tone, seen );
			slope += regolith( b, tomap( b ), pixel / max( n.z, 0.1 ), smoothstep( -0.40, -0.30, tone ) );
			sparkle = sparks( b );
		}
		//Light without air: the regolith sends back as much to the side as straight up (Lommel-Seeliger), so the full moon is
		//flat and bright to its edge, and all relief lives where the sun is low. A little of Lambert's law rounds the ball.
		vec3 up = normalize( b - limb * slope );
		float mu0 = max( dot( up, day ), 0.0 ), mu = max( dot( up, eye ), 0.0 );
		float light = mu0 * ( 0.82 / ( mu0 + mu + 0.02 ) + 0.18 ) * seen;
		//Rock that has just been thrown out is bright and a little blue; in a quarter of an hour under the sky it darkens
		//to the tone of the old ground. So the rays are a clock: the brighter, the later it was played.
		float young = pow( 1.0 - age, 2.5 ) * mix( 0.5, 1.0, limb );
		float albedo = mix( 0.40 * max( 1.0 + 0.95 * tone, 0.3 ), 0.62, 0.8 * young );
		vec3 dust = albedo * mix( vec3( 1.03, 1.0, 0.95 ), vec3( 0.95, 0.98, 1.04 ), young ) * mix( vec3( 0.93, 0.98, 1.07 ), vec3( 1.0 ), max( smoothstep( -0.4, 0.0, tone ), young ) );
		vec3 lit = dust * ( 1.45 * SUNLIGHT * light + 0.030 * EARTHLIGHT * earth * ( 0.55 + 0.45 * n.z ) );
		lit += vec3( 1.0, 0.88, 0.70 ) * 4.0 * sparkle;
		c = mix( c, lit, fill( ( r - 1.0 ) * radius, 1.0 ) );
	}
	if( live )
		c *= smoothstep( 6.0, 90.0, reg.y );//It fades in while the first shadows find their length.

	//A soft shoulder for the brightest rims, then encode once, with a little noise in the last bit against banding.
	c = mix( c, 0.55 + 0.45 * ( 1.0 - exp( -( c - 0.55 ) / 0.45 ) ), step( 0.55, c ) );
	color = vec4( pow( clamp( c, 0.0, 1.0 ), vec3( 1.0 / 2.2 ) ) + ( grain( gl_FragCoord.xy ) - 0.5 ) / 255.0, 1.0 );
}
