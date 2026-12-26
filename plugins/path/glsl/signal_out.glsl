// What the machine keeps in its picture becomes what one sees: its colours, and the light around what is bright.
uniform sampler2D Past;    // with its smaller copies
uniform int Picture;
uniform float Hue;         // turns all colours round, from 0 to 1
uniform float Night;       // 1: a drawing on light paper becomes one of light on black, and keeps its colours
uniform float Shine;       // how much light spills over
uniform float Lift;        // 0: as it is. 1: the dark tones of a dark picture come up a good deal
out vec4 fragColor;

vec3 seen( vec3 c )
{
	if( Picture == 5 )                 // the radar tube: a blue flash and a yellow afterglow
		return vec3( 0.40, 0.70, 1.0 ) * c.r * 1.3 + mix( vec3( 0.86, 0.92, 0.22 ), ink( 0.72 ), 0.35 ) * c.g * 1.25 * ( 1.0 - 0.85 * c.r );
	vec3 dark = 1.0 - 2.0 * dot( c, vec3( 1.0 / 3.0 ) ) + c;
	dark = ( dark - 0.22 ) * 1.35 + vec3( 0.02, 0.03, 0.09 );
	c = mix( c, 1.0 - exp( -2.6 * c ), Lift * ( 1.0 - 0.55 * dot( c, vec3( 0.30, 0.59, 0.11 ) ) ) );
	return clamp( mix( c, dark, Night ), 0.0, 1.0 );
}
vec3 around( float size_ )
{
	vec2 s = 0.75 * exp2( size_ ) / Size;
	return seen( 0.25 * ( textureLod( Past, uv + s, size_ ) + textureLod( Past, uv - s, size_ ) + textureLod( Past, uv + vec2( s.x, -s.y ), size_ ) + textureLod( Past, uv + vec2( -s.x, s.y ), size_ ) ).rgb );
}

void main()
{
	vec3 c = seen( texture( Past, uv ).rgb );
	if( Picture == 5 )                 // the marks on its glass
	{
		vec2 p = ( uv * 2.0 - 1.0 ) * vec2( Size.x / Size.y, 1.0 );
		float px = 1.5 / Size.y, l = length( p ), a = atan( p.y, p.x ), marks = 0.0;
		for( int k = 1; k < 5; ++k )
			marks += smoothstep( 0.002 + px, 0.002 - px, abs( l - 0.23 * float( k ) ) );
		marks += smoothstep( 0.002 + px, 0.002 - px, min( abs( p.x ), abs( p.y ) ) ) * step( l, 0.95 );
		marks += smoothstep( 0.02, 0.0, abs( l - 0.95 ) ) * smoothstep( 0.90, 0.97, cos( 72.0 * a ) );
		c += ink( 0.6 ) * 0.16 * marks + ink( 0.3 ) * 0.10 * exp( -1.5 * l );
	}
	// Thin bright things on black shine most, a picture that is bright all over hardly at all
	float k = Size.y / 1080.0;
	vec3 b = 0.45 * around( log2( 10.0 * k ) ) + 0.33 * around( log2( 28.0 * k ) ) + 0.22 * around( log2( 80.0 * k ) );
	b = max( b - 0.10, 0.0 );          // what is dark all over gives no light: black stays black
	c = clamp( c + Shine * b * ( 1.0 - b ) * ( 1.0 - clamp( c, 0.0, 1.0 ) ), 0.0, 1.0 );
	c = mix( c, c * c * ( 3.0 - 2.0 * c ), 0.45 );
	c = clamp( mix( vec3( dot( c, vec3( 0.30, 0.59, 0.11 ) ) ), c, 1.18 ), 0.0, 1.0 );
	if( Hue > 0.0 )
	{
		vec3 grey = vec3( 0.57735 );
		float turn = cos( TAU * Hue );
		c = clamp( c * turn + cross( grey, c ) * sin( TAU * Hue ) + grey * dot( grey, c ) * ( 1.0 - turn ), 0.0, 1.0 );
	}
	fragColor = opaque( c );
}
