#version 410 core
layout( location = 0 ) in vec3 position;
layout( location = 1 ) in vec4 normal;
layout( location = 2 ) in vec4 smoothed; // one per place, not per corner: nothing pushed along it tears open
layout( location = 3 ) in vec2 coordinate;
layout( location = 4 ) in vec4 middle;   // of the triangle, at half size; w = which edges to draw
layout( location = 5 ) in vec4 part;     // of its piece, at half size
layout( location = 6 ) in uvec4 joint;
layout( location = 7 ) in vec4 weight;
layout( location = 8 ) in vec4 colour;
layout( location = 9 ) in vec4 plate;    // the middle of its plate, at half size
out vec3 at, facing, corner, rest;
out float gl_ClipDistance[ 1 ];
out vec2 st;
out vec4 tint;
out float height, away, sunk, live; // live: how bright a spark or a string is
out vec3 lip; // where between two cuts, where along the model, how far it is open
flat out ivec3 edges;

const int MOST = 40;
layout( std140 ) uniform FrameBlock
{
	vec4 Tip0, Tip1, Tip2; // Tip0.w: how far the straight sides of words and drawings reach
	vec4 Place[ MOST ];
	vec4 Inst[ MOST ];
	vec4 Late[ MOST / 4 ];
	vec4 Past[ 32 ];
	vec4 Lift;
	vec4 Bend; // explode, shards, twist, ripple
	vec4 Axis; // along the longest side, and half its length
	vec4 P0;   // Aspect, Time, Echo, Whole
	vec4 P1;   // Distance, Lately20, Lathe, Split
	vec4 P2;   // Hole, Dot, Move.x, Move.y
	vec4 P3;   // Dye.x, Dye.y, Swirl, Moves
	vec4 P4;   // NeedLip, Look, Calm, the lowest height
	vec4 P5;   // Rings of the Lathe, how fast each object spins, how fast the scene does, Depth
	vec4 Own[ MOST ]; // the turn of each copy about its own middle, a quaternion
} F;
uniform sampler2D Pose;
uniform int Kind;           // 0 the model, 1 what casts its shadow, 2 sparks that leave it, 3 strings over it, 5 its image in the floor
uniform vec4 Ground;        // the floor: which way is up from it, and how high it lies that way
uniform mat4 Lamplight;     // 1: what the lamp sees
uniform float Much;         // 2, 3: how many or how bright

float lateAt( int id ) { return F.Late[ id >> 2 ][ id & 3 ]; }
float pastIdx( int i ) { return F.Past[ i >> 2 ][ i & 3 ]; }

float pastAt( float x )
{
	float p = clamp( x, 0.0, 127.0 );
	int i = int( p );
	return mix( pastIdx( i ), pastIdx( min( i + 1, 127 ) ), p - float( i ) );
}

float past( float age ) { return pastAt( age * F.P0.z * 126.0 ); }

mat3 upright( float a )
{
	float c = cos( a ), s = sin( a );
	return mat3( c, 0, -s, 0, 1, 0, s, 0, c );
}

mat3 about( vec3 a, float t )
{
	float c = cos( t ), s = sin( t ), k = 1.0 - c;
	return mat3( k * a.x * a.x + c, k * a.x * a.y + s * a.z, k * a.x * a.z - s * a.y,
				 k * a.x * a.y - s * a.z, k * a.y * a.y + c, k * a.y * a.z + s * a.x,
				 k * a.x * a.z + s * a.y, k * a.y * a.z - s * a.x, k * a.z * a.z + c );
}

vec3 turned( vec4 q, vec3 v ) { return v + 2.0 * cross( q.xyz, cross( q.xyz, v ) + q.w * v ); }

// Words and drawings: the straight part of the sides is as long as Depth says.
vec3 deepened( vec3 p ) { return vec3( p.xy, p.z + sign( p.z ) * min( abs( p.z ), F.Tip0.w ) * ( F.P5.w - 1.0 ) ); }

