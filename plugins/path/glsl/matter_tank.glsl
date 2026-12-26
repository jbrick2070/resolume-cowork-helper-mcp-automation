// WAVEFRONT. A ripple tank, as it stands in the physics room: a lamp above, water, and below it the shadows of the waves. The bar
// taps with the bass. Behind the two gaps the waves meet again: where crest meets trough the water stays still, and the meter on the
// right draws that. The water is worked out, not drawn.
uniform sampler2D A;
uniform ivec2 World;
float box2( vec2 p, vec2 b ) { vec2 d = abs( p ) - b; return length( max( d, 0.0 ) ) + min( max( d.x, d.y ), 0.0 ); }
void main()
{
	vec2 size = vec2( World ), e = 1.0 / size;
	float wide = 0.5 * Size.x / Size.y, px = 1.0 / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	vec4 w = texture( A, uv );
	vec2 slope = vec2( texture( A, uv + vec2( e.x, 0 ) ).r - texture( A, uv - vec2( e.x, 0 ) ).r, texture( A, uv + vec2( 0, e.y ) ).r - texture( A, uv - vec2( 0, e.y ) ).r ) * 0.5;
	float bend = texture( A, uv + vec2( 1.5 * e.x, 0 ) ).r + texture( A, uv - vec2( 1.5 * e.x, 0 ) ).r + texture( A, uv + vec2( 0, 1.5 * e.y ) ).r + texture( A, uv - vec2( 0, 1.5 * e.y ) ).r - 4.0 * w.r;
	//A crest gathers the light on the floor, a trough spreads it.
	float gathered = 1.0 / max( 1.0 + 4.2 * bend, 0.28 );
	vec2 f = p - slope * 0.10;//The floor, seen through the water.
	vec2 g = abs( fract( f * 10.0 ) - 0.5 );
	float rule = smoothstep( 0.497 - 10.0 * px, 0.5, max( g.x, g.y ) );
	vec3 floor2 = mix( vec3( 0.004, 0.115, 0.150 ), vec3( 0.010, 0.215, 0.230 ), smoothstep( wide, -wide, p.x ) );
	floor2 *= 1.0 - 0.30 * rule;
	vec3 lampColor = vec3( 1.0, 0.93, 0.80 );
	float pool = 1.15 - 0.55 * dot( p / vec2( wide, 0.5 ), p / vec2( wide, 0.5 ) ) * 0.5;
	vec3 col = floor2 * lampColor * ( 0.10 + 0.95 * pow( gathered, 1.5 ) ) * pool;
	col += vec3( 0.55, 0.95, 0.90 ) * 0.16 * max( gathered - 1.12, 0.0 ) * pool;
	vec3 n = normalize( vec3( -slope * 3.0, 1.0 ) );
	col += vec3( 1.0, 0.97, 0.9 ) * 0.55 * pow( max( dot( n, normalize( vec3( -0.32, 0.42, 1.0 ) ) ), 0.0 ), 90.0 ) * smoothstep( 0.02, 0.15, length( slope ) );

	//The wall: three bars of brushed metal. Their shade falls to the right.
	float x0 = ( 0.40 - 0.5 ) * 2.0 * wide, thick = 0.011;
	float gapA = 0.073, gapB = 0.157;
	#define BARS( q ) min( box2( vec2( q.x - x0, abs( q.y ) - 0.5 * ( gapB + 0.62 ) ), vec2( thick, 0.5 * ( 0.62 - gapB ) ) ), box2( vec2( q.x - x0, q.y ), vec2( thick, gapA ) ) )
	vec2 q = p - vec2( 0.014, -0.012 );
	col *= 1.0 - 0.60 * smoothstep( 0.012, -0.012, BARS( q ) );
	float bars = BARS( p );
	vec3 steel = vec3( 0.24, 0.25, 0.27 ) * ( 0.45 + 0.5 * rough( vec2( p.x * 30.0, p.y * 900.0 ) * 0.4, 2 ) ) * ( 0.65 + 0.8 * smoothstep( thick, -thick, p.x - x0 ) );
	steel += 0.22 * smoothstep( 0.003, 0.0, abs( bars + 0.003 ) );
	col = mix( col, steel, smoothstep( px, -px, bars ) );

	//The tapping bar on two arms, and the finger. They go up and down with the water they move.
	float bx = ( 0.075 - 0.5 ) * 2.0 * wide, lift = 0.006 * sin( 24.0 * Time ) * Bass;
	vec2 b = p - vec2( bx, 0.0 );
	float bar = min( box2( b, vec2( 0.009, 0.405 ) ) - 0.003, min( box2( b - vec2( -0.09, 0.22 ), vec2( 0.09, 0.006 ) ), box2( b - vec2( -0.09, -0.22 ), vec2( 0.09, 0.006 ) ) ) );
	vec2 bs = b - vec2( 0.012 + lift, -0.012 - lift );
	float barShade = min( box2( bs, vec2( 0.009, 0.405 ) ) - 0.003, min( box2( bs - vec2( -0.09, 0.22 ), vec2( 0.09, 0.006 ) ), box2( bs - vec2( -0.09, -0.22 ), vec2( 0.09, 0.006 ) ) ) );
	col *= 1.0 - 0.55 * smoothstep( 0.010, -0.010, barShade );
	vec3 brass = vec3( 0.62, 0.34, 0.085 ) * ( 0.35 + 0.9 * smoothstep( 0.012, -0.008, b.x + 0.4 * lift ) ) + vec3( 0.8, 0.55, 0.2 ) * 0.7 * Bass;
	col = mix( col, brass, smoothstep( px, -px, bar ) );
	vec2 k = p - ( vec2( 0.20, 0.80 ) - 0.5 ) * vec2( 2.0 * wide, 1.0 );
	float rod = min( length( k ) - 0.012, box2( rot( 0.5 ) * k - vec2( 0.0, 0.2 ), vec2( 0.005, 0.2 ) ) );
	col *= 1.0 - 0.5 * smoothstep( 0.012, -0.008, min( length( k - vec2( 0.012, -0.012 ) ) - 0.012, box2( rot( 0.5 ) * ( k - vec2( 0.014, -0.014 ) ) - vec2( 0.0, 0.2 ), vec2( 0.005, 0.2 ) ) ) );
	col = mix( col, vec3( 0.62, 0.34, 0.085 ) * ( 0.5 + 0.6 * smoothstep( 0.012, 0.0, length( k - vec2( -0.004, 0.004 ) ) ) ) + vec3( 0.8, 0.55, 0.2 ) * 0.8 * Mids, smoothstep( px, -px, rod ) );

	//The meter: how much the water moves along the right edge.
	float m = 0.93, strong = 0.0;
	for( int i = -2; i <= 2; ++i )
		strong += texture( A, vec2( m - 0.03, uv.y + 1.5 * float( i ) * e.y ) ).b * 0.2;
	float reach = 0.11 * wide * ( 1.0 - exp( -34.0 * strong ) ), from = ( m - 0.5 ) * 2.0 * wide + 0.105 * wide;
	float panel = smoothstep( from - 0.135 * wide - px, from - 0.135 * wide + px, p.x );
	col = mix( col, vec3( 0.004, 0.006, 0.009 ) + 0.03 * floor2, panel * 0.88 );
	float curve = p.x - ( from - reach );
	float slant = max( fwidth( curve ), px );
	col += panel * ( vec3( 1.0, 0.36, 0.05 ) * 0.22 * smoothstep( 0.0, px, curve ) + vec3( 1.0, 0.50, 0.12 ) * 1.7 * smoothstep( 1.6 * slant, 0.2 * slant, abs( curve ) ) );
	col = mix( col, vec3( 0.22, 0.23, 0.25 ), smoothstep( 1.5 * px, 0.5 * px, abs( p.x - ( from - 0.135 * wide ) ) ) );
	fragColor = film( col * 0.80 );
}
