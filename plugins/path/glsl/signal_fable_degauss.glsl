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

const float WIDE = 16.0 / 9.0;
const float DOTS = 74.0;//Dots in the height of the tube.
const float RADIUS[ 4 ] = float[ 4 ]( 0.40, 0.27, 0.17, 0.36 );
//What the three phosphors shine with.
const mat3 PHOSPHOR = mat3( 1.00, 0.045, 0.012,   0.05, 0.62, 0.07,   0.035, 0.10, 1.00 );

float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float hash2( ivec2 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + 0x9e3779b9U ); }
float noise( vec2 p )
{
	ivec2 i = ivec2( floor( p ) );
	vec2 f = p - floor( p );
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( mix( hash2( i ), hash2( i + ivec2( 1, 0 ) ), f.x ), mix( hash2( i + ivec2( 0, 1 ) ), hash2( i + ivec2( 1, 1 ) ), f.x ), f.y );
}
float wander( float t, uint seed )
{
	float i = floor( t ), f = t - i;
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( hash( uint( i ) + seed * 7919U ), hash( uint( i ) + 1U + seed * 7919U ), f );
}
// The nearest place of a triangular lattice with spacing 1: how far it is, and which of the three colours belongs there.
float nearest( vec2 q, out int which, out ivec2 id )
{
	vec2 s = vec2( q.x - q.y * 0.57735027, q.y * 1.15470054 ), f = fract( s );
	ivec2 i = ivec2( floor( s ) );
	float best = 9.0;
	id = i;
	for( int k = 0; k < 4; ++k )
	{
		vec2 o = vec2( k & 1, k >> 1 ), d = f - o;
		float r = dot( d, d ) + d.x * d.y;
		if( r < best ) { best = r; id = i + ivec2( o ); }
	}
	which = ( ( id.x + 2 * id.y ) % 3 + 3 ) % 3;
	return sqrt( max( best, 0.0 ) );
}
// The beams' bend at a place of the tube, in dots.
vec2 bend( vec2 p, bool remembers, float warm )
{
	vec2 d;
	if( remembers )
	{
		vec4 s = texture( State, vec2( clamp( p.x / WIDE, 0.002, 0.998 ), clamp( p.y, 0.006, 0.998 ) ) );
		d = s.rg + 0.42 * s.ba;
	}
	else
	{
		float t = Time * 0.05;
		d = 3.0 * vec2( noise( p * 2.3 + vec2( t, 11.0 ) ) - 0.5, noise( p * 2.3 + vec2( 57.0, -t ) ) - 0.5 );
		vec2 q = ( p - vec2( WIDE * ( 0.2 + 0.6 * wander( Time / 9.0, 3U ) ), 0.2 + 0.6 * wander( Time / 7.0, 4U ) ) ) / 0.35;
		d += ( 0.5 + 1.2 * Bass ) * 3.0 * q / dot( 1.0 + dot( q, q ), 1.0 + dot( q, q ) ) * sin( Time * 2.6 );
	}
	return d + ( p - vec2( 0.5 * WIDE, 0.5 ) ) * warm * 1.1;//The mask swells as it warms, and the edges go wrong first.
}
// What the three guns send to this place: one plain colour, turning in the course of minutes, not quite even over the tube.
vec3 guns( vec2 p )
{
	float turn = 0.35 + Time / 47.0 + 1.4 * wander( Time / 33.0, 9U ) + 0.55 * ( p.x - 0.5 * WIDE ) + 0.35 * sin( 2.1 * p.y + Time / 29.0 );
	vec3 c = 0.5 + 0.5 * cos( turn - vec3( 0.0, 2.0943951, 4.1887902 ) );
	c = 0.012 + 1.10 * c * c * c * ( 0.55 + 0.45 * c );
	if( ivec2( 1 ).x > 8 )
	{
		vec3 seen = vec4( 0.0 ).rgb;
		c = 0.04 + 1.1 * seen * seen;
	}
	return c;
}