vec3 chance( vec3 p )
{
	uvec3 v = uvec3( ivec3( round( p * 4096.0 ) ) ) * 1664525u + 1013904223u;
	v.x += v.y * v.z;
	v.y += v.z * v.x;
	v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z;
	v.y += v.z * v.x;
	v.z += v.x * v.y;
	return vec3( v ) / 4294967295.0;
}

// A place in a ball rather than in a box, whose sides would show.
vec3 ball( vec3 s )
{
	vec3 q = 2.0 * s - 1.0, a = abs( q );
	return 0.5 * q * max( max( a.x, a.y ), a.z ) / max( length( q ), 1e-4 );
}

// Air that turns in itself and never piles up: three sizes of the flow of Arnold, Beltrami and Childress.
vec3 swirl( vec3 q ) { return vec3( sin( q.z ) + cos( q.y ), sin( q.x ) + cos( q.z ), sin( q.y ) + cos( q.x ) ); }
vec3 air( vec3 q, float t )
{
	return 0.50 * swirl( 2.3 * q + vec3( 0.0, -0.9 * t, 0.4 * t ) ) + 0.30 * swirl( 5.1 * q.yzx + vec3( 1.7, 0.3, -1.3 * t ) ) + 0.14 * swirl( 11.0 * q.zxy + vec3( 2.1 * t, 4.0, 0.6 ) );
}

