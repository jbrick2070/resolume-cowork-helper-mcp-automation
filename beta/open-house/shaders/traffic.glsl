// name: Traffic
// params: Horizon=0.45 Lanes=0.5 Wet=0.7 Bend=0.5 Tone=0.0 Cue=0.0 Speed=0.4
// memory: off
// Headlights come towards you down a wet street, tail lights leave. Drive stretches the reflections in the asphalt.
// It clears the street for the last minute and comes back in the fourth minute of the year. Idea: Astra.
uniform float Horizon, Lanes, Wet, Bend, Tone;
out vec4 fragColor;

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float mine = Left > 0.0 ? smoothstep( 61.0, 65.0, Left ) : smoothstep( 205.0, 260.0, -Left );
	float h = mix( -0.3, 0.3, Horizon ), lanes = floor( mix( 2.0, 7.0, Lanes ) + 0.5 );
	vec3 come = mix( vec3( 1.0, 0.90, 0.68 ), vec3( 0.72, 1.0, 0.92 ), Tone ), go = mix( vec3( 1.0, 0.33, 0.16 ), vec3( 0.75, 0.38, 1.0 ), Tone );
	vec3 c = vec3( 0 );
	if( mine > 0.0 )
	{
		for( int i = 0; i < 26; ++i )
		{
			vec2 r = hash2( vec2( float( i ), 3.0 ) );
			float lane = mod( float( i ), lanes ), side = lane < 0.5 * lanes ? -1.0 : 1.0;
			float far = 1.0 - fract( r.x + T * 0.045 * ( 0.7 + 0.6 * r.y ) * -side + 7.0 );         // left lanes come, right lanes go
			float z = 0.16 + 3.2 * far * far;
			float x = ( lane - 0.5 * lanes + 0.5 ) * 0.42 / z + ( Bend - 0.5 ) * 0.9 * far * far;
			float y = h - 0.12 / z, size = 0.0105 / z;
			float show = smoothstep( 1.0, 0.8, far ) * smoothstep( 0.0, 0.06, far );
			for( int k = -1; k <= 1; k += 2 )
			{
				vec2 d = p - vec2( x + float( k ) * 0.055 / z, y );
				float core = exp( -dot( d, d ) / ( size * size ) ), glow = 0.16 * size / ( length( d ) + size );
				float down = -d.y / ( 0.10 / z * ( 0.6 + 2.2 * Drive ) );                          // the streak in the wet road
				float ripple = 1.0 + 0.5 * sin( p.y * 160.0 * z + r.x * 40.0 + T );
				float streak = down > 0.0 ? exp( -down * 1.6 ) * exp( -d.x * d.x / ( 0.7 * size * size ) ) * ripple * 0.45 * Wet : 0.0;
				c += ( side < 0.0 ? come : go ) * show * ( core + glow * glow * 3.0 + streak );
			}
		}
		float road = h - p.y;                                                                    // kerbs and dashes, in perspective
		if( road > 0.004 )
		{
			float z = 0.12 / road, x = ( p.x - ( Bend - 0.5 ) * 0.9 * clamp( ( z - 0.16 ) / 3.2, 0.0, 1.0 ) ) * z / 0.42 + 0.5 * lanes;
			float soft = 0.75 / Size.y * z / 0.42 * 2.0;
			float dash = smoothstep( 0.03 + soft, 0.03, abs( fract( x + 0.5 ) - 0.5 ) ) * step( 0.5, fract( z * 2.5 + T * 0.15 ) );
			dash *= step( 0.5, x ) * step( x, lanes - 0.5 );
			float kerb = smoothstep( 0.05 + soft, 0.05, min( abs( x ), abs( x - lanes ) ) );
			c += come * ( 0.16 * dash + 0.22 * kerb ) * smoothstep( 4.0, 1.0, z );
		}
	}
	fragColor = opaque( c * mine );
}
