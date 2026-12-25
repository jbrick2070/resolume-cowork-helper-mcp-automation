// name: Stairs
// params: Steps=0.5 Flights=0.4 Climb=0.5 Guests=0.6 Tilt=0.5 Tone=0.0 Cue=0.0 Speed=0.3
// memory: off
// Staircases zigzag up through the house and guests climb between the parties. Drive makes the landings longer.
// Dark for the last minute, back in the fourth minute of the year. Idea: Astra.
uniform float Steps, Flights, Climb, Guests, Tilt, Tone;
out vec4 fragColor;

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float mine = Left > 0.0 ? smoothstep( 61.0, 65.0, Left ) : smoothstep( 205.0, 260.0, -Left );
	vec3 lamp = mix( vec3( 1.0, 0.56, 0.36 ), vec3( 0.55, 1.0, 0.86 ), Tone ), hem = mix( vec3( 1.0, 0.28, 0.40 ), vec3( 0.62, 0.42, 1.0 ), Tone );
	p = rot( ( Tilt - 0.5 ) * 1.2 ) * p;
	float high = 1.0 / mix( 1.6, 4.6, Flights ), n = floor( mix( 5.0, 15.0, Steps ) + 0.5 ), wide = 0.80;
	float y = p.y + T * 0.03 * ( Climb * 2.0 - 0.2 );
	vec3 c = vec3( 0 );
	float px = 1.2 / Size.y;
	for( int k = -1; k <= 1; ++k )                                          // the flights above and below reach into this one
	{
		float id = floor( y / high ) + float( k ), way = mod( id, 2.0 ) < 0.5 ? 1.0 : -1.0;
		float rest = 0.10 + 0.22 * Drive, x = p.x * way / wide * 0.5 + 0.5;      // 0..1 along the flight
		float up = clamp( ( x - rest * 0.5 ) / ( 1.0 - rest ), 0.0, 1.0 );
		float tread = min( floor( up * n ) + step( rest * 0.5, x ), n ) / n * high, f = fract( up * n );
		float d = y - id * high - tread;                                         // above the tread is positive
		float inside = smoothstep( px, -px, abs( p.x ) - wide );
		vec3 shade = mix( hem, lamp, up );
		float line = smoothstep( 0.006 + px, 0.006, abs( d ) );
		float riser = up > 0.0 && up < 1.0 ? smoothstep( ( 0.006 + px ) * n / ( wide * 2.0 ), 0.0, min( f, 1.0 - f ) ) * step( -high / n, d ) * step( d, 0.0 ) : 0.0;
		c = max( c, shade * inside * ( line + 0.8 * riser ) );
		c += shade * inside * 0.30 * exp( -abs( d + 0.02 ) * 34.0 ) * step( d, 0.0 );      // light under each tread
		float rail = smoothstep( 0.004 + px, 0.004, abs( y - id * high - up * high - 0.105 ) );
		float post = smoothstep( 0.05, 0.0, abs( f - 0.5 ) - 0.02 ) * step( 0.0, d ) * step( y - id * high - up * high, 0.105 );
		c += hem * inside * ( 0.55 * rail + 0.22 * post );
		for( int g = 0; g < 4; ++g )
		{
			vec2 r = hash2( vec2( id, float( g ) + 9.0 ) );
			if( r.x > Guests )
				continue;
			float at = fract( r.y + T * 0.03 * ( 0.6 + r.x ) + 0.25 * float( g ) ), go = clamp( ( at - rest * 0.5 ) / ( 1.0 - rest ), 0.0, 1.0 );
			float hop = 0.008 * abs( sin( at * n * 3.14159 ) );
			vec2 q = vec2( p.x * way - ( at - 0.5 ) * 2.0 * wide, y - id * high - go * high - hop );
			float body = min( length( q - vec2( 0, 0.092 ) ) - 0.017, line_to( q, vec2( 0, 0.02 ), vec2( 0.004, 0.058 ) ) - 0.017 );
			float edge = smoothstep( px, -px, body );
			c = mix( c, mix( lamp, vec3( 1.0, 0.95, 0.88 ), 0.45 ), edge );
		}
	}
	fragColor = opaque( c * mine );
}
