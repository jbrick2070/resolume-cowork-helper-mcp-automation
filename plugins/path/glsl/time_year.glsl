// A tin with a pinhole and a sheet of photographic paper, left on a roof from one winter to the next. Every day the Sun burns one line.
// Where clouds passed the line is broken. Here a cloud is a silence: each day is a moment of the song, and each hour of it a pitch.
// The Sun's paths are the right ones for 37 degrees north. The paper is bent round the inside of the tin, so the lines bend too.
uniform sampler2D Sound;
uniform float SoundNow, Bass, Mids, Highs, Time, Travel;
out vec4 fragColor;
const float NORTH = 0.6458, TILT = 0.4091;                 // the place, and how far the Earth leans

float heard( float ago, float pitch ) { return texture( Sound, vec2( SoundNow - ago, clamp( pitch, 0.02, 0.98 ) ) ).r; }

// The roofs of a town, seen by the pinhole: how high they stand at this place on the paper
float town( float x )
{
	float h = -1.0;
	for( int k = 0; k < 3; ++k )
	{
		float s = 5.0 + 4.0 * float( k ), i = floor( x * s + 0.37 * float( k ) ), f = fract( x * s + 0.37 * float( k ) );
		vec2 r = hash2( vec2( i, 40 + k ) );
		float top = 0.03 + 0.13 * r.x * r.x + 0.045 * float( 2 - k ), wide = 0.72 + 0.28 * r.y;
		if( f < wide )
		{
			float roof = r.y < 0.35 ? 0.045 * ( 1.0 - abs( 2.0 * f / wide - 1.0 ) ) : 0.0;                  // some have a gable
			float pot = abs( f - 0.22 * wide ) < 0.030 && r.x > 0.3 ? 0.028 : 0.0;                           // or a chimney
			h = max( h, top + max( roof, pot ) );
		}
	}
	// a mast with a dish, a water tank
	float m = abs( x - 0.62 );
	h = max( h, m < 0.0035 ? 0.34 : -1.0 );
	m = abs( x + 0.74 );
	h = max( h, m < 0.055 ? 0.265 + 0.03 * ( 1.0 - m / 0.055 ) : -1.0 );
	return h;
}

