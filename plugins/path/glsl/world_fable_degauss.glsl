#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
// @sim 512x288 f32 linear clamp x1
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

const float WIDE = 16.0 / 9.0;
const float STEP = 1.0 / 60.0;
const float RADIUS[ 4 ] = float[ 4 ]( 0.40, 0.27, 0.17, 0.36 );
const float TURNS[ 4 ] = float[ 4 ]( 0.52, 0.68, 0.86, 0.46 );//Alternations a second. A real coil makes fifty or sixty.

int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heardRows( int age, float row ) { return texture( Sound, vec2( ( float( ( head() - age + 128 ) % 64 ) + 0.5 ) / 64.0, ( row + 0.5 ) / 32.0 ) ).r; }
float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float hash2( ivec2 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + 0x9e3779b9U ); }
float noise( vec2 p )
{
	ivec2 i = ivec2( floor( p ) );
	vec2 f = p - floor( p );
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( mix( hash2( i ), hash2( i + ivec2( 1, 0 ) ), f.x ), mix( hash2( i + ivec2( 0, 1 ) ), hash2( i + ivec2( 1, 1 ) ), f.x ), f.y );
}
vec2 field( vec2 p, vec4 coil, int k )
{
	vec2 d = ( p - coil.xy ) / RADIUS[ k ];
	float r2 = dot( d, d ), fall = 1.0 / ( ( 1.0 + r2 ) * ( 1.0 + r2 ) );
	float lean = 2.4 * float( k ) + 0.7;//The coil is never held quite level: a part of its field points one way.
	return coil.z * sin( coil.w ) * fall * ( 3.08 * d + 0.55 * vec2( cos( lean ), sin( lean ) ) );
}

