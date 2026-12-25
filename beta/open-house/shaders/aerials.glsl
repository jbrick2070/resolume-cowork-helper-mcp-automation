// name: Aerials
// params: Height=0.45 Density=0.5 Bend=0.5 Birds=0.5 Roofs=0.5 Tone=0.0 Cue=0.0 Speed=0.3
// memory: off
// Roof ridges with chimneys and television aerials, black against whatever is behind. Drive flexes their tips.
// Alpha is real: put it on an Alpha layer. Gone for the last minute, back in the fourth minute of the year. Idea: Astra.
uniform float Height, Density, Bend, Birds, Roofs, Tone;
out vec4 fragColor;

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float mine = Left > 0.0 ? smoothstep( 61.0, 65.0, Left ) : smoothstep( 205.0, 260.0, -Left );
	vec3 rim = mix( vec3( 0.50, 1.0, 0.84 ), vec3( 1.0, 0.74, 0.36 ), Tone );
	float d = 1e3;
	for( int layer = 0; layer < 2; ++layer )
	{
		float z = float( layer ), size = mix( 0.62, 0.30, Density ) * ( 1.0 - 0.25 * z ), x = p.x + T * 0.010 * ( 1.0 + z ) + 3.1 * z;
		float base = mix( -0.42, 0.02, Height ) - 0.14 * z;
		for( int k = -1; k <= 1; ++k )
		{
			float id = floor( x / size ) + float( k );
			vec2 r = hash2( vec2( id, 21.0 + z ) ), s = hash2( vec2( id, 40.0 + z ) );
			vec2 q = vec2( x - ( id + 0.5 ) * size, p.y - base - 0.06 * ( r.x - 0.5 ) );
			float roof = q.y + abs( q.x ) * mix( 0.05, 0.75, Roofs ) - 0.075;                         // a gable
			roof = max( roof, abs( q.x ) - size * 0.52 );
			float stack = max( abs( q.x - size * 0.25 * ( s.x > 0.5 ? 1.0 : -1.0 ) ) - 0.022, q.y - 0.105 );
			d = min( d, min( roof, stack ) );
			if( s.y > 0.88 )
				continue;
			// The mast leans further the higher it goes; the wind and the highs move the tip.
			float tall = 0.20 + 0.20 * r.y, up = clamp( ( q.y - 0.06 ) / tall, 0.0, 1.0 );
			float lean = Bend * ( 0.018 * sin( T * 1.1 + id ) + 0.085 * Drive * sin( T * 2.3 + id * 2.1 ) );
			vec2 m = vec2( q.x + 0.05 * ( r.x - 0.5 ) - lean * up * up, q.y );
			d = min( d, line_to( m, vec2( 0, 0.05 ), vec2( 0, 0.06 + tall ) ) - 0.0042 );
			m.y -= 0.06 + tall;
			float side = s.x > 0.5 ? 1.0 : -1.0;
			m.x *= side;
			if( r.x < 0.55 )                                                                         // a yagi: rods along a boom
			{
				d = min( d, line_to( m, vec2( -0.075, -0.012 ), vec2( 0.10, 0.012 ) ) - 0.0034 );
				for( int e = 0; e < 5; ++e )
				{
					float at = -0.066 + 0.038 * float( e ), half_ = 0.046 - 0.0058 * float( e );
					d = min( d, line_to( m, vec2( at, at * 0.14 - half_ ), vec2( at, at * 0.14 + half_ ) ) - 0.0028 );
				}
			}
			else if( r.x < 0.8 )                                                                     // a fishbone
				for( int e = 0; e < 4; ++e )
					d = min( d, line_to( m, vec2( -0.062 + 0.012 * float( e ), -0.032 * float( e ) ), vec2( 0.062 - 0.012 * float( e ), -0.032 * float( e ) ) ) - 0.003 );
			else                                                                                     // a dish
				d = min( d, max( abs( length( m - vec2( 0.035, -0.01 ) ) - 0.052 ) - 0.005, m.x - 0.02 ) );
		}
	}
	float w = Birds * 7.0;                                                                       // a few birds, wings slow
	for( int i = 0; i < 7; ++i )
	{
		if( float( i ) >= w )
			break;
		vec2 r = hash2( vec2( float( i ), 77.0 ) );
		vec2 q = p - vec2( mod( r.x * 2.4 + T * 0.03 * ( 0.7 + 0.5 * r.y ), 2.4 ) - 1.2, 0.18 + 0.26 * r.y + 0.03 * sin( T * 0.4 + r.x * TAU ) );
		float flap = 0.010 + 0.012 * sin( T * 3.0 + r.y * TAU );
		q.x = abs( q.x );
		d = min( d, min( line_to( q, vec2( 0 ), vec2( 0.016, flap ) ), line_to( q, vec2( 0.016, flap ), vec2( 0.034, flap * 0.3 ) ) ) - 0.0026 );
	}
	float px = 0.9 / Size.y, ink = smoothstep( px, -px, d );
	vec3 c = vec3( 0.006, 0.008, 0.014 ) + rim * 0.55 * smoothstep( 0.0075, 0.0, abs( d + 0.0015 ) ) * smoothstep( -0.46, 0.0, p.y );
	fragColor = vec4( c * ink * mine, ink * mine );
}
