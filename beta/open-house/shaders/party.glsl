// name: Party
// params: Rockets=0.6 Paper=0.4 Fall=0.5 Tone=0.0 Cue=0.0 Speed=0.5
// memory: off
// Rockets above the roofs and paper in the air. Drive opens the rockets wider. It holds its breath for the last minute and
// starts again two seconds into the new year.
uniform float Rockets, Paper, Fall, Tone;
out vec4 fragColor;

vec3 tint( float h )
{
	vec3 a = h < 0.34 ? vec3( 1.0, 0.80, 0.38 ) : h < 0.67 ? vec3( 0.45, 0.85, 1.0 ) : vec3( 1.0, 0.50, 0.58 );
	vec3 b = h < 0.34 ? vec3( 0.50, 1.0, 0.82 ) : h < 0.67 ? vec3( 0.78, 0.55, 1.0 ) : vec3( 1.0, 0.86, 0.52 );
	return mix( a, b, Tone );
}

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float mine = Left > 0.0 ? smoothstep( 61.0, 65.0, Left ) : smoothstep( 2.0, 6.0, -Left );
	vec3 c = vec3( 0 );
	fragColor = vec4( 0, 0, 0, 1 );
	if( mine <= 0.0 )
		return;
	for( int i = 0; i < 6; ++i )
	{
		if( float( i ) >= Rockets * 6.0 )
			break;
		float clock = T * 0.16 + float( i ) * 0.377, k = floor( clock ), a = fract( clock ) * 5.0;       // one rocket every five beats of T
		vec2 r = hash2( vec2( float( i ), k ) ), s = hash2( vec2( k, float( i ) + 31.0 ) );
		vec2 at = vec2( ( r.x - 0.5 ) * 1.55, 0.05 + 0.34 * r.y );
		vec3 hue = tint( s.x );
		if( a < 1.0 )                                                                                // it climbs
		{
			vec2 tip = vec2( at.x + 0.03 * sin( a * 9.0 ) * ( 1.0 - a ), mix( -0.6, at.y, 1.0 - ( 1.0 - a ) * ( 1.0 - a ) ) );
			vec2 q = p - tip;
			c += hue * ( 0.9 * exp( -dot( q, q ) * 26000.0 ) + 0.5 * exp( -q.x * q.x * 60000.0 ) * exp( q.y * 13.0 ) * step( q.y, 0.0 ) );
			continue;
		}
		float t = a - 1.0, reach = ( 0.14 + 0.13 * s.y ) * ( 0.75 + 0.6 * Drive ), glow = smoothstep( 0.0, 0.25, t ) * smoothstep( 4.0, 1.6, t );
		vec2 q = p - at + vec2( 0, 0.028 * t * t );
		float n = floor( 12.0 + 10.0 * s.y ), len = length( q ), angle = atan( q.y, q.x ) / TAU * n;
		for( int shell = 0; shell < 3; ++shell )
		{
			float sh = float( shell ), slot = angle + 0.33 * sh, who = floor( slot );
			vec2 h = hash2( vec2( mod( who, n ), k + sh * 5.0 + float( i ) * 11.0 ) );
			float go = reach * ( 1.0 - exp( -1.7 * t ) ) * ( 1.0 - 0.28 * sh ) * ( 0.85 + 0.3 * h.x );
			float across = ( fract( slot ) - 0.5 ) / n * TAU * len, along = len - go;
			float size = 0.0042 * ( 1.0 - 0.12 * t );
			float star = exp( -( across * across + along * along ) / ( size * size ) );
			float tail = exp( -across * across / ( 0.35 * size * size ) ) * exp( along * 26.0 ) * step( along, 0.0 ) * smoothstep( 0.0, 0.03, len );
			float twinkle = 0.75 + 0.25 * sin( T * 5.0 + h.y * TAU );
			c += mix( hue, vec3( 1.0, 0.95, 0.85 ), 0.45 * star ) * glow * ( 1.1 * star * twinkle + 0.42 * tail );
		}
	}
	float big = 0.13, drop = T * mix( 0.05, 0.35, Fall );
	for( int i = 0; i < 3; ++i )                                                                     // paper strips, turning as they fall
	{
		float z = float( i );
		vec2 q = p / big + vec2( 0.3 * sin( T * 0.35 + z * 2.0 ), drop * ( 1.0 + 0.35 * z ) / big * 0.6 ) + z * 7.3;
		vec2 id = floor( q ), h = hash2( id + 13.0 ), h2 = hash2( id * 5.0 + 3.0 ), f = q - id - 0.25 - 0.5 * h;
		float turn = T * ( 0.8 + 1.2 * h2.x ) + h.x * TAU;
		f = rot( h2.y * TAU + 0.4 * sin( turn * 0.5 ) ) * f;
		f.y += 0.10 * ( 0.2 + Drive ) * sin( f.x * 9.0 + turn );
		float w = 0.045 * abs( cos( turn ) ) + 0.004, d = max( abs( f.x ) - 0.16, abs( f.y ) - w ), px = 0.8 / ( Size.y * big );
		c += tint( h2.x ) * smoothstep( px, -px, d ) * step( h.y, Paper ) * ( 0.35 + 0.5 * abs( cos( turn ) ) );
		big *= 0.72;
	}
	fragColor = opaque( c * mine );
}
