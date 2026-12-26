// Sand that keeps the song. Two halves of a box, and between them a floor with nine necks. Every neck opens as far as its pitch is loud,
// and every grain takes the colour of the moment in which it falls through. So each heap is a pitch, and each layer in it a moment.
// When the upper half is empty the box is turned over.
// The grains move by Margolus's rule: the world is cut into squares of two by two, each square is put in order, then the cut is moved.
// A.r: 0 nothing, 1 a grain, 2 the wall. A.g: its colour. A.b: its own brightness. A.a: what the whole box has to know, in one corner.
layout( location = 0 ) out vec4 a;
layout( location = 1 ) out vec4 b;
const int NECKS = 9;

float neck( float x, out int who )                         // how high the floor stands here above the middle, and which neck is near
{
	float g = x / float( World.x ) * float( NECKS );
	who = clamp( int( g ), 0, NECKS - 1 );
	return abs( g - float( who ) - 0.5 ) * float( World.x ) / float( NECKS );
}
bool wall( ivec2 p )
{
	if( p.x < 0 || p.x >= World.x || p.y < 0 || p.y >= World.y )
		return true;
	int who;
	float away = neck( float( p.x ) + 0.5, who ), mid = abs( float( p.y ) + 0.5 - 0.5 * float( World.y ) );
	float loud = texture( Sound, vec2( SoundNow, 0.04 + 0.90 * ( float( who ) + 0.5 ) / float( NECKS ) ) ).r;
	float open = 0.75 + 5.5 * smoothstep( 0.10, 0.85, loud );
	float half_ = float( World.x ) / float( NECKS ) * 0.5;
	float rise = max( away - open, 0.0 ) / half_;
	return away > open && mid < 1.5 + 0.105 * float( World.y ) * pow( rise, 1.25 );
}
vec4 grain( ivec2 p ) { return wall( p ) ? vec4( 2.0, 0.0, 0.0, 0.0 ) : texelFetch( A, p, 0 ); }

void main()
{
	ivec2 p = ivec2( gl_FragCoord.xy );
	b = vec4( 0.0 );
	vec4 state = texelFetch( B, ivec2( 0, 0 ), 0 );        // x: which way is down (1: to the bottom), y: steps since the last turn, z: how much still lies above
	if( Round == 0 )
	{
		vec2 h = dice( p, 1 );
		float y = float( p.y ) / float( World.y );
		bool full = y > 0.60 && y < 0.93 + 0.03 * sin( 0.02 * float( p.x ) );
		a = wall( p ) ? vec4( 0.0 ) : vec4( full ? 1.0 : 0.0, fract( 0.55 + 1.2 * ( y - 0.6 ) + 0.03 * h.x ), h.y, 0.0 );
		b = vec4( 1.0, 0.0, 1.0, 0.0 );
		return;
	}
	int down = state.x > 0.0 ? 1 : -1;
	// The square this point belongs to, seen so that down is down
	ivec2 shift = ivec2( Round & 1, ( Round >> 1 ) & 1 );
	ivec2 square = ( ( p + shift ) >> 1 ) * 2 - shift, in_ = p - square;
	if( down < 0 )
		in_.y = 1 - in_.y;
	#define seat( x, y ) ( square + ivec2( x, down > 0 ? y : 1 - ( y ) ) )
	vec4 bl = grain( seat( 0, 0 ) ), br = grain( seat( 1, 0 ) ), tl = grain( seat( 0, 1 ) ), tr = grain( seat( 1, 1 ) );
	vec2 luck = dice( square, Round );
	#define empty( c ) ( c.r < 0.5 )
	#define sand( c ) ( abs( c.r - 1.0 ) < 0.5 )
	vec4 s;
	if( sand( tl ) && empty( bl ) ) { s = tl; tl = bl; bl = s; }
	if( sand( tr ) && empty( br ) ) { s = tr; tr = br; br = s; }
	if( sand( tl ) && !empty( bl ) && empty( br ) && empty( tr ) && luck.x < 0.55 ) { s = tl; tl = br; br = s; }
	else if( sand( tr ) && !empty( br ) && empty( bl ) && empty( tl ) && luck.x < 0.55 ) { s = tr; tr = bl; bl = s; }
	vec4 me = in_.y == 0 ? ( in_.x == 0 ? bl : br ) : ( in_.x == 0 ? tl : tr );
	if( wall( p ) )                                        // a neck that closes holds what lies in it
		me = texelFetch( A, p, 0 );
	// What falls through the middle takes the colour of now
	float off = ( float( p.y ) + 0.5 - 0.5 * float( World.y ) ) * float( down );
	int who;
	neck( float( p.x ) + 0.5, who );
	if( sand( me ) && off < 0.0 && off > -9.0 )
		me.g = mix( me.g, fract( 0.011 * Time + 0.30 * heard( 0.04 + 0.90 * ( float( who ) + 0.5 ) / float( NECKS ) ) + 0.05 * float( who ) ), 0.5 );
	a = me;
	if( p == ivec2( 0, 0 ) )
	{
		// Look at a few hundred places above: is anything left?
		float left = 0.0;
		for( int i = 0; i < 160; ++i )
		{
			vec2 h = dice( ivec2( i, Round ), 3 );
			float y = 0.5 + 0.02 + 0.47 * h.y;
			ivec2 at = ivec2( vec2( h.x, down > 0 ? y : 1.0 - y ) * vec2( World ) );
			left += texelFetch( A, at, 0 ).r > 0.5 && !wall( at ) ? 1.0 / 160.0 : 0.0;
		}
		float rest = mix( state.z, left, 0.02 );
		bool turn = state.y > 2400.0 && ( rest < 0.030 || state.y > 60.0 * 8.0 * 75.0 );
		b = turn ? vec4( -state.x, 0.0, 1.0, 0.0 ) : vec4( state.x, state.y + 1.0, rest, 0.0 );
	}
}
