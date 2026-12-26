// Black film, and somebody with a needle. Colour film has three layers of dye: a light scratch takes away only the first one, a deep one all.
// On film for prints that gives green, then yellow, then the clear light of the lamp; on film for slides blue, then turquoise, then light.
// Whoever draws straight on film draws every picture again, so nothing holds still. How hard the needle presses is how loud its pitch is.
uniform sampler2D Sound;
uniform float SoundNow, Bass, Mids, Highs, Time, Travel;
out vec4 fragColor;
float heard( float ago, float pitch ) { return texture( Sound, vec2( SoundNow - ago, clamp( pitch, 0.02, 0.98 ) ) ).r; }
float seg( vec2 p, vec2 a, vec2 b, out float at )
{
	vec2 w = b - a;
	at = clamp( dot( p - a, w ) / dot( w, w ), 0.0, 1.0 );
	return length( p - a - w * at );
}
float depth = 0.0;                                         // how deep the film is scratched here: 0 not at all, 1, 2, 3 down to clear
float dust = 0.0;                                          // the shavings that lie beside it
float grit;
// One pull of the needle. d: how far away, press: how hard, 0 to 1
void cut( float d, float press, float along, float seed )
{
	if( d > 0.040 )                                        // too far away to be seen
		return;
	float chatter = 0.86 + 0.26 * flow( vec2( along * 13.0, seed * 7.0 ), 0.0 ) + 0.16 * grit;
	float w = ( 0.0050 + 0.0175 * press ) * chatter;
	depth = max( depth, 3.4 * ( 0.40 + 0.70 * press ) * ( 1.0 - smoothstep( 0.12 * w, w, d ) ) );
	dust = max( dust, smoothstep( w + 0.006, w + 0.001, d ) * smoothstep( w * 0.8, w + 0.001, d ) * step( 0.80, hash2( floor( vec2( along * 260.0, seed ) ) ).x ) );
}
void stroke( vec2 p, vec2 a, vec2 b, float press, float seed )
{
	vec2 shake = ( hash2( vec2( seed, floor( Time * 12.0 ) ) ) - 0.5 ) * 0.016, shake2 = ( hash2( vec2( seed + 50.0, floor( Time * 12.0 ) ) ) - 0.5 ) * 0.016;
	float at, d = seg( p, a + shake, b + shake2, at );
	if( d > 0.045 )
		return;
	d = abs( d + 0.004 * flow( vec2( at * 5.0, seed + 3.0 * floor( Time * 12.0 ) ), 0.0 ) );
	cut( d, press * ( 0.65 + 0.35 * sin( 3.14159 * at ) ), at, seed );
}

