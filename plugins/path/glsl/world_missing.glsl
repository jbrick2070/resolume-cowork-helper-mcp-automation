// A video coder that has lost its key frames. A real one sends a whole picture now and then, and in between only how the blocks have moved.
// Here the whole pictures are left out: the movement of the new scene pushes the paint of the old one about.
// Thirty times a second: 0. the camera takes a picture. 1. every block looks for the place it came from. 2. the blocks are moved. 3. rest.
// A.rgb: the picture as the receiver has it. A.a: at the corner of a block its way. B.rgb: the camera's picture, B.a: how bright the one before was.
layout( location = 0 ) out vec4 a;
layout( location = 1 ) out vec4 b;
const int BLOCK = 16, FAR = 9;
const float SCENE = 7.5;

float bright( vec3 c ) { return dot( c, vec3( 0.30, 0.59, 0.11 ) ); }
float limb( vec3 p, vec3 u, vec3 v, float r0, float r1 )
{
	vec3 w = v - u;
	float h = clamp( dot( p - u, w ) / dot( w, w ), 0.0, 1.0 );
	return length( p - u - w * h ) - mix( r0, r1, h );
}
// Somebody who dances
float dancer( vec3 p, float t, out int part )
{
	float s = sin( t * 4.2 ), c = cos( t * 4.2 ), s2 = sin( t * 2.1 );
	vec3 hip = vec3( 0.16 * s2, -0.08 + 0.05 * abs( s ), 0.0 ), chest = hip + vec3( -0.10 * s2, 0.46, 0.05 * c ), head = chest + vec3( 0.05 * s, 0.36, 0.03 );
	float d = limb( p, hip, chest, 0.15, 0.19 ), e;
	part = 0;
	e = length( ( p - head ) * vec3( 1.0, 0.86, 1.0 ) ) - 0.135;
	if( e < d ) d = e, part = 1;
	for( int i = 0; i < 2; ++i )
	{
		float m = i == 0 ? 1.0 : -1.0, w = i == 0 ? s : c;
		vec3 shoulder = chest + vec3( 0.20 * m, 0.10, 0.0 ), elbow = shoulder + vec3( 0.26 * m, 0.20 * w, 0.16 ), hand = elbow + vec3( 0.12 * m * c, 0.28 + 0.10 * s, 0.05 * w );
		e = min( limb( p, shoulder, elbow, 0.075, 0.060 ), limb( p, elbow, hand, 0.060, 0.050 ) );
		if( e < d ) d = e, part = 2;
		vec3 top = hip + vec3( 0.10 * m, -0.05, 0.0 ), knee = top + vec3( 0.14 * m + 0.08 * w, -0.36 + 0.10 * max( w, 0.0 ), 0.16 * w ), foot = knee + vec3( -0.05 * m - 0.12 * w, -0.40, -0.08 );
		e = min( limb( p, top, knee, 0.105, 0.080 ), limb( p, knee, foot, 0.080, 0.055 ) );
		if( e < d ) d = e, part = 3;
	}
	return d;
}
vec3 camera( vec2 q, int scene, float t )
{
	float hop = 1.0 + 0.5 * Bass;
	if( scene == 0 )
	{
		vec3 ground = mix( vec3( 0.98, 0.42, 0.52 ), vec3( 1.00, 0.70, 0.36 ), 0.5 + q.y );
		float ring = length( q - vec2( 0.45 * sin( 0.7 * t ), 0.05 ) );
		ground = mix( ground, vec3( 1.00, 0.88, 0.62 ), smoothstep( 0.02, -0.02, abs( fract( ring * 5.0 - 0.6 * t ) - 0.5 ) - 0.20 ) );
		vec3 eye = vec3( 0.0, 0.18, -2.6 ), rd = normalize( vec3( q * hop * 0.92, 1.5 ) );
		float turn = 1.1 * sin( 0.9 * t ), z = 1.6;
		vec3 shift = vec3( 0.75 * sin( 0.8 * t ), 0.0, 0.0 );
		int part = 0;
		for( int i = 0; i < 46; ++i )
		{
			vec3 p = eye + rd * z - shift;
			p.xz = rot( turn ) * p.xz;
			float d = dancer( p, t, part );
			if( d < 0.003 )
			{
				vec2 e = vec2( 0.01, 0.0 );
				int dud;
				vec3 n = normalize( vec3( dancer( p + e.xyy, t, dud ), dancer( p + e.yxy, t, dud ), dancer( p + e.yyx, t, dud ) ) - d );
				vec3 cloth = part == 0 ? mix( vec3( 0.10, 0.16, 0.52 ), vec3( 0.97 ), step( 0.5, fract( p.y * 9.0 ) ) ) : part == 1 ? vec3( 0.52, 0.27, 0.17 ) : part == 2 ? mix( vec3( 0.98, 0.80, 0.10 ), vec3( 0.95, 0.35, 0.15 ), step( 0.5, fract( ( p.x + p.y ) * 7.0 ) ) ) : mix( vec3( 0.05, 0.58, 0.55 ), vec3( 0.03, 0.30, 0.36 ), step( 0.5, fract( p.y * 6.0 + p.x * 3.0 ) ) );
				return cloth * ( 0.42 + 0.75 * max( dot( n, normalize( vec3( -0.5, 0.8, -0.6 ) ) ), 0.0 ) );
			}
			z += d;
			if( z > 5.0 )
				break;
		}
		return ground;
	}
	if( scene == 1 )                                       // balls of chrome over a chessboard, 1990
	{
		vec3 eye = vec3( 1.3 * sin( 0.5 * t ), 1.25, -3.4 ), rd = normalize( vec3( q * 1.15 + vec2( -0.35 * sin( 0.5 * t ), -0.22 ), 1.35 ) ), light = vec3( 1.0 );
		for( int k = 0; k < 3; ++k )
		{
			float near = 1e5;
			vec3 mid = vec3( 0.0 );
			for( int i = 0; i < 4; ++i )
			{
				float f = float( i );
				vec3 c = vec3( 1.5 * sin( 1.1 * t + 1.57 * f ), 0.55 + ( 0.55 + 0.6 * Bass ) * abs( sin( 2.6 * t + 0.8 * f ) ), 1.5 * cos( 1.1 * t + 1.57 * f ) + 0.8 );
				vec3 o = eye - c;
				float B_ = dot( o, rd ), D = B_ * B_ - dot( o, o ) + 0.302;
				if( D > 0.0 && -B_ - sqrt( D ) > 0.001 && -B_ - sqrt( D ) < near )
					near = -B_ - sqrt( D ), mid = c;
			}
			float ground = rd.y < 0.0 ? -eye.y / rd.y : 1e5;
			if( near < min( ground, 1e4 ) )
			{
				eye += rd * near;
				vec3 n = normalize( eye - mid );
				rd = reflect( rd, n );
				eye += n * 0.002;
				light *= vec3( 0.92, 0.94, 0.98 );
				continue;
			}
			if( ground < 60.0 )
			{
				vec2 g = ( eye + rd * ground ).xz + vec2( 0.0, 1.2 * t );
				vec3 c = mix( vec3( 0.86, 0.10, 0.42 ), vec3( 0.98, 0.96, 0.90 ), mod( floor( g.x ) + floor( g.y ), 2.0 ) );
				return light * mix( c, vec3( 0.75, 0.55, 0.90 ), smoothstep( 6.0, 30.0, ground ) );
			}
			break;
		}
		return light * mix( vec3( 0.96, 0.70, 0.84 ), vec3( 0.10, 0.22, 0.78 ), smoothstep( 0.0, 0.75, rd.y ) );
	}
	if( scene == 2 )                                       // flowers that turn
	{
		vec3 c = mix( vec3( 0.05, 0.32, 0.22 ), vec3( 0.12, 0.50, 0.28 ), 0.5 + 0.5 * flow( q * 6.0 + t * 0.6, 0.0 ) );
		for( int i = 0; i < 5; ++i )
		{
			float f = float( i );
			vec2 m = q - vec2( 0.62 * sin( 0.8 * t + 1.26 * f ), 0.32 * cos( 0.8 * t * 1.3 + 2.1 * f ) );
			float R = ( 0.24 + 0.06 * sin( 2.0 * t + f ) ) * hop * ( i == 4 ? 1.5 : 1.0 ), l = length( m ) / R, w = atan( m.y, m.x ) + ( 0.9 + 0.3 * f ) * t * ( i % 2 == 0 ? 1.0 : -1.0 );
			for( int ring = 0; ring < 3; ++ring )
			{
				float g = fract( w / TAU * 13.0 + 0.5 * float( ring ) ) - 0.5, reach = 1.0 - 0.22 * float( ring );
				float petal = reach * ( 1.0 - 1.9 * g * g ) - l;
				vec3 dye = i % 3 == 0 ? vec3( 0.98, 0.30, 0.20 ) : i % 3 == 1 ? vec3( 0.99, 0.72, 0.10 ) : vec3( 0.94, 0.40, 0.76 );
				if( petal > 0.0 )
					c = dye * ( 0.62 + 0.45 * l + 0.10 * float( ring ) ) * ( 1.0 - 0.55 * smoothstep( 0.08, 0.0, petal ) * step( 0.3, l ) );
			}
			if( l < 0.30 )
				c = vec3( 0.28, 0.12, 0.10 ) + 0.35 * vec3( 1.0, 0.7, 0.2 ) * step( 0.5, fract( l * 22.0 ) ) * step( 0.5, fract( w * 5.0 ) );
		}
		return c;
	}
	// The sea, and the first sun of the year
	float y = q.y + 0.06, sunny = length( q - vec2( 0.25 * sin( 0.4 * t ), 0.13 + 0.05 * Bass ) );
	vec3 c = mix( vec3( 1.00, 0.74, 0.30 ), vec3( 0.30, 0.16, 0.50 ), smoothstep( 0.0, 0.55, y ) );
	c = mix( c, vec3( 1.0, 0.95, 0.78 ), smoothstep( 0.135, 0.128, sunny ) ) + vec3( 0.5, 0.2, 0.0 ) * exp( -7.0 * sunny );
	for( int i = 0; i < 7; ++i )
	{
		float f = float( i ), k = 0.02 + 0.085 * f, x = q.x * ( 5.5 - 0.55 * f ) + ( i % 2 == 0 ? 1.0 : -1.0 ) * t * ( 1.0 + 0.32 * f );
		float crest = -k + ( 0.014 + 0.012 * f ) * hop * ( sin( x ) + 0.5 * sin( 2.3 * x + f ) );
		if( y < crest )
		{
			c = mix( vec3( 0.95, 0.44, 0.34 ), vec3( 0.03, 0.12, 0.34 ), ( f + 1.0 ) / 7.0 );
			c = mix( c, vec3( 1.0, 0.90, 0.70 ), smoothstep( 0.014, 0.0, crest - y ) );
			c += 0.10 * step( 0.6, fract( ( crest - y ) * 40.0 ) );
		}
	}
	return c;
}

