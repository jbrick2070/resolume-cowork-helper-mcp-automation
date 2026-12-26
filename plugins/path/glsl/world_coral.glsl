#version 410 core
// How a brain coral folds itself: two stuffs that eat and feed each other (Gray and Scott, 1984). r = food, g = the one that eats.
// The bass feeds it a little more, so the folds go on wandering for as long as there is music.
in vec2 uv;
uniform sampler2D Last;
uniform float Bass, Mids, Time;
uniform int Round;
out vec4 next;
float hash( vec2 p ) { return fract( sin( dot( p, vec2( 127.1, 311.7 ) ) ) * 43758.5453 ); }
void main()
{
	ivec2 size = textureSize( Last, 0 );
	vec2 e = 1.0 / vec2( size ), p = uv * vec2( size ) / float( size.y );
	if( Round == 0 )
	{
		float seed = step( 0.90, hash( floor( p * 34.0 ) ) );
		next = vec4( mix( 1.0, 0.5, seed ), 0.28 * seed, 0.0, 1.0 );
		return;
	}
	//The whole head slides very slowly, so new folds have to form at its rim.
	vec2 at = uv - e * 0.010 * vec2( cos( 0.05 * Time ), sin( 0.07 * Time ) );
	vec2 s = texture( Last, at ).rg;
	vec2 side = texture( Last, at + vec2( e.x, 0 ) ).rg + texture( Last, at - vec2( e.x, 0 ) ).rg + texture( Last, at + vec2( 0, e.y ) ).rg + texture( Last, at - vec2( 0, e.y ) ).rg;
	vec2 diag = texture( Last, at + e ).rg + texture( Last, at - e ).rg + texture( Last, at + vec2( e.x, -e.y ) ).rg + texture( Last, at + vec2( -e.x, e.y ) ).rg;
	vec2 spread = 0.2 * side + 0.05 * diag - s;
	float eaten = s.r * s.g * s.g, feed = 0.0290 + 0.0012 * Bass, kill = 0.0570 + 0.0008 * sin( 2.0 * p.x + 0.03 * Time ) * cos( 2.3 * p.y );
	s.r += spread.r - eaten + feed * ( 1.0 - s.r );
	s.g += 0.5 * spread.g + eaten - ( kill + feed ) * s.g;
	next = vec4( clamp( s, 0.0, 1.0 ), 0.0, 1.0 );
}