void main()
{
	ivec2 px = ivec2( gl_FragCoord.xy );
	vec4 clock = texelFetch( Last, ivec2( 8, 0 ), 0 );
	bool fresh = clock.x < 0.5;
	if( px.y == 0 )
	{
		color = vec4( 0.0 );
		if( px.x == 8 )
		{
			float loud = 0.5 * Bass + 0.3 * Mids + 0.2 * Highs;
			color = vec4( clock.x + 1.0, clock.y + ( loud - clock.y ) * STEP / 24.0, clock.z + ( loud - clock.z ) * 0.05, 1.0 );
			return;
		}
		if( px.x < 3 || ( px.x >= 4 && px.x < 7 ) )
		{
			int k = px.x % 4;
			vec4 coil = texelFetch( Last, ivec2( k, 0 ), 0 ), aim = texelFetch( Last, ivec2( 4 + k, 0 ), 0 );
			float sum = 0.0, place = 0.0, top = 0.0;
			int from = k == 0 ? 3 : k == 1 ? 8 : 20, to = k == 0 ? 8 : k == 1 ? 20 : 32;
			for( int r = from; r < to; ++r )
			{
				float v = ( heardRows( 0, float( r ) ) + heardRows( 2, float( r ) ) + heardRows( 4, float( r ) ) ) / 3.0;
				sum += v * v;
				place += v * v * float( r );
				top = max( top, v );
			}
			float wanted = smoothstep( 0.03, 0.75, top );
			if( px.x < 3 )
			{
				if( fresh ) coil = vec4( WIDE * ( 0.2 + 0.3 * float( k ) ), 0.5, 0.0, 0.0 );
				float ease = mix( 0.22, 0.05, smoothstep( 0.05, 0.4, coil.z ) );//Far from the glass the hand moves quickly.
				coil.xy += ( vec2( aim.w, aim.x ) - coil.xy ) * ease;
				coil.z += ( wanted * ( k == 2 ? 1.5 : 1.9 ) - coil.z ) * ( wanted * 1.9 > coil.z ? 0.12 : 0.10 );
				coil.w = mod( coil.w + 6.2831853 * TURNS[ k ] * STEP, 6.2831853 );
				color = coil;
			}
			else
			{
				if( fresh ) aim = vec4( 0.5, 0.0, 1.0, WIDE * ( 0.2 + 0.3 * float( k ) ) );
				if( wanted > 0.15 && aim.z > 0.5 )//A new stroke: the hand takes the coil to another height.
				{
					aim.y += 1.0;
					aim.z = 0.0;
					aim.x = 0.14 + 0.72 * hash( uint( aim.y ) * 13U + uint( k ) * 977U );
				}
				if( wanted < 0.05 && coil.z < 0.10 ) aim.z = 1.0;
				if( sum > 0.002 ) aim.w += ( WIDE * ( 0.07 + 0.86 * ( place / sum - 3.0 ) / 28.0 ) - aim.w ) * 0.15;
				color = aim;
			}
			return;
		}
		if( px.x == 3 )
		{
			//The technician comes by now and then, whatever is played. Half of the time the coil is drawn away slowly, as it should
			//be, and the mask is clean afterwards. The other times it is simply switched off.
			vec4 coil = texelFetch( Last, ivec2( 3, 0 ), 0 );
			float t = Time / 17.0 + 0.31 * sin( Time / 41.0 ), visit = floor( t ), at = t - visit;
			uint n = uint( visit );
			bool careful = hash( n * 31U + 5U ) < 0.45;
			float up = smoothstep( 0.04, 0.16, at );
			float down = careful ? pow( clamp( ( 0.94 - at ) / 0.70, 0.0, 1.0 ), 1.3 ) : 1.0 - smoothstep( 0.46, 0.475, at );
			vec2 from = vec2( WIDE * ( 0.12 + 0.76 * hash( n * 7U + 1U ) ), 0.15 + 0.70 * hash( n * 7U + 2U ) );
			vec2 on = vec2( hash( n * 7U + 3U ), hash( n * 7U + 4U ) ) - 0.5;
			coil.xy = from + 0.5 * on * smoothstep( 0.10, 0.90, at );
			coil.z = 1.75 * up * down * ( 1.0 - 0.75 * smoothstep( 0.05, 0.35, clock.z ) );
			coil.w = mod( coil.w + 6.2831853 * TURNS[ 3 ] * STEP, 6.2831853 );
			color = coil;
		}
		return;
	}

	vec2 p = uv * vec2( WIDE, 1.0 );
	vec2 m;
	if( fresh )
	{
		//The set is not new. Someone has put a loudspeaker next to it, someone has turned it to face another way.
		m = 2.6 * vec2( noise( p * 2.3 + 11.0 ) - 0.5, noise( p * 2.3 + 57.0 ) - 0.5 ) + 1.1 * vec2( noise( p * 6.1 + 3.0 ) - 0.5, noise( p * 6.1 + 91.0 ) - 0.5 );
	}
	else
	{
		m = texelFetch( Last, px, 0 ).rg;
		ivec2 most = ivec2( Size ) - 1;
		vec2 around = texelFetch( Last, ivec2( min( px.x + 1, most.x ), px.y ), 0 ).rg + texelFetch( Last, ivec2( max( px.x - 1, 0 ), px.y ), 0 ).rg
			+ texelFetch( Last, ivec2( px.x, min( px.y + 1, most.y ) ), 0 ).rg + texelFetch( Last, ivec2( px.x, max( px.y - 1, 1 ) ), 0 ).rg;
		m += 0.0012 * ( around - 4.0 * m );//Neighbouring cells pull at each other,
		m *= 1.0 - STEP / 420.0;//and in seven quiet minutes a stain loses most of its strength.
	}
	vec2 h = vec2( 0.0 );
	for( int k = 0; k < 4; ++k ) h += field( p, texelFetch( Last, ivec2( k, 0 ), 0 ), k );
	//Hysteresis. The magnetisation stays where it is as long as the field is within the steel's coercive force of it, and is
	//dragged along beyond that. A field that alternates and shrinks slowly therefore leaves nothing; one that stops leaves itself.
	float hold = 0.26 + 0.30 * noise( p * 21.0 ) + 0.10 * noise( p * 64.0 );
	vec2 pull = h - m;
	float far = length( pull );
	if( dot( h, h ) > hold * hold && far > hold ) m += pull * ( 1.0 - hold / far ) * 0.5;
	m *= min( 1.0, 1.7 / max( length( m ), 1.0e-4 ) );
	color = vec4( m, h );
}
