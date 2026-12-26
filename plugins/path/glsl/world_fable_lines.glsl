#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
// @sim 8x2 f32 nearest clamp x1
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

const float STEP = 1.0 / 60.0;
float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float wander( float t, uint seed )
{
	float i = floor( t ), f = t - i;
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( hash( uint( i ) + seed * 7919U ), hash( uint( i ) + 1U + seed * 7919U ), f );
}

void main()
{
	ivec2 px = ivec2( gl_FragCoord.xy );
	vec4 a = texelFetch( Last, ivec2( 0, 0 ), 0 ), b = texelFetch( Last, ivec2( 1, 0 ), 0 ), c = texelFetch( Last, ivec2( 2, 0 ), 0 );
	if( b.x < 0.5 ) { a = vec4( 9.3, -2.6, 0.0, 0.0 ); b = vec4( 0.0 ); c = vec4( 0.0, 0.0, 0.0, 0.5 ); }//It starts out of step.

	float loud = 0.45 * Bass + 0.33 * Mids + 0.22 * Highs;
	float hit = max( Bass - a.z, 0.0 );//How much more bass there is than a moment ago.
	a.z += ( Bass - a.z ) * 0.045;
	a.w += ( loud - a.w ) * 0.030;
	c.x += ( Mids - c.x ) * 0.10;
	c.y += ( Highs - c.y ) * 0.10;
	c.z += ( smoothstep( 0.03, 0.22, loud ) - c.z ) * ( loud > 0.05 ? 0.030 : 0.008 );
	c.w += ( 0.5 + 0.5 * loud - c.w ) * 0.030;
	b.x += 1.0;
	b.y += ( 0.25 + 0.75 * a.w - b.y ) * STEP / 70.0;

	//The toothed wheel is held by the sender's pulses: one tooth is one line, so there are thirty-two places where it can rest,
	//and only one of them shows the picture whole.
	float place = a.x - 32.0 * floor( a.x / 32.0 + 0.5 );//-16 to 16
	float grip = 13.0 + 17.0 * b.y;//Warm bearings run evenly, and the wheel holds better.
	float tired = smoothstep( 0.46, 0.66, wander( Time / 11.0, 5U ) );//Now and then the pulses come in weakly.
	b.w = grip * ( 1.0 - 0.93 * tired * ( 1.0 - 0.5 * b.y ) );
	float pull = -b.w * sin( 6.2831853 * a.x );
	//What throws it off: a motor that never runs quite evenly, low notes that load the mains, strokes that shake the cabinet.
	float load = 5.5 * ( wander( Time / 5.3, 7U ) - 0.5 ) * ( 1.3 - b.y ) + 6.5 * tired * ( wander( Time / 29.0, 8U ) > 0.5 ? 1.0 : -1.0 );
	load -= 17.0 * a.z * a.z + 90.0 * hit * hit;
	//Someone at the knob, who waits a little and then turns the picture back into its frame.
	float wrong = smoothstep( 0.6, 1.2, abs( place ) );
	b.z += ( wrong * smoothstep( 0.35, 0.65, wander( Time / 6.1, 9U ) ) - b.z ) * 0.02;
	load -= clamp( place * 1.6, -9.0, 9.0 ) * b.z * 2.6;
	a.y += ( pull + load - 2.1 * a.y ) * STEP;
	a.y = clamp( a.y, -9.0, 9.0 );
	a.x += a.y * STEP;
	a.x -= 32.0 * floor( a.x / 32.0 + 0.5 );
	color = px.x == 0 ? a : px.x == 1 ? b : px.x == 2 ? c : vec4( 0.0 );
}