void main()
{
	float aspect = Size.x / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( aspect, 1.0 );
	p += 0.0016 * vec2( flow( p * 9.0, 0.0 ), flow( p * 9.0 + 5.0, 0.0 ) );                                // paper is never quite flat
	// The bent paper: across it the direction, up it the tangent of the height
	float turn = p.x * 1.62 + 0.02 * sin( 0.05 * Time ), up = ( p.y + 0.36 ) * 1.95;
	float height = atan( up );
	// Which day and which hour did the Sun stand here?
	vec3 d = vec3( sin( turn ) * cos( height ), cos( turn ) * cos( height ), sin( height ) );            // east-west, south, up
	float lean = asin( clamp( d.z * sin( NORTH ) - d.y * cos( NORTH ), -1.0, 1.0 ) );                      // how far north the Sun is
	float hour = atan( d.x, d.y * sin( NORTH ) + d.z * cos( NORTH ) ) / TAU + 0.5;                         // 0.5 is noon
	float s = lean / TILT;                                                                                // -1 midwinter, 1 midsummer

	// Paper that has lain in the light for a year: it darkens without any developer
	float wide = abs( p.x ) / ( 0.5 * aspect );
	vec3 col = mix( vec3( 0.62, 0.35, 0.20 ), vec3( 0.16, 0.30, 0.36 ), smoothstep( -0.25, 0.42, p.y + 0.10 * flow( p * 1.3, 0.0 ) ) );
	col = mix( col, vec3( 0.42, 0.14, 0.24 ), 0.62 * smoothstep( 0.55, 1.05, wide + 0.25 * flow( p * 1.7 + 3.0, 0.0 ) ) );
	col *= 0.86 + 0.20 * fbm( p * 2.6 + 7.0, 0.0, 4.0, 0.0 );

	// The lines. 78 of them from midwinter to midsummer, and between them those of the way back
	vec3 light = vec3( 0.0 );
	float px = fwidth( s );
	if( abs( s ) < 1.06 && up > -0.1 )
	{
		float season = asin( clamp( s, -1.0, 1.0 ) ) / 3.14159265 + 0.5;                                   // in days, not in degrees
		float slip = Travel * 0.055;                                                                      // the year goes on
		for( int way = 0; way < 2; ++way )
		{
			const float LINES = 46.0;
			float when = season * LINES + ( way == 0 ? slip : -slip ), day = floor( when ), f = fract( when ) - 0.5;
			float age = fract( ( way == 0 ? 0.5 - 0.5 * season : 0.5 + 0.5 * season ) );                 // the newest day is the summer one
			vec2 luck = hash2( vec2( day, 7 + way ) );
			// Clouds: pieces of the day without the Sun
			float h = heard( 0.92 * abs( fract( age + 0.001 * day ) ), 0.04 + 0.92 * clamp( ( hour - 0.22 ) / 0.56, 0.0, 1.0 ) );
			float sky = 0.55 * luck.x + 0.45 * ( 0.5 + 0.5 * flow( vec2( hour * 26.0, day * 7.7 ), 0.0 ) );
			float sun = smoothstep( 0.52, 0.30, sky - 1.15 * h );
			float step_ = LINES * fwidth( season ) + 0.001;                                                // where lines are too close they become a surface
			float line = smoothstep( 0.27 + step_, 0.27 - step_, abs( f ) );
			line = mix( line, 0.54, smoothstep( 0.55, 1.6, step_ ) );
			vec3 burnt = mix( vec3( 0.98, 0.80, 0.44 ), vec3( 0.72, 0.90, 0.92 ), 0.5 + 0.5 * s );
			burnt = mix( burnt, vec3( 1.0, 0.98, 0.90 ), h );
			light += burnt * line * sun * ( 0.42 + 0.95 * h ) * ( way == 0 ? 1.0 : 0.62 );
		}
		light *= smoothstep( 1.0 + px, 1.0 - px, abs( s ) );
	}
	// Today: the Sun itself goes over the paper and burns
	float now = mix( 0.27, 0.73, fract( Travel * 0.030 ) ), today = sin( Travel * 0.030 * 0.9 );
	float a = ( now - 0.5 ) * TAU, lean2 = today * TILT * 0.985;
	vec3 e = vec3( cos( lean2 ) * sin( a ), 0.0, 0.0 );
	float south = cos( lean2 ) * cos( a );
	e.y = south * sin( NORTH ) - sin( lean2 ) * cos( NORTH );
	e.z = south * cos( NORTH ) + sin( lean2 ) * sin( NORTH );
	float close = acos( clamp( dot( d, e ), -1.0, 1.0 ) );
	float line2 = smoothstep( 0.016, 0.008, abs( lean - lean2 ) ) * step( hour, now ) * step( 0.24, hour );
	light = max( light, vec3( 1.0, 0.86, 0.50 ) * line2 * ( 0.9 + 0.4 * Bass ) );

	float roof = town( p.x ), y = p.y + 0.36;
	float sky_ = smoothstep( -0.0015, 0.0015, y - roof );
	for( int k = 0; k < 3; ++k )                           // an aerial on the mast
		sky_ *= 1.0 - step( abs( y - 0.33 + 0.022 * float( k ) ), 0.0022 ) * step( abs( p.x - 0.62 ), 0.020 + 0.010 * float( k ) );
	col += light * 0.72 * sky_;
	col += vec3( 1.0, 0.62, 0.22 ) * ( ( 0.10 + 0.14 * Bass ) * exp( -5.0 * close ) + smoothstep( 0.030, 0.020, close ) ) * sky_;
	// Below the roofs the paper stayed pale, and the wet summer left its marks
	vec3 house = mix( vec3( 0.23, 0.13, 0.15 ), vec3( 0.44, 0.24, 0.20 ), smoothstep( -0.15, 0.30, roof - y ) );
	house *= 0.86 + 0.16 * fbm( p * vec2( 7.0, 3.0 ), 0.0, 3.0, 0.0 );
	vec2 win = vec2( fract( p.x * 44.0 ), fract( y * 34.0 ) ), id = vec2( floor( p.x * 44.0 ), floor( y * 34.0 ) );
	float lit = heard( 0.0, hash2( id ).x ) * step( 0.62, hash2( id + 9.0 ).y ) * step( 0.30, win.x ) * step( win.x, 0.70 ) * step( 0.26, win.y ) * step( win.y, 0.74 ) * smoothstep( 0.012, 0.02, roof - y ) * step( 0.02, y + 0.12 );
	house += vec3( 1.0, 0.66, 0.26 ) * lit * 0.85;
	col = mix( house, col, sky_ );
	float stain = flow( p * 1.8 + 11.0, 0.0 ) + 0.30 * flow( p * 6.0, 0.0 );
	col = mix( col, col * vec3( 1.22, 1.04, 0.78 ) + 0.03, smoothstep( 0.02, 0.0, abs( stain - 0.34 ) - 0.006 ) * 0.7 );
	col *= mix( vec3( 1.0 ), vec3( 1.10, 0.92, 0.80 ), smoothstep( 0.32, 0.38, stain ) );
	col *= 1.0 - 0.38 * pow( wide, 4.0 );
	fragColor = vec4( pow( clamp( col, 0.0, 1.0 ), vec3( 0.94 ) ), 1.0 );
}
