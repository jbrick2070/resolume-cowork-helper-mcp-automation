uniform sampler2D Picture;
uniform vec2 Shape;   // the picture's size in pixels
uniform vec3 Turn;    // tilt back, tilt sideways, turn
uniform vec2 Move, Dye;
uniform vec4 Pen;     // draw, flow, phase, glow
uniform float Scale, Ripple;
uniform int Look;
out vec4 fragColor;

vec3 hue( float h ) { return clamp( abs( fract( h + vec3( 0.0, 2.0, 1.0 ) / 3.0 ) * 6.0 - 3.0 ) - 1.0, 0.0, 1.0 ); }

// Where the line of sight through a point of the frame meets the tilted picture. z is false when it misses.
vec3 meet( vec2 p )
{
	vec3 c = cos( Turn ), s = sin( Turn );
	mat3 m = mat3( c.y, 0, -s.y, 0, 1, 0, s.y, 0, c.y ) * mat3( 1, 0, 0, 0, c.x, s.x, 0, -s.x, c.x ) * mat3( c.z, s.z, 0, -s.z, c.z, 0, 0, 0, 1 );
	vec3 eye = vec3( 0, 0, 3.4 ), ray = vec3( p, 0 ) - eye;
	float d = dot( ray, m[ 2 ] ), t = -dot( eye, m[ 2 ] ) / ( abs( d ) < 1e-4 ? -1e-4 : d );
	vec3 at = eye + t * ray;
	return vec3( dot( at, m[ 0 ] ), dot( at, m[ 1 ] ), t > 0.0 ? 1.0 : 0.0 );
}

float inside( vec2 u, vec2 px )
{
	vec2 e = smoothstep( vec2( 0 ), px, u ) * smoothstep( vec2( 0 ), px, 1.0 - u );
	return e.x * e.y;
}

// One point of a schematic: ink already drawn, its colour, and the light of the pulses on it.
vec4 pen( vec2 u, out float pulse )
{
	vec4 q = texture( Picture, u );
	float ink = q.r * q.a, when = q.g, wire = 1.0 - smoothstep( 0.1, 0.3, abs( q.b - 0.5 ) );
	ink *= smoothstep( when - 0.004, when + 0.02, Pen.x * 1.03 );
	float x = fract( when * 3.0 - Pen.z * 3.0 );
	pulse = ink * wire * Pen.y * smoothstep( 0.55, 0.94, x ) * ( 1.0 - smoothstep( 0.94, 1.0, x ) );
	float letter = smoothstep( 0.7, 0.9, q.b );
	// What carries the signal has the opposite colour, so the way through the machine can be followed.
	vec3 base = mix( mix( vec3( 1 ), hue( Dye.x ), 0.62 ), mix( vec3( 1 ), hue( Dye.x + 0.58 ), 0.72 ), wire );
	base = mix( base, vec3( 1.0, 0.98, 0.94 ), letter );
	return vec4( base * mix( 0.88, 1.0, letter ), ink );
}

void main()
{
	float aspect = Size.x / Size.y;
	vec3 hit = meet( vec2( ( uv.x * 2.0 - 1.0 ) * aspect, uv.y * 2.0 - 1.0 ) - Move * vec2( aspect, 1.0 ) );
	vec2 at = hit.xy / max( Scale, 0.001 );
	at.x += 0.05 * Ripple * sin( at.y * 9.0 + T );
	// Size 0.5 fits the whole picture into the frame.
	float shape = Shape.x / Shape.y;
	vec2 half_ = shape > aspect ? vec2( aspect, aspect / shape ) : vec2( shape, 1.0 );
	vec2 u = at / half_ * 0.5 + 0.5;
	u.y = 1.0 - u.y;
	vec2 px = max( fwidth( u ), 1e-5 );
	float on = inside( u, px ) * hit.z;
	u = clamp( u, 0.0, 1.0 );

	if( Look == 0 )
	{
		vec4 c = texture( Picture, u );
		vec3 grey = vec3( luma( c.rgb ) );
		c.rgb = mix( c.rgb, grey * mix( vec3( 1 ), hue( Dye.x ), 0.8 ) * 1.5, Dye.y );
		c.rgb *= 1.0 + 0.8 * Pen.w * Drive;
		float a = c.a * on * smoothstep( 1.0 - u.y - 0.01, 1.0 - u.y + 0.01, Pen.x * 1.02 );
		fragColor = vec4( clamp( dither( c.rgb ), 0.0, 1.0 ) * a, a );
		return;
	}

	float pulse;
	vec4 line = pen( u, pulse );
	// Light spills from the lines, more from the pulses.
	float spill = 0.0, beat = 0.0;
	for( int i = 0; i < 16; ++i )
	{
		float a = 2.39996 * float( i ), r = sqrt( float( i ) + 0.5 ) * 0.0021;
		float b;
		vec2 o = u + r * vec2( cos( a ), sin( a ) ) * vec2( half_.y / half_.x, 1.0 );
		vec4 q = pen( clamp( o, 0.0, 1.0 ), b );
		spill += q.a * q.a;
		beat += b;
	}
	vec3 colour = mix( vec3( 1 ), hue( Dye.x ), 0.85 ), hot = mix( vec3( 1 ), hue( Dye.x + 0.58 ), 0.75 );
	vec3 light = colour * spill / 16.0 * Pen.w * 0.9 + hot * beat / 16.0 * 4.5;
	vec3 c = mix( line.rgb, vec3( 1 ), clamp( pulse, 0.0, 1.0 ) );
	float a = clamp( max( line.a, max( light.r, max( light.g, light.b ) ) ), 0.0, 1.0 );
	fragColor = vec4( clamp( dither( c * line.a + light * ( 1.0 - 0.6 * line.a ) ), 0.0, 1.0 ), a ) * on;
}
