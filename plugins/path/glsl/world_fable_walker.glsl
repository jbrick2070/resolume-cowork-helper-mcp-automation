#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
// @sim 256x8 f32 nearest clamp x1
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Last;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float DT = 1.0 / 60.0, PI = 3.14159265;
const float LEG = 0.21, ANKLE = 0.030;//Thigh and shin together; the height of the ankle over the floor.
const float SLOT = 0.02, PERIOD = 5.12;
const int WALK = 0, TIP = 1, DOWN = 2, COME = 3, GRIP = 4, LIFT = 5, HOLD = 6, RELEASE = 7;
const float T_DOWN = 130.0, T_COME = 150.0, T_GRIP = 45.0, T_LIFT = 170.0, T_HOLD = 160.0, T_RELEASE = 110.0;

// The registers (x of the texel in row 0):
//  0  floor place of the hips (0 to 5.12) | speed of the hips | laps | frames since the start
//  1  lean of the body (radians, forward positive) | its rate | where the reflex wants it | the reflex's last answer
//  2  height of the hips | its rate | how far it crouches | shake left over from the last jolt
//  3, 4   near foot, far foot: place | progress of the swing (1 = planted) | from | to
//  5, 6   near foot, far foot: height over the floor | height of this swing | frames this swing takes | pitch of the shoe
//  7  what it is doing (WALK ... RELEASE) | frames in it | falls so far | the way it fell (+1 forward)
//  8  looseness | parts on board (1 lid + 2 iron + 4 far shoe) | age | visits of the hands
//  9  the iron's swing | its rate | length of its string | turn of the fan blades
// 10  loudness | calm | looking round (0 to 1) | the clock of its pauses
// 11  the view: how far ahead of the hips it looks | its speed | frames since a part was lost | frames since the last visit
// 12  beans dropped | frame of the last one | where the newest lands (floor place) | 1 in the frame after it left
// 13  the newest bean: the height it fell from
// 16 to 35   the twenty actuators: position (0 to 1) | rate | what its pitch asks for | the same a frame ago
// 40 to 47   the lean and its rate, one to eight frames ago (the reflex answers late)
// 48 to 51   parts left on the floor: place | kind (1 lid, 2 iron, 3 shoe) | frames since it dropped | which way it rolled
vec4 reg[ 64 ];

int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heardRows( int age, float row ) { return texture( Sound, vec2( ( float( ( head() - age + 128 ) % 64 ) + 0.5 ) / 64.0, ( row + 0.5 ) / 32.0 ) ).r; }
float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }

// Twenty actuators on rows 3 to 31, low to high: hips, knees, ankles, the bow, the winch; the ladle arm; the umbrella arm;
// the neck, the turn of the head, the fan; the hat; the grille flap; the bean hatch.
float rowOf( int k ) { return 3.0 + float( k ) * 28.0 / 19.0; }
float asked( int k )
{
	float r = rowOf( k );
	return smoothstep( 0.10, 0.80, sqrt( 0.5 * ( heardRows( 0, r ) + heardRows( 1, r ) ) ) );
}
//How quickly each one follows (radians a second of its spring). The bow is slow: only a held note bows deeply.
const float QUICK[ 20 ] = float[ 20 ]( 9.0, 9.0, 10.0, 10.0, 11.0, 11.0, 3.2, 6.0, 10.0, 12.0, 13.0, 10.0, 12.0, 7.0, 12.0, 6.0, 4.0, 14.0, 12.0, 16.0 );

float ease( float t ) { t = clamp( t, 0.0, 1.0 ); return t * t * ( 3.0 - 2.0 * t ); }