void main()
{
	float aspect = Size.x / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( aspect, 1.0 );
	float frame = floor( Time * 12.0 );                    // twelve drawings a second, each shown twice
	vec2 weave = ( hash2( vec2( frame, 1 ) ) - 0.5 ) * vec2( 0.005, 0.004 );                             // the gate lets the film shake a little
	p += weave;
	grit = flow( p * 90.0 + 17.0 * mod( frame, 40.0 ), 0.0 );
	float b1 = 0.5 * aspect;

	// The film was rubbed with sandpaper: fine lines, all in one direction, where the middle of the music is loud
	{
		float drift = 0.6 * Time;
		float where = flow( p * vec2( 1.7, 1.2 ) + vec2( 0.0, drift ), 0.0 ) + 0.5 * flow( p * 4.0 + vec2( 3.0, 1.6 * drift ), 0.0 );
		float a = 0.9 + 0.5 * flow( vec2( 0.3 * Time, 4.0 ), 0.0 );
		vec2 r = rot( a ) * ( p + vec2( 0.0, drift * 0.8 ) );
		float hair = flow( vec2( r.x * 150.0, r.y * 5.0 ), 0.0 ) + 0.6 * flow( vec2( r.x * 320.0 + 9.0, r.y * 9.0 ), 0.0 );
		float rubbed = smoothstep( 0.45 - 0.75 * Mids, 0.75, where + 0.12 );
		depth = max( depth, rubbed * smoothstep( 0.18, 0.95, hair ) * ( 1.1 + 1.3 * Mids ) );
	}

	// Long scratches that run on from picture to picture: one for every second pitch
	for( int i = 0; i < 14; ++i )
	{
		float pitch = 0.05 + 0.90 * float( i ) / 13.0, y = uv.y;
		float past = 0.30 * ( 1.0 - y ), h = heard( past, pitch );
		float home = ( ( float( i ) + 0.5 ) / 14.0 - 0.5 ) * 2.0 * ( b1 - 0.17 );
		float t = Time * 0.9 - 0.55 * y;
		float x = home + 0.045 * flow( vec2( float( i ) * 9.3, t * 1.3 ), 0.0 ) + 0.030 * h * flow( vec2( float( i ) * 3.1 + 40.0, t * 9.0 ), 0.0 );
		if( h > 0.10 )
			cut( abs( p.x - x ), 0.85 * smoothstep( 0.10, 0.95, h ), y - 1.7 * Time, float( i ) );
	}

	// A figure that dances, drawn anew each time
	float t = frame / 12.0, beat = 0.25 + 0.75 * Bass;
	float who = floor( Time / 9.0 );
	vec2 q = ( p - vec2( 0.42 * sin( 0.41 * t ), -0.015 ) ) / 1.32;
	float s = sin( t * 5.2 ), c = cos( t * 5.2 );
	int kind = int( mod( who, 3.0 ) );
	if( kind == 0 )
	{
		vec2 hip = vec2( 0.03 * s, -0.04 + 0.035 * abs( c ) * beat * 2.0 ), neck = hip + vec2( -0.05 * s, 0.20 ), head = neck + vec2( 0.02 * c, 0.085 );
		stroke( q, hip, neck, 0.8, 1.0 );
		for( int k = 0; k < 3; ++k )                       // ribs
		{
			vec2 r = mix( neck, hip, 0.18 + 0.22 * float( k ) );
			stroke( q, r - vec2( 0.055 - 0.008 * float( k ), 0.012 ), r + vec2( 0.055 - 0.008 * float( k ), 0.0 ), 0.35 + 0.5 * Mids, 2.0 + float( k ) );
		}
		cut( abs( length( ( q - head ) * vec2( 1.0, 0.85 ) ) - 0.052 ), 0.65, atan( q.y - head.y, q.x - head.x ) * 0.3 + t, 9.0 );
		for( int k = 0; k < 2; ++k )
		{
			float m = k == 0 ? 1.0 : -1.0, w = k == 0 ? s : -c;
			vec2 elbow = neck + vec2( 0.12 * m, -0.02 + 0.09 * w * beat ), hand = elbow + vec2( 0.075 * m + 0.03 * c, 0.09 + 0.07 * w );
			stroke( q, neck, elbow, 0.7, 11.0 + m );
			stroke( q, elbow, hand, 0.6, 14.0 + m );
			vec2 knee = hip + vec2( 0.075 * m + 0.05 * w, -0.13 + 0.05 * max( w, 0.0 ) ), foot = knee + vec2( -0.02 * m - 0.06 * w, -0.15 );
			stroke( q, hip, knee, 0.8, 17.0 + m );
			stroke( q, knee, foot, 0.7, 20.0 + m );
			stroke( q, foot, foot + vec2( 0.045 * m, 0.004 ), 0.6, 23.0 + m );
			for( int j = 0; j < 4; ++j )                   // sparks from the hands
			{
				float w2 = TAU * hash2( vec2( float( j ) + 7.0 * m, frame ) ).x;
				stroke( q, hand + 0.030 * vec2( cos( w2 ), sin( w2 ) ), hand + ( 0.045 + 0.10 * Highs ) * vec2( cos( w2 ), sin( w2 ) ), 0.35 + 0.6 * Highs, 30.0 + float( j ) + 5.0 * m );
			}
		}
	}
	else if( kind == 1 )                                   // a bird that beats its wings
	{
		float flap = sin( t * 6.0 ) * ( 0.7 + 0.5 * beat );
		q.y -= 0.05 * flap;
		stroke( q, vec2( -0.17, -0.02 ), vec2( 0.13, 0.03 ), 0.9, 1.0 );
		stroke( q, vec2( 0.13, 0.03 ), vec2( 0.20, 0.065 ), 0.7, 2.0 );
		stroke( q, vec2( 0.20, 0.065 ), vec2( 0.265, 0.045 ), 0.5, 3.0 );
		for( int k = 0; k < 9; ++k )
		{
			float f = float( k ) / 8.0;
			vec2 root = vec2( 0.09 - 0.18 * f, 0.02 - 0.02 * f );
			for( int m = 0; m < 2; ++m )
			{
				float side = m == 0 ? 1.0 : 0.72, a = ( m == 0 ? 1.9 : 1.35 ) + 0.55 * f, long_ = 0.36 * side * ( 1.0 - 0.45 * f ) * ( 0.75 + 0.6 * heard( 0.0, f ) );
				vec2 tip = root + long_ * vec2( cos( a ) * 0.8, sin( a ) * flap );
				stroke( q, root, tip, 0.35 + 0.6 * heard( 0.0, f ), 10.0 + float( k ) + 20.0 * float( m ) );
			}
			if( k < 4 )
				stroke( q, vec2( -0.17, -0.02 ), vec2( -0.28, -0.075 + 0.036 * float( k ) ), 0.5, 60.0 + float( k ) );
		}
	}
	else                                                   // a sun whose rays are the pitches
	{
		float r = length( q ), a = atan( q.y, q.x );
		float spiral = fract( ( r - 0.006 * flow( vec2( a * 2.0, frame * 3.0 ), 0.0 ) ) * 26.0 - a / TAU + 0.4 * t ) - 0.5;
		if( r < 0.13 + 0.03 * Bass )
			cut( abs( spiral ) / 26.0, 0.65, a + r * 9.0, 1.0 );
		for( int k = 0; k < 24; ++k )
		{
			float w = TAU * ( float( k ) + 0.5 ) / 24.0 + 0.06 * sin( t ), h = heard( 0.0, abs( float( k ) - 11.5 ) / 12.0 );
			if( abs( atan( sin( a - w ), cos( a - w ) ) ) < 0.4 )
				stroke( q, 0.17 * vec2( cos( w ), sin( w ) ), ( 0.20 + 0.28 * h ) * vec2( cos( w ), sin( w ) ), 0.25 + 0.75 * h, 5.0 + float( k ) );
		}
	}
	// Dirt and small pricks, new in every picture
	for( int i = 0; i < 7; ++i )
	{
		vec2 at = ( hash2( vec2( float( i ), frame + 300.0 ) ) - 0.5 ) * vec2( aspect, 1.0 );
		cut( length( ( p - at ) * vec2( 1.0, 0.8 ) ), 0.30 * hash2( vec2( float( i ), frame ) ).y + 0.4 * Highs * step( 3.5, float( i ) ), 0.0, float( i ) );
	}

	// The lamp behind the film
	float l = clamp( depth, 0.0, 3.0 );
	bool slide = mod( floor( Time / 9.0 ), 2.0 ) > 0.5;
	vec3 first = slide ? vec3( 0.07, 0.10, 0.82 ) : vec3( 0.02, 0.42, 0.16 ), second = slide ? vec3( 0.04, 0.80, 0.90 ) : vec3( 1.00, 0.78, 0.04 ), clear_ = vec3( 1.0, 0.97, 0.88 );
	vec3 black = vec3( 0.016, 0.012, 0.018 ) * ( 1.0 + 0.6 * grit );
	vec3 col = black;
	col = mix( col, first, smoothstep( 0.20, 0.55, l ) );
	col = mix( col, second, smoothstep( 1.15, 1.50, l ) );
	col = mix( col, clear_, smoothstep( 2.10, 2.45, l ) );
	col = mix( col, first * 0.8, 0.8 * dust * step( l, 0.3 ) );

	// The holes at both sides: here the lamp shines straight through. And on the left the sound track
	float x = abs( p.x ) - ( b1 - 0.060 );
	vec2 hole = abs( vec2( x, ( fract( p.y * 5.0 ) - 0.5 ) / 5.0 ) ) - vec2( 0.028, 0.042 );
	float hd = length( max( hole + 0.012, 0.0 ) ) + min( max( hole.x + 0.012, hole.y + 0.012 ), 0.0 ) - 0.012;
	col = mix( col, vec3( 0.020, 0.016, 0.022 ), smoothstep( 0.002, -0.002, abs( x ) - 0.058 ) );
	float track = p.x + b1 - 0.142;                        // a wavy clear strip, as the projector's lamp reads it
	float amp = 0.004 + 0.016 * heard( 0.5 * ( 1.0 - uv.y ), 0.15 + 0.1 * sin( 60.0 * uv.y ) );
	col = mix( col, clear_ * 0.92, smoothstep( 0.0015, -0.0015, abs( track ) - amp ) );
	col = mix( col, clear_, smoothstep( 0.0015, -0.0015, hd ) );
	col += first * 0.25 * exp( -90.0 * max( hd, 0.0 ) ) * step( 0.0, hd );
	fragColor = vec4( col, 1.0 );
}
