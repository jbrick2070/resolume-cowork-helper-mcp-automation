#version 410 core
// The dancing lamps, each with the tail it draws behind it.
out vec3 at, facing, corner, rest;
out vec2 st;
out vec4 tint;
out float height, away, sunk, live;
out vec3 lip;
flat out ivec3 edges;
const int TAIL = 28, FINE = 9; // between two places of the tail lie this many points
uniform vec4 Orb[ 3 * TAIL ]; // the place, and how bright
uniform vec3 OrbCol[ 3 ];
uniform float Aspect, Distance, Whole, Dot;
uniform vec2 Move;

void main()
{
	int whole = gl_VertexID / FINE, k = whole % TAIL;
	bool head = gl_VertexID % ( FINE * TAIL ) == 0;
	float part = k < TAIL - 1 ? float( gl_VertexID % FINE ) / float( FINE ) : 0.0, back = ( float( k ) + part ) / float( TAIL );
	vec4 o = mix( Orb[ whole ], Orb[ min( whole + 1, 3 * TAIL - 1 ) ], part );
	at = o.xyz;
	facing = vec3( 0, 0, 1 );
	corner = rest = vec3( 0 );
	st = vec2( 0 );
	lip = vec3( 0 );
	edges = ivec3( 0 );
	height = sunk = 0.0;
	tint = vec4( OrbCol[ whole / TAIL ] / max( o.w * 3.6 * Whole * Whole, 0.001 ), head ? 1 : 0 );
	live = clamp( o.w, 0.0, 1.0 ) * ( head ? 1.0 : 0.16 * pow( 1.0 - back, 1.6 ) );
	float d = Distance - at.z, near = 0.05, far = 30.0, lens = 0.80 * Distance;
	away = d;
	gl_PointSize = clamp( Dot * Whole * ( head ? 11.0 : 4.5 * ( 1.0 - 0.85 * back ) ) * Distance / max( d, 0.2 ), 1.0, 90.0 );
	gl_Position = vec4( at.x * lens / Aspect + Move.x * d, at.y * lens + Move.y * d, ( far + near ) / ( far - near ) * d - 2.0 * far * near / ( far - near ), d );
}