void main()
{
	bool remembers = textureSize( State, 0 ).x > 8;
	vec4 clock = remembers ? texelFetch( State, ivec2( 8, 0 ), 0 ) : vec4( 0.0 );
	float aspect = Size.x / Size.y;

	//The loupe. It rests on the whole tube for a while and then goes close, to where a stain has its edge.
	float t = Time / 58.0 + 0.10;
	float closer = smoothstep( 0.22, 0.82, wander( t, 21U ) );
	float span = 0.96 * exp( -1.75 * closer ) * min( 1.0, 1.70 / aspect );
	vec2 room = max( vec2( WIDE - aspect * span, 1.0 - span ), 0.0 );
	vec2 middle = vec2( 0.5 * WIDE, 0.5 ) + room * ( vec2( wander( Time / 31.0, 22U ), wander( Time / 37.0, 23U ) ) - 0.5 );
	vec2 s = uv - 0.5;
	vec2 p = middle + s * vec2( aspect, 1.0 ) * span * ( 1.0 + 0.05 * dot( s, s ) );//The glass bulges a little.
	float pixel = DOTS * span / Size.y;//A pixel, in dots.

	vec2 d = bend( p, remembers, clock.y );
	vec3 beam = guns( p );
	vec2 q = p * DOTS;

	//A phosphor dot shines where a beam strikes it. Each hole in the mask passes three beams, one for each gun: together their
	//spots make the same lattice as the dots, moved by the bend.
	int own, gun;
	ivec2 id, hole;
	float r = nearest( q, own, id ), a = nearest( q - d, gun, hole );
	float soft = max( pixel, 0.03 );
	float dot_ = clamp( 0.5 + ( 0.465 - r ) / soft, 0.0, 1.0 );
	float spot = 1.0 - smoothstep( 0.27 - 0.5 * soft, 0.47 + 0.5 * soft, a );
	float near = smoothstep( 0.05, 0.022, pixel );
	float grain = ( 0.84 + 0.32 * hash2( id ) ) * mix( 1.0, 0.62 + 0.76 * noise( q * 17.0 ) * ( 0.6 + 0.8 * noise( q * 41.0 ) ), near );//Close by, the phosphor is a powder.
	vec3 light = PHOSPHOR[ own ] * beam[ gun ] * dot_ * spot * grain * 3.0;

	//The light that wanders in the glass: what the dots round here give together.
	vec3 share = vec3( 0.0 );
	float total = 0.0;
	for( int k = 0; k < 9; ++k )
	{
		vec2 o = vec2( float( k % 3 - 1 ), float( k / 3 - 1 ) );
		int which; ivec2 z;
		float w = 1.0 - smoothstep( 0.05, 0.90, nearest( d + o * 0.40, which, z ) );
		share[ which ] += w; total += w;
	}
	share /= max( total, 0.01 );
	//share says how much of a gun's beam lands on its own dots (red place), and on those one and two further.
	vec3 mean = PHOSPHOR[ 0 ] * ( beam.r * share.x + beam.g * share.z + beam.b * share.y )
	          + PHOSPHOR[ 1 ] * ( beam.g * share.x + beam.b * share.z + beam.r * share.y )
	          + PHOSPHOR[ 2 ] * ( beam.b * share.x + beam.r * share.z + beam.g * share.y );
	vec3 c = light + mean * ( 0.075 + 0.085 * dot_ * smoothstep( 0.55, 0.1, r ) );
	c += vec3( 0.006, 0.0066, 0.0072 ) * dot_;//The phosphor's own pale body.

	//The coils, held before the glass: seen as a dim ring of copper, out of focus, and its shine.
	if( remembers )
	{
		for( int k = 0; k < 4; ++k )
		{
			vec4 coil = texelFetch( State, ivec2( k, 0 ), 0 );
			float there = smoothstep( 0.02, 0.55, coil.z );
			if( there <= 0.0 ) continue;
			vec2 e = p - coil.xy;
			float w = 0.115 * RADIUS[ k ], far = ( length( e ) - RADIUS[ k ] * 0.72 ) / w;
			vec2 n = e / max( length( e ), 1.0e-4 );
			//First the dark it makes on the glass, then the ring itself: tape wound round copper, lit by the tube from behind.
			c *= 1.0 - 0.45 * there * exp( -0.35 * far * far );
			float cover = there * ( 1.0 - smoothstep( 0.80, 1.18, abs( far ) ) );
			float height = sqrt( max( 1.0 - far * far, 0.0 ) );
			float round_ = atan( e.y, e.x ), tape = 0.5 + 0.5 * sin( round_ * 74.0 + far * 2.2 );
			vec3 ring = vec3( 0.016, 0.011, 0.009 ) * ( 0.5 + 0.8 * tape ) + vec3( 0.34, 0.15, 0.07 ) * pow( max( dot( normalize( vec3( n * far, height + 0.15 ) ), normalize( vec3( -0.45, 0.65, 0.6 ) ) ), 0.0 ), 14.0 ) * ( 0.35 + 0.65 * tape );
			ring += mean * 0.55 * ( 1.0 - height ) * ( 1.0 - height );
			c = mix( c, ring, cover );
		}
	}
	c *= 1.0 - 0.55 * dot( s, s );
	c *= 1.45;
	float most = max( c.r, max( c.g, c.b ) ), held = 1.0 - exp( -most );
	c *= held / max( most, 1.0e-5 );
	c = mix( c, vec3( held ), 0.16 * smoothstep( 0.75, 1.0, held ) );//Only the very brightest dots turn pale.
	c = pow( clamp( c, 0.0, 1.0 ), vec3( 1.0 / 2.2 ) );
	color = vec4( c + ( hash2( ivec2( gl_FragCoord.xy ) ) - 0.5 ) / 255.0, 1.0 );
}