void main()
{
	ivec2 p = ivec2( gl_FragCoord.xy );
	a = texelFetch( A, p, 0 );
	b = texelFetch( B, p, 0 );
	vec2 q = ( vec2( p ) + 0.5 - 0.5 * vec2( World ) ) / float( World.y );
	int scene = int( mod( floor( Time / SCENE ), 4.0 ) ), phase = Round % 4;
	ivec2 corner = p / BLOCK * BLOCK;
	if( Round < 4 )
	{
		b = vec4( camera( q, scene, Time ), 0.0 );
		a = vec4( b.rgb, 0.0 );
		return;
	}
	if( phase == 0 )
		b = vec4( clamp( camera( q, scene, Time ), 0.0, 1.0 ), bright( b.rgb ) );
	else if( phase == 1 && p == corner )
	{
		float best = 1e9;
		ivec2 way = ivec2( 0 );
		for( int y = -FAR; y <= FAR; ++y )
			for( int x = -FAR; x <= FAR; ++x )
			{
				float miss = 0.0004 * float( x * x + y * y );
				for( int k = 0; k < 16 && miss < best; ++k )
				{
					ivec2 s = p + ivec2( 2 + 4 * ( k % 4 ), 2 + 4 * ( k / 4 ) );
					miss += abs( bright( texelFetch( B, inside( s ), 0 ).rgb ) - texelFetch( B, inside( s - ivec2( x, y ) ), 0 ).a );
				}
				if( miss < best )
					best = miss, way = ivec2( x, y );
			}
		a.a = float( ( way.x + 32 ) + 64 * ( way.y + 32 ) );
	}
	else if( phase == 2 )
	{
		int code = int( texelFetch( A, inside( corner ), 0 ).a + 0.5 );
		ivec2 way = ivec2( code % 64 - 32, code / 64 - 32 );
		ivec2 from = p - way;
		a.rgb = texelFetch( A, inside( from ), 0 ).rgb;
		if( way != ivec2( 0 ) )                            // between two points the coder takes the middle, and so the paint runs
			a.rgb = mix( a.rgb, 0.25 * ( texelFetch( A, inside( from + ivec2( 1, 0 ) ), 0 ).rgb + texelFetch( A, inside( from - ivec2( 1, 0 ) ), 0 ).rgb + texelFetch( A, inside( from + ivec2( 0, 1 ) ), 0 ).rgb + texelFetch( A, inside( from - ivec2( 0, 1 ) ), 0 ).rgb ), 0.22 );
		// The line can carry a few whole blocks: those whose pitch is loud. A block high up is a high pitch
		vec2 h = dice( corner / BLOCK, 5 );
		float loud = heard( ( float( corner.y ) + 8.0 ) / float( World.y ) );
		if( loud > 0.62 && dice( corner / BLOCK, Round ).x < 0.10 * loud )
			a.rgb = mix( a.rgb, b.rgb, 0.75 );
		// A whole picture comes through when the bass is strong, but never soon after the last one
		float since = texelFetch( A, ivec2( 1, 0 ), 0 ).a;
		if( since > 130.0 && Bass > 0.40 || since > 330.0 )
			a.rgb = b.rgb;
		else                                               // for a second or two the small corrections still arrive, then the line is too thin for them
			a.rgb = mix( a.rgb, b.rgb, 0.55 * smoothstep( 62.0, 30.0, since ) );
	}
	else if( phase == 3 && p == ivec2( 1, 0 ) )
		a.a = a.a > 130.0 && Bass > 0.40 || a.a > 330.0 ? 0.0 : a.a + 1.0;
}
