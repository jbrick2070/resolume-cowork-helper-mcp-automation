// Under a tree every gap between the leaves is a pinhole, and every spot of light on the ground is a picture of the Sun.
// When the Moon passes, all of them become crescents. First the ring of 6 February 2027, where the Moon covers 0.928 of the
// Sun's width; then the total eclipse of 2 August 2027, where it covers 1.079. Every gap opens to its own pitch.
uniform sampler2D Sound;
uniform float SoundNow, Bass, Mids, Highs, Time, Travel;
out vec4 fragColor;

float heard( float pitch ) { return texture( Sound, vec2( SoundNow, clamp( pitch, 0.02, 0.98 ) ) ).r; }

// How much of the Sun is seen at the place p of its picture; the gap's own size blurs it. The Sun is one wide.
float sun( vec2 p, vec2 moon, float k, float blur )
{
	float s = smoothstep( 1.0 + blur, 1.0 - blur, length( p ) );
	float limb = 0.62 + 0.38 * sqrt( max( 1.0 - dot( p, p ), 0.0 ) );       // its edge is darker
	return s * limb * smoothstep( k - blur, k + blur, length( p - moon ) );
}

void main()
{
	vec2 q = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	// The light falls at a slant on worn paving
	vec2 p = q * mat2( 1.0, 0.03, -0.02, 1.10 );
	float hours = Travel / 46.0, turn = fract( hours );
	bool total = mod( floor( hours ), 2.0 ) > 0.5;
	float k = total ? 1.079 : 0.928;
	// The Moon goes slowly while it is near the middle
	float way = 2.0 * turn - 1.0;
	way = way * ( 0.35 + 0.65 * way * way ) * 2.35;
	vec2 moon = rot( total ? 0.5 : -0.35 ) * vec2( way, 0.02 );
	float covered = smoothstep( 0.55, 0.0, abs( way ) );
	float dark = total ? smoothstep( 0.105, 0.045, length( moon ) ) : 0.0;

	// Paving stones
	vec2 g = p * 3.1 + vec2( 0.3, 0.1 );
	g.x += 0.5 * mod( floor( g.y ), 2.0 );
	vec2 stone = floor( g ), f = fract( g ) - 0.5;
	vec2 luck = hash2( stone + 40.0 );
	float gap = smoothstep( 0.004, 0.020, 0.5 - max( abs( f.x ), abs( f.y ) ) + 0.006 * flow( g * 7.0, 0.0 ) );
	float grain = fbm( p * 9.0, 0.0, 5.0, 0.0 ), fine = flow( p * 90.0, 0.0 );
	float worn = 0.80 + 0.16 * luck.x + 0.16 * grain + 0.05 * fine;
	vec3 ground = mix( vec3( 0.86, 0.72, 0.60 ), vec3( 0.72, 0.66, 0.66 ), luck.y ) * worn * mix( 0.52, 1.0, gap );

	// All the pictures of the Sun that reach this place. Big gaps high up, small ones lower down
	float light = 0.0, sharp = 0.0;
	vec2 wind = vec2( flow( vec2( 0.21 * Time, 3.0 ), 0.3 * Time ), flow( vec2( 0.17 * Time, 9.0 ), 0.3 * Time ) );
	for( int layer = 0; layer < 3; ++layer )
	{
		float R = layer == 0 ? 0.105 : layer == 1 ? 0.078 : 0.056;            // a higher gap throws a larger picture
		float wide = R * 1.62;
		vec2 h = p / wide + 31.7 * float( layer ) + wind * ( 0.10 + 0.07 * float( layer ) ) * ( 1.0 + 1.6 * Mids );
		ivec2 c = ivec2( floor( h ) );
		for( int j = -1; j <= 1; ++j )
			for( int i = -1; i <= 1; ++i )
			{
				vec2 cell = vec2( c + ivec2( i, j ) ), a = hash2( cell + 7.0 * float( layer ) ), b = hash2( cell + 211.0 );
				float bough = flow( cell * wide * 1.9 + 5.0 * float( layer ), 0.10 * Time ) + 0.10;      // whole boughs move together
				float open = smoothstep( -0.05, 0.42, bough + 0.85 * ( a.x - 0.5 ) );
				float note = heard( 0.04 + 0.92 * b.x );
				open *= 0.42 + 0.35 * b.y + 1.35 * note;
				vec2 sway = 0.10 * vec2( sin( 1.3 * Time + TAU * b.x ), cos( 1.1 * Time + TAU * b.y ) ) * ( 0.5 + Bass );
				vec2 d = ( h - cell - 0.5 - 0.42 * ( a - 0.5 ) - sway ) * wide / R;
				float blur = 0.045 + 0.16 * b.y * b.y;
				// The picture stands on its head, as in every pinhole
				float s = sun( -d, moon, k, blur );
				light += open * s;
				sharp = max( sharp, open * s * ( 1.0 - blur * 3.0 ) );
			}
	}
	light *= 0.62;
	// While only a thin edge is left, the eye opens: the little light stays bright
	float left = mix( 1.0, 1.75, covered );
	vec3 day = mix( vec3( 1.00, 0.86, 0.60 ), vec3( 1.00, 0.66, 0.30 ), covered );
	vec3 shade_ = mix( vec3( 0.050, 0.105, 0.095 ), vec3( 0.022, 0.040, 0.085 ), covered );   // green under the leaves, blue when the Sun goes
	vec3 col = ground * shade_ * ( 1.6 + 0.6 * grain );
	col += ground * day * ( 1.0 - exp( -1.75 * light * left ) ) * 1.35;
	// In the middle of the total eclipse the ground lies in the pearly light of the corona, and for once one sees rings of it
	if( dark > 0.0 )
		col += ground * vec3( 0.34, 0.46, 0.62 ) * dark * ( 0.16 + 0.30 * sharp );
	fragColor = vec4( col, 1.0 );
}