void advance()
{
	for( int i = 0; i < 64; ++i )
		reg[ i ] = texelFetch( Last, ivec2( i, 0 ), 0 );
	if( reg[ 0 ].w < 0.5 )
	{
		//The first frame: it stands, whole and tight, feet a little apart.
		for( int i = 0; i < 64; ++i )
			reg[ i ] = vec4( 0.0 );
		reg[ 0 ] = vec4( 1.0, 0.0, 0.0, 1.0 );
		reg[ 2 ] = vec4( 0.985 * LEG + ANKLE, 0.0, 0.0, 0.0 );
		reg[ 3 ] = vec4( 0.035, 1.0, 0.035, 0.035 );
		reg[ 4 ] = vec4( -0.035, 1.0, -0.035, -0.035 );
		reg[ 8 ] = vec4( 0.0, 7.0, 0.0, 0.0 );
		reg[ 9 ] = vec4( 0.0, 0.0, 0.11, 0.0 );
		reg[ 11 ] = vec4( 0.0, 0.0, 0.0, 600.0 );
		return;
	}
	float place = reg[ 0 ].x, v = reg[ 0 ].y, laps = reg[ 0 ].z, frames = reg[ 0 ].w;
	float a = reg[ 1 ].x, ad = reg[ 1 ].y, aim = reg[ 1 ].z;
	float h = reg[ 2 ].x, hd = reg[ 2 ].y, crouch = reg[ 2 ].z, shake = reg[ 2 ].w;
	float f[ 2 ] = float[ 2 ]( reg[ 3 ].x, reg[ 4 ].x ), s[ 2 ] = float[ 2 ]( reg[ 3 ].y, reg[ 4 ].y );
	float from[ 2 ] = float[ 2 ]( reg[ 3 ].z, reg[ 4 ].z ), to[ 2 ] = float[ 2 ]( reg[ 3 ].w, reg[ 4 ].w );
	float lift[ 2 ] = float[ 2 ]( reg[ 5 ].x, reg[ 6 ].x ), high[ 2 ] = float[ 2 ]( reg[ 5 ].y, reg[ 6 ].y );
	float takes[ 2 ] = float[ 2 ]( reg[ 5 ].z, reg[ 6 ].z ), pitch[ 2 ] = float[ 2 ]( reg[ 5 ].w, reg[ 6 ].w );
	int mode = int( reg[ 7 ].x + 0.5 );
	float since = reg[ 7 ].y, falls = reg[ 7 ].z, way = reg[ 7 ].w;
	float loose = reg[ 8 ].x, age = reg[ 8 ].z, visits = reg[ 8 ].w;
	int parts = int( reg[ 8 ].y + 0.5 );
	float swing = reg[ 9 ].x, swingRate = reg[ 9 ].y, cord = reg[ 9 ].z, blades = reg[ 9 ].w;
	float loud = reg[ 10 ].x, calm = reg[ 10 ].y, look = reg[ 10 ].z, pauseClock = reg[ 10 ].w;
	float ahead = reg[ 11 ].x, viewSpeed = reg[ 11 ].y, lostFor = reg[ 11 ].z, sinceVisit = reg[ 11 ].w;
	uint tick = uint( frames );
	bool lid = ( parts & 1 ) != 0, iron = ( parts & 2 ) != 0, shoe = ( parts & 4 ) != 0;

	// ---- listening. Loudness follows in half a second and lets go in two; calm grows only in long silence.
	float now = 0.0;
	for( int ago = 0; ago < 6; ago += 2 )
		for( int r = 3; r < 32; r += 2 )
			now += heardRows( ago, float( r ) + 0.5 );
	now /= 45.0;
	loud += ( now - loud ) * ( now > loud ? 0.035 : 0.008 );
	float quiet = 1.0 - smoothstep( 0.004, 0.03, loud );
	calm += ( quiet - calm ) * ( quiet > calm ? 1.0 / 240.0 : 1.0 / 30.0 );

	// ---- a life of its own. In silence it does one thing after another, each for about eight seconds, in an order drawn by
	// chance: 0 stops, turns its head to the hall and lifts its hat (which may come off); 1 stops and bows; 2 walks on under
	// its open parasol, waving the ladle; 3 stumbles and catches itself; 4 hesitates and backs away; 5 squats, runs its fan,
	// lets the iron down and drops a few beans.
	bool walking = mode == WALK;
	uint turnOf = uint( pauseClock / 64.0 );
	float cycle = 10.5 + 3.0 * hash( turnOf * 31U + 5U );
	int doing = int( ( turnOf * 5U + uint( 6.0 * hash( ( turnOf / 6U ) * 77U + 9U ) ) ) % 6U );
	float within = mod( pauseClock, 64.0 ), u = within - ( cycle - 8.2 );//Seconds into the episode.
	pauseClock = walking && calm > 0.5 ? ( within > cycle ? pauseClock - within + 64.0 : pauseClock + DT ) : pauseClock - within;
	float alone = calm * float( walking );
	float span = smoothstep( 0.0, 0.8, u ) * ( 1.0 - smoothstep( 7.0, 7.8, u ) ) * alone;
	float middle = smoothstep( 2.0, 2.8, u ) * ( 1.0 - smoothstep( 5.2, 6.0, u ) ) * alone;
	float idle[ 20 ];
	for( int k = 0; k < 20; ++k )
		idle[ k ] = 0.0;
	//Walking alone, the arms swing against the legs.
	idle[ 8 ] = clamp( 0.16 - 3.0 * reg[ 3 ].x, 0.0, 0.5 ) * alone;
	idle[ 11 ] = clamp( 0.10 - 3.0 * reg[ 4 ].x, 0.0, 0.4 ) * alone;
	float halt = 0.0, back = 0.0, trip = 0.0;
	if( doing == 0 ) { halt = span; idle[ 15 ] = span; idle[ 17 ] = 0.95 * middle; idle[ 8 ] = 0.75 * middle; idle[ 9 ] = 0.5 * middle; }
	else if( doing == 1 ) { halt = span; idle[ 6 ] = 0.92 * ( 1.0 - 0.6 * loose ) * span * ( 1.0 - smoothstep( 5.0, 5.8, u ) ); idle[ 17 ] = 0.6 * middle; idle[ 11 ] = 0.5 * span; }
	else if( doing == 2 ) { idle[ 13 ] = span; idle[ 11 ] = 0.75 * span; idle[ 12 ] = 0.3 * span; idle[ 8 ] = max( idle[ 8 ], middle * ( 0.55 + 0.35 * sin( 5.0 * u ) ) ); idle[ 9 ] = 0.7 * middle; idle[ 10 ] = 0.6 * middle; idle[ 14 ] = 0.4 * span; }
	else if( doing == 3 )
	{
		trip = u > 1.5 && u <= 1.5 + DT ? 1.0 : 0.0;
		float fright = smoothstep( 1.5, 1.6, u ) * ( 1.0 - smoothstep( 2.4, 3.6, u ) ) * alone;
		idle[ 17 ] = fright; idle[ 8 ] = max( idle[ 8 ], fright ); idle[ 11 ] = max( idle[ 11 ], fright ); idle[ 13 ] = 0.7 * fright; idle[ 15 ] = smoothstep( 3.4, 4.2, u ) * ( 1.0 - smoothstep( 6.0, 7.0, u ) ) * alone;
		halt = idle[ 15 ];
	}
	else if( doing == 4 ) { halt = span; back = middle; idle[ 15 ] = 0.6 * span; idle[ 14 ] = 0.8 * middle; idle[ 13 ] = 0.5 * middle; }
	else { halt = span; idle[ 2 ] = middle; idle[ 3 ] = middle; idle[ 7 ] = middle; idle[ 16 ] = span; idle[ 18 ] = span * ( 0.5 + 0.5 * sin( 6.0 * u ) ); idle[ 19 ] = 0.75 * smoothstep( 3.0, 3.5, u ) * ( 1.0 - smoothstep( 4.6, 5.0, u ) ) * alone; idle[ 12 ] = 0.6 * middle; }
	look += ( halt - look ) * 0.06;

	// ---- the twenty actuators. Each follows its pitch through a spring; a loose machine rings on, a fallen one answers weakly.
	float listens = walking ? 1.0 : mode == TIP || mode == DOWN ? 0.35 : mode == RELEASE ? 0.3 + 0.7 * since / T_RELEASE : 0.3;
	float act[ 20 ], rate[ 20 ], push = 0.0;
	for( int k = 0; k < 20; ++k )
	{
		vec4 old = reg[ 16 + k ];
		float want = asked( k ) * listens;
		want = max( want, idle[ k ] );
		float w = QUICK[ k ], damp = 2.0 * w * ( 0.85 - 0.5 * loose );
		float r = old.y + ( w * w * ( want - old.x ) - damp * old.y ) * DT;
		float p = clamp( old.x + r * DT, -0.15, 1.15 );
		if( k == 6 )
		{
			//The bow is heavy: a short note is a nod, only a note that is held takes the body all the way down.
			p = old.x + ( want - old.x ) * ( want > old.x ? 0.011 : 0.030 );
			r = ( p - old.x ) / DT;
		}
		//What a moving limb does to the body: the arms and the head throw it the other way.
		float mass = k == 8 || k == 11 ? 0.030 : k == 9 || k == 12 ? 0.015 : k == 14 ? 0.012 : k == 17 ? 0.006 : 0.0;
		push -= mass * ( r - old.y ) / DT;
		act[ k ] = p;
		rate[ k ] = r;
		reg[ 16 + k ] = vec4( p, r, want, old.z );
	}

	// ---- the feet
	bool struck = false;
	float jolt = 0.0;
	float lead = a - 1.6 * 0.5 * ( f[ 0 ] + f[ 1 ] );
	if( walking )
	{
		float stride = clamp( 0.035 + 0.21 * abs( v ), 0.035, 0.10 );
		float going = v + 0.5 * ( a - aim ) + 0.12 * ad;//Which way the body is on its way.
		bool planted = s[ 0 ] >= 1.0 && s[ 1 ] >= 1.0;
		if( planted )
		{
			int rear = f[ 0 ] < f[ 1 ] ? 0 : 1, front = 1 - rear, who = -1;
			float where = 0.0;
			//It steps to catch itself: the foot left behind comes forward, further the more the body leans and hurries.
			float reach = clamp( stride + 0.30 * max( a + 0.15 * ad, 0.0 ), 0.035, 0.108 );
			if( going > 0.006 && ( f[ rear ] < -stride + 0.055 * act[ rear ] || ( a + 0.22 * ad > 0.26 && f[ rear ] < 0.02 ) ) )
			{
				who = rear;
				where = min( reach + 0.05 * act[ rear ], 0.112 );
			}
			else if( going < -0.006 && ( f[ front ] > stride || ( a + 0.22 * ad < -0.22 && f[ front ] > -0.02 ) ) )
			{
				who = front;
				where = -clamp( stride + 0.30 * max( -a - 0.15 * ad, 0.0 ), 0.035, 0.108 );
			}
			//A hip that is told to move, moves: a low note throws its leg forward whether the body is ready or not.
			for( int k = 0; k < 2; ++k )
				if( who < 0 && reg[ 16 + k ].z > 0.35 && reg[ 16 + k ].w <= 0.35 && f[ k ] < 0.06 )
				{
					who = k;
					where = min( f[ k ] + 0.05 + 0.07 * reg[ 16 + k ].z, 0.112 );
				}
			if( who >= 0 )
			{
				float length = abs( where - f[ who ] );
				from[ who ] = f[ who ];
				to[ who ] = where * ( 1.0 - 0.5 * loose * hash( tick * 5U + 2U ) );//A worn machine steps unevenly.
				s[ who ] = 0.0;
				takes[ who ] = 60.0 * clamp( 0.55 * length / max( abs( v ), 0.07 ), 0.15, 0.50 );
				high[ who ] = 0.010 + 0.16 * length + 0.05 * act[ 2 + who ];
			}
		}
		for( int k = 0; k < 2; ++k )
		{
			if( s[ k ] < 1.0 )
			{
				s[ k ] = min( s[ k ] + 1.0 / takes[ k ], 1.0 );
				float e = ease( s[ k ] );
				f[ k ] = mix( from[ k ], to[ k ], e );
				lift[ k ] = high[ k ] * pow( sin( PI * s[ k ] ), 0.8 );
				pitch[ k ] = 0.9 * sin( 2.0 * PI * s[ k ] ) * ( 1.0 - s[ k ] ) * min( 1.0, high[ k ] / 0.03 );//Heel up first, toe up to land.
				if( s[ k ] >= 1.0 )
				{
					struck = true;
					jolt += 0.45 * ( to[ k ] - from[ k ] ) + 0.10 * loose * ( hash( tick * 7U + 3U ) - 0.5 );
					lift[ k ] = 0.0;
				}
			}
			else
			{
				f[ k ] -= v * DT;
				lift[ k ] = 0.0;
				//The ankles: the near one lifts the heel, the far one lifts the toe.
				float tip = k == 0 ? 0.55 * act[ 4 ] : -0.40 * act[ 5 ];
				pitch[ k ] += ( tip - pitch[ k ] ) * 0.3;
			}
		}
	}

	// ---- the balance. The body is a weight on a hinge over the feet; left alone it falls over.
	float support = s[ 0 ] < 1.0 && s[ 1 ] >= 1.0 ? f[ 1 ] : s[ 1 ] < 1.0 && s[ 0 ] >= 1.0 ? f[ 0 ] : 0.5 * ( f[ 0 ] + f[ 1 ] );
	vec4 late = reg[ 40 + 6 ];//What the reflex knows: the lean of seven frames ago.
	float bow = 0.42 * act[ 6 ] + 3.0 * max( act[ 6 ] - 0.88, 0.0 );//Past a point the bow is too deep to come back from.
	float stroll = ( 0.018 * ( 1.0 - look ) - 0.075 * back ) * ( 1.0 - smoothstep( 0.75, 0.9, loose ) );
	float wanted = stroll + bow;
	aim += ( wanted - aim ) * 0.08;
	float limit = max( 5.0 * ( 1.0 - 0.62 * loose ) * ( iron ? 1.0 : 0.9 ), 4.4 * calm );//Left in peace, the reflex is always enough.
	float reflex = clamp( 16.0 * ( late.x - aim ) + 5.5 * late.y, -limit, limit );
	float vOld = v, aOld = ad;
	if( walking )
	{
		//The hips follow the lean (it walks because it is falling), and are drawn over the feet.
		float vWant = clamp( 1.0 * a + 1.0 * support, -0.26, 0.38 );
		v += ( vWant - v ) * DT / 0.32;
		float torque = 7.0 * sin( a - 1.6 * support ) - 1.0 * ad - reflex + push
			+ 0.9 * act[ 4 ] - 0.8 * act[ 5 ]//The ankles push.
			- 0.35 * act[ 16 ]//The fan blows it back,
			- 2.2 * act[ 13 ] * ad//an open umbrella steadies it,
			+ ( iron ? 2.0 * sin( swing ) : 0.45 )//the iron pulls where it hangs, and is missed when it is gone.
			- 1.2 * ( v - vOld ) / DT;
		ad += torque * DT + jolt + 1.6 * ( 1.0 - 0.5 * loose ) * trip;
		a += ad * DT;
		//The hips ride over the standing leg: up when a foot is under them, down when the feet are apart; and they bounce.
		float reachN = sqrt( max( LEG * LEG - f[ 0 ] * f[ 0 ], 0.0001 ) ), reachF = sqrt( max( LEG * LEG - f[ 1 ] * f[ 1 ], 0.0001 ) );
		if( !shoe ) reachF -= 0.024;//Without its shoe the far leg is short: it limps.
		float stand = s[ 0 ] < 1.0 ? reachF : s[ 1 ] < 1.0 ? reachN : min( reachN, reachF );
		crouch += ( 0.055 * max( act[ 2 ], act[ 3 ] ) + 0.03 * min( act[ 2 ], act[ 3 ] ) + 0.012 * loose - crouch ) * 0.2;
		float rest = 0.985 * stand + ANKLE - crouch;
		hd += ( 150.0 * ( rest - h ) - 15.0 * hd ) * DT - ( struck ? 0.05 : 0.0 );
		h += hd * DT;
		if( abs( a ) > 0.62 )
		{
			mode = TIP;
			since = 0.0;
			way = sign( a );
		}
	}
	else if( mode == TIP )
	{
		//Lost. Nothing answers any more: it goes over, the legs fold, it slides a little and lies.
		float lie = way > 0.0 ? 1.44 : -1.22, low = way > 0.0 ? 0.100 : 0.105;
		ad += ( 7.0 * sin( a ) - 0.6 * ad ) * DT;
		a += ad * DT;
		if( a * way > abs( lie ) )
		{
			a = lie;
			ad = abs( ad ) > 0.8 ? -0.28 * ad : 0.0;
		}
		hd -= 1.6 * smoothstep( 0.55, 0.95, abs( a ) ) * DT * 4.0;
		h += hd * DT;
		if( h < low )
		{
			h = low;
			hd = abs( hd ) > 0.25 ? -0.3 * hd : 0.0;
		}
		v *= 0.955;
		for( int k = 0; k < 2; ++k )
		{
			s[ k ] = 1.0;
			f[ k ] -= v * DT;
			lift[ k ] *= 0.8;
			pitch[ k ] *= 0.9;
		}
		since += 1.0;
		if( ( since > 50.0 && abs( ad ) < 0.02 && h <= low + 0.001 && abs( a - lie ) < 0.02 ) || since > 200.0 )
		{
			mode = DOWN;
			since = 0.0;
			falls += 1.0;
			a = lie;
			ad = 0.0;
			h = low;
			hd = 0.0;
		}
	}
	else
	{
		//Fallen, or in the hands.
		v *= 0.9;
		since += 1.0;
		float stand = 0.985 * LEG + ANKLE;
		if( mode == DOWN && since >= T_DOWN ) { mode = COME; since = 0.0; }
		else if( mode == COME && since >= T_COME ) { mode = GRIP; since = 0.0; }
		else if( mode == GRIP && since >= T_GRIP ) { mode = abs( a ) > 0.5 ? LIFT : HOLD; since = 0.0; }
		else if( mode == LIFT && since >= T_LIFT ) { mode = HOLD; since = 0.0; }
		else if( mode == HOLD && since >= T_HOLD ) { mode = RELEASE; since = 0.0; }
		else if( mode == RELEASE && since >= T_RELEASE ) { mode = WALK; since = 0.0; pauseClock = pauseClock - within; }
		if( mode == LIFT )
		{
			//Up by the shoulders, clear of the floor; the legs unfold and hang.
			float t = since / T_LIFT, up = ease( t / 0.8 );
			float lie = way > 0.0 ? 1.44 : -1.22, low = way > 0.0 ? 0.100 : 0.105;
			a = mix( lie, 0.05 * way * sin( 9.0 * t ) * ( 1.0 - t ), ease( t / 0.7 ) );
			h = mix( low, stand + 0.050, up );
			ad = 0.0;
			hd = 0.0;
			for( int k = 0; k < 2; ++k )
			{
				float under = ( k == 0 ? 0.03 : -0.03 ) + 0.035 * sin( 7.0 * t + float( k ) ) * ( 1.0 - t );
				f[ k ] += ( under - f[ k ] ) * 0.05 * smoothstep( 0.25, 0.6, t );
				lift[ k ] = max( 0.0, h - ANKLE - sqrt( max( LEG * LEG * 0.97 - f[ k ] * f[ k ], 0.0001 ) ) );
				pitch[ k ] += ( 0.5 * smoothstep( 0.0, 0.03, lift[ k ] ) - pitch[ k ] ) * 0.1;//The shoes hang, toes down.
			}
		}
		else if( mode == HOLD || mode == RELEASE || mode == GRIP || mode == COME )
		{
			//Set down and held while it steadies: the hands are a stiff spring that slowly lets go.
			float holds = mode == HOLD ? 1.0 : mode == RELEASE ? 1.0 - ease( since / ( 0.5 * T_RELEASE ) ) : mode == GRIP ? ease( since / T_GRIP ) : 0.0;
			if( abs( a ) < 0.5 )
			{
				float settle = mode == HOLD ? ease( since / 70.0 ) : 1.0;
				hd += ( 150.0 * ( stand + 0.050 * ( 1.0 - settle ) - 0.012 * loose - h ) - 18.0 * hd ) * DT;
				h += hd * DT;
				for( int k = 0; k < 2; ++k )
				{
					f[ k ] += ( ( k == 0 ? 0.035 : -0.035 ) - f[ k ] ) * ( lift[ k ] > 0.002 ? 0.08 : 0.0 );
					lift[ k ] = max( 0.0, h - ANKLE - sqrt( max( LEG * LEG * 0.97 - f[ k ] * f[ k ], 0.0001 ) ) );
					pitch[ k ] += ( 0.5 * smoothstep( 0.0, 0.03, lift[ k ] ) - pitch[ k ] ) * 0.15;
				}
				float torque = 7.0 * sin( a ) - 1.0 * ad - clamp( 16.0 * late.x + 5.5 * late.y, -limit, limit ) + 0.5 * push - holds * ( 60.0 * a + 12.0 * ad );
				ad += torque * DT;
				a += ad * DT;
			}
			//The visit mends it: at one moment in the hold what is missing is back and the joints are tight again.
			if( mode == HOLD && since == 80.0 )
			{
				parts = 7;
				age = min( age + 0.05, 1.0 );
				loose = 0.18 + 0.2 * age;
				visits += 1.0;
				sinceVisit = 0.0;
				lostFor = 0.0;
			}
		}
		aim *= 0.95;
	}
	//The reflex of a tired machine cannot be trusted with a deep lean; but a standing one in the hands is safe.
	a = clamp( a, -1.5, 1.5 );

	// ---- wear. Joints loosen with every step and faster when it is driven hard; things come off.
	if( walking )
	{
		loose = min( loose + ( 0.0020 + 0.012 * abs( v ) + 0.036 * loud + 0.06 * max( abs( a ) - 0.22, 0.0 ) ) * DT + ( struck ? 0.0012 : 0.0 ), 1.0 );
		lostFor += parts != 7 ? 1.0 : 0.0;
		sinceVisit += 1.0;
	}
	int dropped = 0;
	float droppedAt = 0.0, rolls = 0.0;
	if( mode == TIP && reg[ 7 ].x < 0.5 )
	{
		//Going over, the first thing that can come off does: the lid from the head, then the iron, then a shoe.
		dropped = lid ? 1 : iron ? 2 : shoe ? 3 : 0;
		rolls = way;
	}
	else if( walking && doing == 0 && u > 3.6 && u <= 3.6 + DT && lid && loose > 0.22 && calm > 0.5 && hash( turnOf * 3U + 1U ) < 0.6 )
	{
		//It lifts its hat to the hall, and the hat comes off.
		dropped = 1;
		rolls = -0.5;
	}
	else if( walking && struck && loose > 0.5 && hash( tick * 13U + 1U ) < 0.5 * ( loose - 0.5 ) )
	{
		dropped = lid ? 1 : shoe ? 3 : 0;
		rolls = hash( tick ) < 0.5 ? -0.4 : 0.4;
	}
	if( dropped > 0 )
	{
		parts &= ~( dropped == 1 ? 1 : dropped == 2 ? 2 : 4 );
		droppedAt = dropped == 1 ? 0.03 + 0.33 * sin( a ) : dropped == 2 ? -0.15 : f[ 1 ];
		lostFor = 0.0;
	}
	for( int i = 3; i >= 0; --i )
	{
		vec4 lying = dropped > 0 ? ( i > 0 ? reg[ 47 + i ] : vec4( droppedAt, float( dropped ), 0.0, rolls ) ) : reg[ 48 + i ];
		lying.x -= v * DT;
		lying.z += 1.0;
		if( lying.x < -4.0 ) lying.y = 0.0;
		reg[ 48 + i ] = lying;
	}
	//When something is missing, or it has grown too loose to go on, the hands come without a fall.
	if( walking && mode == WALK && sinceVisit > 900.0 && ( ( parts != 7 && lostFor > 1100.0 ) || loose > 0.86 ) && s[ 0 ] >= 1.0 && s[ 1 ] >= 1.0 && abs( a ) < 0.2 )
	{
		mode = COME;
		since = 0.0;
	}

	// ---- the iron on its string swings late; the winch pays the string out.
	cord += ( 0.085 + 0.10 * act[ 7 ] - cord ) * 0.12;
	float carried = ( v - vOld ) / DT + 0.25 * ( ad - aOld ) / DT;//How hard the end of the boom is pulled forward.
	swingRate += ( -( 6.0 / cord ) * sin( swing ) - 0.9 * swingRate - carried * cos( swing ) / cord * 0.35 ) * DT;
	swingRate = clamp( swingRate, -9.0, 9.0 );
	swing = clamp( swing + swingRate * DT, -1.3, 1.3 );
	blades = mod( blades + ( 0.4 + 26.0 * max( act[ 16 ], 0.0 ) ) * DT, 2.0 * PI );

	// ---- the beans. While the hatch is open one falls every few frames; a loose hatch lets one go at a hard step.
	float beans = reg[ 12 ].x, lastBean = reg[ 12 ].y, lands = reg[ 12 ].z, fresh = 0.0, fell = reg[ 13 ].x;
	float gap = mix( 16.0, 5.0, clamp( act[ 19 ], 0.0, 1.0 ) );
	bool open = act[ 19 ] > 0.30 && frames - lastBean >= gap;
	bool shaken = walking && struck && loose > 0.25 && hash( tick * 3U + 11U ) < 0.6 * loose;
	if( ( open || shaken ) && mode != LIFT )
	{
		//The hatch is at the rear of the crate, low down.
		vec2 up = vec2( sin( a ), cos( a ) ), fore = vec2( cos( a ), -sin( a ) );
		vec2 hatch = vec2( 0.0, h ) + 0.035 * up - 0.095 * fore;
		beans += 1.0;
		lastBean = frames;
		lands = mod( place + hatch.x + 0.035 * ( hash( uint( beans ) * 17U + 5U ) - 0.5 ) - 0.02 * v + PERIOD, PERIOD );
		fell = max( hatch.y - 0.006, 0.01 );
		fresh = 1.0;
	}

	// ---- the view follows softly, looking a little ahead when it hurries.
	viewSpeed += ( 2.2 * ( 0.20 * v - ahead ) - 3.0 * ( viewSpeed - v ) ) * DT;
	ahead += ( viewSpeed - v ) * DT;
	place += v * DT;
	if( place >= PERIOD ) { place -= PERIOD; laps += 1.0; }
	if( place < 0.0 ) { place += PERIOD; laps -= 1.0; }
	shake = shake * 0.9 + ( struck ? abs( jolt ) : 0.0 );

	for( int i = 7; i > 0; --i )
		reg[ 40 + i ] = reg[ 39 + i ];
	reg[ 40 ] = vec4( reg[ 1 ].x, reg[ 1 ].y, 0.0, 0.0 );
	reg[ 0 ] = vec4( place, v, laps, min( frames + 1.0, 1.6e7 ) );
	reg[ 1 ] = vec4( a, ad, aim, reflex );
	reg[ 2 ] = vec4( h, hd, crouch, shake );
	reg[ 3 ] = vec4( f[ 0 ], s[ 0 ], from[ 0 ], to[ 0 ] );
	reg[ 4 ] = vec4( f[ 1 ], s[ 1 ], from[ 1 ], to[ 1 ] );
	reg[ 5 ] = vec4( lift[ 0 ], high[ 0 ], takes[ 0 ], pitch[ 0 ] );
	reg[ 6 ] = vec4( lift[ 1 ], high[ 1 ], takes[ 1 ], pitch[ 1 ] );
	reg[ 7 ] = vec4( float( mode ), since, falls, way );
	reg[ 8 ] = vec4( loose, float( parts ), age, visits );
	reg[ 9 ] = vec4( swing, swingRate, cord, blades );
	reg[ 10 ] = vec4( loud, calm, look, pauseClock );
	reg[ 11 ] = vec4( ahead, viewSpeed, lostFor, sinceVisit );
	reg[ 12 ] = vec4( beans, lastBean, lands, fresh );
	reg[ 13 ] = vec4( fell, 0.0, 0.0, 0.0 );
}

void main()
{
	ivec2 px = ivec2( gl_FragCoord.xy );
	color = vec4( 0.0 );
	if( px.y == 0 )
	{
		if( px.x < 64 )
		{
			advance();
			color = reg[ px.x ];
		}
	}
	else if( px.y <= 4 )
	{
		//The floor. A slot keeps its bean until the machine comes round the loop again: slots well ahead of it are swept.
		vec4 old = texelFetch( Last, px, 0 ), where = texelFetch( Last, ivec2( 0, 0 ), 0 ), bean = texelFetch( Last, ivec2( 12, 0 ), 0 );
		color = old;
		float before = mod( ( float( px.x ) + 0.5 ) * SLOT - where.x + PERIOD, PERIOD );//How far ahead of the hips this slot is.
		if( before > 2.6 && before < 3.6 )
			color = vec4( 0.0 );
		if( bean.w > 0.5 && int( floor( bean.z / SLOT ) ) == px.x && int( mod( bean.x, 4.0 ) ) == px.y - 1 )
			color = vec4( fract( bean.z / SLOT ), bean.y, texelFetch( Last, ivec2( 13, 0 ), 0 ).x, 1.0 );
	}
}
