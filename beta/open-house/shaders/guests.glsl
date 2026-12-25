// name: Guests
// params: Crowd=0.55 Height=0.45 Arms=0.35 Glasses=0.4 Bounce=0.6 Tone=0.0 Cue=0.0 Speed=0.5
// memory: off
// The people in the room, black against the light, with the bass in their knees. In the last ten seconds the arms go up,
// at zero they are all up. They never stand in front of the number. Alpha is real: put it on an Alpha layer.
uniform float Crowd, Height, Arms, Glasses, Bounce, Tone;
out vec4 fragColor;

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	vec3 rim = mix( vec3( 1.0, 0.76, 0.40 ), vec3( 0.50, 0.90, 1.0 ), Tone );
	float still = smoothstep( 66.0, 61.0, Left ) * smoothstep( -240.0, -200.0, Left );                 // 1 while the block counts
	float party = Left > 0.0 ? smoothstep( 12.0, 1.0, Left ) : smoothstep( 240.0, 200.0, -Left );
	float d = 1e3, shine = 0.0, depth = 0.0, ink = 0.0, px = 0.9 / Size.y;
	vec3 c = vec3( 0 );
	for( int layer = 0; layer < 2; ++layer )                                                        // the row behind, then the row in front
	{
		float z = float( layer ), size = mix( 0.30, 0.125, Crowd ) * ( 0.85 + 0.35 * z ), base = mix( mix( -0.42, -0.17, Height ), -0.455, still ) - 0.10 * z;
		d = 1e3;
		for( int k = -1; k <= 1; ++k )
		{
			float id = floor( p.x / size + 0.5 * z ) + float( k );
			vec2 r = hash2( vec2( id, 3.0 + z * 17.0 ) ), s = hash2( vec2( id, 60.0 + z ) );
			float beat = Bounce * ( 0.10 + 0.9 * Drive ) * ( 1.0 - 0.6 * still * step( 0.0, Left ) );
			float swing = sin( T * 1.6 + r.x * TAU ), hop = abs( sin( T * 1.6 + r.x * 1.2 ) ) * 0.045 * beat;
			vec2 q = p - vec2( ( id + 0.5 - 0.5 * z + 0.35 * ( r.x - 0.5 ) ) * size + 0.02 * beat * swing, base + 0.07 * ( r.y - 0.5 ) + hop );
			float k1 = 0.9 + 0.25 * s.x;
			q /= k1;
			float head = length( q * vec2( 1.14, 1.0 ) ) - 0.043;
			if( r.y > 0.6 )
				head = min( head, length( q - vec2( 0.0, 0.034 ) ) - 0.028 );                                 // hair up
			float neck = max( abs( q.x ) - 0.020, abs( q.y + 0.045 ) - 0.03 );
			vec2 b = q + vec2( 0, 0.075 );
			float body = max( length( max( vec2( abs( b.x ) - 0.030 + 0.25 * min( b.y + 0.06, 0.0 ), b.y + 0.040 ), 0.0 ) ) - 0.040, -b.y - 1.0 );
			float one = min( min( head, neck ), body );
			for( int a = -1; a <= 1; a += 2 )
			{
				float want = hash2( vec2( id * 2.0 + float( a ), 90.0 + z ) ).x, raise = smoothstep( want - 0.08, want + 0.08, mix( Arms, 1.05, party ) );
				vec2 from = vec2( 0.058 * float( a ), -0.095 );
				vec2 elbow = mix( vec2( 0.082 * float( a ), -0.18 ), vec2( 0.100 * float( a ), -0.040 ), raise );
				vec2 hand = mix( vec2( 0.070 * float( a ), -0.25 ), vec2( ( 0.082 + 0.018 * swing ) * float( a ), 0.085 + 0.02 * swing * float( a ) ), raise );
				one = min( one, min( line_to( q, from, elbow ) - 0.0135, line_to( q, elbow, hand ) - 0.0105 ) );
				if( raise > 0.6 && fract( want * 7.0 ) < Glasses )                                          // a glass
				{
					vec2 g = q - hand - vec2( 0, 0.024 );
					float cup = max( abs( g.x ) - 0.010 - 0.25 * max( g.y, 0.0 ), abs( g.y ) - 0.020 );
					one = min( one, cup );
					shine = max( shine, smoothstep( 0.004, -0.002, cup ) );
				}
			}
			d = min( d, one * k1 );
		}
		float cover = smoothstep( px, -px, d );
		vec3 skin = vec3( 0.008, 0.008, 0.014 ) * ( 2.0 - z ) + rim * ( z > 0.5 ? 0.75 : 0.40 ) * smoothstep( 0.008, 0.0, abs( d + 0.002 ) );
		c = mix( c, skin, cover );
		ink = max( ink, cover );
	}
	c += rim * shine * 0.55;
	fragColor = vec4( c * ink, ink );
}