void main()
{
	float Aspect = F.P0.x, Time = F.P0.y, Echo = F.P0.z, Whole = F.P0.w;
	float Distance = F.P1.x, Lately20 = F.P1.y, Lathe = F.P1.z, Split = F.P1.w;
	float Hole = F.P2.x, Dot = F.P2.y;
	vec2 Move = F.P2.zw;
	float Swirl = F.P3.z;
	int Moves = int( F.P3.w + 0.5 ), NeedLip = int( F.P4.x + 0.5 ), Look = int( F.P4.y + 0.5 );
	vec4 Bend = F.Bend, Axis = F.Axis, Lift = F.Lift;
	mat3 Tip = mat3( F.Tip0.xyz, F.Tip1.xyz, F.Tip2.xyz );

	// Early-cull inactive sparks before skinning/deformations.
	float age = 0.0, u = 0.0;
	vec3 sparkNow = vec3( 0.0 );
	float sparkLoud = 0.0;
	if( Kind == 2 )
	{
		vec3 luck = chance( position );
		//A whole number of lives in the 400 pi seconds after which Time starts again, so that no spark jumps then.
		float lives = round( 1256.6370614 / mix( 0.8, 2.1, luck.y ) ), life = 1256.6370614 / lives;
		float turns = Time / 1256.6370614 * lives + luck.x, again = floor( turns );
		u = turns - again;
		if( again >= lives )
			again -= lives;
		age = u * life;
		float late = lateAt( gl_InstanceID ) * Echo * 126.0;
		sparkNow = chance( position + 0.0137 * again );
		sparkLoud = pastAt( late + 60.0 * age );
		if( sparkNow.x > Much * ( 0.16 + 0.9 * sparkLoud * sparkLoud ) * 1.2001 )
		{
			gl_Position = vec4( 2, 2, 2, 1 );
			gl_ClipDistance[ 0 ] = 0.0;
			gl_PointSize = 1.0;
			at = facing = corner = rest = vec3( 0 );
			st = vec2( 0 );
			tint = vec4( 0 );
			lip = vec3( 0 );
			height = away = sunk = live = 0.0;
			edges = ivec3( 0 );
			return;
		}
	}

	vec3 p = deepened( position ), n = normal.xyz;
	vec3 push = vec3( 0 ), piece = vec3( 0 ), shard = vec3( 0 ), own = vec3( 0 ), seed = vec3( 0.5 );
	bool explodes = Bend.x > 0.0, ripples = Bend.w > 0.0;
	// What comes apart: the pieces it is made of, then plates as of a dropped vase, then dust.
	float bits = Bend.y, plates = smoothstep( 0.0, 0.25, bits ), dust = smoothstep( 0.55, 1.0, bits ), where = 0.0;
	if( ripples )
		push = smoothed.xyz;
	if( explodes || Look == 8 )
	{
		piece = deepened( part.xyz * 2.0 );
		shard = deepened( plate.xyz * 2.0 );
		own = deepened( middle.xyz * 2.0 );
		// Not from the deepened places: Depth would throw all of it about anew with every picture.
		seed = mix( mix( chance( part.xyz * 2.0 ), chance( plate.xyz * 2.0 ), plates ), chance( middle.xyz * 2.0 ), dust );
		where = mix( mix( piece.y, shard.y, plates ), own.y, dust ) * 0.5 + 0.5;
	}
	rest = position;
	if( Moves != 0 )
	{
		mat4 m = mat4( 0.0 );
		for( int i = 0; i < 4; ++i )
			if( weight[ i ] > 0.0 )
			{
				int j = int( joint[ i ] );
				m += weight[ i ] * mat4( texelFetch( Pose, ivec2( 0, j ), 0 ), texelFetch( Pose, ivec2( 1, j ), 0 ), texelFetch( Pose, ivec2( 2, j ), 0 ), texelFetch( Pose, ivec2( 3, j ), 0 ) );
			}
		p = ( m * vec4( p, 1 ) ).xyz;
		n = mat3( m ) * n;
		if( explodes )
		{
			piece = ( m * vec4( piece, 1 ) ).xyz;
			shard = ( m * vec4( shard, 1 ) ).xyz;
			own = ( m * vec4( own, 1 ) ).xyz;
		}
		if( ripples )
			push = mat3( m ) * push;
	}
	n = n * inversesqrt( max( dot( n, n ), 1e-12 ) );
	vec4 inst = F.Inst[ gl_InstanceID ];
	float hit = inst.z;

	// Ripple: waves run up the model. The normal leans with the slope of the wave.
	if( ripples )
	{
		push = push * inversesqrt( max( dot( push, push ), 1e-12 ) );
		float phase = 10.0 * p.y + 4.0 * p.x - 3.5 * Time, much = 0.11 * Bend.w * ( 1.0 + hit );
		vec3 lean = vec3( 4, 10, 0 ) * much * cos( phase );
		p += push * much * ( sin( phase ) + 0.5 );
		n = n - ( lean - n * dot( n, lean ) );
		n = n * inversesqrt( max( dot( n, n ), 1e-12 ) );
	}

	// Twist, with the normal following exactly.
	if( Bend.z != 0.0 )
	{
		float k = Bend.z;
		mat3 screw = upright( k * p.y );
		p = screw * p;
		n = screw * n;
		n = n + vec3( 0, k * ( p.x * n.z - p.z * n.x ), 0 );
		n = n * inversesqrt( max( dot( n, n ), 1e-12 ) );
		if( explodes )
		{
			piece = upright( k * piece.y ) * piece;
			shard = upright( k * shard.y ) * shard;
			own = upright( k * own.y ) * own;
		}
	}

	// Lathe: a stack of rings, and each one hears the music a little later than the one below.
	height = position.y * 0.5 + 0.5;
	if( Lathe > 0.0 )
	{
		float rings = F.P5.x, ring = ( floor( ( height - 0.5 ) * rings ) + 0.5 ) / rings + 0.5, beat = past( ring );
		mat3 swing = upright( Lathe * ( 1.6 * beat + 0.5 * sin( 0.7 * Time + 5.0 * ring ) ) );
		float swell = 1.0 + 0.5 * beat * Lathe;
		p = swing * vec3( p.x * swell, p.y, p.z * swell );
		n = swing * n;
	}

	// Split: fourteen slices fan out along the model and come back on a softer curve than they left on.
	lip = vec3( 0.5, 0.0, 0.0 );
	if( NeedLip != 0 )
	{
		float slice = clamp( floor( ( dot( middle.xyz * 2.0, Axis.xyz ) / Axis.w + 1.0 ) * 7.0 ), 0.0, 13.0 ), along = dot( position, Axis.xyz ) / Axis.w;
		lip = vec3( ( along + 1.0 ) * 7.0 - slice, along, Split );
		if( Split > 0.0 )
		{
			float open = Split * ( 0.75 + 0.6 * hit ), h = ( slice - 6.5 ) / 7.0, phase = 5.0 * h + 4.0 * ( hit - Lately20 ) + 2.0 * Split, wave = sin( phase );
			mat3 fan = about( Axis.xyz, open * ( 0.84 * wave + 1.25 * h ) );
			vec3 leave = open * ( Axis.xyz * h * 0.32 + Axis.yzx * ( 0.32 * wave + 0.13 * sin( 7.9 * slice ) ) + Axis.zxy * 0.19 * cos( phase ) );
			p = fan * p + leave;
			n = fan * n;
			if( explodes )
			{
				piece = fan * piece + leave;
				shard = fan * shard + leave;
				own = fan * own + leave;
			}
		}
	}

	// Explode: they leave one after the other and tumble. A beat enters at the base and travels up through them.
	if( explodes )
	{
		vec3 pivot = mix( mix( piece, shard, plates ), own, dust );
		float wave = pastAt( lateAt( gl_InstanceID ) * Echo * 126.0 + 16.0 * where );
		float open = clamp( Bend.x * ( 1.0 + 0.9 * wave ), 0.0, 1.0 );
		float gone = smoothstep( 0.45 * seed.x, 0.45 * seed.x + 0.55, open );
		mat3 tumble = about( normalize( seed - 0.5 + 1e-3 ), gone * ( seed.y - 0.35 ) * mix( 0.9, 9.0, dust ) + dust * gone * Time * ( round( ( seed.z - 0.5 ) * 200.0 ) / 200.0 ) );
		p = pivot + tumble * ( p - pivot ) * ( 1.0 - 0.6 * dust * gone );
		n = tumble * n;
		vec3 out_ = pivot * ( 1.3 + 0.5 * seed.z ) + mix( 0.35 * plates, 1.8, dust ) * ball( seed );
		p = upright( 1.8 * dust * gone * seed.x ) * ( p + out_ * gone );
	}

	// Hole: everything spirals into the middle and is gone. (After MoveEhr by Amrit Rosell, public domain.)
	sunk = 0.0;
	if( Hole > 0.0 )
	{
		float r = length( p ), u = clamp( Hole * 2.2 - r / 1.6, 0.0, 1.0 );
		u = u * u * ( 3.0 - 2.0 * u );
		float narrow = pow( 1.0 - u, 1.6 );
		mat3 whirl = upright( 5.0 * u * u * ( 1.0 + 0.6 / ( r * narrow + 0.15 ) ) );
		p = whirl * p * narrow;
		p.y *= 1.0 - 1.2 * u * ( 1.0 - u );
		n = whirl * n;
		sunk = u;
	}

	// Sparks: each point of the surface lets go of one again and again. How many do depends on how loud it was at that moment.
	live = 1.0;
	if( Kind == 2 )
	{
		// Most leave from the edge of the shape: what faces us stays clear.
		float edge = 1.0 - abs( ( Tip * mat3( inst.x, 0, -inst.y, 0, 1, 0, inst.y, 0, inst.x ) * turned( F.Own[ gl_InstanceID ], n ) ).z );
		if( sparkNow.x > Much * ( 0.16 + 0.9 * sparkLoud * sparkLoud ) * ( 0.35 + 0.85 * edge * edge ) )
		{
			gl_Position = vec4( 2, 2, 2, 1 );
			gl_ClipDistance[ 0 ] = 0.0;
			gl_PointSize = 1.0;
			at = facing = corner = vec3( 0 );
			st = vec2( 0 );
			tint = vec4( 0 );
			away = live = 0.0;
			edges = ivec3( 0 );
			return;
		}
		live = smoothstep( 0.0, 0.06, u ) * pow( 1.0 - u, 1.5 ) * ( 0.35 + 1.2 * sparkNow.y * sparkNow.y );
	}
	else if( Kind == 3 )
	{
		// A string sounds where the beat passes, from the bottom to the top.
		float beat = pastAt( lateAt( gl_InstanceID ) * Echo * 126.0 + 40.0 * max( height - F.P4.w, 0.0 ) );
		// How bright all of them are follows the calmer light: it rises and falls at most three times a second.
		live = 0.22 + 0.10 * sin( 9.0 * height - 1.7 * Time ) + F.P4.z * ( 0.95 + 0.2 * beat * beat );
		p += n * ( 0.012 + 0.07 * Much * beat * beat * chance( position ).x );// Dense strings are dim, and swing less.
	}

	// The copy: its own turn, its own beat. A spark keeps the turn of the moment it left.
	vec4 stand = F.Place[ gl_InstanceID ];
	mat3 turn = mat3( inst.x, 0, -inst.y, 0, 1, 0, inst.y, 0, inst.x );
	vec4 self = F.Own[ gl_InstanceID ];
	if( Kind == 2 )
	{
		turn = upright( -Swirl * age ) * turn;
		p = upright( -F.P5.y * age ) * p;
		n = upright( -F.P5.y * age ) * n;
		Tip = Tip * upright( -F.P5.z * age );
	}
	float quick = inst.w;
	vec3 stretch = vec3( 1.0 - 0.10 * quick, 1.0 + 0.22 * quick, 1.0 - 0.10 * quick );
	p = turn * turned( self, p ) * stretch * stand.w * ( 1.0 + 0.18 * hit );
	vec3 tn = turn * ( turned( self, n ) / stretch );
	n = tn * inversesqrt( max( dot( tn, tn ), 1e-12 ) );
	p += stand.xyz * ( 1.0 + Lift.w * hit ) + Lift.xyz * hit;

	at = Tip * p * Whole;
	facing = Tip * n;
	if( Kind == 2 )
	{
		// Out of the surface first, then wherever the air takes it, and upwards.
		float dt = age / 6.0, size = Whole * stand.w;
		for( int i = 0; i < 6; ++i )
		{
			float s = ( float( i ) + 0.5 ) / 6.0 * u;
			at += dt * size * ( facing * 0.9 * exp( -5.0 * s ) + vec3( 0, 0.30, 0 ) * s + 0.75 * smoothstep( 0.0, 0.35, s ) * air( at / max( size, 0.05 ), Time - age ) );
		}
	}
	st = coordinate;
	tint = colour;
	int bit = int( round( middle.w * 32767.0 ) );
	edges = ivec3( bit & 1, ( bit >> 1 ) & 1, ( bit >> 2 ) & 1 );
	corner = vec3( gl_VertexID % 3 == 0, gl_VertexID % 3 == 1, gl_VertexID % 3 == 2 );

	// Whatever the lens, a model of radius 1 fills 82 % of the picture's height: a beat has room to grow in.
	float d = Distance - at.z, near = 0.05, far = 30.0, lens = 0.80 * Distance;
	away = d;
	gl_PointSize = clamp( Dot * ( Kind == 2 ? 0.5 + 1.1 * live : 0.72 * sqrt( stand.w ) * ( 0.6 + 0.9 * seed.x + 0.45 * hit ) ) * Distance / max( d, 0.2 ), 1.0, 24.0 );
	if( Kind == 1 )
	{
		gl_Position = Lamplight * vec4( at, 1 );
		gl_ClipDistance[ 0 ] = 0.0;
		return;
	}
	float above = dot( at, Ground.xyz ) - Ground.w;
	gl_ClipDistance[ 0 ] = above;
	vec3 seen = at;
	if( Kind == 5 )
	{
		seen -= 2.0 * above * Ground.xyz;
		d = Distance - seen.z;
	}
	gl_Position = vec4( seen.x * lens / Aspect + Move.x * d, seen.y * lens + Move.y * d, ( far + near ) / ( far - near ) * d - 2.0 * far * near / ( far - near ), d );
}
